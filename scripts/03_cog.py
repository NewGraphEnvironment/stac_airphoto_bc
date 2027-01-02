"""03_cog.py — place, tag and write each georeferenced thumbnail as a COG.

Usage:
    uv run python scripts/03_cog.py               # default worker count
    uv run python scripts/03_cog.py --workers 1   # serial, in this process

One write per file, and it is the last step to touch a published byte (#30).
This used to be two steps: `03_cog.R` wrote the COG and `03_cog_tag.py` then
opened it `r+` with IGNORE_COG_LAYOUT_BREAK=YES to add the tags, which moved the
main IFD to the end of the file. Every COG published that way had lost its COG
layout while its ghost header still claimed IFDS_BEFORE_DATA. Here the tags and
the placement go onto an in-memory copy, and the COG driver writes the result
once, so the layout holds and a checksum taken afterwards describes the object.

Placement (#23): each frame is translated by its measured shift, in EPSG:3005
metres east and north, from `data-raw/placement_frame.csv` and
`data-raw/placement_digital_shift.csv` via the window parquets. fly warps onto a north-up EPSG:3005 grid, so moving the geotransform
origin is exactly the translation of the finished footprint the shifts were
measured as. The GeoTIFF fly wrote is never modified, so a re-run applies the
shift exactly once — by construction, not by a skip.

Idempotent by content: a COG is replaced only when the new bytes differ, so an
unchanged frame keeps its mtime and a later `aws s3 sync` does not re-upload it.
That relies on the write being deterministic, which `--check-determinism`
verifies.

Reuse across a fly bump (#53): 02 keeps a GeoTIFF whose rotation, footprint and
source JPG are unchanged, whichever fly or pipeline commit wrote it. Its COG is
tagged with the fly and pipeline its manifest row records, not this run's, and must
rewrite byte for byte; one that would change is refused (cog_meta(), convert()).

Parallel (#55): frames are written on a process pool, each worker writing its own
files. Every write is independent and deterministic, so the pool writes the bytes
the serial loop does (`scripts/cog_parallel-check.py`). A frame that fails fails
the run by name; a worker that dies fails it naming the frames that did not finish.
"""

import argparse
import hashlib
import os
import sys
import tempfile
from concurrent.futures import FIRST_COMPLETED, ProcessPoolExecutor, wait
from concurrent.futures.process import BrokenProcessPool
from pathlib import Path

import rasterio
from affine import Affine
from rasterio.enums import MaskFlags
from rasterio.io import MemoryFile
from rasterio.shutil import copy as rio_copy

sys.path.insert(0, str(Path(__file__).parent))
from airphoto_receipt import cog_env, drop_stale_cog_env, stamp_cog_env  # noqa: E402
from centroids import (  # noqa: E402
    PROVENANCE,
    load_centroids,
    load_manifest,
    load_reuse_checked,
    selected_ids,
    with_provenance,
)

GEOREF_DIR = Path("data/raw/georef/thumbs")
STAC_DIR = Path("data/stac/thumbs")
# 01_fetch.R writes one per AOI: the catalogue row, fly's footprint columns, and
# the rotation, placement and provenance this stage and 05 stamp.
WINDOW_DIR = Path("data/window")
# Which frames are selected. What each GeoTIFF was written from is the manifest
# 02_georef.R keeps (centroids.load_manifest()).
LEDGER_DIR = Path("data/select")

COG_OPTIONS = {"compress": "DEFLATE", "overview_resampling": "nearest"}
# The mask of every image band in fly's output: its last band, an alpha (#36).
ALPHA_MASK = [MaskFlags.per_dataset, MaskFlags.alpha]

# Catalogue fields, as before #23.
CATALOGUE_TAGS = [
    "airp_id", "photo_date", "photo_year", "scale",
    "film_roll", "frame_number", "focal_length", "flying_height",
]
# How this raster was made (#23, #30). No run timestamp: it would make the bytes
# differ on every run, and the checksum churn with them. The run time is an item
# property, not a raster tag.
PROVENANCE_TAGS = [
    "footprint_basis", "height_source",
    "rotation", "rotation_source",
    "placement_source", "shift_x_m_3005", "shift_y_m_3005",
    "fly_version", "fly_sha", "pipeline_sha",
]
# Read from the window to vouch for a GeoTIFF; not tagged.
WINDOW_ONLY = ["footprint_digest"]
# Memory one pool worker may use, for the default worker count: 512 MiB, over a
# measured worker peak RSS of 393 MB (500 frames on 8 workers, 2026-12-04, #55).
WORKER_BUDGET_BYTES = 512 * 2**20

