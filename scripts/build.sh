#!/usr/bin/env bash
#
# Compile the e3q (SM8650 / pineapple) GKI kernel with the fetched toolchain.
#
# This calls the Kleaf builder that Samsung's prepare_vendor.sh ultimately invokes
# (build_with_bazel.py -t pineapple gki --lto=...), deliberately skipping
# prepare_vendor's Android-tree integration (ABL, devicetree overlay, ANDROID_PRODUCT_OUT)
# that a bare CI runner does not have. It produces the GKI Image + vendor .ko modules in
# out/dist/; turning those into flashable images is scripts/package.sh.
#
# Env (set by .github/workflows/build.yml):
#   LTO_MODE   none|thin|full  (default none — stock e3q is built LTO_NONE; see docs/FACTS.md §0.5)
#   (KBUILD_BUILD_TIMESTAMP/USER/HOST are deliberately NOT relied on: Kleaf's hermetic make action
#    does not inherit them. The kernel's identity strings come from the tree and are gated below.)
#
# STATUS: first version. It cannot be run in the dev sandbox (no disk/time for a full
# Kleaf build); the CI run is its verification. If the dist layout differs from what is
# staged below, the run log shows the real paths and we adjust.

set -euo pipefail

ROOT="$PWD"
KP="$ROOT/kernel_platform"
CLANG_ID="r487747c"

[[ -d "$KP" ]] || { echo "ERROR: run from the repo root (no kernel_platform/)." >&2; exit 1; }
[[ -x "$KP/prebuilts/clang/host/linux-x86/clang-$CLANG_ID/bin/clang" ]] \
  || { echo "ERROR: clang prebuilt missing — run scripts/setup-toolchain.sh first." >&2; exit 1; }

LTO="${LTO_MODE:-none}"   # stock e3q builds LTO_NONE (FACTS §0.5); match it for ABI
# Optional: cap concurrent Bazel actions. Full LTO links are ~7 GB each, and Bazel happily runs the
# GKI and vendor links at the same time — on a 16 GB runner that is what killed run 47541677722
# (7.4 GB + 2.8 GB + 3.6 GB of JVM, 2 GB free). `--jobs=1` serialises them; the cost is wall time,
# which this project explicitly does not mind. Unknown flags reach Bazel because
# build_with_bazel.py parses with parse_known_args and forwards the rest.
JOBS_ARGS=()
[ -n "${BAZEL_JOBS:-}" ] && JOBS_ARGS+=("--jobs=${BAZEL_JOBS}")
OUT_DIR="$ROOT/out/kbuild"
DIST_DIR="$ROOT/out/dist"
mkdir -p "$OUT_DIR" "$DIST_DIR"

# --- Pre-flight: fail fast and clearly, before committing to a ~1 hour compile ---
echo "==> Pre-flight checks"
# Source integrity — is this the kernel we expect (guards a broken/partial checkout)?
_ver="$(sed -nE 's/^VERSION = //p; s/^PATCHLEVEL = //p; s/^SUBLEVEL = //p' "$KP/common/Makefile" | paste -sd. -)"
[[ "$_ver" == 6.1.* ]] || { echo "ERROR: unexpected kernel version '$_ver' in common/Makefile (want 6.1.x)." >&2; exit 1; }
# The hermetic-tools sysroot symlink must resolve — this is CI run #1's failure class,
# caught here in a millisecond instead of minutes into bazel analysis.
[[ -e "$KP/build/kernel/build-tools/sysroot" ]] \
  || { echo "ERROR: build/kernel/build-tools/sysroot does not resolve — prebuilts incomplete; run scripts/setup-toolchain.sh." >&2; exit 1; }
# Disk guard — a cold Kleaf build needs tens of GB; fail now, not mid-link with 'No space left'.
_avail_gb="$(df -BG --output=avail "$ROOT" 2>/dev/null | tail -1 | tr -dc '0-9')"
[[ -z "$_avail_gb" || "$_avail_gb" -ge 25 ]] \
  || { echo "ERROR: only ${_avail_gb} GB free on $ROOT; a Kleaf build needs ~25+ GB. Free disk first." >&2; exit 1; }
echo "    kernel=$_ver  sysroot=ok  free=${_avail_gb:-?}GB  LTO=$LTO  jobs=${BAZEL_JOBS:-default}"

