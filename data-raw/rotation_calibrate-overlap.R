# rotation_calibrate-overlap.R — measure rolls' scanning rotation from their own frames (#60, #81, #88)
#
# Usage (from the repo root):
#   Rscript data-raw/rotation_calibrate-overlap.R
#   Rscript data-raw/rotation_calibrate-overlap.R --from=data/logs/rotation_overlap/<stamp>
#
# --from writes from a run already measured, whose files name the fly that measured it.
#
# Neighbouring frames on a flight line overlap, so at the right rotation their common
# ground agrees. `fly::fly_rotation_calibrate()` warps each line at all four rotations and
# scores that agreement; a roll is decided only when at least two of its lines are
# decisive, agree, and two of them fly bearings 90 degrees or more apart. No reference
# imagery is needed. It cannot see a scan mirrored about the flight line, and it measures
# the public thumbnail, which is what this pipeline publishes.
#
# Writes three files, all or none:
#   data-raw/rotation_roll_overlap.csv        the rolls below that earn a row, never a
#                                             control; aoi_rotation_table()
#                                             (scripts/aoi.R) reads it beside the import
#   data-raw/rotation_roll_overlap_legs.csv   every qualifying leg of every roll measured
#   data-raw/rotation_roll_overlap_pairs.csv  every scored pair, from which a verdict recomputes
#
# Nothing is written unless the measurement first reproduces what is already known:
# at least two of three rolls a person has reviewed, with no decisive leg of any of them
# against its value, one roll fly has already measured, and every row already in the
# table. No roll in either table is at
# 180, so no control covers that value.
# aoi_rotation_table() refuses a roll in both tables. fly's full return is kept, pass or
# fail, in the run's folder under data/logs/rotation_overlap/, with the thumbnails and
# trial GeoTIFFs.

BCDC_CENTROIDS <- "0af7544c-f2ad-4553-bb37-889c94d4c571"  # AIMG_PHOTO_CENTROIDS_SP

# The five bc4xxx rolls of 1964 in morr_ff04's window.
SERIES_ROLLS <- c("bc4260", "bc4261", "bc4262", "bc4269", "bc4277")
# Published at 90 on the series assumption, and at another value in fly's table. It gets a
# row only if this run gives fly's value.
CHECK_ROLLS <- "bcc72"
# The 17 rolls #81 lists, the most doubtful of the 243 that published on a series default
# (the rest are #88). One that decides gets a row at
# whatever value it decides, so it is looked at beside a digital frame before the row is
# committed: this measurement cannot see a mirrored scan, and has been wrong (FALSE_LEGS).
ASSUMED_ROLLS <- c("bcc73", "bcc74", "bc7434", "bc7481", "bc7483",            # 1972-73, 305 mm
                   "bc5674", "bc5675",                                        # 1975
                   "bc7327", "bc7328", "bc7329", "bc7359", "bc7360", "bc7361", # 1971
                   "bc7362", "bc7363", "bc7364", "bc7381")
# Rolls `rotation_screen-reference.py` and a look beside the terrain found turned, each at the
# value it was published at then (#88). One gets a row only at another value: a roll that
# decides at the value it already had keeps its label.
SCREENED_ROLLS <- c(bc5255 = 0L)
# Rolls that decided, and whose picture beside a digital frame disagrees: roll = reason.
# They get no row and stay on their default. Add one, then write again with --from.
HELD_BY_PICTURE <- character(0)
# Reviewed by a person against orthophotos. bc5688 was in the table at 180 when this
# script first ran, and the run refused it: a river bend and a rail junction in frame 136
# then showed 0, and the table was corrected at its source (#75).
CONTROLS <- c("bc5301", "bc7325", "bc5688")
# Measured by fly with the same method: a replay, not an independent answer.
REPLAY <- "bc4261"
# The other 1964 bc4xxx rolls fly has measured, which ours must agree with.
FLY_SERIES <- c("bc4218", "bc4234")
# Decisive legs known to be wrong, because the roll was looked at beside digital frames of
# the same ground, whose placement owes nothing to a roll's rotation. bc4269's frames 123,
# 128, 133 and 137 match at 270; they are on two other lines, and a roll has one rotation,
# so this line's 180 is wrong too (#75; owner, 2026-12-24).
FALSE_LEGS <- data.frame(film_roll = "bc4269", first_frame = 233, rotation = 180L)

