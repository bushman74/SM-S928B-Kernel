#!/usr/bin/env bash
#
# check-config-parity.sh — assert a kernel config differs from the stock baseline ONLY by
# the allowlisted protection symbols, across the WHOLE config (every resolved symbol), not
# just the defconfig lines we hand-edited.
#
# This is the universal, foresight version of check-defconfig-parity.sh: that one guards the
# source defconfig; this one guards the FINAL config (built or running), which is what
# actually determines whether a driver is present. If disabling a protection silently drops
# some unrelated symbol via a Kconfig `select`/`depends on` ripple, THIS catches it — for any
# subsystem, not just the ones we thought to check. It would flag, e.g., a lost CONFIG for a
# codec, a sensor, a filesystem, or a netdev the moment it diverged from stock.
#
# PROVENANCE — read this before acting on a PASS or a REVIEW. The committed baseline is the stock
# config of one specific firmware, extracted from that firmware's own boot.img
# (docs/baseline/README.md). Strict parity only means something while the tree we compile is the
# kernel that firmware shipped. Once the source moves to a newer Samsung drop, a difference can be
# Samsung's own (LTS backports, new Kconfig defaults) rather than ours, and no baseline can
# attribute it. So:
#
#   tree version == BASELINE_KVER -> STRICT: any non-allowlisted difference FAILS.
#   tree version != BASELINE_KVER -> REVIEW: differences are listed and classified, the run
#                                    passes, and the banner says the baseline is stale.
#
# A Samsung protection still switched ON fails the check in BOTH modes.
#
# To get STRICT back: capture the stock config from a device running firmware that matches
# this source (/proc/config.gz), commit it under docs/baseline/, and update BASELINE_KVER in
# the same commit. Record why in docs/DECISIONS.md.
#
# Usage:
#   scripts/check-config-parity.sh <config>        # baseline defaults to the committed stock
#   scripts/check-config-parity.sh <config> <baseline>
#   <config> may be a plain .config, a config.gz, or /proc/config.gz (gz auto-detected).
#
# LTO — read this before adding LTO symbols to ALLOW_RE.
#
# The committed baseline is Samsung's kernel, and Samsung builds it with LTO off (CONFIG_LTO_NONE=y),
# so any build we make with --lto=thin|full legitimately differs from it in the same handful of
# symbols. That is a DECLARED divergence, not a protection divergence, and it is handled separately
# from ALLOW_RE: set LTO_MODE (none|thin|full, default none) and the gate will
#   (a) accept exactly the symbols that mode implies, tagged "declared" in the report, and
#   (b) FAIL if the config does not actually implement the requested mode — so "asked for LTO, got
#       none" cannot pass, which is the failure a permanent LTO whitelist would hide.
# Do not widen ALLOW_RE for LTO: that would make both directions pass and the gate blind.
#
# Exit 0 = STRICT pass, or REVIEW with the differences reported. Exit 1 = a protection is
# still on, or (STRICT only) a non-allowlisted symbol diverged.

set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
CFG="${1:?usage: check-config-parity.sh <config> [baseline]}"
BASE="${2:-$HERE/../docs/baseline/config-S928BXXU6EZIF.stock}"

# Kernel version the committed stock baseline belongs to (firmware S928BXXU6EZIF, Android 17).
# Keep this in lockstep with the baseline file — see docs/baseline/README.md for how it was obtained
# (extracted from the firmware's own boot.img, not captured off a device).
BASELINE_KVER="6.1.162"
PROTECTIONS="UH RKP KDP SECURITY_DEFEX PROCA FIVE MODULE_SIG_PROTECT"

# Allowlist: the protection roots AND everything they select / depend on (the cascade),
# derived from the measured stock-vs-ours delta (all 42 differing symbols were in this set).
#   UH/RKP/KDP           Samsung hypervisor + Realtime Kernel Protection + KDP
#   SECURITY_DEFEX/DEFEX Samsung DEFEX LSM (+ its sub-options)
#   PROCA                Samsung process authentication (+ certs/debug sub-options)
#   FIVE                 Samsung file integrity (+ certs/hash sub-options)
#   GAF                  Samsung GAF (selected in the same family)
#   MODULE_SIG_PROTECT   Android GKI module protection
#   INTEGRITY_ASYMMETRIC_KEYS / INTEGRITY_TRUSTED_KEYRING / SIGNATURE
#                        generic capabilities FIVE `select`s — collaterally off when FIVE is off
ALLOW_RE='^CONFIG_(UH|RKP|KDP|PROCA|FIVE|GAF|SECURITY_DEFEX|DEFEX|MODULE_SIG_PROTECT|INTEGRITY_ASYMMETRIC_KEYS|INTEGRITY_TRUSTED_KEYRING|INTEGRITY_SIGNATURE|SIGNATURE)([_=]|$)'

