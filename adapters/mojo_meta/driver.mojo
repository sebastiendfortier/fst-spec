from std.pathlib import Path
from std.sys import argv

from cmc_io_fst.xdf.meta_decode import (
    ParsedEtiket,
    apply_typvar_mod_flags,
    parse_etiket,
    parse_nbits_for_data_storage,
    rebuild_etiket,
)


def _to_bool(s: String) -> Bool:
    return s == "1"


def main() raises -> None:
    if len(argv()) < 2:
        raise Error("usage: driver.mojo <batch.tsv>")
    var content = Path(argv()[1]).read_text()
    var lines = content.split("\n")
    for line in lines:
        if line.byte_length() == 0:
            continue
        var cols = line.split("\t")
        var op = String(cols[0])
        var vid = String(cols[1])
        if op == "l4_parse_etiket":
            var raw = String(cols[2])
            var fmt = String(cols[3])
            var p = parse_etiket(raw, fmt)
            print(
                vid
                + "\tOK\t"
                + p.label
                + "\t"
                + p.run
                + "\t"
                + p.implementation
                + "\t"
                + p.ensemble_member
                + "\t"
                + p.format
            )
        elif op == "l4_rebuild_etiket":
            var p = ParsedEtiket(
                label=String(cols[2]),
                run=String(cols[3]),
                implementation=String(cols[4]),
                ensemble_member=String(cols[5]),
                format=String(cols[6]),
            )
            try:
                var et = rebuild_etiket(p)
                print(vid + "\tOK\t" + et)
            except e:
                print(vid + "\tERR\t" + String(e))
        elif op == "l4_apply_typvar_flags":
            var tv = apply_typvar_mod_flags(
                String(cols[2]),
                _to_bool(String(cols[3])),
                _to_bool(String(cols[4])),
                _to_bool(String(cols[5])),
                _to_bool(String(cols[6])),
                _to_bool(String(cols[7])),
                _to_bool(String(cols[8])),
                _to_bool(String(cols[9])),
            )
            print(vid + "\tOK\t" + tv)
        elif op == "l4_datyp_from_letter":
            try:
                var pair = parse_nbits_for_data_storage(String(cols[2]) + "16")
                print(vid + "\tOK\t" + String(pair[0]))
            except e:
                print(vid + "\tERR\t" + String(e))
        else:
            print(vid + "\tSKIP\tunsupported")
