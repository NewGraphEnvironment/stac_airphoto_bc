"""airphoto_receipt.py — one provenance receipt per item (#52).

A receipt is crate's record of how one output was made, written and mirrored onto
the item by stacs (`stacs.receipt`). This module decides only what goes in it; the
ids, the canonical bytes and the item fields are stacs's.

What each block holds, and why
------------------------------
`recipe` is everything the COG's bytes are made from that this pipeline controls or
reads, so two COGs with one `recipe_id` were made from the same data the same way:

  code      fly and this pipeline, by full commit. fly's `version` is
            `<fly_version>+<fly_sha>`, which is what `processing:software` has always
            published; this pipeline's is null, so the mapping leaves it out of
            `processing:software` and `processing:version` stays this repo's own.
  inputs    the source thumbnail by its sha256 (#62's manifest column) and the
            footprint by its digest, which moves with the DEM, the catalogue row and
            the bearing (`aoi_footprint_digest()`).
  settings  every tag 03 writes into the COG (`frame_tags()`, the one producer):
            the catalogue fields, footprint basis, height source, rotation and its
            source, placement and shift, file name. A catalogue refresh that changes
            only a tag moves the bytes, so it must move the recipe too (plan review,
            finding 2). Less FLY_VERSION, FLY_SHA and PIPELINE_SHA, which `code` holds.

`context` is recorded and never part of the identity (crate's register): the time,
both toolchains and `uv.lock`'s sha256. So a rebuild whose recipe is unchanged and
whose bytes moved names, in `context`, the software that moved: R, sf, terra and
their GDALs for 02's warp (from the manifest row, blank before #52), and Python,
rasterio and its GDAL for 03's write.

The Python toolchain is the one 03 last wrote every COG under: 03 always runs over
every frame, stamps that environment in `data/cog_env.json` when it finishes, and
deletes a stamp from another environment when it starts. The stamp also carries a
digest of every georef manifest value a receipt reads. 05 refuses unless the stamp is its own environment and the
manifest it reads (`require_cog_env()`), so neither a lock bump nor a run of 02
followed by 05 alone can give a receipt software or inputs its COG was not made by.

`result` is the COG itself, its sha256 and size, with no tolerance: a COG is not a
table, and crate has no raster fingerprint yet.
"""

from __future__ import annotations

import hashlib
import json
import platform
import re
import subprocess
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlsplit

# The output a receipt describes: the collection, partitioned by item.
OUTPUT_NAME = "stac-airphoto-bc"
# This repository's key in `recipe.code`.
PIPELINE_REPO = "stac_airphoto_bc"
# The item asset that links the receipt, and where receipts sit under data/stac and
# the bucket. Not beside the items: every reader of `data/stac/*.json` takes each file
# there for an item (stac_validate.py, cog_render-compare.py, stacs audit).
RECEIPT_ASSET = "receipt"
RECEIPT_DIR = "receipts"
LOCKFILE = Path("uv.lock")
# The georef manifest 03 vouched every COG against (`centroids.MANIFEST`). The stamp
# carries a digest of what a receipt reads from it, so 05 reads a receipt's inputs from
# the manifest the COGs were written for, not one a later run of 02 changed (code-check
# round 1, finding 1).
MANIFEST = Path("data/raw/georef/manifest.csv")
# The manifest's R toolchain columns, which 02 fills (`aoi_georef_toolchain()`).
R_TOOLCHAIN = ("r_version", "sf_version", "sf_gdal", "terra_version", "terra_gdal")
# Every manifest column a receipt is built from (`build_receipt()`, and 05's
# `with_provenance()`), and so every one the stamp's manifest digest covers. Not the
# file's bytes: 02 re-reads and re-writes the manifest, and its float columns
# (`footprint_bearing`) do not round-trip through R, so an idle 02 run moves bytes no
# receipt reads (code-check round 2).
MANIFEST_READ = ("source_sha256", "footprint_digest", "fly_version", "fly_sha",
                 "fly_commit", "pipeline_sha", *R_TOOLCHAIN)
# COG tags that name code, which `recipe.code` holds by commit.
CODE_TAGS = ("FLY_VERSION", "FLY_SHA", "PIPELINE_SHA")
# The Python environment 03 last wrote every COG under. Outside data/stac, so no sync
# uploads it.
COG_ENV = Path("data/cog_env.json")
# Stamp keys that are not software: not copied into a receipt's toolchain.
STAMP_ONLY = ("lockfile_sha256", "manifest_digest")

_SHA256 = re.compile(r"[0-9a-f]{64}")
_COMMIT = re.compile(r"[0-9a-f]{40}")


class ReceiptRefused(ValueError):
    """A frame whose receipt would name something its COG was not made from."""


def receipt_rel(airp_id) -> str:
    """The receipt's path under data/stac and the bucket."""
    return f"{RECEIPT_DIR}/{airp_id}.json"


