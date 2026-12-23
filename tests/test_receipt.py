"""The provenance receipt each item carries (#52).

What a receipt must do for this catalogue (owner, 2026-12-13): when a rebuild's bytes
move, say whether the data moved or only the software. So the tests that matter most
are the ones that move one field at a time and check `recipe_id` moves for every data
input and for our code, and stays put for anything in `context`.

Run:
    uv run pytest tests/test_receipt.py -q
"""

import hashlib
import json
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

import pystac
import pytest
from stacs import receipt as stacs_receipt

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import airphoto_receipt as ar  # noqa: E402

FLY_SHA = "69b7b4c6afc3"
FLY_COMMIT = FLY_SHA + "0" * 28
PIPE = "a" * 40
PART = "thumbs/1968/bc5281_084_thumb.tif"
ITEM_URL = "https://stac-airphoto-bc.s3.us-west-2.amazonaws.com/695106.json"
BUCKET = "https://stac-airphoto-bc.s3.us-west-2.amazonaws.com"
ENV = {"lockfile_sha256": "1" * 64, "manifest_digest": "3" * 64, "python": "3.12.0",
       "rasterio": "1.5.1", "rasterio_gdal": "3.12.4"}
TAGS = {"AIRP_ID": "695106", "PHOTO_DATE": "1968-07-15", "SCALE": "1:31680",
        "FILM_ROLL": "bc5281", "FRAME_NUMBER": "84", "FOOTPRINT_BASIS": "dem",
        "ROTATION": "90", "ROTATION_SOURCE": "measured", "PLACEMENT_SOURCE": "none",
        "SHIFT_X_M_3005": "0", "SHIFT_Y_M_3005": "0", "FILENAME": "bc5281_084_thumb",
        "FLY_VERSION": "0.24.2", "FLY_SHA": FLY_SHA, "PIPELINE_SHA": "aaaaaaaaaaaa"}


def _row(**kw):
    row = {"airp_id": "695106", "rotation": "90", "footprint_digest": "d" * 64,
           "fly_version": "0.24.2", "fly_sha": FLY_SHA, "pipeline_sha": "aaaaaaaaaaaa",
           "source_sha256": "5" * 64, "fly_commit": FLY_COMMIT,
           "r_version": "4.5.1", "sf_version": "1.0-21", "sf_gdal": "3.8.5",
           "terra_version": "1.9-50", "terra_gdal": "3.13.0"}
    row.update(kw)
    return row


@pytest.fixture
def cog(tmp_path):
    p = tmp_path / "x.tif"
    p.write_bytes(b"COG bytes")
    os.utime(p, (1_790_000_000, 1_790_000_000))
    return p


def _receipt(cog, row=None, tags=None, **kw):
    data = cog.read_bytes()
    args = dict(airp_id="695106", row=row or _row(), tags=tags or TAGS,
                cog_path=cog, part=PART, part_sha256=hashlib.sha256(data).hexdigest(),
                part_bytes=len(data), thumb_url="https://openmaps.gov.bc.ca/thumbs/1968/x.jpg",
                pipeline_full=PIPE, env=ENV)
    args.update(kw)
    return ar.build_receipt(**args)


def _written(tmp_path, doc, name="r.json"):
    """`stacs.receipt.write`, which validates and computes the ids, and what it wrote."""
    path = tmp_path / name
    digest = stacs_receipt.write(doc, path)
    return stacs_receipt.read(path), digest


def _item(tmp_path, cog, doc):
    """An item as 05 builds it, with the receipt's fields merged in."""
    written, digest = _written(tmp_path, doc)
    item = pystac.Item(
        id="695106", geometry={"type": "Point", "coordinates": [0, 0]}, bbox=[0, 0, 0, 0],
        datetime=datetime(1968, 7, 15, tzinfo=timezone.utc), properties={},
        assets={"thumbnail": pystac.Asset(href=f"{BUCKET}/{PART}", roles=["data", "thumbnail"])})
    fields = stacs_receipt.stac_fields(written, assets={"thumbnail": PART},
                                       receipt_asset=ar.RECEIPT_ASSET, receipt_sha256=digest)
    ar.apply_stac_fields(item, fields, f"{BUCKET}/{ar.receipt_rel('695106')}")
    item.add_link(pystac.Link(rel="collection", target=f"{BUCKET}/collection.json"))
    return item.to_dict(), written, digest


# =============================================================================
# The receipt is crate's form, and an item built from it holds up
# =============================================================================

