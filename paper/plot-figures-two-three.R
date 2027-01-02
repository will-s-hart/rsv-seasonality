# Figures 2 and 3 use precomputed climate, surveillance and outbreak summaries.
args <- commandArgs(trailingOnly = TRUE)
three_only <- length(args) > 0L && args[1] == "--figure-three-only"
if (three_only && length(args) == 7L) {
  summary_dir <- args[2]
  figure_dir <- args[3]
  figure_three_location <- args[4]
  figure_three_year <- as.integer(args[5])
  source_label <- args[6]
  fitted_label <- args[7]
} else if (!three_only && length(args) == 7L) {
  summary_dir <- args[1]
  figure_dir <- args[2]
  figure_two_locations <- args[3:4]
  figure_three_location <- args[5]
  figure_three_year <- as.integer(args[6])
  source_label <- args[7]
  fitted_label <- "Shared network"
} else {
  stop(paste(
    "Usage: Rscript paper/plot-figures-two-three.R SUMMARY_DIR FIGURE_DIR FIG2_JAPAN FIG2_US",
    "FIG3_LOCATION FIG3_YEAR LABEL\n   or: Rscript paper/plot-figures-two-three.R",
    "--figure-three-only SUMMARY_DIR FIGURE_DIR LOCATION YEAR LABEL FITTED_MODEL_LABEL"
  ))
}
dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)

read_summary <- function(name) {
  read.csv(file.path(summary_dir, paste0(name, ".csv")), na.strings = c("", "NA"))
}
weekly <- read_summary("weekly")
has_generating_mean <- "generating" %in% weekly$scenario
report_label <- if (has_generating_mean) "Simulated reports" else "Reported surveillance"
daily <- read_summary("daily")
annual <- read_summary("annual")
peaks <- read_summary("peaks")
locations <- read_summary("locations")
location_name <- function(id) {
  name <- locations$location_name[match(id, locations$location_id)]
  if (is.na(name)) stop("Unknown location ", id)
  name
}
weekly$date <- as.Date(weekly$date)
daily$date <- as.Date(daily$date)
annual$start_date <- as.Date(annual$start_date)
annual$end_date <- as.Date(annual$end_date)
for (column in c("date", "lower_date", "upper_date")) {
  peaks[[column]] <- as.Date(peaks[[column]])
}

scenarios <- data.frame(
  scenario = c("fitted", "no_climate", "monotonic", "capped", "fixed_susceptibility", "generating"),
  label = c(fitted_label, "No climate effect", "Monotonic effect",
            "Hot, humid rise removed", "Fixed susceptibility", "Generating mean"),
  colour = c("#172e43", "#8a5223", "#397575", "#893a57", "#5a6c32", "#858585"),
  line = c(1, 2, 5, 4, 3, 6),
  stringsAsFactors = FALSE
)
panel_letter <- function(letter, adj = -0.14) {
  mtext(letter, side = 3, line = 0.65, adj = adj, font = 2, cex = 0.95)
}
country_scale <- function(code) {
  if (code == "JP") {
    list(multiplier = 1, label = "Cases per sentinel site")
  } else if (code == "US") {
    list(multiplier = 100, label = "PCR positivity (%)")
  } else {
    stop("Unknown surveillance country")
  }
}
new_pdf <- function(filename, width, height) {
  pdf(file.path(figure_dir, filename), width = width, height = height,
      family = "Helvetica", useDingbats = FALSE, pointsize = 10)
  par(oma = c(1.5, 0, 1.9, 0), las = 1, bty = "l", mgp = c(2.15, 0.52, 0), tcl = -0.23)
}
# Use separate runs for missing values and dates. Break both lines and intervals.
draw_series <- function(x, y, lo, hi, colour, lty, gap) {
  order <- order(x)
  x <- x[order]
  y <- y[order]
  lo <- lo[order]
  hi <- hi[order]
  segment <- cumsum(c(TRUE, diff(as.numeric(x)) > gap))
  for (indices in split(seq_along(x), segment)) {
    xx <- x[indices]
    finite <- is.finite(lo[indices]) & is.finite(hi[indices])
    band_runs <- split(seq_along(indices), cumsum(!finite))
    for (run in band_runs) {
      run <- run[finite[run]]
      if (length(run) > 1L) {
        jj <- indices[run]
        polygon(c(xx[run], rev(xx[run])), c(lo[jj], rev(hi[jj])),
                border = NA, col = adjustcolor(colour, alpha.f = 0.15))
      }
    }
    lines(xx, y[indices], col = colour, lty = lty, lwd = 1.3)
  }
}