OUT <- c(rolls = "data-raw/rotation_roll_overlap.csv",
         legs  = "data-raw/rotation_roll_overlap_legs.csv",
         pairs = "data-raw/rotation_roll_overlap_pairs.csv")

# Rolls measured at once. fly finds and scores each roll's lines from that roll alone.
WORKERS <- 6L

#' Why this run may not be written, one line each; character(0) when it may
#'
#' `known`, `replay` and `series` are named by roll and hold the rotation each is
#' already known to have. `false_legs` are the series legs already found wrong; each excuses
#' that leg at that rotation, and nothing else. `rows` are the rows the table already has;
#' each must come out the same, unless its roll is now `held`.
overlap_refusals <- function(cal, known, replay, series, series_rolls = SERIES_ROLLS,
                             false_legs = FALSE_LEGS, rows = integer(0),
                             held = names(HELD_BY_PICTURE)) {
  state <- function(roll) {
    s <- cal$state[match(roll, cal$film_roll)]
    if (is.na(s)) "not returned" else s
  }
  decisive <- function(roll) {
    l <- cal$legs[cal$film_roll == roll]
    if (!length(l)) return(integer(0))
    l <- l[[1]]
    l$rotation[l$status == "scored" & l$decisive]
  }
  why <- character(0)
  add <- function(...) why <<- c(why, paste0(...))

  # An outage reads as "did not decide", so it is asked first and named as itself.
  for (i in seq_len(nrow(cal))) {
    if (cal$state[i] != "shipped" &&
        any(cal$legs[[i]]$status == "thumbnails_unavailable")) {
      add(cal$film_roll[i], ": thumbnails could not be fetched, so ", cal$state[i],
          " is not a result. Run again.")
    }
  }

  reproduced <- 0L
  for (roll in names(known)) {
    if (!roll %in% cal$film_roll) add(roll, " (control): not returned")
    off <- setdiff(decisive(roll), known[[roll]])
    if (length(off)) {
      add(roll, " (control): a decisive leg gives ", paste(off, collapse = ", "),
          ", and a person reviewed it at ", known[[roll]])
    }
    if (identical(state(roll), "shipped") &&
        identical(cal$rotation[cal$film_roll == roll], known[[roll]])) {
      reproduced <- reproduced + 1L
    }
  }
  if (reproduced < 2L) {
    add("only ", reproduced, " of ", length(known), " controls reproduced; 2 are needed")
  }

  for (roll in names(replay)) {
    got <- cal$rotation[cal$film_roll == roll]
    if (!identical(state(roll), "shipped") || !identical(got, replay[[roll]])) {
      add(roll, " (replay): fly's table has ", replay[[roll]], ", this run gave ",
          if (length(got)) got else NA, " (", state(roll), ")")
    }
  }

  for (roll in setdiff(names(rows), held)) {
    got <- cal$rotation[cal$film_roll == roll]
    if (!identical(state(roll), "shipped") || !identical(got, rows[[roll]])) {
      add(roll, " (already in the table): at ", rows[[roll]], ", this run gave ",
          if (length(got)) got else NA, " (", state(roll), ")")
    }
  }

  # The series default is one value, so every decisive leg in the series must name it:
  # a roll that decided nothing takes that value, and may not have evidence against it.
  # A false leg does not excuse its roll from the rule that decides a roll: fly's state
  # still counts it, so the roll stays undecided and takes the default.
  legs_in_series <- lapply(stats::setNames(series_rolls, series_rolls), function(roll) {
    l <- cal$legs[cal$film_roll == roll]
    if (!length(l)) return(integer(0))
    l <- l[[1]][l[[1]]$status == "scored" & l[[1]]$decisive, ]
    # paste() over no rows is one string, not none.
    if (!nrow(l)) return(integer(0))
    excused <- paste(roll, l$first_frame, l$rotation) %in%
      paste(false_legs$film_roll, false_legs$first_frame, false_legs$rotation)
    l$rotation[!excused]
  })
  values <- unique(c(unname(series), unlist(legs_in_series, use.names = FALSE)))
  if (length(values) > 1L) {
    off <- vapply(legs_in_series, function(v) length(setdiff(v, series[[1]])) > 0L, logical(1))
    add("the 1964 bc4xxx rolls do not agree on one rotation (", paste(sort(values), collapse = ", "),
        "); against fly's ", series[[1]], ": ", paste(series_rolls[off], collapse = ", "))
  }
  why
}

