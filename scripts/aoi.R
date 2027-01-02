# aoi.R — AOI registry, resolver, and per-AOI output paths
#
# Sourced by every pipeline stage. The AOI used to be three edited constants
# (issue #16); it is now an entry in `aoi_registry()` selected by id.
#
# Usage from a stage script:
#   source("scripts/aoi.R")
#   ids <- aoi_ids()                  # command-line args, or all registered
#   aoi <- aoi_resolve("se_a")        # sf POLYGON in EPSG:3005
#
# What is per-AOI and what is shared:
#   per-AOI   centroid cache, AOI polygon, selected set, logs, reports
#   shared    data/raw/thumbs/{year}/, data/raw/georef/, data/stac/
#
# The shared half is deliberate. S3 is laid out by year, not by AOI, and items
# are keyed by `airp_id` across the whole collection — so two AOIs that overlap
# share a photo rather than fetching it twice, and the COG-scanning stages
# (03_cog.py, 04_s3_upload.R, 05_stac_register.py) stay AOI-agnostic.

# --- What fly must be able to do ------------------------------------------

#' Refuse a fly that cannot carry a DEM through to selection
#'
#' A capability check rather than a version comparison, and deliberately so.
#' Issue #20 as filed prescribed a floor of fly 0.6.0; it was written on the day
#' 0.6.0 shipped and four releases landed in the week that followed, so the
#' number was stale before the work started. A version literal here has to be
#' re-derived every time fly moves, and the run where nobody re-derives it is the
#' one that matters.
#'
#' What this pipeline actually needs is that `dem` reaches all three functions
#' that size a footprint. `fly_footprint()` is not enough on its own: selection
#' is `fly_filter()`, which builds its own footprints, and `fly_georef()` builds
#' a third set — so a DEM that reached only one of them would correct footprints
#' nothing selects on, or publish a GeoTIFF whose footprint disagrees with the
#' one that selected it.
#'
#' The other capability — that `fly_footprint()` returns its reporting columns,
#' `height_source` among them (fly 0.12.0, fly#54) — is checked in `01_fetch.R` at
#' the call itself by `aoi_check_footprint_cols()`. A formal is not evidence a
#' column comes back.
#'
#' One floor is a version, `AOI_FLY_FLOOR`, because what it guards shows in no
#' argument or column: from 0.24.3 `fly_georef()` warps to a temporary file and
#' renames it into place, so a killed warp leaves no unfinished GeoTIFF at its final
#' name (fly#114, #68). It names the release that carried one fix, so it does not go
#' stale as fly moves on.
#'
#' `fns` and `version` are injectable so the refusing branches are reachable in tests
#' without a second fly installed.
AOI_FLY_FLOOR <- "0.24.3"

aoi_require_fly <- function(fns = NULL, version = utils::packageVersion("fly")) {
  if (is.null(fns)) {
    fns <- list(
      fly_filter    = names(formals(fly::fly_filter)),
      fly_footprint = names(formals(fly::fly_footprint)),
      fly_georef    = names(formals(fly::fly_georef))
    )
  }

  # An empty or unnamed list must not pass. `names(NULL)` is NULL and
  # `vapply()` over an empty list is `logical(0)`, so without this the guard
  # falls straight through to `invisible(TRUE)` — reporting a fly it never
  # looked at as capable, which is the one direction that costs something.
  wanted <- c("fly_filter", "fly_footprint", "fly_georef")
  if (!is.list(fns) || !all(wanted %in% names(fns))) {
    stop("aoi_require_fly() needs the formals of ",
         paste(wanted, collapse = ", "), "; got ",
         if (is.list(fns) && length(fns)) {
           paste(names(fns), collapse = ", ")
         } else {
           "nothing"
         }, ".", call. = FALSE)
  }

  # Every function reported, not just the first missing one: a caller who fixes
  # the one name in the message and re-runs, only to be refused again for the
  # next, learns the guard's shape one round-trip at a time.
  missing <- wanted[!vapply(fns[wanted], function(f) "dem" %in% f, logical(1))]

  if (length(missing)) {
    stop(
      "This fly cannot carry a DEM through to selection: ",
      paste0(missing, "()", collapse = ", "),
      if (length(missing) > 1) " take" else " takes",
      " no `dem` argument.\n",
      "Install the latest fly. 0.5.0 added `dem`, and the rebuild (#23) also ",
      "needs 0.12.0's `flying_height` check (fly#54), which ",
      "aoi_check_footprint_cols() asserts through `height_source`:\n",
      "  remotes::install_github(\"NewGraphEnvironment/fly\")",
      call. = FALSE
    )
  }

  if (package_version(as.character(version)) < AOI_FLY_FLOOR) {
    stop("fly ", version, " is installed; this pipeline needs ", AOI_FLY_FLOOR,
         " or later, whose fly_georef() never leaves an unfinished GeoTIFF at its ",
         "final name:\n  pak::pak(\"NewGraphEnvironment/fly@v", AOI_FLY_FLOOR, "\")",
         call. = FALSE)
  }

  invisible(TRUE)
}

#' Columns `fly_footprint()` must return
#'
#' fly#35 dropped the reporting columns whenever the input carried the `tbl_df`
#' class, which is exactly what `bcdata::collect()` returns. Geometry and every
#' number stayed correct, so nothing failed — only the audit trail went missing,
#' which is the expensive kind of silence. Fixed in fly 0.5.1; asserted here
#' because a formal is not evidence a column comes back.
#'
#' The set is fly's, and it grows: `width_source` arrived in 0.6.0,
#' `footprint_bearing` in 0.9.0, `height_source` in 0.12.0 (whether a reported
#' `flying_height` was believed, repaired for the fly#54 unit slip, or refused), and
#' `dem_shortfall_m` / `dem_elev_sd` in 0.14.0. `tests/test_aoi.R` compares this
#' set with what the installed fly actually adds, in both directions, so a new
#' column is a failing test rather than one nobody declared.
#'
#' `height_source` is also the capability the rebuild needs: a fly without it sizes
#' the 13 slipped rolls at ~110 km under a DEM, so its absence aborts here.
aoi_footprint_cols <- function() {
  c("footprint_basis", "footprint_terrain", "width_source",
    "footprint_bearing", "height_agl", "dem_coverage",
    "height_source", "dem_shortfall_m", "dem_elev_sd")
}

#' fly's DEM coverage warning threshold
#'
#' A fact about fly, not a contract this repo chose. `fly_dem_coverage_min()` is
#' internal and not exported, so it is copied here rather than called — and
#' **pinned** against fly in `tests/test_aoi.R`, which may reach through `fly:::`
#' where production code should not. A copy with a pin is a stamped literal; a
#' copy without one goes stale invisibly.
#'
#' **Source:** `fly/R/fly_footprint.R:176`, `fly_dem_coverage_min() <- 0.95`,
#' read 2026-09-07 against fly 0.10.0. Used only in report prose; nothing
#' branches on it.
aoi_dem_coverage_min <- function() 0.95

#' Terrain routes fly is known to emit
#'
#' A positive control on fly's vocabulary. `aoi_rotation_for()` and the report
#' both read `footprint_terrain`, and a guard keyed on a value fly might rename
#' fails toward *pass* — silently, on the arm that matters. Refusing an
#' unrecognised value turns that into an abort naming the value, so a new fly
#' sizing route is a loud stop rather than a quiet mis-classification.
#'
#' Like the threshold above this is fly's fact, not ours, and it is pinned in
#' `tests/test_aoi.R` against `fly_footprint()`'s own source. `dem_agl` and
#' `no_dem_coverage` are emitted only under a DEM, so no run and no fixture can
#' corroborate them when `aoi_dem_enabled()` is FALSE — reading them out of fly
#' is the check that reaches them on every machine, cache or not.
aoi_terrain_values <- function() {
  c("nominal_scale", "gsd_scaled", "dem_agl", "no_dem_coverage")
}

aoi_check_footprint_cols <- function(fp) {
  missing <- setdiff(aoi_footprint_cols(), names(fp))
  if (length(missing)) {
    stop(
      "fly_footprint() returned no ", paste(missing, collapse = ", "), ".\n",
      "Either this fly predates the column (height_source arrived in 0.12.0, ",
      "dem_shortfall_m and dem_elev_sd in 0.14.0), or it is fly#35, which drops ",
      "the columns on the `tbl_df` input bcdata::collect() returns (fixed in ",
      "0.5.1). Install the latest fly:\n",
      "  remotes::install_github(\"NewGraphEnvironment/fly\")",
      call. = FALSE
    )
  }
  invisible(fp)
}

#' The measured tables the rebuild reads (#23)
#'
#' Two of them say how a roll was scanned, and `aoi_rotation_table()` returns both
#' together:
#'
#' - `data-raw/rotation_roll.csv`, imported from a separate validation repo
#'   by `data-raw/tables_import-georef_validate.R`, where rolls were measured and
#'   reviewed against provincial orthophotos;
#' - `data-raw/rotation_roll_overlap.csv`, written by
#'   `data-raw/rotation_calibrate-overlap.R`, where a roll's own overlapping frames
#'   decided it (#60). Every row is `measured`.
#'
#' Both files are needed, and a roll in both is refused rather than resolved, even
#' where they agree. Placement comes from two files as well, by another rule
#' (`aoi_placement_table()`). Each file's line 1 says what wrote it. Read here, not in each stage, so the paths and the
#' comment convention live in one place.
aoi_rotation_table <- function(imported = "data-raw/rotation_roll.csv",
                               overlap = "data-raw/rotation_roll_overlap.csv") {
  x <- do.call(rbind, lapply(c(imported, overlap), function(path) {
    if (!file.exists(path)) stop("Rotation table not found: ", path, call. = FALSE)
    utils::read.csv(path, comment.char = "#", colClasses = "character")
  }))
  twice <- unique(x$film_roll[duplicated(x$film_roll)])
  if (length(twice)) {
    stop("Roll(s) with more than one row across ", imported, " and ", overlap, ": ",
         paste(twice, collapse = ", "), ". Keep the row that should decide each.",
         call. = FALSE)
  }
  x$rotation <- as.integer(x$rotation)
  x
}

#' How far each measured frame lies off its ground, one row a frame (#23, #91)
#'
#' Two tables, both needed:
#'
#' - `data-raw/placement_frame.csv`, imported with the rotations above. It holds every frame
#'   of its own area's rolls, `none` where that repo left one where it is;
#' - `data-raw/placement_digital_shift.csv`, written by `data-raw/placement_measure-digital.py
#'   --shifts`, where film frames were laid on digital frames of the same ground.
#'
#' A frame measured here overrules an imported `none` (the owner, 2027-01-01). One that both
#' tables move must move the same way in each, compared as numbers, or it is refused. That is
#' looser than `aoi_rotation_table()` on purpose: `bc5688`'s 31 frames are in both (#82).
aoi_placement_table <- function(imported = "data-raw/placement_frame.csv",
                                measured = "data-raw/placement_digital_shift.csv") {
  stop_on <- function(bad, x, path, why) {
    if (any(bad)) {
      stop(path, ": ", why, ": ", paste(utils::head(unique(x$airp_id[bad]), 10L), collapse = ", "),
           call. = FALSE)
    }
  }
  read <- function(path) {
    if (!file.exists(path)) stop("Placement table not found: ", path, call. = FALSE)
    x <- utils::read.csv(path, comment.char = "#", colClasses = "character")
    x <- x[c("airp_id", "placement_source", "shift_x_m_3005", "shift_y_m_3005")]
    for (col in c("shift_x_m_3005", "shift_y_m_3005")) x[[col]] <- suppressWarnings(as.numeric(x[[col]]))
    stop_on(!is.finite(x$shift_x_m_3005) | !is.finite(x$shift_y_m_3005), x, path, "a shift that is not a number")
    stop_on(duplicated(x$airp_id), x, path, "frame(s) listed more than once")
    x
  }
  was <- read(imported)
  own <- read(measured)
  odd <- setdiff(own$placement_source, c("correlator", "roll_model"))
  if (length(odd)) {
    stop(measured, ": not a source measured here: ", paste(odd, collapse = ", "), call. = FALSE)
  }
  at <- match(own$airp_id, was$airp_id)
  both <- !is.na(at) & was$placement_source[at] != "none"
  differ <- own$placement_source != was$placement_source[at] |
    own$shift_x_m_3005 != was$shift_x_m_3005[at] | own$shift_y_m_3005 != was$shift_y_m_3005[at]
  stop_on(both & differ, own, paste(imported, "and", measured), "frame(s) the two place differently")
  rbind(was[!was$airp_id %in% own$airp_id, ], own)
}

#' Film rolls of the old `bc5xxx` series, flown 1975-76
#'
#' The five rolls known in this bin disagree — three at 0, two at 90 — so no
#' default fits them. They take 90 and every one is listed for review by eye.
aoi_rotation_needs_review <- function(film_roll, year) {
  !is.na(film_roll) & grepl("^bc5[0-9]{3}$", film_roll) &
    !is.na(year) & year %in% c(1975L, 1976L)
}

#' The scanning rotation for a film roll nobody measured
#'
#' Follows the roll **series**, not the decade (the validation repo's research, §14).
#' A first rule set it by decade and the placement review proved it wrong for
#' `bc5420`, `bc5440` and `bc5688`, 1970s rolls of the older series. Over the 71
#' imported rolls and the 14 measured from their own overlap (#60, #81), with `bc4218` and
#' `bc4234` from fly's table:
#'
#'   | series                             | 0  | 90 | 270 | default          |
#'   |------------------------------------|----|----|-----|------------------|
#'   | `bc4xxx`, 1964                     | 0  | 0  | 4   | 270              |
#'   | `bc5xxx`, through 1974             | 11 | 0  | 1   | 0                |
#'   | `bc5xxx`, 1975-76                  | 3  | 2  | 0   | 90, review each  |
#'   | every other (`bc7xxx` on, bcb, bcc)| 0  | 62 | 4   | 90               |
#'
#' Three defaults are known to be wrong for some rolls: `bcc72`, `bcc73` and `bcc74` (1972) and
#' `bcb00003` (2000) are 270 where the last row says 90, `bc5255` (1967) is 270 where the first
#' `bc5xxx` row says 0, and the 1975-76 row above splits. Their own rows decide them. fly's table has
#' seven more at 270 (`bc7012`, `bc7049`, `bcc16`, `bcc23`, `bcc24`, `bcc87`, `bcc00116`),
#' none in a window here. Every roll published on `assumed_by_series` on 2026-12-30 was checked
#' (`data-raw/rotation_screen_roll.csv`, #88); one a new window brings in can still be one of these.
#'
#' Anything else — a `bc5xxx` roll outside those years, a 1963 `bc4xxx` roll, a series this table has
#' never seen — is `NA`, not a guess. `01_fetch.R` withholds a film frame left
#' `NA` as `no_rotation_rule` (`aoi_rotation_withheld()`, #54), and stops the run
#' if one is already published, rather than shipping it turned. A wrong
#' default is a quarter or half turn, which shows beside a frame already placed on the same
#' ground (`scripts/cog_render-beside.py`) or beside the terrain (`scripts/cog_render-terrain.py`),
#' never alone.
aoi_rotation_default <- function(film_roll, year) {
  year <- as.integer(year)
  old  <- !is.na(film_roll) & grepl("^bc5[0-9]{3}$", film_roll)
  new  <- !is.na(film_roll) & grepl("^(bc[6-9][0-9]{3,}|bcb[0-9]+|bcc[0-9]+)$", film_roll)
  y64  <- !is.na(film_roll) & grepl("^bc4[0-9]{3}$", film_roll) & !is.na(year) & year == 1964L
  out  <- rep(NA_integer_, length(film_roll))
  out[y64] <- 270L
  out[old & !is.na(year) & year <= 1974L] <- 0L
  out[aoi_rotation_needs_review(film_roll, year)] <- 90L
  out[new] <- 90L
  out
}

