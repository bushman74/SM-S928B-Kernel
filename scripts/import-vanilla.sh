#!/usr/bin/env bash
#
# Import a new Samsung OSRC kernel source drop onto the pristine `vanilla` branch.
#
# The `vanilla` branch is import-only (see CLAUDE.md and docs/DECISIONS.md 2026-08-12): it
# holds ONLY unmodified Samsung source, one commit per firmware drop, tagged osrc/<build>.
# This script encodes exactly how a drop is parsed and committed there, so re-importing is
# mechanical and reproducible rather than a hand process.
#
# Samsung ships a drop in one of two shapes. Both are handled:
#
#   1. One archive whose name carries the build string:
#        SM-S928B_16_Opensource_S928BXXU5DZDP.zip
#   2. A base archive with no build string, plus a small overlay archive that must be
#      unpacked over it (the Android 17 drop, S928BXXS6EZJ1):
#        SM-S928B_17_Opensource.zip  +  SM-S928B_17_Opensource_S928BXXS6EZJ1.zip
#      where README_Kernel.txt says "Download and unzip the kernel source of S928BXXU6EZIF.
#      Unzip and update the kernel source of S928BXXS6EZJ1."
#
# Shape 2 produces TWO commits — base, then overlay — so each archive stays auditable on its
# own and the base commit is reproducible from the base zip alone. The tag osrc/<BUILD> goes
# on the drop's tip; a base-only tag is also written when the base archive has its own build
# string. This mirrors what was done by hand for S928BXXS6EZJ1, so the history of that drop
# can be reproduced byte-for-byte.
#
# What it does:
#   1. Verifies the archive(s), derives the build string, records the SHA256(s).
#   2. Extracts Kernel.tar.gz to a scratch dir OUTSIDE the repo.
#   3. Strips the bits we never commit (the GCC prebuilt + dangling build-machine bazel
#      symlinks) — matching what lives on `vanilla` today.
#   4. Builds the new `vanilla` commit(s) in an ISOLATED git worktree (your working checkout
#      is never touched), then points `vanilla` + the osrc/<build> tag(s) at the tip.
#   5. Prints the replay-onto-main steps; it does NOT push and does NOT modify the branch you
#      build from.
#
# Usage:
#   scripts/import-vanilla.sh <base-or-single.zip> [overlay.zip]
#
# After it runs, review and push:
#   git log --stat vanilla -2
#   git push --progress --force-with-lease origin vanilla && git push origin --tags
# (`--force-with-lease` because each drop REPLACES the previous tip: vanilla is a chain of
#  pristine drops, not a branch of them. Tag the displaced tip first so nothing is orphaned —
#  see docs/HANDBOOK.md §11.1.)
#
# NOTE for Windows checkouts: the tree contains drivers/gpu/drm/nouveau/nvkm/subdev/i2c/aux.c,
# a reserved MS-DOS device name, so a git worktree of the full tree cannot be created there at
# all (git fails with "invalid path"). Run this on Linux, or import with `git fast-import`
# from the tarball as docs/HANDBOOK.md §11.1 describes.

set -euo pipefail

BASE_ZIP_ARG="${1:-}"
OVL_ZIP_ARG="${2:-}"
[[ -n "$BASE_ZIP_ARG" && -f "$BASE_ZIP_ARG" ]] || {
  echo "usage: scripts/import-vanilla.sh <base-or-single.zip> [overlay.zip]" >&2; exit 1; }
BASE_ZIP="$(readlink -f "$BASE_ZIP_ARG")"
BASE_ARCHIVE="$(basename "$BASE_ZIP" .zip)"
OVL_ZIP=""
[[ -n "$OVL_ZIP_ARG" ]] && OVL_ZIP="$(readlink -f "$OVL_ZIP_ARG")"

REPO="$(git -C "$(dirname "$0")/.." rev-parse --show-toplevel)"
cd "$REPO"

