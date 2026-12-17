# L4 Extended Metadata Drift Report (`etiket`, `typvar`, `datyp`)

**Status:** Locked (`D13`–`D21` `LOCKED`)  
**Authoritative Source Hierarchy:**
- **`etiket` (`D13`–`D16`):** `cmdw-spooki/spooki` (`meteo_infos/ProductDefinitionSectionBase.cpp:2243-2420, 2666-2746`) → `fstpy` (`std_dec.py`, `std_enc.py`)
- **`typvar` (`D17`–`D18`):** Operational dictionary `ops.variable_dictionary.yaml` (`typvar:` section)
- **`datyp` (`D19`–`D20`):** `librmn 20.1.0-b8` (`src/PUBLIC_INCLUDES/rmn/fst98.h:30-81`, `src/fst/fst98.c:851-857`, `src/fst/fst24_record.c:308-311`)

**Live Harness:** `/home/sbf000/ss/fst-spec/harness/run_diff.py --layer l4 --report-only` (`98` vectors in `vectors/l4_meta.jsonl`: `36` AGREE, `62` DRIFT, `0` SINGLE, `0` ERROR; see `audit/live-l4-diff-results.md`)

---

## Inventory of Implementations Audited

| Adapter | Source File(s) | Scope |
| :--- | :--- | :--- |
| `fstpy-ref` | `fstpy/std_dec.py`, `fstpy/std_enc.py`, `fstpy/dataframe.py`, `fstpy/__init__.py` | `l4_parse_etiket`, `l4_rebuild_etiket`, `l4_parse_typvar`, `l4_apply_typvar_flags`, `l4_decode_datyp`, `l4_datyp_from_letter` |
| `fstmeta-rust` | `/home/sbf000/ss/fstmeta/src/{etiket.rs,dict.rs,datyp.rs}` | `parse_etiket_fstpy`, `rebuild_etiket`, `typvar_flags`, `decode_full` |
| `fstmeta-rust-legacy` | `/home/sbf000/ss/fstmeta/src/etiket.rs` | `parse_etiket` (legacy heuristic) |
| `boreal-fst-py` | `boreal-io/src/boreal/io/fst/meta_decode.py` | `_split_etiket_parts`, `parse_ensemble_member` |
| `boreal-xarray-py` | `boreal-io/src/boreal/io/xarray/meta_decode.py` | `parse_etiket` |
| `boreal-zap-py` | `boreal-io/src/boreal/io/zap/zap.py` | `_rebuild_etiket`, `_apply_flags`, `_parse_nbits_storage` |
| `boreal-mojo-meta` | `boreal-io/src/mojo/cmc_io_fst/xdf/meta_decode.mojo` | `parse_etiket`, `rebuild_etiket`, `apply_typvar_mod_flags`, `parse_nbits_for_data_storage` |

---

## 1. Etiket Parsing (`l4_parse_etiket`)

### D13 — Dual / Divergent Parsers in `fstmeta` (`parse_etiket` vs `parse_etiket_fstpy`) and `boreal-io` (`fst/meta_decode.py` vs `xarray/meta_decode.py` vs `meta_decode.mojo`)

- **Sources:**
  - `fstpy/std_dec.py:429-560` (`get_parsed_etiket`)
  - `boreal-io/src/boreal/io/xarray/meta_decode.py:37-115` (`parse_etiket`) — closely ports `fstpy`
  - `boreal-io/src/boreal/io/fst/meta_decode.py:83-106, 243-255` (`_split_etiket_parts`, `parse_ensemble_member`, `link_extended_etiket`)
  - `boreal-io/src/mojo/cmc_io_fst/xdf/meta_decode.mojo:436-498` (`parse_etiket`)
  - `fstmeta/src/etiket.rs:18-167` (`parse_etiket` vs `parse_etiket_fstpy`)
  - `fstmeta/src/annotate.rs:97-98,160-161`, `fstmeta/src/rules.rs:111-112`, `fstmeta/src/tui/panes/detail.rs:142` (callers still using legacy `parse_etiket`)
