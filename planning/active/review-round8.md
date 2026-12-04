# Code-check round 8 (#55): commit c5b8a37 only

## Checklist read

Index read from file (/tmp/codecheck.Cgr7il/index). Read `git show c5b8a37 -- scripts tests`,
`scripts/aoi.R` (`aoi_georef_cluster_stop()` through `aoi_georef_orphans_refuse()`),
`scripts/02_georef.R` (every `aoi_georef_*` and `pidfile` site), and `call_line()` in
`tests/test_aoi.R`. Ran `Rscript tests/test_aoi.R` in a detached worktree at HEAD (removed after),
a mutation harness over the new assertion, the rendered `stop()` message, and the suggested `ps`
command against `/bin/ps`.

## Clean

Probes behind the verdict:

- **Doc of `aoi_georef_live_workers()`**: each sentence matches the code. It matches on
  `.workRSOCK` in `ps -p <pid> -o command=`, so another R session's PSOCK worker on a reused PID
  matches, and the refusal does say how to tell them apart.
- **Refusal message**: rendered with `pidfile` as the default path. It reads `PIDs 123, 456, recorded
  in data/raw/georef/workers.pid by an earlier 02 run, ... delete data/raw/georef/workers.pid. Then
  run 02 again.` It is about 300 characters, well under `warning.length`. Each claim holds:
  - the PIDs come from that file;
  - "running as R PSOCK workers" is exactly the `.workRSOCK` test;
  - deleting the file makes the next call return at `!file.exists()`;
  - once the workers exit, the PID list is empty and the file is unlinked.
- **`ps -o lstart=,command= -p <pid>`** on macOS `/bin/ps` (the `ps` on PATH) prints the start time
  and the full command with no header, exit 0.
- **New test** passes at HEAD (`tests/test_aoi.R`: all assertions passed, 4 skipped, all of them
  skips that predate this commit). Mutations:
  - drop the `aoi_georef_orphans_refuse()` line: FALSE. `call_line` returns Inf, and
    `is.finite()` catches it.
  - drop `, pidfile = aoi_georef_pidfile()`: FALSE. No `SYMBOL_SUB` is left on the line, and
    `call_line` for `aoi_georef_pidfile` is Inf.
  - move the refusal after the cluster line: FALSE.
- **Where it passes vacuously**: Inf cannot make it pass, because all three call lines are checked
  with `is.finite()` and the `aoi_georef_pidfile` comparison is `==` against a finite `start`. It
  works by line, though, so two contrived rewrites still pass:
  - `aoi_georef_cluster(workers) else foo(pidfile = aoi_georef_pidfile())` on one line;
  - `if (FALSE) aoi_georef_orphans_refuse()`.

  Neither is in the tree. This is a limit of any parse-data pin, not a defect in this commit.
