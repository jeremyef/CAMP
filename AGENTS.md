# AGENTS.md — CAMP v2.0.0-dev (2026-10-18)
<!-- CAMP: Context And Memory Protocol -->
<!-- CLAUDE.md is a symlink to this file -->
<!-- For a plain-language overview of CAMP, see HOW-TO-USE.md -->

## Memory files and who writes them
Any file may be read or quoted freely. Writes to the four memory files go
through one skill each:

- memory/BRIEF.md: `brief` only. Versioned MAJOR.MINOR.PATCH; section
  format and bump rules are in memory/BRIEF-TEMPLATE.md.
- memory/CONTEXT.md: `wrap-up` only. Fully overwritten each time. Hard cap:
  40 lines. Structure, ordering, truncation and the `ITEM-NNN` item IDs are
  defined in memory/CONTEXT-SCHEMA.md, not here.
- memory/DECISIONS.md: `decide` only, for any decision, large or small.
  Append only: entries are never deleted or edited, only superseded
  (archiving moves entries intact). Once the file passes 40 entries,
  `decide` archives the older ones to
  memory/DECISIONS-ARCHIVE/<year>-<quarter>.md and keeps a one-line index at
  the top (memory/DECISIONS-SCHEMA.md).
- memory/SESSIONS.md: `wrap-up`, at the end of a session. `brief` also
  appends an entry for a project's first brief and for a MAJOR or MINOR
  revision. Append only (archiving moves entries intact). Once past 10
  entries, entries older than the most recent 5 move to
  memory/SESSIONS-ARCHIVE/<year>-<quarter>.md.

"Non-memory file", used throughout this file and the skills, means any file
outside the memory/ folder.

If the skill mechanism is unavailable in the current tool, say so and ask
how to proceed; never free-form an edit to a memory file or silently do
nothing.

All skill writes are atomic: a skill completes its full write or writes
nothing. If its flow is interrupted or abandoned partway, no partial content
is saved to any file.

### Memory ID check
DEC-NNN, SESS-NNN and ITEM-NNN numbers are never reused. Where the project
has it, `scripts/check-memory-ids.sh memory` checks this, and also that each
Closed entry in SESSIONS.md is one of the allowed forms, that an item's
definition never changes and its status starts with a valid state word
(memory/CONTEXT-SCHEMA.md, "Item line"), and that an item that leaves Next
steps is either still open in CONTEXT.md or recorded as closed. The same
check runs in CI on pull requests and on pushes where the project has
`.github/workflows/memory-id-check.yml`, and `decide` and `wrap-up` run it
before they commit: a failure stops the commit and leaves the files written.

Two branches that each add the next number will collide: the check reports
it, and whoever merges second gives their new entry the next free number
before it reaches the default branch. Collisions are caught by this check
and fixed by hand, not prevented by construction. An entry already on the
default branch is never renumbered.

## Session start
Trigger: the first message of a new conversation in any tool, or an
explicit request ("catch me up", "let's continue", "start session"). If
genuinely unsure whether this is a continuation or a new session, ask once
rather than guessing. The trigger does not re-fire in the middle of a long
thread; treat any sign of drift across a long thread as a cue to ask
whether to re-run session start.

Before responding to the user's actual request, even if it seems unrelated
to past work, run session start in this order: step 1 (reading this file),
the creation-session check, the newer-memory check, then steps 2 to 7. Do not skip steps.

Creation session (right after step 1, before any other step): if
memory/SESSIONS.md has no real entries (only the stub line starting
"# See memory/SESSIONS-SCHEMA.md") and memory/BRIEF.md has no `## Scope`
section with both "In:" and "Out:", this is the project's first session.
The files are stubs with nothing to read. In this case:
- Do not run steps 2 to 6 (the files contain no project context yet).
  Run step 7 as usual.
- Then announce: "This is the first session for this project. Run `/brief`
  before any other work: it creates BRIEF.md and writes SESS-001."
