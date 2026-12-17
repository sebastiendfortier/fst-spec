import FstSpec.Convip
import FstSpec.Meta

namespace FstSpec.Annotate

/-!
OpDict & Ensemble Stats Annotation (`ops.variable_dictionary.yaml`, D32–D33).

- D32: `processing.ip1_<n>` / `ip3_<n>` lookup prefers decoded `ip1`/`ip3` integer value,
  falling back to raw `ip1`/`ip3`.
- D33: Ensemble stat enrichment (`stats_mappings`: `C`, `GE`, `LE`, `MEAN`, `POCC`, `SSTD`)
  is gated by `isEnsembleStatCandidate` (`typvar` `!` or `etiket` `ensemble_member == "ALL"`).
  CF/UDUNITS unit (`udunits2.value` > `symbol`) is overridden iff `stat.units.symbol != "nil"`.
-/

structure StatMapping where
  key : String
  statistic : String
  unitSymbol : Option String
  unitUdunits2 : Option String
  deriving Repr, BEq, DecidableEq

/-- Canonical `stats_mappings` from `ops.variable_dictionary.yaml`. -/
def defaultStatsMappings : List StatMapping :=
  [ { key := "MEAN", statistic := "Mean of ensemble members", unitSymbol := some "nil", unitUdunits2 := some "1" }
  , { key := "POCC", statistic := "Probability of occurence", unitSymbol := some "%", unitUdunits2 := some "%" }
  , { key := "SSTD", statistic := "Standard Deviation (Sample)", unitSymbol := some "nil", unitUdunits2 := some "1" }
  , { key := "GE", statistic := "Percentage of members greater than or Equal to {x}", unitSymbol := some "%", unitUdunits2 := some "%" }
  , { key := "LE", statistic := "Percentage of members less than or Equal to {x}", unitSymbol := some "%", unitUdunits2 := some "%" }
  , { key := "C", statistic := "{x}th Centile", unitSymbol := some "nil", unitUdunits2 := some "1" } ]

def nonEmptyOpt (o : Option String) : Option String :=
  match o with
  | some s => if s.isEmpty then none else some s
  | none => none

/-- Prefer `udunits2.value` when non-empty, else fall back to `symbol`. -/
def resolveCfUnit (udunits2 symbol : Option String) : Option String :=
  match nonEmptyOpt udunits2 with
  | some u => some u
  | none => nonEmptyOpt symbol

private def decodedIntIp (ip : Int) : Option Int :=
  if ip >= 32768 then
    let (_, v) := FstSpec.Convip.decodeIp ip
    if v == FstSpec.Convip.MISSING then none
    else
      let r := v.round
      if (v - r).abs < 1.0e-6 then
        if r >= 0.0 then some (Int.ofNat r.toUInt64.toNat)
        else some (-Int.ofNat (-r).toUInt64.toNat)
      else none
  else some ip

/-- D32: Resolve `processing.ip1_<n>` / `ip3_<n>` key in `availKeys` (decoded value first, then raw). -/
def resolveProcessingKey (ip1 ip3 : Int) (availKeys : List String) : Option String :=
  let candIp1 :=
    (match decodedIntIp ip1 with | some d => [s!"ip1_{d}"] | none => []) ++ [s!"ip1_{ip1}"]
  let candIp3 :=
    (match decodedIntIp ip3 with | some d => [s!"ip3_{d}"] | none => []) ++ [s!"ip3_{ip3}"]
  (candIp1 ++ candIp3).find? (fun k => availKeys.any (· == k))

/-- D33: True when `typvar` carries `!` or `etiket` has `ensemble_member == "ALL"`. -/
def isEnsembleStatCandidate (typvar etiket : String) : Bool :=
  let tf := FstSpec.Meta.parseTypvar typvar
  let pe := FstSpec.Meta.parseEtiket etiket ""
  tf.ensembleExtraInfo || pe.ensembleMember == some "ALL"

