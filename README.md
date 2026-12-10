# CAMP: Context And Memory Protocol

![License: MIT](https://img.shields.io/badge/license-MIT-brightgreen.svg)

Structured memory for AI coding sessions that forget everything between conversations.

CAMP solves the core problem of working with AI across multiple sessions: the
model starts fresh every time, and without a structured way to carry context
forward, you end up re-explaining decisions, relitigating settled questions,
and watching scope quietly drift. CAMP uses four Markdown files to hold a
project's memory and four skills to keep them updated reliably. It runs in
Claude Code, and it doesn't care whether your
project involves code, writing, research, or planning.

---

## Quickstart

```bash
git clone https://github.com/jeremyef/CAMP.git ~/CAMP
export TEMPLATE_DIR=~/CAMP
```
> Clones this repo as your local templates directory and points
> `TEMPLATE_DIR` at it. Add the `export` line to `~/.zshrc` or `~/.bashrc`
> to make it permanent.

```bash
TEMPLATE_DIR=~/CAMP ~/CAMP/project-init.sh my-project-name
```
> Scaffolds a new project: memory files, skills for Claude Code, a git
> repo, and an initial commit. Add `--remote=<url>` to verify and wire up a
> git remote in the same step.

Open the project in Claude Code, then run `brief`; it walks
through elicitation section by section and writes `memory/BRIEF.md` once
confirmed.

**Requires:** `git`, `gh` (optional: only for the branch-protection step
printed at the end of init), and `python3` (used by the
subagent-model-policy hook, and by
`projects-sync.sh` and `project-init.sh --existing` to patch existing hook
config files).

<details>
<summary>What a project looks like after init</summary>

```
my-project/
├── AGENTS.md                        ← protocol (from this repo)
├── CLAUDE.md                        → symlink to AGENTS.md
├── HOW-TO-USE.md                    ← day-to-day guide (from this repo)
├── .gitignore                       ← excludes .claude/settings.local.json, .camp-version
├── .camp-version                    ← local template-sync tracking (not committed)
├── .claude/
│   ├── settings.json                ← registers the hooks below
│   ├── settings.local.json          ← attribution setting (not committed)
│   ├── skills/
│   │   ├── brief/SKILL.md
│   │   ├── decide/SKILL.md
│   │   ├── wrap-up/SKILL.md
│   │   └── plan-writer/SKILL.md
│   └── hooks/
│       ├── plan-reminder.sh
│       ├── plan-completion-check.sh
│       ├── plan-immutability-check.sh
│       └── subagent-model-policy-check.sh   ← Claude Code only
├── .github/
│   └── workflows/
│       └── memory-id-check.yml      ← flags duplicate or reused DEC-/SESS-/ITEM- IDs
├── scripts/
│   ├── check-memory-ids.sh          ← the ID check the workflow runs; also runnable locally
│   ├── check-template-update.sh     ← the weekly "behind the template" check (session-start step 7)
│   └── check-branch-memory.sh       ← newer memory on other branches and missed wrap-ups (session-start pre-check, wrap-up)
└── memory/
    ├── BRIEF.md                     ← filled by `brief` skill
    ├── BRIEF-TEMPLATE.md            ← schema reference
    ├── CONTEXT.md                   ← updated by `wrap-up` each session
    ├── CONTEXT-SCHEMA.md            ← schema reference
    ├── DECISIONS.md                 ← append-only, updated by `decide`
    ├── DECISIONS-SCHEMA.md          ← schema reference
    ├── SESSIONS.md                  ← append-only, updated by `wrap-up`
    ├── SESSIONS-SCHEMA.md           ← schema reference
    ├── DECISIONS-ARCHIVE/
    └── SESSIONS-ARCHIVE/
```

</details>

### Adding CAMP to an existing project

```bash
TEMPLATE_DIR=~/CAMP ~/CAMP/project-init.sh --existing /path/to/existing-project
```
> Same scaffold, but collision-safe: any file that already exists at a
> destination path (`CLAUDE.md`, `.gitignore`, memory files, skills, etc.)
> is left untouched and reported as skipped rather than overwritten.
> `.claude/settings.json` is the exception; if
> it already exists, CAMP's hook entries are merged in alongside whatever
> is already registered, rather than being skipped or overwritten wholesale.
> `--remote=<url>` works the same as in fresh-init mode.

`CLAUDE.md` is the one file CAMP won't attempt to merge automatically:
almost every existing project already has one with real content, and
overwriting it would destroy your existing instructions. If it's already
there, `project-init.sh` leaves it alone and prints a reminder to add a
manual reference to `AGENTS.md` from it yourself.

The scaffold commit is staged from only the specific paths this run wrote,
never a blanket `git add`, and the script warns (without blocking) if it
finds other uncommitted changes already sitting in the project. Re-running
`--existing` against an already-scaffolded project is idempotent: nothing
to stage means no commit is made.

---

## How it works

Four files, all in `memory/`:

| File | Answers | Updated by |
|---|---|---|
| **BRIEF.md** | What is this project, what's in/out of scope, what does success look like | `brief`, rarely |
| **CONTEXT.md** | Where does this stand right now | `wrap-up`, every session |
| **DECISIONS.md** | What was settled, and why | `decide`, when something's decided |
| **SESSIONS.md** | What happened, session by session | `wrap-up`, every session |

Four skills keep them honest:

| Skill | Does |
|---|---|
| `brief` | Elicits and writes BRIEF.md, section by section |
| `decide` | Logs a settled decision to DECISIONS.md, checked against scope first |
| `wrap-up` | Closes a session: updates CONTEXT.md, appends SESSIONS.md, flags stale "coming next" items |
| `plan-writer` | Writes a standalone, dated plan file before non-trivial changes, enforced by hooks that block edits until it's followed |

---

## CAMP in practice

### Scoping a new project

Say you're building a small habit-tracker app: one that actually helps you
stick to habits, unlike generic to-do apps. You open Claude Code and
describe the idea. There's no `memory/BRIEF.md` yet, so `brief` fires on
its own and asks a few questions before writing anything.

It pushes back on vague answers: "an app to help me build habits" becomes
"keep one habit going for 30 days without a missed day slipping by
unnoticed." It also insists on what you're *not* building, the part people
usually skip, and skipping it is how small projects balloon. Then: how will
you know it worked, and what's off the table (here: fully offline, no
login).

