# How to Use CAMP

## What it is

CAMP (Context And Memory Protocol) is a structured memory system for
AI-assisted projects. It solves the core problem of working with AI across
multiple sessions: the model starts fresh every time, and without a structured
way to carry context forward, you end up re-explaining decisions, relitigating
settled questions, and watching scope quietly drift over time.

CAMP uses four Markdown files to hold the project's memory, and four skills
to keep those files updated reliably. It works across Claude Code, Cursor, and
Claude.ai, and it doesn't care whether your project involves code, writing,
research, or planning — the structure is the same either way.

---

## The four files

All four live in a `memory/` subdirectory of your project.

**BRIEF.md** is the foundation. It defines what the project is, what's in scope, what's out of scope, and what success looks like. It's the document everything else is measured against — decisions are checked against it, scope creep is caught by comparing proposals to it. It changes rarely and only deliberately. Think of it as scoped to a *phase* of the project, not the entire project. Within a phase the brief is revised when the scope changes; when a phase ends and the next begins, it is updated to describe the new goal.

**CONTEXT.md** is the current snapshot. It answers "where does this project stand right now" — what's being worked on, what's blocked, what's unresolved, what just finished. It gets fully rewritten at the end of every session. It's the first thing a new session reads after the brief, and it's deliberately short (capped at 40 lines) so it stays fast to read and process.

**DECISIONS.md** is the permanent record of anything that was settled. Technology choices, scope boundaries, process decisions, anything that would cause confusion if silently reversed later. Entries are never edited — when circumstances change, a new entry supersedes the old one. The file grows in one direction only.

**SESSIONS.md** is the session log. One entry per session, recording what happened, what was decided, and what's coming next. It's the audit trail that lets you understand the project's history without reading every conversation. Older entries archive automatically once the file gets long.

---

## The four skills

**`brief`** creates or updates BRIEF.md. It's invoked at the start of a new project, again whenever the scope or direction changes, and when the project starts a new phase. It guides you through the content section by section, pushes back on vague answers, and requires both an "In" and an "Out" list in the Scope section before it'll write anything. It's the most deliberate and least frequent of the four skills.

**`decide`** logs a decision to DECISIONS.md. It fires after a choice has been made in conversation — not at the start of a discussion, but at the end, when something's been settled. It checks the decision against the current scope, scans for prior entries on the same topic, shows you the proposed entry for confirmation, and then writes and commits it. It never fires automatically during a discussion; you invoke it once you've reached a conclusion.

**`wrap-up`** closes out a session. It updates CONTEXT.md with the current project state and appends a new entry to SESSIONS.md. It runs a staleness check on recurring items before it writes — if an open item has kept the same state (Open, In progress, Waiting or Blocked) for three sessions running, it flags it and asks whether to decide it, defer it or carry it (the exact rule is "Staleness" in `memory/CONTEXT-SCHEMA.md`). It also asks "anything decided today that isn't logged yet?" before writing, to catch decisions that didn't go through `decide` during the session.

**`plan-writer`** writes a structured plan before a non-trivial change begins — multi-file features, refactors, migrations, or anything started in Plan Mode. It researches first, then writes a standalone dated file (reasoning, file-by-file impact, a TODO checklist, risks, and a decision log) instead of leaving the plan in chat. Every plan gets its own file rather than overwriting the last one, so `<plans-dir>/` becomes a permanent history of what was planned and why. Three hooks enforce it automatically once scaffolded: a reminder to check off completed TODOs after each edit, a block on stopping mid-plan with unchecked items, and a block on editing a plan already closed (marked Complete or Superseded).

---

## Starting a project

Run the project-init script once:

```bash
TEMPLATE_DIR=/path/to/your/templates ./project-init.sh my-project-name
```

This creates the directory structure, copies the schema and template files, creates the AGENTS.md/CLAUDE.md symlink, writes empty stub files for the four memory files, sets up git, and writes an initial commit. It also creates `.claude/settings.local.json` with commit attribution disabled — edit or delete that file if you want Claude Code to append Co-Authored-By trailers to commits. It also writes a local, gitignored `.camp-version` file recording which template commit and branch (its release channel) the project was scaffolded from, so later sessions can quietly note if the template has since moved on (see "Keeping projects in sync" in README.md).

`project-init.sh` scaffolds the four skills into `.claude/skills/` and `.cursor/skills/` automatically — no separate install step.

**Adding CAMP to a project that already exists?** Use `--existing` instead of a new project name:

```bash
TEMPLATE_DIR=/path/to/your/templates ./project-init.sh --existing /path/to/existing-project
```

This runs the same scaffold but never overwrites a file that's already there — it skips anything that already exists (reporting what it skipped) and, for `.claude/settings.json`/`.cursor/hooks.json`, merges CAMP's hook entries in alongside whatever's already registered instead of skipping or overwriting. `CLAUDE.md` is left alone if one already exists, since it almost certainly holds real project instructions — you'll get a reminder to reference `AGENTS.md` from it manually. The commit at the end only stages what this run actually wrote, never a blanket `git add`, and re-running it against an already-scaffolded project is a no-op.

