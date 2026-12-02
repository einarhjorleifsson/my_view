# Notebook 02 (link raw and validated data), its Shiny app
# `check_validated_app()` on ogis ----------------------------------------------
#
# Input:  the clone's output/<case study>/EM4SSF_trips_validated_C.csv.gz
#         (notebook 02's trips with the validated labels linked), and the case
#         study's own harbours.
# Output: none written. The page, served on this computer (127.0.0.1:8844).
#
# The notebook's Shiny app shows a trip at a time: two maps one below the other,
# the positions coloured by the validated activity and by the validated gear,
# the speed over time, and a summary of the trip. Here it is one map and a time
# panel, on ogis's og_tracks():
#  - a vessel, then one of its trips (or any window of the series);
#  - the map's positions coloured by speed or by the validated activity (the
#    switch is under the layer's name);
#  - under the speed chart, lanes: the validated activity, the validated gear,
#    and the validated trip, so a label that falls where it should not (hauling
#    at speed, two gears in a trip, a validated trip over two of notebook 01's)
#    is seen against the speed without a second map;
#  - marks: the validated hauls notebook 02 turned to not fishing as too short
#    (`short_haul`).
#
# Run from my_view: `Rscript hackathon/02_validated_check.R` serves until
# stopped; or source() it in R, then og_stop(). Drafted with AI assistance
# (Claude), 2026-12-01.

library(dplyr)
library(duckdbfs)
# ogis 2026.12.02.9, the version these pages were made with
# remotes::install_github("einarhjorleifsson/ogis@e0edc0b")
library(ogis)
# a share of the machine; times in UTC
duckdb_config(threads = 4, memory_limit = "5GB", TimeZone = "UTC")
# config.R's anchorage_file
harbours_file <- "~/stasi/em4ssf/R_code/hackathon/data/anchorage/CS1_italy/potential_anchorage_sites_original.shp"
pings_file <- "~/stasi/em4ssf/R_code/hackathon/output/CS1_italy/EM4SSF_trips_validated_C.csv.gz"
port <- 8844

val <- open_dataset(pings_file, format = "csv", parser_options = list(nullstr = "NA")) |>
  transmute(VESSEL_ID = as.character(VESSEL_ID), DATE_TIME, LONGITUDE, LATITUDE, SPEED = round(SPEED, 2),
            SPEED_device = round(SPEED_device, 2), trip_id,
            validated_activity = coalesce(ACTIVITY, "no validated label"), GEAR, TRIP_ID_validated,
            short_haul = if_else(short_haul, "validated haul too short", NA_character_))

m <-
  og_tracks(data = val,
            title = "CS1_italy - notebook 02: the validated labels on the trips",
            speed = c("SPEED", "SPEED_device"),
            activity = "validated_activity",
            trip = "trip_id",
            lanes = c(`validated gear` = "GEAR", `validated trip` = "TRIP_ID_validated"),
            marks = c(`short haul` = "short_haul"),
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
             info = "The case study's harbour polygons.")
og_serve(m,
         port = port,
         wait = !interactive())   # Rscript: serve until stopped
