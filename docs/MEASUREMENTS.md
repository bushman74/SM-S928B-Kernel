# MEASUREMENTS — on-device comparisons

Records real device captures and their analysis. Each entry: what was compared, the method,
and every difference found with a verdict. The rule: a difference is not dismissed until it is
explained.

---

## 2026-08-15 — Build #9 vs stock, exhaustive A/B (same scripts, same device)

**Setup.** Owner captured `verify-hw.sh` + `collect-logs.sh` on Build #9 (`main` @ `aedaf28`,
all 7 protections off), then restored the **stock** `boot.img` and captured again with the
identical scripts. Both booted from TWRP (`bootreason=recovery`, `reset_reason=RPON`).
Kernels: ours `6.1.145-android14-11---ab`, stock `6.1.145-android14-11-33419968-abS928BXXU5DZDP`.

**Method.** Every artifact in the two captures was diffed (modules, config, remoteproc, ALSA,
net interfaces, init.svc states, dmesg error signatures, logcat crash/system/events, dropbox,
tombstones, pstore, boot reasons). Findings below.

### Identical (no difference beyond capture timestamps)
| Artifact | Result |
|---|---|
| Loaded modules | **541 = 541, identical set** — 0 on stock missing from ours, 0 extra on ours |
| `modules.load` / `modules.load.all` | identical (472 / 592 lines) |
| Remoteproc DSPs | identical: SPSS `attached`, ADSP/MSS/CDSP `running` (SPSS `attached` is normal on stock too) |
| ALSA (`/proc/asound` cards/pcm/tree) | identical — `pineapple-mtp-snd-card`, 49 PCM devices, same codec tree |
| Network interfaces (`ip addr`) | identical set |
| HAL service *states* | **zero** services changed state between stock and ours |
| tombstones / pstore | both empty (no native crashes, no kernel panics) |
| boot/reset reason | identical |

### Config
- **48 symbols differ, all in the protection family** (UH/RKP/KDP, SECURITY_DEFEX, PROCA, FIVE,
  MODULE_SIG_PROTECT + the GAF/INTEGRITY/SIGNATURE cascade FIVE selects). Zero non-protection
  differences; our config is a strict subset of stock. (`check-config-parity.sh` PASS.)

### Differences found — every one explained, none our-kernel-caused
| Difference | Investigation | Verdict |
|---|---|---|
| `logcat-crash`: stock 0, ours 32 lines | A modded **Deezer** (`com.coocoo.CooCooAppShell`, an LSPosed/CooCoo hook) → `LinkageError: overrides final method`. | App/LSPosed. Stock's buffer was 0 only because Deezer wasn't launched that session. **Not kernel.** |
| dropbox +`data_app_crash` | same Deezer crash | App. Not kernel. |
| dropbox +`system_app_anr` | `com.android.systemui` ANR at 77 s uptime under memory pressure (`/proc/pressure/memory some avg10=10.4`) | Transient boot-time ANR. Not kernel. |
| `vaultkeeper` messages (stock 40 / ours 46; last_kmsg 125 / 230) + one `vaultkeeper read error(-1)` on ours | `vaultkeeper_aidl` crash-loops on **both**: *"Could not find …ISehVaultKeeper/default in the VINTF manifest"* → exit 255 → SIGKILL → restart | **ROM/vendor VINTF-manifest issue, identical on stock.** Expected on an unlocked bootloader (broken secure-vault chain). **Not kernel.** |
| `kiwi_v2 [TWT] wlan_twt_get_session_state: Peer object not found ff:ff:ff:…` (ours 3, stock 0) | WiFi Target-Wake-Time power-save query for a broadcast MAC | Benign driver chatter; appears only because WiFi was active during our capture. **Not an error.** |
| `BiometricService: Enabled callback binder died` / `LockoutResetTracker: … dead callback for com.android.systemui` (ours only) | Fired at 11:32:37, right after the SystemUI ANR/restart — the framework cleaning up SystemUI's dead biometric callbacks | Downstream of the SystemUI ANR. `vendor.fingerprint-default` HAL **running**, `fingerprint`/`fingerprint_sysfs` modules loaded. **Not a fingerprint fault.** |
| `dmesg-audio` 12 vs 1 line | stock window caught benign SELinux `avc: denied {find}` audits (an untrusted app querying camera/soundtrigger); ours caught an `adsp_sleepmon` tick | Ring-buffer timing. No audio error in either. |
| init.svc +`vendor.dumpstate-default: stopped` (ours) | the one-shot dumpstate that the log capture itself triggered | Capture artifact. |
| No new `dumpstate_booting_delay` for Build #9 | the zip in the capture is the stale Aug-14 one (Build #7) | **Build #9 booted without triggering a boot-delay dumpstate** — a positive signal. |

