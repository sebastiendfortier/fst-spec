#!/usr/bin/env python3
"""JSONL oracle adapter backed by installed fstpy (reference for L4 extended metadata)."""

from __future__ import annotations

import json
import sys
from typing import Any


def handle(req: dict[str, Any]) -> dict[str, Any]:
    from fstpy.dataframe import parse_typvar
    from fstpy.std_dec import get_data_type_str, get_data_type_value, get_parsed_etiket
    from fstpy.std_enc import create_encoded_standard_etiket, modifiers_to_typvar2

    op = req["op"]
    req_id = req["id"]

    if op == "l4_parse_etiket":
        label, run, impl, member, fmt = get_parsed_etiket(
            str(req["raw"]), str(req.get("etiket_format", ""))
        )
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "label": label,
                "run": run,
                "implementation": impl,
                "ensemble_member": member,
                "etiket_format": fmt,
            },
        }

    if op == "l4_rebuild_etiket":
        et = create_encoded_standard_etiket(
            str(req["label"]),
            str(req["run"]),
            str(req["implementation"]),
            str(req["ensemble_member"]),
            str(req.get("etiket_format", "")),
        )
        return {"id": req_id, "ok": True, "result": {"etiket": et}}

    if op == "l4_parse_typvar":
        (
            multiple_modifications,
            zapped,
            filtered,
            interpolated,
            unit_converted,
            bounded,
            missing_data,
            ensemble_extra_info,
            masks,
            masked,
        ) = parse_typvar(str(req["typvar"]))
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "multiple_modifications": bool(multiple_modifications),
                "zapped": bool(zapped),
                "filtered": bool(filtered),
                "interpolated": bool(interpolated),
                "unit_converted": bool(unit_converted),
                "bounded": bool(bounded),
                "missing_data": bool(missing_data),
                "ensemble_extra_info": bool(ensemble_extra_info),
                "masks": bool(masks),
                "masked": bool(masked),
            },
        }

    if op == "l4_apply_typvar_flags":
        tv = str(req["typvar"])
        c1 = modifiers_to_typvar2(
            bool(req.get("zapped", False)),
            bool(req.get("filtered", False)),
            bool(req.get("interpolated", False)),
            bool(req.get("unit_converted", False)),
            bool(req.get("bounded", False)),
            bool(req.get("ensemble_extra_info", False)),
            bool(req.get("multiple_modifications", False)),
        )
        c0 = tv[:1] if tv else " "
        return {"id": req_id, "ok": True, "result": {"typvar": c0 + c1}}

    if op == "l4_decode_datyp":
        d = int(req["datyp"])
        letter = get_data_type_str(d)
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "letter": str(letter),
                "base": int(d & 0x3F),
                "compressed": bool(d & 128),
                "missing_values": bool(d & 64),
            },
        }

    if op == "l4_datyp_from_letter":
        d = int(get_data_type_value(str(req["letter"])))
        return {"id": req_id, "ok": True, "result": {"datyp": d}}

    return {"id": req_id, "skipped": True, "reason": f"fstpy-ref covers L4 ops only (got {op})"}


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
