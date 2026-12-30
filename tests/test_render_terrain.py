"""scripts/cog_render-terrain.py: the ground beside the frame is the frame's own, and what it refuses (#88)."""

import importlib.util
from pathlib import Path

import numpy as np
import pytest
import rasterio
from rasterio.transform import from_origin

_spec = importlib.util.spec_from_file_location(
    "render_terrain", Path(__file__).parents[1] / "scripts" / "cog_render-terrain.py")
rt = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rt)

W, N = 1000000.0, 1000000.0


def dem(path, z, west=W - 1000, north=N + 1000, res=20.0):
    with rasterio.open(path, "w", driver="GTiff", width=z.shape[1], height=z.shape[0], count=1, dtype="float32",
                       crs="EPSG:3005", transform=from_origin(west, north, res, res), nodata=-9999) as d:
        d.write(z.astype("float32"), 1)
    return path


def cog(path, side=100, res=20.0):
    with rasterio.open(path, "w", driver="GTiff", width=side, height=side, count=2, dtype="uint8",
                       crs="EPSG:3005", transform=from_origin(W, N, res, res)) as d:
        d.write(np.full((2, side, side), 255, "uint8"))
    return path


def slope():
    """Low in the west: 0 m at the DEM's west edge, 10 m more each cell east."""
    return np.tile(np.arange(200) * 10.0, (200, 1))


def test_the_lowest_ground_is_blue_and_on_its_own_side(tmp_path):
    img, relief = rt.terrain(cog(tmp_path / "f.tif"), [dem(tmp_path / "d.tif", slope())], 100)
    blue = (img == np.array(rt.LOW)[:, None, None]).all(0)
    assert blue[:, :8].all() and not blue[:, 15:].any()
    assert relief == pytest.approx(1000, abs=30)  # the frame's 2 km of the slope, not the DEM's 4


def test_the_light_is_the_photos_own_from_the_south_east(tmp_path):
    y, x = np.mgrid[0:200, 0:200]
    hill = 1000 - 8.0 * np.hypot(x - 100, y - 100)             # its top at the frame's centre
    img, _ = rt.terrain(cog(tmp_path / "f.tif"), [dem(tmp_path / "d.tif", hill)], 100)
    assert img[0, 70, 70] > 200 and img[0, 35, 35] < 60         # south-east flank bright, north-west dark


def test_the_dem_that_covers_the_frame_is_used(tmp_path):
    away = dem(tmp_path / "away.tif", slope(), west=W + 50000)
    here = dem(tmp_path / "here.tif", slope())
    assert rt.terrain(cog(tmp_path / "f.tif"), [away, here], 100)[1] == pytest.approx(1000, abs=30)


def test_a_frame_off_the_dems_or_on_flat_ground_is_refused_by_name(tmp_path):
    f = cog(tmp_path / "f.tif")
    with pytest.raises(rt.Unreadable, match="f.tif.*no terrain"):
        rt.terrain(f, [dem(tmp_path / "away.tif", slope(), west=W + 50000)], 100)
    with pytest.raises(rt.Unreadable, match="f.tif.*relief"):
        rt.terrain(f, [dem(tmp_path / "flat.tif", slope() * 0.01)], 100)


def test_a_dem_that_covers_part_of_the_frame_is_refused(tmp_path):
    part = dem(tmp_path / "part.tif", slope(), west=W + 1000)
    with pytest.raises(rt.Unreadable, match="covers 5[0-9]%|covers 4[0-9]%"):
        rt.terrain(cog(tmp_path / "f.tif"), [part], 100)


def test_mapped_water_is_drawn_where_it_lies(tmp_path):
    import pyarrow as pa
    import pyarrow.parquet as pq
    import shapely
    lake = shapely.box(W + 1500, N - 500, W + 2000, N)        # the frame's north-east corner
    away = shapely.box(W + 90000, N, W + 91000, N + 1000)
    path = tmp_path / "fwa.parquet"
    pq.write_table(pa.table({"kind": ["fwa_lakes_poly"] * 2, "wkb": [g.wkb_hex for g in (lake, away)]}), path)
    img, _ = rt.terrain(cog(tmp_path / "f.tif"), [dem(tmp_path / "d.tif", slope())], 100, rt.Water(path))
    wet = (img == np.array(rt.WATER)[:, None, None]).all(0)
    assert wet[2:23, 78:98].all() and not wet[30:, :].any() and not wet[:, :70].any()


def test_mapped_water_makes_a_flat_frame_readable(tmp_path):
    import pyarrow as pa
    import pyarrow.parquet as pq
    import shapely
    f, flat = cog(tmp_path / "f.tif"), [dem(tmp_path / "flat.tif", slope() * 0.01)]
    path = tmp_path / "fwa.parquet"
    for x, reads in ((W + 500, True), (W + 90000, False)):
        g = shapely.LineString([(x, N - 1500), (x + 900, N - 300)])
        pq.write_table(pa.table({"kind": ["fwa_stream_networks_sp"], "wkb": [g.wkb_hex]}), path)
        if reads:
            rt.terrain(f, flat, 100, rt.Water(path))
        else:
            with pytest.raises(rt.Unreadable, match="relief"):
                rt.terrain(f, flat, 100, rt.Water(path))