# Must be the same for every frame in one run: two AOIs sized with different fly
# builds would publish a collection no consumer can describe.
RUN_CONSTANT = ["fly_version", "fly_sha", "pipeline_sha"]


def fmt(value) -> str | None:
    """Tag text for a value, or None to omit the tag.

    NaN and None are both absence; writing them as "nan"/"None" would publish a
    valid-looking value that means nothing.
    """
    if value is None:
        return None
    if isinstance(value, float):
        if value != value:  # NaN
            return None
        if value.is_integer():
            return str(int(value))
    return str(value)


def frame_tags(meta: dict, stem: str) -> dict:
    tags = {}
    for field in CATALOGUE_TAGS + PROVENANCE_TAGS:
        text = fmt(meta.get(field))
        if text is not None:
            tags[field.upper()] = text
    # photo_date when there is one, else the year as PHOTO_DATE — as before.
    if "PHOTO_DATE" in tags:
        tags.pop("PHOTO_YEAR", None)
    elif "PHOTO_YEAR" in tags:
        tags["PHOTO_DATE"] = tags.pop("PHOTO_YEAR")
    tags["FILENAME"] = stem
    return tags


def shift_of(meta: dict) -> tuple[float, float]:
    """The frame's translation, refusing anything that is not two finite numbers.

    A frame with no correction carries (0, 0), never NaN: NaN would propagate
    into the geotransform and write a raster with no location.
    """
    dx, dy = meta.get("shift_x_m_3005"), meta.get("shift_y_m_3005")
    try:
        dx, dy = float(dx), float(dy)
    except (TypeError, ValueError):
        raise SystemExit(f"{meta.get('airp_id')}: shift is not numeric ({dx!r}, {dy!r})")
    if dx != dx or dy != dy or abs(dx) == float("inf") or abs(dy) == float("inf"):
        raise SystemExit(f"{meta.get('airp_id')}: shift is not finite ({dx}, {dy})")
    return dx, dy


def write_cog(src: Path, dst: Path, tags: dict, dx: float, dy: float) -> bytes:
    """Translate, tag and COG-write `src`; return the bytes that were written."""
    with rasterio.open(src) as ds:
        if ds.crs is None or ds.crs.to_epsg() != 3005:
            raise SystemExit(f"{src}: expected EPSG:3005, got {ds.crs} — the shift is in 3005 metres")
        t = ds.transform
        if t.b != 0 or t.d != 0:
            raise SystemExit(f"{src}: geotransform is rotated; a translation of the origin "
                             "would not be a translation of the footprint")
        # fly 0.19.0 (fly#56) ends every frame in an alpha band and sets no NoData.
        # Before it, grey frames were NoData 0, and GDAL rewrote genuine black
        # inside them as 1 so it would not read as fill. So check the mask a reader
        # sees, not the colorinterp: a NoData beside the alpha wins over it, and an
        # alpha in a 3- or 5-band dataset masks nothing. A 1-band raster has no
        # image band left once the last is set aside, hence `not image`.
        image = ds.mask_flag_enums[:-1]
        if not image or any(f != ALPHA_MASK for f in image):
            raise SystemExit(f"{src}: not fly's alpha-masked shape (colorinterp "
                             f"{ds.colorinterp}, nodata {ds.nodata}, mask "
                             f"{ds.mask_flag_enums}) — install fly from GitHub and "
                             "re-run 01_fetch.R and 02_georef.R for every AOI")
        profile = ds.profile.copy()
        data = ds.read()
        colorinterp = ds.colorinterp
        src_tags = ds.tags()
        # Rotated/sheared transforms were refused above, so moving the origin by
        # (dx, dy) moves every pixel by exactly (dx, dy) on the ground.
        profile.update(driver="GTiff", transform=Affine.translation(dx, dy) * t)

    # A GTiff created without ALPHA=YES ignores an alpha colorinterp on a 2-band
    # (Gray + Alpha) dataset and writes it as undefined; RGBA keeps it either way.
    profile["alpha"] = "YES"
    with MemoryFile() as mf:
        with mf.open(**profile) as mem:
            mem.write(data)
            mem.colorinterp = colorinterp
            mem.update_tags(**{**src_tags, **tags})
        with mf.open() as mem, tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / dst.name
            rio_copy(mem, out, driver="COG", **COG_OPTIONS)
            check_same_raster(src, out, dx, dy)
            return out.read_bytes()


