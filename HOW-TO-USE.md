# How to Use CAMP

## What it is

CAMP (Context And Memory Protocol) is a structured memory system for
AI-assisted projects. It solves the core problem of working with AI across
multiple sessions: the model starts fresh every time, and without a structured
way to carry context forward, you end up re-explaining decisions, relitigating
settled questions, and watching scope quietly drift over time.

CAMP uses four Markdown files to hold the project's memory, and four skills
to keep those files updated reliably. It runs in Claude Code, and it
doesn't care whether your project involves code, writing,
research, or planning: the structure is the same either way.

---

## The four files

All four live in a `memory/` subdirectory of your project.

**BRIEF.md** is the foundation. It defines what the project is, what's in scope, what's out of scope, and what success looks like. It's the document everything else is measured against: decisions are checked against it, scope creep is caught by comparing proposals to it. It changes rarely and only deliberately. Think of it as scoped to a *phase* of the project, not the entire project. Within a phase the brief is revised when the scope changes; when a phase ends and the next begins, it is updated to describe the new goal.

**CONTEXT.md** is the current snapshot. It answers "where does this project stand right now": what's being worked on, what's blocked, what's unresolved, what just finished. It gets fully rewritten at the end of every session. It's the first thing a new session reads after the brief, and it's deliberately short (capped at 40 lines) so it stays fast to read and process.

**DECISIONS.md** is the permanent record of anything that was settled. Technology choices, scope boundaries, process decisions, anything that would cause confusion if silently reversed later. Entries are never edited; when circumstances change, a new entry supersedes the old one. The file grows in one direction only.

**SESSIONS.md** is the session log. One entry per session, recording what happened, what was decided, and what's coming next. It's the audit trail that lets you understand the project's history without reading every conversation. Older entries archive automatically once the file gets long.

---

## The four skills

**`brief`** creates or updates BRIEF.md. It's invoked at the start of a new project, again whenever the scope or direction changes, and when the project starts a new phase. It guides you through the content section by section, pushes back on vague answers, and requires both an "In" and an "Out" list in the Scope section before it'll write anything. It's the most deliberate and least frequent of the four skills.

**`decide`** logs a decision to DECISIONS.md. It fires after a choice has been made in conversation, not at the start of a discussion, but at the end, when something's been settled. It checks the decision against the current scope, scans for prior entries on the same topic, shows you the proposed entry for confirmation, and then writes and commits it. It never fires automatically during a discussion; you invoke it once you've reached a conclusion.

**`wrap-up`** closes out a session. It updates CONTEXT.md with the current project state and appends a new entry to SESSIONS.md. It runs a staleness check on recurring items before it writes; if an open item has kept the same state (Open, In progress, Waiting or Blocked) for three sessions running, it flags it and asks whether to decide it, defer it or carry it (the exact rule is "Staleness" in `memory/CONTEXT-SCHEMA.md`). It also asks "anything decided today that isn't logged yet?" before writing, to catch decisions that didn't go through `decide` during the session.

**`plan-writer`** writes a structured plan before a non-trivial change begins: multi-file features, refactors, migrations, or anything started in Plan Mode. It researches first, then writes a standalone dated file (reasoning, file-by-file impact, a TODO checklist, risks, and a decision log) instead of leaving the plan in chat. Every plan gets its own file rather than overwriting the last one, so `<plans-dir>/` becomes a permanent history of what was planned and why. Three hooks enforce it automatically once scaffolded: a reminder to check off completed TODOs after each edit, a block on stopping mid-plan with unchecked items, and a block on editing a plan already closed (marked Complete or Superseded).

---

## Starting a project

Run the project-init script once:

```bash
TEMPLATE_DIR=/path/to/your/templates ./project-init.sh my-project-name
```

This creates the directory structure, copies the schema and template files, creates the AGENTS.md/CLAUDE.md symlink, writes empty stub files for the four memory files, sets up git, and writes an initial commit. It also creates `.claude/settings.local.json` with commit attribution disabled: edit or delete that file if you want Claude Code to append Co-Authored-By trailers to commits. It also writes a local, gitignored `.camp-version` file recording which template commit and branch (its release channel) the project was scaffolded from, so later sessions can quietly note if the template has since moved on (see "Keeping projects in sync" in README.md).

`project-init.sh` scaffolds the four skills into `.claude/skills/` automatically; no separate install step.

**Adding CAMP to a project that already exists?** Use `--existing` instead of a new project name:

```bash
TEMPLATE_DIR=/path/to/your/templates ./project-init.sh --existing /path/to/existing-project
```

This runs the same scaffold but never overwrites a file that's already there; it skips anything that already exists (reporting what it skipped) and, for `.claude/settings.json`, merges CAMP's hook entries in alongside whatever's already registered instead of skipping or overwriting. `CLAUDE.md` is left alone if one already exists, since it almost certainly holds real project instructions; you'll get a reminder to reference `AGENTS.md` from it manually. The commit at the end only stages what this run actually wrote, never a blanket `git add`, and re-running it against an already-scaffolded project is a no-op.

Then run `brief` to fill out BRIEF.md before doing any other work. The skill will ask which optional sections apply, walk through each gated section, and only write the file once everything is confirmed. The first SESSIONS.md entry is written automatically at the end of this step.

---

## A typical session

At the start of a new conversation, the session-start protocol runs automatically (or manually with "catch me up" / "start session"). It reads AGENTS.md, BRIEF.md, CONTEXT.md, the DECISIONS.md index, and the last three SESSIONS.md entries, in that order, before responding to anything else. This is what carries context between sessions.

During the session, work normally. When a meaningful decision gets made, invoke `decide`. It doesn't need to be invoked mid-discussion; wait until the choice is settled, then run it. Some sessions will have several `decide` invocations; some will have none.

