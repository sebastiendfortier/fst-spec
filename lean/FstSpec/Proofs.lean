import Std.Tactic.BVDecide
import FstSpec.Key72
import FstSpec.Dates
import FstSpec.Convip
import FstSpec.Meta
import FstSpec.Grid
import FstSpec.Vgrid
import FstSpec.Dedup
import FstSpec.Annotate

namespace FstSpec.Proofs

open FstSpec.Key72
open FstSpec.Dates
open FstSpec.Convip
open FstSpec.Meta

/-- L1: Bit-exact round-trip of all 24 fields across the 18 big-endian words (zero bitfield overlap). -/
theorem unpack_pack_words_roundtrip (k : RawKey72) :
    unpackWords (packWords k) = k := by
  cases k
  simp only [packWords, unpackWords, RawKey72.mk.injEq]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> bv_decide

/-- L1 (D4): Spaces at 6-bit word boundaries (index 4 and index 9) are preserved when followed by non-spaces. -/
theorem etiket_boundary_space_preserved :
    decodeEtiket
      (BitVec.ofNat 32 0x218A3900)  -- "ABCD "
      (BitVec.ofNat 32 0x259A7A00)  -- "EFGH "
      (BitVec.ofNat 32 0x00000000)  -- "  "
    = "ABCD EFGH" := by
  decide

/-- L2 (D5): Pre-2000 legacy `originDate` matches `librmn` truncating division (March 15 & Jan 1, 1995). -/
theorem legacy_1995_dates_match_librmn :
    originDate 31595000 3600 24 = 31495000 ∧
    originDate 10195000 3600 24 = 123194000 := by
  decide

/-- L2 (D6): Pre-1980 sub-hourly `tdate` is rejected by `isValidTd` and maps to `librmn` sentinel `101010101`. -/
theorem pre1980_subhour_is_dummy :
    trueToStamp (-60) 0 = 101010101 := by
  decide

/-- L3 (D10): Metadata nomvars in `metaExcludedNomvars` never produce an interval. -/
theorem buildInterval_excludes_meta (nv : String) (h : nv ∈ metaExcludedNomvars)
    (ip1 ip2 ip3 : Int) :
    buildInterval nv ip1 ip2 ip3 = none := by
  rcases (by simpa [metaExcludedNomvars] using h) with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    simp [buildInterval, trimSpaces, metaExcludedNomvars]

/-- L3 (D11): An invalid `ip3` (`kind < 0`) never fabricates an interval. -/
theorem buildInterval_rejects_invalid_ip3 (nv : String) (ip1 ip2 ip3 : Int)
    (hge : ip3 >= 32768)
    (hbad : (decodeIp ip3).1 < 0) :
    buildInterval nv ip1 ip2 ip3 = none := by
  simp only [buildInterval]
  split
  · rfl
  · simp [hbad]

/-- L4 (D14): Leading and trailing ASCII whitespace is stripped before etiket parsing. -/
theorem parseEtiket_strips_whitespace :
    parseEtiket " R1_V710_N   " = parseEtiket "R1_V710_N" := by
  decide

/-- L4 (D16): `rebuildEtiket` honors `K` vs `D`, `_`-pads 1-char `run`, stays unpadded, and rejects overlong non-`X` labels. -/
theorem rebuildEtiket_rules :
    (match rebuildEtiket "_V710" "R1" "N" "" "2,5,1,0,D" with | Except.ok s => s == "R1_V710_N" | Except.error _ => false) = true ∧
    (match rebuildEtiket "_V710" "R1" "N" "001" "2,5,1,3,K" with | Except.ok s => s == "R1_V710N001" | Except.error _ => false) = true ∧
    (match rebuildEtiket "TEST" "R" "N" "" "" with | Except.ok s => s == "R_TEST__N" | Except.error _ => false) = true ∧
    (rebuildEtiket "TOOLONG" "R1" "N" "" "").isOk = false := by
  decide

/-- L4 (D18): `applyTypvarFlags` preserves `"@@"` and `"!@"` bitmap masks under all 7 modifier flags. -/
theorem applyTypvarFlags_preserves_masks (z f i u b e m : Bool) :
    applyTypvarFlags "@@" z f i u b e m = "@@" ∧
    applyTypvarFlags "!@" z f i u b e m = "!@" := by
  have h1 : trimAsciiWs "@@" = "@@" := by decide
  have h2 : trimAsciiWs "!@" = "!@" := by decide
  simp [applyTypvarFlags, h1, h2]

