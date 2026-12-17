namespace FstSpec.Vgrid

/-!
Layer 6: Vertical Coordinates (`vgrid` / `!!` / `!!SF` / `HY` / SLEVE `21001`–`21002`).

Locked decisions:
- D25: Core algebra in IEEE-754 `float64` (`Float`), matching `libvgrid` `Cvgd_levels_8` / `VTBL`
  and `aether` (`vertical/_levels.py`). Optional `Float.toFloat32` cast for `boreal-io` `PX` hPa.
- D26: Formalizes `vcodeFromKindVersion`, `orientBangBangDims`, `hybrid5001AB`,
  `hybridPressureAB`, `hybridPressureABC` (with `P0LS -> P0` fallback), `sleveHeightABC`,
  and surface-force predicates (`|hyb - 1| < 1e-6` for kind 5, `|hyb| < 1e-6` for kind 21).
- D27: `group5005` is an application-layer `spooki`/`fstpy` convention and is excluded from L6.
-/

def vcodeFromKindVersion (kind version : Int) : Int :=
  kind * 1000 + version

def vctypeStringFromVcode (vcode : Int) : String :=
  match vcode with
  | 1001 => "SIGMA_1001"
  | 1002 => "ETA_1002"
  | 2001 => "PRESSURE_2001"
  | 4001 => "HEIGHT_4001"
  | 5001 => "HYBRID_5001"
  | 5002 => "HYBRID_5002"
  | 5003 => "HYBRID_5003"
  | 5004 => "HYBRID_5004"
  | 5005 => "HYBRID_5005"
  | 5100 => "HYBRID_5100"
  | 21001 => "SLEVE_21001"
  | 21002 => "SLEVE_21002"
  | _ =>
    let kind := vcode / 1000
    if kind == 21 then s!"SLEVE_{vcode}"
    else if kind == 5 || (5000 <= vcode && vcode < 5200) then s!"HYBRID_{vcode}"
    else if kind == 1 then s!"SIGMA_{vcode}"
    else if kind == 2 then s!"PRESSURE_{vcode}"
    else if kind == 4 then s!"HEIGHT_{vcode}"
    else s!"UNKNOWN_{vcode}"

/-- `true` if a 2D `!!` table `(rows, cols)` must be transposed so coefficient axis is first. -/
def orientBangBangDims (rows cols : Nat) (v01 : Float) : Bool :=
  if cols == 4 && rows != 4 && (v01 - 100.0).abs < 0.5 then true
  else if rows == 3 && cols == 4 && (v01 - 100.0).abs < 0.5 then true
  else if rows == 3 || rows == 4 then false
  else if cols == 3 || cols == 4 then true
  else if rows < 3 && cols >= 3 then true
  else false

/-- `VCODE 5001` (`HY`): `a` in `pref` units, `b` dimensionless (`eta > 1` scaled `/ 10000`). -/
def hybrid5001AB (eta ptop pref rcoef : Float) : Option (Float × Float) :=
  if pref == 0.0 then none
  else
    let etaScaled := if eta > 1.0 then eta / 10000.0 else eta
    let etatop := ptop / pref
    let denom := 1.0 - etatop
    let term := if etaScaled > etatop then etaScaled - etatop else 0.0
    let b := if denom != 0.0 then Float.pow (term / denom) rcoef else 0.0
    let a := pref * (etaScaled - b)
    some (a, b)

/-- `VCODE 5002 / 5005`: `P(hPa) = exp(a + b * ln(P0_hPa * 100 / pref_Pa)) / 100`. -/
def hybridPressureAB (a b p0Hpa prefPa : Float) : Option Float :=
  if p0Hpa <= 0.0 || prefPa <= 0.0 then none
  else
    let s := Float.log (p0Hpa * 100.0 / prefPa)
    some (Float.exp (a + b * s) / 100.0)

/-- `VCODE 5100`: `P(hPa)` with `P0LS -> P0` fallback when `p0LsHpa = none` (`aether`/`spooki` `#37`). -/
def hybridPressureABC (a b c p0Hpa : Float) (p0LsHpa : Option Float) (prefPa : Float) : Option Float :=
  let p0ls := p0LsHpa.getD p0Hpa
  if p0Hpa <= 0.0 || p0ls <= 0.0 || prefPa <= 0.0 then none
  else
    let s := Float.log (p0Hpa * 100.0 / prefPa)
    let sl := Float.log (p0ls * 100.0 / prefPa)
    some (Float.exp (a + b * s + c * sl) / 100.0)

/-- `VCODE 21001 / 21002` (SLEVE): height `z = a + b * zs + c * zls` (`zls -> zs` fallback). -/
def sleveHeightABC (a b c zs : Float) (zls : Option Float) : Float :=
  a + b * zs + c * (zls.getD zs)

/-- `aether` surface-force mask for pressure `5005`/`5100` (`|hyb - 1| < 1e-6`, `kind == 5`). -/
def isSurfaceForcePressure (hyb : Float) (kind : Int) : Bool :=
  (hyb - 1.0).abs < 1.0e-6 && kind == 5

/-- `aether` surface-force mask for height `21001`/`21002` (`|hyb| < 1e-6`, `kind == 21`). -/
def isSurfaceForceHeight (hyb : Float) (kind : Int) : Bool :=
  hyb.abs < 1.0e-6 && kind == 21

end FstSpec.Vgrid