Once you've answered everything, it writes this:

```
# BRIEF.md — v1.0.0 (2026-06-21)

## Purpose
Help you actually stick to daily habits instead of quietly giving up
on them after a few days, the way generic to-do apps let happen.

## Scope

In:
- Log a habit as done for the day, one tap.
- See your current streak for each habit.

Out:
- Social features, sharing streaks, or leaderboards.
- Habit suggestions or AI coaching.

## Success criteria
Still using it daily after 30 days, with at least one habit at a
30-day streak and zero missed days going unnoticed.

## Constraints / non-negotiables
Must work fully offline: no account or login required.

## Notes
Single-user for now: no need to support more than one person's
habits in the same app yet.
```

### Implementing a change

A few weeks in, you want to add a "streak freeze": skip a day without
losing your streak. That touches storage, the streak logic, and the UI, so
it's not a one-line fix. Before any file gets touched, CAMP's
pre-implementation check (C0 in AGENTS.md) fires, regardless of how you
phrase the request.

It checks `.claude/plans/` for an existing plan.
Finding none, it asks: *"No plan found; run `plan-writer` first?"* Say
yes, and `plan-writer` reads the real streak code, then writes a dated
file:

```
# Plan: Add streak freeze to habit tracker

> **Date:** 2026-07-14 09:30 · **Status:** Approved

## Why
Missing one day currently resets the whole streak, which is
discouraging enough that it's a common reason people abandon habit
trackers entirely. A limited freeze lets one missed day pass without
losing the streak, without removing the accountability that makes
streaks motivating in the first place. Considered making streaks
never reset at all: rejected, since that removes the pressure that
makes a streak worth keeping.

## Files affected
- `lib/streak.ts`: freeze-aware streak calculation: a frozen day
  counts as "not missed" but not "completed."
- `lib/habitStore.ts`; add a `frozenDays` field per habit and a
  method to apply a freeze.
- `components/HabitCard.tsx`: freeze button, shown only when a
  streak would otherwise break today.
- `components/StreakBadge.tsx`: show a frost icon on frozen days
  in the streak history.

## TODO
- [ ] Add `frozenDays` to the habit data model; migrate existing
      local storage data.
- [ ] Update streak calculation to treat frozen days as non-breaking.
- [ ] Add the freeze action to `habitStore.ts`.
- [ ] Add the freeze button to `HabitCard.tsx`.
- [ ] Show frozen days distinctly in the streak history UI.
- [ ] Manually test: miss a day, freeze it, confirm streak continues;
      miss a second day without freezing, confirm streak resets.

## Risks / open questions
- Cap freezes (e.g. one per month) or leave unlimited? Leaving
  unlimited for v1: revisit if it undermines the point of streaks.

## Decision log
> **2026-07-16 14:10:** Capped freezes at one per month after two
> weeks of use: unlimited freezes made the streak feel meaningless.
> Updated TODO and Files affected to add the cap check to
> `lib/streak.ts`.
```