if (!three_only) local({
climate <- read_summary("climate")
humidity <- read_summary("humidity-contrasts")
climate_series <- unique(climate$series)
stopifnot(length(climate_series) >= 1L, "Shared network" %in% climate_series,
          all(is.finite(climate$multiplier) & climate$multiplier > 0))
comparison <- setdiff(climate_series, "Shared network")
# The synthetic example has a generating surface. A supplied monotonic surface
# can take its place. Other series enter the humidity comparison.
surface_names <- c("Shared network", head(comparison, 1))
colour_limit <- log(1.35)
climate_colours <- colorRampPalette(c("#e1f0fa", "#a1a6a7", "#91441d"))(101)
colour_index <- function(x) {
  clipped <- pmax(-colour_limit, pmin(x, colour_limit))
  as.integer(1 + round(100 * (clipped + colour_limit) / (2 * colour_limit)))
}
climate_map <- function(series, letter, legend = FALSE) {
  d <- climate[climate$series == series, ]
  xlim <- range(climate$temperature_c) + c(0, 2)
  ylim <- range(climate$humidity_g_kg) + c(0, 1)
  plot(NA, xlim = xlim, ylim = ylim, xlab = expression(Temperature~(degree*C)),
       ylab = "Specific humidity (g/kg)", main = series, cex.main = 1)
  rect(d$temperature_c, d$humidity_g_kg, d$temperature_c + 2, d$humidity_g_kg + 1,
       col = climate_colours[colour_index(log(d$multiplier))], border = NA)
  box(bty = "l")
  panel_letter(letter)
  if (legend) {
    ticks <- exp(c(-colour_limit, 0, colour_limit))
    xpos <- seq(xlim[1], xlim[1] + 0.32 * diff(xlim), length.out = 102)
    ypos <- ylim[2] - c(0.9, 0.26) * diff(ylim) / 10
    rect(head(xpos, -1), ypos[1], tail(xpos, -1), ypos[2],
         border = NA, col = climate_colours)
    captions <- format(round(ticks, 2), nsmall = 2)
    captions[c(1, 3)] <- paste0(c("<", ">"), captions[c(1, 3)])
    text(xpos[c(1, 51, 102)], ypos[1] - 0.04 * diff(ylim), captions, cex = 0.72)
  }
}
humidity_contrasts <- function() {
  d <- humidity
  temperatures <- sort(unique(d$temperature_c))
  series <- unique(d$series)
  colours <- c("#39769c", "#474747", "#a45d36")[match(temperatures, c(5, 15, 25))]
  symbols <- c(16, 15, 17)[match(temperatures, c(5, 15, 25))]
  if (!nrow(d)) {
    plot.new()
    text(0.5, 0.5, "No humidity increment meets the recurring weather rule")
    panel_letter("C", adj = -0.055)
    return(invisible())
  }
  line_types <- rep(c(1, 2, 4, 3, 5, 6), length.out = length(series))
  x <- (d$lower_humidity_g_kg + d$upper_humidity_g_kg) / 2
  plot(NA, xlim = range(x) + c(-0.5, 0.5),
       ylim = range(c(0, d$change_percent, d$lower, d$upper), finite = TRUE),
       xlab = "Specific humidity at increment midpoint (g/kg)",
       ylab = "Change per 1 g/kg (%)")
  abline(h = 0, col = "grey78", lty = 3)
  for (i in seq_along(temperatures)) {
    for (j in seq_along(series)) {
      keep <- d$temperature_c == temperatures[i] & d$series == series[j]
      z <- d[keep, ]
      if (!nrow(z)) next
      draw_series(x[keep], z$change_percent, z$lower, z$upper,
                  colours[i], line_types[j], 1)
      symbol <- if (series[j] == "Generating effect") c(1, 0, 2)[match(temperatures[i], c(5, 15, 25))] else symbols[i]
      points(x[keep], z$change_percent, pch = symbol, cex = 0.67, col = colours[i])
    }
  }
  panel_letter("C", adj = -0.055)
  legend("topleft", inset = c(0, -0.12), xpd = NA, horiz = TRUE, cex = 0.76,
         bty = "n", col = colours, pch = symbols, legend = paste0(temperatures, " \u00b0C"))
  legend("topright", inset = c(0, -0.12), xpd = NA, cex = 0.76,
         bty = "n", lty = line_types, pch = ifelse(series == "Generating effect", 1, 16),
         legend = series)
}
surveillance_panel <- function(location, letter, expected_country) {
  d <- weekly[weekly$location_id == location & weekly$scenario %in% c("reported", "fitted", "generating"), ]
  country <- unique(d$country_code)
  stopifnot(identical(country, expected_country))
  units <- country_scale(country)
  m <- units$multiplier
  plot(NA, xlim = range(weekly$date), ylim = c(0, max(m * c(d$activity, d$upper), na.rm = TRUE)),
       xaxt = "n", xlab = "Reporting week", ylab = units$label, main = location_name(location), cex.main = 1)
  years <- as.Date(paste0(2013:2017, "-01-01"))
  axis.Date(1, at = years, format = "%Y")
  points(activity * m ~ date, d[d$scenario == "reported", ], pch = 16, cex = 0.37, col = "#878787")
  for (scenario in c("generating", "fitted")) {
    z <- d[d$scenario == scenario, ]
    style <- scenarios[scenarios$scenario == scenario, ]
    if (nrow(z)) {
      draw_series(z$date, z$activity * m, z$lower * m, z$upper * m, style$colour, style$line, 7)
    }
  }
  panel_letter(letter)
}

new_pdf("figure-two.pdf", width = 7.6, height = 8.4)
par(oma = c(3.8, 0, 1.9, 0))
layout(matrix(c(1, 2, 3, 3, 4, 5), byrow = TRUE, ncol = 2), heights = c(1.05, 0.94, 1))
par(mar = c(3.4, 4.7, 2, 1.0))
climate_map(surface_names[1], "A", legend = TRUE)
if (length(surface_names) == 2L) climate_map(surface_names[2], "B", legend = TRUE) else plot.new()
humidity_contrasts()
surveillance_panel(figure_two_locations[1], "D", "JP")
surveillance_panel(figure_two_locations[2], "E", "US")
mtext(source_label, side = 3, outer = TRUE, line = 0.42, font = 2)
legend_series <- c("fitted", if (has_generating_mean) "generating")
legend_numbers <- match(legend_series, scenarios$scenario)
par(fig = c(0, 1, 0, 0.09), new = TRUE, mar = c(0, 0, 0, 0), oma = rep(0, 4))
plot.new()
legend("center", legend = c(report_label, scenarios$label[legend_numbers]),
       col = c("#878787", scenarios$colour[legend_numbers]),
       pch = c(16, rep(NA, length(legend_numbers))), lty = c(NA, scenarios$line[legend_numbers]),
       horiz = TRUE, bty = "n", cex = 0.82, x.intersp = 0.7)
invisible(dev.off())
})

