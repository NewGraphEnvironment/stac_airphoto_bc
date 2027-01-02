"""placement_measure-digital.py — measure how far a film roll's frames lie off their ground (#82, #91).

Usage (from the repo root):
    uv run python data-raw/placement_measure-digital.py --rolls ROLL ... [--reach-m M] [--workers N]
                                                        [--replace] [--out FILE]
    uv run python data-raw/placement_measure-digital.py --along ROLL ... [--reach-m M] [--next N]   # after --rolls
    uv run python data-raw/placement_measure-digital.py --shifts [--off-m M] [--out FILE]   # from the committed table

`--rolls` lays each published frame of the rolls named on the ground that digital frames show,
and adds them to `data-raw/placement_digital.csv`, one row per frame and digital survey: the
shift, in EPSG:3005 metres east and north, that puts the film frame where it was taken. A
digital frame's placement owes nothing to a film roll's catalogue positions, so it is the
reference, and film never is. Each survey year is laid apart, so that two can agree or not. A
frame with no digital frame within `LIMIT` of its catalogue position has one row, survey `none`.
A roll already in the table is refused unless `--replace` is given.

`--along` works outwards from the confident frames of each flight line. A line's error can grow
by hundreds of metres a frame, so its far frames lie outside any reach worth searching: `bc7824`
ends 9 km out, and a wider search only finds more places that look alike. So a frame within
`NEXT` numbers of a confident one is searched again over `ALONG_M` about the place its neighbours
give it (`placed_by()`), on the digital frames near that place, and its rows are replaced if one is
now confident. That makes new neighbours, so it goes round until nothing is gained. `centre_x_m` and
`centre_y_m` say where a row's search was centred, 0 for the first look.

The film frame is read from its GeoTIFF under `data/raw/georef/`, which 03 never shifts, and
its references are chosen about its catalogue position, so the script measures the same offset
before and after a build that corrects it. The digital frames are read from their COGs, as a
mosaic of whichever is nearest its own centre.

Both images are flattened to local contrast and correlated where both have image, over every
shift up to the reach, at each quarter turn of the film frame and over a small range of
scales and bearings: a frame 5% too large or 3 degrees off is smeared by several pixels at
its edge and matches nowhere otherwise. `confident()` says when an answer may be used.

`--shifts` turns the whole table into the corrections, `data-raw/placement_digital_shift.csv`,
which `aoi_placement_table()` (`scripts/aoi.R`) reads beside the imported placement table. A flight
line with a confident frame over `OFF_M` from its catalogue position is corrected (the owner,
2027-01-01): each confident frame by its own shift, labelled `correlator`, and every other within
`PLACE` numbers of a confident one by what its neighbours give it (`placed_by()`), labelled
`roll_model`. Frames farther from any stay, and are counted as left (the owner, 2027-01-02: hidden
frames placed so came out nearer their ground than the catalogue has them out to there, and past a
line's last match farther from it beyond; `research/rotation_placement.md`). `bc5688` keeps the values #82 published.

`rotation_screen-reference.py` takes the published frames, their references and the grid from here.
"""

import argparse
import csv
import math
import sys
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq
import rasterio
from rasterio.enums import Resampling
from rasterio.warp import transform

WINDOWS = Path("data/window")
PUBLISHED = Path("data/catalogue/published.parquet")
MANIFEST = Path("data/raw/georef/manifest.csv")
OUT = Path("data-raw/placement_digital.csv")
SHIFTS = Path("data-raw/placement_digital_shift.csv")
COLUMNS = ["airp_id", "film_roll", "frame_number", "photo_year", "latitude", "longitude",
           "flight_line_segment_id", "dem_elev_sd", "rotation", "rotation_source",
           "shift_x_m_3005", "shift_y_m_3005", "in_window"]

KNOWN = ("measured", "reviewed")   # a film reference comes from one of these, and from no other
LIMIT = {"digital": 1500.0, "film": 1000.0}  # how near a reference frame's position must be, m
MAX_REFS = 200       # nearest reference frames laid in one mosaic
ACROSS = 160         # cells across a frame, about what a bc5688 frame has on its 12 m grid

