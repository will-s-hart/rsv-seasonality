# Draw the approved Figure 5 from prepared summaries or a synthetic example.
detection_labels <- c(
    monotonic = "Monotonic",
    moderate_nonmonotonic = "Moderate non-monotonic",
    flat = "No climate effect",
    monotonic_rainfall = "Monotonic + rainfall",
    japan_baseline_change = "Japan baseline change",
    temperature_humidity_interaction = "Temperature × humidity",
    warm_humid_peak = "Warm, humid peak",
    calendar = "Calendar seasonality",
    seasonal_reporting = "Seasonal reporting"
)

mock_inputs <- function() {
    fit <- data.frame(
        setting = c("Temperature and humidity", "With rainfall", "Japan baseline change"),
        gain = c(45, 37, 39), cutoff = c(31, 29, 32)
    )
    japan <- c(5, -8, 12, 3, 10, -2, 4, 15, 7)
    us <- c(3, -4, 1, -2, 3)
    geography <- data.frame(
        country = rep(c("JP", "US"), c(10, 6)),
        group = c("Japan", "Hokkaido", "Tohoku", "Kanto", "Chubu", "Kinki",
                  "Chugoku", "Shikoku", "Kyushu", "Okinawa",
                  "US", "HHS 1-2", "HHS 3-4", "HHS 5, 7", "HHS 6, 8", "HHS 9-10"),
        total = c(TRUE, rep(FALSE, 9), TRUE, rep(FALSE, 5)),
        gain = c(sum(japan), japan, sum(us), us)
    )
    weather <- seq(-1, 1, length.out = 41)
    climate <- data.frame(
        weather_index = seq_along(weather),
        temperature_c = 17 + 12 * weather,
        specific_humidity_g_kg = 10 + 6 * weather,
        without_rain = 0.91 + 0.30 * weather^2 + 0.03 * weather,
        with_rain = 0.93 + 0.23 * weather^2 - 0.02 * weather,
        japan_baseline_change = 1 - 0.19 * weather
    )
    climate[29:31, c("without_rain", "with_rain")] <- NA_real_
    alternatives <- data.frame(
        model = c("Lowest at intermediate conditions", "Linear climate effect",
                  "Linear with interaction", "Quadratic climate effect",
                  "Quadratic with interaction", "No climate or seasonality",
                  "Annual seasonality", "Annual and six-monthly, shared",
                  "Annual and six-monthly, local"),
        gain = c(30, -99, 11, 25, 33, -478, -252, -174, -51)
    )
    detected <- c(4, 79, 0, 4, 2, 9, 15, 2, NA)
    total <- c(100, 100, rep(20, 6), 100)
    intervals <- t(vapply(seq_along(detected), function(i) {
        if (is.na(detected[i])) return(c(NA_real_, NA_real_))
        binom.test(detected[i], total[i])$conf.int[1:2]
    }, numeric(2)))
    detection <- data.frame(
        scenario = names(detection_labels), detection_frequency = detected / total,
        lower_95 = intervals[, 1], upper_95 = intervals[, 2],
        possible_frequency_lower = c(rep(NA_real_, 8), 0.12),
        possible_frequency_upper = c(rep(NA_real_, 8), 0.27)
    )
    list(fit = fit, geography = geography, climate = climate,
         alternatives = alternatives, detection = detection)
}

read_summary <- function(directory, file, columns, numbers, optional_numbers = character()) {
    path <- file.path(directory, file)
    rows <- read.csv(path, na.strings = c("", "NA"))
    if (!all(columns %in% names(rows)) || !nrow(rows)) {
        stop(path, " requires at least one row and the columns ", paste(columns, collapse = ", "))
    }
    for (column in setdiff(optional_numbers, names(rows))) {
        rows[[column]] <- NA_real_
    }
    for (column in c(numbers, optional_numbers)) {
        values <- suppressWarnings(as.numeric(rows[[column]]))
        if (any(is.na(values) & !is.na(rows[[column]]))) {
            stop(path, " has a non-numeric value in ", column)
        }
        rows[[column]] <- values
    }
    rows[c(columns, optional_numbers)]
}

read_inputs <- function(directory) {
    frequency <- c("detection_frequency", "lower_95", "upper_95",
                   "possible_frequency_lower", "possible_frequency_upper")
    weather <- c("weather_index", "temperature_c", "specific_humidity_g_kg",
                 "without_rain", "with_rain")
    list(
        fit = read_summary(directory, "fit-gains.csv", c("setting", "gain", "cutoff"),
                           c("gain", "cutoff")),
        geography = read_summary(directory, "geographic-gains.csv",
                                 c("country", "group", "total", "gain"), "gain"),
        climate = read_summary(directory, "climate-effects.csv", weather, weather,
                               optional_numbers = "japan_baseline_change"),
        alternatives = read_summary(directory, "alternative-scores.csv", c("model", "gain"), "gain"),
        detection = read_summary(directory, "detection_summary.csv",
                                 c("scenario", frequency), frequency)
    )
}

