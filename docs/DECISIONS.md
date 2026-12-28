# Decisions

Append-only. Newest at the bottom. Each entry: date, decision, reasoning, and what would
change our mind. Read this before reopening a settled question.

---

## 2026-08-11 — Branch model: `vanilla` + patch series, not per-feature branches

**Decided:** `vanilla` is import-only (one commit per Samsung OSRC drop, tagged by firmware
build string). Our changes live as a rebasable patch series replayed onto it. Build variants
(toolchain, LTO mode) are GitHub Actions workflow inputs.

**Why:** Samsung ships tarballs, not git history, so "vanilla" can only be import commits.
Long-lived feature branches would each need reconciling against every firmware drop; a patch
series replays mechanically and fails loudly when it doesn't apply. Variant-as-branch
multiplies that cost by the number of variants.

**Would change our mind:** if the patch series grows past a few hundred patches and replay
stops being mechanical, a merge-based topic-branch model becomes worth the overhead.

---

## 2026-08-11 — AutoFDO: out of scope

**Decided:** not pursuing AutoFDO.

**Why:** Google publishes kernel AutoFDO profiles for `android16-6.12` and `android15-6.6`,
not `android14-6.1` (our baseline). Their optimization targets `vmlinux`, not the vendor `.ko`
modules where much of this SoC's hot code lives. Self-collecting profiles needs ARM ETE/TRBE
hardware trace via simpleperf (done on Pixel); on retail Snapdragon, CoreSight is commonly
fused off.

**Would change our mind:** `ls /sys/bus/coresight` showing usable trace hardware, plus a 6.1
profile appearing upstream.

---

## 2026-08-11 — Toolchain: reference Clang first, bumps as isolated commits

**Decided:** Phase 1 uses the exact Clang Samsung's scripts reference. Any newer toolchain is
introduced later as its own revertible commit.

**Why:** stock `.ko` we cannot rebuild must still load against our kernel. Compiler, LTO mode,
and CFI settings are ABI-relevant; bundling a toolchain change into another change makes
"modules stopped loading" impossible to attribute.

**Would change our mind:** once every module in `modules.load` is confirmed buildable from
source, the ABI constraint relaxes.

---

## 2026-08-11 — Qualcomm CLO backporting: dropped for now

**Decided:** removed from scope. No CLO remotes, no cherry-picks, no CLO-related files.

**Why:** owner chose to focus on a working, verifiably-booting kernel first.
CLO backporting is high-effort, firmware-coupling-prone, and better attempted once the base is
stable — if at all.

**Would change our mind:** a stable Phase 4 result plus a specific, measured motivation to
backport a scoped subsystem. Reopen with a new entry here first.

---

## 2026-08-11 — Security neutralization in source; only SEANDROIDENFORCE + vbmeta post-build

**Supersedes an earlier draft** that had defaulted PROCA/RKP/KDP/DEFEX to post-build image
patches. That was wrong: it copied the approach of source-blind tools (Magisk, ExtremeROM)
into a project that has the full source.

**Decided:** two categories, handled at different levels.
- **Category A — security protections (PROCA, RKP/uH, KDP, DEFEX, FIVE):** neutralize in
  source. Preference order per symbol: defconfig off-switch → targeted C patch of the
  enforcement function → post-build image patch only when source has no workable off-switch.
- **Category B — SEANDROIDENFORCE footer and vbmeta/AVB:** stay as post-build steps in
  `scripts/package.sh`. These are partition/bootloader-level, not kernel
  behaviour; no source line produces them regardless of source access. Ramdisk compression
  (lz4_legacy) is likewise a packaging concern.

**Why:** ExtremeROM's PROCA `sed` renames a symbol string and pokes kernel offset 40 because
the builder had no source to recompile. With source we disable PROCA's Kconfig or patch its
check directly — removing the mechanism instead of tricking it, visible in `git log`, and
reviewable. Only the genuinely image-level pieces belong in packaging.

**Would change our mind:** per-symbol, if §0.4 shows a specific protection is force-selected
and disabling it breaks the build *and* a clean C patch is impractical, that one protection
drops to a post-build image patch — recorded as its own note, not a blanket policy change.

---

## 2026-08-12 — Platform is Android 16; the kernel KMI is still `android14-6.1`

**Decided:** treat `android14-6.1` as the KMI generation for every KMI-sensitive choice (any module
branch = `gki-android14-6.1`, prebuilt/module matching), independent of the platform Android
version.

**Why:** the source drop `S928BXXU5DZDP` is an **Android 16 / One UI 8** firmware (archive name
`..._16_...`; `README_Platform.txt`: "Android 16.0"), but its GKI kernel is **6.1.145** with
`BRANCH=android14-6.1` (`kernel_platform/common/build.config.constants:1`). "android14-6.1" is a
GKI KMI generation string, not the platform version — GKI keeps a frozen KMI across Android
releases. The "Android 14" phrasing in `CLAUDE.md`/`PLAN.md` is imprecise but harmless; this note
exists so it isn't mistaken for a stale source drop or re-investigated.

**Would change our mind:** a future drop whose `build.config.constants` shows a different `BRANCH`.

---

## 2026-08-12 — Device baseline BeyondROM 5.0 (DZDP); rollback is the stock DZDP firmware

**Decided:** the working baseline is the owner's **BeyondROM 5.0**, firmware base **DZDP**, which
matches this source drop (`S928BXXU5DZDP`). The rollback/recovery path we rely on is the **official
stock DZDP firmware flashed via Odin**, not Magisk's restore.

**Why:**
- **ABI match.** Building from DZDP source against a device already on DZDP keeps our kernel aligned
  with the vendor modules and the rest of the ROM. (If BeyondROM is later updated — the XDA thread
  already lists a DZG1 build — we want the matching source drop before rebuilding.)
- **AVB is already handled.** The ROM ships a patched/disabled `vbmeta` (owner-confirmed), so a
  self-built `boot`/`init_boot` boots without an extra AVB step, as long as a stock `vbmeta` is never
  re-flashed over it.
- **Magisk restore is not a sufficient rollback for this project.** Root is currently Magisk Alpha
  (`e8a58776-alpha`, a closed-source fork). Magisk
  only backs up `boot`/`init_boot`. Our module pipeline also repacks `vendor_boot`/`vendor_dlkm`
  (inside `super`), which Magisk never touches — so only the stock firmware can undo a bad module
  flash.

**Consequence (blocking before the first flash, not before build work):** obtain and stash the stock
`S928BXXU5DZDP` firmware (keep `AP_*.tar.md5`) off-device. This is the guaranteed recovery.

**Would change our mind:** owner produces verified independent backups of all four partitions
(`boot`/`init_boot`/`vendor_boot`/`vendor_dlkm`) for DZDP by other means.

---

## 2026-08-12 — Clarification: we did NOT switch compilers, and nothing became "less Samsung"

**Recorded to prevent a recurring misunderstanding, not because a choice changed.**

There is a natural assumption that "fetching clang from Google (android.googlesource.com)" means
we *swapped* Samsung's compiler for Google's, e.g. to chase performance. That is not what
happened, and it is worth stating plainly:

