"""data-raw/placement_measure-digital.py: the shift it returns, its sign, and when it refuses (#82)."""

import importlib.util
from pathlib import Path

import numpy as np
import pytest

_spec = importlib.util.spec_from_file_location(
    "placement_measure", Path(__file__).parents[1] / "data-raw" / "placement_measure-digital.py")
pm = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(pm)

W, N = 950000.0, 1050000.0  # the reference's north-west corner


@pytest.fixture(autouse=True)
def small(monkeypatch):
    """A smaller grid and fewer candidates: the arithmetic is the same."""
    monkeypatch.setattr(pm, "SIZE", 240)
    monkeypatch.setattr(pm, "REACH_M", 800.0)
    monkeypatch.setattr(pm, "BEARINGS", (-3, 0, 3))
    monkeypatch.setattr(pm, "SCALES", (0.94, 1.0))


def ground(seed: int) -> np.ndarray:
    z = np.random.default_rng(seed).normal(size=(240, 240))
    return pm.box_mean(pm.box_mean(z, 2), 1) * 400 + 120


def whole(img, west=W, north=N) -> tuple:
    mask = np.ones(img.shape, bool)
    return pm.flatten(img, mask), mask, west, north


def pair(seed_film=1, seed_ref=1, east=-240.0, north=480.0):
    """A film frame cut from row 80, column 90, whose catalogue position is out: it is drawn
    so that moving it by (east, north) lays it on its ground."""
    ref, cut = ground(seed_ref), ground(seed_film)[80:160, 90:170]
    return whole(cut, W + 90 * pm.RES_M - east, N - 80 * pm.RES_M - north), whole(ref)


def test_the_returned_shift_moves_the_film_frame_onto_its_ground():
    film, ref = pair()
    r = pm.measure(film, ref)
    assert r["turn"] == 0
    # Applied as 03 applies it, added to the west and north edges, the frame's top-left
    # pixel sits on the pixel it was cut from.
    col = (film[2] + r["shift_x_m_3005"] - W) / pm.RES_M
    row = (N - (film[3] + r["shift_y_m_3005"])) / pm.RES_M
    assert (round(row), round(col)) == (80, 90)
    assert pm.confident([{**r, "survey": "2019"}])


def test_a_frame_too_large_and_off_its_bearing_is_still_found():
    film, ref = pair()
    a, m, west, north = film
    img, ok = pm.turned(a, m, 3, 1 / 0.94, 80)
    r = pm.measure((img, ok, west, north), ref)
    assert r["turn"] == 0 and r["scale"] == pytest.approx(0.94, abs=0.02)
    assert r["bearing_change"] == pytest.approx(-3, abs=1.6)
    assert np.hypot(r["shift_x_m_3005"] + 240, r["shift_y_m_3005"] - 480) <= 2 * pm.RES_M


def test_a_frame_scanned_a_quarter_turn_out_is_reported_at_its_turn_and_not_used():
    (a, m, west, north), ref = pair()
    r = pm.measure((np.rot90(a), np.rot90(m), west, north), ref)  # drawn 90 anticlockwise
    assert r["turn"] == 90
    assert not pm.confident([{**r, "survey": "2019"}])


def test_unrelated_ground_gives_no_confident_answer():
    rows = [pm.measure(*pair(seed_film=s, seed_ref=s + 10)) for s in (1, 2)]
    assert not pm.confident([{**r, "survey": v} for r, v in zip(rows, pm.SURVEYS)])
    assert not any(pm.confident([{**r, "survey": "2019"}]) for r in rows)


def row(x, y, turn=0, score=0.2, other=0.18, survey="2019"):
    return {"survey": survey, "turn": turn, "shift_x_m_3005": x, "shift_y_m_3005": y, "score_elsewhere": other,
            **{f"score_{t}": score if t == turn else other for t in pm.TURNS}}


def other(*args, **kw):
    return row(*args, survey="2013", **kw)