# Build string from a Samsung archive name: ..._Opensource_<BUILD>.zip -> <BUILD>.
# Empty when the name carries none (e.g. SM-S928B_17_Opensource.zip).
_build_of() {
  local name base out
  name="$(basename "$1" .zip)"
  base="${name#*_Opensource_}"
  # stripping the prefix left the name unchanged -> there was no _Opensource_<BUILD> suffix
  [[ "$base" != "$name" && "$base" =~ ^[A-Z0-9]+$ ]] && out="$base" || out=""
  printf '%s' "$out"
}

BASE_BUILD="$(_build_of "$BASE_ZIP")"
OVL_BUILD=""
[[ -n "$OVL_ZIP" ]] && OVL_BUILD="$(_build_of "$OVL_ZIP")"
DROP_BUILD="${OVL_BUILD:-$BASE_BUILD}"
[[ -n "$DROP_BUILD" ]] || {
  echo "ERROR: neither archive name carries a build string." >&2
  echo "       Expected ..._Opensource_<BUILD>.zip. Rename or pass the overlay instead:" >&2
  echo "       $(basename "$BASE_ZIP") has none; $( [[ -n "$OVL_ZIP" ]] && basename "$OVL_ZIP" || echo 'no overlay given')." >&2
  exit 1; }

echo "==> Base archive: $(basename "$BASE_ZIP")  sha256=$(sha256sum "$BASE_ZIP" | awk '{print $1}')"
[[ -n "$OVL_ZIP" ]] && echo "==> Overlay:      $(basename "$OVL_ZIP")  sha256=$(sha256sum "$OVL_ZIP" | awk '{print $1}')"
echo "==> Drop build string: $DROP_BUILD  (base: ${BASE_BUILD:-unnamed})"

SCRATCH="$(mktemp -d)"
IMPORT_BRANCH=""
cleanup() {
  git worktree remove --force "$SCRATCH/wt" 2>/dev/null || true
  # The temp orphan branch lives in the shared ref namespace, so it must be deleted or the
  # NEXT import dies with "a branch named ... already exists".
  [[ -n "$IMPORT_BRANCH" ]] && git branch -D "$IMPORT_BRANCH" >/dev/null 2>&1 || true
  rm -rf "$SCRATCH"
}
trap cleanup EXIT

echo "==> Extracting outside the repo ($SCRATCH)"
unzip -q "$BASE_ZIP" -d "$SCRATCH"
[[ -f "$SCRATCH/Kernel.tar.gz" ]] || { echo "ERROR: no Kernel.tar.gz inside $(basename "$BASE_ZIP") (unexpected drop layout)." >&2; exit 1; }
mkdir -p "$SCRATCH/k"
tar -xzf "$SCRATCH/Kernel.tar.gz" -C "$SCRATCH/k"
SRC="$SCRATCH/k"
for p in kernel_platform vendor build_kernel_GKI.sh; do
  [[ -e "$SRC/$p" ]] || { echo "ERROR: '$p' missing from the drop (unexpected layout)." >&2; exit 1; }
done

echo "==> Stripping non-committable bits (GCC prebuilt, dangling bazel-* symlinks)"
rm -rf "$SRC/kernel_platform/gcc"
find "$SRC/kernel_platform" -maxdepth 1 -type l -name 'bazel-*' -delete

OVLROOT=""
if [[ -n "$OVL_ZIP" ]]; then
  echo "==> Extracting overlay"
  mkdir -p "$SCRATCH/o"
  unzip -q "$OVL_ZIP" -d "$SCRATCH/o"
  # The overlay wraps its payload in one or more directories (e.g. <BUILD>/Kernel/). Locate
  # the directory that actually holds kernel_platform, whatever the wrapping is.
  _kp="$(find "$SCRATCH/o" -maxdepth 4 -type d -name kernel_platform | head -1)"
  [[ -n "$_kp" ]] || { echo "ERROR: overlay has no kernel_platform/ tree (unexpected layout)." >&2; exit 1; }
  OVLROOT="$(dirname "$_kp")"
  echo "    overlay root: ${OVLROOT#"$SCRATCH"/o/}"
fi