/-- L4 (D19/D20): Every valid `datyp` code in `0..8` and `128..136` round-trips through `decodeDatyp` and `datypFromLetter`. -/
theorem decodeDatyp_fromLetter_roundtrip :
    ([0, 1, 2, 3, 4, 5, 6, 7, 8, 128, 129, 130, 131, 132, 133, 134, 135, 136] : List Int).all
      (fun d => match decodeDatyp d with
        | some info =>
          match info.letter.toList with
          | [ch] => datypFromLetter ch == some d
          | _ => false
        | none => false) = true := by
  decide

/-- L4 (D19): `+64` missing-value bit and out-of-range codes match `librmn` `cdt[d & 0x3f]`. -/
theorem decodeDatyp_missing_and_invalid :
    (decodeDatyp 65).map (fun i => (i.letter, i.base, i.compressed, i.missingValues)) = some ("R", 1, false, true) ∧
    (decodeDatyp 192).map (fun i => (i.letter, i.base, i.compressed, i.missingValues)) = some ("x", 0, true, true) ∧
    decodeDatyp (-1) = none ∧
    decodeDatyp 9 = none ∧
    decodeDatyp 256 = none := by
  decide

/-- L5 (D23): `cigaxg` for `'E'` identity `(900, 0, 43200, 43200)` unpacks integer grid tags `(3600, 10800, 0, 10800)`. -/
theorem cigaxg_e_identity_ints :
    FstSpec.Grid.unpackEgridInts 900 0 43200 43200 = (3600, 10800, 0, 10800) := by
  decide

/-- L5 (D23): For `'A'`, `'B'`, `'G'`, `cigaxg` returns `some` with `xg3 = 0` and `xg4 = 0`. -/
theorem cigaxg_abg_zero_tail (g : Char) (hg : g = 'A' ∨ g = 'B' ∨ g = 'G') (ig1 ig2 ig3 ig4 : Int) :
    ∃ xg1 xg2, FstSpec.Grid.cigaxg g ig1 ig2 ig3 ig4 = some (xg1, xg2, FstSpec.Grid.f32 0.0, FstSpec.Grid.f32 0.0) := by
  rcases hg with rfl | rfl | rfl <;> exact ⟨_, _, rfl⟩

/-- L5 (D24): Whenever `hashTileSliceBounds` succeeds, the slice lengths equal `tileNi` and `tileNj`. -/
theorem hashTileSliceBounds_len (pni pnj tni tnj ig3 ig4 : Int) (i0 i1 j0 j1 : Nat)
    (h : FstSpec.Grid.hashTileSliceBounds pni pnj tni tnj ig3 ig4 = some ((i0, i1), (j0, j1))) :
    i1 - i0 = tni.toNat ∧ j1 - j0 = tnj.toNat := by
  unfold FstSpec.Grid.hashTileSliceBounds at h
  split at h
  · contradiction
  · simp only [] at h
    split at h
    · injection h with h1
      have hi : (i0, i1) = ((ig3 - 1).toNat, (ig3 - 1).toNat + tni.toNat) :=
        (congrArg Prod.fst h1).symm
      have hj : (j0, j1) = ((ig4 - 1).toNat, (ig4 - 1).toNat + tnj.toNat) :=
        (congrArg Prod.snd h1).symm
      cases hi; cases hj
      omega
    · contradiction

/-- L5 (D24): `tictacMatches` for `'Z'` is reflexive on `(ip1, ip2, ip3)`. -/
theorem tictacMatches_z_reflexive (ip1 ip2 ip3 : Int) :
    FstSpec.Grid.tictacMatches 'Z' ip1 ip2 ip3 ip1 ip2 ip3 = true := by
  simp [FstSpec.Grid.tictacMatches]

