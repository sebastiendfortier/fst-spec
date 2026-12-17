#!/usr/bin/env python3
"""Multi-way differential runner across fstmeta (Rust), boreal-io (Python), and Mojo."""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path
from typing import Any

SPEC_ROOT = Path(__file__).resolve().parents[1]
VECTORS_DIR = SPEC_ROOT / "vectors"
AUDIT_DIR = SPEC_ROOT / "audit"

LEAN_BIN = SPEC_ROOT / "lean" / ".lake" / "build" / "bin" / "fst-spec-oracle"
LIBRMN_ADAPTER = SPEC_ROOT / "adapters" / "librmn_ref" / "adapter.py"
RUST_BIN = SPEC_ROOT / "adapters" / "rust_fstmeta" / "target" / "debug" / "fstmeta-oracle-adapter"
PIXI_PYTHON = Path("/home/sbf000/ss/boreal/boreal-io/.pixi/envs/default/bin/python")
DEV_PYTHON = Path("/home/sbf000/ss/boreal/boreal-io/.pixi/envs/dev/bin/python")
AETHER_PYTHON = Path("/home/sbf000/ss/aether/.pixi/envs/dev/bin/python")
PY_ADAPTER = SPEC_ROOT / "adapters" / "python_boreal.py"

ADAPTERS: list[tuple[str, list[str]]] = [
    ("lean4-oracle", [str(LEAN_BIN)]),
    ("librmn-ref", [str(PIXI_PYTHON), str(LIBRMN_ADAPTER)]),
    ("fstpy-ref", [str(DEV_PYTHON), str(SPEC_ROOT / "adapters" / "fstpy_ref.py")]),
    ("fstmeta-rust", [str(RUST_BIN)]),
    ("boreal-fst-py", [str(PIXI_PYTHON), str(PY_ADAPTER), "--impl", "boreal-fst-py"]),
    ("boreal-xarray-py", [str(PIXI_PYTHON), str(PY_ADAPTER), "--impl", "boreal-xarray-py"]),
    ("boreal-zap-py", [str(PIXI_PYTHON), str(PY_ADAPTER), "--impl", "boreal-zap-py"]),
    ("boreal-mojo", [str(PIXI_PYTHON), str(PY_ADAPTER), "--impl", "boreal-mojo"]),
    ("boreal-mojo-meta", [str(DEV_PYTHON), str(SPEC_ROOT / "adapters" / "mojo_meta" / "adapter.py")]),
    ("aether-py", [str(AETHER_PYTHON), str(SPEC_ROOT / "adapters" / "python_aether.py")]),
]

VECTOR_FILES: list[tuple[str, str, Path]] = [
    ("l1-l3", "L1: 72-Byte Key", VECTORS_DIR / "l1_key72.jsonl"),
    ("l1-l3", "L2: CMC Dates", VECTORS_DIR / "l2_dates.jsonl"),
    ("l1-l3", "L3: convip & Intervals", VECTORS_DIR / "l3_convip.jsonl"),
    ("l4", "L4: Extended Metadata (Etiket, Typvar, Datyp)", VECTORS_DIR / "l4_meta.jsonl"),
    ("l5", "L5: Horizontal Grids (cigaxg/cxgaig)", VECTORS_DIR / "l5_grids.jsonl"),
    ("l6", "L6: Vertical Coordinates (vgrid)", VECTORS_DIR / "l6_vgrid.jsonl"),
    ("l7", "L7: Descriptor Deduplication", VECTORS_DIR / "l7_dedup.jsonl"),
]

# Extra diagnostic keys an adapter may emit that are not part of the shared contract.
IGNORED_EXTRA_KEYS = {"convip_pkind"}


def load_vectors(path: Path) -> list[dict[str, Any]]:
    rows = []
    with path.open("r", encoding="utf-8") as f:
        for line in f:
            s = line.strip()
            if s:
                rows.append(json.loads(s))
    return rows


def run_adapter(name: str, cmd: list[str], payload: str) -> dict[str, dict[str, Any]]:
    proc = subprocess.run(
        cmd,
        input=payload,
        text=True,
        capture_output=True,
        timeout=120,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"Adapter {name} failed (rc={proc.returncode}):\n{proc.stderr}")
    out: dict[str, dict[str, Any]] = {}
    for line in proc.stdout.splitlines():
        s = line.strip()
        if not s:
            continue
        obj = json.loads(s)
        out[obj["id"]] = obj
    return out