def check_same_raster(src: Path, out: Path, dx: float, dy: float) -> None:
    """Refuse a COG that is not fly's raster, moved.

    The writer this replaced (`terra::writeRaster(filetype = "COG")`) set NoData to
    255 and dropped the colour interpretation on every band, so a published RGBA
    frame read its whole alpha-masked interior as nodata and a grey frame masked
    its genuinely white pixels. Nothing failed. So the properties a consumer
    reads are compared here on every file, not once in a test. That caught the
    next one too: a Gray + Alpha frame losing its alpha colorinterp (#36).
    """
    with rasterio.open(src) as a, rasterio.open(out) as b:
        same = (a.count == b.count and a.dtypes == b.dtypes and a.nodata == b.nodata
                and a.colorinterp == b.colorinterp and a.mask_flag_enums == b.mask_flag_enums
                and a.width == b.width and a.height == b.height)
        moved = (abs((b.transform.c - a.transform.c) - dx) < 1e-6
                 and abs((b.transform.f - a.transform.f) - dy) < 1e-6
                 and b.transform.a == a.transform.a and b.transform.e == a.transform.e)
        if not same or not moved:
            raise SystemExit(f"{src}: the COG differs from fly's raster beyond the shift "
                             f"(count {a.count}/{b.count}, nodata {a.nodata}/{b.nodata}, "
                             f"colorinterp {a.colorinterp}/{b.colorinterp})")
        if not (a.read() == b.read()).all():
            raise SystemExit(f"{src}: pixel values changed in the COG write")


def convert(src: Path, dst: Path, meta: dict) -> str:
    """Write one frame's COG: "written", or "unchanged" when the bytes already match.

    A frame 02 reused across a fly bump (`meta["_reused"]`, from cog_meta()) carries
    the fly and pipeline that wrote its GeoTIFF, and is published under them. So its
    COG must come out byte for byte as it is: a COG that would change, or that is not
    there to compare, would be written by this run under an earlier run's label (#53).
    Such a frame replaces nothing and returns "refused"; main() names every one.
    """
    dx, dy = shift_of(meta)
    new = write_cog(src, dst, frame_tags(meta, src.stem), dx, dy)
    if dst.exists() and dst.read_bytes() == new:
        return "unchanged"
    if meta.get("_reused"):
        return "refused"
    dst.parent.mkdir(parents=True, exist_ok=True)
    tmp = dst.with_suffix(".tif.tmp")
    tmp.write_bytes(new)
    tmp.replace(dst)
    return "written"