/-- L4 (D17): Locked typvar flags for `!@`, `@@`, `N@`, `P@`, `PH`, `P?`. -/
theorem parseTypvar_d17_locked :
    (let f := parseTypvar "!@"; f.masks = true ∧ f.masked = false) ∧
    (let f := parseTypvar "@@"; f.masks = true ∧ f.masked = false) ∧
    (let f := parseTypvar "N@"; f.masks = false ∧ f.masked = false) ∧
    (let f := parseTypvar "P@"; f.masks = false ∧ f.masked = true) ∧
    (parseTypvar "PH").missingData = true ∧
    (parseTypvar "P?").missingData = false := by
  decide

/-- L3A: `buildIntervalStrict` returns `none` for all old-style `ip3 < 32768`. -/
theorem buildIntervalStrict_old_ip3_none (nomvar : String) (ip1 ip2 ip3 : Int) (h : ip3 < 32768) :
    FstSpec.Convip.buildIntervalStrict nomvar ip1 ip2 ip3 = none := by
  unfold FstSpec.Convip.buildIntervalStrict
  simp [h]

/-- L3B: `buildIntervalLegacy` returns `none` when old-style `ip2 == ip3`. -/
theorem buildIntervalLegacy_eq_none (nomvar : String) (nature : FstSpec.Convip.VarNature) (ip1 ip : Int)
    (h : ip < 32768) :
    FstSpec.Convip.buildIntervalLegacy nomvar nature ip1 ip ip = none := by
  unfold FstSpec.Convip.buildIntervalLegacy
  have hnot : ¬(ip ≥ 32768) := by omega
  simp [hnot, h]

/-- L3B: Old-style `ip2 = 48, ip3 = 0` is `[0, 48]` for `.accumulated` (`PR`) and `none` for `.instantaneous` (`HR`). -/
theorem buildIntervalLegacy_accum_zero :
    (FstSpec.Convip.buildIntervalLegacy "PR" .accumulated 0 48 0).map (fun iv => (iv.ip, iv.low, iv.high, iv.kind)) =
      some ("ip2", 0.0, 48.0, 10) ∧
    FstSpec.Convip.buildIntervalLegacy "HR" .instantaneous 12000 48 0 = none := by
  decide

/-- L6 (D26): Standard `vcodeFromKindVersion` values for `1001..21002`. -/
theorem vcodeFromKindVersion_standard :
    FstSpec.Vgrid.vcodeFromKindVersion 1 1 = 1001 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 1 2 = 1002 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 2 1 = 2001 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 4 1 = 4001 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 5 1 = 5001 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 5 2 = 5002 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 5 5 = 5005 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 5 100 = 5100 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 21 1 = 21001 ∧
    FstSpec.Vgrid.vcodeFromKindVersion 21 2 = 21002 := by
  decide

/-- L6 (D26): `vcodeFromKindVersion` is invertible for `0 ≤ version < 1000`. -/
theorem vcodeFromKindVersion_div_mod (kind version : Int) (hv0 : 0 ≤ version) (hv1 : version < 1000) :
    FstSpec.Vgrid.vcodeFromKindVersion kind version / 1000 = kind ∧
    FstSpec.Vgrid.vcodeFromKindVersion kind version % 1000 = version := by
  unfold FstSpec.Vgrid.vcodeFromKindVersion
  omega

/-- L6 (D26): Surface-force predicates require exact `kind` (5 for pressure, 21 for height). -/
theorem isSurfaceForce_locked :
    FstSpec.Vgrid.isSurfaceForcePressure 1.0 5 = true ∧
    FstSpec.Vgrid.isSurfaceForcePressure 1.0 2 = false ∧
    FstSpec.Vgrid.isSurfaceForceHeight 0.0 21 = true ∧
    FstSpec.Vgrid.isSurfaceForceHeight 0.0 5 = false := by
  decide

/-- L7 (D28): `geoKey` ignores `etiket` and `dateo`. -/
theorem geoKey_ignores_etiket_dateo (r : FstSpec.Dedup.DedupRecord) (et : String) (d : Int) :
    FstSpec.Dedup.geoKey { r with etiket := et, dateo := d } = FstSpec.Dedup.geoKey r := by
  simp [FstSpec.Dedup.geoKey]

/-- L7 (D28): `geoKey` normalizes `(deetEff, npasEff)` to `(0, 0)` when `deet = 0` or `npas = 0`. -/
theorem geoKey_normalizes_zero_deet (r : FstSpec.Dedup.DedupRecord) :
    (FstSpec.Dedup.geoKey { r with deet := 0 }).deetEff = 0 ∧
    (FstSpec.Dedup.geoKey { r with deet := 0 }).npasEff = 0 := by
  simp [FstSpec.Dedup.geoKey]

