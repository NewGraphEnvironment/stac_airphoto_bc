# research

What is known about this catalogue's design, measured and kept current, so a later session
does not re-derive it. The rules a run follows are in `CLAUDE.md`; each file here holds the
reasoning, measurements and history behind one of them. Moved out of `CLAUDE.md` in #67, to
keep it under its size budget.

Naming: `<topic>.md`, revised in place; git is the version record.

| file | covers |
|---|---|
| [`build_checks.md`](build_checks.md) | What the render check compares, how the reuse check decides, what the reuse key leaves out, and what the window agreement check sees |
| [`catalogue_metadata.md`](catalogue_metadata.md) | Catalogue metadata counts over the published items, and why PAT-B files are linked, not parsed |
| [`cog_bands.md`](cog_bands.md) | The alpha band contract, how 03 checks the mask, and why tags are set before the write |
| [`collection_history.md`](collection_history.md) | Each rebuild, publish and re-run, the backups in the bucket, and dated counts |
| [`floodplain_aoi.md`](floodplain_aoi.md) | A floodplain AOI's window, source record and provenance |
| [`item_properties.md`](item_properties.md) | Every item property and asset and every COG tag, with what its values mean |
| [`parallel_build.md`](parallel_build.md) | How 02 and 03 split work, handle failures and vouch for files; measured speed-up |
| [`provenance_receipts.md`](provenance_receipts.md) | What each block of a receipt holds, and what it does not yet record |
| [`rotation_placement.md`](rotation_placement.md) | Why rotation is per roll, the series rule, measuring a roll from its own overlap, the check of the 229 rolls published on a default, where `bc5688` and 29 other rolls lie against digital frames, and how far to trust a placed frame, roll-neighbour padding |
