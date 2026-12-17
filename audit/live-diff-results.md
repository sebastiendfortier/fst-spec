# Live Differential Audit Results

Adapters: `lean4-oracle`, `librmn-ref`, `fstpy-ref`, `fstmeta-rust`, `boreal-fst-py`, `boreal-xarray-py`, `boreal-zap-py`, `boreal-mojo`, `boreal-mojo-meta`, `aether-py`.

## L1: 72-Byte Key

| Vector ID | Op | Status | Active Impls | Diffs / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `l1_baseline_tt` | `l1_decode_key72` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | Standard FST98 key with stitched ig2 and modern date_stamp |
| `l1_deleted_entry` | `l1_decode_key72` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | Deleted entry (dltf=1, high bit of w0 set) |
| `l1_ni_high_bits_d1` | `l1_decode_key72` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | `ni`: lean4-oracle=16777221, fstmeta-rust=16777221, boreal-fst-py=16777221, boreal-mojo=5 |
| `l1_nj_high_bits_d1b` | `l1_decode_key72` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | `nj`: lean4-oracle=301989895, fstmeta-rust=301989895, boreal-fst-py=301989895, boreal-mojo=7 |
| `l1_nbits_128_d2` | `l1_decode_key72` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | `nbits`: lean4-oracle=128, fstmeta-rust=128, boreal-fst-py=128, boreal-mojo=-128 |
| `l1_nbits_200_d2b` | `l1_decode_key72` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | `nbits`: lean4-oracle=200, fstmeta-rust=200, boreal-fst-py=200, boreal-mojo=-56 |
| `l1_grtyp_nul_d3` | `l1_decode_key72` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | `grtyp`: lean4-oracle=' ', fstmeta-rust=' ', boreal-fst-py=' ', boreal-mojo='\x00' |
| `l1_etiket_space_idx4_d4` | `l1_decode_key72` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | `etiket`: lean4-oracle='ABCD EFGH', fstmeta-rust='ABCD EFGH', boreal-fst-py='ABCDEFGH', boreal-mojo='ABCD EFGH' |
| `l1_etiket_space_idx9_d4b` | `l1_decode_key72` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | `etiket`: lean4-oracle='ABCDEFGHI JK', fstmeta-rust='ABCDEFGHI JK', boreal-fst-py='ABCDEFGHIJK', boreal-mojo='ABCDEFGHI JK' |
| `l1_unknown_date_sentinel` | `l1_decode_key72` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | All-ones date_stamp (-1 -> datev=1073741821) |
| `l1_legacy_1995_dateo_d5` | `l1_decode_key72` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py, boreal-mojo | `dateo`: lean4-oracle=31495000, fstmeta-rust=31495000, boreal-fst-py=31695000, boreal-mojo=31495000 |
## L2: CMC Dates

| Vector ID | Op | Status | Active Impls | Diffs / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `l2_modern_origin_24h` | `l2_origin_date` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Post-2000 24h forecast origin_date |
| `l2_modern_origin_subhour` | `l2_origin_date` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Post-2000 5-min timestep (deet=300, npas=1) |
| `l2_legacy_19950315_minus_24h_d5` | `l2_origin_date` | **DRIFT** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | `dateo`: lean4-oracle=31495000, librmn-ref=31495000, fstmeta-rust=31495000, boreal-fst-py=31695000 |
| `l2_legacy_19950101_minus_24h_d5b` | `l2_origin_date` | **DRIFT** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | `dateo`: lean4-oracle=123194000, librmn-ref=123194000, fstmeta-rust=123194000, boreal-fst-py=10295000 |
| `l2_incdatr_modern_plus_6h` | `l2_incdatr` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Modern stamp +6 hours |
| `l2_incdatr_pre1980_subhour_d6` | `l2_incdatr` | **DRIFT** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | `stamp`: lean4-oracle=101010101, librmn-ref=101010101, fstmeta-rust=101010101, boreal-fst-py=123199924 |
| `l2_npas_24h` | `l2_npas_from_origin` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-fst-py | Standard 24h forecast with deet=3600 |
| `l2_npas_deet_zero_d8` | `l2_npas_from_origin` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py | `npas`: lean4-oracle=None, fstmeta-rust=None, boreal-fst-py=0 |
| `l2_iso_1980_epoch` | `l2_stamp_to_iso` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-xarray-py | TDSTART = 123200000 -> 1980-01-01T00:00:00 |
| `l2_iso_1995_legacy` | `l2_stamp_to_iso` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-xarray-py | Legacy 1995-03-15 00Z stamp = 31595000 |
| `l2_iso_unknown_neg1_d7` | `l2_stamp_to_iso` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-xarray-py | Drift D7: stamp=-1 (unknown sentinel) |
| `l2_iso_unknown_1073741821_d7b` | `l2_stamp_to_iso` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-xarray-py | `iso`: lean4-oracle=None, fstmeta-rust=None, boreal-xarray-py='2100-06-26T13:34:45' |
| `l2_iso_dummy_zero` | `l2_stamp_to_iso` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-xarray-py | Dummy stamp 0 |
| `l2_iso_dummy_10101011` | `l2_stamp_to_iso` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-xarray-py | Dummy stamp 10101011 |
| `l2_iso_dummy_101010101` | `l2_stamp_to_iso` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-xarray-py | Dummy stamp 101010101 |
## L3: convip & Intervals