#' Rotation, and where it came from, for every frame in a window
#'
#' Replaces the per-frame bearing guess (`aoi_rotation()`, fixed-180 fallback)
#' and the mask that withheld it (`aoi_rotation_ok()`). The scanning rotation is a
#' per-roll constant: `fly_georef()` refuses a bearing-rotated film frame without
#' one, because the corner mapping records how the negative was scanned and no
#' frame reveals it. A user `rotation` column is fly's highest-precedence input, so
#' supplying one disarms that refusal — which is now correct, because the value is
#' a measured or series-assumed per-roll constant rather than a per-frame guess.
#'
#' - **film** — the roll's value from `aoi_rotation_table()`: `measured` (the
#'   orthophoto correlator or the roll's own overlapping frames decided it, and no
#'   person has looked), `reviewed` or `disputed`; else the series default
#'   (`assumed_by_series`), else `NA`.
#' - **digital** — `NA` with no source. fly measured the digital corner mapping three
#'   independent ways, and a supplied value would override it.
#'
#' Returns a data frame with `rotation` and `rotation_source`, one row per input.
aoi_rotation_for <- function(media, footprint_terrain, film_roll, photo_year,
                             table = aoi_rotation_table()) {
  # NULL and character(0) are different states and only one of them is legal. A
  # frame set with no rows gives an empty result, which is right. A frame set with
  # no `media` COLUMN gives NULL, and every frame would then be classified digital
  # and handed no rotation, which sends every film frame to fly's refusal with
  # nothing saying why.
  if (is.null(media) || is.null(film_roll)) {
    stop("`media` or `film_roll` is absent, so film frames cannot be told from ",
         "digital ones and no per-roll rotation can be looked up. Delete the AOI's ",
         "centroid and neighbour caches (data/centroids/<id>.parquet, ",
         "data/neighbours/<id>.parquet) and re-run 01_fetch.R for it.",
         call. = FALSE)
  }

  film <- !is.na(media) & grepl("^Film", media)

  # An unrecognised terrain route means fly has changed under us. Abort rather
  # than classify on a string this code has never seen.
  seen <- stats::na.omit(unique(footprint_terrain))
  unknown <- setdiff(seen, aoi_terrain_values())
  if (length(unknown)) {
    stop("fly returned unrecognised `footprint_terrain` value(s): ",
         paste(unknown, collapse = ", "), ".\n",
         "Known: ", paste(aoi_terrain_values(), collapse = ", "), ". ",
         "The rotation assignment and the report both key on this vocabulary, so ",
         "a new sizing route has to be read before it is classified.",
         call. = FALSE)
  }

  # One fact, two sources: the catalogue says what the medium was and fly says
  # which route sized it. Film by the catalogue and GSD-sized by fly means one of
  # the two is wrong, and guessing which is how a quarter-turn error ships.
  clash <- film & !is.na(footprint_terrain) & footprint_terrain == "gsd_scaled"
  if (any(clash)) {
    stop(
      sum(clash), " frame(s) are film by the catalogue's `media` but were ",
      "sized by fly's digital GSD route. Which rotation applies cannot be ",
      "decided for them, and a wrong one georeferences the picture a quarter ",
      "turn out with nothing downstream reporting it.",
      call. = FALSE
    )
  }

  hit <- match(film_roll, table$film_roll)
  measured <- film & !is.na(hit)
  default  <- aoi_rotation_default(film_roll, photo_year)
  assumed  <- film & is.na(hit) & !is.na(default)

  rotation <- rep(NA_integer_, length(media))
  source   <- rep(NA_character_, length(media))
  rotation[measured] <- table$rotation[hit[measured]]
  source[measured]   <- table$rotation_source[hit[measured]]
  rotation[assumed]  <- default[assumed]
  source[assumed]    <- "assumed_by_series"

  data.frame(rotation = rotation, rotation_source = source)
}

#' Film frames withheld for want of a rotation (#54)
#'
#' A film roll with no measured rotation and no series default (the 1963 `bc4xxx`
#' rolls in morr_ff04's window) has an unknown scan orientation, and a
#' wrong guess is a quarter or half turn: withheld until the roll has a
#' rotation (owner, 2026-12-04).
#' Keyed on publication itself, not on `selection_basis`, which labels a published
#' frame that still reaches the AOI "footprint": a frame already published is never
#' withheld here, and falls through to 01's refusal of a selected frame with no
#' rotation.
aoi_rotation_withheld <- function(media, rotation, airp_id, published_ids) {
  !is.na(media) & grepl("^Film", media) & is.na(rotation) &
    !(as.character(airp_id) %in% published_ids)
}

#' Film rolls withdrawn from the collection until they are placed (#94)
#'
#' `data-raw/withdrawn_roll.csv`, one row per roll, kept by hand. A frame on one is
#' withheld even where it is already published, and `05_stac_register.py` drops exactly
#' those frames' links from the collection. Refused when absent or malformed: a roll
#' misread here would be built again, and only 05 would stop, hours later. So the roll is
#' taken by a pattern each line must match whole, the same one `load_withdrawn_rolls()`
#' uses in 05, and not by `read.csv()`, which reads a comma or a quote too many as other
#' rows. A list with no rows is a list of none.
aoi_withdrawn_rolls <- function(path = "data-raw/withdrawn_roll.csv") {
  if (!file.exists(path)) {
    stop("Withdrawn-roll list not found: ", path, call. = FALSE)
  }
  lines <- readLines(path, warn = FALSE)
  bom <- "^\xef\xbb\xbf"  # the byte order mark Excel writes, first in the file or a character
  if (length(lines)) lines[1] <- sub(bom, "", lines[1], useBytes = TRUE)
  lines <- lines[!grepl("^#|^[ \t]*$", lines, perl = TRUE, useBytes = TRUE)]
  if (!length(lines) || gsub('"', "", lines[1], fixed = TRUE) != "film_roll,reason,issue,date") {
    stop(path, " does not start with the header film_roll,reason,issue,date", call. = FALSE)
  }
  field <- '("([^"]|"")*"|[^",#]*)'
  row <- paste0('^("?)([a-z]+[0-9]+)\\1(,', field, "){3}$")
  bad <- !grepl(row, lines[-1], perl = TRUE, useBytes = TRUE)
  if (any(bad)) {
    stop(path, ": ", sum(bad), " line(s) are not a roll, a reason, an issue and a date, e.g. ",
         lines[-1][bad][1], "\nA roll is letters then digits, with no space. Quote the whole ",
         "of a reason that holds a comma, a quote or a #.", call. = FALSE)
  }
  roll <- sub(row, "\\2", lines[-1], perl = TRUE, useBytes = TRUE)
  if (anyDuplicated(roll)) {
    stop(path, ": listed twice: ", paste(unique(roll[duplicated(roll)]), collapse = ", "),
         call. = FALSE)
  }
  roll
}

#' Which frames are on a withdrawn roll
aoi_withdrawn <- function(film_roll, rolls) !is.na(film_roll) & film_roll %in% rolls

#' Which fly and which commit of this pipeline produced a run (#30)
#'
#' Stamped on every window row by `01_fetch.R`, carried into the COG tags by
#' `03_cog.py` and onto the items by `05_stac_register.py`, so a published frame
#' names the code that sized and placed it. A dirty tree is recorded as
#' `<commit>-dirty-<digest of the uncommitted change>` (scripts/pipeline_sha.sh),
#' so two different uncommitted states never share a label.
#'
#' The fly SHA is the one pak or remotes recorded at install; a fly installed
#' from a local checkout has none, and that is refused rather than published
#' as a version string alone.
aoi_provenance <- function() {
  d <- utils::packageDescription("fly")
  fly_remote <- d$RemoteSha
  if (is.null(fly_remote) || !nzchar(fly_remote)) {
    stop("The installed fly records no RemoteSha, so the items could not name the ",
         "fly that built them. Install it from GitHub:\n",
         "  pak::pak(\"NewGraphEnvironment/fly\")", call. = FALSE)
  }
  # One definition, shared with 03_cog.py: scripts/pipeline_sha.sh.
  sha <- system2("bash", "scripts/pipeline_sha.sh", stdout = TRUE)
  if (!is.null(attr(sha, "status")) || length(sha) != 1L || !nzchar(sha)) {
    stop("scripts/pipeline_sha.sh did not report a commit.", call. = FALSE)
  }
  list(
    fly_version  = as.character(d$Version),
    fly_sha      = substr(fly_remote, 1, 12),
    pipeline_sha = sha
  )
}

#' Every item id the published collection carries
#'
#' From `data/catalogue/published.parquet`, the catalogue rows `06_catalogue_fetch.R`
#' keyed to the live `collection.json`. One snapshot, read by every AOI, so the
#' union 01_fetch.R selects on is the same set in every AOI. Refused when absent:
#' without it the union silently becomes "new selection only".
aoi_published_ids <- function(path = "data/catalogue/published.parquet") {
  if (!file.exists(path)) {
    stop("No published-id snapshot at ", path, ". Run 06_catalogue_fetch.R, which ",
         "keys it to the live collection.json.", call. = FALSE)
  }
  as.character(arrow::read_parquet(path, col_select = "airp_id")$airp_id)
}

#' The published collection, as the bucket serves it
aoi_collection_url <- function() {
  "https://stac-airphoto-bc.s3.us-west-2.amazonaws.com/collection.json"
}

#' Item ids a collection links, from a parsed `collection.json` or a path to one
#'
#' An id is the href's basename without its extension, URL-decoded: the
#' derivation `05_stac_register.py::link_id()` uses, shared with
#' `06_catalogue_fetch.R` so the snapshot and the check agree about what an id is.
aoi_collection_item_ids <- function(collection) {
  if (is.character(collection)) {
    collection <- jsonlite::fromJSON(collection, simplifyVector = FALSE)
  }
  hrefs <- vapply(Filter(function(l) identical(l$rel, "item"), collection$links),
                  function(l) l$href, character(1))
  sub("\\.[^.]*$", "", basename(utils::URLdecode(hrefs)))
}

#' Item ids in an `aws s3 ls` listing: the `<id>.json` keys, nothing else
#'
#' The listing also prints a `PRE <folder>/` line for each folder under the prefix.
aoi_backup_ids <- function(listing) {
  key <- sub("^[0-9-]+ +[0-9:]+ +[0-9]+ ", "", listing)
  sub("\\.json$", "", grep("^[0-9]+\\.json$", key, value = TRUE))
}

#' Refuse a backup that lacks any published item JSON or receipt (#86)
#'
#' By id, not by count: an item JSON the collection does not link would otherwise
#' stand in for a missing one, as the `PRE receipts/` line did.
aoi_backup_check <- function(ids, items, receipts) {
  if (!length(ids)) stop("The published collection links no items", call. = FALSE)
  held <- list("item JSON" = aoi_backup_ids(items), receipt = aoi_backup_ids(receipts))
  for (what in names(held)) {
    missing <- setdiff(ids, held[[what]])
    if (length(missing)) {
      stop("The backup lacks ", length(missing), " published ", what, "(s) of ",
           length(ids), " (e.g. ", paste(utils::head(missing, 5), collapse = ", "),
           "); refusing to overwrite them.", call. = FALSE)
    }
  }
  invisible(lengths(held))
}

#' The live collection's item ids, downloaded to a tempfile first (a URL handed to
#' a reader goes through R's 60 s connection timeout). Anything but HTTP 200 stops.
aoi_live_item_ids <- function(url = aoi_collection_url()) {
  tmp <- tempfile(fileext = ".json")
  on.exit(unlink(tmp), add = TRUE)
  res <- curl::curl_fetch_disk(url, tmp, handle = curl::new_handle(timeout_ms = 120000))
  if (res$status_code != 200L) stop("HTTP ", res$status_code, " for ", url, call. = FALSE)
  aoi_collection_item_ids(tmp)
}

#' Refuse a published-id snapshot that is not the live collection's (#37)
#'
#' `01_fetch.R` selects footprint overlap union published, less the withdrawn rolls
#' (#94), and reads "published"
#' from the snapshot. One that is behind the live collection drops a published
#' frame whose footprint moved off its AOI, and only 05's `--require-all-published`
#' would notice, hours later. So the two id sets must be equal before any
#' selection. A collection that cannot be read is a refusal, not a pass.
aoi_published_check <- function(snapshot = "data/catalogue/published.parquet",
                                fetch = aoi_live_item_ids) {
  remedy <- paste0("Re-run scripts/06_catalogue_fetch.R, which keys ", snapshot,
                   " to the live collection.json, then run 01_fetch.R again.")
  live <- tryCatch(as.character(fetch()), error = function(e) {
    stop("Could not read the live collection to check the published-id snapshot (",
         conditionMessage(e), "). ", remedy, call. = FALSE)
  })
  if (!length(live)) {
    stop("The live collection links no items, so the published-id snapshot cannot be ",
         "checked against it. ", remedy, call. = FALSE)
  }
  snap <- aoi_published_ids(snapshot)
  missing <- setdiff(live, snap)
  extra <- setdiff(snap, live)
  if (length(missing) || length(extra)) {
    stop("The published-id snapshot is not the live collection: ", length(missing),
         " published id(s) missing from it",
         if (length(missing)) paste0(" (e.g. ", paste(utils::head(missing, 5), collapse = ", "), ")"),
         ", and ", length(extra), " id(s) in it no longer published",
         if (length(extra)) paste0(" (e.g. ", paste(utils::head(extra, 5), collapse = ", "), ")"),
         ". ", remedy, call. = FALSE)
  }
  invisible(snap)
}

#' A digest of each footprint ring, the raster's shape on the ground
#'
#' Size, position and bearing in one value: a rebuilt DEM, a refreshed catalogue
#' row or a new fly build that moves a footprint changes it, and float noise does
#' not (EPSG:3005 coordinates rounded to the centimetre, all positive in BC, so no
#' negative zero). `01_fetch.R` stamps it on the window, `02_georef.R` asserts the
#' footprints it hands fly_georef() reproduce it and records it in the manifest,
#' and `03_cog.py` refuses a GeoTIFF whose recorded digest is not the window's.
#' `NA` for an empty footprint.
aoi_footprint_digest <- function(fp) {
  fp <- sf::st_transform(fp, 3005)
  vapply(seq_len(nrow(fp)), function(i) {
    xy <- sf::st_coordinates(sf::st_geometry(fp)[i])
    if (!nrow(xy)) return(NA_character_)
    digest::digest(paste(sprintf("%.2f", xy[, c("X", "Y"), drop = FALSE]), collapse = ","),
                   algo = "sha256", serialize = FALSE)
  }, character(1))
}

