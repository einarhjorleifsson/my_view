# Notebook 03 (infer fishing operations): the trips by a speed threshold,
# fishing or not, one at a time ------------------------------------------------
#
# Input:  the clone's output/<case study>/EM4SSF_fishing_operations.csv.gz
#         (notebook 03's interpolated positions; it needs no validated data: the
#         fixed threshold is one of the methods without labels).
# Output: none written. The page, served on this computer (127.0.0.1:8847).
#
# Asked on R_code's issues: after setting a speed threshold, see the trips as
# fishing or not fishing, as notebook 02's app shows the validated labels. Here,
# on ogis's og_tracks():
#  - a vessel, then one of its trips (the arrows step to the next), or any
#    window of the series;
#  - a band on the map under the stretches that are fishing at the threshold;
#    the positions on top by speed, or, with Colour by under Pings, by fishing
#    or not;
#  - under the speed chart, that label as a lane, and a lane each for the
#    thresholds either side (2 to 4 kn in steps of half a knot), so what half a
#    knot more or less would do to this trip is read at once, against the speed.
# The threshold: with none given, config.R's, as notebook 03 applied it
# (`fishing_threshold`, its lone labels smoothed). With one given, `Rscript
# hackathon/03_threshold_check.R 2.5`, the positions slower than it, not
# smoothed. The neighbouring lanes are never smoothed.
#
# Run from my_view: `Rscript hackathon/03_threshold_check.R [knots]` serves
# until stopped; or set `threshold` and source() it in R, then og_stop().
# Drafted with AI assistance (Claude), 2026-12-01.

library(dplyr)
library(duckdbfs)
# ogis 2026.12.02.9, the version these pages were made with
# remotes::install_github("einarhjorleifsson/ogis@e0edc0b")
library(ogis)
# a share of the machine; times in UTC
duckdb_config(threads = 4, memory_limit = "5GB", TimeZone = "UTC")
load_spatial()
port <- 8847
arg <- suppressWarnings(as.numeric(commandArgs(trailingOnly = TRUE)[1]))
if (!exists("threshold")) threshold <- if (is.na(arg)) NULL else arg
around <- seq(2, 4, by = 0.5)

pings_file <- "~/stasi/em4ssf/R_code/hackathon/output/CS1_italy/EM4SSF_fishing_operations.csv.gz"

fo <- open_dataset(pings_file, format = "csv", parser_options = list(nullstr = "NA")) |>
  # config.R's crs_utm
  mutate(g = ST_Transform(ST_Point(x_utm, y_utm), "EPSG:32633", "EPSG:4326", TRUE),
         LONGITUDE = ST_X(g), LATITUDE = ST_Y(g))
pings <- fo |>
  transmute(VESSEL_ID = as.character(VESSEL_ID), DATE_TIME, LONGITUDE, LATITUDE, SPEED = round(SPEED, 2), trip_id,
            notebook = fishing_threshold)
for (x in around) {
  nm <- paste0("kn_", x)
  pings <- pings |> mutate(!!nm := if_else(SPEED < !!x, "fishing", "not_fishing"))
}
pings <- pings |>
  mutate(classified = if (is.null(threshold)) notebook else if_else(SPEED < !!threshold, "fishing", "not_fishing")) |>
  compute(name = "thr_pings")
what <- if (is.null(threshold)) "config.R's threshold, as notebook 03 applied it" else paste0("under ", threshold, " kn")
share <- pings |> summarise(p = mean(if_else(classified == "fishing", 1, 0), na.rm = TRUE)) |> pull(p)
message(sprintf("Fishing = %s: %.1f %% of the positions", what, 100 * share))

lanes <- stats::setNames(paste0("kn_", around), paste0("< ", around, " kn"))
m <-
  og_tracks(data = pings,
            title = paste0("CS1_italy - notebook 03: fishing = ", what),
            speed = "SPEED",
            activity = "classified",
            trip = "trip_id",
            lanes = lanes,
            effort = FALSE,
            speed_unit = "kn",
            time_label = "UTC")
og_serve(m,
         port = port,
         wait = !interactive())   # Rscript: serve until stopped
