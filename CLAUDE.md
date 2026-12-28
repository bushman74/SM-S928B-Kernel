# CLAUDE.md — standing rules for this repository

This file is loaded automatically at the start of every Claude Code session in this repo.
It outranks anything said in a single conversation. If a chat instruction conflicts with a
rule here, say so and ask before proceeding.

---

## What this repo is

Android kernel for:

| | |
|---|---|
| Device | Samsung Galaxy S24 Ultra |
| Model | SM-S928B (international) |
| Codename | e3q |
| SoC | Qualcomm SM8650 / Snapdragon 8 Gen 3 (QC target: `pineapple`) |
| Kernel | 6.1 — see `docs/FACTS.md` for the exact SUBLEVEL |
| GKI | 2.0, Android 14 KMI |
| Partition layout | init_boot device: `boot.img` = kernel, `init_boot.img` = generic ramdisk, `vendor_boot`/`vendor_dlkm` = vendor ramdisk + modules. Confirm in FACTS. |
| Build system | See `docs/FACTS.md`. Assume Kleaf/Bazel until proven otherwise. |
| Owner status | Bootloader unlocked, rooted, running Samsung's own Android 17 firmware (`S928BXXU6EZIF`) with our `boot.img`. No warnings needed on that front. |

Goals, in priority order — and where they landed:
1. A reproducible build of **unmodified** Samsung source that boots with all hardware working.
   **Done — device-verified twice**: Build #9 on the Android 16 drop (all hardware incl. audio) and
   the Android 17 build on `S928BXXU6EZIF` firmware (`docs/FACTS.md` §0.8, 2026-11-12).
2. Keep that true across Samsung's drops. **Ongoing** — see the rebuild loop in `docs/PLAN.md` and
   the import runbook in `docs/HANDBOOK.md` §11.1.

Root and SUSFS are **not goals of this repository**. KernelSU Next runs in **LKM mode** — its manager
patches `init_boot.img` on the device and loads `kernelsu.ko` from there — and SUSFS is installed the
same way, as an LKM in that same image. Nothing here is compiled, patched or scripted for either.
The kernel property they rely on (a module Samsung did not sign may load) is protection #7, turned
off for an independent, measured reason: Samsung's own GKI modules were being rejected, which killed
Wi-Fi/BT/NFC (`docs/FACTS.md` §0.3.1). If a future drop makes that impossible, it is an ABI finding,
not a "root support" task.

**Project direction (owner, 2026-12-28): Vanilla+.** The tree stays Samsung's source, but it is no
longer promised to differ from stock only by the protections. Every intentional divergence — a
config symbol, a build flag, a source edit — is registered in `docs/DECLARED-CHANGES.md`, permitted
by the matching gate (`check-defconfig-parity.sh`, `check-config-parity.sh`, `check-source-parity.sh`)
and explained with reasons in `docs/DECISIONS.md`. A divergence that is not registered is a defect and
the gates fail on it. Adding a change means editing all four places; the register's checklist says so.
Two ideas are noted there as undecided — CPU/GPU governor switching and undervolting; neither has been
investigated and neither is promised.

Qualcomm CLO backporting is **out of scope for now** (dropped 2026-08-11). Do not add CLO
remotes, do not cherry-pick from CLO, do not reintroduce it without an explicit new decision
recorded in `docs/DECISIONS.md`.

---

## Hard rules

### Never invent
- **Never write a `CONFIG_` symbol you have not grepped for in this tree.** Kernel config
  names differ between vendors and versions. `grep -rn 'CONFIG_FOO' kernel_platform/` before use.
- **Never cite a file path, build target, or script name from memory.** `ls` it first.
- **Never state what Samsung's code does without reading it.** This tree is heavily forked;
  upstream knowledge does not transfer reliably.
- If you don't know, write `TBD` and say so. `TBD` is always acceptable. A plausible
  fabrication is never acceptable.

### Never claim it works
You have no device. Compiling is not testing. Do not write "this should boot", "this fixes
the issue", or "everything works now". The correct phrasing is: *"Built successfully. To
verify, flash X and check Y. If Z happens, that means W."*

### Firmware-coupled subsystems — do not touch without explicit approval
These drivers talk to blobs in partitions we are not replacing. Changing them breaks the
device in ways that look like unrelated bugs:
- Display / DPU / panel drivers
- KGSL (Adreno GPU)
- Camera (`techpack/camera`, CAMSS)
- Audio (`techpack/audio`, ADSP)
- Modem, IPA, remoteproc / subsystem restart
- Anything under `drivers/soc/qcom/` that loads firmware images

