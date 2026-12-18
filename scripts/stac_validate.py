"""stac_validate.py — check every local item against its COG before a sync (#30).

Usage:
    uv run python scripts/stac_validate.py

Run by 04_s3_upload.R before anything is uploaded, and its `check_item()` by
05_stac_register.py before anything is written. Exits non-zero on any problem.

Per item whose thumbnail COG is on this machine:
  - `file:checksum` recomputed from the bytes on disk, and `file:size`
  - the file extension declared, and every property and asset-field prefix in
    `FIELD_PREFIXES` with its schema listed in `stac_extensions` (#47), so an
    `nge:` key or any other stray prefix is refused
  - the build properties every item carries, as a NAMED set: a check that
    compares items with one another cannot see a key missing from all of them
  - the rotation keys on every film item, and the closed vocabularies
  - COG layout: IFDs before data, by offset rather than by the ghost header's claim
  - the COG's tags against the item: `airphoto:` build fields, `FLY_VERSION`+`FLY_SHA`
    against `processing:software`'s fly entry, `PIPELINE_SHA` against `processing:version`
  - its provenance receipt (#52): on disk under `receipts/`, the bytes the item's
    `receipt` asset names, no problem `stacs.receipt.item_problems` finds, every mirrored
    field the receipt's (`item_verdict` reads `same`), and its source thumbnail the one
    the georef manifest recorded

Items published before #23 are not on this machine and are not checked; the
rebuild replaces them.
"""

import hashlib
import json
import sys
from pathlib import Path
from urllib.parse import quote, unquote, urlparse

sys.path.insert(0, str(Path(__file__).parent))
from airphoto_props import (  # noqa: E402
    BUILD_PROPERTY_FIELDS,
    FIELD_PREFIXES,
    FILE_EXTENSION,
    PLACEMENT_SOURCES,
    REQUIRED_BUILD_PROPERTIES,
    REQUIRED_FILM_PROPERTIES,
    ROTATION_SOURCES,
    cog_layout_ok,
    file_meta,
)
from centroids import georef_path_for, load_manifest  # noqa: E402

STAC_DIR = Path("data/stac")


def local_path(href: str, stac_dir: Path) -> Path:
    """The file under data/stac/ an S3 href was built from (inverse of s3_href)."""
    return stac_dir / unquote(urlparse(href).path.lstrip("/"))


def tags_disagree(path: Path, props: dict) -> list[str]:
    """The COG's embedded build tags against the item's properties.

    Both are stamped from the same window row, and the fly and pipeline from the same
    georef manifest row (#53), by two scripts; a raster rebuilt without
    re-registering, or an item regenerated over a stale raster, is where they part.
    Compared as text, since tags are text.
    """
    import rasterio

    with rasterio.open(path) as ds:
        tags = ds.tags()
    out = []
    for field, key in BUILD_PROPERTY_FIELDS.items():
        tag = tags.get(field.upper())
        prop = props.get(key)
        prop_text = None if prop is None else (
            str(int(prop)) if isinstance(prop, float) and prop.is_integer() else str(prop))
        if tag != prop_text:
            out.append(f"COG tag {field.upper()}={tag!r} but item {key}={prop!r}")
    # The run, stamped as tags under their window-column names (#47).
    software = props.get("processing:software")
    fly = software.get("fly") if isinstance(software, dict) else None
    tag_fly = f"{tags.get('FLY_VERSION')}+{tags.get('FLY_SHA')}"
    if fly != tag_fly:
        out.append(f"COG tags FLY_VERSION+FLY_SHA={tag_fly!r} but item "
                   f"processing:software fly={fly!r}")
    if tags.get("PIPELINE_SHA") != props.get("processing:version"):
        out.append(f"COG tag PIPELINE_SHA={tags.get('PIPELINE_SHA')!r} but item "
                   f"processing:version={props.get('processing:version')!r}")
    return out


def fields_undeclared(doc: dict) -> list[str]:
    """Property and asset-field prefixes outside `FIELD_PREFIXES`, or whose schema
    the item does not list in `stac_extensions`.

    Keys with no prefix are core STAC (`datetime`, `title`, `href`, ...).
    """
    extensions = doc.get("stac_extensions", [])
    fields = [(key, "property") for key in doc.get("properties", {})]
    for name, asset in doc.get("assets", {}).items():
        fields += [(key, f"asset {name}") for key in asset]
    out = []
    for key, where in fields:
        if ":" not in key:
            continue
        prefix = key.split(":", 1)[0]
        if prefix not in FIELD_PREFIXES:
            out.append(f"{where} field {key} has an undeclared prefix")
        elif FIELD_PREFIXES[prefix] and FIELD_PREFIXES[prefix] not in extensions:
            out.append(f"{where} field {key} without {FIELD_PREFIXES[prefix]} "
                       f"in stac_extensions")
    return out


def _item_url(doc: dict) -> str | None:
    """The URL the item is published at, beside its collection, which `item_verdict`
    resolves the asset hrefs against to find the parts they name."""
    for link in doc.get("links", []):
        if link.get("rel") == "collection" and isinstance(link.get("href"), str):
            return f"{link['href'].rsplit('/', 1)[0]}/{quote(str(doc.get('id')))}.json"
    return None


