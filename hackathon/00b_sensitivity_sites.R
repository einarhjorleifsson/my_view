# Notebook 00b (sensitivity of the anchorage sites), its chunks `compare-map`
# and `sens-map` on ogis -------------------------------------------------------
#
# Input:  comparison_methods.rds and sensitivity_oat.rds in the clone's
#         output/<case study>/sensitivity_anchorage/ (the runs notebook 00b
#         saved, each with its sites) and the case study's own harbours.
# Output: none written. The page, served on this computer (127.0.0.1:8841),
#         never bundled.
#
# The notebook draws two leaflet maps: the four base runs (two methods, with and
# without the hauling removal), a layer each; and every run of the one-at-a-time
# analysis as faint outlines by method, where a site that many runs find shows
# darker. Here they are one page:
#  - "The base runs": the four runs' sites, a colour a run, a run picked under
#    the layer's name;
#  - "Every run": every run's sites, faint, a colour a method, so the stacking
#    shows as in the notebook. What the notebook cannot do: the parameter varied
#    is picked under the layer's name, and then its value, so the reader steps
#    through, say, max_haul = 15 ... 180 and watches the sites move; a click on
#    a site gives its run's settings and counts;
#  - the case study's own harbours, outlined.
# The notebook's other figures (the tornado, the one-at-a-time lines, the 2-D
# grid, the diagnostics' histograms) are charts, not maps: they stay ggplot's.
#
# Run from my_view: `Rscript hackathon/00b_sensitivity_sites.R` serves until
# stopped; or source() it in R, then og_stop(). Drafted with AI assistance
# (Claude), 2026-12-01.

library(dplyr)
library(duckdbfs)
# ogis 2026.12.02.9, the version these pages were made with
# remotes::install_github("einarhjorleifsson/ogis@e0edc0b")
library(ogis)
# a share of the machine; times in UTC
duckdb_config(threads = 4, memory_limit = "5GB", TimeZone = "UTC")
suppressMessages(library(sf))
# config.R's anchorage_file
harbours_file <- "~/stasi/em4ssf/R_code/hackathon/data/anchorage/CS1_italy/potential_anchorage_sites_original.shp"
port <- 8841
# notebook 00b's output
sensitivity_dir <- "~/stasi/em4ssf/R_code/hackathon/output/CS1_italy/sensitivity_anchorage"
out <- function(f) file.path(sensitivity_dir, f)

# One row a site, with its run's label and settings
sites_of <- function(runs, keep) {
  runs$run <- seq_len(nrow(runs))
  do.call(rbind, lapply(which(vapply(runs$sites, nrow, 1L) > 0), function(i) {
    s <- st_sf(geometry = st_geometry(st_transform(runs$sites[[i]], 4326)))
    cbind(s, st_drop_geometry(as.data.frame(runs[i, keep])))
  }))
}
keep <- c("run", "method", "param", "label", "n_sites", "total_area_km2", "n_trips", "n_vessels")
cmp <- readRDS(out("comparison_methods.rds"))
cmp$label <- paste0(cmp$method, ifelse(cmp$remove_hauling, ", hauling removed", ", hauling kept"))
oat <- readRDS(out("sensitivity_oat.rds"))
base_sites <- sites_of(cmp, keep)
all_sites <- sites_of(oat, keep)
message(nrow(cmp), " base runs with ", nrow(base_sites), " sites; ", nrow(oat), " one-at-a-time runs with ", nrow(all_sites), " sites")

own <- sf::st_transform(sf::read_sf(harbours_file), 4326)
labels <- c(run = "Run", method = "Method", param = "Parameter varied", label = "Its value", n_sites = "Sites in the run",
            total_area_km2 = "Their area (km2)", n_trips = "Trips cut with them", n_vessels = "Vessels with a site")
m <-
  og_map(title = "CS1_italy - notebook 00b: the sites of every run",
         basemaps = og_basemaps("dark"),
         view = list(bounds = unname(st_bbox(all_sites))),
         sections = list(`The base runs` = list(open = TRUE), `Every run` = list(open = TRUE))) |>
  og_polygon(all_sites,
             colour = "#b8bec7",
             fill = method,
             palette = c(kmeans = "#1f77b4", hdbscan = "#ff7f0e"),
             opacity = 0.08,
             linewidth = 0.5,
             choose = c(param, label),
             labels = labels,
             hover = label,
             visible = FALSE,
             name = "Sites of every run",
             id = "every_run",
             section = "Every run",
             info = "The sites of each run of the one-at-a-time analysis, faint: where many runs agree the colour builds up. Pick a parameter, then step through its values.") |>
  og_polygon(base_sites,
             colour = "#e6e9ee",
             fill = label,
             palette = c("#1f77b4", "#aec7e8", "#ff7f0e", "#ffbb78"),
             opacity = 0.3,
             linewidth = 2,
             choose = label,
             labels = labels,
             hover = label,
             name = "Sites of the base runs",
             id = "base_runs",
             section = "The base runs",
             info = "The two methods at config.R's values, with and without the removal of hauling: the notebook's method comparison.")
if (!is.null(own)) {
  m <- m |> og_polygon(own,
                       colour = "#e41a1c",
                       fill = NA,
                       linewidth = 2,
                       popup = FALSE,
                       name = "Own harbour shapefile",
                       id = "own",
                       info = "The case study's own harbour polygons, the notebook's reference, outlined.")
}
og_serve(m,
         port = port,
         wait = !interactive())   # Rscript: serve until stopped
