"""data-raw/placement_measure-digital.py: the shift it returns, its sign, when it is not used, and what each
frame of a flight line then takes (#82, #91)."""

import hashlib
import importlib.util
import sys
from pathlib import Path

import numpy as np
import pytest

_spec = importlib.util.spec_from_file_location(
    "placement_measure", Path(__file__).parents[1] / "data-raw" / "placement_measure-digital.py")
pm = importlib.util.module_from_spec(_spec)
sys.modules[_spec.name] = pm  # a job's pm.Grid is pickled by this name
_spec.loader.exec_module(pm)

BC5688 = "f53066e9aad80fae7522522233a1fb3f8d9fa7c1264c9c1b24e19ad86b4f4c12"  # its 31 rows of corrections, as #82 committed them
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
    assert not pm.confident([{**r, "survey": v} for r, v in zip(rows, ("2019", "2013"))])
    assert not any(pm.confident([{**r, "survey": "2019"}]) for r in rows)


def row(x, y, turn=0, score=0.2, other=0.18, survey="2019", reach=2500.0):
    return {"survey": survey, "turn": turn, "reach_m": reach, "shift_x_m_3005": x, "shift_y_m_3005": y, "score_elsewhere": other,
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


def test_one_survey_that_stands_clear_is_enough_whichever_it_is():
    """21 of the 29 rolls of #91 have one survey, and it is not 2019."""
    rows = [other(0, 1600, score=0.3)]
    assert pm.confident(rows, "2013") and not pm.confident(rows) and not pm.confident(rows, "2012")
    assert not pm.confident([other(0, 1600)], "2013")


def test_a_match_at_the_rim_of_the_search_is_not_confident():
    """The true shift may lie past the reach. The 150 m are metres, whatever the frame's width."""
    assert pm.confident([row(0, 2349, score=0.3)])
    assert not pm.confident([row(0, 2351, score=0.3)])
    assert pm.confident([row(0, 2351, score=0.3, reach=4500.0)])


def test_the_rim_is_measured_from_where_the_search_was_centred():
    """A later look is centred where a frame's neighbours put it, kilometres from the catalogue."""
    at = {"reach": 1000.0, "score": 0.3}
    moved = lambda x: {**row(x, 0, **at), "centre_x_m": -5000.0, "centre_y_m": 0.0}
    assert pm.confident([moved(-5849)]) and not pm.confident([moved(-5851)])
    assert not pm.confident([row(-5849, 0, **at)])


def test_a_later_look_gives_the_whole_shift_from_the_catalogue(monkeypatch):
    """The film is moved to the centre, searched about it, and the centre is added back."""
    film, ref = pair(east=-5240.0, north=480.0)
    monkeypatch.setattr(pm, "load", lambda path, res_m=None: {"film": film, "ref": ref}[path])
    monkeypatch.setattr(pm, "centre", lambda path: (film[2] + 40 * pm.RES_M, film[3] - 40 * pm.RES_M))
    job = lambda **c: ({**frame(1), "cog": "film", **c}, "digital", "2013", [{"cog": "ref"}], pm.default_grid(), (0,))
    got = pm.lay(job(centre_x_m=-5000.0, centre_y_m=400.0))
    assert np.hypot(got["shift_x_m_3005"] + 5240, got["shift_y_m_3005"] - 480) <= 2 * pm.RES_M
    assert (got["centre_x_m"], got["centre_y_m"]) == (-5000.0, 400.0) and pm.confident([got], "2013")


def test_a_survey_that_could_not_be_tried_never_agrees():
    untried = lambda x, y, survey: row(x, y, score=-1.0, other=-1.0, survey=survey)
    assert not pm.confident([untried(0, 1600, "2019")])
    assert not pm.confident([untried(0, 1600, "2019"), other(0, 1600)])
    assert not pm.confident([row(0, 1600), untried(0, 1600, "2013")])
    # Nor does it speak against two that do agree.
    assert pm.confident([row(0, 1600), other(0, 1600), untried(2000, 0, "2012")])


def frame(i, x=0.0, y=0.0, roll="bc80001", source="assumed_by_series", year=2013, **kw):
    return {"airp_id": i, "photo_year": year, "film_roll": roll, "frame_number": i, "x": x, "y": y,
            "cat_x": x, "cat_y": y, "cog": f"{i}.cog", "tif": f"{i}.tif", "rotation_source": source,
            "flight_line_segment_id": 1, "dem_elev_sd": 100.0, **kw}


def digital(i, x, year=2013):
    return frame(i, x, roll=f"bcd{year}", source=None, year=year)


@pytest.fixture
def wide(monkeypatch):
    """Every raster 4,000 m across, without opening one."""
    monkeypatch.setattr(pm, "extent", lambda path: (0.0, 0.0, 4000.0, 4000.0))


def test_references_are_digital_only_and_each_year_apart(wide):
    rows = [frame(1), frame(2, 100.0, roll="bc7325", source="measured"), digital(3, 900.0),
            digital(4, 3000.0), digital(5, 1200.0, 2019), digital(6, 2000.0, 2018)]
    jobs, lone = pm.jobs(rows, ["bc80001"])
    assert lone == [] and {j[2]: [r["airp_id"] for r in j[3]] for j in jobs} == {"2013": [3, 4], "2019": [5]}


def test_references_are_chosen_about_the_catalogue_position_and_the_film_read_from_its_geotiff(wide):
    """A frame already shifted is measured as it was before."""
    moved = frame(1, 5000.0, cat_x=0.0)
    jobs, lone = pm.jobs([moved, digital(2, 1000.0), digital(3, 5000.0, 2019)], ["bc80001"])
    assert [(j[0]["cog"], j[2]) for j in jobs] == [("1.tif", "2013")] and not lone


def test_a_frame_with_no_digital_frame_near_it_is_kept_as_one_row(wide):
    jobs, lone = pm.jobs([frame(1), frame(2, 9000.0), digital(3, 0.0)], ["bc80001"])
    assert [j[0]["airp_id"] for j in jobs] == [1]
    r, = [pm.lone_row(f) for f in lone]
    assert (r["airp_id"], r["survey"], r["digital_frames"], r["confident"]) == (2, "none", 0, False)
    assert r["turn"] == r["shift_x_m_3005"] == r["reach_m"] == "" and list(r) == pm.TABLE


def test_the_grid_follows_the_frame_and_the_reach():
    a, b, far = pm.grid_for(2000.0), pm.grid_for(8000.0), pm.grid_for(2000.0, 1600.0)
    assert b.res_m == 4 * a.res_m and a.reach_m == pm.REACH_M and far.reach_m == 1600.0
    for g, w in ((a, 2000.0), (b, 8000.0), (far, 2000.0)):
        assert g.size >= int(np.ceil(w / g.res_m) * 1.2) + 2 * g.reach_m / g.res_m


def table(n, x="", y="", confident=True, turn=0, survey="2019", roll="bc1", line="7", i=None, at=None):
    """A row of the table as read, all text. The catalogue steps 1,000 m east a frame, unless `at` says otherwise."""
    return {"airp_id": str(1000 + n if i is None else i), "frame_number": str(n), "survey": survey,
            "turn": str(turn), "shift_x_m_3005": str(x), "shift_y_m_3005": str(y),
            "confident": str(confident), "film_roll": roll, "flight_line_segment_id": line,
            "catalogue_x_m_3005": str(n * 1000.0 if at is None else at), "catalogue_y_m_3005": "0.0"}


def lone(n, **kw):
    return table(n, confident=False, survey="none", turn="", **kw)


def got(rows, **kw):
    return {int(r["airp_id"]): (r["placement_source"], r["shift_x_m_3005"], r["shift_y_m_3005"])
            for r in pm.shifts(rows, **kw)}


def test_shifts_keep_a_confident_frame_and_place_the_rest_by_their_neighbours():
    """The rest: a turned match, one not confident, no reference; past the confident and between."""
    rows = [table(1, 9999, 9999, confident=False, turn=270), table(2, -20, 1100), table(3, -30, 1200),
            lone(4), table(5, -50, 1400), table(6, 0, 0, confident=False)]
    out = got(rows)
    assert {i: v[0] for i, v in out.items()} == {
        1001: "roll_model", 1002: "correlator", 1003: "correlator", 1004: "roll_model",
        1005: "correlator", 1006: "roll_model"}
    assert out[1002][1:] == (-20, 1100)
    for i, want in {1001: (-10, 1000), 1004: (-40, 1300), 1006: (-60, 1500)}.items():
        assert out[i][1:] == pytest.approx(want)


def test_a_frame_farther_than_seven_from_a_match_stays():
    """As the owner settled it on 2027-01-02, past the last match and between two."""
    line = [table(1, 0, 900), table(2, 0, 900), table(3, 0, 900), lone(10), lone(11), lone(18), lone(19), table(26, 0, 900)]
    assert pm.PLACE == 7
    assert set(got(line)) == {1001, 1002, 1003, 1010, 1019, 1026}


def test_the_table_places_a_frame_by_corrected_positions_not_by_the_shifts():
    """The catalogue's step drops from 1,000 to 800 m at frame 3, and the plane's does not."""
    at = {1: 0, 2: 1000, 3: 2000, 4: 2800, 5: 3600, 6: 4400}
    sure = lambda n: table(n, (n - 1) * 1000 - at[n], 900, at=at[n])
    out = got([sure(2), lone(4, at=at[4]), sure(6), lone(3, at=at[3])])
    assert out[1004][1:] == pytest.approx((200, 900)) and out[1003][1:] == pytest.approx((0, 900))


def test_a_confident_frame_at_another_turn_refuses_its_line_by_name():
    with pytest.raises(SystemExit, match="bc1 line 7.*3.*not at turn 0"):
        pm.shifts([table(1, 0, 900), table(2, 0, 900), table(3, 0, 900, turn=90)])


def test_a_line_moves_only_past_the_bar():
    line = lambda y: [table(1, 0, 100), table(2, 0, y), table(3, 0, 100), lone(4)]
    assert got(line(500)) == {} and len(got(line(501))) == 4
    assert len(got(line(400), off_m=300)) == 4 and len(got(line(100), off_m=0)) == 4
    # An unsure frame past the bar moves nothing.
    assert got([table(1, 0, 100), table(2, 0, 900, confident=False), table(3, 0, 100)]) == {}


def test_a_frame_takes_the_survey_its_line_is_matched_on_most_and_another_where_that_has_none():
    old = [table(n, 0, 700, survey="2012") for n in (1, 2, 3)]
    new = lambda *ns: [table(n, 0, 900, survey="2013") for n in ns]
    ys = lambda rows: {i - 1000: v[2] for i, v in got(rows).items()}
    assert ys(old + new(1, 2)) == {1: 700, 2: 700, 3: 700}
    assert ys(old + new(1, 2, 3)) == {1: 900, 2: 900, 3: 900}   # the newer on a tie
    assert ys(old + new(3, 4)) == {1: 700, 2: 700, 3: 700, 4: 900}
    assert {v[0] for v in got(old + new(3, 4)).values()} == {"correlator"}


def test_bc5688_keeps_one_survey_and_a_straight_line():
    """As #82 published it: the imported table holds the same 31 rows, and a change here would clash."""
    rows = [table(n, 0, 1000 * n * n, roll="bc5688") for n in (1, 2, 3)] + [
        table(4, 0, 7, roll="bc5688", survey="2013")]
    out = got(rows)
    assert out[1004][0] == "roll_model" and out[1004][2] == pytest.approx(12666.7)


def test_two_rolls_and_two_lines_with_the_same_frame_numbers_stay_apart():
    rows = [table(n, 0, 900 * k, roll=roll, line=line, i=100 * k + n)
            for k, (roll, line) in enumerate((("bc1", "7"), ("bc1", "8"), ("bc2", "7")), 1) for n in (1, 2, 3)]
    out = got(rows + [lone(4, roll="bc2", line="7", i=304)])
    assert {i: v[2] for i, v in out.items()} == pytest.approx(
        {101: 900, 102: 900, 103: 900, 201: 1800, 202: 1800, 203: 1800, 301: 2700, 302: 2700, 303: 2700, 304: 2700})


def read(p):
    with (Path(__file__).parents[1] / p).open() as f:
        return list(pm.csv.DictReader(x for x in f if not x.startswith("#")))


def test_a_roll_in_the_table_is_measured_again_only_by_name(tmp_path, monkeypatch, wide):
    out = tmp_path / "t.csv"
    f = frame(1, roll="bc2")
    monkeypatch.setattr(pm, "published_frames", lambda: [f, frame(5, roll="bc3")])
    pm.write(out, "x", [dict.fromkeys(pm.TABLE, "") | {"film_roll": r, "airp_id": i, "frame_number": i}
                        for r, i in (("bc1", 9), ("bc2", 1), ("bc4", 7))])
    with pytest.raises(SystemExit, match="bc2"):
        pm.main(["--rolls", "bc2", "--out", str(out)])
    with pytest.raises(SystemExit, match="bc99"):
        pm.main(["--rolls", "bc99", "--out", str(out)])
    assert pm.main(["--rolls", "bc2", "bc3", "--replace", "--out", str(out)]) == 0
    assert [(r["film_roll"], r["airp_id"], r["survey"]) for r in read(out)] == [
        ("bc1", "9", ""), ("bc2", "1", "none"), ("bc3", "5", "none"), ("bc4", "7", "")]


def test_a_frame_is_placed_by_its_neighbours_corrected_positions():
    """The catalogue steps 1,000 m a frame to 3 and 800 m after, and the plane flew 1,000 throughout."""
    cat = {1: 0.0, 2: 1000.0, 3: 2000.0, 4: 2800.0, 5: 3600.0, 6: 4400.0, 7: 5200.0}
    sure = lambda *ns: {n: (cat[n], 0.0, (n - 1) * 1000.0 - cat[n], 50.0) for n in ns}
    place = lambda n, *ns: pm.placed_by(n, (cat[n], 0.0), sure(*ns))
    assert place(4, 2, 6) == pytest.approx((200, 50))      # between: the bend at 3 is allowed for
    assert place(7, 1, 2, 3) == pytest.approx((800, 50))   # past: and before any frame after it is matched
    assert place(7, 4, 5) == pytest.approx((400, 50))      # two are too few for a line: the nearest one's shift


def test_a_frame_found_is_a_neighbour_for_the_next_round(monkeypatch, tmp_path, wide):
    """Each round reaches `--next` frames further, and a frame whose place has not moved is not tried twice."""
    frames = [frame(n, n * 1000.0, roll="bc1", flight_line_segment_id=7) for n in range(1, 8)]
    monkeypatch.setattr(pm, "published_frames", lambda: frames + [digital(100 + n, n * 1000.0) for n in range(1, 8)])
    asked = []

    def run(todo, workers):
        asked.append([j[0]["airp_id"] for j in todo])
        return [pm.table_row(j[0], **row(0, 600, survey="2013"), digital_frames=1, confident=j[0]["airp_id"] != 7)
                for j in todo]
    monkeypatch.setattr(pm, "run", run)
    out = tmp_path / "t.csv"
    sure = pm.table_row(frames[0], **row(0, 600), digital_frames=1, confident=True)
    pm.write(out, "x", [sure] + [pm.lone_row(f) for f in frames[1:]])
    assert pm.main(["--along", "bc1", "--next", "2", "--out", str(out)]) == 0
    assert asked == [[2, 3], [4, 5], [6, 7]]
    assert [(r["frame_number"], r["confident"]) for r in read(out)] == [
        (str(n), str(n != 7)) for n in range(1, 8)]


def test_the_committed_corrections_come_from_the_committed_table():
    committed = read(pm.SHIFTS)
    assert committed == [{k: str(v) for k, v in r.items()} for r in pm.shifts(read(pm.OUT))]
    assert len({r["airp_id"] for r in committed}) == len(committed)
    # bc5688's 31, as #82 published them.
    first = committed[:31]
    assert [r["airp_id"] for r in first] == [str(i) for i in range(1284853, 1284884)]
    assert {r["film_roll"] for r in first} == {"bc5688"} != {r["film_roll"] for r in committed[31:]}
    assert hashlib.sha256("\n".join(",".join(r.values()) for r in first).encode()).hexdigest() == BC5688


def test_the_committed_table_calls_a_bc5688_frame_confident_by_the_rule():
    """bc5688 alone: for another roll the column is the run's own answer, and worked out again
    from rounded scores a lead at the margin can come out the other way."""
    text = ("survey", "confident", "film_roll")
    num = lambda r: {k: v if k in text else float(v) for k, v in r.items()} | {"turn": int(r["turn"])}
    rows = [num(r) for r in read(pm.OUT) if r["film_roll"] == "bc5688"]
    assert len(rows) == 62
    for r in rows:
        mine = [q for q in rows if q["airp_id"] == r["airp_id"]]
        assert r["confident"] == str(pm.confident(mine, r["survey"])), (r["frame_number"], r["survey"])


def test_the_committed_table_has_a_frame_once_for_each_survey_and_its_line():
    rows = read(pm.OUT)
    assert len({(r["airp_id"], r["survey"]) for r in rows}) == len(rows)
    assert all(r["flight_line_segment_id"] for r in rows)
