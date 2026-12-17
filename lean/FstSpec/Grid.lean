namespace FstSpec.Grid

/-!
Layer 5: Horizontal Grid Descriptors (`cigaxg` / `cxgaig`), Tic-Tac Association,
`#` Tile Slicing, and `U` Yin-Yang `^>` Vercode-1 Layout.

Locked decisions:
- D22: `cigaxg`/`cxgaig`/`xyfll`/`llfxy` use IEEE-754 `real32` (`Float32`) arithmetic
  matching `librmn 20.1.0-b8` (`igaxg.f90`, `cxgaig.F90`, `xyfll.F`, `llfxy.F90`,
  `rmn_base_const.F`).
- D23: All 10 `cigaxg`/`cxgaig` grid types (`N`, `S`, `C`, `A`, `B`, `G`, `L`, `H`, `E`, `+`).
- D24: Tic-tac (`>>`/`^^`) linkage, `#` 1-based `ig3`/`ig4` windowing, `U` `^>` vercode-1 layout.
-/

@[inline] def f32 (x : Float) : Float32 := x.toFloat32

/-- `librmn` `rmn_base_const.F`: `dgtord = 1.7453292519943e-2` (real32). -/
def dgtord32 : Float32 := f32 1.7453292519943e-2

/-- `librmn` `rmn_base_const.F`: `rdtodg = 57.295779513082` (real32). -/
def rdtodg32 : Float32 := f32 57.295779513082

/-- `librmn` `xyfll.F` / `llfxy.F90`: `1.866025 * 6.371e6` (real32). -/
def psScale60_32 : Float32 := f32 1.866025
def psEarthRadius32 : Float32 := f32 6.371e6

@[inline] def intToF32 (i : Int) : Float32 :=
  if i >= 0 then f32 (Float.ofNat i.toNat)
  else f32 (-(Float.ofNat (-i).toNat))

@[inline] def f32ToTruncInt (x : Float32) : Int :=
  let f := x.toFloat
  if f >= 0.0 then Int.ofNat f.toUInt64.toNat
  else -Int.ofNat (-f).toUInt64.toNat

/-- Fortran `nint` in `real32`: nearest integer, ties away from zero. -/
def nint32 (x : Float32) : Int :=
  if x >= f32 0.0 then f32ToTruncInt (x + f32 0.5)
  else f32ToTruncInt (x - f32 0.5)

/-- `nint` in `real64` (used by `cxgaig '+'`). -/
def nint64 (x : Float) : Int :=
  if x >= 0.0 then Int.ofNat (x + 0.5).toUInt64.toNat
  else -Int.ofNat ((-x) + 0.5).toUInt64.toNat

/-- `librmn` `xyfll.F`: geographic `(dlat, dlon)` → pole-relative PS `(x, y)` in `Float32`. -/
def xyfll32 (dlat dlon d60 dgrw : Float32) (nhem : Int) : Float32 × Float32 :=
  let re := psScale60_32 * psEarthRadius32 / d60
  let glon := if nhem == 2 then -dlon else dlon
  let glat := if nhem == 2 then -dlat else dlat
  let rlon := dgtord32 * (glon + dgrw)
  let rlat := dgtord32 * glat
  let sinlat := Float32.sin rlat
  let r := re * Float32.sqrt ((f32 1.0 - sinlat) / (f32 1.0 + sinlat))
  (r * Float32.cos rlon, r * Float32.sin rlon)

/-- `librmn` `llfxy.F90`: pole-relative PS `(x, y)` → geographic `(dlat, dlon)` in `Float32`. -/
def llfxy32 (x y d60 dgrw : Float32) (nhem : Int) : Float32 × Float32 :=
  let re := psScale60_32 * psEarthRadius32 / d60
  let re2 := re * re
  let (dlat0, dlon0) :=
    if x == f32 0.0 && y == f32 0.0 then
      (f32 90.0, f32 0.0)
    else
      let dlon1 :=
        if x == f32 0.0 then
          if y >= f32 0.0 then f32 90.0 else f32 (-90.0)
        else
          let base := Float32.atan (y / x) * rdtodg32
          if x < f32 0.0 then
            base + (if y >= f32 0.0 then f32 180.0 else f32 (-180.0))
          else base
      let dlon2 := dlon1 - dgrw
      let dlon3 := if dlon2 > f32 180.0 then dlon2 - f32 360.0 else dlon2
      let dlon4 := if dlon3 < f32 (-180.0) then dlon3 + f32 360.0 else dlon3
      let r2 := x * x + y * y
      let dlat1 := Float32.asin ((re2 - r2) / (re2 + r2)) * rdtodg32
      (dlat1, dlon4)
  if nhem == 2 then (-dlat0, -dlon0) else (dlat0, dlon0)

