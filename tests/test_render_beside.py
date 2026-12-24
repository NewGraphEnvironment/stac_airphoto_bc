"""Tests for the side-by-side picture (#60): two frames on the ground they share.

Run:
    uv run pytest tests/ -q
"""

import importlib.util
from pathlib import Path

import numpy as np
import pytest
import rasterio
from rasterio.transform import from_origin

SCRIPTS = Path(__file__).resolve().parents[1] / "scripts"
_spec = importlib.util.spec_from_file_location("beside", SCRIPTS / "cog_render-beside.py")
beside = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(beside)


def cog(path, gray, west, north, alpha=None, res=10.0, crs="EPSG:3005"):
    """A gray + alpha GeoTIFF of `gray`, its top-left corner at (west, north)."""
    h, w = gray.shape
    alpha = np.full((h, w), 255, np.uint8) if alpha is None else alpha
    with rasterio.open(path, "w", driver="GTiff", width=w, height=h, count=2, dtype="uint8",
                       crs=crs, transform=from_origin(west, north, res, res)) as ds:
        ds.write(np.stack([gray, alpha]))
        ds.colorinterp = (rasterio.enums.ColorInterp.gray, rasterio.enums.ColorInterp.alpha)
    return str(path)


def ground(west, north, h=40, w=40, res=10.0):
    """A pattern that is a function of the ground, so aligned frames show it alike."""
    x = west + (np.arange(w) + 0.5) * res
    y = north - (np.arange(h) + 0.5) * res
    return ((x[None, :] // 50 * 37 + y[:, None] // 50 * 91) % 251).astype(np.uint8)


def test_both_panels_show_the_same_ground(tmp_path):
    # b sits 200 m east and 100 m south of a: they share 200 m x 300 m.
    a = cog(tmp_path / "a.tif", ground(1000, 2000), 1000, 2000)
    b = cog(tmp_path / "b.tif", ground(1200, 1900), 1200, 1900)
    pa, pb, share = beside.panels(a, b, size=30)
    assert pa.shape == pb.shape == (3, 30, 20)   # north-up, longer side `size`
    assert np.array_equal(pa, pb)
    assert share == 1.0


def test_a_turned_frame_does_not_match_its_neighbour(tmp_path):
    a = cog(tmp_path / "a.tif", ground(1000, 2000), 1000, 2000)
    b = cog(tmp_path / "b.tif", np.rot90(ground(1000, 2000)), 1000, 2000)
    pa, pb, _ = beside.panels(a, b, size=40)
    assert not np.array_equal(pa, pb)


def test_frames_that_share_no_ground_are_refused(tmp_path):
    a = cog(tmp_path / "a.tif", ground(1000, 2000), 1000, 2000)
    apart = cog(tmp_path / "b.tif", ground(5000, 2000), 5000, 2000)
    with pytest.raises(SystemExit, match="share no ground"):
        beside.panels(a, apart, size=30)
    # The boxes overlap and the pictures do not: b is fill wherever a is.
    fill = np.full((40, 40), 255, np.uint8)
    fill[:, :20] = 0
    b = cog(tmp_path / "c.tif", ground(1200, 2000), 1200, 2000, alpha=fill)
    with pytest.raises(SystemExit, match="share no ground"):
        beside.panels(a, b, size=30)


def test_two_grids_are_refused(tmp_path):
    a = cog(tmp_path / "a.tif", ground(1000, 2000), 1000, 2000)
    b = cog(tmp_path / "b.tif", ground(1000, 2000), 1000, 2000, crs="EPSG:3857")
    with pytest.raises(SystemExit, match="EPSG:3857"):
        beside.panels(a, b, size=30)


def test_main_writes_one_png_a_pair(tmp_path, monkeypatch):
    a = cog(tmp_path / "a.tif", ground(1000, 2000), 1000, 2000)
    b = cog(tmp_path / "b.tif", ground(1200, 1900), 1200, 1900)
    files = {"1": a, "2": b}
    monkeypatch.setattr(beside.render, "items", lambda: {"1": "1", "2": "2"})
    monkeypatch.setattr(beside.render, "locate", lambda key, source: files[key])
    out = tmp_path / "out"
    assert beside.main(["1:2", "2:1", "--out", str(out)]) == 0
    assert sorted(p.name for p in out.glob("*.png")) == ["1_beside_2.png", "2_beside_1.png"]
    with pytest.raises(SystemExit, match="No item for 9"):
        beside.main(["1:9", "--out", str(out)])
    with pytest.raises(SystemExit):
        beside.main(["12", "--out", str(out)])