At the end of the session, invoke `wrap-up`. It handles CONTEXT.md and SESSIONS.md, runs the staleness checks, commits the memory changes to git, and gives you a plain-language summary of what happened and what's queued for next time.

---

## Phase transitions

A project brief is scoped to a phase, not the entire project lifetime. A phase is a stretch of work toward one goal, the goal stated in Purpose; it is done when the Success criteria are met. A new phase starts when the project takes on a different goal, because the previous one is done or abandoned. Adding, removing or adjusting work toward the same goal stays in the same phase, however large the change.

Every change to the brief goes through `brief`, which reads the existing brief, identifies what's changing, proposes the version bump and rewrites the file. The bump rules:

- MAJOR: a new phase, and only when the user says so. On any revision that changes meaning, `brief` asks "Does this start a new phase?" with its own recommendation and reason, and the user decides. The answer and reason are recorded in the SESSIONS.md entry `brief` writes. A MAJOR needs a Phase name.
- MINOR: any other change in meaning, in any section except Notes.
- PATCH: wording only, no change in meaning. A correction, where the user confirms a line in any section never said what they meant, is PATCH, and the commit message says "clarify". Notes edits are always PATCH.

So adding an item to the In list is usually MINOR: the project keeps its goal, and nothing resets. Completed In items stay in Scope until the phase ends.

Whatever the bump, a revision that moves an Out item to In or adds an In item runs the deferred-decisions check (`brief` Step 0b). It scans DECISIONS.md for entries that were Deferred but are now in scope, and lists them before going on.

A new phase (MAJOR) also changes what the next sessions do. Session start announces it, and the first `wrap-up` of the new phase applies a reset to CONTEXT.md: it reviews each Open Question against the new scope (asking you before dropping any) and clears Recently completed items, rather than carrying them forward blindly. MINOR and PATCH revisions leave CONTEXT.md as it is.

All decisions made under the old scope remain in DECISIONS.md with their original context. Nothing is lost; they're just understood as belonging to the previous phase when read later.

---

## Branches

If your project uses git, CAMP can keep each piece of in-scope work on its own *branch*: a separate line of history, so unfinished work doesn't touch your main version until you are ready to merge it. You don't manage this yourself. The agent tells you which branch it will use before it starts, and creates it. The setting is one line in BRIEF.md under "Working agreements" (`Branches: on`, `Branches: off`, or your own wording), which `brief` offers when you set up a project (or at a later revision if the line is missing), or a logged decision about branches. If a project has neither, the branching rules do not apply and work stays on the branch you are on. The safety checks apply either way: before saving your memory files, `wrap-up` checks whether your branch has already been merged, and asks you before doing anything if it has. Make `wrap-up` the last thing you do in a sitting. If you are about to merge the pull request, merge it first and then wrap up where your main branch is checked out, so the record covers the merge and whatever follows it. If the merge waits for later, or for someone else, wrap up on the branch; the notes will say the pull request is waiting.

Merge pull requests with a merge commit, never squash or rebase: your memory files point at commits, and squashing or rebasing rewrites them. At the start of each session CAMP also tells you when main (or its copy on GitHub) or another branch has newer memory than the branch you are on, and offers to bring it in, and when a session seems to have ended without a wrap-up.

---

## Token usage

> **Note: dated June 2026.** Anthropic adjusts usage limits periodically.
> The absolute numbers below may drift; the relative guidance holds.

Token cost compounds with session length: every message re-reads the full
accumulated context from scratch, so the memory system's static footprint
gets paid on every turn. At steady state (mature project with DECISIONS.md
index), that footprint is roughly 2,500 tokens. For a 20-message session,
that's ~50,000 tokens from footprint re-reads alone, before counting the
conversation itself.

**Project init** (first `brief` run, 10–15 elicitation exchanges):
roughly 45,000–60,000 tokens. On Pro this sits at or above the window;
on Max 5x it fits comfortably.

**Day-to-day sessions:**

| Session type | Messages | Estimate |
|---|---|---|
| Short planning / research | 10 | ~25,000 |
| Typical build session + skills | 20 | ~55,000 |
| Long debugging / exploration | 35 | ~92,000 |

On **Pro** (~44K window): keep sessions short. Invoke `wrap-up` earlier
than feels natural, start a new conversation, and the footprint resets.
Long exploratory sessions without compaction are not viable.

On **Max 5x** (~88K): comfortable up to ~25–30 messages. Watch the limit
past 35.

On **Max 20x** (~220K): comfortable headroom for nearly any session.

One cost that grows through a project's early life: before the
DECISIONS.md index exists (first ~40 entries), the full file is read each
session. At 39 entries it may cost 2,000+ tokens per session start. Once
the index generates it drops to ~300 and stays flat regardless of project
age: this is the biggest single payoff of the archiving mechanic.

---

## File reference

| File | Owned by | Updated | Never |
|---|---|---|---|
| BRIEF.md | `brief` skill | At project start; when scope changes; at phase transitions | Edited directly; touched by other skills |
| CONTEXT.md | `wrap-up` skill | End of every session | Appended to; edited mid-session |
| DECISIONS.md | `decide` skill | When a decision is made | Edited; entries deleted |
| SESSIONS.md | `wrap-up` skill (also `brief`, for a first brief or a MAJOR or MINOR revision) | End of every session | Edited; entries deleted |

Schema files (`DECISIONS-SCHEMA.md`, `SESSIONS-SCHEMA.md`, `CONTEXT-SCHEMA.md`, `BRIEF-TEMPLATE.md`) live in `memory/` alongside the live files. They're reference documents for the skills; you don't edit them during normal use, but reading them is the fastest way to understand any file's format in detail.
