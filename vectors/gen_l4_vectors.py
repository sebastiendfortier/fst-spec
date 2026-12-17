#!/usr/bin/env python3
"""Generate deterministic L4 extended metadata test vectors (l4_meta.jsonl)."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

OUT = Path(__file__).resolve().parent / "l4_meta.jsonl"


def main() -> None:
    vecs: list[dict[str, Any]] = []

    def add(vid: str, op: str, note: str = "", **kwargs: Any) -> None:
        v: dict[str, Any] = {"id": vid, "op": op}
        v.update(kwargs)
        if note:
            v["note"] = note
        vecs.append(v)

    # 1. l4_parse_etiket: all 10 fstpy regex formats
    add("etiket_cmc_5_no_ens", "l4_parse_etiket", raw="R1_V710N", etiket_format="", note="2,5,1,0,D")
    add("etiket_cmc_5_num3", "l4_parse_etiket", raw="R1_V710N001", etiket_format="", note="2,5,1,3,D")
    add("etiket_cmc_5_num4", "l4_parse_etiket", raw="R1_V710N0001", etiket_format="", note="2,5,1,4,K")
    add("etiket_cmc_5_let3", "l4_parse_etiket", raw="R1_V710NABC", etiket_format="", note="2,5,1,3,K")
    add("etiket_cmc_5_let4", "l4_parse_etiket", raw="R1_V710NABCD", etiket_format="", note="2,5,1,4,K")
    add("etiket_spooki_6_no_ens", "l4_parse_etiket", raw="R1_V710_N", etiket_format="", note="2,6,1,0,D")
    add("etiket_spooki_6_num3", "l4_parse_etiket", raw="R1_V710_N001", etiket_format="", note="2,6,1,3,D")
    add("etiket_spooki_6_all", "l4_parse_etiket", raw="R1_V710_NALL", etiket_format="", note="2,6,1,3,D (ALL)")
    add("etiket_run_only", "l4_parse_etiket", raw="R1", etiket_format="", note="2,0,0,0,K")
    add("etiket_spooki_6_iic", "l4_parse_etiket", raw="R1_V710_N01A", etiket_format="", note="2,6,1,3,D (IIC)")

    # Priority / ambiguity cases
    add("etiket_ambig_np001", "l4_parse_etiket", raw="R1ABCDENP001", etiket_format="", note="char[7]=N, char[8]=P, digits -> 2,6,1,3,D")
    add("etiket_ambig_npall", "l4_parse_etiket", raw="R1ABCDENPALL", etiket_format="", note="char[7]=N, [8:12]=PALL -> fstpy matches 2,5,1,4,K before 2,6,1,3,D")
    add("etiket_ambig_5_all", "l4_parse_etiket", raw="R1_V710NALL", etiket_format="", note="len 11, char[7]=N, [8:11]=ALL -> 2,5,1,3,K")
    add("etiket_ambig_nx", "l4_parse_etiket", raw="R1ABCDENX", etiket_format="", note="len 9, char[7]=N, char[8]=X -> 2,6,1,0,D")
    add("etiket_underscore_run", "l4_parse_etiket", raw="__12345X", etiket_format="", note="underscores in run, 2,5,1,0,D")

    # Explicit etiket_format
    add("etiket_fmt_explicit_5k", "l4_parse_etiket", raw="R1_V710N001", etiket_format="2,5,1,3,K")
    add("etiket_fmt_explicit_6d", "l4_parse_etiket", raw="R1_V710_N", etiket_format="2,6,1,0,D")
    add("etiket_fmt_custom_3412", "l4_parse_etiket", raw="RUNLABLN01", etiket_format="3,4,1,2,K")
    add("etiket_fmt_short_raw", "l4_parse_etiket", raw="R1AB", etiket_format="2,6,1,3,D", note="raw shorter than format")

    # Fallbacks & whitespace
    add("etiket_empty", "l4_parse_etiket", raw="", etiket_format="")
    add("etiket_one_char", "l4_parse_etiket", raw="A", etiket_format="")
    add("etiket_custom_len8", "l4_parse_etiket", raw="R1CUSTOM", etiket_format="", note="char[7]=M not NPX -> 2,6,0,0,D")
    add("etiket_trailing_space", "l4_parse_etiket", raw="R1_V710_N   ", etiket_format="")
    add("etiket_leading_space", "l4_parse_etiket", raw=" R1_V710_N", etiket_format="")
    add("etiket_internal_spaces", "l4_parse_etiket", raw="R1 A B C N", etiket_format="")

    # 2. l4_rebuild_etiket
    add("rebuild_6d_std", "l4_rebuild_etiket", label="_V710_", run="R1", implementation="N", ensemble_member="", etiket_format="2,6,1,0,D")
    add("rebuild_5d_discard", "l4_rebuild_etiket", label="_V710", run="R1", implementation="N", ensemble_member="", etiket_format="2,5,1,0,D")
    add("rebuild_5k_keep", "l4_rebuild_etiket", label="_V710", run="R1", implementation="N", ensemble_member="001", etiket_format="2,5,1,3,K")
    add("rebuild_5k_mem4", "l4_rebuild_etiket", label="_V710", run="R1", implementation="N", ensemble_member="0001", etiket_format="2,5,1,4,K")
    add("rebuild_empty_run", "l4_rebuild_etiket", label="TEST", run="", implementation="N", ensemble_member="", etiket_format="")
    add("rebuild_onechar_run", "l4_rebuild_etiket", label="TEST", run="R", implementation="N", ensemble_member="", etiket_format="")
    add("rebuild_empty_impl", "l4_rebuild_etiket", label="TEST", run="R1", implementation="", ensemble_member="", etiket_format="")
    add("rebuild_long_label_n", "l4_rebuild_etiket", label="TOOLONG", run="R1", implementation="N", ensemble_member="", etiket_format="", note="fstpy raises for impl!=X and len(label)>6")
    add("rebuild_long_label_x", "l4_rebuild_etiket", label="TOOLONG", run="R1", implementation="X", ensemble_member="", etiket_format="")
    add("rebuild_6d_all", "l4_rebuild_etiket", label="_V710_", run="R1", implementation="P", ensemble_member="ALL", etiket_format="2,6,1,3,D")

    # 3. l4_parse_typvar
    for tv, tid in [
        ("P", "p"),
        ("P ", "p_space"),
        ("", "empty"),
        ("PZ", "pz"),
        ("PF", "pf"),
        ("PI", "pi"),
        ("PU", "pu"),
        ("PB", "pb"),
        ("PM", "pm"),
        ("P?", "p_qmark"),
        ("PH", "ph"),
        ("P!", "p_bang"),
        ("P@", "p_at"),
        ("@@", "atat"),
        ("!@", "bangat"),
        ("PX", "px"),
    ]:
        add(f"typvar_parse_{tid}", "l4_parse_typvar", typvar=tv)

    # 4. l4_apply_typvar_flags
    def add_flags(vid: str, typvar: str, **flags: bool) -> None:
        base = {
            "zapped": False,
            "filtered": False,
            "interpolated": False,
            "unit_converted": False,
            "bounded": False,
            "ensemble_extra_info": False,
            "multiple_modifications": False,
        }
        base.update(flags)
        add(vid, "l4_apply_typvar_flags", typvar=typvar, **base)

    add_flags("typvar_apply_zapped", "P", zapped=True)
    add_flags("typvar_apply_filtered", "P", filtered=True)
    add_flags("typvar_apply_ensemble", "P", ensemble_extra_info=True)
    add_flags("typvar_apply_zap_filt", "P", zapped=True, filtered=True)
    add_flags("typvar_apply_zap_ens", "P", zapped=True, ensemble_extra_info=True)
    add_flags(
        "typvar_apply_all",
        "P",
        zapped=True,
        filtered=True,
        interpolated=True,
        unit_converted=True,
        bounded=True,
        ensemble_extra_info=True,
    )
    add_flags("typvar_apply_clear_z", "PZ")
    add_flags("typvar_apply_mask_zap", "@@", zapped=True)

    # 5. l4_decode_datyp
    for code in [0, 1, 2, 3, 4, 5, 6, 7, 8, 128, 129, 130, 131, 132, 133, 134, 135, 136, 65, 69, 192, 193, 197, 198, -1, 9, 99, 256]:
        label_id = f"neg{-code}" if code < 0 else str(code)
        add(f"datyp_dec_{label_id}", "l4_decode_datyp", datyp=code)

    # 6. l4_datyp_from_letter
    for ch in ["X", "R", "I", "C", "S", "E", "F", "A", "Z", "x", "r", "i", "c", "s", "e", "f", "a", "z"]:
        case_tag = f"lower_{ch}" if ch.islower() else f"upper_{ch}"
        add(f"datyp_let_{case_tag}", "l4_datyp_from_letter", letter=ch)

    with OUT.open("w", encoding="utf-8") as f:
        for v in vecs:
            f.write(json.dumps(v) + "\n")
    print(f"Wrote {len(vecs)} vectors to {OUT}")


if __name__ == "__main__":
    main()
