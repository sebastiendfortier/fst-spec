#!/usr/bin/env python3
"""JSONL oracle adapter for boreal.io.fst, boreal.io.xarray, and cmc_io_fst (Mojo)."""

from __future__ import annotations

import argparse
import json
import os
import sys
import tempfile
from pathlib import Path
from typing import Any

BOREAL_SRC = os.environ.get("BOREAL_SRC", "/home/sbf000/ss/boreal/boreal-io/src")
if BOREAL_SRC not in sys.path:
    sys.path.insert(0, BOREAL_SRC)


def make_synthetic_xdf(entry72: bytes) -> bytes:
    """Wrap one 72-byte entry in a minimal valid XDF/STDR file (page at word 27)."""
    if len(entry72) != 72:
        raise ValueError(f"expected 72 bytes, got {len(entry72)}")
    # Word 27 (1-based 64-bit word) -> byte offset (27 - 1) * 8 = 208
    header = bytearray(208)
    header[12:16] = b"STDR"
    # Page header is 8 x 32-bit big-endian words (32 bytes):
    # word 4 (offset 16) = nxt = 0, word 5 (offset 20) = nent = 1
    page_hdr = bytearray(32)
    page_hdr[16:20] = (0).to_bytes(4, "big")
    page_hdr[20:24] = (1).to_bytes(4, "big")
    return bytes(header) + bytes(page_hdr) + entry72


