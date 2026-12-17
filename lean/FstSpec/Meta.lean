namespace FstSpec.Meta

def isAsciiWs (c : Char) : Bool :=
  c == ' ' || c == '\t' || c == '\r' || c == '\n'

def trimAsciiWs (s : String) : String :=
  let cs := s.toList.dropWhile isAsciiWs
  let rev := cs.reverse.dropWhile isAsciiWs
  String.ofList rev.reverse

def isWordChar (c : Char) : Bool :=
  ('a' <= c && c <= 'z') || ('A' <= c && c <= 'Z') || ('0' <= c && c <= '9') || c == '_'

def isNonWs (c : Char) : Bool :=
  !isAsciiWs c

def isImplChar (c : Char) : Bool :=
  c == 'N' || c == 'P' || c == 'X'

def isAsciiAlpha (c : Char) : Bool :=
  ('a' <= c && c <= 'z') || ('A' <= c && c <= 'Z')

def isAsciiDigit (c : Char) : Bool :=
  '0' <= c && c <= '9'

def listSlice (xs : List Char) (start stop : Nat) : List Char :=
  (xs.drop start).take (stop - start)

def strSlice (s : String) (start stop : Nat) : String :=
  String.ofList (listSlice s.toList start stop)

def splitCommaChars : List Char → List Char → List String
  | [], acc => [String.ofList acc.reverse]
  | ',' :: tl, acc => String.ofList acc.reverse :: splitCommaChars tl []
  | c :: tl, acc => splitCommaChars tl (c :: acc)

def splitComma (s : String) : List String :=
  if s.isEmpty then [] else splitCommaChars s.toList []

def optNonEmpty (s : String) : Option String :=
  if s.isEmpty then none else some s

def parseNatOpt (s : String) : Option Nat :=
  let cs := (trimAsciiWs s).toList
  if cs.isEmpty then none
  else cs.foldlM (fun acc c =>
    if isAsciiDigit c then some (acc * 10 + (c.toNat - '0'.toNat))
    else none) 0

def padTrunc (s : String) (w : Nat) (fill : Char) : String :=
  let cs := s.toList
  let padded := if cs.length < w then cs ++ List.replicate (w - cs.length) fill else cs
  String.ofList (padded.take w)

structure ParsedEtiket where
  label : String
  run : Option String
  implementation : Option String
  ensembleMember : Option String
  etiketFormat : String
  deriving Repr, BEq, DecidableEq

def allWord (cs : List Char) : Bool := cs.all isWordChar
def allNonWs (cs : List Char) : Bool := cs.all isNonWs
def allDigit (cs : List Char) : Bool := cs.all isAsciiDigit
def allAlpha (cs : List Char) : Bool := cs.all isAsciiAlpha

def isIIC (cs : List Char) : Bool :=
  match cs with
  | [c0, c1, c2] => isAsciiDigit c0 && isAsciiDigit c1 && isAsciiAlpha c2
  | _ => false

