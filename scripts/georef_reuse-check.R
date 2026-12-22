# georef_reuse-check.R — can the installed fly reuse the GeoTIFFs on disk? (#53)
#
# Usage:
#   Rscript scripts/georef_reuse-check.R                          # >= 500 frames warped
#   Rscript scripts/georef_reuse-check.R --n=200 --workers=4 --seed=7
#
# Run after any fly bump, and after any change to the call 02_georef.R makes to
# fly_georef(). Run it before 01_fetch.R re-sizes the windows to see what the bump
# moves: the footprint half compares with the window. The warp half compares with
# the footprint each GeoTIFF was written on (its manifest row), so its verdict does
# not depend on that order. 02 reuses a GeoTIFF whose
# rotation, bearing, footprint digest and source JPG are unchanged, whichever fly
# or pipeline commit wrote it (aoi_georef_manifest_unvouch()). That is sound only
# if the installed fly, given an unchanged footprint, warps the same raster. This
# check measures both halves:
#
#   footprints  every AOI's whole window, sized under the installed fly (whole rolls
#               per job, so fly_bearing() sees each roll whole, as in 01), digested
#               and compared with the digest 01_fetch.R recorded in the window. The
#               frames that differ are the ones a rebuild regenerates.
#   warps       a seeded sample of WHOLE ROLLS of selected frames, round robin over
#               (AOI, era, media) strata, georeferenced under the installed fly into
#               a temp dir with 02's own jobs, and compared with the GeoTIFF on disk.
#               A frame counts as unchanged when the installed fly's footprint digest
#               equals the one its manifest row records, the footprint the GeoTIFF on
#               disk was warped on. Compared:
#               bytes first, then grid, CRS, band and mask shape, and pixel values.
#               Dataset tags are reported, not judged: 03 copies them into the COG,
#               but a reused GeoTIFF keeps its own.
#
# Exit 1 unless every sampled frame whose footprint is unchanged warps to the same
# raster: grid, CRS, bands, mask and pixels. A frame whose footprint changed is
# expected to differ and is only counted. Every pair recorded into the installed fly
# is withdrawn when the check starts. On success one pair, that fly to the installed
# one, is recorded for each fly whose GeoTIFFs were among those judged unchanged, in
# data/raw/georef/reuse_checked.csv (aoi_georef_reuse_checked_add()): 02 reuses a
# GeoTIFF written by another fly only for a pair recorded there. A fly the sample
# missed stays withdrawn even when the check passes. Pass an --n above
# the number of selected frames to compare every one rather than a sample: since #54
# about 21,000 are selected, so --n=30000. Nothing under data/ is written but the
# logs: data/logs/reuse/<stamp>/ holds footprints.csv (one row per window frame
# whose digest, bearing or height source moved), warps.csv (one row per sampled
# frame) and summary.csv.
#
# Skips 02's fly-match and bearing/footprint/rotation checks (`require_fly = FALSE`,
# `check = FALSE`): the windows were sized by the fly being replaced, which is the
# comparison being made.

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

# Whole rolls in each job, about `per_job` frames apiece, so bearings see whole rolls.
roll_jobs <- function(window, dem_path, per_job = 400L) {
  n_roll <- table(window$film_roll)
  rolls <- names(n_roll)[order(-as.integer(n_roll), names(n_roll), method = "radix")]
  groups <- list()
  cur <- character()
  size <- 0L
  for (r in rolls) {
    cur <- c(cur, r)
    size <- size + as.integer(n_roll[[r]])
    if (size >= per_job) {
      groups[[length(groups) + 1]] <- cur
      cur <- character()
      size <- 0L
    }
  }
  if (length(cur)) groups[[length(groups) + 1]] <- cur
  lapply(seq_along(groups), function(k) {
    ph <- window[window$film_roll %in% groups[[k]], ]
    list(year = paste0("rolls ", k), fr = data.frame(airp_id = ph$airp_id), ph = ph,
         dem_path = dem_path)
  })
}

# What a reader sees of a GeoTIFF besides its pixels, from gdalinfo -json.
raster_shape <- function(path) {
  j <- jsonlite::fromJSON(sf::gdal_utils("info", path, options = "-json", quiet = TRUE),
                          simplifyVector = FALSE)
  bands <- lapply(j$bands, function(b) {
    list(type = b$type, colorInterpretation = b$colorInterpretation,
         noDataValue = b$noDataValue, mask = b$mask$flags)
  })
  list(size = j$size, geoTransform = j$geoTransform,
       wkt = j$coordinateSystem$wkt, bands = bands)
}

raster_tags <- function(path) {
  j <- jsonlite::fromJSON(sf::gdal_utils("info", path, options = "-json", quiet = TRUE),
                          simplifyVector = FALSE)
  m <- unlist(j$metadata[[""]])
  if (!length(m)) return(character())
  m[order(names(m), method = "radix")]
}

