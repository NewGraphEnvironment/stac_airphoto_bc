"""rotation_screen-reference.py — score film rolls on an assumed rotation against known ground (#88).

Usage (from the repo root):
    uv run python data-raw/rotation_screen-reference.py --controls [--workers N]   # first
    uv run python data-raw/rotation_screen-reference.py [--workers N] [--limit N]
    uv run python data-raw/rotation_screen-reference.py --frames 700001 ...   # any film frame, to the log
    uv run python data-raw/rotation_screen-reference.py --rolls    # the roll table again, measuring nothing

A film roll's scanning rotation is published either known (`measured`, `reviewed`) or on a
series rule nobody checked for that roll (`assumed_by_series`). A wrong value publishes a
valid picture a quarter or half turn out. This lays up to `PICK` frames of each assumed roll on
frames of the same ground whose own rotation is known, at all four turns, with `measure()`
from `placement_measure-digital.py`: digital frames where one is near, else film on a known
roll. Film that is itself only assumed, or disputed, is never a reference, nor is a roll its own.
Each digital year is laid apart, since two surveys place one spot up to 240 m differently.

Writes `data-raw/rotation_screen.csv`, one row per frame and reference survey, and
`data-raw/rotation_screen_roll.csv`, one row per assumed roll with its verdict:

    agrees        at least two frames stand clear at the turn they are published at, none at another
    candidate     a frame stands clear at another turn, whatever the others say
    undecided     neither
    no_reference  fewer than two frames could be scored

Only `agrees` stands without a look. What was read by eye is kept apart in
`data-raw/rotation_screen_eye.csv`, one row per frame read (`READINGS`), and `--rolls` joins it to
the roll table, so a second run of the screen cannot lose it. Each roll's `outcome` comes from
both, the eye first; a roll with none is still owed a reading. The tables describe the rolls that
were assumed when the screen ran (2026-12-30): one given a value since is no longer assumed in the
windows, and `--rolls` and a full run then refuse it by name, before anything is written.

`--controls` scores rolls whose rotation is known, against digital frames and against film
apart, and draws three of the frames turned as a check of the sign. It writes `scored.csv` in the
run's folder under `data/logs/rotation_screen/`, and no table in `data-raw/`.
"""

import argparse
import csv
import datetime as dt
import importlib.util
import math
import random
import sys
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
import pyarrow.parquet as pq
from rasterio.warp import transform

_spec = importlib.util.spec_from_file_location(
    "placement_measure", Path(__file__).parent / "placement_measure-digital.py")
pm = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = pm  # a job carries a pm.Grid to a worker, which unpickles it by name
_spec.loader.exec_module(pm)

WINDOWS = Path("data/window")
PUBLISHED = Path("data/catalogue/published.parquet")
FRAMES_OUT = Path("data-raw/rotation_screen.csv")
ROLLS_OUT = Path("data-raw/rotation_screen_roll.csv")
EYE = Path("data-raw/rotation_screen_eye.csv")
LOGS = Path("data/logs/rotation_screen")
COLUMNS = ["airp_id", "film_roll", "frame_number", "photo_year", "latitude", "longitude",
           "flight_line_segment_id", "dem_elev_sd", "rotation", "rotation_source",
           "shift_x_m_3005", "shift_y_m_3005", "in_window"]

ASSUMED = "assumed_by_series"
KNOWN = ("measured", "reviewed")   # a film reference comes from one of these, and from no other
LIMIT = {"digital": 1500.0, "film": 1000.0}  # how near a reference frame's position must be, m
# What a frame read beside its terrain can show, in the order that settles its roll: a roll has one
# rotation, so one frame seen turned, or seen right, says more than any the ground could not judge.
READINGS = ("turned", "right", "off_ground", "unreadable")
PICK = 3             # frames scored per roll
APART = 3            # frame numbers apart, when a roll has too few flight lines
ACROSS = 160         # cells across a frame, about what a bc5688 frame has on its 12 m grid
MAX_REFS = 200       # nearest reference frames laid in one mosaic
# Rolls backlog move 5 found published turned; among the controls where two frames can be scored.
TURNED_BEFORE = ("bc5674", "bc5675", "bcc73", "bcc74", "bcb00003")
CONTROL_ROLLS, SEED = 30, 88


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


