# How the YuzakiKokuban S24 kernel compares with ours

Read on 2026-12-28, read-only. The other project is
<https://github.com/YuzakiKokuban/android_kernel_samsung_sm8650> — a flat 6.1 tree for the SM8650
(S24 Snapdragon) family. Its build logic is not in that repository: a workflow there triggers
`YuzakiKokuban/Kokuban_Kernel_CI_Center`, where `configs/projects.json` holds the entry `s24_sm8650`
and `ci_core_rs/src/build.rs` applies it.

The two projects solve the same problem — boot Samsung's open-source kernel with its protections
switched off — but they switch off a different set, and they solve two problems we do not have at all:
they build their own modules and they build root into the kernel.

## What each project turns off

Sources: our `gki_defconfig` and `docs/baseline/config-S928BXXU6EZIF.stock`; their
`arch/arm64/configs/defconfig` and the `disable_security` list in `configs/projects.json`.

| Symbol | Samsung stock | Ours | Kokuban |
|---|---|---|---|
| `UH` | y | off | off |
| `RKP` | y | off | off |
| `KDP` | y | off | off |
| `SECURITY_DEFEX` | y | off | off |
| `FIVE` | y | off | off |
| `PROCA` | y | off | off in effect — see below |
| `GAF` | y | off | off in effect |
| `INTEGRITY` (the whole integrity subsystem: IMA, EVM, signature verification) | y | **on** | **off** |
| `MODULE_SIG_PROTECT` | y | **off** | **on** |
| `MODULE_SIG` / `MODULE_SIG_FORCE` | y / not set | y / not set | y / not set |
| `SECURITY_SEATD` | y | y | not listed in their defconfig |
| `SECURITY_SELINUX`, `SECURITY_DSMS`, `SECURITY_KUMIHO` | y | y | y |
| `KNOX_NCM` | y | y | y |
| `CFI_CLANG` | y | y | y |
| `TRIM_UNUSED_KSYMS` | y | y | **off** |
| LTO | none | thin | none |

## What the table hides

**They disable six names, not five.** Their `disable_security` list is `UH`, `RKP`, `KDP`,
`SECURITY_DEFEX`, `INTEGRITY`, `FIVE`. The extra one is `INTEGRITY`: they turn off the kernel's whole
integrity subsystem, while we leave it on and only remove FIVE, the component that sits on top of it.
In our build the three generic capabilities FIVE selects (`INTEGRITY_SIGNATURE`,
`INTEGRITY_ASYMMETRIC_KEYS`, `INTEGRITY_TRUSTED_KEYRING`) are off; the subsystem itself is not.

**PROCA is written as `=y` in their defconfig but cannot be built.** `PROCA` has `depends on FIVE`
(`security/samsung/proca/Kconfig:7`), so once FIVE is disabled the symbol drops out during the config
pass. The same chain takes `GAF` with it, because `GAF` defaults to y only when `PROCA` or `FIVE` is
set (`security/samsung/proca/gaf/Kconfig:3`). Our result is the same; only the route differs.

**`MODULE_SIG_PROTECT` stays on for them and cannot stay on for us.** When we left it on, our
self-signed kernel refused Samsung's own signed GKI modules and Wi-Fi, Bluetooth and NFC stopped
loading (`docs/FACTS.md` §0.3.1). We load Samsung's stock modules against our kernel, so the check
had to go. They compile and ship their own modules from the same tree, signed in the same build, so
the check passes for them. The same reason repeats in the option we keep and they drop:
`TRIM_UNUSED_KSYMS` — leaving it on removes exported symbols that nothing in the build uses, and a
third-party module built against a different tree may need them.

**`SECURITY_SEATD` is not in their defconfig.** It is also not in ours, but our built config has it
`=y` because the vendor fragment sets it. Their flat tree has a single `arch/arm64/configs/defconfig`;
whether some other fragment in their build turns SEATD on was not checked, so this row is
"not listed", not "verified off".

## Things they do that we deliberately do not

* **Root inside the kernel.** They integrate KernelSU ("BakaSU"), patching `fs/exec.c`, `fs/open.c`,
  `fs/stat.c` and `kernel/reboot.c` to add the hooks KSU needs, plus a SUSFS patch and a Hybrid Mount
  overlay. We do nothing of the kind: root arrives as an LKM in `init_boot.img`, and this tree stays
  Samsung's source with only the protections switched off.
* **Their own release identity** (their `localversion_base` is set per project) and their own
  toolchain tarballs.
* **Their own LTO choice**: none, same as Samsung. Ours is thin on the current build.

## Reading caveats

Everything above comes from files in the two repositories on 2026-12-28: their `defconfig`,
`configs/projects.json`, `ci_core_rs/src/build.rs`, the BakaSU patch and hook script; our
`gki_defconfig`, the built config `docs/baseline/config-S928BXXU6EZIF.stock`, and the `FACTS.md`
entries. Their tree was not built and their kernel was not flashed; the "in effect" column for PROCA
and GAF follows from Kconfig `depends on` / `default` rules, not from a build log.