#' What each GeoTIFF on disk was written from, and by what
#'
#' `fly_georef(overwrite = FALSE)` reuses any GeoTIFF already at its path, which
#' is right for an unchanged frame and wrong for one whose rotation or bearing has
#' moved, or whose footprint ring has (a digest of it, so a rebuilt DEM or
#' refreshed catalogue row that leaves the bearing alone still counts), or whose
#' source JPG has. `02_georef.R` records those inputs here on every write and
#' regenerates a GeoTIFF whose recorded inputs differ; `03_cog.py` refuses a
#' GeoTIFF the manifest does not vouch for. Global, like the tree it describes.
#'
#' The fly (`fly_version`, `fly_sha`) and pipeline commit (`pipeline_sha`) that
#' wrote it are provenance, not inputs (#53): a GeoTIFF whose inputs are unchanged
#' is reused across a fly bump, and 03 and 05 publish it under the fly and commit
#' recorded here. `georef_reuse-check.R` is what shows a new fly warps an unchanged
#' footprint to the same raster (`aoi_georef_reuse_checked()`).
aoi_georef_manifest_path <- function() file.path("data", "raw", "georef", "manifest.csv")

#' Each source JPG's md5 and sha256, from one read of its bytes, or a refusal
#'
#' Both hashes describe the same bytes, the ones fly then warps. The sha256 (lower
#' case hex) is what a provenance receipt names as the input (#52, #62); the md5
#' stays the reuse key. A file that is missing, empty, or does not both open with
#' a JPEG's start-of-image marker and close with its end-of-image marker (an error
#' page, a cut-short download) is refused, every such path named, before anything
#' is deleted or warped. All 20,999 sources published by v1.2.0 pass (2026-12-05).
aoi_source_hashes <- function(paths) {
  out <- aoi_source_inspect(paths)
  bad <- !is.na(out$why)
  if (any(bad)) {
    stop(sum(bad), " source thumbnail(s) cannot be used: ",
         paste0(out$source[bad], " (", out$why[bad], ")", collapse = "; "),
         ". Delete each and re-run 01_fetch.R for its AOI, which downloads it again.",
         call. = FALSE)
  }
  out[, c("source", "source_md5", "source_sha256")]
}

#' `aoi_source_hashes()` without the refusal: one row per path, with `why` it
#' cannot be used (NA when it can) and blank hashes where it cannot. For callers
#' that report a broken file rather than stop on it: 01 after a download, and the
#' manifest backfill.
aoi_source_inspect <- function(paths) {
  n <- length(paths)
  out <- tibble::tibble(source = as.character(paths), source_md5 = character(n),
                        source_sha256 = character(n), why = NA_character_)
  for (i in seq_len(n)) {
    p <- out$source[i]
    size <- if (file.exists(p)) file.size(p) else NA_real_
    if (is.na(size)) { out$why[i] <- "missing"; next }
    if (size == 0) { out$why[i] <- "empty"; next }
    b <- readBin(p, "raw", size)
    if (length(b) != size) { out$why[i] <- "short read"; next }
    soi <- size >= 3 && identical(b[1:3], as.raw(c(0xff, 0xd8, 0xff)))
    eoi <- size >= 2 && identical(b[(size - 1):size], as.raw(c(0xff, 0xd9)))
    if (!soi) { out$why[i] <- "not a JPEG (no start-of-image marker)"; next }
    if (!eoi) { out$why[i] <- "cut short (no end-of-image marker)"; next }
    out$source_md5[i] <- digest::digest(b, algo = "md5", serialize = FALSE)
    out$source_sha256[i] <- digest::digest(b, algo = "sha256", serialize = FALSE)
  }
  out
}

#' Delete every fetched thumbnail on disk that is not a whole JPEG, and mark it failed
#'
#' `fly_fetch()` counts any non-empty file as downloaded, and skips one already on
#' disk; a transfer cut short it reports failed but leaves on disk. 02 takes every
#' `.jpg` on disk that matches the selection, whatever 01 ledgered, so any of these
#' would reach 02 and stop it (#62). Every row whose file exists is inspected,
#' failed ones included: a broken file is removed and its frame marked failed, so
#' 01 ledgers it `fetch_failed` and the next 01 downloads it again.
#' `fetch_results` is `fly_fetch()`'s: `airp_id`, `dest`, `success`.
aoi_fetch_drop_broken <- function(fetch_results) {
  on_disk <- which(!is.na(fetch_results$dest) & file.exists(fetch_results$dest))
  if (!length(on_disk)) return(fetch_results)
  ins <- aoi_source_inspect(fetch_results$dest[on_disk])
  bad <- on_disk[!is.na(ins$why)]
  if (!length(bad)) return(fetch_results)
  message("  ", length(bad), " fetched thumbnail(s) are not whole JPEGs; deleted and ",
          "counted as failed: ",
          paste0(fetch_results$dest[bad], " (", ins$why[!is.na(ins$why)], ")", collapse = "; "))
  unlink(fetch_results$dest[bad])
  kept <- fetch_results$dest[bad][file.exists(fetch_results$dest[bad])]
  if (length(kept)) {
    stop("Could not delete ", length(kept), " broken thumbnail(s), e.g. ",
         paste(utils::head(kept, 3), collapse = ", "), ".", call. = FALSE)
  }
  fetch_results$success[bad] <- FALSE
  fetch_results
}

#' Fill `source_sha256` on manifest rows that lack it, from the JPGs on disk (#62)
#'
#' Only where the file still hashes to the row's `source_md5`: a row whose source
#' is missing, broken or changed gets none, and is returned in `reported` with why,
#' never refused. Nothing is downloaded. Rows that have a value keep it, so a
#' second run changes nothing. `manifest` is read as text (every column).
aoi_georef_manifest_add_sha256 <- function(manifest) {
  if (!"source_sha256" %in% names(manifest)) manifest$source_sha256 <- NA_character_
  manifest$source_sha256[!is.na(manifest$source_sha256) & !nzchar(manifest$source_sha256)] <- NA
  todo <- which(is.na(manifest$source_sha256))
  ins <- aoi_source_inspect(manifest$source[todo])
  why <- ins$why
  # NA-safe: a blank source_md5 matches nothing (round 2), never everything.
  was <- manifest$source_md5[todo]
  why[is.na(why) & (is.na(was) | !nzchar(was) | ins$source_md5 != was)] <-
    "md5 no longer matches source_md5"
  fill <- is.na(why)
  manifest$source_sha256[todo[fill]] <- ins$source_sha256[fill]
  list(manifest = manifest,
       filled = sum(fill),
       reported = tibble::tibble(dest = manifest$dest[todo[!fill]],
                                 source = manifest$source[todo[!fill]],
                                 why = why[!fill]))
}

#' Text to doubles, exactly
#'
#' The double each decimal was written from. R's own parse (`as.numeric()`, and
#' readr's) reads some 17-digit decimals as the double beside it, so a table read
#' and written back changed on rows nobody touched: 2,005 of the georef manifest's
#' 20,999 (#70). arrow's parse is correctly rounded. Text that is no number aborts
#' rather than becoming NA.
aoi_dbl <- function(x) {
  as.vector(arrow::Array$create(as.character(x), type = arrow::utf8())$cast(arrow::float64()))
}

aoi_georef_manifest_read <- function() {
  empty <- tibble::tibble(dest = character(), airp_id = character(),
                          rotation = integer(), footprint_bearing = double(),
                          footprint_digest = character(), fly_version = character(),
                          fly_sha = character(), pipeline_sha = character(),
                          source = character(), source_md5 = character(),
                          source_sha256 = character(), fly_commit = character(),
                          r_version = character(), sf_version = character(),
                          sf_gdal = character(), terra_version = character(),
                          terra_gdal = character())
  path <- aoi_georef_manifest_path()
  if (!file.exists(path)) return(empty)
  m <- readr::read_csv(path, col_types = readr::cols(.default = "c"),
                       show_col_types = FALSE)
  # By name, never by position. A manifest from before a column was added reads
  # with that column NULL, every comparison in 02 goes zero-length, nothing is
  # regenerated, and the manifest is then rewritten vouching for the old raster.
  if (!identical(names(m), names(empty))) {
    stop("Georef manifest at ", path, " has columns ", paste(names(m), collapse = ", "),
         "; expected ", paste(names(empty), collapse = ", "), ". A manifest from before ",
         "fly_version (#53), source_sha256 (#62) or fly_commit and the R toolchain ",
         "(#52) is brought forward by ",
         "scripts/georef_manifest-migrate.R. ",
         "Otherwise delete it: every GeoTIFF is then regenerated on the next ",
         "02_georef.R.", call. = FALSE)
  }
  m$rotation <- as.integer(m$rotation)
  m$footprint_bearing <- aoi_dbl(m$footprint_bearing)
  m
}

aoi_georef_manifest_write <- function(manifest) {
  path <- aoi_georef_manifest_path()
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  manifest$airp_id <- as.character(manifest$airp_id)
  tmp <- paste0(path, ".tmp")
  readr::write_csv(manifest[order(manifest$dest, method = "radix"), ], tmp, na = "")
  if (!file.rename(tmp, path)) stop("Could not write ", path, call. = FALSE)
  invisible(manifest)
}

# --- Georeferencing in parallel (#55) --------------------------------------
# One job per year, run on PSOCK workers: first every year's footprints (the
# check that fly derives the bearing and footprint 01_fetch.R recorded), then,
# once every year has passed, every year's fly_georef(). A year is never split.
# fly_georef() footprints the whole window it is handed before it warps, and a
# footprint costs more than the warps a split would share out: sampling the DEM
# under each frame (fly_dem_sample(), two terra::extract() calls over ~210,000
# cells per frame at 1:60,000) took 25 s for a 19-frame window and 65 s for a
# 462-frame one, against ~0.15 s to warp a frame (measured 2026-12-04, #55).
#
# PSOCK workers, never forks: a forked child cannot use GDAL's curl handles on
# macOS and aborts while its wrapper exits 0 (fly#54). Each worker caps its GDAL
# cache, because GDAL otherwise reserves its own ~3.3 GB per process (fly#58).

#' Memory one georef worker may use, for the default worker count: 1 GiB, over a
#' measured worker peak RSS of 725 MB (524 frames on 8 workers, 2026-12-04, #55).
aoi_georef_worker_budget <- function() 1 * 2^30

#' Default worker count: cores less two, and no more than half the RAM at
#' `aoi_georef_worker_budget()` each. At least 1.
aoi_georef_workers <- function() {
  cores <- parallel::detectCores()
  if (is.na(cores)) cores <- 1L
  ram <- suppressWarnings(tryCatch(
    as.numeric(system2("sysctl", c("-n", "hw.memsize"), stdout = TRUE, stderr = FALSE)),
    error = function(e) NA_real_))
  if (length(ram) != 1 || is.na(ram)) {
    mi <- tryCatch(readLines("/proc/meminfo", n = 1), error = function(e) "")
    ram <- suppressWarnings(as.numeric(sub("^MemTotal:\\s+([0-9]+) kB.*$", "\\1", mi)) * 1024)
  }
  by_ram <- if (length(ram) == 1 && !is.na(ram)) floor(0.5 * ram / aoi_georef_worker_budget()) else Inf
  as.integer(max(1, min(cores - 2, by_ram)))
}

#' Parse `--workers=N` out of a script's arguments
#'
#' Returns `list(workers, args)`, `args` being what is left for `aoi_ids()`. A
#' missing flag gives `aoi_georef_workers()`; anything but a whole number >= 1
#' aborts.
aoi_workers_arg <- function(args = commandArgs(trailingOnly = TRUE)) {
  flag <- grepl("^--workers=", args)
  if (!any(flag)) return(list(workers = aoi_georef_workers(), args = args))
  raw <- sub("^--workers=", "", args[flag])
  if (length(raw) != 1 || !grepl("^[0-9]{1,3}$", raw) || as.integer(raw) < 1L) {
    stop("--workers takes one whole number of at least 1, got: ",
         paste(args[flag], collapse = " "), call. = FALSE)
  }
  list(workers = as.integer(raw), args = args[!flag])
}

#' The frames a window is padded with, so each bearing is the whole roll's
#'
#' Of `roll_rows` (every catalogue frame on the window's rolls), those within `reach`
#' frame numbers of a window frame and not in the window. `fly_bearing()` takes a
#' heading from the next frame or the previous one, and since fly 0.20 decides whether
#' a frame ends its flight line from the step before that, so it reads from i-2 to
#' i+1. At reach 1 a frame at a window's edge could be turned differently in two AOIs'
#' windows; at 2 it cannot (#64).
aoi_roll_neighbours <- function(window, roll_rows, reach = 2L) {
  key <- function(roll, frame) paste(roll, suppressWarnings(as.numeric(frame)))
  frame <- suppressWarnings(as.numeric(window$frame_number))
  steps <- setdiff(seq(-reach, reach), 0)
  wanted <- unlist(lapply(steps, function(d) key(window$film_roll, frame + d)))
  roll_rows[key(roll_rows$film_roll, roll_rows$frame_number) %in% wanted &
              !roll_rows$airp_id %in% window$airp_id, ]
}

#' Refuse to georeference while two AOIs' windows disagree on a frame they share (#64)
#'
#' Runs `scripts/window_agree-check.py`, which applies 03's own refusals: 02 deletes a
#' published GeoTIFF whose footprint moved, before 03 can refuse the window that moved
#' it. Windows built at another commit than this one, or at more than one, are refused
#' too, so 01 must have run for every AOI since the code last changed.
aoi_windows_agree <- function(run = function() {
                                system2("uv", c("run", "--locked", "python",
                                                "scripts/window_agree-check.py"))
                              }) {
  status <- run()
  if (!identical(as.integer(status), 0L)) {
    stop("The windows cannot be georeferenced from: scripts/window_agree-check.py exited ",
         status, " (its reason is above). Nothing was deleted or warped.", call. = FALSE)
  }
  invisible(TRUE)
}

