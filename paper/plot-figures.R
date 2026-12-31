# Draw the surveillance panels and, optionally, the saved pilot response.
args <- commandArgs(trailingOnly = TRUE)
if (!length(args) %in% c(3L, 4L)) {
    stop("Usage: Rscript paper/plot-figures.R OUTPUT_DIR M9_BUNDLE OUTBREAK_EXPORT_DIR [RESPONSE_CSV]")
}

output <- args[[1L]]
bundle <- args[[2L]]
outbreak_export <- args[[3L]]
dir.create(output, recursive = TRUE, showWarnings = FALSE)
period <- as.Date(c("2013-01-01", "2017-12-31"))
years <- seq(period[1], period[2], by = "year")

locations <- read.csv(file.path(bundle, "locations.csv"))
location_names <- setNames(locations$location_name, locations$location_id)
japan <- location_names[locations$country_code == "JP"]
us <- location_names[locations$country_code == "US"]
if (anyDuplicated(locations$location_id) || length(japan) != 47 || length(us) != 10) {
    stop("Expected 47 Japanese prefectures and ten US regions")
}

read_surveillance <- function(path) {
    columns <- c("location_id", "week_start", "week_end", "denominator", "count")
    rows <- read.csv(path)[columns]
    rows$week_start <- as.Date(rows$week_start)
    rows$week_end <- as.Date(rows$week_end)
    if (anyNA(rows[c("location_id", "week_start", "week_end")]) ||
        any(rows$week_end - rows$week_start != 6) ||
        anyDuplicated(rows[c("location_id", "week_end")]) ||
        !setequal(rows$location_id, names(location_names))) {
        stop("Expected unique seven-day surveillance weeks at all staged locations")
    }

    # Restrict the plots to complete weeks within the inclusive study period.
    rows <- rows[rows$week_start >= period[1] & rows$week_end <= period[2], ]
    rows$midpoint <- rows$week_start + 3L
    rows$value <- NA_real_
    valid <- !is.na(rows$count) & !is.na(rows$denominator) & rows$denominator > 0
    rows$value[valid] <- rows$count[valid] / rows$denominator[valid]
    is_us <- rows$location_id %in% names(us)
    rows$value[is_us] <- 100 * rows$value[is_us]
    if (!setequal(rows$location_id[valid], names(location_names))) {
        stop("Expected at least one observed week per location within the study period")
    }
    split(rows, rows$location_id)
}

start_surveillance_pdf <- function(path, nrows, columns, row_height = 1.52) {
    pdf(path, width = 6.65, height = 0.42 + row_height * nrows, pointsize = 11,
        useDingbats = FALSE)
    par(mfrow = c(nrows, columns), oma = c(0.35, 1.6, 0, 0),
        mar = c(2.1, 2.65, 1.9, 0.55), mgp = c(1.5, 0.35, 0),
        tcl = -0.23, xaxs = "i", yaxs = "i",
        cex = 1, col.axis = "#26343D", col.main = "#26343D")
}

draw_surveillance <- function(series, title, ticks, boundaries = NULL) {
    plot(series$midpoint, series$value, xlim = period, ylim = range(ticks),
         type = "n", axes = FALSE, ann = FALSE)
    abline(h = ticks, v = years, col = "#E3E8EC", lwd = 0.7)
    if (!is.null(boundaries)) abline(v = boundaries, col = "#6D7880", lty = 2, lwd = 0.7)
    axis.Date(1, at = years, format = "%Y", cex.axis = 0.70, col = "#8B969C")
    axis(2, at = ticks, las = 1, cex.axis = 0.79, col = "#8B969C")
    points(series$midpoint, series$value, col = "#165969", pch = 15, cex = 0.3)
    title(main = title, line = 0.52, cex.main = 0.95, adj = 0)
}

surveillance_ticks <- function(series) {
    values <- unlist(lapply(series, function(rows) rows$value), use.names = FALSE)
    if (all(is.na(values) | values == 0)) return(c(0, 1))
    pretty(c(0, values), n = 4)
}

plot_surveillance <- function(path, surveillance, locations, columns, panels_per_page,
                              label, common_ticks = NULL) {
    panels <- split(locations, (seq_along(locations) - 1L) %/% panels_per_page)
    nrows <- ceiling(length(panels[[1L]]) / columns)
    start_surveillance_pdf(path, nrows, columns)
    on.exit(dev.off())
    for (page in panels) {
        for (id in names(page)) {
            series <- surveillance[[id]]
            ticks <- if (is.null(common_ticks)) surveillance_ticks(list(series)) else common_ticks
            draw_surveillance(series, page[[id]], ticks)
        }
        for (unused in seq_len(nrows * columns - length(page))) plot.new()
        mtext(label, side = 2, line = 0.22, outer = TRUE, cex = 0.9)
    }
}

