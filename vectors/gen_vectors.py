#!/usr/bin/env python3
"""Generate deterministic L1-L3 test vectors for fst-spec."""

from __future__ import annotations

import json
import struct
from pathlib import Path

OUT_DIR = Path(__file__).resolve().parent


def pack_sixbit(s: str, nchars: int) -> int:
    padded = s.ljust(nchars, " ")[:nchars]
    val = 0
    for ch in padded:
        code = (ord(ch) - 32) & 0x3F
        val = (val << 6) | code
    return val


def pack_key72(
    *,
    dltf: int = 0,
    lng24: int = 50,
    addr: int = 200,
    deet: int = 3600,
    nbits: int = 16,
    ni: int = 200,
    nj: int = 100,
    nk: int = 1,
    grtyp: int = ord("Z"),
    datyp: int = 1,
    npas: int = 24,
    ig1: int = 10,
    ig2: int = 0x020304,
    ig3: int = 30,
    ig4: int = 40,
    etiket: str = "R1_V710_N",
    typvar: str = "P",
    nomvar: str = "TT",
    ip1: int = 12000,
    ip2: int = 24,
    ip3: int = 0,
    date_stamp: int = 353831040,  # datev = 442288800 (2024-ish)
) -> str:
    ni_a = ni & 0xFFFFFF
    ni_b = (ni >> 24) & 0xFF
    nj_a = nj & 0xFFFFFF
    nj_b = (nj >> 24) & 0xF
    nj_c = (nj >> 28) & 0xF

    et12 = etiket.ljust(12, " ")[:12]
    etik15 = pack_sixbit(et12[0:5], 5)
    etik6a = pack_sixbit(et12[5:10], 5)
    etikbc = pack_sixbit(et12[10:12], 2)
    typvar_bits = pack_sixbit(typvar, 2)
    nomvar_bits = pack_sixbit(nomvar, 4)

    words = [
        ((dltf & 1) << 31) | (lng24 & 0xFFFFFF),
        addr & 0xFFFFFFFF,
        ((deet & 0xFFFFFF) << 8) | (nbits & 0xFF),
        ((ni_a & 0xFFFFFF) << 8) | (grtyp & 0xFF),
        ((nj_a & 0xFFFFFF) << 8) | (datyp & 0xFF),
        (nk & 0xFFFFF) << 12,
        (npas & 0x3FFFFFF) << 6,
        ((ig4 & 0xFFFFFF) << 8) | ((ig2 >> 16) & 0xFF),
        ((ig1 & 0xFFFFFF) << 8) | ((ig2 >> 8) & 0xFF),
        ((ig3 & 0xFFFFFF) << 8) | (ig2 & 0xFF),
        (etik15 & 0x3FFFFFFF) << 2,
        (etik6a & 0x3FFFFFFF) << 2,
        ((etikbc & 0xFFF) << 20) | ((typvar_bits & 0xFFF) << 8) | (ni_b & 0xFF),
        (nomvar_bits & 0xFFFFFF) << 8,
        (ip1 & 0xFFFFFFF) << 4,
        ((ip2 & 0xFFFFFFF) << 4) | (nj_b & 0xF),
        ((ip3 & 0xFFFFFFF) << 4) | (nj_c & 0xF),
        date_stamp & 0xFFFFFFFF,
    ]
    return struct.pack(">18I", *words).hex()


def write_jsonl(name: str, rows: list[dict]) -> None:
    path = OUT_DIR / name
    with path.open("w", encoding="utf-8") as f:
        for row in rows:
            f.write(json.dumps(row) + "\n")
    print(f"Wrote {len(rows)} vectors to {path}")