def reference(frame: dict, places: Places, kinds=("digital", "film")) -> str | None:
    """The first of `kinds` a frame can be scored against."""
    return next((k for k in kinds if places.near(k, frame, LIMIT[k])), None)


def surveys(frame: dict, places: Places, kind: str, within: float) -> dict:
    """The references of `kind` to lay a frame on, by survey: each digital year with a frame near
    enough, or all film as one. Each holds its frames within `within`, at most `MAX_REFS`."""
    of = lambda r: str(r["photo_year"]) if kind == "digital" else "film"
    out = {of(r): [] for r in places.near(kind, frame, LIMIT[kind])}
    for r in places.near(kind, frame, within):
        if of(r) in out and len(out[of(r)]) < MAX_REFS:
            out[of(r)].append(r)
    return out


def pick(rows: list[dict], kinds: dict, relief: str = "most") -> list[dict]:
    """Up to `PICK` of a roll's frames that have a reference: digital before film, the most
    relief first, each on a new flight line, else `APART` numbers from those picked, else any."""
    sign = -1 if relief == "most" else 1
    out = []
    apart = lambda r: all(abs(r["frame_number"] - p["frame_number"]) >= APART for p in out)
    new_line = lambda r: r["flight_line_segment_id"] not in {p["flight_line_segment_id"] for p in out}
    for kind in ("digital", "film"):
        left = sorted((r for r in rows if kinds.get(r["airp_id"]) == kind),
                      key=lambda r: (sign * (r["dem_elev_sd"] or 0), r["airp_id"]))
        for rule in (new_line, apart, lambda r: True):
            for r in left:
                if len(out) < PICK and r not in out and rule(r):
                    out.append(r)
    return out


def verdict(rows: list[dict]) -> str:
    """One roll's verdict from its rows, one per frame and survey (the module's docstring)."""
    right, turned = readings(rows)
    if turned:
        return "candidate"
    if len({r["airp_id"] for r in rows}) < 2:
        return "no_reference"
    return "agrees" if len(right) >= 2 else "undecided"


def outcome(verdict: str, eye: list[str]) -> str:
    """What is known of a roll: the first of `READINGS` its frames gave, else what the score gave."""
    return next((k for k in READINGS if k in eye), "right" if verdict == "agrees" else "")


def readings(rows: list[dict]) -> tuple[set, set]:
    """The frames that stand clear at the turn they are published at, and at another."""
    turned = {r["airp_id"] for r in rows if r["clear"] and r["turn"] != 0}
    return {r["airp_id"] for r in rows if r["clear"]} - turned, turned


def grid_for(width_m: float) -> "pm.Grid":
    """`measure()`'s grid for a frame this wide: the cells across it, and the cells between two
    places, that a `bc5688` frame has, over every shift up to `pm.REACH_M`."""
    res = width_m / ACROSS
    size = math.ceil((ACROSS + 1) * 1.2 + 2 * pm.REACH_M / res)
    return pm.Grid(res, math.ceil(size / 32) * 32, pm.REACH_M, pm.SAME_M * res / pm.RES_M,
                   pm.BEARINGS, pm.SCALES)


def published_frames() -> list[dict]:
    """Every published frame once, from the windows, with its position in EPSG:3005 as published."""
    ids = set(pq.read_table(PUBLISHED, columns=["airp_id"])["airp_id"].to_pylist())
    rows = {}
    for path in sorted(WINDOWS.glob("*.parquet")):
        for r in pq.read_table(path, columns=COLUMNS).to_pylist():
            if r["in_window"] and r["airp_id"] in ids:
                rows.setdefault(r["airp_id"], r)
    if missing := ids - set(rows):
        raise SystemExit(f"{len(missing)} published frames are in no window, e.g. {min(missing)}")
    with pm.MANIFEST.open() as f:
        cogs = {int(r["airp_id"]): r["dest"].replace("data/raw/georef/", "data/stac/")
                for r in csv.DictReader(f)}
    rows = [rows[i] for i in sorted(rows)]
    xs, ys = transform("EPSG:4326", "EPSG:3005", [r["longitude"] for r in rows],
                       [r["latitude"] for r in rows])
    return [{**r, "x": x + (r["shift_x_m_3005"] or 0), "y": y + (r["shift_y_m_3005"] or 0),
             "cog": cogs[r["airp_id"]]} for r, x, y in zip(rows, xs, ys)]


