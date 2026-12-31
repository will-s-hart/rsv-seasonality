# From the repository root: Rscript paper/plot-seasonal-weather.R BUNDLE RUN_DIR

recurring_ids <- c("JP-40", "JP-41", "JP-42", "JP-44", "JP-45", "JP-46", "JP-35")
comparison_ids <- c("JP-47", "JP-27", "JP-13", "hhs4", "hhs6")
region_ids <- c("hhs4", "hhs6")
weather_fields <- c("temperature_c", "specific_humidity_g_kg")
input_files <- c("locations.csv", "weather_daily.csv", "hhs_members.csv",
                 "state_population_daily.csv")

read_study_days <- function(data, id_column, ids, days, fields) {
  data <- data[data[[id_column]] %in% ids & data$date %in% days,
               c(id_column, "date", fields)]
  if (!setequal(data[[id_column]], ids) ||
      nrow(data) != length(ids) * length(days) ||
      anyDuplicated(data[c(id_column, "date")])) {
    stop("Expected one row per ", id_column, " and study day")
  }
  if (!all(vapply(data[fields], function(x) all(is.finite(x)), logical(1)))) {
    stop("Missing or invalid ", paste(fields, collapse = ", "))
  }
  data
}

region_weather <- function(states, population, members) {
  states <- merge(states, population, by = c("weather_id", "date"))
  states <- merge(states, members, by.x = "weather_id", by.y = "state_id")
  states[weather_fields] <- lapply(states[weather_fields], function(x) x * states$population)
  totals <- aggregate(states[c(weather_fields, "population")],
                      states[c("location_id", "date")], sum)
  totals[weather_fields] <- lapply(totals[weather_fields], function(x) x / totals$population)
  totals[c("location_id", "date", weather_fields)]
}

monthly_weather <- function(read_input, days) {
  ids <- c(recurring_ids, comparison_ids)
  locations <- read_input("locations.csv")
  locations <- locations[match(ids, locations$location_id), c("location_id", "location_name")]
  if (anyNA(locations) || anyDuplicated(locations$location_name)) {
    stop("Expected a name for each of the selected locations")
  }

  members <- read_input("hhs_members.csv")
  members <- members[members$location_id %in% region_ids, c("location_id", "state_id")]
  if (!setequal(members$location_id, region_ids) || anyDuplicated(members$state_id) ||
      anyNA(members$state_id)) {
    stop("Expected distinct state members for both HHS regions")
  }
  prefecture_ids <- setdiff(ids, region_ids)
  weather <- read_study_days(read_input("weather_daily.csv"), "weather_id",
                             c(prefecture_ids, members$state_id), days, weather_fields)
  population <- read_study_days(read_input("state_population_daily.csv"), "state_id",
                                members$state_id, days, "population")
  if (any(population$population <= 0)) stop("State populations must be positive")
  names(population)[1] <- "weather_id"

  prefectures <- weather[weather$weather_id %in% prefecture_ids, ]
  names(prefectures)[1] <- "location_id"
  states <- weather[weather$weather_id %in% members$state_id, ]
  daily <- rbind(prefectures, region_weather(states, population, members))
  daily$month <- as.integer(substr(daily$date, 6, 7))

  monthly <- aggregate(daily[weather_fields], daily[c("location_id", "month")], mean)
  monthly <- monthly[order(match(monthly$location_id, ids), monthly$month), ]
  monthly$location_name <- locations$location_name[match(monthly$location_id, ids)]
  monthly[c("location_id", "location_name", "month", weather_fields)]
}

