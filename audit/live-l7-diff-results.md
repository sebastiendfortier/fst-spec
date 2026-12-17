# Live L7 Descriptor Deduplication Differential Audit Results

Adapters: `lean4-oracle`, `librmn-ref`, `fstpy-ref`, `fstmeta-rust`, `boreal-fst-py`, `boreal-xarray-py`, `boreal-zap-py`, `boreal-mojo`, `boreal-mojo-meta`, `aether-py`.

## L7: Descriptor Deduplication

| Vector ID | Op | Status | Active Impls | Diffs / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `l7_geo_ignores_etiket_dateo` | `l7_dedup_descriptors` | **AGREE** | lean4-oracle, fstmeta-rust |  |
| `l7_geo_deet_npas_zero_collapse` | `l7_dedup_descriptors` | **AGREE** | lean4-oracle, fstmeta-rust |  |
| `l7_geo_deet_npas_nonzero_distinct` | `l7_dedup_descriptors` | **AGREE** | lean4-oracle, fstmeta-rust |  |
| `l7_toctoc_minimal_dedup` | `l7_dedup_descriptors` | **AGREE** | lean4-oracle, fstmeta-rust |  |
| `l7_hy_shadowed_by_5005` | `l7_dedup_descriptors` | **AGREE** | lean4-oracle, fstmeta-rust |  |
| `l7_hy_kept_when_uncovered` | `l7_dedup_descriptors` | **AGREE** | lean4-oracle, fstmeta-rust |  |
| `l7_deleted_keep_visible` | `l7_dedup_descriptors` | **AGREE** | lean4-oracle, fstmeta-rust |  |
| `l7_deleted_drop` | `l7_dedup_descriptors` | **AGREE** | lean4-oracle, fstmeta-rust |  |

## Summary

- **AGREE**: 8
- **DRIFT**: 0
- **SINGLE** (only 1 active adapter): 0
- **ERROR**: 0
- **`lean4-oracle` vs `librmn-ref` parity**: 0 checked, **0 drift(s)**
- **Locked L4 spec parity** (`lean4-oracle` + `fstmeta-rust` + `boreal-*`): 0 checked, **0 drift(s)**
