# Notebook 01 (individual trips), its chunk `check-ports` on ogis: every
# position, in port or at sea --------------------------------------------------
#
# Input:  notebook 01's saved positions (EM4SSF_trips_C.csv.gz in the clone's
#         output/<case study>/), and the case study's own harbours.
# Output: none written. The page, served on this computer (127.0.0.1:8842).
#
# The notebook's leaflet map shows the positions in port (red) and at sea
# (black) over the harbour polygons, one position a 10 m cell and 20,000 at most
# "to keep the map light". Here it is every position, as vector tiles, so
# nothing is sampled away: a harbour polygon that is too small shows as red
# spilling into black at its edge, a missing one as a black clump at the shore.
# A vessel is picked under the layer's name, and a click on a position gives its
# vessel, time, speeds and trip.
#
# Run from my_view: `Rscript hackathon/01_ports_check.R` serves until stopped;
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
# notebook 01's output
trips_file <- "~/stasi/em4ssf/R_code/hackathon/output/CS1_italy/EM4SSF_trips_C.csv.gz"
port <- 8842

seg <- open_dataset(trips_file, format = "csv", parser_options = list(nullstr = "NA")) |>
  transmute(vessel = as.character(as.integer(VESSEL_ID)), time = DATE_TIME, lon = LONGITUDE, lat = LATITUDE,
            place = if_else(in_port, "In port", "At sea"), speed_kn = round(SPEED, 2), device_kn = round(SPEED_device, 2), trip_id) |>
  compute(name = "seg")
own <- sf::st_transform(sf::read_sf(harbours_file), 4326)

m <-
  og_map(seg,
         title = "CS1_italy - notebook 01: positions in port and at sea",
         basemaps = og_basemaps("dark"),
         view = list(bounds = unname(sf::st_bbox(sf::st_buffer(own, 3000)))),
         sections = list(Positions = list(open = TRUE))) |>
  og_polygon(own,
             colour = "#ffd400",
             fill = "#ffd400",
             opacity = 0.2,
             linewidth = 2,
             popup = FALSE,
             name = "Harbours",
             id = "harbours",
             info = "The harbour polygons option C cuts the trips with (config.R's anchorage_file).") |>
  og_point(colour = place,
           palette = c(`In port` = "#ff6b5b", `At sea` = "#5f6873"),
           size = c(2, 7),
           maxzoom = 18,
           choose = c(vessel, place),
           popup = c(vessel, time, place, speed_kn, device_kn, trip_id),
           labels = c(vessel = "Vessel", time = "Time (UTC)", place = "Segmentation", speed_kn = "Speed from positions (kn)",
                      device_kn = "Device speed (kn)", trip_id = "Trip"),
           name = "Positions",
           id = "positions",
           section = "Positions",
           info = "Every position after notebook 01's preparation and segmentation: in port (inside a harbour polygon) or at sea.")
og_serve(m,
         port = port,
         wait = !interactive())   # Rscript: serve until stopped
