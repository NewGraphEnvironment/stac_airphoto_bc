# georef_manifest-migrate.R — bring a georef manifest forward, once per change
#
# Usage:
#   Rscript scripts/georef_manifest-migrate.R
#
# aoi_georef_manifest_read() refuses a manifest whose columns are not the current
# ones. This adds whichever are missing, in order, writes the file once, and reads it
# back through that reader. A manifest already current is left alone. The old file is
# kept beside it, as manifest.csv.pre53 or manifest.csv.pre62 after the first step it
# lacked.
#
# fly_version (#53). Since #53 the manifest records which fly wrote each GeoTIFF as a
# version as well as a SHA, because a GeoTIFF reused across a fly bump is published
# under the fly that wrote it, and its COG's FLY_VERSION tag needs a source. The
# version of each row comes from the COG 03_cog.py wrote from that GeoTIFF, whose
# FLY_VERSION tag came from a window 03 had matched to the row's fly_sha. So the COG's
# FLY_SHA and PIPELINE_SHA tags must equal the row's, and the GeoTIFF and the COG
# must both exist; any row that fails is refused and nothing is written.
#
# source_sha256 (#62). Each source JPG's sha256, for #52's receipts, hashed from the
# file on disk only where it still matches the row's source_md5
# (aoi_georef_manifest_add_sha256()). A row whose JPG is missing, broken or changed is
# left blank and listed, not refused: 02 re-hashes it whenever it rewrites the frame.
# Nothing is downloaded.

suppressPackageStartupMessages({
  library(sf)
})

source("scripts/aoi.R")

main <- function() {
  path <- aoi_georef_manifest_path()
  if (!file.exists(path)) stop("No georef manifest at ", path, call. = FALSE)
  old <- readr::read_csv(path, col_types = readr::cols(.default = "c"), show_col_types = FALSE)
  pre53 <- c("dest", "airp_id", "rotation", "footprint_bearing", "footprint_digest",
             "fly_sha", "pipeline_sha", "source", "source_md5")
  pre62 <- c("dest", "airp_id", "rotation", "footprint_bearing", "footprint_digest",
             "fly_version", "fly_sha", "pipeline_sha", "source", "source_md5")
  current <- c(pre62, "source_sha256")
  if (identical(names(old), current)) {
    message(path, " is current; nothing to do.")
    return(TRUE)
  }
  if (!identical(names(old), pre53) && !identical(names(old), pre62)) {
    stop(path, " has columns ", paste(names(old), collapse = ", "), "; expected ",
         paste(pre53, collapse = ", "), " (before #53) or ", paste(pre62, collapse = ", "),
         " (before #62)", call. = FALSE)
  }
  new <- if (identical(names(old), pre53)) add_fly_version(old) else old
  backup <- paste0(path, if (identical(names(old), pre53)) ".pre53" else ".pre62")

  sha <- aoi_georef_manifest_add_sha256(new)
  new <- sha$manifest[, current]
  if (nrow(sha$reported)) {
    message(nrow(sha$reported), " row(s) left without source_sha256:")
    message(paste0("  ", sha$reported$dest, ": ", sha$reported$source, " (", sha$reported$why, ")",
                   collapse = "\n"))
  }

  if (!file.copy(path, backup, overwrite = FALSE)) {
    stop("Could not keep the old manifest at ", backup, " (does it exist already?)", call. = FALSE)
  }
  # Written as the text it was read as: a numeric round trip through readr moves
  # the last digit of ~10% of bearings (2.8e-14 at most, 2026-12-05), and the old
  # columns should come out as they went in.
  aoi_georef_manifest_write(new)
  # Read back through the strict reader, and compare every old column with the old
  # file, as text.
  back <- aoi_georef_manifest_read()
  stopifnot(nrow(back) == nrow(old))
  m <- match(old$dest, back$dest)
  same <- vapply(setdiff(names(old), c("rotation", "footprint_bearing")), function(k) {
    identical(as.character(back[[k]][m]), old[[k]])
  }, logical(1))
  if (!all(same) || !identical(back$rotation[m], as.integer(old$rotation)) ||
      !isTRUE(all.equal(back$footprint_bearing[m], as.numeric(old$footprint_bearing)))) {
    stop("The migrated manifest does not read back as the old one plus its new columns; ",
         "restore it from ", backup, call. = FALSE)
  }
  v <- table(back$fly_version)
  message(nrow(back), " rows; fly_version ", paste(names(v), v, sep = " x", collapse = ", "),
          "; source_sha256 filled on ", sum(!is.na(back$source_sha256)), ", blank on ",
          sum(is.na(back$source_sha256)), "; old file kept at ", backup)
  TRUE
}

#' The fly_version step (#53): each row's version from its COG's tags
add_fly_version <- function(old) {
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
  new[, c("dest", "airp_id", "rotation", "footprint_bearing", "footprint_digest",
          "fly_version", "fly_sha", "pipeline_sha", "source", "source_md5")]
}

if (!isTRUE(main())) quit(save = "no", status = 1)