season <- annual[annual$location_id == figure_three_location &
                   annual$year == figure_three_year, ]
stopifnot(nrow(season) > 0L, sum(is.na(season$start_date)) == 0L,
          length(unique(season$start_date)) == 1L, length(unique(season$end_date)) == 1L)
dates <- c(season$start_date[1], season$end_date[1])
between <- function(date) date >= dates[1] & date <= dates[2]
d <- daily[daily$location_id == figure_three_location & between(daily$date), ]
w <- weekly[weekly$location_id == figure_three_location & between(weekly$date), ]
p <- peaks[peaks$location_id == figure_three_location & peaks$year == figure_three_year, ]
available_scenarios <- c(d$scenario, intersect("generating", w$scenario))
options <- scenarios[scenarios$scenario %in% available_scenarios, ]
stopifnot("fitted" %in% options$scenario)
ticks <- seq(as.Date(format(dates[1], "%Y-%m-01")), dates[2], by = "2 months")
ticks <- ticks[between(ticks)]

mechanism_panel <- function(data, value, bounds, letter, label, threshold = NULL, scale = 1) {
  d <- data[data$scenario %in% c(options$scenario, "reported"), ]
  ylim <- range(unlist(d[c(value, bounds)]) * scale, threshold, finite = TRUE)
  if ("reported" %in% d$scenario) ylim[1] <- 0
  plot(NA, xlim = dates, ylim = ylim, xaxt = "n", xlab = "", ylab = label)
  abline(v = ticks, lty = 1, col = "grey91")
  if (!is.null(threshold)) abline(h = threshold, lty = 3, col = "grey55")
  for (i in rev(seq_len(nrow(options)))) {
    style <- options[i, ]
    z <- d[d$scenario == style$scenario, ]
    if (!nrow(z)) next
    draw_series(z$date, z[[value]] * scale, z[[bounds[1]]] * scale, z[[bounds[2]]] * scale,
                style$colour, style$line, if (value == "activity") 7 else 1)
  }
  points(d$date[d$scenario == "reported"], d[[value]][d$scenario == "reported"] * scale,
         pch = 16, col = "#878787", cex = 0.55)
  panel_letter(letter)
}
timing_panel <- function() {
  timing_options <- options[order(options$scenario != "generating"), ]
  modes <- c("reported", timing_options$scenario)
  labels <- c(report_label, timing_options$label)
  colours <- c("#878787", timing_options$colour)
  summary <- season[match(modes, season$scenario), ]
  y <- rev(seq_along(modes))
  p <- p[p$scenario %in% modes, ]
  peak_slots <- max(1L, p$peak_number)
  offsets <- if (peak_slots == 1L) 0 else seq(0.30, -0.30, length.out = peak_slots)
  y_peak <- y[match(p$scenario, modes)] + offsets[p$peak_number]
  title <- ifelse(is.na(summary$count), "unavailable", summary$count)
  bounds <- !is.na(summary$lower) & !is.na(summary$upper)
  title[bounds] <- paste0(summary$count[bounds], " [", summary$lower[bounds], ", ", summary$upper[bounds], "]")
  plot(NA, xlim = dates, ylim = range(y) + c(-0.45, 0.45),
       xlab = "Peak week (chronological order down each row)", ylab = "", xaxt = "n", yaxt = "n")
  abline(v = ticks, col = "grey91")
  axis.Date(1, at = ticks, format = "%b %y")
  axis(2, at = y, labels = labels, tick = FALSE, cex.axis = 0.93, las = 1,
       mgp = c(2, 0.25, 0))
  axis(4, at = y, labels = title, tick = FALSE, cex.axis = 0.83, las = 1)
  has_interval <- !is.na(p$lower_date) & !is.na(p$upper_date)
  spread <- has_interval & p$lower_date < p$upper_date
  col <- colours[match(p$scenario, modes)]
  segments(p$lower_date[spread], y_peak[spread], p$upper_date[spread], y_peak[spread],
           col = col[spread], lwd = 2)
  single_date <- has_interval & p$lower_date == p$upper_date
  points(p$lower_date[single_date], y_peak[single_date], pch = 1, col = col[single_date], cex = 1.25)
  points(p$date, y_peak, pch = 16, col = col, cex = 0.8)
  mtext("Outbreaks", side = 4, line = 4.2, cex = 0.81, las = 0)
  panel_letter("D")
}

