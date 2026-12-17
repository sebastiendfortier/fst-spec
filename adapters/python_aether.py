#!/usr/bin/env python3
"""JSONL oracle adapter for aether.rpn_grids."""

from __future__ import annotations

import json
import os
import sys
from typing import Any

AETHER_SRC = os.environ.get("AETHER_SRC", "/home/sbf000/ss/aether/src")
if AETHER_SRC not in sys.path:
    sys.path.insert(0, AETHER_SRC)

from aether.rpn_grids import (  # noqa: E402
    decode_egrid_ig_params,
    decode_ps_ig_params,
    encode_l_ig_params,
    encode_ps_ig_params,
)


def handle(req: dict[str, Any]) -> dict[str, Any]:
    op = req["op"]
    req_id = req["id"]

    if op == "l5_cigaxg":
        g = str(req["grtyp"]).strip().upper()
        ig1, ig2, ig3, ig4 = int(req["ig1"]), int(req["ig2"]), int(req["ig3"]), int(req["ig4"])
        if g == "E":
            xg1, xg2, xg3, xg4 = decode_egrid_ig_params(ig1, ig2, ig3, ig4)
        elif g in {"N", "S"}:
            xg1, xg2, xg3, xg4 = decode_ps_ig_params(g, ig1, ig2, ig3, ig4)
        else:
            return {
                "id": req_id,
                "skipped": True,
                "reason": f"aether.rpn_grids does not decode cigaxg for grtyp={g}",
            }
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "xg1": float(xg1),
                "xg2": float(xg2),
                "xg3": float(xg3),
                "xg4": float(xg4),
            },
        }

    if op == "l5_cxgaig":
        g = str(req["grtyp"]).strip().upper()
        xg1, xg2, xg3, xg4 = float(req["xg1"]), float(req["xg2"]), float(req["xg3"]), float(req["xg4"])
        if g == "L":
            ig1, ig2, ig3, ig4 = encode_l_ig_params(xg1, xg2, xg3, xg4)
        elif g in {"N", "S"}:
            ig1, ig2, ig3, ig4 = encode_ps_ig_params(g, xg1, xg2, xg3, xg4)
        else:
            return {
                "id": req_id,
                "skipped": True,
                "reason": f"aether.rpn_grids does not encode cxgaig for grtyp={g}",
            }
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "ig1": int(ig1),
                "ig2": int(ig2),
                "ig3": int(ig3),
                "ig4": int(ig4),
            },
        }

    if op == "l6_hybrid_pressure_ab":
        import numpy as np
        from aether.vertical._levels import levels_visint_lnp_mb_numpy

        px = levels_visint_lnp_mb_numpy(
            5005,
            a=np.array([float(req["a"])], dtype=np.float64),
            b=np.array([float(req["b"])], dtype=np.float64),
            p0_mb=np.array([float(req["p0_hpa"])], dtype=np.float64),
            pref=float(req["pref_pa"]),
            in_log=False,
        )
        return {"id": req_id, "ok": True, "result": {"px_hpa": float(px[0, 0])}}

    if op == "l6_hybrid_pressure_abc":
        import numpy as np
        from aether.vertical._levels import levels_visint_lnp_mb_numpy

        px = levels_visint_lnp_mb_numpy(
            5100,
            a=np.array([float(req["a"])], dtype=np.float64),
            b=np.array([float(req["b"])], dtype=np.float64),
            c=np.array([float(req["c"])], dtype=np.float64),
            p0_mb=np.array([float(req["p0_hpa"])], dtype=np.float64),
            p0_ls_mb=np.array([float(req["p0_ls_hpa"])], dtype=np.float64),
            pref=float(req["pref_pa"]),
            in_log=False,
        )
        return {"id": req_id, "ok": True, "result": {"px_hpa": float(px[0, 0])}}

    return {"id": req_id, "skipped": True, "reason": f"aether-py covers L5 grids and L6 pressure levels (got {op})"}


def main() -> None:
    for line in sys.stdin:
        trimmed = line.strip()
        if not trimmed:
            continue
        req = json.loads(trimmed)
        try:
            resp = handle(req)
        except Exception as exc:
            resp = {"id": req.get("id", "unknown"), "ok": False, "error": f"{type(exc).__name__}: {exc}"}
        sys.stdout.write(json.dumps(resp) + "\n")
    sys.stdout.flush()


if __name__ == "__main__":
    main()
