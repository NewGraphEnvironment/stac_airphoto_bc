"""placement_measure-digital.py — measure how far a film roll's frames lie off their ground (#82).

Usage (from the repo root):
    uv run python data-raw/placement_measure-digital.py [--frames N ...] [--workers N] [--out FILE]
    uv run python data-raw/placement_measure-digital.py --shifts     # from the committed table

Lays each published frame of `bc5688` on the ground that digital frames show, and writes one
row per frame and digital survey to `data-raw/placement_digital.csv`: the shift, in EPSG:3005
metres east and north, that puts the film frame where it was taken. A digital frame's
placement owes nothing to the film roll's catalogue positions, so it is the reference. Two
surveys (2013 and 2019) are used apart, so that they can agree or not.

The film frame is read from its GeoTIFF under `data/raw/georef/`, which 03 never shifts, so
the script measures the same offset before and after a build that corrects it. The digital
frames are read from their COGs, as a mosaic of whichever is nearest its own centre.

Both images are flattened to local contrast and correlated where both have image, over every
shift up to `REACH_M`, at each quarter turn of the film frame and over a small range of
scales and bearings: a frame 5% too large or 3 degrees off is smeared by several pixels at
its edge and matches nowhere otherwise. `confident()` says when an answer may be used.

`--shifts` turns the table into one correction per frame, `data-raw/placement_digital_shift.csv`
(the owner, 2026-12-28): a confident frame takes its own shift against the 2019 survey, and is
labelled `correlator`; the rest take the shift their flight line's confident frames give, a
straight-line change along the line, and are labelled `roll_model`. The placement table these
rows belong in is made in the repo `tables_import-georef_validate.R` imports from, so they are
carried there and come back through that import.
"""

import argparse
import csv
import sys
from concurrent.futures import ProcessPoolExecutor
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import rasterio
from rasterio.enums import Resampling

ROLL, FRAMES = "bc5688", range(123, 154)
SURVEYS = {"2019": "bcd19503_", "2013": "bcd1330"}  # published digital rolls over the roll's ground
LINES = ((123, 135), (136, 143), (144, 153))  # flight lines, by their first and last frame
SHIFT_SURVEY = "2019"  # 1:9,600, the finer and nearer of the two
MANIFEST = Path("data/raw/georef/manifest.csv")
OUT = Path("data-raw/placement_digital.csv")
SHIFTS = Path("data-raw/placement_digital_shift.csv")
RES_M = 12.0         # working grid; the frames are about 1.1 m
SIZE = 640           # the mosaic's side, px: a frame plus REACH_M each way
REACH_M = 2500.0     # farthest shift tried
NEAR_M = 4500.0      # digital frames whose centre is this close to the catalogue position
MIN_OVERLAP = 0.5    # share of the film frame both images must cover at a shift
TURNS = (0, 90, 180, 270)
BEARINGS = (-6, -3, 0, 3, 6)
SCALES = (0.88, 0.91, 0.94, 0.97, 1.0, 1.03)
SAME_M = 150.0       # two answers this close are one answer
SURVEYS_M = 300.0    # how far apart the two surveys can place one spot themselves
MARGIN = 0.05        # how far one survey's score must stand clear to be used alone


@dataclass(frozen=True)
class Grid:
    """What `measure()` searches: the constants above, unless a caller passes its own
    (`rotation_screen-reference.py`, whose frames are 1.3 to 18.6 km across)."""
    res_m: float
    size: int
    reach_m: float
    same_m: float
    bearings: tuple
    scales: tuple


def default_grid() -> Grid:
    return Grid(RES_M, SIZE, REACH_M, SAME_M, BEARINGS, SCALES)


