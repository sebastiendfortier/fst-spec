import FstSpec.Dates

namespace FstSpec.Key72

/-- Exact bitfield widths of a 72-byte (18 x 32-bit word) FST98 directory entry. -/
structure RawKey72 where
  dltf       : BitVec 1
  lng24      : BitVec 24
  addr       : BitVec 32
  deet       : BitVec 24
  nbits      : BitVec 8
  ni         : BitVec 32
  grtypByte  : BitVec 8
  nj         : BitVec 32
  datyp      : BitVec 8
  nk         : BitVec 20
  npas       : BitVec 26
  ig1        : BitVec 24
  ig2        : BitVec 24
  ig3        : BitVec 24
  ig4        : BitVec 24
  etik15     : BitVec 30
  etik6a     : BitVec 30
  etikbc     : BitVec 12
  typvarBits : BitVec 12
  nomvarBits : BitVec 24
  ip1        : BitVec 28
  ip2        : BitVec 28
  ip3        : BitVec 28
  dateStamp  : BitVec 32
  deriving DecidableEq, Repr

/-- The 18 big-endian 32-bit words of a 72-byte FST98 directory entry. -/
structure Words18 where
  w0  : BitVec 32
  w1  : BitVec 32
  w2  : BitVec 32
  w3  : BitVec 32
  w4  : BitVec 32
  w5  : BitVec 32
  w6  : BitVec 32
  w7  : BitVec 32
  w8  : BitVec 32
  w9  : BitVec 32
  w10 : BitVec 32
  w11 : BitVec 32
  w12 : BitVec 32
  w13 : BitVec 32
  w14 : BitVec 32
  w15 : BitVec 32
  w16 : BitVec 32
  w17 : BitVec 32
  deriving DecidableEq, Repr

