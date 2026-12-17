# fst-spec

Neutral, executable specification and multi-way differential audit harness for **FST98 / XDF / RSF metadata decoding**.

`fst-spec` serves as the single source of truth across:
- **`lean4-oracle`** (`lean/FstSpec/`, Lean 4.37.0 with machine-checked proofs)
- **`librmn-ref`** (`adapters/librmn_ref/`, standalone extracted `librmn` `20.1.0-b8` Fortran reference — zero `/fs/ssm` link dependency)
- **`fstmeta`** (Rust) — `/home/sbf000/ss/fstmeta`
- **`boreal.io.fst`** (Python) — `/home/sbf000/ss/boreal/boreal-io`
- **`boreal.io.xarray`** (Python) — `/home/sbf000/ss/boreal/boreal-io`
- **`cmc_io_fst`** (Mojo) — `/home/sbf000/ss/boreal/boreal-io/src/mojo/cmc_io_fst`

## Architectural Split

1. **Flat Format Layer (L0–L3):** `librmn` (`20.1.0-b8`) is the single ground truth for byte/bit layouts, `incdatr`/`newdate` date math, and `convip_plus`. No Pandas/NumPy sentinel hacks (`kind=100`, `npas=0`, blanked `pkind`).
2. **Typed Logical / Extended Metadata Layer (L4–L7 + typed helpers):** Uses real typed nulls (`Option<T>` / `null`), explicit tolerances (`is_surface`), and unambiguous rules (`build_interval`, `etiket`, `typvar`, `vgrid`, dictionary/stats).

## Quick Start (6-Way Differential Audit)

1. Build the Lean 4 oracle (`lean/FstSpec` + proofs):

```bash
source /fs/ssm/eccc/cmd/cmds/apps/lean/master/latest/etc/profile.d/lean.sh
cd /home/sbf000/ss/fst-spec/lean
lake build
```

2. Build the standalone extracted `librmn` reference library:

```bash
/home/sbf000/ss/fst-spec/adapters/librmn_ref/build.sh
```

3. Build the Rust `fstmeta` adapter (offline):

```bash
export PATH="$HOME/.rustup/toolchains/stable-x86_64-unknown-linux-gnu/bin:$PATH"
cd /home/sbf000/ss/fst-spec/adapters/rust_fstmeta
cargo build --offline
```

4. Run the 6-way differential harness:

```bash
/home/sbf000/ss/boreal/boreal-io/.pixi/envs/default/bin/python \
  /home/sbf000/ss/fst-spec/harness/run_diff.py --report-only
```

Omit `--report-only` to exit non-zero on any drift (for CI).

## Layout

- `lean/` — Lean 4.37.0 Lake project (`FstSpec/Key72.lean`, `Dates.lean`, `Convip.lean`, `Meta.lean`, `Grid.lean`, `Vgrid.lean`, `Dedup.lean`, `Proofs.lean`, `Main.lean`).
- `spec/oracle-contract.md` — Language-agnostic JSONL stdin→stdout oracle contract.
- `vectors/` — Deterministic JSONL test vectors (`l1_key72.jsonl` .. `l7_dedup.jsonl`).
- `adapters/` — Thin JSONL wrappers (`librmn_ref/`, `rust_fstmeta/`, `python_boreal.py`, `python_aether.py`, `fstpy_ref.py`, `mojo_meta/`).
- `harness/` — Differential runner (`run_diff.py`) and self-contained CI gate (`ci_gate.py`).
- `audit/` — `L1-L3` through `L7` drift reports and `L3-intervals-analysis.md`.

## Companion Formalization (Layer 8 — Payloads)

- **`itsgifnotjiff/librmn-formalization`** (Yordan Radev): Pure Lean 4 formalization of `ECCC-ASTD-MRD/librmn` payload compression, bitstreams, IEEE-754 utilities, and wavelets (`Bits`, `IeeeExtras`, `Lorenzo`, `DwtLgt53`, `Bitstream`, `MoveBlocks`) with zero `sorry`s.
- Together, **`sbf000/fst-spec` (L0–L7 metadata)** and **`librmn-formalization` (L8 payloads)** form a complementary, non-overlapping Lean 4 stack for RPN/FST files.

## License

SPDX-License-Identifier: LGPL-3.0-or-later

See [LICENSE](LICENSE).
