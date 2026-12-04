# georef_manifest-migrate.R — add fly_version to the georef manifest (#53), once
#
# Usage:
#   Rscript scripts/georef_manifest-migrate.R
#
# Since #53 the manifest records which fly wrote each GeoTIFF as a version as well as
# a SHA, because a GeoTIFF reused across a fly bump is published under the fly that
# wrote it, and its COG's FLY_VERSION tag needs a source. A manifest from before has
# fly_sha alone, and aoi_georef_manifest_read() refuses it.
#
# The version of each row comes from the COG 03_cog.py wrote from that GeoTIFF, whose
# FLY_VERSION tag came from a window 03 had matched to the row's fly_sha. So the COG's
# FLY_SHA and PIPELINE_SHA tags must equal the row's, and the GeoTIFF and the COG
# must both exist; any row that fails is refused and nothing is written. The old file
# is kept beside it as manifest.csv.pre53. A manifest that already has fly_version is
# left alone.

suppressPackageStartupMessages({
  library(sf)
})

source("scripts/aoi.R")

main <- function() {
  path <- aoi_georef_manifest_path()
  if (!file.exists(path)) stop("No georef manifest at ", path, call. = FALSE)
  old <- readr::read_csv(path, col_types = readr::cols(.default = "c"), show_col_types = FALSE)
  if ("fly_version" %in% names(old)) {
    message(path, " already has fly_version; nothing to do.")
    return(TRUE)
  }
  want_old <- c("dest", "airp_id", "rotation", "footprint_bearing", "footprint_digest",
                "fly_sha", "pipeline_sha", "source", "source_md5")
  if (!identical(names(old), want_old)) {
    stop(path, " has columns ", paste(names(old), collapse = ", "), "; expected ",
         paste(want_old, collapse = ", "), call. = FALSE)
  }

  georef_root <- file.path("data", "raw", "georef", "thumbs")
  cog <- file.path("data", "stac", "thumbs",
                   substring(old$dest, nchar(georef_root) + 2L))
  # paste0() of an empty selection is one phantom string, so each list is built
  # only where it has members.
  why <- function(hit, text) if (any(hit)) paste0(old$dest[hit], text[hit]) else character()
  prefix <- startsWith(old$dest, paste0(georef_root, "/"))
  no_tif <- prefix & !file.exists(old$dest)
  no_cog <- prefix & !no_tif & !file.exists(cog)
  bad <- c(why(!prefix, rep(paste0(": not under ", georef_root), nrow(old))),
           why(no_tif, rep(": GeoTIFF missing", nrow(old))),
           why(no_cog, paste0(": COG missing at ", cog)))

  version <- rep(NA_character_, nrow(old))
  for (i in which(prefix & !no_tif & !no_cog)) {
    tags <- terra::metags(terra::rast(cog[i]))
    tag <- function(k) {
      v <- tags$value[tags$name == k]
      if (length(v) == 1L) v else NA_character_
    }
    if (!identical(tag("FLY_SHA"), old$fly_sha[i]) ||
        !identical(tag("PIPELINE_SHA"), old$pipeline_sha[i])) {
      bad <- c(bad, sprintf("%s: COG tags FLY_SHA=%s PIPELINE_SHA=%s, manifest %s %s",
                            old$dest[i], tag("FLY_SHA"), tag("PIPELINE_SHA"),
                            old$fly_sha[i], old$pipeline_sha[i]))
      next
    }
    v <- tag("FLY_VERSION")
    if (is.na(v) || !nzchar(v)) {
      bad <- c(bad, paste0(old$dest[i], ": COG has no FLY_VERSION tag"))
      next
    }
    version[i] <- v
  }
  if (length(bad)) {
    message(paste0("  ", utils::head(bad, 20), collapse = "\n"))
    stop(length(bad), " manifest row(s) cannot be brought forward; nothing was written.",
         call. = FALSE)
  }

  new <- old
  new$fly_version <- version
  new <- new[, c("dest", "airp_id", "rotation", "footprint_bearing", "footprint_digest",
                 "fly_version", "fly_sha", "pipeline_sha", "source", "source_md5")]
  backup <- paste0(path, ".pre53")
  if (!file.copy(path, backup, overwrite = FALSE)) {
    stop("Could not keep the old manifest at ", backup, " (does it exist already?)", call. = FALSE)
  }
  new$rotation <- as.integer(new$rotation)
  new$footprint_bearing <- as.numeric(new$footprint_bearing)
  aoi_georef_manifest_write(new)
  # Read back through the strict reader, and compare everything but the new column
  # with the old file, as text.
  back <- aoi_georef_manifest_read()
  stopifnot(nrow(back) == nrow(old))
  m <- match(old$dest, back$dest)
  same <- vapply(setdiff(names(old), c("rotation", "footprint_bearing")), function(k) {
    identical(as.character(back[[k]][m]), old[[k]])
  }, logical(1))
  if (!all(same) || !identical(back$rotation[m], as.integer(old$rotation)) ||
      !isTRUE(all.equal(back$footprint_bearing[m], as.numeric(old$footprint_bearing)))) {
    stop("The migrated manifest does not read back as the old one plus fly_version; ",
         "restore it from ", backup, call. = FALSE)
  }
  message(nrow(new), " rows given fly_version: ",
          paste(names(table(version)), table(version), sep = " x", collapse = ", "),
          "; old file kept at ", backup)
  TRUE
}

if (!isTRUE(main())) quit(save = "no", status = 1)