#' The rows the table gets: decided series and assumed rolls, and a check roll at its one
#' value, and a screened roll at any value but the one it was published at, less any roll
#' held back by its picture
overlap_rows <- function(cal, series_rolls, only_at, held = names(HELD_BY_PICTURE),
                         not_at = integer(0)) {
  dec <- cal[cal$state == "shipped" & !cal$film_roll %in% held, ]
  keep <- dec$film_roll %in% series_rolls |
    (dec$film_roll %in% names(only_at) & dec$rotation == unname(only_at[dec$film_roll])) |
    (dec$film_roll %in% names(not_at) & dec$rotation != unname(not_at[dec$film_roll]))
  dec <- dec[keep, ]
  dec <- dec[order(dec$film_roll, method = "radix"), ]
  data.frame(film_roll = dec$film_roll, rotation = dec$rotation,
             rotation_source = rep("measured", nrow(dec)))
}

#' Measure one roll, on a worker
overlap_roll <- function(frames, dest_dir) fly::fly_rotation_calibrate(frames, dest_dir = dest_dir)

#' Measure the rolls, and keep fly's return with the fly and the time it came from
overlap_measure <- function() {
  fly_sha <- utils::packageDescription("fly")$RemoteSha
  if (is.null(fly_sha) || !nzchar(fly_sha)) {
    stop("The installed fly records no RemoteSha, so the table could not name the fly that ",
         "measured it. Install it from GitHub.", call. = FALSE)
  }
  rolls <- c(SERIES_ROLLS, CHECK_ROLLS, ASSUMED_ROLLS, names(SCREENED_ROLLS), CONTROLS)
  frames <- bcdata::bcdc_query_geodata(BCDC_CENTROIDS) |>
    bcdata::filter(FILM_ROLL %in% !!rolls) |>
    bcdata::collect()
  names(frames) <- tolower(names(frames))
  missing <- setdiff(rolls, frames$film_roll)
  if (length(missing)) {
    stop("The catalogue returned no frames for ", paste(missing, collapse = ", "), call. = FALSE)
  }
  message(nrow(frames), " frames on ", length(rolls), " rolls")

  now <- Sys.time()
  dir <- file.path("data", "logs", "rotation_overlap", format(now, "%Y%m%dT%H%M%SZ", tz = "UTC"))
  dir.create(dir, recursive = TRUE)
  aoi <- new.env()
  sys.source("scripts/aoi.R", envir = aoi)
  cl <- aoi$aoi_georef_cluster(WORKERS)
  on.exit(aoi$aoi_georef_cluster_stop(cl), add = TRUE)
  jobs <- lapply(sort(rolls), function(roll) frames[which(frames$film_roll == roll), ])
  cal <- dplyr::bind_rows(parallel::clusterApplyLB(cl, jobs, overlap_roll,
                                                   dest_dir = file.path(dir, "work")))
  run <- list(cal = cal, fly_version = as.character(utils::packageVersion("fly")),
              fly_sha = substr(fly_sha, 1, 12), date = format(now, "%Y-%m-%d", tz = "UTC"))
  saveRDS(run, file.path(dir, "calibration.rds"))
  c(run, dir = dir)
}

