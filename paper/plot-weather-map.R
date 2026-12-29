# Run from the repository root. Requires R with jsonlite and GDAL's ogr2ogr.
# Rscript paper/plot-weather-map.R weather_daily.csv jpn-adm1.geojson \
#   usa-adm1.geojson hhs_members.csv paper/figures/weather-map.pdf

library(grid)

read_weather <- function(file, expected_ids, variables) {
  weather <- read.csv(file, colClasses = c(weather_id = "character", date = "character"))
  weather$date <- as.Date(weather$date, format = "%Y-%m-%d")
  if (anyNA(weather$date)) stop("Expected ISO calendar dates in weather_daily.csv")
  days <- seq(as.Date("2013-01-01"), as.Date("2017-12-31"), by = "day")
  weather <- weather[weather$date %in% days, ]
  keys <- weather[c("weather_id", "date")]
  if (!setequal(weather$weather_id, expected_ids) ||
      nrow(weather) != length(expected_ids) * length(days) || anyDuplicated(keys)) {
    stop("Expected one row for every prefecture and US state or district on each study date")
  }
  if (!all(vapply(weather[variables], function(values) all(is.finite(values)), logical(1)))) {
    stop("Study-period weather is missing or invalid")
  }
  aggregate(weather[variables], weather["weather_id"], mean)
}

read_map <- function(file, ids, keys, property, projection,
                     display_bounds = c(-Inf, -Inf, Inf, Inf), sql = NULL) {
  destination <- tempfile(fileext = ".geojson")
  on.exit(unlink(destination))
  quoted_keys <- paste0("'", gsub("'", "''", keys, fixed = TRUE), "'")
  filter <- sprintf("%s IN (%s)", property, paste(quoted_keys, collapse = ", "))
  # Simplify in the source CRS for legibility and compactness at print size.
  # GDAL projects the resulting rings into metres before drawing them.
  selection <- if (is.null(sql)) c("-where", shQuote(filter)) else
    c("-dialect", "SQLite", "-sql", shQuote(sql))
  arguments <- c("-f", "GeoJSON", "-lco", "COORDINATE_PRECISION=1",
                 "-simplify", "0.008", selection, "-t_srs", shQuote(projection))
  status <- system2("ogr2ogr", c(arguments, shQuote(destination), shQuote(file)))
  if (status != 0) stop("ogr2ogr could not prepare ", file)
  features <- jsonlite::read_json(destination)$features
  feature_keys <- vapply(features, function(feature) feature$properties[[property]], character(1))
  if (!setequal(keys, feature_keys) || anyDuplicated(feature_keys)) {
    stop("Expected one boundary for each requested map area in ", file)
  }
  polygons <- lapply(features, function(feature) {
    geometry <- feature$geometry
    parts <- switch(geometry$type, Polygon = list(geometry$coordinates),
                    MultiPolygon = geometry$coordinates,
                    stop("Expected polygon boundaries in ", file))
    # Frame the main archipelagos by selecting whole polygon parts in projected metres.
    parts <- Filter(function(polygon) {
      outline <- matrix(unlist(polygon[[1]], use.names = FALSE), ncol = 2, byrow = TRUE)
      centre <- apply(outline, 2, function(values) mean(range(values)))
      all(centre >= display_bounds[1:2] & centre <= display_bounds[3:4])
    }, parts)
    if (!length(parts)) stop("The map extent omitted ", feature$properties[[property]])
    rings <- do.call(c, parts)
    coordinates <- matrix(unlist(rings, use.names = FALSE), ncol = 2, byrow = TRUE)
    if (!all(is.finite(coordinates))) stop("Invalid projected coordinates in ", file)
    list(x = coordinates[, 1], y = coordinates[, 2],
         ring_id = rep(seq_along(rings), lengths(rings)),
         polygon_id = rep(seq_along(parts), vapply(parts, function(polygon) {
           sum(lengths(polygon))
         }, integer(1))))
  })
  names(polygons) <- ids[match(feature_keys, keys)]
  polygons
}

japan_projection <- "+proj=lcc +lat_1=30 +lat_2=45 +lat_0=36 +lon_0=138 +datum=WGS84"
hawaii_projection <- "+proj=laea +lat_0=20.5 +lon_0=-157 +datum=WGS84"
japan_display_bounds <- c(-Inf, -800000, 800000, Inf)
hawaii_display_bounds <- c(-460000, -Inf, Inf, 250000)