compare_warp <- function(new, old) {
  if (!file.exists(old)) return(list(verdict = "no_geotiff_on_disk", tags_same = NA))
  if (!file.exists(new)) return(list(verdict = "not_written", tags_same = NA))
  t_new <- raster_tags(new)
  t_old <- raster_tags(old)
  tags_same <- identical(t_new, t_old)
  if (identical(unname(tools::md5sum(new)), unname(tools::md5sum(old)))) {
    return(list(verdict = "bytes_identical", tags_same = TRUE))
  }
  if (!identical(raster_shape(new), raster_shape(old))) {
    return(list(verdict = "shape_differs", tags_same = tags_same))
  }
  a <- terra::values(terra::rast(new), mat = FALSE)
  b <- terra::values(terra::rast(old), mat = FALSE)
  same <- length(a) == length(b) && all((is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b))
  list(verdict = if (same) "pixels_identical" else "pixels_differ", tags_same = tags_same)
}

main <- function() {
  wa <- aoi_workers_arg()
  workers <- wa$workers
  n <- arg_value(wa$args, "n", 500L)
  seed <- arg_value(wa$args, "seed", 53L)
  prov <- aoi_provenance()
  message("Installed fly ", prov$fly_version, "+", prov$fly_sha, "; ", workers, " worker(s)")

  stamp <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  out <- file.path("data", "logs", "reuse", stamp)
  dir.create(out, recursive = TRUE, showWarnings = FALSE)

  root <- tempfile("georef_reuse_")
  dir.create(root)
  cl <- NULL
  on.exit({
    if (!is.null(cl)) aoi_georef_cluster_stop(cl)
    unlink(root, recursive = TRUE)
  }, add = TRUE)
  if (workers > 1) cl <- aoi_georef_cluster(workers)
  # Any pass recorded for this fly is withdrawn now. Only a passing run records pairs
  # again, and only from flies that wrote a frame it judged unchanged, so a failing or
  # interrupted check leaves no permission behind.
  aoi_georef_reuse_checked_withdraw(prov$fly_sha)

  published <- aoi_published_ids()
  ids <- names(aoi_registry())
  inputs <- list()
  moved <- list()
  counts <- list()

  # --- Footprints: every window, under the installed fly -------------------
  for (id in ids) {
    inp <- aoi_georef_inputs(id, require_fly = FALSE)
    inputs[[id]] <- inp
    win <- inp$window
    dem_path <- if (is.null(inp$dem)) NULL else aoi_path("dem", id)
    t0 <- Sys.time()
    fps <- aoi_georef_run(roll_jobs(win, dem_path), cl = cl,
                          fun = aoi_georef_footprint_job, combine = FALSE)
    fp <- do.call(rbind, fps)
    secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
    fp <- fp[match(win$airp_id, fp$airp_id), ]
    stopifnot(identical(as.character(fp$airp_id), as.character(win$airp_id)))
    digest_now <- aoi_footprint_digest(fp)
    eq <- function(a, b) (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)
    bearing_same <- eq(round(fp$footprint_bearing, 6), round(win$footprint_bearing, 6))
    digest_same <- eq(digest_now, win$footprint_digest)
    hs_same <- eq(as.character(fp$height_source), as.character(win$height_source))
    basis_same <- eq(as.character(fp$footprint_basis), as.character(win$footprint_basis))
    sel <- inp$ledger$airp_id[inp$ledger$rejected_reason == "selected"]
    area <- function(g) as.numeric(sf::st_area(g))
    d <- tibble::tibble(
      aoi = id, airp_id = as.character(win$airp_id), film_roll = win$film_roll,
      frame_number = win$frame_number, media = win$media, in_window = win$in_window,
      selected = as.character(win$airp_id) %in% as.character(sel),
      published = as.character(win$airp_id) %in% published,
      bearing_was = win$footprint_bearing, bearing_now = fp$footprint_bearing,
      turn_deg = abs(((fp$footprint_bearing - win$footprint_bearing) + 180) %% 360 - 180),
      height_source_was = win$height_source, height_source_now = fp$height_source,
      footprint_basis_was = win$footprint_basis, footprint_basis_now = fp$footprint_basis,
      area_now_m2 = area(sf::st_geometry(fp)),
      digest_same = digest_same, bearing_same = bearing_same, height_source_same = hs_same,
      footprint_basis_same = basis_same)
    moved[[id]] <- d[!(d$digest_same & d$bearing_same & d$height_source_same &
                         d$footprint_basis_same), ]
    counts[[id]] <- tibble::tibble(
      aoi = id, window_frames = sum(win$in_window), neighbours = sum(!win$in_window),
      selected = sum(d$selected), published = sum(d$published),
      digest_changed_window = sum(!d$digest_same & d$in_window),
      digest_changed_published = sum(!d$digest_same & d$published),
      digest_changed_selected = sum(!d$digest_same & d$selected),
      bearing_changed_published = sum(!d$bearing_same & d$published),
      height_source_changed_window = sum(!d$height_source_same & d$in_window),
      footprint_basis_changed_window = sum(!d$footprint_basis_same & d$in_window),
      tags_changed_selected_digest_same = sum(d$selected & d$digest_same &
                                                !(d$height_source_same & d$footprint_basis_same)),
      footprint_s = round(secs, 1))
    message(sprintf("  %s: %d window frames, footprint digest changed on %d (%d published, %d selected), %.0f s",
                    id, sum(win$in_window), sum(!d$digest_same & d$in_window),
                    sum(!d$digest_same & d$published), sum(!d$digest_same & d$selected), secs))
  }
  moved <- bind_rows(moved)
  readr::write_csv(moved, file.path(out, "footprints.csv"), na = "")

  # --- Warps: a seeded sample of whole rolls, against the GeoTIFFs on disk --
  rolls <- list()
  taken <- character()
  owned <- list()
  for (id in ids) {
    inp <- inputs[[id]]
    s <- sf::st_drop_geometry(inp$selected)
    s <- s[s$airp_id %in% inp$fetch_result$airp_id & !s$airp_id %in% taken, ]
    taken <- c(taken, s$airp_id)
    owned[[id]] <- s$airp_id
    if (!nrow(s)) next
    r <- s |>
      group_by(film_roll) |>
      summarise(frames = n(), year = min(year), media = first(media), .groups = "drop")
    r$aoi <- id
    r$stratum <- paste(id, aoi_era(r$year), r$media)
    rolls[[id]] <- r
  }
  rolls <- bind_rows(rolls)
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
  message(nrow(sample_rolls), " rolls, ", sum(sample_rolls$frames), " frames sampled, seed ", seed)

  jobs <- list()
  want <- list()
  for (id in unique(sample_rolls$aoi)) {
    inp <- inputs[[id]]
    frames <- intersect(inp$selected$airp_id[inp$selected$film_roll %in%
                                               sample_rolls$film_roll[sample_rolls$aoi == id]],
                        owned[[id]])
    fr <- inp$fetch_result[inp$fetch_result$airp_id %in% frames, ]
    b <- aoi_georef_jobs(id, inp$selected, inp$window, fr, inp$ledger,
                         dem_path = if (is.null(inp$dem)) NULL else aoi_path("dem", id),
                         prov = inp$prov, cl = cl, dest_root = root, check = FALSE)
    jobs <- c(jobs, b$jobs)
    b$want$aoi <- id
    want[[id]] <- b$want
  }
  want <- bind_rows(want)
  res <- aoi_georef_run(jobs, cl = cl)
  # Which fly wrote each GeoTIFF compared against, and on which footprint: its
  # manifest row. Not the window's digest, which 01 rewrites when it re-sizes: after
  # that, a turned frame's window digest is the new one, but its GeoTIFF is the old.
  manifest <- aoi_georef_manifest_read()

  on_disk <- file.path("data", "raw", "georef", "thumbs",
                       sub(paste0(root, "/"), "", want$dest, fixed = TRUE))
  row_digest <- manifest$footprint_digest[match(on_disk, manifest$dest)]
  digest_same <- !is.na(row_digest) & !is.na(want$footprint_digest) &
    row_digest == want$footprint_digest
  cmp <- lapply(seq_len(nrow(want)), function(i) compare_warp(want$dest[i], on_disk[i]))
  warps <- tibble::tibble(
    aoi = want$aoi, airp_id = want$airp_id, geotiff = on_disk,
    success = res$success[match(want$dest, res$dest)],
    footprint_unchanged = digest_same,
    written_by = manifest$fly_sha[match(on_disk, manifest$dest)],
    verdict = vapply(cmp, `[[`, character(1), "verdict"),
    tags_same = vapply(cmp, function(x) isTRUE(x$tags_same), logical(1)))
  readr::write_csv(warps, file.path(out, "warps.csv"), na = "")

  same_raster <- warps$verdict %in% c("bytes_identical", "pixels_identical")
  bad <- warps[warps$footprint_unchanged & !same_raster, ]
  summary <- bind_rows(counts)
  summary$fly <- paste0(prov$fly_version, "+", prov$fly_sha)
  readr::write_csv(summary, file.path(out, "summary.csv"), na = "")
  verdicts <- table(warps$verdict[warps$footprint_unchanged])
  message("Warps of unchanged footprints: ",
          paste(names(verdicts), verdicts, sep = " ", collapse = ", "),
          "; tags differ on ", sum(!warps$tags_same[warps$footprint_unchanged]),
          "; changed footprints sampled: ", sum(!warps$footprint_unchanged), " -> ", out)
  if (nrow(bad)) {
    message(nrow(bad), " unchanged footprint(s) warp to a different raster, e.g. ",
            paste(utils::head(bad$airp_id, 5), collapse = ", "))
  }
  pass <- nrow(bad) == 0 && sum(warps$footprint_unchanged) > 0
  if (pass) {
    by <- table(warps$written_by[warps$footprint_unchanged & !is.na(warps$written_by)])
    if (length(by)) {
      aoi_georef_reuse_checked_add(names(by), prov$fly_sha, as.integer(by), out)
      message("Recorded in ", aoi_georef_reuse_checked_path(), ": ",
              paste0(names(by), " -> ", prov$fly_sha, " (", as.integer(by), " frames)",
                     collapse = ", "))
    }
  }
  pass
}

if (!isTRUE(main())) quit(save = "no", status = 1)