#' What 02_georef.R georeferences an AOI from, read and checked before any work
#'
#' The selected set and the whole fetch window 01_fetch.R wrote, the ledger,
#' the cached DEM, this run's provenance, and the selected thumbnails on disk
#' (`fetch_result`, in fly_fetch()'s shape). Shared with
#' scripts/georef_parallel-check.R and scripts/georef_reuse-check.R so they read
#' exactly what the stage does. Both pass `require_fly = FALSE`: the first compares
#' serial with parallel under one fly, the second one fly with another, so a window
#' sized by another fly does not bear on either.
aoi_georef_inputs <- function(id, require_fly = TRUE) {
  sel_path <- aoi_path("selected", id)
  if (!file.exists(sel_path)) {
    stop("No selected set for '", id, "' at ", sel_path,
         " — run 01_fetch.R first.", call. = FALSE)
  }

  selected <- aoi_centroids_as_sf(arrow::read_parquet(sel_path))
  selected$year <- as.integer(selected$photo_year)

  # The whole fetch window, as 01_fetch.R sized it. fly_georef() builds its own
  # footprints from whatever `photos_sf` it is handed, and fly_bearing() needs a
  # neighbour ADJACENT by frame_number — so handing it the thinned selected set
  # lost bearings the ledger had recorded, and wrote those frames axis-aligned
  # (#28: 1 of 88 on se_c). Handed the window, it footprints the intact rolls and
  # georeferences only the frames in `fetch_result`.
  win_path <- aoi_path("window", id)
  if (!file.exists(win_path)) {
    stop("No window for '", id, "' at ", win_path, " — re-run 01_fetch.R.",
         call. = FALSE)
  }
  window <- aoi_centroids_as_sf(arrow::read_parquet(win_path))
  window$year <- as.integer(window$photo_year)

  if (!all(c("rotation", "rotation_source") %in% names(window))) {
    stop("Window for '", id, "' has no per-roll `rotation` — re-run 01_fetch.R.",
         call. = FALSE)
  }

  # Selection and georeferencing must be one fly. A window sized by another build
  # would be georeferenced on footprints that differ from the ones that selected
  # it, and the items would name a fly that did only half the work.
  prov <- aoi_provenance()
  if (require_fly && !identical(unique(window$fly_sha), prov$fly_sha)) {
    stop("Window for '", id, "' was sized with fly ", paste(unique(window$fly_sha), collapse = ", "),
         " but fly ", prov$fly_sha, " is installed. Re-run 01_fetch.R ", id, ".",
         call. = FALSE)
  }

  # --- The ledger, read and checked before any work -----------------------
  # Up here rather than beside the write at the end of the loop: the schema
  # refusal tells the operator to re-run 01_fetch.R, and it used to arrive after
  # fly_georef() had already written every GeoTIFF for the AOI.

  ledger <- aoi_ledger_read(id)
  aoi_ledger_check_cols(ledger, id)
  aoi_ledger_check_id(ledger, id)

  # Built at fetch time, read here. Resolving the AOI polygon to build one would
  # open a `fresh` database connection for a watershed AOI, which this stage has
  # no other reason to need.
  dem <- aoi_dem(id)

  # --- What actually made it to disk --------------------------------------

  thumb_files <- list.files(file.path("data", "raw", "thumbs"),
                            pattern = "\\.jpg$", recursive = TRUE,
                            full.names = TRUE)

  fetch_result <- tibble::tibble(
    airp_id = selected$airp_id[match(
      basename(thumb_files),
      basename(selected$thumbnail_image_url)
    )],
    dest = thumb_files,
    success = TRUE
  ) |> tidyr::drop_na(airp_id)

  list(selected = selected, window = window, ledger = ledger, dem = dem,
       prov = prov, fetch_result = fetch_result)
}

#' Build an AOI's georef jobs, checking every year before any frame is warped
#'
#' For each year with frames on disk: the frames (`fr`) and the year's whole roll
#' window (`ph`). fly footprints every year's window (on `cl` when given), and
#' each year is checked to have the bearing and footprint 01_fetch.R recorded.
#' Returns `jobs` (one per year: `year`, `fr`, `ph`, `dest_dir`, `dem_path`) and
#' `want`, the manifest row each frame gets if it is written. Writes nothing:
#' `dest_root` is where the GeoTIFFs would go, so a check can point it at a temp
#' dir. `check = FALSE` skips the bearing, footprint and rotation checks, for the two
#' check scripts (see `aoi_georef_inputs()`).
aoi_georef_jobs <- function(id, selected, window, fetch_result, ledger, dem_path,
                            prov, cl = NULL,
                            dest_root = file.path("data", "raw", "georef", "thumbs"),
                            check = TRUE) {
  years <- sort(unique(
    selected$year[selected$airp_id %in% fetch_result$airp_id]
  ))
  specs <- list()
  for (yr in years) {
    ids_yr <- selected$airp_id[selected$year == yr]
    fr <- dplyr::filter(fetch_result, airp_id %in% ids_yr)
    if (nrow(fr) == 0) next
    # Every window frame on the rolls being written, whatever its year, rather
    # than the selected set. fly_bearing() groups by roll, so this is the set the
    # ledger's bearings came from, and it needs no assumption that a roll was
    # flown within one year.
    rolls <- unique(selected$film_roll[selected$airp_id %in% fr$airp_id])
    ph <- window[window$film_roll %in% rolls, ]
    specs[[length(specs) + 1]] <- list(year = yr, fr = fr, ph = ph,
                                       dest_dir = file.path(dest_root, yr),
                                       dem_path = dem_path)
  }

  # Prove it rather than argue it: the bearing fly will derive must be the one
  # the ledger records for every frame about to be written. fly_georef() calls
  # fly_footprint() on exactly these inputs internally.
  # Every source is read and hashed before the footprints, the slow part, so a
  # broken file stops the run at once and before anything is deleted (#62).
  hashes <- aoi_source_hashes(unlist(lapply(specs, function(s) s$fr$dest)))
  # Who writes each frame (#52): fly's full commit and the R toolchain, read once, here,
  # where the rows are built. That the window was sized with this fly is
  # aoi_georef_inputs()'s check.
  writer <- aoi_georef_writer()

  message("  footprinting ", length(specs), " year(s)")
  fps <- aoi_georef_run(specs, cl = cl, fun = aoi_georef_footprint_job, combine = FALSE)

  wants <- list()
  for (k in seq_along(specs)) {
    yr <- specs[[k]]$year
    fr <- specs[[k]]$fr
    fp <- fps[[k]]
    led <- ledger[match(fr$airp_id, ledger$airp_id), ]
    now <- fp$footprint_bearing[match(fr$airp_id, fp$airp_id)]
    was <- suppressWarnings(as.numeric(led$footprint_bearing))
    drift <- !((is.na(now) & is.na(was)) |
                 (!is.na(now) & !is.na(was) & abs(now - was) < 1e-6))
    if (check && any(drift)) {
      stop(sum(drift), " frame(s) in ", yr, " would be georeferenced on a bearing ",
           "other than the one the ledger records (e.g. airp_id ",
           paste(utils::head(fr$airp_id[drift], 5), collapse = ", "), "). ",
           "Re-run 01_fetch.R ", id, " so both come from the same window.",
           call. = FALSE)
    }

    # The manifest records the ledger's rotation; fly warps on the window's, and 03
    # vouches against it (#59). 01 writes both, so a difference means one is stale.
    win_rot <- as.integer(window$rotation[match(fr$airp_id, window$airp_id)])
    turned <- !((is.na(led$rotation) & is.na(win_rot)) |
                  (!is.na(led$rotation) & !is.na(win_rot) & led$rotation == win_rot))
    if (check && any(turned)) {
      stop(sum(turned), " frame(s) in ", yr, " have one rotation in the ledger and ",
           "another in the window (e.g. airp_id ",
           paste(utils::head(fr$airp_id[turned], 5), collapse = ", "), "). ",
           "Re-run 01_fetch.R ", id, ", which writes both.", call. = FALSE)
    }

    dest <- file.path(specs[[k]]$dest_dir, sub("\\.[^.]+$", ".tif", basename(fr$dest)))
    # The footprint ring itself, digested, so a change of size or position that
    # leaves the bearing alone — a rebuilt DEM, a refreshed catalogue row — still
    # regenerates the GeoTIFF. Rounded to the centimetre so float noise does not.
    # ...and must be the footprint 01_fetch.R selected on, to the centimetre.
    fp_digest <- aoi_footprint_digest(fp[match(fr$airp_id, fp$airp_id), ])
    was_digest <- window$footprint_digest[match(fr$airp_id, window$airp_id)]
    moved <- !((is.na(fp_digest) & is.na(was_digest)) |
                 (!is.na(fp_digest) & !is.na(was_digest) & fp_digest == was_digest))
    if (check && any(moved)) {
      stop(sum(moved), " frame(s) in ", yr, " would be georeferenced on a footprint ",
           "other than the one 01_fetch.R selected on (e.g. airp_id ",
           paste(utils::head(fr$airp_id[moved], 5), collapse = ", "), "). ",
           "Re-run 01_fetch.R ", id, ".", call. = FALSE)
    }
    wants[[k]] <- tibble::tibble(
      dest = dest, airp_id = as.character(fr$airp_id),
      rotation = as.integer(led$rotation), footprint_bearing = now,
      footprint_digest = fp_digest,
      fly_version = prov$fly_version,
      fly_sha = prov$fly_sha,
      pipeline_sha = prov$pipeline_sha,
      source = fr$dest,
      source_md5 = hashes$source_md5[match(fr$dest, hashes$source)],
      source_sha256 = hashes$source_sha256[match(fr$dest, hashes$source)],
      !!!writer)
    message("  ", yr, ": ", nrow(fr), " thumbnails (", nrow(specs[[k]]$ph),
            " window frames footprinted)")
  }
  want <- dplyr::bind_rows(wants)
  # Two frames with one output would be written by two workers at once; serially
  # the second reused the first's file. fetch_result matches thumbnails by basename.
  dup <- unique(want$dest[duplicated(want$dest)])
  if (length(dup)) {
    stop(length(dup), " GeoTIFF path(s) would be written for more than one frame (e.g. ",
         paste(utils::head(dup, 5), collapse = ", "), ").", call. = FALSE)
  }
  list(jobs = specs, want = want)
}

#' Make the manifest vouch for nothing this run is about to write
#'
#' A GeoTIFF already on disk is reused by fly_georef(overwrite = FALSE). That is
#' only safe if it was written from the same inputs, so each one is recorded in
#' the manifest and deleted here when its rotation, bearing, footprint or source
#' has changed since: a changed rotation table then reaches the raster.
#'
#' The fly and pipeline commit that wrote it are not inputs (#53), with two
#' exceptions, each of which regenerates the file:
#' - a GeoTIFF written by another fly, unless `checked` (the fly pairs
#'   `georef_reuse-check.R` passed, `aoi_georef_reuse_checked()`) holds that pair;
#' - a GeoTIFF written from a dirty tree (`-dirty-` in its pipeline_sha) by any
#'   run but this one, since no commit names the code that wrote it.
#' Returns `manifest` and `reused`, the paths in `want` kept on disk, whose fly and
#' pipeline `aoi_georef_manifest_merge()` keeps from their rows.
#'
#' Then every row for a path in `want` now absent is dropped. Those are the paths this
#' run writes. fly renames each GeoTIFF into place once it is whole (0.24.3, #68), so a
#' run cut short leaves nothing unfinished at a GeoTIFF's own name, but it can leave
#' whole files it never recorded. An old row for such a path would vouch for it under the fly and commit
#' that wrote the file before it. With no row, the next run regenerates it and 03
#' refuses it, however the run ended (an error, a kill, an interrupt). A master killed
#' outright leaves its workers writing; `aoi_georef_orphans_refuse()` keeps the next
#' run from starting until they are gone.
#' Write the result before warping; rows return through
#' `aoi_georef_manifest_merge()` only for frames written.
aoi_georef_manifest_unvouch <- function(manifest, want,
                                        checked = aoi_georef_reuse_checked()) {
  if (!nrow(want)) return(list(manifest = manifest, reused = character()))
  had <- manifest[match(want$dest, manifest$dest), ]
  # Element-wise, NA equal to NA and to nothing else.
  eq <- function(a, b) (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) & a == b)
  fly_ok <- eq(had$fly_sha, want$fly_sha) |
    paste(had$fly_sha, want$fly_sha) %in% paste(checked$from_fly_sha, checked$to_fly_sha)
  clean <- eq(had$pipeline_sha, want$pipeline_sha) |
    (!is.na(had$pipeline_sha) & !grepl("-dirty-", had$pipeline_sha, fixed = TRUE))
  same <- !is.na(had$dest) &
    eq(had$rotation, want$rotation) &
    eq(round(had$footprint_bearing, 6), round(want$footprint_bearing, 6)) &
    eq(had$footprint_digest, want$footprint_digest) &
    eq(had$source_md5, want$source_md5) &
    fly_ok & clean
  unchecked <- file.exists(want$dest) & !is.na(had$dest) & !fly_ok
  if (any(unchecked)) {
    pairs <- unique(paste0(had$fly_sha[unchecked], " -> ", want$fly_sha[unchecked]))
    message("  ", sum(unchecked), " GeoTIFF(s) were written by another fly with no passing ",
            "georef_reuse-check.R recorded for ", paste(pairs, collapse = ", "),
            "; regenerating them")
  }
  stale <- file.exists(want$dest) & !same
  if (any(stale)) {
    message("  regenerating ", sum(stale), " GeoTIFF(s) whose inputs changed")
    unlink(want$dest[stale])
    # unlink() reports nothing. A stale file that survived would be reused by fly
    # and relabelled with this run's row at the merge.
    kept <- want$dest[stale][file.exists(want$dest[stale])]
    if (length(kept)) {
      stop("Could not delete ", length(kept), " stale GeoTIFF(s), e.g. ",
           paste(utils::head(kept, 3), collapse = ", "), ".", call. = FALSE)
    }
  }
  writing <- want$dest[!file.exists(want$dest)]
  list(manifest = manifest[!manifest$dest %in% writing, ],
       reused = want$dest[file.exists(want$dest)])
}

#' The fly pairs `georef_reuse-check.R` has passed: a GeoTIFF written by
#' `from_fly_sha` may be reused under `to_fly_sha` (#53)
aoi_georef_reuse_checked_path <- function() file.path("data", "raw", "georef", "reuse_checked.csv")

aoi_georef_reuse_checked <- function(path = aoi_georef_reuse_checked_path()) {
  empty <- tibble::tibble(from_fly_sha = character(), to_fly_sha = character())
  if (!file.exists(path)) return(empty)
  r <- readr::read_csv(path, col_types = readr::cols(.default = "c"), show_col_types = FALSE)
  if (!all(names(empty) %in% names(r))) {
    stop(path, " has columns ", paste(names(r), collapse = ", "), "; expected at least ",
         paste(names(empty), collapse = ", "), ".", call. = FALSE)
  }
  r
}

#' Withdraw every recorded pair into fly `to`, before a reuse check of `to` runs
#'
#' A check that fails, or dies, must not leave an earlier pass for the same fly in
#' force (#53 code-check round 2): the pairs come back only from a run that passes.
aoi_georef_reuse_checked_withdraw <- function(to, path = aoi_georef_reuse_checked_path()) {
  old <- aoi_georef_reuse_checked(path)
  if (!nrow(old) || !any(old$to_fly_sha == to)) return(invisible(old))
  out <- old[old$to_fly_sha != to, ]
  readr::write_csv(out, path, na = "")
  invisible(out)
}

#' Record that `georef_reuse-check.R` passed for each `from` fly against `to`
aoi_georef_reuse_checked_add <- function(from, to, frames, log_dir,
                                         path = aoi_georef_reuse_checked_path()) {
  old <- aoi_georef_reuse_checked(path)
  new <- tibble::tibble(from_fly_sha = from, to_fly_sha = to, frames = as.character(frames),
                        checked_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
                        log = log_dir)
  out <- dplyr::bind_rows(old[!paste(old$from_fly_sha, old$to_fly_sha) %in%
                                paste(new$from_fly_sha, new$to_fly_sha), ], new)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  readr::write_csv(out, path, na = "")
  invisible(out)
}