- **Live Drift Evidence:**
  - `etiket_spooki_6_no_ens` (`"R1_V710_N"`): `boreal-fst-py` blindly slices `[0:2]`, `[2:7]`, `[7:8]` → `label="_V710"`, `implementation="_"` (corrupts all 6-char Spooki labels!).
  - `etiket_run_only` (`"R1"`): `fstpy-ref`, `fstmeta-rust`, `boreal-xarray-py` return `run="R1", label="", format="2,0,0,0,K"`; `fstmeta-rust-legacy` and `boreal-mojo-meta` return `label="R1", run="", format=""`.
  - `etiket_custom_len8` (`"R1CUSTOM"`): `fstpy-ref`, `fstmeta-rust`, `boreal-xarray-py` return `run="R1", label="CUSTOM", format="2,6,0,0,D"`; `fstmeta-rust-legacy` and `boreal-mojo-meta` return `label="R1CUSTOM", run="", format=""`; `boreal-fst-py` returns `label="CUSTO", implementation="M"`.
  - `etiket_ambig_npall` (`"R1ABCDENPALL"`): `fstpy-ref`, `fstmeta-rust`, `boreal-xarray-py`, `boreal-fst-py` match 5-char + 4-letter (`label="ABCDE", impl="N", member="PALL", format="2,5,1,4,K"`), whereas `fstmeta-rust-legacy` and `boreal-mojo-meta` check `char[8]` first → `label="ABCDEN", impl="P", member="ALL", format="2,6,1,3,D"`.
  - `etiket_fmt_explicit_5k` / `etiket_fmt_custom_3412`: `fstmeta-rust-legacy`, `boreal-fst-py`, and `boreal-mojo-meta` ignore `etiket_format`.
  - `boreal/io/fst/meta_decode.py:243-255` (`link_extended_etiket`) overwrites `etiket_format` with `"base"` or `"extended"`, colliding with `fstpy` format strings (`"2,5,1,3,D"`, etc.).
- **Recommended Ruling:** Unify all parsers (`fstmeta`, `boreal.io.fst`, `boreal.io.xarray`, `cmc_io_fst`) onto `fstpy.std_dec.get_parsed_etiket` (`parse_etiket_fstpy`), remove `fstmeta::etiket::parse_etiket` (legacy) and `boreal.io.fst.meta_decode._split_etiket_parts`, and fix `link_extended_etiket` not to clobber `etiket_format`.

### D14 — `etiket` Whitespace Handling (Leading/Trailing Spaces)

- **Sources:** `fstpy/std_dec.py:429-560` vs `fstmeta/src/etiket.rs:19` (`raw.trim()`) & `meta_decode.mojo:443-458` (`_trim`).
- **Live Drift Evidence:**
  - `etiket_trailing_space` (`"R1_V710_N   "`): `fstpy-ref`, `fstmeta-rust`, `boreal-xarray-py` do NOT trim → `run="R1", label="_V710_N   ", impl=None/"", format="2,10,0,0,D"`. `fstmeta-rust-legacy` and `boreal-mojo-meta` trim → `run="R1", label="_V710_", impl="N", format="2,6,1,0,D"`.
  - `etiket_leading_space` (`" R1_V710_N"`): `fstpy-ref`, `fstmeta-rust`, `boreal-xarray-py` return `run=" R", label="1_V710_N", format="2,8,0,0,D"`, while `fstmeta-rust-legacy` and `boreal-mojo-meta` strip the leading space and parse `"R1_V710_N"`.
- **Recommended Ruling:** **Adjudication needed:** FST 72-byte keys right-pad `etiket` to 12 bytes with spaces (L1 strips trailing spaces, preserving boundary spaces only when needed? Note L1 D4 stripped trailing spaces in `etiket`, so `"R1_V710_N   "` only arrives if someone passes an unstripped string). Confirm whether `parse_etiket` should match `fstpy` literally (no `.strip()` on input) or `.rstrip()` trailing spaces first.

### D15 — Absent `run` / `implementation` / `ensemble_member` Representation (`null` vs `""`)

