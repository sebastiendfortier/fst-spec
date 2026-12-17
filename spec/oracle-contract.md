# FST Metadata Oracle Contract (JSONL v1)

Every adapter (`fstmeta-rust`, `boreal-fst-py`, `boreal-xarray-py`, `boreal-mojo`, and the Phase 2 Lean 4 `fst-spec-oracle`) implements a stateless **JSONL stdin → stdout** protocol.

Each input line is one JSON object with:
- `"op"`: string operation name
- `"id"`: unique vector identifier string (echoed back in the response)
- operation-specific parameters

Each output line is one JSON object with `"id"` echoed back and one of three shapes:
1. **Success:** `{"id": "...", "ok": true, "result": { ... }}`
2. **Error (e.g. invalid input / raised exception):** `{"id": "...", "ok": false, "error": "..."}`
3. **Skipped (adapter does not implement this op):** `{"id": "...", "skipped": true, "reason": "..."}`

Partial adapters (such as `boreal-xarray-py` covering only ISO date formatting, or `boreal-mojo` covering `list_headers` and `encode_ip1`) MUST return `"skipped": true` for unimplemented ops so they participate cleanly in multi-way differential runs without false failures.

---

## L1 Operations (72-Byte Directory Entry)

### `l1_decode_key72`

- **Input:**
  ```json
  {"op": "l1_decode_key72", "id": "...", "hex": "<144 lowercase hex chars>"}
  ```
- **Output `result`:**
  ```json
  {
    "dltf": 0,
    "lng": 100,
    "addr": 200,
    "deet": 3600,
    "nbits": 16,
    "ni": 200,
    "nj": 100,
    "nk": 1,
    "grtyp": "Z",
    "datyp": 1,
    "npas": 24,
    "ig1": 10,
    "ig2": 131844,
    "ig3": 30,
    "ig4": 40,
    "ip1": 12000,
    "ip2": 24,
    "ip3": 0,
    "nomvar": "TT",
    "typvar": "P",
    "etiket": "R1_V710_N",
    "datev": 442288800,
    "dateo": 442202400
  }
  ```
- **Normalization notes:**
  - `lng` is reported as an integer (`int64`, 32-bit word count = `lng24 * 2`).
  - `grtyp` is a 1-character string (note: `0x00` handling is an active drift item).
  - `nomvar`, `typvar`, `etiket` have trailing spaces stripped (note: internal spaces at 6-bit word boundaries are an active drift item).

---

## L2 Operations (CMC / RPN Dates)

### `l2_origin_date`
- **Input:** `{"op": "l2_origin_date", "id": "...", "datev": int, "deet": int, "npas": int}`
- **Output `result`:** `{"dateo": int}`

### `l2_incdatr`
- **Input:** `{"op": "l2_incdatr", "id": "...", "stamp": int, "hours": float}`
- **Output `result`:** `{"stamp": int}`

### `l2_npas_from_origin`
- **Input:** `{"op": "l2_npas_from_origin", "id": "...", "dateo": int, "datev": int, "deet": int}`
- **Output `result`:** `{"npas": int | null}` (`null` when `deet == 0` if unsupported, or `0` — active drift item D8).

### `l2_stamp_to_iso`
- **Input:** `{"op": "l2_stamp_to_iso", "id": "...", "stamp": int}`
- **Output `result`:** `{"iso": str | null}`
  - Formatted as `"YYYY-MM-DDTHH:MM:SS"` (e.g. `"1980-01-01T00:00:00"`), or `null` for unknown/dummy/invalid stamps.

---

## L3 Operations (`convip` & IP Intervals)

### `l3_decode_ip`
- **Input:** `{"op": "l3_decode_ip", "id": "...", "ip": int}`
- **Output `result`:** `{"kind": int, "value": float, "pkind": str}`
  - Note: adapters that expose `ip_decode.kind_to_string` may also return `"ip_decode_pkind": str` for comparison, or a separate adapter may be used.

