"""05_stac_register.py — generate STAC items and merge them into the collection.

Usage:
    uv run python scripts/05_stac_register.py
    ... --out /tmp/dry            # dry run: write elsewhere, touch nothing live
    ... --no-merge                # rebuild from local COGs only (see WARNING)

Merging, not replacing
----------------------
This script used to compute `collection.json` purely from the COGs on the
machine that ran it. That is safe only while one machine holds every COG ever
published. It does not: `data/` is gitignored, the 9,741 Neexdzii Kwa items
live on S3, and a run over a new AOI would have emitted a collection describing
that AOI alone — dropping every existing item link and shrinking the extent to
the new region. Issue #16 requires the opposite: extend coverage, never replace.

So the published collection is fetched and treated as the base. New items are
merged into it by href, and the extent is recomputed over the union. Running
twice is idempotent.

The one way out is `data-raw/withdrawn_roll.csv` (#94): the published frames of a roll
listed there lose their link, and their ids are written to `withdrawn_ids.txt` for
`stacs remove`. Any other published link missing from the result is still a refusal.
Their objects stay in the bucket.

`--no-merge` restores the old replace-everything behaviour. It is correct only
for a full rebuild from a complete local tree, and it will discard published
item links otherwise.
"""

import argparse
import json
import os
import re
import shutil
import sys
import urllib.error
import urllib.request
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import quote, unquote

import pystac
import rasterio
from rasterio.warp import transform_bounds
from shapely.geometry import box, mapping

sys.path.insert(0, str(Path(__file__).parent))
from airphoto_props import (  # noqa: E402
    CATALOGUE_PROPERTY_FIELDS,
    FILE_EXTENSION,
    METADATA_ASSET_FIELDS,
    PROCESSING_EXTENSION,
    PROJECTION_EXTENSION,
    build_properties,
    catalogue_assets,
    catalogue_properties,
    file_meta,
    georef_metadata,
)
from stac_validate import check_item  # noqa: E402
from stacs import receipt as stacs_receipt  # noqa: E402
from airphoto_receipt import (  # noqa: E402
    RECEIPT_ASSET,
    RECEIPT_DIR,
    ReceiptRefused,
    apply_stac_fields,
    build_receipt,
    cog_tags,
    pipeline_commit,
    receipt_rel,
    require_cog_env,
)
from centroids import (  # noqa: E402
    georef_path_for,
    load_centroids,
    load_manifest,
    selected_ids,
    with_provenance,
)

# --- Config ---------------------------------------------------------------

# What each catalogue row must carry into build_items(). The property and asset
# columns are taken from airphoto_props rather than restated here: a second copy
# of that list is one fact derived twice, and the two part company the first time
# a field is added to only one of them. Everything below the first line is what
# THIS script needs and airphoto_props does not — geometry, the datetime, and the
# title.
CENTROID_FIELDS = (
    *CATALOGUE_PROPERTY_FIELDS,
    *METADATA_ASSET_FIELDS.values(),
    "georef_metadata_ind",
    "airp_id", "photo_year", "photo_date", "longitude", "latitude",
)

BUCKET = "stac-airphoto-bc"
S3_REGION = "us-west-2"
COLLECTION_ID = "stac-airphoto-bc"
# The asset every item carries. stacs.toml requires it (#42); tests pin the two.
ASSET_THUMBNAIL = "thumbnail"
STAC_DIR = Path("data/stac")
CACHE_DIR = Path("data/centroids")
WINDOW_DIR = Path("data/window")
LEDGER_DIR = Path("data/select")
WITHDRAWN = Path("data-raw/withdrawn_roll.csv")

S3_BASE = f"https://{BUCKET}.s3.{S3_REGION}.amazonaws.com"


def s3_href(rel_path: str) -> str:
    """Public S3 URL for a path relative to data/stac/.

    The path is percent-encoded at construction. Lenient clients accept a raw
    space and strict ones do not, so an unencoded href works until the day a
    consumer changes and then every fetch fails at once.
    """
    return f"{S3_BASE}/{quote(str(rel_path))}"