/-- Pure integer bit-unpacking for `'E'`-grid `ig1..ig4` → `(lg1, lg3, lg2, lg4)`. -/
def unpackEgridInts (ig1 ig2 ig3 ig4 : Int) : Int × Int × Int × Int :=
  let i2b1 := ig3 % 4
  let lg3_0 := ig3 / 4
  let lg1 := ig1 * 4 + i2b1
  let i2b2 := ig4 % 4
  let lg4 := ig4 / 4
  let lg2_0 := ig2 * 4 + i2b2
  let lg2 := if lg2_0 > 3600 then lg2_0 - 7201 else lg2_0
  let lg3 := if lg3_0 < 3559 then lg3_0 + 16384 else lg3_0
  (lg1, lg3, lg2, lg4)

/-- `librmn` `igaxg.f90` (`cigaxg`) in `Float32` for all 10 grid types. -/
def cigaxg (grtyp : Char) (ig1 ig2 ig3 ig4 : Int) :
    Option (Float32 × Float32 × Float32 × Float32) :=
  match grtyp with
  | 'N' | 'S' =>
    if ig4 < 32768 then
      let xg1 := intToF32 ig2 * f32 0.1
      let xg2 := intToF32 ig1 * f32 0.1
      let xg3 := intToF32 ig4 * f32 100.0
      let xg4 := intToF32 ig3 * f32 0.01
      some (xg1, xg2, xg3, xg4)
    else
      let jg4_0 := ig4 - 32768
      let (xg3, jg3) :=
        if ig3 > 32767 then (intToF32 ig1 * f32 100.0 * f32 10.0, ig3 - 32768)
        else (intToF32 ig1 * f32 100.0, ig3)
      let xg4_0 := intToF32 ig2 * f32 0.1
      let (xg4, jg4) :=
        if jg4_0 > 16383 then (f32 360.0 - xg4_0, jg4_0 - 16384)
        else (xg4_0, jg4_0)
      let dlat := f32 90.0 - (intToF32 jg4 * f32 180.0 / f32 16383.0)
      let dlon := intToF32 jg3 * f32 360.0 / f32 32767.0
      let ihem : Int := if grtyp == 'S' then 2 else 1
      let (x, y) := xyfll32 dlat dlon xg3 xg4 ihem
      some (f32 1.0 - x, f32 1.0 - y, xg3, xg4)
  | 'C' =>
    let xg1 := intToF32 ig3 * f32 0.01 - f32 90.0
    let xg2 := intToF32 ig4 * f32 0.01
    let xg3 := f32 180.0 / intToF32 ig1
    let xg4 := f32 360.0 / intToF32 ig2
    some (xg1, xg2, xg3, xg4)
  | 'A' | 'B' | 'G' =>
    some (intToF32 ig1, intToF32 ig2, f32 0.0, f32 0.0)
  | 'L' =>
    let xg1 := intToF32 ig3 * f32 0.01 - f32 90.0
    let xg2 := intToF32 ig4 * f32 0.01
    let xg3 := intToF32 ig1 * f32 0.01
    let xg4 := intToF32 ig2 * f32 0.01
    some (xg1, xg2, xg3, xg4)
  | 'H' =>
    let xg1 := intToF32 ig3
    let xg2 := f32 0.01 * intToF32 ig4 - f32 90.0
    let xg3 := intToF32 (500 * ig2)
    let xg4 := intToF32 ig1 * f32 0.2
    some (xg1, xg2, xg3, xg4)
  | 'E' =>
    let (lg1, lg3, lg2, lg4) := unpackEgridInts ig1 ig2 ig3 ig4
    let xg1 := f32 ((Float.ofInt lg1 - 3600.0) / 40.0)
    let xg2 := f32 ((Float.ofInt lg3 - 3600.0) / 40.0)
    let xg3 := f32 (Float.ofInt lg2 / 40.0)
    let xg4 := f32 (Float.ofInt lg4 / 40.0)
    some (xg1, xg2, xg3, xg4)
  | '+' =>
    let xg1_0 := Float.ofInt ig3 * 0.01 - 100.0
    let xg1_8 := if ig1 != 0 then xg1_0 + Float.ofInt (ig1 - 1000) * 0.00001 else xg1_0
    let xg2_0 := Float.ofInt ig4 * 0.01
    let xg2_8 := if ig2 != 0 then xg2_0 + Float.ofInt (ig2 - 1000) * 0.00001 else xg2_0
    some (f32 xg1_8, f32 xg2_8, f32 0.0, f32 0.0)
  | _ => none