ink <- "#26343D"
estimate <- "#165969"
reference <- "#676767"
grid <- "#E3E8EC"

score_ticks <- function(x) {
    finite <- x[is.finite(x)]
    if (!any(finite != 0)) return(c(-1, 0, 1))
    pretty(c(0, finite), n = 5)
}

panel <- function(heading, xlim, ylim, xlab, ylab = "") {
    plot(NA, xlim = xlim, ylim = ylim, xlab = xlab, ylab = ylab, axes = FALSE)
    mtext(heading, side = 3, line = 0.85, adj = 0,
          at = grconvertX(0.025, from = "nfc", to = "user"), font = 2,
          cex = 0.82, col = ink)
}

score_axis <- function(ticks) {
    abline(v = ticks, col = grid)
    abline(v = 0, col = reference, lwd = 0.8)
    axis(1, at = ticks)
}

score_points <- function(gain, y, ticks, pch, col) {
    points(gain, y, pch = pch, col = col)
    span <- diff(range(ticks))
    infinite <- is.infinite(gain)
    edge <- ifelse(gain[infinite] > 0, max(ticks), min(ticks))
    if (any(infinite)) {
        arrows(edge - 0.08 * span * sign(gain[infinite]), y[infinite], edge, y[infinite],
               length = 0.06, col = col)
    }
    unavailable <- is.na(gain)
    if (any(unavailable)) {
        text(max(ticks), y[unavailable], "Unavailable", adj = 1, col = reference, cex = 0.8)
    }
}

draw_fit <- function(rows) {
    y <- rev(seq_len(nrow(rows)))
    ticks <- score_ticks(c(rows$gain, rows$cutoff))
    par(mar = c(4.2, 9.8, 2.35, 0.75))
    panel("A   Fit gain", range(ticks), c(0.5, max(y) + 0.55),
          "Log-likelihood gain over monotonic")
    score_axis(ticks)
    axis(2, at = y, labels = rows$setting, tick = FALSE, las = 1)
    segments(rows$cutoff, y - 0.17, rows$cutoff, y + 0.17, col = reference, lwd = 1.5, lty = 2)
    score_points(rows$gain, y, ticks, 19, estimate)
    without_cutoff <- is.na(rows$cutoff)
    if (any(without_cutoff)) {
        text(max(ticks), y[without_cutoff] + 0.29, "Cutoff unavailable",
             adj = 1, col = reference, cex = 0.8)
    }
    mtext("Point = fitted gain     Dashed mark = simulation cutoff", side = 1,
          line = 3.0, cex = 0.62)
}

draw_geography <- function(rows) {
    if (anyNA(rows$total) || !is.logical(rows$total) ||
        !setequal(rows$country, c("JP", "US")) ||
        !identical(as.integer(table(rows$country[rows$total])), c(1L, 1L))) {
        stop("Geographic scores require JP and US rows and one TRUE total per country")
    }
    rows <- rows[order(rows$country, !rows$total), ]
    y <- rev(seq_len(nrow(rows))) + (rows$country == "JP") * 0.65
    ticks <- score_ticks(rows$gain)
    par(mar = c(4.2, 6.65, 2.35, 0.75))
    panel("B   Geographic prediction gain", range(ticks), c(0.5, max(y) + 0.55),
          "Log predictive score gain over monotonic")
    score_axis(ticks)
    for (total in c(FALSE, TRUE)) {
        selected <- rows$total == total
        axis(2, at = y[selected], labels = rows$group[selected], tick = FALSE, las = 1,
             font = if (total) 2 else 1)
        score_points(rows$gain[selected], y[selected], ticks,
                     if (total) 18 else 16, if (total) ink else estimate)
    }
    mtext("Diamonds show country totals", side = 1, line = 3.0, cex = 0.62)
}

draw_climate <- function(rows) {
    coordinates <- rows[c("weather_index", "temperature_c", "specific_humidity_g_kg")]
    effects <- c(without_rain = "Without rain", with_rain = "With rain",
                 japan_baseline_change = "Japan baseline change")
    colours <- c(estimate, ink, "#8D5034")
    line_types <- c(1, 2, 4)
    shown <- c(TRUE, TRUE, any(!is.na(rows$japan_baseline_change)))
    values <- unlist(rows[names(effects)[shown]], use.names = FALSE)
    if (nrow(rows) < 3 || any(!is.finite(as.matrix(coordinates))) ||
        anyDuplicated(rows$weather_index) || any(!is.finite(values[!is.na(values)])) ||
        any(values <= 0, na.rm = TRUE)) {
        stop("Climate effects require at least three distinct weather indices and positive multipliers")
    }
    rows <- rows[order(rows$weather_index), ]
    x <- rows$weather_index
    ticks <- unique(round(seq(1, length(x), length.out = 3)))
    labels <- sprintf("%g / %g", round(rows$temperature_c[ticks], 1),
                      round(rows$specific_humidity_g_kg[ticks], 1))
    y_ticks <- pretty(c(0.99, 1.01, values), n = 4)
    par(mar = c(4.2, 4.7, 2.35, 0.95))
    legend_space <- if (shown[3]) 0.25 else 0.12
    y_limits <- range(y_ticks) + c(0, legend_space * diff(range(y_ticks)))
    panel("C   Estimated climate response", range(x), y_limits,
          "Observed weather (°C / g/kg)", "Transmission multiplier")
    abline(h = y_ticks, col = grid)
    abline(h = 1, col = reference, lty = 3)
    axis(1, at = x[ticks], labels = labels)
    axis(2, at = y_ticks, las = 1)
    for (i in which(shown)) {
        lines(x, rows[[names(effects)[i]]], col = colours[i], lwd = 1.8, lty = line_types[i])
    }
    legend("top", effects[shown], ncol = 2, col = colours[shown], lty = line_types[shown],
           lwd = 1.8, bty = "n", cex = 0.78)
}