RES_M = 12.0         # the grid bc5688 was measured on; `grid_for()` scales it to a frame's width
SIZE = 640           # that grid's side, px: a frame plus REACH_M each way
REACH_M = 2500.0     # farthest shift tried, unless a run says otherwise
ALONG_M = 1000.0     # farthest from the place a frame's neighbours give it, on a later look
NEXT = 3             # how many frame numbers from a confident frame its neighbours can place one
MIN_OVERLAP = 0.5    # share of the film frame both images must cover at a shift
TURNS = (0, 90, 180, 270)
BEARINGS = (-6, -3, 0, 3, 6)
SCALES = (0.88, 0.91, 0.94, 0.97, 1.0, 1.03)
SAME_M = 150.0       # two answers this close are one answer
SURVEYS_M = 300.0    # how far apart two surveys can place one spot themselves
MARGIN = 0.05        # how far one survey's score must stand clear to be used alone
OFF_M = 500.0        # a line with a confident frame farther off than this is corrected
PLACE = 7            # how many frame numbers from a confident frame its neighbours may place one
LINE_MIN = 3         # confident frames `placed_by()` needs to carry a straight line past the last
SURVEY = "2019"      # `confident()`'s survey when none is named: bc5688's, 1:9,600
KEPT = "bc5688"      # its corrections stay as #82 published them; the imported table holds them too
NONE = "none"        # the survey of a frame with no digital frame near it

MEASURED = ["turn", "shift_x_m_3005", "shift_y_m_3005", "bearing_change", "scale",
            *(f"score_{t}" for t in TURNS), "score_elsewhere"]
TABLE = ["airp_id", "frame_number", "survey", "digital_frames", *MEASURED, "confident",
         "film_roll", "flight_line_segment_id", "reach_m", "centre_x_m", "centre_y_m",
         "catalogue_x_m_3005", "catalogue_y_m_3005"]


@dataclass(frozen=True)
class Grid:
    """What `measure()` searches: the constants above, unless a caller passes its own, as
    `grid_for()` makes it for a frame's width."""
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


def extent(path: str) -> tuple[float, float, float, float]:
    """A raster's west, south, east and north edges."""
    with rasterio.open(path) as d:
        return tuple(d.bounds)


def centre(path: str) -> tuple[float, float]:
    west, south, east, north = extent(path)
    return (west + east) / 2, (south + north) / 2


class Places:
    """Published frames by position, with what each may be a reference for."""

    def __init__(self, rows: list[dict]):
        self.digital = [r for r in rows if r["rotation_source"] is None]
        self.film = [r for r in rows if r["rotation_source"] in KNOWN]
        self.xy = {k: np.array([(r["x"], r["y"]) for r in v]).reshape(-1, 2)
                   for k, v in (("digital", self.digital), ("film", self.film))}

    def near(self, kind: str, frame: dict, within: float) -> list[dict]:
        """References of `kind` within `within` metres, nearest first, never the frame's own roll."""
        d = np.hypot(*(self.xy[kind] - (frame["x"], frame["y"])).T)
        rows, i = getattr(self, kind), np.flatnonzero(d <= within)
        return [rows[j] for j in i[np.argsort(d[i], kind="stable")]
                if rows[j]["film_roll"] != frame["film_roll"]]


def surveys(frame: dict, places: Places, kind: str, within: float) -> dict:
    """The references of `kind` to lay a frame on, by survey: each digital year with a frame near
    enough, or all film as one. Each holds its frames within `within`, at most `MAX_REFS`."""
    of = lambda r: str(r["photo_year"]) if kind == "digital" else "film"
    out = {of(r): [] for r in places.near(kind, frame, LIMIT[kind])}
    for r in places.near(kind, frame, within):
        if of(r) in out and len(out[of(r)]) < MAX_REFS:
            out[of(r)].append(r)
    return out