def box_mean(a: np.ndarray, r: int) -> np.ndarray:
    """Mean over a (2r+1)-square window, zero beyond the edge."""
    c = np.pad(a, ((r + 1, r), (r + 1, r))).cumsum(0).cumsum(1)
    k = 2 * r + 1
    return (c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / k ** 2


def flatten(img: np.ndarray, mask: np.ndarray, r: int = 12) -> np.ndarray:
    """Local contrast: each pixel less its neighbourhood's mean, over its spread."""
    n = np.maximum(box_mean(mask.astype(float), r), 1e-6)
    mean = box_mean(img * mask, r) / n
    var = np.maximum(box_mean(img ** 2 * mask, r) / n - mean ** 2, 0)
    return np.where(mask, np.clip((img - mean) / np.sqrt(var + 4.0), -3, 3), 0.0)


def load(path: str, res_m: float | None = None) -> tuple:
    """Flattened grey image and its mask on a `res_m` grid, with its west and north edges."""
    res_m = res_m or RES_M
    with rasterio.open(path) as d:
        h, w = round(d.height * d.res[1] / res_m), round(d.width * d.res[0] / res_m)
        a = d.read(out_shape=(d.count, h, w), resampling=Resampling.average).astype(float)
        west, north = d.bounds.left, d.bounds.top
    mask = a[-1] > 250
    return flatten(a[:-1].mean(0), mask), mask, west, north


def centre(path: str) -> tuple[float, float]:
    with rasterio.open(path) as d:
        b = d.bounds
    return (b.left + b.right) / 2, (b.bottom + b.top) / 2


def mosaic(images, x: float, y: float, grid: Grid | None = None) -> tuple:
    """The images on one `size`-square grid about x, y, each cell from the nearest centre."""
    g = grid or default_grid()
    SIZE, RES_M = g.size, g.res_m
    out, near = np.zeros((SIZE, SIZE)), np.full((SIZE, SIZE), np.inf)
    west = (round(x / RES_M) - SIZE // 2) * RES_M
    north = (round(y / RES_M) + SIZE // 2) * RES_M
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    for a, m, w, n in images:
        h, q = a.shape
        r0, c0 = round((north - n) / RES_M), round((w - west) / RES_M)
        r1, r2, c1, c2 = max(r0, 0), min(r0 + h, SIZE), max(c0, 0), min(c0 + q, SIZE)
        if r1 >= r2 or c1 >= c2:
            continue
        s, t = np.s_[r1:r2, c1:c2], np.s_[r1 - r0:r2 - r0, c1 - c0:c2 - c0]
        d = np.hypot(yy[s] - (r0 + h / 2), xx[s] - (c0 + q / 2))
        use = m[t] & (d < near[s])
        out[s], near[s] = np.where(use, a[t], out[s]), np.where(use, d, near[s])
    return out, np.isfinite(near), west, north


def turned(a: np.ndarray, m: np.ndarray, degrees: float, scale: float, side: int) -> tuple:
    """The image drawn `degrees` clockwise and `scale` times its size, about its centre."""
    yy, xx = np.mgrid[0:side, 0:side] - (side - 1) / 2
    c, s = np.cos(np.deg2rad(degrees)) / scale, np.sin(np.deg2rad(degrees)) / scale
    x, y = c * xx + s * yy + (a.shape[1] - 1) / 2, -s * xx + c * yy + (a.shape[0] - 1) / 2
    i, j = np.floor(y).astype(int), np.floor(x).astype(int)
    ok = (i >= 0) & (j >= 0) & (i < a.shape[0] - 1) & (j < a.shape[1] - 1)
    i, j = np.where(ok, i, 0), np.where(ok, j, 0)
    u, v = y - i, x - j
    img = ((1 - u) * ((1 - v) * a[i, j] + v * a[i, j + 1])
           + u * ((1 - v) * a[i + 1, j] + v * a[i + 1, j + 1]))
    ok &= m[i, j] & m[i + 1, j + 1]
    return np.where(ok, img, 0), ok


def measure(film: tuple, ref: tuple, grid: Grid | None = None) -> dict:
    """The shift, scale and bearing change that lay `film` on `ref`, the best score at each
    quarter turn, and `score_elsewhere`: the best at the winning turn over `SAME_M` away.

    A score is the masked normalised correlation (Padfield), weighted down where the two
    share less than the whole film frame. It is computed by FFT on the mosaic's own grid:
    `SIZE` leaves room for the frame at `REACH_M`, so nothing wraps onto a shift tried."""
    grid = grid or default_grid()
    SIZE, RES_M, REACH_M, SAME_M = grid.size, grid.res_m, grid.reach_m, grid.same_m
    a, m, fw, fn = film
    r, rm, west, north = ref
    f = lambda z: np.fft.rfft2(z.astype(np.float32))
    back = lambda z: np.fft.irfft2(z, (SIZE, SIZE))
    ref_f, ref2_f, refm_f = f(r), f(r * r), f(rm)
    side = int(max(a.shape) * 1.2)
    x, y = fw + a.shape[1] * RES_M / 2, fn - a.shape[0] * RES_M / 2
    k = np.fft.fftfreq(SIZE, 1 / SIZE)
    k = np.where(k < 0, k + SIZE, k)
    dx, dy = west + (k + side / 2) * RES_M - x, north - (k + side / 2) * RES_M - y
    near = np.hypot(dx[None, :], dy[:, None]) <= REACH_M

    def at(turn, bearing, scale):
        img, ok = turned(a, m, turn + bearing, scale, side)
        p, q = np.zeros((2, SIZE, SIZE), np.float32)
        p[:side, :side], q[:side, :side] = img, ok
        g, g2, gm = np.conj(f(p)), np.conj(f(p * p)), np.conj(f(q))
        n = np.maximum(np.round(back(gm * refm_f)), 1)
        sf, sr = back(g * refm_f), back(gm * ref_f)
        spread = (np.maximum(back(g2 * refm_f) - sf ** 2 / n, 1)
                  * np.maximum(back(gm * ref2_f) - sr ** 2 / n, 1))
        s = (back(g * ref_f) - sf * sr / n) / np.sqrt(spread) * np.sqrt(n / ok.sum())
        return np.where(near & (n >= MIN_OVERLAP * ok.sum()), s, -1.0)

    def peak(s, but=None):
        if but is not None:
            s = np.where(np.hypot(dx[None, :] - but[1], dy[:, None] - but[2]) > SAME_M, s, -1.0)
        i, j = np.unravel_index(s.argmax(), s.shape)
        return float(s[i, j]), float(dx[j]), float(dy[i])

    best, top = {}, {}
    for t in TURNS:
        surfaces = {(b, c): at(t, b, c) for b in grid.bearings for c in grid.scales}
        best[t] = max((peak(s) + key for key, s in surfaces.items()))
        top[t] = np.max(list(surfaces.values()), axis=0)
    turn = max(best, key=lambda t: best[t][0])
    elsewhere = peak(top[turn], but=best[turn])[0]
    # The same grid, half a step finer, about the winner.
    _, _, _, b0, c0 = best[turn]
    fine = [peak(at(turn, b, c)) + (b, c) for b in (b0 - 1.5, b0, b0 + 1.5)
            for c in (c0 - 0.015, c0, c0 + 0.015)]
    _, sx, sy, bearing, scale = max(fine)
    return {"turn": turn, "shift_x_m_3005": sx, "shift_y_m_3005": sy, "bearing_change": bearing,
            "scale": scale, **{f"score_{t}": best[t][0] for t in TURNS},
            "score_elsewhere": elsewhere}


def clear(r: dict) -> bool:
    """Whether a row's winning turn and place beat every other by `MARGIN`. A turn or a place
    `measure()` could not try (-1, too little overlap) was not beaten, so the row is not clear."""
    others = [r[f"score_{t}"] for t in TURNS if t != r["turn"]] + [r["score_elsewhere"]]
    return min(others) > -1 and r[f"score_{r['turn']}"] - max(others) >= MARGIN


def confident(rows: list[dict]) -> bool:
    """Whether one frame's `SHIFT_SURVEY` row, the one `shifts()` uses, may be used: at the turn
    the frame is published at, and either a survey stands clear by `MARGIN` of every other turn
    and place, or two that do not stand clear give the same shift. The `SHIFT_SURVEY` row is
    held to the answer whichever survey stands clear, so another survey cannot vouch for it.

    Two surveys that both stand clear have found the same ground if they are within
    `SURVEYS_M`: over frames 123 and 141 to 146 each is unmistakable, and they are 205 to
    237 m apart, which is the digital frames' own placement and no doubt about the match."""
    sure = [r for r in rows if clear(r)]
    ours = [r for r in rows if r["survey"] == SHIFT_SURVEY]
    use, within = (sure + ours, SURVEYS_M) if sure else (list(rows), SAME_M)
    apart = max((np.hypot(p["shift_x_m_3005"] - q["shift_x_m_3005"],
                          p["shift_y_m_3005"] - q["shift_y_m_3005"]) for p in use for q in use), default=0)
    return bool(ours and (sure or len(use) > 1) and all(r["turn"] == 0 for r in use) and apart <= within)


def shifts(rows: list[dict]) -> list[dict]:
    """One correction per frame, from the table's rows (as read, all text)."""
    use = {int(r["frame_number"]): r for r in rows if r["survey"] == SHIFT_SURVEY}
    xy = lambda n: (float(use[n]["shift_x_m_3005"]), float(use[n]["shift_y_m_3005"]))
    out = []
    for first, last in LINES:
        line = [n for n in sorted(use) if first <= n <= last]
        sure = [n for n in line if use[n]["confident"] == "True"]
        off = [n for n in sure if use[n]["turn"] != "0"]
        if len(sure) < 3 or off:
            raise SystemExit(f"Line {first} to {last}: {len(sure)} confident frames, and {off} not at turn 0")
        fit = np.polynomial.polynomial.polyfit(sure, [xy(n) for n in sure], 1)
        for n in line:
            x, y = xy(n) if n in sure else fit[0] + fit[1] * n
            out.append({"airp_id": use[n]["airp_id"], "film_roll": ROLL, "frame_number": n,
                        "placement_source": "correlator" if n in sure else "roll_model",
                        "shift_x_m_3005": round(float(x), 1), "shift_y_m_3005": round(float(y), 1)})
    return out


def one_frame(job: tuple) -> list[dict]:
    frame, airp_id, tif, refs = job
    film, (x, y) = load(tif), centre(tif)
    rows = [{"airp_id": airp_id, "frame_number": frame, "survey": survey, "digital_frames": len(cogs),
             **measure(film, mosaic([load(c) for c in cogs], x, y))}
            for survey, cogs in refs.items() if cogs]
    ok = confident(rows)
    return [{**r, "confident": ok} for r in rows]


def jobs(frames) -> list[tuple]:
    with MANIFEST.open() as f:
        rows = list(csv.DictReader(f))
    name = lambda r: Path(r["dest"]).name
    cog = lambda r: r["dest"].replace("data/raw/georef/", "data/stac/")
    digital = {s: [(cog(r), centre(cog(r))) for r in rows if name(r).startswith(p)]
               for s, p in SURVEYS.items()}
    out = []
    for n in frames:
        r, = (r for r in rows if name(r).startswith(f"{ROLL}_{n:03d}_"))
        x, y = centre(r["dest"])
        out.append((n, r["airp_id"], r["dest"],
                    {s: [c for c, (u, v) in d if np.hypot(u - x, v - y) <= NEAR_M]
                     for s, d in digital.items()}))
    return out


def write(path: Path, header: str, rows: list[dict]) -> None:
    with path.open("w", newline="") as f:
        f.write(f"# {header}, by data-raw/placement_measure-digital.py, #82\n")
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows({k: round(v, 3) if isinstance(v, float) else v for k, v in r.items()} for r in rows)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--frames", type=int, nargs="+", default=list(FRAMES))
    ap.add_argument("--workers", type=int, default=5)
    ap.add_argument("--out", type=Path, default=OUT)
    ap.add_argument("--shifts", action="store_true", help=f"write {SHIFTS} from {OUT}; measure nothing")
    args = ap.parse_args(argv)
    if args.shifts:
        with OUT.open() as f:
            rows = shifts(list(csv.DictReader(line for line in f if not line.startswith("#"))))
        write(SHIFTS, f"Correction for each {ROLL} frame, EPSG:3005 metres east/north", rows)
        print(f"{len(rows)} frames -> {SHIFTS}")
        return 0
    rows = []
    with ProcessPoolExecutor(args.workers) as pool:
        for part in pool.map(one_frame, jobs(args.frames)):
            rows += part
            for r in part:
                print(r["frame_number"], r["survey"], "turn", r["turn"],
                      f"({r['shift_x_m_3005']:.0f}, {r['shift_y_m_3005']:.0f}) m",
                      f"scale {r['scale']:.3f}", "confident" if r["confident"] else "-", flush=True)
    write(args.out, "Shift, EPSG:3005 metres east/north, that lays each frame on digital frames of "
          "the same ground", rows)
    print(f"{sum(r['confident'] for r in rows)} of {len(rows)} rows on a confident frame -> {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