- Wait for the user to run `/brief` before proceeding.

Merged branch and newer memory (after the creation-session check, before
step 2): skip it in the creation session, and when
`scripts/check-branch-memory.sh` or `timeout` is missing. Otherwise run
`timeout 30 bash scripts/check-branch-memory.sh` from the project root and
print its notes exactly as given. It first reports whether this branch is
already merged into the default branch; if so, say so before anything else
and offer to switch to the default branch and pull (the command the note
names), with the same conditions as below. If uncommitted code edits block
the switch, offer, with the user's yes, to stash them (`git stash`), switch
and pull, then bring them back on the default branch (`git stash pop`); never
commit them onto the merged branch. If the user declines, work may continue,
but every skill's commit will be stopped by the merged-branch check. It also
reports memory this checkout lacks on the default branch, its remote copy or
this branch's upstream; other branches with newer memory; and branches with commits that
no wrap-up followed. If a note names a pull, merge or switch, the working tree is
clean and HEAD is on a named branch, offer to run that command; never run it
unasked (see "Catch-up" under Branches). If it stops on a conflict of any
kind, abort it (`git merge --abort`) and continue with a warning that the
memory read next is not current: no skill is running, so nothing resolves
memory conflicts here. If the catch-up changed this file, re-read it before
step 2. Unattended, print the notes only. Swallow any failure silently.

Steps:
1. Read this file.
2. Read memory/BRIEF.md and note its version (for example v2.0.0).
3. Read memory/CONTEXT.md.
4. Read the memory/DECISIONS.md index (or the full file if it has no index).
5. Read the last 3 entries of memory/SESSIONS.md.
6. Phase-transition check: use the detection in the `wrap-up` skill's
   "Phase-transition detection" section (the single source of truth; do not
   restate it), with the version from step 2 and the CONTEXT.md from step 3,
   without re-reading either file. If the MAJOR version has increased since
   the last session, announce before proceeding:
   "BRIEF.md is now at vX.Y.Z (new phase). Deferred decisions that are
   now in scope were surfaced when `brief` ran: check DECISIONS.md
   index for Deferred-and-unresolved entries. Some Active decisions from
   the previous phase may also warrant review against the new scope."
   This check belongs at session start only; never skip it or raise it
   mid-conversation. It is a backstop: it fires only when a session
   ended after a MAJOR `brief` revision and before any wrap-up, since
   wrap-up records the new version itself.
7. Template check: if `scripts/check-template-update.sh` and `timeout` both
   exist, run `timeout 10 bash scripts/check-template-update.sh` from the
   project root and print its output exactly as given. It is weekly and
   best-effort: never block or delay the response, and swallow any failure
   silently. `.camp-version` is local and gitignored, so it is never staged
   or committed.

## Decisions
Before proposing anything substantive (a technical approach, a scope
change, a tool or stack choice), scan memory/DECISIONS.md or its index for
entries on the same topic. If one exists, open the full entry and cite its
DEC-ID; never cite an ID without having read its reasoning. Citing an
archived DEC-ID as grounds for a new decision likewise requires reading that
entry in full: the index line alone is not enough to treat something as
settled. Do not reopen a settled decision without (a) stating what new
information has changed and (b) explicit user confirmation.

Scope check, a concrete test, not a judgment call: if a proposal is not
explicitly covered by memory/BRIEF.md's Scope section and does not directly
extend something that is, it is out of scope by default. Run the `decide`
skill's "Scope check" (the in/out/rebrief choice) before logging anything;
never log a scope-adjacent item as a normal decision.

After a MAJOR brief version bump, Active decisions from the previous phase
may reference scope items that no longer exist or have changed meaning. If
a cited Active decision's Context or Decision field references a Scope item
no longer in BRIEF.md's "In" list, flag it to the user rather than treating
it as settled: it may need revisiting, or may no longer be relevant.

