# Notebook 04 (soak time), its plot of one matched pair on ogis: any hauling
# event with the setting matched to it -----------------------------------------
#
# Input:  in the clone's output/<case study>/, EM4SSF_fishing_operations.csv.gz
#         (notebook 03's positions) and EM4SSF_soak_time.csv (notebook 04's
#         hauling events, each with its matched setting's mean time).
# Output: none written. The page, served on this computer (127.0.0.1:8846).
#
# The notebook draws one pair, the first: the hauling in red, the setting
# matched to it in blue, the two trips' tracks in grey. Here it is every pair,
# one at a time:
#  - a vessel is chosen under the map, then a pair (the list's label: the haul's
#    start, its soak in hours, the trip the setting was on). The window then
#    runs from the setting's mean time (or its position, if earlier) to the
#    haul's last position, so the map shows what the vessel did between laying
#    the gear and lifting it;
#  - positions: hauling with a setting matched yellow, hauling with none orange
#    (the events with no soak), the rest grey. Notebook 04 saves a setting by
#    its mean time only, not its positions, so a matched setting is the one
#    position nearest that time on its trip, in pink; a click gives the event,
#    its soak and its setting's trip;
#  - under the speed chart, the same as a lane, so a setting matched at a speed
#    or an hour that does not look like setting stands out;
#  - "Whole span" gives the vessel's whole series: where it hauls with no
#    setting found.
# The notebook's two histograms (soak time, hauling length) are charts, not
# maps: they stay ggplot's.
#
# Run from my_view: `Rscript hackathon/04_soak_pairs.R` serves until stopped; or
# source() it in R, then og_stop(). Drafted with AI assistance (Claude),
# 2026-12-01.

library(dplyr)
library(duckdbfs)
# ogis 2026.12.02.9, the version these pages were made with
# remotes::install_github("einarhjorleifsson/ogis@e0edc0b")
library(ogis)
# a share of the machine; times in UTC
duckdb_config(threads = 4, memory_limit = "5GB", TimeZone = "UTC")
load_spatial()
port <- 8846

pings_file <- "~/stasi/em4ssf/R_code/hackathon/output/CS1_italy/EM4SSF_fishing_operations.csv.gz"
# notebook 04's hauling events, each with its matched setting's mean time
events_file <- "~/stasi/em4ssf/R_code/hackathon/output/CS1_italy/EM4SSF_soak_time.csv"

fo <- open_dataset(pings_file, format = "csv", parser_options = list(nullstr = "NA")) |>
  # config.R's crs_utm
  mutate(g = ST_Transform(ST_Point(x_utm, y_utm), "EPSG:32633", "EPSG:4326", TRUE),
         LONGITUDE = ST_X(g), LATITUDE = ST_Y(g), DATE_TIME = as.POSIXct(DATE_TIME))
ev <- open_dataset(events_file, format = "csv", parser_options = list(nullstr = "NA")) |>
  mutate(start = as.POSIXct(start), end = as.POSIXct(end), setting_time = as.POSIXct(setting_time))

# A matched setting is saved by its mean time only (setting_time), not by its
# positions: it is drawn as the position nearest that time on the setting's
# trip
set_pos <- ev |>
  filter(!is.na(setting_time)) |>
  select(VESSEL_ID, setting_trip_id, setting_time, hauling_id) |>
  inner_join(fo |> select(VESSEL_ID, setting_trip_id = trip_id, DATE_TIME), by = c("VESSEL_ID", "setting_trip_id")) |>
  mutate(d = abs(dbplyr::sql("epoch(DATE_TIME) - epoch(setting_time)"))) |>
  group_by(hauling_id) |>
  filter(d == min(d)) |>
  ungroup() |>
  select(VESSEL_ID, DATE_TIME, hauling_id) |>
  compute()
set_first <- set_pos |> group_by(hauling_id) |> summarise(set_first = min(DATE_TIME), .groups = "drop")
set_pos <- set_pos |> group_by(VESSEL_ID, DATE_TIME) |> summarise(set_for = min(hauling_id), .groups = "drop")

# Each position's role: in a hauling event (with or without a setting), the
# position nearest a matched setting's time, or neither
pings <- fo |>
  mutate(haul_trip = if_else(fishing == "fishing", trip_id, NA)) |>
  left_join(ev |> select(VESSEL_ID, haul_trip = trip_id, start, end, hauling_id, soak_time_h, setting_trip_id),
            by = join_by(VESSEL_ID, haul_trip, between(DATE_TIME, start, end))) |>
  left_join(set_pos, by = c("VESSEL_ID", "DATE_TIME")) |>
  transmute(vid = as.character(VESSEL_ID), time = DATE_TIME, lon = LONGITUDE, lat = LATITUDE, speed_kn = round(SPEED, 2),
            trip_id, hauling_id, soak_h = round(soak_time_h, 1), setting_trip_id, set_for,
            role = case_when(!is.na(hauling_id) & !is.na(soak_time_h) ~ "hauling, setting matched",
                             !is.na(hauling_id) ~ "hauling, no setting matched",
                             !is.na(set_for) ~ "setting matched to a haul",
                             .default = "other")) |>
  compute()
