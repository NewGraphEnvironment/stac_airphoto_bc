"""window_agree-check.py — do the windows agree on every frame they share? (#64)

Usage:
    uv run python scripts/window_agree-check.py
    uv run python scripts/window_agree-check.py --snapshot data/_pre74/window

02_georef.R and test_pipeline.R run this first (`aoi_windows_agree()`), because 02
deletes and rewrites a published GeoTIFF whose footprint moved, and 03_cog.py's refusal
of windows that disagree comes after that.

Refuses, exit 1:
  provenance  windows built with different flies or commits, or by other code than is
              checked out: 03's own `run_constants()`.
  shared      a frame in two AOIs' windows with two footprints or two bearings, or any
              other field 03 compares. The first two are counted over every frame and the
              first 20 frames named; the rest is 03's own `load_windows()`, which stops
              at the first.
  snapshot    with --snapshot DIR, a copy of data/window taken before 01 ran: a frame
              whose footprint, bearing or COG tags are not the copy's, or that is in only
              one. The tags are 03's own `frame_tags()`, less the fly and the commit.

Reports, exit 0: how many GeoTIFFs' manifest rows record another footprint than their
window does. 02 will regenerate those its ledgers select. A rebuild moves frames on purpose, so this is
for a person to read, not a refusal.

A roll neighbour padded in from outside a window (`in_window` false) is not compared
between windows: its own neighbours may be missing, so its bearing means nothing.
Bearings agree to 6 decimal places, as in 02's reuse key.
"""

import argparse
import sys
from pathlib import Path

import pyarrow.parquet as pq

sys.path.insert(0, str(Path(__file__).parent))
from centroids import MANIFEST, centroid_cache_paths, load_manifest  # noqa: E402
from cog_worker import _module  # noqa: E402

COLUMNS = ["airp_id", "in_window", "footprint_digest", "footprint_bearing",
           "fly_version", "fly_sha", "pipeline_sha", "thumbnail_image_url"]
SHOW = 20


def read_windows(window_dir: Path, columns: list[str]) -> dict:
    """AOI id -> {airp_id: row} of the frames in its window, padding left out."""
    paths = centroid_cache_paths(window_dir)
    if not paths:
        raise SystemExit(f"No windows in {window_dir} — run 01_fetch.R first.")
    out = {}
    for p in paths:
        missing = [c for c in columns if c not in pq.read_schema(p).names]
        if missing:
            raise SystemExit(f"{p} carries no {', '.join(missing)} column: an older 01_fetch.R wrote it.")
        rows = pq.read_table(p, columns=columns).to_pylist()
        out[p.stem] = {str(r["airp_id"]): r for r in rows if r["in_window"]}
    return out


def bearing(row: dict) -> float | None:
    b = row["footprint_bearing"]
    return None if b is None or b != b else round(b, 6)


def differs(a: dict, b: dict, tags=lambda row: {}) -> list[str]:
    """What two rows of one frame disagree on, spelled out."""
    out = []
    if a["footprint_digest"] != b["footprint_digest"]:
        out.append(f"footprint {str(a['footprint_digest'])[:12]} vs {str(b['footprint_digest'])[:12]}")
    if bearing(a) != bearing(b):
        out.append(f"bearing {a['footprint_bearing']} vs {b['footprint_bearing']}")
    ta, tb = tags(a), tags(b)
    out += [f"{k} {ta.get(k)} vs {tb.get(k)}" for k in {**ta, **tb} if ta.get(k) != tb.get(k)]
    return out


def shared_disagreements(windows: dict) -> tuple[int, list[str]]:
    """(pairs compared, one line per frame two windows disagree on)."""
    n, lines = 0, []
    ids = sorted(windows)
    for i, x in enumerate(ids):
        for y in ids[i + 1:]:
            both = sorted(set(windows[x]) & set(windows[y]))
            n += len(both)
            for k in both:
                why = differs(windows[x][k], windows[y][k])
                if why:
                    lines.append(f"{k}: {x} and {y} disagree on {'; '.join(why)}")
    return n, lines


def snapshot_differences(windows: dict, before: dict, tags) -> tuple[int, list[str]]:
    """(frames compared, one line per frame that is not as the snapshot has it).

    An AOI the snapshot lacks is new, so there is nothing to compare it with; one
    only the snapshot has is a difference.
    """
    n, lines = 0, []
    for aoi in sorted(before):
        now, was = windows.get(aoi, {}), before[aoi]
        for k in sorted(set(now) | set(was)):
            n += 1
            if k not in now or k not in was:
                lines.append(f"{k}: {aoi} has it only in the {'windows' if k in now else 'snapshot'}")
                continue
            why = differs(was[k], now[k], tags)
            if why:
                lines.append(f"{k}: {aoi} moved from the snapshot: {'; '.join(why)}")
    return n, lines


def moved_from_manifest(windows: dict, manifest: dict) -> list[str]:
    """airp_ids whose GeoTIFF was written on another footprint than a window records."""
    was = {str(r["airp_id"]): r["footprint_digest"] or None for r in manifest.values()}
    return sorted({k for rows in windows.values() for k, r in rows.items()
                   if k in was and was[k] != r["footprint_digest"]})


def refuse(lines: list[str], what: str) -> None:
    if not lines:
        return
    for line in lines[:SHOW]:
        print(f"  {line}")
    if len(lines) > SHOW:
        print(f"  ... and {len(lines) - SHOW} more")
    raise SystemExit(f"{len(lines)} {what}")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--snapshot", type=Path,
                    help="a copy of data/window from before 01 ran, to compare every frame with")
    args = ap.parse_args(argv)
    cog = _module()

    columns = list(dict.fromkeys([*COLUMNS, *cog.CATALOGUE_TAGS, *cog.PROVENANCE_TAGS]))

    def tags(row: dict) -> dict:
        """What 03 would tag this frame's COG with, less what every rebuild changes."""
        stem = (row["thumbnail_image_url"] or "").rstrip("/").split("/")[-1].rsplit(".", 1)[0]
        run = {k.upper() for k in cog.RUN_CONSTANT}
        return {k: v for k, v in cog.frame_tags(row, stem).items() if k not in run}

    windows = read_windows(cog.WINDOW_DIR, columns)
    # Provenance first: load_windows() compares it too, on shared frames, and would name
    # stale catalogue caches as the remedy.
    cog.run_constants({(aoi, k): r for aoi, rows in windows.items() for k, r in rows.items()})

    n, lines = shared_disagreements(windows)
    refuse(lines, "frame(s) in two windows are sized or turned differently. Re-run "
                  "01_fetch.R for both AOIs; if their catalogue caches were fetched at "
                  "different times, first delete both AOIs' data/centroids/<id>.parquet "
                  "and data/neighbours/<id>.parquet.")
    cog.load_windows()
    print(f"{len(windows)} windows agree on all {n} frame(s) shared between two of them")

    if args.snapshot is not None:
        n, lines = snapshot_differences(windows, read_windows(args.snapshot, columns), tags)
        refuse(lines, f"frame(s) are not as {args.snapshot} has them.")
        print(f"All {n} frames are as {args.snapshot} has them")

    if Path(MANIFEST).exists():
        moved = moved_from_manifest(windows, load_manifest(MANIFEST))
        print(f"{len(moved)} GeoTIFF(s) were written on another footprint than their window "
              "records. 02_georef.R will regenerate those its ledgers select"
              + (f" (e.g. airp_id {', '.join(moved[:5])})" if moved else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
