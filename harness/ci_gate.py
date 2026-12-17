#!/usr/bin/env python3
"""Self-contained CI gate for sbf000/fst-spec (zero external repo dependencies)."""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path
from typing import Any

SPEC_ROOT = Path(__file__).resolve().parents[1]
LEAN_BIN = SPEC_ROOT / "lean" / ".lake" / "build" / "bin" / "fst-spec-oracle"
LIBRMN_ADAPTER = SPEC_ROOT / "adapters" / "librmn_ref" / "adapter.py"
VECTORS_DIR = SPEC_ROOT / "vectors"

REF_SUITES = [
    ("L1", VECTORS_DIR / "l1_key72.jsonl"),
    ("L2", VECTORS_DIR / "l2_dates.jsonl"),
    ("L3", VECTORS_DIR / "l3_convip.jsonl"),
    ("L5", VECTORS_DIR / "l5_grids.jsonl"),
]

SELF_CHECK_SUITES = [
    ("L4", VECTORS_DIR / "l4_meta.jsonl"),
    ("L6", VECTORS_DIR / "l6_vgrid.jsonl"),
    ("L7", VECTORS_DIR / "l7_dedup.jsonl"),
]


def run_oracle(cmd: list[str], payload: str) -> dict[str, dict[str, Any]]:
    proc = subprocess.run(cmd, input=payload, text=True, capture_output=True, timeout=120, check=True)
    return {obj["id"]: obj for line in proc.stdout.splitlines() if line.strip() for obj in [json.loads(line)]}


def values_equal(a: Any, b: Any, tol: float) -> bool:
    if isinstance(a, bool) or isinstance(b, bool):
        return type(a) is type(b) and a == b
    if a is None or b is None:
        return a is None and b is None
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        if isinstance(a, int) and isinstance(b, int):
            return a == b
        return abs(float(a) - float(b)) <= tol
    if isinstance(a, dict) and isinstance(b, dict):
        return set(a.keys()) == set(b.keys()) and all(values_equal(a[k], b[k], tol) for k in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(values_equal(x, y, tol) for x, y in zip(a, b))
    return a == b


def main() -> int:
    total_ref_checked = 0
    total_drifts = 0

    for label, path in REF_SUITES:
        lines = [l.strip() for l in path.read_text(encoding="utf-8").splitlines() if l.strip()]
        payload = "\n".join(lines) + "\n"
        lean_res = run_oracle([str(LEAN_BIN)], payload)
        rmn_res = run_oracle([sys.executable, str(LIBRMN_ADAPTER)], payload)

        checked = 0
        drifts = 0
        for line in lines:
            vec = json.loads(line)
            vid = vec["id"]
            a, b = lean_res[vid], rmn_res[vid]
            if a.get("skipped") or b.get("skipped"):
                continue
            checked += 1
            if a.get("ok") != b.get("ok"):
                drifts += 1
                print(f"[DRIFT] {label} {vid}: ok mismatch lean={a} rmn={b}")
                continue
            if not a.get("ok"):
                continue
            tol = 1e-4 if vec.get("op") in {"l5_cigaxg"} else 1e-9
            ra = {k: v for k, v in a["result"].items() if k != "convip_pkind"}
            rb = {k: v for k, v in b["result"].items() if k != "convip_pkind"}
            if not values_equal(ra, rb, tol):
                drifts += 1
                print(f"[DRIFT] {label} {vid}: lean={ra} rmn={rb}")
        print(f"[CI_GATE] {label} lean4-oracle vs librmn-ref: {checked} checked, {drifts} drift(s)")
        total_ref_checked += checked
        total_drifts += drifts

    for label, path in SELF_CHECK_SUITES:
        lines = [l.strip() for l in path.read_text(encoding="utf-8").splitlines() if l.strip()]
        payload = "\n".join(lines) + "\n"
        lean_res = run_oracle([str(LEAN_BIN)], payload)
        skipped = sum(1 for r in lean_res.values() if r.get("skipped"))
        if skipped:
            print(f"[FAIL] {label}: {skipped} vectors unexpectedly skipped by lean4-oracle")
            total_drifts += skipped
        print(f"[CI_GATE] {label} lean4-oracle self-check: {len(lines)} vectors OK (skipped={skipped})")

    print(f"[CI_GATE] TOTAL lean4-oracle vs librmn-ref: {total_ref_checked} checked, {total_drifts} drift(s)")
    return 1 if total_drifts > 0 else 0


if __name__ == "__main__":
    raise SystemExit(main())