def fetch_published_collection(url: str):
    """The live collection. Raises rather than returning None if it cannot be read.

    The bucket grants s3:GetObject but not s3:ListBucket, so S3 answers **403**,
    not 404, for a key that does not exist — a missing collection and a
    permissions failure are indistinguishable from here. Treating either as
    "no collection yet" would silently take the replace-everything path against
    a bucket holding 9,741 published items, so neither is handled: a first run
    against an empty bucket passes --no-merge explicitly.
    """
    try:
        with urllib.request.urlopen(url, timeout=60) as resp:
            data = json.load(resp)
        # Validate the SHAPE, not the truthiness. main() gates the merge and
        # every assertion on `if published:`, so a 200 whose body is null, {},
        # [] or false would arrive as falsy, leave old_links empty, and take the
        # replace-everything path with rc=0 and no assertion able to fire —
        # --no-merge behaviour reached without --no-merge, against a bucket
        # holding thousands of published items.
        if not isinstance(data, dict) or "extent" not in data or "links" not in data:
            raise SystemExit(
                f"{url} returned 200 but not a STAC collection "
                f"(got {type(data).__name__}). Refusing to treat that as "
                "'no collection yet' — pass --no-merge if the bucket is really empty."
            )
        return data
    except urllib.error.HTTPError as exc:
        raise SystemExit(
            f"Could not read the published collection at {url} (HTTP {exc.code}).\n"
            "This bucket returns 403 for both a missing key and a denied one, so "
            "this is NOT treated as 'no collection yet'.\n"
            "If the bucket really is empty, re-run with --no-merge."
        ) from exc


def load_build_meta(window_dir: Path) -> dict:
    """airp_id -> the window row 01_fetch.R wrote: footprint, rotation, placement
    and run provenance, as `build_properties()` expects.

    Read from the windows rather than the selected sets because the window is
    what 03_cog.py placed and tagged from, so the item and the raster it points
    at are stamped from one source.
    """
    import pyarrow.parquet as pq

    meta = {}
    for path in sorted(window_dir.glob("*.parquet")):
        table = pq.read_table(path).to_pylist()
        for row in table:
            if row.get("in_window") is False:
                continue  # a roll neighbour, sized only for its neighbours' bearings
            meta.setdefault(row["airp_id"], row)
    return meta