# Page positions are in inches, measured from the top left.
page_height <- 7.60
page_width <- 7.1
ink <- "#22262A"

label <- function(value, x, y, size, just = "left", bold = FALSE) {
  grid.text(value, x = unit(x, "inches"), y = unit(page_height - y, "inches"),
            just = just, gp = gpar(col = ink, fontsize = size,
                                  fontface = if (bold) "bold" else "plain"))
}

draw_map <- function(polygons, fills, x, y, width, height, dc = FALSE) {
  x_bounds <- range(unlist(lapply(polygons, "[[", "x")))
  y_bounds <- range(unlist(lapply(polygons, "[[", "y")))
  scale <- min(width / diff(x_bounds), height / diff(y_bounds))
  page_x <- function(metres) x + width / 2 + (metres - mean(x_bounds)) * scale
  page_y <- function(metres) page_height - y - height / 2 + (metres - mean(y_bounds)) * scale
  for (id in names(polygons)) {
    polygon <- polygons[[id]]
    grid.path(unit(page_x(polygon$x), "inches"), unit(page_y(polygon$y), "inches"),
              id = polygon$ring_id, pathId = polygon$polygon_id, rule = "evenodd",
              gp = gpar(fill = fills[id], col = "#5F6366", lwd = 0.28, linejoin = "round"))
  }
  if (dc) {
    district <- polygons[["US-11"]]
    location_x <- page_x(mean(range(district$x)))
    location_y <- page_y(mean(range(district$y)))
    grid.lines(unit(location_x + c(0, 0.23), "inches"),
               unit(location_y + c(0, -0.12), "inches"), gp = gpar(col = ink, lwd = 0.45))
    grid.circle(unit(location_x + 0.23, "inches"), unit(location_y - 0.12, "inches"),
                r = unit(0.034, "inches"), gp = gpar(col = ink, fill = fills["US-11"], lwd = 0.5))
    label("DC", location_x + 0.29, page_height - location_y + 0.12, 7)
  }
}

draw_legend <- function(palette, ticks, x, y, width) {
  n <- length(palette)
  grid.rect(unit(x + width * (seq_len(n) - 0.5) / n, "inches"),
            unit(page_height - y, "inches"),
            width = unit(width / n + 0.001, "inches"), height = unit(0.073, "inches"),
            gp = gpar(fill = palette, col = NA))
  positions <- x + width * (ticks - min(ticks)) / diff(range(ticks))
  for (i in seq_along(ticks)) {
    label(ticks[i], positions[i], y + 0.119, 7.5, just = "centre")
  }
}

draw_row <- function(title, values, ids, ticks, colours, maps, y) {
  if (any(values < min(ticks) | values > max(ticks))) stop("Weather exceeds the colour scale")
  palette <- grDevices::colorRampPalette(colours, space = "Lab")(256)
  fills <- setNames(as.character(cut(values, breaks = seq(min(ticks), max(ticks), length.out = 257),
                                   labels = palette, include.lowest = TRUE)), ids)
  grid.lines(unit(c(0.18, 6.92), "inches"), unit(rep(page_height - y, 2), "inches"),
             gp = gpar(col = "#CACDCF", lwd = 0.6))
  label(title, 0.18, y + 0.20, 10, bold = TRUE)
  draw_legend(palette, ticks, x = 4.23, y = y + 0.145, width = 2.49)
  draw_map(maps$japan, fills, x = 0.24, y = y + 0.41, width = 2.14, height = 1.43)
  draw_map(maps$okinawa, fills, x = 0.18, y = y + 0.47, width = 1.24, height = 0.47)
  label("Okinawa", 0.80, y + 1.02, 7, just = "centre")
  draw_map(maps$contiguous, fills, x = 3.50, y = y + 0.43, width = 3.35, height = 1.39, dc = TRUE)
  draw_map(maps$alaska, fills, x = 2.45, y = y + 0.49, width = 1.09, height = 0.63)
  label("Alaska", 2.995, y + 1.18, 7, just = "centre")
  draw_map(maps$hawaii, fills, x = 2.54, y = y + 1.34, width = 0.91, height = 0.37)
  label("Hawaii", 2.995, y + 1.77, 7, just = "centre")
}