Nothing gets implemented until you approve it. Approval gets committed as
the record; TODO items get checked off as you go, including the
mid-flight change logged above once unlimited freezes turned out to feel
too easy.

### Making a decision

That note in the plan's Decision log only tracks how the plan changed;
it's scoped to the plan file, not the project. Whether to cap freezes at
all is a real product decision, one that would confuse a future session if
silently reversed. That's what `decide` is for.

`decide` checks BRIEF.md's Scope first (already covered; no rebrief
needed), then scans DECISIONS.md for anything logged on this topic.
Finding nothing, it shows you the proposed entry and waits for
confirmation:

```
### DEC-003 — 2026-07-16 — Cap streak freezes at one per month

Context:
Testing showed unlimited freezes made the streak feel meaningless:
after two weeks, missed days stopped feeling like they mattered.

Decision:
Limit to one freeze per calendar month per habit.

Alternatives considered:
- Unlimited freezes, rejected. Undermines the accountability that
  makes a streak worth keeping in the first place.
- No freezes at all, rejected. One missed day shouldn't erase weeks
  of consistency; that's the whole reason this feature exists.

Disposition: Active
Brief version: v1.1.0
```

Confirm it, and `decide` writes and commits it immediately: unlike
CONTEXT.md and SESSIONS.md, decisions aren't batched to the end of the
session.

### Staying oriented across sessions

A few sessions later, `wrap-up` rewrites `memory/CONTEXT.md` from scratch:
capped at 40 lines, so it's fast to read next time:

```
[2026-07-16] [v1.1.0] Streak freeze shipped and capped at 1/month.

## Current focus
Watching real usage of the freeze cap before considering rollover.

## Active blockers
None

## Open questions
- ITEM-001: Should an unused monthly freeze roll over to the next month?
  Status: Open; revisit once usage data is in.

## Recently completed
- Daily habit logging and streak counting shipped and in daily use.
- Streak freeze shipped. DEC-002: streaks stored locally, no sync
  between devices. DEC-003: freezes capped at one per month.
```

Open a new conversation later, and session-start reads BRIEF.md,
CONTEXT.md, the DECISIONS.md index, and the last three SESSIONS.md entries
before responding to anything: "where were we?" is answered before you
ask.

In a long session, Claude Code may compact the conversation (replace it
with a summary). A summary keeps what was done but tends to lose how CAMP
says to do it: branch rules, closing plans, which skill writes which memory
file. After a compaction, ask the agent to re-read `AGENTS.md` in full
before carrying on. AGENTS.md already treats drift in a long thread as a
cue to re-run session start; compaction is the clearest case of it.

---

## Keeping projects in sync

Running CAMP across more than one project? `projects-sync.sh` pushes
AGENTS.md, HOW-TO-USE.md, the memory schemas and brief template, the four
skills, the plan-writer hooks, the subagent-model-policy hook, and the
memory-ID CI check and its script out to every registered project: so a
fix made here doesn't have to be copied by hand into each one.

```bash
cp projects.example.txt projects.txt
# then add one absolute project path per line
```
> Registers which projects get synced. `projects.txt` is gitignored:
> machine-specific. `project-init.sh` also registers a project here
> automatically the moment you scaffold it, so you only need this step for
> projects that existed before you started using this template.

```bash
./projects-sync.sh
```
> Copies AGENTS.md, HOW-TO-USE.md, `memory/BRIEF-TEMPLATE.md` and the
> three `memory/*-SCHEMA.md` files, and the four skills into
> `.claude/skills/` in every registered project, syncs
> the plan-writer hook scripts, the Claude-Code-only subagent-model-policy
> hook, `.github/workflows/memory-id-check.yml` and
> `scripts/check-memory-ids.sh`, and patches (or creates, if
> missing) `.claude/settings.json` so the hooks
> stay registered. AGENTS.md is copied last, and is left as-is if any
> other file failed, so its version line never claims files the project
> did not receive. Warns if files would change without a version change
> (see "Versioning the template" below). Commits the changes in each
> project automatically.

`projects-sync.sh` also refreshes each project's local `.camp-version` file
with the template's current commit and branch (its channel, see "Release
channels" below), but only when the source's `origin` is the `template_repo`
the project already records. Syncing from another clone (such as a
development fork) leaves the file alone and says so, so the project is not
left looking permanently behind.