#' The manifest with a row for every frame `results` says was written
#'
#' Each `want` row whose GeoTIFF fly reports a success replaces any row for the
#' same path; a frame that failed gets none, so the next run regenerates it. A
#' `reused` path (from `aoi_georef_manifest_unvouch()`) keeps the fly, pipeline,
#' fly commit and R toolchain its row records: fly reports success for a file it did
#' not write, and the row records who did (#53, #52). It keeps its bearing too, which
#' the reuse key compares only to 6 places, so a run that writes no GeoTIFF leaves the
#' manifest as it was (#70). Its other fields are this run's `want` row, equal on every
#' input the reuse key compares, so a moved source path is recorded afresh.
aoi_georef_manifest_merge <- function(manifest, want, results, reused = character()) {
  if (!nrow(want)) return(manifest)
  if (anyDuplicated(want$dest)) {
    stop("Manifest rows to merge repeat a GeoTIFF path.", call. = FALSE)
  }
  orphan <- setdiff(reused, manifest$dest)
  if (length(orphan)) {
    stop(length(orphan), " reused GeoTIFF(s) have no manifest row to keep, e.g. ",
         paste(utils::head(orphan, 3), collapse = ", "), ".", call. = FALSE)
  }
  ok_rows <- want[want$dest %in% results$dest[results$success], ]
  keep <- ok_rows$dest %in% reused
  if (any(keep)) {
    had <- manifest[match(ok_rows$dest[keep], manifest$dest), ]
    for (k in c("footprint_bearing", "fly_version", "fly_sha", "pipeline_sha",
                AOI_GEOREF_WRITER_COLS)) {
      ok_rows[[k]][keep] <- had[[k]]
    }
  }
  dplyr::bind_rows(manifest[!manifest$dest %in% ok_rows$dest, ], ok_rows)
}

#' Write an AOI's GeoTIFFs and record them: the whole of what 02 does to the tree
#'
#' `built` is `aoi_georef_jobs()`'s. Stale GeoTIFFs are deleted, and no row is left
#' for any path this run writes, saved before the first warp
#' (`aoi_georef_manifest_unvouch()`); then the warps; then a row for each frame
#' written. One function, called by 02_georef.R and test_pipeline.R, so the harness
#' cannot drift from the stage it tests (#57). Returns fly's results.
aoi_georef_write <- function(built, cl = NULL, fun = aoi_georef_job) {
  want <- built$want
  uv <- aoi_georef_manifest_unvouch(aoi_georef_manifest_read(), want)
  aoi_georef_manifest_write(uv$manifest)

  # Reused: kept on disk with the row that records which fly and commit wrote it
  # (#53). A frame another AOI wrote earlier in this run counts as reused here.
  message("  georeferencing ", nrow(want), " thumbnails in ", length(built$jobs),
          " year(s): ", length(uv$reused), " reused, ", nrow(want) - length(uv$reused),
          " to write")
  results <- aoi_georef_run(built$jobs, cl = cl, fun = fun)
  aoi_georef_manifest_write(
    aoi_georef_manifest_merge(uv$manifest, want, results, reused = uv$reused))
  results
}

#' Delete the unfinished warps an earlier run left in the georef tree (#68)
#'
#' fly 0.24.3 warps each frame to a hidden `.<name>.partial.<random>.tif` beside its
#' GeoTIFF. A process ended by a signal leaves it behind, `aoi_georef_kill()`'s SIGTERM
#' to the workers of an aborted run included. 03's `**/*.tif` matches
#' hidden files, so one would fail that run, after every COG was written. Call after
#' `aoi_georef_orphans_refuse()`: a worker still running is still using its own.
aoi_georef_partials_sweep <- function(root = file.path("data", "raw", "georef", "thumbs")) {
  left <- list.files(root, pattern = "^\\..+\\.partial\\.[^.]+\\.tif(\\.aux\\.xml)?$",
                     recursive = TRUE, all.files = TRUE, full.names = TRUE)
  if (!length(left)) return(invisible(character()))
  message("Deleting ", length(left), " unfinished warp(s) an earlier run left")
  unlink(left)
  kept <- left[file.exists(left)]
  if (length(kept)) {
    stop("Could not delete ", length(kept), " unfinished warp(s), e.g. ",
         paste(utils::head(kept, 3), collapse = ", "), ".", call. = FALSE)
  }
  invisible(left)
}

#' One year's footprints, in whichever process runs it (the DEM opened from its
#' path, as in `aoi_georef_job()`).
aoi_georef_footprint_job <- function(job) {
  dem <- if (is.null(job$dem_path)) NULL else terra::rast(job$dem_path)
  fly::fly_footprint(job$ph, dem = dem)
}

#' One georef job, in whichever process runs it. The DEM is opened here from its
#' path: a SpatRaster holds a pointer and cannot cross a process boundary.
aoi_georef_job <- function(job) {
  dem <- if (is.null(job$dem_path)) NULL else terra::rast(job$dem_path)
  fly::fly_georef(job$fr, job$ph, dest_dir = job$dest_dir, rotation = "auto", dem = dem)
}

#' Run `job_fun(job)`, keeping its messages and warnings and turning an error into a
#' value, so all three cross back from a worker. A PSOCK worker's own output goes
#' to /dev/null, and fly reports a frame it would not warp only by a warning.
aoi_georef_capture <- function(job, job_fun) {
  msgs <- character()
  warns <- character()
  res <- tryCatch(
    withCallingHandlers(
      job_fun(job),
      message = function(m) {
        msgs <<- c(msgs, sub("\n$", "", conditionMessage(m)))
        invokeRestart("muffleMessage")
      },
      warning = function(w) {
        warns <<- c(warns, conditionMessage(w))
        invokeRestart("muffleWarning")
      }),
    error = function(e) structure(list(message = conditionMessage(e)), class = "aoi_job_error"))
  list(result = res, messages = msgs, warnings = warns)
}

#' Start the PSOCK workers 02_georef.R georeferences on
#'
#' In this working directory, with fly loaded and each GDAL cache capped, and
#' refused unless every worker loaded the fly this process did (`expect_fly`) and
#' runs its R toolchain (`expect_toolchain`).
#' Stop it with `aoi_georef_cluster_stop()` in a `finally`.
aoi_georef_cluster <- function(workers, expect_fly = aoi_fly_id(),
                               expect_toolchain = aoi_georef_toolchain(), pidfile = NULL) {
  cl <- parallel::makeCluster(workers)
  ok <- FALSE
  tryCatch({
    parallel::clusterCall(cl, setwd, getwd())
    parallel::clusterEvalQ(cl, {
      Sys.setenv(GDAL_CACHEMAX = "128")
      suppressPackageStartupMessages({
        library(sf)
        library(fly)
      })
      terra::gdalCache(128)
      terra::terraOptions(memfrac = 0.05, memmax = 1)
      NULL
    })
    attr(cl, "pids") <- unlist(parallel::clusterCall(cl, Sys.getpid))
    if (!is.null(pidfile)) {
      dir.create(dirname(pidfile), recursive = TRUE, showWarnings = FALSE)
      writeLines(as.character(attr(cl, "pids")), pidfile)
      attr(cl, "pidfile") <- pidfile
    }
    got <- unique(unlist(parallel::clusterCall(cl, aoi_fly_id)))
    if (!identical(got, expect_fly)) {
      stop("Georef workers loaded fly ", paste(got, collapse = ", "), ", not ", expect_fly,
           " as this process did.", call. = FALSE)
    }
    # The manifest records this process's toolchain for frames the workers warp (#52).
    # aoi_georef_toolchain() itself, since a worker has none of this file's other
    # functions: it is sent by value, and calls only base R, sf and terra.
    got <- unique(parallel::clusterCall(cl, aoi_georef_toolchain))
    if (length(got) != 1L || !identical(got[[1]], expect_toolchain)) {
      stop("Georef workers run ", paste(vapply(got, aoi_georef_toolchain_id, character(1)),
                                        collapse = "; "),
           ", not ", aoi_georef_toolchain_id(expect_toolchain), " as this process does.",
           call. = FALSE)
    }
    ok <- TRUE
  }, finally = if (!ok) aoi_georef_cluster_stop(cl))
  cl
}

#' fly's version and installed commit, as one string to compare across processes
aoi_fly_id <- function() {
  d <- utils::packageDescription("fly")
  paste0(d$Version, "+", if (is.null(d$RemoteSha)) "unknown" else d$RemoteSha)
}

#' The R toolchain a GeoTIFF is warped on (#52)
#'
#' fly warps through sf's GDAL (`sf::gdal_utils()`) and samples the DEM through
#' terra's, and one R session can link the two at different versions (3.8.5 and
#' 3.13.0 on the build machine, 2026-12-13). Recorded so that a receipt whose
#' recipe is unchanged and whose bytes moved can name the software that moved.
#' Named, every value a string, in the order the manifest stores them.
aoi_georef_toolchain <- function() {
  list(r_version = as.character(getRversion()),
       sf_version = as.character(utils::packageVersion("sf")),
       sf_gdal = unname(sf::sf_extSoftVersion()[["GDAL"]]),
       terra_version = as.character(utils::packageVersion("terra")),
       terra_gdal = as.character(terra::gdal()))
}

#' A toolchain as one string, for a message
aoi_georef_toolchain_id <- function(tc = aoi_georef_toolchain()) {
  paste(names(tc), unlist(tc), sep = "=", collapse = " ")
}

#' Who writes a GeoTIFF, beyond what the window records (#52)
#'
#' fly's full commit, which a receipt needs (the window keeps 12 characters), and
#' the R toolchain. The manifest records these per row, and a GeoTIFF reused
#' across runs keeps the row of the run that wrote it
#' (`aoi_georef_manifest_merge()`). None of them is a reuse key: a toolchain
#' change alone regenerates nothing, so a frame written before #52 keeps blank
#' toolchain columns, meaning unknown.
aoi_georef_writer <- function() {
  sha <- utils::packageDescription("fly")$RemoteSha
  if (is.null(sha) || !grepl("^[0-9a-f]{40}$", sha)) {
    stop("The installed fly records no 40-character RemoteSha (got ",
         if (is.null(sha)) "none" else sha, "), so a receipt could not name the ",
         "commit that warped its frames. Install it from GitHub:\n",
         "  pak::pak(\"NewGraphEnvironment/fly\")", call. = FALSE)
  }
  c(list(fly_commit = sha), aoi_georef_toolchain())
}

#' fly's full commit for each short `fly_sha`, for manifest rows written before #52
#'
#' The installed fly answers for its own commit; any other is asked of GitHub
#' (`lookup`, a function of the short sha returning the full one). An answer that is
#' not 40 hex characters starting with the short sha is refused, not recorded.
#' Returns a named character vector, short -> full.
aoi_fly_commit_resolve <- function(short, lookup = aoi_fly_commit_lookup,
                                   installed = utils::packageDescription("fly")$RemoteSha) {
  short <- unique(short)
  if (anyNA(short) || any(!grepl("^[0-9a-f]{7,40}$", short))) {
    stop("A manifest fly_sha is blank or not hex: ",
         paste(utils::head(short[is.na(short) | !grepl("^[0-9a-f]{7,40}$", short)], 3),
               collapse = ", "), ".", call. = FALSE)
  }
  full <- vapply(short, function(s) {
    got <- if (!is.null(installed) && startsWith(installed, s)) installed else lookup(s)
    if (length(got) != 1L || is.na(got) || !grepl("^[0-9a-f]{40}$", got) ||
        !startsWith(got, s)) {
      stop("fly commit ", s, " resolved to ", paste(got, collapse = " "),
           ", not a 40-character commit that starts with it.", call. = FALSE)
    }
    got
  }, character(1))
  stats::setNames(unname(full), short)
}

#' A short fly commit's full sha, from GitHub (`gh api`)
aoi_fly_commit_lookup <- function(short) {
  out <- suppressWarnings(system2("gh", c("api", paste0("repos/NewGraphEnvironment/fly/commits/", short),
                                          "--jq", ".sha"), stdout = TRUE, stderr = TRUE))
  if (!is.null(attr(out, "status"))) {
    stop("gh api could not resolve fly commit ", short, ": ", paste(out, collapse = " "),
         call. = FALSE)
  }
  out
}

#' The manifest columns `aoi_georef_writer()` fills, and the merge keeps for a reused row
AOI_GEOREF_WRITER_COLS <- c("fly_commit", "r_version", "sf_version", "sf_gdal",
                            "terra_version", "terra_gdal")

#' Stop a georef cluster, and kill any worker still running
#'
#' `stopCluster()` only asks: a worker busy with a chunk finishes it, writing
#' GeoTIFFs after a failed run has ended (a PSOCK worker is started detached and
#' outlives its master). So each worker recorded at start is killed afterwards.
aoi_georef_cluster_stop <- function(cl) {
  pids <- attr(cl, "pids")
  try(parallel::stopCluster(cl), silent = TRUE)
  aoi_georef_kill(pids)
  if (!is.null(attr(cl, "pidfile"))) unlink(attr(cl, "pidfile"))
  invisible(NULL)
}

#' Where 02 records its worker PIDs while its cluster runs
aoi_georef_pidfile <- function() file.path("data", "raw", "georef", "workers.pid")

#' Of these PIDs, the ones still running as PSOCK workers. A worker's command
#' line carries `.workRSOCK`. A PID reused by any other process will not match,
#' but one reused by another R session's PSOCK worker will, so this can refuse on
#' a worker that is not 02's; the refusal says how to tell.
aoi_georef_live_workers <- function(pids) {
  pids[vapply(pids, function(p) {
    cmd <- suppressWarnings(system2("ps", c("-p", p, "-o", "command="), stdout = TRUE))
    length(cmd) > 0 && any(grepl(".workRSOCK", cmd, fixed = TRUE))
  }, logical(1))]
}

#' Refuse to start while workers from an earlier 02 run are still running
#'
#' A master killed outright (SIGKILL, an out-of-memory kill) never reaches its
#' `finally`, and its workers keep warping. A run started meanwhile would count a
#' file one of them creates as written and vouch for it. The
#' PID file is removed once its workers are known gone.
aoi_georef_orphans_refuse <- function(pidfile = aoi_georef_pidfile()) {
  if (!file.exists(pidfile)) return(invisible(TRUE))
  pids <- suppressWarnings(as.integer(readLines(pidfile, warn = FALSE)))
  live <- aoi_georef_live_workers(pids[!is.na(pids)])
  if (length(live)) {
    stop("PIDs ", paste(live, collapse = ", "), ", recorded in ", pidfile,
         " by an earlier 02 run, are running as R PSOCK workers. If they are that ",
         "run's (`ps -o lstart=,command= -p <pid>`), wait for them to exit or kill ",
         "them; if another R session now holds those PIDs, delete ", pidfile,
         ". Then run this again.", call. = FALSE)
  }
  unlink(pidfile)
  invisible(TRUE)
}

