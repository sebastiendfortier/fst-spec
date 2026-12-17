# Layer 7 (XDF/RSF Framing & Descriptor Deduplication) Audit Report

- **Date:** 2026-12-16
- **Scope:** Descriptor deduplication (`>>`, `^^`, `^>`, `!!`, `!!SF`, `HY`) and container framing (`dltf` / XDF page chains / RSF delete) across `fstmeta` (`src/dedup.rs`), `boreal-io` (`fst/dataframe_cleanup.py`, `fstcomp/dataframe.py`), and `fstpy` (`dataframe.py:drop_duplicates`).

---

## 1. Comparison Matrix

| Aspect | `fstmeta` (`src/dedup.rs`) | `boreal-io` (`dataframe_cleanup.py`) | `fstpy` (`dataframe.py:drop_duplicates`) |
| :--- | :--- | :--- | :--- |
| **Deleted records (`dltf != 0`)** | Excluded before dedup sets so deleted descriptors **never** shadow live descriptors (`dedup.rs:189-194`) | Caller filters deleted records on scan | Caller filters deleted records on scan |
| **Geo descriptors (`>>`, `^^`, `^>`) key** | `(nomvar, ni, nj, nk, ip1..3, grtyp, ig1..4, deet_eff, npas_eff)` where `(deet_eff, npas_eff) = (deet, npas)` iff both `!= 0`, else `(0, 0)`; **ignores `etiket`, `typvar`, `dateo`, `datev`** | `get_grid_deformation_fields` (`col_subset` includes **`etiket`, `typvar`, `dateo`**, `deet`, `npas` on very-strict match; drops `dateo`/`deet`/`npas` on fallback) | `drop_duplicates` includes `etiket`, `typvar`, `dateo`, `datev`, `datyp`, `nbits`, and **omits `ig2`** |
| **Toctoc (`!!`, `!!SF`) key** | `(nomvar, ni, nj, nk, ip1..3, grtyp, ig1..4)` (ignores `typvar`, `deet`, `npas`, `dateo`, `datev`, `datyp`, `nbits`) | `toctoc_fields_df.drop_duplicates` includes `typvar`, `deet`, `npas`, `nbits`, `datev`, `datyp`, `dateo` | Same `drop_duplicates` (omits `ig2`) |
| **`HY` retention rule** | Keeps at most 1 `HY`; drops it when `apply_hy_rule=true` if every hybrid `(ig1, ig2)` in live data is already covered by a kept `!!` with `ig1 ∈ HYBRID_TOCTOC_IG1` (`1003, 5001..5005, 5100, 5999, 21001, 21002`) | `get_hy_field` keeps `HY` whenever `hybrid_ips` is non-empty, deduped on 19 header columns | Separate `get_hy_field` in `spookipy`/`fstpy` |
| **XDF / RSF framing** | XDF page-chain cycle guard (`seen` page addresses); RSF `dltf` / `RSF_Delete_record` | XDF page-chain cycle guard (MR `!19`, D0); RSF `dltf` | Uses `librmn` C API |

---

## 2. Key Drifts Identified

1. **`fstpy.dataframe.drop_duplicates` omits `ig2`:** Two distinct grids differing only in `ig2` collide in `fstpy.drop_duplicates`.
2. **Geo descriptor key (`fstmeta` vs `boreal-io`):** `fstmeta` normalizes `(deet, npas)` to `(0, 0)` unless both are non-zero and ignores `etiket`/`typvar`/`dateo`, whereas `boreal-io`'s `get_grid_deformation_fields` keys on `etiket`, `typvar`, and `dateo` (until fallback).
3. **`!!` / `!!SF` key (`fstmeta` vs `boreal-io`):** `fstmeta` keys strictly on geometric/vertical identity `(nomvar, ni..nk, ip1..3, grtyp, ig1..4)`; `boreal-io` includes `typvar`, `deet`, `npas`, `dateo`, `datev`, `datyp`, `nbits`.
4. **`HY` retention:** `fstmeta`'s `should_keep_hy` drops redundant `HY` when a `!!` with `ig1 ∈ HYBRID_TOCTOC_IG1` already covers every hybrid `(ig1, ig2)`, whereas `boreal-io`'s `get_hy_field` keeps `HY` whenever `hybrid_ips` is non-empty.

---

## 3. Adjudication Table (L7) — **LOCKED**

| ID | Topic | Decision | Status |
| :--- | :--- | :--- | :--- |
| **D28** | **Geo descriptor dedup key (`>>`, `^^`, `^>`)** | Formalized `fstmeta`'s minimal `(nomvar, ni..nk, ip1..3, grtyp, ig1..4, deetEff, npasEff)` key (ignoring `etiket`/`typvar`/`dateo`). | `LOCKED` |
| **D29** | **Toctoc (`!!`, `!!SF`) dedup key** | Formalized `fstmeta`'s minimal `(nomvar, ni..nk, ip1..3, grtyp, ig1..4)` key. | `LOCKED` |
| **D30** | **`HY` retention rule** | Formalized `fstmeta`/`fstpy`/`spooki` `HYBRID_TOCTOC_IG1` shadowing rule (`shouldKeepHy`). | `LOCKED` |
| **D31** | **Deleted-record shadowing (`dltf != 0`)** | Formalized that `dltf != 0` records are never inserted into dedup sets and remain visible when `drop_deleted = false`. | `LOCKED` |