| Vector ID | Op | Status | Active Impls | Diffs / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `l3_old_mb_500` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Old-style pressure 500 mb |
| `l3_old_mb_1300` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Old-style sub-mb 0.005 mb |
| `l3_old_mb_1900` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Old-style sub-10mb 5.0 mb |
| `l3_old_sg_12000` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Old-style sigma 1.0 |
| `l3_old_m_12201` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Old-style height 1000 m |
| `l3_old_arb_1199` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Old-style arbitrary 1.0 |
| `l3_new_mb_500` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | New-style pressure 500 mb (kind=2, iexp=4, itemp=500) |
| `l3_new_kind15_d9` | `l3_decode_ip` | **DRIFT** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | `pkind`: lean4-oracle='_0', librmn-ref='_0', fstmeta-rust='_0', boreal-fst-py='' |
| `l3_new_kind17_d9b` | `l3_decode_ip` | **DRIFT** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | `pkind`: lean4-oracle='[]', librmn-ref='[]', fstmeta-rust='[]', boreal-fst-py='' |
| `l3_new_kind21_sleve` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | New-style kind=21 (SLEVE hh) via kind=5 retry |
| `l3_invalid_kind9_d9c` | `l3_decode_ip` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-fst-py | Invalid kind=9 -> (-1, -999999.0) |
| `l3_enc_mb_500` | `l3_encode_ip1` | **AGREE** | lean4-oracle, librmn-ref, boreal-fst-py, boreal-mojo | Encode 500 mb new-style |
| `l3_enc_hy_0_5` | `l3_encode_ip1` | **AGREE** | lean4-oracle, librmn-ref, boreal-fst-py, boreal-mojo | Encode 0.5 hy new-style |
| `l3_enc_m_neg10` | `l3_encode_ip1` | **AGREE** | lean4-oracle, librmn-ref, boreal-fst-py, boreal-mojo | Encode -10 m new-style |
| `l3_enc_kind15_42` | `l3_encode_ip1` | **AGREE** | lean4-oracle, librmn-ref, boreal-fst-py, boreal-mojo | Encode kind=15 val=42 |
| `l3_enc_old_sg_1` | `l3_encode_ip1` | **AGREE** | lean4-oracle, librmn-ref, boreal-fst-py, boreal-mojo | Encode 1.0 sg old-style |
| `l3_surf_hy_exact` | `l3_is_surface` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-fst-py | kind=5, value=1.0 |
| `l3_surf_hy_eps_d12` | `l3_is_surface` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py | `is_surface`: lean4-oracle=True, fstmeta-rust=True, boreal-fst-py=False |
| `l3_surf_M_1_5` | `l3_is_surface` | **AGREE** | lean4-oracle, fstmeta-rust, boreal-fst-py | kind=4, value=1.5 |
| `l3_surf_M_eps_d12b` | `l3_is_surface` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py | `is_surface`: lean4-oracle=True, fstmeta-rust=True, boreal-fst-py=False |
| `l3_int_tt_legacy_hours` | `l3_build_interval` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py | lean4-oracle: OK; fstmeta-rust: OK; boreal-fst-py: ERR(TypeError: get_interval() got an unexpected keyword argument 'nomvar') |
| `l3_int_meta_bang_sf_d10` | `l3_build_interval` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py | lean4-oracle: OK; fstmeta-rust: OK; boreal-fst-py: ERR(TypeError: get_interval() got an unexpected keyword argument 'nomvar') |
| `l3_int_meta_e1_d10b` | `l3_build_interval` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py | lean4-oracle: OK; fstmeta-rust: OK; boreal-fst-py: ERR(TypeError: get_interval() got an unexpected keyword argument 'nomvar') |
| `l3_int_invalid_kind_d11` | `l3_build_interval` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py | lean4-oracle: OK; fstmeta-rust: OK; boreal-fst-py: ERR(TypeError: get_interval() got an unexpected keyword argument 'nomvar') |
| `l3_int_both_hours_d11b` | `l3_build_interval` | **DRIFT** | lean4-oracle, fstmeta-rust, boreal-fst-py | lean4-oracle: OK; fstmeta-rust: OK; boreal-fst-py: ERR(TypeError: get_interval() got an unexpected keyword argument 'nomvar') |
| `l3a_old_ip3_none` | `l3_build_interval_strict` | **SINGLE** | lean4-oracle | only lean4-oracle active |
| `l3a_new_time_eq_none` | `l3_build_interval_strict` | **SINGLE** | lean4-oracle | only lean4-oracle active |
| `l3a_new_time_window` | `l3_build_interval_strict` | **SINGLE** | lean4-oracle | only lean4-oracle active |
| `l3b_old_accum_zero` | `l3_build_interval_legacy` | **SINGLE** | lean4-oracle | only lean4-oracle active |
| `l3b_old_inst_zero` | `l3_build_interval_legacy` | **SINGLE** | lean4-oracle | only lean4-oracle active |
| `l3b_old_eq_none` | `l3_build_interval_legacy` | **SINGLE** | lean4-oracle | only lean4-oracle active |
| `l3b_old_rolling` | `l3_build_interval_legacy` | **SINGLE** | lean4-oracle | only lean4-oracle active |
| `l3b_old_ip3_gt_ip2` | `l3_build_interval_legacy` | **SINGLE** | lean4-oracle | only lean4-oracle active |

## Summary

- **AGREE**: 29
- **DRIFT**: 22
- **SINGLE** (only 1 active adapter): 8
- **ERROR**: 0
- **`lean4-oracle` vs `librmn-ref` parity**: 22 checked, **0 drift(s)**
- **Locked L4 spec parity** (`lean4-oracle` + `fstmeta-rust` + `boreal-*`): 0 checked, **0 drift(s)**
