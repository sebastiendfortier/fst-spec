#!/usr/bin/env python3
"""JSONL oracle adapter backed by standalone extracted librmn 20.1.0-b8 (librmn_ref.so)."""

from __future__ import annotations

import ctypes
import json
import sys
from pathlib import Path
from typing import Any

SO_PATH = Path(__file__).resolve().parent / "librmn_ref.so"


def _load_lib() -> ctypes.CDLL:
    lib = ctypes.CDLL(str(SO_PATH))
    lib.incdatr_.argtypes = [
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_double),
    ]
    lib.convip_plus_.argtypes = [
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_float),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.c_char_p,
        ctypes.POINTER(ctypes.c_int32),
        ctypes.c_size_t,
    ]
    lib.KindToString.argtypes = [
        ctypes.c_int32,
        ctypes.c_char_p,
        ctypes.c_char_p,
    ]
    lib.cigaxg_.argtypes = [
        ctypes.c_char_p,
        ctypes.POINTER(ctypes.c_float),
        ctypes.POINTER(ctypes.c_float),
        ctypes.POINTER(ctypes.c_float),
        ctypes.POINTER(ctypes.c_float),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.c_size_t,
    ]
    lib.cxgaig_.argtypes = [
        ctypes.c_char_p,
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_int32),
        ctypes.POINTER(ctypes.c_float),
        ctypes.POINTER(ctypes.c_float),
        ctypes.POINTER(ctypes.c_float),
        ctypes.POINTER(ctypes.c_float),
        ctypes.c_size_t,
    ]
    return lib


_LIB = _load_lib()


def _kind_to_pkind(kind: int) -> str:
    if kind < 0:
        return ""
    s1 = ctypes.create_string_buffer(1)
    s2 = ctypes.create_string_buffer(1)
    _LIB.KindToString(ctypes.c_int32(kind), s1, s2)
    raw = (s1.raw + s2.raw).decode("ascii", errors="replace").strip()
    if raw in ("!!", "??"):
        return ""
    return raw


def _incdatr(stamp: int, hours: float) -> int:
    d1 = ctypes.c_int32(0)
    d2 = ctypes.c_int32(int(stamp))
    nh = ctypes.c_double(float(hours))
    _LIB.incdatr_(ctypes.byref(d1), ctypes.byref(d2), ctypes.byref(nh))
    return int(d1.value)


def handle(req: dict[str, Any]) -> dict[str, Any]:
    op = req["op"]
    req_id = req["id"]

    if op == "l2_origin_date":
        datev = int(req["datev"])
        deet = int(req["deet"])
        npas = int(req["npas"])
        nhours = -((float(deet) * float(npas)) / 3600.0)
        dateo = datev if nhours == 0.0 else _incdatr(datev, nhours)
        return {"id": req_id, "ok": True, "result": {"dateo": dateo}}

    if op == "l2_incdatr":
        out = _incdatr(int(req["stamp"]), float(req["hours"]))
        return {"id": req_id, "ok": True, "result": {"stamp": out}}

    if op == "l3_decode_ip":
        ip = ctypes.c_int32(int(req["ip"]))
        p = ctypes.c_float(0.0)
        kind = ctypes.c_int32(0)
        mode = ctypes.c_int32(-1)
        buf = ctypes.create_string_buffer(b" " * 16)
        flag = ctypes.c_int32(0)
        _LIB.convip_plus_(
            ctypes.byref(ip),
            ctypes.byref(p),
            ctypes.byref(kind),
            ctypes.byref(mode),
            buf,
            ctypes.byref(flag),
            15,
        )
        k = int(kind.value)
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "kind": k,
                "value": float(p.value),
                "pkind": _kind_to_pkind(k),
            },
        }

    if op == "l3_encode_ip1":
        ip = ctypes.c_int32(0)
        p = ctypes.c_float(float(req["level"]))
        kind = ctypes.c_int32(int(req["kind"]))
        old_style = bool(req.get("old_style", False))
        mode = ctypes.c_int32(3 if old_style else 2)
        buf = ctypes.create_string_buffer(b" " * 16)
        flag = ctypes.c_int32(0)
        _LIB.convip_plus_(
            ctypes.byref(ip),
            ctypes.byref(p),
            ctypes.byref(kind),
            ctypes.byref(mode),
            buf,
            ctypes.byref(flag),
            15,
        )
        if int(ip.value) in (-999999, -1):
            return {"id": req_id, "ok": False, "error": f"convip_plus encode failed (ip={ip.value})"}
        return {"id": req_id, "ok": True, "result": {"ip1": int(ip.value)}}

    if op == "l5_cigaxg":
        g = str(req["grtyp"]).strip()[:1].encode("ascii") or b" "
        xg1 = ctypes.c_float(0.0)
        xg2 = ctypes.c_float(0.0)
        xg3 = ctypes.c_float(0.0)
        xg4 = ctypes.c_float(0.0)
        ig1 = ctypes.c_int32(int(req["ig1"]))
        ig2 = ctypes.c_int32(int(req["ig2"]))
        ig3 = ctypes.c_int32(int(req["ig3"]))
        ig4 = ctypes.c_int32(int(req["ig4"]))
        _LIB.cigaxg_(
            g,
            ctypes.byref(xg1),
            ctypes.byref(xg2),
            ctypes.byref(xg3),
            ctypes.byref(xg4),
            ctypes.byref(ig1),
            ctypes.byref(ig2),
            ctypes.byref(ig3),
            ctypes.byref(ig4),
            1,
        )
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "xg1": float(xg1.value),
                "xg2": float(xg2.value),
                "xg3": float(xg3.value),
                "xg4": float(xg4.value),
            },
        }

    if op == "l5_cxgaig":
        g = str(req["grtyp"]).strip()[:1].encode("ascii") or b" "
        ig1 = ctypes.c_int32(0)
        ig2 = ctypes.c_int32(0)
        ig3 = ctypes.c_int32(0)
        ig4 = ctypes.c_int32(0)
        xg1 = ctypes.c_float(float(req["xg1"]))
        xg2 = ctypes.c_float(float(req["xg2"]))
        xg3 = ctypes.c_float(float(req["xg3"]))
        xg4 = ctypes.c_float(float(req["xg4"]))
        _LIB.cxgaig_(
            g,
            ctypes.byref(ig1),
            ctypes.byref(ig2),
            ctypes.byref(ig3),
            ctypes.byref(ig4),
            ctypes.byref(xg1),
            ctypes.byref(xg2),
            ctypes.byref(xg3),
            ctypes.byref(xg4),
            1,
        )
        return {
            "id": req_id,
            "ok": True,
            "result": {
                "ig1": int(ig1.value),
                "ig2": int(ig2.value),
                "ig3": int(ig3.value),
                "ig4": int(ig4.value),
            },
        }

    return {
        "id": req_id,
        "skipped": True,
        "reason": f"librmn-ref covers flat L2 dates, L3 convip_plus, and L5 cigaxg/cxgaig (not {op})",
    }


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
