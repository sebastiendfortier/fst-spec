# Live L6 Vertical Coordinates Differential Audit Results

Adapters: `lean4-oracle`, `librmn-ref`, `fstpy-ref`, `fstmeta-rust`, `boreal-fst-py`, `boreal-xarray-py`, `boreal-zap-py`, `boreal-mojo`, `boreal-mojo-meta`, `aether-py`.

## L6: Vertical Coordinates (vgrid)

| Vector ID | Op | Status | Active Impls | Diffs / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `l6_vcode_1001` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_1002` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_2001` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_4001` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_5001` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_5002` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_5005` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_5100` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_21001` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_vcode_21002` | `l6_vcode_from_kind_version` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_hy_5001_mid` | `l6_hybrid_5001_ab` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_hy_5001_scaled_ip1` | `l6_hybrid_5001_ab` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_hy_5001_clipped_top` | `l6_hybrid_5001_ab` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_hy_5001_surface` | `l6_hybrid_5001_ab` | **AGREE** | lean4-oracle, boreal-fst-py |  |
| `l6_px_5005_mid` | `l6_hybrid_pressure_ab` | **AGREE** | lean4-oracle, boreal-fst-py, aether-py |  |
| `l6_px_5005_sfc` | `l6_hybrid_pressure_ab` | **AGREE** | lean4-oracle, boreal-fst-py, aether-py |  |
| `l6_px_5005_top` | `l6_hybrid_pressure_ab` | **AGREE** | lean4-oracle, boreal-fst-py, aether-py |  |
| `l6_px_5002_pref800` | `l6_hybrid_pressure_ab` | **AGREE** | lean4-oracle, boreal-fst-py, aether-py |  |
| `l6_px_5100_mid` | `l6_hybrid_pressure_abc` | **AGREE** | lean4-oracle, boreal-fst-py, aether-py |  |
| `l6_px_5100_sfc` | `l6_hybrid_pressure_abc` | **AGREE** | lean4-oracle, boreal-fst-py, aether-py |  |
| `l6_px_5100_equal_p0` | `l6_hybrid_pressure_abc` | **AGREE** | lean4-oracle, boreal-fst-py, aether-py |  |

## Summary

- **AGREE**: 21
- **DRIFT**: 0
- **SINGLE** (only 1 active adapter): 0
- **ERROR**: 0
- **`lean4-oracle` vs `librmn-ref` parity**: 0 checked, **0 drift(s)**
- **Locked L4 spec parity** (`lean4-oracle` + `fstmeta-rust` + `boreal-*`): 0 checked, **0 drift(s)**
