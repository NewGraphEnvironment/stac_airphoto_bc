# The COG's bands, and why its tags are set before the write

**Verified:** as of the dates in the text; moved unchanged from `CLAUDE.md` on 2026-12-21 · **Issues:** #30, #36, #67 ·
**Produced by:** `scripts/03_cog.py`, `tests/test_cog.py`; the overview behaviour measured on GDAL 3.12.4

Why every COG ends in an alpha band, how `03_cog.py` checks the mask, and why the tags go on an in-memory copy. `CLAUDE.md` keeps the rule (COG bands).

## The band contract (#36)

Every COG ends in an alpha band and carries no NoData: grayscale is 2 bands,
Gray + Alpha, and RGB is 4, RGBA. Alpha 0 is fill. That is fly 0.19.0's output
contract (fly#56). Before it, grayscale was 1 band with `NoData=0`, and GDAL
rewrote genuine black inside the frame as 1. `03_cog.py` refuses any GeoTIFF
whose image bands are not all masked by its last band, an alpha. It checks the
mask a reader sees, not the colorinterp: a NoData beside the alpha wins over it,
and an alpha in a 3- or 5-band dataset masks nothing. So an older fly cannot
republish the old shape. It creates the
in-memory copy with `ALPHA=YES`, because rasterio otherwise writes a 2-band
dataset's alpha colorinterp as undefined and `check_same_raster()` refuses the
frame. At every overview level the alpha stays 0/255 and is the mask a reader
sees (`tests/test_cog.py`). GDAL keeps it binary whatever `overview_resampling`
says (measured on 3.12.4); `nearest` is for the image bands.

## Why tags are set before the write (#30)

Set by `03_cog.py` on an in-memory copy before the one COG write (#30). Tagging a
finished COG in place (`r+`, `IGNORE_COG_LAYOUT_BREAK`) moves the IFD to the end
and flips the ghost header's `KNOWN_INCOMPATIBLE_EDITION` to `YES`; that is what
the old `03_cog_tag.py` did. No run timestamp is tagged: the write is
deterministic, so an unchanged frame keeps its bytes and its checksum.
