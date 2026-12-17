namespace FstSpec.Convip

def MISSING : Float := -999999.0

def exptab : Array Float :=
  #[ 0.0001, 0.001, 0.01, 0.1, 1.0, 10.0, 100.0, 1000.0
   , 10000.0, 100000.0, 1000000.0, 10000000.0
   , 100000000.0, 1000000000.0, 10000000000.0, 100000000000.0 ]

def validKind (k : Int) : Bool :=
  (0 <= k && k <= 7) || k == 10 || k == 15 || k == 17 || k == 21 || k == 31

def lowVal (k : Int) : Float :=
  if k == 0 || k == 4 then -20000.0
  else if k == 1 || k == 2 || k == 5 || k == 7 || k == 10 || k == 21 then 0.0
  else if k == 6 || k == 17 then 1.0
  else -4.8e8

def hiVal (k : Int) : Float :=
  if k == 0 || k == 4 then 100000.0
  else if k == 1 || k == 5 then 1.0
  else if k == 2 then 1100.0
  else if k == 6 then 200000.0
  else if k == 7 then 20000.0
  else if k == 21 then 1000000.0
  else 1.0e10

def factVal (k : Int) : Float :=
  if k == 17 then -1.0
  else if k == 21 then 1.0e4
  else 1.0

def zeroVal (k : Int) : Float :=
  if k == 6 || k == 17 then 1.0
  else if k == 21 then 1.001e-4
  else 0.0

def zeroVal2 (k : Int) : Float :=
  if k == 6 || k == 17 then 1.0
  else 0.0

/-- Canonical `librmn 20.1.0-b8` (`convip_plus.f90:619-623`) 2-char kind suffix (trimmed). -/
def pkind (k : Int) : String :=
  match k with
  | 0  => "m"
  | 1  => "sg"
  | 2  => "mb"
  | 3  => ""
  | 4  => "M"
  | 5  => "hy"
  | 6  => "th"
  | 7  => "m-"
  | 10 => "H"
  | 15 => "_0"
  | 17 => "[]"
  | 21 => "hh"
  | 31 => "_1"
  | _  => ""

private def clampFloat (x lo hi : Float) : Float :=
  if x < lo then lo else if x > hi then hi else x

private def decodeNewLoop (kind itemp : Int) (expVal : Float) (fuel : Nat) : Int × Float :=
  match fuel with
  | 0 => (-1, MISSING)
  | fuel' + 1 =>
    let lo := lowVal kind
    let hi := hiVal kind
    let p0 := Float.ofInt itemp / expVal / factVal kind
    if p0 < lo || p0 > hi then
      if kind + 16 <= 31 && validKind (kind + 16) then
        decodeNewLoop (kind + 16) itemp expVal fuel'
      else
        (-1, MISSING)
    else
      let p1 := clampFloat p0 lo hi
      let p2 := if p1.abs < 1.001 * zeroVal kind then zeroVal2 kind else p1
      (kind, p2)

/-- Decode packed IP1/2/3 (`convip_plus` mode -1). -/
def decodeIp (ip : Int) : Int × Float :=
  if ip > 32767 then
    let kind := (ip / 16777216) % 16
    if kind == 15 then
      let ipv := ip % 16777216
      if 0 <= ipv && ipv <= 2000000 then (15, Float.ofInt ipv)
      else (-1, MISSING)
    else if !validKind kind then
      (-1, MISSING)
    else
      let iexp := ((ip / 1048576) % 16).toNat
      let rawMant := ip % 1048576
      let itemp := if rawMant > 1000000 then -(rawMant - 1000000) else rawMant
      let expVal := exptab.getD iexp 1.0
      decodeNewLoop kind itemp expVal 4
  else if 12000 < ip && ip <= 32000 then
    (0, 5.0 * Float.ofInt (ip - 12001))
  else if 2000 <= ip && ip <= 12000 then
    (1, Float.ofInt (ip - 2000) / 10000.0)
  else if (0 <= ip && ip < 1100) || (1200 < ip && ip < 2000) then
    if ip < 1100 then (2, Float.ofInt ip)
    else if ip < 1400 then (2, Float.ofInt (ip - 1200) / 20000.0)
    else if ip < 1600 then (2, Float.ofInt (ip - 1400) / 2000.0)
    else if ip < 1800 then (2, Float.ofInt (ip - 1600) / 200.0)
    else (2, Float.ofInt (ip - 1800) / 20.0)
  else if 1100 <= ip && ip <= 1200 then
    (3, Float.ofInt (1200 - ip))
  else
    (3, Float.ofInt ip)

