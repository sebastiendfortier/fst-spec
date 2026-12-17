# Lean 4 SSM Packaging & Phase 2 Blueprint

Once the 12 L1–L3 rulings in [`../audit/L1-L3-drift-report.md`](../audit/L1-L3-drift-report.md) are signed off, Phase 2 formalizes them in **Lean 4** as a compiled native oracle (`fst-spec-oracle`) with machine-checked proofs, plugged directly into [`../harness/run_diff.py`](../harness/run_diff.py).

---

## 1. Creating an ECCC SSM Package for Lean 4

Lean 4 official releases (`leanprover/lean4` on GitHub Releases) ship as **self-contained Linux `x86_64` tarballs** (`lean-<ver>-linux.tar.zst`). They include `bin/lean`, `bin/lake`, `bin/leanc`, `lib/lean/`, and an embedded Clang/LLD toolchain — **no internet access is required at compile or proof-check time**.

### Recommended SSM Layout

```text
/fs/ssm/eccc/cmd/cmds/apps/lean/
└── master/
    ├── latest -> lean_4.x.y_linux-x86_64
    └── lean_4.x.y_linux-x86_64/
        ├── bin/          # lean, lake, leanc
        ├── lib/lean/     # precompiled Lean 4 stdlib .olean/.ir
        ├── include/
        └── etc/profile.d/lean.sh   # prepends bin/ to PATH
```

### Packaging Steps (on an internet-enabled build/staging box)

1. Pick a pinned Lean 4 release (e.g., `v4.16.0` or latest stable `4.x.y`) from `https://github.com/leanprover/lean4/releases`.
2. Download and unpack `lean-<ver>-linux.tar.zst` into the SSM package root:
   ```bash
   tar --zstd -xf lean-<ver>-linux.tar.zst -C /path/to/lean_<ver>_linux-x86_64 --strip-components=1
   ```
3. Verify offline execution:
   ```bash
   /path/to/lean_<ver>_linux-x86_64/bin/lean --version
   /path/to/lean_<ver>_linux-x86_64/bin/lake --version
   ```
4. Publish as an SSM package (matching `cargo` / `fstmeta` conventions under `/fs/ssm/eccc/cmd/cmds/apps/lean/master/`) so any developer or CI runner can load it with:
   ```bash
   . r.load.dot /fs/ssm/eccc/cmd/cmds/apps/lean/master/latest
   ```

*(Fallback for local testing before SSM publishing: install `elan` into `~/.elan` and pin `lean-toolchain` in `/home/sbf000/ss/fst-spec/lean/lean-toolchain`.)*

---

## 2. Phase 2 Lean 4 Project Layout (`/home/sbf000/ss/fst-spec/lean/`)

Keep the Lean 4 project self-contained (zero external Mathlib dependency needed for L1–L3; Lean 4 core `Std` / `BitVec` / `ByteArray` / `Lean.Data.Json` are built in):

```text
/home/sbf000/ss/fst-spec/lean/
├── lean-toolchain          # e.g. leanprover/lean4:v4.16.0
├── lakefile.toml           # builds executable `fst-spec-oracle`
├── FstSpec/
│   ├── Key72.lean          # L1: 72-byte big-endian word decode/encode + 6-bit ASCII
│   ├── Dates.lean          # L2: truncated idiv, Julian day, stamp_to_true/true_to_stamp
│   ├── Convip.lean         # L3: convip_plus decode/encode, pkind, is_surface, interval
│   └── Proofs.lean         # Machine-checked theorems over Key72, Dates, Convip
└── Main.lean               # JSONL stdin->stdout oracle matching spec/oracle-contract.md
```

---

## 3. First Theorems to Prove in `FstSpec/Proofs.lean`

1. **L1 `Key72` Bit-Packing Round-Trip (`bv_decide`):**
   - `decode_key72 (encode_key72 k) = some k` for all well-formed `Key72` records (proves no bit-field overlaps across `w0..w17`, including split `ni_a`/`ni_b`, `nj_a`/`nj_b`/`nj_c`, `ig2a`/`ig2b`/`ig2c`, and `etik15`/`etik6a`/`etikbc`).
2. **L1 `etiket` Boundary-Space Preservation:**
   - Spaces at index `4` or `9` are preserved when followed by non-space characters (locks in **D4**).
3. **L2 CMC Date Round-Trip:**
   - `stamp_to_true (true_to_stamp t 0)` recovers `t` for both post-2000 and pre-2000 (including negative `t` — locks in **D5** and verifies **D6**).
4. **L3 `convip` Totality & Bounds:**
   - `decode_ip` never panics for any `Int32` input, and whenever `kind >= 0`, `value` lies within `[low_val kind, hi_val kind]`.
5. **L3 `build_interval` Non-Fabrication:**
   - `build_interval` returns `none` whenever `decode_ip ip3` returns `kind = -1` (locks in **D11**).

---

## 4. Wiring `fst-spec-oracle` into `harness/run_diff.py`

Once `lake build fst-spec-oracle` produces `.lake/build/bin/fst-spec-oracle`, add one line to `ADAPTERS` in `harness/run_diff.py`:

```python
("lean4-oracle", ["/home/sbf000/ss/fst-spec/lean/.lake/build/bin/fst-spec-oracle"]),
```

From that point on, `fstmeta` (Rust), `boreal-io` (Python + Mojo), and any future C/C++/Fortran port are all checked against the **proven Lean 4 oracle** on every run.
