"""data-raw/rotation_screen-reference.py: the turn it reads, what passes a roll, what it may lean on (#88)."""

import importlib.util
import pickle
import random
from pathlib import Path

import numpy as np
import pytest

_spec = importlib.util.spec_from_file_location(
    "rotation_screen", Path(__file__).parents[1] / "data-raw" / "rotation_screen-reference.py")
rs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rs)
pm = rs.pm

W, N = 950000.0, 1050000.0
GRID = pm.Grid(res_m=20.0, size=240, reach_m=1000.0, same_m=250.0, bearings=(-3, 0, 3), scales=(0.97, 1.0))


def ground(seed: int) -> np.ndarray:
    z = np.random.default_rng(seed).normal(size=(240, 240))
    return pm.box_mean(pm.box_mean(z, 2), 1) * 400 + 120


def whole(img, west=W, north=N) -> tuple:
    mask = np.ones(img.shape, bool)
    return pm.flatten(img, mask), mask, west, north


@pytest.mark.parametrize("drawn, reads", [(0, 0), (1, 90), (2, 180), (3, 270)])
def test_a_frame_drawn_turned_reads_that_turn_clear(drawn, reads):
    """`drawn` quarter turns anticlockwise need `reads` degrees clockwise to put right."""
    z = ground(1)
    a, m, w, n = whole(np.rot90(z[80:160, 90:170], drawn), W + 90 * 20, N - 80 * 20)
    r = pm.measure((a, m, w, n), whole(z), GRID)
    assert r["turn"] == reads and pm.clear(r)


def test_other_ground_reads_undecided():
    z = ground(2)[80:160, 90:170]
    assert not pm.clear(pm.measure(whole(z, W + 90 * 20, N - 80 * 20), whole(ground(3)), GRID))


def scored(turn=0, by=0.1, **kw):
    s = {f"score_{t}": 0.3 if t == turn else 0.3 - by for t in pm.TURNS}
    r = {"turn": turn, "score_elsewhere": 0.0, **s, **kw}
    return {**r, "clear": pm.clear(r)}


def test_a_win_under_the_margin_or_another_place_as_good_is_not_clear():
    assert pm.clear(scored(90, by=pm.MARGIN + 0.001))
    assert not pm.clear(scored(90, by=pm.MARGIN - 0.001))
    assert not pm.clear({**scored(0), "score_elsewhere": 0.29})


@pytest.mark.parametrize("rows, want", [
    ([scored(), scored()], "agrees"),
    ([scored(), scored(), scored(90, by=0.01)], "agrees"),       # the third is not clear
    ([scored(), scored(by=0.01), scored(by=0.01)], "undecided"),  # one clear is not two
    ([scored(180)], "candidate"),
    ([scored(), scored(), scored(270)], "candidate"),            # a clear turn is never outvoted
    ([scored(by=0.01), scored(90, by=0.01)], "undecided"),
    ([scored()], "no_reference"),                                # fewer than two could be scored
    ([], "no_reference"),
])
def test_verdict(rows, want):
    assert rs.verdict([{**r, "airp_id": i} for i, r in enumerate(rows)]) == want


def test_two_surveys_of_one_frame_are_one_frame_and_one_that_reads_it_turned_wins():
    one = [scored(airp_id=1), scored(airp_id=1)]
    assert rs.verdict(one) == "no_reference"
    assert rs.verdict(one + [scored(airp_id=2, by=0.01)]) == "undecided"
    assert rs.verdict([scored(airp_id=1), scored(airp_id=2), scored(180, airp_id=2)]) == "candidate"


def test_a_turn_or_a_place_that_could_not_be_tried_is_not_beaten():
    assert not pm.clear({**scored(), "score_90": -1.0})
    assert not pm.clear({**scored(), "score_elsewhere": -1.0})


def test_a_job_reaches_a_worker():
    g = rs.grid_for(4000.0)
    assert pickle.loads(pickle.dumps(g)) == g


def frame(i, x=0.0, y=0.0, roll="bc80001", source="assumed_by_series", line=1, relief=100.0, number=None,
          year=2013):
    return {"airp_id": i, "photo_year": year, "film_roll": roll, "frame_number": i if number is None else number, "x": x, "y": y,
            "rotation_source": source, "flight_line_segment_id": line, "dem_elev_sd": relief}


