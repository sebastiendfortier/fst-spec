#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

TMP_MOD="$(mktemp -d "${TMPDIR:-/tmp}/librmn-ref-mod-XXXXXX")"
trap 'rm -rf "$TMP_MOD"' EXIT

gfortran -O2 -fPIC -shared -Wl,-z,defs \
  -J"$TMP_MOD" -I"$TMP_MOD" -Isrc \
  src/app_stub.f90 \
  src/common_mod.F90 \
  src/up2low.F90 \
  src/datec.f \
  src/jdatec.f \
  src/moduledate.F90 \
  src/convert_ip123.f90 \
  src/convip_plus.f90 \
  src/rmn_base_const.F \
  src/valide.F90 \
  src/xyfll.F \
  src/llfxy.F90 \
  src/igaxg.f90 \
  src/cxgaig.F90 \
  -o librmn_ref.so

echo "Built $SCRIPT_DIR/librmn_ref.so"
ldd "$SCRIPT_DIR/librmn_ref.so"