def default_workers() -> int:
    """Cores less two, and no more than half the RAM at WORKER_BUDGET_BYTES each."""
    ram = os.sysconf("SC_PAGE_SIZE") * os.sysconf("SC_PHYS_PAGES")
    return max(1, min((os.cpu_count() or 2) - 2, int(0.5 * ram // WORKER_BUDGET_BYTES)))


def convert_all(jobs: list, workers: int) -> list[str]:
    """convert() each (src, dst, meta); the statuses, in job order.

    Any frame that fails ends the run with SystemExit naming it, in both modes, so
    no failure is ever counted as a write.
    """
    if workers <= 1:
        out = []
        for src, dst, meta in jobs:
            try:
                out.append(convert(src, dst, meta))
            except (Exception, SystemExit) as e:
                raise SystemExit(f"COG write failed for {src}: {e}") from e
        return out

    import cog_worker  # beside this file; on sys.path from the top of the module

    out: list = [None] * len(jobs)
    # At most 2 x workers outstanding, refilled as each completes: when a worker
    # dies, every pending future fails at once, and only a bounded outstanding set
    # says which frames were in flight.
    ex = ProcessPoolExecutor(max_workers=workers)
    try:
        todo = iter(enumerate(jobs))
        live: dict = {}

        def refill():
            while len(live) < 2 * workers:
                nxt = next(todo, None)
                if nxt is None:
                    return
                live[ex.submit(cog_worker.convert, *nxt[1])] = nxt[0]

        refill()
        while live:
            done, _ = wait(live, return_when=FIRST_COMPLETED)
            for f in done:
                i = live[f]
                try:
                    out[i] = f.result()
                except BrokenProcessPool:
                    flight = sorted(str(jobs[k][0]) for k in live.values())
                    raise SystemExit("A COG worker died (a crash or an out-of-memory kill) "
                                     "while writing one of: " + ", ".join(flight)) from None
                except (Exception, SystemExit) as e:
                    raise SystemExit(f"COG write failed for {jobs[i][0]}: {e}") from None
                del live[f]
            refill()
    except BaseException:
        ex.shutdown(wait=True, cancel_futures=True)
        raise
    ex.shutdown(wait=True)
    return out


def load_windows() -> dict:
    """stem -> the frame's window row, across every AOI."""
    cols = load_centroids(WINDOW_DIR)
    n = len(cols["airp_id"])
    for need in ("thumbnail_image_url", "in_window", *PROVENANCE_TAGS, *WINDOW_ONLY):
        if need not in cols:
            raise SystemExit(f"Window parquets carry no `{need}` column — re-run 01_fetch.R.")

    by_stem: dict = {}
    for i in range(n):
        url = cols["thumbnail_image_url"][i]
        # Roll neighbours outside a window are there only so fly_bearing() sees the
        # whole roll; a frame is described by a window it belongs to.
        if not url or cols.get("in_window", [True] * n)[i] is False:
            continue
        stem = url.rstrip("/").split("/")[-1].rsplit(".", 1)[0]
        row = {k: v[i] for k, v in cols.items()}
        prev = by_stem.get(stem)
        if prev is not None:
            # A frame in two AOIs' windows. The placement and rotation come from the
            # same tables, so they must agree; if they do not, one window is stale.
            # footprint_digest too: two AOIs that size a shared frame differently
            # would otherwise leave 03 vouching it against whichever sorts first.
            # Every field the COG is tagged with, too: the tags come from whichever
            # window sorts first, and a reused frame's COG must rewrite byte for byte (#53).
            for k in dict.fromkeys(["footprint_digest", *CATALOGUE_TAGS, *PROVENANCE_TAGS]):
                if fmt(prev.get(k)) != fmt(row.get(k)):
                    raise SystemExit(f"{stem}: two AOI windows disagree on {k} "
                                     f"({prev.get(k)!r} vs {row.get(k)!r}) — re-run 01_fetch.R "
                                     "for both AOIs. If their catalogue caches were fetched at "
                                     "different times, first delete both AOIs' centroid and "
                                     "neighbour caches (data/centroids/<id>.parquet, "
                                     "data/neighbours/<id>.parquet)")
            continue
        by_stem[stem] = row
    return by_stem


def run_constants(by_stem: dict) -> dict:
    seen = {k: {fmt(r.get(k)) for r in by_stem.values()} for k in RUN_CONSTANT}
    mixed = {k: v for k, v in seen.items() if len(v) != 1 or None in v}
    if mixed:
        raise SystemExit("Windows disagree on (or lack) run provenance: "
                         + "; ".join(f"{k}={sorted(map(str, v))}" for k, v in mixed.items())
                         + ". Re-run 01_fetch.R for every AOI with one fly and one commit.")
    consts = {k: next(iter(v)) for k, v in seen.items()}
    # The windows name the commit 01_fetch.R ran on. A COG written now must be
    # from that same code, or the items would name a commit that did not write it.
    now = current_pipeline_sha()
    if consts["pipeline_sha"] != now:
        raise SystemExit(f"Windows were built at {consts['pipeline_sha']} but the code is now "
                         f"{now}. Re-run 01_fetch.R and 02_georef.R for every AOI.")
    return consts


def current_pipeline_sha() -> str:
    """The same string aoi_provenance() records: both run scripts/pipeline_sha.sh."""
    import subprocess

    return subprocess.run(["bash", str(Path(__file__).parent / "pipeline_sha.sh")],
                          check=True, capture_output=True, text=True).stdout.strip()


def md5(path: Path) -> str:
    return hashlib.md5(path.read_bytes()).hexdigest()


def vouched(src: Path, meta: dict, manifest: dict) -> str | None:
    """None when the manifest says this GeoTIFF was written from this frame's current
    rotation, footprint and source JPG; otherwise why not.

    Not which fly or pipeline commit wrote it (#53): 02 reuses a GeoTIFF whose
    raster-shaping inputs are unchanged across a fly bump, and cog_meta() publishes
    it under the fly and pipeline its manifest row records.
    """
    row = manifest.get(str(src))
    if row is None:
        return "no manifest row (not written by 02_georef.R since the manifest began)"
    if str(row["airp_id"]) != str(meta.get("airp_id")):
        return f"manifest says airp_id {row['airp_id']}"
    if (row["rotation"] or None) != fmt(meta.get("rotation")):
        return f"written at rotation {row['rotation'] or 'NA'}, window says {fmt(meta.get('rotation'))}"
    src_jpg = Path(row["source"])
    if not src_jpg.exists() or md5(src_jpg) != row["source_md5"]:
        return f"source {src_jpg} is missing or changed since it was georeferenced"
    # The footprint: size, position and bearing in one digest. Without it, a
    # window rebuilt by 01 alone (a new DEM, a refreshed catalogue row) would label
    # the old raster with the new window's height_source and footprint_basis.
    if (row["footprint_digest"] or None) != fmt(meta.get("footprint_digest")):
        return "written on a different footprint than the window records"
    return None


def reuse_refused(row: dict, consts: dict, checked: set) -> str | None:
    """None when a GeoTIFF written by another fly or commit may be published as reused;
    otherwise why not. 02's own two rules, applied again here, because 03 is the last
    gate before bytes and labels are published and 02 may not have run for every AOI
    since the bump (#53):
    - written by another fly: only for a pair georef_reuse-check.R passed;
    - written from a dirty tree: only by that same tree, as no commit names its code.
    """
    if row["fly_sha"] != consts["fly_sha"] and (row["fly_sha"], consts["fly_sha"]) not in checked:
        return (f"written by fly {row['fly_sha']}, and no georef_reuse-check.R pass is recorded "
                f"for {row['fly_sha']} -> {consts['fly_sha']}; run it, then 02_georef.R")
    if row["pipeline_sha"] != consts["pipeline_sha"] and "-dirty-" in row["pipeline_sha"]:
        return (f"written from an uncommitted tree ({row['pipeline_sha']}); re-run 02_georef.R, "
                "which regenerates it")
    return None


def cog_meta(window_row: dict, manifest_row: dict | None, consts: dict, where: str) -> dict:
    """What 03 tags and places a frame from: its window row, with the fly and pipeline
    that wrote its GeoTIFF (its manifest row) in place of this run's, and `_reused`
    True when those differ from the run's (`consts`), i.e. 02 reused it (#53)."""
    meta = with_provenance(window_row, manifest_row, where)
    meta["_reused"] = any(fmt(meta[k]) != fmt(consts[k]) for k in PROVENANCE)
    return meta


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--check-determinism", action="store_true",
                    help="write the first frame twice and refuse if the bytes differ")
    ap.add_argument("--workers", type=int, default=None,
                    help="processes writing COGs (default: cores less two, capped by "
                         "memory); 1 writes serially in this process")
    args = ap.parse_args()

    by_stem = load_windows()
    consts = run_constants(by_stem)
    print("Run provenance: " + ", ".join(f"{k}={v}" for k, v in consts.items()))

    sources = sorted(GEOREF_DIR.glob("**/*.tif"))
    print(f"{len(sources)} georeferenced TIFFs found")
    if not sources:
        raise SystemExit(f"No GeoTIFFs under {GEOREF_DIR} — run 02_georef.R first.")

    # Refuse, don't skip, anything the ledgers and the manifest do not vouch for:
    # a skipped stale GeoTIFF is invisible, and a converted one ships with a label
    # that describes a different raster.
    selected = selected_ids(LEDGER_DIR)
    # The environment and the manifest's sha256 for the stamp (#52), taken once, beside
    # the manifest read this run vouches against and before the first write.
    env = cog_env()
    manifest = load_manifest()
    checked = load_reuse_checked()
    stale = []
    for src in sources:
        meta = by_stem.get(src.stem)
        if meta is None:
            continue  # reported below as unmatched
        if str(meta["airp_id"]) not in selected:
            stale.append(f"{src}: frame {meta['airp_id']} is not selected in any ledger")
            continue
        why = vouched(src, meta, manifest) or reuse_refused(manifest[str(src)], consts, checked)
        if why:
            stale.append(f"{src}: {why}")
    if stale:
        for line in stale[:10]:
            print(f"  stale: {line}")
        raise SystemExit(f"{len(stale)} GeoTIFF(s) are not vouched for by the current ledgers "
                         "and manifest. Re-run 02_georef.R for their AOI, or remove them.")

    # And the other direction: a COG with no GeoTIFF behind it is left from a
    # frame 02 deleted as stale and did not rewrite.
    expected = {STAC_DIR / s.relative_to(GEOREF_DIR) for s in sources}
    orphans = [c for c in sorted(STAC_DIR.glob("**/*.tif")) if c not in expected]
    if orphans:
        for c in orphans[:10]:
            print(f"  orphan COG: {c}")
        raise SystemExit(f"{len(orphans)} COG(s) have no GeoTIFF behind them — remove them.")

    jobs = []
    unmatched = []
    for src in sources:
        meta = by_stem.get(src.stem)
        if meta is None:
            unmatched.append(src)
            continue
        jobs.append((src, STAC_DIR / src.relative_to(GEOREF_DIR),
                     cog_meta(meta, manifest.get(str(src)), consts, str(src))))

    # The Python environment the COGs on disk were written under, and the manifest they
    # were vouched against (#52), which 05 names in every receipt. A stamp of another is
    # dropped: from then on the tree holds COGs from more than one, until this run
    # finishes and stamps its own.
    drop_stale_cog_env(env)

    if args.check_determinism and jobs:
        src, dst, meta = jobs[0]
        dx, dy = shift_of(meta)
        new = write_cog(src, dst, frame_tags(meta, src.stem), dx, dy)
        again = write_cog(src, dst, frame_tags(meta, src.stem), dx, dy)
        if again != new:
            raise SystemExit(f"{src}: two writes of the same input differ — "
                             "a checksum over these COGs would churn on every run")
        print(f"Deterministic: {src.name} wrote identical bytes twice "
              f"(sha256 {hashlib.sha256(new).hexdigest()[:16]})")
        return 0

    workers = args.workers if args.workers is not None else default_workers()
    if workers < 1:
        raise SystemExit(f"--workers {workers}: at least 1")
    reused = sum(1 for _, _, m in jobs if m["_reused"])
    print(f"Writing {len(jobs)} COGs on {workers} worker(s); {reused} reused from an "
          "earlier fly or pipeline, which must come out unchanged", flush=True)
    statuses = convert_all(jobs, workers)
    written, unchanged = statuses.count("written"), statuses.count("unchanged")
    refused = [src for (src, _, _), st in zip(jobs, statuses) if st == "refused"]
    if refused:
        for src in refused[:20]:
            print(f"  refused: {src}")
        raise SystemExit(
            f"{len(refused)} reused GeoTIFF(s) would change their COG, or have none to compare "
            f"({written} written, {unchanged} unchanged). Each was written by an earlier fly or "
            "pipeline and would be published under that label, so none was replaced. Delete "
            "them and re-run 02_georef.R for their AOI, which regenerates them under this "
            "run's fly. Every one: " + " ".join(str(s) for s in refused))

    # A GeoTIFF with no window row would ship untagged and unplaced, so it is an
    # error rather than a skip. The usual cause is a GeoTIFF left from an AOI
    # whose window has not been rebuilt.
    if unmatched:
        for p in unmatched[:10]:
            print(f"  no window row: {p}")
        raise SystemExit(f"{len(unmatched)} GeoTIFF(s) have no window row — "
                         "re-run 01_fetch.R for their AOI, or remove the stale files.")

    print(f"{written} COGs written, {unchanged} unchanged")
    # Every COG on disk was written or rewritten byte for byte under this environment.
    stamp_cog_env(env)
    print("Environment stamped for 05's receipts (data/cog_env.json)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
