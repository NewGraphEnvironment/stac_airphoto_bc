"""Withdrawing published items (#94), in 05_stac_register.py.

05 only ever added to the collection, and refuses a run that would lose a published item.
A withdrawn roll is the one exception, so what matters is both halves: exactly the listed
frames leave, and any other loss is still refused.

Run:
    uv run pytest tests/test_stac_register.py -q
"""

import importlib.util
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

import pystac
import pytest

ROOT = Path(__file__).resolve().parents[1]
_spec = importlib.util.spec_from_file_location(
    "stac_register", ROOT / "scripts" / "05_stac_register.py")
reg = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(reg)

HEAD = "# a comment line\nfilm_roll,reason,issue,date\n"


# =============================================================================
# The list, read as aoi_withdrawn_rolls() reads it
# =============================================================================

def _list(tmp_path, *rows, head=HEAD):
    p = tmp_path / "withdrawn_roll.csv"
    p.write_text(head + "".join(f"{r}\n" for r in rows))
    return p


def test_the_rolls_are_read(tmp_path):
    p = _list(tmp_path, 'bc7,"other ground, all of it",91,2026-12-31', "bc8,x,91,d")
    assert reg.load_withdrawn_rolls(p) == ["bc7", "bc8"]


def test_a_list_with_no_rows_withdraws_nothing(tmp_path):
    assert reg.load_withdrawn_rolls(_list(tmp_path)) == []


def test_a_missing_list_is_refused(tmp_path):
    with pytest.raises(SystemExit, match="not found"):
        reg.load_withdrawn_rolls(tmp_path / "none.csv")


@pytest.mark.parametrize("roll", ["", "NA", "bc7 ", " bc7", "bc7\u00a0", "bc7\t", "BC7", "bc",
                                  "91", "bc7_x", '"bc7'])
def test_what_is_not_a_roll_is_refused(tmp_path, roll):
    with pytest.raises(SystemExit, match="1 line.* not a roll"):
        reg.load_withdrawn_rolls(_list(tmp_path, "bc8,x,91,d", f"{roll},x,91,d"))


def test_a_byte_order_mark_is_not_part_of_the_header(tmp_path):
    p = tmp_path / "bom.csv"
    p.write_text(HEAD.split("\n", 1)[1] + "bc7,x,91,d\n", encoding="utf-8-sig")
    assert reg.load_withdrawn_rolls(p) == ["bc7"]


def test_a_roll_listed_twice_is_refused(tmp_path):
    with pytest.raises(SystemExit, match="listed twice: bc7"):
        reg.load_withdrawn_rolls(_list(tmp_path, "bc7,x,91,d", '"bc7",y,91,d'))


@pytest.mark.parametrize("rows", [
    ["bc7,other, ground,91,d", "bc8,x,91,d"], ["bc7,x,91"],
    ['bc7,"unclosed,91,d', "bc8,x,91,d"], ['bc7,"x" y,91,d'],
    ['bc7,the 5" pit,91,d'], ["bc7,see #91,91,d"]])
def test_a_row_that_is_not_four_fields_is_refused(tmp_path, rows):
    """R refuses each of these too (tests/test_aoi.R); one reader taking a row the other
    does not would build a roll that 05 then stops on."""
    with pytest.raises(SystemExit, match="not a roll"):
        reg.load_withdrawn_rolls(_list(tmp_path, *rows))


def test_a_quoted_comma_and_hash_and_a_blank_line_are_read(tmp_path):
    p = _list(tmp_path, 'bc7,"see #91, all of it",91,d', "", "bc8,x,91,d")
    assert reg.load_withdrawn_rolls(p) == ["bc7", "bc8"]


@pytest.mark.parametrize("head", ["roll,reason,issue,date\n", " film_roll,reason,issue,date\n",
                                  "film_roll,reason,issue\n", "reason,film_roll,issue,date\n", ""])
