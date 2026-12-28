#!/usr/bin/env bash
#
# check-sensitive.sh — fail if our own files or recent commit messages contain something that looks
# like a personal, device, or network identifier.
#
# The rule is absolute and lives in CLAUDE.md ("Sensitive data: absolute prohibition"). This script is
# only the mechanical net under it: it recognises shapes, never intent, and it deliberately prints
# category names instead of the matched value so that running it in CI cannot leak what it found.
#
# Scope: files under docs/, scripts/, tools/, .github/ and the top-level Markdown files (the vendor
# kernel tree is not ours to rewrite and is full of documentation that mentions addresses on purpose),
# plus the last N commit messages (N = SENSITIVE_LOG_COUNT, default 200, or SENSITIVE_RANGE if set).
#
# Usage:  bash scripts/check-sensitive.sh      # exit 0 = clean, 1 = something matched
set -uo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "ERROR: not inside a git repository" >&2; exit 2; }
cd "$ROOT" || exit 2

# Pick an interpreter that actually runs: on Windows the "python3" alias in WindowsApps is a stub that
# exits 49, so presence on PATH is not enough.
PY=""
for cand in python3 python; do
  if command -v "$cand" >/dev/null 2>&1 && [ "$("$cand" -c 'print(1)' 2>/dev/null)" = "1" ]; then
    PY="$cand"; break
  fi
done
if [ -z "$PY" ]; then echo "ERROR: no working python3/python for the scanner" >&2; exit 2; fi

"$PY" - "$ROOT" <<'PYPY'
import os, re, subprocess, sys

root = sys.argv[1]
os.chdir(root)

# --- what is ours ----------------------------------------------------------------
OUR_FILES = ["CLAUDE.md", "SKILL.md", "README.md", "PLAN.md", "DECISIONS.md", "HANDBOOK.md",
             "FACTS.md", "MEASUREMENTS.md", "REGRESSION.md"]
OUR_DIRS = ["docs", "scripts", "tools", ".github"]

# --- what we must never see ------------------------------------------------------
PATTERNS = [
    ("mac",     re.compile(r"(?i)\b(?:[0-9a-f]{2}:){5}[0-9a-f]{2}\b")),
    ("ipv4",    re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")),
    ("email",   re.compile(r"\b[\w.+-]+@[\w-]+\.[A-Za-z]{2,}\b")),
    ("ssid",    re.compile(r"(?i)\bb?ssid\s*[=:]\s*\S")),
    ("id",      re.compile(r"(?i)\b(?:imei|serial(?:no|number)?|android_id)\s*[=:]\s*[A-Za-z0-9._-]{5,}")),
    ("digits15", re.compile(r"(?<!\d)\d{15}(?!\d)")),
]

# --- known-benign shapes we write on purpose -------------------------------------
ALLOW = [
    re.compile(r"^(?:0|127)\.0\.0\.(?:0|1)$"),              # loopback / unspecified
    re.compile(r"^255\."),                                   # broadcast / masks
    re.compile(r"^(?:192\.0\.2|198\.51\.100|203\.0\.113)\."),  # RFC 5737 documentation ranges
    re.compile(r"^[^@]+@(?:users\.)?noreply\.?@?github\.com$"),  # not used, kept only to be explicit
]
ALLOW_SUBSTR = [
    "noreply@anthropic.com", "users.noreply.github.com", "@anthropic.com",
    "github-actions[bot]", "actions@github.com",
]
# False positives: a four-part dotted number that is really a version string will match; accepted.
SKIP_LINES = re.compile(r"check-sensitive\.sh|check_sensitive")  # the scanner's own patterns

def allowed(text, cat):
    t = text.strip()
    if any(s in t for s in ALLOW_SUBSTR):
        return True
    # systemd unit names look like addresses (getty@tty1.service) but identify nothing personal
    if cat == "email" and re.search(r"\.(service|target|socket|timer)$", t):
        return True
    for rx in ALLOW:
        if rx.match(t):
            return True
    return False

cache = {}

def blobs():
    for top in OUR_FILES:
        if os.path.isfile(top):
            yield top
    for d in OUR_DIRS:
        if not os.path.isdir(d):
            continue
        for dp, dn, fns in os.walk(d):
            dn[:] = [x for x in dn if x not in (".git", "node_modules", "__pycache__")]
            for fn in fns:
                p = os.path.join(dp, fn)
                if os.path.isfile(p):
                    yield p.replace(os.sep, "/")

hits = []

def scan(text, where, cat_allow_path=False):
    for i, line in enumerate(text.splitlines(), 1):
        if SKIP_LINES.search(line):
            continue
        for cat, rx in PATTERNS:
            for m in rx.finditer(line):
                if allowed(m.group(0), cat):
                    continue
                hits.append(f"{where}:{i}: [{cat}]")

for p in blobs():
    if p.endswith("check-sensitive.sh"):
        continue
    try:
        if os.path.getsize(p) > 2_000_000:
            continue
        with open(p, "rb") as fh:
            raw = fh.read()
        if b"\0" in raw[:4096]:
            continue
        scan(raw.decode("utf-8", "replace"), p)
    except OSError:
        continue

# --- commit messages --------------------------------------------------------------
rng = os.environ.get("SENSITIVE_RANGE")
if not rng:
    n = os.environ.get("SENSITIVE_LOG_COUNT", "200")
    cmd = ["git", "log", f"-n{n}", "--format=@@@%H%x00%B"]
else:
    cmd = ["git", "log", rng, "--format=@@@%H%x00%B"]
try:
    out = subprocess.run(cmd, capture_output=True, text=True).stdout
except Exception:
    out = ""
for chunk in out.split("@@@")[1:]:
    sha, _, body = chunk.partition("\0")
    scan(body, f"commit {sha[:9]}", True)

# --- report -------------------------------------------------------------------------
if hits:
    print("SENSITIVE DATA MATCHES (values deliberately not printed):")
    for h in hits[:200]:
        print("  " + h)
    print(f"FAIL: {len(hits)} match(es). Remove the value, write <redacted>, and see CLAUDE.md "
          "'Sensitive data: absolute prohibition'.")
    sys.exit(1)
print("PASS: no sensitive identifier shapes in our files or recent commit messages.")
PYPY
