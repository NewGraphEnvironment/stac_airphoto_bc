# Plan review — #55 (Plan agent, spawned 2026-12-04T14:06Z, returned during Phase 2)

Verdict per finding, probed before acting.

| finding | verdict |
|---|---|
| B1 the 02 parity sample never splits a year | **Fixed.** The check samples whole rolls (median roll 43 frames on neexdzii_kwa, measured), uses `workers = 1` chunking as the serial reference (today's one call per year) and the stage's `min_chunk` for the parallel run, and refuses unless at least one year was split. |
| B2 the windows on this tree were sized with fly 0eeb977, installed is 90e37e4, so 02's inputs refuse | **Confirmed by probe** (`aoi_georef_inputs("se_c")` refuses). Resolved without touching data: the check passes `require_fly = FALSE` and `check = FALSE`, skipping the fly-match and the bearing/digest checks. Parity compares serial with parallel under one fly, so the window's provenance does not bear on it. Re-running 01 is #53's work. |
| G1 a dead R worker cannot be traced to its job with clusterApplyLB | **Accepted, documented.** It aborts naming the run's frames, and the test covers it. The decision text is corrected to say so. |
| G2 PSOCK workers outlive a failed run, and fly writes straight to its output | **Fixed.** `aoi_georef_cluster()` records the worker PIDs, and `aoi_georef_cluster_stop()` stops the cluster and kills any still alive. |
| G3 03's dead-worker message rarely names the frame in flight | **Fixed.** At most 2 × workers futures are outstanding, so the frames listed are the ones in flight. |
| G4 an unpicklable exception reads as a dead worker | **Fixed.** `cog_worker.convert` re-raises any failure as `SystemExit` with a string. |
| G5 `terra::gdalCache` does not reach sf's GDAL | **Already handled.** `GDAL_CACHEMAX` is set before `library(sf)` in each worker. The plan text is corrected: R workers only; Python's thumbnails need no cap. |
| G6 the manifest merge is untested | **Fixed.** Moved into `aoi_georef_manifest_merge()` and tested. |
| G7 a dest repeated across chunks | **Fixed.** `aoi_georef_jobs()` refuses duplicate dests. |
| G8 identical manifest rows reduce to the same frames succeeding | **Accepted.** The check compares results (airp_id, relative dest, success), file sets and md5s in separate temp roots. |
| G9 reassembly order | **Already covered.** The chunk test asserts `identical(unlist(ch), seq_len(n))`, and the run test asserts job order. |
| G10 whole-window warnings repeated per chunk | **Already handled.** They are deduplicated per year, and tested. |
| G11 fly in the workers, `--workers` validation in 03 | **Fixed** both. There is no hung-worker timeout: declined, since no hang has been seen. |
| O1 stale unlinks now happen up front | **Accepted.** Noted in NEWS. 03's orphan and vouching guards keep it safe. |
| A1 per-frame fly failures stay non-fatal (`georef_failed`) | **Accepted.** Stated in the acceptance table. |
| A2 the sample's speed-up does not carry over to a full build | **Accepted.** The check times the parent's build phase on its own. |
| A3, A4, S3 | Agreed. No change needed. |
| S1 `cog_worker.py` is not in the plan | **Fixed** in the plan. |
| S2 the COG check repeats #44's rewrite check | **Kept.** It is the only one that times the pool and exercises the in-worker write. |