draw_detection <- function(rows) {
    if (anyNA(rows$scenario) || anyDuplicated(rows$scenario) ||
        !all(rows$scenario %in% names(detection_labels))) {
        stop("Detection summaries require unique recognised scenario names")
    }
    rows <- rows[order(match(rows$scenario, names(detection_labels))), ]
    y <- rev(seq_len(nrow(rows)))
    par(mar = c(4.2, 9.55, 2.35, 0.75))
    panel("D   Detection in simulations", c(0, 100), c(0.5, max(y) + 0.55),
          "Non-monotonic effect detected (%)")
    ticks <- seq(0, 100, by = 25)
    abline(v = ticks, col = grid)
    axis(1, at = ticks)
    axis(2, at = y, labels = detection_labels[rows$scenario], tick = FALSE, las = 1)
    targets <- match(c("monotonic", "moderate_nonmonotonic"), rows$scenario)
    segments(c(5, 80), y[targets] - 0.33, c(5, 80), y[targets] + 0.33,
             col = reference, lwd = 1.4, lty = 3)
    segments(100 * rows$lower_95, y, 100 * rows$upper_95, y, col = estimate, lwd = 1.4)
    points(100 * rows$detection_frequency, y, pch = 19, col = estimate)
    segments(100 * rows$possible_frequency_lower, y, 100 * rows$possible_frequency_upper, y,
             col = ink, lwd = 1.6, lty = 2)
    unavailable <- is.na(rows$detection_frequency) & is.na(rows$possible_frequency_lower)
    if (any(unavailable)) {
        text(100, y[unavailable], "Unavailable", adj = 1, col = reference, cex = 0.8)
    }
    mtext("95% interval   Dashed = bounds   Dotted = aim", side = 1,
          line = 3.0, cex = 0.62)
}

draw_alternatives <- function(rows) {
    columns <- split(seq_len(nrow(rows)), (seq_len(nrow(rows)) - 1L) %/% ceiling(nrow(rows) / 2))
    par(mar = c(0.3, 0.85, 1.6, 0.75))
    plot.new()
    plot.window(xlim = c(0, 1), ylim = c(0.5, max(lengths(columns)) + 0.8))
    title("Alternative models", adj = 0, line = 0.3, cex.main = 1.02, col.main = ink)
    mtext("Log-likelihood gain over monotonic", side = 3, line = 0.3, adj = 1, cex = 0.68)
    for (column in seq_along(columns)) {
        i <- columns[[column]]
        y <- max(lengths(columns)) - seq_along(i) + 1L
        labels <- formatC(rows$gain[i], digits = 1, format = "f", flag = "+")
        labels[is.na(rows$gain[i])] <- "Unavailable"
        text(0.02 + 0.50 * (column - 1), y, rows$model[i], adj = 0, cex = 0.91)
        text(0.47 + 0.50 * (column - 1), y, labels, adj = 1, cex = 0.91)
    }
}

plot_figure <- function(path, input, mock) {
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    pdf(path, width = 6.65, height = 7.2, pointsize = 9, useDingbats = FALSE)
    on.exit(dev.off())
    layout(matrix(c(1, 2, 3, 4, 5, 5), ncol = 2, byrow = TRUE),
           heights = c(1.22, 1, max(0.48, nrow(input$alternatives) * 0.053)))
    par(oma = c(0, 0, if (mock) 1.5 else 0, 0), mgp = c(1.9, 0.34, 0),
        tcl = -0.2, cex.axis = 0.86, col.axis = ink, col.lab = ink, col = ink)
    draw_fit(input$fit)
    draw_geography(input$geography)
    draw_climate(input$climate)
    draw_detection(input$detection)
    draw_alternatives(input$alternatives)
    if (mock) mtext("MOCK DATA", side = 3, line = 0.12, outer = TRUE, font = 2)
}

if (sys.nframe() == 0L) {
    args <- commandArgs(trailingOnly = TRUE)
    if (length(args) != 2L) {
        stop("Usage: Rscript paper/plot-figure-five.R OUTPUT.pdf INPUT_DIR|--mock")
    }
    mock <- identical(args[2], "--mock")
    inputs <- if (mock) mock_inputs() else read_inputs(args[2])
    plot_figure(args[1], inputs, mock)
}
