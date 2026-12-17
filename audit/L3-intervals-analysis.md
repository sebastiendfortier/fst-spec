# Layer 3 Intervals Formalization & Conflict Analysis

- **Date:** 2026-12-16
- **Goal:** Reconcile old-style vs new-style `ip1`/`ip2`/`ip3` interval semantics across RPN standards, `librmn`, `fstpy`/`spooki`, `boreal-io`, and WEonG/OpDict before locking them into Lean 4 (`FstSpec`).

---

## 1. Source-by-Source Comparison

### A. 2013-05-02 RPN Standardization Meeting (CMC Wiki)
- **New-style encoding is assumed (`ip >= 32768`)**:
  - `ip1`: height/level (lower in the atmosphere when `ip1`/`ip3` is a height interval).
  - `ip2`: time (upper bound / end of interval when `ip2`/`ip3` is a time interval).
  - `ip3`: the other bound of the interval (higher in atmosphere for height, start for time), **or** a user-defined index when not an interval.
- **Equal bounds rule:** *"Quand les deux valeurs pour les hauteurs sont identiques il ne s'agit pas d'un intervalle de même pour les heures."* (If `lo == hi`, it is **not** an interval.)

### B. `librmn` `convert_ip123.f90` (`EncodeIp` / `DecodeIp` / `ConvertIPtoPK`)
- **`EncodeIp` (`encode_ip_0`):**
  - Requires `RP1` to be a level kind and `RP2` to be `KIND_HOURS` (`10`).
  - If `RP1%hi /= RP1%lo`, puts the other level bound into `ip3` (reordering so `ip1` is lower in atmosphere).
  - If `RP2%hi /= RP2%lo`, puts the other time bound into `ip3` (reordering so `ip2 > ip3`, i.e., `ip2` = end, `ip3` = start).
  - Always encodes with `convip_plus(..., mode=+2)` (new style, `>= 32768`).
- **`DecodeIp` (`decode_ip_0`):**
  - If `ip3 < 32768`: sets `RP3%kind = 3` (arbitrary) and `CONVERT_TERRIBLE_GUESS` — **never** pairs old-style `ip3` with `ip2` as a time interval!
  - If `ip3 >= 32768` and `kind(3) == 10 == kind(2)`: pairs `(RP2%lo, RP2%hi)` as a time interval (even if `P(2) == P(3)`, in which case `lo == hi`!).
  - If `ip3 >= 32768` and `kind(3) <= 6` and `kind(1) == kind(3)`: pairs `(RP1%lo, RP1%hi)` as a level interval.
- **`ConvertIPtoPK` (`decode_ip_2`):**
  - Similar to `DecodeIp`, plus `CONVERT_WARNING` tolerances (swapping `ip1`/`ip2` if `ip1` is `KIND_HOURS`, or swapping `ip2`/`ip3` if `ip1`/`ip2` are levels and `ip3` is `KIND_HOURS`).

### C. `fstpy` (`std_dec.py:get_interval`) & `spooki`
- Strictly checks `if ip3 >= 32768:`:
  - `ip1 >= 32768` and `i1["kind"] == i3["kind"]` → `Interval("ip1", i1["v1"], i1["v2"], i1["kind"])`.
  - `ip2 >= 32768` and `i2["kind"] == i3["kind"]` → `Interval("ip2", i2["v2"], i2["v1"], i2["kind"])` (`low = ip3`, `high = ip2`).
- **Two key divergences from 2013 wiki / `librmn`:**
  1. Does **not** reject `lo == hi` (e.g., `ip2 == ip3 >= 32768` produces `Interval("ip2", t, t, 10)`).
  2. Returns `None` for **all** `ip3 < 32768` (all old-style IPs).

### D. `boreal-io` (`xarray/naming.py:build_interval`) & `fstmeta` (`src/convip.rs:build_interval`)
- Skips metadata nomvars (`>>`, `^^`, `^>`, `!!`, `!!SF`, `HY`, `P0`, `PT`, `E1`).
- **New-style (`ip3 >= 32768`):** matches `fstpy` (requires `ip1 >= 32768` with matching kind, or `ip2 >= 32768` with matching kind). Note: in `boreal-io` `naming.py:build_interval`, `ip1` branch checks `ip1_kind == ip3_kind >= 0`, and `ip2` branch checks `ip2_kind == ip3_kind >= 0` (also returns `Interval` when `lo == hi`, though `interval_suffix` ignores `hours <= 0`).
- **Legacy (`ip3 < 32768`):** applies heuristic `ip2 < 32768 and 0 < ip3 < 32768 and ip2 > ip3` → `Interval("ip2", ip3, ip2, kind=10)`. Treats `ip3 == 0` as **unused / instantaneous**.