@pytest.mark.parametrize("source, kind", [
    (None, "digital"), ("measured", "film"), ("reviewed", "film"),
    ("assumed_by_series", None), ("disputed", None)])
def test_only_a_digital_frame_or_a_known_roll_is_a_reference(source, kind):
    ref = frame(2, 500.0, roll="bcd13304" if source is None else "bc7325", source=source)
    places = rs.Places([frame(1), ref])
    assert rs.reference(frame(1), places) == kind
    if kind:
        assert [r["airp_id"] for v in rs.surveys(frame(1), places, kind, 9000.0).values() for r in v] == [2]


def test_each_digital_year_near_enough_is_laid_apart():
    d = lambda i, x, year: frame(i, x, roll=f"bcd{year}", source=None, year=year)
    places = rs.Places([d(2, 900.0, 2013), d(3, 3000.0, 2013), d(4, 1200.0, 2019), d(5, 2000.0, 2018)])
    got = rs.surveys(frame(1), places, "digital", 5000.0)
    assert {k: [r["airp_id"] for r in v] for k, v in got.items()} == {"2013": [2, 3], "2019": [4]}


def test_a_roll_is_never_its_own_reference():
    f, g = frame(1, source="measured"), frame(2, 100.0, source="measured")
    assert rs.reference(f, rs.Places([f, g])) is None


def test_the_reference_must_be_near_and_digital_comes_first():
    film = frame(2, 100.0, roll="bc7325", source="measured")
    digital = lambda x: frame(3, x, roll="bcd13304", source=None)
    assert rs.reference(frame(1), rs.Places([film, digital(1400.0)])) == "digital"
    assert rs.reference(frame(1), rs.Places([film, digital(1600.0)])) == "film"
    assert rs.reference(frame(1), rs.Places([{**film, "x": 1100.0}])) is None