plot_weather <- function(monthly, path) {
  grDevices::pdf(path, width = 7.1, height = 4.65, pointsize = 10,
                 title = "Seasonal temperature and specific humidity, 2013 to 2017",
                 useDingbats = FALSE, timestamp = FALSE)
  on.exit(grDevices::dev.off())
  layout(matrix(1:3), heights = c(1, 1.12, 0.34))
  ink <- "#23272B"
  band <- "#E4E6E8"
  colours <- c("#91385C", "#AD5310", "#3B4B63", "#106559", "#2A4F97")
  styles <- c("solid", "22", "dotted", "longdash", "dotdash")
  markers <- c(16, 17, 4, 15, 5)

  for (field in weather_fields) {
    temperature <- field == "temperature_c"
    title <- if (temperature) "Temperature (°C)" else "Specific humidity (g/kg)"
    par(mar = c(if (temperature) 0.7 else 2.05, 3.9, 0.4, 0.55),
        mgp = c(2.55, 0.55, 0), tcl = -0.22, col.axis = ink, col.lab = ink, xaxs = "i")
    values <- monthly[[field]]
    ticks <- pretty(range(values), n = 6)
    plot(NA_real_, xlim = c(0.65, 12.35), ylim = range(ticks),
         xlab = "", ylab = title, axes = FALSE)
    abline(h = ticks, col = "#ECEEEF", lwd = 0.7)
    range_by_month <- tapply(values[monthly$location_id %in% recurring_ids],
                            monthly$month[monthly$location_id %in% recurring_ids], range)
    bounds <- do.call(cbind, range_by_month)
    polygon(c(1:12, 12:1), c(bounds[1, ], rev(bounds[2, ])),
            col = band, border = NA)
    for (i in seq_along(comparison_ids)) {
      location <- monthly[monthly$location_id == comparison_ids[i], ]
      lines(location$month, location[[field]], col = colours[i], lty = styles[i], lwd = 1.1)
      points(location$month, location[[field]], col = colours[i], pch = markers[i], cex = 0.65)
    }
    axis(2, at = ticks, las = 1, lwd = 0, lwd.ticks = 0.6, cex.axis = 0.87)
    axis(1, at = 1:12, labels = if (temperature) FALSE else month.abb,
         lwd = 0.6, cex.axis = 0.87)
  }

  par(mar = rep(0, 4), xaxs = "i", yaxs = "i")
  plot.new()
  plot.window(xlim = c(0, 1), ylim = c(0, 1))
  rect(0.10, 0.64, 0.16, 0.89, col = band, border = NA)
  text(0.175, 0.765, "Range across seven prefectures with at least two outbreaks in most years",
       adj = 0, cex = 0.89, col = ink)
  key_x <- c(0.10, 0.263, 0.412, 0.553, 0.762)
  comparison_names <- monthly$location_name[match(comparison_ids, monthly$location_id)]
  segments(key_x, 0.30, key_x + 0.06, 0.30, lty = styles, col = colours, lwd = 1.1)
  points(key_x + 0.03, rep(0.30, length(key_x)), pch = markers, col = colours, cex = 0.65)
  text(key_x + 0.075, 0.30, comparison_names, adj = 0, cex = 0.89, col = ink)
}

write_run_record <- function(path, bundle, days, started) {
  # Carry forward the digests from the verified bundle, without rehashing it.
  manifest <- readLines(file.path(bundle, "manifest.toml"))
  digest_lines <- manifest[match(paste0('"', input_files, '"'), sub(" = .*", "", manifest))]
  if (anyNA(digest_lines)) stop("Bundle manifest is missing a weather input digest")
  timestamp <- function(time) format(time, "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  quote_toml <- function(x) encodeString(as.character(x), quote = '"')
  toml_array <- function(x) paste0("[", paste(quote_toml(x), collapse = ", "), "]")
  git_revision <- system2("git", c("rev-parse", "HEAD"), stdout = TRUE)
  git_changes <- system2("git", c("status", "--porcelain"), stdout = TRUE)
  writeLines(c(
    'data_kind = "empirical"',
    paste("code_revision =", quote_toml(git_revision)),
    paste("code_dirty =", tolower(length(git_changes) != 0L)),
    paste("r_version =", quote_toml(getRversion())),
    paste("started_utc =", quote_toml(timestamp(started))),
    paste("ended_utc =", quote_toml(timestamp(Sys.time()))),
    paste("bundle =", quote_toml(basename(normalizePath(bundle)))),
    paste("start_date =", quote_toml(days[1])),
    paste("end_date =", quote_toml(tail(days, 1))),
    paste("recurring_two_outbreak_ids =", toml_array(recurring_ids)),
    paste("comparison_ids =", toml_array(comparison_ids)),
    'region_aggregation = "Daily population-weighted mean of member-state weather"',
    'month_aggregation = "Mean over all study days in the calendar month"',
    'band = "Minimum and maximum prefecture means within each month and variable"',
    'outputs = ["seasonal-weather.pdf", "monthly-weather.csv"]',
    "", "[input_sha256]", digest_lines
  ), path)
}

main <- function(args) {
  if (length(args) != 2L) {
    stop("Usage: Rscript paper/plot-seasonal-weather.R BUNDLE RUN_DIR")
  }
  started <- Sys.time()
  bundle <- args[1]
  out <- args[2]
  days <- format(seq(as.Date("2013-01-01"), as.Date("2017-12-31"), by = "day"))
  read_input <- function(name) read.csv(file.path(bundle, name))
  monthly <- monthly_weather(read_input, days)

  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  write.csv(monthly, file.path(out, "monthly-weather.csv"), row.names = FALSE)
  plot_weather(monthly, file.path(out, "seasonal-weather.pdf"))
  write_run_record(file.path(out, "run.toml"), bundle, days, started)
}

if (sys.nframe() == 0L) main(commandArgs(trailingOnly = TRUE))