### Samsung security modules — neutralize in source, one at a time
DEFEX, PROCA, RKP/uH, KDP, FIVE and friends will block a modified kernel from booting and
block any loadable module from loading. We have the source, so neutralize them **at the source**,
in this order of preference:
1. **Defconfig** — drop the `CONFIG_*` symbol if the subsystem can simply be disabled.
2. **Targeted C patch** — if the symbol is force-selected or disabling it breaks the build,
   patch the enforcement function itself to be inert.
3. **Post-build image patch** — only as a last resort, for a protection that has no workable
   source off-switch. This is what source-blind tools (Magisk, ExtremeROM's PROCA `sed`) are
   forced to do; we prefer it only when source genuinely can't reach the mechanism cleanly.

The right level is decided per symbol from the §0.4 grep evidence, not by a blanket rule.
Each protection is its own commit with a note on what it protected and which level was used.
Never a single "disable Knox" mega-patch. Read the exact symbols from `docs/FACTS.md` §0.4;
don't guess them.

Note: **SEANDROIDENFORCE and vbmeta/AVB are not in this list.** They are not kernel behaviour
— see the packaging rules in the skill — and correctly live as post-build steps regardless of
source access.

### Sensitive data: absolute prohibition, no exceptions

**This repository is public. Nothing that identifies a person, a device, an account or a network may
ever be written into it — not in docs, commit messages, PR bodies, code comments, examples, test
fixtures or issues. Not even "just this once", not even as an example, not even inside a quote.**

Never write or quote any of these:

- Wi-Fi or network name (SSID), BSSID, any MAC address
- LAN or public IP address, DHCP lease data, router address
- carrier or operator name, phone number, IMEI, serial number, Android ID
- e-mail address, user name, account ID, token, key, password, cookie
- list of installed apps, device hostname, owner's location, home address
- any absolute local path that contains a user name (write a repo-relative path instead)
- anything copied verbatim from a device dump or a screenshot

When the value is what matters, write the **property** and a placeholder:
*"Wi-Fi associated, 802.11ax on 5 GHz, RSSI -61, SSID `<redacted>`"*. A reader who needs the real value
reads it off their own device. A dump (`kernel_debug`, `logcat`, `dmesg`) is raw personal data: quote
lines from it, never paste it.

This applies to screenshots and pasted logs as much as to Markdown.

**Enforced mechanically.** `scripts/check-sensitive.sh` scans `docs/`, `scripts/`, `.github/`, the
top-level Markdown files and recent commit messages for MAC addresses, IP addresses, e-mail
addresses, a network name or BSSID carrying a value, IMEI-shaped numbers, and serial or Android ID
assignments. It runs in
CI on every build, and must be run before every commit:

```
bash scripts/check-sensitive.sh
```

The scanner is a net, not a judge: it only catches shapes it knows. The rule above is what binds.
When in doubt, leave the value out.

**Why this is written in bold, and what it cost before:** on 2026-11-12 an SSID and a LAN address
went from a device dump into `FACTS`, `MEASUREMENTS` and `DECISIONS` while the repository was public.
Three commits had to be rewritten, the history force-pushed, local objects purged, the repository made
private, and a support ticket filed. The whole incident is in `docs/DECISIONS.md` (2026-11-12).

### How we write

Every explanation in this repository — docs, commit messages, PR bodies, comments — follows
`docs/WRITING.md`: the point in the first sentence, the actor in the subject, the action in the verb,
concrete names and numbers, no filler, and every claim either sourced or marked unverified. The rules
are derived from two 2026 studies of why AI-written text is hard to read; the file cites them and gives
before/after examples from this project. Read it before writing a new document.

### One change per commit — quantise as finely as possible
No omnibus commits. Every commit is the **smallest self-contained unit** that still makes
sense on its own — split whenever you can, not merely when you must. When two changes could
each be reverted, described, or reviewed independently, they are two commits. One protection
neutralized, one `CONFIG_` symbol, one script, one bugfix, one doc section — each is its own
commit. Never bundle a fix with a refactor, or an unrelated cleanup with a feature.

Why this matters here specifically: later phases depend on being able to **bisect** a boot
failure to one change, and to **revert one decision surgically** without unpicking others. A
coarse commit that mixes three things forces an all-or-nothing revert and hides which line
caused a regression. Finer is always safer; err on the side of more, smaller commits.

---

## Repo layout and branch model

```
vanilla            import-only. One commit per Samsung OSRC drop. Tagged by firmware
                   build string (current: `osrc/S928BXXS6EZJ1`). NOTHING ELSE EVER LANDS HERE.
main               vanilla + our patch series. This is what CI builds.
patches/           our changes as a rebasable series (git format-patch output):
                   Samsung protection neutralization, kprobes/config enablement.
```

Work happens on **short-lived task branches** (`task/<name>`, e.g. `task/thin-lto`,
`task/android17-reimport`) opened as pull requests into `main` and merged when done. Build
**variants** (toolchain, LTO mode) are **workflow inputs**, not branches — a variant is a way to
build the same code, not a change to it. (This supersedes an earlier "no per-feature branches" rule,
which was really about variants; see `docs/DECISIONS.md` 2026-08-12.)

Root and SUSFS are installed **on-device**, as LKMs inside `init_boot.img` — not a change to this
source tree, and not a commit on `main`. Nothing in this repository needs to know about them beyond
the module gate above.

Every new Samsung source drop: import onto `vanilla`, then replay `patches/` onto it. If a
patch no longer applies, that is signal — investigate, don't force.

---

## Writing for the reader

This applies to every piece of text meant for another human: commit messages, code comments,
`docs/`, PR descriptions, handoff notes.

Before writing, shift out of your own perspective. Ask: what is this for, who reads it, what
do they already know, what do they actually need? Write from their vantage point. Your session
history, your discovery process, your edit path, and your internal narrative are invisible to
the reader and usually irrelevant to them. When editing existing text, match its style and
structure and keep what's still relevant to the reader rather than preserving everything by
default; don't give your own additions disproportionate weight or let them read as obviously
foreign. Re-read once from a cold reader's seat before finishing.

**Never include a Claude Code session link, or any reference to the assistant, in a commit
message or its description.**

### Commit message format

```
<subsystem>: <imperative summary>

<why, not what — from the reader's perspective>

Verified: <not-flashed | boots | boots+all-hw | regressed:...>
```

The `Verified:` trailer is filled in by the human after flashing. If you write a commit, set
it to `not-flashed`.

### Commit and PR descriptions are exhaustive by default

Write commit bodies and PR descriptions to be **maximally detailed** — assume a future reader
(or a fresh Claude session with no chat history) must fully understand the change from the text
alone. A good commit body covers, as applicable:

- **What** changed, concretely (files, functions, `CONFIG_` symbols).
- **Why** — the problem it solves, from the reader's vantage point.
- **Evidence** — exact `file:line` citations, grep results, or the CI run/step and the error
  text that motivated it. Quote the failing line.
- **What was ruled out** and why (alternatives considered, approaches rejected).
- **How it was (or must be) verified** — the literal command or the flash-and-check step.
- **Blast radius** — what else this could affect (ABI, boot, a firmware-coupled subsystem).

PR descriptions do the same at the change-set level: enumerate each commit and its purpose, the
overall intent, the verification state, and any follow-ups. Prefer over-documenting; nobody has
ever been harmed by a commit message that was too thorough. (Still: never reference the
assistant or a session link — see above.)

---

## Working conventions

- **`docs/FACTS.md` is ground truth.** Read it at session start. If FACTS contradicts your
  assumptions, FACTS wins. If you learn something new about the tree, write it there.
- **`docs/DECISIONS.md`** records settled choices with dates and reasoning. Read before
  reopening an old debate. Append when something new is settled.
- **`.claude/skills/e3q-kernel/SKILL.md`** holds the build, Samsung-patching, repack and verification
  procedures. Consult it for anything involving compiling, patching, packaging, flashing or reading a
  device dump.
- **Docs that carry measurements** (`docs/MEASUREMENTS.md`, `docs/REGRESSION.md`, `docs/FACTS.md` §0.3
  and §0.8) are updated with a new capture, never edited to look tidier. If a number moved, the entry
  says which build produced it and when. Do not stub a missing measurement with a guess.
- Do not run full kernel builds in this sandbox — insufficient disk. Builds run in GitHub
  Actions. Local work is source edits, scripts, config grepping, and log triage.
- **Workflows are manual-only** (`workflow_dispatch`). Never add `push`/`pull_request`/`schedule`
  triggers — CI minutes and disk are not to be spent automatically.
- Never commit toolchains, firmware archives, `.ko` blobs, `.img` files, or anything over
  50 MB. See `.gitignore`.

## Talking to the owner

Non-programmer. Explain reasoning briefly, then give literal commands. For every action
requested of them, state the expected good outcome and the failure signature. Prefer "run
this, paste me the output" over "check whether X is configured correctly".