private partial def wrapMod (x step : Int) : Int :=
  if x < 0 then wrapMod (x + step) step else x

private partial def wrapModF32 (x step : Float32) : Float32 :=
  if x < f32 0.0 then wrapModF32 (x + step) step else x

/-- `librmn` `cxgaig.F90` (`cxgaig`) in `Float32` for all 10 grid types. -/
def cxgaig (grtyp : Char) (xg1 xg2 xg3 xg4 : Float32) :
    Option (Int × Int × Int × Int) :=
  match grtyp with
  | 'N' | 'S' =>
    let ig1_0 := nint32 (xg2 * f32 10.0)
    let ig2_0 := nint32 (xg1 * f32 10.0)
    let ig3_0 := wrapMod (nint32 (xg4 * f32 100.0)) 36000
    let ig4_0 := nint32 (xg3 * f32 0.01)
    if ig1_0 < 0 || ig2_0 < 0 || ig1_0 > 2047 || ig2_0 > 2047 || ig4_0 > 32000 then
      let (ig3_1, ig1) :=
        if xg3 > f32 204700.0 then (32768, nint32 (xg3 * f32 0.001))
        else (0, nint32 (xg3 * f32 0.01))
      let ig2_1 := nint32 (xg4 * f32 10.0)
      let (ig2_2, ig4_1) :=
        if ig2_1 < 0 then (-ig2_1, 32768 + 16384)
        else (ig2_1, 32768)
      let (ig2, ig4_2) :=
        if ig2_2 > 1800 then (Int.natAbs (ig2_2 - 3600) |> Int.ofNat, ig4_1 + 16384)
        else (ig2_2, ig4_1)
      let ihem : Int := if grtyp == 'S' then 2 else 1
      let (dlat0, dlon0) := llfxy32 (f32 1.0 - xg1) (f32 1.0 - xg2) xg3 xg4 ihem
      let dlat := f32 90.0 - dlat0
      let dlon := if dlon0 < f32 0.0 then dlon0 + f32 360.0 else dlon0
      let ig3 := ig3_1 + nint32 (dlon * f32 32767.0 / f32 360.0)
      let ig4 := ig4_2 + nint32 (dlat * f32 16383.0 / f32 180.0)
      some (ig1, ig2, ig3, ig4)
    else
      some (ig1_0, ig2_0, ig3_0, ig4_0)
  | 'A' | 'B' | 'G' =>
    some (nint32 xg1, nint32 xg2, 0, 0)
  | 'C' =>
    let ig1 := nint32 (f32 180.0 / xg3)
    let ig2 := nint32 (f32 360.0 / xg4)
    let ig3 := nint32 ((f32 90.0 + xg1) * f32 100.0)
    let ig4 := wrapMod (nint32 (xg2 * f32 100.0)) 36000
    some (ig1, ig2, ig3, ig4)
  | 'H' =>
    let ig1 := wrapMod (nint32 (f32 5.0 * xg4)) 1800
    let ig2 := nint32 (f32 0.002 * xg3)
    let ig3 := nint32 xg1
    let ig4 := nint32 (f32 100.0 * (f32 90.0 + xg2))
    some (ig1, ig2, ig3, ig4)
  | 'L' =>
    let ig1 := nint32 (xg3 * f32 100.0)
    let ig2 := nint32 (xg4 * f32 100.0)
    let ig3 := nint32 ((f32 90.0 + xg1) * f32 100.0)
    let ig4 := wrapMod (nint32 (xg2 * f32 100.0)) 36000
    some (ig1, ig2, ig3, ig4)
  | 'E' =>
    let xxg2 := wrapModF32 xg2 (f32 360.0)
    let xxg4 := wrapModF32 xg4 (f32 360.0)
    let lg1 := nint32 ((xg1 + f32 90.0) * f32 40.0)
    let lg2_0 := nint32 (xg3 * f32 40.0)
    let lg3_0 := nint32 ((xxg2 + f32 90.0) * f32 40.0)
    let lg3 := if lg3_0 >= 16384 then lg3_0 - 16384 else lg3_0
    let lg4 := nint32 (xxg4 * f32 40.0)
    let i2b1 := lg1 % 4
    let ig1 := lg1 / 4
    let ig3 := lg3 * 4 + i2b1
    let lg2 := if lg2_0 < 0 then lg2_0 + 7201 else lg2_0
    let i2b2 := lg2 % 4
    let ig2 := lg2 / 4
    let ig4 := lg4 * 4 + i2b2
    some (ig1, ig2, ig3, ig4)
  | '+' =>
    let xlat8 := xg1.toFloat
    let xlon8_0 := xg2.toFloat
    let xlon8 := if xlon8_0 < 0.0 then xlon8_0 + 360.0 else xlon8_0
    let ig3 := nint64 ((xlat8 + 100.0) * 100.0)
    let ig4 := nint64 (xlon8 * 100.0)
    let ig1 := nint64 ((xlat8 + 100.0) * 100000.0) - ig3 * 1000 + 1000
    let ig2 := nint64 (xlon8 * 100000.0) - ig4 * 1000 + 1000
    some (ig1, ig2, ig3, ig4)
  | _ => none