private def nintIp (x : Float) : Int :=
  if x >= 0.0 then Int.ofNat (x + 0.5).toUInt64.toNat
  else -Int.ofNat ((-x) + 0.5).toUInt64.toNat

private def scaleLoop (temp limit1 limit2 : Float) (iexp : Int) (fuel : Nat) : Float × Int :=
  match fuel with
  | 0 => (temp, iexp)
  | fuel' + 1 =>
    if iexp > 0 && iexp < 15 then
      if temp >= limit1 then scaleLoop (temp / 10.0) limit1 limit2 (iexp - 1) fuel'
      else if temp < limit2 then scaleLoop (temp * 10.0) limit1 limit2 (iexp + 1) fuel'
      else (temp, iexp)
    else
      (temp, iexp)

/-- Encode `(level, kind)` -> IP1 (`convip_plus` mode 2 new-style / mode 3 old-style). -/
def encodeIp1 (level : Float) (kind : Int) (oldStyle : Bool := false) : Except String Int := do
  if !validKind kind then
    throw s!"invalid IP1 kind: {kind}"
  if kind == 2 && level == 0.0 then
    return 0
  if oldStyle then
    if kind == 0 then
      let ip0 := nintIp (level / 5.0 + 12001.0)
      return max 12001 (min 32000 ip0)
    else if kind == 1 then
      if level < 0.0 || level > 1.0 then throw "sigma level out of range"
      return nintIp (level * 10000.0) + 2000
    else if kind == 2 then
      if level < 0.0 || level >= 1100.0 then throw "pressure level out of range"
      if level >= 9.99999 then return nintIp level
      if level >= 0.999999 then return 1800 + nintIp (20.0 * level)
      if level >= 0.0999999 then return 1600 + nintIp (200.0 * level)
      if level >= 0.00999999 then return 1400 + nintIp (2000.0 * level)
      if level >= 0.000999999 then return 1200 + nintIp (20000.0 * level)
      return 0
    else if kind == 3 then
      let ip3 := nintIp level
      if 0 <= ip3 && ip3 <= 100 then return 1200 - ip3
      throw "arbitrary level out of range"
    else
      throw "old-style IP1 only supports kinds 0..3"
  else
    if kind % 16 == 15 then
      if kind == 15 then
        let ipv := nintIp level
        if 0 <= ipv && ipv <= 2000000 then
          return ipv + 15 * 16777216
      throw s!"level out of range for kind={kind}"
    let lo := lowVal kind
    let hi := hiVal kind
    if level < lo || level > hi then
      throw s!"level {level} out of bounds [{lo}, {hi}] for kind={kind}"
    let zv := zeroVal kind
    let t0 :=
      if level.abs < zv then zv
      else if level.abs < 1.0e-12 then 0.0
      else level
    let t1 := t0 * factVal kind
    let (t2, limit1, limit2, offset) :=
      if t1 >= 0.0 then (t1, 1000000.0, 100000.0, 0)
      else (-t1, 48000.0, 4800.0, 1000000)
    let (tFin, iexpFin) := scaleLoop t2 limit1 limit2 4 32
    if tFin > limit1 then
      throw "level too large to encode as IP1"
    let mant := offset + nintIp tFin
    let kindLow := kind % 16
    return mant + iexpFin * 1048576 + kindLow * 16777216

/-- Typed logical layer: surface check with `1e-9` float tolerance (D12). -/
def isSurface (kind : Int) (value : Float) : Bool :=
  if !value.isFinite then
    false
  else if (kind == 1 || kind == 5) && (value - 1.0).abs < 1.0e-9 then
    true
  else if kind == 4 && 0.0 <= value && value <= 10.0 then
    let doubled := value * 2.0
    (doubled - doubled.round).abs < 1.0e-9
  else
    false

/-- Typed logical layer: metadata nomvars excluded from interval construction (D10). -/
def metaExcludedNomvars : List String :=
  [">>", "^^", "^>", "!!", "!!SF", "HY", "P0", "PT", "E1"]

structure IpInterval where
  ip   : String
  low  : Float
  high : Float
  kind : Int
  deriving Repr