def build_items(centroids: dict, build_by_id: dict, stac_dir: Path,
                manifest: dict) -> tuple[list, dict]:
    """One STAC item per thumbnail COG on disk, and its receipt.

    `processing:software` and `processing:version` name the fly and pipeline that
    wrote the raster, from its georef manifest row (`manifest`), as 03_cog.py tags
    it: a frame 02 reused across a fly bump keeps the ones it was written with (#53).

    Returns the items and, by item id, `(receipt, part)`: the receipt before
    `stacs.receipt.write` computes its ids (#52), and the COG's href relative to the
    item, which keys the receipt's part. main() writes the receipts and merges their
    fields into the items.
    """
    meta_by_id = {}
    url_to_id = {}
    id_to_url = {}
    n = len(centroids["airp_id"])

    for i in range(n):
        aid = centroids["airp_id"][i]
        meta_by_id[aid] = {k: centroids.get(k, [None] * n)[i]
                           for k in CENTROID_FIELDS}
        url = centroids.get("thumbnail_image_url", [None] * n)[i]
        if url:
            stem = url.rstrip("/").split("/")[-1].rsplit(".", 1)[0]
            url_to_id[stem] = aid
            id_to_url[aid] = url

    thumb_cogs = sorted(stac_dir.glob("thumbs/**/*.tif"))
    scan_cogs = sorted(stac_dir.glob("scans/**/*.tif"))
    print(f"Found {len(thumb_cogs)} thumbnail COGs, {len(scan_cogs)} scan COGs")

    items = []
    receipts = {}
    refused = []
    pipeline_full = {}
    # The Python environment 03 last wrote every COG under, refused unless it is this
    # one (#52): a receipt names the software that wrote its bytes.
    env = require_cog_env()
    unmatched = 0
    unrecognised_georef = []
    missing_build = []
    no_writer = []
    not_selected = []
    selected = selected_ids(LEDGER_DIR)

    for cog_path in thumb_cogs:
        stem = cog_path.stem
        airp_id = url_to_id.get(stem) or url_to_id.get(stem.replace("_thumb", ""))
        if airp_id is None:
            unmatched += 1
            continue

        meta = meta_by_id.get(airp_id)
        if meta is None:
            unmatched += 1
            continue

        with rasterio.open(cog_path) as ds:
            native_bounds = ds.bounds
            native_crs = ds.crs
            width, height = ds.width, ds.height
            transform = list(ds.transform)[:6]
            wgs84_bounds = transform_bounds(native_crs, "EPSG:4326", *native_bounds)

        dt = None
        if meta["photo_date"]:
            try:
                dt = datetime.fromisoformat(str(meta["photo_date"]))
                if dt.tzinfo is None:
                    dt = dt.replace(tzinfo=timezone.utc)
            except (ValueError, TypeError):
                pass
        if dt is None and meta["photo_year"]:
            dt = datetime(int(meta["photo_year"]), 1, 1, tzinfo=timezone.utc)

        rel = cog_path.relative_to(stac_dir)
        assets = {
            ASSET_THUMBNAIL: pystac.Asset(
                href=s3_href(rel),
                media_type=pystac.MediaType.COG,
                roles=["data", "thumbnail"],
                # Hashed here, after 03_cog.py's single write, so the checksum
                # describes the object the sync will upload (#30).
                extra_fields=file_meta(cog_path),
            )
        }
        scan_match = list(stac_dir.glob(
            f"scans/**/{cog_path.stem.replace('_thumb', '')}.tif"))
        if scan_match:
            assets["visual"] = pystac.Asset(
                href=s3_href(scan_match[0].relative_to(stac_dir)),
                media_type=pystac.MediaType.COG,
                roles=["data", "visual"],
            )

        for key, asset in catalogue_assets(meta).items():
            assets[key] = pystac.Asset(
                href=asset["href"],
                title=asset.get("title"),
                media_type=asset.get("type"),
                roles=asset["roles"],
            )

        properties = {
            "proj:epsg": native_crs.to_epsg(),
            "proj:bbox": list(native_bounds),
            "proj:shape": [height, width],
            "proj:transform": transform,
        }
        properties.update(catalogue_properties(meta))

        # Neither Y nor N. Counted and reported rather than aborted: the column
        # was Y/N on every row measured, so a third value is upstream drift over
        # one frame, not a reason to drop a run. The property is simply absent,
        # which the collection-wide validator then refuses.
        if georef_metadata(meta.get("georef_metadata_ind")) is None:
            unrecognised_georef.append(
                (airp_id, meta.get("georef_metadata_ind")))

        if str(airp_id) not in selected:
            # A COG for a frame no ledger selects is left from an earlier run; its
            # window row would stamp it with this run's provenance regardless.
            not_selected.append(airp_id)
            continue
        build = build_by_id.get(airp_id)
        if build is None:
            # A COG with no window row was not placed or tagged by this pipeline's
            # current stages; publishing it would ship an item with no provenance.
            missing_build.append(airp_id)
            continue
        row = manifest.get(georef_path_for(cog_path, stac_dir))
        try:
            build = with_provenance(build, row, str(cog_path))
        except SystemExit as e:
            no_writer.append(str(e))
            continue
        properties.update(build_properties(build))
        # processing:datetime is the receipt's (#52): its context.time, the COG's mtime,
        # which 03_cog.py only moves when the bytes change. Not "now" — that would
        # rewrite every item JSON on every run and date an unchanged raster to the day
        # it was re-registered.
        part = quote(str(rel))
        thumb = assets[ASSET_THUMBNAIL].extra_fields
        try:
            receipt = build_receipt(
                airp_id=airp_id, row=row, tags=cog_tags(build, cog_path.stem),
                cog_path=cog_path, part=part,
                part_sha256=thumb["file:checksum"][4:], part_bytes=thumb["file:size"],
                thumb_url=id_to_url.get(airp_id),
                pipeline_full=pipeline_commit(row["pipeline_sha"], pipeline_full), env=env)
        except ReceiptRefused as e:
            refused.append(str(e))
            continue

        roll = meta.get("film_roll", "")
        frame = meta.get("frame_number", "")
        roll_frame = f"{roll}_{frame}" if roll and frame else stem
        date_str = str(meta["photo_date"]) if meta["photo_date"] \
            else str(meta.get("photo_year", ""))
        properties["title"] = f"{airp_id} — {roll_frame} — {date_str}"

        item = pystac.Item(
            id=str(airp_id),
            geometry=mapping(box(*wgs84_bounds)),
            bbox=list(wgs84_bounds),
            datetime=dt,
            properties=properties,
            assets=assets,
            stac_extensions=[
                PROJECTION_EXTENSION,
                FILE_EXTENSION,
                PROCESSING_EXTENSION,
            ],
        )
        item.collection_id = COLLECTION_ID
        item.add_link(pystac.Link(
            rel="collection",
            target=s3_href("collection.json"),
            media_type="application/json",
        ))
        items.append(item)
        receipts[item.id] = (receipt, part)

    if not_selected:
        raise SystemExit(f"{len(not_selected)} COG(s) are for frames no ledger selects, e.g. "
                         f"{not_selected[:5]} — left from an earlier run; remove them.")
    if missing_build:
        raise SystemExit(f"{len(missing_build)} COG(s) have no window row, e.g. "
                         f"{missing_build[:5]} — re-run 01_fetch.R for their AOI.")
    if no_writer:
        raise SystemExit(f"{len(no_writer)} COG(s) have no usable georef manifest row, e.g. "
                         + "; ".join(no_writer[:3]))
    if refused:
        raise SystemExit(f"{len(refused)} COG(s) cannot carry a provenance receipt, e.g. "
                         + "; ".join(refused[:3]))
    if unmatched:
        print(f"  WARN: {unmatched} COGs had no metadata match and were skipped")
    if unrecognised_georef:
        print(f"  WARN: {len(unrecognised_georef)} item(s) carry a "
              f"georef_metadata_ind that is neither Y nor N, so "
              f"airphoto:georef_metadata is absent on them:")
        for aid, val in unrecognised_georef[:10]:
            print(f"    {aid}: {val!r}")
        if len(unrecognised_georef) > 10:
            print(f"    ... and {len(unrecognised_georef) - 10} more")
    return items, receipts


