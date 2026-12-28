# How we write here

This file governs every explanation in this project: `docs/`, commit messages, PR bodies, code
comments, issues, and anything said about a device dump. The audience is one person six months from
now and one model that has none of this conversation's context.

Two sources shape the rules below. Both are recent, and both measure the problem rather than guess:

* Zonder Labs, *"Why is AI Slop so Frustrating to Read?"* (2026-11-09), <https://zonderlabs.com/slop>
* Clark, Martin, and Mahowald, *"Why is AI-generated language so hard to understand?"*,
  arXiv:2610.29162 (2026-10-21), <https://arxiv.org/abs/2610.29162>

## What the sources found

Zonder Labs compares AI and human writing on clarity and names three faults that account for most of
the confusion:

1. **Hidden characters and actions.** The actor disappears from the subject and the action is turned
   into a noun. "A request for grapes was made upon the duck's arrival" instead of "The duck walked up
   and asked for grapes".
2. **Vague wording.** Stacked nouns and odd word choices: "the database readiness check sits at the
   user-session entry boundary" instead of "Before the user signs in, the server checks the database".
3. **Empty statements and misplaced emphasis.** Every word is clear, yet the point takes ten seconds
   to find. The example they give: "Nothing else depends on anything but the result, so I'll report as
   soon as the poll returns" — the same fact in fewer words is "I'll report when the poll finishes".

The arXiv paper compares nine frontier models with human text and finds that the models overuse
constructions that cost the reader effort: inanimate subjects with human verbs ("the conversation is
eating its reader"), rare word sequences, long dependencies between a subject and its verb, stacked
nouns, and reduced object relatives. Their explanation is that models are trained for information
density — code, maths, verifiable answers — and that objective rewards packing more into fewer words
rather than being understood.

Neither source says short is good. "Headless" or "LTO" saves characters and costs comprehension;
spelling out "the kernel's build-time cross-module optimisation" once, then "LTO", is the clear
choice. The test is whether the reader gets the point on the first pass.

## Rules

1. **Lead with the point.** First sentence says what changed, what broke, or what to do. Evidence and
   caveats follow.
2. **Actor in the subject, action in the verb.** "The parity gate rejects the build", not "a rejection
   of the build is produced by the parity gate". Passive voice is fine when the actor is genuinely
   unknown or irrelevant.
3. **Say who did it when it was us.** Write "we disabled PROCA in `gki_defconfig`", not "PROCA was
   disabled". "We" means whoever edited this tree; a future reader needs to know that someone chose
   it, not that it fell out of the code.
4. **Keep the verb near its subject.** One clause of detail, then stop. If a sentence needs three
   commas before the verb, split it.
5. **Prefer the common word.** "use" over "utilize", "show" over "demonstrate", "before" over "prior
   to". Technical terms stay: they name real things.
6. **Break noun chains.** "the LTO config parity allowlist" becomes "the parity gate's list of allowed
   LTO symbols".
7. **No filler and no fake emphasis.** Delete "it is worth noting that", "it should be mentioned",
   "in summary", "comprehensive", "robust", "seamless", "delve". If a sentence adds nothing, cut it.
8. **Don't make inanimate things act like people.** The config sets, the gate fails, the log records.
   It does not want, decide, scream, or tell you.
9. **Name concrete things.** File paths, symbol names, commands, numbers, dates, commit IDs. A reader
   should be able to check every claim without asking us.
10. **Write for a reader without our context.** The first mention of a term explains it in a clause.
    The paragraph says which file it is about and where it sits.
11. **Say what is verified and what is not.** "Verified: ran X, got Y." "Unverified: needs Z." Never
    state an expectation as a fact.
12. **What, then why, then how we know.** In that order. The "why" includes what we rejected and why,
    so the next writer does not repeat the dead end.
13. **Never invent a source.** Cite the file and line, the commit, or the URL you read. If you could
    not read it, write "could not verify" and say what would.

## Before and after, from this project

| Instead of | Write |
|---|---|
| "A decision was made to neutralize the protection at the configuration level." | "We turned DEFEX off in `gki_defconfig`." |
| "The parity gate performs a comparison of the built configuration against the stock baseline." | "The parity gate compares the built config with Samsung's stock config." |
| "The build-time identity injection mechanism was found to be non-functional with respect to the environment variable." | "The workflow set `KBUILD_BUILD_TIMESTAMP`, but Kleaf never passed it to the build, so the kernel showed the compile time." |
| "It is worth noting that the runner lost communication with the server." | "The runner lost communication with the server." |
| "The resultant artifact exhibits a size increase of 2.8% relative to the LTO-disabled baseline." | "The image is 2.8% larger than the `lto=none` build." |
| "It should be mentioned that the phone currently runs the thin-LTO kernel." | "The phone runs the thin-LTO kernel." |

## Checklist for a new paragraph

* Can a reader state the point after one read?
* Does every sentence have a clear actor doing a clear action?
* Is every noun a thing a reader could point at — a file, a symbol, a number?
* Could a reader who has never seen this repository follow it?
* Is every claim either sourced or marked unverified?

## Sensitive values

`docs/WRITING.md` is about clarity. For what may never appear in text at all — network names,
addresses, serials, e-mail — see the absolute rule in `CLAUDE.md` and the scanner
`scripts/check-sensitive.sh`. Clarity rules never override privacy: when a real value would make the
sentence clearer, write `<redacted>` instead.