echo "==> Building the new 'vanilla' commit in an isolated worktree"
WT="$SCRATCH/wt"
IMPORT_BRANCH="_import_$$"
git worktree add -q --detach "$WT"
(
  cd "$WT"
  git checkout -q --orphan "$IMPORT_BRANCH"
  git reset -q
  find . -mindepth 1 -maxdepth 1 ! -name '.git' -exec rm -rf {} +
  cp -a "$SRC/kernel_platform" "$SRC/vendor" "$SRC/build_kernel_GKI.sh" .
  git add kernel_platform vendor build_kernel_GKI.sh
  git commit -q -F - <<EOF
vanilla: import Samsung OSRC ${BASE_BUILD:-$BASE_ARCHIVE} (pristine kernel source)

Pristine, unmodified Samsung Open Source Release Center drop. Import-only per the
CLAUDE.md branch model; excludes the GCC prebuilt and dangling bazel symlinks.

$( [[ -n "$OVL_ZIP" ]] && printf 'Base archive of the %s drop; %s is applied as the commit that follows this one.\n\n' "$DROP_BUILD" "$(basename "$OVL_ZIP")" )
Archive: $(basename "$BASE_ZIP")
Archive SHA256: $(sha256sum "$BASE_ZIP" | awk '{print $1}')

Verified: not-flashed
EOF
  git rev-parse HEAD > "$SCRATCH/base.commit"
  if [[ -n "$OVL_ZIP" ]]; then
    for p in kernel_platform vendor build_kernel_GKI.sh; do
      [[ -e "$OVLROOT/$p" ]] && cp -a "$OVLROOT/$p/." "$WT/$p/" 2>/dev/null || true
    done
    git add -A kernel_platform vendor build_kernel_GKI.sh
    if git diff --cached --quiet; then
      echo "    NOTE: overlay changed nothing the base did not already contain." >&2
      git rev-parse HEAD > "$SCRATCH/drop.commit"
    else
      _n="$(git diff --cached --numstat | wc -l)"
      git commit -q -F - <<EOF
vanilla: apply Samsung ${DROP_BUILD} source update (${_n} file(s))

Part two of the ${DROP_BUILD} drop: the ${BASE_BUILD:-base} archive is the commit below,
and this overlay has to be unpacked over it — see README_Kernel.txt in the drop.

Applying it as its own commit keeps each archive auditable on its own and leaves the base
commit reproducible from the base zip alone.

Overlay: $(basename "$OVL_ZIP")
Overlay SHA256: $(sha256sum "$OVL_ZIP" | awk '{print $1}')

Verified: not-flashed
EOF
      git rev-parse HEAD > "$SCRATCH/drop.commit"
    fi
  else
    git rev-parse HEAD > "$SCRATCH/drop.commit"
  fi
)
NEW="$(cat "$SCRATCH/drop.commit")"
BASE_COMMIT="$(cat "$SCRATCH/base.commit")"
git branch -f vanilla "$NEW"
[[ -n "$BASE_BUILD" && -n "$OVL_ZIP" ]] && { git tag -f -a "osrc/${BASE_BUILD}" "$BASE_COMMIT" -m "Samsung OSRC drop ${BASE_BUILD} (base archive $(basename "$BASE_ZIP")) — pristine import, before the ${DROP_BUILD} overlay"; }
git tag -f -a "osrc/${DROP_BUILD}" "$NEW" -m "Samsung OSRC drop ${DROP_BUILD} — pristine vanilla tree"

echo
echo "==> Done. 'vanilla' now points at $NEW ($(git rev-list --count "$NEW") commit(s) in this import)."
echo "    Files on vanilla: $(git ls-tree -r --name-only "$NEW" | wc -l)"
echo
echo "NEXT (not automated — replaying our work is deliberate, per CLAUDE.md):"
echo "  1. Diff against the previous drop:  git diff <prev-osrc-tag> osrc/${DROP_BUILD} -- kernel_platform vendor"
echo "  2. Re-apply our protection series onto the new base (one commit per protection), e.g."
echo "     git cherry-pick <our 5 defconfig commits>, or edit gki_defconfig by hand per docs/FACTS.md §0.4."
echo "  3. Re-read docs/FACTS.md against the new tree (version, line numbers, archive hashes)."
echo "  4. If any of our patches no longer apply, that is SIGNAL — investigate, don't force."
echo "  5. Push when satisfied:  git push --force-with-lease origin vanilla && git push origin --tags"
