# Notebook 01 (individual trips), its Shiny app `check_trips_app()` and its
# spurious-trip maps on ogis ---------------------------------------------------
#
# Input:  notebook 01's positions after its segmentation, with each position's
#         trip and whether the trip was removed as spurious, made by
#         prepare/01_segments.R; the case study's own harbours.
# Output: none written. The page, served on this computer (127.0.0.1:8843).
#
# The notebook checks its trips three ways: a ggplot and a leaflet map of the
# trips removed as spurious, and a Shiny app that shows a trip at a time with
# the positions before and after it, coloured by a chosen value, with the speed
# over time and the long gaps marked. Shiny needs a live R session and does not
# run when the notebook is knitted. Here one page does the three, on ogis's
# og_tracks():
#  - a vessel is chosen in the panel under the map, then one of its trips, or
#    any window of its whole series: the positions in port before and after a
#    trip are there by widening the window, not a fixed ten;
#  - the chart shows the speed from the positions and the device's speed; the
#    lane under it, the segmentation (a trip kept, a trip removed as spurious,
#    in port);
#  - marks on the chart and the map: a gap of more than 30 minutes before the
#    position (the app's `gap` flag), and the positions the case study
#    interpolated;
#  - the map draws the window's track and positions, coloured by speed or by the
#    segmentation; the harbours under them.
# The app's other flags (short, long, far from a harbour, multi-day, a short
# stop in port) are lists of trips to look at: notebook 01 writes them
# (output/<case study>/flagged_trips/), and a flagged trip is found here by its
# id.
#
# Run from my_view: `Rscript hackathon/01_trips_check.R` serves until stopped;
# or source() it in R, then og_stop(). Drafted with AI assistance (Claude),
# 2026-12-01.

library(dplyr)
library(duckdbfs)
# ogis 2026.12.02.9, the version these pages were made with
# remotes::install_github("einarhjorleifsson/ogis@e0edc0b")
library(ogis)
# a share of the machine; times in UTC
duckdb_config(threads = 4, memory_limit = "5GB", TimeZone = "UTC")
# config.R's anchorage_file
harbours_file <- "~/stasi/em4ssf/R_code/hackathon/data/anchorage/CS1_italy/potential_anchorage_sites_original.shp"
# made by prepare/01_segments.R
segments_file <- "~/stasi/em4ssf/data/my_view/CS1_italy/segments_01.parquet"
port <- 8843
max_gap_min <- 30   # the app's starting value

seg <- open_dataset(segments_file) |>
  transmute(VESSEL_ID = as.character(as.integer(VESSEL_ID)), DATE_TIME, LONGITUDE, LATITUDE,
            SPEED = round(SPEED, 2), SPEED_device = round(SPEED_device, 2), trip_id,
            segment = case_when(in_port ~ "in port", removed ~ "trip removed as spurious", TRUE ~ "trip kept"),
            gap = if_else(dt > max_gap_min * 60, paste0("gap over ", max_gap_min, " min"), NA_character_),
            interpolated = if_else(INTERPOLATED, "interpolated", NA_character_)) |>
  compute(name = "seg")

m <-
  og_tracks(data = seg,
            title = "CS1_italy - notebook 01: the trips, one at a time",
            speed = c("SPEED", "SPEED_device"),
            activity = "segment",
            trip = "trip_id",
            marks = c(gap = "gap", interpolated = "interpolated"),
            effort = FALSE,
            speed_unit = "kn",
            time_label = "UTC") |>
  og_polygon(sf::st_transform(sf::read_sf(harbours_file), 4326),
             colour = "#ffd400",
             fill = "#ffd400",
             opacity = 0.2,
             linewidth = 2,
             popup = FALSE,
             name = "Harbours",
             id = "harbours",
             info = "The harbour polygons option C cuts the trips with.")
og_serve(m,
         port = port,
         wait = !interactive())   # Rscript: serve until stopped
