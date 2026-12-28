# Plan review (#87), 2026-12-28

By a Plan agent, read-only, against the issue, its members and the code. Each blocker was
checked again in the code or the data before it was folded into `task_plan.md`.

## Blockers

- **B1. A relabel or a shift does not reach the COGs; 03 refuses those frames.** Verified. The
  reuse key (`aoi_georef_manifest_unvouch()`) holds rotation, bearing, footprint digest, source
  md5, fly and clean tree, not `rotation_source`, `placement_source` or the shift. So 02 keeps the
  GeoTIFF, `cog_meta()` marks it reused, and `convert()` returns "refused" when the COG's bytes
  would change. Affected: every frame of a roll that decides at its default, and `bc5688`'s 31.
  Fix: after 01 and before 02, move those GeoTIFFs aside so 02 regenerates them.
- **B2. If `srcnodata` is kept, the reuse check fails by design and withdraws its permissions.**
  Verified. The 22 have unchanged footprints and new rasters, so they count as bad; the fly pairs
  are withdrawn at the start and return only on a pass. 02 would then regenerate the 20,963
  frames written by fly 0.19.0 and 0.24.2. Fix: take the 22 out of the manifest first, so they are
  not judged, and prove them in the trial.
- **B3. "Nothing else changed" cannot hold for items and receipts.** Verified. The receipts on disk
  carry the lock hash from before #84, so the next 05 rewrites all 21,080 and every item's receipt
  checksum. Fix: COGs strictly; receipts less `context.lockfile_sha256`; items less the receipt
  asset's checksum.

## Gaps

- **G1.** The overlap script writes every decided roll at once, before any picture. Needs a named
  list of rolls held back by picture, then a re-run with `--from`.
- **G2.** The private placement table is regenerated whole by its own script, so rows written
  straight into it are lost. The private pull request needs an input file that script reads.
- **G3.** `window_agree-check.py --snapshot` prints 20 lines and exits 1, which is the expected
  result here. The count per roll needs its own comparison.
- **G4.** No "before" copy beyond `data/window`. B3's comparison needs the old JSON and checksums.
- **G5.** A roll set by eye as `reviewed` also fires the import's count of 67 rolls.
- **G6.** Line 136 to 143 has one known partner frame. No second confident fit means "does not agree".
- **G7.** A 1971 roll that does not decide has no picture planned, and the decision needs one.

## Ordering, assumptions, acceptance

- **O1.** Run the collar trial early: it decides whether the reuse check is needed.
- **O2.** If merging `origin/main` moves `uv.lock`, run `cog_rewrite-check.py` before 01.
- **A1.** `srcnodata = "0"` probably leaves most of the collar: in four source thumbnails 0.6 to 3.9%
  of pixels are exactly 0, and 20 to 41% are at or below fly's mask threshold of 16 (dark ground
  included).
- **A2.** "The 22" predates the 81 frames of 2026-12-24; whether their masks declined is unrecorded.
- **A3.** The numbering-slip test needs the along-line part to be a whole number of frames and the
  across-line part near zero. Line 136 to 143 runs at about 104 degrees and the shift is nearly
  north, so only about 370 m lies along it.
- **A4.** The shift's sign needs a test that applies it.
- **C1.** Read `bc5688` from `data/raw/georef/`, which 03 never shifts, or the script measures zero
  after the build.
- **C2.** The control needs a tolerance per partner (1,609, 1,554, 1,678 m), with rotation 0 best.
