# Live L4 Extended Metadata Differential Audit Results

Adapters: `lean4-oracle`, `librmn-ref`, `fstpy-ref`, `fstmeta-rust`, `boreal-fst-py`, `boreal-xarray-py`, `boreal-zap-py`, `boreal-mojo`, `boreal-mojo-meta`.

## L4: Extended Metadata (Etiket, Typvar, Datyp)

| Vector ID | Op | Status | Active Impls | Diffs / Notes |
| :--- | :--- | :--- | :--- | :--- |
| `etiket_cmc_5_no_ens` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,5,1,0,D |
| `etiket_cmc_5_num3` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,5,1,3,D |
| `etiket_cmc_5_num4` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,5,1,4,K |
| `etiket_cmc_5_let3` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,5,1,3,K |
| `etiket_cmc_5_let4` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,5,1,4,K |
| `etiket_spooki_6_no_ens` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,6,1,0,D |
| `etiket_spooki_6_num3` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,6,1,3,D |
| `etiket_spooki_6_all` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,6,1,3,D (ALL) |
| `etiket_run_only` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,0,0,0,K |
| `etiket_spooki_6_iic` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | 2,6,1,3,D (IIC) |
| `etiket_ambig_np001` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | char[7]=N, char[8]=P, digits -> 2,6,1,3,D |
| `etiket_ambig_npall` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | char[7]=N, [8:12]=PALL -> fstpy matches 2,5,1,4,K before 2,6,1,3,D |
| `etiket_ambig_5_all` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | len 11, char[7]=N, [8:11]=ALL -> 2,5,1,3,K |
| `etiket_ambig_nx` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | len 9, char[7]=N, char[8]=X -> 2,6,1,0,D |
| `etiket_underscore_run` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | underscores in run, 2,5,1,0,D |
| `etiket_fmt_explicit_5k` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta |  |
| `etiket_fmt_explicit_6d` | `l4_parse_etiket` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | `ensemble_member`: lean4-oracle=None, fstpy-ref='', fstmeta-rust=None, boreal-fst-py=None, boreal-xarray-py=None, boreal-mojo-meta=None |
| `etiket_fmt_custom_3412` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta |  |
| `etiket_fmt_short_raw` | `l4_parse_etiket` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | `ensemble_member`: lean4-oracle=None, fstpy-ref='', fstmeta-rust=None, boreal-fst-py=None, boreal-xarray-py=None, boreal-mojo-meta=None; `implementation`: lean4-oracle=None, fstpy-ref='', fstmeta-rust=None, boreal-fst-py=None, boreal-xarray-py=None, boreal-mojo-meta=None |
| `etiket_empty` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta |  |
| `etiket_one_char` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta |  |
| `etiket_custom_len8` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | char[7]=M not NPX -> 2,6,0,0,D |
| `etiket_trailing_space` | `l4_parse_etiket` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | `etiket_format`: lean4-oracle='2,6,1,0,D', fstpy-ref='2,10,0,0,D', fstmeta-rust='2,6,1,0,D', boreal-fst-py='2,6,1,0,D', boreal-xarray-py='2,6,1,0,D', boreal-mojo-meta='2,6,1,0,D'; `implementation`: lean4-oracle='N', fstpy-ref=None, fstmeta-rust='N', boreal-fst-py='N', boreal-xarray-py='N', boreal-mojo-meta='N'; `label`: lean4-oracle='_V710_', fstpy-ref='_V710_N   ', fstmeta-rust='_V710_', boreal-fst-py='_V710_', boreal-xarray-py='_V710_', boreal-mojo-meta='_V710_' |
| `etiket_leading_space` | `l4_parse_etiket` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta | `etiket_format`: lean4-oracle='2,6,1,0,D', fstpy-ref='2,8,0,0,D', fstmeta-rust='2,6,1,0,D', boreal-fst-py='2,6,1,0,D', boreal-xarray-py='2,6,1,0,D', boreal-mojo-meta='2,6,1,0,D'; `implementation`: lean4-oracle='N', fstpy-ref=None, fstmeta-rust='N', boreal-fst-py='N', boreal-xarray-py='N', boreal-mojo-meta='N'; `label`: lean4-oracle='_V710_', fstpy-ref='1_V710_N', fstmeta-rust='_V710_', boreal-fst-py='_V710_', boreal-xarray-py='_V710_', boreal-mojo-meta='_V710_'; `run`: lean4-oracle='R1', fstpy-ref=' R', fstmeta-rust='R1', boreal-fst-py='R1', boreal-xarray-py='R1', boreal-mojo-meta='R1' |
| `etiket_internal_spaces` | `l4_parse_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-fst-py, boreal-xarray-py, boreal-mojo-meta |  |
| `rebuild_6d_std` | `l4_rebuild_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `rebuild_5d_discard` | `l4_rebuild_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `rebuild_5k_keep` | `l4_rebuild_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `rebuild_5k_mem4` | `l4_rebuild_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `rebuild_empty_run` | `l4_rebuild_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `rebuild_onechar_run` | `l4_rebuild_etiket` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta | `etiket`: lean4-oracle='R_TEST__N', fstpy-ref='RTEST__N', fstmeta-rust='R_TEST__N', boreal-zap-py='R_TEST__N', boreal-mojo-meta='R_TEST__N' |
| `rebuild_empty_impl` | `l4_rebuild_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `rebuild_long_label_n` | `l4_rebuild_etiket` | **ERROR** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta | lean4-oracle: LE PDSLABEL EST TROP LONG, LA LONGUEUR ACCEPTEE EST MAXIMUM 6! - 'TOOLONG'; fstpy-ref: Exception: LE PDSLABEL EST TROP LONG, LA LONGUEUR ACCEPTEE EST MAXIMUM 6! - 'TOOLONG'; fstmeta-rust: LE PDSLABEL EST TROP LONG, LA LONGUEUR ACCEPTEE EST MAXIMUM 6! - 'TOOLONG'; boreal-zap-py: ValueError: LE PDSLABEL EST TROP LONG, LA LONGUEUR ACCEPTEE EST MAXIMUM 6! - 'TOOLONG'; boreal-mojo-meta: LE PDSLABEL EST TROP LONG, LA LONGUEUR ACCEPTEE EST MAXIMUM 6! - 'TOOLONG' |
| `rebuild_long_label_x` | `l4_rebuild_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `rebuild_6d_all` | `l4_rebuild_etiket` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `typvar_parse_p` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_p_space` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_empty` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_pz` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_pf` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_pi` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_pu` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_pb` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_pm` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_p_qmark` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_ph` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_p_bang` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_p_at` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_atat` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_parse_bangat` | `l4_parse_typvar` | **DRIFT** | fstpy-ref, fstmeta-rust | `masked`: fstpy-ref=True, fstmeta-rust=False; `masks`: fstpy-ref=False, fstmeta-rust=True |
| `typvar_parse_px` | `l4_parse_typvar` | **AGREE** | fstpy-ref, fstmeta-rust |  |
| `typvar_apply_zapped` | `l4_apply_typvar_flags` | **AGREE** | lean4-oracle, fstpy-ref, boreal-zap-py, boreal-mojo-meta |  |
| `typvar_apply_filtered` | `l4_apply_typvar_flags` | **AGREE** | lean4-oracle, fstpy-ref, boreal-zap-py, boreal-mojo-meta |  |
| `typvar_apply_ensemble` | `l4_apply_typvar_flags` | **AGREE** | lean4-oracle, fstpy-ref, boreal-zap-py, boreal-mojo-meta |  |
| `typvar_apply_zap_filt` | `l4_apply_typvar_flags` | **AGREE** | lean4-oracle, fstpy-ref, boreal-zap-py, boreal-mojo-meta |  |
| `typvar_apply_zap_ens` | `l4_apply_typvar_flags` | **AGREE** | lean4-oracle, fstpy-ref, boreal-zap-py, boreal-mojo-meta |  |
| `typvar_apply_all` | `l4_apply_typvar_flags` | **AGREE** | lean4-oracle, fstpy-ref, boreal-zap-py, boreal-mojo-meta |  |
| `typvar_apply_clear_z` | `l4_apply_typvar_flags` | **AGREE** | lean4-oracle, fstpy-ref, boreal-zap-py, boreal-mojo-meta |  |
| `typvar_apply_mask_zap` | `l4_apply_typvar_flags` | **DRIFT** | lean4-oracle, fstpy-ref, boreal-zap-py, boreal-mojo-meta | `typvar`: lean4-oracle='@@', fstpy-ref='@Z', boreal-zap-py='@@', boreal-mojo-meta='@@' |
| `datyp_dec_0` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_1` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_2` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_3` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_4` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_5` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_6` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_7` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_8` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_128` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 128); fstmeta-rust: OK |
| `datyp_dec_129` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_130` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_131` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 131); fstmeta-rust: OK |
| `datyp_dec_132` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_133` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_134` | `l4_decode_datyp` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust |  |
| `datyp_dec_135` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 135); fstmeta-rust: OK |
| `datyp_dec_136` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 136); fstmeta-rust: OK |
| `datyp_dec_65` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 65); fstmeta-rust: OK |
| `datyp_dec_69` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 69); fstmeta-rust: OK |
| `datyp_dec_192` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 192); fstmeta-rust: OK |
| `datyp_dec_193` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 193); fstmeta-rust: OK |
| `datyp_dec_197` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 197); fstmeta-rust: OK |
| `datyp_dec_198` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 198); fstmeta-rust: OK |
| `datyp_dec_neg1` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: -1); fstmeta-rust: OK |
| `datyp_dec_9` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 9); fstmeta-rust: OK |
| `datyp_dec_99` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 99); fstmeta-rust: OK |
| `datyp_dec_256` | `l4_decode_datyp` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 256); fstmeta-rust: OK |
| `datyp_let_upper_X` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_upper_R` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_upper_I` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_upper_C` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_upper_S` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_upper_E` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_upper_F` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_upper_A` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_upper_Z` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_lower_x` | `l4_datyp_from_letter` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 'x'); fstmeta-rust: OK; boreal-zap-py: OK; boreal-mojo-meta: OK |
| `datyp_let_lower_r` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_lower_i` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_lower_c` | `l4_datyp_from_letter` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 'c'); fstmeta-rust: OK; boreal-zap-py: OK; boreal-mojo-meta: OK |
| `datyp_let_lower_s` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_lower_e` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_lower_f` | `l4_datyp_from_letter` | **AGREE** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta |  |
| `datyp_let_lower_a` | `l4_datyp_from_letter` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 'a'); fstmeta-rust: OK; boreal-zap-py: OK; boreal-mojo-meta: OK |
| `datyp_let_lower_z` | `l4_datyp_from_letter` | **DRIFT** | lean4-oracle, fstpy-ref, fstmeta-rust, boreal-zap-py, boreal-mojo-meta | lean4-oracle: OK; fstpy-ref: ERR(KeyError: 'z'); fstmeta-rust: OK; boreal-zap-py: OK; boreal-mojo-meta: OK |

## Summary

- **AGREE**: 79
- **DRIFT**: 25
- **SINGLE** (only 1 active adapter): 0
- **ERROR**: 1
- **`lean4-oracle` vs `librmn-ref` parity**: 0 checked, **0 drift(s)**
- **Locked L4 spec parity** (`lean4-oracle` + `fstmeta-rust` + `boreal-*`): 89 checked, **0 drift(s)**