def test_the_receipt_is_valid_and_carries_its_inputs(tmp_path, cog):
    written, _ = _written(tmp_path, _receipt(cog))
    assert len(written["recipe"]["recipe_id"]) == 64
    assert written["recipe"]["inputs"] == {"thumbnail": {"sha256": "5" * 64},
                                           "footprint": {"sha256": "d" * 64}}
    settings = written["recipe"]["config"]["settings"]
    assert settings == {k: v for k, v in TAGS.items()
                        if k not in ("FLY_VERSION", "FLY_SHA", "PIPELINE_SHA")}
    assert written["context"]["toolchain"]["sf_gdal"] == "3.8.5"
    assert written["context"]["toolchain"]["rasterio_gdal"] == "3.12.4"
    assert written["context"]["inputs"] == {
        "thumbnail": {"href": "https://openmaps.gov.bc.ca/thumbs/1968/x.jpg"}}
    assert "host" not in written["context"]


def test_an_item_built_from_it_has_no_receipt_problems_and_reads_same(tmp_path, cog):
    item, written, digest = _item(tmp_path, cog, _receipt(cog))
    assert stacs_receipt.item_problems(item) == []
    v = stacs_receipt.item_verdict(item, item, written, receipt_sha256=digest,
                                   item_url=ITEM_URL)
    assert v.verdict == "same", v
    assert not [n for n in v.notes if "not compared" in n or "not an output" in n], v.notes


def test_an_item_whose_checksum_disagrees_with_its_receipt_is_inconsistent(tmp_path, cog):
    """The negative control: `same` above is not vacuous, the thumbnail was compared."""
    item, written, digest = _item(tmp_path, cog, _receipt(cog))
    item["assets"]["thumbnail"]["file:checksum"] = "1220" + "0" * 64
    v = stacs_receipt.item_verdict(item, item, written, receipt_sha256=digest,
                                   item_url=ITEM_URL)
    assert v.verdict == "inconsistent", v


def test_processing_software_is_what_items_have_always_published(tmp_path, cog):
    """`{"fly": "<version>+<sha>"}`, and this pipeline left out (its version is null),
    so the receipt does not move a field 03's tags and stac_validate.py compare."""
    item, _, _ = _item(tmp_path, cog, _receipt(cog))
    assert item["properties"]["processing:software"] == {"fly": f"0.24.2+{FLY_SHA}"}
    assert item["properties"]["processing:datetime"] == "2026-09-21T14:13:20Z"


def test_the_thumbnail_checksum_is_the_cogs(tmp_path, cog):
    item, _, _ = _item(tmp_path, cog, _receipt(cog))
    want = "1220" + hashlib.sha256(cog.read_bytes()).hexdigest()
    assert item["assets"]["thumbnail"]["file:checksum"] == want
    assert item["assets"]["thumbnail"]["file:size"] == len(cog.read_bytes())


def test_the_settings_are_the_tags_03_writes(tmp_path):
    """From 03_cog.py's own frame_tags(), so the receipt cannot describe tags 03 would
    not write. A digital frame, with no rotation, has no ROTATION setting."""
    meta = {"airp_id": 1, "photo_date": "1968-07-15", "scale": 31680.0, "rotation": None,
            "shift_x_m_3005": 0.0, "shift_y_m_3005": 0.0, "fly_version": "0.24.2",
            "fly_sha": FLY_SHA, "pipeline_sha": "aaaaaaaaaaaa"}
    tags = ar.cog_tags(meta, "x_thumb")
    assert tags["PHOTO_DATE"] == "1968-07-15" and tags["SCALE"] == "31680"
    assert "ROTATION" not in tags and tags["FILENAME"] == "x_thumb"


def test_a_frame_written_before_52_has_no_r_toolchain(tmp_path, cog):
    """Blank in the manifest means unknown, so nothing is guessed into the receipt."""
    blank = {k: "" for k in ar.R_TOOLCHAIN}
    written, _ = _written(tmp_path, _receipt(cog, row=_row(**blank)))
    assert set(written["context"]["toolchain"]) == set(ENV) - set(ar.STAMP_ONLY)


# =============================================================================
# Refusals: a receipt never names what the COG was not made from
# =============================================================================

@pytest.mark.parametrize("bad", ["", None, "5" * 63, "5" * 65, "A" * 64, "g" * 64])
def test_a_source_sha256_that_is_not_64_lower_hex_is_refused(cog, bad):
    with pytest.raises(ar.ReceiptRefused, match="source_sha256"):
        _receipt(cog, row=_row(source_sha256=bad))