def write_receipts(items: list, receipts: dict, staging: Path) -> None:
    """Write each item's receipt into `staging` and merge its fields into the item.

    The receipt's own sha256 goes on the item's `receipt` asset, and only the write can
    compute it, so receipts are written before the checks, but to a staging directory
    outside `--out`: main() promotes them with the items once every check has passed.
    """
    shutil.rmtree(staging, ignore_errors=True)
    staging.mkdir(parents=True)
    for item in items:
        receipt, part = receipts[item.id]
        path = staging / f"{item.id}.json"
        digest = stacs_receipt.write(receipt, path)
        fields = stacs_receipt.stac_fields(
            stacs_receipt.read(path), assets={ASSET_THUMBNAIL: part},
            receipt_asset=RECEIPT_ASSET, receipt_sha256=digest)
        # The receipt keeps `processing:software` as it was: a difference would be a
        # change to what every published item says wrote it, made by accident.
        before = item.properties.get("processing:software")
        if fields["properties"].get("processing:software") != before:
            raise SystemExit(f"{item.id}: the receipt gives processing:software "
                             f"{fields['properties'].get('processing:software')!r}, "
                             f"the build {before!r}.")
        apply_stac_fields(item, fields, s3_href(receipt_rel(item.id)))


def link_id(href: str) -> str:
    """Item id from a link href, so dedupe survives an href-format change.

    Deduping on the raw string would add a second link for the same item the next time
    the shape of `s3_href` moves, as it did when quote() was added, and a set-based
    duplicate check cannot see it.
    """
    return unquote(href.rstrip("/").split("/")[-1]).rsplit(".", 1)[0]