pairs <- ev |>
  filter(!is.na(soak_time_h)) |>
  left_join(set_first, by = "hauling_id") |>
  group_by(VESSEL_ID, hauling_id) |>
  # the window opens at the setting's mean time, or at its position if earlier
  summarise(t0 = min(pmin(setting_time, set_first, na.rm = TRUE)), t1 = max(end), haul_start = min(start), soak_h = max(soak_time_h),
            setting_trip = max(setting_trip_id), trip_id = max(trip_id), .groups = "drop") |>
  mutate(vid = as.character(as.integer(VESSEL_ID))) |>
  arrange(vid, haul_start) |>
  collect()
pairs$label <- sprintf("haul %s, soak %.1f h (set on trip %s, hauled on %s)", format(pairs$haul_start, "%Y-%m-%d %H:%M", tz = "UTC"),
                       pairs$soak_h, pairs$setting_trip, pairs$trip_id)
print(count(pings, role) |> collect())
n <- ev |> summarise(events = n(), matched = sum(as.integer(!is.na(soak_time_h)))) |> collect()
message(sprintf("%s hauling events, %s with a setting matched", format(n$events, big.mark = ","), format(n$matched, big.mark = ",")))

# the roles' colours (light and warm on the dark map): a matched haul yellow, a
# haul with no setting orange, a matched setting pink, the rest grey
pal <- c(`hauling, setting matched` = "#FBD54A", `hauling, no setting matched` = "#F3771F", `setting matched to a haul` = "#F08ACB",
         other = "#8B93A1")
# og_tracks()' colours, for a page built layer by layer: the speed pale yellow
# (slow) to purple (fast), a band's teal (a haul)
speed_pal <- c("#FCFFA4", "#FBD54A", "#FAA51A", "#F3771F", "#E2543B", "#C73D63", "#A12F7E", "#7F2A8C", "#6B2A9A")
band_pal <- c(hauling = "#1F7A99")

# A band under each run of hauling positions, a wide see-through line under the
# points
runs <- pings |>
  transmute(vid, time, lon, lat, band = if_else(!is.na(hauling_id), "hauling", NA_character_)) |>
  dbplyr::window_order(vid, time) |>
  group_by(vid) |>
  mutate(new = if_else(coalesce(band, "") != coalesce(lag(band), ""), 1L, 0L)) |>
  mutate(run = cumsum(new)) |>
  ungroup() |>
  filter(!is.na(band)) |>
  compute()

box <- pings |> summarise(x0 = min(lon), y0 = min(lat), x1 = max(lon), y1 = max(lat)) |> collect()
m <-
  og_map(pings,
         title = "CS1_italy - notebook 04: a haul and the setting matched to it",
         basemaps = og_basemaps("dark"),
         view = list(bounds = c(box$x0, box$y0, box$x1, box$y1))) |>
  og_path(runs,
          group = c(vid, run),
          time = time,
          max_gap_s = 3600,
          colour = band,
          palette = band_pal,
          opacity = 0.7,
          popup = FALSE,
          name = "Hauling (bands)",
          id = "band",
          info = "A band under each stretch of hauling positions; the points on top keep their own colour.",
          "line-width" = list("interpolate", list("linear"), list("zoom"), 9, 4, 13, 12, 16, 22)) |>
  og_path(group = vid,
          time = time,
          colour = "#ffffff",
          linewidth = 0.6,
          name = "Track",
          id = "track",
          visible = FALSE,
          info = "Every position in its vessel's order. Off when the page opens: the time panel draws the window's track.") |>
  og_point(colour = c(speed_kn, role),
           palette = list(speed_kn = speed_pal, role = pal),
           size = c(6, 16),
           maxzoom = 20,
           units = c(speed_kn = "kn"),
           popup = c(vid, time, role, speed_kn, trip_id, hauling_id, soak_h, setting_trip_id, set_for),
           labels = c(vid = "Vessel", time = "Time (UTC)", role = "In notebook 04", speed_kn = "Speed (kn)", trip_id = "Trip",
                      hauling_id = "Hauling event", soak_h = "Its soak (h)", setting_trip_id = "Its setting's trip",
                      set_for = "Nearest a setting's mean time, matched to the haul"),
           name = "Positions",
           id = "pings",
           info = "Notebook 03's positions by what notebook 04 made of them: a hauling event with a setting matched (yellow) or with none (orange), the position nearest a matched setting's mean time (pink), the rest grey.") |>
  og_time("speed_kn",
          lanes = list(`notebook 04` = "role"),
          lane_palette = pal,
          span = list(pair = list(data = pairs, start = "t0", end = "t1", label = "label")),
          follow = "window",
          dots = FALSE,
          time_label = "UTC")
og_serve(m,
         port = port,
         wait = !interactive())   # Rscript: serve until stopped
