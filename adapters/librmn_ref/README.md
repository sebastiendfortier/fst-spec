# librmn_ref — Standalone Extracted `librmn` Reference Adapter

Self-contained shared library (`librmn_ref.so`) compiled directly from unmodified upstream `librmn` Fortran sources at `/home/sbf000/ss/librmn` (**tag `20.1.0-b8`**, commit `4c6e3272`), with zero runtime dependency on any `/fs/ssm` `librmn` package.

## Extracted Files (`src/`)

- `common_mod.F90` ← `src/base/common_mod.F90`
- `datec.f` ← `src/base/datec.f`
- `jdatec.f` ← `src/base/jdatec.f`
- `moduledate.F90` ← `src/base/moduledate.F90`
- `convert_ip123.f90` ← `src/fst/convert_ip123.f90`
- `convip_plus.f90` ← `src/fst/convip_plus.f90`
- `rmn/{convip_plus.inc,convert_ip123.inc,rmn_date.inc}` ← `src/PUBLIC_INCLUDES/rmn/`
- `app_stub.f90` — minimal no-op `module app` (`lib_log`) and `set_user_lock` stubs

## Build

```bash
./build.sh
```