plot_examples <- function(path, surveillance, annual, peaks, japan_examples, us_examples) {
    start_surveillance_pdf(path, 2, 2, row_height = 1.22)
    on.exit(dev.off())
    # Fill each country column before moving to the next one.
    par(mfcol = c(2, 2), mar = c(1.8, 4.05, 1.62, 0.55), cex = 1)
    for (country in list(japan_examples, us_examples)) {
        is_us <- names(country)[1L] %in% names(us)
        label <- if (is_us) "PCR positivity (%)" else "Cases per sentinel site"
        ticks <- surveillance_ticks(surveillance[names(country)])
        for (id in names(country)) {
            seasons <- annual[annual$location_id == id, ]
            retained <- peaks[peaks$location_id == id, ]
            boundaries <- c(as.Date(seasons$season_start_date), max(as.Date(seasons$season_end_date)) + 1L)
            draw_surveillance(surveillance[[id]], country[[id]], ticks, boundaries)
            heights <- retained$smoothed_height * if (is_us) 100 else 1
            points(as.Date(retained$peak_date), heights, pch = 24, cex = 0.72,
                   bg = "white", col = "#171717", lwd = 0.8)
            mtext(label, side = 2, line = 2.18, cex = 0.78)
        }
    }
}

plot_response <- function(path, source) {
    daily <- read.csv(source)
    dates <- as.Date(daily$model_date)
    if (anyNA(dates) || any(dates < period[1] | dates > as.Date("2016-12-31")) ||
        any(daily$variant != "shared_neural")) {
        stop("Expected the saved shared neural response on 2013–2016 weather")
    }

    # Work on the log scale to average the fitted response over location-days.
    cells <- aggregate(
        log_reproduction_weather_contribution ~ temperature_bin + humidity_bin,
        data = transform(daily, temperature_bin = 2 * floor(temperature_c / 2),
                         humidity_bin = floor(specific_humidity_g_kg)),
        FUN = mean
    )
    limits <- log(c(0.2, 2))
    thresholds <- seq(limits[1], limits[2], length.out = 221)
    palette <- colorRampPalette(c("#174A78", "#F7F7F2", "#9D351E"))
    # Use a diverging scale with the neutral colour at a multiplier of one.
    below_one <- sum(head(thresholds, -1) < 0)
    above_one <- length(thresholds) - 1L - below_one
    colors <- c(palette(2L * below_one)[seq_len(below_one)],
                tail(palette(2L * above_one), above_one))
    cell_colors <- colors[findInterval(cells$log_reproduction_weather_contribution,
                                      thresholds, all.inside = TRUE)]

    pdf(path, width = 6.65, height = 3.8, pointsize = 11, useDingbats = FALSE)
    on.exit(dev.off())
    layout(matrix(c(1, 2), nrow = 1), widths = c(5.1, 1.55))
    par(mar = c(3.45, 4.15, 0.75, 0.65), mgp = c(2.15, 0.56, 0),
        tcl = -0.24, xaxs = "i", yaxs = "i", col.axis = "#26343D")
    xlim <- range(c(cells$temperature_bin, cells$temperature_bin + 2))
    ylim <- range(c(cells$humidity_bin, cells$humidity_bin + 1))
    plot(NA_real_, NA_real_, type = "n", xlim = xlim, ylim = ylim,
         xlab = expression("Temperature ("*degree*"C)"),
         ylab = "Specific humidity (g/kg)", bty = "l")
    rect(cells$temperature_bin, cells$humidity_bin, cells$temperature_bin + 2,
         cells$humidity_bin + 1, col = cell_colors, border = "white", lwd = 0.35)

    par(mar = c(3.8, 0.45, 2.5, 3.7), mgp = c(1.8, 0.42, 0), tcl = -0.2)
    plot(NA_real_, NA_real_, type = "n", xlim = c(0, 1), ylim = limits,
         axes = FALSE, ann = FALSE)
    rect(0, head(thresholds, -1), 1, tail(thresholds, -1),
         col = colors, border = NA)
    ticks <- c(0.2, 0.3, 0.5, 1, 1.5, 2)
    axis(4, at = log(ticks), labels = ticks, las = 1, cex.axis = 0.83)
    mtext("Climate\nmultiplier", side = 3, at = 0, adj = 0, line = 0.24, cex = 0.9)
}

surveillance <- read_surveillance(file.path(bundle, "weekly.csv"))
annual <- read.csv(file.path(outbreak_export, "annual-outbreaks.csv"))
peaks <- read.csv(file.path(outbreak_export, "peaks.csv"))
fukuoka <- annual[annual$location_id == "JP-40", ]
if (!setequal(fukuoka$year, 2013:2016) || nrow(fukuoka) != 4L ||
    anyNA(fukuoka$outbreak_count) || any(fukuoka$outbreak_count != 2L)) {
    stop("Expected exactly two qualifying outbreaks per seasonal year in Fukuoka")
}
plot_examples(file.path(output, "outbreak-surveillance.pdf"), surveillance, annual, peaks,
              japan[c("JP-40", "JP-47")], us[c("hhs8", "hhs9")])
plot_surveillance(file.path(output, "japan-surveillance.pdf"), surveillance, japan,
                  columns = 3, panels_per_page = 12, label = "Cases per sentinel site")
plot_surveillance(file.path(output, "us-surveillance.pdf"), surveillance, us,
                  columns = 2, panels_per_page = 10, label = "PCR positivity (%)",
                  common_ticks = surveillance_ticks(surveillance[names(us)]))
if (length(args) == 4L) {
    plot_response(file.path(output, "preliminary-climate-response.pdf"), args[[4L]])
}