@pytest.mark.parametrize("rows, want", [
    ([row(0, 1600), other(90, 1650)], True),                             # two weak ones agree
    ([row(0, 1600), other(400, 1600)], False),                           # two weak ones do not
    ([row(0, 1600, score=0.3), other(900, 0)], True),                    # ours clear, the other weak
    ([row(900, -900), other(0, 1600, score=0.3)], False),                # the other clear, ours elsewhere
    ([row(200, 1600), other(0, 1600, score=0.3)], True),                 # the other clear, ours with it
    ([row(0, 1600, turn=90), other(0, 1600, score=0.3)], False),         # the other clear, ours turned
    ([other(0, 1600, score=0.3)], False),                                # no row of ours to use
    ([row(0, 1600, score=0.3), other(900, 0, score=0.3)], False),        # two clear, apart
    ([row(0, 1600, score=0.3), other(220, 1600, score=0.3)], True),      # two clear, a survey apart
    ([row(0, 1600), other(220, 1600)], False),                           # two weak, a survey apart
    ([row(0, 1600)], False),                                             # one weak one
    ([row(0, 1600, turn=90, score=0.3), other(0, 1600, turn=90)], False),  # another turn
    ([], False),
])
def test_confident(rows, want):
    assert pm.confident(rows) is want


def table(n, x, y, confident=True, turn=0, survey="2019"):
    return {"airp_id": str(1000 + n), "frame_number": str(n), "survey": survey, "turn": str(turn),
            "shift_x_m_3005": str(x), "shift_y_m_3005": str(y), "confident": str(confident)}


def test_shifts_keep_a_confident_frame_and_put_the_rest_on_their_line(monkeypatch):
    monkeypatch.setattr(pm, "LINES", ((1, 5),))
    rows = [table(1, 9999, 9999, confident=False, turn=270), table(2, -20, 1100), table(3, -30, 1200),
            table(4, -40, 1300), table(5, 0, 0, confident=False), table(2, 7, 7, survey="2013")]
    got = {r["frame_number"]: r for r in pm.shifts(rows)}
    assert [got[n]["placement_source"] for n in range(1, 6)] == [
        "roll_model", "correlator", "correlator", "correlator", "roll_model"]
    assert (got[2]["shift_x_m_3005"], got[2]["shift_y_m_3005"]) == (-20, 1100)
    assert (got[1]["shift_x_m_3005"], got[1]["shift_y_m_3005"]) == pytest.approx((-10, 1000))
    assert (got[5]["shift_x_m_3005"], got[5]["shift_y_m_3005"]) == pytest.approx((-50, 1400))


def test_shifts_refuse_a_line_with_too_few_or_turned_frames(monkeypatch):
    monkeypatch.setattr(pm, "LINES", ((1, 3),))
    with pytest.raises(SystemExit, match="2 confident"):
        pm.shifts([table(1, 0, 0), table(2, 0, 0), table(3, 0, 0, confident=False)])
    with pytest.raises(SystemExit, match="not at turn 0"):
        pm.shifts([table(1, 0, 0), table(2, 0, 0), table(3, 0, 0, turn=90)])


def test_the_committed_corrections_come_from_the_committed_table():
    root = Path(__file__).parents[1]
    read = lambda p: list(pm.csv.DictReader(x for x in (root / p).open() if not x.startswith("#")))
    got = read(pm.SHIFTS)
    assert got == [{k: str(v) for k, v in r.items()} for r in pm.shifts(read(pm.OUT))]
    assert [int(r["frame_number"]) for r in got] == list(pm.FRAMES)


def test_the_committed_table_calls_a_frame_confident_by_the_rule():
    with (Path(__file__).parents[1] / pm.OUT).open() as f:
        rows = list(pm.csv.DictReader(x for x in f if not x.startswith("#")))
    num = lambda r: {k: v if k in ("survey", "confident") else float(v) for k, v in r.items()} | {
        "turn": int(r["turn"])}
    for n in pm.FRAMES:
        mine = [r for r in rows if r["frame_number"] == str(n)]
        assert {r["confident"] for r in mine} == {str(pm.confident([num(r) for r in mine]))}, n