def test_a_list_without_the_header_is_refused(tmp_path, head):
    # The whole message: pytest names tmp_path after the test, and the path is in it.
    with pytest.raises(SystemExit, match="does not start with the header"):
        reg.load_withdrawn_rolls(_list(tmp_path, "bc7,x,91,d", head=head))


def test_the_committed_list_reads_as_r_reads_it():
    """tests/test_aoi.R pins the same three on aoi_withdrawn_rolls()."""
    assert sorted(reg.load_withdrawn_rolls(ROOT / reg.WITHDRAWN)) == [
        "bc82049", "bc82050", "bc89069"]


# =============================================================================
# Which frames that is
# =============================================================================

WINDOW = {1: {"film_roll": "bc7"}, 2: {"film_roll": "bc7"}, 3: {"film_roll": "bc8"},
          4: {"film_roll": None}}


def test_the_ids_are_the_window_frames_of_the_rolls():
    assert reg.withdrawn_frames(["bc7"], WINDOW, selected={"3", "4"}) == {"1": "bc7", "2": "bc7"}
    assert reg.withdrawn_frames([], WINDOW, selected={"1"}) == {}


def test_a_frame_a_ledger_still_selects_is_refused():
    """The list changed after 01 ran: the ledgers and the list would tell two stories."""
    with pytest.raises(SystemExit, match="1 frame.* still select"):
        reg.withdrawn_frames(["bc7"], WINDOW, selected={"2", "3"})


def test_a_listed_roll_in_no_window_is_refused():
    """A misspelt roll would otherwise withdraw nothing and say nothing."""
    with pytest.raises(SystemExit, match="bc9"):
        reg.withdrawn_frames(["bc7", "bc9"], WINDOW, selected=set())


# =============================================================================
# main(): the merge, its checks and what it writes
# =============================================================================

def _item(i):
    it = pystac.Item(id=str(i), geometry={"type": "Point", "coordinates": [-125, 54]},
                     bbox=[-125, 54, -125, 54],
                     datetime=datetime(1970, 1, 1, tzinfo=timezone.utc), properties={})
    it.collection_id = reg.COLLECTION_ID
    return it


@pytest.fixture
def run(tmp_path, monkeypatch, capsys):
    """main() with everything before the merge replaced: `local` are the items built here,
    `published` the ids the live collection links, `rolls` the withdrawn list."""
    out = tmp_path / "stac"

    def go(local, published, rolls, *args, window=None, selected=None):
        window = window or {i: {"film_roll": "bc7" if i in (1, 2) else "bc8"}
                            for i in {*local, *published}}
        sel = {str(i) for i in local} if selected is None else selected
        monkeypatch.setattr(reg, "load_centroids", lambda *a: {})
        monkeypatch.setattr(reg, "load_build_meta", lambda *a: window)
        monkeypatch.setattr(reg, "load_manifest", lambda *a: {})
        monkeypatch.setattr(reg, "load_withdrawn_rolls", lambda *a: rolls)
        monkeypatch.setattr(reg, "selected_ids", lambda *a: sel)
        monkeypatch.setattr(reg, "build_items", lambda *a: ([_item(i) for i in local], {}))

        def receipts(items, _, staging):
            staging.mkdir(parents=True, exist_ok=True)
            for it in items:
                (staging / f"{it.id}.json").write_text("{}")
        monkeypatch.setattr(reg, "write_receipts", receipts)
        monkeypatch.setattr(reg, "check_item", lambda *a, **k: [])
        monkeypatch.setattr(reg, "_valid", lambda o: True)
        monkeypatch.setattr(reg, "fetch_published_collection", lambda url: {
            "extent": {"spatial": {"bbox": [[-130, 48, -115, 55]]},
                       "temporal": {"interval": [["1964-01-01T00:00:00Z",
                                                  "2019-01-01T00:00:00Z"]]}},
            "links": [{"rel": "item", "href": reg.s3_href(f"{i}.json")} for i in published]})
        monkeypatch.setattr(sys, "argv", ["05", "--out", str(out), *args])
        capsys.readouterr()
        rc = reg.main()
        coll = out / "collection.json"
        ids = None if not coll.exists() else sorted(
            int(l["href"].split("/")[-1][:-5]) for l in json.loads(coll.read_text())["links"]
            if l["rel"] == "item")
        return rc, ids, capsys.readouterr().out
    go.out = out
    return go