def lockfile_sha256(path: Path = LOCKFILE) -> str:
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def manifest_digest(path: Path | None = None) -> str:
    """sha256 over what receipts read from the manifest: per GeoTIFF path, in order,
    the `MANIFEST_READ` values, as canonical JSON."""
    from centroids import load_manifest

    rows = load_manifest(Path(path or MANIFEST))
    body = {dest: [rows[dest].get(c) or "" for c in MANIFEST_READ] for dest in sorted(rows)}
    return hashlib.sha256(json.dumps(body, sort_keys=True, separators=(",", ":"))
                          .encode()).hexdigest()


def python_toolchain() -> dict:
    """The Python side of the build: what 03's COG write runs on."""
    import rasterio

    return {"python": platform.python_version(),
            "rasterio": rasterio.__version__,
            "rasterio_gdal": rasterio.__gdal_version__}


def cog_env() -> dict:
    """This process's Python environment and the manifest on disk, as 03 stamps them
    and 05 compares them. 03 takes it once, before its first write, and stamps that
    value, so a `uv.lock` or manifest that moves during the run is not what it names
    (code-check round 1, finding 2)."""
    return {"lockfile_sha256": lockfile_sha256(), "manifest_digest": manifest_digest(),
            **python_toolchain()}


def stamp_cog_env(env: dict, path: Path = COG_ENV) -> None:
    """03, at the end of a run that wrote or vouched for every COG under `env`."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(env, indent=2, sort_keys=True) + "\n")
    tmp.replace(path)


def drop_stale_cog_env(env: dict, path: Path = COG_ENV) -> None:
    """03, at the start: once it writes under another environment or manifest, the
    COGs on disk were made under more than one, until the run finishes and stamps."""
    path = Path(path)
    if path.exists() and json.loads(path.read_text()) != env:
        path.unlink()


def require_cog_env(path: Path = COG_ENV) -> dict:
    """05: the stamp, refused unless it is this process's environment and the manifest
    05 reads is the one 03 wrote every COG against."""
    path = Path(path)
    if not path.exists():
        raise SystemExit(f"No {path}: no run of 03_cog.py has finished under this "
                         "environment and manifest, so nothing says which Python wrote "
                         "the COGs or which manifest they were written for. Run "
                         "03_cog.py (after the rewrite check, if uv.lock moved).")
    stamp, now = json.loads(path.read_text()), cog_env()
    if stamp != now:
        moved = sorted(k for k in set(stamp) | set(now) if stamp.get(k) != now.get(k))
        raise SystemExit(f"{path} records the COGs written under another {', '.join(moved)} "
                         f"than this run reads ({stamp} against {now}). Run 03_cog.py "
                         "(after the rewrite check, if uv.lock moved).")
    return stamp


def cog_tags(meta: dict, stem: str) -> dict:
    """The tags 03 writes into this frame's COG, from 03's own `frame_tags()`."""
    from cog_worker import _module

    return _module().frame_tags(meta, stem)


def pipeline_commit(sha: str, cache: dict | None = None) -> str:
    """This repository's full commit for a manifest `pipeline_sha`.

    A dirty one is refused: `<commit>-dirty-<hash>` names code no commit holds, and a
    receipt names code by commit. `git rev-parse` reads this clone, so the commit must
    be in it.
    """
    if cache is not None and sha in cache:
        return cache[sha]
    if not isinstance(sha, str) or not re.fullmatch(r"[0-9a-f]{7,40}", sha):
        raise ReceiptRefused(
            f"pipeline_sha {sha!r} is not a clean commit: a receipt cannot name code that "
            "no commit holds. Commit, re-run 01-03 for the frame, then 05.")
    out = subprocess.run(["git", "rev-parse", "--verify", "--quiet", f"{sha}^{{commit}}"],
                         capture_output=True, text=True)
    full = out.stdout.strip()
    if out.returncode != 0 or not _COMMIT.fullmatch(full) or not full.startswith(sha):
        raise ReceiptRefused(f"pipeline_sha {sha} is not a commit in this clone "
                             f"(git rev-parse: {out.stderr.strip() or full!r}).")
    if cache is not None:
        cache[sha] = full
    return full


def _utc_instant(path: Path) -> str:
    """The COG's mtime as a UTC instant: what `processing:datetime` has always dated
    (03 moves it only when the bytes change), the same instant to the microsecond,
    spelled with the `Z` crate requires."""
    t = datetime.fromtimestamp(Path(path).stat().st_mtime, tz=timezone.utc)
    return t.isoformat().replace("+00:00", "Z")


def build_receipt(*, airp_id, row: dict, tags: dict, cog_path: Path, part: str,
                  part_sha256: str, part_bytes: int, thumb_url: str,
                  pipeline_full: str, env: dict) -> dict:
    """The receipt for one item, before `stacs.receipt.write` computes its `recipe_id`.

    `row` is the frame's georef manifest row (strings, as `load_manifest()` reads them),
    `tags` the COG's tags (`cog_tags()`), `env` the environment 03 stamped
    (`require_cog_env()`). `part` is the COG's href relative to the item, spelled as the
    item's href spells it, since crate matches a part to an asset by that spelling.
    """
    def need(value, pattern, what):
        if not isinstance(value, str) or not pattern.fullmatch(value):
            raise ReceiptRefused(f"{airp_id}: manifest {what} is {value!r}, not "
                                 f"{'64' if pattern is _SHA256 else '40'} lower-case hex "
                                 f"digits; a receipt cannot be written without it.")
        return value

    # Decided 2026-12-05: a blank source_sha256 (a row the backfill could not vouch for)
    # is refused, never written as a receipt without its input.
    source = need(row.get("source_sha256"), _SHA256, "source_sha256")
    footprint = need(row.get("footprint_digest"), _SHA256, "footprint_digest")
    fly_commit = need(row.get("fly_commit"), _COMMIT, "fly_commit")
    if not fly_commit.startswith(row.get("fly_sha") or "\0"):
        raise ReceiptRefused(f"{airp_id}: manifest fly_commit {fly_commit} is not fly_sha "
                             f"{row.get('fly_sha')!r}.")
    if not _COMMIT.fullmatch(pipeline_full):
        raise ReceiptRefused(f"{airp_id}: pipeline commit {pipeline_full!r} is not 40 hex.")
    if not _SHA256.fullmatch(part_sha256):
        raise ReceiptRefused(f"{airp_id}: COG sha256 {part_sha256!r} is not 64 hex.")
    url = urlsplit(thumb_url or "")
    if url.scheme not in ("http", "https") or not url.hostname:
        raise ReceiptRefused(f"{airp_id}: thumbnail URL {thumb_url!r} is not a public "
                             "http(s) URL, so it cannot be the input's href.")

    settings = {k: v for k, v in tags.items() if k not in CODE_TAGS}
    bad = [k for k, v in settings.items() if not (isinstance(v, str) and v)]
    if not settings or bad:
        raise ReceiptRefused(f"{airp_id}: COG tags {bad or '(none)'} are not text.")
    lock_sha256 = env.get("lockfile_sha256")
    if not isinstance(lock_sha256, str) or not _SHA256.fullmatch(lock_sha256):
        raise ReceiptRefused(f"{airp_id}: the environment stamp's lockfile_sha256 is "
                             f"{lock_sha256!r}.")

    toolchain = {k: row[k] for k in R_TOOLCHAIN if row.get(k)}
    toolchain.update({k: v for k, v in env.items() if k not in STAMP_ONLY})

    return {
        "output": {"name": OUTPUT_NAME, "scope": str(airp_id), "schema": None},
        "recipe": {
            "code": {
                "fly": {"commit": fly_commit,
                        "version": f"{row['fly_version']}+{row['fly_sha']}",
                        "dirty": False},
                PIPELINE_REPO: {"commit": pipeline_full, "version": None, "dirty": False},
            },
            "config": {"files": {}, "settings": settings},
            "inputs": {"thumbnail": {"sha256": source},
                       "footprint": {"sha256": footprint}},
            "seed": None,
        },
        "result": {
            "fingerprint": {},
            "parts": {part: {"bytes": int(part_bytes), "sha256": part_sha256}},
            "summary": {},
            "tolerance": {"tables": {}, "summary": {}},
        },
        "context": {
            "time": _utc_instant(cog_path),
            "toolchain": toolchain,
            "lockfile_sha256": lock_sha256,
            # Context, never identity: the input is identified by its sha256 above.
            # No `bytes`: a stat now could describe a file the sha256 was not taken from.
            "inputs": {"thumbnail": {"href": thumb_url}},
        },
    }


def apply_stac_fields(item, fields: dict, receipt_href: str) -> None:
    """Merge `stacs.receipt.stac_fields()` into a `pystac.Item`, in place.

    The mirrored properties replace the item's (they are the receipt's values), each
    asset's `file:` fields go onto the asset of that key, and the receipt asset is
    created here, since the mapping gives only its checksum: role `metadata` and type
    `application/json` are how stacs finds it (`receipt.receipt_asset()`).
    """
    import pystac

    for url in fields["stac_extensions"]:
        if url not in item.stac_extensions:
            item.stac_extensions.append(url)
    item.properties.update(fields["properties"])
    for key, extra in fields["assets"].items():
        if key == RECEIPT_ASSET:
            item.add_asset(key, pystac.Asset(
                href=receipt_href, media_type="application/json", roles=["metadata"],
                title="Provenance receipt", extra_fields=dict(extra)))
        elif key in item.assets:
            item.assets[key].extra_fields.update(extra)
        else:
            raise ReceiptRefused(f"{item.id}: the receipt describes asset {key!r}, "
                                 "which the item does not carry.")