Then run `brief` to fill out BRIEF.md before doing any other work. The skill will ask which optional sections apply, walk through each gated section, and only write the file once everything is confirmed. The first SESSIONS.md entry is written automatically at the end of this step.

---

## A typical session

At the start of a new conversation, the session-start protocol runs automatically (or manually with "catch me up" / "start session"). It reads AGENTS.md, BRIEF.md, CONTEXT.md, the DECISIONS.md index, and the last three SESSIONS.md entries — in that order — before responding to anything else. This is what carries context between sessions.

During the session, work normally. When a meaningful decision gets made, invoke `decide`. It doesn't need to be invoked mid-discussion — wait until the choice is settled, then run it. Some sessions will have several `decide` invocations; some will have none.

At the end of the session, invoke `wrap-up`. It handles CONTEXT.md and SESSIONS.md, runs the staleness checks, commits the memory changes to git, and gives you a plain-language summary of what happened and what's queued for next time.

---

## Phase transitions

A project brief is scoped to a phase, not the entire project lifetime. A phase is a stretch of work toward one goal, the goal stated in Purpose and its "Done when". A new phase starts when the project takes on a different goal, because the previous one is done or abandoned. Adding, removing or adjusting work toward the same goal stays in the same phase, however large the change.

Every change to the brief goes through `brief`, which reads the existing brief, identifies what's changing, proposes the version bump and rewrites the file. The bump rules:

- MAJOR: a new phase, and only when the user says so. On any revision that changes meaning, `brief` asks "Does this start a new phase?" with its own recommendation and reason, and the user decides. The answer and reason are recorded in the SESSIONS.md entry `brief` writes. A MAJOR needs a Phase name.
- MINOR: any other change in meaning, in any section except Notes.
- PATCH: wording only, no change in meaning. A correction, where the user confirms a line in any section never said what they meant, is PATCH, and the commit message says "clarify". Notes edits are always PATCH.

So adding an item to the In list is usually MINOR: the project keeps its goal, and nothing resets. Completed In items stay in Scope until the phase ends.

Whatever the bump, a revision that moves an Out item to In or adds an In item runs the deferred-decisions check (`brief` Step 0b). It scans DECISIONS.md for entries that were Deferred but are now in scope, and lists them before going on.

A new phase (MAJOR) also changes what the next sessions do. Session start announces it, and the first `wrap-up` of the new phase applies a reset to CONTEXT.md: it reviews each Open Question against the new scope (asking you before dropping any) and clears Recently completed items, rather than carrying them forward blindly. MINOR and PATCH revisions leave CONTEXT.md as it is.

All decisions made under the old scope remain in DECISIONS.md with their original context. Nothing is lost — they're just understood as belonging to the previous phase when read later.

---

## Branches

If your project uses git, CAMP can keep each piece of in-scope work on its own *branch*: a separate line of history, so unfinished work doesn't touch your main version until you are ready to merge it. You don't manage this yourself. The agent tells you which branch it will use before it starts, and creates it. The setting is one line in BRIEF.md under "Working agreements" (`Branches: on`, `Branches: off`, or your own wording), which `brief` offers when you set up a project (or at a later revision if the line is missing), or a logged decision about branches. If a project has neither, the branching rules do not apply and work stays on the branch you are on. The safety checks apply either way: before saving your memory files, `wrap-up` checks whether your branch has already been merged, and asks you before doing anything if it has. Make `wrap-up` the last thing you do in a sitting. If you are about to merge the pull request, merge it first and then wrap up where your main branch is checked out, so the record covers the merge and whatever follows it. If the merge waits for later, or for someone else, wrap up on the branch; the notes will say the pull request is waiting.

Merge pull requests with a merge commit, never squash or rebase: your memory files point at commits, and squashing or rebasing rewrites them. At the start of each session CAMP also tells you when main (or its copy on GitHub) or another branch has newer memory than the branch you are on, and offers to bring it in, and when a session seems to have ended without a wrap-up.

---

## Choosing the right tool

The memory system works across Claude Code, Cursor, and Claude.ai — but each tool has a different relationship with your project files, and picking the wrong one for a task is the most common way to get a frustrating session. The distinction isn't about which tool is better; it's about what each one can actually see.

### Claude Code and Cursor — use when you need to touch files

Both Claude Code and Cursor have direct access to your local filesystem. They can read any file in your project, write and edit code, run commands, commit to git, and invoke the skills that keep the memory system updated. This is where the skills actually run.

**Use Claude Code or Cursor when:**

