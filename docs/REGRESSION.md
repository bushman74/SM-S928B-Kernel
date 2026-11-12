# REGRESSION — the hardware/behaviour checklist run at every gate

Purpose: catch **silent breakage**. Every change that touches kernel behaviour (a new root setup,
a new Samsung source drop) must re-pass this whole list on a real flash before it is called done.
It is not a performance program — it is a guard.

**How to run it (owner, ~10 min):**
1. Flash the new `boot.img` (+ `init_boot.img` from Phase 3 on), Magisk modules disabled for the
   first boot.
2. In Termux: `su -c 'sh verify-hw.sh <tag>'` and `sh collect-logs.sh <tag>` — send both.
3. Do the hands-on items below.
4. Results are recorded in `docs/MEASUREMENTS.md` against the commit SHA.

## Checklist

| # | Item | How checked | Automated? |
|---|---|---|---|
| 1 | Boots to home | owner | verify-hw [8] confirms it's our kernel |
| 2 | Module count ≈ stock (541) | `verify-hw [1]` | ✅ |
| 3 | Whole-config parity vs stock | CI `check-config-parity.sh` + `verify-hw [8]` | ✅ |
| 4 | Wi-Fi connects | owner | verify-hw [5][6] HALs/wlan0 up |
| 5 | Bluetooth pairs | owner | verify-hw [5] BT HAL up |
| 6 | Hotspot | owner | — |
| 7 | Mobile data / calls (both-way audio) | owner | verify-hw [3] MSS running |
| 8 | Audio playback **and** recording | owner | verify-hw [2] sound card + PCM |
| 9 | Camera (photo+video, front/back) | owner | verify-hw [5] camera HAL up |
| 10 | Fingerprint unlock | owner | verify-hw [5] fingerprint HAL up |
| 11 | GPS lock | owner | verify-hw [5] gnss HAL up |
| 12 | Sensors (auto-rotate, proximity) | owner | verify-hw [5] sensor HAL up |
| 13 | S-Pen | owner | — |
| 14 | No new native crashes / DSPs up | `verify-hw [3][4]` | ✅ |
| 15 | No new bootloader warning screens | owner | — |
| 16 | Play Integrity / SafetyNet status unchanged-or-expected | owner | — |
| 17 | Battery/thermals not obviously worse under a fixed workload | owner | see note |

**Note on #17 (battery/thermals).** Judge at **steady state**, not in the first ~10 min after a
flash: a fresh boot runs dexopt + first-launch + Zygisk/LSPosed re-hooking and pegs the CPU
(measured 92% CPU-pressure decaying to 15% over 5 min on the Build-#9 capture), which makes any
device hot and sluggish briefly. A userspace VPN/proxy stack (clash/protonvpn/wireguard/…) is a
separate, kernel-independent heat source. To attribute heat to the kernel, compare **idle,
settled** (30+ min post-boot, same apps) against stock — not a just-booted capture.

## Baseline — Build #9 (`aedaf28`, Android 16 drop, protections off)

Recorded 2026-08-15 on the Android 16 drop. Superseded by the Android 17 table below for builds from
`S928BXXS6EZJ1` onward; kept because it is the only exhaustive A/B against a known stock kernel.

| Item | Result |
|---|---|
| 1 Boots | ✅ owner-confirmed |
| 2 Modules 541 | ✅ (=stock; see MEASUREMENTS 2026-08-15) |
| 3 Config parity | ✅ 48 protection symbols only |
| 4–6 Wi-Fi/BT/Hotspot | ✅ owner-confirmed |
| 7 Mobile data/calls | ✅ owner-confirmed ("all functionalities work") |
| 8 Audio play+record | ✅ owner-confirmed (recording explicitly confirmed) |
| 9 Camera | ✅ owner-confirmed |
| 10 Fingerprint | ✅ owner-confirmed |
| 11 GPS | ✅ owner-confirmed |
| 12 Sensors | ✅ owner-confirmed |
| 13 S-Pen | ✅ owner-confirmed ("everything works") |
| 14 No crashes / DSPs up | ✅ tombstones empty, ADSP/MSS/CDSP running |
| 15 Bootloader warnings | (unlocked bootloader — expected Samsung "custom" splash, no change) |
| 16 Play Integrity | not yet checked — will matter more at Phase 3 |
| 17 Battery/thermals | owner noted subjective warmth/sluggishness; traced to post-boot load +
      userspace VPN stack, **not** the kernel (config identical to stock on all perf/thermal
      knobs; disabled protections only remove work). Re-judge at steady state. |

**Phase-1 exit gate: MET** — reproducible build of unmodified Samsung source (protections-off
only) boots with all hardware working.

## Baseline — Android 17 build (`6.1.162`, CI run `43099280819`, protections off)

Recorded 2026-11-12 from `kernel_debug.sh` (`FACTS` §0.8). This is the reference every later gate on
the Android 17 line is compared against; the Build #9 table above remains the Android 16 reference.

| Item | Result | Evidence |
|---|---|---|
| 1 Boots | ✅ | uptime 2091 s; `fsck.f2fs` shows the checkpoint moving to `6.1.162` |
| 2 Modules loaded | ✅ 542, and the only three absent are the ones stock also omits | `02-modules.txt` |
| 3 Protections off in the running config | ✅ all seven | `03-config-summary.txt` |
| 3b Config vs the firmware's own kernel | ✅ 48 symbols, all protection-family, zero additions | `check-config-parity.sh` in STRICT mode against `config-S928BXXU6EZIF.stock` |
| 3c Running config == the CI artifact's config | ✅ identical sha256 (`9b8cf927…deb04`) | `03-config-summary.txt` vs `out/built.config` |
| 4 Wi-Fi associate + internet | ✅ associated, `VALIDATED`, IPv4 present | `09-network-wifi-bt.txt` |
| 5 Mobile data | ✅ `IN_SERVICE` on PS | `13-telephony.txt` |
| 6 Calls | ⏳ owner-confirmed pending — radios were in service, no call placed during the dump | manual |
| 7 Audio play + record | ⏳ pending — sound card + 49 PCMs present, nothing played | manual |
| 8 Camera capture | ✅ session opened on device 20 (image quality is manual) | `08-camera.txt` |
| 9 Fingerprint unlock | ⏳ pending (service up, no unlock during the dump) | manual |
| 10 S-Pen | ⏳ pending (input device registered; hover/write manual) | manual |
| 11 Sensors | ✅ multihal up, modules initialised | `10-sensors-input.txt` |
| 12 GPS | ⏳ pending | manual |
| 13 Bluetooth | ⏳ not exercised — BT was off, so `hci0` was absent by choice | manual |
| 14 DSPs up | ✅ ADSP/MSS/CDSP running, SPSS attached | `06-dsp-remoteproc.txt` |
| 15 No native crashes since boot | ✅ pstore empty, no `Fatal signal`, no HAL death loop | `17-logcat-summary.txt` |
| 16 Kernel faults | ✅ `Call trace`/`BUG:`/`WARNING:`/`hung task` all 0 | `16-dmesg-signatures.txt` |
| 17 Battery/thermals at steady state | ✅ no throttling (cooling `0/36`), 36.5 °C, 2.7 A charging | `04-cpu-thermal-battery.txt` |
| 18 Play Integrity | ⚠ `MEETS_BASIC_INTEGRITY` only — investigated, not attributable to this kernel (`DECISIONS` 2026-11-12) | manual |

The ⏳ rows are exactly the ones a dump cannot answer. They are not failures and they are not
"surely fine" — they are untested until someone does them, which is the whole point of keeping this
table next to `FLASHING.md`.
