import Lean.Data.Json
import FstSpec.Key72
import FstSpec.Dates
import FstSpec.Convip
import FstSpec.Meta
import FstSpec.Grid
import FstSpec.Vgrid
import FstSpec.Dedup
import FstSpec.Annotate

open Lean (Json ToJson toJson)

private def hexDigit? (c : Char) : Option UInt8 :=
  if '0' <= c && c <= '9' then some (UInt8.ofNat (c.toNat - '0'.toNat))
  else if 'a' <= c && c <= 'f' then some (UInt8.ofNat (c.toNat - 'a'.toNat + 10))
  else if 'A' <= c && c <= 'F' then some (UInt8.ofNat (c.toNat - 'A'.toNat + 10))
  else none

private def parseHexBytes (s : String) : Except String ByteArray := do
  let cs := s.toList
  if cs.length % 2 != 0 then
    throw s!"odd hex length {cs.length}"
  let mut out := ByteArray.emptyWithCapacity (cs.length / 2)
  let rec go (rest : List Char) (acc : ByteArray) : Except String ByteArray :=
    match rest with
    | [] => Except.ok acc
    | c1 :: c2 :: tl =>
      match hexDigit? c1, hexDigit? c2 with
      | some d1, some d2 => go tl (acc.push ((d1 <<< 4) ||| d2))
      | _, _ => Except.error "invalid hex digit"
    | _ => Except.error "odd hex length"
  go cs out

private def getStr (j : Json) (k : String) : Except String String :=
  match j.getObjVal? k with
  | Except.ok (Json.str s) => Except.ok s
  | _ => Except.error s!"missing or non-string field '{k}'"

private def getInt (j : Json) (k : String) : Except String Int :=
  match j.getObjVal? k with
  | Except.ok (Json.num n) =>
    if n.exponent == 0 then Except.ok n.mantissa
    else Except.error s!"non-integer field '{k}'"
  | _ => Except.error s!"missing or non-int field '{k}'"

private def getFloat (j : Json) (k : String) : Except String Float :=
  match j.getObjVal? k with
  | Except.ok (Json.num n) => Except.ok n.toFloat
  | _ => Except.error s!"missing or non-number field '{k}'"

private def getStrDefault (j : Json) (k : String) (d : String) : String :=
  match j.getObjVal? k with
  | Except.ok (Json.str s) => s
  | _ => d

private def getBoolDefault (j : Json) (k : String) (d : Bool) : Bool :=
  match j.getObjVal? k with
  | Except.ok (Json.bool b) => b
  | _ => d

private def okResp (id : String) (res : Json) : Json :=
  Json.mkObj [("id", Json.str id), ("ok", Json.bool true), ("result", res)]

private def errResp (id : String) (msg : String) : Json :=
  Json.mkObj [("id", Json.str id), ("ok", Json.bool false), ("error", Json.str msg)]

private def skipResp (id : String) (reason : String) : Json :=
  Json.mkObj [("id", Json.str id), ("skipped", Json.bool true), ("reason", Json.str reason)]