read_hhs_members <- function(file) {
  members <- read.csv(file, colClasses = "character")
  if (nrow(members) != 51L || anyDuplicated(members$state_id) ||
      !setequal(members$state_name, c(state.name, "District of Columbia"))) {
    stop("Expected all 50 US states and the District of Columbia in hhs_members.csv")
  }
  members
}

main <- function(args) {
  if (length(args) != 5L) {
    stop("Usage: Rscript paper/plot-weather-map.R WEATHER JAPAN_GEOJSON US_GEOJSON HHS_MEMBERS PDF")
  }
  if (!nzchar(Sys.which("ogr2ogr"))) stop("Install GDAL with the ogr2ogr executable")
  japan_ids <- sprintf("JP-%02d", seq_len(47))
  members <- read_hhs_members(args[4])
  variables <- c("temperature_c", "specific_humidity_g_kg", "precipitation_mm")
  weather <- read_weather(args[1], c(japan_ids, members$state_id), variables)

  japan <- japan_ids[japan_ids != "JP-47"]
  mainland <- members[!members$state_name %in% c("Alaska", "Hawaii"), ]
  maps <- list(
    japan = read_map(args[2], japan, japan, "shapeISO", japan_projection,
                     display_bounds = japan_display_bounds),
    okinawa = read_map(args[2], "JP-47", "JP-47", "shapeISO", japan_projection),
    contiguous = read_map(args[3], mainland$state_id, mainland$state_name, "shapeName", "EPSG:5070"),
    alaska = read_map(args[3], "US-02", "Alaska", "shapeName", "EPSG:3338"),
    hawaii = read_map(args[3], "US-15", "Hawaii", "shapeName",
                      hawaii_projection, display_bounds = hawaii_display_bounds)
  )

  grDevices::pdf(args[5], width = page_width, height = page_height,
                 title = "Weather across Japan and the United States, 2013 to 2017",
                 useDingbats = FALSE)
  on.exit(grDevices::dev.off())
  grid.newpage()
  label("Weather across Japan and the United States", 0.18, 0.23, 14, bold = TRUE)
  label("Means of population-weighted daily weather, 2013 to 2017", 0.18, 0.48, 9.5)
  label("Japan", 1.30, 0.77, 10, just = "centre", bold = TRUE)
  label("47 prefectures", 1.30, 0.945, 8, just = "centre")
  label("United States", 4.90, 0.77, 10, just = "centre", bold = TRUE)
  label("50 states and the District of Columbia", 4.90, 0.945, 8, just = "centre")

  draw_row("Mean temperature (°C)", weather$temperature_c, weather$weather_id, seq(0, 25, 5),
           c("#FFF4CC", "#FABA58", "#DA572E", "#802318"), maps, y = 1.09)
  draw_row("Mean specific humidity (g/kg)", weather$specific_humidity_g_kg, weather$weather_id,
           seq(4, 16, 2), c("#E7F6EB", "#9BD3B6", "#328F78", "#064B53"), maps, y = 2.99)
  draw_row("Mean daily rainfall (mm)", weather$precipitation_mm, weather$weather_id, seq(0, 8, 2),
           c("#F5EFF7", "#C3AFDD", "#8265AC", "#412268"), maps, y = 4.89)

  label("US surveillance is analysed in 10 regions of the US Department of Health and Human Services.",
        0.18, 6.88, 7.5)
  label("Map scales vary. The Japan and Hawaii views omit some outlying islands.", 0.18, 7.01, 7.5)
  label("Rainfall is ERA5 total precipitation, including the water equivalent of snow.",
        0.18, 7.14, 7.5)
  label("Weather generated using Copernicus Climate Change Service information (ERA5). Population weights from GHS-POP 2015 (R2023A).",
        0.18, 7.28, 7)
  label("Boundaries from geoBoundaries gbOpen v6.0.0. Japan © OpenStreetMap contributors (ODbL, openstreetmap.org/copyright).",
        0.18, 7.40, 7)
  label("US boundaries from the Census Bureau (public domain).", 0.18, 7.52, 7)
}

if (sys.nframe() == 0L) main(commandArgs(trailingOnly = TRUE))