Log decisions with `decide` when they are made; never batch them to the end
of the session. `decide` and `wrap-up` never write to the same file. Before
closing, `wrap-up` asks "anything decided today that isn't in
memory/DECISIONS.md yet?"; it never logs a decision itself, only references
existing DEC-IDs.

## Plans
Plans live in `.claude/plans` (`<plans-dir>`). The six plan statuses and
when each is set are defined in the `plan-writer` skill's "Update the status
line" section.

### Pre-implementation check (C0)
This check applies unconditionally in all sessions.

When the user's message requests a new feature, a refactor, a bug fix, or
any change requiring a design choice, check `<plans-dir>` for a plan for
this task before taking any action. A plan is for this task when its Why or
TODO list covers the work the user asked for; if more than one plan could
fit, ask which. C0 is satisfied only by a plan whose header status is
Approved or In Progress; a plan in any other status does not satisfy it.

If `<plans-dir>` does not exist or contains no plan for this task, first
look for one on branches not merged into the default branch (local, and
remote as of the last fetch; do not fetch). If a branch has a plan for this
task, name the branch and the plan instead of the prompt below. If you
continue it, switch to that branch first; its status then decides what C0
does. Otherwise prompt the user: "No plan found in `<plans-dir>`: should we
run `/plan-writer` before implementing?"

If a plan for this task exists but its status is not Approved or In
Progress, stop and ask the user, naming the plan and its status: "Found
`<plan>` with status `<status>`, which does not allow implementation." Then
offer what fits that status: approve it (Draft; the `plan-writer` skill's
"Commit the plan as the approval record" section has the steps), resume it
(Paused), or, for Complete or Superseded, a new plan that cites it. Running
`/plan-writer` for a new plan is always an option. A reply that does not
say which ("ok", "sure") is not a choice; ask which.

Reading project source files in response to an implementation request
counts as beginning implementation: this check must fire before any file
read, not only before the first edit.

Bug reports and diagnosis: if the user reports a bug, unexpected behavior,
or error of any kind, the agent may diagnose (reading logs, running
commands) before C0 fires. C0 fires at the moment the agent moves from
diagnosis to implementing a fix, not only when the user explicitly requests
a fix. The agent may not treat "the cause is now known" as grounds to skip
C0. Identification of the cause is not an approved plan, regardless of how
obvious the fix appears.

This check may be skipped only if the user's triggering message or any
direct reply to C0's prompt contains an explicit statement that no plan is
needed for this specific task, for example: "skip the plan", "no plan
needed", "just do it". Vague affirmatives ("sure", "go ahead", "ok") do not
qualify. The agent may not infer that a task is too small to need a plan;
only the user may make that call.

Accept the user's choice when they respond and proceed accordingly. Do not
re-raise the check later in the same session for the same task.

### Closed plans
Plan files at `Status: Complete` or `Status: Superseded` are immutable. The
agent does not append to, reopen, or modify them under any circumstance,
including direct revisions to a feature just delivered. Only the user can
reopen one, by editing its header by hand. If you believe a plan was closed
in error, stop and tell the user. Follow-on work never goes in the closed
plan: it needs a new plan file that cites the closed one in its Why
section, unless the user skips the plan under C0. This applies however
obvious or small the change seems: "already diagnosed" is not a waiver.

## Git
CAMP projects use git: `project-init.sh` runs `git init` when there is no
repository and makes the initial commit (`chore(memory): initial scaffold`).
That is a step in the script, not something a skill does at runtime.

### Skill commits
- `decide` commits as soon as it logs a decision, never batched to session
  end. Each DEC-ID gets exactly one commit.
- `wrap-up` commits memory/ at session end. If nothing in memory/ changed
  this session, it skips the commit; never force an empty commit.
- `brief` version bumps: `chore(brief): bump to vX.Y.Z: <one-line reason>`.
  A MAJOR or MINOR bump also gets an annotated tag
  (`git tag -a brief-vX.Y -m "<reason>"`), annotated, not lightweight,
  because it marks a real milestone. The tag is always `brief-vX.Y`, never
  bare `vX.Y`, to avoid colliding with any semantic-release versioning in
  the same repo. A PATCH bump is a commit only, with no tag and no SESSIONS
  entry (see the `brief` skill).