main <- function(args = commandArgs(trailingOnly = TRUE)) {
  from <- sub("^--from=", "", args)
  if (length(args) > 1L || !all(startsWith(args, "--from="))) {
    stop("Usage: Rscript data-raw/rotation_calibrate-overlap.R [--from=<run folder>]", call. = FALSE)
  }
  suppressPackageStartupMessages(library(sf))

  fly_table <- utils::read.csv(system.file("extdata", "film_rotations.csv", package = "fly",
                                           mustWork = TRUE))
  fly_value <- function(rolls) {
    v <- fly_table$rotation[match(rolls, fly_table$film_roll)]
    if (anyNA(v)) {
      stop("fly's table no longer has roll(s) ", paste(rolls[is.na(v)], collapse = ", "),
           call. = FALSE)
    }
    stats::setNames(as.integer(v), rolls)
  }
  imported <- utils::read.csv("data-raw/rotation_roll.csv", comment.char = "#")
  hit <- match(CONTROLS, imported$film_roll)
  if (anyNA(hit) || !all(imported$rotation_source[hit] == "reviewed")) {
    stop("Every control must be `reviewed` in data-raw/rotation_roll.csv: ",
         paste(CONTROLS, collapse = ", "), call. = FALSE)
  }
  known <- stats::setNames(as.integer(imported$rotation[hit]), CONTROLS)

  run <- if (length(from)) {
    c(readRDS(file.path(from, "calibration.rds")), dir = from)
  } else {
    overlap_measure()
  }
  cal <- run$cal
  print(as.data.frame(cal[, c("film_roll", "state", "rotation", "legs_found", "legs_qualifying")]))

  has <- utils::read.csv(OUT[["rolls"]], comment.char = "#")
  why <- overlap_refusals(cal, known = known, replay = fly_value(REPLAY),
                          series = fly_value(FLY_SERIES),
                          rows = stats::setNames(as.integer(has$rotation), has$film_roll))
  if (length(why)) {
    stop("Nothing written. fly's return is in ", run$dir, "/calibration.rds:\n  ",
         paste(why, collapse = "\n  "), call. = FALSE)
  }

  rows <- overlap_rows(cal, c(SERIES_ROLLS, ASSUMED_ROLLS), fly_value(CHECK_ROLLS),
                       not_at = SCREENED_ROLLS)
  flat <- function(col) {
    out <- do.call(rbind, lapply(seq_len(nrow(cal)), function(i) {
      x <- as.data.frame(cal[[col]][[i]])
      cbind(film_roll = rep(cal$film_roll[i], nrow(x)),
            roll_state = rep(cal$state[i], nrow(x)), x)
    }))
    num <- vapply(out, is.double, logical(1))
    out[num] <- lapply(out[num], round, digits = 6)
    out
  }
  head <- sprintf(paste0("# %%s; measured from overlapping frames by fly_rotation_calibrate(), ",
                         "fly %s@%s, %s, by data-raw/rotation_calibrate-overlap.R, #60, #81, #88"),
                  run$fly_version, run$fly_sha, run$date)
  tabs <- list(rolls = rows, legs = flat("legs"), pairs = flat("pairs"))
  what <- c(rolls = "Per-roll scanning rotation for fly_georef()",
            legs  = "Every qualifying leg of every roll measured, controls included",
            pairs = "Every scored pair of frames, controls included")
  for (k in names(OUT)) {
    con <- file(OUT[[k]], open = "w")
    writeLines(sprintf(head, what[[k]]), con)
    utils::write.csv(tabs[[k]], con, row.names = FALSE, na = "")
    close(con)
  }
  message("Wrote ", nrow(rows), " roll(s): ",
          paste(rows$film_roll, rows$rotation, collapse = ", "))
  undecided <- setdiff(c(SERIES_ROLLS, CHECK_ROLLS, ASSUMED_ROLLS, names(SCREENED_ROLLS)), rows$film_roll)
  if (length(undecided)) message("No row for: ", paste(undecided, collapse = ", "))
}

# Run by Rscript, not when the tests source it for the two functions above.
if (sys.nframe() == 0L) main()