def handle_fst_py(req: dict[str, Any]) -> dict[str, Any]:
    import numpy as np
    from boreal.io.fst.convip import KIND_PKIND, decode_ip_plus, encode_ip1_python
    from boreal.io.fst.dates import _incdatr, npas_from_origin, origin_date
    from boreal.io.fst.decode_headers import decode_entry
    from boreal.io.fst.ip_decode import (
        DecodeIpError,
        decode_ip123,
        get_interval,
        is_surface,
        kind_to_string,
    )

    op = req["op"]
    req_id = req["id"]

    if op == "l1_decode_key72":
        raw = np.frombuffer(bytes.fromhex(req["hex"]), dtype=np.uint8)
        d = decode_entry(raw, path="spec.fst", storage="xdf")
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "dltf": int(d["dltf"]),
                "lng": int(d["lng"]),
                "addr": int(d["addr"]),
                "deet": int(d["deet"]),
                "nbits": int(d["nbits"]),
                "ni": int(d["ni"]),
                "nj": int(d["nj"]),
                "nk": int(d["nk"]),
                "grtyp": str(d["grtyp"]),
                "datyp": int(d["datyp"]),
                "npas": int(d["npas"]),
                "ig1": int(d["ig1"]),
                "ig2": int(d["ig2"]),
                "ig3": int(d["ig3"]),
                "ig4": int(d["ig4"]),
                "ip1": int(d["ip1"]),
                "ip2": int(d["ip2"]),
                "ip3": int(d["ip3"]),
                "nomvar": str(d["nomvar"]),
                "typvar": str(d["typvar"]),
                "etiket": str(d["etiket"]),
                "datev": int(d["datev"]),
                "dateo": int(d["dateo"]),
            },
        }

    if op == "l2_origin_date":
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "dateo": int(origin_date(int(req["datev"]), int(req["deet"]), int(req["npas"])))
            },
        }

    if op == "l2_incdatr":
        return {
            "id": req_id,
            "ok": True,
            "result": {"stamp": int(_incdatr(int(req["stamp"]), float(req["hours"])))},
        }

    if op == "l2_npas_from_origin":
        npas = npas_from_origin(int(req["dateo"]), int(req["datev"]), int(req["deet"]))
        return {
            "id": req_id,
            "ok": True,
            "result": {"npas": None if npas is None else int(npas)},
        }

    if op == "l2_stamp_to_iso":
        return {"id": req_id, "skipped": True, "reason": "boreal.io.fst.dates has no ISO formatter"}

    if op == "l3_decode_ip":
        k, v = decode_ip_plus(int(req["ip"]))
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "kind": int(k),
                "value": float(v),
                # ip_decode.kind_to_string is what fstpy-compatible metadata uses
                "pkind": kind_to_string(int(k)),
                "convip_pkind": KIND_PKIND.get(int(k), ""),
            },
        }

    if op == "l3_encode_ip1":
        ip1 = encode_ip1_python(
            float(req["level"]), int(req["kind"]), old_style=bool(req.get("old_style", False))
        )
        return {"id": req_id, "ok": True, "result": {"ip1": int(ip1)}}

    if op == "l3_is_surface":
        return {
            "id": req_id,
            "ok": True,
            "result": {"is_surface": bool(is_surface(int(req["kind"]), float(req["value"])))},
        }

    if op == "l3_build_interval":
        nv = str(req["nomvar"]).strip()
        if nv in {">>", "^^", "!!", "^>"}:
            return {"id": req_id, "ok": True, "result": {"interval": None}}
        try:
            i1, i2, i3 = decode_ip123(nv, int(req["ip1"]), int(req["ip2"]), int(req["ip3"]))
        except DecodeIpError as exc:
            return {"id": req_id, "ok": False, "error": str(exc)}
        iv = get_interval(int(req["ip1"]), int(req["ip2"]), int(req["ip3"]), i1, i2, i3, nomvar=nv)
        if iv is None:
            return {"id": req_id, "ok": True, "result": {"interval": None}}
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "interval": {
                    "ip": iv.ip,
                    "low": float(iv.low),
                    "high": float(iv.high),
                    "kind": int(iv.kind),
                }
            },
        }

    if op == "l4_parse_etiket":
        from boreal.io.fst.l4_meta import parse_etiket

        label, run, impl, member, fmt = parse_etiket(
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

    if op == "l6_vcode_from_kind_version":
        from boreal.io.fst.vgrid_decode import vcode_from_kind_version

        return {
            "id": req_id,
            "ok": True,
            "result": {"vcode": int(vcode_from_kind_version(int(req["kind"]), int(req["version"])))},
        }

    if op == "l6_hybrid_5001_ab":
        from boreal.io.fst.vgrid_decode import hybrid_5001_ab

        a, b = hybrid_5001_ab(
            np.array([float(req["eta"])], dtype=np.float64),
            ptop=float(req["ptop"]),
            pref=float(req["pref"]),
            rcoef=float(req["rcoef"]),
        )
        return {"id": req_id, "ok": True, "result": {"a": float(a[0]), "b": float(b[0])}}

    if op == "l6_hybrid_pressure_ab":
        from boreal.io.fst.vgrid_decode import hybrid_pressure_ab

        px = hybrid_pressure_ab(
            float(req["a"]),
            float(req["b"]),
            np.array([float(req["p0_hpa"])], dtype=np.float64),
            pref=float(req["pref_pa"]),
        )
        return {"id": req_id, "ok": True, "result": {"px_hpa": float(px[0])}}

    if op == "l6_hybrid_pressure_abc":
        from boreal.io.fst.vgrid_decode import hybrid_pressure_abc

        px = hybrid_pressure_abc(
            float(req["a"]),
            float(req["b"]),
            float(req["c"]),
            np.array([float(req["p0_hpa"])], dtype=np.float64),
            np.array([float(req["p0_ls_hpa"])], dtype=np.float64),
            pref=float(req["pref_pa"]),
        )
        return {"id": req_id, "ok": True, "result": {"px_hpa": float(px[0])}}

    return {"id": req_id, "skipped": True, "reason": f"unsupported op {op}"}


def handle_xarray_py(req: dict[str, Any]) -> dict[str, Any]:
    from boreal.io.xarray.cmc_date import cmc_stamp_to_datetime
    from boreal.io.xarray.meta_decode import parse_etiket

    op = req["op"]
    req_id = req["id"]
    if op == "l2_stamp_to_iso":
        dt = cmc_stamp_to_datetime(int(req["stamp"]))
        return {
            "id": req_id,
            "ok": True,
            "result": {"iso": dt.strftime("%Y-%m-%dT%H:%M:%S") if dt is not None else None},
        }
    if op == "l4_parse_etiket":
        label, run, impl, member, fmt = parse_etiket(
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
    if op == "l5_cigaxg":
        from boreal.io.xarray.grid import (
            decode_egrid_ig_params,
            decode_lgrid_ig_params,
            decode_ps_ig_params,
        )

        g = str(req["grtyp"]).strip().upper()
        ig1, ig2, ig3, ig4 = int(req["ig1"]), int(req["ig2"]), int(req["ig3"]), int(req["ig4"])
        if g == "E":
            xg1, xg2, xg3, xg4 = decode_egrid_ig_params(ig1, ig2, ig3, ig4)
        elif g == "L":
            xg1, xg2, xg3, xg4 = decode_lgrid_ig_params(ig1, ig2, ig3, ig4)
        elif g in {"N", "S"}:
            xg1, xg2, xg3, xg4 = decode_ps_ig_params(g, ig1, ig2, ig3, ig4)
        else:
            return {"id": req_id, "skipped": True, "reason": f"boreal.io.xarray.grid does not decode cigaxg for grtyp={g}"}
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
    return {"id": req_id, "skipped": True, "reason": "boreal.io.xarray adapter covers L2 ISO dates, L4 etiket, and L5 cigaxg"}


def handle_zap_py(req: dict[str, Any]) -> dict[str, Any]:
    from boreal.io.zap.zap import _apply_flags, _parse_nbits_storage, _rebuild_etiket

    op = req["op"]
    req_id = req["id"]

    if op == "l4_rebuild_etiket":
        et = _rebuild_etiket(
            "",
            run=req["run"] if "run" in req else None,
            label=req["label"] if "label" in req else None,
            implementation=req["implementation"] if "implementation" in req else None,
            ensemble_member=req["ensemble_member"] if "ensemble_member" in req else None,
            etiket_format=req["etiket_format"] if req.get("etiket_format") else None,
        )
        return {"id": req_id, "ok": True, "result": {"etiket": et}}

    if op == "l4_apply_typvar_flags":
        flags = {
            "zapped": bool(req.get("zapped", False)),
            "filtered": bool(req.get("filtered", False)),
            "interpolated": bool(req.get("interpolated", False)),
            "unit_converted": bool(req.get("unit_converted", False)),
            "bounded": bool(req.get("bounded", False)),
            "ensemble_extra_info": bool(req.get("ensemble_extra_info", False)),
            "multiple_modifications": bool(req.get("multiple_modifications", False)),
        }
        out = _apply_flags(str(req["typvar"]), flags)
        return {"id": req_id, "ok": True, "result": {"typvar": out}}

    if op == "l4_datyp_from_letter":
        datyp, _ = _parse_nbits_storage(str(req["letter"]) + "16")
        return {"id": req_id, "ok": True, "result": {"datyp": int(datyp)}}

    return {"id": req_id, "skipped": True, "reason": f"boreal.io.zap adapter does not cover {op}"}


_MOJO_HDR = None
_MOJO_DATA = None


def _get_mojo() -> tuple[Any, Any]:
    global _MOJO_HDR, _MOJO_DATA
    if _MOJO_HDR is None or _MOJO_DATA is None:
        from boreal.io.fst.mojo_ext import import_mojo_extension

        _MOJO_HDR = import_mojo_extension("cmc_io_fst_hdr")
        _MOJO_DATA = import_mojo_extension("cmc_io_fst_data")
    return _MOJO_HDR, _MOJO_DATA


def handle_mojo(req: dict[str, Any]) -> dict[str, Any]:
    hdr_mod, data_mod = _get_mojo()
    op = req["op"]
    req_id = req["id"]

    if op == "l1_decode_key72":
        raw = bytes.fromhex(req["hex"])
        xdf_bytes = make_synthetic_xdf(raw)
        with tempfile.TemporaryDirectory() as tmpdir:
            fpath = Path(tmpdir) / "entry.std"
            fpath.write_bytes(xdf_bytes)
            rows = hdr_mod.list_headers(str(fpath), True)
        if len(rows) != 1:
            return {
                "id": req_id,
                "ok": False,
                "error": f"expected 1 row from list_headers, got {len(rows)}",
            }
        d = rows[0]
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "dltf": int(d["dltf"]),
                "lng": int(d["lng"]),
                "addr": int(d["addr"]),
                "deet": int(d["deet"]),
                "nbits": int(d["nbits"]),
                "ni": int(d["ni"]),
                "nj": int(d["nj"]),
                "nk": int(d["nk"]),
                "grtyp": str(d["grtyp"]),
                "datyp": int(d["datyp"]),
                "npas": int(d["npas"]),
                "ig1": int(d["ig1"]),
                "ig2": int(d["ig2"]),
                "ig3": int(d["ig3"]),
                "ig4": int(d["ig4"]),
                "ip1": int(d["ip1"]),
                "ip2": int(d["ip2"]),
                "ip3": int(d["ip3"]),
                "nomvar": str(d["nomvar"]),
                "typvar": str(d["typvar"]),
                "etiket": str(d["etiket"]),
                "datev": int(d["datev"]),
                "dateo": int(d["dateo"]),
            },
        }

    if op == "l3_encode_ip1":
        ip1 = data_mod.encode_ip1(
            float(req["level"]), int(req["kind"]), bool(req.get("old_style", False))
        )
        return {"id": req_id, "ok": True, "result": {"ip1": int(ip1)}}

    return {"id": req_id, "skipped": True, "reason": f"cmc_io_fst .so does not export {op}"}


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--impl",
        required=True,
        choices=["boreal-fst-py", "boreal-xarray-py", "boreal-zap-py", "boreal-mojo"],
    )
    args = parser.parse_args()

    dispatch = {
        "boreal-fst-py": handle_fst_py,
        "boreal-xarray-py": handle_xarray_py,
        "boreal-zap-py": handle_zap_py,
        "boreal-mojo": handle_mojo,
    }[args.impl]

    for line in sys.stdin:
        trimmed = line.strip()
        if not trimmed:
            continue
        req = json.loads(trimmed)
        try:
            resp = dispatch(req)
        except Exception as exc:
            resp = {"id": req.get("id", "unknown"), "ok": False, "error": f"{type(exc).__name__}: {exc}"}
        sys.stdout.write(json.dumps(resp) + "\n")
    sys.stdout.flush()


if __name__ == "__main__":
    main()
