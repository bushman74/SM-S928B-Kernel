# FACTS — ground truth about this tree

Every value here must be **read out of the source tree or off the device**, never recalled
from general knowledge. If a value is unknown, leave `TBD` — never fill a field with something
plausible. Fields marked *(blocking)* must be resolved before Phase 1 starts.

Last updated: `2026-11-12` · By: `first full device verification on Android 17 (§0.8)`. §0.1, §0.2,
§0.4 and §0.5 are source facts re-read from the `S928BXXS6EZJ1` tree; §0.3, §0.6 and the parts of §0.7
that quote measurements are device facts from two eras — the Android 16 build (2026-08) and the
Android 17 build (2026-11) — and each says which. Where the two disagree, the newer one wins.

**Redaction rule.** Values read off the device are redacted per `CLAUDE.md` before they are written here:
no SSID, BSSID, MAC, LAN address, carrier, number, IMEI or serial. Where such a value would have
been quoted, the technical property is stated instead — and the omission says so, so that it does
not look like an oversight to a later reader.

Evidence convention: paths below are relative to the extracted kernel root
`<extracted>/kernel/` (the archive's `Kernel.tar.gz`), whose top level is
`build_kernel_GKI.sh`, `kernel_platform/`, `vendor/`. `file:line` citations are from that tree.

> **Doc-drift flag (read this first).** `CLAUDE.md` and `docs/PLAN.md` describe the device as
> "Android 14 KMI". This drop is an **Android 17** firmware (archive name `..._17_...`;
> `README_Platform.txt` says "version info - Android 17.0"). The **GKI kernel is still 6.1 — now
> 6.1.162 — with KMI `android14-6.1`** (see §0.2, §0.6): that string is a KMI generation, not the
> platform Android version, and Samsung did not move it for the Android 17 drop. Nothing about the
> plan breaks; the "Android 14" wording in the docs is just imprecise. Recorded in `DECISIONS.md`
> 2026-08-12 and again for the new drop on 2026-11-11.

---

## 0.1 Source archive

| Field | Value |
|---|---|
| Archive filename | `SM-S928B_17_Opensource.zip` (base) **plus** `SM-S928B_17_Opensource_S928BXXS6EZJ1.zip` (overlay) — Samsung ships this source in two parts *(blocking — resolved)* |
| Firmware build string | **`S928BXXS6EZJ1`**, on a base archive of `S928BXXU6EZIF`. `README_Kernel.txt`: "Download and unzip the kernel source of S928BXXU6EZIF. Unzip and update the kernel source of S928BXXS6EZJ1." The overlay carries the build string; the base archive's filename does not. *(blocking — resolved)* |
| Build target (from README) | `e3q_eur_openx` → MODEL=`e3q`, REGION=`eur`, CARRIER=`openx`, VARIANT=`user` (unchanged) |
| Download date | `2026-11-11` (owner-supplied from Samsung; `Kernel.tar.gz` mtime inside the base zip: 2026-11-11 08:04) |
| SHA256 (outer zip) | base `1a9f026e017bcd8b93a48b5098c73c28044a5c897a46fa589375f1298582c6c7`; overlay `dafeb7ca18dd293978b3d16e05d29461f21ff318a2fe25312c1ff129315b889b` |
| Outer zip size | `670,678,439` bytes (640 MB) base; `301,262` bytes overlay |
| Zip contents | base: `Kernel.tar.gz` (641,912,477 B), `Platform.tar.gz` (42,479,022 B), `README_Kernel.txt` (3,636 B), `README_Platform.txt` (2,148 B). overlay: five source files (two under `kernel/locking`, three devicetrees) under `Kernel/kernel_platform/` |
| Extracted kernel tree size | `3,277,944,341` bytes (3.05 GiB) — sum of the imported files, i.e. `Kernel.tar.gz` unpacked **minus** `kernel_platform/gcc/` and the dangling `bazel-*` symlinks |

### The 2026-11-22 drop (firmware `S928BXXU6EZJB`) — and what its names actually mean

Samsung shipped the source for the next firmware in the same two-part shape, and the names in it do
**not** match the firmware number. Read out of the files rather than from the download page:

| | |
|---|---|
| Delivered as | a folder `S928BXXU6EZJB/` holding the **unchanged base** plus one update |
| Base `Kernel.tar.gz` | sha256 `67efbdab…91bd818` — **byte-identical** to the base imported on 2026-11-11 |
| Update archive | `S928BXXS6EZJ1_kernel.tar.gz`, 417,796 B, sha256 `7eadbf23…01df32` |
| Update's own README | *"Download and unzip the kernel source of S928BXXU6EZIF. Unzip and update the kernel source of S928BXXS6EZJ1."* |
| Folder around the update | names **ten** builds: `S928BXXS6EZJ1`, `S9280ZHS6EZJ1`, `S928NKSS6EZJ1`, `S928U1UES6EZJ1`, `S928USQS6EZJ1`, `S928BXXU6EZJB`, `S928NKSU6EZJB`, `S9280ZHU6EZJD`, `S928U1UEU6EZJD`, `S928USQU6EZJD` |
| Kernel identity in the update | `sec_env.mk` / `build.config.sec_env`: `BUILD_NUMBER:=S928BXXS6EZJ1` (was `…U6EZIF`), `SEC_QUICKBUILD_ID:=117578131` (was `116948308`), `CL_SYNC:=34343818` **unchanged** |
| Repo tag for the pristine tree | **`osrc/S928BXXU6EZJB`** (the firmware bundle the owner has); `osrc/S928BXXS6EZJ1` keeps the earlier revision of the same-named overlay |

**The rule this settles:** the source package is named after the **kernel revision**
(`S928BXXS6EZJ1`), not after the firmware (`U6EZJB`, `U6EZJD`). Five model/region SKUs re-use the same
kernel, which is why one overlay carries ten build strings. Whenever a bundle is named after the
firmware and the archive inside is named after the kernel, the *archive* is the truth for what this
tree contains, and the firmware bundle is what the device runs.

**Overlay contents:** ten files, of which two are byte-identical to what we already had
(`kernel/locking/rtmutex.c`, `rtmutex_api.c`) and eight take effect — three identity files, three
devicetrees (`pineapple-v2`, `pineapplep-v2` including a new `qcom,mmrm-test` node, and the e3q
model dts), one new generated overlay artefact
(`…-mtp-overlay--0x35417d6b5ad5c1ca.dts`), and `cam_generated_h` whose only change is a build
timestamp. No Kconfig, defconfig or Makefile is touched, so the config baseline in
`docs/baseline/` stays valid — the kernel version remains `6.1.162`.

**One artefact deliberately kept:** the previous drop's own generated overlay file
(`…-mtp-overlay-0x4fdaf0372aad5a16.dts`) remains in the tree. Nothing references either file by name
(checked tree-wide), Samsung's instruction is "unzip and update" — a copy-over delta that deletes
nothing — and dropping it would make the import less faithful, not more.

### The 2026-11-28 drop (`S928BXXS6EZK1`) — a security round, not devicetree churn

| | |
|---|---|
| Delivered as | folder `S928BXXS6EZK1/`: the **unchanged base** plus one update |
| Base `Kernel.tar.gz` | sha256 `67efbdab…91bd818` — still byte-identical to the 2026-11-11 base |
| Update archive | `S928BXXS6EZK1_kernel.tar.gz`, 793,204 B, sha256 `cc40b0a542572f9e292d66a87fe0aa1d7370a2bbab57396f0d6bf8c75fd5eda8` |
| Update's README | *"Download and unzip the kernel source of S928BXXU6EZIF. Unzip and update the kernel source of S928BXXS6EZK1."* |
| Folder builds | `S928BXXS6EZK1`, `S9280ZHS6EZK1`, `S928NKSS6EZK1`, `S928USQS6EZK1` — four SKUs, one kernel |
| Kernel identity | `BUILD_NUMBER:=S928BXXS6EZK1`, `SEC_QUICKBUILD_ID:=117881716`, `CL_SYNC:=34343818` (unchanged) |
| Repo tag | **`osrc/S928BXXS6EZK1`** |

**Contents:** 40 files, two of them byte-identical to what we already had (`kernel/locking/rtmutex*`),
leaving 38 effective changes. The shape is an LTS security round — KVM/pKVM (four files under
`arch/arm64/kvm/hyp/`), HID (`hid-core`, `hid-logitech-dj`, `i2c-hid-core`, `uhid`, `usbhid`, plus
`include/linux/hid.h`), `kernel/exit.c`, `kernel/signal.c`, `kernel/time/posix-cpu-timers.c`,
`net/bluetooth/rfcomm/sock.c`, `net/bluetooth/sco.c`, `dataipa/…/ipa_nat.c`,
`graphics-kernel/adreno_gen7_hwsched_hfi.c` — plus the devicetrees, the three identity files, a new
generated overlay artefact (`…-mtp-overlay-pineapple-audio-e3q-r00-pineapple-eva-0x5d963d60ee12bb5c.dts`)
and `cam_generated_h` (build stamp only: `Fri Nov 27 02:16:33 UTC 2026`, host `21DN4913`). No Kconfig,
defconfig or Makefile — the kernel stays `6.1.162` and the config baseline stays valid.

## 0.2 Tree layout

| Field | Value |
|---|---|
| `kernel_platform/` present? | **YES** *(blocking — resolved)* |
| Subdirectories under it | `build/`, `common/` (GKI 6.1 kernel, Samsung-modified), `msm-kernel/` (QC SoC kernel + build configs + bazel + `lego.bzl`), `external/`, `gcc/` (host x86_64 GCC + lcov — **no clang here**), `qcom/`, `tools/`; symlinks `WORKSPACE`→`msm-kernel/bazel.WORKSPACE`, `build_with_bazel.py`→`msm-kernel/…`, `vendor`→`../vendor`; file `build.config` |
| Build system | **Kleaf / Bazel (GKI 2.0)**, not legacy *(blocking — resolved)*. `kernel_platform/build.config` sources `msm-kernel/build.config.msm.pineapple`; `WORKSPACE` + `build_with_bazel.py` present |
| Build entry point script(s) | Top wrapper `build_kernel_GKI.sh <BUILD_TARGET> <VARIANT> <CHIPSET>` → runs `RECOMPILE_KERNEL=1 ./kernel_platform/build/android/prepare_vendor.sh pineapple gki gki`. README's canonical form: `RECOMPILE_KERNEL=1 ./kernel_platform/build/android/prepare_vendor.sh sec gki`. *(blocking — resolved)* |
| Bazel target for e3q | No hand-invoked `//…:…_dist` label; the model is wired through **`kernel_platform/msm-kernel/lego.bzl`** (`lego_model = 'e3q'`, a 64-entry `lego_module_list`, and the `e3q_eur_openx_*` dtbo list). The build is driven by `prepare_vendor.sh pineapple gki`, which generates/invokes the bazel targets. The `prepare_vendor.sh` invocation is the ground-truth entry; the exact internal bazel label is lego-generated (open item, non-blocking — `scripts/build.sh` will wrap `prepare_vendor.sh`). |
| Defconfig path(s) matching e3q/pineapple | **GKI Image config (holds Samsung security + module config):** `kernel_platform/common/arch/arm64/configs/gki_defconfig`. **SoC/vendor:** `kernel_platform/msm-kernel/arch/arm64/configs/gki_defconfig`, `.../vendor/pineapple_GKI.config`. **Samsung OEM defconfigs:** `.../oem/pineapple_sec_defconfig` (user), `pineapple_sec_eng_defconfig`, `pineapple_sec_userdebug_defconfig`. **Model wiring:** `msm-kernel/lego.bzl`. There is **no standalone `e3q_defconfig`** — model differentiation is via lego on top of the pineapple/sec configs. *(blocking — resolved)* |
| VERSION / PATCHLEVEL / SUBLEVEL | **6 / 1 / 162** — was 6.1.145 on the previous drop (`kernel_platform/common/Makefile:2-4`; `msm-kernel/Makefile:2-4`; NAME "Curry Ramen") *(blocking — resolved)* |
| `CONFIG_LOCALVERSION` value | **Unset** in `gki_defconfig` (no `CONFIG_LOCALVERSION` line) — the suffix comes from `scripts/setlocalversion`, see the release-string row below. |
| Kernel release string (`uname -r`) | **`6.1.162-android14-11-34343818-abS928BXXS6EZK1`** — identical to the firmware's own kernel for this source
| Kernel build stamp (`uname -v`) | **`#1 SMP PREEMPT Mon Nov  9 00:05:06 UTC 2026`** — Samsung's own build time for this
  source. Ours used to show the moment CI compiled (`Sat Nov 21 22:13:42 UTC 2026` on run `44954776910`),
  because `KBUILD_BUILD_TIMESTAMP` does not survive Kleaf's hermetic action. The value is now set at the
  value is set on `init/Makefile`'s `build-timestamp` line — the one line both expansion paths read
  (the temporary header used for `version.o` and the final `include/generated/utsversion.h` used for
  `linux_banner`). An earlier attempt set `build-timestamp-auto` instead and changed nothing, which is
  how that seam was ruled out. `scripts/build.sh` gates the result against this same line. |
revision, which is the point. (The previous drop's `sec_env.mk` said `BUILD_NUMBER:=…U6EZIF`, so its build
reported `…abS928BXXU6EZIF`; only the value in the tree changes, the mechanism is the same.) Samsung composes it as `-${android_release}-${kmi_generation}${CONFIG_LOCALVERSION}-${SEC_LOCALVERSION}` with `SEC_LOCALVERSION := $(CL_SYNC)-ab$(BUILD_NUMBER)` (`common/Makefile:292`), fed from `scripts/sec_env.mk` (`CL_SYNC:=34343818`, `BUILD_NUMBER:=S928BXXU6EZIF`). Our build does not run `prepare_vendor.sh`, so those arrive empty and the string degenerated to `6.1.162-android14-11---ab`; `scripts/setlocalversion` is patched (our commit `6d1f0d66f`) to rebuild the suffix from the tree's own `sec_env.mk`. Cosmetic: `same_magic()` skips the release token when CRCs are present. |
| Vendored toolchain under `prebuilts/`? | **NO** — there is no `kernel_platform/prebuilts/` directory. `gcc/` holds only host x86_64 GCC + lcov; **no clang is shipped**. Toolchain must be fetched (see §0.5). |

### Samsung's shipped build instructions (verbatim)

`README_Kernel.txt`:

```
################################################################################
1. How to Build
        - get Toolchain
                get the proper toolchain packages from AOSP or CodeSourcery or ETC.
                (Download link : https://opensource.samsung.com/uploadSearch?searchValue=toolchain )
                Please decompress in 'kernel_platform' folder
                (toolchain path : kernel_platform\prebuilts)

        - Set and export target config
                1. target config
                        BUILD_TARGET=e3q_eur_openx
                        export MODEL=$(echo ${BUILD_TARGET} | cut -d'_' -f1)
                        export PROJECT_NAME=${MODEL}
                        export REGION=$(echo ${BUILD_TARGET} | cut -d'_' -f2)
                        export CARRIER=$(echo ${BUILD_TARGET} | cut -d'_' -f3)
                        export TARGET_BUILD_VARIANT= user

                2. Chipset common config
                        CHIPSET_NAME=pineapple
                        export ANDROID_BUILD_TOP=$(pwd)
                        export TARGET_PRODUCT=gki
                        export TARGET_BOARD_PLATFORM=gki

                        export ANDROID_PRODUCT_OUT=${ANDROID_BUILD_TOP}/out/target/product/${MODEL}
                        export OUT_DIR=${ANDROID_BUILD_TOP}/out/msm-kernel-${CHIPSET_NAME}-${TARGET_PRODUCT}

                        # for Lcd(techpack) driver build
                        export KBUILD_EXTRA_SYMBOLS="<...long list of Module.symvers under out/vendor/qcom/opensource/...>"
                        # for Audio(techpack) driver build
                        export MODNAME=audio_dlkm

                        export KBUILD_EXT_MODULES="../vendor/qcom/opensource/mm-drivers/msm_ext_display ../vendor/qcom/opensource/mm-drivers/sync_fence ../vendor/qcom/opensource/mm-drivers/hw_fence ../vendor/qcom/opensource/mmrm-driver ../vendor/qcom/opensource/securemsm-kernel ../vendor/qcom/opensource/display-drivers/msm ../vendor/qcom/opensource/audio-kernel ../vendor/qcom/opensource/camera-kernel "

        - Start to trigger build
                3. build kernel
                        RECOMPILE_KERNEL=1 ./kernel_platform/build/android/prepare_vendor.sh sec ${TARGET_PRODUCT}

2. Output files
        - Kernel : arch/${__arch_name}/boot/Image
        - module : drivers/*/*.ko

3. How to Clean
        Change to OUTPUT_DIR folder
        EX) /home/dpi/qb5_8814/workspace/P4_1716/android/out/target/product/e3q/out
        $ make clean
################################################################################
```

(The top-level `build_kernel_GKI.sh` is a thin wrapper around the same flow; its
`KBUILD_EXT_MODULES` list is `display-drivers/msm camera-kernel audio-kernel dsp-kernel`.)

## 0.3 Module inventory *(blocking — resolved)*

**Source-side buildable surface (read from the tree):**

- **64** Samsung per-e3q modules listed in `kernel_platform/msm-kernel/lego.bzl` (`lego_module_list`) —
  categories: `drivers/{battery, fingerprint, firmware/cirrus, input/sec_input(+wacom,stm,synaptics),
  mfd/maxim, muic, nfc, optics, regulator, samsung, sdp, sec_panel_notifier_v2, sensors, staging, sti,
  usb, uwb, vibrator, kperfmon, input_boost, hall}`.
- **36** in-tree modules marked `=m` in `common/arch/arm64/configs/gki_defconfig`.
- **47** external Qualcomm module trees under `vendor/qcom/opensource/`:
  `agm, audio-hal, audio-kernel, bt-kernel, camera-kernel, commonsys, commonsys-intf, core-utils(+sys,vendor),
  data-ipa-cfg-mgr, dataipa, datarmnet(+ext), dataservices, display, display-drivers, dsp-kernel, eva-kernel,
  fst-manager, graphics-kernel, healthd-ext, interfaces, lights, location, mm-drivers, mm-sys-kernel, mmc-utils,
  mmrm-driver, pal, power, recovery-ext, securemsm-kernel, softap, spu-kernel, synx-kernel, thermal-engine,
  thermal-hal, time-services, tools, touch-drivers, usb, vibrator, video-driver, wfd, wigig, wlan`.

**Device-side, Android 16 era (from `/vendor/lib/modules/` on the then-ROM, BeyondROM 5.0 DZDP,
owner-supplied — kept as history; the Android 17 firmware lists 411 in `modules.load`, §0.8):** **351** distinct
`.ko`; `modules.load` lists 472 lines (351 distinct — the ROM repeats the audio/wlan blocks in its load
order, which is harmless).

**Cross-reference result: 351 of 351 device modules are buildable from this source — zero stock-only
modules.** Method: every device `.ko` basename was matched against the tree's `*.c` stems, `Kbuild`/`Makefile`
object tokens (`+= x.o`, `x-objs`, `x-y`), and `lego.bzl`. 350 matched directly; the single non-match,
`qca_cld3_kiwi_v2.ko` (Wi-Fi), was confirmed by hand — it is built from
`vendor/qcom/opensource/wlan/qcacld-3.0/` with `MODNAME=qca_cld3_kiwi_v2`, and the tree ships
`qcacld-3.0/configs/pineapple_gki_kiwi-v2_defconfig` for exactly this target.

| Module group (examples) | Count | Source in archive? | Action |
|---|---|---|---|
| Samsung device drivers (`sec_*`, battery `max777xx`/`sec-battery`, `fingerprint`/`qfs4008`, sensors, `sec_input`/`stm_ts_spi`/`synaptics`, `wez02` wacom, `nfc_nxp_sec`, `kperfmon`, muic/`pdic`) | ~90 | **Yes** — `msm-kernel/drivers/*` + `lego.bzl` (64 named) | Build from source |
| Qualcomm audio DLKM (`q6_*`, `lpass_cdc_*`, `wcd93xx`, `swr_*`, `machine_dlkm`, `snd-soc-*`) | ~55 | **Yes** — `vendor/qcom/opensource/audio-kernel`, `dsp-kernel` | Build from source |
| Qualcomm connectivity/WLAN/BT (`cnss2`, `qca_cld3_kiwi_v2`, `cfg80211`, `mac80211`, `btpower`, `bt_fm_slim`) | ~15 | **Yes** — `wlan/qcacld-3.0`, `bt-kernel` | Build from source |
| Qualcomm data path (`rmnet_*`, `ipa*`, `datarmnet*`) | ~15 | **Yes** — `dataipa`, `datarmnet(+ext)` | Build from source |
| Firmware-coupled (see CLAUDE.md — **build unmodified**): `msm_kgsl`, `msm_drm`, `camera`, `msm_video`, `msm-eva`, `frpc-adsprpc`, `q6_*`/adsp, modem via `rmnet`/`cnss` | ~40 | **Yes** — `graphics-kernel`, `display-drivers`, `camera-kernel`, `video-driver`, `eva-kernel`, `dsp-kernel` | Build from source, **do not modify** |
| Qualcomm platform/SoC (coresight, clocks `*cc-*`, thermal, regulators, glink/rpmsg, `qcom_q6v5*`, geni i2c/spi, usb) | ~135 | **Yes** — `msm-kernel/drivers/*` in-tree (`=m`) | Build from source |
| **Total distinct** | **351** | **351 buildable** | **0 must-reuse-stock** |

Summary: **351 of 351** modules buildable from source; **none** must be copied through from stock. (We may
still *choose* to reuse selected stock `.ko` to minimize ABI risk during Phase 1 bring-up, but source exists
for all of them — the module pipeline is not blocked by any missing source.) Full authoritative load order is
the device's own `modules.load` (owner-supplied, archived with this discovery).

### 0.3.1 Will STOCK modules load on our (protections-off) kernel? — MOSTLY, but MODULE_SIG_PROTECT rejected 61 of them (confirmed by flash 2026-08-14; fixed)

The Phase 1 first flash is `boot.img` only, keeping the **stock** `vendor_boot`/`vendor_dlkm` modules.
Whether those load against our modified kernel was analyzed from the source and the owner's real
partition images (baseline capture `2026-08-14`, stock kernel `6.1.145-android14-11-33419968-abS928BXXU5DZDP`,
541 modules loaded). Findings:

- **The kernel version string does NOT need to match.** `kernel/module/version.c:same_magic()` skips the
  first vermagic token (the release string) whenever the module carries CRCs — and `CONFIG_MODVERSIONS=y`,
  so all these modules do. Only the *rest* of the vermagic (`SMP preempt mod_unload modversions <arch>`) plus
  per-symbol CRCs are checked. Our kernel keeps the same SMP/PREEMPT/MODULE_UNLOAD/MODVERSIONS/arch, so that
  part matches. (This refutes the common "you must match Samsung's build string" assumption for this device.)
- **Disabling KDP does NOT change `struct cred` layout.** In `include/linux/cred.h`, `struct cred` closes
  (`} __randomize_layout;`) *before* the `#ifdef CONFIG_KDP` block, which only adds a separate internal
  wrapper `struct cred_kdp`. So the CRCs of the widely-imported cred functions (`commit_creds`, `prepare_creds`,
  `override_creds`, …) are unchanged. UH/RKP don't touch `task_struct`/`mm_struct`; DEFEX/PROCA/FIVE don't
  touch cred/sched. So the disabled protections don't shift the core exported-symbol CRC surface.
- **No stock vendor module imports a symbol the disabled protections provide.** Scanning the owner's
  `vendor_dlkm.img` and `vendor_boot.img` for `uh_*`/`rkp_*`/`kdp_*`/`proca_*`/`five_*`/`defex_*` finds only
  **`uh_call`**, once each — and that is **`hdm.ko`'s own local symbol**: with `CONFIG_UH=y` the HDM Makefile
  builds `hdm-objs = main.o uh_entry.o`, so `hdm.ko` bundles its own `uh_call` (`uh_entry.S`,
  `SYM_CODE_START(uh_call)`) instead of importing the kernel's. So it resolves on our UH-off kernel too.
  The `kdp_usecount_*`/`kdp_set_cred_non_rcu` helpers (called from the `get_cred`/`put_cred` inlines under
  `CONFIG_KDP_CRED`) appear in **zero** stock modules — hardware drivers don't refcount creds.

**Conclusion (vermagic/CRC/symbols):** no vermagic, CRC, or undefined-symbol blocker exists; those are not
why anything failed. That part of the analysis held up on the real flash — the ~480 vendor modules that load
prove version-string, MODVERSIONS-CRC and cred-layout compatibility. Separately unresolved and orthogonal:
the early-boot effect of `CONFIG_UH=off` (the EL2 uH firmware is loaded by the bootloader regardless).

**What this analysis MISSED — MODULE_SIG_PROTECT (confirmed by the 2026-08-14 flash).** The CRC/vermagic
lens above is not the whole gate. `CONFIG_MODULE_SIG_PROTECT=y` ("Android GKI module protection",
`kernel/module/Kconfig:134`) adds a **signature-based** check independent of MODVERSIONS: a module whose
signature is not valid against *this kernel's* key (`mod->sig_ok == false`, set in `kernel/module/signing.c:96`)
is rejected with `-EACCES` if it **exports a protected GKI KMI symbol**:

```
kernel/module/main.c:1298  verify_exported_symbols()
    if (!mod->sig_ok && gki_is_module_protected_export(name)) {
        pr_err("%s: exports protected symbol %s\n", ...);
        return -EACCES;
    }
kernel/module/main.c:1128   (symmetric import-side -EACCES gate)
```

Our build signs with its **own** auto-generated key (`CONFIG_MODULE_SIG_KEY` unset → defaults to the absent
`certs/signing_key.pem`, so the build generates a fresh key; no `CONFIG_SYSTEM_TRUSTED_KEY` pinned). The owner
kept the **stock, Samsung-signed** `system_dlkm` → those GKI modules fail `sig_ok` on our kernel. The result,
measured on the real flash (`newkernel2` capture, clean boot, Magisk modules off):

| | stock baseline | our kernel |
|---|---|---|
| modules loaded | **541** | **480** |

The **61 missing** are exactly the GKI *network-protocol-family* modules that export protected symbols, plus
their dependents: `cfg80211`, `mac80211`, `qca_cld3_kiwi_v2`, `wonder` (Wi-Fi); `bluetooth`, `hci_uart`,
`btqca`, `btbcm`, `btpower`, `rfcomm`, `hidp`, `bt_fm_slim` (BT); `nfc`, `rfkill`, `can*`, `ieee802154*`,
`6lowpan`/`nhc_*`, `tipc`, `l2tp*`, `ppp*`/`pptp`, `usbnet` + USB-ethernet drivers, `diag`, `wwan`. Userspace
symptom: `wificond: Failed to get NL80211 family info` (no `cfg80211` → no `nl80211` family). The ~480
vendor_dlkm modules load because they export only vendor symbols (not in the GKI protected-export set), so the
gate never fires for them — which is why NFC/GPS/mobile-data appeared to work while Wi-Fi/BT/Hotspot did not.

**Fix applied:** disable `CONFIG_MODULE_SIG_PROTECT` in `gki_defconfig` (protection #7 — see §0.4 and the
`defconfig: disable Android GKI module protection` commit). With it unset, `gki_is_module_protected_export()`
returns `false` and `gki_is_module_unprotected_symbol()` returns `true` (`kernel/module/internal.h:311-317`),
so both `-EACCES` gates are inert and the foreign-signed stock modules load (with a benign
`TAINT_UNSIGNED_MODULE` notice). Keeps every stock partition; owner re-flashes only `boot.img`.
**Fallback (not needed unless disabling breaks the build):** flash our *matched* `system_dlkm.img` +
`vendor_dlkm.img` — our own modules are signed with our key, so they pass the gate with the protection left on.
**Verification:** re-flash the new `boot.img`, `lsmod | wc -l` should reach ~541, and Wi-Fi/BT/Hotspot toggle
on. If any module still misses, capture `dmesg` for `exports protected symbol` / `Unknown symbol`.

### 0.3.2 Audio HAL mixer-init abort on Build #7 — *RESOLVED by the MODULE_SIG_PROTECT fix (Build #9)*

**Outcome (2026-08-15):** audio playback and recording **work on Build #9** (MODULE_SIG_PROTECT
off). `verify-hw`/`newkernel3`: sound card present (`pineapple-mtp-snd-card`, 49 PCM devices),
`remoteproc-adsp = running`, `vendor.audio-hal`/`vendor.secaudiohal-aidl`/`audioserver` all
running, no tombstones. So the Build-#7 audio HAL crash was a **secondary cascade** of the
broken-module state (61 GKI modules blocked, the whole net stack down), not an independent
audio fault — once the full module set loads, the audio HAL inits normally. **Prediction
error to record honestly:** we predicted the MODULE_SIG_PROTECT fix would *not* fix audio
("audio modules all load, so it's separate"); that was wrong — it did. The µH-blanket-off and
FIVE→SIGNATURE-cascade leads (below) turned out **moot** (no change was needed); they remain
documented only as reasoning that did not pan out. This is exactly why we now verify the
*result* (sound card up) rather than infer from the module list.