# LTO mode the caller asked the build for (scripts/build.sh passes LTO_MODE through; the CI input
# has the same name). Anything other than none makes the LTO symbol family a declared difference.
LTO_MODE="${LTO_MODE:-none}"
case "$LTO_MODE" in
  none|thin|full) ;;
  *) echo "ERROR: LTO_MODE must be none|thin|full, got '$LTO_MODE'" >&2; exit 2 ;;
esac
# Symbols that only LTO flips. FRAME_WARN is in here because Kleaf pins it to 0 for --lto=none and
# leaves the arch default (2048) otherwise, so it moves with the mode whether we like it or not.
LTO_ALLOW_RE='^CONFIG_(LTO|LTO_CLANG|LTO_NONE|LTO_CLANG_THIN|LTO_CLANG_FULL|THINLTO|FRAME_WARN)([=_)]|$)'
# Declared choice, same idea but not tied to a build flag: the tree's defconfig now selects zstd as the
# default zram compressor (owner's request, 2026-12-05), so these three move together and must.
ZRAM_ALLOW_RE='^CONFIG_ZRAM_DEF_COMP(_ZSTD|_LZORLE)?([=)]|$)'

[ -r "$BASE" ] || { echo "ERROR: baseline not found: $BASE"; exit 2; }

_read() { # emit one "CONFIG_X=<value>" per symbol (unset -> =n), EXACT values preserved
  local f="$1"
  if [ "${f%.gz}" != "$f" ] || head -c2 "$f" 2>/dev/null | od -An -tx1 2>/dev/null | grep -q '1f 8b'; then
    zcat "$f" 2>/dev/null
  else
    cat "$f"
  fi | grep -E '^(CONFIG_[A-Za-z0-9_]+=|# CONFIG_[A-Za-z0-9_]+ is not set$)' \
     | sed -E 's/^# (CONFIG_[A-Za-z0-9_]+) is not set$/\1=n/' \
     | sort -u
}

[ -r "$CFG" ] || { echo "ERROR: config not readable: $CFG"; exit 2; }

# Which kernel version is the tree we are checking? Empty when there is no source checkout
# (e.g. a bare config pulled off the device) — then we cannot know, so stay STRICT.
_tree_kver() {
  local mk="$HERE/../kernel_platform/common/Makefile"
  [ -r "$mk" ] || return 0
  sed -nE 's/^VERSION = //p; s/^PATCHLEVEL = //p; s/^SUBLEVEL = //p' "$mk" | paste -sd. -
}
TKVER="$(_tree_kver)"
if [ -z "$TKVER" ] || [ "$TKVER" = "$BASELINE_KVER" ]; then MODE=strict; else MODE=review; fi

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
_read "$BASE" > "$TMP/base"
_read "$CFG"  > "$TMP/cur"

# Every symbol-line present in exactly one of the two (state differs).
comm -3 "$TMP/base" "$TMP/cur" | sed -E 's/^\t//' | sed -E 's/=.*//' | sort -u > "$TMP/diffsyms"

ndiff=$(grep -c . "$TMP/diffsyms" || true)
echo "config parity: $CFG  vs  ${BASE##*/}  — $ndiff symbol(s) differ"
echo "  mode: $MODE   (tree kernel ${TKVER:-unknown}, baseline kernel $BASELINE_KVER)"

# Gate 1 — hard, mode-independent: a protection we neutralized must not be ON in this config.
onfail=0
for _p in $PROTECTIONS; do
  if grep -qx "CONFIG_${_p}=y" "$TMP/cur"; then
    echo "  ✗ PROTECTION STILL ON: CONFIG_${_p}=y"
    onfail=1
  fi
done

# Gate 1b — did the build do what it was asked? A config that silently ignored --lto=full must not
# pass merely because LTO symbols are tolerated below.
ltobad=0
_has() { grep -qx "CONFIG_$1=y" "$TMP/cur"; }
case "$LTO_MODE" in
  none)
    if ! _has LTO_NONE || _has LTO_CLANG; then
      echo "  ✗ LTO MODE MISMATCH: requested none, but the config is not LTO_NONE"
      ltobad=1
    fi ;;
  thin|full)
    _want="LTO_CLANG_THIN"; [ "$LTO_MODE" = full ] && _want="LTO_CLANG_FULL"
    if ! _has LTO_CLANG || ! _has "$_want" || _has LTO_NONE; then
      echo "  ✗ LTO MODE MISMATCH: requested $LTO_MODE (needs CONFIG_LTO_CLANG=y and CONFIG_${_want}=y)"
      ltobad=1
    fi ;;
