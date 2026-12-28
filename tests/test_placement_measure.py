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
    assert pm.confident([r])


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
    assert not pm.confident([r])


def test_unrelated_ground_gives_no_confident_answer():
    rows = [pm.measure(*pair(seed_film=s, seed_ref=s + 10)) for s in (1, 2)]
    assert not pm.confident(rows)
    assert not any(pm.confident([r]) for r in rows)


def row(x, y, turn=0, score=0.2, other=0.18):
    return {"turn": turn, "shift_x_m_3005": x, "shift_y_m_3005": y, "score_elsewhere": other,
            **{f"score_{t}": score if t == turn else other for t in pm.TURNS}}


@pytest.mark.parametrize("rows, want", [
    ([row(0, 1600), row(90, 1650)], True),                             # two weak ones agree
    ([row(0, 1600), row(400, 1600)], False),                           # two weak ones do not
    ([row(0, 1600, score=0.3), row(900, 0)], True),                    # one clear, one weak
    ([row(0, 1600, score=0.3), row(900, 0, score=0.3)], False),        # two clear, apart
    ([row(0, 1600)], False),                                           # one weak one
    ([row(0, 1600, turn=90, score=0.3), row(0, 1600, turn=90)], False),  # another turn
    ([], False),
])
def test_confident(rows, want):
    assert pm.confident(rows) is want
