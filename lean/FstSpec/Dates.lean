namespace FstSpec.Dates

def TDSTART : Int := 123200000
def TD1900 : Int := -504904320
def TD2000 : Int := 126230400
def JD1980 : Int := 2444240
def JD1900 : Int := 2415021
def DAY_UNITS : Int := 17280
def HOUR_UNITS : Int := 720
def UNKNOWN_DATE : Int := 1073741821
def DUMMY_ERR_STAMP : Int := 101010101

/-- Fortran-style truncating integer division (toward zero). -/
@[inline] def tdiv (a b : Int) : Int := Int.tdiv a b

/-- Fortran-style truncating remainder. -/
@[inline] def tmod (a b : Int) : Int := Int.tmod a b

/-- Fortran `NINT`: round half away from zero. -/
def fortranNint (x : Float) : Int :=
  if x >= 0.0 then
    Int.ofNat (x + 0.5).toUInt64.toNat
  else
    -Int.ofNat ((-x) + 0.5).toUInt64.toNat

/-- Fliegel & Van Flandern Julian day number (matching `librmn` `moduledate.F90`). -/
def julianDay (year month day : Int) : Int :=
  let mm := tdiv (month - 14) 12
  day - 32075
    + tdiv (1461 * (year + 4800 + mm)) 4
    + tdiv (367 * (month - 2 - mm * 12)) 12
    - tdiv (3 * tdiv (year + 4900 + mm) 100) 4

/-- Inverse of `julianDay` (`librmn` `DATEC`). -/
def datec (jd : Int) : Int × Int × Int :=
  let l0 := jd + 68569
  let n := tdiv (4 * l0) 146097
  let l1 := l0 - tdiv (146097 * n + 3) 4
  let i := tdiv (4000 * (l1 + 1)) 1461001
  let l2 := l1 - tdiv (1461 * i) 4 + 31
  let j := tdiv (80 * l2) 2447
  let k := l2 - tdiv (2447 * j) 80
  let l3 := tdiv j 11
  let month := j + 2 - 12 * l3
  let year := 100 * (n - 49) + i + l3
  (year, month, k)

/-- `librmn` `is_validtd` (`moduledate.F90:62`): pre-1980 true dates must be >= 1900 and on the hour. -/
def isValidTd (tdate : Int) : Bool :=
  tdate >= 0 || (tdate >= TD1900 && (tdate - TD1900) % HOUR_UNITS == 0)

/-- Stamp -> (true_date in 5s units since 1980-01-01 00Z, run_number). -/
def stampToTrue (stamp : Int) : Int × Int :=
  if stamp >= TDSTART then
    let short := stamp - TDSTART
    ((short / 10) * 8 + (short % 10), 0)
  else
    let runnb := stamp % 10
    let zulu := (stamp / 10) % 100
    let year := (stamp / 1000) % 100 + 1900
    let day := (stamp / 100000) % 100
    let month := (stamp / 10000000) % 100
    let tdate := (julianDay year month day - JD1980) * DAY_UNITS + zulu * HOUR_UNITS
    (tdate, runnb)

/-- (true_date, run_number) -> CMC stamp (`librmn` `naetwed` mode -1). -/
def trueToStamp (tdate runnb : Int) : Int :=
  if !isValidTd tdate then
    DUMMY_ERR_STAMP
  else if tdate >= TD2000 || (tdate % HOUR_UNITS) != 0 then
    TDSTART + (tdate / 8) * 10 + (tdate % 8)
  else
    let rounded := ((tdate - TD1900) / HOUR_UNITS) * HOUR_UNITS + TD1900
    let jd := JD1900 + (rounded - TD1900) / DAY_UNITS
    let (year, month, day) := datec jd
    let zulu := ((rounded - TD1900) % DAY_UNITS) / HOUR_UNITS
    let rn := if runnb < 0 then 0 else if runnb > 9 then 9 else runnb
    month * 10000000 + day * 100000 + (year - 1900) * 1000 + zulu * 10 + rn

/-- Unpack 32-bit directory `date_stamp` (signed) into RPN `datev`. -/
def datevFromStamp (dateStamp : Int) : Int :=
  if dateStamp == -1 then
    UNKNOWN_DATE
  else if dateStamp >= 0 then
    (dateStamp / 8) * 10 + (dateStamp % 8)
  else
    let adj := dateStamp + 858993488
    ((adj / 8) * 10 + (adj % 8)) - 6

/-- `incdatr(stamp, hours)` matching `librmn` `INCDATr`. -/
def incdatr (stamp : Int) (hours : Float) : Int :=
  if stamp < -1 then
    stamp
  else
    let (tdate, runnb) := stampToTrue stamp
    let addit := fortranNint (Float.ofInt HOUR_UNITS * hours)
    trueToStamp (tdate + addit) runnb

/-- Origin (`dateo`) from `datev`, `deet` (s), `npas`. -/
def originDate (datev deet npas : Int) : Int :=
  let nhours := -((Float.ofInt deet * Float.ofInt npas) / 3600.0)
  if nhours == 0.0 then datev else incdatr datev nhours

/-- Typed logical layer: `npas` from `dateo`, `datev`, `deet` (`none` when `deet == 0`). -/
def npasFromOrigin (dateo datev deet : Int) : Option Int :=
  if deet == 0 then
    none
  else
    let (tO, _) := stampToTrue dateo
    let (tV, _) := stampToTrue datev
    let nhours := Float.ofInt (tV - tO) / Float.ofInt HOUR_UNITS
    some (fortranNint (nhours * 3600.0 / Float.ofInt deet))

/-- Typed logical layer: unknown/dummy sentinel check. -/
def isUnknownOrDummy (stamp : Int) : Bool :=
  stamp == -1 || stamp == UNKNOWN_DATE || stamp == 0 || stamp == 10101011 || stamp == DUMMY_ERR_STAMP

private def padZero (n width : Nat) : String :=
  let s := toString n
  if s.length >= width then s
  else String.ofList (List.replicate (width - s.length) '0') ++ s

/-- Typed logical layer: format stamp as ISO-8601 `YYYY-MM-DDTHH:MM:SS`, or `none` if unknown/dummy. -/
def stampToIso (stamp : Int) : Option String :=
  if isUnknownOrDummy stamp then
    none
  else
    let (tdate, _) := stampToTrue stamp
    let (year, month, day) := datec (JD1980 + tdate / DAY_UNITS)
    let dayTicks := tdate % DAY_UNITS
    let totalSecs := dayTicks * 5
    let hh := totalSecs / 3600
    let mm := (totalSecs % 3600) / 60
    let ss := totalSecs % 60
    some s!"{padZero year.toNat 4}-{padZero month.toNat 2}-{padZero day.toNat 2}T{padZero hh.toNat 2}:{padZero mm.toNat 2}:{padZero ss.toNat 2}"

end FstSpec.Dates