def trimSpaces (s : String) : String :=
  let cs := s.toList.dropWhile (· == ' ')
  String.ofList (cs.reverse.dropWhile (· == ' ')).reverse

/-- Typed logical layer: build interval from `(nomvar, ip1, ip2, ip3)` (D10, D11). -/
def buildInterval (nomvar : String) (ip1 ip2 ip3 : Int) : Option IpInterval :=
  let nv := trimSpaces nomvar
  if nv ∈ metaExcludedNomvars then
    none
  else if ip3 >= 32768 then
    let (k3, v3) := decodeIp ip3
    if k3 < 0 || v3 == MISSING then
      none
    else
      let (k1, v1) := if ip1 >= 32768 then decodeIp ip1 else (-1, MISSING)
      if ip1 >= 32768 && k1 == k3 && v1 != MISSING then
        some { ip := "ip1", low := v1, high := v3, kind := k1 }
      else
        let (k2, v2) := if ip2 >= 32768 then decodeIp ip2 else (-1, MISSING)
        if ip2 >= 32768 && k2 == k3 && v2 != MISSING then
          some { ip := "ip2", low := v3, high := v2, kind := k2 }
        else
          none
  else if ip2 < 32768 && ip3 > 0 && ip2 > ip3 then
    some { ip := "ip2", low := Float.ofInt ip3, high := Float.ofInt ip2, kind := 10 }
  else
    none

/-- Operational variable nature needed to disambiguate old-style `ip2 > 0, ip3 == 0`. -/
inductive VarNature
  | instantaneous
  | accumulated
  deriving Repr, BEq, DecidableEq

def isLevelKind (k : Int) : Bool :=
  k == 0 || k == 1 || k == 2 || k == 4 || k == 5 || k == 6 || k == 21

/-- Layer 3A: Strict 2013 RPN / `librmn` `convert_ip123` new-style interval (`ip3 >= 32768`, `lo != hi`). -/
def buildIntervalStrict (nomvar : String) (ip1 ip2 ip3 : Int) : Option IpInterval :=
  let nv := trimSpaces nomvar
  if nv ∈ metaExcludedNomvars then
    none
  else if ip3 < 32768 then
    none
  else
    let (k3, v3) := decodeIp ip3
    if k3 < 0 || v3 == MISSING then
      none
    else
      let (k1, v1) := if ip1 >= 32768 then decodeIp ip1 else (-1, MISSING)
      if ip1 >= 32768 && isLevelKind k1 && k1 == k3 && v1 != MISSING && v1 != v3 then
        some { ip := "ip1", low := v1, high := v3, kind := k1 }
      else
        let (k2, v2) := if ip2 >= 32768 then decodeIp ip2 else (-1, MISSING)
        if ip2 >= 32768 && k2 == 10 && k3 == 10 && v2 != MISSING && v2 != v3 then
          some { ip := "ip2", low := v3, high := v2, kind := 10 }
        else
          none

/-- Layer 3B: Operational old-style WEonG/OpDict interval (`ip2 < 32768, ip3 < 32768`), delegating new-style to L3A. -/
def buildIntervalLegacy (nomvar : String) (nature : VarNature) (ip1 ip2 ip3 : Int) : Option IpInterval :=
  let nv := trimSpaces nomvar
  if nv ∈ metaExcludedNomvars then
    none
  else if ip3 >= 32768 then
    buildIntervalStrict nomvar ip1 ip2 ip3
  else if ip2 < 32768 then
    if ip2 == ip3 then
      none
    else if 0 < ip3 && ip3 < ip2 then
      some { ip := "ip2", low := Float.ofInt ip3, high := Float.ofInt ip2, kind := 10 }
    else if ip2 > 0 && ip3 == 0 && nature == .accumulated then
      some { ip := "ip2", low := 0.0, high := Float.ofInt ip2, kind := 10 }
    else
      none
  else
    none

/-- `fstpy` `get_level_sort_order`: true when vertical kind sorts ascending. -/
def levelSortOrderAscending (kind : Int) : Bool :=
  kind == 0 || kind == 3 || kind == 4 || kind == 21 || kind == 100

/-- `fstpy` `level_type_follows_topography`: true for terrain-following kinds (sigma, m AGL, hybrid). -/
def levelFollowsTopography (kind : Int) : Bool :=
  kind == 1 || kind == 4 || kind == 5

end FstSpec.Convip