- **Sources:** `fstpy/std_dec.py:446-449`, `boreal-io/src/boreal/io/xarray/meta_decode.py:51-54,185-189`, `fstmeta/src/etiket.rs:7-13`, `meta_decode.mojo:491-497`.
- **Live Drift Evidence:**
  - `fstpy-ref` and `boreal-xarray-py` return `None` (`null`) when `run` / `implementation` / `ensemble_member` are absent (except when `etiket_format != ""` where slicing yields `""`), and `""` for empty `label`.
  - `fstmeta-rust` and `boreal-mojo-meta` return `""` for all absent fields.
- **Recommended Ruling:** Under the typed Polars/Arrow/Rust/Mojo contract, represent absent `run`, `implementation`, and `ensemble_member` as `Option<String>` / `None` (`null`) when not matched (including when `etiket_format != ""` yields empty slice, or consistently `None` for empty optional metadata), and `label` as `str` (`""` when empty, e.g. `run_only`).

---

## 2. Etiket Rebuilding (`l4_rebuild_etiket`)

### D16 — `K` vs `D` Format Flag, Default Padding Widths, and 12-Char Right-Padding

- **Sources:**
  - `fstpy/std_enc.py:24-98` (`create_encoded_standard_etiket`)
  - `fstmeta/src/etiket.rs:170-217` (`rebuild_etiket`)
  - `boreal-io/src/mojo/cmc_io_fst/xdf/meta_decode.mojo:500-548` (`rebuild_etiket`)
  - `boreal-io/src/boreal/io/zap/zap.py:104-128` (`_rebuild_etiket`)
- **Live Drift Evidence:**
  - `rebuild_5d_discard` (`label="_V710", run="R1", impl="N", member="", fmt="2,5,1,0,D"`):
    - `fstpy-ref` checks `length[4] == "K"`; because it is `"D"`, it **discards** the 5-char width and uses default `2,6,1,3`, padding `label` with `_` to 6 chars → `"R1_V710_N"`.
    - `fstmeta-rust` and `boreal-mojo-meta` ignore the 5th field (`K`/`D`) and keep 5 chars → `"R1_V710N    "`.
  - `rebuild_6d_std` (`fmt="2,6,1,0,D"`):
    - `fstpy-ref` returns `"R1_V710_N"` (unpadded, 9 chars; FST writer pads to 12 on disk).
    - `fstmeta-rust` and `boreal-mojo-meta` right-pad with spaces to 12 chars → `"R1_V710_N   "`.
    - `boreal-zap-py` defaults to `2,5,1,3` and pads with **spaces** instead of `_` → `"R1_V710 N"`.
  - `rebuild_5k_mem4` (`fmt="2,5,1,4,K"`, `member="0001"`):
    - `boreal-zap-py` uses `e[8:12]` / `mem[:wm]` incorrectly (`_rebuild_etiket` ignores `K`/`D` and slices `run_p`=`2`, `lab`=`5` with space pad, `mem`=`"000 "`!).
  - `rebuild_empty_run` / `rebuild_onechar_run` (`run=""` / `run="R"`):
    - `fstpy-ref`: `run=""` → `"__"`, `run="R"` → `"R"` (does NOT pad 1-char `run` with `_`, producing `"RTEST__N"`!).
    - `fstmeta-rust` & `boreal-mojo-meta`: pad `run` with `_` to `lr=2` → `"R_TEST__N   "`.
    - `boreal-zap-py`: pads with spaces → `"R TEST N   "`.
  - `rebuild_empty_impl` (`impl=""`):
    - `fstpy-ref`, `fstmeta-rust`, `boreal-mojo-meta` default invalid/empty `impl` to `"X"`.
    - `boreal-zap-py` leaves `impl` as `" "` → `"R1TEST    "`.
  - `rebuild_long_label_n` (`label="TOOLONG"`, `impl="N"`):
    - `fstpy-ref` **raises** (`LE PDSLABEL EST TROP LONG, LA LONGUEUR ACCEPTEE EST MAXIMUM 6!`).
    - `fstmeta-rust`, `boreal-mojo-meta`, `boreal-zap-py` silently truncate (`"R1TOOLONN   "` / `"R1TOOLON   "`).
