import FstSpec.Convip

namespace FstSpec.Dedup

/-!
Layer 7: Descriptor Deduplication (`>>`, `^^`, `^>`, `!!`, `!!SF`, `HY`) and Deleted-Record Non-Shadowing.

Locked decisions:
- D28: Geo descriptors (`>>`, `^^`, `^>`) dedup on `(nomvar, ni, nj, nk, ip1..3, grtyp, ig1..4, deetEff, npasEff)`
  where `(deetEff, npasEff) = (deet, npas)` if `deet != 0 && npas != 0` else `(0, 0)`, ignoring `etiket` and `dateo`.
- D29: Toctoc descriptors (`!!`, `!!SF`) dedup on `(nomvar, ni, nj, nk, ip1..3, grtyp, ig1..4)`.
- D30: `HY` retention follows `fstpy`/`spooki` (`shouldKeepHy` with `hybridToctocIg1`).
- D31: `dltf != 0` records are never inserted into dedup sets (never shadow live descriptors) and remain
  visible when `dropDeleted = false`.
-/

def geoDescNomvars : List String := [">>", "^^", "^>"]
def toctocDescNomvars : List String := ["!!", "!!SF"]
def hyNomvar : String := "HY"
def hybridToctocIg1 : List Int := [1003, 5001, 5002, 5003, 5004, 5005, 5100, 5999, 21001, 21002]
def metaAllNomvars : List String := [">>", "^^", "^>", "!!", "!!SF", "HY", "P0", "PT", "P0LS", "E1"]

structure DedupRecord where
  dltf : Int := 0
  nomvar : String := ""
  ni : Int := 0
  nj : Int := 0
  nk : Int := 0
  ip1 : Int := 0
  ip2 : Int := 0
  ip3 : Int := 0
  grtyp : String := " "
  ig1 : Int := 0
  ig2 : Int := 0
  ig3 : Int := 0
  ig4 : Int := 0
  deet : Int := 0
  npas : Int := 0
  etiket : String := ""
  dateo : Int := 0
  deriving Repr, BEq, DecidableEq

structure GeoKey where
  nomvar : String
  ni : Int
  nj : Int
  nk : Int
  ip1 : Int
  ip2 : Int
  ip3 : Int
  grtyp : String
  ig1 : Int
  ig2 : Int
  ig3 : Int
  ig4 : Int
  deetEff : Int
  npasEff : Int
  deriving Repr, BEq, DecidableEq

structure ToctocKey where
  nomvar : String
  ni : Int
  nj : Int
  nk : Int
  ip1 : Int
  ip2 : Int
  ip3 : Int
  grtyp : String
  ig1 : Int
  ig2 : Int
  ig3 : Int
  ig4 : Int
  deriving Repr, BEq, DecidableEq

def trimNomvar (s : String) : String :=
  FstSpec.Convip.trimSpaces s

def geoKey (r : DedupRecord) : GeoKey :=
  let (deetEff, npasEff) := if r.deet != 0 && r.npas != 0 then (r.deet, r.npas) else (0, 0)
  { nomvar := trimNomvar r.nomvar
    ni := r.ni, nj := r.nj, nk := r.nk
    ip1 := r.ip1, ip2 := r.ip2, ip3 := r.ip3
    grtyp := r.grtyp
    ig1 := r.ig1, ig2 := r.ig2, ig3 := r.ig3, ig4 := r.ig4
    deetEff := deetEff, npasEff := npasEff }

def toctocKey (r : DedupRecord) : ToctocKey :=
  { nomvar := trimNomvar r.nomvar
    ni := r.ni, nj := r.nj, nk := r.nk
    ip1 := r.ip1, ip2 := r.ip2, ip3 := r.ip3
    grtyp := r.grtyp
    ig1 := r.ig1, ig2 := r.ig2, ig3 := r.ig3, ig4 := r.ig4 }

structure KeptToctoc where
  ip1 : Int
  ip2 : Int
  isBangBang : Bool
  ig1 : Int
  deriving Repr, BEq, DecidableEq

def shouldKeepHy (dataRows : List (Int × Int × Int)) (keptLiveToctocs : List KeptToctoc) : Bool :=
  if dataRows.isEmpty then true
  else
    let hybridGrids := dataRows.filterMap fun (ip1, ig1, ig2) =>
      let (k, _) := FstSpec.Convip.decodeIp ip1
      if k == 5 then some (ig1, ig2) else none
    if hybridGrids.isEmpty then false
    else
      let covered := keptLiveToctocs.filterMap fun t =>
        if t.isBangBang && t.ig1 ∈ hybridToctocIg1 then some (t.ip1, t.ip2) else none
      hybridGrids.any fun g => !(g ∈ covered)

def dedupDescriptorIndices (rows : List DedupRecord) (applyHyRule dropDeleted : Bool) : List Nat :=
  let rec go (rest : List DedupRecord) (idx : Nat)
      (seenGeo : List GeoKey) (seenToctoc : List ToctocKey)
      (firstHy : Option Nat)
      (kept : List Nat) (keptToctocs : List KeptToctoc) (dataRows : List (Int × Int × Int)) :
      List Nat :=
    match rest with
    | [] =>
      match firstHy with
      | some hyIdx =>
        if applyHyRule && !shouldKeepHy dataRows keptToctocs then
          kept.filter (· != hyIdx)
        else kept
      | none => kept
    | r :: tl =>
      if r.dltf != 0 then
        let kept' := if dropDeleted then kept else kept ++ [idx]
        go tl (idx + 1) seenGeo seenToctoc firstHy kept' keptToctocs dataRows
      else
        let nv := trimNomvar r.nomvar
        if nv ∈ geoDescNomvars then
          let k := geoKey r
          if seenGeo.any (· == k) then
            go tl (idx + 1) seenGeo seenToctoc firstHy kept keptToctocs dataRows
          else
            go tl (idx + 1) (k :: seenGeo) seenToctoc firstHy (kept ++ [idx]) keptToctocs dataRows
        else if nv ∈ toctocDescNomvars then
          let k := toctocKey r
          if seenToctoc.any (· == k) then
            go tl (idx + 1) seenGeo seenToctoc firstHy kept keptToctocs dataRows
          else
            let kt : KeptToctoc := { ip1 := k.ip1, ip2 := k.ip2, isBangBang := (nv == "!!"), ig1 := k.ig1 }
            go tl (idx + 1) seenGeo (k :: seenToctoc) firstHy (kept ++ [idx]) (kt :: keptToctocs) dataRows
        else if nv == hyNomvar then
          match firstHy with
          | none => go tl (idx + 1) seenGeo seenToctoc (some idx) (kept ++ [idx]) keptToctocs dataRows
          | some _ => go tl (idx + 1) seenGeo seenToctoc firstHy kept keptToctocs dataRows
        else
          let dataRows' := if nv ∈ metaAllNomvars then dataRows else (r.ip1, r.ig1, r.ig2) :: dataRows
          go tl (idx + 1) seenGeo seenToctoc firstHy (kept ++ [idx]) keptToctocs dataRows'
  go rows 0 [] [] none [] [] []

end FstSpec.Dedup