def score(job: tuple) -> list[dict]:
    """One frame at each of `quarters` (quarter turns anticlockwise it is redrawn first)."""
    frame, kind, survey, refs, grid, quarters = job
    x, y = pm.centre(frame["cog"])
    a, m, west, north = pm.load(frame["cog"], grid.res_m)
    ref = pm.mosaic([pm.load(r["cog"], grid.res_m) for r in refs], x, y, grid)
    rolls = " ".join(sorted({r["film_roll"] for r in refs}))
    keep = {k: frame[k] for k in ("airp_id", "film_roll", "frame_number", "photo_year", "dem_elev_sd")}
    out = []
    for q in quarters:
        b, n = np.rot90(a, q), np.rot90(m, q)
        # Turned about its own centre, so an oblong frame's west and north edges move.
        w = west + (a.shape[1] - b.shape[1]) * grid.res_m / 2
        t = north - (a.shape[0] - b.shape[0]) * grid.res_m / 2
        got = pm.measure((b, n, w, t), ref, grid)
        out.append({**keep, "reference": kind, "survey": survey, "width_m": round(ACROSS * grid.res_m),
                    "reference_frames": len(refs), "reference_rolls": rolls,
                    "drawn_turned": 90 * q, **got, "clear": pm.clear(got)})
    return out


def jobs(rolls: dict, places: Places, kinds=("digital", "film"), relief: str = "most") -> list[tuple]:
    """A job for each picked frame of each roll, on each survey it can be laid on."""
    out = []
    for roll in sorted(rolls):
        of = {r["airp_id"]: k for r in rolls[roll] if (k := reference(r, places, kinds))}
        for r in pick(rolls[roll], of, relief):
            out += frame_jobs(r, places, of[r["airp_id"]])
    return out


def frame_jobs(r: dict, places: Places, kind: str) -> list[tuple]:
    with pm.rasterio.open(r["cog"]) as d:
        grid = grid_for(max(d.bounds.right - d.bounds.left, d.bounds.top - d.bounds.bottom))
    # A digital frame is 2.7 to 5.5 km across, so one centred just past this can still show a strip at
    # the mosaic's rim, and is left out. The controls and the committed tables were made with it.
    laid = surveys(r, places, kind, within=grid.size * grid.res_m / 2 + 2200)
    return [(r, kind, survey, refs, grid, (0,)) for survey, refs in sorted(laid.items())]


def table(path: Path) -> list[dict]:
    with path.open() as f:
        return list(csv.DictReader(line for line in f if not line.startswith("#")))


def write(path: Path, note: str, rows: list[dict]) -> None:
    with path.open("w", newline="") as f:
        f.write(f"# {note}, by data-raw/rotation_screen-reference.py, #88\n")
        w = csv.DictWriter(f, fieldnames=list(rows[0]), lineterminator="\n")
        w.writeheader()
        w.writerows({k: round(v, 3) if isinstance(v, float) else v for k, v in r.items()} for r in rows)


def typed(r: dict) -> dict:
    """A row of the frame table as `verdict()` reads it. `clear` is the run's own answer: judged
    again from the table's rounded scores, a lead at the margin can come out the other way."""
    return {**r, "turn": int(r["turn"]), "clear": {"True": True, "False": False}[r["clear"]]}


def eye_table() -> list[dict]:
    return table(EYE) if EYE.exists() else []


def refuse_stray(rolls: dict, rows: list[dict]) -> None:
    if stray := {r["film_roll"] for r in rows} - set(rolls):
        raise SystemExit(f"Not published on {ASSUMED}: {', '.join(sorted(stray))}")