### E. WEonG / OpDict (`CMDW/weong/weong_suite#1033#note_1571360`, `pam000`)
- On old-style/legacy operational products (e.g. WEonG `output_diag`):
  - **Instantaneous** fields are supposed to have `ip2 == ip3`.
  - **`ip2 = X, ip3 = 0`** is interpreted by OpDict as a **period of `X` hours (`0..X`)**, NOT instantaneous!
- This **directly conflicts** with `boreal-io` / `fstmeta` treating `ip3 == 0` as unused (`None`), and explains why `output_diag.tsk` setting `ip3 = FCST_HOUR` on instantaneous fields breaks stacking (`ip3` varies per hour instead of `ip3 = ip2` or `ip3 = 0`).

---

## 2. Summary of Conflicts

| Question | 2013 Wiki | `librmn` `DecodeIp` | `fstpy` | `boreal-io` / `fstmeta` | WEonG / OpDict |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **New-style `lo == hi` (`ip2 == ip3 >= 32768`)** | **Not an interval** | Merged into `RP2` (`lo == hi`) | Returns `Interval` | Returns `Interval` (`naming.py` `hours <= 0` → no suffix) | Instantaneous (`ip2 == ip3`) |
| **Old-style `ip2 > ip3 > 0`** | Not specified (new-style only) | `CONVERT_TERRIBLE_GUESS` (not paired) | `None` | `Interval("ip2", ip3, ip2, 10)` | Interval `[ip3, ip2]` |
| **Old-style `ip2 = X > 0, ip3 = 0`** | Not specified | `CONVERT_TERRIBLE_GUESS` | `None` | `None` (`ip3 == 0` unused) | **Period `[0, X]`** |
| **Metadata nomvars (`!!`, `HY`, etc.)** | N/A | N/A | N/A | Excluded (`None`) | Excluded |

---

## 3. Proposed Two-Layer Formalization

To avoid conflating **strict RPN standard decoding** with **operational legacy heuristics**, `FstSpec` should separate them cleanly:

1. **Layer 3A — Strict New-Style Interval (`l3_decode_interval_strict`):**
   - Matches 2013 RPN standard + `librmn` `EncodeIp`/`DecodeIp` + `fstpy`:
   - Only applies when `ip3 >= 32768`.
   - Level interval iff `ip1 >= 32768`, `is_level(kind1)`, `kind1 == kind3` (and `v1 != v3` if `D_INT_1` chooses strict non-degenerate).
   - Time interval iff `ip2 >= 32768`, `kind2 == 10`, `kind2 == kind3` (and `v2 != v3` if `D_INT_1` chooses strict non-degenerate).
   - Otherwise `None` (and `ip3` is a user-defined index, not an interval bound).
2. **Layer 3B — Legacy / Operational Heuristic (`l3_decode_interval_legacy`):**
   - Explicitly opt-in / documented for pre-2013 old-style files (`ip2 < 32768`, `ip3 < 32768`), parameterizing the `ip3 == 0` rule (`unused` vs `[0, ip2]`).

---

## 4. Decision Points for Adjudication

| ID | Question | Options | Status |
| :--- | :--- | :--- | :--- |
| **D_INT_1** | **New-style equal bounds (`lo == hi`, e.g. `ip2 == ip3 >= 32768`)** | (a) Return `None` per 2013 wiki ("pas un intervalle"), OR (b) return `Interval` with `lo == hi` per `fstpy`? | `PENDING` |
| **D_INT_2** | **New-style `ip2` kind check** | Require `kind2 == 10` (`KIND_HOURS`) per `librmn` `EncodeIp`/`DecodeIp`, or allow any `kind2 == kind3` per `fstpy`? | `PENDING` |
| **D_INT_3** | **Old-style `0 < ip3 < ip2 < 32768`** | Keep in `l3_build_interval` (matching `boreal-io`/`fstmeta`) or split into explicit legacy helper (matching `fstpy`/`librmn`)? | `PENDING` |
| **D_INT_4** | **Old-style `ip2 = X > 0, ip3 = 0`** | Keep `None` (unused, `boreal-io`/`fstmeta`/`fstpy`) or treat as `[0, X]` for specific OpDict/accum variables? | `PENDING` |

