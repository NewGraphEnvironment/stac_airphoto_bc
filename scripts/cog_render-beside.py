"""cog_render-beside.py — draw two local COGs side by side on the ground they share.

Usage:
    uv run python scripts/cog_render-beside.py 700001:695106 700002:695107

A frame turned a quarter or half turn is a valid picture on its own, so the render check
(`cog_render-compare.py`) cannot show it. Beside a frame known to be right, over the same
ground, it shows. Judge on a bend, a junction or a shoreline, never on a straight road or
river, which lines up after a half turn too. Give each pair as `NEW:KNOWN`; the best known
frame is a digital one, whose placement owes nothing to a roll's rotation (#75).

Both panels cover the overlap of the two frames, north up, and are drawn through their
alpha over a checkerboard. Reads only. Writes one PNG per pair under
`data/logs/render/<UTC stamp>-beside/`.
"""

import argparse
import datetime as dt
import importlib.util
import sys
from pathlib import Path

import numpy as np
import rasterio
from rasterio.coords import disjoint_bounds
from rasterio.enums import Resampling
from rasterio.windows import from_bounds

_spec = importlib.util.spec_from_file_location(
    "render_compare", Path(__file__).parent / "cog_render-compare.py")
render = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(render)


def panels(a_src: str, b_src: str, size: int) -> tuple[np.ndarray, np.ndarray, float]:
    """Both frames over their common extent, and the share of it that is image in both."""
    with rasterio.open(a_src) as a, rasterio.open(b_src) as b:
        if a.crs != b.crs:
            raise SystemExit(f"{a_src} is {a.crs} and {b_src} is {b.crs}: not one grid")
        if disjoint_bounds(a.bounds, b.bounds):
            raise SystemExit(f"{a_src} and {b_src} share no ground")
        west, south = max(a.bounds.left, b.bounds.left), max(a.bounds.bottom, b.bounds.bottom)
        east, north = min(a.bounds.right, b.bounds.right), min(a.bounds.top, b.bounds.top)
        f = size / max(east - west, north - south)
        shape = max(1, round((north - south) * f)), max(1, round((east - west) * f))
        data = [ds.read(window=from_bounds(west, south, east, north, ds.transform),
                        out_shape=(ds.count, *shape), resampling=Resampling.nearest)
                for ds in (a, b)]
    share = float(((data[0][-1] > 0) & (data[1][-1] > 0)).mean())
    if share == 0:
        raise SystemExit(f"{a_src} and {b_src} share no ground: only their boxes overlap")
    return render.composite(data[0]), render.composite(data[1]), share


def pair(text: str) -> tuple[str, str]:
    a, sep, b = text.partition(":")
    if not (sep and a and b):
        raise argparse.ArgumentTypeError(f"{text!r} is not NEW:KNOWN, two airp_ids")
    return a, b


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("pairs", nargs="+", type=pair, metavar="NEW:KNOWN")
    ap.add_argument("--size", type=int, default=800, help="long side of each panel, px")
    ap.add_argument("--out", type=Path, default=None)
    args = ap.parse_args(argv)

    keys = render.items()
    missing = sorted({i for p in args.pairs for i in p} - set(keys))
    if missing:
        raise SystemExit(f"No item for {', '.join(missing)}")
    stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    out = args.out or render.OUT_DIR / f"{stamp}-beside"
    out.mkdir(parents=True, exist_ok=True)
    for new, known in args.pairs:
        left, right, share = panels(render.locate(keys[new], "local"),
                                    render.locate(keys[known], "local"), args.size)
        png = out / f"{new}_beside_{known}.png"
        render.write_png(png, [left, right])
        print(f"  {png.name}: {Path(keys[new]).name} | {Path(keys[known]).name}, "
              f"image in both over {share:.0%} of the panel")
    print(f"{len(args.pairs)} pair(s) drawn as [new | known] -> {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
