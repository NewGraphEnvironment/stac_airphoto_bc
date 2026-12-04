# 02_georef.R — georeference selected thumbnails to estimated ground footprints
#
# Usage:
#   Rscript scripts/02_georef.R              # every registered AOI
#   Rscript scripts/02_georef.R se_a se_b    # named AOIs only
#   Rscript scripts/02_georef.R --workers=1  # serially, in this process
#
# Reads the selected set 01_fetch.R wrote rather than re-deriving the filter,
# so the two stages cannot drift apart.
#
# Parallel (#55): one job per year on PSOCK workers (default:
# aoi_georef_workers()), each making the one fly_georef() call the serial loop
# made for that year. Every year's footprints are computed and checked, also on
# the workers, before any frame is warped. Any worker failure aborts the run by
# name and leaves the manifest unwritten. scripts/georef_parallel-check.R
# compares the parallel and serial GeoTIFFs and manifest rows.

suppressPackageStartupMessages({
  library(sf)
  library(dplyr)
  library(arrow)
  library(fly)
})

source("scripts/aoi.R")

aoi_require_fly()

wa <- aoi_workers_arg()
workers <- wa$workers
ids <- aoi_ids(wa$args)
message("Georeferencing on ", workers, " worker(s)")

# One cluster for the whole run, stopped in `finally`: on.exit() at a script's top
# level never fires, and a PSOCK worker outlives a master that dies.
cl <- if (workers > 1) aoi_georef_cluster(workers) else NULL
tryCatch({
for (id in ids) {
  message("\n=== ", id, " — ", aoi_label(id), " ===")

  inp <- aoi_georef_inputs(id)
  selected <- inp$selected
  window <- inp$window
  ledger <- inp$ledger
  prov <- inp$prov
  fetch_result <- inp$fetch_result
  message(nrow(fetch_result), " of this AOI's thumbnails on disk")

  manifest <- aoi_georef_manifest_read()

  # --- Georeference -------------------------------------------------------
  # Output: data/raw/georef/thumbs/{year}/*.tif (BC Albers 3005), global and
  # year-partitioned so an overlapping AOI reuses rather than duplicates. Every
  # year's bearing and footprint are checked here, before any frame is warped.

  built <- aoi_georef_jobs(id, selected, window, fetch_result, ledger,
                           dem_path = if (is.null(inp$dem)) NULL else aoi_path("dem", id),
                           prov = prov, cl = cl)
  want <- built$want

  # A GeoTIFF already on disk is reused by fly_georef(overwrite = FALSE). That
  # is only safe if it was written from the same inputs, so each one is
  # recorded in a manifest and removed when its rotation, bearing or fly build
  # has changed since — a changed rotation table then reaches the raster.
  if (nrow(want)) {
    had <- manifest[match(want$dest, manifest$dest), ]
    # Element-wise, NA equal to NA and to nothing else.
    eq <- function(a, b) (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)
    same <- !is.na(had$dest) &
      eq(had$rotation, want$rotation) &
      eq(round(had$footprint_bearing, 6), round(want$footprint_bearing, 6)) &
      eq(had$footprint_digest, want$footprint_digest) &
      eq(had$fly_sha, want$fly_sha) &
      eq(had$pipeline_sha, want$pipeline_sha) &
      eq(had$source_md5, want$source_md5)
    stale <- file.exists(want$dest) & !same
    if (any(stale)) {
      message("  regenerating ", sum(stale), " GeoTIFF(s) whose inputs changed")
      unlink(want$dest[stale])
    }
  }

  message("  georeferencing ", nrow(want), " thumbnails in ", length(built$jobs),
          " year(s)")
  # Every path absent now is one this run writes; on a failure each is deleted,
  # since a worker killed mid-warp leaves a GeoTIFF that reads as all zeros.
  georef_results <- aoi_georef_run(built$jobs, cl = cl,
                                   unlink_on_error = want$dest[!file.exists(want$dest)])
  manifest <- aoi_georef_manifest_merge(manifest, want, georef_results)

  aoi_georef_manifest_write(manifest)

  readr::write_csv(georef_results, aoi_path("georef_log", id))

  # --- Fold failures back into the ledger ---------------------------------

  # Recompute the outcome for every frame this run covered, rather than only
  # marking failures. fly_georef() reports success for an output that already
  # exists, so a frame that failed once and succeeds on a re-run would otherwise
  # keep georef_failed in the ledger and the report for ever — the ledger only
  # ever moved toward failure and never back.
  ok <- georef_results$airp_id[georef_results$success]
  failed <- georef_results$airp_id[!georef_results$success]
  ledger$rejected_reason[ledger$airp_id %in% ok] <- "selected"
  ledger$rejected_reason[ledger$airp_id %in% failed] <- "georef_failed"

  aoi_ledger_write(ledger, id)
  aoi_report_write(ledger, id)

  message(sum(georef_results$success), "/", nrow(georef_results),
          " thumbnails georeferenced")
}
}, finally = if (!is.null(cl)) aoi_georef_cluster_stop(cl))