def grid_for(width_m: float, reach_m: float | None = None) -> Grid:
    """`measure()`'s grid for a frame this wide: the cells across it, and the cells between two
    places, that a `bc5688` frame has, over every shift up to `reach_m` (`REACH_M`)."""
    reach = reach_m or REACH_M
    res = width_m / ACROSS
    size = math.ceil((ACROSS + 1) * 1.2 + 2 * reach / res)
    return Grid(res, math.ceil(size / 32) * 32, reach, SAME_M * res / RES_M, BEARINGS, SCALES)


def published_frames() -> list[dict]:
    """Every published frame once, from the windows, with its position in EPSG:3005 as published
    (`x`, `y`) and as the catalogue has it (`cat_x`, `cat_y`), its COG and its GeoTIFF."""
    ids = set(pq.read_table(PUBLISHED, columns=["airp_id"])["airp_id"].to_pylist())
    rows = {}
    for path in sorted(WINDOWS.glob("*.parquet")):
        for r in pq.read_table(path, columns=COLUMNS).to_pylist():
            if r["in_window"] and r["airp_id"] in ids:
                rows.setdefault(r["airp_id"], r)
    if missing := ids - set(rows):
        raise SystemExit(f"{len(missing)} published frames are in no window, e.g. {min(missing)}")
    with MANIFEST.open() as f:
        tifs = {int(r["airp_id"]): r["dest"] for r in csv.DictReader(f)}
    rows = [rows[i] for i in sorted(rows)]
    xs, ys = transform("EPSG:4326", "EPSG:3005", [r["longitude"] for r in rows],
                       [r["latitude"] for r in rows])
    return [{**r, "x": x + (r["shift_x_m_3005"] or 0), "y": y + (r["shift_y_m_3005"] or 0),
             "cat_x": x, "cat_y": y, "tif": tifs[r["airp_id"]],
             "cog": tifs[r["airp_id"]].replace("data/raw/georef/", "data/stac/")}
            for r, x, y in zip(rows, xs, ys)]


def frame_jobs(r: dict, places: Places, kind: str, reach_m: float | None = None) -> list[tuple]:
    """A job for each survey of `kind` a frame can be laid on."""
    west, south, east, north = extent(r["cog"])
    grid = grid_for(max(east - west, north - south), reach_m)
    # A digital frame is 2.7 to 5.5 km across, so one centred just past this can still show a strip at
    # the mosaic's rim, and is left out. The controls and the committed tables were made with it.
    laid = surveys(r, places, kind, within=grid.size * grid.res_m / 2 + 2200)
    return [(r, kind, survey, refs, grid, (0,)) for survey, refs in sorted(laid.items())]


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
    quarter turn, `score_elsewhere`, the best at the winning turn over the grid's `same_m`
    away, and the reach it was searched to.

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
            "score_elsewhere": elsewhere, "reach_m": REACH_M}


def clear(r: dict) -> bool:
    """Whether a row's winning turn and place beat every other by `MARGIN`. A turn or a place
    `measure()` could not try (-1, too little overlap) was not beaten, so the row is not clear."""
    others = [r[f"score_{t}"] for t in TURNS if t != r["turn"]] + [r["score_elsewhere"]]
    return min(others) > -1 and r[f"score_{r['turn']}"] - max(others) >= MARGIN