#' SIGTERM these worker PIDs and wait, up to `wait_s`, until none is running
aoi_georef_kill <- function(pids, wait_s = 30) {
  if (!length(pids)) return(invisible(TRUE))
  tools::pskill(pids, tools::SIGTERM)
  alive <- function() any(vapply(pids, function(p) {
    length(suppressWarnings(system2("ps", c("-p", p, "-o", "pid="), stdout = TRUE))) > 0
  }, logical(1)))
  end <- Sys.time() + wait_s
  while (alive() && Sys.time() < end) Sys.sleep(0.2)
  if (alive()) tools::pskill(pids, tools::SIGKILL)
  invisible(TRUE)
}

#' Run georef jobs serially (`cl = NULL`) or on a cluster; their results, in job order
#'
#' Bound into one data frame, or with `combine = FALSE` a list, one per job.

#'
#' Every job's messages and warnings are re-emitted here, in job order, a
#' warning once per year however many chunks raised it. Then any job that
#' errored, returned no data frame, or left out a frame it was given aborts the
#' run naming its frames. A worker that dies outright aborts it too, naming the
#' run's frames, since which job killed it cannot be known.
aoi_georef_run <- function(jobs, cl = NULL, fun = aoi_georef_job, combine = TRUE) {
  if (length(jobs) == 0) return(if (combine) tibble::tibble() else list())
  frames <- function(j) paste(utils::head(j$fr$airp_id, 10), collapse = ", ")
  got <- if (is.null(cl)) {
    lapply(jobs, aoi_georef_capture, job_fun = fun)
  } else {
    tryCatch(
      # job_fun, not fun: clusterApplyLB() has a `fun` of its own.
      parallel::clusterApplyLB(cl, jobs, aoi_georef_capture, job_fun = fun),
      error = function(e) {
        # The surviving workers are still warping: kill them and wait until they
        # have exited, so none writes after the run has failed.
        aoi_georef_kill(attr(cl, "pids"))
        all_ids <- unlist(lapply(jobs, function(j) j$fr$airp_id))
        stop("A georef worker failed outside any job (a crash or an out-of-memory kill?): ",
             conditionMessage(e), ". None of this run's ", length(all_ids),
             " frames can be trusted to be written, among them ",
             paste(utils::head(all_ids, 10), collapse = ", "),
             if (length(all_ids) > 10) " ...", call. = FALSE)
      })
  }

  seen <- character()
  for (i in seq_along(got)) {
    for (m in got[[i]]$messages) message(m)
    for (w in got[[i]]$warnings) {
      key <- paste(jobs[[i]]$year, w)
      if (!key %in% seen) warning(w, call. = FALSE)
      seen <- c(seen, key)
    }
  }

  for (i in seq_along(got)) {
    res <- got[[i]]$result
    j <- jobs[[i]]
    if (inherits(res, "aoi_job_error")) {
      stop("Georef job ", i, " (", j$year, ", ", nrow(j$fr), " frames: ", frames(j),
           ") failed: ", res$message, call. = FALSE)
    }
    if (!is.data.frame(res)) {
      stop("Georef job ", i, " (", j$year, ", frames: ", frames(j),
           ") returned no data frame", call. = FALSE)
    }
    missing <- setdiff(as.character(j$fr$airp_id), as.character(res$airp_id))
    if (length(missing)) {
      stop("Georef job ", i, " (", j$year, ") returned no result for ", length(missing),
           " frame(s): ", paste(utils::head(missing, 10), collapse = ", "), call. = FALSE)
    }
  }
  results <- lapply(got, `[[`, "result")
  if (combine) dplyr::bind_rows(results) else results
}

#' Cast a catalogue query's columns to a reference frame's types, losing nothing
#'
#' The WFS types each response on its own contents, so a page or batch whose
#' `ground_sample_distance` is all null arrives as character beside another where
#' it is integer, and `bind_rows()` refuses (measured on the Neexdzii Kwa roll
#' query, 2026-09-27). The centroid cache is the reference. A value that turns NA
#' in the cast was not NA before is data being dropped, so that aborts rather than
#' passing quietly.
aoi_match_types <- function(x, ref) {
  for (col in intersect(names(x), names(ref))) {
    cls <- class(ref[[col]])[1]
    if (identical(class(x[[col]])[1], cls)) next
    before <- x[[col]]
    after <- switch(cls,
      integer   = suppressWarnings(as.integer(as.character(before))),
      numeric   = suppressWarnings(as.numeric(as.character(before))),
      character = as.character(before),
      logical   = as.logical(before),
      Date      = as.Date(before),
      stop("aoi_match_types(): no rule for class ", cls, " (", col, ")", call. = FALSE))
    lost <- is.na(after) & !is.na(before)
    if (any(lost)) {
      stop("Casting `", col, "` to ", cls, " would drop ", sum(lost), " value(s), e.g. ",
           paste(utils::head(unique(before[lost]), 3), collapse = ", "), ".", call. = FALSE)
    }
    x[[col]] <- after
  }
  x
}

#' The types a set of catalogue batches agrees on, as a zero-row reference frame
#'
#' For `aoi_match_types()` where no cache supplies the reference (#62): each
#' column takes the class it has in the batches where it holds a value, since a
#' batch where it is all null types it on no evidence. Integer beside double is
#' double, so a 12.5 is not cast to 12. Any other disagreement aborts, naming the
#' column. A column null in every batch keeps the class of the first.
aoi_catalogue_ref_types <- function(rows) {
  rows <- Filter(function(x) !is.null(x) && nrow(x) > 0L, rows)
  if (!length(rows)) return(NULL)
  cols <- unique(unlist(lapply(rows, names)))
  ref <- list()
  for (col in cols) {
    has <- Filter(function(x) col %in% names(x), rows)
    seen <- Filter(function(x) any(!is.na(x[[col]])), has)
    from <- if (length(seen)) seen else has[1]
    cls <- unique(vapply(from, function(x) class(x[[col]])[1], character(1)))
    if (setequal(cls, c("integer", "numeric"))) {
      ref[[col]] <- double()
    } else if (length(cls) == 1L) {
      ref[[col]] <- from[[1]][[col]][0]
    } else {
      stop("Catalogue batches disagree on the type of `", col, "` where it holds values: ",
           paste(cls, collapse = ", "), ".", call. = FALSE)
    }
  }
  as.data.frame(ref, stringsAsFactors = FALSE, optional = TRUE)
}

#' 06's batches bound into one frame, each cast to `aoi_catalogue_ref_types()`
aoi_catalogue_bind <- function(rows) {
  ref <- aoi_catalogue_ref_types(rows)
  dplyr::bind_rows(lapply(rows, aoi_match_types, ref = ref))
}

#' Refuse a catalogue snapshot whose column classes moved from the one it replaces
#'
#' A column the batches type differently than before (integer to double, say)
#' would reach the backfill and publish `12.0` for `12` (#62 review). `old` is the
#' snapshot on disk, or NULL when there is none.
aoi_catalogue_check_types <- function(new, old) {
  if (is.null(old)) return(invisible(TRUE))
  cls <- function(x) vapply(x, function(c) class(c)[1], character(1))
  a <- cls(old); b <- cls(new)
  both <- intersect(names(a), names(b))
  moved <- both[a[both] != b[both]]
  gone <- setdiff(names(a), names(b)); added <- setdiff(names(b), names(a))
  if (length(moved) || length(gone) || length(added)) {
    stop("The catalogue's columns moved from the snapshot this run replaces: ",
         paste(c(sprintf("`%s` %s -> %s", moved, a[moved], b[moved]),
                 if (length(gone)) paste0("gone: ", paste(gone, collapse = ", ")),
                 if (length(added)) paste0("new: ", paste(added, collapse = ", "))),
               collapse = "; "),
         ". Nothing was written. If the change is meant, check what the backfill and ",
         "aoi_published_ids() make of it, then move the old snapshot aside and re-run.",
         call. = FALSE)
  }
  invisible(TRUE)
}

# --- Registry -------------------------------------------------------------
# Each entry is `type = "watershed"` (resolved through fresh), `type = "bbox"`
# (WGS84 xmin, ymin, xmax, ymax), or `type = "floodplain"` (one row of a layer in
# a stac-floodplains-bc item's `floodplain` asset, read from the asset on every run
# and checked against the item's `file:checksum`, #54).

aoi_registry <- function() {
  list(
    neexdzii_kwa = list(
      type = "watershed",
      label = "Neexdzii Kwa (Upper Bulkley)",
      blue_line_key = 360873822,
      downstream_route_measure = 166030.4
    ),
    se_a = list(
      type = "bbox",
      label = "Southeast BC A",
      bbox = c(-116.0758, 49.0953, -116.0635, 49.1060)
    ),
    se_b = list(
      type = "bbox",
      label = "Southeast BC B",
      bbox = c(-116.0549, 49.1127, -116.0427, 49.1221)
    ),
    se_c = list(
      type = "bbox",
      label = "Southeast BC C",
      bbox = c(-117.9819, 49.2420, -117.9729, 49.2502)
    ),
    # The MORR group's own ff04 floodplain, 473.4 km2: the `in_wsg == TRUE` row.
    # The FALSE row is the ~6 km2 strip across the group boundary, left out (#54).
    morr_ff04 = list(
      type = "floodplain",
      label = "Upper Wedzin Kwa (Morice) floodplain",
      item_url = "https://images.a11s.one/collections/stac-floodplains-bc/items/morr_all_ff04",
      asset = "floodplain",
      layer = "all_ff04",
      in_wsg = TRUE
    )
  )
}

# --- Resolver -------------------------------------------------------------

#' Resolve a registered AOI id to an sf polygon in BC Albers (EPSG:3005)
#'
#' `conn` is only used by watershed AOIs. Left NULL, one is opened for the call
#' and closed again; pass an open connection when resolving several watershed
#' AOIs so they share it.
aoi_resolve <- function(id, conn = NULL) {
  entry <- aoi_entry(id)

  if (identical(entry$type, "watershed") && is.null(conn)) {
    conn <- fresh::frs_db_conn()
    on.exit(DBI::dbDisconnect(conn), add = TRUE)
  }

  geom <- switch(
    entry$type,
    watershed = fresh::frs_watershed_at_measure(
      conn = conn,
      blue_line_key = entry$blue_line_key,
      downstream_route_measure = entry$downstream_route_measure
    ),
    floodplain = aoi_floodplain_read(entry, id),
    bbox = {
      b <- entry$bbox
      sf::st_as_sf(
        data.frame(aoi_id = id),
        geometry = sf::st_as_sfc(sf::st_bbox(
          c(xmin = b[1], ymin = b[2], xmax = b[3], ymax = b[4]),
          crs = sf::st_crs(4326)
        ))
      )
    },
    stop("Unknown AOI type '", entry$type, "' for id '", id, "'.", call. = FALSE)
  )

  sf::st_transform(geom, 3005)
}

#' Look up one registry entry, failing with the valid ids rather than NULL
aoi_entry <- function(id) {
  reg <- aoi_registry()
  if (!id %in% names(reg)) {
    stop(
      "Unknown AOI id '", id, "'. Registered: ",
      paste(names(reg), collapse = ", "),
      call. = FALSE
    )
  }
  reg[[id]]
}

#' Human label for reports
aoi_label <- function(id) aoi_entry(id)$label

# --- Floodplain AOIs (#54) ------------------------------------------------
# The polygon is another catalogue's product, read from its asset on every run
# and never copied here. It can be republished, so the bytes are checked against
# the checksum the item lists, and their sha256 travels on the polygon
# (`source_sha256`) to the centroid cache's source record and the AOI report.

#' Download a URL to `dest`; anything but HTTP 200 stops
aoi_fetch_url <- function(url, dest, timeout_ms = 300000) {
  res <- curl::curl_fetch_disk(url, dest, handle = curl::new_handle(timeout_ms = timeout_ms))
  if (res$status_code != 200L) stop("HTTP ", res$status_code, " for ", url, call. = FALSE)
  invisible(dest)
}

#' The file's sha256 when it matches a STAC `file:checksum` multihash, else stop
#'
#' A multihash is the function code, the digest length, then the digest, in hex:
#' `12` is sha2-256 and `20` its 32 bytes. Anything else is refused rather than
#' skipped, since a checksum that is not checked would pass every file.
aoi_multihash_check <- function(path, multihash) {
  mh <- if (is.character(multihash) && length(multihash) == 1L && !is.na(multihash)) {
    tolower(multihash)
  } else ""
  if (!grepl("^1220[0-9a-f]{64}$", mh)) {
    stop("Not a sha256 multihash (1220 then 64 hex digits): '", multihash, "'.",
         call. = FALSE)
  }
  want <- substring(mh, 5)
  got <- digest::digest(file = path, algo = "sha256")
  if (!identical(got, want)) {
    stop("Checksum mismatch for ", path, ": sha256 ", got, ", but the item lists ",
         want, ".", call. = FALSE)
  }
  got
}

#' The one row of `layer` whose `in_wsg` is `in_wsg`, in EPSG:3005
#'
#' Exactly one, or stop: two rows would otherwise be unioned or one dropped
#' silently, and an NA is neither side of the group boundary.
aoi_floodplain_pick <- function(gpkg, layer, in_wsg = TRUE) {
  layers <- sf::st_layers(gpkg)$name
  if (!layer %in% layers) {
    stop("No layer '", layer, "' in ", gpkg, ". It holds: ",
         paste(layers, collapse = ", "), ".", call. = FALSE)
  }
  x <- sf::st_read(gpkg, layer = layer, quiet = TRUE)
  if (!"in_wsg" %in% names(x)) {
    stop("Layer '", layer, "' has no in_wsg column.", call. = FALSE)
  }
  v <- as.logical(x$in_wsg)
  if (anyNA(v)) {
    stop(sum(is.na(v)), " row(s) of '", layer, "' have no in_wsg value.", call. = FALSE)
  }
  hit <- which(v == in_wsg)
  if (length(hit) != 1L) {
    stop(length(hit), " rows of '", layer, "' have in_wsg == ", in_wsg,
         "; exactly one was expected.", call. = FALSE)
  }
  sf::st_transform(x[hit, ], 3005)
}

#' Resolve a floodplain registry entry: the item, its asset, the checksum, the row
aoi_floodplain_read <- function(entry, id) {
  item_json <- tempfile(fileext = ".json")
  gpkg <- tempfile(fileext = ".gpkg")
  on.exit(unlink(c(item_json, gpkg)), add = TRUE)

  aoi_fetch_url(entry$item_url, item_json)
  item <- jsonlite::fromJSON(item_json, simplifyVector = FALSE)
  asset <- item$assets[[entry$asset]]
  if (is.null(asset$href) || is.null(asset[["file:checksum"]])) {
    stop("Item ", entry$item_url, " has no '", entry$asset,
         "' asset with an href and a file:checksum.", call. = FALSE)
  }
  aoi_fetch_url(asset$href, gpkg)
  sha <- aoi_multihash_check(gpkg, asset[["file:checksum"]])

  x <- aoi_floodplain_pick(gpkg, entry$layer, entry$in_wsg)
  sf::st_sf(aoi_id = id, source_item = entry$item_url, source_href = asset$href,
            source_sha256 = sha, geometry = sf::st_geometry(x))
}