def main() -> None:
    # --- L1: 72-byte directory entry ---
    l1 = [
        {
            "op": "l1_decode_key72",
            "id": "l1_baseline_tt",
            "note": "Standard FST98 key with stitched ig2 and modern date_stamp",
            "hex": pack_key72(),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_deleted_entry",
            "note": "Deleted entry (dltf=1, high bit of w0 set)",
            "hex": pack_key72(dltf=1, nomvar="UU", ip1=1199),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_ni_high_bits_d1",
            "note": "Drift D1: ni > 2^24 using ni_b in w12 & 0xFF",
            "hex": pack_key72(ni=(1 << 24) + 5, nj=1),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_nj_high_bits_d1b",
            "note": "Drift D1b: nj > 2^24 using nj_b (w15 & 0xF) and nj_c (w16 & 0xF)",
            "hex": pack_key72(ni=1, nj=(2 << 24) + (1 << 28) + 7),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_nbits_128_d2",
            "note": "Drift D2: nbits=128 (high bit of byte set; signed Int8 vs UInt8)",
            "hex": pack_key72(nbits=128),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_nbits_200_d2b",
            "note": "Drift D2: nbits=200 (signed Int8 -> -56 vs UInt8 -> 200)",
            "hex": pack_key72(nbits=200),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_grtyp_nul_d3",
            "note": "Drift D3: grtyp=0x00 (space vs NUL char)",
            "hex": pack_key72(grtyp=0),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_etiket_space_idx4_d4",
            "note": "Drift D4: internal space at index 4 (end of etik15)",
            "hex": pack_key72(etiket="ABCD EFGH   "),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_etiket_space_idx9_d4b",
            "note": "Drift D4: internal space at index 9 (end of etik6a)",
            "hex": pack_key72(etiket="ABCDEFGHI JK"),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_unknown_date_sentinel",
            "note": "All-ones date_stamp (-1 -> datev=1073741821)",
            "hex": pack_key72(date_stamp=0xFFFFFFFF, deet=0, npas=0),
        },
        {
            "op": "l1_decode_key72",
            "id": "l1_legacy_1995_dateo_d5",
            "note": "Drift D5: legacy 1995-03-15 00Z stamp (datev=31595000) with deet=3600, npas=24",
            "hex": pack_key72(date_stamp=(3159500 << 3) | 0, deet=3600, npas=24),
        },
    ]
    write_jsonl("l1_key72.jsonl", l1)

    # --- L2: CMC Dates ---
    l2 = [
        {
            "op": "l2_origin_date",
            "id": "l2_modern_origin_24h",
            "note": "Post-2000 24h forecast origin_date",
            "datev": 442288800,
            "deet": 3600,
            "npas": 24,
        },
        {
            "op": "l2_origin_date",
            "id": "l2_modern_origin_subhour",
            "note": "Post-2000 5-min timestep (deet=300, npas=1)",
            "datev": 442288800,
            "deet": 300,
            "npas": 1,
        },
        {
            "op": "l2_origin_date",
            "id": "l2_legacy_19950315_minus_24h_d5",
            "note": "Drift D5 (issue #42): pre-2000 March 15 1995 minus 24h (month >= 3)",
            "datev": 31595000,
            "deet": 3600,
            "npas": 24,
        },
        {
            "op": "l2_origin_date",
            "id": "l2_legacy_19950101_minus_24h_d5b",
            "note": "Drift D5 (issue #42): pre-2000 Jan 1 1995 minus 24h (month <= 2)",
            "datev": 10195000,
            "deet": 3600,
            "npas": 24,
        },
        {
            "op": "l2_incdatr",
            "id": "l2_incdatr_modern_plus_6h",
            "note": "Modern stamp +6 hours",
            "stamp": 442288800,
            "hours": 6.0,
        },
        {
            "op": "l2_incdatr",
            "id": "l2_incdatr_pre1980_subhour_d6",
            "note": "Drift D6: 1980-01-01 00Z minus 5 min (tdate=-60 < 0, non-hourly)",
            "stamp": 123200000,
            "hours": -5.0 / 60.0,
        },
        {
            "op": "l2_npas_from_origin",
            "id": "l2_npas_24h",
            "note": "Standard 24h forecast with deet=3600",
            "dateo": 442202400,
            "datev": 442288800,
            "deet": 3600,
        },
        {
            "op": "l2_npas_from_origin",
            "id": "l2_npas_deet_zero_d8",
            "note": "Drift D8: deet=0 (None vs 0)",
            "dateo": 442288800,
            "datev": 442288800,
            "deet": 0,
        },
        {
            "op": "l2_stamp_to_iso",
            "id": "l2_iso_1980_epoch",
            "note": "TDSTART = 123200000 -> 1980-01-01T00:00:00",
            "stamp": 123200000,
        },
        {
            "op": "l2_stamp_to_iso",
            "id": "l2_iso_1995_legacy",
            "note": "Legacy 1995-03-15 00Z stamp = 31595000",
            "stamp": 31595000,
        },
        {
            "op": "l2_stamp_to_iso",
            "id": "l2_iso_unknown_neg1_d7",
            "note": "Drift D7: stamp=-1 (unknown sentinel)",
            "stamp": -1,
        },
        {
            "op": "l2_stamp_to_iso",
            "id": "l2_iso_unknown_1073741821_d7b",
            "note": "Drift D7: stamp=1073741821 (UNKNOWN_DATE)",
            "stamp": 1073741821,
        },
        {
            "op": "l2_stamp_to_iso",
            "id": "l2_iso_dummy_zero",
            "note": "Dummy stamp 0",
            "stamp": 0,
        },
        {
            "op": "l2_stamp_to_iso",
            "id": "l2_iso_dummy_10101011",
            "note": "Dummy stamp 10101011",
            "stamp": 10101011,
        },
        {
            "op": "l2_stamp_to_iso",
            "id": "l2_iso_dummy_101010101",
            "note": "Dummy stamp 101010101",
            "stamp": 101010101,
        },
    ]
    write_jsonl("l2_dates.jsonl", l2)

    # --- L3: convip & IP intervals ---
    l3 = [
        {"op": "l3_decode_ip", "id": "l3_old_mb_500", "note": "Old-style pressure 500 mb", "ip": 500},
        {"op": "l3_decode_ip", "id": "l3_old_mb_1300", "note": "Old-style sub-mb 0.005 mb", "ip": 1300},
        {"op": "l3_decode_ip", "id": "l3_old_mb_1900", "note": "Old-style sub-10mb 5.0 mb", "ip": 1900},
        {"op": "l3_decode_ip", "id": "l3_old_sg_12000", "note": "Old-style sigma 1.0", "ip": 12000},
        {"op": "l3_decode_ip", "id": "l3_old_m_12201", "note": "Old-style height 1000 m", "ip": 12201},
        {"op": "l3_decode_ip", "id": "l3_old_arb_1199", "note": "Old-style arbitrary 1.0", "ip": 1199},
        {
            "op": "l3_decode_ip",
            "id": "l3_new_mb_500",
            "note": "New-style pressure 500 mb (kind=2, iexp=4, itemp=500)",
            "ip": (2 << 24) | (4 << 20) | 500,
        },
        {
            "op": "l3_decode_ip",
            "id": "l3_new_kind15_d9",
            "note": "Drift D9: kind=15 (_0 vs empty pkind in ip_decode)",
            "ip": (15 << 24) | 42,
        },
        {
            "op": "l3_decode_ip",
            "id": "l3_new_kind17_d9b",
            "note": "Drift D9: kind=17 ([] vs empty pkind in ip_decode)",
            "ip": (1 << 24) | (4 << 20) | 1000001,  # kind=1 -> negative p retries kind=17
        },
        {
            "op": "l3_decode_ip",
            "id": "l3_new_kind21_sleve",
            "note": "New-style kind=21 (SLEVE hh) via kind=5 retry",
            "ip": (5 << 24) | (0 << 20) | 500000,  # 500000 / 0.0001 / 10000 = 500000 > 1 -> retry kind=21
        },
        {
            "op": "l3_decode_ip",
            "id": "l3_invalid_kind9_d9c",
            "note": "Invalid kind=9 -> (-1, -999999.0)",
            "ip": (9 << 24) | 100,
        },
        # encode_ip1 round-trip / parity checks
        {"op": "l3_encode_ip1", "id": "l3_enc_mb_500", "note": "Encode 500 mb new-style", "level": 500.0, "kind": 2, "old_style": False},
        {"op": "l3_encode_ip1", "id": "l3_enc_hy_0_5", "note": "Encode 0.5 hy new-style", "level": 0.5, "kind": 5, "old_style": False},
        {"op": "l3_encode_ip1", "id": "l3_enc_m_neg10", "note": "Encode -10 m new-style", "level": -10.0, "kind": 0, "old_style": False},
        {"op": "l3_encode_ip1", "id": "l3_enc_kind15_42", "note": "Encode kind=15 val=42", "level": 42.0, "kind": 15, "old_style": False},
        {"op": "l3_encode_ip1", "id": "l3_enc_old_sg_1", "note": "Encode 1.0 sg old-style", "level": 1.0, "kind": 1, "old_style": True},
        # is_surface tolerance checks (D12)
        {"op": "l3_is_surface", "id": "l3_surf_hy_exact", "note": "kind=5, value=1.0", "kind": 5, "value": 1.0},
        {"op": "l3_is_surface", "id": "l3_surf_hy_eps_d12", "note": "Drift D12: kind=5, value=1.0 - 1e-10", "kind": 5, "value": 1.0 - 1e-10},
        {"op": "l3_is_surface", "id": "l3_surf_M_1_5", "note": "kind=4, value=1.5", "kind": 4, "value": 1.5},
        {"op": "l3_is_surface", "id": "l3_surf_M_eps_d12b", "note": "Drift D12: kind=4, value=1.5 + 1e-10", "kind": 4, "value": 1.5 + 1e-10},
        # build_interval checks (D10, D11)
        {"op": "l3_build_interval", "id": "l3_int_tt_legacy_hours", "note": "Legacy hour interval on TT", "nomvar": "TT", "ip1": 12000, "ip2": 24, "ip3": 12},
        {"op": "l3_build_interval", "id": "l3_int_meta_bang_sf_d10", "note": "Drift D10: !!SF exclusion", "nomvar": "!!SF", "ip1": 12000, "ip2": 24, "ip3": 12},
        {"op": "l3_build_interval", "id": "l3_int_meta_e1_d10b", "note": "Drift D10: E1 exclusion", "nomvar": "E1", "ip1": 12000, "ip2": 24, "ip3": 12},
        {
            "op": "l3_build_interval",
            "id": "l3_int_invalid_kind_d11",
            "note": "Drift D11: both ip1 and ip3 invalid kind=-1",
            "nomvar": "TT",
            "ip1": (9 << 24) | 1,
            "ip2": 0,
            "ip3": (9 << 24) | 2,
        },
        {
            "op": "l3_build_interval",
            "id": "l3_int_both_hours_d11b",
            "note": "Drift D11: both ip1 and ip2 have kind=10 matching ip3 (precedence)",
            "nomvar": "TT",
            "ip1": (10 << 24) | (4 << 20) | 6,
            "ip2": (10 << 24) | (4 << 20) | 24,
            "ip3": (10 << 24) | (4 << 20) | 12,
        },
    ]
    write_jsonl("l3_convip.jsonl", l3)


if __name__ == "__main__":
    main()
