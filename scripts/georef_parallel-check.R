# georef_parallel-check.R — does 02's parallel run write the GeoTIFFs its serial run writes?
#
# Usage:
#   Rscript scripts/georef_parallel-check.R                          # >= 500 frames
#   Rscript scripts/georef_parallel-check.R --n=200 --workers=4 --seed=7
#
# Draws a seeded sample of WHOLE ROLLS across every registered AOI, round robin over
# (AOI, era, media) strata, until it holds at least `n` frames. Whole rolls keep the
# window a job footprints in proportion to the frames it warps, as in a full run,
# so the timing means something. Then it builds 02's own jobs twice and runs both,
# each into its own temp dir:
#
#   serial    footprints and one fly_georef() call per year, in this process: the
#             stage's work before #55
#   parallel  the same, on the stage's PSOCK cluster (default workers, or --workers)
#
# and compares, per frame, fly's result (success and output path), the GeoTIFF's md5,
# and the manifest row 02 would record. Nothing under data/ is written but the logs.
#
# Skips the fly-match and the bearing/footprint/rotation checks (`require_fly = FALSE`,
# `check = FALSE`): this compares serial with parallel under one fly, so a window
# sized by another fly does not bear on it. 02_georef.R itself refuses such a tree.
#
# Times each mode's build (every year's footprints, and the md5s) and run, and samples
# every worker's RSS. Output in data/logs/parallel/<stamp>-georef/: summary.csv (one
# row per frame) and timing.csv. Exit 1 unless every frame matched.

suppressPackageStartupMessages({
  library(sf)
  library(dplyr)
  library(arrow)
  library(fly)
})

source("scripts/aoi.R")

aoi_require_fly()

arg_value <- function(args, flag, default) {
  hit <- grep(paste0("^--", flag, "="), args, value = TRUE)
  if (!length(hit)) return(default)
  v <- sub(paste0("^--", flag, "="), "", hit[length(hit)])
  if (!grepl("^[0-9]{1,6}$", v)) stop("--", flag, " takes a whole number, got ", v, call. = FALSE)
  as.integer(v)
}