def refuse_odd(eye: list[dict]) -> None:
    if odd := {r["reading"] for r in eye} - set(READINGS):
        raise SystemExit(f"{EYE} holds a reading that is not one of {READINGS}: {', '.join(sorted(odd))}")


def roll_rows(rolls: dict, scored: list[dict], eye: list[dict]) -> list[dict]:
    """One row per assumed roll: its verdict from the score, and what was read by eye."""
    refuse_stray(rolls, scored + eye)
    refuse_odd(eye)
    by, seen = defaultdict(list), defaultdict(list)
    for r in scored:
        by[r["film_roll"]].append(r)
    for r in eye:
        seen[r["film_roll"]].append(r["reading"])
    out = []
    for roll in sorted(rolls):
        rows = by[roll]
        right, turned = readings(rows)
        out.append({"film_roll": roll, "photo_year": min(r["photo_year"] for r in rolls[roll]),
                    "frames": len(rolls[roll]), "rotation": rolls[roll][0]["rotation"],
                    "scored": len({r["airp_id"] for r in rows}), "clear_as_published": len(right),
                    "clear_turned": len(turned),
                    "verdict": verdict(rows), "read_by_eye": len(seen[roll]),
                    "eye": " ".join(sorted(set(seen[roll]))),
                    "outcome": outcome(verdict(rows), seen[roll])})
    return out


def write_rolls(out: list[dict]) -> None:
    write(ROLLS_OUT, "Each film roll published on an assumed rotation, scored and read by eye", out)
    for column in ("verdict", "outcome"):
        n = Counter(r[column] or "still to read" for r in out)
        print(f"{len(out)} rolls by {column}: " + ", ".join(f"{k} {n[k]}" for k in sorted(n)))
    print(f"-> {ROLLS_OUT}")


def control_rolls(rows: list[dict], places: Places) -> dict:
    """`CONTROL_ROLLS` rolls of known rotation: those found turned before, the rest drawn by `SEED`."""
    known = defaultdict(list)
    for r in rows:
        if r["rotation_source"] in KNOWN:
            known[r["film_roll"]].append(r)
    can = sorted(k for k, v in known.items() if sum(reference(r, places) is not None for r in v) >= 2)
    first = [k for k in TURNED_BEFORE if k in can]
    rest = [k for k in can if k not in first]
    drawn = random.Random(SEED).sample(rest, min(len(rest), CONTROL_ROLLS - len(first)))
    print(f"Controls: {len(first) + len(drawn)} of {len(can)} known rolls with two frames to score; "
          f"found turned before and in it: {', '.join(first)}")
    return {k: known[k] for k in first + drawn}


def run(todo: list[tuple], workers: int, log: Path) -> list[dict]:
    log.mkdir(parents=True, exist_ok=True)
    rows, start = [], dt.datetime.now()
    with ProcessPoolExecutor(workers) as pool, (log / "progress.log").open("w") as f:
        for i, part in enumerate(pool.map(score, todo), 1):
            rows += part
            for r in part:
                print(i, len(todo), int((dt.datetime.now() - start).total_seconds()), r["film_roll"],
                      r["frame_number"], r["photo_year"], r["survey"], "drawn", r["drawn_turned"], "reads",
                      r["turn"], "clear" if r["clear"] else "-", f"{r['width_m']} m",
                      *(f"{r[f'score_{t}']:.3f}" for t in pm.TURNS), f"{r['score_elsewhere']:.3f}",
                      file=f, flush=True)
    return rows


