## Outcome

`06_catalogue_fetch.R` stopped at `bind_rows()` once v1.2.0's 20,999 ids put a batch with an all-null `ground_sample_distance` (character) beside integer batches. It now binds through `aoi_catalogue_bind()`, which gives each column the type it has where it holds values, and it refuses a snapshot whose column classes moved. Re-run over v1.2.0, it reconciled all 20,999 ids. The same PR records each source thumbnail's sha256 in the georef manifest (`source_sha256`, from the same read as the md5) for #52's receipts. 01 deletes a fetched file that is not a whole JPEG and ledgers it `fetch_failed`, and 02 refuses one it still meets. A migration step backfills the column, and two remedies stop prescribing `FORCE_REFRESH`. #65's loose ends were also closed: dated figures, the rotation table, the reuse check's cost and `00_review_samples.R`'s source check. Nothing published changes. The plan review (21 findings, 1 disproved) moved the broken-file handling into 01 and made the migration testable. Code-check took 3 rounds, each with one finding: a failed transfer's partial file, an NA md5 that read as a match, and a doc pointer. The loop ended on an enumeration.

## Measurement

- 06 over v1.2.0: 42 batches; `ground_sample_distance` all null in batches 5, 8, 9, 10 and 35; 20,999 rows, every column's class as in the 10,101 snapshot.
- Catalogue metadata over 20,999 items: `georef_metadata`/`patb_georef` 3,991 (14 distinct PAT-B files), `camera_calibration` 3,518, `flight_log` 16,517, and the `georef_metadata_ind` x `patb_georef_url` table is diagonal.
- Thumbnails: all 20,999 start `FF D8 FF` and end `FF D9`. That is why a strict end-marker check refuses no good file.
- Backfill: 20,999 of 20,999 filled in 1 min 34 s, and 20 of 20 seeded rows match `shasum`. The first run moved the last digit of 2,005 bearings, by at most 2.8e-14, through a numeric round trip. The strict read-back allows that, but the script was changed to write the text it reads and re-run from the backup: old columns are now byte-identical.
- 05 over the migrated manifest: 21,000 JSON byte-identical to `data/stac`.
- Parallel check (50-frame floor): 206 of 206 identical, 1.3x.

## Evidence

`data/logs/parallel/20261205T173901Z-georef` (build machine, gitignored); the migration's backup `data/raw/georef/manifest.csv.pre62`.

## Owed

- Mark #54 done by hand once this PR merges. Its last box is ticked in Phase 1

Closed by: the pull request for branch 62-06-catalogue-fetch-r-fails-when-a-batch
