# my_view: notes for agents

Read this before changing anything here. `README.md` is for the people who
run the pages; this file holds the rules for changing them.

## What this is

One or two R scripts per notebook of `R_code/hackathon/*.Rmd`. Each script
draws, with [ogis](https://github.com/einarhjorleifsson/ogis), what a
notebook's leaflet, ggplot or Shiny chunk shows, and serves it as a page on
this computer. The pages stand on their own: they are not embedded in the
notebooks (an Rmd column is too narrow, and a knitted file would carry the
data).

## Rules

- **Never change anything in `R_code`.** It is the partners' repository:
  no edits, no files written into it, no fixes. A script reads the clone; a
  fault found there is reported to its authors, not worked round in it.
- **Read only what the notebooks save** (`R_code/hackathon/output/<case
  study>/`, `data/`). Do not rerun a notebook's code to make a table it does
  not save. If a page needs something the notebooks do not save, it goes
  without it, and the script's header says so. Where a file needs another
  format (parquet, say), the script converts it itself; nothing is cached
  outside the script.
- **The data are the partners'.** This repository is public and holds code
  only: no data, no counts or results from the data in code, comments,
  README or commit messages. Pages are served on 127.0.0.1 only, never
  bundled or published. Before any push, grep the commit for counts and
  results.
- **Commit and push only at the maintainer's word.**

## A script's shape

- A header: the notebook and chunk it follows, `Input:` and `Output:`, what
  the page does that the chunk does not, how to run it, and the AI line.
- Then, in order: the libraries; the ogis version line and its
  `remotes::install_github()` pin; `duckdb_config(threads = 4, memory_limit
  = "5GB", TimeZone = "UTC")`; each file's path and the port at the top;
  the files read with `duckdbfs::open_dataset()` and shaped with dplyr; the
  ogis map; `og_serve(m, port = port, wait = !interactive())`.
- Nothing is sourced, no `DBI`, no helper files.
- Comments are wrapped at 80 characters; code lines are left as they are.
- Section headers in the single-dash style, padded to 80.

## Ports

8840 `00_anchorage_sites.R`, 8841 `00b_sensitivity_sites.R`,
8842 `01_ports_check.R`, 8843 `01_trips_check.R`,
8844 `02_validated_check.R`, 8845 `03_fishing_methods.R`,
8846 `04_soak_pairs.R`, 8847 `03_threshold_check.R`.
A new page takes the next free port and is listed here and in `README.md`.

## Running

- `Rscript hackathon/<script>.R` from this folder serves a page until it is
  stopped. A page reads its files when it starts: after the notebooks are
  knitted again, restart it.
- A served page runs as `R --file=hackathon/<script>.R`, so stop it by its
  port (`lsof -nP -iTCP:<port> -sTCP:LISTEN -t`), not by
  `pkill -f "Rscript ..."`.
- Pages are tested on the latest ogis; when ogis changes, update the
  version line and the pin in every script.
