# test_aoi.R — guards in scripts/aoi.R that must fail toward abort
#
# Run:
#   Rscript tests/test_aoi.R
#
# Every guard here is exercised against BOTH answers. One that has only ever been
# seen to pass is decoration, so `aoi_require_fly()` takes the formal names as an
# argument: the refusing cases are reachable without a second fly installed, and
# the accepting case is still driven against the real one as a positive control.

suppressPackageStartupMessages({
  library(sf)
  library(arrow)
})

source("scripts/aoi.R")

failures <- 0L
skipped  <- 0L

ok <- function(label, expr) {
  res <- tryCatch({
    stopifnot(isTRUE(expr))
    "PASS"
  }, error = function(e) paste0("FAIL — ", conditionMessage(e)))
  if (!identical(res, "PASS")) failures <<- failures + 1L
  message(sprintf("%-58s %s", label, res))
}

# Returns the error message, or NA when the expression did not abort. Testing
# "did it stop" alone is not enough: a suite with several guards has several ways
# to abort and only one of them is the evidence, so every refusal below is
# matched on its text.
refusal <- function(expr) {
  tryCatch({
    force(expr)
    NA_character_
  }, error = function(e) {
    m <- conditionMessage(e)
    # An abort carrying no message is not a usable refusal, and returning "" here
    # would let `!is.na(msg)` bless it. Name it instead, so the assertion that
    # matches on text fails rather than the one that only checks it stopped.
    if (!nzchar(m)) "<abort with empty message>" else m
  })
}

# --- aoi_require_fly() ----------------------------------------------------
# A capability check, with one version floor (below). #20 as filed prescribed a floor
# of fly 0.6.0; that was written the day 0.6.0 shipped and four releases have
# landed since, so the number was stale before the work started. What the
# pipeline actually needs is that `dem` reaches the three functions that size a
# footprint -- which is true from fly 0.5.1 through 0.10.0 and has no ceiling.

message("\n# aoi_require_fly()\n")

# The real installed fly must pass. This is the positive control: without it a
# guard that refuses everything would look identical to a guard that works.
ok("accepts the installed fly",
   is.na(refusal(aoi_require_fly())))

# Every one of the three has to be checked. A guard that reads only the first is
# indistinguishable from a working one until the day fly moves one of the others.
complete <- list(
  fly_filter    = c("photos_sf", "aoi_sf", "method", "buffer", "dem"),
  fly_footprint = c("centroids_sf", "negative_size", "format_size", "dem"),
  fly_georef    = c("fetch_result", "photos_sf", "dest_dir", "overwrite",
                    "srcnodata", "rotation", "dem")
)

ok("accepts a complete formal set", is.na(refusal(aoi_require_fly(complete))))

# An empty or unnamed list must not sail through. `names(NULL)` is NULL and
# vapply() over an empty list is logical(0), so the naive form falls out of the
# bottom reporting a fly it never inspected as capable.
for (bad in list(list(), stats::setNames(list(), character(0)),
                 list(c("a", "dem")), complete[c("fly_filter")])) {
  ok("refuses a formal set that is empty or under-named",
     !is.na(refusal(aoi_require_fly(bad))))
}

for (fn in names(complete)) {
  broken <- complete
  broken[[fn]] <- setdiff(broken[[fn]], "dem")
  msg <- refusal(aoi_require_fly(broken))
  ok(paste0("refuses a fly whose ", fn, "() has no `dem`"), !is.na(msg))
  # Naming the offending function is the difference between a message someone
  # can act on and one that sends them to read three signatures.
  ok(paste0("  ... names ", fn),
     !is.na(msg) && grepl(fn, msg, fixed = TRUE))
  # And names ONLY it. Without this the assertion above passes just as well for
  # a message that always lists all three, which would tell the reader nothing.
  ok(paste0("  ... and names no other function for ", fn),
     !is.na(msg) && !any(vapply(setdiff(names(complete), fn),
                                function(o) grepl(o, msg, fixed = TRUE),
                                logical(1))))
}

# All three missing at once must still name all three, not just the first found.
none <- lapply(complete, setdiff, "dem")
msg <- refusal(aoi_require_fly(none))
ok("refuses when all three lack `dem`", !is.na(msg))
ok("  ... names all three",
   !is.na(msg) && all(vapply(names(complete),
                             function(f) grepl(f, msg, fixed = TRUE), logical(1))))

# The remedy has to be in the message. A refusal that says what is wrong and not
# what to do sends the reader to the git log.
ok("  ... names the remedy",
   !is.na(msg) && grepl("install_github", msg, fixed = TRUE))
ok("  ... names the release the rebuild needs",
   !is.na(msg) && grepl("0.12.0", msg, fixed = TRUE))

# The floor (#68): fly 0.24.3 renames each finished warp into place, which no formal
# or column shows.
msg <- refusal(aoi_require_fly(complete, version = "0.24.2"))
ok("refuses a fly that warps in place, naming the floor and the remedy",
   !is.na(msg) && grepl("fly 0.24.2 is installed", msg, fixed = TRUE) &&
     grepl("fly@v0.24.3", msg, fixed = TRUE))
ok("  ... accepts the floor itself, and compares versions as versions",
   is.na(refusal(aoi_require_fly(complete, version = "0.24.3"))) &&
     is.na(refusal(aoi_require_fly(complete, version = "0.100.0"))) &&
     !is.na(refusal(aoi_require_fly(complete, version = "0.9.0"))))

# --- aoi_check_footprint_cols() -------------------------------------------
# The fly#35 guard. It was hoisted out of 01_fetch.R specifically so it could be
# driven here: inline in a stage script it could only ever be exercised by a full
# run against a fly old enough to have the bug.

message("\n# aoi_check_footprint_cols()\n")

fp_full <- as.data.frame(stats::setNames(
  rep(list(logical(0)), length(aoi_footprint_cols())), aoi_footprint_cols()))

ok("accepts a complete fly_footprint() result",
   is.na(refusal(aoi_check_footprint_cols(fp_full))))

# fly#35 dropped all four together, so that is the case to reach; each one alone
# is checked too, since a future regression need not drop the whole set.
msg <- refusal(aoi_check_footprint_cols(fp_full[, 0, drop = FALSE]))
ok("refuses a result with all four missing", !is.na(msg))
ok("  ... names fly#35", !is.na(msg) && grepl("fly#35", msg, fixed = TRUE))
ok("  ... names every missing column",
   !is.na(msg) && all(vapply(aoi_footprint_cols(),
                             function(c) grepl(c, msg, fixed = TRUE),
                             logical(1))))

for (col in aoi_footprint_cols()) {
  m <- refusal(aoi_check_footprint_cols(
    fp_full[, setdiff(aoi_footprint_cols(), col), drop = FALSE]))
  ok(paste0("refuses a result missing ", col), !is.na(m))
  ok(paste0("  ... names ", col), !is.na(m) && grepl(col, m, fixed = TRUE))
}

# The real result must pass. Positive control against fly itself rather than a
# constructed frame -- the whole point of fly#35 was that a CONSTRUCTED input
# behaved differently from the tibble bcdata returns, so a fixture built here
# cannot reach the failure this guard exists for.
#
# The cache is gitignored, so on a fresh clone this arm cannot run. Reported as
# SKIPPED rather than quietly dropped: an absent arm and a passing one look
# identical in a green summary, and this is the only assertion that drives fly.
# --- Pinned against the INSTALLED fly, with no cache ----------------------
# Both of these are fly's facts copied into aoi.R, and both were first written
# behind the centroid-cache gate below — which is gitignored, so they ran on one
# machine and nowhere else. Read from the installed package they need no data at
# all, which is what makes them run on a fresh clone.

message("\n# fly's own values, read from the installed package\n")

# NOT wrapped in a handler that downgrades a miss to a skip. A fly that renames
# this internal is exactly the fly whose threshold may have moved, so masking the
# rename disarms the pin on the one event it exists for.
ok("aoi_dem_coverage_min() matches fly's",
   identical(aoi_dem_coverage_min(), fly:::fly_dem_coverage_min()))

# The vocabulary, read out of fly_footprint()'s own source rather than re-typed.
# `dem_agl` and `no_dem_coverage` are emitted only under a DEM, so while
# aoi_dem_enabled() is FALSE no run and no fixture can reach them — this is the
# only check that does, and it is the one that matters the day #23 flips it.
fp_src <- paste(deparse(fly::fly_footprint), collapse = "\n")
for (v in aoi_terrain_values()) {
  ok(paste0("fly_footprint() still emits '", v, "'"),
     grepl(paste0('"', v, '"'), fp_src, fixed = TRUE))
}

cache <- "data/centroids/se_c.parquet"
if (file.exists(cache)) {
  real <- aoi_centroids_as_sf(arrow::read_parquet(cache))
  ok("the real bcdata-shaped input is tibble-backed",
     inherits(real, "tbl_df"))

  fp_real <- suppressWarnings(fly::fly_footprint(real))
  ok("fly_footprint() returns every declared column on it",
     is.na(refusal(aoi_check_footprint_cols(fp_real))))

  # Every literal below describes FLY, and a real fly object is in hand — so the
  # expectation comes from the object rather than from another repo literal.
  # This is the block round 4 named: four literals close here, not in four
  # separate designs.

  # The OTHER direction. `aoi_check_footprint_cols()` is a one-way setdiff, so a
  # seventh column fly adds is invisible to it — which is exactly how the set went
  # two columns stale between fly 0.8.0 and 0.10.0.
  added <- setdiff(names(fp_real), names(real))
  ok("aoi_footprint_cols() is fly's reporting set exactly, not a subset",
     setequal(added, aoi_footprint_cols()))
  if (!setequal(added, aoi_footprint_cols())) {
    message("      fly adds: ", paste(sort(added), collapse = ", "))
    message("      we declare: ",
            paste(sort(aoi_footprint_cols()), collapse = ", "))
  }

  # The terrain vocabulary, against what fly actually emits.
  ok("every footprint_terrain fly emits is in aoi_terrain_values()",
     length(setdiff(stats::na.omit(unique(fp_real$footprint_terrain)),
                    aoi_terrain_values())) == 0)

} else {
  # Name every assertion the gate withholds, not just the first, and COUNT them —
  # a fresh clone used to lose five of these and still print "All assertions
  # passed." An arm that did not run is a third state beside pass and fail.
  for (lab in c("the real bcdata-shaped input is tibble-backed",
                "fly_footprint() returns every declared column on it",
                "aoi_footprint_cols() is fly's reporting set exactly",
                "every footprint_terrain fly emits is in aoi_terrain_values()")) {
    skipped <<- skipped + 1L
    message(sprintf("%-58s %s", lab,
                    "SKIPPED - no centroid cache; run 01_fetch.R se_c"))
  }
}

# --- aoi_ledger_cols() ----------------------------------------------------

message("\n# aoi_ledger_cols()\n")

cols <- aoi_ledger_cols()

# Hardcoded on purpose, and independently of aoi_ledger_cols(). The ledger
# schema is a contract this repo chose, not a fact about a third party, so a
# expectation *derived* from the thing under test moves with it and can never go
# red -- which is exactly what happened to the first version of this block:
# building the fixture from aoi_ledger_cols() made the check setdiff(x, x), and
# appending a bogus column to aoi_ledger_cols() left the whole suite green.
expected_cols <- c(
  "aoi_id", "airp_id", "film_roll", "frame_number",
  "photo_year", "era", "footprint_basis",
  "footprint_terrain", "width_source", "footprint_bearing",
  "height_agl", "dem_coverage", "height_source",
  "dem_shortfall_m", "dem_elev_sd",
  "rotation", "rotation_source",
  "placement_source", "shift_x_m_3005", "shift_y_m_3005",
  "thumbnail_image_url", "selection_basis", "rejected_reason"
)

ok("schema matches the declared contract", identical(cols, expected_cols))
ok("carries every column fly_footprint() reports",
   all(aoi_footprint_cols() %in% cols))
ok("no duplicates", !anyDuplicated(cols))

# And the producer must actually build them. Weak as a parse, but it always runs
# and it catches the drift that matters: a column declared here and never
# assigned in the transmute() that writes the ledger.
#
# Two ways the first version of this was defeatable, both proven by mutation:
#
#   1. `sub()` returns its input UNCHANGED when the anchor does not match, so a
#      reformatted pipe or a renamed `ledger` silently made `block` the whole
#      file — where all 13 names appear and the assertion passes having checked
#      nothing. The failure path and the pass path were indistinguishable.
#   2. The extracted block carries the transmute's own COMMENTS, and those name
#      `footprint_basis` and `footprint_terrain` — the two columns whose loss
#      #20 exists to prevent. Deleting both from the code left this green.
fetch_src <- paste(readLines("scripts/01_fetch.R", warn = FALSE), collapse = "\n")
block <- sub(".*ledger <- window\\[window\\$in_window, \\] \\|>", "", fetch_src)
ok("the transmute block was actually located",
   nchar(block) < nchar(fetch_src))
block <- sub("sel_ids <-.*", "", block)

# Code only. A column named in a comment is not a column the ledger carries.
block <- paste(grep("^\\s*#", strsplit(block, "\n")[[1]],
                    value = TRUE, invert = TRUE), collapse = "\n")

# Cut at `rejected_reason =`. Everything after it is the case_when, whose body
# REFERENCES columns as inputs — `is.na(footprint_terrain)` — and a reference is
# not a declaration. Round 3 proved the cost: dropping only `footprint_terrain`
# from the output list left this green, because the name survives in the
# case_when. `rejected_reason` is checked on its own below, since it is declared
# by the very line being cut at.
outputs <- sub("rejected_reason\\s*=.*", "", block)
ok("the output list was separated from the case_when",
   nchar(outputs) < nchar(block))

declared <- setdiff(cols, "rejected_reason")
absent <- declared[!vapply(declared,
                           function(c) grepl(c, outputs, fixed = TRUE),
                           logical(1))]
ok("01_fetch.R's transmute() names every declared column",
   length(absent) == 0)
if (length(absent)) message("      absent: ", paste(absent, collapse = ", "))

ok("... and declares rejected_reason",
   grepl("rejected_reason\\s*=", block))

# #32. The window carries the catalogue's own `id` column, so a bare
# `aoi_id = id` inside transmute() resolves to the WFS feature id, not the loop
# variable. Only an injected value names the AOI. `outputs` is comment-free, so
# a bare assignment kept in a comment does not satisfy either line.
ok("the transmute assigns aoi_id from an injected id (#32)",
   grepl("aoi_id\\s*=\\s*(!!\\s*id|\\.env\\$id)\\b", outputs, perl = TRUE))
