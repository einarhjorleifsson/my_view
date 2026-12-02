# my_view

The plots of the EM4SSF hackathon's notebooks (`R_code/hackathon/*.Rmd`),
drawn with [ogis](https://github.com/einarhjorleifsson/ogis): one or two
scripts a notebook. A script reads the notebook's own tables, so its page
shows what the notebook's leaflet, ggplot or Shiny chunk shows, and what
that chunk has no room for.

Drafted with AI assistance (Claude), 2026-12-01; each page was opened once
in a browser, none yet reviewed by a person.

## Setup

- R with `ogis` (2026.12.02.9 or later), `duckdbfs`, `dplyr`, `sf` and
  `callr`, and the packages `R_code/hackathon` itself needs.
- The `R_code` clone beside this folder, its notebooks knitted. Each
  script names the files it reads at its top: change a path there for
  another place or another case study.
- Two tables the notebooks make and do not save are made once by the
  scripts in `prepare/`, which run the notebooks' own code as it is in
  the clone: `Rscript prepare/01_segments.R` (for the two notebook 01
  pages) and `Rscript prepare/04_soak.R` (for the soak page, a few
  minutes). Run them again after the notebooks are knitted again.
- Run a page from this folder: `Rscript hackathon/<script>.R` serves it
  until stopped; or `source()` it in R, then `og_stop()`.

Each script is plain: the libraries, the files' paths, the files read
with `duckdbfs::open_dataset()` and shaped with dplyr, then the ogis map.
Nothing is sourced, and nothing is written in `R_code`.

## The scripts

- `00_anchorage_sites.R` (port 8840): notebook 00's map of the cluster
  sites over the own harbours; under them every slow raw position, by
  vessel, which is what a site is made of.
- `00b_sensitivity_sites.R` (8841): notebook 00b's two maps in one. The
  four base runs, and all runs of the one-at-a-time analysis, stepped
  through by parameter and value.
- `01_ports_check.R` (8842): notebook 01's positions in port and at sea,
  all of them, not a sample of 20,000.
- `01_trips_check.R` (8843): notebook 01's Shiny trip check and its maps
  of the trips removed as spurious: a vessel, a trip at a time, the speed
  over time, the gaps marked.
- `02_validated_check.R` (8844): notebook 02's Shiny check of the
  validated labels: activity, gear and validated trip as lanes under the
  speed.
- `03_fishing_methods.R` (8845): notebook 03's grid of four random trips
  becomes any trip, a lane a method, and the positions where a method and
  the validated labels differ marked.
- `03_threshold_check.R` (8847): the trips as fishing or not at a speed
  threshold, one at a time, with a lane each for 2 to 4 kn beside it;
  `Rscript hackathon/03_threshold_check.R 2.5` tries another threshold.
- `04_soak_pairs.R` (8846): notebook 04's plot of one haul and its
  matched setting becomes any pair, the window running from the setting
  to the haul.

Notebook 05 draws nothing yet. The notebooks' charts that are not maps
(histograms, the tornado, scores, the agreement's tiles) stay ggplot's.

The pages' look is ogis's own: the dark base map, the speed from pale
yellow (slow) to purple (fast), a band under the fishing stretches, a
thin white line joining the positions and a dark time panel are
`og_tracks()`' defaults. A trip page opens on a vessel's whole series,
all its trips (the maintainer, 2026-12-02); a trip is chosen under
*Selection*. The positions are coloured by speed, or by the label with
*Colour by* under *Pings*; *Size* there makes them larger or smaller,
and *Joining line* among the layers takes the white line off. The soak
page, built layer by layer, carries the same colours in its script.

## Notes

- This repository holds code only. The case-study data are the
  partners': they stay in the `R_code` clone and the local cache, the
  pages are served on this computer only (127.0.0.1), and no page is
  bundled or published.
- A page of a large table takes 10 to 20 seconds to show its first vessel.