def test_the_same_frames_are_picked_whatever_order_they_come_in():
    rows = [frame(i, relief=float(i % 7), line=i // 10) for i in range(40)]
    want = [r["airp_id"] for r in rs.pick(rows, {r["airp_id"]: "digital" for r in rows})]
    assert len(want) == 3
    for seed in range(5):
        mixed = random.Random(seed).sample(rows, len(rows))
        assert [r["airp_id"] for r in rs.pick(mixed, {r["airp_id"]: "digital" for r in rows})] == want


def test_frames_come_from_different_lines_then_apart_then_anywhere():
    kinds = lambda rows: {r["airp_id"]: "digital" for r in rows}
    three = [frame(1, relief=90), frame(2, relief=80), frame(20, line=2, relief=10), frame(30, line=3, relief=5)]
    assert [r["airp_id"] for r in rs.pick(three, kinds(three))] == [1, 20, 30]
    one = [frame(1, relief=90), frame(2, relief=80), frame(6, relief=10), frame(12, relief=5)]
    assert [r["airp_id"] for r in rs.pick(one, kinds(one))] == [1, 6, 12]
    close = [frame(1, relief=90), frame(2, relief=None)]
    assert [r["airp_id"] for r in rs.pick(close, kinds(close))] == [1, 2]


def test_a_frame_with_a_digital_reference_is_picked_before_one_with_film_and_never_one_with_neither():
    rows = [frame(1, relief=90), frame(10, relief=10), frame(20, relief=5), frame(30, relief=99)]
    assert [r["airp_id"] for r in rs.pick(rows, {1: "film", 10: "digital", 20: "digital"})] == [10, 20, 1]


@pytest.mark.parametrize("width", [2090.0, 4680.0, 17950.0])
def test_the_grid_fits_the_frame_and_leaves_room_for_every_shift(width):
    g = rs.grid_for(width)
    side = int(np.ceil(width / g.res_m) * 1.2)
    assert g.size >= side + 2 * g.reach_m / g.res_m
    assert g.same_m / g.res_m == pytest.approx(pm.SAME_M / pm.RES_M)  # as many cells as on bc5688


@pytest.mark.parametrize("verdict, eye, want", [
    ("agrees", [], "right"),
    ("agrees", ["turned"], "turned"),                   # the eye is never outvoted by the score
    ("undecided", ["right", "unreadable"], "right"),
    ("undecided", ["right", "turned"], "turned"),
    ("undecided", ["off_ground", "off_ground"], "off_ground"),
    ("undecided", ["off_ground", "right"], "right"),    # one frame on its ground settles the roll's turn
    ("no_reference", ["unreadable"], "unreadable"),
    ("undecided", [], ""),                              # owed a reading
    ("candidate", [], ""),
])
def test_outcome(verdict, eye, want):
    assert rs.outcome(verdict, eye) == want


def test_a_roll_owed_a_reading_is_named_and_an_unknown_reading_refused(capsys):
    rolls = {"bc1": [frame(1, roll="bc1") | {"rotation": 90}]}
    rows = rs.roll_rows(rolls, [], [])
    assert [(r["film_roll"], r["outcome"]) for r in rows] == [("bc1", "")]
    with pytest.raises(SystemExit, match="fine"):
        rs.roll_rows(rolls, [], [{"film_roll": "bc1", "reading": "fine"}])


def test_a_row_keeps_the_answer_its_run_gave_not_one_from_rounded_scores():
    r = {k: str(v) for k, v in scored(by=pm.MARGIN + 0.01).items()}
    assert rs.typed({**r, "clear": "False"})["clear"] is False and rs.typed({**r, "clear": "True"})["clear"] is True


@pytest.mark.parametrize("name, roll, reading, says", [
    ("EYE", "bc9", "right", "bc9"), ("ROLLS_OUT", "bc9", "", "bc9"), ("FRAMES_OUT", "bc9", "", "bc9"),
    ("EYE", "bc80001", "rihgt", "rihgt")])
def test_a_full_run_refuses_what_it_would_lose_or_cannot_read_before_it_scores(
        monkeypatch, tmp_path, name, roll, reading, says):
    for n in ("EYE", "ROLLS_OUT", "FRAMES_OUT"):
        monkeypatch.setattr(rs, n, tmp_path / n)
    (tmp_path / name).write_text(f"# note\nfilm_roll,reading\n{roll},{reading}\n")
    monkeypatch.setattr(rs, "published_frames", lambda: [frame(1)])
    monkeypatch.setattr(rs, "jobs", lambda *a, **k: pytest.fail("scored first"))
    with pytest.raises(SystemExit, match=says):
        rs.main([])


def test_an_eye_table_spoiled_while_a_run_scores_leaves_both_tables_as_they_were(monkeypatch, tmp_path):
    for n in ("EYE", "ROLLS_OUT", "FRAMES_OUT"):
        monkeypatch.setattr(rs, n, tmp_path / n)
    f = {**frame(1), "rotation": 90}
    monkeypatch.setattr(rs, "published_frames", lambda: [f])
    monkeypatch.setattr(rs, "jobs", lambda *a, **k: [()])

    def spoil(*a):
        rs.EYE.write_text("# note\nfilm_roll,reading\nbc9,right\n")
        return [{**scored(airp_id=1), "film_roll": f["film_roll"]}]
    monkeypatch.setattr(rs, "run", spoil)
    with pytest.raises(SystemExit, match="bc9"):
        rs.main([])
    assert not rs.FRAMES_OUT.exists() and not rs.ROLLS_OUT.exists()


def test_a_named_frame_with_no_reference_is_said_and_not_scored(monkeypatch, capsys):
    monkeypatch.setattr(rs, "published_frames", lambda: [frame(1)])
    assert rs.main(["--frames", "1"]) == 1
    assert "not scored: 1" in capsys.readouterr().out


def test_every_committed_roll_has_an_outcome_and_its_table_follows_from_the_other_two():
    if not rs.ROLLS_OUT.exists():
        pytest.skip("the screen has not run")
    rolls = rs.table(rs.ROLLS_OUT)
    assert all(r["outcome"] for r in rolls)
    by = {r["film_roll"]: r for r in rolls}
    eye, scored = rs.table(rs.EYE), [rs.typed(r) for r in rs.table(rs.FRAMES_OUT)]
    assert len({r["airp_id"] for r in eye}) == len(eye)          # one row per frame read
    assert {r["film_roll"] for r in eye} | {r["film_roll"] for r in scored} <= set(by)
    for name, r in by.items():
        v = rs.verdict([s for s in scored if s["film_roll"] == name])
        assert (v, rs.outcome(v, [e["reading"] for e in eye if e["film_roll"] == name])) == (r["verdict"], r["outcome"])