echo "==> Building pineapple/gki  (LTO=$LTO)"
cd "$KP"
# --skip abl: don't build the bootloader (ABL) dist target — it's firmware-coupled and we
# don't repack it. This matches Samsung's own prepare_vendor.sh invocation.
./build_with_bazel.py -t pineapple gki --skip abl --lto="$LTO" --out_dir "$OUT_DIR" \
  "${JOBS_ARGS[@]}" \
  2>&1 | tee "$ROOT/out/build.log"

SRC="$OUT_DIR/dist"
if [[ ! -d "$SRC" ]]; then
  echo "ERROR: expected dist dir at $SRC. Actual Image/.ko locations:" >&2
  find "$OUT_DIR" -maxdepth 4 \( -name Image -o -name '*.ko' \) 2>/dev/null | head -20 >&2
  exit 1
fi

echo "==> Staging bootable artifacts into $DIST_DIR (skipping vmlinux/debug)"
# init_boot.img is intentionally NOT staged: the Kleaf build does not emit one. The generic ramdisk
# it would wrap is a prebuilt Samsung does not ship — get_gki_ramdisk_prebuilt_binary() returns None
# (msm-kernel/msm_kernel_extensions.bzl), so there is nothing to build init_boot from. Root lives
# there: a manager patches init_boot on-device and loads its module from that ramdisk — not the
# compiler's job. Do not re-add init_boot.img here expecting a build output.
while IFS= read -r pat; do
  find "$SRC" -maxdepth 2 -name "$pat" -exec cp -a {} "$DIST_DIR/" \; 2>/dev/null || true
done <<'PATS'
Image
Image.lz4
Image.gz
*.ko
modules.load
modules.dep
modules.alias
system_dlkm*
vendor_dlkm*
*.dtb
dtb.img
dtbo.img
boot.img
vendor_boot.img
PATS

echo "==> Staged into $DIST_DIR:"
ls -la "$DIST_DIR"

# --- Post-build sanity: a green bazel exit is not proof the artifacts are usable ---
_img="$(ls "$DIST_DIR"/Image* 2>/dev/null | head -1 || true)"
_nmods="$(find "$DIST_DIR" -maxdepth 1 -name '*.ko' | wc -l)"
echo "==> Result: Image=${_img:-NONE}  modules=$_nmods"
[[ -n "$_img" ]] || { echo "ERROR: no kernel Image staged — the build produced no Image." >&2; exit 1; }
[[ -s "$_img" ]] || { echo "ERROR: staged Image is zero bytes." >&2; exit 1; }

# --- Release-string parity: `uname -r` must read like the firmware's own kernel. Samsung's values
#     live in the tree (scripts/sec_env.mk feeds SEC_LOCALVERSION in Samsung's own build); the kernel
#     tree is patched to fall back to them because this build does not run prepare_vendor.sh. Check
#     the result here as well, so a silent regression fails the job instead of shipping a kernel that
#     reports "6.1.162-android14-11---ab". Cosmetic only — nothing keys on the release token.
_sec_env_rel="kernel_platform/common/scripts/sec_env.mk"
_banner="$(grep -ao 'Linux version 6\.1\.[0-9]*-[^ ]*' "$_img" 2>/dev/null | head -1 || true)"
echo "==> Kernel banner: ${_banner:-<not found>}"

# Read the vendor's values from git, not from the working tree: build_with_bazel.py's
# prepare_sec_env_files() REWRITES scripts/sec_env.mk at the start of every build, filling it from
# build-environment variables we do not set — so the file on disk is empty of meaning by now.
# (That is also why the release string needed an inline fallback.) HEAD is what CI checked out.
_sec_env_git="$(git -C "$ROOT" show "HEAD:$_sec_env_rel" 2>/dev/null || true)"
if [[ -z "$_sec_env_git" ]]; then
  echo "ERROR: cannot read $_sec_env_rel from git (HEAD) — the release-string gate would be blind." >&2
  exit 1
fi
_cl="$(sed -n 's/^CL_SYNC:=//p' <<< "$_sec_env_git" | head -1)"
_bn="$(sed -n 's/^BUILD_NUMBER:=//p' <<< "$_sec_env_git" | head -1)"
_want_suffix="-${_cl}-ab${_bn}"
echo "    vendor values from git HEAD ($_sec_env_rel): CL_SYNC='${_cl}' BUILD_NUMBER='${_bn}'"
if [[ -z "$_cl" || -z "$_bn" ]]; then
  echo "ERROR: could not parse CL_SYNC/BUILD_NUMBER out of the committed $_sec_env_rel." >&2
  exit 1