**Conclusion.** Every difference between Build #9 and stock is either (a) one of the 48 intended
protection config symbols, or (b) benign runtime/app/LSPosed/ROM noise not caused by our kernel
(the VaultKeeper crash-loop is demonstrably present on stock too). **No kernel-caused driver or
hardware regression was found anywhere in the exhaustive comparison.** All hardware HALs,
modules, and DSP subsystems are present and in the same state as stock. Owner hands-on
spot-checks still pending to close the last mile: camera capture, fingerprint unlock, call
audio (both directions), GPS lock, auto-rotate/proximity. (Voice recording: owner-confirmed
working.)

---

## 2026-11-12 — Android 17 build, first full read-back (dump, not A/B)

**Setup.** One run of `kernel_debug.sh` (28 files) on the phone: Samsung Android 17 firmware
`S928BXXU6EZIF` (SDK 37), kernel `6.1.162-android14-11---ab` from CI run `43099280819`, our five
protection commits applied, uptime 2091 s at capture. Unlike the 2026-08-15 entry this is **not** an
A/B against stock — it is the first measurement of a build whose reference point (the Android 17 stock
config) does not exist yet, so every line is an absolute check rather than a difference.

**Method.** `00-SUMMARY.txt` and the per-subsystem files read directly; the dmesg error counters
recomputed with `\b` anchors after three of them turned out to be false positives (see below);
logcat scanned for `FATAL EXCEPTION`, `ANR`, `Fatal signal`, `avc: denied`, HAL death loops and
keystore/attestation errors.

### Absolute checks that passed