- You're writing, editing, or refactoring code. The agent can read the actual files, understand the existing patterns, and make changes that are consistent with the rest of the codebase.
- You want to review a coding pattern across multiple files. Example: "Is the error handling pattern consistent between `src/auth/` and `src/payments/`?" — Claude Code can read both directories and give you a grounded answer, not a generic one.
- You're working through a structural question that requires seeing the layout. Example: "Should we move the calendar integration into its own service, or keep it in `src/handlers/`?" Claude Code can see the actual files involved and reason about the real structure.
- You're running the skills. `decide`, `wrap-up`, and `brief` all read and write memory files directly. They only work properly in Claude Code or Cursor.
- You're at the end of a session and need `wrap-up` to commit the memory state.

**A rough test:** if your question would be better answered by someone who can see the code than by someone who's only heard you describe it — use Claude Code or Cursor.

---

### Claude.ai — use when files don't need to change

Claude.ai does not have access to your local filesystem. Skills uploaded to it run in a sandboxed environment, not your project directory. The memory files you've uploaded to Project Knowledge are snapshots — claude.ai reads them but can't update them, and it can't see any other file in your project unless you paste it in.

This sounds limiting, but it maps cleanly onto a real category of work: conversations where what matters is *thinking*, not *doing*.

**Use Claude.ai when:**

- You're planning the next phase or sprint. Example: "Given what we've built so far and the constraints in BRIEF.md, what should phase 2 scope look like?" Claude.ai has the context it needs from the memory files and can reason about direction without touching code.
- You're researching an approach before committing to it. Example: "What are the tradeoffs between Twilio and a self-hosted SMS gateway for our use case?" This is a discussion, not an implementation — the memory files give it enough project context to give relevant advice.
- You're reviewing a decision before logging it. Example: "We're thinking of switching from REST to GraphQL for the API. Does this conflict with anything in our decision history?" Claude.ai can read DECISIONS.md and BRIEF.md and reason about it honestly.
- You're doing longer-form thinking that would burn through Claude Code's context quickly. Research sessions, brainstorming, comparative analysis — claude.ai handles these well as a standalone tool.
- You want a second opinion on something that doesn't require seeing the implementation.

**Use claude.ai with caution when:**

- The conversation is about code structure or patterns. You can paste a `tree` output and relevant files to give it a picture, but it's working from a static snapshot, not the live codebase. It can discuss patterns, but it can't verify them. For example, "does this pattern hold across the whole codebase" is a question it can only partially answer from what you paste — Claude Code can answer it completely.

```bash
tree -a -I '.git|node_modules|*.pyc' --dirsfirst > project-snapshot.txt
```
> Generates a visual directory tree, excluding git internals, node_modules, and compiled files, and saves it to a text file you can paste into claude.ai for structure-related discussions. `-a` includes hidden directories like `.claude/`.

**Don't use claude.ai when:**

- You need the skills to actually run. `decide`, `wrap-up`, and `brief` require filesystem access — they don't work properly in claude.ai's sandboxed environment. Any decisions reached in a claude.ai session need to be manually logged when you return to Claude Code or Cursor.
- The answer depends on seeing code you haven't pasted. Example: "Is the auth module well-structured?" — claude.ai will give you a generic answer because it can't see the module. Claude Code will give you a real one.
- You're at the end of a session and need `wrap-up` to commit the memory state. Switch to Claude Code or Cursor for that step.

**The practical handoff pattern:** use claude.ai for the thinking, then bring the conclusions back. If a claude.ai session produces a decision worth logging, note it and run `decide` in your next Claude Code or Cursor session. If it surfaces a new direction worth capturing in BRIEF.md, run `brief`. The memory system makes this handoff clean — the next Claude Code session starts with full context regardless of where the thinking happened.

See PLATFORM-WIRING.md for full installation and setup details per platform.

---

## Token usage

> **Note — dated June 2026.** Anthropic adjusts usage limits periodically.
> The absolute numbers below may drift; the relative guidance holds.

Token cost compounds with session length — every message re-reads the full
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
age — this is the biggest single payoff of the archiving mechanic.

---

## File reference

| File | Owned by | Updated | Never |
|---|---|---|---|
| BRIEF.md | `brief` skill | At project start; when scope changes; at phase transitions | Edited directly; touched by other skills |
| CONTEXT.md | `wrap-up` skill | End of every session | Appended to; edited mid-session |
| DECISIONS.md | `decide` skill | When a decision is made | Edited; entries deleted |
| SESSIONS.md | `wrap-up` skill (also `brief`, for a first brief or a MAJOR or MINOR revision) | End of every session | Edited; entries deleted |

Schema files (`DECISIONS-SCHEMA.md`, `SESSIONS-SCHEMA.md`, `CONTEXT-SCHEMA.md`, `BRIEF-TEMPLATE.md`) live in `memory/` alongside the live files. They're reference documents for the skills — you don't edit them during normal use, but reading them is the fastest way to understand any file's format in detail.
