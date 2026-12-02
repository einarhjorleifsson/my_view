# Notebook 01's positions after the segmentation, with each position's trip and
# whether the trip was removed -------------------------------------------------
#
# Input:  the R_code clone's hackathon folder (its config.R, R/functions.R and
#         data), read only.
# Output: segments_file below, read by hackathon/01_ports_check.R and
#         01_trips_check.R.
#
# The notebook saves only the trips it keeps; its checks draw the positions in
# port and the trips removed as spurious too. So its chunks are run here as they
# are, from load to post-processing (option C, the case study's own harbours),
# in an R process of their own in the clone. Run once: `Rscript
# prepare/01_segments.R` (a few minutes). Drafted with AI assistance (Claude),
# 2026-12-02.

hackathon <- "~/stasi/em4ssf/R_code/hackathon"
segments_file <- "~/stasi/em4ssf/data/my_view/CS1_italy/segments_01.parquet"

x <- callr::r(function() {
  suppressMessages({
    source("config.R")
    source(file.path("R", "functions.R"))
  })
  df <- format_D21(load_raw_data(raw_file), data_source, tz = tz_data, case_study = case_study)
  harbours <- st_read(anchorage_file, quiet = TRUE)
  coastline_utm <- st_transform(read_sf(coastline_file), crs_utm)
  df <- prepare_data(df, lat_range = c(lat_min, lat_max), lon_range = c(lon_min, lon_max), coastline_utm = coastline_utm,
                     crs_wgs84 = crs_wgs84, crs_utm = crs_utm, speed_filter = speed_filter,
                     harbours_utm = st_transform(harbours, crs_utm))
  df_seg <- segment_trips(df, method = "C", anchorage_file = anchorage_file, crs_utm = crs_utm)
  df_pp <- postprocess_trips(df_seg, method = "C", coastline_utm = coastline_utm, crs_utm = crs_utm,
                             port_buffer = port_buffer, cum_dist = cum_dist)
  kept <- unique(remove_spurious_trips(df_pp, n_obs, dist_travelled, time_travelled)$trip_id)
  df_seg$trip_id <- df_pp$trip_id[match(df_seg$seq, df_pp$seq)]
  df_seg$removed <- !is.na(df_seg$trip_id) & !df_seg$trip_id %in% kept
  as.data.frame(df_seg[c("VESSEL_ID", "DATE_TIME", "LATITUDE", "LONGITUDE", "SPEED", "SPEED_device", "dist", "dt",
                         "seq", "in_port", "trip_id", "removed", intersect("INTERPOLATED", names(df_seg)))])
}, wd = path.expand(hackathon))

dir.create(dirname(path.expand(segments_file)), recursive = TRUE, showWarnings = FALSE)
duckdbfs::write_dataset(x, path.expand(segments_file))
message("Written: ", segments_file)