| Check | Measured |
|---|---|
| Kernel identity | `6.1.162-android14-11---ab`; `fsck.f2fs` records the checkpoint moving `from "6.1.145-…"` `to "6.1.162-…"` |
| Protections | `UH`/`SECURITY_DEFEX`/`FIVE`/`MODULE_SIG_PROTECT`/`MODULE_SIG_FORCE` not set; `RKP`/`KDP`/`PROCA` absent via Kconfig dependencies — all seven off |
| Modules | 542 loaded; 411 in `modules.load`; exactly 3 not loaded (`ipclite_test`, `kheaders`, `llcc_perfmon`); zero load errors |
| Wi-Fi | associated, 802.11ax/5280 MHz/RSSI −61, capability `VALIDATED` (SSID and LAN address omitted — they identify the owner's network) |
| Cellular | voice + data `IN_SERVICE`, signal 3, both SIM HALs (carrier omitted) |
| Audio | `pineapple-mtp-snd-card`, 49 PCM devices, PAL handling screen-state parameters |
| DSPs | ADSP/MSS/CDSP running, SPSS attached, no firmware failures |
| Camera | 14 devices; the camera app connected to device 20 and disconnected cleanly |
| Input | touchscreen, touchpad, e-pen, hall, range, light sensor, vibrator |
| Charging | 88 %, 4.388 V, 2.725 A, Fast, health Good, 36.5 °C |
| Services | 452 binder services; all non-running `init.svc.*` are oneshots or ROM-disabled |
| Faults | `Call trace`/`Oops`/`BUG:`/`WARNING:`/`hung task`/`RCU stall`/panic all **0**; pstore empty |

### Differences from the Android 16 reading, and why

| Item | Android 16 (2026-08) | Android 17 (2026-11) | Explanation |
|---|---|---|---|
| `modules.load` size | 472 lines / 351 distinct | 411 | different vendor firmware contents, not our kernel |
| Loaded modules | 541 | **542** | one more module (the LKM root uses); the three omissions are the same |
| Config vs stock baseline | 48 differing symbols, all protection family | **57** differing, 48 protection + 9 attributed | the vendor moved its own defconfig and four LTS sublevels landed — table in `DECISIONS.md` 2026-11-11 |
| Wi-Fi/BT modules | blocked until protection #7 came off | loaded first try | the fix is in the tree and in the running config |

### Three counters in my own collector that lied — and the fix

`BUG:` matched `fps_qfs4008_work_func_debug:` (the fingerprint driver's 11-second debug print) and
reported five phantom kernel bugs; `watchdog` matched `msm_watchdog_data - pet:` (the dog being fed)
six times; the `/proc/interrupts` ranking summed the trailing hwirq column and ranked by address.
Fixed the same day (`\bBUG:`, `watchdog bite|soft lockup|hard LOCKUP`, leading-numeric-run only). The
lesson is recorded in `HANDBOOK` §16.5 because a counter that cries wolf costs a whole session.

### Verdict

Same conclusion as 2026-08-15, one vendor drop later: the build behaves like the stock kernel for
every subsystem a dump can see. The two things it cannot see — a kernel `WARN` at an unknown time
(taint bit 9) and anything needing ears or eyes — are named in `FACTS` §0.8 rather than smoothed over.

---

## 2026-11-12 — Config A/B against Samsung's own kernel (not a device capture)

**Setup.** The firmware's unmodified `boot.img` for `S928BXXU6EZIF` became available
(`Beyond_ROM_OneU9_A17_EXIF_original_boot.img`, sha256 `b9832645…37500`, 96 MiB partition dump). Its
kernel identifies itself as `6.1.162-android14-11-34343818-abS928BXXU6EZIF`; `extract-ikconfig` pulls
the config Samsung compiled into it. That is a stricter reference than the `/proc/config.gz` capture
used in August — it is the vendor's own build output, with no device state involved.

**Method.** Whole-config comparison, every symbol, exact values
(`docs/baseline/config-S928BXXU6EZIF.stock` vs the config extracted from our CI `Image`).

### Result

| | Count |
|---|---|
| Symbols in the stock config | 6,139 |
| Symbols in ours | 6,097 |
| Differing symbols | **48** |
| …of which outside the protection family | **0** |
| Symbols stock has that we do not | 42 — every one a protection sub-option (`FIVE_*`, `PROCA_*`, `SECURITY_DEFEX_*`, `GAF_V*`, `KDP_*`, `RKP_TEST`, `INTEGRITY_*`, `SIGNATURE`, …) |
| Symbols we have that stock does not | **none** |

The 48 are exactly: `UH`, `KDP` (+`_CRED`, `_NS`, `_TEST`), `RKP` (+`_TEST`), `SECURITY_DEFEX` (+its
`_USER`/`_IMR_V2`/`_LINK_PROTECTION`/`_GKI`/`_NOBOOTPART`/`_SINGLE_FILE`/`_DTM*`/`_SEC_FACTORY`
sub-options), `PROCA` (+`_S_OS`/`_GKI_10`/`_CERTIFICATES_*`/`_DEBUG`/`_CERT_USER`), `FIVE` (+`_GKI_10`/
`_TRUSTED_KEYRING`/`_DEBUG`/`_DEFAULT_HASH*`/`_CERT_USER`), `GAF` (+`_V3..V6`), `MODULE_SIG_PROTECT`,
and the `INTEGRITY_SIGNATURE`/`INTEGRITY_ASYMMETRIC_KEYS`/`INTEGRITY_TRUSTED_KEYRING`/`SIGNATURE`
cascade that `FIVE` selects.

This supersedes the "57 symbols, 9 attributed to Samsung" figure from earlier the same day: those nine
were an artifact of comparing against the **Android 16** config, and disappear entirely against the
Android 17 one. The gate is back in STRICT mode (`BASELINE_KVER=6.1.162`) and passes.

### Boot image structure, stock vs ours

| | Stock | Ours |
|---|---|---|
| header | v4, 1584 B | v4, 1584 B |
| kernel payload | 38,140,416 B, uncompressed `Image` (`MZ`) | 37,284,352 B, same format |
| ramdisk | 0 | 0 |
| `SEANDROIDENFORCE` | kernel_end + 1536, page-aligned | kernel_end + 1536 — same layout |
| `SignerVer02` / AVB | present | absent by design (no key; firmware's vbmeta governs) |
| `os_patch_level` | 2026-09 | was 2026-04 → corrected |

The 856 KB payload difference is the protection code we do not compile — the first *quantitative*
confirmation that the protection commits remove code rather than merely re-point symbols.