- **Recommended Ruling:** Align `rebuild_etiket` across `fstmeta`, `mojo`, and `zap` to `fstpy.std_enc.create_encoded_standard_etiket` (`K`/`D` honor, `_` padding for `label` and empty `run`, default `impl="X"`, reject `impl != "X"` with `len(label) > 6`), and decide explicitly whether canonical output is unpadded (`"R1_V710_N"`) or 12-char space-padded (`"R1_V710_N   "`).

---

## 3. Typvar Parsing & Flag Application (`l4_parse_typvar`, `l4_apply_typvar_flags`)

### D17 — Operational Dictionary `typvar` Flags (`'!@'`, `'N@'`, `'?'` vs `' H'`)

- **Sources:**
  - `ops.variable_dictionary.yaml` (`typvar:` section, entries created `2022-12-20`):
    - `'!@'`: *"Masque du champ dont la variable est modifiée par son 'ETIKET'"* / *"Mask of field where the variable is modified by its 'ETIKET'"*
    - `'N@'`: *"Nombre de membres utilisés pour le calcul du champ"* / *"Number of members used to compute the associated field"*
    - `' H'`: *"Données manquantes"* / *"Missing data"* (no `'?'` entry in `ops.variable_dictionary.yaml`)
  - `cmdw-spooki/spooki`: `meteo_infos/ProductDefinitionSectionEnum.hpp:709,864,995` (`isMask(typeOfField)` returns `true` for `MASK` (`"@@"`) and `MASK_ENSEMBLE_EXTRA_INFO` (`"!@"`)); `meteo_infos/ProductDefinitionSectionBase.cpp:2233` (`parseTypvar2` checks `'H'` only, not `'?'`).
  - `spookipy/utils.py:1940-1946`: writes `mask_df["typvar"] = "!@"` (`nbits=1, datyp=2`) and `percent_mask_df["typvar"] = "N@"`; `spookipy/percentiletopercentage/percentiletopercentage.py:128,135` checks `typvar.isin(["@@", "!@"])`.
  - `fstpy/dataframe.py:201-220`: `parse_typvar` checks `typvar[0] == "@"` for `masks` (so `"!@"` gives `masked=True, masks=False`), treats `"N@"` as `masked=True`, and accepts both `'?'` and `'H'` for `missing_data`.
  - `fstmeta/src/dict.rs:104-119`: `typvar_flags` treats `"@@"` and `"!@"` as `masks`, `"N@"` as `masked`, and both `'?'` and `'H'` as `missing_data`.
  - `boreal-io/src/boreal/io/xarray/headers.py:21`, `boreal/io/fst/decode_headers.py:135-136`: `BITMAP_TYPVARS = {"@@", "!@"}` (`masks=True`).
- **Live Drift Evidence:**
  - `typvar_parse_bangat` (`"!@"`): `fstpy-ref` returns `masked=True, masks=False`; `fstmeta-rust` returns `masked=False, masks=True`.
- **Status (`PENDING` François Fortin confirmation):** Confirm with François Fortin:
  1. Whether `"!@"` is strictly a bitmap mask (`masks=True, masked=False`).
  2. Whether `"N@"` should be excluded from `masked` (`masked=False, masks=False`).
  3. Whether `'?'` is a legacy alias to keep alongside `'H'` for `missing_data`, or `'H'` only.

### D18 — `apply_typvar_flags` Multi-Flag `"M"` Reduction, Clear-on-Empty, and Mask Preservation

- **Sources:**
  - `fstpy/std_enc.py:231-267` (`modifiers_to_typvar2`)
  - `boreal-io/src/mojo/cmc_io_fst/xdf/meta_decode.mojo:213-272` (`apply_typvar_mod_flags`)
  - `boreal-io/src/boreal/io/zap/zap.py:80-101` (`_apply_flags`)