def parseEtiket (raw : String) (etiketFormat : String := "") : ParsedEtiket :=
  let s := trimAsciiWs raw
  let cs := s.toList
  let n := cs.length
  if !etiketFormat.isEmpty then
    let bits := splitComma etiketFormat
    match bits with
    | sr :: sl :: si :: se :: _ =>
      match parseNatOpt sr, parseNatOpt sl, parseNatOpt si, parseNatOpt se with
      | some r, some l, some i, some e =>
        { run := optNonEmpty (strSlice s 0 r)
          label := strSlice s r (r + l)
          implementation := optNonEmpty (strSlice s (r + l) (r + l + i))
          ensembleMember := optNonEmpty (strSlice s (r + l + i) (r + l + i + e))
          etiketFormat := etiketFormat }
      | _, _, _, _ =>
        { label := s, run := none, implementation := none, ensembleMember := none, etiketFormat := etiketFormat }
    | _ =>
      { label := s, run := none, implementation := none, ensembleMember := none, etiketFormat := etiketFormat }
  else
    let hasRun := n >= 2 && allWord (listSlice cs 0 2)
    let cmc5 := hasRun && n >= 8 && allNonWs (listSlice cs 2 7) &&
      match listSlice cs 7 8 with | [c] => isImplChar c | _ => false
    let rest5 := listSlice cs 8 n
    if cmc5 && n == 8 then
      { label := strSlice s 2 7, run := some (strSlice s 0 2), implementation := some (strSlice s 7 8),
        ensembleMember := none, etiketFormat := "2,5,1,0,D" }
    else if cmc5 && rest5.length == 3 && allDigit rest5 then
      { label := strSlice s 2 7, run := some (strSlice s 0 2), implementation := some (strSlice s 7 8),
        ensembleMember := some (strSlice s 8 11), etiketFormat := "2,5,1,3,D" }
    else if cmc5 && rest5.length == 4 && allDigit rest5 then
      { label := strSlice s 2 7, run := some (strSlice s 0 2), implementation := some (strSlice s 7 8),
        ensembleMember := some (strSlice s 8 12), etiketFormat := "2,5,1,4,K" }
    else if cmc5 && rest5.length == 3 && allAlpha rest5 then
      { label := strSlice s 2 7, run := some (strSlice s 0 2), implementation := some (strSlice s 7 8),
        ensembleMember := some (strSlice s 8 11), etiketFormat := "2,5,1,3,K" }
    else if cmc5 && rest5.length == 4 && allAlpha rest5 then
      { label := strSlice s 2 7, run := some (strSlice s 0 2), implementation := some (strSlice s 7 8),
        ensembleMember := some (strSlice s 8 12), etiketFormat := "2,5,1,4,K" }
    else
      let spooki6 := hasRun && n >= 9 && allNonWs (listSlice cs 2 8) &&
        match listSlice cs 8 9 with | [c] => isImplChar c | _ => false
      let rest6 := listSlice cs 9 n
      if spooki6 && n == 9 then
        { label := strSlice s 2 8, run := some (strSlice s 0 2), implementation := some (strSlice s 8 9),
          ensembleMember := none, etiketFormat := "2,6,1,0,D" }
      else if spooki6 && rest6.length == 3 && (allDigit rest6 || rest6 == ['A', 'L', 'L'] || isIIC rest6) then
        { label := strSlice s 2 8, run := some (strSlice s 0 2), implementation := some (strSlice s 8 9),
          ensembleMember := some (strSlice s 9 12), etiketFormat := "2,6,1,3,D" }
      else if hasRun && n == 2 then
        { label := "", run := some s, implementation := none, ensembleMember := none, etiketFormat := "2,0,0,0,K" }
      else if n >= 2 then
        { label := strSlice s 2 n, run := some (strSlice s 0 2), implementation := none,
          ensembleMember := none, etiketFormat := s!"2,{n - 2},0,0,D" }
      else
        { label := s, run := none, implementation := none, ensembleMember := none, etiketFormat := "" }

def rebuildEtiket (label run impl member etiketFormat : String) : Except String String :=
  let impl' := if impl == "N" || impl == "P" || impl == "X" then impl else "X"
  if impl' != "X" && label.length > 6 then
    Except.error s!"LE PDSLABEL EST TROP LONG, LA LONGUEUR ACCEPTEE EST MAXIMUM 6! - '{label}'"
  else
    let (lr, ll, li, le) :=
      match splitComma etiketFormat with
      | [sr, sl, si, se, sk] =>
        if sk == "K" then
          match parseNatOpt sr, parseNatOpt sl, parseNatOpt si, parseNatOpt se with
          | some r, some l, some i, some e => (r, l, i, e)
          | _, _, _, _ => (2, 6, 1, 3)
        else (2, 6, 1, 3)
      | _ => (2, 6, 1, 3)
    let run' := padTrunc run lr '_'
    let label' := padTrunc label ll '_'
    let impl'' := padTrunc impl' li 'X'
    let member' := String.ofList (member.toList.take le)
    let out := run' ++ label' ++ impl'' ++ member'
    Except.ok (String.ofList (out.toList.take 12))

def applyTypvarFlags (typvar : String) (zapped filtered interpolated unitConverted bounded ensembleExtraInfo multipleModifications : Bool) : String :=
  let t := trimAsciiWs typvar
  if t == "@@" || t == "!@" then t
  else
    let c0 := match typvar.toList with | c :: _ => String.singleton c | [] => " "
    let active : List Char :=
      [ (zapped, 'Z')
      , (filtered, 'F')
      , (interpolated, 'I')
      , (unitConverted, 'U')
      , (bounded, 'B')
      , (ensembleExtraInfo, '!')
      , (multipleModifications, 'M')
      ].filterMap (fun (b, ch) => if b then some ch else none)
    match active with
    | [] => c0
    | [ch] => c0 ++ String.singleton ch
    | _ => c0 ++ "M"

