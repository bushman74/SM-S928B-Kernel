# Baseline artifacts

Ground-truth snapshots used by the verification harness to prove our kernel differs from
stock **only** where we intend it to. These are references, not build inputs.

## `config-S928BXXU5DZDP.stock`

The **stock** kernel config for firmware `S928BXXU5DZDP`, captured from the owner's device
(`/proc/config.gz`, `CONFIG_IKCONFIG_PROC=y`) while running the unmodified Samsung `boot.img` for that
firmware. Sorted, `CONFIG_` lines only (`grep -E '^(CONFIG_|# CONFIG_)' | sort`). **It is the Android 16
reference**; the device has since moved to Android 17 (`S928BXXU6EZIF`), which is why the parity gate now
runs in REVIEW mode — see the provenance section below.

Used by `scripts/check-config-parity.sh` (in CI against the freshly built config, and on-device
in `verify-hw.sh` against `/proc/config.gz`) to assert that every symbol which differs from
stock is an **allowlisted protection** (UH/RKP/KDP, DEFEX, PROCA, FIVE, MODULE_SIG_PROTECT, and
the cascade those `select`/`depends on`: GAF, INTEGRITY_ASYMMETRIC_KEYS, INTEGRITY_TRUSTED_KEYRING,
SIGNATURE). Empirically, our Build-#7 running config differed from this baseline by exactly 42
symbols, **all** in that family and **zero** additions — see `docs/FACTS.md` §0.3.x.

Update this only when a new Samsung OSRC drop changes the stock config (new firmware string ⇒
new baseline file), and record the change in `docs/DECISIONS.md`.

## Provenance — `BASELINE_KVER`

A stock config is only a meaningful reference for the kernel that firmware shipped. The file
name records the firmware (which carries the build string), but the number the harness needs is
the **kernel version** the device was running when the config was captured:

| Baseline file | Firmware | Kernel |
|---|---|---|
| `config-S928BXXU5DZDP.stock` | `S928BXXU5DZDP` (Android 16) | **6.1.145** |

`scripts/check-config-parity.sh` holds that version in `BASELINE_KVER` and compares it with
`kernel_platform/common/Makefile`. While the two match, a non-allowlisted difference from stock
**fails** the check (STRICT). Once the source tree moves to a newer drop, the comparison can no
longer separate our changes from Samsung's — the vendor changes its own defconfig and LTS
backports add symbols — so the check switches to REVIEW: every difference is printed and
classified, the "protections must be off" guarantee is still enforced, and the run passes.

**When you capture a new baseline, update `BASELINE_KVER` in the same commit**, so STRICT comes
back automatically. As of 2026-11-11 the tree is kernel **6.1.162** (Android 17 drop
`S928BXXS6EZJ1`) while this baseline is from **6.1.145**, so the check currently runs in REVIEW
mode — see `docs/DECISIONS.md` 2026-11-11.

To capture a new one: run the stock `boot.img` for the matching firmware, `adb shell su -c
'cat /proc/config.gz' > config-<BUILD>.stock` (`CONFIG_IKCONFIG_PROC=y` is set in stock), or
`zcat /proc/config.gz` and keep only `CONFIG_`/`# CONFIG_` lines, sorted — as the existing file
was made.

## `config-S928BXXU6EZIF.stock` — the current baseline (Android 17)

The **stock config of the firmware the phone runs**, and the reference
`scripts/check-config-parity.sh` uses by default.

**How it was obtained — and why that matters.** Not captured off a running device, but **extracted
from the firmware's own `boot.img`** (`Beyond_ROM_OneU9_A17_EXIF_original_boot.img`, the unmodified
Samsung image the ROM ships):

```
python3 -c "import struct; d=open('boot.img','rb').read(); print(struct.unpack_from('<4I', d, 8))"
# header v4, kernel_size=38140416, ramdisk_size=0  -> kernel at offset 4096
dd if=boot.img of=kernel.img bs=4096 skip=1 count=9312       # or the script's own slice
bash kernel_platform/common/scripts/extract-ikconfig kernel.img > config-S928BXXU6EZIF.stock
```

That is a stronger provenance than a `/proc/config.gz` capture: the file is the config Samsung
actually compiled into the signed image, with no userspace or device state involved. The kernel it
came from identifies itself as `6.1.162-android14-11-34343818-abS928BXXU6EZIF`, which is why
`BASELINE_KVER` in the parity script is `6.1.162`.

**Still current after the 2026-11-22 drop.** That overlay contains no Kconfig, defconfig or Makefile, so the
kernel stays 6.1.162 and this baseline remains the right reference for it — the drift the REVIEW mode
warned about has not returned.

**The result it produced** (2026-11-12): our built config differs from this one by **48 symbols, all
in the protection family, and we add none** — see `docs/DECISIONS.md` 2026-11-12.

> Do not pass `config-S928BXXU5DZDP.stock` explicitly when running the script. The mode is chosen from
> `BASELINE_KVER` versus the tree's `Makefile`, not from the file, so an explicitly-passed older
> baseline is compared in STRICT mode and reports the vendor's own LTS-era changes as failures. Both
> files are kept; only the EZIF one is the default.