- **Live Drift Evidence:**
  - `typvar_apply_zap_filt` (`zapped=True, filtered=True`): `fstpy-ref` & `boreal-mojo-meta` → `"PM"`; `boreal-zap-py` → `"PF"` (no `"M"` reduction, just `if/elif`!).
  - `typvar_apply_zap_ens` (`zapped=True, ensemble_extra_info=True`): `fstpy-ref` → `"PM"` (counts `ensemble_extra_info` in `number_of_modifications`), `boreal-mojo-meta` → `"PZ"` (only counts `Z/F/I/U/B` in `n_mod`, only emits `"!"` when `n_mod == 0`), `boreal-zap-py` → `"P!"`.
  - `typvar_apply_clear_z` (`"PZ"` with all flags False): `fstpy-ref` & `boreal-mojo-meta` → `"P"` (clears flag); `boreal-zap-py` → `"PZ"` (keeps existing `c1`).
  - `typvar_apply_mask_zap` (`"@@"` with `zapped=True`): `fstpy-ref` & `boreal-mojo-meta` → `"@Z"` (overwrites mask `@`!); `boreal-zap-py` → `"@@"` (preserves `"@@"`/`"!@"`).
- **Recommended Ruling:** Reduce `>= 2` active flags (including `ensemble_extra_info`) to `"M"` per `fstpy.std_enc.modifiers_to_typvar2`; preserve `"@@"`/`"!@"` bitmap masks from being overwritten; fix `zap.py` `_apply_flags`.

---

## 4. Datyp Decoding & Letter Mapping (`l4_decode_datyp`, `l4_datyp_from_letter`)

### D19 — `fstpy.DATYP_DICT` Lacks `+64` Missing-Value Flag Decoding

- **Sources:** `fstpy/__init__.py:176-193` (`DATYP_DICT`), `fstpy/std_dec.py:104-112` vs `fstmeta/src/datyp.rs:54-69` (`decode_full`) & `boreal-io/src/mojo/cmc_io_fst/xdf/payload.mojo:132-146`.
- **Live Drift Evidence:**
  - All 14 base/compressed codes (`0..8, 129, 130, 132, 133, 134`) **AGREE** between `fstpy-ref` and `fstmeta-rust`.
  - `+64` codes (`65, 69, 193, 197, 198`): `fstpy-ref` raises `KeyError`, whereas `fstmeta-rust` decodes `missing_values=True` and strips bit `64` (`& !64`) to resolve `base` and `letter`.
- **Recommended Ruling:** Adopt `fstmeta::datyp::decode_full` semantics: extract `missing_values = (datyp & 64) != 0`, `compressed = (datyp & 128) != 0`, `base = datyp & 0x3F`, and look up `(datyp & !64)` in the canonical table; return `None`/`null` (or structured error) for unassigned codes (`-1, 9, 99, 128, 131, 256`).

### D20 — Broken `datyp` Letter Tables in `zap.py` and `meta_decode.mojo`

- **Sources:**
  - `fstpy/__init__.py:176-193` (`INV_DATYP_DICT`: `X=0, R=1, I=2, C=3, S=4, E=5, F=6, A=7, Z=8, r=129, i=130, s=132, e=133, f=134`)
  - `boreal-io/src/boreal/io/zap/zap.py:52-64` (`_parse_nbits_storage`)
  - `boreal-io/src/mojo/cmc_io_fst/xdf/meta_decode.mojo:555-588` (`parse_nbits_for_data_storage`)
- **Live Drift Evidence (Critical Data-Corruption Bugs):**
  - `datyp_let_upper_S`: `fstpy-ref=4`, `boreal-zap-py=3` (**wrong!**), `boreal-mojo-meta=4`
  - `datyp_let_upper_F`: `fstpy-ref=6`, `boreal-zap-py=134` (maps `F`→`f`!), `boreal-mojo-meta=6`
  - `datyp_let_upper_A`: `fstpy-ref=7`, `boreal-zap-py=6` (**wrong!**), `boreal-mojo-meta=3` (**wrong!**)
  - `datyp_let_upper_Z`: `fstpy-ref=8`, `boreal-zap-py=133` (**wrong!**), `boreal-mojo-meta=7` (**wrong!**)
  - `datyp_let_upper_C`: `fstpy-ref=3`, `boreal-zap-py=ERR`, `boreal-mojo-meta=ERR`
  - `datyp_let_lower_i/e/f/r/s`: `boreal-mojo-meta` maps lowercase `r/i/s/e/f` to **uncompressed** `1/2/4/5/6` instead of `129/130/132/133/134`; `boreal-zap-py` rejects `r` and `s`.