def values_equal(a: Any, b: Any, tol: float = 1e-9) -> bool:
    if isinstance(a, bool) or isinstance(b, bool):
        return type(a) is type(b) and a == b
    if a is None or b is None:
        return a is None and b is None
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        if isinstance(a, int) and isinstance(b, int):
            return a == b
        return abs(float(a) - float(b)) <= tol
    if isinstance(a, dict) and isinstance(b, dict):
        if set(a.keys()) != set(b.keys()):
            return False
        return all(values_equal(a[k], b[k], tol=tol) for k in a)
    if isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            return False
        return all(values_equal(x, y, tol=tol) for x, y in zip(a, b))
    return a == b


def compare_responses(
    vec: dict[str, Any], responses: dict[str, dict[str, Any]]
) -> tuple[str, list[str]]:
    active = {
        name: resp for name, resp in responses.items() if not resp.get("skipped", False)
    }
    if len(active) < 2:
        only = ", ".join(active.keys()) if active else "none"
        return "SINGLE", [f"only {only} active"]

    ok_flags = {name: bool(resp.get("ok", False)) for name, resp in active.items()}
    if len(set(ok_flags.values())) > 1:
        details = [
            f"{name}: {'OK' if ok else 'ERR(' + str(active[name].get('error', '')) + ')'}"
            for name, ok in ok_flags.items()
        ]
        return "DRIFT", details

    if not all(ok_flags.values()):
        return "ERROR", [f"{n}: {r.get('error', '')}" for n, r in active.items()]

    # All active adapters succeeded; compare field by field.
    cleaned: dict[str, dict[str, Any]] = {}
    all_keys: set[str] = set()
    for name, resp in active.items():
        res = {k: v for k, v in resp["result"].items() if k not in IGNORED_EXTRA_KEYS}
        cleaned[name] = res
        all_keys.update(res.keys())

    tol = 1e-4 if vec.get("op") in {"l5_cigaxg", "l6_hybrid_5001_ab", "l6_hybrid_pressure_ab", "l6_hybrid_pressure_abc"} else 1e-9
    diffs: list[str] = []
    for k in sorted(all_keys):
        vals = {name: res.get(k, "<MISSING>") for name, res in cleaned.items()}
        items = list(vals.items())
        first_val = items[0][1]
        if any(not values_equal(first_val, v, tol=tol) for _, v in items[1:]):
            fmt = ", ".join(f"{n}={v!r}" for n, v in items)
            diffs.append(f"`{k}`: {fmt}")

    if diffs:
        return "DRIFT", diffs
    return "AGREE", []


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--report-only",
        action="store_true",
        help="Exit 0 even when drifts are detected (for audit reporting).",
    )
    parser.add_argument(
        "--layer",
        choices=["all", "l1-l3", "l4", "l5", "l6", "l7"],
        default="all",
        help="Which vector layer(s) to run.",
    )
    args = parser.parse_args()

    if not RUST_BIN.is_file():
        sys.stderr.write(f"Missing Rust adapter binary: {RUST_BIN}\n")
        return 2

    selected_files = [
        (layer_name, path)
        for group, layer_name, path in VECTOR_FILES
        if args.layer == "all" or args.layer == group
    ]

    all_vectors: list[tuple[str, dict[str, Any]]] = []
    for layer_name, path in selected_files:
        for vec in load_vectors(path):
            all_vectors.append((layer_name, vec))

    payload = "\n".join(json.dumps(vec) for _, vec in all_vectors) + "\n"

    results_by_adapter: dict[str, dict[str, dict[str, Any]]] = {}
    for name, cmd in ADAPTERS:
        results_by_adapter[name] = run_adapter(name, cmd, payload)

    counts = {"AGREE": 0, "DRIFT": 0, "SINGLE": 0, "ERROR": 0}
    title = (
        "# Live L4 Extended Metadata Differential Audit Results"
        if args.layer == "l4"
        else "# Live L5 Horizontal Grids Differential Audit Results"
        if args.layer == "l5"
        else "# Live L6 Vertical Coordinates Differential Audit Results"
        if args.layer == "l6"
        else "# Live L7 Descriptor Deduplication Differential Audit Results"
        if args.layer == "l7"
        else "# Live Differential Audit Results"
    )
    adapter_list = ", ".join(f"`{n}`" for n, _ in ADAPTERS)
    md_lines: list[str] = [
        title,
        "",
        f"Adapters: {adapter_list}.",
        "",
    ]

    current_layer = ""
    for layer_name, vec in all_vectors:
        if layer_name != current_layer:
            current_layer = layer_name
            print(f"\n=== {layer_name} ===")
            md_lines.extend(
                [
                    f"## {layer_name}",
                    "",
                    "| Vector ID | Op | Status | Active Impls | Diffs / Notes |",
                    "| :--- | :--- | :--- | :--- | :--- |",
                ]
            )

        vid = vec["id"]
        per_impl = {name: results_by_adapter[name][vid] for name, _ in ADAPTERS}
        status, details = compare_responses(vec, per_impl)
        counts[status] += 1

        active_names = [
            name for name, _ in ADAPTERS if not per_impl[name].get("skipped", False)
        ]
        detail_str = "; ".join(details) if details else vec.get("note", "")
        print(f"  [{status:6}] {vid:34} ({', '.join(active_names)})")
        if status == "DRIFT":
            for d in details:
                print(f"           -> {d}")

        md_lines.append(
            f"| `{vid}` | `{vec['op']}` | **{status}** | {', '.join(active_names)} | {detail_str} |"
        )
        if layer_name != current_layer:
            pass

    oracle_ref_drifts = 0
    oracle_ref_checked = 0
    for _, vec in all_vectors:
        vid = vec["id"]
        l_resp = results_by_adapter["lean4-oracle"][vid]
        r_resp = results_by_adapter["librmn-ref"][vid]
        if not l_resp.get("skipped", False) and not r_resp.get("skipped", False):
            oracle_ref_checked += 1
            st, _ = compare_responses(vec, {"lean4-oracle": l_resp, "librmn-ref": r_resp})
            if st != "AGREE":
                oracle_ref_drifts += 1

    locked_l4_adapters = [
        "lean4-oracle",
        "fstmeta-rust",
        "boreal-fst-py",
        "boreal-xarray-py",
        "boreal-zap-py",
        "boreal-mojo-meta",
    ]
    locked_l4_checked = 0
    locked_l4_drifts = 0
    for _, vec in all_vectors:
        if not vec["op"].startswith("l4_"):
            continue
        vid = vec["id"]
        sub = {
            n: results_by_adapter[n][vid]
            for n in locked_l4_adapters
            if not results_by_adapter[n][vid].get("skipped", False)
        }
        if len(sub) >= 2:
            locked_l4_checked += 1
            st, _ = compare_responses(vec, sub)
            if st != "AGREE" and st != "ERROR":
                locked_l4_drifts += 1

    md_lines.extend(
        [
            "",
            "## Summary",
            "",
            f"- **AGREE**: {counts['AGREE']}",
            f"- **DRIFT**: {counts['DRIFT']}",
            f"- **SINGLE** (only 1 active adapter): {counts['SINGLE']}",
            f"- **ERROR**: {counts['ERROR']}",
            f"- **`lean4-oracle` vs `librmn-ref` parity**: {oracle_ref_checked} checked, **{oracle_ref_drifts} drift(s)**",
            f"- **Locked L4 spec parity** (`lean4-oracle` + `fstmeta-rust` + `boreal-*`): {locked_l4_checked} checked, **{locked_l4_drifts} drift(s)**",
            "",
        ]
    )

    out_name = (
        "live-l4-diff-results.md"
        if args.layer == "l4"
        else "live-l5-diff-results.md"
        if args.layer == "l5"
        else "live-l6-diff-results.md"
        if args.layer == "l6"
        else "live-l7-diff-results.md"
        if args.layer == "l7"
        else "live-diff-results.md"
    )
    out_file = AUDIT_DIR / out_name
    out_file.write_text("\n".join(md_lines), encoding="utf-8")
    print(
        f"\nSummary: AGREE={counts['AGREE']} DRIFT={counts['DRIFT']} "
        f"SINGLE={counts['SINGLE']} ERROR={counts['ERROR']}"
    )
    print(
        f"Oracle vs librmn-ref parity: {oracle_ref_checked} checked, "
        f"{oracle_ref_drifts} drift(s)"
    )
    print(
        f"Locked L4 spec parity (lean4-oracle + fstmeta-rust + boreal-*): {locked_l4_checked} checked, "
        f"{locked_l4_drifts} drift(s)"
    )
    print(f"Wrote {out_file}")

    if not args.report_only and (counts["DRIFT"] > 0 or counts["ERROR"] > 0):
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