ALL = "--require-all-published"


@pytest.mark.parametrize("args", [[], [ALL]])
def test_exactly_the_listed_frames_leave(run, args):
    rc, ids, out = run([3, 4, 5], [1, 2, 3, 4, 5], ["bc7"], *args)
    assert (rc, ids) == (0, [3, 4, 5]), out
    assert "Withdrawn: 2 published item(s)" in out and "bc7 2" in out
    assert (run.out / "withdrawn_ids.txt").read_text() == "1\n2\n"


def test_nothing_listed_and_nothing_leaves(run):
    rc, ids, out = run([1, 2, 3], [1, 2, 3], [])
    assert (rc, ids) == (0, [1, 2, 3]), out
    assert "Withdrawn" not in out and not (run.out / "withdrawn_ids.txt").exists()


def test_a_published_item_not_built_here_keeps_its_link(run):
    """A partial run: 5 is published, not local and not withdrawn."""
    rc, ids, out = run([3, 4], [1, 2, 3, 4, 5], ["bc7"])
    assert (rc, ids) == (0, [3, 4, 5]), out


def test_one_other_missing_item_is_still_refused(run):
    rc, ids, out = run([3, 4], [1, 2, 3, 4, 5], ["bc7"], ALL)
    assert (rc, ids) == (1, None)
    assert "1 published item(s) were not rebuilt" in out
    assert (run.out / "not_rebuilt.txt").read_text() == "5\n"
    assert not (run.out / "withdrawn_ids.txt").exists()


@pytest.mark.parametrize("args", [[], [ALL]])
def test_a_link_lost_in_the_merge_is_still_refused(run, monkeypatch, args):
    """The merge drops one more than it was told to; only the check after it can see that."""
    merge = reg.merge_links

    def lossy(*a):
        links, gone = merge(*a)
        return links[:-1], gone
    monkeypatch.setattr(reg, "merge_links", lossy)
    rc, ids, out = run([3, 4, 5], [1, 2, 3, 4, 5], ["bc7"], *args)
    assert (rc, ids) == (1, None)
    assert "1 published items absent" in out


def test_a_withdrawn_link_left_in_the_collection_is_refused(run, monkeypatch):
    merge = reg.merge_links
    monkeypatch.setattr(reg, "merge_links", lambda o, n, w: (merge(o, n, {})[0], ["1", "2"]))
    rc, ids, out = run([3, 4, 5], [1, 2, 3, 4, 5], ["bc7"])
    assert (rc, ids) == (1, None)
    assert "2 withdrawn item(s) still linked" in out


def test_a_published_frame_of_the_roll_in_no_window_is_a_loss(run):
    """Its roll is unknown here, so nothing says it was withdrawn."""
    window = {1: {"film_roll": "bc7"}, **{i: {"film_roll": "bc8"} for i in (3, 4, 5)}}
    rc, ids, out = run([3, 4, 5], [1, 2, 3, 4, 5], ["bc7"], ALL, window=window)
    assert rc == 1 and "1 published item(s) were not rebuilt" in out


def test_after_the_publish_a_second_run_withdraws_nothing_and_keeps_the_list(run):
    run([3, 4, 5], [1, 2, 3, 4, 5], ["bc7"], ALL)
    window = {i: {"film_roll": "bc7" if i in (1, 2) else "bc8"} for i in range(1, 6)}
    rc, ids, out = run([3, 4, 5], [3, 4, 5], ["bc7"], ALL, window=window)
    assert (rc, ids) == (0, [3, 4, 5]), out
    assert "Withdrawn" not in out
    assert (run.out / "withdrawn_ids.txt").read_text() == "1\n2\n"
