# Notebook 04's soak matching: the hauling events with their matched setting,
# and the settings' positions --------------------------------------------------
#
# Input:  the R_code clone's hackathon folder (its config.R, R/functions.R) and
#         notebook 03's saved positions.
# Output: events_file and settings_file below, read by
#         hackathon/04_soak_pairs.R.
#
# The notebook saves neither the settings' positions nor the pairs, so its soak
# matching is run here as it is, with config.R's settings, in an R process of
# its own in the clone. Run once: `Rscript prepare/04_soak.R` (a few minutes).
# Drafted with AI assistance (Claude), 2026-12-02.

hackathon <- "~/stasi/em4ssf/R_code/hackathon"
events_file <- "~/stasi/em4ssf/data/my_view/CS1_italy/soak_events_04.parquet"
settings_file <- "~/stasi/em4ssf/data/my_view/CS1_italy/soak_settings_04.parquet"

x <- callr::r(function() {
  suppressMessages({
    source("config.R")
    source(file.path("R", "functions.R"))
  })
  fish_ops <- read_csv(file.path(output_dir, "EM4SSF_fishing_operations.csv.gz"), show_col_types = FALSE)
  soak <- suppressMessages(estimate_soak_time(fish_ops, crs_utm, tz = tz_local, width_buffer = width_buffer,
    time_frame_fishing = time_frame_fishing, overlap_threshold = overlap_threshold, min_soak_time = min_soak_time,
    min_haul_points = min_haul_points, time_interval = t_interp * 60))
  keep <- function(d) { d <- as.data.frame(d); d[vapply(d, function(v) is.atomic(v) && !is.list(v), TRUE)] }
  st <- keep(soak$settings)
  list(events = keep(soak$events),
       settings = st[intersect(c("VESSEL_ID", "DATE_TIME", "trip_id", "hauling_id", "setting_id", "intersection_id"), names(st))])
}, wd = path.expand(hackathon))

dir.create(dirname(path.expand(events_file)), recursive = TRUE, showWarnings = FALSE)
duckdbfs::write_dataset(x$events, path.expand(events_file))
duckdbfs::write_dataset(x$settings, path.expand(settings_file))
message("Written: ", events_file, ", ", settings_file)