ok("  ... and never from a bare, data-masked `id`",
   !grepl("aoi_id\\s*=\\s*id\\b", outputs, perl = TRUE))

# --- The guard is actually wired in ---------------------------------------
# A guard nothing calls is decoration, and no unit test of the function itself
# can see it being dropped from a stage.

message("\n# aoi_require_fly() is called by every fly caller\n")

# Comments stripped first. Round 2 applied that to the transmute scan and not to
# these, and round 3 proved the gap: deleting the real call from 01_fetch.R and
# leaving `# guarded by aoi_require_fly() in aoi.R` left the whole suite green.
# A mention is not a call.
# Ask the parser rather than a regex. `^\s*#` drops comment LINES and keeps a
# code line's trailing comment whole, so `x <- NULL  # aoi_require_fly()` passed
# the scan below — round 2 closed total removal, round 3 closed the whole-line
# comment, and that was the third spelling of one defect. A wider regex is not
# the fix either: `sub("#.*", "", line)` truncates a `#` inside a string literal,
# and 01_fetch.R has one. `parse()` drops comments by construction and proves the
# file parses while it is at it.
# Ask the parse tree for a CALL, not the file for text. Four spellings of one
# defect were closed one at a time: total removal (round 2), a whole-line comment
# (round 3), a trailing comment (round 4), and a mention inside a STRING LITERAL
# (round 5) — `message("... guarded by aoi_require_fly() ...")` passed a
# `deparse(parse(f))` scan, and `scripts/aoi.R:59` is a live example of that
# shape. `all.names()` walks the tree and returns symbols; a string constant is
# not a symbol, so no spelling of a mention can survive it.
#
# Wrapped, because a file that does not parse must be a finding rather than an
# abort: uncaught, one syntax error in any stage script killed the suite mid-run
# and the summary never printed.
guarded <- function(f) {
  tryCatch(
    any(unlist(lapply(parse(f), all.names)) == "aoi_require_fly"),
    error = function(e) {
      message("      ", basename(f), " does not parse: ", conditionMessage(e))
      FALSE
    }
  )
}

for (f in c("scripts/00_review_samples.R", "scripts/01_fetch.R",
            "scripts/02_georef.R", "scripts/test_pipeline.R")) {
  ok(paste0(basename(f), " calls aoi_require_fly()"),
     guarded(f))
}

# The complement: any script calling fly must be in the list above. Catches a
# new stage that quietly becomes a fly caller without a guard.
#
# Matched on `fly::` as well as `library(fly)`. Every stage script here calls fly
# as `fly::fly_*`, so a new one written without the `library()` line — the
# ordinary style in this repo — would have been invisible to a `library(fly)`
# filter. That is precisely the case this complement exists for: the caller
# round 1 caught being unguarded was found by a human reading, not by this.
fly_callers <- Filter(function(f) {
  grepl("library\\(fly\\)|fly::", paste(readLines(f, warn = FALSE),
                                        collapse = "\n"))
}, list.files("scripts", pattern = "\\.R$", full.names = TRUE))

# `all()` over an empty set is TRUE, so without this a wrong working directory or
# a renamed scripts/ turns the assertion below into a green no-op.
ok("found the fly callers at all", length(fly_callers) >= 4)

# aoi.R defines the guard rather than calling it, and mentions its own name in a
# stop() message — so it is excluded by name rather than being allowed to pass on
# that mention.
fly_callers <- setdiff(fly_callers, "scripts/aoi.R")

unguarded <- Filter(function(f) !guarded(f), fly_callers)

ok("no unguarded fly caller in scripts/", length(unguarded) == 0)
if (length(unguarded)) {
  message("      unguarded: ", paste(basename(unguarded), collapse = ", "))
}

# --- aoi_ledger_check_cols() ----------------------------------------------
# The schema check is what makes "the three columns actually reached the ledger"
# a measurement rather than an assertion. Both answers, and the refusal names the
# missing column and the remedy.

message("\n# aoi_ledger_check_cols()\n")

full <- as.data.frame(stats::setNames(
  rep(list(logical(0)), length(cols)), cols))

ok("accepts a complete ledger",
   is.na(refusal(aoi_ledger_check_cols(full, "se_a"))))

short <- full[, setdiff(cols, "dem_coverage"), drop = FALSE]
msg <- refusal(aoi_ledger_check_cols(short, "se_a"))
ok("refuses a ledger missing a terrain column", !is.na(msg))
ok("  ... names the missing column",
   !is.na(msg) && grepl("dem_coverage", msg, fixed = TRUE))
ok("  ... names the remedy",
   !is.na(msg) && grepl("01_fetch.R", msg, fixed = TRUE))

# A ledger predating this issue is the case that actually arrives: 02_georef.R
# reads data/select/<id>.csv from disk, and one written before #20 has none of
# the three.
pre20 <- full[, setdiff(cols, c("footprint_terrain", "height_agl",
                                "dem_coverage")), drop = FALSE]
msg <- refusal(aoi_ledger_check_cols(pre20, "se_a"))
ok("refuses a pre-#20 ledger", !is.na(msg))
ok("  ... names all three missing columns",
   !is.na(msg) && all(vapply(c("footprint_terrain", "height_agl", "dem_coverage"),
                             function(c) grepl(c, msg, fixed = TRUE),
                             logical(1))))

# Extra columns are not an error — the ledger is allowed to grow ahead of the
# readers, and refusing them would make every future addition a breaking change.
wide <- full
wide$width_source <- logical(0)
ok("tolerates an extra column",
   is.na(refusal(aoi_ledger_check_cols(wide, "se_a"))))

# --- aoi_ledger_check_id() ------------------------------------------------
# #32. The parse check above catches one spelling; this catches the class, in
# every stage that writes or reads a ledger. Fixtures carry rows, because every
# column check passes vacuously on the zero-row `full` above.

message("\n# aoi_ledger_check_id()\n")

wfs <- "WHSE_IMAGERY_AND_BASE_MAPS.AIMG_PHOTO_CENTROIDS_SP.1174688"

ok("accepts a ledger whose aoi_id is the AOI",
   is.na(refusal(aoi_ledger_check_id(
     data.frame(aoi_id = c("se_c", "se_c"), airp_id = 1:2), "se_c"))))
ok("accepts a zero-row ledger",
   is.na(refusal(aoi_ledger_check_id(
     data.frame(aoi_id = character(0)), "se_c"))))

msg <- refusal(aoi_ledger_check_id(
  data.frame(aoi_id = c(wfs, wfs), airp_id = 1:2), "se_c"))
ok("refuses WFS feature ids (the #32 ledger)", !is.na(msg))
ok("  ... names the AOI",
   !is.na(msg) && grepl("'se_c'", msg, fixed = TRUE))
ok("  ... names an offending value",
   !is.na(msg) && grepl(wfs, msg, fixed = TRUE))
ok("  ... names the remedy",
   !is.na(msg) && grepl("01_fetch.R", msg, fixed = TRUE))

ok("refuses a ledger mixing the AOI with another",
   !is.na(refusal(aoi_ledger_check_id(
     data.frame(aoi_id = c("se_c", "se_b"), airp_id = 1:2), "se_c"))))
ok("refuses an NA aoi_id",
   !is.na(refusal(aoi_ledger_check_id(
     data.frame(aoi_id = c("se_c", NA), airp_id = 1:2), "se_c"))))
# A missing column must not read as "no offending values".
ok("refuses a ledger with no aoi_id column",
   !is.na(refusal(aoi_ledger_check_id(data.frame(airp_id = 1:2), "se_c"))))

# Wired in, asked of the parse tree as for aoi_require_fly() above: the writer
# every stage goes through, and 02_georef.R's read, which must abort before any
# GeoTIFF is written rather than at the write after them.
#
# The writer must CALL it (a bare symbol reference is not a call) in a statement
# before the one that writes, or a mis-keyed ledger overwrites the good one on
# disk and is refused only afterwards. Both anchors must be found, as below.
calls_in <- function(e) {
  if (!is.call(e)) return(character(0))
  f <- e[[1]]
  nm <- if (is.name(f)) {
    as.character(f)
  } else if (is.call(f) && identical(f[[1]], as.name("::"))) {
    as.character(f[[3]])
  } else {
    character(0)
  }
  c(nm, unlist(lapply(as.list(e)[-1], calls_in)))
}
ok("aoi_ledger_write() calls aoi_ledger_check_id() before writing",
   tryCatch({
     stmts <- as.list(body(aoi_ledger_write))[-1]
     first <- function(fn) {
       min(which(vapply(stmts, function(st) fn %in% calls_in(st), logical(1))),
           Inf)
     }
     at <- first("aoi_ledger_check_id")
     wr <- first("write_csv")
     is.finite(at) && is.finite(wr) && at < wr
   }, error = function(e) FALSE))
# "On the read" means before any work: the check CALL must come after the
# ledger's read_csv() and before every call that touches files. Since #55 the
# read and the check are in aoi_georef_inputs(), and 02_georef.R calls that
# before aoi_georef_jobs() (fly_footprint() inside),
# aoi_georef_manifest_unvouch() (the stale-GeoTIFF unlink()) and
# aoi_georef_run() (fly_georef() inside). Parse data, not text: a mention in
# a comment or a string is not a call token. Every anchor must be FOUND. An
# absent one is Inf, and a comparison against Inf passes any placement -- round 2
# of the review showed fly_georef() passed as a value (do.call, purrr::map) does
# exactly that.
call_line <- function(pd, fn) {
  min(pd$line1[pd$token == "SYMBOL_FUNCTION_CALL" & pd$text == fn], Inf)
}
ok("aoi_georef_inputs() calls aoi_ledger_check_id() on the read",
   tryCatch({
     pd <- utils::getParseData(parse("scripts/aoi.R", keep.source = TRUE))
     def <- pd$line1[pd$token == "SYMBOL" & pd$text == "aoi_georef_inputs"][1]
     nxt <- min(pd$line1[pd$token == "SYMBOL" & pd$line1 > def &
                           grepl("^aoi_", pd$text) & pd$col1 == 1], Inf)
     pd <- pd[pd$line1 > def & pd$line1 < nxt, ]
     at <- call_line(pd, "aoi_ledger_check_id")
     read <- call_line(pd, "aoi_ledger_read")
     all(is.finite(c(def, at, read))) && read < at
   }, error = function(e) FALSE))
ok("02_georef.R reads its inputs before any work",
   tryCatch({
     pd <- utils::getParseData(parse("scripts/02_georef.R", keep.source = TRUE))
     at <- call_line(pd, "aoi_georef_inputs")
     work <- vapply(c("aoi_georef_jobs", "aoi_georef_write"),
                    function(fn) call_line(pd, fn), numeric(1))
     all(is.finite(c(at, work))) && at < min(work)
   }, error = function(e) FALSE))
ok("test_pipeline.R georeferences through 02's helpers, and warps nothing itself (#57)",
   tryCatch({
     ex <- parse("scripts/test_pipeline.R", keep.source = TRUE)
     pd <- utils::getParseData(ex)
     # The windows first: the fetch downloads thumbnails and deletes broken ones.
     steps <- vapply(c("aoi_ledger_read", "aoi_windows_agree", "fly_fetch", "aoi_fetch_drop_broken",
                       "aoi_georef_orphans_refuse", "aoi_georef_partials_sweep",
                       "aoi_georef_inputs", "aoi_georef_jobs", "aoi_georef_write"),
                     function(fn) call_line(pd, fn), numeric(1))
     all(is.finite(steps)) && !is.unsorted(steps, strictly = TRUE) &&
       !"fly_georef" %in% unlist(lapply(ex, all.names))
   }, error = function(e) FALSE))
ok("02_georef.R checks the windows agree, then sweeps unfinished warps once no earlier worker runs",
   tryCatch({
     pd <- utils::getParseData(parse("scripts/02_georef.R", keep.source = TRUE))
     at <- vapply(c("aoi_windows_agree", "aoi_georef_orphans_refuse",
                    "aoi_georef_partials_sweep", "aoi_georef_cluster"),
                  function(fn) call_line(pd, fn), numeric(1))
     all(is.finite(at)) && !is.unsorted(at, strictly = TRUE)
   }, error = function(e) FALSE))
ok("02_georef.R refuses on a killed run's workers before starting its own, and records them",
   tryCatch({
     pd <- utils::getParseData(parse("scripts/02_georef.R", keep.source = TRUE))
     refuse <- call_line(pd, "aoi_georef_orphans_refuse")
     start <- call_line(pd, "aoi_georef_cluster")
     work <- call_line(pd, "aoi_georef_write")
     rec <- pd$line1[pd$token == "SYMBOL_SUB" & pd$text == "pidfile"]
     all(is.finite(c(refuse, start, work))) && refuse < start && start < work &&
       start %in% rec && call_line(pd, "aoi_georef_pidfile") == start
   }, error = function(e) FALSE))
ok("aoi_georef_jobs() footprints, through aoi_georef_footprint_job(), and aoi_georef_job() warps",
   "aoi_georef_footprint_job" %in% all.names(body(aoi_georef_jobs)) &&
     "fly_footprint" %in% all.names(body(aoi_georef_footprint_job)) &&
     "fly_georef" %in% all.names(body(aoi_georef_job)))

# The call that shapes every GeoTIFF is not in the reuse key (#59): 02 would keep
# rasters written by the old call. So changing it has to be deliberate.
ok(paste("aoi_georef_job()'s fly_georef() call is the one the GeoTIFFs on disk were written by.",
         "If you meant to change it, run georef_reuse-check.R --n=30000 (or delete the",
         "GeoTIFFs), then update this test:"),
   identical(body(aoi_georef_job), quote({
     dem <- if (is.null(job$dem_path)) NULL else terra::rast(job$dem_path)
     fly::fly_georef(job$fr, job$ph, dest_dir = job$dest_dir, rotation = "auto", dem = dem)
   }), ignore.srcref = TRUE))

# --- aoi_rotation_default() -----------------------------------------------
# The series rule for rolls nobody measured (#23). Re-typed from the #23 body and
# research section 14, not derived from the function: a boundary moved by a year
# must go red here.

message("\n# aoi_rotation_default()\n")

ok("bc5xxx through 1974 is 0",
   identical(aoi_rotation_default(c("bc5281", "bc5420", "bc5596"), c(1968, 1972, 1974)),
             c(0L, 0L, 0L)))
ok("bc5xxx 1975-76 is 90",
   identical(aoi_rotation_default(c("bc5688", "bc5700"), c(1975, 1976)), c(90L, 90L)))
ok("  ... and is flagged for review",
   identical(aoi_rotation_needs_review(c("bc5688", "bc5700", "bc5596", "bc7796"),
                                       c(1975, 1976, 1974, 1976)),
             c(TRUE, TRUE, FALSE, FALSE)))
