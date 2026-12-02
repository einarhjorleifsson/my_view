# Notebook 00 (anchorage sites), its chunk `check-map` on ogis: the sites found,
# the own harbours, and the evidence -------------------------------------------
#
# Input:  the clone's data/anchorage/<case study>/ (the sites of the cluster
#         analysis, by method, and the case study's own harbours) and its raw
#         tracking file, read where they are.
# Output: none written. The page, served on this computer (127.0.0.1:8840),
#         never bundled.
#
# The notebook's map: the cluster analysis's sites in red over the case study's
# own harbour polygons in yellow, on satellite or OpenStreetMap, to decide by
# eye which sites to keep. Here the same two layers on the same two base maps,
# and one the notebook has no room for: every slow position of the raw file
# (under config.R's `speed_filter_port`, 2 kn), not a sample, coloured by
# vessel. They are what a cluster is made of, so a site can be judged against
# the positions under it, and a cluster of slow positions with no site over it
# is seen too. A vessel is picked under the layer's name (one, several, or all).
#
# Run from my_view: `Rscript hackathon/00_anchorage_sites.R` serves until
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
port <- 8840
speed_filter_port <- 2   # config.R's, knots

# config.R's raw_file
raw_file <- "~/stasi/em4ssf/R_code/hackathon/data/raw_tracking/CS1_italy/final_input_dataset_complete_15102024_fixed.csv.gz"

slow <- open_dataset(raw_file, format = "csv", parser_options = list(nullstr = "NA")) |>
  transmute(vessel = as.character(device_ID), lon = as.numeric(longitude), lat = as.numeric(latitude), speed_kn = as.numeric(speed)) |>
  filter(speed_kn < speed_filter_port, !is.na(lon), !is.na(lat))
message(format(pull(count(slow), n), big.mark = ","), " raw positions under ", speed_filter_port, " kn")

own <- sf::st_transform(sf::read_sf(harbours_file), 4326)
# notebook 00's sites, where it saved them
sites_files <- c(hdbscan = "~/stasi/em4ssf/R_code/hackathon/data/anchorage/CS1_italy/potential_anchorage_sites_cluster_hdbscan.shp",
                 kmeans = "~/stasi/em4ssf/R_code/hackathon/data/anchorage/CS1_italy/potential_anchorage_sites_cluster_kmeans.shp")
sites <- lapply(sites_files[file.exists(path.expand(sites_files))], function(f) sf::st_transform(sf::read_sf(f), 4326))
box <- sf::st_bbox(do.call(c, lapply(c(sites, list(own)), sf::st_geometry)))

m <-
  og_map(slow,
         title = "CS1_italy - notebook 00: anchorage sites",
         basemaps = og_basemaps("dark"),
         view = list(bounds = unname(box[c("xmin", "ymin", "xmax", "ymax")])),
         sections = list(Sites = list(open = TRUE), Evidence = list(open = TRUE))) |>
  og_point(colour = vessel,
           size = c(2, 6),
           choose = vessel,
           popup = c(vessel, speed_kn),
           labels = c(vessel = "Vessel (device)", speed_kn = "Device speed (kn)"),
           name = paste0("Raw positions under ", speed_filter_port, " kn"),
           id = "slow",
           section = "Evidence",
           info = "Every position of the raw file slower than config.R's speed_filter_port, coloured by vessel: what the cluster analysis starts from (before its distance-to-land and run-length rules).")
if (!is.null(sites$hdbscan)) {
  m <- m |> og_polygon(sites$hdbscan,
                       colour = "#e41a1c",
                       fill = "#e41a1c",
                       opacity = 0.3,
                       linewidth = 2,
                       hover = site_id,
                       name = "Sites of notebook 00 (hdbscan)",
                       id = "sites_hdbscan",
                       section = "Sites",
                       info = "The sites the cluster analysis found with HDBSCAN, as notebook 00 saved them. A click gives the run's settings.")
}
if (!is.null(sites$kmeans)) {
  m <- m |> og_polygon(sites$kmeans,
                       colour = "#ff7f00",
                       fill = "#ff7f00",
                       opacity = 0.3,
                       linewidth = 2,
                       hover = site_id,
                       name = "Sites of notebook 00 (kmeans)",
                       id = "sites_kmeans",
                       section = "Sites",
                       info = "The sites the cluster analysis found with k-means, as notebook 00 saved them. A click gives the run's settings.")
}
if (!is.null(own)) {
  m <- m |> og_polygon(own,
                       colour = "#ffd400",
                       fill = NA,
                       linewidth = 2,
                       popup = FALSE,
                       name = "Own harbour shapefile",
                       id = "own",
                       section = "Sites",
                       info = "The case study's own harbour polygons (config.R's anchorage_file), outlined.")
}
og_serve(m,
         port = port,
         wait = !interactive())   # Rscript: serve until stopped
