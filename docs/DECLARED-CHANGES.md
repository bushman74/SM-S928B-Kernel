# Declared changes — everything we do to Samsung's kernel on purpose

The project is **Vanilla+**: Samsung's kernel, left as Samsung wrote it, plus a short list of
deliberate changes. This file is that list. Anything that differs from the vanilla tree, or from
Samsung's stock config, and is not listed here, is a bug — the gates fail on it.

The `vanilla` branch holds Samsung's own source untouched (one import commit per drop). Everything
else — `docs/`, `scripts/`, `.github/` — is ours and is not part of the kernel.

## The register

| # | What changed | Where | Why | Recorded in the gates as | State |
|---|---|---|---|---|---|
| 1 | Seven protections switched off: UH, RKP, KDP, SECURITY_DEFEX, PROCA, FIVE, MODULE_SIG_PROTECT | `gki_defconfig` | the reason this project exists — see `docs/FACTS.md` §0.3–§0.5 | `ALLOW_RE` in `check-defconfig-parity.sh` and `check-config-parity.sh` | built, flashed, verified on the phone |
| 2 | Default zram compressor becomes `zstd` instead of `lzo-rle` | `gki_defconfig` (`CONFIG_ZRAM_DEF_COMP_ZSTD=y`) | owner's request, 2026-12-05 | `DECLARED_RE` (defconfig gate) and `ZRAM_ALLOW_RE` + `ZRAM_DEF=zstd` (config gate) | in tree; not built yet |
| 3 | Thin LTO instead of none | workflow input `lto`, passed by `build.sh` (no tree change) | owner's choice; full LTO needs more than 16 GB (see `DECISIONS.md` 2026-12-05) | `LTO_MODE` declared symbols in `check-config-parity.sh` | built, flashed, verified on the phone |
| 4 | Release-string fallback carries the vendor suffix | `scripts/setlocalversion` in `common/` and `msm-kernel/` | Kleaf rewrites `sec_env.mk` from unset variables, so the vendor suffix has to come from the code | build gate in `build.sh` checks the produced banner | built, flashed (banner reads `…abS928BXXS6EZK1`) |
| 5 | Build stamp is Samsung's, not the compile time | `init/Makefile` in `common/` and `msm-kernel/` | `uname -v` must look like the vendor's kernel | build gate in `build.sh` checks the banner | built, flashed |
| 6 | `build_kernel_GKI.sh` executable bit | mode only (`100755`), no content change | the vanilla import lost the bit | not a divergence in content | in tree |
| 7 | kbuild performance backports: fixdep hash tables, `savedcmd_` rename, kallsyms token index and binary tables, modpost mismatch cache, per-object composite map, `depcheck` | both `scripts/` trees: `Kbuild.include`, `Makefile.modfinal`, `Makefile.lib`, `Makefile.build`, `Makefile`, `basic/fixdep.c`, `basic/depcheck.c`, `basic/Makefile`, `kallsyms.c`, `link-vmlinux.sh`, `mod/modpost.c`, `mod/modpost.h` | compilation speed; each commit names its upstream commit in `000exploit/msm8998_msm-4.19` | `check-source-parity.sh` ALLOWED list | in tree; not built |

Nothing else in `kernel_platform/` differs from `vanilla` — `scripts/check-source-parity.sh` fails
if that stops being true.

## How a new change gets added

A change is "declared" only when all four steps exist:

1. a row in this register (what, where, why, and how the gates know about it);
2. permission in the gate that would otherwise fail on it — a config symbol goes into the relevant
   gate's declared list, a source edit goes into `scripts/check-source-parity.sh`;
3. a dated entry in `docs/DECISIONS.md` saying what was rejected and what would falsify the change;
4. evidence: a build that passes the gates, then a flash and a device check before it is described as
   working.

A change that fails any step is not Vanilla+; it is an unrecorded divergence, and the gates will
treat it as a defect.

## Candidates that are not decided yet

Recorded so that nobody mistakes them for work in progress (owner, 2026-12-28):

* **CPU/GPU governor switching.** People report that changing a governor on these phones causes a
  reboot, and that someone found and disabled the guard. Nothing has been investigated here — not
  even which code path does it. It would be a source change, not a config symbol.
* **Undervolting.** Not known to be possible at all on this platform; the voltage tables live in the
  vendor firmware/DT and no stock interface exists. Also a source-level change if it ever happens.

Both would need the full four-step treatment above, plus a source-parity entry naming the files they
touch.