units <- country_scale(unique(season$country_code))
new_pdf("figure-three.pdf", width = 7.6, height = 7.5)
par(oma = c(4.4, 0, 1.9, 0))
layout(matrix(1:4, ncol = 1), heights = c(1, 1, 1, 1.26))
par(mar = c(0.5, 10.6, 1.25, 6.0))
mechanism_panel(d, "effective_r", c("r_lower", "r_upper"), "A", expression(Effective~italic(R)), 1)
mechanism_panel(d, "susceptible", c("s_lower", "s_upper"), "B", "Susceptible proportion")
mechanism_panel(w, "activity", c("lower", "upper"), "C", units$label, scale = units$multiplier)
par(mar = c(3.6, 10.6, 1.25, 6.0))
timing_panel()
mtext(paste(source_label, paste0(location_name(figure_three_location),
      ", season starting ", figure_three_year), sep = "   |   "),
      side = 3, outer = TRUE, line = 0.45, font = 2)
par(fig = c(0, 1, 0, 0.095), new = TRUE, mar = rep(0, 4), oma = rep(0, 4))
plot.new()
legend("center", legend = c(report_label, options$label),
       col = c("#878787", options$colour), lty = c(NA, options$line),
       pch = c(16, rep(NA, nrow(options))), bty = "n", ncol = 2, cex = 0.84)
invisible(dev.off())