**Historical detail (Build #7):** On the 2026-08-14 clean boot of our kernel
(Build #7, before the MODULE_SIG_PROTECT fix), audio playback **and** recording did not work.
This is **not** a module-load failure and the MODULE_SIG_PROTECT fix does **not** address it:

- **Every audio module loads.** Diffing the audio-path modules (`snd_soc_*`, `machine_dlkm`,
  `q6_dlkm`, `wcd93x`/`wsa88x` codecs, `cs35l4x` amps, `adsp_loader_dlkm`, …) stock-vs-ours
  shows an identical set — the only "difference" my grep caught (`ieee802154*`) is networking.
- **The audio HAL crashes.** Tombstone (`/data/tombstones`, `Kernel Release: 6.1.145-android14-11---ab`
  = ours, 21:52): process `/vendor/bin/hw/android.hardware.audio.service_64`, `SIGABRT`,
  `Abort message: 'error in init audio route and audio mixer'`, backtrace in
  `libar-pal.so ResourceManager::ResourceManager()`. Fallout: `AudioService: Failed
  initStreamVolume`, `Audio policy registration failed`, `SoundTrigger… Failed to add module`.
- **Downstream symptom:** `cs35l43 18-0041: … component is not enabled` — the amp never
  entered an active route, consistent with the sound card/mixer not coming up.

**Why unresolved:** the AudioReach PAL can't init the ALSA mixer, but the captures could not
say *why* — the early-boot kernel messages (sound-card registration, ADSP PIL load, codec
probe) had wrapped out of dmesg, `logcat -b kernel` was empty, and `last_kmsg` was a
different session. **Now confirmed our-kernel-caused:** the owner reports audio worked on the
stock `boot.img` (same ROM/mods), and it broke only on our kernel — so it is one of the 7
protection changes or their cascade, not the ROM. In-source there is **no direct** `uH`/`RKP`
call from the remoteproc/PIL/SCM or audio-kernel path (grepped), so if a protection broke
audio it is an **indirect/runtime** effect, not a symbol dependency.

**Two concrete, testable leads (from the Magisk cross-check §0.4.1 + the config-parity delta):**
1. **µH removed vs merely un-enforced.** Magisk keeps `CONFIG_UH` compiled in (µH running) and
   only patches out RKP *enforcement*; we set `CONFIG_UH` fully off. Audio worked on stock
   (µH on) and under Magisk (µH on). If the ADSP secure/PIL path needs µH present, our
   blanket off breaks it. Source-level test: level-2 neutralization (keep `CONFIG_UH=y`, make
   the RKP enforcement inert) instead of level-1 off.
2. **FIVE's collateral capability loss.** Disabling `CONFIG_FIVE` cascaded `CONFIG_SIGNATURE`,
   `INTEGRITY_ASYMMETRIC_KEYS/TRUSTED_KEYRING/SIGNATURE` **off** (they were on in stock; Magisk
   leaves FIVE — and thus these — on). These are generic capabilities, not enforcement; if
   audio/firmware verification needs them, restoring them (without re-enabling FIVE) is a
   low-risk fix. Isolable by re-enabling FIVE alone and re-testing.

audio/ADSP is a **firmware-coupled** subsystem (CLAUDE.md "do not touch without approval"), so
the fix will be the minimal one the data supports, not a blanket change.

**Next step (not a blind fix):** capture with the upgraded `collect-logs.sh` (now grabs
`/proc/asound`, `/sys/class/remoteproc/*/state`, `init.svc`, and
`/data/log/dumpstate_booting_delay.zip` = the full early dmesg) and run `verify-hw.sh`
on both our kernel and stock. Root-cause from the ADSP/sound-card bring-up, then fix at the
correct level. **Do not disable more protections speculatively to chase this.**

### 0.3.3 Build #9 hardware status — Phase-1 gate essentially met *(2026-08-15)*

Build #9 (`main` @ `aedaf28`: all 7 protections off, MODULE_SIG_PROTECT included) on the real
device, `newkernel3` capture + `verify-hw`:

| Check | Result |
|---|---|
| Modules loaded | **541 — exact parity with stock (541)**; only `ipclite_test`/`kheaders`/`llcc_perfmon` not loaded, and those don't load on stock either |
| Whole-config parity vs stock | **PASS** — 48 differing symbols, all protection-family, zero additions (`check-config-parity.sh`) |
| Audio | **works** — sound card + 49 PCM, `remoteproc-adsp = running`, audio HALs running |
| Wi-Fi / Bluetooth | **work** (owner-confirmed; `wlan0`, wificond + wifi/bt HALs running) |
| DSPs | ADSP/MSS/CDSP `running`; SPSS `attached` (normal external-boot state, 0 dmesg errors) |
| Native crashes | **none** since boot (dropbox has only an app crash + app ANR — not kernel/HAL) |
| dmesg red flags | **0** (`exports protected symbol` / `Unknown symbol` / firmware-load-fail) |

Owner spot-checks still needed to fully close the gate: camera, fingerprint, GPS lock, phone
calls (in/out audio), auto-rotate/proximity sensors. No known hardware regression remains in
the logs. The four `verify-hw` "FAIL"s on this capture were false alarms (test/debug modules,
SPSS `attached`, two one-shot/diagnostic services); `verify-hw.sh` was tightened so they no
longer FAIL.

## 0.4 Samsung security stack *(blocking — resolved from source)*

**Key structural finding:** grep for `select (UH|RKP|KDP|PROCA|SECURITY_DEFEX|FIVE)` across `common/` and
`msm-kernel/` returned **nothing** — **none of these are force-selected**. Per CLAUDE.md's preference order,
that means each can be handled at the **defconfig** level (level 1), not a forced C patch. The "chosen level"
below is the approach the evidence supports; it is confirmed by the built kernel's own config and by the
device (§0.8), not by intent.

Enablement is read from `common/arch/arm64/configs/gki_defconfig` (the GKI Image config Samsung ships their
security in). UH/RKP/KDP are **not** written in that defconfig — they are `default y` in
`common/arch/arm64/Kconfig`, so they are effectively on for e3q (a retail, non-`SEC_FACTORY`, non-`ARCH_QTI_VM`
build).

| Feature | CONFIG symbol(s) as found | Path(s) | Enabled for e3q? | Force-selected by? | Chosen level + why |
|---|---|---|---|---|---|
| DEFEX | `CONFIG_SECURITY_DEFEX` (+ `_USER`, `_IMR_V2`, and **new in this drop** `_LINK_PROTECTION`; also `_GKI`, `_NOBOOTPART`, `DEFEX_KERNEL_ONLY`) | `common/security/samsung/defex_lsm/` (Kconfig line 1 `SECURITY_DEFEX`, default n; `_LINK_PROTECTION` at Kconfig:106, `depends on SECURITY_DEFEX`) | **YES** — `=y` at `common/arch/arm64/configs/gki_defconfig:950` (+`:955` `_USER`, `:960` `_IMR_V2`, `:965` `_LINK_PROTECTION`) | **No** | **defconfig** — `# CONFIG_SECURITY_DEFEX is not set`. Not force-selected; clean off-switch. Every sub-option is a Kconfig child, so the parent switch also turns off the newly added Link Protection. |
| PROCA | `CONFIG_PROCA` (+ `PROCA_S_OS`, `PROCA_CERTIFICATES_DB`, `PROCA_GKI_10`) | `common/security/samsung/proca/` (Kconfig:5) + `msm-kernel/security/samsung/proca/` mirror | **YES** — `=y` at `gki_defconfig:838` (+`:843`, `:848`, `:868`) | **No** | **defconfig** — `# CONFIG_PROCA is not set`. (We explicitly do **not** copy the source-blind ExtremeROM byte/offset `sed` patch — we have source.) |
| RKP / uH | `CONFIG_UH`, `CONFIG_RKP` (+ `RKP_TEST`) | `common/arch/arm64/Kconfig:2339 (UH)`, `:2350 (RKP)`; msm mirror `:2351`, `:2362`; driver source `common/drivers/uh/` (+ `msm-kernel/drivers/uh/`) | **YES (effective)** — `UH` & `RKP` are `default y` (UH `depends on !SEC_FACTORY && !ARCH_QTI_VM`; RKP `depends on UH`); not in the defconfig file. `RKP_TEST` is `# not set` at `gki_defconfig:823`. | **No** | **defconfig** — add `# CONFIG_UH is not set` (cascades RKP/KDP off via `depends on UH`). ⚠ uH is Samsung's early-boot micro-hypervisor; disabling in source is the standard approach but **must be verified at boot**. |
| KDP | `CONFIG_KDP` (+ `KDP_CRED`, `KDP_NS`, `KDP_TEST`) | `common/arch/arm64/Kconfig:2360`, `:2370`, `:2380`; msm mirror `:2372`+ | **YES (effective)** — `KDP/KDP_CRED/KDP_NS` `default y`, `depends on UH`. `KDP_TEST` `# not set` at `gki_defconfig:828`. | **No** | **defconfig** — removing `UH` drops KDP (depends on UH); or explicit `# CONFIG_KDP is not set`. |
| FIVE | `CONFIG_FIVE` (+ `FIVE_GKI_10` at `:863`; `FIVE_TEE_DRIVER`/`FIVE_PA_FEATURE` not set) | `common/security/samsung/five/` (Kconfig:3) + `msm-kernel/security/samsung/five/` | **YES** — `=y` at `gki_defconfig:833` | **No** | **defconfig** — `# CONFIG_FIVE is not set`. |
| **#7 GKI module protection** | `CONFIG_MODULE_SIG_PROTECT` (Android GKI addition; `depends on MODULE_SIG && !MODULE_SIG_FORCE`) | `common/kernel/module/{Kconfig:134, main.c:1131/:1300, gki_module.c, internal.h:311-318, signing.c:96}` | **YES** — `=y` at `gki_defconfig:106` | **No** (grep `select MODULE_SIG_PROTECT` → none) | **defconfig** — `# CONFIG_MODULE_SIG_PROTECT is not set`. Not a boot-blocker — it silently rejected the **stock, Samsung-signed** GKI net modules (Wi-Fi/BT/NFC; `!sig_ok` + protected export → `-EACCES`) because our kernel signs with its own key. Confirmed on the 2026-08-14 flash (§0.3.1). Would also have blocked `kernelsu.ko` (Phase 3). |
| Other (present in tree) | `security/samsung/{dsms, kumiho, mz, mz_tee_driver, ddar}` also exist, and two of them **are** enabled in the defconfig: `CONFIG_SECURITY_DSMS=y` (`gki_defconfig:970`) and `CONFIG_SECURITY_KUMIHO=y` (`:975`). (An earlier revision of this row said no DSMS symbol was set; it had been grepped as `CONFIG_DSMS`, which is not the symbol name.) | `common/security/samsung/…` | DSMS/KUMIHO **on**; `mz*`/`ddar` relevance TBD | — | Primary boot/LKM blockers are UH/RKP/KDP + DEFEX + PROCA (+FIVE). Build #9 booted with DSMS and KUMIHO left **on**, so neither blocks a modified kernel. Others recorded for completeness; revisit only if a boot log implicates them. |

### 0.4.1 Cross-check against Magisk's neutralization (what a modified Samsung boot must patch)

Magisk keeps the **stock kernel** and neutralizes the same Samsung protections by **binary
patching the prebuilt Image** (`topjohnwu/Magisk` `scripts/boot_patch.sh`). Reading its
`magiskboot hexpatch` calls is a battle-tested checklist of "what actually blocks a modified
Samsung boot" — useful as an independent cross-check that we've covered the *class*, not just
the symbols we happened to notice. (This corrects an earlier claim of mine that "Magisk
doesn't touch these" — it does; it just does it dirtily, at the byte level, because it has no
source.)

| Mechanism | Magisk (binary, source-blind) | Us (source, clean) | Covered? |
|---|---|---|---|
| **RKP** | `hexpatch kernel 49010054… → A1020054…` — flips the RKP enforcement branch instructions, **leaving `CONFIG_UH` compiled in / µH running** | `# CONFIG_UH is not set` → **whole µH interface gone** (RKP/KDP cascade off) | ✅ but **more aggressive** — see note |
| **DEFEX** | `hexpatch kernel 821B8012 → E2FF8F12` — neuters the DEFEX syscall check | `# CONFIG_SECURITY_DEFEX is not set` | ✅ |
| **PROCA** | `hexpatch kernel 70726F63615F636F6E666967 → …6D616769736B00` — renames `proca_config`→`proca_magisk` so it never finds its config | `# CONFIG_PROCA is not set` | ✅ |
| **KDP** | (not separately patched; part of the RKP/µH family) | off via `depends on UH` | ✅ |
| **FIVE** | **not patched at all** | `# CONFIG_FIVE is not set` | ⚠ we disable it; Magisk doesn't — see §0.3.2 audio lead |
| **GKI module sig** | n/a (Magisk keeps the stock kernel, so stock modules match) | `# CONFIG_MODULE_SIG_PROTECT is not set` | ✅ (unique to our self-built kernel) |
| **dm-verity / AVB / forceencrypt** | `KEEPVERITY=false`, `PATCHVBMETAFLAG`, `KEEPFORCEENCRYPT` (ramdisk/vbmeta) | packaging step (vbmeta patch + `PATCH_VBMETA_FLAG` in `anykernel.sh`), **not** kernel — per CLAUDE.md | ✅ (packaging) |

**Key divergence (and a live audio lead — §0.3.2):** for RKP, Magisk leaves **µH running** and
only disables the *enforcement*; we remove **`CONFIG_UH` entirely**. Anything that depends on
µH being present (secure/firmware-coupled paths — the ADSP is a candidate) would keep working
under Magisk's approach but not ours. A source-level equivalent of Magisk's lighter touch is
level-2 (keep `CONFIG_UH=y`, patch the RKP enforcement function inert) instead of level-1
(`UH` off). Also: Magisk does **not** touch FIVE, so on a Magisk-patched stock kernel
`CONFIG_SIGNATURE`/`INTEGRITY_*` stay **on**; disabling FIVE turned them **off** on ours
(collateral, see §0.3.2). Both are candidates for the audio breakage and are the reason we now
verify whole-config parity rather than only "protections off".

## 0.5 Toolchain & module-loading config

| Field | Value |
|---|---|
| Clang version referenced by Samsung's scripts | **`r487747c`** *(blocking — resolved)* |
| Where referenced (file:line) | `common/build.config.constants:2` and `msm-kernel/build.config.constants:2` (`CLANG_VERSION=r487747c`); path form `prebuilts/clang/host/linux-x86/clang-${CLANG_VERSION}/bin` at `common/build.config.common:7` |
| AOSP prebuilt still available? / URL | To confirm in Phase 1. Candidates: AOSP `prebuilts/clang/host/linux-x86` (`clang-r487747c`) at `android.googlesource.com`; Samsung also hosts toolchains at `opensource.samsung.com/uploadSearch?searchValue=toolchain` (per README). The **id `r487747c` is the blocking value and is known** — this matches the example already in `scripts/setup-toolchain.sh`. |
| `CONFIG_LTO_CLANG_*` in e3q defconfig | Not a defconfig value — LTO is a **Kleaf `--lto` build flag**. **The stock kernel is built with `--lto=none`**: the device's live `/proc/config.gz` shows `CONFIG_LTO_NONE=y` (and `CONFIG_CC_VERSION_TEXT` = clang `r487747c`). So to match stock module ABI we build with **`lto=none`**, and that is the default of `build.sh` / the workflow input. (The clang *binary* is itself built with LTO/PGO/BOLT — the `+lto` in CC_VERSION_TEXT — but the *kernel* is `LTO_NONE`.) *(blocking — resolved: stock = none)* **Full LTO was attempted twice on 2026-12-05** (runs `47434727983`, `47452215469`): the tree compiled to 877/899 actions and then the runner was terminated (SIGTERM), the run ending at `2h11m3s` with *"The hosted runner lost communication with the server"* — the same ending as the first attempt — and no log blob. No artifact, no measured cause — see `DECISIONS.md` 2026-12-05. The config gate is LTO-mode aware (`LTO_MODE=none|thin|full`): it accepts exactly the symbols the requested mode flips — printing each as `declared (LTO=<mode>)` — and fails if the built config does not implement that mode, so a silent fallback cannot pass. The default stays `none`. **Runner size depends on repository visibility** (GitHub's docs table, and measured): a **private** repository gets `ubuntu-latest` **2 CPU / 8 GB** — run `47524903607` read `MemTotal` 7,931 MB with load ≈6 on 2 CPUs — while a **public** repository gets **4 CPU / 16 GB**. The repo has been public since 2026-12-05 (it was private for the identifier-leak period; see `DECISIONS.md` 2026-12-05), so the next run should report ≈16 GB. Full LTO was then tried on the 16 GB public runner (runs `47541677722` with two concurrent links, and `47549219927` serialised with `--jobs=1`). The serialised run shows a **single** `ld.lld` at **12,305 MB RSS plus 3 GB of swap and still rising** when the VM was shut down — so the requirement is >15 GB, and full LTO does not fit any machine available here (16 GB runner, 16 GB laptop). **Thin LTO builds on that same runner**: run `47555286925` succeeded in 52m59s with a peak `ld.lld` of **2,369 MB** (vs 12,305 MB for full), 7,760 MB minimum free memory, config parity STRICT with 48 protection + 4 declared LTO symbols, and a kernel image 2.8% *larger* than the `lto=none` build. Not flashed; device performance unmeasured. See `DECISIONS.md` 2026-12-05. |
| `CONFIG_ZRAM_DEF_COMP_*` (default zram compressor) | **Changed by us on 2026-12-05, at the owner's request:** `CONFIG_ZRAM_DEF_COMP_ZSTD=y` in `common/arch/arm64/configs/gki_defconfig` (line 329), so the built config says `CONFIG_ZRAM_DEF_COMP="zstd"`. Samsung's default was `CONFIG_ZRAM_DEF_COMP_LZORLE=y` (`"lzo-rle"`). `CONFIG_CRYPTO_ZSTD=y` and `CONFIG_ZSTD_COMPRESS=y` were already there, so zstd was always available — only the default selection moves, and it moves 3 config symbols (declared, not protections: see the parity gates). Takes effect only in a kernel built after this change. A *runtime* switch is impossible in this tree: `zram_drv.c:2115` returns `-EBUSY` once the device is initialised ("Can't change algorithm for initialized device"). |
| `CONFIG_CFI_CLANG` | **`=y`** (`common/gki_defconfig:100`; `msm-kernel/gki_defconfig:98`) *(blocking — resolved)* |
| `CONFIG_MODVERSIONS` | **`=y`** (`common/gki_defconfig:103`; `msm-kernel/gki_defconfig:101`) *(blocking — resolved)* |
| `CONFIG_MODULE_SIG` / `CONFIG_MODULE_SIG_FORCE` / `CONFIG_MODULE_SIG_PROTECT` | `MODULE_SIG=y` (`common/gki_defconfig:105`), `MODULE_SIG_FORCE` NOT set (only the unrelated `vendor/neo*.config` set it). **`MODULE_SIG_PROTECT` was `=y` and is now `# … is not set`** (`:106`) — see §0.3.1. The `⚠ flag` on `MODULE_SIG_PROTECT` was correct: it does **not** care whether signing is *forced* — its two `-EACCES` gates (`main.c:1131`, `:1300`) reject any `!sig_ok` module that touches a protected GKI KMI symbol. That silently killed Wi-Fi/BT/NFC (61 stock GKI modules) on the 2026-08-14 flash. Disabling it is protection #7. **Same gate would have rejected the out-of-tree `kernelsu.ko` in Phase 3** had we left it on. *(blocking — resolved: MODULE_SIG_PROTECT off; unsigned/foreign-signed `.ko` now load with a taint)* |
| `CONFIG_KPROBES` / `HAVE_KPROBES` / `KPROBE_EVENTS` | **`KPROBES=y`** already (`common/gki_defconfig:97`). `HAVE_KPROBES` is arch-selected (`common/arch/arm64/Kconfig:213 select HAVE_KPROBES`). `KPROBE_EVENTS` not in defconfig (tracing-only, not required for KSU LKM hooks). ✅ **No kprobes-enablement patch needed** — the LKM's hooking prerequisite is satisfied out of the box. *(blocking — resolved)* |
| `CONFIG_WERROR` | Not found in `gki_defconfig` (may be applied via build flag). Non-blocking. |

### Build prerequisites the OSRC drop does NOT ship (Phase 1 blocker to solve)

The Samsung drop contains **no `kernel_platform/prebuilts/` directory**, but the Kleaf build loads its
toolchain and host tools from bazel packages under `//prebuilts/…`. So the source is **not self-contained**;
CI must reconstruct the android14-6.1 kernel `prebuilts/` set before it can build. Referenced projects (from
`grep -oE '//prebuilts/…'` over `build/` and `msm-kernel/`):

| Bazel path | Purpose | Refs |
|---|---|---|
| `//prebuilts/clang/host/linux-x86` | Clang `r487747c` **+ the `kleaf/` registration** (`register.bzl`, `versions.bzl`) that `build/kernel/kleaf/workspace.bzl:27` loads | 9 |
| `//prebuilts/kernel-build-tools` | mkbootimg/avbtool/lz4/etc. host tools | 15 |
| `//prebuilts/build-tools` | general host build tools + `py_toolchain` | 10 |
| `//prebuilts/clang-tools` | `bindgen` (`kernel_env.bzl:457`) | 1 |
| `//prebuilts/rust/linux-x86` | Rust toolchain | 1 |
| `//prebuilts/bazel`, `//prebuilts/jdk/jdk11/linux-x86` | bazel `remote_java_tools`, JDK11 (`workspace.bzl:120-135`) | — |

**Resolved from ground truth — the AOSP GKI manifest** `android.googlesource.com/kernel/manifest`, branch
**`common-android14-6.1`** (`default.xml`). It pins every prebuilt at revision **`main-kernel-build-2023`**,
each `clone-depth=1`, from `android.googlesource.com`. The exact projects `scripts/setup-toolchain.sh` fetches
into `kernel_platform/prebuilts/`:

| Fetched into `prebuilts/` | googlesource repo | Notes |
|---|---|---|
| `clang/host/linux-x86` | `platform/prebuilts/clang/host/linux-x86` | sparse checkout: `clang-r487747c` + `kleaf/` only (full repo is ~40 GB) |
| `build-tools` | `platform/prebuilts/build-tools` | |
| `clang-tools` | `platform/prebuilts/clang-tools` | `bindgen` |
| `kernel-build-tools` | `kernel/prebuilts/build-tools` | mkbootimg/avbtool/lz4/… |
| `bazel/linux-x86_64` | `platform/prebuilts/bazel/linux-x86_64` | |
| `jdk/jdk11` | `platform/prebuilts/jdk/jdk11` | |
| `ndk-r23` | `toolchain/prebuilts/ndk/r23` | referenced by `workspace.bzl` |
| `gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8` | `platform/prebuilts/gcc/linux-x86/host/x86_64-linux-glibc2.17-4.8` | host glibc **sysroot** for the hermetic tools |

The gcc entry is easy to miss: nothing in a BUILD file references `prebuilts/gcc` (grep is clean), but the tree
reaches its `sysroot` via the symlink `build/kernel/build-tools/sysroot -> ../../../prebuilts/gcc/.../sysroot`.
Omitting it made `//build/kernel`'s `sysroot` glob empty and the `hermetic_tools_toolchain` fail to register —
CI run #1's failure. Method to catch such cases: enumerate every in-tree symlink whose target is under
`prebuilts/` (that set is exactly `build-tools`, `kernel-build-tools`, `clang-tools`, and this `gcc` sysroot).

**Not fetched:** `prebuilts/rust` (the GKI manifest doesn't include it → `CONFIG_RUST` is off for us).
Samsung's own `kernel_platform/gcc/` (a different path, a full GCC toolchain) stays excluded — unreferenced.
`build/`, `common/`, `external/` are already in the Samsung tree. `prebuilts/bazel/common` is referenced by
`workspace.bzl` but not in the manifest — still flagged, though run #1 got past bazel startup so it may be
optional. The workflow caches `kernel_platform/prebuilts/` so the ~6 GB fetch is a one-time cost.

## 0.6 Boot images, ramdisk & verified boot *(blocking — resolved)*

| Field | Value |
|---|---|
| Separate `init_boot` partition? | **YES** — `BOOT_IMAGE_HEADER_VERSION=4` (`msm-kernel/build.config.msm.pineapple:13`). Boot header v4 moves the generic ramdisk out of `boot` into `init_boot`. *(blocking — resolved from source; device confirmation trivial)* |
| Where the generic ramdisk lives | **`init_boot`** (header v4). `boot.img` = kernel only; vendor ramdisk lives in `vendor_boot`. Matches the CLAUDE.md partition table. *(blocking — resolved)* |
| Ramdisk compression | **`lz4`** — CONFIRMED by parsing the owner's stock `init_boot.img`: its ramdisk (at page 1) starts with the lz4 legacy magic `02 21 4c 18`. Repack tooling for `init_boot` (Phase 3) must use lz4. |
| SEANDROIDENFORCE footer present on stock images? | **`boot.img`: YES** — the literal `SEANDROIDENFORCE` string is appended right after the kernel (at byte 38,010,880 of the owner's stock `boot.img`). **`init_boot.img` / `vendor_boot.img`: NO.** So our repacked `boot.img` **must** re-append `SEANDROIDENFORCE`; our repacked `init_boot` (Phase 3) does not need it. Not in kernel source (a packaging/Category-B step). |
| vbmeta / AVB: what must be disabled to boot a modified image | Source signs `boot.img` via `avbtool add_hash_footer --algorithm SHA256_RSA4096 --partition_name boot` (`msm-kernel/avb_boot_img.bzl`). **Owner-confirmed: the current ROM already ships a patched/disabled vbmeta**, so a self-built `boot`+`init_boot` boots without an extra AVB step — *provided a stock `vbmeta` is never re-flashed over it*. `scripts/package.sh`/`FLASHING.md` will still emit the `--disable-verity --disable-verification` vbmeta guidance as the safety net. *(resolved)* |
| Does the installed firmware allow a self-built image? | **YES** — a kernel signed by nobody boots on this unlocked unit, and the running kernel is ours (§0.7). What the props *say* (`verifiedbootstate=green`, `flash.locked=1`) is spoofed by the root setup, so treat the fact "it boots" as the evidence, not the properties. *(resolved)* |
| KMI / Android version string | **`android14-6.1`** (`common/build.config.constants:1` and `msm-kernel/build.config.constants:1`, `BRANCH=android14-6.1`). The KMI generation GKI module-ABI compatibility keys on. (Platform is Android 17, but the KMI generation is android14-6.1 — the new drop did not move it.) *(resolved)* |

**Measured again on the Android 17 firmware (2026-11-12).** The unmodified Samsung `boot.img` that the
ROM ships (`Beyond_ROM_OneU9_A17_EXIF_original_boot.img`, 96 MiB partition dump, sha256
`b9832645…37500`) parses as:

| Field | Stock Android 17 | Ours (CI run `43099280819`) |
|---|---|---|
| header | v4, size 1584 | v4, size 1584 — identical |
| `kernel_size` | 38,140,416 | 37,284,352 (856,064 B smaller: the protection code we do not compile) |
| `ramdisk_size` | 0 (kernel-only) | 0 — identical |
| `os_version` | `0x1c0001a9` → Android 14.0.0, patch **2026-09** | same 14.0.0, patch was 2026-04 → **fixed in `package.sh`** |
| `SEANDROIDENFORCE` | at kernel_end + 1536 (page-aligned) | at kernel_end + 1536 — **same layout** |
| `SignerVer02` | present, 512 B | absent — we have no Samsung key, and an unlocked bootloader does not check it |
| `AVB0`/`AVBf` | present (vbmeta + footer at partition end) | absent — the firmware's vbmeta is what governs |

Two findings came out of that comparison. The kernel payload is an uncompressed arm64 `Image`
starting with the `MZ` EFI magic in both cases, so `package.sh` feeding `out/dist/Image` is right.
And the header's `os_patch_level` is a *moving* firmware value, not a constant: it said `2026-04` on
the Android 16 image and `2026-09` on the Android 17 one, and our recipe had carried the older number
forward. It is corrected, because a stale patch level in the boot header is the kind of quiet
mismatch that only bites when something starts checking it.

**The kernel the stock image carries identifies itself as** `6.1.162-android14-11-34343818-abS928BXXU6EZIF`
(built by Samsung with clang `r487747c`, `+lgo +bolt +lto`, same sublevel as ours). Its `.config` is
inside the image and is now `docs/baseline/config-S928BXXU6EZIF.stock` — the reference that makes the
whole-config gate exact instead of approximate (§0.8).

**Our `boot.img` rebuild recipe (from parsing the owner's stock images, captured in the Android 16 era):** the stock
`boot.img` is header **v4**, kernel-only (`ramdisk_size=0`), `os_version 14.0.0`, `os_patch_level 2026-09`
(the Android 16 image said 2026-04 — see the measurement table above),
empty cmdline; the real kernel cmdline lives in `vendor_boot.img`
(`video=vfb:… printk.devkmsg=on firmware_class.path=/vendor/firmware_mnt/image bootconfig loop.max_part=7`),
which we keep stock. So `scripts/package.sh` builds our boot image as
`mkbootimg --header_version 4 --os_version 14.0.0 --os_patch_level 2026-09 --kernel <our Image> -o boot.img`
then appends the `SEANDROIDENFORCE` footer. **No stock `boot.img` is needed in CI** — these header values are
the only inputs, and they are recorded here. (`init_boot.img` = kernel-less, lz4 ramdisk ~1.44 MB carrying the
generic ramdisk + the owner's Magisk, which is where a root LKM such as KernelSU's is installed.)

**A clean `init_boot` base — recoverable from the owner's own image (no firmware download).** Unpacking the
owner's real `init_boot.img` (8 MiB partition dump) confirms header **v4**,
`kernel_size=0`, `ramdisk_size=1,471,776` (~1.44 MB) at page 1 (offset 4096), **lz4-legacy** (magic
`02 21 4c 18`). The ramdisk is Magisk-patched (`init` = magiskinit; `overlay.d/sbin/{magisk,stub,init-ld}.xz`)
but **retains an intact embedded `.backup/`**:
- `.backup/init.xz` → decompresses to the stock first-stage `init` (ELF, **3,247,392 B**, sha1 `22d740e2…`);
- `.backup/.magisk` records `PREINITDEVICE=cache`, `KEEPVERITY=true`, `KEEPFORCEENCRYPT=false`,
  `SHA1=e0ed42d8…` (the stock image Magisk patched);
- `.backup/.rmlist` shows the only added paths are `overlay.d/*`.

So the clean generic ramdisk is reconstructable **from the owner's image** via `magiskboot cpio ramdisk.cpio
restore` (restore original `init`, drop `overlay.d`, drop `.backup`). A clean base therefore needs
**no** official-firmware download; the Samsung AP-tar `init_boot.img.lz4` is only a fallback for a future image
that lacks the backup.

**`/data` encryption is disabled at the VENDOR level, not by Magisk — so switching root method will NOT
re-encrypt (no wipe risk).** Verified 2026-08-15 from the owner's running device. The disable is persistent,
in the Samsung/vendor security layer, and survives removing Magisk:
- `ro.security.vaultkeeper.feature=0`, `init.svc.vaultkeeper=stopped` / `vaultkeeper_hal=stopped` — Samsung's
  key-enforcement service (Vaultkeeper) is disabled and not running (multidisabler signature).
- `persist.security.ucm_fbe_mode=0` (persistent), `security.fbe.fail_cause=R` — FBE mode off; FBE did not init.
- `/vendor/etc/fstab.qcom` userdata line carries `metadata_encryption=aes-256-xts:wrappedkey_v0` +
  `keydirectory=/metadata/vold/metadata_encryption` + `encryptable` but **no `fileencryption=`** — the vendor
  fstab (which Magisk does not edit) does not request FBE. `/data/data` lists real plaintext package names.
- `ro.crypto.state=encrypted` is **cosmetic/spoofed** (its `ro.crypto.type` is empty and FBE failed) — almost
  certainly `resetprop`'d for Play Integrity while `/data` is actually plaintext.

Consequence for any `init_boot` work: restoring the stock init and dropping Magisk's `KEEPFORCEENCRYPT`
patch is safe — decryption is anchored below the boot ramdisk. **The only re-encryption risk is a ROM/firmware
update that restores the stock vendor fstab or re-enables Vaultkeeper** (OTA-class, unrelated to the root method);
keep a `/data` backup before any such update.

**Root and SUSFS arrive as LKMs in `init_boot.img`, and this tree is not involved.** KernelSU Next in
**LKM mode** is installed by its own manager, which patches `init_boot.img` and writes
`kernelsu.ko` into the ramdisk; SUSFS ships as an LKM in that same image. Nothing under
`kernel_platform/` is patched for either, and no `CONFIG_KSU` exists in this tree.

The kernel-side property that makes it possible is the module gate, and we already have it open for a
different reason: `CONFIG_MODULE_SIG_PROTECT` (#7) was rejecting Samsung's own GKI modules on a kernel
signed with our key, which is what killed Wi-Fi/BT/NFC (§0.3.1). With it off, a module signed by
someone else loads, with only a taint notice. `CONFIG_KPROBES=y` (needed for the LKM's hooks) and
`MODULE_SIG_FORCE` being unset are stock properties of this tree — nothing was added for root.

**Measured on the device, 2026-11-12** (our `6.1.162-android14-11---ab`, Android 17 firmware
`S928BXXU6EZIF`): `susfs_guard_lkm: loaded`, `id` = `uid=0(root) … context=u:r:ksu:s0`, and the SUSFS
guard module's own dmesg line confirms it hides itself from `/proc/modules`. The same LKMs also load on
Samsung's own kernel for the same firmware, so the ability is a property of the platform, not of our
build.

**What would change this:** `CONFIG_MODULE_SIG_FORCE=y` appearing in a future Samsung defconfig, or
`MODULE_SIG_PROTECT` becoming unavoidable. Both would break the stock GKI modules first, so they would be
recorded as an ABI finding under §0.5 — not as "root support".

**Full stock `boot.img` trailer, and why we reproduce only the first part.** Parsing the whole stock
partition (not just the SEANDROIDENFORCE offset) shows three appended blocks after the page-aligned kernel:

| Offset | Block | Size | We reproduce it? |
|---|---|---|---|
| `38,010,880` | `SEANDROIDENFORCE` | 16 B | **Yes** — SELinux-enforce marker the bootloader reads right after the kernel. `package.sh` appends it. |
| `38,010,896` | **Samsung `SignerVer02`** | 512 B | **No.** Samsung's own signed footer — ASCII header `SignerVer02` + build metadata (`S928BXXU5DZDP`, `SM-S928B_EUR_XX_QKEY2`, `SRPWG28B005`, `boot.img`, timestamp `20260423172902`) followed by an RSA signature. We do **not** have Samsung's private key, so this is **not reproducible**, and on an **unlocked** bootloader it is **not verified**. |
| `38,014,976` | **AVB** (`AVB0` vbmeta + `AVBf` footer at partition end) | 2112 B + 64 B | **No.** Android Verified Boot metadata; not checked because the ROM's `vbmeta` is patched (`--disable-verification`). |

So our repacked `boot.img` is **byte-for-byte identical to stock through the SEANDROIDENFORCE footer**
(38,010,896 B — verified by reconstructing it from the stock kernel and diffing) and deliberately omits the
Samsung signature and the AVB footer. **Precedent this device already gives us:** the owner's Magisk-patched
`init_boot` carries no valid Samsung signature and boots — direct evidence that this unlocked, patched-vbmeta
device boots images lacking Samsung's `SignerVer02`. Not a guarantee our `boot.img` boots (only a flash proves
that), but the mechanism is established, not assumed.

## 0.7 Device / flashing environment *(owner-supplied)*

| Field | Value |
|---|---|
| Firmware on the device | **Samsung Android 17, `S928BXXU6EZIF`** — fingerprint `samsung/e3qxxx/e3q:17/CP2A.260605.016/S928BXXU6EZIF:user/release-keys`, `ro.build.version.release=17`, SDK 37 (measured 2026-11-12). This **matches the source base**: the tree is the `S928BXXU6EZIF` archive plus Samsung's small `S928BXXS6EZJ1` overlay, so the kernel is one vendor increment newer than the firmware it runs on — same Android platform, same KMI. |
| Kernel on the device | **ours** — `6.1.162-android14-11---ab`, from CI run `43099280819` (commit `067f75528`). Proven from `fsck.f2fs`'s checkpoint trail, which records `from "6.1.145-…"` (the previous build) `to "6.1.162-…"`. |
| Current root method | **KernelSU Next, LKM mode** — `kernelsu.ko` inside `init_boot.img`, installed by the manager; `id` returns `uid=0 … context=u:r:ksu:s0`. **SUSFS** rides along as an LKM in the same image (`susfs_guard_lkm: loaded`). Neither is part of this tree — see the LKM note in §0.6. |
| Kernel flasher in use | **TWRP** (`twrp_e3q` 3.7.1). Simplest: *Install Image* of the raw `boot.img` (`FLASHING.md` §3a). The **AnyKernel3** zip also works from build ≥ #7 (build #6 aborted: AK3 shipped 32-bit tools and `ro.product.cpu.abilist32` is empty; `package.sh` now overlays arm64 tools from pinned Magisk v28.1 — `DECISIONS.md` 2026-08-14). Odin `boot.tar.md5` is the PC fallback. |
| Reported boot state | `ro.boot.verifiedbootstate=green`, `ro.boot.flash.locked=1`, `ro.boot.warranty_bit=0`, `ro.boot.veritymode=enforcing`. These **cannot be literally true** while an unsigned self-built kernel boots, so they are spoofed by the root setup (KSU/SUSFS prop handling) — useful for Play Integrity, and *not* a kernel fact. Read the taint mask and the module list instead of these when you need the truth. |
| Rollback | The **stock `S928BXXU6EZIF` firmware** (`AP_*.tar.md5`) — the build the phone runs, so a single Odin flash restores everything including `boot`, `init_boot`, `vendor_boot` and `super`→`vendor_dlkm`. A saved stock `boot.img` alone undoes a kernel-only flash. Owner keeps these off-device; locations `TBD` in this file on purpose (not a repo value). |
| Coresight/ETM present? | **Present** — `coresight-*.ko` are in `modules.load` (informational; AutoFDO dropped). |

> **Why the rollback paragraph is shorter than it used to be.** The earlier version described a
> BeyondROM base and a Magisk-based restore, and warned that `vendor_boot`/`vendor_dlkm` live inside
> `super` where Magisk never backs them up. Both still hold as principles, but the device now runs
> Samsung's own firmware, so the clean rollback is simply that firmware's `AP_*.tar.md5`. The kernel
> is the only partition this project writes; everything else stays as the vendor shipped it.

## 0.8 Device verification — the 2026-11-12 dump

One run of `kernel_debug.sh` (28 files, `HANDBOOK` §16) on the Android 17 firmware with the
`S928BXXS6EZJ1` kernel. Every line below is a measurement from that run, not an inference.

| Check | Result |
|---|---|
| Kernel running | `6.1.162-android14-11---ab`, uptime 2091 s, `tainted=13828` (§16.2 decodes it) |
| Protections in the running config | `UH`, `SECURITY_DEFEX`, `FIVE`, `MODULE_SIG_PROTECT`, `MODULE_SIG_FORCE` = *not set*; `RKP`/`KDP`/`PROCA` **absent** because `RKP`/`KDP` `depends on UH` and `PROCA` `depends on FIVE` — off in the cleanest possible way (`HANDBOOK` §16.3) |
| Config vs the firmware's own kernel | **48 symbols differ, every one in the protection family, and we add none** — measured 2026-11-12 against `docs/baseline/config-S928BXXU6EZIF.stock`, extracted from the stock `boot.img` of the same firmware. The earlier "57, with 9 unexplained" figure was an artifact of comparing against the Android 16 config and is superseded. |
| Modules | **542 loaded**; `in modules.load` = 411, `listed but not loaded` = **3** — `ipclite_test`, `kheaders`, `llcc_perfmon`, the same three stock omits. `module load errors in dmesg: (none)` — no `Unknown symbol`, no `exports protected symbol`, no `vermagic` complaint |
| Module ABI across the drop | a third-party KMI-matched LKM loads (`susfs_guard_lkm`), so vermagic + CRCs match |
| Wi-Fi | **associated** — 802.11ax, 5280 MHz, RSSI −61, 288/864 Mbps, `VALIDATED` capability (internet actually flows). The SSID and the LAN address are deliberately **not** written down here: they identify the owner's network and this file is published. |
| Cellular | **in service** for both voice and data (`mVoiceRegState=0`, `mDataRegState=0`), signal level 3, both SIM radio HALs registered (the operator is left out for the same reason as the SSID) |
| Audio | card 0 `pineapple-mtp-snd-card`, **49 PCM** devices, PAL handling `screen_state`; the first-boot `AudioFlinger getAudioPolicyConfig … Failed` line is AIDL plumbing, the card itself came up |
| DSPs | `adsp`, `mss`, `cdsp` = **running**; `spss` = `attached` (normal external-boot state); zero firmware-load failures |
| Camera | 14 devices added at boot; the camera app **connected to device 20** and disconnected cleanly — a camera session actually ran |
| Display / GPU | DSI-1 connected; SurfaceFlinger up; KGSL idle at 231 MHz on `msm-adreno-tz` |
| Input | `sec_touchscreen`, `sec_touchpad`, `sec-e-pen`, `hall`, `range_sensor`, `als_rear`, `sec_vibrator_inputff` all registered |
| Charging | `Charging`, 88 %, 4.388 V, 2.725 A, `charge_type=Fast`, health Good, 36.5 °C; PD negotiated ~14.6 W |
| Thermal | 184 zones; no throttling (cluster cooling `0/36`, every `thermal-pause` at `0/1`); governors `walt` |
| Storage | no `I/O error`, no verity failure, `/data` (f2fs), `/cache`, `/persist`, `/efs` mounted |
| Services | **452** binder services; every `init.svc.*` not running is a oneshot (modprobe, apexd, bootanim) or ROM-disabled (vaultkeeper) |
| Kernel faults | `Call trace` 0, `Oops` 0, real `BUG:` 0, real `WARNING:` 0, `hung task` 0, `RCU stall` 0, `Kernel panic` 0; `/sys/fs/pstore` **empty** |
| Userspace | one `FATAL EXCEPTION` — `com.arslan.shizuwall`, *"SharedPreferences in credential encrypted storage are not available until after user unlock"*, a boot-time app race; 0 ANRs, 0 fatal signals, 0 `avc: denied` in logcat (3 in dmesg, `hal_sensors` setting `sys.sensordebug_enable`, a policy-vs-HAL matter) |

**Two things the dump could not answer, stated rather than guessed:**

1. **`tainted` bit 9 (`W`) means a kernel `WARN` fired at some point this boot, and it is not in any
   retained log.** The ring is 256 KB (`log_buf_len=256K` in the cmdline) and holds ~50 s of this
   device's steady-state logging; pstore stays empty without a panic, and logd no longer mirrors kmsg.
   Only a live `dmesg -w` can catch it. No functional symptom accompanies it.
2. **Everything requiring ears or eyes** — sound, image quality, a call connecting, a fingerprint
   unlock, a Bluetooth pair — is still on the manual checklist (`REGRESSION.md`). Bluetooth was not
   enabled during this dump, so `hci0` was absent because BT was off, not because it failed.

For comparison, the Android 16 build's hardware table (§0.3.3) was produced the same way and reached
the same conclusion; §0.8 is the same experiment one vendor drop later.

## Open questions

- Exact internal bazel `_dist` label produced by `prepare_vendor.sh pineapple gki` (non-blocking — the
  documented `prepare_vendor.sh` invocation is the canonical build entry that `scripts/build.sh` will wrap).
- ~~Effect of `CONFIG_MODULE_SIG_PROTECT=y` on loading an out-of-tree module~~ — **RESOLVED 2026-08-14**:
  the protection was rejecting the *stock* GKI modules (Wi-Fi/BT/NFC, 61 of them) on our own-key-signed kernel,
  which would equally have blocked any out-of-tree module, such as the LKM root lives in. Now disabled in
  `gki_defconfig` (protection #7, §0.3.1/§0.5).
- ~~Effect of disabling `CONFIG_UH` on early boot / secure ADSP load~~ — **RESOLVED** (§0.3.2). `CONFIG_UH`
  fully off boots fine on Build #9 and audio works; the "µH-off breaks the ADSP secure path" lead did not
  pan out (documented in §0.3.2 as reasoning that didn't hold).
- ~~Audio playback + recording broken on our kernel~~ — **RESOLVED** (§0.3.2, Build #9): audio playback **and**
  recording work once `MODULE_SIG_PROTECT` is off. The Build-#7 HAL abort ("init audio route and audio mixer")
  was a secondary cascade of the blocked-module state, not an independent audio fault — not an open issue.
- Doc drift (Android 16 platform vs `android14-6.1` KMI): **recorded in `DECISIONS.md` 2026-08-12.**
- Stock `init_boot` base: **RESOLVED** (§0.6). Unpacked the owner's real `init_boot.img` — header
  v4, lz4-legacy ramdisk (~1.44 MB). The Magisk-patched ramdisk retains an intact embedded `.backup/`
  (`.backup/init.xz` = stock init ELF, 3.2 MB), so the clean generic ramdisk is recoverable via
  `magiskboot restore` — no official-firmware download needed for a clean `init_boot` base.
- Rollback path: the owner keeps the stock `S928BXXU6EZIF` firmware off-device (§0.7); a kernel-only
  rollback is a single `boot.img` re-flash.
- ~~Device runs Android 16 / source moved to Android 17~~ — **RESOLVED 2026-11-12**: the phone was
  moved to Samsung's Android 17 `S928BXXU6EZIF`, which matches the source base; §0.8 is the
  verification on that combination.
- **`tainted` bit 9 (`W`) — a `WARN` fired at an unknown time this boot** (§0.8 note 1). Not findable
  retroactively (256 KB ring, empty pstore, no kmsg mirroring). Needs a live `dmesg -w`; no symptom.
- **Thermal Guardian reports "Not supported on this phone"** — the app's own log names the decision
  (`supportThermistor: SUPPORT_LRP false`, i.e. a Samsung SDHMS vendor flag); every kernel-side input
  it could need is present (thermistors, `battery/lrp`, DT LRP temp tables); and the *config* is
  identical to stock where it matters: 17 thermal symbols and 43 charger/battery symbols, **zero
  differences** against `config-S928BXXU6EZIF.stock` (2026-11-12). The stock `boot.img` is now on
  hand, so the one-flash A/B that settles it is cheap (`DECISIONS.md` 2026-11-12).
- **Play Integrity returns only `MEETS_BASIC_INTEGRITY` on One UI 9** — began before the kernel was
  updated, so the five protection changes are excluded by the owner's own timeline; the Device
  verdict now equals the old Strong verdict and requires an accepted keybox. The firmware's own
  (Samsung-signed) `boot.img` is now available, so `stock kernel vs ours on the same ROM` is one
  flash away — the cleanest experiment nobody has run yet. Evidence and the tests that would settle
  it: `DECISIONS.md` 2026-11-12.
- Bazel `_dist` label (first bullet above) is still `TBD`; nothing depends on it, because
  `build_with_bazel.py` is the documented entry and CI uses it.
