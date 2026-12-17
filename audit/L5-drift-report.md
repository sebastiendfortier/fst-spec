# Layer 5 (Horizontal Grids) Differential Audit Report

- **Date:** 2026-12-16
- **Spec Repo:** `sbf000/fst-spec` (`vectors/l5_grids.jsonl`, 41 vectors)
- **Reference:** `librmn 20.1.0-b8` (`igaxg.f90` / `cxgaig.F90` / `xyfll.F` / `llfxy.F90` compiled into standalone `adapters/librmn_ref/librmn_ref.so`)
- **Compared Implementations:** `librmn-ref`, `fstmeta-rust` (`src/grid.rs`), `boreal-xarray-py` (`boreal.io.xarray.grid`), `aether-py` (`aether.rpn_grids`)

---

## 1. Live Differential Results (`run_diff.py --layer l5`)

- **Summary:** `AGREE=24`, `DRIFT=1`, `SINGLE=16`, `ERROR=0` (41 vectors total; `tol=1e-4` for `l5_cigaxg`).
- **Exact Drift Observed:**
  - `l5_s_new_hm_low_jg4` (`grtyp='S'`, `ig1=100, ig2=210, ig3=10000, ig4=40000`):
    - `librmn-ref`: `xg1 = -27.294910430908203`
    - `fstmeta-rust`: `xg1 = -27.294766886180255`
    - `boreal-xarray-py`: `xg1 = -27.294766886180255`
    - `aether-py`: `xg1 = -27.294766886180255`
    - **Delta:** `1.435e-4` (exceeds `1e-4` tolerance).
    - **Root Cause:** `librmn` `cigaxg` + `xyfll` compute in IEEE-754 `real32` (single precision `sin`/`sqrt`/`cos` and `dlat`/`dlon`), whereas `fstmeta-rust`, `boreal-xarray-py`, and `aether-py` compute in `float64`. Notice all three `float64` ports agree bit-for-bit (`-27.294766886180255`).

---

## 2. Coverage Matrix (`cigaxg` / `cxgaig` + Grid Geometry)

| `grtyp` | Description | `librmn-ref` | `fstmeta-rust` | `boreal-xarray-py` | `aether-py` |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `E` | Rotated lat-lon | `cigaxg` + `cxgaig` | `decode_egrid_ig` | `decode_egrid_ig_params` + rot | `decode_egrid_ig_params` + rot |
| `L` | Regular lat-lon | `cigaxg` + `cxgaig` | `decode_lgrid_ig` | `decode_lgrid_ig_params` + 1D axes | `encode_l_ig_params` (no `decode_l`!) |
| `N` / `S` | Polar stereographic (old & new) | `cigaxg` + `cxgaig` | `decode_ps_ig` | `decode_ps_ig_params` + `llfxy` | `decode_ps_ig_params` + `encode_ps_ig_params` |
| `A`, `B`, `G` | Global/hemispheric lat-lon / Gaussian | `cigaxg` + `cxgaig` | `describe_ig` text only | `latlon_from_gaussian` (`G` `ig*=0`) | `latlon_from_gaussian` (`G` `ig*=0`) |
| `C` | Lat-lon (ni/nj-encoded) | `cigaxg` + `cxgaig` | Missing | Missing | Missing |
| `H` | Centered Lambert conformal | `cigaxg` + `cxgaig` | Missing | Missing | Missing |
| `+` | Single lat-lon point | `cigaxg` + `cxgaig` | Missing | Missing | Missing |
| `Z`, `Y` | Reference grid (`>>`/`^^`) | `ezscint` | `describe_ig` tag only | `coords.py` tic-tac `>>`/`^^` | `fst_io.py` tic-tac `>>`/`^^` |
| `#` | Tiled window (`>>`/`^^`, `ig3`/`ig4` 1-based) | `ezscint` | Missing | `coords.py` | `fst_io.py:hash_tile_axes` |
| `U` | Yin-Yang (`^>` vercode 1) | `ezscint` | `describe_ig` tag only | `parse_yin_yang_caret` | `fst_io.py` + `rpn_grids` |
| `O`, `X` | 2D positional `>>`/`^^` | `ezscint` | Missing | `coords.py` (`O`) | `fst_io.py` (`O`, `X`) |
| `T`, `!` | Oblique stereo (`T`), Lambert (`!`) | `ezscint` (`georef`) | Missing | Missing | `rpn_grids.py` (`t_*`, `lambert_*`) |

---

## 3. Non-`cigaxg` Structural Findings

1. **`N`/`S` Earth Radius & Scale Factor:** `librmn` (`xyfll.F`, `llfxy.F90`), `fstmeta`, `boreal-io`, and `aether` all use `1.866025 * 6.371e6` (`_PS_SCALE_60 = 1.866025`, `_PS_EARTH_RADIUS = 6.371e6`), **not** `1 + sin(60°)` or `6371220.0`. (Note `aether` uses `6_371_000.0` for `T` and `6_370_997.0` for `!` Lambert, matching `georef`).
2. **`E`-grid Identity:** `(0.0, 180.0, 0.0, 270.0)` is treated identically by `boreal-io` and `aether` as unrotated geographic lat-lon.
3. **`L`-grid in `aether`:** `aether.rpn_grids` has `encode_l_ig_params`, but no `decode_l_ig_params` (unlike `boreal-io` and `fstmeta`).
4. **`C`, `H`, `+`:** Supported in `librmn` `cigaxg`/`cxgaig` (single-vector coverage in `l5_grids.jsonl`), absent in `fstmeta`, `boreal-io`, and `aether`.

---

## 4. Adjudication Table (L5) — **LOCKED**

| ID | Topic | Decision | Status |
| :--- | :--- | :--- | :--- |
| **D22** | **`cigaxg` precision (`real32` vs `float64`)** | Formalized in IEEE-754 `real32` (`Float32`) matching `librmn` (`lean4-oracle` vs `librmn-ref`: **41 checked, 0 drift(s)**). | `LOCKED` |
| **D23** | **Scope of `cigaxg`/`cxgaig` `grtyp`s** | All 10 `librmn` grid types (`N`, `S`, `C`, `A`, `B`, `G`, `L`, `H`, `E`, `+`) formalized in `FstSpec/Grid.lean`. | `LOCKED` |
| **D24** | **Tic-tac & Supergrid (`Z`, `Y`, `U`, `#`, `O`, `X`)** | `tictacMatches`, `hashTileSliceBounds`, and `parseYinYangCaretV1` formalized in `FstSpec/Grid.lean` with Lean 4 proofs (zero `sorry`s). | `LOCKED` |
