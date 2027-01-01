# Findings — Backlog move 7: lock pyarrow past the Brotli flaw and withdraw 177 misplaced frames, published once (#95)

## Issue context

**If we do it:** the collection stops showing 177 photographs of one place under the location of another, and the pipeline's Parquet reader no longer carries a critical flaw, for one rebuild and one publish. **If we never do:** those frames stay up on the wrong ground, and the flaw stays in the lock.

Carried by `planning/backlog.md`, move 7. Start with `/planning-init 95`: one phase per batch, one pull request. When the plan finds that a batch, or one of its members, is more than one pull request's work, it carries the first piece and files each other piece as its own issue naming move 7.

**Waits on:** no other move.

## Batch 11: The pyarrow lock bump

**Why here:** any lock change rewrites every receipt, so it rides on a publish that happens anyway

**Touches:** `uv.lock`, `NEWS.md`

Locks `pyarrow` at 26.0.1 by naming the version, since a plain upgrade takes 27.0.0, then runs the
rewrite check before any stage runs under the new lock and before batch 12 moves a file, while the
local COGs are still the reference. If the check finds a COG that differs, the bump leaves this move
and the withdrawal goes on without it. Members: #93.

**Done when:** the rewrite check passes on every local COG, and once 03 has run under the new lock, a 05
into a scratch folder differs from the items on disk only in the receipt checksums.

| issue | title |
|---|---|
| #93 | Move pyarrow to 26.0.1, past the Brotli flaw |

## Batch 12: Withdraw 177 frames

**Why here:** the publish batch 11 rides on, and a stacs release for the removal would change the lock too

**Touches:** `scripts/aoi.R`, `scripts/01_fetch.R`, `scripts/05_stac_register.py`, `scripts/README.md`, a new `data-raw/withdrawn_roll.csv`, `tests/test_aoi.R`, a new `tests/test_stac_register.py`, `tests/test_stacs_config.py`, `pyproject.toml`, `uv.lock`, `README.Rmd`, `README.md`, `CLAUDE.md`, `research/collection_history.md`, `research/rotation_placement.md`, `NEWS.md`

Adds a tracked list of withdrawn rolls, a ledger reason in 01 that wins over "already published", and
in 05 the removal of exactly the listed ids from the merge, still refusing any other loss. The local
GeoTIFFs and COGs of the 177 move aside, since 03 refuses what no ledger vouches for and 05 builds an
item for every COG it finds. Every item's receipt checksum moves with batch 11, so "no other frame
moved" is shown by COG checksums and recipe ids, not by item bytes. Then 01 for every area, 02, 03, 05,
one sync, one registration and one tag. Members: #94.

**Gate:** how the 177 ids leave the API: a removal of named ids added to stacs and pinned here
(recommended, since stacs deletes nothing today and its check fails on ids left behind), or one
removal by hand. And whether frames 203 and 204 of `bc5255` go out with this publish (recommended) or
before it.

**Done when:** the collection and the API agree at 20,903 items, and the 177 files of each kind are
still in the bucket with nothing linking to them.

| issue | title |
|---|---|
| #94 | Withdraw the 177 frames of three rolls that show other ground, until they are placed |

## Learned during the build

- 173 published frames on 33 other rolls are selected only because they are already published (their footprints reach no
  AOI). If one of those rolls is ever withdrawn and published so, deleting its row will not bring those frames back.
  The three rolls withdrawn here have none
- `rotation_screen-reference.py` refuses today, because its committed tables still name `bc5255`, whose rotation is no longer
  assumed. It will also refuse for the three withdrawn rolls once they are out of the published list (#97)
- Two parsers of one hand-kept file disagree on an unquoted comma, a stray quote or a no-break space (R's `read.csv()` and
  `trimws()`, Python's `csv` and `strip()`). One whole-line pattern used by both ended it, checked on 8,000 random files
- `xargs -P 6 shasum >> one file` lost 1 line of 63,241. Checksum lists are written by one process now

## Time limits and a busy machine (2027-01-01)

- 01 for `morr_ff04` stopped after 3 hours when six local R workers did not connect within 125 s. `R_PARALLELLY_MAKENODEPSOCK_CONNECTTIMEOUT=600`
  in the environment raises the limit with no change to a tracked script
- One 6 h limit over 02 and 03 together cut 03 short at 76 minutes, because 02 took 4 h 44 min against 50 min in the last build. A
  limit taken from the last build's times is too tight on a busy machine. The cut lost only time: 03 replaces a file only when its bytes differ