def receipt_problems(doc: dict, stac_dir: Path = STAC_DIR, receipt_path: Path | None = None,
                     manifest_row: dict | None = None) -> list[str]:
    """The item's provenance receipt (#52) against the item and the manifest.

    `receipt_path` reads the receipt from somewhere other than where its href points
    (05 checks receipts in its staging dir, before they are promoted).
    """
    from stacs import receipt as stacs_receipt

    out = [f"receipt: {p}" for p in stacs_receipt.item_problems(doc)]
    asset = stacs_receipt.receipt_asset(doc)
    if asset is None:
        return out or ["no receipt asset"]
    path = Path(receipt_path) if receipt_path else local_path(asset["href"], stac_dir)
    if not path.exists():
        return out + [f"receipt not on disk at {path}"]
    sha = hashlib.sha256(path.read_bytes()).hexdigest()
    if asset.get("file:checksum") != "1220" + sha:
        out.append(f"receipt asset file:checksum {asset.get('file:checksum')!r} is not the "
                   f"sha256 of {path} ({sha})")
    try:
        rec = stacs_receipt.read(path)
    except (stacs_receipt.ReceiptError, ValueError) as e:
        return out + [f"receipt at {path} does not read: {e}"]
    v = stacs_receipt.item_verdict(doc, doc, rec, receipt_sha256=sha, item_url=_item_url(doc))
    if not v.ok:
        out.append(f"item and receipt disagree ({v.verdict}): {'; '.join(v.notes)}")
    # The recipe's settings are the tags 03 meant to write; the COG holds the tags it
    # did. The independent check that the receipt names what the COG was made from.
    thumb = doc.get("assets", {}).get("thumbnail")
    if thumb is not None and local_path(thumb["href"], stac_dir).exists():
        import rasterio

        with rasterio.open(local_path(thumb["href"], stac_dir)) as ds:
            tags = {k: v for k, v in ds.tags().items()
                    if k not in ("FLY_VERSION", "FLY_SHA", "PIPELINE_SHA", "AREA_OR_POINT")}
        settings = rec.get("recipe", {}).get("config", {}).get("settings")
        if settings != tags:
            moved = sorted(k for k in set(tags) | set(settings or {})
                           if tags.get(k) != (settings or {}).get(k))
            out.append(f"receipt settings disagree with the COG's tags on {moved}")
    if manifest_row is not None:
        want = manifest_row.get("source_sha256")
        got = rec.get("recipe", {}).get("inputs", {}).get("thumbnail", {}).get("sha256")
        if got != want:
            out.append(f"receipt's source thumbnail {got!r} is not the manifest's {want!r}")
    return out


def check_item(doc: dict, stac_dir: Path = STAC_DIR, manifest: dict | None = None,
               receipt_path: Path | None = None) -> list[str]:
    """Every problem with one item dict, empty when it is publishable.

    `manifest` is the georef manifest (`load_manifest()`), which the receipt's source
    thumbnail is checked against; without it that one check is skipped.
    """
    problems = []
    props = doc.get("properties", {})

    if FILE_EXTENSION not in doc.get("stac_extensions", []):
        problems.append("file extension not declared")
    problems.extend(fields_undeclared(doc))

    thumb = doc.get("assets", {}).get("thumbnail")
    if thumb is None:
        problems.append("no thumbnail asset")
    else:
        path = local_path(thumb["href"], stac_dir)
        if not path.exists():
            problems.append(f"thumbnail not on disk at {path}")
        else:
            actual = file_meta(path)
            for key in ("file:checksum", "file:size"):
                if thumb.get(key) != actual[key]:
                    problems.append(f"{key} {thumb.get(key)!r} does not match the "
                                    f"file ({actual[key]!r})")
            if not cog_layout_ok(path):
                problems.append(f"{path.name} is not a valid COG layout (IFD after data)")
            problems.extend(tags_disagree(path, props))
            row = None if manifest is None else manifest.get(georef_path_for(path, stac_dir))
            if manifest is not None and row is None:
                problems.append(f"no georef manifest row for {path}")
            problems.extend(receipt_problems(doc, stac_dir, receipt_path, row))

    for key in REQUIRED_BUILD_PROPERTIES:
        if key not in props:
            problems.append(f"missing {key}")
    software = props.get("processing:software")
    if software is not None and not (isinstance(software, dict) and software.get("fly")):
        problems.append(f"processing:software has no fly entry: {software!r}")

    film = str(props.get("airphoto:media", "")).startswith("Film")
    if film:
        for key in REQUIRED_FILM_PROPERTIES:
            if key not in props:
                problems.append(f"film item missing {key}")
    elif "airphoto:rotation" in props:
        # A supplied rotation overrides fly's measured digital corner mapping.
        problems.append("non-film item carries airphoto:rotation")

    rs = props.get("airphoto:rotation_source")
    if rs is not None and rs not in ROTATION_SOURCES:
        problems.append(f"unknown airphoto:rotation_source {rs!r}")
    ps = props.get("airphoto:placement_source")
    if ps is not None and ps not in PLACEMENT_SOURCES:
        problems.append(f"unknown airphoto:placement_source {ps!r}")
    if ps == "none" and (props.get("airphoto:shift_x_m_3005"),
                         props.get("airphoto:shift_y_m_3005")) != (0.0, 0.0):
        problems.append("placement_source none with a non-zero shift")

    return problems


def main() -> int:
    items = [p for p in sorted(STAC_DIR.glob("*.json")) if p.name != "collection.json"]
    if not items:
        print(f"No item JSONs in {STAC_DIR} — run 05_stac_register.py first.")
        return 1
    manifest = load_manifest()
    bad = 0
    for p in items:
        problems = check_item(json.loads(p.read_text()), STAC_DIR, manifest)
        for problem in problems:
            print(f"  FAIL: {p.stem} — {problem}")
        bad += bool(problems)
    print(f"{len(items) - bad} of {len(items)} items pass")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
