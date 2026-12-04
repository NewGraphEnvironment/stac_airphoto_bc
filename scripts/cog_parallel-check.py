"""cog_parallel-check.py — does 03's process pool write the bytes its serial loop writes?

Usage:
    uv run python scripts/cog_parallel-check.py                       # 500 frames
    uv run python scripts/cog_parallel-check.py --n 200 --workers 4 --seed 7

Takes a seeded sample of the local GeoTIFFs under data/raw/georef/thumbs, drawn round
robin across every (year, band count) stratum so each year and both band shapes are in
it, and runs 03_cog.py's own `convert_all()` on it twice: `workers=1` (the in-process
loop) and the pool. Each run writes into its own temp dir, so nothing under data/ is
written but the logs. Then it compares every COG's sha256 and times both runs.

Why not run 03_cog.py: its guards refuse a tree whose windows carry another pipeline
SHA than the code, which is every tree on a branch that changed scripts/. This check
skips the guards, as `cog_rewrite-check.py` does; none of them changes a byte written.

Output in data/logs/parallel/<stamp>-cog/: `summary.csv` (one row per frame) and
`timing.csv`. Exit 1 unless every frame was written and matched.
"""

import argparse
import csv
import datetime
import hashlib
import importlib.util
import random
import resource
import sys
import tempfile
import time
from pathlib import Path

import rasterio

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
_spec = importlib.util.spec_from_file_location("cog", ROOT / "scripts" / "03_cog.py")
cog = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cog)

LOG_DIR = ROOT / "data" / "logs" / "parallel"


def sample(sources: list, n: int, seed: int) -> list:
    """Round robin over (year, band count) strata, each shuffled by `seed`."""
    strata: dict = {}
    for src in sources:
        with rasterio.open(src) as ds:
            key = (src.parent.name, ds.count)
        strata.setdefault(key, []).append(src)
    rng = random.Random(seed)
    queues = []
    for key in sorted(strata):
        members = sorted(strata[key])
        rng.shuffle(members)
        queues.append(members)
    picked = []
    while len(picked) < n and any(queues):
        for q in queues:
            if q and len(picked) < n:
                picked.append(q.pop())
    return sorted(picked)


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--n", type=int, default=500)
    ap.add_argument("--workers", type=int, default=None)
    ap.add_argument("--seed", type=int, default=55)
    args = ap.parse_args()
    workers = args.workers if args.workers is not None else cog.default_workers()
    if workers < 2:
        raise SystemExit(f"--workers {workers}: the parallel run needs at least 2")

    by_stem = cog.load_windows()
    # The provenance 03 tags each frame with (#53), so the COGs are the bytes 03 writes.
    manifest = cog.load_manifest()
    sources = [s for s in sorted(cog.GEOREF_DIR.glob("**/*.tif")) if s.stem in by_stem]
    if not sources:
        raise SystemExit(f"No GeoTIFFs with a window row under {cog.GEOREF_DIR}.")
    picked = sample(sources, args.n, args.seed)
    print(f"rasterio {rasterio.__version__}, GDAL {rasterio.__gdal_version__}: "
          f"{len(picked)} of {len(sources)} frames, seed {args.seed}, {workers} workers",
          flush=True)

    rows, timing = {}, []
    with tempfile.TemporaryDirectory() as tmp:
        for mode, w in (("serial", 1), ("parallel", workers)):
            root = Path(tmp) / mode
            jobs = [(s, root / s.relative_to(cog.GEOREF_DIR),
                     cog.with_provenance(by_stem[s.stem], manifest.get(str(s)), str(s)))
                    for s in picked]
            t0 = time.perf_counter()
            statuses = cog.convert_all(jobs, w)
            secs = time.perf_counter() - t0
            timing.append({"mode": mode, "workers": w, "frames": len(jobs),
                           "seconds": round(secs, 2),
                           "s_per_frame": round(secs / len(jobs), 4)})
            print(f"  {mode}: {secs:.1f} s on {w} worker(s)", flush=True)
            for (src, dst, _), status in zip(jobs, statuses):
                r = rows.setdefault(str(src.relative_to(cog.GEOREF_DIR)), {})
                r[f"{mode}_status"] = status
                r[f"{mode}_sha256"] = sha256(dst) if dst.exists() else ""
    # The largest pool worker's peak RSS: the children have exited by now. Bytes on
    # macOS, kilobytes on Linux.
    peak = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    peak_mb = peak / 2**20 if sys.platform == "darwin" else peak / 2**10
    timing[-1]["worker_peak_rss_mb"] = round(peak_mb, 1)

    stamp = f"{datetime.datetime.now(datetime.UTC):%Y%m%dT%H%M%SZ}"
    out = LOG_DIR / f"{stamp}-cog"
    out.mkdir(parents=True, exist_ok=True)
    with (out / "summary.csv").open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["geotiff", "serial_status", "parallel_status", "serial_sha256",
                    "parallel_sha256", "same"])
        bad = 0
        for k in sorted(rows):
            r = rows[k]
            same = (r["serial_status"] == r["parallel_status"] == "written"
                    and r["serial_sha256"] and r["serial_sha256"] == r["parallel_sha256"])
            bad += not same
            w.writerow([k, r["serial_status"], r["parallel_status"], r["serial_sha256"],
                        r["parallel_sha256"], same])
    with (out / "timing.csv").open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=["mode", "workers", "frames", "seconds",
                                          "s_per_frame", "worker_peak_rss_mb"])
        w.writeheader()
        w.writerows(timing)

    s, p = timing[0]["seconds"], timing[1]["seconds"]
    print(f"{len(rows) - bad} identical, {bad} not; serial {s} s, parallel {p} s "
          f"({s / p:.2f}x); worker peak RSS {peak_mb:.0f} MB -> {out.relative_to(ROOT)}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