#' The polygon the catalogue query intersects
#'
#' The AOI buffered by the fetch distance, except for a floodplain: `st_buffer()`
#' on its 115,132-vertex outline ran 30 minutes and took 17 GB without finishing.
#' A floodplain queries its bounding box widened by the same distance, five
#' vertices, and `aoi_window_keep()` then cuts the result back to that distance.
aoi_fetch_query_shape <- function(aoi, id) {
  d <- aoi_fetch_buffer()
  if (!identical(aoi_entry(id)$type, "floodplain")) {
    return(sf::st_buffer(aoi, d))
  }
  b <- sf::st_bbox(aoi) + c(-d, -d, d, d)
  sf::st_as_sfc(b)
}

#' Metres a floodplain outline is simplified by before the window's distance test
#'
#' Moves the 8 km line by at most this much, so only a frame within 30 m of it can
#' fall either side. Candidacy intersects footprints with the full outline.
aoi_window_simplify <- function() 30

#' The catalogue rows inside the fetch window
#'
#' Every row of a buffered query already is, so only a floodplain's bbox query is
#' filtered: to within the fetch distance of its outline, simplified with its
#' topology kept so no small part of the floodplain is dropped.
aoi_window_keep <- function(raw, aoi, id) {
  if (!identical(aoi_entry(id)$type, "floodplain")) return(raw)
  outline <- sf::st_simplify(sf::st_geometry(sf::st_transform(aoi, 3005)),
                             preserveTopology = TRUE, dTolerance = aoi_window_simplify())
  near <- sf::st_is_within_distance(sf::st_transform(raw, 3005), outline, aoi_fetch_buffer())
  raw[lengths(near) > 0, ]
}

#' What a floodplain AOI's centroid cache depends on, as one record
#'
#' The sha256 alone is not enough: one GeoPackage holds every scenario's layer and
#' both sides of the group boundary, so the layer and the row are recorded too, and
#' the two distances the query and the window were cut with. NULL for an AOI that
#' is not a floodplain. A floodplain without its `source_sha256` is refused rather
#' than read as having no source.
aoi_source_record <- function(aoi, id) {
  entry <- aoi_entry(id)
  if (!identical(entry$type, "floodplain")) return(NULL)
  if (!"source_sha256" %in% names(aoi) || is.na(aoi$source_sha256[1])) {
    stop("Floodplain AOI '", id, "' carries no source_sha256, so the floodplain its ",
         "centroid cache was queried for cannot be checked.", call. = FALSE)
  }
  list(item = entry$item_url, asset = entry$asset, layer = entry$layer,
       in_wsg = entry$in_wsg, sha256 = aoi$source_sha256[1],
       href = aoi$source_href[1], fetch_buffer_m = aoi_fetch_buffer(),
       window_simplify_m = aoi_window_simplify())
}

#' The caches built for a floodplain, deleted together when its source changes
aoi_source_caches <- function(id) {
  c(aoi_path("centroids", id), aoi_path("source", id),
    aoi_path("neighbours", id), aoi_path("dem", id))
}

#' Record which floodplain a centroid cache was queried for
#'
#' Written after the cache. An interrupted write leaves a new cache with no
#' record, or with the previous run's record; either is refused by
#' `aoi_source_check()` unless that record already names this same source.
aoi_source_write <- function(aoi, id, sidecar = aoi_path("source", id)) {
  rec <- aoi_source_record(aoi, id)
  if (is.null(rec)) return(invisible(NULL))
  rec$queried_utc <- format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
  tmp <- paste0(sidecar, ".tmp")
  writeLines(jsonlite::toJSON(rec, auto_unbox = TRUE, pretty = TRUE, digits = NA), tmp)
  if (!file.rename(tmp, sidecar)) stop("Could not write ", sidecar, call. = FALSE)
  invisible(rec)
}

#' Refuse caches built for another floodplain, or for an unrecorded one
#'
#' Every field of `aoi_source_record()` must match the record. The centroid cache
#' and the DEM are both checked: deleting only the centroid cache would otherwise
#' re-query against the new outline and size it on the old outline's DEM.
aoi_source_check <- function(aoi, id, cache = aoi_path("centroids", id),
                             sidecar = aoi_path("source", id),
                             dem = aoi_path("dem", id)) {
  rec <- aoi_source_record(aoi, id)
  if (is.null(rec) || !any(file.exists(c(cache, dem)))) return(invisible(TRUE))
  remedy <- paste0("Delete ", paste(aoi_source_caches(id), collapse = ", "),
                   " and re-run 01_fetch.R ", id, ", which queries the catalogue ",
                   "and builds the DEM for this floodplain.")
  if (!file.exists(sidecar)) {
    stop("The cached ", paste(c(cache, dem)[file.exists(c(cache, dem))], collapse = " and "),
         " have no record of the floodplain they were built for (", sidecar, "). ",
         remedy, call. = FALSE)
  }
  was <- jsonlite::fromJSON(sidecar, simplifyVector = TRUE)
  moved <- names(rec)[!vapply(names(rec), function(k)
    identical(as.character(was[[k]]), as.character(rec[[k]])), logical(1))]
  if (length(moved)) {
    stop("The floodplain has changed since its caches were built: ",
         paste0(moved, " ", vapply(moved, function(k) paste(was[[k]], collapse = ""), ""),
                " then, ", vapply(moved, function(k) paste(rec[[k]], collapse = ""), ""),
                " now", collapse = "; "),
         ". ", remedy, call. = FALSE)
  }
  invisible(TRUE)
}

# --- Which AOIs to run ----------------------------------------------------

#' AOI ids for this run: command-line args if given, otherwise every
#' registered id.
#'
#' Every id is validated against the registry before any work starts, so a typo
#' fails immediately rather than after the first AOI has been fetched.
aoi_ids <- function(args = commandArgs(trailingOnly = TRUE)) {
  ids <- if (length(args)) args else names(aoi_registry())
  invisible(lapply(ids, aoi_entry))
  ids
}

# --- Per-AOI output paths -------------------------------------------------

#' Path to a per-AOI artifact, creating its directory
#'
#' `what` is one of "centroids", "selected", "ledger", "aoi", "report", or a
#' log name
#' ("fetch_log", "georef_log", "cog_log").
aoi_logs <- function() c("fetch_log", "georef_log", "cog_log")

aoi_kinds <- function() {
  c("centroids", "source", "neighbours", "window", "selected", "ledger", "aoi", "dem", "report",
    aoi_logs())
}

aoi_path <- function(what, id) {
  spec <- switch(
    what,
    centroids = list(dir = "data/centroids", ext = ".parquet"),
    source    = list(dir = "data/centroids", ext = ".source.json"),
    neighbours = list(dir = "data/neighbours", ext = ".parquet"),
    window    = list(dir = "data/window",    ext = ".parquet"),
    selected  = list(dir = "data/selected",  ext = ".parquet"),
    ledger    = list(dir = "data/select",    ext = ".csv"),
    aoi       = list(dir = "data/aoi",       ext = ".gpkg"),
    dem       = list(dir = "data/dem",       ext = ".tif"),
    report    = list(dir = "data/reports",   ext = ".md"),
    # Named logs only. Without this, a typo — aoi_path("centroid", id) — fell
    # through to a plausible-looking data/logs/centroid/<id>.csv and created the
    # directory, so the artifact went somewhere nothing reads and every later
    # file.exists() guard reported "run 01_fetch.R first".
    if (what %in% aoi_logs()) {
      list(dir = file.path("data", "logs", what), ext = ".csv")
    } else {
      stop("Unknown artifact kind '", what, "'. Known: ",
           paste(aoi_kinds(), collapse = ", "),
           call. = FALSE)
    }
  )
  dir.create(spec$dir, recursive = TRUE, showWarnings = FALSE)
  file.path(spec$dir, paste0(id, spec$ext))
}

# --- The fetch window, and the DEM under it -------------------------------

#' Metres the catalogue query is buffered by before selection
#'
#' Film footprints are kilometres wide, so a frame whose centroid sits well
#' outside the AOI can still cover it. Lived in `01_fetch.R` as a constant and is
#' here because three things now need the same number: the query, the report's
#' prose, and the DEM extent.
aoi_fetch_buffer <- function() 8000

#' Metres of DEM beyond the fetch window
#'
#' fly buffers past the **corner** of the widest footprint, not its edge
#' (`fly/R/fly_footprint.R:539-553`), and the correction enlarges footprints
#' before the second sampling pass — so the reach is `half_side * growth *
#' sqrt(2)`, not `half_side`. The widest film footprint published from this
#' collection is 7,242 m and #23 measures median width growth of 1.067x:
#'
#'   3621 * 1.12 * sqrt(2) = 5,736 m
#'
#' That was 6,000, and it assumed every selected frame sits near the AOI. Since
#' #23 selects the union — every published frame in the window, but a withdrawn
#' roll's (#94), is rebuilt — a
#' selected frame can sit anywhere in the 8 km window, and on `se_a` seven of
#' them reached 2,008 m past a 6,000 m margin (measured 2026-09-26, fly 0.15.0).
#' 10,000 covers 5,736 + 2,008 with about 25% to spare. The check is not this
#' arithmetic: `01_fetch.R` refuses any selected frame with `dem_shortfall_m > 0`.
aoi_dem_corner <- function() 10000

#' Is terrain correction on?
#'
#' **On**, since the #23 rebuild. `fly_footprint()` sized from a reported scale
#' understates footprint area by a median 14% and up to 26%, always in the same
#' direction (fly `inst/notes/terrain-correction.md`). Measured independently of
#' fly, twice: against the catalogue's published photogrammetric solutions, fly
#' with a DEM agrees on width to 0-2% for every sensor it can size, and 2012
#' digital has no footprint at all without one; against orthophotos, film fitted at
#' a scale of 0.909 as published and 1.000 with the DEM, closer on 45 of 50 paired
#' frames (the validation repo's research, sections 3 and 6a).
#'
#' It moves selection, because footprints decide which frames are candidates. So
#' it is on for every AOI at once, never for one region alone: a half-corrected
#' collection is one no consumer can read.
aoi_dem_enabled <- function() TRUE

#' The DEM for an AOI, or NULL when terrain correction is off
#'
#' MRDEM-30 through `flooded::fl_dem_aoi()` — NRCan's 30 m bare-earth model, one
#' public 84 GB COG read over `/vsicurl/`, cropped before it is reprojected. It
#' is also the raster fly documents as its own default and ships a clip of as
#' test data, so the pipeline and the package it calls agree on the source.
#'
#' `build = TRUE` fetches and caches; `build = FALSE` reads the cache and refuses
#' if it is absent. The asymmetry is deliberate: building needs the AOI polygon,
#' and resolving a watershed AOI opens a `fresh` database connection
#' (`aoi_resolve()`), which `02_georef.R` has no other reason to require. So the
#' DEM is built once at fetch time and read thereafter, mirroring how that stage
#' already refuses a missing selected set.
aoi_dem_source <- function() {
  paste0("/vsicurl/https://canelevation-dem.s3.ca-central-1.amazonaws.com/",
         "mrdem-30/mrdem-30-dtm.tif")
}

aoi_dem <- function(id, build = FALSE, aoi = NULL) {
  if (!aoi_dem_enabled()) {
    return(NULL)
  }

  path <- aoi_path("dem", id)

  if (!file.exists(path)) {
    if (!build) {
      stop("No cached DEM for '", id, "' at ", path,
           " — run 01_fetch.R ", id, " first, which builds it.", call. = FALSE)
    }
    message("  fetching MRDEM-30 for ", id, " (",
            (aoi_fetch_buffer() + aoi_dem_corner()) / 1000, " km buffer)")

    # Kept on MRDEM's own grid and CRS, not reprojected. terra::project() with no
    # template gives every AOI its own EPSG:3005 grid and its own resampled values,
    # so a frame two AOIs share (se_a and se_b share 60) would be sized differently
    # by each and its footprint digest would depend on which AOI ran last. A crop
    # with snap = "out" keeps the source cells, so shared ground reads the same
    # values from every AOI's DEM. fly transforms footprints to the DEM's CRS.
    #
    # A floodplain hands over its bounding box: fl_dem_aoi() buffers what it is
    # given, and a buffer of the full outline does not finish (aoi_fetch_query_shape()).
    # The box's buffered extent contains the outline's, so the crop is a superset.
    if (is.null(aoi)) aoi <- aoi_resolve(id)
    if (identical(aoi_entry(id)$type, "floodplain")) aoi <- sf::st_as_sfc(sf::st_bbox(aoi))
    src <- aoi_dem_source()
    dem <- flooded::fl_dem_aoi(
      aoi,
      source = src,
      buffer = aoi_fetch_buffer() + aoi_dem_corner(),
      target_crs = sf::st_crs(terra::crs(terra::rast(src)))
    )

    # Through a temp file: terra truncates its target before the write, so an
    # interrupted fetch would otherwise leave a partial raster that the
    # file.exists() guard above blesses on every future run. Same reason the
    # centroid cache is written this way.
    tmp <- paste0(path, ".tmp.tif")
    terra::writeRaster(dem, tmp, overwrite = TRUE)

    # Checked, because `file.rename()` reports failure by returning FALSE with a
    # warning rather than by erroring. Today the `terra::rast(path)` below would
    # error on the missing file, but that loudness belongs to the caller and
    # moving either line takes it away. This is the one destructive step here.
    if (!file.rename(tmp, path)) {
      stop("Could not move the DEM into place: ", tmp, " -> ", path, ".\n",
           "The fetched raster is still at the temp path.", call. = FALSE)
    }
  }

  dem <- terra::rast(path)
  # A DEM cached before #23 moved to MRDEM's native grid is on an EPSG:3005 grid of
  # its own, and would size this AOI's shared frames differently from every other
  # AOI's. Refused rather than reused.
  if (!identical(terra::crs(dem, describe = TRUE)$code, "3979")) {
    stop("Cached DEM ", path, " is not on MRDEM's native grid (EPSG:3979). Delete it ",
         "and re-run 01_fetch.R ", id, ".", call. = FALSE)
  }
  dem
}

# --- Era bins -------------------------------------------------------------
# Reporting dimension only. Selection keeps every frame whose footprint
# overlaps the AOI (issue #16) — era is how the report is grouped, not a filter.
# The breaks are the ones the issue measured: pre-1980, 1980–1999, 2000+.

aoi_era <- function(year) {
  cut(
    as.integer(year),
    breaks = c(-Inf, 1979, 1999, Inf),
    labels = c("pre1980", "1980_1999", "2000plus")
  )
}

# --- Provenance -----------------------------------------------------------