private def isAsciiDigit (c : Char) : Bool :=
  '0' <= c && c <= '9'

private def parseNatStr? (s : String) : Option Nat :=
  let cs := s.toList
  if cs.isEmpty || !cs.all isAsciiDigit then none
  else some (cs.foldl (fun acc c => acc * 10 + (c.toNat - '0'.toNat)) 0)

def ordinal (x : String) : String :=
  match parseNatStr? x with
  | none => s!"{x}th"
  | some n =>
    if 10 <= n % 100 && n % 100 <= 13 then s!"{x}th"
    else
      match n % 10 with
      | 1 => s!"{x}st"
      | 2 => s!"{x}nd"
      | 3 => s!"{x}rd"
      | _ => s!"{x}th"

private def stripPrefixChars : List Char → List Char → Option (List Char)
  | [], rest => some rest
  | p :: ps, c :: cs => if p == c then stripPrefixChars ps cs else none
  | _, [] => none

private def replacePatFuel : Nat → List Char → List Char → List Char → List Char
  | 0, s, _, _ => s
  | _, [], _, _ => []
  | fuel + 1, c :: tl, pat, rep =>
    match stripPrefixChars pat (c :: tl) with
    | some rest => rep ++ replacePatFuel fuel rest pat rep
    | none => c :: replacePatFuel fuel tl pat rep

def renderStatTemplate (tmpl x : String) : String :=
  let s1 := replacePatFuel tmpl.toList.length tmpl.toList "{x}th".toList (ordinal x).toList
  let s2 := replacePatFuel s1.length s1 "{x}".toList x.toList
  String.ofList s2

private def parseStatNumberPrefix (cs : List Char) : Option String :=
  let intPart := cs.takeWhile isAsciiDigit
  if intPart.isEmpty then none
  else
    let rest := cs.drop intPart.length
    match rest with
    | '.' :: tl =>
      let fracPart := tl.takeWhile isAsciiDigit
      if fracPart.isEmpty then
        if rest.isEmpty then some (String.ofList intPart) else none
      else if (tl.drop fracPart.length).isEmpty then
        some (String.ofList (intPart ++ ['.'] ++ fracPart))
      else none
    | [] => some (String.ofList intPart)
    | _ => none

/-- Match a parsed `etiket` `label` against `stats_mappings` (stripping trailing `_` padding). -/
def matchStatLabel (label : String) (mappings : List StatMapping) : Option (StatMapping × String) :=
  let lab := (label.toList.reverse.dropWhile (· == '_')).reverse
  let rec go : List StatMapping → Option (StatMapping × String)
    | [] => none
    | m :: tl =>
      let k := m.key.toList
      if lab == k then some (m, "")
      else if lab.take k.length == k then
        match parseStatNumberPrefix (lab.drop k.length) with
        | some x => some (m, x)
        | none => go tl
      else go tl
  go mappings

/-- Annotate description and CF/UDUNITS unit for a record using OpDict + `stats_mappings`. -/
def annotateRecord (typvar etiket : String) (baseDesc baseUdunits2 baseSymbol : Option String)
    (mappings : List StatMapping := defaultStatsMappings) : Option String × Option String :=
  let baseUnit := resolveCfUnit baseUdunits2 baseSymbol
  if !isEnsembleStatCandidate typvar etiket then
    (baseDesc, baseUnit)
  else
    let label := (FstSpec.Meta.parseEtiket etiket "").label
    match matchStatLabel label mappings with
    | none => (baseDesc, baseUnit)
    | some (m, x) =>
      let statText := renderStatTemplate m.statistic x
      let desc' :=
        match nonEmptyOpt baseDesc with
        | none => some statText
        | some d => some s!"{d}: {statText}"
      let unit' :=
        match m.unitSymbol with
        | some s =>
          if s.isEmpty || s == "nil" then baseUnit
          else resolveCfUnit m.unitUdunits2 m.unitSymbol
        | none => baseUnit
      (desc', unit')

end FstSpec.Annotate