/-!
## D24: Tic-Tac (`>>` / `^^`) Association, `#` Tile Slicing, `U` `^>` Vercode-1
-/

/-- Tic-tac (`>>`/`^^`) linkage between a data record's `(ig1, ig2, ig3)` and an axis record's `(ip1, ip2, ip3)`. -/
def tictacMatches (fieldGrtyp : Char) (ig1 ig2 ig3 axisIp1 axisIp2 axisIp3 : Int) : Bool :=
  match fieldGrtyp with
  | 'Z' | 'Y' | 'U' | 'O' | 'X' =>
    ig1 == axisIp1 && ig2 == axisIp2 && ig3 == axisIp3
  | '#' =>
    ig1 == axisIp1 && ig2 == axisIp2
  | _ => false

/-- 1-based `#` tile `(ig3, ig4)` windowing into parent `(parentNi, parentNj)` axes → 0-based `[i0, i1), [j0, j1)`. -/
def hashTileSliceBounds (parentNi parentNj tileNi tileNj ig3 ig4 : Int) :
    Option ((Nat × Nat) × (Nat × Nat)) :=
  if ig3 < 1 || ig4 < 1 || tileNi < 1 || tileNj < 1 then none
  else
    let i0 := (ig3 - 1).toNat
    let j0 := (ig4 - 1).toNat
    let i1 := i0 + tileNi.toNat
    let j1 := j0 + tileNj.toNat
    if Int.ofNat i1 <= parentNi && Int.ofNat j1 <= parentNj then
      some ((i0, i1), (j0, j1))
    else none

structure YinYangSubgrid where
  ni : Nat
  nj : Nat
  xlat1 : Float
  xlon1 : Float
  xlat2 : Float
  xlon2 : Float
  ax : Array Float
  ay : Array Float
  deriving Repr

/-- Parse `^>` vercode-1 payload (`librmn` `Lire_enrUvercode1` / `fstd2nc` / `boreal-io`). -/
def parseYinYangCaretV1 (flat : Array Float) : Option (Array YinYangSubgrid) := do
  if flat.size < 6 then none
  let nsub := flat[2]!.toUInt64.toNat
  if nsub < 1 then none
  let mut idx : Nat := 5
  let mut out : Array YinYangSubgrid := #[]
  for _ in [0:nsub] do
    if idx + 10 > flat.size then none
    let sni := flat[idx]!.toUInt64.toNat
    let snj := flat[idx + 1]!.toUInt64.toNat
    let need := 10 + sni + snj
    if idx + need > flat.size then none
    let xlat1 := flat[idx + 6]!
    let xlon1 := flat[idx + 7]!
    let xlat2 := flat[idx + 8]!
    let xlon2 := flat[idx + 9]!
    let ax := flat.extract (idx + 10) (idx + 10 + sni)
    let ay := flat.extract (idx + 10 + sni) (idx + need)
    out := out.push { ni := sni, nj := snj, xlat1, xlon1, xlat2, xlon2, ax, ay }
    idx := idx + need
  some out

end FstSpec.Grid