### `l3_encode_ip1`
- **Input:** `{"op": "l3_encode_ip1", "id": "...", "level": float, "kind": int, "old_style": bool}`
- **Output `result`:** `{"ip1": int}` (or `{"ok": false, "error": "..."}` when out of bounds / invalid kind).

### `l3_is_surface`
- **Input:** `{"op": "l3_is_surface", "id": "...", "kind": int, "value": float}`
- **Output `result`:** `{"is_surface": bool}`

### `l3_build_interval`
- **Input:** `{"op": "l3_build_interval", "id": "...", "nomvar": str, "ip1": int, "ip2": int, "ip3": int}`
- **Output `result`:**
  ```json
  {"interval": {"ip": "ip1" | "ip2", "low": float, "high": float, "kind": int} | null}
  ```

---

## Comparison Rules (Differential Harness)

- **Integers, booleans, strings, `null`:** exact equality.
- **Floats:** `abs(a - b) <= 1e-9` (with `int` vs `float` tolerated when numerically equal).
- **Errors vs Success:** if one adapter returns `ok: true` and another returns `ok: false`, that is flagged as a `DRIFT` (e.g., `DecodeIpError` vs `None`).
- **Missing fields:** a key present in one adapter's `result` and missing in another's is flagged as `DRIFT` unless explicitly documented as an adapter-specific extra field.

---

## L4 Operations (Extended Metadata: Etiket, Typvar, Datyp)

### `l4_parse_etiket`
- **Input:** `{"op": "l4_parse_etiket", "id": "...", "raw": str, "etiket_format": str}` (`etiket_format` defaults to `""`)
- **Output `result`:**
  ```json
  {
    "label": str,
    "run": str | null,
    "implementation": str | null,
    "ensemble_member": str | null,
    "etiket_format": str
  }
  ```
- **Note:** Adapters that return `""` instead of `null` for absent `run` / `implementation` / `ensemble_member` MUST emit their actual value (`""` vs `null`) faithfully so the differential harness surfaces nullability drift.

### `l4_rebuild_etiket`
- **Input:** `{"op": "l4_rebuild_etiket", "id": "...", "label": str, "run": str, "implementation": str, "ensemble_member": str, "etiket_format": str}`
- **Output `result`:** `{"etiket": str}` (or `{"ok": false, "error": "..."}` if the implementation raises/rejects, e.g. `fstpy` rejecting `impl != "X"` with `len(label) > 6`).

### `l4_parse_typvar`
- **Input:** `{"op": "l4_parse_typvar", "id": "...", "typvar": str}`
- **Output `result`:**
  ```json
  {
    "multiple_modifications": bool,
    "zapped": bool,
    "filtered": bool,
    "interpolated": bool,
    "unit_converted": bool,
    "bounded": bool,
    "missing_data": bool,
    "ensemble_extra_info": bool,
    "masks": bool,
    "masked": bool
  }
  ```

### `l4_apply_typvar_flags`
- **Input:**
  ```json
  {
    "op": "l4_apply_typvar_flags",
    "id": "...",
    "typvar": str,
    "zapped": bool,
    "filtered": bool,
    "interpolated": bool,
    "unit_converted": bool,
    "bounded": bool,
    "ensemble_extra_info": bool,
    "multiple_modifications": bool
  }
  ```
- **Output `result`:** `{"typvar": str}`

### `l4_reduce_flag_values`
- **Input:** Same as `l4_apply_typvar_flags` plus `"missing_data": bool`, `"masks": bool`, `"masked": bool`.
- **Output `result`:** `{"typvar": str}` (full precedence table: `masks & ensemble_extra_info -> "!@"`, `masked -> "<c>@"`, `masks -> "@@"`, etc.).

### `l4_annotate_opdict`
- **Input:** `{"op": "l4_annotate_opdict", "id": "...", "typvar": str, "etiket": str, "base_desc": str | null, "base_udunits2": str | null, "base_symbol": str | null}`
- **Output `result`:** `{"description": str | null, "unit": str | null}`