/-- Pack a `RawKey72` into 18 32-bit words (matching `librmn` `qstdir.h` bit layout). -/
def packWords (k : RawKey72) : Words18 :=
  let niA : BitVec 24 := k.ni.extractLsb' 0 24
  let niB : BitVec 8  := k.ni.extractLsb' 24 8
  let njA : BitVec 24 := k.nj.extractLsb' 0 24
  let njB : BitVec 4  := k.nj.extractLsb' 24 4
  let njC : BitVec 4  := k.nj.extractLsb' 28 4
  let ig2A : BitVec 8 := k.ig2.extractLsb' 16 8
  let ig2B : BitVec 8 := k.ig2.extractLsb' 8 8
  let ig2C : BitVec 8 := k.ig2.extractLsb' 0 8
  { w0  := k.dltf ++ (0#7) ++ k.lng24
  , w1  := k.addr
  , w2  := k.deet ++ k.nbits
  , w3  := niA ++ k.grtypByte
  , w4  := njA ++ k.datyp
  , w5  := k.nk ++ (0#12)
  , w6  := k.npas ++ (0#6)
  , w7  := k.ig4 ++ ig2A
  , w8  := k.ig1 ++ ig2B
  , w9  := k.ig3 ++ ig2C
  , w10 := k.etik15 ++ (0#2)
  , w11 := k.etik6a ++ (0#2)
  , w12 := k.etikbc ++ k.typvarBits ++ niB
  , w13 := k.nomvarBits ++ (0#8)
  , w14 := k.ip1 ++ (0#4)
  , w15 := k.ip2 ++ njB
  , w16 := k.ip3 ++ njC
  , w17 := k.dateStamp }

/-- Unpack 18 32-bit words into `RawKey72`. -/
def unpackWords (w : Words18) : RawKey72 :=
  let niA : BitVec 24 := w.w3.extractLsb' 8 24
  let niB : BitVec 8  := w.w12.extractLsb' 0 8
  let njA : BitVec 24 := w.w4.extractLsb' 8 24
  let njB : BitVec 4  := w.w15.extractLsb' 0 4
  let njC : BitVec 4  := w.w16.extractLsb' 0 4
  let ig2A : BitVec 8 := w.w7.extractLsb' 0 8
  let ig2B : BitVec 8 := w.w8.extractLsb' 0 8
  let ig2C : BitVec 8 := w.w9.extractLsb' 0 8
  { dltf       := w.w0.extractLsb' 31 1
  , lng24      := w.w0.extractLsb' 0 24
  , addr       := w.w1
  , deet       := w.w2.extractLsb' 8 24
  , nbits      := w.w2.extractLsb' 0 8
  , ni         := niB ++ niA
  , grtypByte  := w.w3.extractLsb' 0 8
  , nj         := njC ++ njB ++ njA
  , datyp      := w.w4.extractLsb' 0 8
  , nk         := w.w5.extractLsb' 12 20
  , npas       := w.w6.extractLsb' 6 26
  , ig1        := w.w8.extractLsb' 8 24
  , ig2        := ig2A ++ ig2B ++ ig2C
  , ig3        := w.w9.extractLsb' 8 24
  , ig4        := w.w7.extractLsb' 8 24
  , etik15     := w.w10.extractLsb' 2 30
  , etik6a     := w.w11.extractLsb' 2 30
  , etikbc     := w.w12.extractLsb' 20 12
  , typvarBits := w.w12.extractLsb' 8 12
  , nomvarBits := w.w13.extractLsb' 8 24
  , ip1        := w.w14.extractLsb' 4 28
  , ip2        := w.w15.extractLsb' 4 28
  , ip3        := w.w16.extractLsb' 4 28
  , dateStamp  := w.w17 }

private def beU32 (b : ByteArray) (off : Nat) : BitVec 32 :=
  let b0 := BitVec.ofNat 32 (b.get! off).toNat
  let b1 := BitVec.ofNat 32 (b.get! (off + 1)).toNat
  let b2 := BitVec.ofNat 32 (b.get! (off + 2)).toNat
  let b3 := BitVec.ofNat 32 (b.get! (off + 3)).toNat
  (b0 <<< 24) ||| (b1 <<< 16) ||| (b2 <<< 8) ||| b3

def wordsOfBytes (b : ByteArray) : Except String Words18 :=
  if b.size != 72 then
    Except.error s!"expected 72 bytes, got {b.size}"
  else
    Except.ok
      { w0  := beU32 b 0,  w1  := beU32 b 4,  w2  := beU32 b 8,  w3  := beU32 b 12
      , w4  := beU32 b 16, w5  := beU32 b 20, w6  := beU32 b 24, w7  := beU32 b 28
      , w8  := beU32 b 32, w9  := beU32 b 36, w10 := beU32 b 40, w11 := beU32 b 44
      , w12 := beU32 b 48, w13 := beU32 b 52, w14 := beU32 b 56, w15 := beU32 b 60
      , w16 := beU32 b 64, w17 := beU32 b 68 }

private def sixbitChar (packed : Nat) (shift : Nat) : Char :=
  Char.ofNat (((packed >>> shift) &&& 0x3F) + 32)

private def trimRightSpaces (cs : List Char) : List Char :=
  (cs.reverse.dropWhile (· == ' ')).reverse

private def sixbitChars (packed : Nat) (n : Nat) : List Char :=
  (List.range n).map fun i => sixbitChar packed ((n - 1 - i) * 6)

/-- Decode 12-char `etiket` by assembling all 12 chars first, then stripping trailing spaces (D4). -/
def decodeEtiket (e15 e6a ebc : BitVec 32) : String :=
  let all := sixbitChars e15.toNat 5 ++ sixbitChars e6a.toNat 5 ++ sixbitChars ebc.toNat 2
  String.ofList (trimRightSpaces all)

def decodeSixbit (packed n : Nat) : String :=
  String.ofList (trimRightSpaces (sixbitChars packed n))

structure DecodedKey72 where
  dltf   : Nat
  lng    : Nat
  addr   : Nat
  deet   : Nat
  nbits  : Nat
  ni     : Nat
  nj     : Nat
  nk     : Nat
  grtyp  : String
  datyp  : Nat
  npas   : Nat
  ig1    : Nat
  ig2    : Nat
  ig3    : Nat
  ig4    : Nat
  ip1    : Nat
  ip2    : Nat
  ip3    : Nat
  nomvar : String
  typvar : String
  etiket : String
  datev  : Int
  dateo  : Int
  deriving Repr, DecidableEq

def decodeKey72 (b : ByteArray) : Except String DecodedKey72 := do
  let w ← wordsOfBytes b
  let k := unpackWords w
  let dateStampI : Int := k.dateStamp.toInt
  let datev := FstSpec.Dates.datevFromStamp dateStampI
  let deetN := k.deet.toNat
  let npasN := k.npas.toNat
  let dateo := FstSpec.Dates.originDate datev deetN npasN
  let grtypStr :=
    if k.grtypByte.toNat == 0 then " "
    else String.singleton (Char.ofNat k.grtypByte.toNat)
  Except.ok
    { dltf   := k.dltf.toNat
    , lng    := k.lng24.toNat * 2
    , addr   := k.addr.toNat
    , deet   := deetN
    , nbits  := k.nbits.toNat
    , ni     := k.ni.toNat
    , nj     := k.nj.toNat
    , nk     := k.nk.toNat
    , grtyp  := grtypStr
    , datyp  := k.datyp.toNat
    , npas   := npasN
    , ig1    := k.ig1.toNat
    , ig2    := k.ig2.toNat
    , ig3    := k.ig3.toNat
    , ig4    := k.ig4.toNat
    , ip1    := k.ip1.toNat
    , ip2    := k.ip2.toNat
    , ip3    := k.ip3.toNat
    , nomvar := decodeSixbit k.nomvarBits.toNat 4
    , typvar := decodeSixbit k.typvarBits.toNat 2
    , etiket := decodeEtiket (BitVec.ofNat 32 k.etik15.toNat) (BitVec.ofNat 32 k.etik6a.toNat) (BitVec.ofNat 32 k.etikbc.toNat)
    , datev  := datev
    , dateo  := dateo }

end FstSpec.Key72