---

## 5. Empirical Survey of `weong2zarr-lib` Operational Inputs (2026-12-16)

Scanned **66 live operational FST files** (2 non-zero-hour files sampled per unique path template across all **33 input templates** in `/home/sbf000/ss/weong2zarr-lib/configs`), totaling **30,650 non-meta records**:

| Bucket | Count | # Sources | Sample `(nomvar, typvar, etiket, ip1, ip2, ip3, file)` |
| :--- | ---: | ---: | :--- |
| `old_ip3_zero` | 27,063 | 24 | `('HR', 'P', 'CAHUMRELX', 12000, 48, 0, '2026121612_048')` |
| `old_0_lt_ip3_lt_ip2` | 2,297 | 12 | `('PR', 'P', 'CAWE_2_6X', 0, 48, 47, '2026121612_048')` |
| `old_ip2_eq_ip3` | 1,114 | 12 | `('BLSN', 'P', 'CAWE_2_6X', 0, 48, 48, '2026121612_048')` |
| `old_ip3_gt_ip2` | 128 | 4 | `('LI', 'P', 'CALIFTDIX', 26314400, 48, 500, '2026121612_048')` |
| `ip2_0_ip3_0` | 48 | 2 | `('AH10', 'A@', 'QEWE_2_5X', 76696048, 0, 0, '2026121617_000_wxelements')` |
| **All new-style (`ip3 >= 32768`)** | **0** | **0** | *(none observed in these 66 operational files)* |

### Key Empirical Observations
1. **100% of the sampled operational `weong2zarr-lib` inputs use old-style `ip2`/`ip3` (`< 32768`).**
2. **Both `ip3 == 0` meanings coexist in the same files!**
   - `27,063` records have `ip2 > 0, ip3 == 0`: mostly instantaneous fields (`HR`, `ES`, `GZ`, `PX`, `UU`, `VV`, `TT`, ...), **plus accumulation records** (`PR`, `RN`, `FR`, `SN`, `PE` at `ip2 = 47/48/84/204, ip3 = 0`, representing **`0→ip2` total accumulation** since forecast start — e.g. `('PR', 'P', 'G0WE_2_6X', 0, 84, 0)` alongside `('PR', 'P', 'CAWE_2_6X', 0, 48, 47)` for `47→48h`!).
3. **`old_ip2_eq_ip3` (`1,114` records):** Used for instantaneous WEonG diagnostic fields (`BLSN`, `BLSP`, `VIS1`, `VIS4`, `UV`, `WGE`, `TD`, `TT`, `T6`, ...), matching Patrick Manseau's rule (*"`ip2 == ip3` = instantaneous"*).
4. **`old_ip3_gt_ip2` (`128` records):** Used for `LI` (`ip1=26314400`, `ip2=48`, `ip3=500`), where `ip3=500` is a 500 mb reference level, not a time bound.

### Implication for Formalizing the Old-Style Spec
You **cannot** disambiguate `ip2 = 48, ip3 = 0` (`HR` instantaneous vs `PR` `0→48h` total accumulation) from `(ip1, ip2, ip3)` bits alone — it **requires OpDict variable nature** (instantaneous vs accumulated). Therefore:
- **L3A (Strict FST Binary Spec):** Only new-style `ip3 >= 32768` defines intervals from header bits alone; `ip3 < 32768` returns `None` at the pure binary layer.
- **L3B (Operational / Old-Style Spec):** Formalizes old-style `ip2 < 32768, ip3 < 32768` as a function taking `(nomvar_nature, ip2, ip3)`:
  - `ip2 == ip3` → instantaneous (`None`)
  - `0 < ip3 < ip2` → rolling time interval `[ip3, ip2]` hours
  - `ip2 > 0 && ip3 == 0` → `[0, ip2]` hours **iff** `nomvar_nature == Accumulated/Periodic` (per OpDict), else instantaneous (`None`)
  - `ip3 > ip2` → non-time user/reference value (`None`)
