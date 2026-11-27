---
name: brief
description: Creates or revises memory/BRIEF.md through guided elicitation; the only skill that writes to BRIEF.md. Use for a brand-new project's first brief, when a project's scope or direction changes (within the current phase or at the start of a new one), or when invoked as a handoff from `decide` option (c). Wording tweaks also go through this skill, on its short PATCH path.
when: When the user wants to define or revise the project scope, start a new project brief, or start a new phase
---

# brief

## When this fires
Three concrete cases, not a judgment call:
1. memory/BRIEF.md has no proper `## Scope` section with both "In:"
   and "Out:" subsections (new project, or stub not yet filled out):
   the full flow.
2. A handoff from `decide` option (c), the scope check determined
   a proposal genuinely changes the brief: the full flow.
3. A revision the user starts (e.g. "add this to scope", "let's scope
   the next phase", "fix this line"). Ask one question first: "Does
   this change what the brief means, or is it wording only?" If it
   changes meaning, use the full flow; Step 3 decides whether it is
   MINOR or a new phase (MAJOR). If wording only, use the PATCH path
   (see "PATCH-bump path" below).

This skill is deliberately rare. Do not invoke for routine decisions.

## Step 0: read existing BRIEF.md before proposing anything
Always read the current memory/BRIEF.md in full before Step 1,
even for a new project (confirm it's truly empty or stub-only).
For revisions:
- Note which sections currently exist (core and optional).
- Note the current version number.
- Note the current Scope "In" and "Out" items: these are candidates
  to check against DECISIONS.md in Step 0b below.

## Step 0b: deferred-decisions check
Whatever the bump, a revision that moves an Out item to In or adds an
In item runs the deferred-decisions check (`brief` Step 0b). Run it
before elicitation starts if the revision is known to do either, and
again before Step 3 for any In item added or moved during Step 2.

Scan memory/DECISIONS.md (index if it exists, full file if not) for
any Deferred-and-unresolved entries whose topic matches an In item
being added or moved from Out. A Deferred entry need not ever have
been on the Out list to match. If any are found, surface them to the
user before proceeding:

"Before we go on, these previously deferred decisions are now in
scope and will need to be actioned:
- DEC-NNN: <title>
[...]
These can be acted on via `decide` during this phase."

Do not log or resolve them here: just surface them. The user
decides when to act on them.

New-phase sweep: a MAJOR bump is only known once Step 3 has decided
it, so this part runs then, before Step 4. List every
Deferred-and-unresolved entry, matching or not, and mark any that has
already survived an earlier phase transition (memory/DECISIONS-SCHEMA.md,
"Multi-phase Deferred handling"). For each, ask whether to carry it into
the new phase or close it later through `decide` (a new entry that
Resolves it with Decision "Will not pursue"). Record the answers in the
SESSIONS.md entry's Summary. `brief` never resolves an entry itself.

## Step 1: propose the section list, then stop and wait
Using the existing sections identified in Step 0 as the starting
point:
- For a new project: propose which optional sections apply,
  with a one-line reason each.
  Separately, ask once about the Working agreements line (see
  memory/BRIEF-TEMPLATE.md): whether the project should use a separate
  branch for in-scope work (the default: branches on), turn it off, or word
  it differently, and write the answer as one line.
- For a revision: list existing optional sections and ask whether
  each should be kept, updated, or removed. Then propose any new
  optional sections not currently present that would apply, with
  a one-line reason each, except Working agreements, which is not
  proposed with them. If the brief already has a `## Working agreements`
  section, raise it only if the user does. If it has none and
  memory/DECISIONS.md has no Active decision about how the project uses
  branches, ask the same question once, separately, as for a new project
  (projects briefed before the line existed were never asked). If the user
  declines to choose, write `Branches: off`, which is what having no line
  already means, and say so, so the question does not come back at later
  revisions. Adding the section makes the bump MINOR (see Step 3).

Wait for explicit confirmation of the final section list before
drafting anything. If the user declines all optional sections,
confirm: "Core sections only. Continuing." and proceed. Do not
silently decide the section list in either direction.

## Step 2: elicit each section, applying its quality bar
Work through the confirmed section list one at a time, in order.
For each gated section (Purpose, Scope, Success criteria,
Constraints; see memory/BRIEF-TEMPLATE.md for the exact bar):

1. For sections already in the existing brief: show the current
   content and ask "keep as-is, update, or replace?" If kept,
   move on. If updating or replacing, apply the quality bar.
2. For new sections (not in current brief): elicit from scratch,
   applying the quality bar.
3. If an answer fails the bar: say specifically why, then ask once
   more. "Once more" means exactly one follow-up attempt per
   section: if the user has answered twice and the second answer
   still fails, ask: "Would you like to try once more, or move on
   as-is?" Accept whichever they choose. Never loop past two
   attempts without explicit user direction.
4. If the user stops mid-skill at any point before Step 4's write:
   say "Stopping: nothing has been written to BRIEF.md. Your
   current version is unchanged." Close without writing anything.

Scope requires both explicit "In" and explicit "Out" subsections.
Do not accept one without the other.

For Notes and ungated optional sections: accept the first answer
as given, no scrutiny.

## PATCH-bump path (wording changes only)
Skip Steps 0b and 1 entirely.
1. Ask the user which section(s) they want to update.
2. For each named section, show the current content and elicit the new
   wording. Apply no quality bar: PATCH is wording only by definition.
3. If the user says what a line means is changing, leave this path and
   use the full flow. A correction, where the user confirms a line in any
   section never said what they meant, stays PATCH, and the commit
   message says "clarify".
4. If the brief has no `## Working agreements` section, ask about it
   exactly as Step 1 does for a revision, including writing
   `Branches: off` if the user declines to choose.
5. Go directly to Step 3 and Step 4. The bump is PATCH, unless step 4
   added the Working agreements section: that is a new section, so the
   bump is MINOR, with the SESSIONS.md entry and tag a MINOR revision
   gets.

## Step 3: versioning
Determine the bump before writing. State the bump type and reason to
the user and wait for acknowledgment before proceeding.

For a new project (no prior structured BRIEF.md):
- Version is 1.0.0. No bump calculation needed.

A phase is a stretch of work toward one goal, the goal stated in
Purpose; it is done when the Success criteria are met. A new phase starts when the project takes
on a different goal, because the previous one is done or abandoned.
Adding, removing or adjusting work toward the same goal stays in the
same phase, however large the change.

Bump rules (see memory/BRIEF-TEMPLATE.md, "Versioning"):
- MAJOR: a new phase, and only when the user says so. On any revision
  that changes meaning, `brief` asks "Does this start a new phase?" with
  its own recommendation and reason, and the user decides. The answer
  and reason are recorded in the SESSIONS.md entry `brief` writes. A
  MAJOR needs a Phase name.
- MINOR: any other change in meaning, in any section except Notes.
- PATCH: wording only, no change in meaning. A correction, where the
  user confirms a line in any section never said what they meant, is
  PATCH, and the commit message says "clarify". Notes edits are always
  PATCH.

For a revision, work through these in order:
1. If the revision changes no meaning in any section other than
   Notes, it is PATCH.
2. If a line outside Notes was edited, ask for each such line: "Is
   this a change, or a correction (the line never said what you
   meant)?" If every edited line is a correction, it is PATCH.
3. Otherwise ask: "Does this start a new phase?" and give your
   recommendation with a one-line reason. Recommend yes when the goal
   in Purpose is replaced by a different one, or the Success
   criteria have been met (or the goal abandoned) and new work begins.
   Recommend no when the change serves the existing goal (In items
   added or dropped, criteria revised, a new constraint or tool), even
   if Purpose is reworded to describe the new items. The user confirms
   or overrules; never decide it for them. Yes is MAJOR, no is MINOR.
   Keep the answer and reason for the SESSIONS.md entry. If MAJOR, run
   Step 0b's new-phase sweep now, before Step 4.

Completed In items stay in Scope until the phase ends. Do not propose
removing an In item only because it is done; at a new phase, the
user decides what carries over.

Phase name: a MAJOR needs one. Ask "What would you call this phase?"
and add or replace the Phase line in the version block:

```
# BRIEF.md — v2.0.0 (2026-09-01)
# Phase: Notification & Integrations
```

This makes MAJOR version history interpretable on its own without
reading git tags.

Tag format: `brief-vX.Y` (MAJOR.MINOR only: PATCH never tagged).
Annotated, not lightweight.

## Step 4: assembly
Do not write memory/BRIEF.md until every section in the confirmed
list is complete. All-or-nothing; no partial write (AGENTS.md: all
skill writes are atomic). Assemble and write in one operation.

## After writing

Every entry written below must satisfy memory/SESSIONS-SCHEMA.md in
full, including the `Brief version` field: the templates below are
illustrative, not an exhaustive substitute for the schema. If the
schema later adds or renames a required field, this entry must carry
that field too, even though the templates below won't have been
updated to show it.

For a new project: read memory/SESSIONS.md to get the next SESS-ID
(or use SESS-001 only if SESSIONS.md is confirmed empty or absent; the
scaffold's one stub line, starting "# See memory/SESSIONS-SCHEMA.md",
counts as empty).
Write the first entry immediately before any other work begins:

```
## SESS-NNN - YYYY-MM-DD

Summary: Initial brief drafted and confirmed at v1.0.0.

Brief version: v1.0.0
Decisions: None

Next steps: Project is ready for first working session.
```

For a MAJOR or MINOR revision: write a SESSIONS.md entry
immediately, regardless of whether `wrap-up` will run this session.
Read SESSIONS.md to get the next SESS-ID. For a phase transition,
the Summary may span multiple sentences: one per meaningful thread
of change.

Next steps in this entry carries the list forward; it does not start
over. Repeat every line of the most recent prior entry's Next steps,
whichever skill wrote it, then add this revision's own steps:
- An `ITEM-NNN` line is copied word for word: same ID, same definition,
  same status. Never reword it, even when the new scope makes it read
  out of date. The memory ID check and any tool reading open items
  match an item by its ID and definition, and the staleness check by
  its ID and state word, so a reworded line can narrow what an item
  covers while every check still sees it as unchanged, and the work
  that was cut stops being tracked.
- `brief` never drops or closes an item, even one this revision seems to
  settle. Closing is `wrap-up`'s job, in its Closed field.
- If this revision affects an open item (its definition no longer fits
  the new scope, part of its work becomes an In item of its own, or it
  now looks settled), add an `Items to review:` field naming each such
  item and how the revision affects it (memory/SESSIONS-SCHEMA.md). The
  next `wrap-up` must act on every line there.
- A plain line (no ID) that this revision itself completed may be left
  out, but only if the Summary says so.
- New steps follow memory/SESSIONS-SCHEMA.md: plain text, unless they
  restate an item already tracked in CONTEXT.md or in Next steps.
  `brief` never gives a new step an ITEM number; `wrap-up` does.
- If the prior entry's Next steps is "None", write only this revision's
  own steps, or "None".

```
## SESS-NNN - YYYY-MM-DD

Summary: Brief revised to vX.Y.Z (MAJOR: new phase [name] | MINOR:
same phase). New phase? <Yes or No>: <the reason given>. Scope
expanded to include [new In items]. [Former Out items now In].
Success criteria updated to reflect new phase targets.

Brief version: vX.Y.Z
Decisions: None (on a `decide` handoff, the decision is logged after
`brief` finishes; say so in the Summary)

Next steps: <the prior entry's Next steps carried forward word for
word, then this revision's own (see above), or "None">
Items to review: <ITEM-NNN: how this revision affects it; omit the
field when no open item is affected>
```

For PATCH bumps: no SESSIONS.md entry required; the next `wrap-up`
captures it naturally.

Git, in this order:
- Detached HEAD: if git is not on a named branch, stop and say so before
  anything is staged (unattended: stop and report).
- Merged-branch check: on a branch other than the default branch, first
  read "Merged-branch check" in the `wrap-up` skill's
  `branch-procedures.md` and follow it, before anything is staged. If the
  branch has already merged, it stops before committing.
- Pre-commit check: before staging, check whether any non-memory
  files are dirty or staged. If any are found, surface the list of
  dirty file paths and ask: "These non-memory files are uncommitted:
  commit them first, or proceed with the memory-only commit?" Wait
  for an explicit answer before staging anything; never commit them
  silently. "Commit them first": commit those files as a normal commit
  with its own message (asking AGENTS.md's Decision-footer question
  first), then continue here. "Memory-only": leave them untouched and
  out of this commit.
- Stage only memory/BRIEF.md (and memory/SESSIONS.md if an entry
  was written above).
- Memory ID check: where the project has it, run `bash
  scripts/check-memory-ids.sh memory` before committing. If it fails, do
  not commit: show its output, leave the files written, and tell the user
  what to fix. If the script is missing, say so and carry on.
- Commit with the message below, naming the same paths (`git commit -m
  "<message>" -- <the paths>`), so anything else already staged stays out.
- New project: commit `chore(brief): initial brief v1.0.0`; no tag.
- Revision: commit `chore(brief): bump to vX.Y.Z: <one-line
  reason>`. For a PATCH that makes a correction, the
  reason starts with "clarify". For MAJOR or MINOR: also run
  `git tag -a brief-vX.Y -m "<reason>"` after committing.
  PATCH: commit only, no tag.
- Never runs git push.

## Open questions handoff
Before closing, review the elicitation conversation for any items
that were flagged as uncertain, undecided, or "to be determined"
during Step 2: things the user acknowledged but couldn't answer yet.
These do not belong in BRIEF.md (which records what is known and
decided), but they should not be silently dropped either.

Collect them and surface them to the user:
"The following items came up as unresolved during the brief: consider
raising them as Open questions in your first session's CONTEXT.md via
`wrap-up`:
- <item 1>
- <item 2>"

Do not write them to CONTEXT.md directly: `brief` never writes to
CONTEXT.md. Just name them so the user and the next `wrap-up` run
can capture them. If nothing was flagged as uncertain during
elicitation, skip this step entirely.
## What this skill never does
- Never writes to memory/CONTEXT.md or memory/DECISIONS.md.
- Never writes to memory/SESSIONS.md except for the specific cases
  defined above.
- Never invents an answer to a gated question on the user's behalf.
- Never writes a partial BRIEF.md: all-or-nothing only.
- Never actions or resolves a Deferred decision: only surfaces them.
- Never runs git push.