def load_withdrawn_rolls(path: Path = WITHDRAWN) -> list[str]:
    """Film rolls taken out of the collection until they are placed (#94).

    The file `aoi_withdrawn_rolls()` (scripts/aoi.R) reads, by which 01 withholds their
    frames, by the same pattern over each whole line: a list one of them reads, the other
    reads the same.
    """
    if not Path(path).exists():
        raise SystemExit(f"Withdrawn-roll list not found: {path}")
    # Bytes R reads as they are; a character that is not UTF-8 is no roll in either. The
    # byte order mark Excel writes is dropped, as it is there.
    text = Path(path).read_text(encoding="utf-8", errors="surrogateescape")
    lines = [line for line in text.removeprefix("\ufeff").split("\n") if not re.match(r"#|[ \t]*\Z", line)]
    if not lines or lines[0].replace('"', "") != "film_roll,reason,issue,date":
        raise SystemExit(f"{path} does not start with the header film_roll,reason,issue,date")
    field = r'("([^"]|"")*"|[^",#]*)'
    rows = [re.fullmatch(rf'("?)([a-z]+[0-9]+)\1(,{field}){{3}}', line) for line in lines[1:]]
    odd = [line for line, m in zip(lines[1:], rows) if m is None]
    if odd:
        raise SystemExit(f"{path}: {len(odd)} line(s) are not a roll, a reason, an issue "
                         f"and a date, e.g. {odd[0]!r}")
    rolls = [m[2] for m in rows]
    twice = sorted(r for r, n in Counter(rolls).items() if n > 1)
    if twice:
        raise SystemExit(f"{path}: listed twice: {', '.join(twice)}")
    return rolls


def withdrawn_frames(rolls: list[str], build_by_id: dict, selected: set) -> dict[str, str]:
    """airp_id -> roll, for every frame of the withdrawn rolls in a window.

    From the windows, which hold a frame's roll whether or not it is selected. Refused:
    a listed roll no window holds (a misspelling would withdraw nothing and say so
    nowhere), and a frame a ledger selects (the list changed after 01 ran, so 03 may
    have built it).
    """
    frames = {str(i): row.get("film_roll") for i, row in build_by_id.items()
              if row.get("film_roll") in set(rolls)}
    absent = sorted(set(rolls) - set(frames.values()))
    if absent:
        raise SystemExit(f"{WITHDRAWN} lists roll(s) no window holds: {', '.join(absent)}")
    kept = sorted(set(frames) & set(selected))
    if kept:
        raise SystemExit(f"{len(kept)} frame(s) of withdrawn rolls are frames a ledger does "
                         f"still select, e.g. {kept[:5]}. Re-run 01_fetch.R for every AOI.")
    return frames


def merge_links(old_links, new_links, withdrawn) -> tuple[list[str], list[str]]:
    """(every item link of the merged collection, the published ids withdrawn from it).

    New items win where an id appears in both, so a regenerated item replaces its
    published link rather than sitting beside it.
    """
    old = {link_id(h): h for h in sorted(old_links)}
    gone = sorted(set(old) & set(withdrawn))
    by_id = {k: h for k, h in old.items() if k not in withdrawn}
    by_id.update({link_id(h): h for h in sorted(new_links)})
    return sorted(by_id.values()), gone


