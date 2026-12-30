"""cog_render-terrain.py — draw a local COG beside the terrain of its own ground.

Usage:
    uv run python scripts/cog_render-terrain.py 695106 700001 [--sheet 6]

A frame turned a quarter or half turn is a valid picture on its own. The terrain model owes
nothing to any film, so beside it a turned frame has its river on the wrong side (#88). Each
pair is [frame | hillshade], north up, lit from the south-east as the photos are, over the frame's own extent, with the lowest tenth of
the elevations in blue and mapped lakes, rivers and larger streams in yellow. Judge on something with no symmetry, a bend, a junction, a shoreline
or a side valley, never on a straight valley, which lines up after a half turn too.

The terrain is the DEM 01 cached for each AOI (`data/dem/<aoi>.tif`). A frame the DEMs do not
cover, or with less than `MIN_RELIEF_M` of relief and no mapped water, is refused by name and the
rest are drawn: draw that one with `cog_render-beside.py`, against a frame whose own rotation is
known. The water is the Freshwater Atlas, cached by `water_fetch-fwa.R`; without that file the
hillshade is drawn alone, and it says so.

Reads only. Writes `<airp_id>.png` per frame, or with `--sheet N` sheets of N pairs, under
`data/logs/render/<UTC stamp>-terrain/`, and prints what each holds. Exits 1 if any was refused.
"""

import argparse
import datetime as dt
import importlib.util
import sys
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq
import rasterio
import shapely
from rasterio.enums import Resampling
from rasterio.features import rasterize
from rasterio.transform import from_bounds
from rasterio.warp import reproject

_spec = importlib.util.spec_from_file_location(
    "render_compare", Path(__file__).parent / "cog_render-compare.py")
render = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(render)

DEMS = Path("data/dem")
FWA = Path("data/water/fwa.parquet")
LOW = (40, 110, 255)   # the lowest tenth of the elevations
WATER = (255, 225, 0)  # mapped lakes, rivers and streams
MIN_COVER = 0.95       # share of the frame's box the DEM must reach
MIN_RELIEF_M = 60.0    # less than this and there is no valley to read


class Unreadable(Exception):
    """A frame the terrain cannot show, and why."""


class Water:
    """Mapped water, EPSG:3005, found by box."""

    def __init__(self, path: Path):
        self.geoms = shapely.from_wkb(pq.read_table(path, columns=["wkb"])["wkb"].to_pylist())
        self.tree = shapely.STRtree(self.geoms)

    def mask(self, box, size: int) -> np.ndarray:
        """Where water lies in `box`, (size, size)."""
        near = self.geoms[self.tree.query(shapely.box(*box), predicate="intersects")]
        if not len(near):
            return np.zeros((size, size), bool)
        return rasterize(near, (size, size), transform=from_bounds(*box, size, size)).astype(bool)


def terrain(src, dems: list, size: int, water: Water | None = None) -> tuple[np.ndarray, float]:
    """The hillshade of a frame's own box as (3, size, size), and its relief in metres."""
    with rasterio.open(src) as d:
        box, crs = d.bounds, d.crs
    best = np.full((size, size), np.nan)
    for path in dems:
        z = np.full((size, size), np.nan)
        with rasterio.open(path) as d:
            reproject(rasterio.band(d, 1), z, dst_transform=from_bounds(*box, size, size), dst_crs=crs,
                      dst_nodata=np.nan, resampling=Resampling.bilinear)
        if np.isfinite(z).sum() > np.isfinite(best).sum():
            best = z
    cover = np.isfinite(best).mean()
    if cover == 0:
        raise Unreadable(f"{Path(src).name}: no terrain model reaches it")
    if cover < MIN_COVER:
        raise Unreadable(f"{Path(src).name}: the terrain model covers {cover:.0%} of it")
    low, high = np.nanmin(best), np.nanmax(best)
    wet = water.mask(box, size) if water else np.zeros((size, size), bool)
    if high - low < MIN_RELIEF_M and not wet.any():
        raise Unreadable(f"{Path(src).name}: {high - low:.0f} m of relief, under {MIN_RELIEF_M:.0f}")
    cell = (box.right - box.left) / size, (box.top - box.bottom) / size
    south, east = np.gradient(best, cell[1], cell[0])
    # Lit from the south-east, not a map's usual north-west: the photos have a southern sun, so a
    # slope is dark on the same side in both panels.
    shade = np.nan_to_num(np.clip(0.6 - (east + south) * 1.2, 0, 1)) * 200 + 30
    out = np.repeat(shade[None], 3, 0).astype(np.uint8)
    out[:, best < low + 0.1 * (high - low)] = np.array(LOW, np.uint8)[:, None]
    out[:, wet] = np.array(WATER, np.uint8)[:, None]
    return out, float(high - low)


def pair(src, dems: list, size: int, water: Water | None = None) -> tuple[np.ndarray, float]:
    """[frame | terrain], (3, size, 2 * size + a gap)."""
    ground, relief = terrain(src, dems, size, water)
    with rasterio.open(src) as d:
        bands = d.read(out_shape=(d.count, size, size), resampling=Resampling.nearest)
    return np.concatenate([render.composite(bands), np.full((3, size, 4), 255, np.uint8), ground], 2), relief


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("ids", nargs="+", metavar="airp_id")
    ap.add_argument("--size", type=int, default=480, help="side of each panel, px")
    ap.add_argument("--sheet", type=int, default=1, help="pairs in one picture, two across")
    ap.add_argument("--out", type=Path, default=None)
    args = ap.parse_args(argv)

    keys = render.items()
    if missing := sorted(set(args.ids) - set(keys)):
        raise SystemExit(f"No item for {', '.join(missing)}")
    dems = sorted(DEMS.glob("*.tif"))
    if not dems:
        raise SystemExit(f"No terrain model under {DEMS}: run 01_fetch.R")
    water = Water(FWA) if FWA.exists() else None
    if water is None:
        print(f"  no {FWA}: hillshade alone (Rscript scripts/water_fetch-fwa.R)")
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    out = args.out or render.OUT_DIR / f"{stamp}-terrain"
    out.mkdir(parents=True, exist_ok=True)
    drawn, refused = [], []
    for i in args.ids:
        try:
            img, relief = pair(render.locate(keys[i], "local"), dems, args.size, water)
            drawn.append((i, img, relief))
        except Unreadable as e:
            refused.append(str(e))
    for k in range(0, len(drawn), args.sheet):
        part = drawn[k:k + args.sheet]
        png = out / (f"{part[0][0]}.png" if args.sheet == 1 else f"sheet_{k // args.sheet + 1:03d}.png")
        pad = [np.pad(img, ((0, 0), (0, 10), (0, 12)), constant_values=255) for _, img, _ in part]
        if len(pad) > 1 and len(pad) % 2:
            pad.append(np.full_like(pad[0], 255))
        rows = [np.concatenate(pad[r:r + 2], 2) for r in range(0, len(pad), 2)]
        render.write_png(png, [np.concatenate(rows, 1)])
        print(f"  {png.name}: " + " | ".join(f"{i} {Path(keys[i]).name.split('_thumb')[0]} {relief:.0f} m"
                                             for i, _, relief in part))
    for why in refused:
        print(f"  refused: {why}")
    print(f"{len(drawn)} frame(s) drawn as [frame | terrain], {len(refused)} refused -> {out}")
    return 1 if refused else 0


if __name__ == "__main__":
    sys.exit(main())