def test_a_fly_commit_that_is_not_the_rows_fly_sha_is_refused(cog):
    with pytest.raises(ar.ReceiptRefused, match="is not fly_sha"):
        _receipt(cog, row=_row(fly_commit="b" * 40))


def test_a_blank_fly_commit_is_refused(cog):
    with pytest.raises(ar.ReceiptRefused, match="fly_commit"):
        _receipt(cog, row=_row(fly_commit=""))


def test_a_thumbnail_url_that_is_not_public_http_is_refused(cog):
    with pytest.raises(ar.ReceiptRefused, match="thumbnail URL"):
        _receipt(cog, thumb_url="/local/x.jpg")


def test_a_dirty_pipeline_sha_is_refused():
    with pytest.raises(ar.ReceiptRefused, match="not a clean commit"):
        ar.pipeline_commit("e16dd5307f57-dirty-0a1b2c3d")


def test_a_pipeline_sha_this_clone_lacks_is_refused():
    with pytest.raises(ar.ReceiptRefused, match="not a commit in this clone"):
        ar.pipeline_commit("0123456789ab")


def test_the_pipeline_commit_is_resolved_in_full():
    import subprocess
    head = subprocess.run(["git", "rev-parse", "HEAD"], capture_output=True, text=True,
                          cwd=ROOT).stdout.strip()
    assert ar.pipeline_commit(head[:12]) == head


def test_an_empty_tag_is_refused(cog):
    with pytest.raises(ar.ReceiptRefused, match="not text"):
        _receipt(cog, tags={**TAGS, "SCALE": ""})


# =============================================================================
# The environment stamp: 05 names the Python that wrote the COGs, or refuses
# =============================================================================

def test_the_stamp_is_written_kept_and_dropped(tmp_path, monkeypatch):
    stamp = tmp_path / "cog_env.json"
    now = {"lockfile_sha256": "1" * 64, "manifest_digest": "3" * 64, "python": "3.12.0"}
    monkeypatch.setattr(ar, "cog_env", lambda: dict(now))
    with pytest.raises(SystemExit, match="No "):
        ar.require_cog_env(stamp)
    ar.stamp_cog_env(dict(now), stamp)
    assert ar.require_cog_env(stamp) == now
    ar.drop_stale_cog_env(dict(now), stamp)
    assert stamp.exists(), "a stamp of this environment is kept"
    now["lockfile_sha256"] = "2" * 64
    with pytest.raises(SystemExit, match="another lockfile_sha256 than"):
        ar.require_cog_env(stamp)
    ar.drop_stale_cog_env(dict(now), stamp)
    assert not stamp.exists(), "a stamp of another environment is dropped"


def _manifest(path, bearing="141.29505710937119", **row):
    cols = ("dest", "airp_id", "footprint_bearing", *ar.MANIFEST_READ)
    vals = {"dest": "data/raw/georef/thumbs/1968/a.tif", "airp_id": "1",
            "footprint_bearing": bearing, "source_sha256": "1" * 64,
            "footprint_digest": "e" * 64, "fly_version": "0.24.2", "fly_sha": FLY_SHA,
            "fly_commit": FLY_COMMIT, "pipeline_sha": "a" * 12, **row}
    path.write_text(",".join(cols) + "\n" + ",".join(vals.get(c, "") for c in cols) + "\n")


@pytest.mark.parametrize("col", ar.MANIFEST_READ)
def test_a_manifest_value_a_receipt_reads_changed_after_03_is_refused(tmp_path, monkeypatch,
                                                                        col):
    """02 run after 03 changes a row while the COGs stay: 05 must not read a receipt's
    inputs from it (code-check round 1, finding 1)."""
    manifest, stamp = tmp_path / "manifest.csv", tmp_path / "cog_env.json"
    monkeypatch.setattr(ar, "MANIFEST", manifest)
    _manifest(manifest)
    ar.stamp_cog_env(ar.cog_env(), stamp)
    _manifest(manifest, **{col: "f" * 40})
    with pytest.raises(SystemExit, match="another manifest_digest than"):
        ar.require_cog_env(stamp)


class _Reads(dict):
    """A manifest row that records every column read from it."""
    def __init__(self, *a, **kw):
        super().__init__(*a, **kw)
        self.read = set()

    def __getitem__(self, k):
        self.read.add(k)
        return super().__getitem__(k)

    def get(self, k, default=None):
        self.read.add(k)
        return super().get(k, default)