ok("bc5xxx after 1976 has no default, not a guess",
   is.na(aoi_rotation_default("bc5800", 1977)))
ok("bc5xxx with no year has no default",
   is.na(aoi_rotation_default("bc5300", NA)))
ok("bc7xxx on, bcb and bcc are 90",
   identical(aoi_rotation_default(c("bc7796", "bc78065", "bc83062", "bcb98013", "bcc00085", "bcc668"),
                                  c(1977, 1978, 1983, 1998, 2000, 1990)),
             rep(90L, 6)))
ok("bc4xxx flown in 1964 is 270, measured or not",
   identical(aoi_rotation_default(c("bc4261", "bc4239"), c(1964, 1964)), c(270L, 270L)))
ok("  ... and in any other year, or with none, has no default (#60)",
   all(is.na(aoi_rotation_default(c("bc4134", "bc4300", "bc4261"), c(1963, 1965, NA)))))
ok("an unknown series has no default",
   all(is.na(aoi_rotation_default(c("bcd12008", "xx5281", "bc5281a", NA), c(2012, 1968, 1968, 1968)))))
ok("empty in, empty out",
   identical(aoi_rotation_default(character(0), integer(0)), integer(0)))

# --- aoi_rotation_for() ---------------------------------------------------
# Film gets the roll's measured value, else the series default; digital gets NA,
# because a supplied rotation overrides the corner mapping fly measured.

message("\n# aoi_rotation_for()\n")

tab <- data.frame(film_roll = c("bc5282", "bc83062", "bc81050"),
                  rotation = c(90L, 0L, 90L),   # deliberately unlike the series rule
                  rotation_source = c("reviewed", "measured", "disputed"))

r <- aoi_rotation_for(
  media             = c("Film - BW", "Film - BW", "Film - Colour", "Digital - Colour", "Film - BW"),
  footprint_terrain = c("dem_agl", "dem_agl", "dem_agl", "gsd_scaled", "dem_agl"),
  film_roll         = c("bc5282", "bc83062", "bc7796", "bcd12008", "bc81050"),
  photo_year        = c(1968, 1983, 1977, 2012, 1981),
  table = tab)

ok("the table beats the series rule",
   identical(r$rotation[1:2], c(90L, 0L)))
ok("  ... and carries the table's source",
   identical(r$rotation_source[c(1, 2, 5)], c("reviewed", "measured", "disputed")))
ok("an unmeasured film roll takes the series default",
   identical(r$rotation[3], 90L) && identical(r$rotation_source[3], "assumed_by_series"))
ok("digital gets no rotation and no source",
   is.na(r$rotation[4]) && is.na(r$rotation_source[4]))
ok("film on an unknown series is left NA, unsourced",
   { u <- aoi_rotation_for("Film - BW", "dem_agl", "zz999", 1970, table = tab)
     is.na(u$rotation) && is.na(u$rotation_source) })
ok("NA media is not film",
   is.na(aoi_rotation_for(NA_character_, "dem_agl", "bc5282", 1968, table = tab)$rotation))
ok("anchored at the start of media",
   is.na(aoi_rotation_for("Digital Film - X", "dem_agl", "bc5282", 1968, table = tab)$rotation))
ok("empty input gives zero rows",
   nrow(aoi_rotation_for(character(0), character(0), character(0), integer(0), table = tab)) == 0L)

# The rolls come from two tables: the import, and this repo's own overlap measurement
# (#60). Both are read, both are needed, and a roll may have only one row.
rot_csv <- function(rolls, rotation, source) {
  f <- tempfile(fileext = ".csv")
  writeLines(c("# a provenance comment", "\"film_roll\",\"rotation\",\"rotation_source\"",
               sprintf("\"%s\",%d,\"%s\"", rolls, rotation, source)), f)
  f
}
imp <- rot_csv(c("bc5281", "bc83062"), c(0L, 90L), c("reviewed", "measured"))
two <- aoi_rotation_table(imp, rot_csv("bc4261", 270L, "measured"))
ok("both rotation tables are read together",
   identical(two$film_roll, c("bc5281", "bc83062", "bc4261")) &&
     identical(two$rotation, c(0L, 90L, 270L)) &&
     identical(two$rotation_source, c("reviewed", "measured", "measured")))
msg <- refusal(aoi_rotation_table(imp, rot_csv(c("bc4261", "bc83062"), c(270L, 90L), "measured")))
ok("a roll in both tables is refused, by name, even when they agree",
   !is.na(msg) && grepl("bc83062", msg, fixed = TRUE) && !grepl("bc4261", msg, fixed = TRUE))
gone <- tempfile(fileext = ".csv")
ok("a missing table is refused, by name, either one",
   grepl(gone, refusal(aoi_rotation_table(imp, gone)), fixed = TRUE) &&
     grepl(gone, refusal(aoi_rotation_table(gone, imp)), fixed = TRUE))

over <- utils::read.csv("data-raw/rotation_roll_overlap.csv", comment.char = "#",
                        colClasses = "character")
ok("every overlap row is measured, a quarter turn, and a roll once",
   nrow(over) > 0L && all(over$rotation_source == "measured") &&
     all(over$rotation %in% c("0", "90", "180", "270")) && !anyDuplicated(over$film_roll))

# The real table reads and uses the committed vocabulary.
real_tab <- aoi_rotation_table()
ok("the committed table holds every overlap row", all(over$film_roll %in% real_tab$film_roll))
ok("rolls found turned are at the value found, not their series default (#75, #81, #88)",
   identical(real_tab$rotation[match(c("bcc72", "bcc73", "bcc74", "bcb00003", "bc5255", "bc5674", "bc5675", "bc5688"),
                                     real_tab$film_roll)], c(270L, 270L, 270L, 270L, 270L, 0L, 0L, 0L)))
pl_csv <- function(airp_id, source, x, y) {
  f <- tempfile(fileext = ".csv")
  writeLines(c("# a provenance comment", "airp_id,film_roll,placement_source,shift_x_m_3005,shift_y_m_3005",
               sprintf("%s,bc1,%s,%s,%s", airp_id, source, x, y)), f)
  f
}
pl_imp <- pl_csv(c(1, 2, 3, 4), c("none", "manual", "correlator", "none"), c("0", "5", "1659", "0"),
                 c("0", "6", "-7", "0"))
pl <- aoi_placement_table(pl_imp, pl_csv(c(1, 3, 9), c("roll_model", "correlator", "correlator"),
                                         c("-10.5", "1659.0", "3"), c("20", "-7.0", "4")))
ok("a placement measured here replaces an imported `none`, and one imported alone stands (#91)",
   identical(pl$placement_source[match(c("1", "2", "4"), pl$airp_id)], c("roll_model", "manual", "none")) &&
     identical(pl$shift_x_m_3005[match(c("1", "2", "4"), pl$airp_id)], c(-10.5, 5, 0)) &&
     identical(pl$shift_y_m_3005[match(c("1", "2", "4"), pl$airp_id)], c(20, 6, 0)))
ok("  ... one row a frame, the same shift in both tables included, and the four columns 01 reads",
   identical(sort(pl$airp_id), c("1", "2", "3", "4", "9")) &&
     identical(names(pl), c("airp_id", "placement_source", "shift_x_m_3005", "shift_y_m_3005")))
pl_bad <- function(...) refusal(aoi_placement_table(pl_imp, pl_csv(...)))
ok("a frame the two tables shift differently is refused, by name",
   grepl("\\b3\\b", pl_bad(c(1, 3), "correlator", c("1", "1660"), "-7")) &&
     grepl("\\b2\\b", pl_bad(2, "correlator", "5", "6")))
ok("a frame twice in either table is refused, by name",
   grepl("more than once.*\\b8\\b", pl_bad(c(8, 8), "correlator", "1", "1")) &&
     grepl("more than once.*\\b8\\b", refusal(aoi_placement_table(pl_csv(c(8, 8), "none", "0", "0"), pl_imp))))
ok("a source that is not one measured here is refused",
   grepl("none", pl_bad(8, "none", "0", "0")) && grepl("manual", pl_bad(8, "manual", "0", "0")))
ok("a shift that is not a number is refused, in either table",
   all(grepl("\\b8\\b", c(pl_bad(8, "correlator", "", "1"), pl_bad(8, "correlator", "1", "Inf"),
                         pl_bad(8, "correlator", "1", "x"),
                         refusal(aoi_placement_table(pl_csv(8, "manual", "", "1"), pl_csv(9, "correlator", "1", "1")))))))
ok("a missing placement table is refused, by name, either one",
   grepl(gone, refusal(aoi_placement_table(pl_imp, gone)), fixed = TRUE) &&
     grepl(gone, refusal(aoi_placement_table(gone, pl_imp)), fixed = TRUE))

real_pl <- aoi_placement_table()
own <- utils::read.csv("data-raw/placement_digital_shift.csv", comment.char = "#", colClasses = "character")
bc5688 <- own[own$film_roll == "bc5688", ]
ok("bc5688's 31 published frames move north by 1.2 to 2.1 km (#82)",
   identical(sort(bc5688$airp_id), as.character(1284853:1284883)) &&
     all(as.numeric(bc5688$shift_y_m_3005) > 1200 & as.numeric(bc5688$shift_y_m_3005) < 2100) &&
     identical(sum(bc5688$placement_source == "correlator"), 30L))
at <- match(own$airp_id, real_pl$airp_id)
ok("every correction measured here is the one the window gets (#82, #91)",
   !anyNA(at) && !anyDuplicated(real_pl$airp_id) &&
     identical(real_pl$placement_source[at], own$placement_source) &&
     identical(real_pl$shift_x_m_3005[at], as.numeric(own$shift_x_m_3005)) &&
     identical(real_pl$shift_y_m_3005[at], as.numeric(own$shift_y_m_3005)))
imported <- utils::read.csv("data-raw/placement_frame.csv", comment.char = "#", colClasses = "character")
rest <- imported[!imported$airp_id %in% own$airp_id, ]
ok("  ... and every other imported row stands as it was",
   nrow(rest) > 0L && identical(real_pl$placement_source[match(rest$airp_id, real_pl$airp_id)],
                                rest$placement_source) &&
     nrow(real_pl) == nrow(rest) + nrow(own))
ok("the committed rotation table carries only known sources",
   all(real_tab$rotation_source %in% c("measured", "reviewed", "disputed")))
ok("  ... and only quarter turns",
   all(real_tab$rotation %in% c(0L, 90L, 180L, 270L)))

# --- rotation_calibrate-overlap.R -----------------------------------------
# What the script may write, decided from fly's return before anything is written.

message("\n# rotation_calibrate-overlap.R\n")

ovl <- new.env()
sys.source("data-raw/rotation_calibrate-overlap.R", envir = ovl)

cal_row <- function(roll, state, rotation, legs = NULL) {
  if (is.null(legs)) legs <- leg(rotation)
  dplyr::tibble(film_roll = roll, rotation = as.integer(rotation), state = state,
                legs = list(legs))
}
leg <- function(rotation, decisive = TRUE, status = "scored", first_frame = 1) {
  data.frame(first_frame = first_frame, status = status, decisive = decisive,
             rotation = as.integer(rotation))
}
known <- c(bc5301 = 0L, bc7325 = 90L, bc5688 = 180L)
good <- dplyr::bind_rows(
  cal_row("bc5301", "shipped", 0L), cal_row("bc7325", "shipped", 90L),
  cal_row("bc5688", "shipped", 180L), cal_row("bc4261", "shipped", 270L),
  cal_row("bc4262", "shipped", 270L), cal_row("bcc72", "shipped", 270L))
swap <- function(...) {
  r <- cal_row(...)
  dplyr::bind_rows(good[good$film_roll != r$film_roll, ], r)
}
refuse <- function(cal) ovl$overlap_refusals(cal, known = known, replay = c(bc4261 = 270L),
                                             series = c(bc4218 = 270L), false_legs = false)
false <- data.frame(film_roll = "bc4262", first_frame = 50, rotation = 180L)

ok("controls that reproduce are accepted", length(refuse(good)) == 0L)
ok("two of the three controls are enough when the third does not decide",
   length(refuse(swap("bc5688", "no_decisive_leg", NA, leg(NA, FALSE)))) == 0L)
ok("one of the three is not",
   length(refuse(dplyr::bind_rows(
     good[!good$film_roll %in% c("bc5688", "bc7325"), ],
     cal_row("bc5688", "no_decisive_leg", NA, leg(NA, FALSE)),
     cal_row("bc7325", "one_decisive_leg", NA, leg(90L))))) > 0L)
r <- refuse(swap("bc7325", "one_decisive_leg", NA, leg(270L)))
ok("one decisive leg naming another rotation is a miss, though the roll did not ship",
   any(grepl("bc7325", r)) && any(grepl("270", r)))
ok("a control missing from the return is a miss",
   any(grepl("bc5301", refuse(good[good$film_roll != "bc5301", ]))))
ok("the replayed roll must give fly's shipped value, and must ship",
   any(grepl("bc4261", refuse(swap("bc4261", "shipped", 90L)))) &&
     any(grepl("bc4261", refuse(swap("bc4261", "single_direction", NA, leg(270L))))))
ok("a 1964 roll that decides against the others is refused",
   any(grepl("bc4262", refuse(swap("bc4262", "shipped", 90L)))))
ok("  ... but one with no decisive leg at all has nothing against them",
   length(refuse(swap("bc4262", "no_decisive_leg", NA, leg(NA, FALSE)))) == 0L)
one <- function(rotation, first_frame) {
  refuse(swap("bc4262", "one_decisive_leg", NA, leg(rotation, first_frame = first_frame)))
}
ok("  ... or has one leg against them, though it did not decide",
   any(grepl("bc4262", one(180L, 1))))
ok("  ... unless that leg, at that rotation, is one already found wrong",
   length(one(180L, 50)) == 0L && any(grepl("bc4262", one(90L, 50))))
ok("missing thumbnails on an undecided roll mean run again, not a result",
   any(grepl("run again", refuse(swap("bc4262", "one_decisive_leg", NA,
     rbind(leg(270L), leg(NA, FALSE, "thumbnails_unavailable"))))), ignore.case = TRUE))

rows <- ovl$overlap_rows(good, series_rolls = c("bc4261", "bc4262"), only_at = c(bcc72 = 270L))
ok("rows are the decided rolls asked for, never a control",
   identical(rows$film_roll, c("bc4261", "bc4262", "bcc72")) &&
     identical(rows$rotation, rep(270L, 3)) && all(rows$rotation_source == "measured"))
