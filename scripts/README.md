# Headless Validation & Control Scripts

- `scripts/agentic/` — automated headless validation harness (`run_harness.py`), visual regression diffing (`visual_verify.py`), trace slicing (`slice_trace.py`), and `.ipg` unpacking (`unpack_ipg.py`).
- `scripts/control/` — scripted headless gameplay automation driving `eapp --control 127.0.0.1:PORT` via `litewheel-ctl`.