def test_the_digest_covers_every_manifest_column_a_receipt_reads(cog):
    """Measured, not listed: the columns `build_receipt()` and 05's `with_provenance()`
    read, and 05's `pipeline_sha`, are all in `MANIFEST_READ`."""
    from centroids import PROVENANCE, with_provenance

    row = _Reads(_row())
    _receipt(cog, row=row)
    with_provenance({}, row, "x")
    row["pipeline_sha"]  # 05: pipeline_commit(row["pipeline_sha"])
    assert row.read - {"airp_id"} <= set(ar.MANIFEST_READ), row.read - set(ar.MANIFEST_READ)
    assert set(PROVENANCE) <= set(ar.MANIFEST_READ)


def test_a_bearing_that_moved_an_ulp_through_r_is_not_refused(tmp_path, monkeypatch):
    """No receipt reads `footprint_bearing`, so one that moved must not make 05 refuse.
    02's round trip through R used to move it by an ulp on rows it did not write (#70)."""
    manifest, stamp = tmp_path / "manifest.csv", tmp_path / "cog_env.json"
    monkeypatch.setattr(ar, "MANIFEST", manifest)
    _manifest(manifest)
    ar.stamp_cog_env(ar.cog_env(), stamp)
    _manifest(manifest, bearing="141.29505710937121")
    assert ar.require_cog_env(stamp)["lockfile_sha256"] == ar.lockfile_sha256()


def test_the_stamp_is_what_03_took_before_its_first_write(tmp_path, monkeypatch):
    """A uv.lock that moves during 03 is not what the stamp names (finding 2)."""
    stamp = tmp_path / "cog_env.json"
    taken = {"lockfile_sha256": "1" * 64, "manifest_digest": "3" * 64}
    monkeypatch.setattr(ar, "cog_env", lambda: {**taken, "lockfile_sha256": "2" * 64})
    ar.stamp_cog_env(dict(taken), stamp)
    assert ar.json.loads(stamp.read_text()) == taken


# =============================================================================
# The owner's property: data moves the recipe, software moves only the context
# =============================================================================

def _rid(tmp_path, doc, name):
    return _written(tmp_path, doc, name)[0]["recipe"]["recipe_id"]


RECIPE_MOVES = {
    "source thumbnail": dict(row=_row(source_sha256="6" * 64)),
    "footprint (DEM, catalogue row, bearing)": dict(row=_row(footprint_digest="e" * 64)),
    "roll rotation": dict(tags={**TAGS, "ROTATION": "180"}),
    "placement shift": dict(tags={**TAGS, "SHIFT_X_M_3005": "12.5"}),
    "catalogue photo date": dict(tags={**TAGS, "PHOTO_DATE": "1968-07-16"}),
    "height source label": dict(tags={**TAGS, "HEIGHT_SOURCE": "reported"}),
    "fly commit": dict(row=_row(fly_sha="69b7b4c6afc4", fly_commit="69b7b4c6afc4" + "0" * 28)),
    "pipeline commit": dict(pipeline_full="b" * 40),
}

CONTEXT_ONLY = {
    "uv.lock": dict(env={**ENV, "lockfile_sha256": "2" * 64}),
    "rasterio and its GDAL": dict(env={**ENV, "rasterio_gdal": "3.13.0"}),
    "the code tags (in recipe.code)": dict(tags={**TAGS, "PIPELINE_SHA": "bbbbbbbbbbbb"}),
    "sf's GDAL": dict(row=_row(sf_gdal="3.9.0")),
    "thumbnail URL": dict(thumb_url="https://example.org/x.jpg"),
}


@pytest.mark.parametrize("what", sorted(RECIPE_MOVES))
def test_every_data_input_and_our_code_moves_the_recipe(tmp_path, cog, what):
    assert _rid(tmp_path, _receipt(cog), "a.json") != \
        _rid(tmp_path, _receipt(cog, **RECIPE_MOVES[what]), "b.json")


@pytest.mark.parametrize("what", sorted(CONTEXT_ONLY))
def test_software_and_the_url_leave_the_recipe_alone(tmp_path, cog, what):
    assert _rid(tmp_path, _receipt(cog), "a.json") == \
        _rid(tmp_path, _receipt(cog, **CONTEXT_ONLY[what]), "b.json")


