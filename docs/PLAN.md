# Plan

Phases are sequential. Each has an **exit gate** that requires a real flash on real hardware. No
phase begins before the previous gate passes.

The shape of the work is unusual and worth stating once: Samsung ships a tarball, not a git history,
and the vendor changes its own source between drops. So the project is not a feature roadmap — it is
a **rebuild loop**: import a drop, replay a six-commit series (five protections + one cosmetic
release-string patch), build it in CI, flash it, and read the device back. Phases 0-4 are that loop being built; Phase 5 is the check that runs every
time it turns.

---

## Phase 0 — Discovery

**Goal:** know what we actually have, with zero assumptions. Deliverable: a filled-in `docs/FACTS.md`.

- [x] Obtain the SM-S928B source archive; record the firmware build string and both SHA256s
- [x] Extract to scratch (outside the repo); map the directory layout
- [x] Determine build system: Kleaf/Bazel, not legacy
- [x] Identify the e3q defconfig / bazel wiring by name (`msm-kernel/lego.bzl`, no `e3q_defconfig`)
- [x] Record exact kernel VERSION/PATCHLEVEL/SUBLEVEL and `CONFIG_LOCALVERSION`
- [x] Transcribe Samsung's shipped build instructions verbatim
- [x] Identify the reference Clang version (`r487747c`) and confirm it did not move in later drops
- [x] Confirm partition layout: `boot` = kernel, `init_boot` = generic ramdisk, `vendor_boot` = vendor
      ramdisk, `vendor_dlkm` = modules; header v4
- [x] Record ramdisk compression (`lz4` legacy) and whether SEANDROIDENFORCE is present (boot: yes)
- [x] Record vbmeta / AVB: a self-built, unsigned `boot.img` boots on this unit, so whatever the
      vbmeta state is, it permits a custom kernel
- [x] Pull `modules.load` + `ls /vendor/lib/modules/` from the device; build the module inventory
- [x] Locate Samsung security modules; record their real `CONFIG_` symbols and paths
- [x] Record `CONFIG_KPROBES`, `CONFIG_MODVERSIONS`, `CONFIG_CFI_CLANG`, `CONFIG_LTO_*`,
      `CONFIG_MODULE_SIG*`
- [x] Fill in `docs/FACTS.md` completely

**Exit gate: MET** — `docs/FACTS.md` has no `TBD` left in a *(blocking)* field.

---

## Phase 1 — A reproducible build that boots

**Goal:** compile Samsung's source and boot it with all hardware working, changing only the minimum
required to make a *self-built* kernel boot on **this** device.

> **Why the protections come off here and not later.** We flash a **self-built (modified) kernel**
> built from pristine Samsung source, where UH/RKP/KDP, DEFEX, PROCA and FIVE are on by default; they
> accept only Samsung's own signed image. Turning them off *is* part of "the minimum to boot". The
> seventh, `MODULE_SIG_PROTECT`, is not a boot blocker at all — it silently rejects Samsung-signed GKI
> modules on a kernel signed with our key, which killed Wi-Fi/BT/NFC until it was turned off
> (`FACTS` §0.3.1). Both reasons are measured, not assumed.

- [x] Import the archive to `vanilla`; tag `osrc/<build-string>` (`osrc/S928BXXS6EZJ1` today;
      earlier drops `osrc/S928BXXU5DZDP`, `osrc/S928BXXU6EZIF`)
- [x] `scripts/setup-toolchain.sh` — fetch the reference Clang + prebuilts
- [x] `scripts/build.sh` — the single canonical build invocation
- [x] **Disable the protections, one per commit**, at the defconfig level (evidence: `FACTS` §0.4;
      none is force-selected). Granular so a bootloop bisects to one protection
- [x] `scripts/package.sh` — repack into a flashable `boot.img` (+ SEANDROIDENFORCE, arm64 AK3 tools)
- [x] `.github/workflows/build.yml` green, manual-only
- [x] Owner flashes the result

**Exit gate: MET twice.**
- 2026-08-15, the Android 16 drop (`S928BXXU5DZDP`, 6.1.145): Build #9 boots with Wi-Fi, Bluetooth,
  mobile data, S-Pen, camera, fingerprint **and audio** working (`FACTS` §0.3.3).