fi
if [[ "$_banner" != *"$_want_suffix"* ]]; then
  echo "ERROR: the built kernel reports '${_banner}', which does not carry '${_want_suffix}'." >&2
  echo "       setlocalversion normalises the release suffix to the vendor's; check that the e3q" >&2
  echo "       hunk is still present in common/ and msm-kernel/scripts/setlocalversion and that its" >&2
  echo "       inline fallback matches the values above." >&2
  exit 1
fi
echo "    release string carries the vendor suffix '${_want_suffix}'"

# --- The second half of the identity: `uname -v`. Same reasoning as above — the value lives in
#     init/Makefile because Kleaf does not forward KBUILD_BUILD_TIMESTAMP into the make action, so
#     read the committed file through git and compare what the banner actually says.
_ts_mk_rel="kernel_platform/common/init/Makefile"
_want_ts="$(git -C "$ROOT" show "HEAD:$_ts_mk_rel" 2>/dev/null | sed -n 's/^build-timestamp = //p' | head -1)"
_banner_ts="$(grep -ao '#1 SMP PREEMPT [A-Z][a-z][a-z] [A-Z][a-z][a-z] [ 0-9][0-9] [0-9][0-9]:[0-9][0-9]:[0-9][0-9] UTC [0-9][0-9][0-9][0-9]' "$_img" 2>/dev/null | head -1 || true)"
echo "==> Kernel build stamp: ${_banner_ts:-<not found>}"
if [[ -z "$_want_ts" ]]; then
  echo "ERROR: cannot read build-timestamp-auto out of the committed $_ts_mk_rel — the gate would be blind." >&2
  exit 1
fi
if [[ "$_banner_ts" != *"$_want_ts"* ]]; then
  echo "ERROR: the built kernel reports '${_banner_ts}', which does not carry '${_want_ts}' (from" >&2
  echo "       $_ts_mk_rel). Check the e3q hunk in init/Makefile is still present." >&2
  exit 1
fi
echo "    build stamp carries the vendor time '${_want_ts}'"
if (( _nmods < 100 )); then
  echo "WARN: only $_nmods modules staged (pineapple gki normally builds ~300+). Possible partial build or config regression — check the log before trusting this artifact." >&2
fi

# --- Verify the Samsung protections we disable in source are actually OFF in the BUILT
#     kernel. This catches a defconfig edit that never reached the final config (e.g. the
#     wrong config file, or a fragment re-enabling it). Stock keeps CONFIG_IKCONFIG=y, so the
#     config is embedded in the Image and extractable. ---
_ikc="$KP/common/scripts/extract-ikconfig"
if [[ -f "$_ikc" ]]; then
  _builtcfg="$ROOT/out/built.config"
  if bash "$_ikc" "$_img" >"$_builtcfg" 2>/dev/null && [[ -s "$_builtcfg" ]]; then
    echo "==> Samsung protections in the BUILT kernel (expect all off):"
    _pfail=0
    for _s in UH RKP KDP SECURITY_DEFEX PROCA FIVE MODULE_SIG_PROTECT; do
      if grep -q "^CONFIG_${_s}=y" "$_builtcfg"; then
        echo "  STILL ON: CONFIG_${_s}=y" >&2; _pfail=1
      else
        echo "  off: CONFIG_${_s}"
      fi
    done
    (( _pfail == 0 )) || { echo "ERROR: a Samsung protection is still enabled in the built kernel — the defconfig disable did not take effect (wrong config file / a fragment re-enables it)." >&2; exit 1; }
    # --- Whole-config parity: beyond the protections being off, prove the BUILT kernel
    #     differs from stock ONLY by the allowlisted protection family — nothing else got
    #     dropped or flipped by a Kconfig ripple. This is the universal regression gate. ---
    echo "==> Whole-config parity vs stock baseline:"
    if ! LTO_MODE="$LTO" ZRAM_DEF=zstd bash "$ROOT/scripts/check-config-parity.sh" "$_builtcfg"; then
      echo "ERROR: built kernel diverges from stock outside the protection allowlist (see above)." >&2
      echo "       A non-protection CONFIG changed — do not trust this artifact until explained." >&2
      exit 1
    fi
  else
    echo "WARN: could not extract the config from the Image (IKCONFIG off?); skipping config verification." >&2
  fi
fi
