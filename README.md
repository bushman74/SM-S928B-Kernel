# Samsung Galaxy S24 Ultra — custom GKI kernel (SM-S928B / e3q)

A from-source rebuild of Samsung's own kernel for the **Galaxy S24 Ultra (SM-S928B)**, changed as
little as possible so that a *self-built* kernel boots on a phone whose firmware is otherwise stock.
The guiding rule is *conservatism*: compile Samsung's **unmodified** source, add only a small,
reviewable patch series, and never claim something works until it has been flashed and checked on
the actual device.

> **Status — device-verified on Android 17 (2026-11-12).**
> The tree is Samsung's Android 17 drop `S928BXXS6EZJ1` (kernel **6.1.162**, KMI unchanged at
> `android14-6.1`). The kernel it produces — the seven Samsung/Android protections off, plus a short declared
> list of deliberate changes (`docs/DECLARED-CHANGES.md`) — **boots on the phone, and a full on-device dump verified it** (`docs/FACTS.md` §0.8):
> 542 modules loaded with only the three test modules that stock also leaves out; Wi-Fi associated
> (802.11ax, 5 GHz, valid IPv4, internet validated); cellular *in service* for both voice and data;
> sound card with 49 PCM devices; ADSP/MSS/CDSP running; camera opened by the camera app; S-Pen,
> touch and both card slots present; PD fast charging at 2.7 A; and no kernel fault of any kind
> (`Call trace`, `BUG:`, `WARNING:`, `hung task` all zero, pstore empty).
>
> **Root and SUSFS are not part of this tree.** KernelSU Next runs in **LKM mode** — its manager
> patches `init_boot.img` on the device and loads `kernelsu.ko` from there — and SUSFS is installed
> the same way, as an LKM inside that same `init_boot.img`. Nothing under `kernel_platform/` is
> patched for either, and the kernel needs no change to host them: the gate that would reject a
> module signed by someone else is already open (`MODULE_SIG_PROTECT` off, protection #7).

This repository is a work log as much as a kernel tree: every change is a small commit with its
reasoning, so a boot failure can be bisected to one decision. If you are reading it to learn how a
Samsung GKI kernel is rebuilt and rooted from scratch, the [documentation map](#where-things-are)
below is the place to start.

---

## ⚠️ Before you flash anything

This produces a **kernel that replaces part of your phone's firmware.** Treat it accordingly:

- You need an **unlocked bootloader** and you accept the risk that comes with it.
- **Compiling is not testing.** No build here is promised to boot. Each build's flashing guide
  states the expected good outcome *and* the failure signature for every step.
- **Keep a rollback ready** — at minimum your current stock `boot.img`, ideally the full stock
  `S928BXXU6EZIF` firmware (the build the phone now runs) — *before* you flash. The kernel-only first flash is designed so that
  rollback is a single re-flash.
- Do **not** flash the `vendor_*`/`system_dlkm*` images that appear in build logs — they are
  byproducts, not release artifacts.

**The flashing and rollback procedure is [`docs/FLASHING.md`](docs/FLASHING.md). Read it fully
before flashing.** There is no warranty; see [Disclaimer](#disclaimer).

---

## The device

| | |
|---|---|
| Model | SM-S928B (international) · codename **e3q** |
| SoC | Qualcomm SM8650 / Snapdragon 8 Gen 3 (`pineapple`) |
| Kernel | Linux **6.1.162**, GKI 2.0, KMI `android14-6.1` |
| Source base | Samsung OSRC for firmware `S928BXXU6EZJB` = the `S928BXXU6EZIF` base archive + Samsung's `S6EZJ1` kernel update (tagged `osrc/S928BXXU6EZJB`; see `docs/FACTS.md` §0.1 for why the firmware and the kernel revision carry different names) |
| Toolchain | Clang `r487747c` (the compiler Samsung's scripts specify), `--lto=none` to match stock module ABI |

The full, cited version of these facts — build strings, partition layout, config symbols, module
inventory — lives in [`docs/FACTS.md`](docs/FACTS.md), which is the project's ground truth.

---

## What we change — and what we deliberately don't

**We change only what a self-built kernel needs to boot on this device:**

- **Disable the six Samsung boot-blocking protections** — uH/RKP/KDP, DEFEX, PROCA, FIVE — at the
  defconfig level, one protection per commit. These accept only Samsung's own signed kernel and
  bootloop a modified one; they are the minimum removal required to boot our build.

Root (KernelSU Next) and SUSFS are **not** changes to this source tree: both are kernel modules
installed into `init_boot.img` by their own installers, in LKM mode (see the status block above).
The tree is compiled, flashed and verified without them, and neither is referenced by any script
here.

**We deliberately don't touch:**

- **Firmware-coupled subsystems** — display/DPU, KGSL (GPU), camera, audio, modem/IPA,
  remoteproc. They talk to blobs in partitions we are not replacing; changing them breaks the
  device in ways that look like unrelated bugs.
- **The kernel version** beyond its LTS sublevel (it would break the stock module ABI), and
- **Qualcomm CLO backporting** — explicitly out of scope (see `docs/DECISIONS.md`).

Everything we add lives as a rebasable patch series on top of the pristine Samsung import, so it
can be replayed onto the next Samsung source drop and audited line by line.

---

## How a build happens

Builds run **only in GitHub Actions**, started **by hand** (`workflow_dispatch` on the
[Build kernel](.github/workflows/build.yml) workflow) — never automatically, to keep CI minutes
and disk deliberate. There are no prebuilt kernels checked into this repo; you produce one by
running the workflow. Toolchain fetch, compile, and packaging each self-check and fail loudly
rather than shipping a bad artifact.

A green run uploads each of these as a **separate artifact in its native extension** — no wrapping
zip (`upload-artifact@v7` with `archive: false`), so you download the file itself, ready to flash:

| File | What it is |
|---|---|
| `e3q-kernel-<date>-AK3.zip` | **The flashable kernel** — an AnyKernel3 zip for a custom recovery (primary method). |
| `boot.tar.md5` | Odin (Download-Mode) image — the no-recovery fallback. |
| `boot.img` | Raw kernel image — for the `dd`/Heimdall path. |
| `e3q-modules-<date>.zip` | The vendor modules built against this kernel (reference; not flashed for the first boot). |

Run the workflow with the **`release`** input enabled to also publish these files to the
repository's **[Releases](../../releases)** section, alongside a `SHA256SUMS` file — download it
next to the artifacts and run `sha256sum -c SHA256SUMS` to verify their integrity before flashing.

The single canonical build command is [`scripts/build.sh`](scripts/build.sh); repacking is
[`scripts/package.sh`](scripts/package.sh). Never hand-run a different command — CI and local must
not diverge.

---

## Where things are

Each document owns one lane; start with the one that matches your question.

| Path | What it is | Read it when you want… |
|---|---|---|
| `README.md` (this file) | Orientation, status, safety, and the map. | …the 30-second picture. |
| [`docs/FACTS.md`](docs/FACTS.md) | Ground-truth facts about the device and source tree, each cited to the file it came from. | …an exact value (version, config symbol, partition, path). |
| [`docs/PLAN.md`](docs/PLAN.md) | The phased roadmap, each phase gated by a real on-device check. | …to know what's done and what's next. |
| [`docs/DECISIONS.md`](docs/DECISIONS.md) | Dated log of settled choices and their reasoning. | …to know *why* something is the way it is before reopening it. |
| [`docs/HANDBOOK.md`](docs/HANDBOOK.md) | The deep technical reference — GKI, Samsung security stack, the build system, the module ABI. | …to actually understand the machinery. |
| [`docs/FLASHING.md`](docs/FLASHING.md) | Owner-facing flash + rollback procedure. | …to put a build on the phone (and get back). |
| [`CLAUDE.md`](CLAUDE.md) | The standing engineering rules this repo is built under. | …to contribute in the project's style. |
| `.claude/skills/e3q-kernel/` | The operational build/patch/package/flash procedure. | …the step-by-step for a specific operation. |
| `scripts/` | `setup-toolchain.sh`, `build.sh`, `package.sh` — the build pipeline. | …to see exactly how a build is produced. |
| `anykernel3/` · `anykernel/` | osm0sis's AnyKernel3 (pinned submodule, unmodified) + our small e3q config. | …to see how the flashable zip is assembled. |
| `kernel_platform/` · `vendor/` | The Samsung GKI kernel and Qualcomm driver sources (the OSRC drop). | …to read Samsung's actual code. |

---

## Branch model

```
vanilla   Import-only. One commit per Samsung OSRC drop, tagged by firmware build string
          (current: osrc/S928BXXU6EZJB). Pristine — nothing else ever lands here.
main      vanilla + our patch series. This is what CI builds.
task/*    Short-lived branches, opened as pull requests into main and merged when done.
```

Build **variants** (toolchain, LTO mode) are **workflow inputs**, not branches — a variant is a way
to build the same code, not a change to it. Every new Samsung
source drop is imported onto `vanilla`, then the patch series is replayed onto it; a patch that no
longer applies is treated as a signal to investigate, not to force.

---

## Roadmap

| Phase | Goal | State |
|---|---|---|
| **1** | Reproducible build of Samsung's source that boots with all hardware working (protections off, otherwise unmodified). | **Done — device-verified twice.** Build #9 on the Android 16 drop (`S928BXXU5DZDP`, 6.1.145) and the Android 17 build (`S928BXXS6EZJ1`, 6.1.162, dump of 2026-11-12) both boot; hardware parity is recorded in `docs/FACTS.md` §0.3.3 and §0.8. |
| **2** | Reproducibility hardening; a tested flash/rollback procedure. | **Done.** `docs/FLASHING.md` written and rollback exercised; regression baseline in `docs/REGRESSION.md`; config-parity gates in `scripts/`. |
| **3** | Keep the tree current with Samsung's releases. | **Ongoing.** Each OSRC drop is imported as two commits when Samsung ships it in two parts, the protection series is replayed, `docs/FACTS.md` is re-read off the new tree, and the result is built in CI before it is trusted. The Android 17 import (2026-11-11) is the worked example. |
| **4** | Read the device back. | **Done.** `kernel_debug.sh` collects 28 files of evidence in one run and `docs/HANDBOOK.md` §16 explains how to read them. This is what turned "it booted" into the hardware table in `FACTS.md` §0.8. |

Root and SUSFS do not appear here as phases: they are installed into `init_boot.img` as kernel
modules, independently of this tree, and neither requires a kernel change from us.

Each phase has an **exit gate that requires a real flash on real hardware** — see
[`docs/PLAN.md`](docs/PLAN.md) for the gates and the per-phase checklist.

---

## Built on

- **Samsung Open Source Release Center** — the kernel and driver source (`S928BXXS6EZJ1`).
- **[osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3)** — the flashing engine, vendored
  as a pinned submodule and used unmodified.
- **[KernelSU Next](https://github.com/KernelSU-Next/KernelSU-Next)** — root, delivered as an LKM
  inside `init_boot.img` by its own manager. Not built, patched or linked by this tree; mentioned
  because the kernel has to tolerate a foreign-signed module, which it does (§0.8: the SUSFS guard
  LKM loads).

## License

The kernel and driver sources under `kernel_platform/` and `vendor/` are Samsung's OSRC release
and are licensed **GPLv2** (the Linux kernel license); our changes to them are likewise GPLv2. The
AnyKernel3 submodule carries its own license — see `anykernel3/LICENSE`.

## Disclaimer

This is a personal, in-progress project for one specific unlocked device. Flashing a custom kernel
can leave a phone temporarily unbootable and, in the worst case, harder to recover; you do it at
your own risk and are responsible for keeping the backups described in
[`docs/FLASHING.md`](docs/FLASHING.md). **No warranty of any kind.** Nothing here is affiliated
with or endorsed by Samsung, Qualcomm, or Google.