#' Rebuild centroids as an sf POINT layer in EPSG:3005
#'
#' Two reasons, both load-bearing:
#'
#' 1. Geometry is always rebuilt from `longitude`/`latitude`, so a cache hit and
#'    a cache miss produce identical geometry rather than the WFS `SHAPE` in one
#'    case and rebuilt points in the other.
#' 2. It rebuilds them as **POINT**. Every fly function that takes centroids
#'    refuses anything else (fly#37, `fly/R/fly_filter.R:35`): `st_coordinates()`
#'    returns one row per feature for a POINT and one row per *vertex* for
#'    anything else, which turned 20 frames into 100 rows with 80 of them
#'    carrying another photo's attributes. So this is now the step that satisfies
#'    that guard, not merely a convenience.
#'
#' What used to be reason 1 is gone: an `as.data.frame()` coercion that stripped
#' the `tbl_df` class, because `fly_footprint()` silently dropped its four
#' reporting columns on tibble input (fly#35) — which is exactly what
#' `bcdata::collect()` returns. Fixed in fly 0.5.1, and measured against a real
#' `sf,bcdc_sf,tbl_df,tbl,data.frame` window before removing the workaround.
#' `aoi_check_footprint_cols()` is what would catch a regression now.
aoi_centroids_as_sf <- function(x) {
  sf::st_transform(
    # remove = FALSE keeps longitude/latitude as columns, so the frame survives
    # a parquet round-trip and every stage rebuilds the same geometry from them.
    sf::st_as_sf(sf::st_drop_geometry(x), coords = c("longitude", "latitude"),
                 crs = 4326, remove = FALSE),
    3005
  )
}

# --- Rejection ledger and report ------------------------------------------

# One row per frame in the buffered fetch window, each with exactly one
# outcome. The counts must reconcile to the window, which is what makes
# "what selection rejected and why" answerable rather than asserted.
aoi_reasons <- function() {
  c("selected", "no_footprint", "footprint_misses_aoi", "withdrawn", "no_bearing",
    "no_rotation_rule", "no_thumbnail_url", "fetch_failed", "georef_failed")
}

#' Columns every ledger must carry
#'
#' The three terrain columns are the point of issue #20. Before it,
#' `01_fetch.R` kept one column of `fly_footprint()`'s result and discarded the
#' rest, so `footprint_terrain`, `height_agl` and `dem_coverage` could not reach
#' the ledger even on a fly that returned them correctly — and nothing said so,
#' because an absent column reads as "this pipeline does not report terrain"
#' rather than as "this line drops it".
#'
#' Naming them here is what makes their arrival a measurement.
aoi_ledger_cols <- function() {
  c("aoi_id", "airp_id", "film_roll", "frame_number",
    "photo_year", "era", "footprint_basis",
    "footprint_terrain", "width_source", "footprint_bearing",
    "height_agl", "dem_coverage", "height_source",
    "dem_shortfall_m", "dem_elev_sd",
    "rotation", "rotation_source",
    "placement_source", "shift_x_m_3005", "shift_y_m_3005",
    "thumbnail_image_url", "selection_basis", "rejected_reason")
}

#' Refuse a ledger missing any declared column
#'
#' Extra columns pass. The ledger is allowed to grow ahead of its readers, and
#' refusing an unexpected column would make every future addition a breaking
#' change to a file three stages write.
#'
#' The case that actually arrives is a ledger written by an earlier run:
#' `02_georef.R` reads `data/select/<id>.csv` back off disk, and one from before
#' #20 has no terrain columns, one from before #23 no rotation or placement
#' source. That must abort naming the re-run, not silently write a short row over
#' a complete one.
aoi_ledger_check_cols <- function(ledger, id) {
  missing <- setdiff(aoi_ledger_cols(), names(ledger))
  if (length(missing)) {
    stop(
      "Ledger for '", id, "' is missing ", length(missing), " column(s): ",
      paste(missing, collapse = ", "), ".\n",
      "A ledger written by an earlier version of the pipeline lacks them. ",
      "Re-run 01_fetch.R ", id, " to rebuild it.",
      call. = FALSE
    )
  }
  invisible(ledger)
}

#' Refuse a ledger whose `aoi_id` is not the AOI it is written for
#'
#' #32: `01_fetch.R` wrote `aoi_id = id` inside a `transmute()` over a frame
#' carrying the catalogue's own `id` column, so every ledger held WFS feature ids
#' and nothing noticed, because nothing groups on the column yet. A missing
#' column is refused too, rather than read as "no offending values".
aoi_ledger_check_id <- function(ledger, id) {
  if (!"aoi_id" %in% names(ledger)) {
    stop("Ledger for '", id, "' has no aoi_id column.", call. = FALSE)
  }
  vals <- ledger[["aoi_id"]]
  bad <- unique(vals[is.na(vals) | vals != id])
  if (length(bad)) {
    stop(
      "Ledger for '", id, "' carries ", length(bad), " aoi_id value(s) other ",
      "than '", id, "', e.g. ", paste(utils::head(bad, 3), collapse = ", "), ".\n",
      "A ledger written before #32 holds WFS feature ids there. ",
      "Re-run 01_fetch.R ", id, " to rebuild it.",
      call. = FALSE
    )
  }
  invisible(ledger)
}

#' An AOI's ledger, read so that writing it back unchanged changes nothing
#'
#' 02 reads the ledger 01 wrote and writes it back with its failures folded in, so
#' its doubles are parsed exactly (`aoi_dbl()`): otherwise a rebuild's ledger differs
#' in the last digit on rows nothing touched (#64). `aoi_id` is read as character: an
#' id that looks numeric would otherwise be guessed as a double, fail
#' `aoi_ledger_check_id()`, and be written back reformatted.
aoi_ledger_read <- function(id) {
  path <- aoi_path("ledger", id)
  ledger <- readr::read_csv(path, show_col_types = FALSE,
                            col_types = readr::cols(aoi_id = "c"))
  text <- readr::read_csv(path, show_col_types = FALSE,
                          col_types = readr::cols(.default = "c"))
  for (k in names(ledger)[vapply(ledger, is.double, logical(1))]) {
    ledger[[k]] <- aoi_dbl(text[[k]])
  }
  ledger
}

#' Write the ledger, asserting it accounts for every candidate
#'
#' The count is read back from the centroid cache on disk rather than passed in.
#' A caller-supplied total is whatever the caller already computed from the
#' ledger itself — `nrow(ledger)` compared against `nrow(ledger)` — so the guard
#' held for any input and could not go red. The cache is an independent record
#' of how many frames the query returned.
aoi_ledger_write <- function(ledger, id) {
  cache <- aoi_path("centroids", id)
  if (!file.exists(cache)) {
    stop("No centroid cache for '", id, "' — cannot reconcile the ledger.",
         call. = FALSE)
  }
  window_n <- nrow(arrow::read_parquet(cache))

  if (nrow(ledger) != window_n) {
    stop(
      "Ledger does not reconcile for '", id, "': ", nrow(ledger),
      " rows against ", window_n, " frames in the cached fetch window.",
      call. = FALSE
    )
  }
  # Row count alone is weak in 01_fetch.R, where the ledger is a transmute() of
  # the frame read from this same cache and the counts agree by construction.
  # Unique ids is the part that can actually differ.
  if (dplyr::n_distinct(ledger$airp_id) != nrow(ledger)) {
    stop(
      "Ledger for '", id, "' has ", nrow(ledger), " rows but only ",
      dplyr::n_distinct(ledger$airp_id), " distinct airp_id — a frame is ",
      "counted more than once, so the rejection totals do not partition.",
      call. = FALSE
    )
  }

  aoi_ledger_check_cols(ledger, id)
  aoi_ledger_check_id(ledger, id)

  unknown <- setdiff(unique(ledger$rejected_reason), aoi_reasons())
  if (length(unknown)) {
    stop("Unregistered rejection reason(s): ",
         paste(unknown, collapse = ", "), call. = FALSE)
  }
  readr::write_csv(ledger, aoi_path("ledger", id))
  invisible(ledger)
}

#' Report lines describing how footprints were sized
#'
#' Two states, and the empty one is the delivered one. With terrain correction
#' off (`aoi_dem_enabled()`), `height_agl` and `dem_coverage` are `NA` on every
#' row — so this says so rather than rendering a table of nothing, which reads
#' as a pipeline that lost the numbers rather than one that never took them.
#'
#' The columns are re-coerced because a ledger arriving from
#' `readr::read_csv()` is not the ledger `01_fetch.R` built: an all-`NA` numeric
#' column round-trips through CSV as **logical**, and with the DEM off that is
#' both of these columns on every run. `mean()` of a logical is a proportion, so
#' without this the same section reports a coverage figure in `01_fetch.R` and a
#' different kind of number in `02_georef.R` from identical data.
aoi_terrain_lines <- function(ledger) {
  agl <- suppressWarnings(as.numeric(ledger$height_agl))
  cov <- suppressWarnings(as.numeric(ledger$dem_coverage))

  counts <- knitr::kable(
    dplyr::count(
      dplyr::mutate(ledger,
                    footprint_terrain = ifelse(is.na(footprint_terrain),
                                               "(no footprint)",
                                               footprint_terrain)),
      footprint_terrain,
      name = "frames"
    ),
    format = "markdown"
  )

  if (!any(!is.na(cov))) {
    return(c(
      counts,
      "",
      paste0("No DEM was applied, so `height_agl` and `dem_coverage` are empty ",
             "on every row. Footprints are sized from the catalogue's reported ",
             "scale, which understates their area by a median 14% and up to ",
             "26%, always in the same direction. See `aoi_dem_enabled()`.")
    ))
  }

  c(
    counts,
    "",
    paste0("- Frames with a terrain-corrected footprint: **",
           sum(!is.na(agl)), "**"),
    paste0("- `dem_coverage` range: **",
           paste(round(range(cov, na.rm = TRUE), 3), collapse = "–"), "**"),
    paste0("- Frames below fly's ", aoi_dem_coverage_min(),
           " coverage threshold: **",
           sum(cov < aoi_dem_coverage_min(), na.rm = TRUE), "**")
  )
}

#' Report lines on where each selected frame's rotation and placement came from
#'
#' The point of `rotation_source` is that assumed frames can be found and checked
#' by eye, so the report names the rolls rather than counting them: every roll at
#' `assumed_by_series` or `disputed`, and the 1975-76 `bc5xxx` rolls, whose five
#' known neighbours disagree, as "review each".
aoi_provenance_lines <- function(ledger) {
  sel <- ledger[ledger$rejected_reason == "selected", ]
  if (!nrow(sel)) return("No frames selected.")

  src <- function(x) ifelse(is.na(x), "(none: digital)", x)
  rolls <- function(which) {
    r <- sort(unique(sel$film_roll[which]))
    if (length(r)) paste0("`", r, "`", collapse = ", ") else "none"
  }
  review <- aoi_rotation_needs_review(sel$film_roll, as.integer(sel$photo_year))

  c(
    knitr::kable(dplyr::count(dplyr::mutate(sel, rotation_source = src(rotation_source)),
                              rotation_source, name = "frames"),
                 format = "markdown"),
    "",
    knitr::kable(dplyr::count(sel, placement_source, name = "frames"),
                 format = "markdown"),
    "",
    knitr::kable(dplyr::count(dplyr::mutate(sel, height_source = ifelse(
                   is.na(height_source), "(not judged)", height_source)),
                              height_source, name = "frames"),
                 format = "markdown"),
    "",
    paste0("- Rolls at `assumed_by_series`: ",
           rolls(sel$rotation_source %in% "assumed_by_series")),
    paste0("- Rolls at `disputed`: ", rolls(sel$rotation_source %in% "disputed")),
    paste0("- `bc5xxx` rolls flown 1975-76, **review each by eye**: ", rolls(review))
  )
}

#' The report's line naming a floodplain AOI's source, from the centroid cache's
#' record of it; nothing for an AOI that has none
aoi_source_line <- function(id) {
  side <- aoi_path("source", id)
  if (!file.exists(side)) return(character())
  rec <- jsonlite::fromJSON(side)
  paste0("- Floodplain: layer `", rec$layer, "` (in_wsg ", rec$in_wsg, ") of `", rec$href,
         "`, item ", rec$item, ", sha256 `", rec$sha256, "`; catalogue queried ",
         rec$queried_utc)
}

#' Render the per-AOI markdown report from the ledger
aoi_report_write <- function(ledger, id) {
  sel <- ledger[ledger$rejected_reason == "selected", ]

  by_era <- ledger |>
    dplyr::count(era, rejected_reason) |>
    tidyr::pivot_wider(names_from = rejected_reason, values_from = n,
                       values_fill = 0)

  yr <- if (nrow(sel)) range(sel$photo_year, na.rm = TRUE) else c(NA, NA)

  lines <- c(
    paste0("# ", id, " — ", aoi_label(id)),
    "",
    paste0("Generated ", format(Sys.Date())),
    "",
    "## Summary",
    "",
    paste0("- Frames in the ", aoi_fetch_buffer() / 1000,
           " km fetch window: **", nrow(ledger), "**"),
    paste0("- Frames selected: **", nrow(sel), "**",
           if ("selection_basis" %in% names(sel) && nrow(sel)) paste0(
             " (", sum(sel$selection_basis %in% "footprint"), " by footprint, ",
             sum(sel$selection_basis %in% "published"),
             " because already published)") else ""),
    paste0("- Year range obtained: **",
           if (is.na(yr[1])) "none" else paste(yr, collapse ="–"), "**"),
    aoi_source_line(id),
    "",
    "## Selected by era",
    "",
    knitr::kable(
      dplyr::count(sel, era, name = "selected"),
      format = "markdown"
    ),
    "",
    "## Every frame accounted for, by era",
    "",
    knitr::kable(by_era, format = "markdown"),
    "",
    "## How each footprint was sized",
    "",
    aoi_terrain_lines(ledger),
    "",
    "## Where rotation, placement and height came from (selected frames)",
    "",
    aoi_provenance_lines(ledger),
    "",
    "## Why frames were rejected",
    "",
    knitr::kable(
      dplyr::count(ledger, rejected_reason, name = "frames"),
      format = "markdown"
    ),
    "",
    "Rejection reasons:",
    "",
    "- `no_footprint` — `fly` could not size this frame, so it has no ground",
    "  footprint to select on. Keyed on `footprint_terrain` being absent, which",
    "  is the property itself; it used to be keyed on a `footprint_basis` string",
    "  fly stopped writing once it could size digital frames, and those frames",
    "  then fell through to `footprint_misses_aoi` — reported as *sized, but",
    "  missing the AOI* for a frame that was never sized at all.",
    "- `footprint_misses_aoi` — sized, but the ground footprint does not reach",
    paste0("  the AOI. Expected: the window is buffered by ",
           aoi_fetch_buffer() / 1000, " km precisely so no"),
    "  overlapping frame is missed, and most of that buffer does not overlap.",
    "- `withdrawn` — a frame on a roll listed in `data-raw/withdrawn_roll.csv`: it",
    "  shows other ground than where it would be published, so it is withheld, even",
    "  where it is already published, until the roll is placed (#94).",
    "- `no_bearing` — a film frame with no adjacent roll neighbour in the window,",
    "  so fly draws its footprint axis-aligned. Its per-roll rotation would place",
    "  the picture as though the aircraft flew due north, so it is withheld.",
    "- `no_rotation_rule` — a film frame on a roll with no measured rotation and",
    "  no series default (`aoi_rotation_default()`), such as the 1963 `bc4xxx`",
    "  rolls. Its scan orientation is unknown and a wrong guess turns the picture a",
    "  quarter or half turn, so it is withheld until the roll has a rotation (#54).",
    "- `no_thumbnail_url` — the catalogue has no thumbnail for this frame.",
    "- `fetch_failed` / `georef_failed` — the frame was selected and the",
    "  pipeline could not produce an asset for it."
  )

  writeLines(lines, aoi_path("report", id))
  invisible(lines)
}
