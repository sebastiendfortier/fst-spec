# L1–L3 Metadata Decoding Drift Report & Locked Rulings

This report records the **locked canonical rulings** across:
- **`lean4-oracle`** (`lean/FstSpec/`, Lean 4.37.0 with machine-checked proofs)
- **`librmn-ref`** (`adapters/librmn_ref/`, extracted directly from `/home/sbf000/ss/librmn` tag **`20.1.0-b8`**, commit `4c6e3272`)
- **`fstmeta-rust`** (`/home/sbf000/ss/fstmeta`)
- **`boreal-fst-py`** (`/home/sbf000/ss/boreal/boreal-io/src/boreal/io/fst`)
- **`boreal-xarray-py`** (`/home/sbf000/ss/boreal/boreal-io/src/boreal/io/xarray`)
- **`boreal-mojo`** (`/home/sbf000/ss/boreal/boreal-io/src/mojo/cmc_io_fst`)

Verified live in [`live-diff-results.md`](live-diff-results.md):
- **51 vectors:** `AGREE=31`, `DRIFT=20`, `SINGLE=0`, `ERROR=0`
- **`lean4-oracle` vs `librmn-ref` parity:** **22 checked, 0 drift(s)**

---

## Locked Adjudication Table

| ID | Layer | Summary | Observed Divergence | Locked Canonical Truth | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **D0** | L0 | XDF directory page chain cycle detection | `fstmeta` (`xdf.rs`) tracks visited `pageaddr` and errors on cycles; `dirpage.mojo` loops infinitely | Error on cyclic `pageaddr` chain | `LOCKED` |
| **D1** | L1 | Extended `ni` (`ni_b`) & `nj` (`nj_b`, `nj_c`) bits | `lean4-oracle`, `fstmeta`, `boreal-fst-py` assemble 32-bit `ni`/`nj`; `boreal-mojo` drops `ni_b`, `nj_b`, `nj_c` | Assemble full 32-bit `ni` and `nj` (`qstdir.h`, proved in `Key72.unpack_pack_words_roundtrip`) | `LOCKED` |
| **D2** | L1 | `nbits` signedness (`Int8` vs `UInt8`) | `lean4-oracle`, `fstmeta`, `boreal-fst-py` decode `128`/`200`; `boreal-mojo` casts to `Int8` (`-128`/`-56`) | Unsigned `0..255` (`UInt8`) | `LOCKED` |
| **D3** | L1 | `grtyp == 0x00` byte | `lean4-oracle`, `fstmeta`, `boreal-fst-py` map `0x00` → `' '`; `boreal-mojo` emits `'\x00'` | Map `0x00` → `' '` | `LOCKED` |
| **D4** | L1 | `etiket` internal space at 6-bit word boundaries | `fstmeta` & `boreal-fst-py` `.rstrip(' ')` per chunk (`"ABCD EFGH"` → `"ABCDEFGH"`); `lean4-oracle` & `boreal-mojo` strip trailing spaces once (`"ABCD EFGH"`) | Assemble all 12 chars first, then strip trailing spaces once (proved in `Proofs.etiket_boundary_space_preserved`) | `LOCKED` |
| **D5** | L2 | Pre-2000 legacy `julian_day` division (issue #42) | `lean4-oracle`, `librmn-ref`, `fstmeta`, `boreal-mojo` use truncating division (`31495000` / `123194000`); `boreal-fst-py` uses Python `//` (`31695000` / `10295000`) | Truncating division (`librmn` Fortran `idiv`, proved in `Proofs.legacy_1995_dates_match_librmn`) | `LOCKED` |
| **D6** | L2 | Pre-1980 sub-hourly `true_to_stamp` (`is_validtd`) | `lean4-oracle` & `librmn-ref` return `101010101` (`moduledate.F90:62`); `fstmeta` & `boreal-fst-py` emit invalid `123199924` (rejected by `newdate` with `rc=1`) | Enforce `isValidTd`: pre-1980 true dates must be `>= TD1900` and on the hour, else `101010101` (proved in `Proofs.pre1980_subhour_is_dummy`) | `LOCKED` |
| **D7** | L2 | `UNKNOWN_DATE` (`1073741821`) ISO formatting | `lean4-oracle` & `fstmeta` return `None`; `boreal-xarray-py` formats `'2100-06-26T13:34:45'` | Typed logical layer: treat `-1`, `1073741821`, `0`, `10101011`, `101010101` as missing (`None`) | `LOCKED` |
| **D8** | L2 | `npas_from_origin` when `deet == 0` | `lean4-oracle` & `fstmeta` return `None`; `boreal-fst-py` returns `0` | Typed logical layer: return `None` when `deet == 0` | `LOCKED` |
| **D9** | L3 | `pkind` label for `kind=15`, `17`, and `21` | `lean4-oracle`, `librmn-ref` (`20.1.0-b8`), `fstmeta` emit `"_0"`, `"[]"`, `"hh"`; `ip_decode.kind_to_string` blanks `15`/`17` to `""` | Flat layer matches `librmn 20.1.0-b8` (`"_0"`, `"[]"`, `"hh"`). *(Note: `librmn 20.0.12` had `21 -> "mp"`, updated to `"hh"` in `20.1.0-b8` commit `6e3d0c5b`.)* | `LOCKED` |
| **D10** | L3 | `build_interval` nomvar exclusion list | `lean4-oracle` & `fstmeta` exclude `!!SF` and `E1`; `boreal-fst-py` (`ip_decode`) only excludes `>>`, `^^`, `!!`, `^>` | Typed logical layer: exclude `>>`, `^^`, `^>`, `!!`, `!!SF`, `HY`, `P0`, `PT`, `E1` (proved in `Proofs.buildInterval_excludes_meta`) | `LOCKED` |
| **D11** | L3 | `build_interval` when `ip1` and `ip3` are invalid (`kind == -1`) | `lean4-oracle` & `fstmeta` return `None`; `boreal-fst-py` (`ip_decode`) fabricates `Interval("ip1", -999999.0, -999999.0, -1)` | Return `None` when `k3 < 0` or `v3 == MISSING` (proved in `Proofs.buildInterval_rejects_invalid_ip3`) | `LOCKED` |
| **D12** | L3 | `is_surface` float tolerance | `lean4-oracle` & `fstmeta` use `1e-9` epsilon; `boreal-fst-py` (`ip_decode`) uses exact float equality | Typed logical layer: use `1e-9` epsilon | `LOCKED` |