`AGENTS.md`'s session-start protocol runs `scripts/check-template-update.sh`
at most once a week. It compares the project's AGENTS.md version with the one
on its channel (read from a local template repo through git, or from GitHub;
other hosts are skipped), and the synced commit with the channel's latest
commit. It prints one low-key, non-blocking note if the channel has a newer
version, or has changed since the last sync under the same version. If the
version can't be read, it prints the plain "behind the template" note. It
prints nothing when the project is current or newer. It never asks a question,
always exits 0, and is silent if it can't run at all (no network, no
credentials, no `.camp-version` yet).

`projects-sync.sh` exits 1 if it printed any ERROR line (a missing template
file or a missing project folder), otherwise 0. Errors do not stop the sync.
Version-bump warnings are only warnings and do not change the exit status.

```bash
./projects-sync.sh --dry-run   # preview changes, write nothing
./projects-sync.sh --no-commit # sync files but leave the commit to you
./projects-sync.sh --only ~/projects/my-project  # sync one project, ignoring projects.txt
```
> `--only` takes the path of a single existing CAMP project (it must have a
> `memory/` folder) and does not need it to be registered. It combines with
> `--dry-run` and `--no-commit`.

### Upgrading

`CHANGELOG.md` lists what changed in each release and what an existing
project needs to do. Read the entry for the new version before you sync.

### Release channels

A branch of the template repo is a channel. `main` is the release channel.
`dev` is the pre-release channel, and its AGENTS.md carries a `-dev` version.
Each project's `.camp-version` records the channel it follows as
`template_branch` (`main` when the field is absent). `project-init.sh` and
`projects-sync.sh` write it from the branch checked out in the template clone
they run from.

To follow `dev`, clone CAMP, run `git switch dev` in that clone, then run
`project-init.sh` or `projects-sync.sh` from it as usual. To go back to
releases, sync from a clone on `main`. A sync from another branch of the same
template repo prints "CAMP channel switched from X to Y." A sync from a
different repo leaves `.camp-version` as it is.

The weekly check watches the project's own channel, so a project on `dev`
is told about `dev` changes and a project on `main` only about releases.

### Versioning the template

The first line of AGENTS.md records the CAMP version, for example
`# AGENTS.md — CAMP v2.0.0 (2026-10-18)`. Every sync and every new
project gets it, so reading that line in any project tells you which
template files it has.

When you maintain the template, bump the version whenever you change
anything `projects-sync.sh` or `project-init.sh` ships, and set the date
to the day of the change:

- **MAJOR** when existing projects must adopt something: a new memory file
  format, a new rule they have to follow, a changed plan status.
- **MINOR** for new rules, files or checks that need no action from a
  project.
- **PATCH** for wording only.

To cut a release:

1. Drop the `-dev` suffix from the AGENTS.md version and set the date.
2. Add an entry to `CHANGELOG.md`: what changed, and what an existing
   project has to do.
3. Apply the template files to `main` and commit.
4. Apply the same release to `dev`. Projects on the `dev` channel only
   compare against `dev`, so without this step they are never told the
   release is out.
5. Tag the release commit on `main` with an annotated tag named after the
   version, and push the tag (`git tag -a v2.0.0 -m "CAMP v2.0.0"`, then
   `git push origin v2.0.0`). A tag marks exactly which commit was the
   release, and GitHub lists it under Releases. Do not move a tag once it
   is pushed: a later fix gets a new version.

A development clone of the template carries a `-dev` suffix (for example
`v2.0.0-dev`) between releases, so a project synced from it is not
mistaken for a release. Drop the suffix when the changes are applied to
the template itself. On the template repo, the `dev` channel carries the
`-dev` version and `main` the release version. The `-dev` version does not
change between dev publishes, only when a release is cut, so two projects on
the `dev` channel can show the same version with different files; session
start's template check (step 7) compares commits to tell them apart.

`projects-sync.sh` checks the rule for you: if it would change a
project's files and the project already has the same version as the
template, it warns that the version needs a bump. It only warns, so a
sync that repairs files edited by hand still goes through. A `-dev`
source never warns.

The version says which template files a project has, not whether its
memory files have adopted a new format. A project synced to a new MAJOR
version may still have memory files in the old format until its next
sessions rewrite them, so a tool reading those files should check the
files themselves.

---

## Platform specifics

<details>
<summary><b>Claude Code</b>: full native support</summary>

CLAUDE.md (symlinked to AGENTS.md) is read natively, skills auto-discovered,
memory files read/written directly on the local filesystem. Invoke skills
via slash command or let Claude match them automatically.

</details>

---

## Further reading

- **HOW-TO-USE.md**: the four files and skills, day to day.
- **memory/\*-SCHEMA.md**: exact format spec per memory file.
- **AGENTS.md**: the full protocol.

---

## License

MIT: see [LICENSE](./LICENSE).