- **It is the same compiler Samsung uses.** Samsung's own build config names the exact toolchain:
  `CLANG_VERSION=r487747c` (`kernel_platform/common/build.config.constants:2`). Samsung does not
  ship a compiler of their own — their build downloads AOSP's clang prebuilt, the same one we
  fetch. The OSRC drop simply omits `prebuilts/` (it says so in `README_Kernel.txt`: "get the
  toolchain … decompress in `kernel_platform/prebuilts`"), so `scripts/setup-toolchain.sh` fetches
  clang `r487747c` — the version Samsung specifies — from the android14-6.1 manifest. No newer or
  different compiler is substituted.
- **No performance/battery change results from this**, because there is no compiler change. Same
  clang, same version, same flags Samsung's config sets. The build is maximally Samsung-faithful.
- **The kernel was already GKI.** Samsung's S24 kernel is GKI 2.0 (KMI `android14-6.1`) by design;
  we did not "turn it into GKI." Nothing we have done makes it less Samsung-intended — as of this
  writing we have neutralized zero Samsung protections (that is Phase 3).

**Why the reference compiler is pinned (not upgraded):** the stock `.ko` modules we do not rebuild
must keep loading against our kernel; compiler/LTO/CFI are ABI-relevant, so a *different* clang
risks breaking module loading. That is the whole point of the 2026-08-11 "reference Clang first"
decision.

**Would change our mind (path to real compiler-based optimization, if desired later):** §0.3 now
confirms **all 351 device modules build from source**, which relaxes the ABI constraint the pin
protects. So a *deliberate, isolated, revertible* experiment with a newer clang and/or LTO tuning
(thin→full) for performance/battery becomes reasonable **after** a known-good stock baseline boots
and is verified. It would be its own phase with before/after measurements, not a silent swap.
(AutoFDO, the other compiler-driven optimization, was already evaluated and dropped — see
2026-08-11.)

---

## 2026-08-12 — Branch model settled: pristine `vanilla` + `main` for work + task branches

**Refines the 2026-08-11 branch-model decision** (which stated "no per-feature branches"), at the
owner's explicit choice among presented options.

**Decided:**
- **`vanilla`** — import-only; pristine Samsung source drops, one per firmware, tagged
  (`osrc/S928BXXU5DZDP`). Nothing of ours ever lands here. Created 2026-08-12 as an orphan branch
  holding exactly `kernel_platform/` + `vendor/` + `build_kernel_GKI.sh` (minus the excluded GCC
  prebuilt and dangling bazel symlinks, per the no-toolchains rule).
- **`main`** — `vanilla` content + everything of ours (scaffolding, docs, scripts, CI, and the
  eventual patch series). **This is what CI builds.**
- **Task branches** — each unit of work on its own short-lived `task/<name>` branch → PR → merge
  into `main`. This supersedes "no per-feature branches"; that earlier rule was about build
  *variants* (toolchain/LTO), which remain **workflow inputs**, not branches.

**Why:** keeps "vanilla" meaning *unmodified*, so re-importing a future Samsung firmware drop is
mechanical — import onto `vanilla`, replay `main`'s series, and fail loudly if a patch no longer
applies. That re-import workflow is the core reason the project is structured this way. Per-task
branches also give the granular, independently reviewable/revertible units the "quantise commits"
rule wants.

**Note on existing history:** `main` was **not** rebased onto `vanilla` retroactively. `main`'s
current history already contains the source import interleaved with our scaffolding (a consequence
of how the repo was bootstrapped under an initial single-branch constraint), and rewriting shared,
already-merged history is not worth the risk. `vanilla` therefore stands as the pristine
reference/base for *future* re-imports rather than a literal git ancestor of today's `main`.

**Would change our mind:** if the patch series grows unwieldy (hundreds of patches), a merge-based
topic-branch model as noted in the 2026-08-11 entry.

---

## 2026-08-12 — Samsung boot-blocking protections are disabled up front, not as a later step

**Corrects the original phase split** (which put all protection neutralization in Phase 3
alongside root), based on the owner's knowledge of their device.

**Decided:** disabling the Samsung protections that block a *self-built* kernel from booting
(UH/RKP/KDP, DEFEX, PROCA, FIVE) is part of Phase 1 — "the minimum required to boot a self-built
kernel" — and happens **before** anything else, even for a plain no-root test
build.

**Why (precise mechanism, confirmed by the device's `/proc/config.gz`):** BeyondROM runs the
**stock, unmodified kernel** — its live config shows all six protections still `=y` (kernel
6.1.145, clang r487747c, `CONFIG_LTO_NONE=y`), i.e. BeyondROM disabled *none* of them in the
kernel. It boots anyway because uH/RKP/KDP are satisfied by the *unmodified* kernel they guard;
the only Samsung block on a modified *system* (not the kernel), PROCA, is neutralized by a
post-build byte-patch (the source-blind method), and Magisk supplies root. **Our case differs:**
we flash a *self-built, modified* kernel — uH/RKP/KDP will see it as tampered and bootloop. So we
must disable uH/RKP/KDP (which BeyondROM never had to, keeping the stock kernel) as well as
DEFEX/PROCA/FIVE. Owner-confirmed a raw self-built kernel won't boot here; there is no useful
"unmodified boots" baseline, so the first flashable build already has these off.

**How:** each protection is its own commit (bisectability), at the defconfig level where
possible (`FACTS §0.4` shows none are force-selected, so defconfig off-switches suffice as the
first approach). If a bootloop remains after disabling all of them, bisect by re-enabling one at
a time.

**Consequence for Phase 3:** Phase 3 no longer re-does protection neutralization; it covers only
the module-loading pieces (kprobes are already on; verify `MODULE_SIG_PROTECT` doesn't
reject the unsigned `.ko`; inject the LKM into `init_boot`).

**Cannot be pre-verified (no device):** which exact subset is strictly necessary to boot is
unknown until flashed; we disable all six and let the first flash confirm. Standard practice for
Samsung custom kernels aligns with the owner's assessment.

**Would change our mind:** the first flash shows some protection can stay on without blocking
boot — then re-enable it (smaller blast radius is better) and record which.

---

## 2026-08-14 — Flashing format is AnyKernel3 (recovery zip); osm0sis's engine is vendored, not modified

**Decided (owner's choice):** the primary way we flash our self-built kernel is an **AnyKernel3
zip** flashed from a custom recovery (TWRP/OrangeFox). A pre-built `boot.img` and its Odin
`boot.tar.md5` wrapper remain as the no-recovery fallback (and `boot.img` is the input AnyKernel3
wraps). This matches the e3q-kernel skill's stated preferred iteration format.

**Why AnyKernel3 for the first-boot test:** on-device it unpacks the *current* `boot.img`, swaps
in only our kernel `Image`, repacks with matching compression, and re-applies `SEANDROIDENFORCE`
and the vbmeta flag by itself. So the flash changes exactly the kernel and nothing else — fewer
moving parts than shipping a hand-assembled `boot.img`, and it adapts to whatever is currently in
the boot partition.

**How it's vendored (owner constraint: do not modify his scripts):**
- `osm0sis/AnyKernel3` is added as a **git submodule** at `anykernel3/`, pinned to commit
  `e4b1bb2`. His flashing engine (`tools/`, `META-INF/.../update-binary`, `magiskboot`,
  `ak3-core.sh`) is included **verbatim** and is never edited by us. Pinning (not floating
  `master`) keeps builds reproducible and prevents an upstream change from silently altering how
  we write the boot partition.
- Our device configuration lives in a **separate file we own**, `anykernel/anykernel.sh` — a copy
  of his template changed only where the device requires: `kernel.string`; `device.name1=e3q`
  (his were Galaxy-Nexus codenames, and `do.devicecheck=1` is kept); `BLOCK=boot`;
  `IS_SLOT_DEVICE=auto` (S24 Ultra is A/B); and removal of his `init.rc`/`init.tuna.rc`/
  `fstab.tuna` demo ramdisk patches (they target files that don't exist on this phone and would
  make the flash error). The install reduces to his default `dump_boot; write_boot;`. Nothing
  else is changed.
- `scripts/package.sh` assembles the zip = his engine (from the submodule) + our `anykernel.sh` +
  our `Image`, and self-checks that the result carries our e3q config, our kernel, and his engine
  (and that no demo config leaked). CI already checks out submodules recursively, so no workflow
  change was needed to fetch it.

**Cannot be pre-verified (no device):** that the zip flashes and boots is proven only on the
device. The device-check name (`e3q`) is from the repo's ground truth; if the owner's recovery
reports a different codename the flash aborts harmlessly and we correct the one line.

**Would change our mind:** the owner has no working custom recovery → the Odin `boot.tar.md5`
fallback becomes primary, but the AnyKernel3 zip stays for when a recovery is available.

---

## 2026-08-14 — e3q is 64-bit-only: AnyKernel3 needs arm64 tools; raw-image flashing is simplest

**Trigger:** the first AnyKernel3 flash (build #6) aborted in the owner's TWRP:
`/tmp/anykernel/tools/busybox: not executable: 32-bit ELF file` → `Busybox setup failed. Aborting...`.

**Cause (not the owner's TWRP):** `osm0sis/AnyKernel3` bundles **32-bit ARM** tools (busybox,
magiskboot, magiskpolicy, httools_static — all verified 32-bit). The S24 Ultra is a **64-bit-only**
device — its recovery log shows `ro.product.cpu.abilist32=` empty — so it cannot exec 32-bit
binaries, and AK3 aborts before writing anything. (Nothing was flashed; TWRP even made a
Boot/Init_boot/Vendor_boot backup first.)

**Decided:**
1. **`scripts/package.sh` overlays arm64 tools into the AK3 zip**, taken from a pinned, checksummed
   Magisk release (**v28.1**, sha256 `8bfd3346…`; its `lib/arm64-v8a/lib{busybox,magiskboot,
   magiskpolicy}.so` are ELF 64-bit AArch64). Only the tool **binaries** are swapped — osm0sis's
   scripts stay unchanged (consistent with the 2026-08-14 AnyKernel3 vendoring decision). The AK3
   self-check now asserts the tools are 64-bit AArch64 ELF, so a 32-bit-tools zip can't ship again.
   On a Magisk fetch/verify failure the AK3 zip is skipped, not shipped broken.
2. **The documented simplest flash is TWRP → *Install Image* → raw `boot.img` → Boot partition**
   (`FLASHING.md` §3a) — it needs no on-device busybox/magiskboot at all, and our `boot.img` is
   already the finished image (kernel-only boot, so equivalent to what AK3 would repack). The
   AnyKernel3 zip (§3b, build ≥ #7) and Odin `boot.tar.md5` (§4) are alternatives.

**Consequence for a patched `init_boot.img`:** prefer building it
in CI (arm64 Linux magiskboot) and flashing it raw via *Install Image*, rather than relying on
on-device tools — the same 64-bit-only constraint applies to any recovery-side repack.

**Would change our mind:** a newer upstream AnyKernel3 that ships arm64 (or dual-arch) tools would
let us drop the Magisk overlay and just bump the submodule pin.

---

## 2026-08-14 — Disable `CONFIG_MODULE_SIG_PROTECT` (protection #7): stock GKI modules need it off

**Trigger:** on the first clean boot of our protections-off kernel (Magisk modules disabled, so it
booted without the timer-triggered bootloop), Wi-Fi, Bluetooth and Hotspot were dead while
NFC/GPS/mobile-data worked. Loaded-module count was **480 vs the stock baseline's 541**; the 61
missing were exactly the GKI network-protocol modules and dependents (`cfg80211`, `mac80211`,
`qca_cld3_kiwi_v2`, `wonder`, `bluetooth`, `hci_uart`, `rfkill`, `nfc`, `can*`, `ieee802154*`,
`tipc`, `l2tp*`, `ppp*`, `usbnet…`). Userspace: `wificond: Failed to get NL80211 family info`.

**Cause (source-confirmed):** `CONFIG_MODULE_SIG_PROTECT=y` ("Android GKI module protection") adds
two `-EACCES` gates keyed on `mod->sig_ok` — a module not signed by *this kernel's* key is refused
if it exports (or, symmetrically, imports) a protected GKI KMI symbol
(`kernel/module/main.c:1298` and `:1128`; `sig_ok` set in `signing.c:96`). Our build signs modules
with its **own auto-generated key** (`CONFIG_MODULE_SIG_KEY` unset, no pinned `certs/signing_key.pem`,
no `CONFIG_SYSTEM_TRUSTED_KEY`). The owner kept the **stock, Samsung-signed** `system_dlkm`, so those
GKI modules fail `sig_ok` on our kernel and are rejected; everything depending on them cascades. The
480 vendor modules load because they export only non-protected vendor symbols. (This is the gate the
FACTS §0.3.1 module-compat analysis had missed — it reasoned only about vermagic/CRC/undefined
symbols, which were genuinely fine.)

**Decided:** neutralize it at level 1 (defconfig), consistent with the other six protections:
`# CONFIG_MODULE_SIG_PROTECT is not set` in `gki_defconfig`. With it off, the two helper predicates
become inert stubs (`kernel/module/internal.h:311-317`: protected-export → `false`,
unprotected-symbol → `true`) and `gki_module.o` is dropped (`Makefile:13`); foreign-signed stock
modules then load with a benign `TAINT_UNSIGNED_MODULE` notice. `MODULE_SIG` stays `=y`,
`MODULE_SIG_FORCE` stays off. Nothing force-selects the symbol, so the off-switch is clean.

**Why this over flashing our own modules:** flashing our *matched* `system_dlkm.img` +
`vendor_dlkm.img` (signed with our key) would also work with the protection left on, but those are
logical partitions inside `super` — far riskier to flash via TWRP on a no-PC device — and it is a
much larger change than one defconfig line. Held as the fallback if disabling ever breaks the build.

**Bonus:** the same gate would also reject any out-of-tree module, such as the LKM that root lives in (an open
question in FACTS). Disabling it now clears that too.

**Would change our mind:** if disabling `MODULE_SIG_PROTECT` breaks the Kleaf/ABI build, drop back to
a level-2 C patch (make `gki_is_module_protected_export()` return false) or to the matched-modules
flash. Verification is still pending a real flash: re-flashed `boot.img`, `lsmod | wc -l` ≈ 541, and
Wi-Fi/BT/Hotspot toggling on.

---

## 2026-08-14 — Verify hardware health explicitly; don't infer it from "it booted" or lsmod

**Trigger:** twice now a subsystem was reported working when it was not. First the Wi-Fi/BT
breakage was found only because the owner tested the radios; then audio (playback + recording)
turned out broken even though every audio module loads and the kernel boots. The gap: "it
booted" and "the .ko is in lsmod" do not imply the hardware works — a driver can load and still
fail to bring up its device (the audio HAL aborts at mixer init with a full sound-card set
loaded). Diagnosing after the fact was also hobbled because the captures missed the state that
matters (sound card, DSP state, early dmesg).

**Decided:** build verification in three layers instead of eyeballing logs.

1. **On-device PASS/FAIL self-test — `scripts/verify-hw.sh`.** Tests the *result*, not the
   module list: every module in the device's own `modules.load` actually loaded; a real ALSA
   sound card + PCM devices exist (`/proc/asound`); every remoteproc DSP is `running`; no
   tombstone since boot; key HAL `init.svc.*` are running; a `wlan*` netdev exists; dmesg red
   flags. Prints a verdict on the phone. Would have flagged both the 61 blocked net modules
   and the dead sound card on sight.
2. **Better raw capture — `collect-logs.sh`** now grabs `/proc/asound`, remoteproc state,
   `init.svc`, filtered audio dmesg, and `/data/log/dumpstate_booting_delay.zip` (the full
   early-boot dmesg the ring buffer overwrites), so a probe/HAL failure can actually be
   root-caused next time instead of guessed.
3. **Build-time config gate — `scripts/check-defconfig-parity.sh` in CI.** Fails the build if
   `gki_defconfig` changed any symbol outside the protection allowlist (UH, RKP, KDP,
   SECURITY_DEFEX, PROCA, FIVE, MODULE_SIG_PROTECT) vs the vanilla import. This is the machine
   check for "we only compiled vanilla source with protections off."

**Honest limits (stated so they aren't mistaken for guarantees):** none of this proves the
device is perfect — only a real flash + hands-on test does. The config gate checks the source
defconfig, not the final built `.config` (Kconfig deps can ripple; that is checked on-device
against `/proc/config.gz`). verify-hw.sh checks the subsystems it knows to check; a failure it
has no probe for still needs the owner to notice. The goal is to shrink the "reported working
but wasn't" gap, not to claim it is zero.

**Would change our mind:** if a lighter check (e.g. parsing a single Samsung boot self-test)
covered the same ground, prefer it. If the final-`.config` vs `/proc/config.gz` diff can be run
in CI cheaply, promote that to the build gate too.

---

## 2026-08-14 — Prove "only protections changed" mechanically; prefer minimal/surgical neutralization

**Context:** the owner pushed back on fixing hardware subsystem-by-subsystem as failures
surface (networking, then audio). The premise of Phase 1 — compile *vanilla* Samsung source,
change only what's needed to boot — should be *enforced and verified universally*, not
eyeballed and discovered on the device.

**Decided — two-layer config parity, whole-config:**
- **Source gate** (`check-defconfig-parity.sh`, CI, before the build): the defconfig differs
  from the vanilla import only by the allowlisted protection symbols.
- **Built/running gate** (`check-config-parity.sh`, in `build.sh` on the extracted config and
  in `verify-hw.sh` on `/proc/config.gz`): the *final* config differs from the stock baseline
  (`docs/baseline/config-S928BXXU5DZDP.stock`) only by the allowlisted protection family —
  across all ~6100 symbols, so a Kconfig `select`/`depends` ripple that silently drops *any*
  driver (codec, sensor, fs, netdev) fails the build instead of surfacing as dead hardware.
  Validated against the real Build-#7 running config: exactly 47 differing symbols, all in the
  protection family, zero additions.

**Decided — neutralization principle (from the Magisk cross-check, FACTS §0.4.1):** prefer the
**minimal, most surgical** off-switch that still boots, over a blanket one. Magisk keeps µH
running and only un-enforces RKP; we currently remove `CONFIG_UH` wholesale, which is the
prime suspect for the audio (ADSP) breakage. When a protection's blanket removal breaks a
firmware-coupled subsystem, drop to a narrower level (keep the subsystem present, neuter only
the enforcement) or restore the generic capabilities it collaterally disabled (e.g. FIVE →
`CONFIG_SIGNATURE`/`INTEGRITY_*`). Do not disable *more* than the minimum, and isolate each
protection's effect rather than guessing.

**Honest limit:** parity proves we changed only the protections; it does **not** prove the
device works, because the protections we *do* disable have runtime effects (that is the audio
bug). Config parity + `verify-hw.sh` (runtime) + a real flash together are the check — none
alone is sufficient.

**Would change our mind:** if a Samsung boot self-test or a single vendor health signal
covered the runtime side as well as `verify-hw.sh`'s probes, prefer it.

---

## 2026-11-11 — Re-import onto the Android 17 drop (S928BXXS6EZJ1, kernel 6.1.162)

**Decided:** move the tree to Samsung's new OSRC release — base archive `SM-S928B_17_Opensource.zip`
(`S928BXXU6EZIF`) plus Samsung's own 5-file overlay `SM-S928B_17_Opensource_S928BXXS6EZJ1.zip`, whose
`README_Kernel.txt` instructs exactly that layering. Android 17 platform, kernel **6.1.162**, KMI still
`android14-6.1`, clang still `r487747c`. The protection series is replayed unchanged in substance
(uH/RKP/KDP, DEFEX, PROCA, FIVE, MODULE_SIG_PROTECT — one commit each, same order, same reasoning), and
FACTS is re-read off the new tree.

**Why append instead of rewriting history:** the alternative was to re-base the whole branch onto a new
`vanilla` import and force-push, which rewrites 132 commits including merge commits and would make every
existing commit hash, tag reference and CI run number point at objects that no longer exist. The repo's
own rule is "one commit per Samsung OSRC drop" — nothing in it requires a drop to land at the *bottom* of
history. Appending the import as two commits on the working branch keeps every prior commit bisectable,
keeps `build-10` and the old `HEAD` reachable, and needs no force-push of the working branch. `vanilla`
and the `osrc/*` tags point at the new import commits, so `vanilla` is now a literal ancestor of the
working branch — which is what CI's `git fetch origin vanilla` + `check-defconfig-parity.sh` step needs,
and it could not be satisfied otherwise: for the Android 16 drop `vanilla` was an *orphan* import commit
unrelated to `main`, so moving it to the Android 17 import took a force-push (`--force-with-lease`). The
displaced commit is preserved as the `osrc/S928BXXU5DZDP` tag instead of being left to be garbage-
collected. `main` and the default branch were fast-forwarded to the new tip; the `task/*` branches were
left untouched.

**Two import commits, not one:**

1. `import: Samsung OSRC kernel source for S928BXXU6EZIF (Android 17)` — the base archive.
2. `import: apply Samsung S928BXXS6EZJ1 source update (5 files)` — the overlay, exactly as Samsung
   documents it (`kernel/locking/rtmutex.c`, `kernel/locking/rtmutex_api.c`, and three e3q/pineapple
   devicetrees).

Splitting them keeps each archive auditable on its own: the base commit is reproducible from the base zip
alone, and the second shows precisely what changed between the two builds Samsung published.

**What actually changed in this drop** (measured, `git diff osrc/S928BXXU6EZIF..` plus the base-import
diff): 572 files added, 6,806 modified, 242 deleted, 162,557 unchanged, 1 mode change. `build_kernel_GKI.sh`
is byte-identical; `CLANG_VERSION` and `BRANCH` are unchanged, so `scripts/setup-toolchain.sh` and the CI
workflow need no change. The defconfig delta is 10 lines and **one of them matters to us**:
Samsung added `SECURITY_DEFEX_LINK_PROTECTION=y` (a new DEFEX feature, `depends on SECURITY_DEFEX`), which
our existing single `# CONFIG_SECURITY_DEFEX is not set` already covers. Samsung also reworked FIVE
(removed its `gki/` subdirectory and most kunit tests, moved `task_integrity.c`, dropped two x509 blobs) and
touched PROCA — none of it changes the defconfig off-switches, which is the whole reason we neutralize at
that level. The rest is LTS 6.1.145 → 6.1.162 and vendor driver churn.

> *Superseded the next day:* the device was moved to Samsung's Android 17 firmware `S928BXXU6EZIF`, which
> matches this source base — see the 2026-11-12 entry. The paragraph below records the state as it was on
> 2026-11-11 and is kept because it explains why the verification waited a day.

**Consequence to keep in view: the source is now newer than the ROM.** The device runs BeyondROM 5.0 on the
Android 16 `S928BXXU5DZDP` base, and the "base firmware matches the source drop" property that held for the
first import no longer holds. It is expected to be benign — module ABI is keyed on the KMI plus vermagic and
symbol CRCs, not on the build string (`FACTS §0.3.1`), and the KMI did not change — but it is **unverified**
until a build from this tree is flashed. Nothing from the new tree has been on hardware yet.

**Known follow-ups, deliberately not done in this change:**

- `scripts/check-config-parity.sh` compares a built or running config against
  `docs/baseline/config-S928BXXU5DZDP.stock`, a device capture from the Android 16 firmware. Built from the
  new drop, that gate will now flag Samsung's own moves (`POSIX_MQUEUE`, `EROFS_FS_ZIP_LZMA`,
  `SECURITY_SAFESETID`, `SECURITY_DEFEX_LINK_PROTECTION` on; `SECURITYFS`, `XZ_DEC` off) as divergences. A
  new baseline has to come from a real build, so it belongs with the first build's verification, not with
  the import. CI is unaffected — it runs `check-defconfig-parity.sh` against `vanilla`, not this baseline.
- `scripts/import-vanilla.sh` cannot express this drop. It derives the build string from the zip filename,
  and the base archive has none; it imports through an isolated git worktree, and on a Windows checkout the
  worktree route is impossible anyway (the tree contains
  `drivers/gpu/drm/nouveau/nvkm/subdev/i2c/aux.c`, a reserved MS-DOS device name). What was done instead:
  stream `Kernel.tar.gz` into git objects and build the commit from `fast-import` deltas. The script needs
  the same treatment before it can be used for a drop like this one on Windows.

**Would change our mind:** if a build from this tree fails to boot, bisect the five protection commits first
— they are the only source changes we own — and only then suspect the Samsung delta. If the module set turns
out to be ABI-incompatible with the Android 16 ROM's stock `vendor_dlkm` in practice, the fix is to flash the
matched modules rather than to walk the source back to the old drop.

---

## 2026-11-11 — The Android 17 tree builds; every config difference attributed

**Result:** the re-imported tree compiles and packages in CI (run `43099280819` on `main`,
`toolchain=reference`, `lto=none`, 59m37s): `Image` (37.3 MB) plus **400** modules, all seven
protections off in the built kernel, and every flashable artifact produced —
`boot.img` 37,290,000 B, `boot.tar.md5` 37,294,123 B, `e3q-kernel-20261111-AK3.zip` 18,233,912 B,
`e3q-modules-20261111.zip` 79,541,991 B. Nothing from this build has been on the device yet.

> *Superseded later the same day* by the entry below: with the firmware's own config in hand the
> difference is 48 symbols and **zero** outside the protection family. The "57, nine attributed"
> analysis below was correct against the Android 16 baseline but is no longer the operative number.

**The whole-config gate, measured.** The built config differs from the committed stock baseline
(`S928BXXU5DZDP`, kernel 6.1.145) by **57 symbols**. 48 are the protection family we neutralize
(UH/RKP/KDP, DEFEX, PROCA, FIVE, GAF, MODULE_SIG_PROTECT and the INTEGRITY/SIGNATURE cascade
`FIVE` selects) — the same class, and the same behaviour, as Build #9's 42. The other 9 are **all
attributable to Samsung's own source moving**, symbol by symbol, with the evidence:

| Symbol | baseline → build | Attribution (checked in this tree) |
|---|---|---|
| `EROFS_FS_ZIP_LZMA` | n → y | new defconfig line in this drop |
| `POSIX_MQUEUE` | n → y | new defconfig line in this drop |
| `SECURITY_SAFESETID` | n → y | new defconfig line in this drop |
| `POSIX_MQUEUE_SYSCTL` | absent → y | `depends on POSIX_MQUEUE`, `default y` (init/Kconfig:418) |
| `IPC_NS` | absent → y | `depends on (SYSVIPC \|\| POSIX_MQUEUE)`, `default y` (init/Kconfig:1243) |
| `XZ_DEC_MICROLZMA` | n → y | follows the `CONFIG_XZ_DEC` defconfig change |
| `CMDLINE_LOG_WRAP_IDEAL_LEN` | absent → 974 | symbol does not exist in the 6.1.145 tree at all |
| `FUSE_WATCHDOG` | y → n | Samsung flipped its Kconfig default `y` → `n` (fs/fuse/Kconfig:71) |
| `QCOM_LMH` | absent → n | Samsung relaxed `depends on ARCH_QCOM && QCOM_SCM` to `ARCH_QCOM \|\| COMPILE_TEST`, so the symbol became visible and unset (thermal/qcom/Kconfig:37) |

None of the nine is reachable from a protection symbol — no protection `select`s any of them —
so our five defconfig commits are not their cause. That is the property the gate exists to
establish, and it holds.

**Why the gate now reports instead of failing.** Run `43090840854` (the first from this tree)
compiled fine and then died at this step, because the gate compared against a 6.1.145 baseline
with a hard fail. Failing a build for Samsung's own changes is a false positive; silencing the
gate would be a false negative. `scripts/check-config-parity.sh` therefore compares the tree's
kernel version with `BASELINE_KVER` and only fails on non-allowlisted differences when the two
agree (STRICT). While they differ it prints every difference and passes (REVIEW). A protection
left ON still fails in both modes — and `build.sh` checks that independently, which is why the
"all seven off" line above is not a coincidence.

**What is still open, and what closes it.** The stock baseline itself. REVIEW is honest but weak:
it cannot prove parity, only report it. Capturing `/proc/config.gz` from a device running firmware
that matches this source (an Android 17 stock build), committing it as
`docs/baseline/config-<BUILD>.stock`, and setting `BASELINE_KVER=6.1.162` in the same commit
restores STRICT without touching any other code. Until then, every build prints the nine names
above, and a change to that list is the signal to look at.

**Also closed in this pass:** `scripts/import-vanilla.sh` handles two-part drops (base + Samsung
overlay, two commits) and no longer leaves a stray `_import` branch that made the second import in
a repository fail; `scripts/verify-hw.sh` now actually finds the baseline (it looked next to
itself, where the file has never been, so the on-device whole-config check had never run);
`build_kernel_GKI.sh` has its executable bit back; and the built config is uploaded with each run
so a REVIEW verdict can be inspected without a rebuild.

**Would change our mind:** a STRICT-mode failure after the new baseline lands, or any symbol in a
built config that a protection symbol can be shown to reach, means one of the five neutralizations
has a wider blast radius than measured — bisect the protection commits, do not widen the
allowlist.

---

## 2026-11-12 — Root and SUSFS are LKMs inside `init_boot.img`; this tree is not involved

**Settled:** KernelSU Next and SUSFS are delivered as **kernel modules installed into
`init_boot.img`** by their own installers (the KSU Next manager writes `kernelsu.ko` there; SUSFS
ships as an LKM beside it). Neither is compiled, patched, or referenced by anything in this
repository. There is no `CONFIG_KSU` in the tree, no `kernelsu` workflow input, no init_boot
patching script here, and no plan to add any of them. Earlier entries that framed root as a build
target of this project were removed on this date; they no longer described reality.

**Why this is possible at all:** an LKM only needs the kernel to accept a module that Samsung did not
sign. That is exactly what protection #7 (`CONFIG_MODULE_SIG_PROTECT`) blocks, and we already turn
it off for an independent, measured reason — the *stock* GKI network modules are Samsung-signed and
were being rejected, which killed Wi-Fi/BT/NFC (FACTS §0.3.1). Root benefit here is a side effect of
a change made for hardware parity, not its motivation.

**Evidence it works, from the device:** on 2026-11-12 the dump shows `susfs_guard_lkm: loaded` and a
root shell in `u:r:ksu:s0` while the running kernel is our `6.1.162-android14-11---ab`. The same LKMs
also load on Samsung's *own* kernel for the same firmware, which is the cleanest proof that this tree
is not the variable.

**Consequence for the docs:** root and SUSFS are described in one paragraph wherever they are
mentioned at all, never as phases, prerequisites, or open work. If a future Samsung drop ever made a
foreign-signed module unloadable (e.g. `MODULE_SIG_FORCE=y` appearing in the defconfig), that would
be recorded as a *hardware/ABI* finding under protection #7, not as "root support".

**Would change our mind:** nothing in this repository. If the owner wanted root built into the kernel
image itself, that is a different project and would start with a new decision.

---

## 2026-11-12 — The phone now runs Android 17 (`S928BXXU6EZIF`); the tree was verified on it

**What changed underneath us:** the device was moved from the Android 16 base (`S928BXXU5DZDP`,
kernel 6.1.145 kernel + BeyondROM) to Samsung's own **Android 17 firmware `S928BXXU6EZIF`**
(fingerprint `samsung/e3qxxx/e3q:17/CP2A.260605.016/S928BXXU6EZIF:user/release-keys`), which is the
same build our source drop is based on. The kernel is our `6.1.162-android14-11---ab` from CI run
`43099280819`.

**Verified, not assumed.** A single on-device collection (`kernel_debug.sh`, 28 files, 2026-11-12)
shows (network and carrier identifiers are omitted on purpose — see `FACTS` §0.8): **542 modules loaded**, and the only three in `modules.load` that are not loaded are
`ipclite_test`, `kheaders`, `llcc_perfmon` — the same three stock also omits; **zero** `Unknown
symbol` / `exports protected symbol` / `verification failed`; Wi-Fi **associated** (802.11ax, 5280 MHz,
capability `VALIDATED`); cellular **in service** for voice and data; sound card
`pineapple-mtp-snd-card` with **49** PCM devices; `adsp`/`mss`/`cdsp`
running and `spss` attached; the camera app **opened** camera device 20; touch, touchpad, S-Pen,
hall, light sensor and vibrator all registered; PD fast charging at 2.7 A; 452 binder services; no
throttling; `Call trace`, `BUG:`, `WARNING:`, `hung task` **all zero**; pstore empty.

**The one thing not explained:** `tainted=13828` = bits 2 (`S` CPU out of spec), **9 (`W` a WARN
fired)**, 10 (`C` staging driver), 12 (`O` out-of-tree), 13 (`E` unsigned). Bits 10/12/13 are
expected by construction; bit 2 is a vendor-kernel property. Bit 9 means *some* kernel WARN fired
this boot, and it cannot be found after the fact: the cmdline carries Samsung's `log_buf_len=256K`,
so with `cnss` alone emitting ~900 lines per 50 s the ring only holds the last ~50 seconds, pstore
stays empty (no panic), and Android 13+ no longer mirrors kmsg into logcat. Catching it needs a live
`dmesg -w`, not a bigger dump. Recorded as an open item, not a fault.

**Would change our mind:** a WARN captured live that implicates one of our five config changes. Until
then the honest status is "one kernel warning fired at an unknown time; no functional symptom".

---

## 2026-11-12 — Thermal Guardian says "not supported": the decision is upstream of the kernel

**Symptom:** Samsung's *Thermal Guardian* (Good Guardians) reports "Not supported on this phone" on
`S928BXXU6EZIF`. It appeared after the phone moved to One UI 9 / Android 17, and updating our kernel
from the Android 16-based build to the Android 17-based one did not change it.

**What the owner's log actually shows** (`thermal_guardian.log`): the app's own line is
`ThermalGuardian: [2] e.e: supportThermistor: SUPPORT_LRP false`. So the app is not failing at
runtime — it asks the Samsung **SDHMS** framework (`com.sec.android.sdhms`, present with
`com.sec.android.sdhmssdk.framework-v1`) whether the device supports the LRP (45 W charging
temperature) feature, gets `false`, and refuses to start. Everything the feature would read from the
kernel exists: `sec_thermistor` is loaded and `/sys/class/sec/` exposes
`sec-ap/-cf/-lp/-pa/-wf-thermistor`; the battery node exposes `.../battery/lrp`; the devicetree
carries `battery,temp_table_LRP_45W`, `..._LRP_25W`, `..._LRP_NORMAL`, `mix_v2_lrp_cond/recov` and
`lrp_temp_check_type`. Of 184 thermal zones only `mmw_ific0` reports an uninitialised `-273000`
(mmWave, absent on e3q) — that is the same on any kernel.

**Reading:** `SUPPORT_LRP` is a *vendor feature flag consumed by a userspace framework service*, not
a kernel capability. Our five changes touch UH/RKP/KDP, DEFEX, PROCA, FIVE and `MODULE_SIG_PROTECT`;
none of them is in the thermal, charging, thermistor or SDHMS path, and the 57-symbol built-config
delta (previous entry) contains no thermal or battery symbol at all. A different model (the owner's
Flip example, same SM8650) supporting it says nothing about e3q: the flag is per-model firmware data.

**The one experiment that settles it:** flash the **stock `boot.img` from `S928BXXU6EZIF`** and
re-open Thermal Guardian. Still "not supported" ⇒ the flag comes from the ROM/SDHMS, not from us —
the whole result, no inference needed. If it starts working on stock and stops on ours, that is a
real finding and the next step is diffing the built config for `SEC_THERMISTOR`-adjacent symbols
(none differ today, which is why the outcome is expected to be "not ours").

**Not yet done, deliberately:** the experiment above is the owner's call and costs one flash.

---

## 2026-11-12 — Play Integrity dropped to BASIC on One UI 9; our kernel is not in that path

**Symptom:** with a keybox injected through TrickyStore OSS and PlayIntegrityFix installed, and the
same set of systemless modules as before, the device now reports only `MEETS_BASIC_INTEGRITY`. It
began with the move to One UI 9 while the kernel was still the Android 16-based build, and updating
the kernel to the Android 17 build did not change it.

**Why that timeline matters:** the protections were already off in the state that *passed*, so the
same kernel change cannot be the cause of the regression. That is a controlled comparison the owner
already ran, and it is the strongest single piece of evidence here.

**What the projects say (fetched, not remembered):**
- PlayIntegrityFix's README states Google removed the legacy checks for Android 13+: the **Device
  verdict is now the same as the old Strong verdict**, and passing it requires a valid keybox plus
  TrickyStore. A keybox problem therefore surfaces as exactly this symptom — BASIC only.
- TrickyStoreOSS's README requires an **unrevoked** keybox at `/data/adb/tricky_store/keybox.xml`,
  and offers `security_patch.txt` to set the `osPatchLevel`, `vendorPatchLevel` and `bootPatchLevel`
  that a spoofed attestation reports (it changes the attestation output only, not properties).
- The same project has **open Android 17 issues**: #120 "can't inject into keystore2 on Pixel 10 Pro
  XL (Android 17)" (daemon cannot hook keystore2 under enforcing SELinux) and #119 "attest-key
  attestation is broken in both modes" on Android 17.
**What the device shows:** TrickyStore's daemon *is* running and hooking (`TrickyStoreOSS: intercept
pre …` ×243), keystore2 reports KeyMint **3.00** at TEE and StrongBox, and there is no attestation
failure in the logs — the only keystore2 error is a boot-time `Device is locked` race from telephony
(`PinStorage`). Samsung's `get_rkpd_attestation_key()` appears 53 times in keystore2's *watchdog*
reports as pending/overdue: that is Samsung's RKP-backed attestation key being slow, and RKP is a
kernel-adjacent interface we do disable (`CONFIG_UH` off, so `RKPD` is absent too). Noted, not
concluded.

**Working order of likelihood:** (1) the keybox is no longer accepted — revoked, or its patch levels
no longer correspond to a 2026 firmware; (2) TrickyStore OSS is not yet complete on Android 17 for the
Play path, per its own open issues; (3) something specific to Samsung's RKP attestation key path.
Nothing points at the five config changes, and the owner's own pre/post-update comparison points away
from them.

**How to settle it without guessing:** the Key Attestation app is already installed. Its output
decides in one screen — if the leaf chain is the keybox's (and the boot state reads locked/verified),
the spoof reaches the app and the question is Google-side acceptance; if it shows the real Samsung
leaf, injection is not reaching the app and it is a TrickyStore/Android-17 problem. Then compare
`security_patch.txt` against `ro.build.version.security_patch` and `ro.vendor.build.security_patch`.

**No action beyond recording the evidence** — by the owner's instruction.

---

## 2026-11-12 — `kernel_debug.sh`: one on-device run produces the evidence this repo reasons from

**Decided:** "did it really come up correctly" is answered by a single script that collects 28 files
of evidence on the phone, not by a conversation about logs. `kernel_debug.sh` (kept in the owner's
project folder, not in this tree) writes `/sdcard/kernel_debug/<timestamp>/` plus one tarball:
identity and boot/verity properties; full `/proc/modules` with both diff directions against every
`modules.load` on the device; the running config (summary and full); CPU, thermal, battery, PSI;
audio; remoteproc and firmware; display and KGSL; camera; network, Wi-Fi and Bluetooth; sensors and
input; storage and verity; power; telephony; all binder services and every `init.svc.*` state; the
full dmesg plus normalised error signatures; one logcat dump of all buffers (gzipped) with the kernel
and crash buffers separately; pstore; KSU/SUSFS state; interrupts and meminfo; boot KPI.

**Deliberately excluded:** `/data/tombstones` and dropbox — both persist across boots and would
attribute an old crash to the current kernel.

**What the first run taught us about the collector itself** (all three fixed the same day): `BUG:`
matched `…work_func_debug:` lines and reported five phantom kernel bugs on a healthy device;
`watchdog` matched `msm_watchdog_data - pet:` (the dog *being fed*) six times; and the
`/proc/interrupts` ranking summed the trailing numeric hwirq column, so it ranked by address. A
counter that cries wolf is worse than no counter.

**Also learned:** Samsung's `log_buf_len=256K` boot argument caps the kernel ring at roughly 50
seconds of steady-state logging here. Any boot-time question must be answered at boot time or not at
all — pstore only fills on a panic, and logd no longer mirrors kmsg into logcat.

**Would change our mind:** if a `sysrq`/pstore path ever became available for warnings, the "cannot
be answered after the fact" limitation above would disappear.

---

## 2026-11-12 — The stock Android 17 config came out of the firmware's own `boot.img`

**What arrived:** the unmodified Samsung boot image for `S928BXXU6EZIF`
(`Beyond_ROM_OneU9_A17_EXIF_original_boot.img`, 96 MiB partition dump, sha256 `b9832645…37500`). Its
kernel is `6.1.162-android14-11-34343818-abS928BXXU6EZIF` — Samsung's own build, same sublevel as ours,
protections compiled **on** (`UH`, `RKP`, `KDP`, `SECURITY_DEFEX`, `PROCA`, `FIVE`,
`MODULE_SIG_PROTECT` all `=y`).

**Decided: the parity baseline is now taken from the firmware image, not from a device.** Boot header
v4, `kernel_size` 38,140,416, `ramdisk_size` 0, kernel at offset 4096 — so
`extract-ikconfig` on the sliced payload yields the config Samsung compiled. Committed as
`docs/baseline/config-S928BXXU6EZIF.stock` (6,139 symbols) and made the script's default with
`BASELINE_KVER=6.1.162`. The Android 16 file stays as history; passing it explicitly now produces a
misleading STRICT verdict, which the baseline README warns about.

**Why this is better than the old capture:** the August baseline came from `/proc/config.gz` on a
running device — accurate, but entangled with whatever firmware and userspace were installed at that
moment. The new one is the vendor's own build output for a known build string. No device, no state.

**The result, which is the strongest statement this project can make:**

| | |
|---|---|
| Differing symbols | **48** |
| Outside the protection family | **0** |
| Symbols we add | **none** |
| Symbols stock has and we lack | 42, all protection sub-options |

So "we compile Samsung's source and change only the protections" is no longer a claim about a
defconfig diff — it is a measurement across every resolved symbol. It also retires the earlier
"57 symbols, 9 attributed to Samsung" analysis: those nine came from comparing against the Android 16
config and vanish against the correct one.

**Two side findings, both acted on:**

1. **`os_patch_level` is a moving firmware value.** The Android 16 image declares `2026-04`, the
   Android 17 image `2026-09`; `package.sh` had carried the older number forward. Corrected to
   `2026-09`, with the reason in the file. Nothing observed breaks because of it on an unlocked,
   patched-vbmeta device — which is precisely why it would have gone unnoticed until something started
   checking.
2. **The payload is 856,064 bytes smaller than stock** (37,284,352 vs 38,140,416). That is the
   protection code we do not compile — the first quantitative confirmation that the five commits
   *remove* code rather than merely re-point symbols.

**Consequences beyond the parity gate:**

- **Thermal Guardian**: the thermal and charger/battery sections of the config are *identical* to
  stock — 17 thermal symbols, 43 charger symbols, zero differences. Combined with the SDHMS flag the
  app logs (`SUPPORT_LRP false`), the kernel is out of the picture as far as a config difference can
  put it.
- **Play Integrity**: a Samsung-signed stock kernel for the same firmware is now on hand, so
  "stock kernel vs ours, same ROM, same modules, same keybox" is one flash away. That is the cleanest
  experiment available and it costs less than any of the speculative paths.
- **Module ABI**: stock and ours share `6.1.162-android14-11`; only the SCM build token differs, which
  `same_magic()` skips when CRCs are present. The device already proved this by loading the ROM's
  modules and a third-party LKM.

---

## 2026-11-12 — The kernel reports the vendor's release string, not an empty one

**Problem.** `uname -r` said `6.1.162-android14-11---ab`. The firmware's own kernel says
`6.1.162-android14-11-34343818-abS928BXXU6EZIF`. Three dashes where the vendor has a changelist number
and a build string, on every surface that reports identity: `uname -r`, `/proc/version`, the kernel
banner, and each module's vermagic.

**Cause, read out of the tree rather than guessed.** `common/scripts/setlocalversion:189` composes
`-${android_release}-${kmi_generation}${CONFIG_LOCALVERSION}-${SEC_LOCALVERSION}`, and
`common/Makefile:292` defines `SEC_LOCALVERSION := $(CL_SYNC)-ab$(BUILD_NUMBER)` (with a
`$(TARGET_BUILD_VARIANT)` variant for non-`user` builds). Samsung feeds those from
`scripts/sec_env.mk`, which ships `CL_SYNC:=34343818`, `BUILD_NUMBER:=S928BXXU6EZIF`,
`TARGET_BUILD_VARIANT:=user`. We do not run `prepare_vendor.sh`, so they arrive empty; the arithmetic
then yields exactly the observed `-android14-11---ab` (verified by running the tree's own script against
a synthetic `auto.conf`).

**Decided:** patch `scripts/setlocalversion` — in both kernel trees, since both build a kernel — to
reconstruct `SEC_LOCALVERSION` from the tree's own `sec_env.mk` when it arrives empty or degenerate
(`""`, `-ab`, `--ab`, `---ab`), and to leave a correct value untouched.

**What actually happens — and it took three CI runs to learn, so it is written down properly.**
`msm-kernel/build_with_bazel.py::prepare_sec_env_files()` **rewrites** `scripts/sec_env.mk` at the
start of every build, filling it from `$CL_SYNC` / `$BUILD_NUMBER` / `$TARGET_BUILD_VARIANT` —
variables our CI does not set. So by compile time the file's own values are gone, `SEC_LOCALVERSION`
degenerates to `--ab`, and the release string becomes `6.1.162-android14-11---ab`. Consequences that
cost runs: reading `sec_env.mk` from the *working tree* at gate time reads empty values (read the
committed file through `git show HEAD:` instead), and a normalisation that depends on that file being
reachable never fires (hence the inline fallback below).

**So the fix is two-part, and both halves are deliberate:** `setlocalversion` normalises a *degenerate
tail* (a string ending in `-ab`, or a bare trailing `-`) using `scripts/sec_env.mk` when it can read
it and the values shipped with the drop as an inline fallback when it cannot; and `scripts/build.sh`
**gates** the result — it reads the committed `sec_env.mk` through git, prints the parsed values, and
fails the job if the banner in the built `Image` does not carry `-<CL_SYNC>-ab<BUILD_NUMBER>`. A gate
that skips itself when its input is unreadable is worse than no gate: that is how a wrong identity
shipped green once. The inlined fallback is kept honest by that gate, so a future drop that changes
the numbers fails loudly instead of mislabelling the build.

**Scope:** cosmetic, deliberately. The release token is the first vermagic field and the one
`same_magic()` skips when a module carries CRCs, which everything here does (`MODVERSIONS=y`), so no
module-ABI behaviour depends on it. No config symbol changes; both parity gates are untouched. The
values it reports are Samsung's own, taken from Samsung's own file in the tree — this is not spoofing a
build we did not produce, it is finishing the string the vendor's build would have produced from the
same source.

**Verified end to end** (CI run `43224898720`): the build log prints
`Kernel banner: Linux version 6.1.162-android14-11-34343818-abS928BXXU6EZIF` and
`vendor values from git HEAD … CL_SYNC='34343818' BUILD_NUMBER='S928BXXU6EZIF'`, and the artifact
was re-checked independently of the log — the stock string occurs 8 times inside the `Image` and the
degenerate `---ab` zero times. Config parity was unaffected: still 48 symbols, all protection-family.

**Why it might matter beyond cosmetics:** anything that reads the kernel identity — a game's anti-cheat,
DroidGuard, a support tool — sees "not a Samsung build" with the old string and "the firmware's build"
with the new one. That does not make an integrity verdict pass by itself, but it removes a reason to
look twice.

---

## 2026-11-22 — Drop `S928BXXU6EZJB`: firmware name ≠ kernel revision, and the tree follows the kernel

**What arrived:** Samsung's source for firmware **`S928BXXU6EZJB`** (One UI 9 / Android 17 follow-up),
delivered as an **unchanged base** plus one update archive. The base `Kernel.tar.gz` is byte-identical
to the one imported on 2026-11-11 (`67efbdab…`), so every change lives in the update.

**The naming, resolved from the files instead of the download page:**
- the update archive is `S928BXXS6EZJ1_kernel.tar.gz`, and its README says "unzip and update the kernel
  source of **S928BXXS6EZJ1**";
- the folder around it lists ten builds — five SKUs (`BXX`, `0ZH`, `NKS`, `U1U`, `USQ`) against `S6EZJ1`,
  `U6EZJB` and `U6EZJD`;
- the kernel's own identity inside agrees: `BUILD_NUMBER:=S928BXXS6EZJ1` (was `…U6EZIF`),
  `SEC_QUICKBUILD_ID:=117578131`, `CL_SYNC:=34343818` unchanged.

So `U6EZJB` / `U6EZJD` are firmware builds that **reuse the same kernel**; the source revision is
`S6EZJ1`. This is the "secondary update" shape the owner described: the OS moved on, the kernel did
not, and the package is named after the kernel. The rule for next time: **the archive's own name (and
the identity file inside it) is the truth about what this tree contains; the firmware bundle name is
the truth about what the phone runs.**

**Decided:**
- the pristine tree for this drop is tagged **`osrc/S928BXXU6EZJB`** — the firmware bundle the owner
  actually has — because `osrc/S928BXXS6EZJ1` is already taken by the *earlier* revision of the
  same-named overlay (that one changed five source files and did not touch the identity);
- the tag message and `FACTS` §0.1 spell out the two names, so the collision cannot be mistaken for a
  duplicate import;
- the superseded generated artefact of the previous drop
  (`…-mtp-overlay-0x4fdaf0372aad5a16.dts`) is **kept**: nothing references either file by name, and
  Samsung's "unzip and update" implies copy-over, not delete. Faithfulness beats tidiness when the two
  disagree;
- the release-string fallback in `setlocalversion` follows the new `BUILD_NUMBER`, so the kernel this
  tree builds reports `6.1.162-android14-11-34343818-abS928BXXS6EZJ1` — the identity of the firmware's
  own kernel for the same source revision.

**Not changed by this drop:** no Kconfig, defconfig or Makefile is in the overlay, so the kernel stays
`6.1.162`, the config baseline from `S928BXXU6EZIF` remains valid, and both parity gates are
unaffected. The protection series replays untouched — the overlay does not go near `gki_defconfig`.

**Verified:** the tree diff against the previous `vanilla` is exactly the eight files above; the two
`rtmutex` files in the overlay are byte-identical to what we already had (so the previous overlay's
locking fix is confirmed still current); `setlocalversion` was re-tested against the degenerate and
correct inputs after the fallback bump. Not flashed.

---

## 2026-11-28 — Drop `S928BXXS6EZK1`: identity now covers `uname -v` as well as `uname -r`

**What arrived:** Samsung's source for `S928BXXS6EZK1` — again the unchanged base plus one update
(`S928BXXS6EZK1_kernel.tar.gz`, 793,204 B, `cc40b0a5…`), and again a security round rather than
devicetree churn: KVM/pKVM (four files), HID (five drivers + the shared header), `exit.c`,
`signal.c`, `posix-cpu-timers.c`, Bluetooth `rfcomm`/`sco`, `ipa_nat.c`, `adreno_gen7_hwsched_hfi.c`.
40 files in the overlay, two of them identical to what we already had, 38 effective. No Kconfig,
defconfig or Makefile — the kernel stays `6.1.162`, so the config baseline and the protection series
are untouched. Tag: `osrc/S928BXXS6EZK1`.

**The new thing this drop forced into the open: `uname -v`.** The owner's check includes the build
stamp — `#1 SMP PREEMPT Mon Nov  9 00:05:06 UTC 2026` — and ours said
`#1 SMP PREEMPT Sat Nov 21 22:13:42 UTC 2026`: the moment CI compiled. The workflow had been pinning
`KBUILD_BUILD_TIMESTAMP: Thu Jan  1 00:00:00 UTC 1970` "for reproducibility" since Phase 2, and the
artifact proved that value never reached the build — Kleaf's hermetic make action does not inherit
it. Two consequences, both acted on:

1. The stamp is now set on `init/Makefile`'s `build-timestamp` line — bluntly, over the vendor's own
   `$(or $(KBUILD_BUILD_TIMESTAMP), $(build-timestamp-auto))` expression, because that expression has
   two expansion paths (the temporary header that builds `version.o`, and the final
   `include/generated/utsversion.h` that builds `linux_banner`) and setting `build-timestamp-auto`
   affected only one of them: a CI run proved it by leaving the banner unchanged. Setting the single
   line that both paths read removes the ambiguity. The value is marked as per-drop data so the next
   import updates it deliberately rather than inheriting a stale date.
2. The workflow's three `KBUILD_BUILD_*` lines are gone. Keeping them advertised a reproducibility
   that did not exist — the artifact was the counter-evidence — and they cost a debugging round for
   anyone reading the CI config.

`scripts/build.sh` now gates **both** halves of the identity the same way: release string (from the
committed `sec_env.mk`) and build stamp (from the committed `init/Makefile`), each read through
`git show HEAD:` because the build rewrites files in the working tree, each compared against what the
banner in the produced `Image` actually says, each failing the job rather than skipping when it
cannot parse its expectation. The stamp gate was run against the previous artifact first: it fails
it. A gate that cannot fail on the known-bad input is not a gate.

**On the value itself:** `Mon Nov  9 00:05:06 UTC 2026` is the owner's reading of Samsung's kernel for
this firmware. The drop's own camera stamp says `Fri Nov 27 02:16:33 UTC 2026`, which is the vendor's
*userspace/module* build time — consistent with a kernel cut earlier and modules rebuilt later. Worth
naming because the two numbers look contradictory until you know which artifact each belongs to.

**Would change our mind:** if the device's stock kernel for this firmware reports a different stamp
than the owner quoted, the constant is wrong and should be taken from `uname -v` on stock, not from
the interface showing the firmware build date.

---

## 2026-12-05 — Full LTO: two attempts, no artifact, and what that does and does not prove

The owner asked for `--lto=full` and accepted long builds. Two dispatches were made on the standard
`ubuntu-latest` runner (4 vCPU, 16 GB RAM, 72 GB root with 49 GB free after the free-disk step; a
normal `lto=none` build leaves 29 GB free there). Neither produced a kernel.

| run | commit | ended after | what is left as evidence |
|---|---|---|---|
| `47434727983` | `922b686c4` | 1h40m9s | annotation *"The hosted runner lost communication with the server"*; job log never uploaded (`BlobNotFound`); no artifacts |
| `47452215469` | `a50a5400c` | 2h11m3s, failed | Build step `completed/failure`; the owner read **exit code 143 (SIGTERM)** at progress 877/899 in the live log, line 1054; the job then sat in the `Post Restore prebuilts` post step until the platform ended it at 2h19m58s — with the **same annotation as attempt 1**: *"The hosted runner lost communication with the server"*. Job log never uploaded (`BlobNotFound`); no artifacts |

**What this does prove.** The tree compiles under full LTO for all but the last couple of percent of
its actions. `--lto=full` is accepted, Kleaf enables `CONFIG_LTO_CLANG_FULL`, and the localised
toolchain (clang `r487747c`, itself built `+lto`) handles it. 877 of 899 actions is not an early
configuration error — it is the tail, which is exactly where full LTO concentrates everything: the
monolithic `vmlinux` link (whole kernel in one process, with `CONFIG_DEBUG_INFO` DWARF4 + BTF for 542
modules) and the steps after it.

Both runs therefore end in the *same* way — the runner stops answering and the platform reports a lost
heartbeat — at the same late stage, on two different commits, one of them with the sampler running.

**What this does not prove.** *Why* the VM stops answering. Exit 143 is SIGTERM, not the 137 an OOM kill
produces, so the immediate cause was a termination request after the heartbeat was already gone; the
underlying starvation (memory thrash, disk, or a reclaimed VM) is still **unmeasured**. The sampler
added in `a50a5400c` never got its data out, because a lost runner does not upload its log.

**Hardware reality check, 2026-12-05.** The owner's laptop has **16 GB of RAM** — the same as the
`ubuntu-latest` runner. So "build it locally instead" is not an available workaround: there is no
machine in this project with materially more memory than the one that has now failed twice
identically. Full LTO of this tree consequently has **no known host** today, and the deciding
constraint is memory, not patience.

**Consequence for the repo.** `--lto=full` cannot become the default until a run completes. And even a
completed build would have failed the config gate afterwards: `scripts/check-config-parity.sh`
compares the whole config against Samsung's stock baseline, which is `CONFIG_LTO_NONE=y`, and its
allowlist covers the protection family only. LTO therefore needs a *declared divergence* in that gate
— the LTO symbol set tied to the `lto` input, listed in the report as deliberate — not a wildcard that
quietly widens the gate for everything else.

**Separate defect found on the way.** A terminated build leaves the job hanging in the
`actions/cache` post step: `Post Restore prebuilts` stayed `in_progress` while the remaining post
steps stayed `pending`, so the run never reached a terminal state and its log was never uploaded. That
is why both attempts are log-less. Post steps need a timeout, or such a run needs an explicit cancel.

**Options when this is picked up again.** (1) `--lto=thin` — per-module parallel backends, the same
inlining machinery, no monolithic link; the mode that fits this hardware by construction. (2) Full
LTO where there is RAM for it — a local Linux/WSL build or a paid larger runner — with the sampler
kept. (3) Stay on `lto=none`, which is what Samsung ships.

Recorded as inference, not measurement: how much RAM a full-LTO link of this tree actually needs has
never been measured, because the build has never got far enough to be measured. Anyone asserting a
number is guessing.

---

## 2026-12-05 — Sensitive-data sweep: what was cleaned, and what cannot be

The owner asked for every record of the leaked device identifiers (network name, hardware addresses,
LAN address) to be removed "wherever it is". This is the account of what was checked, what was
changed, and what is beyond reach. No values are written here, by design.

**Verified clean — the repo and everything GitHub serves from it**

| Surface | Result |
|---|---|
| Every historical version of every file we author (334 blob versions across all refs: `docs/`, `scripts/`, `tools/`, `.github/`, top-level MDs) | no MAC-shaped string, no IPv4 address (public or private), no IMEI-shaped string, no e-mail, no BSSID carrying an address; the only occurrences of the word are the redaction rule itself and the sentences that state a value is deliberately omitted |
| All 25 retained workflow run logs | no MAC, no private IPv4, no network name or BSSID carrying a value, no IMEI. The apparent "e-mail" hits are false positives from systemd unit names (`getty@tty1.service`) and tool URLs |
| Commit messages, all refs | clean |
| Refs: 38 × `refs/pull/*/head`, 0 × `refs/pull/*/merge` | every PR head is contained in current `main`/`vanilla`, so no ref preserves the rewritten history |
| Tags | one tag sits outside current history (`osrc/S928BXXU5DZDP`, 2026-08-12) — a pristine vendor-source import; a search for `ssid`/`bssid` in it matches upstream kernel documentation only |
| Release (`build-10`) body and assets | generated build text; assets are kernel images, zips and `SHA256SUMS` |
| Repo metadata (description, homepage, topics) | empty |
| Local clone | no unreachable commit or blob carrying device data (four unreachable trees remain from a temporary PR-ref fetch; their contents are repo-root trees from current history) |

**Removed from this machine** — three scratch drafts that held the leaked sentence
(`D:\Temp\e3q_work\blk\{decisions_new,facts07,meas}.md`) and my copy of the device-dump tree
(`D:\Temp\e3q_work\kd\`). After deletion, zero files under `D:\Temp` match the leaked text's
fingerprint.

**Scrubbed in place** — the owner's own dumps, with structure preserved so they remain useful
(identifier tokens replaced by `<redacted-…>`): the 2026-11-12 dump (`logcat.txt`, `logcat.log`,
`dmesg.txt`), a Play-Integrity dump (`logcat_all.txt`), one bugreport `dmesg.txt`, two `.tar.gz`
dumps (`kernel_debug-20261112-015222`, `KernelSU_Next_bugreport_2026-11-12`), one `bootlog.tar.gz`,
and ten logs inside a 2025 Telegram export. Counts by category were reported to the owner at the
time and are deliberately not reproduced here. A rescan of `D:\User Files`, `D:\Temp` and
`D:\Downloads` now finds no SSID-shaped token in any text file under 25 MB outside vendor source
trees.

**Out of reach — stated plainly rather than promised**

1. **GitHub's unreachable git objects** from the force-push that rewrote the leaked commits. Nothing
   references them, but only GitHub can delete them; the support ticket is what finishes that job.
   The repo being private closes anonymous access in the meantime, which is the part that mattered.
2. **GitHub's internal caches and generated views** — codeload archives, HTML views, any search
   index. Not something a user can purge; support may or may not cover them.
3. **Third-party copies made while the repo was public.** GitHub shows 0 forks and 0 watchers. An
   archival copy at Software Heritage could not be checked — the host was unreachable from this
   machine (`HTTP 000`), so its status is unknown, not negative. The URL to check by hand is in the
   task record.
4. **Logs older than the retention window**: 13 older runs have no logs at all any more, deleted by
   GitHub's own 90-day policy — gone, but also not inspectable.
5. **Anything already transmitted.** Ten of the scrubbed logs sat in a Telegram export from 2025,
   which means they were sent to a chat at some point; scrubbing the local copy cannot unsend them.

**Disclosure.** While verifying, one masked sample printed a fragment of the network name into this
session's transcript (the masking covered addresses but not the SSID itself). The transcript therefore
contains it; the repo does not. Recorded here because the owner should know exactly which copies
exist, including the one I created.

**Boundary of the sweep.** Text files up to 25 MB, excluding vendor source trees and binary/archive
formats, on drive `D:`. Not swept: other drives, files above that size, and the interiors of further
archives.

---

## 2026-12-05 — CI samples now leave the runner, so a dead VM still tells us why

Both full-LTO attempts killed the machine before it uploaded anything, which is why neither has a log
and why the sampler added mid-way through attempt 2 recorded data nobody will ever see. Printing to
stdout was the wrong destination: it is only durable if the job survives to upload it.

The Build step now commits a sample to a scratch branch, `ci-stats/<run id>`, every 60 s for the
duration of the build, using the job's own token (`contents: write` was already granted for the
release step). Each sample holds the timestamp, total and available memory, swap in use, free space on
`/`, load average, and the three heaviest processes — the last field being the one that names the
culprit if memory is the wall (`ld.lld` versus a thousand parallel `clang` jobs is a different problem
with a different fix). The same lines still go to stdout, so the live log stays readable.

**Verified.** The workflow parses (`yaml.safe_load`) and the step body passes `bash -n`; the sampling
loop was exercised end to end against a local bare repository acting as the remote — two committed and
pushed samples, file readable from the branch — which is how two bugs surfaced: an empty `mem_avail`
field when `/proc/meminfo` has no `MemAvailable`, and a `ps -eo` error line written into the sample on
systems whose `ps` is not GNU. Both now fall back instead of degrading the record. A real token push to
`ci-stats/local-verify` in this repository also succeeded, and the probe branch was deleted afterwards
(0 `ci-stats` branches remain).

**Not verified.** How it behaves when the VM actually dies. That is the whole point of the change and
can only be answered by the next run.

**Reading and removing a run's samples.**

```
gh api repos/OWNER/REPO/contents/stats.txt -H 'Accept: application/vnd.github.raw' -f ref=ci-stats/<run id>
git push origin --delete ci-stats/<run id>
```

**The LTO-aware config gate — done, 2026-12-05.** A `--lto=full` build that succeeded
would have been failed by `scripts/check-config-parity.sh`, because the config then differs from
Samsung's `LTO_NONE` baseline in symbols the protection allowlist does not cover. The gate now takes
the mode the caller asked for (`LTO_MODE`, passed through by `scripts/build.sh`, default `none`), does
two things with it, and no longer needs a permanent LTO whitelist:

* **accepts** exactly the LTO family (`LTO`, `LTO_CLANG`, `LTO_CLANG_THIN`, `LTO_CLANG_FULL`,
  `THINLTO`, `LTO_NONE`, and `FRAME_WARN`, which Kleaf pins to 0 only for `--lto=none`) — and prints
  each one as `declared (LTO=<mode>)`, so a reader sees what was tolerated and why;
* **fails** when the built config does not actually implement the requested mode, in either direction.
  That is the property a whitelist would destroy: "asked for full, got none" must not pass.

Verified by running the gate against real and synthesised configs: (A) the real `lto=none` build with
no mode set still passes with the same 48 protection-only differences — no regression; (B) that same
config asked for `full` fails; (C) a synthesised full-LTO config asked for `full` passes with 5
declared symbols (53 total); (D) it fails when asked for `none`; (F) a synthesised thin config passes
as `thin` with 6 declared (54 total); (G/H) full-as-thin and thin-as-full both fail; (E) an invalid
mode (`all`) exits 2 instead of being treated as `none`.

A later CI run may still die of memory — that is untouched — but it can no longer die of paperwork.

---

## 2026-12-05 — Full LTO on the standard runner: measured, and it does not fit

Run `47524903607`, commit `a3d816b43`, `--lto=full`, with the samples now leaving the runner (previous
entry). The build died again — but this time the last minute before the silence is on record, and it
names the process.

**The runner is not what the docs say.** `MemTotal` read **7,931 MB** in all 59 samples. That is an
8 GB machine, not the 16 GB the earlier estimate assumed, and it had no meaningful swap at the start
(`swap_used=0MB` until the link began). The earlier entry's "16 GB" was an assumption about the
`ubuntu-latest` size; it is wrong for this repo's runner, and everything reasoned from it was reasoning
from a wrong number.

**The link is the wall, and it is not close.** Samples around the end (the action running throughout
was `kbuild_symtypes;lto=full;notrim;with_vmlinux @//msm-kernel:pineapple_gki`, at 877/899):

| time (UTC) | `ld.lld` RSS | mem available | swap used |
|---|---|---|---|
| 14:25:27 | — (compiling) | 4,536 MB | 0 |
| 14:26:29 | 2,121 MB | 4,177 MB | 1,016 MB |
| 14:27:31 | 4,315 MB | 3,433 MB | 2,630 MB |
| 14:28:33 | 6,215 MB | 1,419 MB | 2,297 MB |
| 14:29:35 | 6,428 MB | **763 MB** | 2,369 MB |
| 14:30:37 | 6,346 MB | 808 MB | 2,907 MB |
| 14:31:39 | 6,170 MB | 992 MB | 3,070 MB |
| 14:31:4x | — | — | `##[error]Process completed with exit code 143` / *"The runner has received a shutdown signal"* |

Five minutes after `ld.lld` started, with the machine ~2.5 GB into swap and 763 MB from empty, the
platform shut the VM down. The step exit code 143 (SIGTERM) matches the two earlier attempts; the
difference is that we now know which process was running and how much room was left.

**What this does not establish.** The true memory requirement of the link. `ld.lld`'s RSS plateaued
near 6.4 GB rather than climbing to a peak and dying — plausibly because the plateau *is* thrashing
against swap, not because that was enough. So the honest statement is "more than 11 GB of RAM+swap, by
an unmeasured margin", not a number.

**What it settles.** Full LTO on a standard GitHub runner is not a scheduling or patience problem; the
machine is 8 GB and the monolithic link wants more than the machine and its swap together. No timeout
change, cache wipe, or retry cadence alters that.

**Options that remain.** (1) `--lto=thin` on CI — per-module parallel backends, no single process
holding the whole kernel; the mode that fits this hardware by construction, and now cheap to test
because the gates are ready. (2) Full LTO on a machine with more RAM — the owner's laptop has 16 GB,
which is *plausible* (twice the runner, and a build has hours to spend in swap) but unproven, and the
build would happen in WSL. (3) Stay on `lto=none` like Samsung ships.

**The instrumentation paid for itself.** 59 samples were pushed off the machine; the last one landed
eight seconds before the shutdown, so the record survived precisely the event that erased the two
previous logs. That part of the design is now proven in production, not just in a test.

---

## 2026-12-05 (correction) — Runner size DOES depend on repository visibility

In an earlier reply today I wrote that "visibility changes the bill, not the hardware". **That is false,
and the owner was right to challenge it.** GitHub documents two different standard-runner tables
(`github/docs`, `data/reusables/actions/supported-github-runners.md`):

| `ubuntu-latest` in… | CPU | RAM |
|---|---|---|
| **public** repository | 4 | **16 GB** |
| **private** repository | 2 | **8 GB** |

Our own measurement agrees with the private row: `MemTotal` 7,931 MB, load average ≈6 on 2 CPUs.

**How the mistake happened, because the mechanism matters more than the apology.** I read the billing
page — which is about minutes and says nothing about hardware — and concluded hardware parity from it.
When the hardware page failed to parse, I filled the gap with an assumption instead of reporting it as
unverified. That is precisely the failure this project's own rules warn about, and it produced a wrong
conclusion in `DECISIONS` and `FACTS`: "full LTO does not fit free CI" is true only for a **private**
repository.

**Corrected consequence.** On a public repository the same job gets 4 CPU and 16 GB — the same memory
as the owner's laptop — so a full-LTO build there is a live experiment rather than a dead end. It is in
direct conflict with the reason the repository was made private (the identifier leak), so it waits on
GitHub's GC of the old objects; that is a decision for the owner, not for me.

**One more caution about the same table:** its storage column says 14 GB SSD, while our runner reports a
72 GB root. So the table is not ground truth for storage, and the fact that its RAM/CPU rows match our
measurement is the only reason to trust them here.

---

## 2026-12-05 — Repository is public again; what that changes, and what it re-exposes

The owner made the repository public. Consequences, checked rather than assumed.

**Verified live risk — the un-GC'd objects are fetchable again.** GitHub never ran the GC that the
support ticket asked for, and a public repository serves any object to anyone who knows its SHA. This
was tested from outside the repository's history: fetching the pre-rewrite commit
`030a59f0b27fbd54c8e9fca34c3d3bd2070ba2ee` (quoted in the `build-10` release notes) into an empty
bare repository **succeeded** and produced its commit message. So the pre-rewrite history — including
whatever commit carried the leaked identifiers — is retrievable by anyone holding a SHA from that
period. No public page links to it; a SHA is required; and the leaked material is a network name and
local addresses, not credentials. But the statement "the private repository closed anonymous access"
is no longer true, and should not be relied on.

Options if that is unacceptable: keep the repo private until support completes the GC, or delete and
recreate the repository (guaranteed clean, at the cost of its PRs, releases and Actions history). The
owner has the facts now; the choice is theirs.

**Rolled back, because they only made sense for a private repository**

| item | before | now |
|---|---|---|
| default branch | `claude/s24-ultra-kernel-build-joy4sh` (a working branch) | **`main`** — a visitor lands on the actual tree |
| stale sample branch `ci-stats/47524903607` | left in place as evidence | **deleted** — its numbers are recorded in this log |
| delete branch on merge | off | **on**, now that PRs are a public surface |

**What public visibility changes for the build.** The standard runner is now the public-repository
class: **4 CPU / 16 GB** instead of 2 CPU / 8 GB. The 2026-12-05 measurement entry's conclusion —
"full LTO does not fit free CI" — therefore applies to the *private* runner only, and full LTO is
testable again on the same job, with the sampler watching. Minutes also stop being billed.

**Not rolled back, deliberately.** The redaction rule and the identifier-free documentation stay: they
exist because the data is private, not because the repository was. The off-runner sampler stays: it is
what made the last failure diagnosable. The `ci-stats/<run id>` branches will reappear with the next
run and are expected to be deleted after reading.

---

## 2026-12-05 — Full LTO, third attempt: serialised the links, and the link outgrew the machine

Run `47549219927`, `--lto=full --jobs=1` on the 16 GB public runner. `--jobs=1` did its job: only one
`ld.lld` ever ran, and the Bazel JVM shrank from 3.8 GB to 0.9 GB as it handed memory over. That left
~14 GB for the link alone. The link took it and kept climbing:

| time (UTC) | `ld.lld` RSS | mem available | swap used |
|---|---|---|---|
| 18:11:18 | 4,408 MB | 7,361 MB | 0 |
| 18:12:20 | 7,183 MB | 4,657 MB | 0 |
| 18:13:22 | 7,202 MB | 4,612 MB | 0 |
| 18:14:23 | 9,712 MB | 3,425 MB | 1,354 MB |
| 18:15:25 | **12,305 MB** | 2,573 MB | 3,071 MB |
| 18:15:2x | — | — | `exit 143`, *"the runner has received a shutdown signal"* |

**What this establishes, and why the earlier reading was wrong.** The previous run showed two links of
7.4 GB and 2.8 GB and looked like "two links do not fit". Serialising them showed the truth: 7.4 GB was
the *middle* of one link's growth, not its size. A single full-LTO link of this kernel reaches at least
**12.3 GB and was still rising** when the VM was killed, with another 3 GB in swap. So the requirement is
not "11 GB, just needs to not run twice" — it is "more than 15 GB of RAM+swap, by an unmeasured margin".

**Why it is this large.** Full LTO holds the entire kernel as IR in one process, and this kernel carries
`CONFIG_DEBUG_INFO=y` (DWARF4) plus BTF, which is a large share of that footprint. The knobs that would
shrink it are the ones we have ruled out: dropping debug info breaks BTF and therefore BPF CO-RE;
lowering the LTO optimisation level (`-lto-O1`) trades away the very optimisation that motivates using
LTO at all.

**Conclusion.** Full LTO does not fit a 16 GB standard runner, and there is no larger free machine: the
owner's laptop also has 16 GB. Three attempts, three deaths at the same link, each with a bigger
measured appetite than the last. The remaining honest options are thin LTO (per-module parallel
backends, no single process holding the kernel — the mode this hardware was built for), a paid larger
runner, or `lto=none` as Samsung ships.

**Cost so far**, recorded because it is real: three full-LTO runs, ~3.5 hours of runner time, no artifact.
The instrumentation made every one of them diagnosable, and this one disproved a hypothesis rather than
merely failing again — which is what it was for.

---

## 2026-12-05 — Thin LTO: first successful LTO build of this kernel

Run `47555286925`, `--lto=thin`, on the 16 GB public runner: **success in 52m59s**, all artifacts
produced (`boot.img`, `boot.tar.md5`, AK3 zip, modules zip, `built.config`, `build.log`).

**Why it fits where full LTO did not.** The samples answer it in one line: the largest `ld.lld` ever seen
was **2,369 MB**, against **12,305 MB and still rising** for full LTO. Minimum available memory was
7,760 MB — the machine never came close to the wall. ThinLTO links per module rather than holding the
whole kernel as one unit, which is exactly the property the 2016 LLVM announcement attributes to it.

**The gates passed, both of them.** Banner `Linux version 6.1.162-android14-11-34343818-abS928BXXS6EZK1`,
vendor stamp `#1 SMP PREEMPT Mon Nov  9 00:05:06 UTC 2026`, and config parity in STRICT mode:
**52 symbols differ — the 48 protection symbols plus 4 declared by `--lto=thin`**
(`LTO`, `LTO_CLANG`, `LTO_CLANG_THIN`, `LTO_NONE`), ending in
`PASS: … plus the LTO symbols declared by --lto=thin`. This is the first end-to-end exercise of the
LTO-aware gate that was unit-tested earlier today, and it behaved.

**One correction to that unit test's expectation.** The synthetic thin config assumed 5–6 declared
symbols, including `FRAME_WARN` and `THINLTO`. Reality: `FRAME_WARN` stayed at 0 and `CONFIG_THINLTO`
never differed, so only 4 symbols moved. The allowlist covers a superset — harmless — but the recorded
expectation was wrong and the real number is now known.

**Artifact check, from the image itself.** `kernel_size` is 38,332,928 B against 37,284,352 B for the
`lto=none` build — **1,048,576 B larger (+2.8%)**, not smaller. That is consistent with
`-fsplit-lto-unit` plus the tree's `-import-instr-limit=5` inlining budget, and it is worth stating
plainly: thin LTO here does not shrink the kernel. The release string appears 8 times and the vendor
stamp 4 times inside the extracted `Image`, and `built.config` carries `CONFIG_LTO=y`,
`CONFIG_LTO_CLANG=y`, `CONFIG_LTO_CLANG_THIN=y`.

**Not established.** Whether it performs better or worse than the `lto=none` kernel. No benchmark was
run, phone-side performance measurement is noisy, and a +2.8% size delta says nothing about speed. It is
**not flashed** either, so nothing here speaks to stability on the device — only that it compiled,
passed every gate we have, and produced a flashable image.

---

## 2026-12-05 — zram default compressor switched to zstd (prepared, not built)

The owner asked to switch zram compression from whatever it was to ZSTD, and explicitly asked for no
build yet. What the request turned out to involve, in order:

**It cannot be done at runtime.** `drivers/block/zram/zram_drv.c:2115` — `comp_algorithm_store()`
returns `-EBUSY` when `init_done(zram)`, printing "Can't change algorithm for initialized device". The
device initialises zram0 at boot, so by the time one can type a command it is too late. The two
runtime-adjacent options are a boot-time script (writing `comp_algorithm` before lmkd sets `disksize`),
which the owner rejected long ago as a matter of policy for this device, and a manual
swapoff/reset/re-init sequence, which drops swap on a running phone. Neither is acceptable.

**So it is a kernel default.** `gki_defconfig` gains `CONFIG_ZRAM_DEF_COMP_ZSTD=y`; the Kconfig choice
(`drivers/block/zram/Kconfig:18`) then drops `ZRAM_DEF_COMP_LZORLE`, and the built config's
`CONFIG_ZRAM_DEF_COMP` string becomes `"zstd"` instead of `"lzo-rle"`. Nothing else about zram changes:
`CONFIG_ZRAM=m`, RAMPLUS, writeback and PERF_STAT are Samsung's, and `CONFIG_CRYPTO_ZSTD=y` +
`CONFIG_ZSTD_COMPRESS=y` were already in the config — the algorithm was compiled in all along, it was
just not the chosen default.

**The gates had to learn it.** Both parity gates treat "differs from Samsung" as failure, and this is
a deliberate difference that has nothing to do with protections:

* `check-defconfig-parity.sh` gets a `DECLARED_RE` list kept apart from `ALLOW_RE`, so
  `CONFIG_ZRAM_DEF_COMP_ZSTD` prints as `declared (not a protection)` instead of `DISALLOWED`.
* `check-config-parity.sh` accepts the three symbols the choice moves
  (`ZRAM_DEF_COMP`, `ZRAM_DEF_COMP_ZSTD`, `ZRAM_DEF_COMP_LZORLE`) as `declared (zram=zstd)`. And it
  verifies the result — but only when the build says what it asked for: `scripts/build.sh` passes
  `ZRAM_DEF=zstd`, and with it set the gate fails unless the config really says
  `CONFIG_ZRAM_DEF_COMP="zstd"`. Left unset (manual runs, device dumps, the stock baseline), it neither
  requires nor complains, so old configs remain checkable.

Verified locally: the defconfig gate passes and names the added symbol as declared; the config gate
passes a zstd config with 3 declared symbols (55 differences), fails a lzo-rle config when told
`ZRAM_DEF=zstd`, and still passes older configs when not told. **Not built, not flashed** — as asked.
The default changes only in the next compiled and flashed kernel.

**What is still unknown:** which algorithm the phone is running *right now*. The dump never reads
`/sys/block/zram0/comp_algorithm`, and lmkd could in principle have set one at boot; `lzo-rle` is what
the defconfig has always said. One command answers it: `su -c 'cat /sys/block/zram0/comp_algorithm'`
(active entry in brackets). After flashing the new kernel, the same command should show `[zstd]`.

---

## 2026-12-28 — Writing rules, a scanner for device data, and a comparison with another S24 kernel

Three things landed on the owner's request.

**How we write.** `docs/WRITING.md` collects the rules every explanation here follows — docs, commit
messages, PR bodies, comments. The rules come from two recent studies the owner pointed at: Zonder
Labs' clarity study of AI versus human writing (2026-11-09), which names three faults (hidden actors
and actions, vague wording, empty statements with misplaced emphasis), and arXiv:2610.29162
(2026-10-21), which measures constructions that make readers work harder: inanimate subjects with
human verbs, rare word sequences, long dependencies, stacked nouns. The guide gives rules, six
before/after examples from this project, and a checklist. `.github/pull_request_template.md` puts the
same shape on PRs: what changed, why, how it was verified, and whether the kernel identity or parity
gates are touched.

**Sensitive data: the rule is now absolute and enforced.** `CLAUDE.md` rewrites the redaction section
as a prohibition with no exceptions — no network name, BSSID, MAC, IP, carrier, phone number, IMEI,
serial, e-mail, account ID, app list, hostname or user-name path, anywhere, in any file or message,
including examples and quotes. Two things make it harder to forget: the section spells out the cost
of the 2026-11-12 incident, and `scripts/check-sensitive.sh` is a mechanical check that CI now runs
before the parity gates. The scanner reads `docs/`, `scripts/`, `tools/`, `.github/`, the top-level
Markdown files and the last 200 commit messages, matches MAC/IP/e-mail/network-name/serial shapes,
prints the file, line and category (never the value, so a CI log cannot repeat the leak), and fails
the build. Verified: it passes on this tree and fails on a scratch repository where a MAC, an IPv4
address, a network name, an e-mail and a 15-digit number were planted.

**Comparison with the YuzakiKokuban S24 kernel** (read-only). `docs/COMPARISON-yuzaki-kokuban.md`
records it in full; the short version:

* They disable `UH`, `RKP`, `KDP`, `SECURITY_DEFEX`, `FIVE` and `INTEGRITY` at build time; `PROCA`
  and `GAF` fall away through Kconfig dependencies. We disable the same protections except that we
  leave `INTEGRITY` itself on.
* They keep `MODULE_SIG_PROTECT` on, because they compile and ship their own modules; we must turn
  it off because we load Samsung's stock modules against a self-signed kernel.
* They integrate KernelSU ("BakaSU") into the kernel with manual hooks plus SUSFS and Hybrid Mount;
  our tree has no root code at all.
* `TRIM_UNUSED_KSYMS` is off for them and on for us; LTO is none for them, thin for us.

Facts were read from their `arch/arm64/configs/defconfig`, `configs/projects.json`, `ci_core_rs/src/build.rs`
and patch files, and from our own config files. Nothing of theirs was built or flashed.

---

## 2026-12-28 — Project direction: "Vanilla+" and a register for declared changes

The owner changed the premise. The tree is no longer promised to differ from stock only by the
protections: it stays Samsung's source with occasional deliberate changes ("Vanilla+"). The first two
are already here — the zstd zram default (in tree, not built) and thin LTO (built and flashed). Two
more are named as candidates and explicitly not started: CPU/GPU governor switching and undervolting.

Three things were needed to keep that honest.

**`docs/DECLARED-CHANGES.md` is now the complete list.** Six rows: the seven protections, the zstd
default, thin LTO, the release-string fallback, the build stamp and the `build_kernel_GKI.sh`
executable bit. The file also writes down the four steps a new change must go through — a row in the
register, permission in the gate that would otherwise fail on it, a `DECISIONS` entry, and a build plus
flash to back it — and records the two candidates so nobody mistakes them for work in progress.

**A new gate watches source edits.** `scripts/check-source-parity.sh` compares `kernel_platform` and
`build_kernel_GKI.sh` against the vanilla branch and fails on any changed file that is not in its
declared list. The existing gates compare config symbols only, so a hand-edited driver would pass all
of them. CI runs the new gate right after the defconfig parity step.

**Wording fixed where it went stale.** README said the kernel was "the seven protections off,
nothing else changed"; it now points at the register. CLAUDE.md states the direction and the rule that
an unregistered divergence is a defect.

Verified: the source gate passes on this tree and names the six declared files; the sensitive-data
scanner passes; the workflow parses with the new step; the defconfig gate still passes.