- 2026-11-12, the Android 17 drop (`S928BXXS6EZJ1`, 6.1.162): boots on `S928BXXU6EZIF` firmware and
  passes the full dump checklist in `FACTS` §0.8 — 542 modules with only the three stock also omits,
  Wi-Fi associated with a validated internet connection, cellular in service, sound card with 49 PCM
  devices, DSPs running, camera opened by the app, no kernel faults.

---

## Phase 2 — Reproducibility hardening

- [~] Build twice from a clean checkout and diff the artifacts (timestamps pinned in the workflow;
      the full double-build diff has not been re-run since the toolchain pin)
- [x] ccache + prebuilts cached in CI; build time recorded (~59 min cold)
- [x] `docs/FLASHING.md` written, rollback exercised
- [x] A regression baseline captured before any behavioural change (`docs/REGRESSION.md`)

**Exit gate: MET** — the owner has flashed, reverted to stock, and re-flashed unaided.

---

## Phase 3 — Stay current with Samsung's drops

**Goal:** a new vendor release costs an afternoon, not a week — and never becomes a blind force-push.

- [x] The import is reproducible: `scripts/import-vanilla.sh <zip> [overlay.zip]` handles both the
      single-archive shape and the two-part shape Samsung used for Android 17, and makes base and
      overlay separate commits so each archive stays auditable
- [x] The series is six commits touching three files (the defconfig, plus `setlocalversion` in both
      kernel trees for the release string), so replaying it is a review, not a rewrite
      (`git diff vanilla HEAD -- kernel_platform vendor` lists exactly those paths)
- [x] CI gates the replay mechanically: `check-defconfig-parity.sh` compares the working tree against
      the `vanilla` tag and fails on any non-allowlisted defconfig change
- [x] `docs/FACTS.md` is re-read off each new tree (version, line numbers, archive hashes) — the
      numbers in it are citations, and stale citations are worse than none
- [x] The whole-config gate is provenance-aware: STRICT while the committed stock baseline matches
      the tree's kernel version, REVIEW (report, don't fail) once the source has moved past it

**Exit gate for each drop:** CI green with the defconfig gate passing, every config difference from
the previous drop attributed, and `FACTS` updated. Device verification is Phase 4.

---

## Phase 4 — Read the device back

**Goal:** replace "it booted" with evidence, in one run, on the phone, without a PC.

- [x] `kernel_debug.sh` — 28 files per run: modules vs every `modules.load`, running config, audio,
      DSPs, camera, radios, thermal, binder services, dmesg + logcat, pstore, taint, boot KPI
- [x] `scripts/verify-hw.sh` — PASS/FAIL verdict for the subsystems that matter, and it now actually
      finds the config baseline it compares against
- [x] `docs/HANDBOOK.md` §16 — how to read a dump: which line answers which question, how to
      decode the taint mask, why a protection symbol can be *absent*, and which counters used to lie
- [x] First full read: `FACTS` §0.8 (2026-11-12), which is why Phase 1's gate could be called met
      twice instead of once

**Exit gate: MET** — a dump answered every hardware question without a follow-up round trip, and the
two questions it could not answer were named rather than guessed.

---

## Phase 5 — The regression checklist (runs at every gate)

Not a performance programme — a guard against silent breakage. At each flash the owner confirms:
boots; Wi-Fi (associate + internet); mobile data; calls in both directions; Bluetooth pair + audio;
audio playback and recording; camera capture; fingerprint unlock; S-Pen hover and write; charging;
no new bootloader screen. Record the result in `docs/MEASUREMENTS.md` against the commit SHA.

Anything that cannot be judged from a dump stays manual on purpose: sound, image quality, a call
actually connecting, and a real unlock.

---

## Explicitly out of scope

- **Qualcomm CLO backporting** — dropped 2026-08-11. No CLO remotes, no cherry-picks.
- **AutoFDO** — dropped. No `android14-6.1` profiles upstream; self-profiling needs ETE/TRBE.
- **Kernel version bumps** beyond the vendor's LTS SUBLEVEL — breaks the stock module ABI.
- **Building root or SUSFS into the kernel.** Both are LKMs installed into `init_boot.img` by their
  own installers and need nothing from this tree (`DECISIONS` 2026-11-12).