/-- L7 (D31): Deleted `>>` (`dltf = 1`) never shadows a live `>>` (`dltf = 0`). -/
theorem dedup_deleted_does_not_shadow_live :
    let del : FstSpec.Dedup.DedupRecord := { dltf := 1, nomvar := ">>", ni := 10, nj := 1, nk := 1, grtyp := "E", ig1 := 900, ig3 := 43200, ig4 := 43200 }
    let live : FstSpec.Dedup.DedupRecord := { del with dltf := 0 }
    FstSpec.Dedup.dedupDescriptorIndices [del, live] true false = [0, 1] ∧
    FstSpec.Dedup.dedupDescriptorIndices [del, live] true true = [1] := by
  decide

/-- L3: `levelSortOrderAscending` and `levelFollowsTopography` match `fstpy`. -/
theorem levelSortOrder_and_topography :
    FstSpec.Convip.levelSortOrderAscending 0 = true ∧
    FstSpec.Convip.levelSortOrderAscending 2 = false ∧
    FstSpec.Convip.levelSortOrderAscending 21 = true ∧
    FstSpec.Convip.levelFollowsTopography 1 = true ∧
    FstSpec.Convip.levelFollowsTopography 4 = true ∧
    FstSpec.Convip.levelFollowsTopography 5 = true ∧
    FstSpec.Convip.levelFollowsTopography 2 = false := by
  decide

/-- L4 (D17/D18): `reduceFlagValues` precedence for `!@`, `@@`, `P@`, `PH`, and multi-mod `PM`. -/
theorem reduceFlagValues_locked :
    FstSpec.Meta.reduceFlagValues "P" { masks := true, ensembleExtraInfo := true } = "!@" ∧
    FstSpec.Meta.reduceFlagValues "P" { masks := true } = "@@" ∧
    FstSpec.Meta.reduceFlagValues "P" { masked := true } = "P@" ∧
    FstSpec.Meta.reduceFlagValues "P" { missingData := true } = "PH" ∧
    FstSpec.Meta.reduceFlagValues "P" { zapped := true, filtered := true } = "PM" := by
  decide

/-- L4 (D32): `J8` `ip1 = 1199` resolves `processing.ip1_1199`. -/
theorem annotate_j8_processing_ip1 :
    FstSpec.Annotate.resolveProcessingKey 1199 0 ["ip1_1199", "ip1_1198"] = some "ip1_1199" := by
  decide

/-- L4 (D33): Ordinal formatting rules for `{x}th`. -/
theorem annotate_ordinal_rules :
    FstSpec.Annotate.ordinal "1" = "1st" ∧
    FstSpec.Annotate.ordinal "2" = "2nd" ∧
    FstSpec.Annotate.ordinal "3" = "3rd" ∧
    FstSpec.Annotate.ordinal "11" = "11th" ∧
    FstSpec.Annotate.ordinal "21" = "21st" ∧
    FstSpec.Annotate.ordinal "90" = "90th" := by
  decide

/-- L4 (D33): `GE` overrides unit to `%`, `C`/`MEAN` keep base unit, and non-ensemble `P` is not enriched. -/
theorem annotate_ge_overrides_unit_and_c_keeps_unit :
    FstSpec.Annotate.annotateRecord "P!" "E1GE0.01XALL" (some "Temp") (some "degC") (some "°C") =
      (some "Temp: Percentage of members greater than or Equal to 0.01", some "%") ∧
    FstSpec.Annotate.annotateRecord "P!" "E1C90___XALL" (some "Temp") (some "degC") (some "°C") =
      (some "Temp: 90th Centile", some "degC") ∧
    FstSpec.Annotate.annotateRecord "P!" "E1MEAN__XALL" (some "Temp") (some "degC") (some "°C") =
      (some "Temp: Mean of ensemble members", some "degC") ∧
    FstSpec.Annotate.annotateRecord "P " "__0A19MAX   " (some "Temp") (some "degC") (some "°C") =
      (some "Temp", some "degC") := by
  decide

end FstSpec.Proofs