private def handleLine (j : Json) : Json :=
  let id := match getStr j "id" with | Except.ok s => s | Except.error _ => "unknown"
  let op := match getStr j "op" with | Except.ok s => s | Except.error _ => ""
  match op with
  | "l1_decode_key72" =>
    match getStr j "hex" >>= parseHexBytes >>= FstSpec.Key72.decodeKey72 with
    | Except.error e => errResp id e
    | Except.ok r =>
      okResp id <| Json.mkObj
        [ ("dltf", toJson r.dltf)
        , ("lng", toJson r.lng)
        , ("addr", toJson r.addr)
        , ("deet", toJson r.deet)
        , ("nbits", toJson r.nbits)
        , ("ni", toJson r.ni)
        , ("nj", toJson r.nj)
        , ("nk", toJson r.nk)
        , ("grtyp", Json.str r.grtyp)
        , ("datyp", toJson r.datyp)
        , ("npas", toJson r.npas)
        , ("ig1", toJson r.ig1)
        , ("ig2", toJson r.ig2)
        , ("ig3", toJson r.ig3)
        , ("ig4", toJson r.ig4)
        , ("ip1", toJson r.ip1)
        , ("ip2", toJson r.ip2)
        , ("ip3", toJson r.ip3)
        , ("nomvar", Json.str r.nomvar)
        , ("typvar", Json.str r.typvar)
        , ("etiket", Json.str r.etiket)
        , ("datev", toJson r.datev)
        , ("dateo", toJson r.dateo) ]
  | "l2_origin_date" =>
    match getInt j "datev", getInt j "deet", getInt j "npas" with
    | Except.ok dv, Except.ok deet, Except.ok npas =>
      okResp id <| Json.mkObj [("dateo", toJson (FstSpec.Dates.originDate dv deet npas))]
    | _, _, _ => errResp id "invalid l2_origin_date args"
  | "l2_incdatr" =>
    match getInt j "stamp", getFloat j "hours" with
    | Except.ok st, Except.ok hrs =>
      okResp id <| Json.mkObj [("stamp", toJson (FstSpec.Dates.incdatr st hrs))]
    | _, _ => errResp id "invalid l2_incdatr args"
  | "l2_npas_from_origin" =>
    match getInt j "dateo", getInt j "datev", getInt j "deet" with
    | Except.ok do_, Except.ok dv, Except.ok deet =>
      let v := match FstSpec.Dates.npasFromOrigin do_ dv deet with
        | none => Json.null
        | some n => toJson n
      okResp id <| Json.mkObj [("npas", v)]
    | _, _, _ => errResp id "invalid l2_npas_from_origin args"
  | "l2_stamp_to_iso" =>
    match getInt j "stamp" with
    | Except.ok st =>
      let v := match FstSpec.Dates.stampToIso st with
        | none => Json.null
        | some s => Json.str s
      okResp id <| Json.mkObj [("iso", v)]
    | Except.error e => errResp id e
  | "l3_decode_ip" =>
    match getInt j "ip" with
    | Except.ok ip =>
      let (k, v) := FstSpec.Convip.decodeIp ip
      okResp id <| Json.mkObj
        [ ("kind", toJson k)
        , ("value", toJson v)
        , ("pkind", Json.str (FstSpec.Convip.pkind k)) ]
    | Except.error e => errResp id e
  | "l3_encode_ip1" =>
    match getFloat j "level", getInt j "kind" with
    | Except.ok lvl, Except.ok k =>
      let oldStyle := getBoolDefault j "old_style" false
      match FstSpec.Convip.encodeIp1 lvl k oldStyle with
      | Except.ok ip1 => okResp id <| Json.mkObj [("ip1", toJson ip1)]
      | Except.error e => errResp id e
    | _, _ => errResp id "invalid l3_encode_ip1 args"
  | "l3_is_surface" =>
    match getInt j "kind", getFloat j "value" with
    | Except.ok k, Except.ok v =>
      okResp id <| Json.mkObj [("is_surface", Json.bool (FstSpec.Convip.isSurface k v))]
    | _, _ => errResp id "invalid l3_is_surface args"
  | "l3_build_interval" =>
    match getStr j "nomvar", getInt j "ip1", getInt j "ip2", getInt j "ip3" with
    | Except.ok nv, Except.ok ip1, Except.ok ip2, Except.ok ip3 =>
      let v := match FstSpec.Convip.buildInterval nv ip1 ip2 ip3 with
        | none => Json.null
        | some iv =>
          Json.mkObj
            [ ("ip", Json.str iv.ip)
            , ("low", toJson iv.low)
            , ("high", toJson iv.high)
            , ("kind", toJson iv.kind) ]
      okResp id <| Json.mkObj [("interval", v)]
    | _, _, _, _ => errResp id "invalid l3_build_interval args"
  | "l3_build_interval_strict" =>
    match getStr j "nomvar", getInt j "ip1", getInt j "ip2", getInt j "ip3" with
    | Except.ok nv, Except.ok ip1, Except.ok ip2, Except.ok ip3 =>
      let v := match FstSpec.Convip.buildIntervalStrict nv ip1 ip2 ip3 with
        | none => Json.null
        | some iv =>
          Json.mkObj
            [ ("ip", Json.str iv.ip)
            , ("low", toJson iv.low)
            , ("high", toJson iv.high)
            , ("kind", toJson iv.kind) ]
      okResp id <| Json.mkObj [("interval", v)]
    | _, _, _, _ => errResp id "invalid l3_build_interval_strict args"
  | "l3_build_interval_legacy" =>
    match getStr j "nomvar", getInt j "ip1", getInt j "ip2", getInt j "ip3" with
    | Except.ok nv, Except.ok ip1, Except.ok ip2, Except.ok ip3 =>
      let natStr := getStrDefault j "nature" "instantaneous"
      let nat := if natStr == "accumulated" then FstSpec.Convip.VarNature.accumulated else FstSpec.Convip.VarNature.instantaneous
      let v := match FstSpec.Convip.buildIntervalLegacy nv nat ip1 ip2 ip3 with
        | none => Json.null
        | some iv =>
          Json.mkObj
            [ ("ip", Json.str iv.ip)
            , ("low", toJson iv.low)
            , ("high", toJson iv.high)
            , ("kind", toJson iv.kind) ]
      okResp id <| Json.mkObj [("interval", v)]
    | _, _, _, _ => errResp id "invalid l3_build_interval_legacy args"
  | "l4_parse_etiket" =>
    match getStr j "raw" with
    | Except.ok raw =>
      let fmt := getStrDefault j "etiket_format" ""
      let p := FstSpec.Meta.parseEtiket raw fmt
      let optStr : Option String → Json
        | none => Json.null
        | some s => Json.str s
      okResp id <| Json.mkObj
        [ ("label", Json.str p.label)
        , ("run", optStr p.run)
        , ("implementation", optStr p.implementation)
        , ("ensemble_member", optStr p.ensembleMember)
        , ("etiket_format", Json.str p.etiketFormat) ]
    | Except.error e => errResp id e
  | "l4_rebuild_etiket" =>
    match getStr j "label", getStr j "run", getStr j "implementation", getStr j "ensemble_member" with
    | Except.ok lab, Except.ok run, Except.ok impl, Except.ok mem =>
      let fmt := getStrDefault j "etiket_format" ""
      match FstSpec.Meta.rebuildEtiket lab run impl mem fmt with
      | Except.ok et => okResp id <| Json.mkObj [("etiket", Json.str et)]
      | Except.error e => errResp id e
    | _, _, _, _ => errResp id "invalid l4_rebuild_etiket args"
  | "l4_apply_typvar_flags" =>
    match getStr j "typvar" with
    | Except.ok tv =>
      let out := FstSpec.Meta.applyTypvarFlags tv
        (getBoolDefault j "zapped" false)
        (getBoolDefault j "filtered" false)
        (getBoolDefault j "interpolated" false)
        (getBoolDefault j "unit_converted" false)
        (getBoolDefault j "bounded" false)
        (getBoolDefault j "ensemble_extra_info" false)
        (getBoolDefault j "multiple_modifications" false)
      okResp id <| Json.mkObj [("typvar", Json.str out)]
    | Except.error e => errResp id e
  | "l4_parse_typvar" =>
    match getStr j "typvar" with
    | Except.ok tv =>
      let f := FstSpec.Meta.parseTypvar tv
      okResp id <| Json.mkObj
        [ ("multiple_modifications", Json.bool f.multipleModifications)
        , ("zapped", Json.bool f.zapped)
        , ("filtered", Json.bool f.filtered)
        , ("interpolated", Json.bool f.interpolated)
        , ("unit_converted", Json.bool f.unitConverted)
        , ("bounded", Json.bool f.bounded)
        , ("missing_data", Json.bool f.missingData)
        , ("ensemble_extra_info", Json.bool f.ensembleExtraInfo)
        , ("masks", Json.bool f.masks)
        , ("masked", Json.bool f.masked) ]
    | Except.error e => errResp id e
  | "l4_reduce_flag_values" =>
    match getStr j "typvar" with
    | Except.ok tv =>
      let f : FstSpec.Meta.TypvarFlags :=
        { multipleModifications := getBoolDefault j "multiple_modifications" false
          zapped := getBoolDefault j "zapped" false
          filtered := getBoolDefault j "filtered" false
          interpolated := getBoolDefault j "interpolated" false
          unitConverted := getBoolDefault j "unit_converted" false
          bounded := getBoolDefault j "bounded" false
          missingData := getBoolDefault j "missing_data" false
          ensembleExtraInfo := getBoolDefault j "ensemble_extra_info" false
          masks := getBoolDefault j "masks" false
          masked := getBoolDefault j "masked" false }
      okResp id <| Json.mkObj [("typvar", Json.str (FstSpec.Meta.reduceFlagValues tv f))]
    | Except.error e => errResp id e
  | "l4_annotate_opdict" =>
    match getStr j "typvar", getStr j "etiket" with
    | Except.ok tv, Except.ok et =>
      let optStr (k : String) : Option String :=
        match j.getObjVal? k with
        | Except.ok (Json.str s) => some s
        | _ => none
      let (desc, unit) := FstSpec.Annotate.annotateRecord tv et (optStr "base_desc") (optStr "base_udunits2") (optStr "base_symbol")
      let toOptJson : Option String → Json
        | none => Json.null
        | some s => Json.str s
      okResp id <| Json.mkObj [("description", toOptJson desc), ("unit", toOptJson unit)]
    | _, _ => errResp id "invalid l4_annotate_opdict args"
  | "l4_decode_datyp" =>
    match getInt j "datyp" with
    | Except.ok d =>
      match FstSpec.Meta.decodeDatyp d with
      | some info =>
        okResp id <| Json.mkObj
          [ ("letter", Json.str info.letter)
          , ("base", toJson info.base)
          , ("compressed", Json.bool info.compressed)
          , ("missing_values", Json.bool info.missingValues) ]
      | none =>
        let n := if d >= 0 then d.toNat else 0
        okResp id <| Json.mkObj
          [ ("letter", Json.null)
          , ("base", Json.null)
          , ("compressed", Json.bool (d >= 0 && (n / 128) % 2 == 1))
          , ("missing_values", Json.bool (d >= 0 && (n / 64) % 2 == 1)) ]
    | Except.error e => errResp id e
  | "l4_datyp_from_letter" =>
    match getStr j "letter" with
    | Except.ok s =>
      match s.toList with
      | [ch] =>
        match FstSpec.Meta.datypFromLetter ch with
        | some d => okResp id <| Json.mkObj [("datyp", toJson d)]
        | none => errResp id s!"invalid datyp letter: {s}"
      | _ => errResp id s!"invalid datyp letter: {s}"
    | Except.error e => errResp id e
  | "l5_cigaxg" =>
    match getStr j "grtyp", getInt j "ig1", getInt j "ig2", getInt j "ig3", getInt j "ig4" with
    | Except.ok gs, Except.ok ig1, Except.ok ig2, Except.ok ig3, Except.ok ig4 =>
      match gs.trimAscii.toString.toList with
      | ch :: _ =>
        match FstSpec.Grid.cigaxg ch ig1 ig2 ig3 ig4 with
        | some (xg1, xg2, xg3, xg4) =>
          okResp id <| Json.mkObj
            [ ("xg1", toJson xg1.toFloat)
            , ("xg2", toJson xg2.toFloat)
            , ("xg3", toJson xg3.toFloat)
            , ("xg4", toJson xg4.toFloat) ]
        | none => skipResp id s!"unsupported grtyp {gs}"
      | [] => errResp id "empty grtyp"
    | _, _, _, _, _ => errResp id "invalid l5_cigaxg args"
  | "l5_cxgaig" =>
    match getStr j "grtyp", getFloat j "xg1", getFloat j "xg2", getFloat j "xg3", getFloat j "xg4" with
    | Except.ok gs, Except.ok xg1, Except.ok xg2, Except.ok xg3, Except.ok xg4 =>
      match gs.trimAscii.toString.toList with
      | ch :: _ =>
        match FstSpec.Grid.cxgaig ch xg1.toFloat32 xg2.toFloat32 xg3.toFloat32 xg4.toFloat32 with
        | some (ig1, ig2, ig3, ig4) =>
          okResp id <| Json.mkObj
            [ ("ig1", toJson ig1)
            , ("ig2", toJson ig2)
            , ("ig3", toJson ig3)
            , ("ig4", toJson ig4) ]
        | none => skipResp id s!"unsupported grtyp {gs}"
      | [] => errResp id "empty grtyp"
    | _, _, _, _, _ => errResp id "invalid l5_cxgaig args"
  | "l6_vcode_from_kind_version" =>
    match getInt j "kind", getInt j "version" with
    | Except.ok k, Except.ok v =>
      okResp id <| Json.mkObj [("vcode", toJson (FstSpec.Vgrid.vcodeFromKindVersion k v))]
    | _, _ => errResp id "invalid l6_vcode_from_kind_version args"
  | "l6_hybrid_5001_ab" =>
    match getFloat j "eta", getFloat j "ptop", getFloat j "pref", getFloat j "rcoef" with
    | Except.ok eta, Except.ok ptop, Except.ok pref, Except.ok rcoef =>
      match FstSpec.Vgrid.hybrid5001AB eta ptop pref rcoef with
      | some (a, b) => okResp id <| Json.mkObj [("a", toJson a), ("b", toJson b)]
      | none => errResp id "pref is zero"
    | _, _, _, _ => errResp id "invalid l6_hybrid_5001_ab args"
  | "l6_hybrid_pressure_ab" =>
    match getFloat j "a", getFloat j "b", getFloat j "p0_hpa", getFloat j "pref_pa" with
    | Except.ok a, Except.ok b, Except.ok p0, Except.ok pref =>
      match FstSpec.Vgrid.hybridPressureAB a b p0 pref with
      | some px => okResp id <| Json.mkObj [("px_hpa", toJson px)]
      | none => errResp id "non-positive pressure"
    | _, _, _, _ => errResp id "invalid l6_hybrid_pressure_ab args"
  | "l6_hybrid_pressure_abc" =>
    match getFloat j "a", getFloat j "b", getFloat j "c", getFloat j "p0_hpa", getFloat j "p0_ls_hpa", getFloat j "pref_pa" with
    | Except.ok a, Except.ok b, Except.ok c, Except.ok p0, Except.ok p0ls, Except.ok pref =>
      match FstSpec.Vgrid.hybridPressureABC a b c p0 (some p0ls) pref with
      | some px => okResp id <| Json.mkObj [("px_hpa", toJson px)]
      | none => errResp id "non-positive pressure"
    | _, _, _, _, _, _ => errResp id "invalid l6_hybrid_pressure_abc args"
  | "l7_dedup_descriptors" =>
    match j.getObjVal? "rows" with
    | Except.ok (Json.arr arr) =>
      let parseRow (r : Json) : FstSpec.Dedup.DedupRecord :=
        { dltf := match getInt r "dltf" with | Except.ok x => x | _ => 0
          nomvar := getStrDefault r "nomvar" ""
          ni := match getInt r "ni" with | Except.ok x => x | _ => 0
          nj := match getInt r "nj" with | Except.ok x => x | _ => 0
          nk := match getInt r "nk" with | Except.ok x => x | _ => 0
          ip1 := match getInt r "ip1" with | Except.ok x => x | _ => 0
          ip2 := match getInt r "ip2" with | Except.ok x => x | _ => 0
          ip3 := match getInt r "ip3" with | Except.ok x => x | _ => 0
          grtyp := getStrDefault r "grtyp" " "
          ig1 := match getInt r "ig1" with | Except.ok x => x | _ => 0
          ig2 := match getInt r "ig2" with | Except.ok x => x | _ => 0
          ig3 := match getInt r "ig3" with | Except.ok x => x | _ => 0
          ig4 := match getInt r "ig4" with | Except.ok x => x | _ => 0
          deet := match getInt r "deet" with | Except.ok x => x | _ => 0
          npas := match getInt r "npas" with | Except.ok x => x | _ => 0
          etiket := getStrDefault r "etiket" ""
          dateo := match getInt r "dateo" with | Except.ok x => x | _ => 0 }
      let rows := arr.toList.map parseRow
      let applyHy := getBoolDefault j "apply_hy_rule" true
      let dropDel := getBoolDefault j "drop_deleted" false
      let kept := FstSpec.Dedup.dedupDescriptorIndices rows applyHy dropDel
      okResp id <| Json.mkObj [("kept_indices", Json.arr (kept.map (fun i => toJson (Int.ofNat i))).toArray)]
    | _ => errResp id "invalid l7_dedup_descriptors args"
  | other => skipResp id s!"unsupported op {other}"

partial def loop (stdin : IO.FS.Stream) (stdout : IO.FS.Stream) : IO Unit := do
  let line ← stdin.getLine
  if line.isEmpty then
    return ()
  let trimmed := line.trimAscii.toString
  if !trimmed.isEmpty then
    let resp := match Json.parse trimmed with
      | Except.ok j => handleLine j
      | Except.error e => errResp "unknown" s!"json parse error: {e}"
    stdout.putStrLn resp.compress
  loop stdin stdout

def main : IO Unit := do
  let stdin ← IO.getStdin
  let stdout ← IO.getStdout
  loop stdin stdout
  stdout.flush