ok("  ... an undecided roll gets none, and bcc72 only at its one value",
   identical(ovl$overlap_rows(
     dplyr::bind_rows(good[!good$film_roll %in% c("bc4262", "bcc72"), ],
                      cal_row("bc4262", "one_decisive_leg", NA, leg(270L)),
                      cal_row("bcc72", "shipped", 90L)),
     series_rolls = c("bc4261", "bc4262"), only_at = c(bcc72 = 270L))$film_roll, "bc4261"))

ok("a roll held back by its picture gets no row, though it decided (#81)",
   identical(ovl$overlap_rows(good, series_rolls = c("bc4261", "bc4262"),
                              only_at = c(bcc72 = 270L), held = "bc4262")$film_roll,
             c("bc4261", "bcc72")))
ok("an assumed roll gets a row at whatever value it decides (#81)",
   identical(ovl$overlap_rows(swap("bc4262", "shipped", 90L), series_rolls = "bc4262",
                              only_at = integer(0))$rotation, 90L))
had <- function(cal, held = character(0)) {
  ovl$overlap_refusals(cal, known = known, replay = c(bc4261 = 270L), series = c(bc4218 = 270L),
                       false_legs = false, rows = c(bcc72 = 270L), held = held)
}
ok("a row already in the table that reproduces is accepted", length(had(good)) == 0L)
ok("  ... at another value, undecided or not measured, it is refused by name",
   any(grepl("bcc72", had(swap("bcc72", "shipped", 90L)))) &&
     any(grepl("bcc72", had(swap("bcc72", "one_decisive_leg", NA, leg(270L))))) &&
     any(grepl("bcc72", had(good[good$film_roll != "bcc72", ]))))
ok("  ... unless its roll is now held", length(had(swap("bcc72", "shipped", 90L), "bcc72")) == 0L)
lists <- with(ovl, c(SERIES_ROLLS, CHECK_ROLLS, ASSUMED_ROLLS, CONTROLS))
ok("no roll is on two of the script's lists, and the 17 of #81 are there",
   !anyDuplicated(lists) && length(ovl$ASSUMED_ROLLS) == 17L)
ok("a held roll is one the script measures for a row, with a reason",
   all(names(ovl$HELD_BY_PICTURE) %in% with(ovl, c(SERIES_ROLLS, CHECK_ROLLS, ASSUMED_ROLLS))) &&
     all(nzchar(ovl$HELD_BY_PICTURE)))

# NULL is a THIRD state: the column is absent. Without the guard every frame
# would be classified digital and every film frame sent to fly's refusal.
for (args in list(list(NULL, "dem_agl", "bc5282", 1968),
                  list("Film - BW", "dem_agl", NULL, 1968))) {
  msg <- refusal(do.call(aoi_rotation_for, c(args, list(table = tab))))
  ok("refuses an absent media or film_roll column", !is.na(msg))
  ok("  ... names the caches to delete, not FORCE_REFRESH (#62)",
     !is.na(msg) && grepl("data/centroids/<id>.parquet", msg, fixed = TRUE) &&
       grepl("data/neighbours/<id>.parquet", msg, fixed = TRUE) &&
       !grepl("FORCE_REFRESH", msg, fixed = TRUE))
}

# An unrecognised terrain route must abort, not be classified.
msg <- refusal(aoi_rotation_for("Film - BW", "gsd_scaled_v2", "bc5282", 1968, table = tab))
ok("refuses an unrecognised footprint_terrain", !is.na(msg))
ok("  ... names the offending value",
   !is.na(msg) && grepl("gsd_scaled_v2", msg, fixed = TRUE))
# Re-typed so a widening or narrowing of aoi_terrain_values() goes red. A
# change-detector, not a validation: the fly-side pin above is what validates it.
expected_terrain <- c("nominal_scale", "gsd_scaled", "dem_agl", "no_dem_coverage")
ok("terrain vocabulary matches the declared contract",
   setequal(aoi_terrain_values(), expected_terrain))
ok("every known value is accepted",
   is.na(refusal(aoi_rotation_for(rep("Digital - Colour", 4), expected_terrain,
                                  rep("bcd12008", 4), rep(2012, 4), table = tab))))
ok("NA terrain is not unrecognised",
   is.na(refusal(aoi_rotation_for("Film - BW", NA_character_, "bc5282", 1968, table = tab))))

# Film by the catalogue, digital route by fly: one of the two is wrong.
msg <- refusal(aoi_rotation_for(c("Film - BW", "Digital - Colour"),
                                c("gsd_scaled", "gsd_scaled"),
                                c("bc5282", "bcd12008"), c(1968, 2012), table = tab))
ok("refuses film sized by fly's digital route", !is.na(msg))
ok("  ... counts only the clashing frame",
   !is.na(msg) && grepl("^1 frame", msg))

# --- aoi_match_types() ---------------------------------------------------
# A WFS batch typed on its own contents (an all-null column arrives character)
# must be cast to the cache's types, and a cast that drops a value must abort.

message("\n# aoi_match_types()\n")

ref <- data.frame(g = 2L, d = as.Date("2000-01-01"), s = "x", n = 1.5)
got <- aoi_match_types(data.frame(g = NA_character_, d = "2001-02-03", s = 7L, n = "2.25"), ref)
ok("an all-null character column becomes the reference integer",
   is.integer(got$g) && is.na(got$g))
ok("dates, characters and doubles follow the reference",
   inherits(got$d, "Date") && is.character(got$s) && identical(got$n, 2.25))
msg <- refusal(aoi_match_types(data.frame(g = c("3", "three")), ref))
ok("a cast that would drop a value aborts", !is.na(msg))
ok("  ... naming the column and the value",
   !is.na(msg) && grepl("`g`", msg, fixed = TRUE) && grepl("three", msg, fixed = TRUE))

# --- aoi_catalogue_ref_types() (#62) ----------------------------------------
# 06_catalogue_fetch.R has no cache to take types from, so the batches that hold
# a value set each column's type. The first case is the shape that stopped 06 over
# v1.2.0's 20,999 ids: batch 5's ground_sample_distance all null, so character.

message("\n# aoi_catalogue_ref_types()\n")

# 06 binds through aoi_catalogue_bind(), so these drive 06's own code.
bind_like_06 <- aoi_catalogue_bind
ok("06 binds its batches through aoi_catalogue_bind()",
   any(grepl("aoi_catalogue_bind(rows)", readLines("scripts/06_catalogue_fetch.R"), fixed = TRUE)) &&
     !any(grepl("bind_rows(rows)", readLines("scripts/06_catalogue_fetch.R"), fixed = TRUE)))
b_int  <- data.frame(airp_id = 1:2, ground_sample_distance = c(12L, NA), d = as.Date(c("2000-01-01", NA)))
b_null <- data.frame(airp_id = 3:4, ground_sample_distance = c(NA_character_, NA), d = c(NA_character_, NA))
got <- tryCatch(bind_like_06(list(b_int, b_null)), error = function(e) NULL)
ok("an all-null character batch binds beside an integer one",
   !is.null(got) && is.integer(got$ground_sample_distance) && inherits(got$d, "Date"))
ok("  ... in either order, keeping every value",
   identical(bind_like_06(list(b_null, b_int))$ground_sample_distance, c(NA, NA, 12L, NA)))
got <- bind_like_06(list(data.frame(g = 12L), data.frame(g = NA_character_), data.frame(g = 12.5)))
ok("integer beside double is double, so 12.5 is not cast to 12",
   is.double(got$g) && identical(got$g, c(12, NA, 12.5)))
got <- bind_like_06(list(data.frame(s = NA_character_), data.frame(s = NA_character_)))
ok("a column null in every batch keeps its class", is.character(got$s) && nrow(got) == 2L)
msg <- refusal(aoi_catalogue_ref_types(list(data.frame(g = 1L), data.frame(g = as.Date("2000-01-01")))))
ok("batches whose values disagree on a type abort", !is.na(msg))
ok("  ... naming the column", !is.na(msg) && grepl("`g`", msg, fixed = TRUE))
ok("no batches give no reference", is.null(aoi_catalogue_ref_types(list())))

snap_old <- data.frame(airp_id = 1L, ground_sample_distance = 12L, photo_date = as.Date("2000-01-01"))
ok("a snapshot with the old classes passes",
   is.na(refusal(aoi_catalogue_check_types(snap_old, snap_old))) &&
     is.na(refusal(aoi_catalogue_check_types(snap_old, NULL))))
msg <- refusal(aoi_catalogue_check_types(transform(snap_old, ground_sample_distance = 12.5), snap_old))
ok("a column whose class moved is refused before the write (review 6)",
   !is.na(msg) && grepl("`ground_sample_distance` integer -> numeric", msg, fixed = TRUE))
msg <- refusal(aoi_catalogue_check_types(snap_old[, 1:2], snap_old))
ok("  ... as is a column gone", !is.na(msg) && grepl("gone: photo_date", msg, fixed = TRUE))

# --- Georeferencing in parallel (#55) ---------------------------------------
# The jobs here stand in for fly_georef() with functions that return its result
# shape, so what is tested is the run around fly: order, condition relay, and that
# every failure aborts by name. Each run-level case is driven both serially
# and on a real two-worker PSOCK cluster.

message("\n# aoi_workers_arg()\n")

wa <- aoi_workers_arg(c("se_a", "--workers=3", "se_b"))
ok("--workers=N is parsed and stripped from the AOI ids",
   identical(wa$workers, 3L) && identical(wa$args, c("se_a", "se_b")))
ok("no flag gives the default", identical(aoi_workers_arg("se_a")$workers, aoi_georef_workers()))
for (bad in list("--workers=0", "--workers=x", "--workers=", c("--workers=2", "--workers=3"))) {
  ok(paste0("refuses ", paste(bad, collapse = " ")),
     grepl("--workers takes", refusal(aoi_workers_arg(bad)), fixed = TRUE))
}

message("\n# aoi_georef_run()\n")

job_of <- function(year, ids) {
  list(year = year, fr = tibble::tibble(airp_id = ids, dest = paste0(ids, ".jpg"), success = TRUE),
       ph = NULL, dest_dir = tempdir(), dem_path = NULL)
}
# Two jobs in one year stand in for the per-year warnings a year's footprint and
# warp both raise: a warning is relayed once per year.
jobs <- list(job_of(1970, c("a", "b")), job_of(1970, c("c")), job_of(1971, c("d", "e")))
# fly_georef()'s result shape, one row per frame it was given.
fake_ok <- function(job) {
  tibble::tibble(airp_id = job$fr$airp_id, source = job$fr$dest,
                 dest = paste0(job$fr$airp_id, ".tif"), success = TRUE)
}
fake_stop <- function(job) {
  if ("d" %in% job$fr$airp_id) stop("GDAL said no")
  tibble::tibble(airp_id = job$fr$airp_id, source = job$fr$dest,
                 dest = paste0(job$fr$airp_id, ".tif"), success = TRUE)
}
fake_short <- function(job) {
  ids <- setdiff(job$fr$airp_id, "c")
  tibble::tibble(airp_id = ids, source = NA_character_, dest = NA_character_,
                 success = rep(TRUE, length(ids)))
}
fake_talk <- function(job) {
  message("Georeferenced ", nrow(job$fr), " of ", nrow(job$fr), " images")
  warning("frames have a footprint but no flight bearing")
  tibble::tibble(airp_id = job$fr$airp_id, source = job$fr$dest,
                 dest = paste0(job$fr$airp_id, ".tif"), success = TRUE)
}

