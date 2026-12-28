#!/usr/bin/env bash
#
# check-source-parity.sh — fail if the kernel tree differs from the vanilla import in any file that
# is not on the declared list.
#
# The defconfig and config gates watch config symbols. They cannot see a hand-edited driver, and
# "Vanilla+" means such edits are allowed only when they are declared in docs/DECLARED-CHANGES.md.
# This is the gate that sees them: it compares the whole kernel_platform tree (and the build wrapper)
# against the vanilla branch and fails on every changed file that is not listed below.
#
# Usage: scripts/check-source-parity.sh [BASE_REF]      # default: vanilla
#        CI: git fetch --no-tags --depth=1 origin vanilla && scripts/check-source-parity.sh FETCH_HEAD
set -euo pipefail

BASE_REF="${1:-vanilla}"
if ! git rev-parse --verify --quiet "${BASE_REF}^{commit}" >/dev/null; then
  echo "ERROR: baseline ref '$BASE_REF' not found. In CI fetch it first:" >&2
  echo "       git fetch --no-tags --depth=1 origin vanilla && $0 FETCH_HEAD" >&2
  exit 2
fi

# Files we are allowed to differ from vanilla in. Every entry needs a row in docs/DECLARED-CHANGES.md.
ALLOWED="build_kernel_GKI.sh
kernel_platform/common/scripts/Kbuild.include
kernel_platform/common/scripts/Makefile.modfinal
kernel_platform/common/scripts/Makefile.lib
kernel_platform/common/scripts/Makefile.build
kernel_platform/common/scripts/basic/fixdep.c
kernel_platform/common/scripts/basic/depcheck.c
kernel_platform/common/scripts/basic/Makefile
kernel_platform/common/scripts/kallsyms.c
kernel_platform/common/scripts/link-vmlinux.sh
kernel_platform/common/scripts/mod/modpost.c
kernel_platform/common/scripts/mod/modpost.h
kernel_platform/common/Makefile
kernel_platform/msm-kernel/scripts/Kbuild.include
kernel_platform/msm-kernel/scripts/Makefile.modfinal
kernel_platform/msm-kernel/scripts/Makefile.lib
kernel_platform/msm-kernel/scripts/Makefile.build
kernel_platform/msm-kernel/scripts/basic/fixdep.c
kernel_platform/msm-kernel/scripts/basic/depcheck.c
kernel_platform/msm-kernel/scripts/basic/Makefile
kernel_platform/msm-kernel/scripts/kallsyms.c
kernel_platform/msm-kernel/scripts/link-vmlinux.sh
kernel_platform/msm-kernel/scripts/mod/modpost.c
kernel_platform/msm-kernel/scripts/mod/modpost.h
kernel_platform/msm-kernel/Makefile
kernel_platform/common/arch/arm64/configs/gki_defconfig
kernel_platform/common/init/Makefile
kernel_platform/common/scripts/setlocalversion
kernel_platform/msm-kernel/init/Makefile
kernel_platform/msm-kernel/scripts/setlocalversion"

changed="$(git diff --name-only "$BASE_REF" HEAD -- kernel_platform build_kernel_GKI.sh | sort)"

bad=0
echo "Changed kernel files vs $BASE_REF:"
while IFS= read -r f; do
  [ -z "$f" ] && continue
  if printf '%s\n' "$ALLOWED" | grep -qxF "$f"; then
    echo "  declared: $f"
  else
    echo "  ✗ NOT DECLARED: $f"
    bad=1
  fi
done <<EOT
$changed
EOT

if [ "$bad" -ne 0 ]; then
  echo ""
  echo "FAIL: the kernel tree differs from vanilla in an undeclared file."
  echo "      Vanilla+ allows source edits only after they are registered: add a row to"
  echo "      docs/DECLARED-CHANGES.md, a DECISIONS entry, and the path to ALLOWED in $0."
  exit 1
fi
echo "PASS: every changed kernel file is declared in docs/DECLARED-CHANGES.md."
