"""centroids.py — read the per-AOI centroid caches as one table.

The AOI became a parameter in issue #16, so `data/centroids/` holds one parquet
per AOI rather than a single `centroids_raw.parquet`. The COG and STAC stages
walk the *global* output tree, so both must read every cache: reading one would
leave every other AOI's COGs untagged and drop their items from the collection,
and neither failure raises — a missing `airp_id` just skips.

Columns are merged key-by-key rather than through `pyarrow.concat_tables`, so a
schema difference between two caches cannot abort the read. A key absent from
one cache is padded with None for that cache's rows, keeping every column the
same length as the row count.
"""

from pathlib import Path

import pyarrow.parquet as pq


def centroid_cache_paths(cache_dir: Path) -> list[Path]:
    """Every per-AOI cache, sorted so a run is reproducible."""
    return sorted(Path(cache_dir).glob("*.parquet"))


def load_centroids(cache_dir: Path) -> dict:
    """Merge every per-AOI centroid cache into one dict of columns.

    Rows for an `airp_id` present in two AOIs appear twice; callers key by
    `airp_id` or by thumbnail stem, so the duplicate collapses on lookup.
    """
    paths = centroid_cache_paths(cache_dir)
    if not paths:
        raise FileNotFoundError(
            f"No centroid caches in {cache_dir} — run 01_fetch.R first."
        )

    merged: dict[str, list] = {}
    n_rows = 0

    for path in paths:
        table = pq.read_table(path).to_pydict()
        rows = len(next(iter(table.values()))) if table else 0

        for key, values in table.items():
            # Pad a column this cache introduces back over earlier rows.
            merged.setdefault(key, [None] * n_rows).extend(values)

        n_rows += rows

        # Pad columns earlier caches had and this one lacks.
        for key, values in merged.items():
            if len(values) < n_rows:
                values.extend([None] * (n_rows - len(values)))

    print(f"Loaded {n_rows} centroid rows from {len(paths)} AOI cache(s)")
    return merged


def selected_ids(ledger_dir: Path) -> set:
    """airp_ids a ledger currently selects, across every AOI, as strings.

    A GeoTIFF or COG for any other frame is left from an earlier run —
    deselected by a fly upgrade, a DEM or catalogue refresh, a new `no_bearing` —
    and would otherwise ship stamped with the current run's provenance, because
    its stem still has a window row (the window is every frame, not the selected
    ones). 03_cog.py and 05_stac_register.py both refuse such a frame.
    """
    import csv

    paths = sorted(Path(ledger_dir).glob("*.csv"))
    if not paths:
        raise FileNotFoundError(
            f"No ledgers in {ledger_dir} — run 01_fetch.R and 02_georef.R first.")
    ids = set()
    for path in paths:
        with path.open() as fh:
            for row in csv.DictReader(fh):
                if row["rejected_reason"] == "selected":
                    ids.add(str(row["airp_id"]))
    return ids


# --- The georef manifest: what wrote each GeoTIFF (#53) ---------------------

MANIFEST = Path("data/raw/georef/manifest.csv")
GEOREF_ROOT = Path("data/raw/georef")
# What a raster was written by. A frame 02 reuses across a fly bump keeps the
# values it was written with, so these come from its manifest row, never from
# the window, which names the fly and commit of the current run.
PROVENANCE = ("fly_version", "fly_sha", "pipeline_sha")


def load_manifest(path: Path = MANIFEST) -> dict:
    """GeoTIFF path -> the row 02_georef.R recorded when it wrote it."""
    import csv

    path = Path(path)
    if not path.exists():
        raise SystemExit(f"No georef manifest at {path} — run 02_georef.R.")
    with path.open() as fh:
        reader = csv.DictReader(fh)
        # fly_commit (#52): the receipt names fly by its full commit.
        missing = [k for k in ("dest", "airp_id", *PROVENANCE, "fly_commit")
                   if k not in (reader.fieldnames or [])]
        if missing:
            raise SystemExit(f"Georef manifest at {path} has no {', '.join(missing)} column — "
                             "run scripts/georef_manifest-migrate.R.")
        return {row["dest"]: row for row in reader}


def georef_path_for(cog: Path, stac_dir: Path) -> str:
    """The GeoTIFF a COG under `stac_dir` was written from, as the manifest keys it."""
    return str(GEOREF_ROOT / Path(cog).relative_to(stac_dir))


def with_provenance(meta: dict, row: dict | None, where: str) -> dict:
    """`meta` with the fly and pipeline that wrote this raster, from its manifest row.

    Refused when there is no row, or any of the three is blank: a frame whose
    writer is unknown cannot be published under any label.
    """
    if row is None:
        raise SystemExit(f"{where}: no georef manifest row, so nothing records which fly "
                         "wrote it — re-run 02_georef.R for its AOI.")
    blank = [k for k in PROVENANCE if not str(row.get(k) or "")]
    if blank:
        raise SystemExit(f"{where}: manifest row has no {', '.join(blank)}.")
    return {**meta, **{k: row[k] for k in PROVENANCE}}


REUSE_CHECKED = GEOREF_ROOT / "reuse_checked.csv"


def load_reuse_checked(path: Path = REUSE_CHECKED) -> set:
    """(from_fly_sha, to_fly_sha) pairs georef_reuse-check.R has passed (#53).

    02 reuses a GeoTIFF written by another fly only for a pair recorded here, and 03
    refuses to publish one under any other pair. No file is no pairs.
    """
    import csv

    path = Path(path)
    if not path.exists():
        return set()
    with path.open() as fh:
        reader = csv.DictReader(fh)
        missing = [k for k in ("from_fly_sha", "to_fly_sha") if k not in (reader.fieldnames or [])]
        if missing:
            raise SystemExit(f"{path} has no {', '.join(missing)} column.")
        return {(row["from_fly_sha"], row["to_fly_sha"]) for row in reader}