structure DatypInfo where
  letter : String
  base : Int
  compressed : Bool
  missingValues : Bool
  deriving Repr, BEq, DecidableEq

def cdtLetter (base : Nat) : Option Char :=
  match base with
  | 0 => some 'X'
  | 1 => some 'R'
  | 2 => some 'I'
  | 3 => some 'C'
  | 4 => some 'S'
  | 5 => some 'E'
  | 6 => some 'F'
  | 7 => some 'A'
  | 8 => some 'Z'
  | _ => none

def decodeDatyp (d : Int) : Option DatypInfo :=
  if d < 0 || d > 255 then none
  else
    let n := d.toNat
    let base := n % 64
    match cdtLetter base with
    | none => none
    | some ch =>
      let missing := (n / 64) % 2 == 1
      let compressed := (n / 128) % 2 == 1
      let outCh := if compressed then ch.toLower else ch
      some
        { letter := String.singleton outCh
          base := Int.ofNat base
          compressed := compressed
          missingValues := missing }

def datypFromLetter (c : Char) : Option Int :=
  match c with
  | 'X' => some 0
  | 'R' => some 1
  | 'I' => some 2
  | 'C' => some 3
  | 'S' => some 4
  | 'E' => some 5
  | 'F' => some 6
  | 'A' => some 7
  | 'Z' => some 8
  | 'x' => some 128
  | 'r' => some 129
  | 'i' => some 130
  | 'c' => some 131
  | 's' => some 132
  | 'e' => some 133
  | 'f' => some 134
  | 'a' => some 135
  | 'z' => some 136
  | _ => none

/-!
## D17: `parseTypvar` (VarCom/General#36, #73, #3; spookipy#125; spooki#220; fstpy#41, #51)
-/

structure TypvarFlags where
  multipleModifications : Bool := false
  zapped : Bool := false
  filtered : Bool := false
  interpolated : Bool := false
  unitConverted : Bool := false
  bounded : Bool := false
  missingData : Bool := false
  ensembleExtraInfo : Bool := false
  masks : Bool := false
  masked : Bool := false
  deriving Repr, BEq, DecidableEq

def parseTypvar (raw : String) : TypvarFlags :=
  match raw.toList with
  | [c0, c1] =>
    match c1 with
    | 'M' => { multipleModifications := true }
    | 'Z' => { zapped := true }
    | 'F' => { filtered := true }
    | 'I' => { interpolated := true }
    | 'U' => { unitConverted := true }
    | 'B' => { bounded := true }
    | 'H' => { missingData := true }
    | '!' => { ensembleExtraInfo := true }
    | '@' =>
      if c0 == '@' || c0 == '!' then { masks := true }
      else if c0 == 'N' then {}
      else { masked := true }
    | _ => {}
  | _ => {}

/-- Full `fstpy.reduce_flag_values` precedence table (D17/D18 + `boreal-io` MR `!24`). -/
def reduceFlagValues (typvar : String) (f : TypvarFlags) : String :=
  let baseChar : Char :=
    match typvar.toList with
    | c :: _ => c
    | [] => 'P'
  let modCount : Nat :=
    (if f.multipleModifications then 1 else 0) +
    (if f.zapped then 1 else 0) +
    (if f.filtered then 1 else 0) +
    (if f.interpolated then 1 else 0) +
    (if f.unitConverted then 1 else 0) +
    (if f.bounded then 1 else 0)
  if f.masks && f.ensembleExtraInfo then "!@"
  else if f.masked then String.ofList [baseChar, '@']
  else if f.masks then "@@"
  else if f.missingData then String.ofList [baseChar, 'H']
  else if f.ensembleExtraInfo then String.ofList [baseChar, '!']
  else if modCount > 1 || f.multipleModifications then String.ofList [baseChar, 'M']
  else if f.zapped then String.ofList [baseChar, 'Z']
  else if f.bounded then String.ofList [baseChar, 'B']
  else if f.filtered then String.ofList [baseChar, 'F']
  else if f.interpolated then String.ofList [baseChar, 'I']
  else if f.unitConverted then String.ofList [baseChar, 'U']
  else String.singleton baseChar

end FstSpec.Meta