def confident(rows: list[dict], survey: str = SURVEY) -> bool:
    """Whether one frame's row on `survey` may be used: at the turn the frame is published at,
    short of the rim of the search, and either a survey stands clear by `MARGIN` of every other turn
    and place, or two that do not stand clear give the same shift. The `survey` row is held to
    the answer whichever survey stands clear, so another survey cannot vouch for it.

    Two surveys that both stand clear have found the same ground if they are within
    `SURVEYS_M`: over frames 123 and 141 to 146 of `bc5688` each is unmistakable, and they are 205
    to 237 m apart, which is the digital frames' own placement and no doubt about the match.

    A best match within `SAME_M` of the rim is not used, since the true one may lie past it. A
    survey that could be tried at no shift (-1, too little overlap) says nothing either way."""
    rows = [r for r in rows if r[f"score_{r['turn']}"] > -1]
    sure = [r for r in rows if clear(r)]
    ours = [r for r in rows if r["survey"] == survey]
    from_centre = lambda r: np.hypot(r["shift_x_m_3005"] - r.get("centre_x_m", 0),
                                     r["shift_y_m_3005"] - r.get("centre_y_m", 0))
    if not ours or any(from_centre(r) >= r["reach_m"] - SAME_M for r in ours):
        return False
    use, within = (sure + ours, SURVEYS_M) if sure else (rows, SAME_M)
    apart = max(np.hypot(p["shift_x_m_3005"] - q["shift_x_m_3005"],
                         p["shift_y_m_3005"] - q["shift_y_m_3005"]) for p in use for q in use)
    return bool((sure or len(use) > 1) and all(r["turn"] == 0 for r in use) and apart <= within)


def off(r: dict) -> float:
    """How far a row's shift moves its frame, m."""
    return float(np.hypot(float(r["shift_x_m_3005"]), float(r["shift_y_m_3005"])))


def settled(rows: list[dict]) -> dict:
    """The shift of each confident frame among one line's rows, by `airp_id`: on the line's survey, the one with
    the most confident frames and the newer on a tie, else on the newest that is confident. `KEPT` has the one survey."""
    by = defaultdict(dict)
    for r in rows:
        if str(r["confident"]) == "True":
            by[r["survey"]][str(r["airp_id"])] = r
    best = sorted(by, key=lambda s: (len(by[s]), s), reverse=True)[:1]
    order = best + sorted(set(by) - set(best), reverse=True) * (rows[0]["film_roll"] != KEPT)
    return {i: r for s in reversed(order) for i, r in by[s].items()}


def placed_by(n: int, at: tuple, sure: dict) -> tuple[float, float]:
    """The shift that frame `n`, whose catalogue position is `at`, takes from `sure`, its line's
    confident frames: {number: (catalogue x, y, shift x, y)}.

    A plane spaces its frames evenly where the catalogue may not, and the catalogue's error bends
    wherever its own spacing changes. So it is the corrected positions that are carried along, not the shifts:
    between two confident frames in proportion, past the last one on a straight line through the
    nearest four, or by the nearest one's shift where there are fewer than three."""
    lower, upper = [k for k in sure if k < n], [k for k in sure if k > n]
    true = {k: np.array(v[:2]) + v[2:] for k, v in sure.items()}
    if lower and upper:
        a, b = max(lower), min(upper)
        x = true[a] + (true[b] - true[a]) * (n - a) / (b - a)
    else:
        near = sorted(sure, key=lambda k: (abs(k - n), k))[:4]
        if len(near) < LINE_MIN:
            return tuple(map(float, sure[near[0]][2:]))
        fit = np.polynomial.polynomial.polyfit(near, [true[k] for k in near], 1)
        x = fit[0] + fit[1] * n
    return tuple(float(v) for v in x - np.array(at))