esac

# Gate 1c — when the caller states which zram default it built for, the config must carry it. Left
# empty (manual runs, checking a dump or the stock baseline) the check is skipped: only the build that
# asked for zstd is required to have got it.
zrambad=0
if [ -n "${ZRAM_DEF:-}" ] && ! grep -qx "CONFIG_ZRAM_DEF_COMP=\"${ZRAM_DEF}\"" "$TMP/cur"; then
  echo "  ✗ ZRAM DEFAULT MISMATCH: expected CONFIG_ZRAM_DEF_COMP=\"${ZRAM_DEF}\" (gki_defconfig sets ZRAM_DEF_COMP_ZSTD)"
  zrambad=1
fi

# Gate 2 — is every difference explainable by the allowlist, or declared by the LTO mode?
bad=0
while IFS= read -r sym; do
  [ -z "$sym" ] && continue
  if printf '%s\n' "$sym" | grep -qE "$ALLOW_RE"; then
    continue
  fi
  if [ "$LTO_MODE" != "none" ] && printf '%s\n' "$sym" | grep -qE "$LTO_ALLOW_RE"; then
    echo "  · declared (LTO=$LTO_MODE): $sym differs from stock"
    continue
  fi
  if printf '%s\n' "$sym" | grep -qE "$ZRAM_ALLOW_RE"; then
    echo "  · declared (zram=zstd): $sym differs from stock"
    continue
  fi
  echo "  ✗ NOT a protection symbol: $sym differs from stock"
  bad=1
done < "$TMP/diffsyms"

if [ "$zrambad" -ne 0 ]; then
  echo ""
  echo "FAIL: the built config does not carry the declared zram default (zstd)."
  echo "      gki_defconfig sets CONFIG_ZRAM_DEF_COMP_ZSTD=y; if the config still says lzo-rle the"
  echo "      defconfig edit never reached the build. See docs/DECISIONS.md 2026-12-05."
  exit 1
fi

if [ "$ltobad" -ne 0 ]; then
  echo ""
  echo "FAIL: this config does not implement the LTO mode it was asked for ('$LTO_MODE')."
  echo "      Requested in scripts/build.sh via LTO_MODE / the workflow's lto input; applied by"
  echo "      Kleaf's --lto flag (kernel_config.bzl _config_lto). A mismatch means the flag never"
  echo "      reached the build, so the kernel is not the kernel that was requested."
  exit 1
fi

if [ "$onfail" -ne 0 ]; then
  echo ""
  echo "FAIL: a Samsung protection is still enabled in this config."
  echo "      The defconfig off-switch did not reach the final config (wrong config file, or a"
  echo "      fragment/fragment-select re-enabled it). Do not trust this kernel."
  exit 1
fi

if [ "$bad" -eq 0 ]; then
  echo "PASS: every difference from stock is an allowlisted protection symbol ($ndiff total)$(
    [ "$LTO_MODE" != none ] && echo ", plus the LTO symbols declared by --lto=$LTO_MODE")$(
    [ -n "${ZRAM_DEF:-}" ] && echo ", plus the 3 zram symbols of the declared default compressor ($ZRAM_DEF)")."
  exit 0
fi

if [ "$MODE" = "strict" ]; then
  echo ""
  echo "FAIL: the built/running kernel differs from stock in a NON-protection symbol."
  echo "      Baseline and tree are both kernel $BASELINE_KVER, so this is ours, not Samsung's:"
  echo "      we are supposed to change only the protections. Investigate before trusting this"
  echo "      kernel — a driver may have been dropped by a Kconfig ripple."
  echo "      If intentional, extend ALLOW_RE and record why in docs/DECISIONS.md."
  exit 1
fi

echo ""
echo "REVIEW (not a failure): the baseline is from kernel $BASELINE_KVER, this tree is"
echo "      ${TKVER:-unknown}. Non-protection differences above cannot be attributed to us versus"
echo "      Samsung's own source moving — the vendor changes its defconfig between drops and LTS"
echo "      backports add symbols (see docs/FACTS.md §0.1 and docs/DECISIONS.md)."
echo "      The protections are all off, which is the part this gate exists to guarantee."
echo "      To restore STRICT: take the stock config of firmware matching this source — from the"
echo "      firmware's own boot.img (extract-ikconfig) or /proc/config.gz on a stock device — commit"
echo "      it under docs/baseline/, and set BASELINE_KVER accordingly."
exit 0
