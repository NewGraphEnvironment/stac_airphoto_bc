"""Tests for scripts/window_agree-check.py (#64): what stops 02 before it deletes.

Synthetic windows, so they run on a fresh clone with no data.
"""

import importlib.util
import sys
from pathlib import Path

import pyarrow as pa
import pyarrow.parquet as pq
import pytest

SCRIPTS = Path(__file__).resolve().parents[1] / "scripts"
sys.path.insert(0, str(SCRIPTS))
import cog_worker  # noqa: E402

_spec = importlib.util.spec_from_file_location("window_agree", SCRIPTS / "window_agree-check.py")
wa = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(wa)
COG = cog_worker._module()
SHA = "abcdef123456"


def frame(airp_id, **over):
    row = {k: None for k in (*COG.CATALOGUE_TAGS, *COG.PROVENANCE_TAGS)}
    row.update(airp_id=airp_id, film_roll="bc1", frame_number=airp_id, in_window=True,
               thumbnail_image_url=f"https://x/bc1_{airp_id}_thumb.jpg", rotation=0,
               shift_x_m_3005=0.0, shift_y_m_3005=0.0,
               footprint_digest=f"d{airp_id}", footprint_bearing=100.5,
               fly_version="0.24.3", fly_sha="f1", pipeline_sha=SHA)
    return {**row, **over}


def write(d, **aois):
    d.mkdir(exist_ok=True)
    for aoi, rows in aois.items():
        pq.write_table(pa.Table.from_pylist(rows), d / f"{aoi}.parquet")


@pytest.fixture
def run(tmp_path, monkeypatch):
    """Write these windows and run the check on them."""
    win = tmp_path / "window"
    monkeypatch.setattr(COG, "WINDOW_DIR", win)
    monkeypatch.setattr(COG, "current_pipeline_sha", lambda: SHA)
    monkeypatch.setattr(wa, "MANIFEST", tmp_path / "none.csv")

    def go(*argv, **aois):
        write(win, **aois)
        return wa.main(list(argv))

    return go


def test_windows_that_agree_pass(run, capsys):
    assert run(a=[frame(1), frame(2)], b=[frame(2), frame(3)]) == 0
    assert "agree on all 1 frame(s)" in capsys.readouterr().out


@pytest.mark.parametrize("over, says", [
    ({"footprint_digest": "other"}, "footprint d2 vs other"),
    ({"footprint_bearing": 101.0}, "bearing 100.5 vs 101.0"),
    ({"footprint_bearing": None}, "bearing 100.5 vs None"),
])
def test_a_shared_frame_two_windows_disagree_on_is_named(run, capsys, over, says):
    with pytest.raises(SystemExit, match="1 frame"):
        run(a=[frame(1), frame(2)], b=[frame(2, **over)])
    out = capsys.readouterr().out
    assert "2: a and b disagree" in out and says in out


def test_every_disagreement_is_listed_not_only_the_first(run, capsys):
    with pytest.raises(SystemExit, match="2 frame"):
        run(a=[frame(1), frame(2)], b=[frame(1, footprint_digest="x"), frame(2, footprint_digest="y")])
    out = capsys.readouterr().out
    assert "1: a and b" in out and "2: a and b" in out


def test_a_bearing_that_differs_past_the_sixth_place_agrees(run):
    assert run(a=[frame(1)], b=[frame(1, footprint_bearing=100.5 + 1e-9)]) == 0


def test_a_field_only_03_compares_is_still_refused(run):
    with pytest.raises(SystemExit, match="disagree on rotation"):
        run(a=[frame(1)], b=[frame(1, rotation=90)])


def test_a_padded_neighbour_is_not_compared(run):
    assert run(a=[frame(1), frame(2, in_window=False, footprint_digest="x", footprint_bearing=None)],
               b=[frame(2)]) == 0


def test_mixed_provenance_is_refused_with_its_own_remedy(run):
    # On a shared frame load_windows() would blame the catalogue caches.
    with pytest.raises(SystemExit, match="run provenance.*Re-run 01_fetch.R for every AOI"):
        run(a=[frame(1)], b=[frame(1, pipeline_sha="000000000000")])


def test_windows_from_other_code_are_refused(run, monkeypatch):
    monkeypatch.setattr(COG, "current_pipeline_sha", lambda: "999999999999")
    with pytest.raises(SystemExit, match="Windows were built at"):
        run(a=[frame(1)])


def test_no_windows_is_a_refusal_not_a_pass(run):
    with pytest.raises(SystemExit, match="No windows"):
        run()


@pytest.mark.parametrize("now, says", [
    ([frame(1, footprint_digest="moved"), frame(2)], "1: a moved from the snapshot: footprint"),
    ([frame(1, footprint_bearing=7.0), frame(2)], "1: a moved from the snapshot: bearing"),
    ([frame(1, rotation=180), frame(2)], "1: a moved from the snapshot: ROTATION 0 vs 180"),
    ([frame(1, shift_x_m_3005=250.0), frame(2)], "1: a moved from the snapshot: SHIFT_X_M_3005 0 vs 250"),
    ([frame(1, scale="1:5000"), frame(2)], "1: a moved from the snapshot: SCALE"),
    ([frame(1, thumbnail_image_url="https://x/bc1_9_thumb.jpg"), frame(2)],
     "1: a moved from the snapshot: FILENAME bc1_1_thumb vs bc1_9_thumb"),
    ([frame(1)], "2: a has it only in the snapshot"),
    ([frame(1), frame(2), frame(3)], "3: a has it only in the windows"),
])
def test_a_frame_that_moved_from_the_snapshot_is_named(run, tmp_path, capsys, now, says):
    snap = tmp_path / "snap"
    write(snap, a=[frame(1), frame(2)])
    with pytest.raises(SystemExit, match="1 frame"):
        run("--snapshot", str(snap), a=now)
    assert says in capsys.readouterr().out


def test_a_snapshot_the_windows_match_passes_and_may_be_of_another_commit(run, tmp_path, capsys):
    snap = tmp_path / "snap"
    write(snap, a=[frame(1, pipeline_sha="old", fly_sha="old")])
    assert run("--snapshot", str(snap), a=[frame(1)], new=[frame(5)]) == 0
    assert "All 1 frames are as" in capsys.readouterr().out


def test_an_aoi_the_windows_dropped_is_a_difference(run, tmp_path):
    snap = tmp_path / "snap"
    write(snap, a=[frame(1)], gone=[frame(9)])
    with pytest.raises(SystemExit, match="1 frame"):
        run("--snapshot", str(snap), a=[frame(1)])


def test_a_frame_in_one_window_that_moved_from_its_geotiff_is_reported(run, tmp_path, monkeypatch, capsys):
    # The shared comparison cannot see it, and 02 will regenerate it.
    man = tmp_path / "manifest.csv"
    man.write_text("dest,airp_id,footprint_digest,fly_version,fly_sha,pipeline_sha,fly_commit\n"
                   "t/1.tif,1,d1,0,f,p,c\nt/2.tif,2,before,0,f,p,c\n")
    monkeypatch.setattr(wa, "MANIFEST", man)
    assert run(a=[frame(1), frame(2), frame(3)]) == 0
    assert "1 GeoTIFF(s) were written on another footprint" in (out := capsys.readouterr().out)
    assert "airp_id 2)" in out