def line_shifts(rows: list[dict], off_m: float) -> dict:
    """What one flight line's frames take, from its rows of the table (as read, all text)."""
    roll, line = rows[0]["film_roll"], rows[0]["flight_line_segment_id"]
    frame = {r["airp_id"]: r for r in rows}
    number = {i: int(r["frame_number"]) for i, r in frame.items()}
    done = settled(rows)
    if turned := [number[i] for i, r in done.items() if r["turn"] != "0"]:
        raise SystemExit(f"{roll} line {line}: confident frames {turned} are not at turn 0")
    far = max(map(off, done.values()), default=0.0)
    move, count = {}, {"between": 0, "past": 0}
    if far > off_m:
        at = {i: (float(r["catalogue_x_m_3005"]), float(r["catalogue_y_m_3005"])) for i, r in frame.items()}
        sure = {number[i]: (*at[i], float(r["shift_x_m_3005"]), float(r["shift_y_m_3005"])) for i, r in done.items()}
        for i, n in number.items():
            if i in done:
                move[i] = ("correlator", *sure[n][2:])
            elif roll == KEPT:
                move[i] = ("roll_model", *straight(n, sure))
            elif min(abs(n - k) for k in sure) <= PLACE:
                move[i] = ("roll_model", *placed_by(n, at[i], sure))
                count["between" if min(sure) < n < max(sure) else "past"] += 1
    return {"film_roll": roll, "line": line, "frames": len(number), "confident": len(done), "farthest_m": far,
            "surveys": "+".join(sorted({r["survey"] for r in done.values()})) or NONE, **count,
            "left": len(number) - len(move),
            "rows": [{"airp_id": i, "film_roll": roll, "frame_number": number[i], "placement_source": source,
                      "shift_x_m_3005": round(float(x), 1), "shift_y_m_3005": round(float(y), 1)}
                     for i, (source, x, y) in move.items()]}


def straight(n: int, sure: dict) -> np.ndarray:
    """Frame `n`'s shift on a straight line through the confident ones': how #82 placed `KEPT` 147."""
    fit = np.polynomial.polynomial.polyfit(list(sure), [v[2:] for v in sure.values()], 1)
    return fit[0] + fit[1] * n


def by_line(rows: list[dict], off_m: float | None = None) -> list[dict]:
    """`line_shifts()` of every flight line in the table, by roll and first frame."""
    lines = defaultdict(list)
    for r in rows:
        lines[r["film_roll"], r["flight_line_segment_id"]].append(r)
    first = lambda k: (k[0], min(int(r["frame_number"]) for r in lines[k]), k[1])
    return [line_shifts(lines[k], OFF_M if off_m is None else off_m) for k in sorted(lines, key=first)]


def shifts(rows: list[dict], off_m: float | None = None) -> list[dict]:
    """One correction per frame that moves: `bc5688`'s first, where #82 put them."""
    return sorted((r for line in by_line(rows, off_m) for r in line["rows"]),
                  key=lambda r: (r["film_roll"] != KEPT, r["film_roll"], r["frame_number"], int(r["airp_id"])))


def jobs(frames: list[dict], rolls: list[str], reach_m: float | None = None) -> tuple[list, list]:
    """A job for each published frame of `rolls` and survey, and the frames with no digital frame
    near. The film is read from its GeoTIFF and placed by the catalogue, as if never shifted."""
    places = Places(frames)
    out, lone = [], []
    for r in sorted((r for r in frames if r["film_roll"] in rolls),
                    key=lambda r: (r["film_roll"], r["frame_number"], r["airp_id"])):
        got = frame_jobs({**r, "x": r["cat_x"], "y": r["cat_y"], "cog": r["tif"]}, places, "digital", reach_m)
        out += got
        lone += [] if got else [r]
    return out, lone


def along_jobs(frames: list[dict], rows: list[dict], rolls: list[str], tried: dict, next_: int = NEXT,
               reach_m: float = ALONG_M) -> list[tuple]:
    """A job for each unsettled frame within `next_` of a confident one on its line, and each digital
    survey near the place its neighbours give it, its centre. `tried` holds the centres searched
    already: one within `SAME_M` of the last is not searched again."""
    places, by_id, lines, out = Places(frames), {str(r["airp_id"]): r for r in frames}, defaultdict(list), []
    for r in rows:
        if r["film_roll"] in rolls:
            lines[r["film_roll"], r["flight_line_segment_id"]].append(r)
    for line in lines.values():
        done = settled(line)
        sure = {by_id[i]["frame_number"]: (by_id[i]["cat_x"], by_id[i]["cat_y"], float(r["shift_x_m_3005"]),
                                           float(r["shift_y_m_3005"])) for i, r in done.items()}
        for i in sorted({str(r["airp_id"]) for r in line} - set(done)):
            r = by_id[i]
            n, at = r["frame_number"], (r["cat_x"], r["cat_y"])
            if min((abs(k - n) for k in sure), default=next_ + 1) > next_:
                continue
            dx, dy = placed_by(n, at, sure)
            if i in tried and np.hypot(dx - tried[i][0], dy - tried[i][1]) <= SAME_M:
                continue
            tried[i] = (dx, dy)
            out += frame_jobs({**r, "x": at[0] + dx, "y": at[1] + dy, "cog": r["tif"],
                               "centre_x_m": dx, "centre_y_m": dy}, places, "digital", reach_m)
    return out