def bbox_union(a, b):
    return [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3])]


def bbox_contains(outer, inner, tol=1e-9):
    return (outer[0] <= inner[0] + tol and outer[1] <= inner[1] + tol
            and outer[2] >= inner[2] - tol and outer[3] >= inner[3] - tol)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--out", default=str(STAC_DIR),
                    help="output directory (default data/stac)")
    ap.add_argument("--no-merge", action="store_true",
                    help="rebuild from local COGs only; discards published links")
    ap.add_argument("--require-all-published", action="store_true",
                    help="a full rebuild (#23): fail unless every published item, "
                         "but a withdrawn roll's (#94), was rebuilt locally, so none keeps "
                         "its old item by default")
    args = ap.parse_args()

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)

    centroids = load_centroids(CACHE_DIR)
    build_by_id = load_build_meta(WINDOW_DIR)
    manifest = load_manifest()
    withdrawn = withdrawn_frames(load_withdrawn_rolls(), build_by_id,
                                 selected_ids(LEDGER_DIR))
    items, receipts = build_items(centroids, build_by_id, STAC_DIR, manifest)
    print(f"Generated {len(items)} STAC items from local COGs")

    if not items:
        print("No items built — nothing to write")
        return 1

    staging = out_dir.parent / f".{out_dir.name}.receipts-staging"
    write_receipts(items, receipts, staging)
    print(f"Wrote {len(items)} receipts to {staging}")

    new_bbox = [
        min(i.bbox[0] for i in items), min(i.bbox[1] for i in items),
        max(i.bbox[2] for i in items), max(i.bbox[3] for i in items),
    ]
    new_dts = [i.datetime for i in items if i.datetime]
    new_interval = [min(new_dts), max(new_dts)]

    # --- Merge with the published collection --------------------------------

    published = None if args.no_merge else fetch_published_collection(
        f"{S3_BASE}/collection.json")

    new_links = {s3_href(f"{i.id}.json") for i in items}
    old_links, old_bbox, old_interval = set(), None, None

    if published:
        old_links = {l["href"] for l in published.get("links", [])
                     if l.get("rel") == "item"}
        old_bbox = published["extent"]["spatial"]["bbox"][0]
        old_interval = published["extent"]["temporal"]["interval"][0]
        print(f"Published collection carries {len(old_links)} item links")

    all_links, gone = merge_links(old_links, new_links, withdrawn)
    if gone:
        by_roll = Counter(withdrawn[i] for i in gone)
        print(f"Withdrawn: {len(gone)} published item(s) lose their link: "
              + ", ".join(f"{r} {n}" for r, n in sorted(by_roll.items())))

    # Overall extent only — no per-region sub-extents.
    #
    # STAC 1.1 allows bbox[1:] as sub-extents, and listing the two regions
    # separately reads better than one 600 km box that is empty through the
    # middle. It was tried and removed, because this script cannot produce
    # honest ones: `new_bbox` is the union over the WHOLE global data/stac tree,
    # not the AOI just processed, so after three AOIs the appended "region" was
    # itself a box spanning se_c to se_b with nothing in between — the very
    # thing it was meant to avoid — and the list grew by one entry per run.
    # Doing it properly means grouping items by AOI through the ledgers and
    # keying sub-extents so a re-run replaces rather than appends. Worth doing;
    # not worth guessing at. A correct overall extent beats a decorative list.
    overall_bbox = bbox_union(old_bbox, new_bbox) if old_bbox else new_bbox
    bboxes = [overall_bbox]

    def parse_dt(s):
        """Parse a STAC timestamp as timezone-aware.

        A naive published timestamp compared against the tz-aware datetimes
        pystac produces raises "can't compare offset-naive and offset-aware".
        """
        if not s:
            return None
        dt = datetime.fromisoformat(str(s).replace("Z", "+00:00"))
        return dt if dt.tzinfo else dt.replace(tzinfo=timezone.utc)

    # A published temporal extent may legitimately be open-ended: [start, null]
    # and [null, end] are both valid STAC. An earlier version required BOTH ends
    # to be present and fell through to "use the new items' range" otherwise —
    # which silently replaced a 1968-2019 published extent with a single AOI's
    # few years. Each end is merged independently, and an open end stays open,
    # because null means unbounded and unbounded already contains everything.
    old_start = parse_dt(old_interval[0]) if old_interval else None
    old_end = parse_dt(old_interval[1]) if old_interval else None
    open_start = bool(old_interval) and old_interval[0] is None
    open_end = bool(old_interval) and old_interval[1] is None

    merged_start = None if open_start else (
        min(old_start, new_interval[0]) if old_start else new_interval[0])
    merged_end = None if open_end else (
        max(old_end, new_interval[1]) if old_end else new_interval[1])

    overall_interval = [merged_start, merged_end]
    intervals = [overall_interval]

    collection = pystac.Collection(
        id=COLLECTION_ID,
        title="Historical Aerial Photographs of British Columbia",
        description=(
            "Georeferenced thumbnails of historical aerial photographs of "
            "British Columbia."
        ),
        extent=pystac.Extent(
            spatial=pystac.SpatialExtent(bboxes=bboxes),
            temporal=pystac.TemporalExtent(intervals=intervals),
        ),
        license="proprietary",
    )
    for href in all_links:
        collection.add_link(pystac.Link(
            rel="item", target=href, media_type="application/json"))

    # Write to a temp file and promote only once every check has passed. A
    # collection written before its checks is a poisoned artifact: a later bare
    # `Rscript scripts/04_s3_upload.R` would sync it over the published one.
    collection_path = out_dir / "collection.json"
    collection_tmp = out_dir / "collection.json.tmp"
    collection_tmp.write_text(json.dumps(collection.to_dict(), indent=2))

    # --- Assertions: nothing published is lost but what was withdrawn -------
    # Read the file back rather than re-checking the expressions that produced
    # it. Asserting `bbox_contains(overall_bbox, old_bbox)` when overall_bbox is
    # *defined* as their union is a check that cannot fail — it tests the value
    # just computed, not the artifact about to be published. These read the
    # written JSON, so a serialisation bug or a later refactor is caught too.

    written = json.loads(collection_tmp.read_text())
    written_item_links = [l["href"] for l in written.get("links", [])
                          if l.get("rel") == "item"]
    written_bbox = written["extent"]["spatial"]["bbox"][0]
    written_interval = written["extent"]["temporal"]["interval"][0]

    failures = []
    if published:
        # Compare by ITEM ID, matching how the merge dedupes. Comparing raw
        # href strings here while the merge keys by id makes the two disagree:
        # a published href in an equivalent-but-different form is correctly
        # replaced by the merge and then reported missing by the assertion,
        # hard-failing every run — the one case link_id() exists for.
        written_ids = {link_id(h) for h in written_item_links}
        missing = {link_id(h) for h in old_links} - written_ids - set(withdrawn)
        if missing:
            failures.append(
                f"{len(missing)} published items absent from the written "
                f"collection")
        left = written_ids & set(withdrawn)
        if left:
            failures.append(f"{len(left)} withdrawn item(s) still linked by the written "
                            f"collection")
        if not bbox_contains(written_bbox, old_bbox):
            failures.append(
                f"written bbox {written_bbox} does not contain published "
                f"{old_bbox}")
        # Each end independently: an open published end must stay open, and a
        # closed one must not be narrowed. Not gated on both ends existing —
        # that gate is what let an open interval through unchecked.
        w0, w1 = parse_dt(written_interval[0]), parse_dt(written_interval[1])
        if open_start and w0 is not None:
            failures.append("written interval closed a published open start")
        if old_start and (w0 is None or w0 > old_start):
            failures.append("written interval starts after the published one")
        if open_end and w1 is not None:
            failures.append("written interval closed a published open end")
        if old_end and (w1 is None or w1 < old_end):
            failures.append("written interval ends before the published one")
    # No duplicate-link check: the merge builds links from a dict keyed by
    # link_id(), so values are unique by construction and reading the file back
    # cannot change that. An assertion that no input can fail is decoration.
    if len(written_item_links) < len(old_links) - len(gone):
        failures.append(
            f"written collection has {len(written_item_links)} item links, "
            f"fewer than the {len(old_links)} already published less the "
            f"{len(gone)} withdrawn")

    print(f"\nItem links: {len(old_links)} published + {len(new_links)} local "
          f"-> {len(written_item_links)} written")
    print(f"Overall bbox: {written_bbox}")

    # --- Validate -----------------------------------------------------------

    errors = sum(1 for item in items if not _valid(item))
    if not _valid(collection):
        errors += 1
    # The #30 checks — checksum against the bytes on disk, the named provenance
    # set, the closed vocabularies, COG layout — on every item about to be
    # written. stac_validate.py runs the same function again before the sync.
    for item in items:
        for problem in check_item(item.to_dict(), STAC_DIR, manifest,
                                  receipt_path=staging / f"{item.id}.json"):
            print(f"  FAIL: {item.id} — {problem}")
            errors += 1

    # Published items this run did not rebuild keep their old item JSON on S3.
    # Counted, so a rebuild that silently misses part of the collection is seen.
    if published:
        stale = sorted({link_id(h) for h in old_links} - {i.id for i in items}
                       - set(withdrawn))
        print(f"Published items not rebuilt by this run: {len(stale)}")
        if args.require_all_published and stale:
            # The merge would keep their old links, so the old item and COG would
            # stay live beside the rebuild with nothing saying so.
            stale_path = out_dir / "not_rebuilt.txt"
            stale_path.write_text("\n".join(stale) + "\n")
            failures.append(f"{len(stale)} published item(s) were not rebuilt "
                            f"(listed in {stale_path})")

    if failures:
        for f in failures:
            print(f"  MERGE ASSERTION FAILED: {f}")
        collection_tmp.unlink(missing_ok=True)
        shutil.rmtree(staging, ignore_errors=True)
        return 1
    if errors:
        print(f"VALIDATION FAILED: {errors} error(s)")
        collection_tmp.unlink(missing_ok=True)
        shutil.rmtree(staging, ignore_errors=True)
        return 1

    # Only now write anything durable. Item JSONs used to be written before the
    # checks, so a failed run left a directory the next bare `04_s3_upload.R`
    # would sync — collection.json was moved behind a temp file for exactly that
    # reason and the items were left in front of it. Receipts first, so no item is
    # ever on disk linking a receipt that is not.
    receipt_dir = out_dir / RECEIPT_DIR
    receipt_dir.mkdir(exist_ok=True)
    for item in items:
        os.replace(staging / f"{item.id}.json", receipt_dir / f"{item.id}.json")
    staging.rmdir()
    for item in items:
        (out_dir / f"{item.id}.json").write_text(
            json.dumps(item.to_dict(), indent=2))
    collection_tmp.replace(collection_path)
    if gone:
        # For `stacs remove`, after the sync. Kept by a later run that withdraws nothing:
        # by then the published collection no longer links them, and the API may.
        gone_path = out_dir / "withdrawn_ids.txt"
        gone_path.write_text("\n".join(gone) + "\n")
        print(f"Withdrawn ids written to {gone_path}")
    print(f"{len(items)} items + collection valid; merge assertions passed")
    print(f"Collection written to {collection_path}")
    return 0


def _valid(obj) -> bool:
    try:
        obj.validate()
        return True
    except Exception as exc:  # noqa: BLE001 — report and count, don't abort
        print(f"  FAIL: {getattr(obj, 'id', obj)} — {exc}")
        return False


if __name__ == "__main__":
    sys.exit(main())