cl <- aoi_georef_cluster(2)
tryCatch({
  ok("workers run in this working directory",
     all(unlist(parallel::clusterCall(cl, getwd)) == getwd()))
  for (mode in c("serial", "cluster")) {
    use <- if (mode == "serial") NULL else cl
    res <- aoi_georef_run(jobs, cl = use, fun = fake_ok)
    ok(paste0(mode, ": every frame, in job order"),
       identical(res$airp_id, c("a", "b", "c", "d", "e")))
    each <- aoi_georef_run(jobs, cl = use, fun = fake_ok, combine = FALSE)
    ok(paste0(mode, ": combine = FALSE gives one result per job, in order"),
       is.list(each) && length(each) == 3L && identical(each[[3]]$airp_id, c("d", "e")))

    msg <- refusal(aoi_georef_run(jobs, cl = use, fun = fake_stop))
    ok(paste0(mode, ": a job that errors aborts the run"), !is.na(msg))
    ok(paste0(mode, ":   ... naming its frames and the error"),
       !is.na(msg) && grepl("d, e", msg, fixed = TRUE) && grepl("GDAL said no", msg, fixed = TRUE))

    msg <- refusal(aoi_georef_run(jobs, cl = use, fun = fake_short))
    ok(paste0(mode, ": a frame missing from a result aborts, naming it"),
       !is.na(msg) && grepl("no result for 1 frame(s): c", msg, fixed = TRUE))

    msgs <- character()
    warns <- character()
    withCallingHandlers(
      aoi_georef_run(jobs, cl = use, fun = fake_talk),
      message = function(m) { msgs <<- c(msgs, conditionMessage(m)); invokeRestart("muffleMessage") },
      warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") })
    ok(paste0(mode, ": each job's messages reach this process"),
       sum(grepl("^Georeferenced", msgs)) == 3L)
    ok(paste0(mode, ": a warning reaches it once per year, not once per job"),
       sum(grepl("no flight bearing", warns)) == 2L)
  }
}, finally = aoi_georef_cluster_stop(cl))

# A worker that dies outright, as a segfault or an OOM kill leaves it. Its own
# cluster: this one is broken afterwards.
cl2 <- aoi_georef_cluster(2)
pids2 <- attr(cl2, "pids")
msg <- tryCatch(
  refusal(aoi_georef_run(jobs, cl = cl2, fun = function(job) {
    if ("d" %in% job$fr$airp_id) quit(save = "no", status = 70)
    Sys.sleep(2)  # the other worker, still busy when its sibling dies
    tibble::tibble(airp_id = job$fr$airp_id, success = TRUE)
  })),
  finally = aoi_georef_cluster_stop(cl2))
still <- vapply(pids2, function(p) {
  length(suppressWarnings(system2("ps", c("-p", p, "-o", "pid="), stdout = TRUE))) > 0
}, logical(1))
ok("cluster: when a worker dies, every worker is gone", !any(still))
ok("cluster: a worker that dies aborts the run", !is.na(msg))
ok("  ... saying so and naming frames that cannot be trusted",
   !is.na(msg) && grepl("failed outside any job", msg, fixed = TRUE) && grepl("d", msg, fixed = TRUE))


message("\n# aoi_georef_cluster() and aoi_georef_manifest_merge()\n")

cl3 <- aoi_georef_cluster(2)
pids <- attr(cl3, "pids")
ok("the worker PIDs are recorded", length(pids) == 2L && all(pids != Sys.getpid()))
aoi_georef_cluster_stop(cl3)
Sys.sleep(1)
alive <- vapply(pids, function(p) {
  length(suppressWarnings(system2("ps", c("-p", p, "-o", "pid="), stdout = TRUE))) > 0
}, logical(1))
ok("stopping the cluster leaves no worker running", !any(alive))
pf <- file.path(tempdir(), "workers.pid")
cl4 <- aoi_georef_cluster(1, pidfile = pf)
ok("a cluster given a PID file records its workers there",
   identical(as.integer(readLines(pf)), as.integer(attr(cl4, "pids"))))
msg <- refusal(aoi_georef_orphans_refuse(pf))
ok("02 refuses to start while a recorded worker is running, naming it",
   !is.na(msg) && grepl(as.character(attr(cl4, "pids")), msg, fixed = TRUE))
aoi_georef_cluster_stop(cl4)
ok("stopping the cluster removes its PID file", !file.exists(pf))
writeLines(c(as.character(Sys.getpid()), "999999"), pf)
ok("a PID that is not a running worker does not refuse, and the file goes",
   is.na(refusal(aoi_georef_orphans_refuse(pf))) && !file.exists(pf))
msg <- refusal(aoi_georef_cluster(1, expect_fly = "0.0.0+bogus"))
ok("workers that load another fly are refused, naming both",
   !is.na(msg) && grepl("0.0.0+bogus", msg, fixed = TRUE) && grepl(aoi_fly_id(), msg, fixed = TRUE))
bogus_tc <- aoi_georef_toolchain(); bogus_tc$sf_gdal <- "0.0.0"
msg <- refusal(aoi_georef_cluster(1, expect_toolchain = bogus_tc))
ok("workers that run another R toolchain are refused, naming both (#52)",
   !is.na(msg) && grepl("sf_gdal=0.0.0", msg, fixed = TRUE) &&
     grepl(aoi_georef_toolchain_id(), msg, fixed = TRUE))

message("\n# aoi_georef_writer() and aoi_fly_commit_resolve() (#52)\n")

w <- aoi_georef_writer()
ok("the writer is fly's full commit and the R toolchain, in the manifest's column order",
   identical(names(w), AOI_GEOREF_WRITER_COLS) && grepl("^[0-9a-f]{40}$", w$fly_commit) &&
     startsWith(w$fly_commit, aoi_provenance()$fly_sha) &&
     all(vapply(w, function(v) is.character(v) && length(v) == 1L && nzchar(v), logical(1))))
ok("  ... sf's GDAL is the one sf links", identical(w$sf_gdal, unname(sf::sf_extSoftVersion()[["GDAL"]])))
inst <- strrep("b", 40); other <- paste0("c0ffee1", strrep("1", 33))
asked <- character()
look <- function(s) { asked <<- c(asked, s); other }
r <- aoi_fly_commit_resolve(c("bbbbbbb", "c0ffee1", "bbbbbbb"), lookup = look, installed = inst)
ok("the installed fly answers for its own commit, GitHub for any other, once each",
   identical(r, c(bbbbbbb = inst, c0ffee1 = other)) && identical(asked, "c0ffee1"))
ok("an answer that does not start with the short sha is refused",
   grepl("not a 40-character commit that starts with it",
         refusal(aoi_fly_commit_resolve("deadbee", lookup = function(s) inst, installed = inst)),
         fixed = TRUE))
ok("an answer that is not 40 hex characters is refused",
   !is.na(refusal(aoi_fly_commit_resolve("c0ffee1", lookup = function(s) "c0ffee1", installed = inst))))
ok("a blank or non-hex fly_sha is refused before anything is asked",
   !is.na(refusal(aoi_fly_commit_resolve(c("c0ffee1", NA), lookup = look, installed = inst))) &&
     !is.na(refusal(aoi_fly_commit_resolve("zz-top", lookup = look, installed = inst))))

old_m <- tibble::tibble(dest = c("t/1970/a.tif", "t/1970/z.tif"), airp_id = c("a", "z"),
                        rotation = c(0L, 0L), footprint_bearing = c(1, 1),
                        footprint_digest = "old", fly_version = "0.1", fly_sha = "f",
                        pipeline_sha = "p", source = "s", source_md5 = "m",
                        source_sha256 = "h")
want_m <- tibble::tibble(dest = c("t/1970/a.tif", "t/1970/b.tif"), airp_id = c("a", "b"),
                         rotation = c(90L, 90L), footprint_bearing = c(2, 2),
                         footprint_digest = "new", fly_version = "0.1", fly_sha = "f",
                         pipeline_sha = "p", source = "s", source_md5 = "m",
                        source_sha256 = "h")
# Who wrote the frame, beyond fly and pipeline (#52): fly's full commit and the R toolchain.
with_writer <- function(x, v) {
  for (k in AOI_GEOREF_WRITER_COLS) x[[k]] <- v
  x
}
old_m <- with_writer(old_m, "w")
want_m <- with_writer(want_m, "w")
res_m <- tibble::tibble(airp_id = c("a", "b"), dest = c("t/1970/a.tif", "t/1970/b.tif"),
                        success = c(TRUE, FALSE))
mm <- aoi_georef_manifest_merge(old_m, want_m, res_m)
ok("a written frame's row replaces its old one",
   identical(mm$footprint_digest[mm$dest == "t/1970/a.tif"], "new"))
ok("a frame that failed gets no row", !"t/1970/b.tif" %in% mm$dest)
ok("other frames' rows are kept", "t/1970/z.tif" %in% mm$dest && nrow(mm) == 2L)
ok("a repeated GeoTIFF path is refused",
   grepl("repeat a GeoTIFF path",
         refusal(aoi_georef_manifest_merge(old_m, rbind(want_m, want_m[1, ]), res_m)), fixed = TRUE))

# A reused GeoTIFF (#53): fly reports success for a file it did not write, so the
# merge must keep the row recording who did write it, not relabel it with this run.
old_r <- old_m
old_r$fly_version <- "0.19.0"; old_r$fly_sha <- "oldfly"; old_r$pipeline_sha <- "oldpipe"
old_r$footprint_digest <- "new"
want_r <- want_m
want_r$fly_version <- "0.24.2"; want_r$fly_sha <- "newfly"; want_r$pipeline_sha <- "newpipe"
res_r <- tibble::tibble(airp_id = c("a", "b"), dest = c("t/1970/a.tif", "t/1970/b.tif"),
                        success = c(TRUE, TRUE))
mr <- aoi_georef_manifest_merge(old_r, want_r, res_r, reused = "t/1970/a.tif")
ra <- mr[mr$dest == "t/1970/a.tif", ]
ok("a reused frame keeps the fly and pipeline that wrote it",
   nrow(ra) == 1L && identical(ra$fly_sha, "oldfly") && identical(ra$fly_version, "0.19.0") &&
     identical(ra$pipeline_sha, "oldpipe"))
rb <- mr[mr$dest == "t/1970/b.tif", ]
ok("a frame written this run gets this run's row",
   nrow(rb) == 1L && identical(rb$fly_sha, "newfly") && identical(rb$fly_version, "0.24.2") &&
     identical(rb$pipeline_sha, "newpipe"))
want_r2 <- want_r
want_r2$source <- c("moved/a.jpg", "s")
mr2 <- aoi_georef_manifest_merge(old_r, want_r2, res_r, reused = "t/1970/a.tif")
ra2 <- mr2[mr2$dest == "t/1970/a.tif", ]
ok("a reused frame's source path is refreshed, its provenance kept",
   identical(ra2$source, "moved/a.jpg") && identical(ra2$fly_sha, "oldfly") &&
     identical(ra2$pipeline_sha, "oldpipe"))
old_r3 <- old_r; old_r3$source_sha256 <- NA_character_
want_r3 <- want_r; want_r3$source_sha256 <- c("fresh", "fresh_b")
ra3 <- aoi_georef_manifest_merge(old_r3, want_r3, res_r, reused = "t/1970/a.tif")
ra3 <- ra3[ra3$dest == "t/1970/a.tif", ]
ok("  ... and its source_sha256 is this run's hash, not the old row's (#62)",
   identical(ra3$source_sha256, "fresh") && identical(ra3$fly_sha, "oldfly"))
old_rb <- old_r; old_rb$footprint_bearing <- 141.29505710937119
want_rb <- want_r; want_rb$footprint_bearing <- 141.29505710937119 + 1e-9
rab <- aoi_georef_manifest_merge(old_rb, want_rb, res_r, reused = "t/1970/a.tif")
ok("  ... and it keeps the bearing its row records, which the key holds to 6 places (#70)",
   identical(rab$footprint_bearing[rab$dest == "t/1970/a.tif"], old_rb$footprint_bearing[old_rb$dest == "t/1970/a.tif"]) &&
     identical(rab$footprint_bearing[rab$dest == "t/1970/b.tif"], want_rb$footprint_bearing[want_rb$dest == "t/1970/b.tif"]))
old_r4 <- with_writer(old_r, NA_character_); old_r4$fly_commit <- strrep("a", 40)
want_r4 <- with_writer(want_r, "new")
mr4 <- aoi_georef_manifest_merge(old_r4, want_r4, res_r, reused = "t/1970/a.tif")
ra4 <- mr4[mr4$dest == "t/1970/a.tif", ]; rb4 <- mr4[mr4$dest == "t/1970/b.tif", ]
ok("a reused frame keeps the fly commit and R toolchain that wrote it, blank ones blank (#52)",
   identical(ra4$fly_commit, strrep("a", 40)) && is.na(ra4$sf_gdal) && is.na(ra4$terra_gdal) &&
     is.na(ra4$r_version))
ok("  ... and a frame written this run gets this run's",
   all(unlist(rb4[AOI_GEOREF_WRITER_COLS]) == "new"))
ok("a reused frame with no row to keep is refused, naming it",
   grepl("t/1970/b.tif", refusal(aoi_georef_manifest_merge(old_r, want_r, res_r,
                                                           reused = "t/1970/b.tif")), fixed = TRUE))


message("\n# aoi_georef_manifest_unvouch()\n")

uv <- file.path(tempdir(), "unvouch"); dir.create(uv, showWarnings = FALSE)
row_of <- function(dest, digest, fly_sha = "f", pipeline_sha = "p", rotation = 0L,
                   footprint_bearing = 1, source_md5 = "m") {
  tibble::tibble(dest = dest, airp_id = basename(dest), rotation = rotation,
                 footprint_bearing = footprint_bearing, footprint_digest = digest,
                 fly_version = "0.1", fly_sha = fly_sha, pipeline_sha = pipeline_sha,
                 source = "s", source_md5 = source_md5, source_sha256 = "h") |>
    with_writer("w")
}
same_p <- file.path(uv, "same.tif"); stale_p <- file.path(uv, "stale.tif")
gone_p <- file.path(uv, "gone.tif"); other_p <- file.path(uv, "other.tif")
file.create(c(same_p, stale_p, other_p)); unlink(gone_p)
man0 <- dplyr::bind_rows(row_of(same_p, "d"), row_of(stale_p, "old"), row_of(gone_p, "d"),
                         row_of(other_p, "d"))
want0 <- dplyr::bind_rows(row_of(same_p, "d"), row_of(stale_p, "new"), row_of(gone_p, "d"))
none_checked <- aoi_georef_reuse_checked(file.path(uv, "absent.csv"))
uv1 <- suppressMessages(aoi_georef_manifest_unvouch(man0, want0, checked = none_checked))
man1 <- uv1$manifest
ok("a GeoTIFF whose inputs match keeps its file and its row",
   file.exists(same_p) && same_p %in% man1$dest)
ok("a stale GeoTIFF is deleted and loses its row",
   !file.exists(stale_p) && !stale_p %in% man1$dest)
ok("an absent GeoTIFF loses its row even when the row matches its inputs",
   !gone_p %in% man1$dest)
ok("a row this run does not touch is kept", other_p %in% man1$dest)
ok("the reused paths are the GeoTIFFs kept on disk",
   identical(sort(uv1$reused), sort(same_p)))

# #53: what makes a GeoTIFF stale is what shapes its raster. The fly or pipeline
# commit that wrote it is provenance, not an input: a bump alone reuses it, once
# georef_reuse-check.R has passed for that pair of flies.
f_checked <- tibble::tibble(from_fly_sha = "f", to_fly_sha = "newfly")
reuse_of <- function(had, want, checked) {
  file.create(stale_p)
  suppressMessages(aoi_georef_manifest_unvouch(had, want, checked = checked))
}
u <- reuse_of(row_of(stale_p, "d"), row_of(stale_p, "d", fly_sha = "newfly"), f_checked)
ok("a GeoTIFF from a checked older fly is reused, row kept",
   file.exists(stale_p) && stale_p %in% u$manifest$dest && identical(u$reused, stale_p))
u <- reuse_of(row_of(stale_p, "d"), row_of(stale_p, "d", fly_sha = "newfly"), none_checked)
ok("a GeoTIFF from an older fly with no reuse check recorded is regenerated",
   !file.exists(stale_p) && !length(u$reused))
u <- reuse_of(row_of(stale_p, "d"), row_of(stale_p, "d", fly_sha = "newfly"),
              tibble::tibble(from_fly_sha = "newfly", to_fly_sha = "f"))
ok("a reuse check for the reverse pair does not count", !file.exists(stale_p))
u <- reuse_of(row_of(stale_p, "d"), row_of(stale_p, "d", pipeline_sha = "newpipe"), none_checked)
ok("a GeoTIFF differing only in pipeline_sha is reused, row kept",
   file.exists(stale_p) && stale_p %in% u$manifest$dest && identical(u$reused, stale_p))
u <- reuse_of(row_of(stale_p, "d", pipeline_sha = "abc-dirty-123"),
              row_of(stale_p, "d", pipeline_sha = "newpipe"), none_checked)
ok("a GeoTIFF written from a dirty tree is regenerated by any other run",
   !file.exists(stale_p) && !length(u$reused))
u <- reuse_of(row_of(stale_p, "d", pipeline_sha = "abc-dirty-123"),
              row_of(stale_p, "d", pipeline_sha = "abc-dirty-123"), none_checked)
ok("a GeoTIFF written from a dirty tree is reused by the same tree",
   file.exists(stale_p) && identical(u$reused, stale_p))
moves <- list(
  rotation = row_of(stale_p, "d", rotation = 90L),
  footprint_bearing = row_of(stale_p, "d", footprint_bearing = 2),
  footprint_digest = row_of(stale_p, "d2"),
  source_md5 = row_of(stale_p, "d", source_md5 = "m2"))
for (k in names(moves)) {
  file.create(stale_p)
  u <- suppressMessages(aoi_georef_manifest_unvouch(row_of(stale_p, "d"), moves[[k]],
                                                    checked = f_checked))
  ok(paste0("a GeoTIFF whose ", k, " changed is regenerated"),
     !file.exists(stale_p) && !stale_p %in% u$manifest$dest && !length(u$reused))
}
file.create(stale_p)
u <- suppressMessages(aoi_georef_manifest_unvouch(row_of(stale_p, "d")[0, ], row_of(stale_p, "d"),
                                                  checked = none_checked))
ok("a GeoTIFF with no manifest row is regenerated", !file.exists(stale_p) && !length(u$reused))
unlink(stale_p)
# A stale path unlink() cannot remove (a directory stands in for a read-only file).
dir.create(stale_p)
msg <- refusal(suppressMessages(aoi_georef_manifest_unvouch(man0, want0, checked = none_checked)))
ok("a stale GeoTIFF that survives its delete is refused, naming it",
   !is.na(msg) && grepl("Could not delete 1 stale", msg, fixed = TRUE) &&
     grepl("stale.tif", msg, fixed = TRUE))
unlink(uv, recursive = TRUE)

message("\n# aoi_windows_agree(), aoi_roll_neighbours() (#64)\n")

ok("windows that agree let the run go on", is.na(refusal(aoi_windows_agree(function() 0L))))
ok("a check that refuses, or cannot run, stops it",
   all(vapply(c(1L, 2L, 127L), function(st)
     !is.na(refusal(aoi_windows_agree(function() st))), logical(1))))

# The step out of frame 4 is 1.8 times the step into it, so fly asks whether 4 ends its
# line: does 2 -> 3 (north) continue into 3 -> 4 (east)? It does not, so 4 looks
# forward. With frame 2 missing fly cannot ask, and 4 looks back instead.
nb_xy <- cbind(1200000 + c(0, 2000, 2000, 3000, 3000, 2000),
               1000000 + c(0, -1000, 0, 0, 1800, 1800))
nb_roll <- function(xy) {
  sf::st_sf(airp_id = seq_len(nrow(xy)), film_roll = "bc1", frame_number = seq_len(nrow(xy)),
            geometry = sf::st_sfc(lapply(seq_len(nrow(xy)), function(i) sf::st_point(xy[i, ])),
                                  crs = 3005))
}
nb_bearing <- function(roll, in_window, reach) {
  w <- roll[roll$airp_id %in% in_window, ]
  got <- rbind(w, aoi_roll_neighbours(w, roll, reach = reach))
  b <- fly::fly_bearing(got)
  b$bearing[match(in_window, b$airp_id)]
}
nb <- nb_roll(nb_xy)
nb_whole <- fly::fly_bearing(nb)$bearing
ok("a frame at a window's edge is turned as in its whole roll",
   isTRUE(all.equal(nb_bearing(nb, 4L, 2L), nb_whole[4])) &&
     isTRUE(all.equal(nb_bearing(nb, 4:6, 2L), nb_whole[4:6])))
ok("  ... which one neighbour either side does not give",
   !isTRUE(all.equal(nb_bearing(nb, 4L, 1L), nb_whole[4])))
ok("  ... and the padding is 2 by default, never a frame already in the window or on another roll",
   {
     other <- nb; other$film_roll <- "bc2"; other$airp_id <- other$airp_id + 100L
     got <- aoi_roll_neighbours(nb[3:4, ], rbind(nb, other))
     setequal(got$airp_id, c(1L, 2L, 5L, 6L))
   })
ok("01_fetch.R pads through it",
   "aoi_roll_neighbours" %in% unlist(lapply(parse("scripts/01_fetch.R"), all.names)))

message("\n# aoi_georef_write() (#57), aoi_georef_partials_sweep() (#68)\n")

gw <- file.path(tempdir(), "georef_write"); dir.create(gw)
in_gw <- function(expr) {
  old_wd <- setwd(gw)
  on.exit(setwd(old_wd))
  force(expr)
}
gw_tif <- function(n) file.path("data", "raw", "georef", "thumbs", "1970", n)
in_gw({
  dir.create(dirname(gw_tif("x")), recursive = TRUE)
  file.create(gw_tif(c("keep.tif", "stale.tif")))
  aoi_georef_manifest_write(dplyr::bind_rows(
    row_of(gw_tif("keep.tif"), "d", pipeline_sha = "oldpipe"), row_of(gw_tif("stale.tif"), "old"),
    row_of(gw_tif("gone.tif"), "d", pipeline_sha = "oldpipe")))
})
gw_want <- dplyr::bind_rows(lapply(c("keep.tif", "stale.tif", "gone.tif"), function(n)
  row_of(gw_tif(n), "d", pipeline_sha = "newpipe")))
gw_built <- list(want = gw_want, jobs = list(list(
  year = 1970, fr = data.frame(airp_id = gw_want$airp_id, dest = gw_want$dest))))
# Writes one file whole, then dies: what a killed run leaves since fly 0.24.3.
gw_dies <- function(job) { file.create(job$fr$dest[3]); stop("killed") }
msg <- in_gw(refusal(suppressMessages(aoi_georef_write(gw_built, fun = gw_dies))))
gw_left <- in_gw(aoi_georef_manifest_read())
ok("a run cut short leaves a whole GeoTIFF it wrote with no row, not its old one",
   grepl("killed", msg) && file.exists(file.path(gw, gw_tif("gone.tif"))) &&
     identical(gw_left$dest, gw_tif("keep.tif")))
gw_fun <- function(job) {
  fresh <- !file.exists(job$fr$dest)
  file.create(job$fr$dest[fresh])
  tibble::tibble(airp_id = job$fr$airp_id, dest = job$fr$dest, success = TRUE)
}
gw_res <- in_gw(suppressMessages(aoi_georef_write(gw_built, fun = gw_fun)))
gw_m <- in_gw(aoi_georef_manifest_read())
ok("  ... the next run writes both, and each row names the run that wrote its file",
   nrow(gw_res) == 3L && identical(gw_m$pipeline_sha[match(gw_want$dest, gw_m$dest)],
                                   c("oldpipe", "newpipe", "newpipe")))
gw_was <- in_gw(readBin(aoi_georef_manifest_path(), "raw", 1e6))
invisible(in_gw(suppressMessages(aoi_georef_write(gw_built, fun = gw_fun))))
ok("  ... and a run that writes nothing leaves the manifest's bytes as they were (#70)",
   identical(in_gw(readBin(aoi_georef_manifest_path(), "raw", 1e6)), gw_was))

# aoi_georef_jobs() on fly's bundled centroids, sized without a DEM.
rj <- sf::st_read(system.file("testdata/photo_centroids.gpkg", package = "fly"), quiet = TRUE)
rj <- rj[rj$film_roll == rj$film_roll[1], ]
rj_run <- function(turn_ledger = integer(), turn_window = integer()) {
  rj$rotation <- rep(0L, nrow(rj))
  fp <- suppressWarnings(suppressMessages(fly::fly_footprint(rj)))
  rj$footprint_digest <- aoi_footprint_digest(fp)
  led <- data.frame(airp_id = rj$airp_id, footprint_bearing = fp$footprint_bearing, rotation = 0)
  led$rotation[turn_ledger] <- 90
  rj$rotation[turn_window] <- NA
  jpg <- file.path(gw, "one.jpg"); writeBin(as.raw(c(0xff, 0xd8, 0xff, 0xe0, 0xff, 0xd9)), jpg)
  sel <- data.frame(airp_id = rj$airp_id, year = 1968, film_roll = rj$film_roll)
  suppressWarnings(suppressMessages(aoi_georef_jobs(
    "se_a", sel, rj, tibble::tibble(airp_id = rj$airp_id[1], dest = jpg, success = TRUE), led,
    dem_path = NULL, prov = list(fly_version = "0", fly_sha = "f", pipeline_sha = "p"))))
}
ok("a frame with one rotation in the ledger and the window is built (#59)",
   tryCatch(nrow(rj_run()$want) == 1L, error = function(e) stop(e)))
msg <- c(refusal(rj_run(turn_ledger = 1)), refusal(rj_run(turn_window = 1)))
ok("  ... one the two disagree on is refused, naming it, a missing one included",
   all(!is.na(msg)) && all(grepl("one rotation in the ledger", msg)) &&
     all(grepl(as.character(rj$airp_id[1]), msg, fixed = TRUE)))
ok("  ... and a frame this run does not write is not judged",
   is.na(refusal(rj_run(turn_ledger = 2))))

gw_part <- file.path(gw, gw_tif(c(".a_thumb.partial.1f2e.tif", ".a_thumb.partial.1f2e.tif.aux.xml")))
gw_not <- file.path(gw, gw_tif(c("a.partial.1f2e.tif", ".hidden.tif")))
file.create(c(gw_part, gw_not))
gw_root <- file.path(gw, "data", "raw", "georef", "thumbs")
gw_swept <- refusal(suppressMessages(aoi_georef_partials_sweep(gw_root)))
ok("unfinished warps are deleted, and nothing else is",
   is.na(gw_swept) && !any(file.exists(gw_part)) && all(file.exists(gw_not)) &&
     all(file.exists(file.path(gw, gw_want$dest))))
ok("a tree with none, or no tree, is left alone",
   length(suppressMessages(aoi_georef_partials_sweep(gw_root))) == 0L &&
     length(aoi_georef_partials_sweep(file.path(gw, "absent"))) == 0L)
unlink(gw, recursive = TRUE)

rc <- file.path(tempdir(), "reuse_checked.csv")
unlink(rc)
aoi_georef_reuse_checked_add("old", "new", 500, "data/logs/reuse/x", path = rc)
aoi_georef_reuse_checked_add("old", "new", 600, "data/logs/reuse/y", path = rc)
aoi_georef_reuse_checked_add("older", "new", 7, "data/logs/reuse/z", path = rc)
r <- aoi_georef_reuse_checked(rc)
ok("a passing reuse check is recorded once per fly pair, the latest kept",
   nrow(r) == 2L && identical(r$frames[r$from_fly_sha == "old"], "600"))
aoi_georef_reuse_checked_add("old", "other", 3, "data/logs/reuse/w", path = rc)
aoi_georef_reuse_checked_withdraw("new", path = rc)
r <- aoi_georef_reuse_checked(rc)
ok("starting a check withdraws every pair into its fly, and no other",
   nrow(r) == 1L && identical(r$to_fly_sha, "other"))
unlink(rc)

message("\n# aoi_georef_manifest_read(): fly_version (#53), source_sha256 (#62)\n")

mr_dir <- file.path(tempdir(), "manifest_read")
dir.create(file.path(mr_dir, "data", "raw", "georef"), recursive = TRUE, showWarnings = FALSE)
read_in <- function(csv) {
  writeLines(csv, file.path(mr_dir, "data", "raw", "georef", "manifest.csv"))
  old_wd <- setwd(mr_dir)
  on.exit(setwd(old_wd))
  aoi_georef_manifest_read()
}
hdr62 <- "dest,airp_id,rotation,footprint_bearing,footprint_digest,fly_version,fly_sha,pipeline_sha,source,source_md5,source_sha256"
hdr <- paste0(hdr62, ",", paste(AOI_GEOREF_WRITER_COLS, collapse = ","))
wr_blank <- ",0eeb977c3893aaaaaaaaaaaaaaaaaaaaaaaaaaaa,,,,,"
m <- read_in(c(hdr, paste0("t/a.tif,1,90,12.5,d,0.19.0,0eeb977c3893,e16dd5307f57,s.jpg,m,h", wr_blank)))
ok("the manifest reads fly_version as text beside fly_sha",
   identical(m$fly_version, "0.19.0") && identical(m$fly_sha, "0eeb977c3893"))
ok("  ... and source_sha256 beside source_md5", identical(m$source_sha256, "h"))
ok("  ... and fly_commit beside them, a blank toolchain as NA (#52)",
   identical(m$fly_commit, "0eeb977c3893aaaaaaaaaaaaaaaaaaaaaaaaaaaa") && is.na(m$sf_gdal) &&
     is.na(m$terra_version))
m <- read_in(c(hdr, paste0("t/a.tif,1,90,12.5,d,0.19.0,0eeb977c3893,e16dd5307f57,s.jpg,m,", wr_blank)))
ok("  ... a blank source_sha256 (a row the backfill could not vouch for) reads as NA",
   nrow(m) == 1L && is.na(m$source_sha256))
msg <- refusal(read_in(c(hdr62, "t/a.tif,1,90,12.5,d,0.19.0,0eeb977c3893,e16dd5307f57,s.jpg,m,h")))
ok("a manifest from before fly_commit and the R toolchain is refused, naming the migration",
   !is.na(msg) && grepl("fly_commit", msg, fixed = TRUE) &&
     grepl("georef_manifest-migrate.R", msg, fixed = TRUE))
msg <- refusal(read_in(c(sub("fly_version,", "", sub(",source_sha256", "", hdr62, fixed = TRUE), fixed = TRUE),
                         "t/a.tif,1,90,12.5,d,0eeb977c3893,e16dd5307f57,s.jpg,m")))
ok("a manifest from before fly_version is refused, naming the migration",
   !is.na(msg) && grepl("fly_version", msg, fixed = TRUE) &&
     grepl("georef_manifest-migrate.R", msg, fixed = TRUE))
msg <- refusal(read_in(c(sub(",source_sha256", "", hdr62, fixed = TRUE),
                         "t/a.tif,1,90,12.5,d,0.19.0,0eeb977c3893,e16dd5307f57,s.jpg,m")))
ok("a manifest from before source_sha256 is refused, naming the migration",
   !is.na(msg) && grepl("source_sha256", msg, fixed = TRUE) &&
     grepl("georef_manifest-migrate.R", msg, fixed = TRUE))
# The round trip (#70). R's as.numeric() reads some 17-digit decimals as the double
# beside the one that wrote them, so a run that wrote no GeoTIFF moved ~2,000 lines.
lossy <- c("141.29505710937119", "186.47411557318543", "359.2281211004497", "12.5", "0")
rt <- c(hdr, paste0("t/", letters[seq_along(lossy)], ".tif,1,90,", lossy,
                    ",d,0.19.0,0eeb977c3893,e16dd5307f57,s.jpg,m,h", wr_blank),
        paste0("t/z.tif,1,,,d,0.19.0,0eeb977c3893,e16dd5307f57,s.jpg,m,h", wr_blank))
ok("the fixture holds a value as.numeric() does not round-trip",
   any(vapply(lossy, function(v) {
     tf <- tempfile(); on.exit(unlink(tf))
     readr::write_csv(data.frame(x = as.numeric(v)), tf)
     !identical(readLines(tf)[2], v)
   }, logical(1))))
m <- read_in(rt)
ok("the manifest's bearings read as doubles", is.double(m$footprint_bearing) &&
     is.na(m$footprint_bearing[6]) && identical(m$footprint_bearing[4], 12.5))
ok("reading and writing the manifest with no change leaves its bytes as they were (#70)",
   tryCatch({
     old_wd <- setwd(mr_dir)
     p <- aoi_georef_manifest_path()
     was <- readBin(p, "raw", file.size(p))
     aoi_georef_manifest_write(aoi_georef_manifest_read())
     identical(readBin(p, "raw", file.size(p)), was)
   }, finally = setwd(old_wd)))

message("\n# aoi_ledger_read(): the ledger round trip (#64)\n")
led_dir <- file.path(mr_dir, "data", "select"); dir.create(led_dir)
led_csv <- file.path(led_dir, "se_a.csv")
led0 <- as.data.frame(stats::setNames(rep(list(NA), length(aoi_ledger_cols())), aoi_ledger_cols()))
led0 <- led0[rep(1, length(lossy)), ]
led0$aoi_id <- "se_a"; led0$airp_id <- seq_along(lossy); led0$film_roll <- "bc1"
led0$footprint_bearing <- "BEARING"
readr::write_csv(led0, led_csv)
txt <- readLines(led_csv)
for (i in seq_along(lossy)) txt[i + 1] <- sub("BEARING", lossy[i], txt[i + 1], fixed = TRUE)
writeLines(txt, led_csv)
ok("reading and writing a ledger with no change leaves its bytes as they were",
   tryCatch({
     old_wd <- setwd(mr_dir)
     l <- aoi_ledger_read("se_a")
     out <- tempfile()
     readr::write_csv(l, out)
     is.double(l$footprint_bearing) && identical(readLines(out), txt)
   }, error = function(e) stop(e), finally = setwd(old_wd)))
ok("aoi_dbl() keeps NA and gives a double for nothing at all",
   identical(aoi_dbl(c(NA_character_, "1.5")), c(NA, 1.5)) &&
     identical(aoi_dbl(character()), numeric()) && identical(aoi_dbl(NA_character_), NA_real_))
ok("  ... and refuses text that is no number, rather than reading it as NA",
   !is.na(refusal(aoi_dbl("12.5x"))))
unlink(mr_dir, recursive = TRUE)

message("\n# aoi_source_hashes() (#62)\n")

sh_dir <- file.path(tempdir(), "source_hashes"); dir.create(sh_dir, showWarnings = FALSE)
put <- function(name, bytes) {
  p <- file.path(sh_dir, name); writeBin(as.raw(bytes), p); p
}
jpeg_bytes <- c(0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0xff, 0xd9)
good <- put("good.jpg", jpeg_bytes)
h <- aoi_source_hashes(good)
ok("a JPEG's md5 is the one md5sum gives",
   identical(h$source_md5, unname(tools::md5sum(good))))
ok("  ... and its sha256 the one openssl gives, as 64 lower-case hex digits",
   isTRUE(h$source_sha256 == as.character(openssl::sha256(file(good)))) &&
     grepl("^[0-9a-f]{64}$", h$source_sha256))
broken <- c(empty = put("empty.jpg", raw(0)),
            html = put("error.jpg", charToRaw("<html><body>404 Not Found</body></html>")),
            cut = put("cut.jpg", jpeg_bytes[1:8]),
            missing = file.path(sh_dir, "missing.jpg"))
for (k in names(broken)) {
  msg <- refusal(aoi_source_hashes(c(good, broken[[k]])))
  ok(sprintf("a %s source is refused, naming it and the remedy", k),
     !is.na(msg) && grepl(basename(broken[[k]]), msg, fixed = TRUE) &&
       grepl("re-run 01_fetch.R", msg, fixed = TRUE) && !grepl("good.jpg", msg, fixed = TRUE))
}
msg <- refusal(aoi_source_hashes(unname(broken)))
ok("every broken source is named in one refusal",
   !is.na(msg) && grepl("^4 source", msg) &&
     all(vapply(basename(broken), grepl, logical(1), x = msg, fixed = TRUE)))
ok("no sources give no rows", nrow(aoi_source_hashes(character())) == 0L)

# Fixed vectors, independent of every implementation (FIPS 180-2, RFC 1321): a
# change of format here would move every reuse key 02 and 03 compare.
abc <- put("abc.bin", charToRaw("abc"))
ins <- aoi_source_inspect(abc)
ok("inspect reports a non-JPEG without stopping", grepl("not a JPEG", ins$why))
abc_md5 <- digest::digest(charToRaw("abc"), algo = "md5", serialize = FALSE)
abc_sha <- digest::digest(charToRaw("abc"), algo = "sha256", serialize = FALSE)
ok("the md5 and sha256 calls give the published vectors for 'abc'",
   identical(abc_md5, "900150983cd24fb0d6963f7d28e17f72") &&
     identical(abc_sha, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"))

message("\n# aoi_fetch_drop_broken() (#62 review 5)\n")

# fly_fetch() reports a transfer cut short as failed but leaves the partial file,
# which 02 would still pick up off disk (round 1): row 4.
fr <- tibble::tibble(airp_id = c(1L, 2L, 3L, 4L), url = "u",
                     dest = c(good, put("page.jpg", charToRaw("<html>503</html>")), NA_character_,
                              put("partial.jpg", jpeg_bytes[1:6])),
                     success = c(TRUE, TRUE, FALSE, FALSE))
got <- suppressMessages(aoi_fetch_drop_broken(fr))
ok("a downloaded error page is deleted and marked failed",
   identical(got$success, c(TRUE, FALSE, FALSE, FALSE)) && !file.exists(fr$dest[2]))
ok("  ... a failed transfer's partial file is deleted too", !file.exists(fr$dest[4]))
ok("  ... a whole JPEG is kept", file.exists(good))
ok("a fetch with nothing broken comes back unchanged",
   identical(aoi_fetch_drop_broken(fr[c(1, 3), ]), fr[c(1, 3), ]))

message("\n# aoi_georef_manifest_add_sha256() (#62)\n")

moved <- put("moved.jpg", jpeg_bytes)
man <- tibble::tibble(
  dest = c("t/good.tif", "t/moved.tif", "t/gone.tif", "t/cut.tif", "t/done.tif"),
  source = c(good, moved, file.path(sh_dir, "nowhere.jpg"), broken[["cut"]], good),
  source_md5 = c(h$source_md5, "0123", "x", "y", h$source_md5),
  source_sha256 = c(NA, NA, NA, "", "kept"))
writeBin(as.raw(c(jpeg_bytes[1:4], 0x01, jpeg_bytes[6:12])), moved)
bf <- aoi_georef_manifest_add_sha256(man)
ok("a row whose JPG still matches its md5 is filled",
   identical(bf$manifest$source_sha256[1], h$source_sha256) && bf$filled == 1L)
ok("  ... a changed, missing or broken one is left blank and reported, not refused",
   all(is.na(bf$manifest$source_sha256[2:4])) &&
     setequal(bf$reported$dest, c("t/moved.tif", "t/gone.tif", "t/cut.tif")) &&
     grepl("md5", bf$reported$why[bf$reported$dest == "t/moved.tif"]))
ok("  ... a row that has a value keeps it", identical(bf$manifest$source_sha256[5], "kept"))
bf2 <- aoi_georef_manifest_add_sha256(bf$manifest)
ok("a second run fills nothing new and changes nothing",
   bf2$filled == 0L && identical(bf2$manifest, bf$manifest))
nomd5 <- aoi_georef_manifest_add_sha256(man[1, ] |> transform(source_md5 = NA_character_))
ok("a row with no source_md5 to match is reported, not filled (round 2)",
   nomd5$filled == 0L && is.na(nomd5$manifest$source_sha256) && nrow(nomd5$reported) == 1L)
ok("a manifest with no source_sha256 column gains one",
   "source_sha256" %in% names(aoi_georef_manifest_add_sha256(man[, -4])$manifest))
unlink(sh_dir, recursive = TRUE)


message("\n# aoi_published_check() (#37)\n")

snap <- file.path(tempdir(), "published.parquet")
arrow::write_parquet(data.frame(airp_id = c("1", "2", "3")), snap)
ok("an equal set passes",
   is.na(refusal(aoi_published_check(snap, fetch = function() c("3", "2", "1")))))
msg <- refusal(aoi_published_check(snap, fetch = function() c("1", "2", "3", "4")))
ok("a published id missing from the snapshot is refused, naming it and the remedy",
   !is.na(msg) && grepl("4", msg, fixed = TRUE) && grepl("06_catalogue_fetch.R", msg, fixed = TRUE))
msg <- refusal(aoi_published_check(snap, fetch = function() c("1", "2")))
ok("a snapshot id no longer published is refused, naming it",
   !is.na(msg) && grepl("3", msg, fixed = TRUE) && grepl("06_catalogue_fetch.R", msg, fixed = TRUE))
msg <- refusal(aoi_published_check(snap, fetch = function() stop("HTTP 503")))
ok("a collection that cannot be fetched is refused, not passed",
   !is.na(msg) && grepl("HTTP 503", msg, fixed = TRUE) && grepl("06_catalogue_fetch.R", msg, fixed = TRUE))
msg <- refusal(aoi_published_check(snap, fetch = function() character()))
ok("a collection with no item links is refused", !is.na(msg))
unlink(snap)
tmpc <- tempfile(fileext = ".json")
writeLines('{"links": [{"rel": "self", "href": "x"},
  {"rel": "item", "href": "./thumbs/1968/695106.json"},
  {"rel": "item", "href": "https://b.s3.amazonaws.com/items/12%2034.json"}]}', tmpc)
ok("item ids are the item links' basenames, decoded, without extension",
   identical(aoi_collection_item_ids(tmpc), c("695106", "12 34")))
unlink(tmpc)


# --- The floodplain AOI type (#54) ----------------------------------------
# A floodplain is read from another catalogue's asset on every run, so each
# step that could take the wrong polygon, or a polygon that has changed, has a guard,
# and each guard is driven both ways here on local fixtures. The download itself
# is the live smoke test in the build, not here: this suite runs offline.

message("\n# floodplain AOI (#54)\n")

fp_entry <- aoi_registry()$morr_ff04
ok("morr_ff04 is registered as a floodplain",
   identical(fp_entry$type, "floodplain"))
ok("  ... naming its item, asset, layer and in_wsg row",
   identical(fp_entry$item_url,
             "https://images.a11s.one/collections/stac-floodplains-bc/items/morr_all_ff04") &&
     identical(fp_entry$asset, "floodplain") && identical(fp_entry$layer, "all_ff04") &&
     isTRUE(fp_entry$in_wsg))
ok("aoi_ids() accepts morr_ff04", identical(aoi_ids("morr_ff04"), "morr_ff04"))

# Checksum: the asset's `file:checksum` is a multihash, 0x12 (sha256) then 0x20
# (32 bytes) then the digest. sha256("abc") is the FIPS 180-2 test vector.
abc <- tempfile()
writeBin(charToRaw("abc"), abc)
abc_sha <- "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
ok("a matching sha256 multihash passes and returns the digest",
   identical(aoi_multihash_check(abc, paste0("1220", abc_sha)), abc_sha))
ok("  ... read case-insensitively",
   identical(aoi_multihash_check(abc, toupper(paste0("1220", abc_sha))), abc_sha))
msg <- refusal(aoi_multihash_check(abc, paste0("1220", strrep("0", 64))))
ok("a wrong digest is refused, naming both", !is.na(msg) &&
     grepl(abc_sha, msg, fixed = TRUE) && grepl(strrep("0", 64), msg, fixed = TRUE))
msg <- refusal(aoi_multihash_check(abc, paste0("1114", strrep("a", 40))))
ok("a multihash that is not sha256 is refused", !is.na(msg) && grepl("sha256", msg))
for (bad in list(NULL, NA_character_, "", paste0("1220", abc_sha, "00"))) {
  ok("a missing or malformed checksum is refused",
     !is.na(refusal(aoi_multihash_check(abc, bad))))
}
unlink(abc)

# Layer pick: one square inside the group, one beside it, as the producer splits them.
sq <- function(x0, y0, s) {
  sf::st_polygon(list(matrix(c(x0, y0, x0 + s, y0, x0 + s, y0 + s, x0, y0 + s, x0, y0),
                             ncol = 2, byrow = TRUE)))
}
fp_gpkg <- function(in_wsg) {
  p <- tempfile(fileext = ".gpkg")
  x <- sf::st_sf(in_wsg = in_wsg,
                 geometry = sf::st_sfc(lapply(seq_along(in_wsg), function(i)
                   sq(1e6 + 5000 * i, 1e6, 1000 * i)), crs = 3005))
  sf::st_write(x, p, layer = "all_ff04", quiet = TRUE)
  p
}
p <- fp_gpkg(c(TRUE, FALSE))
got <- aoi_floodplain_pick(p, "all_ff04", in_wsg = TRUE)
ok("the in_wsg row is picked, alone, in EPSG:3005",
   nrow(got) == 1L && identical(sf::st_crs(got)$epsg, 3005L) &&
     abs(as.numeric(sf::st_area(got)) - 1e6) < 1)
p2 <- fp_gpkg(c(FALSE, TRUE))
ok("  ... wherever it sits in the layer",
   abs(as.numeric(sf::st_area(aoi_floodplain_pick(p2, "all_ff04", TRUE))) - 4e6) < 1)
msg <- refusal(aoi_floodplain_pick(fp_gpkg(c(FALSE, FALSE)), "all_ff04", TRUE))
ok("no in_wsg row is refused", !is.na(msg) && grepl("in_wsg", msg, fixed = TRUE))
msg <- refusal(aoi_floodplain_pick(fp_gpkg(c(TRUE, TRUE)), "all_ff04", TRUE))
ok("two in_wsg rows are refused, not unioned", !is.na(msg) && grepl("2", msg, fixed = TRUE))
msg <- refusal(aoi_floodplain_pick(fp_gpkg(c(TRUE, NA)), "all_ff04", TRUE))
ok("an NA in_wsg is not read as either side", !is.na(msg) && grepl("in_wsg", msg, fixed = TRUE))
msg <- refusal(aoi_floodplain_pick(p, "all_ff06", TRUE))
ok("a missing layer is refused, naming it", !is.na(msg) && grepl("all_ff06", msg, fixed = TRUE))

# The query shape and the window. The full outline is never buffered: the shape
# is the AOI's bounding box widened by the fetch buffer, five vertices.
fp_aoi <- sf::st_sf(aoi_id = "morr_ff04", source_sha256 = abc_sha,
                    geometry = sf::st_sfc(sq(1e6, 1e6, 1000), crs = 3005))
shape <- aoi_fetch_query_shape(fp_aoi, "morr_ff04")
d <- aoi_fetch_buffer()
ok("a floodplain's query shape is its bbox widened by the fetch buffer, 5 vertices",
   nrow(sf::st_coordinates(shape)) == 5L &&
     isTRUE(all.equal(as.numeric(sf::st_bbox(shape)),
                      c(1e6 - d, 1e6 - d, 1e6 + 1000 + d, 1e6 + 1000 + d))))
ok("  ... and is in EPSG:3005", identical(sf::st_crs(shape)$epsg, 3005L))
ok("a bbox AOI keeps its buffered query shape",
   nrow(sf::st_coordinates(aoi_fetch_query_shape(fp_aoi, "se_a"))) > 5L)

pts <- sf::st_sf(airp_id = c("in", "out", "inside"),
                 geometry = sf::st_sfc(sf::st_point(c(1e6 + 1000 + d - 10, 1e6 + 500)),
                                       sf::st_point(c(1e6 + 1000 + d + 10, 1e6 + 500)),
                                       sf::st_point(c(1e6 + 500, 1e6 + 500)), crs = 3005))
kept <- aoi_window_keep(pts, fp_aoi, "morr_ff04")
ok("a floodplain window keeps what lies within the buffer of the outline, and drops the rest",
   identical(sort(kept$airp_id), c("in", "inside")))
ok("other AOI types keep the whole query result",
   identical(aoi_window_keep(pts, fp_aoi, "se_a")$airp_id, pts$airp_id))

# The source guard. A centroid cache is keyed to the floodplain it was queried
# for: the file's sha256, and which layer and row of it, and the two distances the
# window was cut with. One with no record of that, or a record of another, is refused.
gd <- tempfile("srcguard")
dir.create(gd)
cache <- file.path(gd, "c.parquet")
side  <- file.path(gd, "c.source.json")
fp_aoi$source_href <- "https://example.invalid/floodplain.gpkg"
dem_p <- file.path(gd, "d.tif")
chk <- function(a, id = "morr_ff04") aoi_source_check(a, id, cache = cache, sidecar = side,
                                                     dem = dem_p)
ok("no cache yet: nothing to check", is.na(refusal(chk(fp_aoi))))
writeLines("x", dem_p)
msg <- refusal(chk(fp_aoi))
ok("a DEM left with no record is refused, though the centroid cache is gone (round 2)",
   !is.na(msg) && grepl(dem_p, msg, fixed = TRUE))
unlink(dem_p)
writeLines("x", cache)
msg <- refusal(chk(fp_aoi))
ok("a cache with no source record is refused, naming every cache to delete",
   !is.na(msg) && grepl("no record", msg, fixed = TRUE) &&
     all(vapply(aoi_source_caches("morr_ff04"), grepl, logical(1), x = msg, fixed = TRUE)))
ok("  ... and not FORCE_REFRESH, under which the check also runs, and which edits a tracked script",
   !is.na(msg) && !grepl("FORCE_REFRESH", msg, fixed = TRUE))
aoi_source_write(fp_aoi, "morr_ff04", sidecar = side)
ok("a cache recorded with this source passes", is.na(refusal(chk(fp_aoi))))
rec <- jsonlite::fromJSON(side)
ok("  ... and the record names the sha256, layer, row and distances",
   identical(rec$sha256, abc_sha) && identical(rec$layer, "all_ff04") &&
     isTRUE(rec$in_wsg) && identical(as.numeric(rec$fetch_buffer_m), aoi_fetch_buffer()) &&
     identical(as.numeric(rec$window_simplify_m), aoi_window_simplify()))
moved <- fp_aoi
moved$source_sha256 <- strrep("1", 64)
msg <- refusal(chk(moved))
ok("a cache recorded with another file is refused, naming both", !is.na(msg) &&
     grepl(abc_sha, msg, fixed = TRUE) && grepl(strrep("1", 64), msg, fixed = TRUE))
# One file holds ff02/ff04/ff06 and both in_wsg rows under one sha256 (round 1).
for (edit in list(list(layer = "all_ff06"), list(in_wsg = FALSE))) {
  rec2 <- rec
  rec2[[names(edit)]] <- edit[[1]]
  writeLines(jsonlite::toJSON(rec2, auto_unbox = TRUE), side)
  msg <- refusal(chk(fp_aoi))
  ok(paste0("a cache queried for another ", names(edit), " of the same file is refused"),
     !is.na(msg) && grepl(names(edit), msg, fixed = TRUE))
}
rec2 <- rec
rec2$fetch_buffer_m <- 6000
writeLines(jsonlite::toJSON(rec2, auto_unbox = TRUE), side)
ok("a cache cut with another fetch buffer is refused",
   !is.na(refusal(chk(fp_aoi))))
msg <- refusal(chk(fp_aoi[, "aoi_id"]))
ok("a floodplain AOI with no source_sha256 is refused, not passed",
   !is.na(msg) && grepl("source_sha256", msg, fixed = TRUE))
ok("a bbox AOI is not checked",
   is.na(refusal(aoi_source_check(fp_aoi[, "aoi_id"], "se_a", cache = cache,
                                  sidecar = file.path(gd, "none"), dem = dem_p))))
ok("  ... and writes no record",
   is.null(aoi_source_write(fp_aoi, "se_a", sidecar = file.path(gd, "none"))) &&
     !file.exists(file.path(gd, "none")))
unlink(gd, recursive = TRUE)

ok("no_rotation_rule is a ledger reason (#54)", "no_rotation_rule" %in% aoi_reasons())
wh <- aoi_rotation_withheld(
  media    = c("Film - BW", "Film - BW", "Film - Colour", "Digital", NA, "Film - BW"),
  rotation = c(NA, NA, 90L, NA, NA, NA),
  airp_id  = c(1, 2, 3, 4, 5, 6),
  published_ids = c("2", "6"))
ok("film with no rotation is withheld; with one, digital, or no media, it is not",
   identical(wh[c(1, 3, 4, 5)], c(TRUE, FALSE, FALSE, FALSE)))
ok("a published frame is never withheld, whatever selected it (round 2)",
   identical(wh[c(2, 6)], c(FALSE, FALSE)))

# --- Withdrawn rolls (#94) --------------------------------------------------
# A published roll taken out of the collection until it is placed. The list is read by 01
# and by 05, so a list that cannot be read must stop the run, never read as "none".

message("\n# aoi_withdrawn_rolls()\n")

wd <- tempfile(fileext = ".csv")
wd_write <- function(...) writeLines(c("# why these rolls are withheld", ...), wd)
wd_head <- "film_roll,reason,issue,date"

wd_write(wd_head, 'bc7,"other ground, all of it",91,2026-12-31', "bc8,x,91,2026-12-31")
ok("the rolls on the list are read, a comma in a reason and all",
   identical(aoi_withdrawn_rolls(wd), c("bc7", "bc8")))
wd_write(wd_head)
ok("a list with no rows withdraws nothing", identical(aoi_withdrawn_rolls(wd), character()))
ok("  ... and no frame", identical(aoi_withdrawn(c("bc7", NA), aoi_withdrawn_rolls(wd)),
                                   c(FALSE, FALSE)))
ok("a missing list is refused, not read as none",
   grepl("not found", refusal(aoi_withdrawn_rolls(paste0(wd, ".none")))))
wd_write("roll,reason,issue,date", "bc7,x,91,2026-12-31")
for (h in c("roll,reason,issue,date", " film_roll,reason,issue,date", "film_roll,reason,issue",
           "reason,film_roll,issue,date")) {
  wd_write(h, "bc7,x,91,d")
  ok(paste0("a list headed `", h, "` is refused"),
     grepl("does not start with the header", refusal(aoi_withdrawn_rolls(wd))))
}
wd_write()
ok("a list with no header is refused",
   grepl("does not start with the header", refusal(aoi_withdrawn_rolls(wd))))
for (bad in c("", "NA", "bc7 ", " bc7", "bc7\u00a0", "bc7\t", "BC7", "bc", "91", "bc7_x", '"bc7')) {
  wd_write(wd_head, "bc8,x,91,d", paste0(bad, ",x,91,d"))
  ok(paste0("`", bad, "` is refused as a roll"), grepl("not a roll", refusal(aoi_withdrawn_rolls(wd))))
}
wd_write(wd_head, "bc7,x,91,d", '"bc7",y,91,d')
ok("a roll listed twice is refused, however it is quoted",
   grepl("listed twice: bc7", refusal(aoi_withdrawn_rolls(wd))))
# read.csv() takes each of these slips without an error, and loses or renames a roll.
slip <- function(...) { wd_write(wd_head, ...); refusal(aoi_withdrawn_rolls(wd)) }
ok("a comma in an unquoted reason is refused, in the first row",
   grepl("not a roll", slip("bc7,other, ground,91,d", "bc8,x,91,d")))
ok("  ... in every row", grepl("not a roll", slip("bc7,other, ground,91,d", "bc8,o, g,91,d")))
ok("  ... and in the last of many",
   grepl("not a roll", slip(sprintf("bc1%d,x,91,d", 1:9), "bc7,other, ground,91,d")))
ok("a stray quote is refused, not read as fewer rolls",
   grepl("not a roll", slip('bc7,the 5" pit,91,d', "bc8,x,91,d", 'bc9,y,91,d')))
ok("  ... two of them too",
   grepl("not a roll", slip('bc7,the 5" pit,91,d', 'bc8,the 6" pit,91,d', 'bc9,y,91,d')))
ok("a # in an unquoted reason is refused", grepl("not a roll", slip("bc7,see #91,91,d")))
ok("a row with a field missing is refused", grepl("not a roll", slip("bc7,x,91")))
ok("text after a closing quote is refused, as Python refuses it",
   grepl("not a roll", slip('bc7,"x" y,91,d')))
wd_write(wd_head, 'bc7,"see #91, all of it",91,d', "", "bc8,x,91,d")
ok("the same characters quoted, and a blank line, are read",
   identical(aoi_withdrawn_rolls(wd), c("bc7", "bc8")))
unlink(wd)

ok("a listed roll's frames are withdrawn, another roll's and one with no roll are not",
   identical(aoi_withdrawn(c("bc7", "bc71", "BC7", NA, "bc7"), "bc7"),
             c(TRUE, FALSE, FALSE, FALSE, TRUE)))
ok("withdrawn is a ledger reason", "withdrawn" %in% aoi_reasons())
ok("the committed list is the three rolls of #94",
   identical(sort(aoi_withdrawn_rolls()), c("bc82049", "bc82050", "bc89069")))

# 01's own case_when, run: which reason a frame gets is its order, and "wins over already
# published" is a fact about that order. The expression is taken from the parsed file, so
# this is the code that runs and not a copy of it.
reason_expr <- local({
  found <- NULL
  walk <- function(e) {
    if (is.call(e)) {
      if ("rejected_reason" %in% names(e) && is.call(e$rejected_reason)) {
        found <<- c(found, list(e$rejected_reason))
      }
      for (x in as.list(e)) if (!missing(x)) walk(x)
    }
  }
  for (e in as.list(parse("scripts/01_fetch.R"))) walk(e)
  found
})
ok("01 has one rejected_reason expression", length(reason_expr) == 1L)
reason_of <- function(...) {
  row <- utils::modifyList(list(
    airp_id = 1, film_roll = "bc7", media = "Film - BW", rotation = 90L,
    footprint_terrain = "dem", footprint_bearing = 10, thumbnail_image_url = "u",
    selection_basis = "footprint"), list(...))
  eval(reason_expr[[1]], c(row, list(published_ids = "1", withdrawn_rolls = "bc7")),
       globalenv())
}
ok("a published frame on a listed roll is withdrawn", reason_of() == "withdrawn")
ok("  ... selected only because it is published, too",
   reason_of(selection_basis = "published") == "withdrawn")
ok("  ... and with no bearing, URL or rotation",
   reason_of(footprint_bearing = NA, thumbnail_image_url = NA, rotation = NA) == "withdrawn")
ok("a frame of the roll that misses the AOI still says so",
   reason_of(selection_basis = NA) == "footprint_misses_aoi")
ok("taken off the list, the roll is selected again",
   reason_of(film_roll = "bc8") == "selected")

# --- aoi_backup_check() (#86) -----------------------------------------------
# The listing is not recursive, so it prints one `PRE receipts/` line among the items.
# Counted as a line, it stood in for a missing item JSON.

message("\n# aoi_backup_check()\n")

bk_ids  <- as.character(seq(1006039, length.out = 20999))
bk_ls   <- function(ids) sprintf("2026-12-24 22:29:43       3532 %s.json", ids)
bk_pre  <- "                           PRE receipts/"
bk_full <- append(bk_ls(bk_ids), bk_pre, after = 20000)

ok("the v1.4.0 listing holds 20,999 items, not 21,000",
   identical(aoi_backup_ids(bk_full), bk_ids))
ok("a whole backup passes",
   is.na(refusal(aoi_backup_check(bk_ids, bk_full, bk_ls(bk_ids)))))
msg <- refusal(aoi_backup_check(bk_ids, bk_full[-7], bk_ls(bk_ids)))
ok("one item JSON missing is refused, and named",
   !is.na(msg) && grepl("1 published item JSON", msg, fixed = TRUE) &&
     grepl(bk_ids[7], msg, fixed = TRUE))
ok("  ... an unlinked item JSON does not stand in for it",
   !is.na(refusal(aoi_backup_check(bk_ids, c(bk_full[-7], bk_ls("99")), bk_ls(bk_ids)))))
msg <- refusal(aoi_backup_check(bk_ids, bk_full, bk_ls(bk_ids)[-9]))
ok("one receipt missing is refused, and named",
   !is.na(msg) && grepl("1 published receipt", msg, fixed = TRUE) &&
     grepl(bk_ids[9], msg, fixed = TRUE))
ok("an empty listing is refused",
   !is.na(refusal(aoi_backup_check(bk_ids, character(), character()))))
ok("a collection with no item links is refused, not passed",
   !is.na(refusal(aoi_backup_check(character(), bk_full, bk_ls(bk_ids)))))

# --- Result ---------------------------------------------------------------

message("")
if (skipped > 0L) {
  message(skipped, " assertion(s) SKIPPED - see above. They are not passes.")
}
if (failures > 0L) {
  stop(failures, " assertion(s) failed", call. = FALSE)
}
message("All assertions passed",
        if (skipped > 0L) paste0(" (", skipped, " skipped).") else ".")
