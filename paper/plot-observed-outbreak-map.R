# Run from the repository root. Requires R with jsonlite and GDAL with SQLite support.
source("paper/plot-weather-map.R", local = TRUE)
page_height <- 3.65
page_width <- 7.1

read_counts <- function(file, ids) {
  annual <- read.csv(file, colClasses = c(location_id = "character", year = "integer",
                                         outbreak_count = "integer"))
  if (!setequal(annual$location_id, ids) || !setequal(annual$year, 2013:2017) ||
      nrow(annual) != length(ids) * 5L || anyDuplicated(annual[c("location_id", "year")]) ||
      any(annual$outbreak_count < 0L, na.rm = TRUE)) {
    stop("Expected one nonnegative or missing count per location and study year")
  }
  annual
}

read_hhs_map <- function(file, members) {
  by_region <- split(members$state_name, members$location_id)
  # Join the staged state membership before dissolving the state boundaries.
  region_case <- vapply(names(by_region), function(id) {
    states <- paste0("'", gsub("'", "''", by_region[[id]], fixed = TRUE), "'", collapse = ", ")
    paste0("WHEN shapeName IN (", states, ") THEN '", id, "'")
  }, character(1))
  # The staged GeoJSON uses the filename stem as its layer name.
  layer_name <- tools::file_path_sans_ext(basename(file))
  layer <- paste0('"', gsub('"', '""', layer_name, fixed = TRUE), '"')
  sql <- paste("SELECT region, ST_Union(geometry) AS geometry FROM",
               paste0("(SELECT CASE ", paste(region_case, collapse = " "),
                      " END AS region, geometry FROM ", layer, ")"),
               "WHERE region IS NOT NULL GROUP BY region")
  read_map(file, names(by_region), names(by_region), "region", "EPSG:5070", sql = sql)
}

draw_swatches <- function(palette, labels, x, y) {
  for (i in seq_along(palette)) {
    grid.rect(x = unit(x[i], "inches"), y = unit(page_height - y, "inches"),
              width = unit(0.23, "inches"), height = unit(0.13, "inches"),
              gp = gpar(fill = palette[i], col = "#5F6366", lwd = 0.55))
    label(labels[i], x[i] + 0.18, y, 8.5)
  }
}

plot_outbreak_map <- function(count_file, japan_file, us_file, membership_file, output) {
  if (!nzchar(Sys.which("ogr2ogr"))) stop("Install GDAL with the ogr2ogr executable")
  japan_ids <- sprintf("JP-%02d", seq_len(47))
  hhs_ids <- paste0("hhs", seq_len(10))
  members <- read_hhs_members(membership_file)
  if (!setequal(members$location_id, hhs_ids)) stop("Expected membership for the ten HHS regions")
  annual <- read_counts(count_file, c(japan_ids, hhs_ids))

  known <- annual[!is.na(annual$outbreak_count), ]
  if (!setequal(known$year, 2014:2016) ||
      nrow(known) != length(c(japan_ids, hhs_ids)) * 3L) {
    stop("The map legend requires 2014 to 2016 to be countable in every location")
  }
  exactly_two <- tapply(known$outbreak_count == 2L, known$location_id, sum)
  palette <- c("#F1EFE4", "#AFBDC9", "#5E859F", "#183D59")
  fills <- setNames(palette[exactly_two + 1L], names(exactly_two))

  mainland_japan <- setdiff(japan_ids, "JP-47")
  mainland_us <- !members$state_name %in% c("Alaska", "Hawaii")
  maps <- list(
    japan = read_map(japan_file, mainland_japan, mainland_japan, "shapeISO",
                     japan_projection, japan_display_bounds),
    okinawa = read_map(japan_file, "JP-47", "JP-47", "shapeISO", japan_projection),
    contiguous = read_hhs_map(us_file, members[mainland_us, ]),
    alaska = read_map(us_file, members$location_id[members$state_name == "Alaska"],
                     "Alaska", "shapeName", "EPSG:3338"),
    hawaii = read_map(us_file, members$location_id[members$state_name == "Hawaii"],
                     "Hawaii", "shapeName", hawaii_projection, hawaii_display_bounds)
  )

  grDevices::pdf(output, width = page_width, height = page_height, useDingbats = FALSE,
                 title = "Two qualifying RSV peaks in weekly surveillance")
  on.exit(grDevices::dev.off())
  grid.newpage()
  label("Japan · 47 prefectures", 0.18, 0.18, 11, bold = TRUE)
  label("Weekly reported cases per sentinel site", 0.18, 0.38, 8.5)
  label("United States · 10 HHS regions", 2.95, 0.18, 11, bold = TRUE)
  label("Weekly PCR test positivity", 2.95, 0.38, 8.5)
  draw_map(maps$japan, fills, 0.25, 0.50, 2.45, 2.06)
  draw_map(maps$okinawa, fills, 0.16, 0.63, 0.85, 0.44)
  label("Okinawa", 0.61, 1.20, 8, just = "centre")
  draw_map(maps$contiguous, fills, 3.48, 0.47, 3.42, 2.06)
  draw_map(maps$alaska, fills, 2.53, 1.47, 1.08, 0.63)
  label("Alaska", 3.07, 2.19, 8, just = "centre")
  draw_map(maps$hawaii, fills, 3.58, 2.21, 0.79, 0.34)
  label("Hawaii", 3.98, 2.63, 8, just = "centre")

  label("Years with exactly two qualifying RSV peaks", 0.18, 2.79, 10, bold = TRUE)
  draw_swatches(palette, paste(0:3, "of 3"), c(0.30, 1.25, 2.20, 3.15), 2.98)
  label("All locations contribute 2014 to 2016. The surrounding weeks needed to count 2013 and 2017 are missing.",
        0.18, 3.17, 8.5)
  label("Small peaks can qualify under the provisional rule.", 0.18, 3.32, 8.5)
  label("Boundaries from geoBoundaries gbOpen v6.0.0. Japan © OpenStreetMap contributors (ODbL).", 0.18, 3.46, 7)
  label("US boundaries from the Census Bureau (public domain). Map scales vary.", 0.18, 3.58, 7)
}

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 5L) {
  stop("Usage: Rscript paper/plot-observed-outbreak-map.R ANNUAL_COUNTS JAPAN_GEOJSON US_GEOJSON HHS_MEMBERS PDF")
}
plot_outbreak_map(args[1], args[2], args[3], args[4], args[5])