main <- function() {
  wa <- aoi_workers_arg()
  workers <- wa$workers
  n <- arg_value(wa$args, "n", 500L)
  seed <- arg_value(wa$args, "seed", 55L)
  if (workers < 2) stop("--workers=", workers, ": the parallel run needs at least 2", call. = FALSE)

  # --- Inputs, as 02 reads them -------------------------------------------
  ids <- names(aoi_registry())
  inputs <- list()
  rolls <- list()
  taken <- character()
  owned <- list()
  for (id in ids) {
    inp <- aoi_georef_inputs(id, require_fly = FALSE)
    inputs[[id]] <- inp
    # A frame two AOIs share is sampled once, in the first AOI that has it.
    sel <- sf::st_drop_geometry(inp$selected)
    sel <- sel[sel$airp_id %in% inp$fetch_result$airp_id & !sel$airp_id %in% taken, ]
    taken <- c(taken, sel$airp_id)
    owned[[id]] <- sel$airp_id
    if (!nrow(sel)) next
    by_roll <- sel |>
      group_by(film_roll) |>
      summarise(frames = n(), year = min(year), media = first(media), .groups = "drop")
    by_roll$aoi <- id
    by_roll$stratum <- paste(id, aoi_era(by_roll$year), by_roll$media)
    rolls[[id]] <- by_roll
  }
  rolls <- bind_rows(rolls)

  # --- Whole rolls, round robin over strata ------------------------------
  set.seed(seed)
  queues <- lapply(split(seq_len(nrow(rolls)), rolls$stratum), function(i) i[sample.int(length(i))])
  queues <- queues[sort(names(queues), method = "radix")]
  picked <- integer()
  while (sum(rolls$frames[picked]) < n && any(lengths(queues) > 0)) {
    for (k in names(queues)) {
      if (length(queues[[k]]) && sum(rolls$frames[picked]) < n) {
        picked <- c(picked, queues[[k]][1])
        queues[[k]] <- queues[[k]][-1]
      }
    }
  }
  sample_rolls <- rolls[picked, ]
  message(nrow(sample_rolls), " rolls, ", sum(sample_rolls$frames), " frames, seed ", seed,
          ", ", length(unique(sample_rolls$stratum)), " strata; ", workers, " workers")

  root <- tempfile("georef_parity_")
  dir.create(root)
  cl <- NULL
  sampler <- NULL
  on.exit({
    # The sampler polls for its stop file every 2 s, so it must see it before the
    # unlink below removes it with the rest of the temp root.
    if (!is.null(sampler)) {
      file.create(sampler$stop)
      Sys.sleep(3)
    }
    if (!is.null(cl)) aoi_georef_cluster_stop(cl)
    unlink(root, recursive = TRUE)
  }, add = TRUE)

  # --- Build both job lists, per AOI ---------------------------------------
  build <- function(mode, cl) {
    jobs <- list()
    want <- list()
    for (id in unique(sample_rolls$aoi)) {
      inp <- inputs[[id]]
      roll_ids <- sample_rolls$film_roll[sample_rolls$aoi == id]
      sel <- inp$selected
      # Only the frames this AOI owns: a roll two AOIs share can be picked in both,
      # and its shared frames must go into one AOI's jobs, not two writing one path.
      frames <- intersect(sel$airp_id[sel$film_roll %in% roll_ids], owned[[id]])
      fr <- inp$fetch_result[inp$fetch_result$airp_id %in% frames, ]
      b <- aoi_georef_jobs(id, sel, inp$window, fr, inp$ledger,
                           dem_path = if (is.null(inp$dem)) NULL else aoi_path("dem", id),
                           prov = inp$prov, cl = cl,
                           dest_root = file.path(root, mode), check = FALSE)
      jobs <- c(jobs, b$jobs)
      want[[id]] <- b$want
    }
    want <- bind_rows(want)
    if (anyDuplicated(want$airp_id)) {
      stop("A frame is in more than one AOI's jobs: ",
           paste(utils::head(unique(want$airp_id[duplicated(want$airp_id)]), 5), collapse = ", "),
           call. = FALSE)
    }
    list(jobs = jobs, want = want)
  }
  t0 <- Sys.time()
  ser <- build("serial", NULL)
  build_s <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  t0 <- Sys.time()
  res_s <- aoi_georef_run(ser$jobs, cl = NULL)
  serial_s <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  message("  serial: build ", round(build_s, 1), " s, run ", round(serial_s, 1), " s")

  t0 <- Sys.time()
  cl <- aoi_georef_cluster(workers)
  start_s <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  sampler <- rss_sampler(attr(cl, "pids"), root)
  t0 <- Sys.time()
  par <- build("parallel", cl)
  build_p <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  t0 <- Sys.time()
  res_p <- aoi_georef_run(par$jobs, cl = cl)
  parallel_s <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  file.create(sampler$stop)
  Sys.sleep(3)
  peak_mb <- rss_peak(sampler$out)
  sampler <- NULL
  total_s <- build_s + serial_s
  total_p <- build_p + parallel_s
  message("  parallel: build ", round(build_p, 1), " s, run ", round(parallel_s, 1),
          " s (+", round(start_s, 1), " s starting workers); worker peak RSS ",
          round(peak_mb), " MB")

  # --- Compare -----------------------------------------------------------
  rel <- function(x, mode) sub(paste0(root, "/", mode, "/"), "", x, fixed = TRUE)
  key <- function(res, mode) {
    tibble::tibble(airp_id = as.character(res$airp_id), dest = rel(res$dest, mode),
                   success = res$success)
  }
  ks <- key(res_s, "serial")
  kp <- key(res_p, "parallel")
  md5_of <- function(mode, rels) {
    p <- file.path(root, mode, rels)
    ifelse(!is.na(rels) & file.exists(p), unname(tools::md5sum(p)), NA_character_)
  }
  man <- function(b, res, mode) {
    m <- aoi_georef_manifest_merge(b$want[0, ], b$want, res)
    m$dest <- rel(m$dest, mode)
    m[order(m$dest, method = "radix"), ]
  }
  man_same <- identical(as.data.frame(man(ser, res_s, "serial")),
                        as.data.frame(man(par, res_p, "parallel")))
  files_s <- sort(list.files(file.path(root, "serial"), recursive = TRUE), method = "radix")
  files_p <- sort(list.files(file.path(root, "parallel"), recursive = TRUE), method = "radix")

  summary <- full_join(ks, kp, by = "airp_id", suffix = c("_serial", "_parallel"))
  summary$md5_serial <- md5_of("serial", summary$dest_serial)
  summary$md5_parallel <- md5_of("parallel", summary$dest_parallel)
  summary$same <- with(summary,
    !is.na(success_serial) & !is.na(success_parallel) &
      success_serial == success_parallel &
      !is.na(dest_serial) & !is.na(dest_parallel) & dest_serial == dest_parallel &
      ((is.na(md5_serial) & is.na(md5_parallel)) |
         (!is.na(md5_serial) & !is.na(md5_parallel) & md5_serial == md5_parallel)))
  summary$same[is.na(summary$same)] <- FALSE

  order_same <- identical(ks$airp_id, kp$airp_id)
  bad <- sum(!summary$same)
  stamp <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  out <- file.path("data", "logs", "parallel", paste0(stamp, "-georef"))
  dir.create(out, recursive = TRUE, showWarnings = FALSE)
  readr::write_csv(summary, file.path(out, "summary.csv"), na = "")
  timing <- tibble::tibble(
    frames = nrow(summary), rolls = nrow(sample_rolls), seed = seed, workers = workers,
    years = length(ser$jobs),
    serial_build_s = round(build_s, 1), serial_run_s = round(serial_s, 1),
    worker_start_s = round(start_s, 1),
    parallel_build_s = round(build_p, 1), parallel_run_s = round(parallel_s, 1),
    speedup = round(total_s / total_p, 2), worker_peak_rss_mb = round(peak_mb),
    succeeded = sum(ks$success), failed = sum(!ks$success),
    files_same = identical(files_s, files_p), manifest_same = man_same, order_same = order_same,
    frames_differing = bad)
  readr::write_csv(timing, file.path(out, "timing.csv"), na = "")

  message(sum(summary$same), " identical, ", bad, " not; file sets ",
          if (identical(files_s, files_p)) "equal" else "DIFFER", "; manifest rows ",
          if (man_same) "equal" else "DIFFER", "; result order ",
          if (order_same) "equal" else "DIFFERS", "; serial ", round(total_s, 1),
          " s, parallel ", round(total_p, 1), " s (", round(total_s / total_p, 2),
          "x) -> ", out)
  bad == 0 && identical(files_s, files_p) && man_same && order_same && nrow(summary) > 0
}

# A background `ps` loop over the worker PIDs, every 2 s, until `stop` exists or 6 h.
rss_sampler <- function(pids, dir) {
  out <- file.path(dir, "rss.txt")
  stop_file <- file.path(dir, "rss.stop")
  script <- sprintf(
    "end=$(( $(date +%%s) + 21600 )); while [ ! -e %s ] && [ $(date +%%s) -lt $end ]; do ps -o rss= -p %s >> %s 2>/dev/null; sleep 2; done",
    shQuote(stop_file), paste(pids, collapse = ","), shQuote(out))
  system2("bash", c("-c", shQuote(script)), wait = FALSE)
  list(out = out, stop = stop_file)
}

rss_peak <- function(path) {
  if (!file.exists(path)) return(NA_real_)
  kb <- suppressWarnings(as.numeric(trimws(readLines(path))))
  if (!any(!is.na(kb))) return(NA_real_)
  max(kb, na.rm = TRUE) / 1024
}

if (!isTRUE(main())) quit(save = "no", status = 1)
