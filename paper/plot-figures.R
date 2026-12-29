# Draw the paper figures from in-window surveillance and a saved pilot response.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 3L) {
    stop("Usage: Rscript plot-figures.R OUTPUT_DIR RESPONSE_CSV SURVEILLANCE_CSV [...]")
}

output <- args[[1L]]
dir.create(output, recursive = TRUE, showWarnings = FALSE)
period <- as.Date(c("2013-01-01", "2017-12-31"))
years <- seq(period[1], period[2], by = "year")
prefectures <- c(
    "Hokkaido", "Aomori", "Iwate", "Miyagi", "Akita", "Yamagata", "Fukushima",
    "Ibaraki", "Tochigi", "Gunma", "Saitama", "Chiba", "Tokyo", "Kanagawa",
    "Niigata", "Toyama", "Ishikawa", "Fukui", "Yamanashi", "Nagano", "Gifu",
    "Shizuoka", "Aichi", "Mie", "Shiga", "Kyoto", "Osaka", "Hyogo", "Nara",
    "Wakayama", "Tottori", "Shimane", "Okayama", "Hiroshima", "Yamaguchi",
    "Tokushima", "Kagawa", "Ehime", "Kochi", "Fukuoka", "Saga", "Nagasaki",
    "Kumamoto", "Oita", "Miyazaki", "Kagoshima", "Okinawa"
)
japan <- setNames(prefectures, sprintf("JP-%02d", seq_along(prefectures)))
us <- setNames(paste("Region", 1:10), paste0("hhs", 1:10))

read_surveillance <- function(path) {
    columns <- c("location_id", "week_start", "week_end", "denominator", "count")
    rows <- read.csv(path)[columns]
    rows$week_start <- as.Date(rows$week_start)
    rows$week_end <- as.Date(rows$week_end)
    if (anyNA(rows[c("location_id", "week_start", "week_end")]) ||
        any(rows$week_start < period[1] | rows$week_end > period[2]) ||
        any(rows$week_end - rows$week_start != 6) ||
        any(!rows$location_id %in% c(names(japan), names(us)))) {
        stop("Expected seven-day weeks entirely within 2013–2017 at known locations")
    }
    rows
}

surveillance <- do.call(rbind, lapply(args[-c(1, 2)], read_surveillance))
if (anyDuplicated(surveillance[c("location_id", "week_end")])) {
    stop("Duplicate location and week")
}

plot_surveillance <- function(path, locations, is_us) {
    rows <- surveillance[surveillance$location_id %in% names(locations), ]
    rows$value <- rows$count
    if (is_us) {
        rows$value <- 100 * rows$count / rows$denominator
        rows$value[!is.finite(rows$value) | rows$denominator <= 0] <- NA_real_
    }
    available <- locations[names(locations) %in% rows$location_id[!is.na(rows$value)]]
    if (!length(available)) {
        stop("No surveillance to plot for ", path)
    }
    message(length(available), " of ", length(locations), " locations in ", path)
    missing <- locations[!names(locations) %in% names(available)]
    if (length(missing)) message("Awaiting data: ", paste(missing, collapse = ", "))

    columns <- if (is_us || length(available) <= 2) 2L else 3L
    panels_per_page <- if (is_us) 10L else 12L
    panels <- split(available, (seq_along(available) - 1L) %/% panels_per_page)
    nrows <- ceiling(length(panels[[1L]]) / columns)
    pdf(path, width = 6.65, height = 0.42 + 1.52 * nrows, pointsize = 11,
        useDingbats = FALSE)
    on.exit(dev.off())
    par(mfrow = c(nrows, columns), oma = c(0.35, 1.6, 0, 0),
        mar = c(2.1, 2.65, 1.9, 0.55), mgp = c(1.5, 0.35, 0),
        tcl = -0.23, xaxs = "i", yaxs = "i",
        cex = 1, col.axis = "#26343D", col.main = "#26343D")
    if (is_us) {
        common_limits <- range(pretty(c(0, rows$value), n = 4))
    }
    for (page in panels) {
        for (id in names(page)) {
            series <- rows[rows$location_id == id, ]
            # Complete the native week calendar so a missing week breaks the line.
            weeks <- seq(min(series$week_end), max(series$week_end), by = "week")
            values <- series$value[match(weeks, series$week_end)]
            limits <- if (is_us) common_limits else range(pretty(c(0, values), n = 3))
            if (limits[2] <= 0) limits <- c(0, 1)
            ticks <- pretty(limits, n = if (is_us) 4 else 3)
            plot(weeks, values, xlim = period, ylim = limits, type = "n",
                 axes = FALSE, ann = FALSE)
            abline(h = ticks, v = years, col = "#E3E8EC", lwd = 0.7)
            axis.Date(1, at = years, format = "%Y", cex.axis = 0.70, col = "#8B969C")
            axis(2, at = ticks, las = 1, cex.axis = 0.79, col = "#8B969C")
            lines(weeks, values, col = "#165969", lwd = 1.03)
            title(main = page[[id]], line = 0.52, cex.main = 0.95, adj = 0)
        }
        for (unused in seq_len(nrows * columns - length(page))) plot.new()
        label <- if (is_us) "PCR tests positive (%)" else "Weekly RSV case reports"
        mtext(label, side = 2, line = 0.22, outer = TRUE, cex = 0.9)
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

plot_surveillance(file.path(output, "japan-surveillance.pdf"), japan, FALSE)
plot_surveillance(file.path(output, "us-surveillance.pdf"), us, TRUE)
plot_response(file.path(output, "preliminary-climate-response.pdf"), args[[2L]])