def test_a_software_only_rebuild_names_the_software_that_moved(tmp_path, cog):
    """The case the owner asked for: a GDAL bump rewrites the COG. Same recipe, other
    bytes, and the comparison names only the result and the context fields that moved:
    no `recipe.` field, so no data input moved."""
    before, _ = _written(tmp_path, _receipt(cog), "a.json")
    cog.write_bytes(b"COG bytes, re-encoded")
    os.utime(cog, (1_790_000_000, 1_790_000_000))
    after, _ = _written(tmp_path, _receipt(
        cog, env={**ENV, "rasterio_gdal": "3.13.0", "lockfile_sha256": "2" * 64}), "b.json")
    assert before["recipe"]["recipe_id"] == after["recipe"]["recipe_id"]
    c = stacs_receipt.compare(before, after)
    assert c.verdict == "different"
    fields = [f for f, _ in c.fields]
    assert not [f for f in fields if f.startswith("recipe.")], fields
    assert any(f.startswith("result.parts") for f in fields), fields
    assert "context.lockfile_sha256" in fields, fields
    assert any(f.startswith("context.toolchain") for f in fields), fields


def test_a_rebuild_with_nothing_moved_is_identical(tmp_path, cog):
    before, _ = _written(tmp_path, _receipt(cog), "a.json")
    after, _ = _written(tmp_path, _receipt(cog), "b.json")
    assert stacs_receipt.compare(before, after).verdict == "identical"
    assert (tmp_path / "a.json").read_bytes() == (tmp_path / "b.json").read_bytes()


def test_the_receipt_path_is_outside_the_item_glob():
    """Every reader of data/stac/*.json takes each file there for an item."""
    assert "/" in ar.receipt_rel("695106")
    assert json.dumps(ar.receipt_rel("695106")) == '"receipts/695106.json"'


# =============================================================================
# stac_validate.py holds every item to its receipt, and the receipt to the COG
# =============================================================================

import stac_validate  # noqa: E402


def _stac_tree(tmp_path, cog_tags=None):
    """data/stac as 05 leaves it: a tagged GeoTIFF at the thumbnail's path, its receipt
    under receipts/, and the item. Returns (stac_dir, item, manifest row)."""
    import numpy as np
    import rasterio
    from rasterio.transform import from_origin

    stac = tmp_path / "stac"
    cog = stac / PART
    cog.parent.mkdir(parents=True)
    with rasterio.open(cog, "w", driver="GTiff", width=4, height=4, count=1, dtype="uint8",
                       crs="EPSG:3005", transform=from_origin(0, 4, 1, 1)) as ds:
        ds.write(np.zeros((1, 4, 4), dtype="uint8"))
        ds.update_tags(**(cog_tags or TAGS))
    item, _, _ = _item(tmp_path, cog, _receipt(cog))
    (stac / "receipts").mkdir()
    (tmp_path / "r.json").replace(stac / ar.receipt_rel("695106"))
    return stac, item, _row()


def test_an_item_its_receipt_and_its_cog_that_agree_pass(tmp_path):
    stac, item, row = _stac_tree(tmp_path)
    assert stac_validate.receipt_problems(item, stac, manifest_row=row) == []


def test_a_cog_whose_tags_are_not_the_receipts_settings_is_refused(tmp_path):
    """The independent check: a window rebuilt after 03, or a hand-edited receipt, would
    name a value the COG was not made from."""
    stac, item, row = _stac_tree(tmp_path, cog_tags={**TAGS, "PHOTO_DATE": "1999-01-01"})
    problems = stac_validate.receipt_problems(item, stac, manifest_row=row)
    assert any("settings disagree" in p and "PHOTO_DATE" in p for p in problems), problems


def test_a_receipt_whose_bytes_are_not_the_ones_the_item_names_is_refused(tmp_path):
    stac, item, row = _stac_tree(tmp_path)
    path = stac / ar.receipt_rel("695106")
    path.write_text(path.read_text().replace('"1968-07-15"', '"1968-07-16"'))
    problems = stac_validate.receipt_problems(item, stac, manifest_row=row)
    assert any("is not the sha256" in p for p in problems), problems


def test_a_missing_receipt_is_refused(tmp_path):
    stac, item, row = _stac_tree(tmp_path)
    (stac / ar.receipt_rel("695106")).unlink()
    assert any("receipt not on disk" in p
               for p in stac_validate.receipt_problems(item, stac, manifest_row=row))


def test_an_item_with_no_receipt_asset_is_refused(tmp_path):
    stac, item, row = _stac_tree(tmp_path)
    del item["assets"][ar.RECEIPT_ASSET]
    assert stac_validate.receipt_problems(item, stac, manifest_row=row)


def test_a_receipt_whose_source_is_not_the_manifests_is_refused(tmp_path):
    stac, item, row = _stac_tree(tmp_path)
    problems = stac_validate.receipt_problems(item, stac, manifest_row=_row(source_sha256="6" * 64))
    assert any("source thumbnail" in p for p in problems), problems
