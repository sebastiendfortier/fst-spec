# Live L5 Horizontal Grids Differential Audit Results

Adapters: `lean4-oracle`, `librmn-ref`, `fstpy-ref`, `fstmeta-rust`, `boreal-fst-py`, `boreal-xarray-py`, `boreal-zap-py`, `boreal-mojo`, `boreal-mojo-meta`, `aether-py`.

## L5: Horizontal Grids (cigaxg/cxgaig)

| Vector ID | Op | Status | Active Impls | Diffs / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `l5_e_identity` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_e_hrdps_rot` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_e_neg_xg3` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_e_lg3_wrap` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_e_rotated_rdps` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_e_south_pole` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_cx_e_identity` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_cx_e_neg_xg3` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_cx_e_wrap_lon` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_cx_e_rdps` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_l_equator` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py |  |
| `l5_l_neg_lat` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py |  |
| `l5_l_south_pole` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py |  |
| `l5_l_fine` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py |  |
| `l5_cx_l_pos` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref, aether-py |  |
| `l5_cx_l_neg_lat_lon` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref, aether-py |  |
| `l5_n_old_std` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_s_old_std` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_n_old_cmc` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_n_new_hm_low_jg4` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_s_new_hm_low_jg4` | `l5_cigaxg` | **DRIFT** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py | `xg1`: lean4-oracle=-27.29491, librmn-ref=-27.294910430908203, fstmeta-rust=-27.294766886180255, boreal-xarray-py=-27.294766886180255, aether-py=-27.294766886180255 |
| `l5_n_new_km_high_jg4` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_s_new_km_high_jg4` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_n_new_zero_jg` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref, fstmeta-rust, boreal-xarray-py, aether-py |  |
| `l5_cx_n_old` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref, aether-py |  |
| `l5_cx_s_old` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref, aether-py |  |
| `l5_cx_n_new_hm` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref, aether-py |  |
| `l5_cx_n_new_km_neg_dgrw` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref, aether-py |  |
| `l5_cx_s_new_km` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref, aether-py |  |
| `l5_a_global_sn` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_a_north_ns` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_b_south_sn` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_g_global_sn` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_g_north_ns` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_cx_g_global` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_c_latlon` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_cx_c_latlon` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_h_lambert` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_cx_h_lambert` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_plus_point` | `l5_cigaxg` | **AGREE** | lean4-oracle, librmn-ref |  |
| `l5_cx_plus_point` | `l5_cxgaig` | **AGREE** | lean4-oracle, librmn-ref |  |

## Summary

- **AGREE**: 40
- **DRIFT**: 1
- **SINGLE** (only 1 active adapter): 0
- **ERROR**: 0
- **`lean4-oracle` vs `librmn-ref` parity**: 41 checked, **0 drift(s)**
- **Locked L4 spec parity** (`lean4-oracle` + `fstmeta-rust` + `boreal-*`): 0 checked, **0 drift(s)**
