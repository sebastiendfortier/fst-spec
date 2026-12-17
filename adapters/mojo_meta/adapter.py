#!/usr/bin/env python3
"""JSONL oracle adapter for cmc_io_fst.xdf.meta_decode (Mojo)."""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any

HERE = Path(__file__).resolve().parent
DRIVER = HERE / "driver.mojo"
MOJO_BIN = Path("/home/sbf000/ss/boreal/boreal-io/.pixi/envs/dev/bin/mojo")
ACTIVATE_SH = Path(
    "/home/sbf000/ss/boreal/boreal-io/.pixi/envs/dev/etc/conda/activate.d/10-activate-max.sh"
)
MOJO_INCLUDE = Path(
    os.environ.get("BOREAL_MOJO_INCLUDE", "/home/sbf000/ss/boreal/boreal-io/src/mojo")
)


def _clean(s: str) -> str:
    return s.replace("\t", " ").replace("\n", " ").replace("\r", " ")


def main() -> None:
    requests: list[dict[str, Any]] = []
    for line in sys.stdin:
        s = line.strip()
        if s:
            requests.append(json.loads(s))

    tsv_lines: list[str] = []
    supported_ops = {
        "l4_parse_etiket",
        "l4_rebuild_etiket",
        "l4_apply_typvar_flags",
        "l4_datyp_from_letter",
    }
    req_by_id: dict[str, dict[str, Any]] = {}

    for req in requests:
        vid = req["id"]
        op = req["op"]
        req_by_id[vid] = req
        if op not in supported_ops:
            continue
        if op == "l4_parse_etiket":
            raw = _clean(str(req["raw"]))
            fmt = _clean(str(req.get("etiket_format", "")))
            tsv_lines.append(f"{op}\t{vid}\t{raw}\t{fmt}")
        elif op == "l4_rebuild_etiket":
            tsv_lines.append(
                "\t".join(
                    [
                        op,
                        vid,
                        _clean(str(req["label"])),
                        _clean(str(req["run"])),
                        _clean(str(req["implementation"])),
                        _clean(str(req["ensemble_member"])),
                        _clean(str(req.get("etiket_format", ""))),
                    ]
                )
            )
        elif op == "l4_apply_typvar_flags":
            b = lambda k: "1" if req.get(k, False) else "0"
            tsv_lines.append(
                "\t".join(
                    [
                        op,
                        vid,
                        _clean(str(req["typvar"])),
                        b("zapped"),
                        b("filtered"),
                        b("interpolated"),
                        b("unit_converted"),
                        b("bounded"),
                        b("ensemble_extra_info"),
                        b("multiple_modifications"),
                    ]
                )
            )
        elif op == "l4_datyp_from_letter":
            tsv_lines.append(f"{op}\t{vid}\t{_clean(str(req['letter']))}")

    mojo_results: dict[str, dict[str, Any]] = {}
    if tsv_lines:
        with tempfile.NamedTemporaryFile("w", suffix=".tsv", delete=False, encoding="utf-8") as tf:
            tf.write("\n".join(tsv_lines) + "\n")
            tsv_path = Path(tf.name)
        try:
            env = os.environ.copy()
            conda_prefix = "/home/sbf000/ss/boreal/boreal-io/.pixi/envs/dev"
            env["CONDA_PREFIX"] = conda_prefix
            env["MODULAR_HOME"] = f"{conda_prefix}/share/max"
            proc = subprocess.run(
                [str(MOJO_BIN), "run", "-I", str(MOJO_INCLUDE), str(DRIVER), str(tsv_path)],
                env=env,
                text=True,
                capture_output=True,
                timeout=120,
                check=False,
            )
            if proc.returncode != 0:
                raise RuntimeError(
                    f"Mojo meta driver failed (rc={proc.returncode}):\n{proc.stderr}\n{proc.stdout}"
                )
            for out_line in proc.stdout.splitlines():
                if not out_line:
                    continue
                parts = out_line.split("\t")
                vid = parts[0]
                status = parts[1]
                req = req_by_id[vid]
                op = req["op"]
                if status == "ERR":
                    mojo_results[vid] = {"id": vid, "ok": False, "error": parts[2]}
                elif status == "SKIP":
                    mojo_results[vid] = {"id": vid, "skipped": True, "reason": parts[2]}
                elif op == "l4_parse_etiket":
                    mojo_results[vid] = {
                        "id": vid,
                        "ok": True,
                        "result": {
                            "label": parts[2],
                            "run": parts[3] or None,
                            "implementation": parts[4] or None,
                            "ensemble_member": parts[5] or None,
                            "etiket_format": parts[6],
                        },
                    }
                elif op == "l4_rebuild_etiket":
                    mojo_results[vid] = {"id": vid, "ok": True, "result": {"etiket": parts[2]}}
                elif op == "l4_apply_typvar_flags":
                    mojo_results[vid] = {"id": vid, "ok": True, "result": {"typvar": parts[2]}}
                elif op == "l4_datyp_from_letter":
                    mojo_results[vid] = {"id": vid, "ok": True, "result": {"datyp": int(parts[2])}}
        finally:
            tsv_path.unlink(missing_ok=True)

    for req in requests:
        vid = req["id"]
        if vid in mojo_results:
            resp = mojo_results[vid]
        else:
            resp = {
                "id": vid,
                "skipped": True,
                "reason": f"cmc_io_fst.xdf.meta_decode skips {req['op']}",
            }
        sys.stdout.write(json.dumps(resp) + "\n")
    sys.stdout.flush()


if __name__ == "__main__":
    main()