def report(got: list[dict]) -> list[str]:
    """How rows scored on known ground read: by kind of reference, by frame width, and drawn turned."""
    lead = lambda r: r[f"score_{r['turn']}"] - r["score_0"]
    lines = []
    for kind in sorted({r["reference"] for r in got}):
        part = [r for r in got if r["reference"] == kind and r["drawn_turned"] == 0]
        by = defaultdict(list)
        for r in part:
            by[r["film_roll"]].append(r)
        n = Counter(verdict(v) for v in by.values())
        lines.append(f"{kind}: {len(by)} rolls, " + ", ".join(f"{k} {n[k]}" for k in sorted(n))
                     + f"; most a wrong turn led the published one by {max(map(lead, part)):.3f}")
        for low, high in ((0, 3000), (3000, 5000), (5000, 9000), (9000, 1e9)):
            w = [r for r in part if low <= r["width_m"] < high]
            lines.append(f"  {low / 1000:.0f} km and wider: {len(w)} rows, {sum(r['turn'] == 0 for r in w)} at the "
                         f"published turn, {sum(r['clear'] and r['turn'] == 0 for r in w)} of them clear; "
                         f"{sum(r['clear'] and r['turn'] != 0 for r in w)} clear at another")
    drawn = [r for r in got if r["drawn_turned"]]
    base = {(r["airp_id"], r["survey"]): r["turn"] for r in got if not r["drawn_turned"]}
    same = sum(r["turn"] == (base[r["airp_id"], r["survey"]] + r["drawn_turned"]) % 360 for r in drawn)
    return lines + [f"drawn turned: {same} of {len(drawn)} read turned by as much"]


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--workers", type=int, default=5)
    ap.add_argument("--controls", action="store_true", help="score rolls of known rotation instead")
    ap.add_argument("--rolls", action="store_true", help=f"write {ROLLS_OUT} from {FRAMES_OUT} and {EYE}")
    ap.add_argument("--limit", type=int, help="score only this many frames, spread over the list; writes no table")
    ap.add_argument("--frames", type=int, nargs="+", help="score these film frames, whatever their label")
    ap.add_argument("--relief", choices=("most", "least"), default="most", help="which frames of a roll to score")
    args = ap.parse_args(argv)
    log = LOGS / dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")

    rows = published_frames()
    places = Places(rows)
    assumed = defaultdict(list)
    for r in rows:
        if r["rotation_source"] == ASSUMED:
            assumed[r["film_roll"]].append(r)
    print(f"{len(assumed)} rolls published on {ASSUMED}, {sum(map(len, assumed.values()))} frames")
    if args.rolls:
        write_rolls(roll_rows(assumed, [typed(r) for r in table(FRAMES_OUT)], eye_table()))
        return 0
    if args.controls:
        rolls = control_rolls(rows, places)
        todo = jobs(rolls, places, ("digital",), args.relief) + jobs(rolls, places, ("film",), args.relief)
        for i in range(0, len(todo), max(1, len(todo) // 3))[:3]:
            todo[i] = (*todo[i][:-1], (0, 1, 2, 3))
    elif args.frames:
        named = [r for r in rows if r["airp_id"] in args.frames and r["rotation_source"]]
        if len(named) < len(args.frames):
            raise SystemExit(f"Not a published film frame: {set(args.frames) - {r['airp_id'] for r in named}}")
        todo = [j for r in named for k in LIMIT if reference(r, places, (k,)) for j in frame_jobs(r, places, k)]
        if lone := {r["airp_id"] for r in named} - {j[0]["airp_id"] for j in todo}:
            print(f"No reference near enough, not scored: {', '.join(map(str, sorted(lone)))}")
        if not todo:
            return 1
    else:
        # Before hours of scoring and any write: every roll in a table this run would replace, or
        # join, must still be here, or the new table would lose it without a word.
        old = {p: table(p) if p.exists() else [] for p in (FRAMES_OUT, ROLLS_OUT, EYE)}
        refuse_stray(assumed, [r for rows_ in old.values() for r in rows_])
        refuse_odd(old[EYE])
        todo = jobs(assumed, places, relief=args.relief)
    if args.limit:
        todo = todo[::max(1, len(todo) // args.limit)][:args.limit]
    print(f"{len(todo)} frames to score -> {log}", flush=True)
    got = run(todo, args.workers, log)
    if args.controls or args.limit or args.frames:
        write(log / "scored.csv", "Frames scored, and no table made", got)
        for line in report(got):
            print(line)
        return 0
    out = roll_rows(assumed, got, eye_table())  # may refuse an eye table edited since the start: neither is written
    write(FRAMES_OUT, "Frames of rolls on an assumed rotation, scored at four turns on known ground",
          [{k: v for k, v in r.items() if k != "drawn_turned"} for r in got])
    print(f"{len(got)} frames -> {FRAMES_OUT}")
    write_rolls(out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
