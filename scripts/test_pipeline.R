# test_pipeline.R — end-to-end test of fetch → georef → COG → S3 → STAC
#
# Usage:
#   Rscript scripts/test_pipeline.R              # first registered AOI
#   Rscript scripts/test_pipeline.R se_a         # a named AOI
#
# Runs a sample of n photos from one AOI through the full pipeline.
# Use to validate after changes to fly, directory layout, or STAC schema.

library(sf)
library(dplyr)
library(arrow)
library(fly)

source("scripts/aoi.R")

aoi_require_fly()

n_test <- 100
seed <- 42

id <- aoi_ids()[1]
message("Test AOI: ", id, " — ", aoi_label(id))

# --- Load the selected set 01_fetch.R wrote ------------------------------

sel_path <- aoi_path("selected", id)
if (!file.exists(sel_path)) {
  stop("No selected set for '", id, "' — run 01_fetch.R first.", call. = FALSE)
}

centroids <- aoi_centroids_as_sf(arrow::read_parquet(sel_path)) |>
  dplyr::mutate(year = as.integer(photo_year)) |>
  dplyr::filter(!is.na(thumbnail_image_url))
# Only frames the ledger still selects. 01 writes the selected set before it fetches, so
# the set also holds frames ledgered fetch_failed or georef_failed. 03 refuses a GeoTIFF
# of one, and this script, unlike 02, writes no ledger.
ledger <- aoi_ledger_read(id)
centroids <- centroids[centroids$airp_id %in%
                         ledger$airp_id[ledger$rejected_reason %in% "selected"], ]

# --- Sample across years -------------------------------------------------

set.seed(seed)
test_set <- centroids |>
  dplyr::group_by(year) |>
  dplyr::slice_sample(n = 3) |>
  dplyr::ungroup() |>
  dplyr::slice_head(n = n_test)

message(
  "Test set: ", nrow(test_set), " photos across ",
  dplyr::n_distinct(test_set$year), " years"
)

years <- sort(unique(test_set$year))

# As 02 does, before anything is downloaded or deleted: 02's own refusal of windows that
# disagree or were built on other code.
aoi_windows_agree()

# --- 01: Fetch ------------------------------------------------------------

message("\n=== FETCH ===")
fetch_results <- purrr::map_dfr(years, function(yr) {
  photos <- dplyr::filter(test_set, year == yr)
  message("  ", yr, ": ", nrow(photos), " photos")
  fly::fly_fetch(
    photos, type = "thumbnail",
    dest_dir = file.path("data", "raw", "thumbs", yr),
    workers = 6
  )
})
# As 01 does: an error page or a cut-short file is deleted, so it never reaches 02.
fetch_results <- aoi_fetch_drop_broken(fetch_results)
message("Fetched: ", sum(fetch_results$success), "/", nrow(fetch_results))

# --- 02: Georef ----------------------------------------------------------

message("\n=== GEOREF ===")
# 02_georef.R's own helpers, serially, on the sampled frames alone: the same inputs and
# checks, the same warp, and a manifest row for each GeoTIFF, without which 03_cog.py
# refuses it (#57).
aoi_georef_orphans_refuse()
aoi_georef_partials_sweep()
inp <- aoi_georef_inputs(id)
sampled <- inp$fetch_result[inp$fetch_result$airp_id %in% test_set$airp_id, ]
built <- aoi_georef_jobs(id, inp$selected, inp$window, sampled, inp$ledger,
                         dem_path = if (is.null(inp$dem)) NULL else aoi_path("dem", id),
                         prov = inp$prov)
georef_results <- aoi_georef_write(built)
message("Georeffed: ", sum(georef_results$success), "/", nrow(georef_results))

# --- 03: COG -------------------------------------------------------------

message("\n=== COG ===")
exit_code <- system(
  "uv run --locked python scripts/03_cog.py"
)
if (exit_code != 0) stop("COG stage failed with exit code ", exit_code, call. = FALSE)

# --- 04: STAC register ----------------------------------------------------
# Before the upload, not after — the sync must carry the item JSONs and
# collection.json this run just wrote. stop() rather than warning(), so a failed
# registration cannot fall through to publishing whatever is on disk.

message("\n=== STAC REGISTER ===")
exit_code <- system(
  "uv run --locked python scripts/05_stac_register.py"
)
if (exit_code != 0) {
  stop("STAC registration failed with exit code ", exit_code, call. = FALSE)
}

# --- 05: S3 upload --------------------------------------------------------

message("\n=== S3 UPLOAD ===")
source("scripts/04_s3_upload.R")

# --- Summary --------------------------------------------------------------

message("\n=== SUMMARY ===")
message("Fetched:    ", sum(fetch_results$success), "/", nrow(fetch_results))
message("Georeffed:  ", sum(georef_results$success), "/", nrow(georef_results))

cog_count <- length(list.files("data/stac/thumbs", pattern = "\\.tif$", recursive = TRUE))
json_count <- length(list.files("data/stac", pattern = "\\.json$"))
message("COGs:       ", cog_count)
message("STAC items: ", json_count - 1, " + collection")