def table_row(r: dict, **got) -> dict:
    at = {"catalogue_x_m_3005": r["cat_x"], "catalogue_y_m_3005": r["cat_y"]}
    return {**dict.fromkeys(TABLE, ""), **{k: r[k] for k in TABLE if k in r}, **at, **got}


def lone_row(r: dict) -> dict:
    return table_row(r, survey=NONE, digital_frames=0, confident=False)


def lay(job: tuple) -> dict:
    """One frame's row on one survey, `confident` aside: that takes all of its surveys."""
    r, _, survey, refs, grid, _ = job
    dx, dy = r.get("centre_x_m", 0.0), r.get("centre_y_m", 0.0)
    img, mask, west, north = load(r["cog"], grid.res_m)
    x, y = centre(r["cog"])
    ref = mosaic([load(d["cog"], grid.res_m) for d in refs], x + dx, y + dy, grid)
    got = measure((img, mask, west + dx, north + dy), ref, grid)
    got["shift_x_m_3005"] += dx
    got["shift_y_m_3005"] += dy
    return table_row(r, survey=survey, digital_frames=len(refs), **got, centre_x_m=dx, centre_y_m=dy)


def read(path: Path) -> list[dict]:
    with path.open() as f:
        return list(csv.DictReader(line for line in f if not line.startswith("#")))


def write(path: Path, header: str, rows: list[dict]) -> None:
    with path.open("w", newline="") as f:
        f.write(f"# {header}, by data-raw/placement_measure-digital.py, #82, #91\n")
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows({k: round(v, 3) if isinstance(v, float) else v for k, v in r.items()} for r in rows)


def measure_rolls(args: argparse.Namespace) -> None:
    out = args.out or OUT
    kept = read(out) if out.exists() else []
    if again := sorted({r["film_roll"] for r in kept} & set(args.rolls)) if not args.replace else []:
        raise SystemExit(f"Already in {out}: {', '.join(again)}. Measure a roll again with --replace.")
    frames = published_frames()
    if odd := set(args.rolls) - {r["film_roll"] for r in frames if r["rotation_source"]}:
        raise SystemExit(f"Not a published film roll: {', '.join(sorted(odd))}")
    todo, lone = jobs(frames, args.rolls, args.reach_m)
    print(f"{len(args.rolls)} rolls, {len({j[0]['airp_id'] for j in todo})} frames with a digital frame near, "
          f"on {len(todo)} frame-and-survey pairs, {len(lone)} with none", flush=True)
    new = run(todo, args.workers)
    sure = len({r["airp_id"] for r in new if r["confident"]})
    new = sorted(new + [lone_row(r) for r in lone],
                 key=lambda r: (r["film_roll"], r["frame_number"], r["airp_id"], r["survey"]))
    save(out, [r for r in kept if r["film_roll"] not in args.rolls] + new)
    print(f"{sure} of {len({r['airp_id'] for r in new})} frames confident -> {out}")