- **Recommended Ruling:** Replace both tables with the canonical `INV_DATYP_DICT` (`X=0, R=1, I=2, C=3, S=4, E=5, F=6, A=7, Z=8, r=129, i=130, s=132, e=133, f=134`).

---

## 5. Additional L4 Deduplication Findings (Code Inspection)

### D21 — Duplicated & Buggy Metadata Functions in `boreal/io/fst/meta_decode.py`

- `boreal/io/fst/meta_decode.py` duplicates:
  - `_stamp_to_datetime` (lines 118-137) instead of using `fst/dates.py` (fixed in MR !20).
  - `_follows_topography` (lines 109-114) and `_interval_str` (lines 140-157).
  - `surface` calculation in `to_full_dataframe` (lines 189-192): `level in (1.0, 0.0) and ip1_kind in (0, 4, None)` — completely disagrees with `fst/ip_decode.py::is_surface` (L3 D12).

---

## Adjudication Table

| ID | Summary | Locked / Proposed Ruling | Status |
| :--- | :--- | :--- | :--- |
| **D13** | Dual/divergent `parse_etiket` parsers (`fstmeta` legacy, `fst/meta_decode.py`, `meta_decode.mojo`) | Unify all onto `spooki`/`fstpy` (`get_parsed_etiket` / `parse_etiket_fstpy`); drop `fstmeta` legacy & `fst/meta_decode.py` slicer; fix `link_extended_etiket` | `LOCKED` |
| **D14** | `etiket` leading/trailing whitespace trimming before parsing | `.strip()` leading/trailing ASCII whitespace before parsing `etiket` | `LOCKED` |
| **D15** | Absent `run`/`impl`/`member` representation (`null` vs `""`) | Typed `None`/`null` (`Option<String>`) for absent optional fields; `""` for empty `label` | `LOCKED` |
| **D16** | `rebuild_etiket` (`K`/`D` honor, `run` padding, 12-char limit, overlong `label` error) | Max 12 chars (`FST_ETIKET_LEN=13` incl. NUL), unpadded logical output (L1 writer pads to 12), honor `K`/`D`, `_`-pad `label` & `run` (incl. 1-char `run` `"R"`→`"R_"`), default invalid/empty `impl`→`"X"`, reject `impl!="X"` & `len(label)>6` | `LOCKED` |
| **D17** | Operational YAML `typvar` flags (`'!@'`, `'N@'`, `'?'` vs `' H'`) | Confirmed by François Fortin (`VarCom/General#36, #73, #3`, `spookipy#125`, `spooki#220`, `fstpy#41, #51`): `!@` → `masks=true, masked=false`; `N@` → `masks=false, masked=false`; `H` only (`?` rejected 2022-05-18) | `LOCKED` |
| **D18** | `apply_typvar_flags`: `"M"` reduction, clear-on-empty, `"@@"`/`"!@"` mask preservation | Match `fstpy` `"M"` reduction (incl. `!`); preserve `"@@"`/`"!@"` masks; add `'R'` (`INCREMENT`) to `meta_decode.mojo` | `LOCKED` |
| **D19** | `datyp` `+64` / `+128` bitflag decoding (`fstpy` `KeyError` vs `librmn`) | `librmn` truth without `+128` subset restriction: all `base ∈ 0..8` (`X,R,I,C,S,E,F,A,Z`) with `& 64` missing & `& 128` compressed (lowercase); invalid if `< 0`, `> 255`, or `(datyp & 0x3F) > 8` | `LOCKED` |
| **D20** | Broken `datyp` letter tables in `zap.py` and `meta_decode.mojo` (`A/S/F/Z/r/i/s/e/f`) | Fix both to `librmn` `cdt` (`X=0..Z=8` uppercase, `+128` lowercase) | `LOCKED` |
| **D21** | `boreal/io/fst/meta_decode.py` duplicated dates/intervals/wrong `surface` | Deduplicate onto canonical `fst/dates.py`, `fst/ip_decode.py`, `xarray/meta_decode.py` | `LOCKED` |