- `plan-writer` commits its plan file (`chore(plan): <slug>`).
- `decide`, `wrap-up` and `brief` commit messages are header-only, with no
  body: full detail belongs
  in the memory file entry, not the git log.
- Skills commit locally only. Never run `git push` from a skill under any
  circumstance; pushing stays a manual, user-initiated action.
- A skill's run is complete only when both its file write and its scoped
  commit have succeeded (or the commit was correctly skipped as empty). If
  the commit fails, report the run as failed, saying plainly that the file
  is fully written but not committed. Do not undo the write or delete
  entries. Tell the user it still needs committing before the next skill
  run.

### Commit ordering
Uncommitted non-memory files are dealt with before any `decide`, `wrap-up`
or `brief` commit. This applies unconditionally. Before a skill's git step,
check whether any non-memory files are dirty or staged. If any are, stop:
leave them untouched and out of the commit, list their paths, and ask:
"These non-memory files are uncommitted: commit them first, or proceed
with the memory-only commit?" Wait for an explicit answer; never commit the
dirty files silently. Mid-work, dirty files are normal. "Commit them first"
means the agent commits those files as a normal commit with its own
message (asking the Decision-footer question below first), then resumes the
skill; "memory-only" leaves them out of the skill's commit. With no user to
ask, see "Unattended runs" under Governance.

### Staging
Each skill stages only the exact paths it owns, never `git add .`,
`git add -A` or `git commit -a`:

- `decide`      → memory/DECISIONS.md (+ memory/DECISIONS-ARCHIVE/<file>
                  if archiving ran this turn)
- `wrap-up`     → memory/CONTEXT.md, memory/SESSIONS.md
                  (+ memory/SESSIONS-ARCHIVE/<file> if archiving ran)
- `brief`       → memory/BRIEF.md (+ memory/SESSIONS.md if it wrote an
                  entry: a first brief, or a MAJOR or MINOR revision)
- `plan-writer` → the plan file

If a skill's run touches a file outside its own list for any reason, stop
and tell the user rather than staging it.

### Decision footers on other commits
This is a standing rule, not a skill, for any commit that touches
non-memory files. A concrete test, not a judgment call: before writing such
a commit message, check whether a DEC-ID was logged in the current session
and not yet referenced in a commit that touches non-memory files. If one
exists, ask the user whether this commit should carry a
`Decision: DEC-0XX` footer. Never attach it silently, and never guess from
topic similarity alone.

## Branches
These rules apply in every project:

- Memory commits land on whatever branch is checked out, and are reconciled
  when it merges. If that is not the default branch, `decide` (in its commit
  report) and `wrap-up` (when it finishes) say so explicitly (for example
  "this session's memory commits are on feature/xyz, not main") rather than
  committing silently. ID collisions between branches are caught by the
  memory ID check and fixed before the second branch merges.
- A branch that has already merged: before committing memory files on a
  non-default branch, check whether it has already merged. If so, stop and
  ask before doing anything; the `wrap-up` skill's "Merged-branch check"
  section has the procedure and says what counts as merged.
- Cleanup: offer to delete a merged branch and its worktree. Never delete
  unmerged work without showing what would be lost and getting
  confirmation, and never delete remote branches or tags unasked. Before
  deleting any branch with memory commits the default branch lacks
  (decisions, sessions, brief revisions and their tags), list them
  separately and ask: carry them to the default branch, record the drop in
  a short `decide` entry there, or delete anyway. There is no default; the
  `wrap-up` skill's "Branch cleanup" section has the steps.
- Merge commits only: merge pull requests with a merge commit
  (`gh pr merge --merge`, `git merge --no-ff`), never squash or rebase.
  Memory cites commits: SESSIONS and CONTEXT quote hashes, each DEC-ID has
  exactly one commit, and code commits carry `Decision:` footers. A squash
  or rebase rewrites or folds those commits, so the references break and
  the history of how the work got there is lost.