def measure_along(args: argparse.Namespace) -> None:
    out = args.out or OUT
    kept = read(out)
    if odd := set(args.along) - {r["film_roll"] for r in kept}:
        raise SystemExit(f"Not in {out}: {', '.join(sorted(odd))}. Measure a roll with --rolls first.")
    frames, tried, gained = published_frames(), {}, 0
    while todo := along_jobs(frames, kept, args.along, tried, args.next, args.reach_m or ALONG_M):
        print(f"{len({j[0]['airp_id'] for j in todo})} frames to look at again, on {len(todo)} "
              "frame-and-survey pairs", flush=True)
        of = defaultdict(list)
        for r in run(todo, args.workers):
            of[str(r["airp_id"])].append(r)
        found = {i: v for i, v in of.items() if any(r["confident"] for r in v)}
        gained += len(found)
        rows, done = [], set()
        for r in kept:  # a frame's new rows go where its first row was
            if str(r["airp_id"]) not in found:
                rows.append(r)
            elif str(r["airp_id"]) not in done:
                rows += found[str(r["airp_id"])]
                done.add(str(r["airp_id"]))
        save(out, rows)
        kept = read(out)  # all text again, as `by_line()` and `along_jobs()` group it
        print(f"{len(found)} of {len(of)} now confident", flush=True)
    print(f"{gained} of {len(tried)} frames gained -> {out}")


def save(path: Path, rows: list[dict]) -> None:
    write(path, "Shift, EPSG:3005 metres east/north, that lays each frame on digital frames of the same ground",
          sorted(rows, key=lambda r: r["film_roll"]))  # stable: a roll's own rows keep their order


def run(todo: list[tuple], workers: int) -> list[dict]:
    """Every job's row, `confident` judged on all of a frame's rows together."""
    new, of = [], defaultdict(list)
    with ProcessPoolExecutor(workers) as pool:
        for i, r in enumerate(pool.map(lay, todo), 1):
            new.append(r)
            print(i, r["film_roll"], r["frame_number"], r["survey"], "turn", r["turn"],
                  f"({r['shift_x_m_3005']:.0f}, {r['shift_y_m_3005']:.0f}) m", f"scale {r['scale']:.3f}",
                  "clear" if clear(r) else "-", flush=True)
    for r in new:
        of[r["airp_id"]].append(r)
    return [{**r, "confident": confident(of[r["airp_id"]], r["survey"])} for r in new]


def write_shifts(args: argparse.Namespace) -> None:
    lines = by_line(read(OUT), args.off_m)
    print("roll line frames confident surveys farthest_m correlator between past left")
    for d in lines:
        own = sum(r["placement_source"] == "correlator" for r in d["rows"])
        print(d["film_roll"], d["line"], d["frames"], d["confident"], d["surveys"], f"{d['farthest_m']:.0f}", own,
              d["between"], d["past"], d["left"])
    rows, out = shifts(read(OUT), args.off_m), args.out or SHIFTS
    if not rows:
        raise SystemExit("No line is that far off: nothing written")
    write(out, "Correction for each frame that lies off its ground, EPSG:3005 metres east/north", rows)
    print(f"{len(rows)} frames on {sum(bool(d['rows']) for d in lines)} of {len(lines)} lines -> {out}")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    what = ap.add_mutually_exclusive_group(required=True)
    what.add_argument("--rolls", nargs="+", help="measure every published frame of these film rolls")
    what.add_argument("--along", nargs="+", metavar="ROLL",
                      help="look again at the unsettled frames of these rolls, where their neighbours put them")
    what.add_argument("--shifts", action="store_true", help=f"write {SHIFTS} from {OUT}; measure nothing")
    ap.add_argument("--reach-m", type=float, help=f"farthest shift tried ({REACH_M:.0f}; --along {ALONG_M:.0f})")
    ap.add_argument("--next", type=int, default=NEXT, help="--along: how many frames from a confident one to look")
    ap.add_argument("--off-m", type=float, default=OFF_M, help="how far off a line must be to be corrected")
    ap.add_argument("--replace", action="store_true", help="measure a roll the table holds again")
    ap.add_argument("--workers", type=int, default=5)
    ap.add_argument("--out", type=Path, help="write here instead")
    args = ap.parse_args(argv)
    (write_shifts if args.shifts else measure_along if args.along else measure_rolls)(args)
    return 0


if __name__ == "__main__":
    sys.exit(main())