### `l4_decode_datyp`
- **Input:** `{"op": "l4_decode_datyp", "id": "...", "datyp": int}`
- **Output `result`:**
  ```json
  {
    "letter": str | null,
    "base": int | null,
    "compressed": bool,
    "missing_values": bool
  }
  ```
  (or `{"ok": false, "error": "..."}` when an implementation raises `KeyError`, e.g. `fstpy.DATYP_DICT` on `+64` or unknown codes).

### `l4_datyp_from_letter`
- **Input:** `{"op": "l4_datyp_from_letter", "id": "...", "letter": str}`
- **Output `result`:** `{"datyp": int}` (or `{"ok": false, "error": "..."}` if unsupported).

## Layer 5: Horizontal Grids (`cigaxg` / `cxgaig`)

### `l5_cigaxg`
- **Input:** `{"op": "l5_cigaxg", "id": "...", "grtyp": str, "ig1": int, "ig2": int, "ig3": int, "ig4": int}`
- **Output `result`:** `{"xg1": float, "xg2": float, "xg3": float, "xg4": float}`
- **Notes:** Matches `librmn` `cigaxg`. Implementations that do not support a `grtyp` return `{"id": "...", "skipped": true, "reason": "..."}`.

### `l5_cxgaig`
- **Input:** `{"op": "l5_cxgaig", "id": "...", "grtyp": str, "xg1": float, "xg2": float, "xg3": float, "xg4": float}`
- **Output `result`:** `{"ig1": int, "ig2": int, "ig3": int, "ig4": int}`
- **Notes:** Matches `librmn` `cxgaig`. Implementations that do not support a `grtyp` or encoding return `{"id": "...", "skipped": true, "reason": "..."}`.

## Layer 3A / 3B: Strict & Legacy Intervals

### `l3_build_interval_strict`
- **Input:** `{"op": "l3_build_interval_strict", "id": "...", "nomvar": str, "ip1": int, "ip2": int, "ip3": int}`
- **Output `result`:** `{"interval": {"ip": str, "low": float, "high": float, "kind": int} | null}`

### `l3_build_interval_legacy`
- **Input:** `{"op": "l3_build_interval_legacy", "id": "...", "nomvar": str, "nature": "instantaneous" | "accumulated", "ip1": int, "ip2": int, "ip3": int}`
- **Output `result`:** `{"interval": {"ip": str, "low": float, "high": float, "kind": int} | null}`

## Layer 6: Vertical Coordinates (`vgrid`)

### `l6_vcode_from_kind_version`
- **Input:** `{"op": "l6_vcode_from_kind_version", "id": "...", "kind": int, "version": int}`
- **Output `result`:** `{"vcode": int}`

### `l6_hybrid_5001_ab`
- **Input:** `{"op": "l6_hybrid_5001_ab", "id": "...", "eta": float, "ptop": float, "pref": float, "rcoef": float}`
- **Output `result`:** `{"a": float, "b": float}`

### `l6_hybrid_pressure_ab`
- **Input:** `{"op": "l6_hybrid_pressure_ab", "id": "...", "a": float, "b": float, "p0_hpa": float, "pref_pa": float}`
- **Output `result`:** `{"px_hpa": float}`

### `l6_hybrid_pressure_abc`
- **Input:** `{"op": "l6_hybrid_pressure_abc", "id": "...", "a": float, "b": float, "c": float, "p0_hpa": float, "p0_ls_hpa": float, "pref_pa": float}`
- **Output `result`:** `{"px_hpa": float}`

## Layer 7: Descriptor Deduplication (`dedup`)

### `l7_dedup_descriptors`
- **Input:** `{"op": "l7_dedup_descriptors", "id": "...", "rows": [DedupRecord, ...], "apply_hy_rule": bool, "drop_deleted": bool}`
- **Output `result`:** `{"kept_indices": [int, ...]}`
