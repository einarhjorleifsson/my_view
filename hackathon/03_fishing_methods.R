# Notebook 03 (infer fishing operations), its chunk `maps` on ogis: the methods'
# labels on any trip -----------------------------------------------------------
#
# Input:  the clone's output/<case study>/EM4SSF_fishing_operations.csv.gz
#         (notebook 03's interpolated positions with each method's label,
#         `fishing_<method>`, the validated labels and the method chosen).
# Output: none written. The page, served on this computer (127.0.0.1:8845).
#
# The notebook draws four random trips as a grid of small maps, a column a
# method, fishing in red. Here it is any trip, on ogis's og_tracks():
#  - a vessel, then one of its trips; the map's positions coloured by speed or
#    by the chosen method's label;
#  - under the speed chart a lane a method (the fixed threshold, the two
#    mixtures, EMbC, and with labels the learned threshold and the random
#    forest) and the validated labels, one above the other on the same clock, so
#    where the methods part is read along the trip and against the speed;
#  - the validated labels held against the random forest's and against the fixed
#    threshold's: the positions the two give differently are marked on the chart
#    and the map, a row each.
# The notebook's other figures (the mixture's curves, the importance, the
# scores, the agreement's tiles) are charts, not maps: they stay ggplot's.
#
# Run from my_view: `Rscript hackathon/03_fishing_methods.R` serves until
# stopped; or source() it in R, then og_stop(). Drafted with AI assistance
# (Claude), 2026-12-01.

library(dplyr)
library(duckdbfs)
# ogis 2026.12.02.9, the version these pages were made with
# remotes::install_github("einarhjorleifsson/ogis@e0edc0b")
library(ogis)
# a share of the machine; times in UTC
duckdb_config(threads = 4, memory_limit = "5GB", TimeZone = "UTC")
load_spatial()
port <- 8845

pings_file <- "~/stasi/em4ssf/R_code/hackathon/output/CS1_italy/EM4SSF_fishing_operations.csv.gz"

fo <- open_dataset(pings_file, format = "csv", parser_options = list(nullstr = "NA")) |>
  # config.R's crs_utm
  mutate(g = ST_Transform(ST_Point(x_utm, y_utm), "EPSG:32633", "EPSG:4326", TRUE),
         LONGITUDE = ST_X(g), LATITUDE = ST_Y(g))
methods <- sub("^fishing_", "", grep("^fishing_", colnames(fo), value = TRUE))
has_labels <- "ACTIVITY_L1" %in% colnames(fo)
pings <- fo |>
  mutate(VESSEL_ID = as.character(VESSEL_ID), SPEED = round(SPEED, 2),
         validated = if (has_labels) case_when(ACTIVITY_L1 == "Fishing" ~ "fishing", ACTIVITY_L1 == "Not_fishing" ~ "not_fishing") else NA_character_) |>
  select(VESSEL_ID, DATE_TIME, LONGITUDE, LATITUDE, SPEED, trip_id, chosen = fishing, method_used, validated, all_of(paste0("fishing_", methods))) |>
  compute(name = "fo_pings")
used <- pull(distinct(pings, method_used))
message("Methods: ", paste(methods, collapse = ", "), "; chosen: ", paste(used, collapse = ", "))

lanes <- stats::setNames(paste0("fishing_", methods), methods)
pairs <- if (has_labels) Filter(Negate(is.null), list(
  if ("rf" %in% methods) c(validated = "validated", `random forest` = "fishing_rf"),
  if ("threshold" %in% methods) c(validated = "validated", threshold = "fishing_threshold")))
m <-
  og_tracks(data = pings,
            title = paste0("CS1_italy - notebook 03: the methods' labels (chosen: ", paste(used, collapse = ", "), ")"),
            speed = "SPEED",
            activity = "chosen",
            trip = "trip_id",
            lanes = c(lanes, if (has_labels) c(validated = "validated")),
            compare = if (length(pairs)) pairs,
            effort = FALSE,
            speed_unit = "kn",
            time_label = "UTC")
og_serve(m,
         port = port,
         wait = !interactive())   # Rscript: serve until stopped