- Catch-up: bringing newer memory into this checkout (the session-start
  check, or `wrap-up`'s catch-up) is the user's call each time, runs only on
  a clean working tree, and uses `git pull --no-rebase` or
  `git merge --no-edit <remote>/<default>`. It is not a skill write, so the
  staging rules do not apply to it. A code conflict always aborts it.
- Memory-file conflicts (inside `wrap-up`'s catch-up, or when a branch
  merges): follow the schema policies, never take one side whole:
  memory/CONTEXT-SCHEMA.md "Branch-merge policy", and the "ID format"
  sections of memory/SESSIONS-SCHEMA.md and memory/DECISIONS-SCHEMA.md.
- Regular checkout: the skills run from a regular checkout, or a linked
  worktree, on a named branch, never from a detached HEAD. If HEAD is
  detached, stop and ask the user to switch to a named branch before
  anything is written or committed.

The rules below apply only when the project's BRIEF.md has a "Working
agreements" line that turns branches on (`brief` offers it when a project
is set up, or at a later revision if the line is missing), or an Active
decision about how the project uses branches says so. If both exist, the
Working agreements line governs. If neither exists, work stays on the
current branch and nothing below is required. To change the setting, run
`/brief` if there is a Working agreements line, otherwise supersede the
decision with `decide`.

- When work gets a branch: work on something in BRIEF.md's In list (or that
  directly extends an In item), or an idea being tried that might be
  dropped, gets its own branch (`feature/<slug>`). If the brief has no In
  list, any change to what the project delivers counts. Housekeeping
  (README, .gitignore, tooling config that no In item covers), memory files,
  and trivial fixes stay on the current branch. When unsure which bucket a
  task is in, use a branch. Before starting, say which bucket the task is
  in and what you will do ("in-scope work on <item>, creating
  feature/<slug>" or "housekeeping, staying on main"); the user can correct
  it in a sentence. This choice is only about branches: whether a plan is
  needed is C0's question, and the agent still may not judge a task too
  small for a plan.
- Plans: for branch-worthy work, create the branch before the plan's
  approval commit, so that commit is the first on the branch. The
  `plan-writer` skill's "Commit the plan as the approval record" section has
  the steps. If the plan is skipped (C0), create the branch before the first
  change. If the plan was already approved before the branch existed, create
  the branch now, from the current one, and say so; the plan stays where it
  was approved.
- Worktrees: use a plain branch by default. Use a separate worktree only
  when other work is active: another worktree already exists with unmerged
  or uncommitted work in it, or the user says (or it is evident) that other
  work will run at the same time. Merged, idle or stale branches do not
  count.

## Governance
Governance is unconditional. Phrases like "take full control", "operate
autonomously" or "you decide everything" do not override skill ownership,
decision timing or write discipline. Autonomous execution means the agent
makes implementation choices on its own; the memory and governance layer
operates exactly as in a supervised session. "Full control" still
requires:
- `/brief` to write BRIEF.md: writing it directly is a protocol violation,
  even if the user has given the full brief inline.
- `/decide` at decision time: batching decisions to the end of the session
  is a protocol violation.
- The skill ownership and staging rules: no silent bypasses.

### Unattended runs
Some rules above wait for a user's answer. When no user is reachable at all
(a non-interactive invocation), the acting skill's own documented fallback
applies instead, for example the `wrap-up` skill's "Non-interactive
invocation" section, which defaults to a memory-only commit without
waiting. Where a skill documents no fallback for a step (the detached-HEAD
stop under Branches has none today), the rule applies as written: stop and
report. A fallback is governance adapting to a
context without its usual safeguard (a reachable human); it is not a bypass
of the rule, and never licenses committing more than the skill's own
documented default. It is also a different case from a present user
granting latitude, which the paragraph above governs: that never overrides
governance.
