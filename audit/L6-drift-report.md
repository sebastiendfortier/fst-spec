# Layer 6 (Vertical Coordinates / `vgrid`) Differential Audit Report

- **Date:** 2026-12-16
- **Spec Repo:** `sbf000/fst-spec` (`vectors/l6_vgrid.jsonl`, 21 vectors)
- **Compared Implementations:** `boreal-fst-py` (`boreal.io.fst.vgrid_decode`), `aether-py` (`aether.vertical._levels`), `fstmeta` (`src/convip.rs`, `src/dedup.rs`, `src/annotate.rs`)

---

## 1. Live Differential Results (`run_diff.py --layer l6 --report-only`)

- **Summary:** `AGREE=7`, `DRIFT=0`, `SINGLE=14`, `ERROR=0` (`tol=1e-4` for `l6_hybrid_pressure_ab`/`abc`).
- **`5002` / `5005` / `5100` Pressure Algebra:** `boreal-fst-py` (`hybrid_pressure_ab`, `hybrid_pressure_abc`) and `aether-py` (`levels_visint_lnp_mb_numpy`) agree within `1e-4` hPa across all 7 pressure vectors. Note: `boreal-fst-py` casts output to `np.float32`, whereas `aether-py` computes and returns `np.float64`.

---

## 2. Coverage Matrix

| Feature | `boreal-io` (`vgrid_decode.py`) | `aether` (`vertical/_levels.py`) | `fstmeta` |
| :--- | :--- | :--- | :--- |
| **`vcode` from `(kind, version)`** | `vcode_from_kind_version` (`kind*1000 + version`) | Supported set `{1001,1002,2001,4001,5001,5002,5005,5100,21001,21002}` | `HYBRID_TOCTOC_IG1` list + `vctype_name(kind)` |
| **`!!` / `!!SF` table orientation** | `_orient_bangbang_table` (handles 3-row & 4-row `5100` C/F layouts) | Expects unpacked `ip1_m/a_m/b_m/c_m` (+ thermo/w tables) | `annotate_vgrid` (`ig1,ig2` ↔ `ip1,ip2` linkage) |
| **`pref` extraction** | `A[1]` for 3-row (`5002..5005`), `ravel('F')[4]` for 4-row `5100` | Passed explicitly (`pref`) | Not decoded |
| **`5001` (`HY`) A/B** | `hybrid_5001_ab` (`A` in `pref` units; `eta > 1` scaled `/ 10000`) | `levels_numpy` scales `A * 100` if `max(|A|) < 2000` (hPa → Pa) | Not decoded |
| **`5002` / `5005` pressure** | `exp(A + B * ln(P0*100/pref)) / 100` (`float32` hPa) | `exp(A + B * ln(P0_Pa/pref))` + surface force (`|hyb-1|<1e-6`) | Not decoded |
| **`5100` (`P0` + `P0LS`)** | `exp(A + B*ln(P0_Pa/pref) + C*ln(P0LS_Pa/pref)) / 100` | Same + `P0LS` fallback to `P0` when absent (`#37`) + surface force | Not decoded |
| **`21001` / `21002` SLEVE** | `vcode_string_from_vcode` label only | `A + B*zs + C*zls` + surface force (`|hyb|<1e-6`, `kind==21`) | `vctype_name(21) = "SLEVE"` |
| **`group5005` (`spooki`/`fstpy`)** | Application-layer grouping (not in `vgrid_decode.py`) | Not in `_levels.py` | Not in `fstmeta` |

---

## 3. Key Structural Observations

1. **Unit conventions:** `boreal-io` mixes `P0` in hPa (`* 100` inside `hybrid_pressure_ab`/`abc`) with `pref` in Pa, and `hybrid_5001_ab` returns `A` in `pref`'s units; `aether` normalizes internally to Pa (`levels_numpy`) and converts at the `levels_visint_lnp_mb_numpy` boundary.
2. **Surface-force & `P0LS` fallback (`aether`):** `aether` explicitly forces `px[:, k] = P0` where `|hyb - 1.0| < 1e-6` (`5005`/`5100`) or `|hyb| < 1e-6` (`21001`/`21002`), and falls back to `P0` when `P0LS` is missing on `5100` (matching `spooki`/`visint`).
3. **`group5005`:** Confirmed as an application-layer grouping/coexistence convention (hybrid `5005` variables alongside pressure outputs in `spooki`/`fstpy`), not a `vgrid` binary encoding rule.

---

## 4. Adjudication Table (L6)

| ID | Topic | Decision | Status |
| :--- | :--- | :--- | :--- |
| **D25** | **Precision (`float32` vs `float64`)** | Formalized in `float64` (`Float`) matching `libvgrid` `Cvgd_levels_8` / `aether`, with optional `Float.toFloat32` output cast for `boreal-io`. | `LOCKED` |
| **D26** | **Scope of `vgrid` in `FstSpec`** | Formalized `vcodeFromKindVersion`, `orientBangBangDims`, `hybrid5001AB`, `hybridPressureAB`, `hybridPressureABC` (`P0LS -> P0` fallback), `sleveHeightABC`, and surface-force predicates in `FstSpec/Vgrid.lean` (zero `sorry`s). | `LOCKED` |
| **D27** | **`group5005`** | Excluded from `FstSpec` L6 as an application-layer `spooki`/`fstpy` convention. | `LOCKED` |
