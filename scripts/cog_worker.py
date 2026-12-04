"""cog_worker.py — 03_cog.py's per-frame write, reachable from a pool worker (#55).

A ProcessPoolExecutor sends its callable to each worker by module name, and the
worker imports that module. 03_cog.py cannot be imported by name (it starts with a
digit), and the tests and checks load it under names of their own, so the pool calls
`convert()` here instead. This loads 03_cog.py by path, once per worker process, and
calls its `convert()`; every byte written is still 03's.
"""

import importlib.util
import os
import sys
from pathlib import Path

COG_SCRIPT = Path(__file__).resolve().parent / "03_cog.py"
# Test hook only: a worker os._exit()s on the frame whose file name this holds, which
# is how tests/test_cog.py makes a worker die the way a segfault or an OOM kill does.
TEST_EXIT_VAR = "COG_WORKER_TEST_EXIT"

_cog = None


def _module():
    global _cog
    if _cog is None:
        spec = importlib.util.spec_from_file_location("cog_stage", COG_SCRIPT)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        _cog = mod
    return _cog


def convert(src: Path, dst: Path, meta: dict) -> str:
    if os.environ.get(TEST_EXIT_VAR) == Path(src).name:
        sys.stdout.flush()
        os._exit(70)
    try:
        return _module().convert(src, dst, meta)
    except (Exception, SystemExit) as e:
        # Only a string crosses back: an exception that will not unpickle in the
        # parent would otherwise surface there as a dead worker.
        raise SystemExit(f"{src}: {e!r}" if str(src) not in str(e) else str(e)) from None
