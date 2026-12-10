# Changelog

What changed in each CAMP release, and what an existing project needs to
do. The version is the first line of a project's `AGENTS.md`.

## v2.0.0 (2026-12-09)

### What to do in an existing project

1. **Sync it.** Run `projects-sync.sh` (or `project-init.sh --existing`)
   from a clone of this release. That copies the new scripts and skill
   files, updates the CI workflow, and rewrites the hook commands in
   `.claude/settings.json` so the hooks work from any folder.
2. **Delete `.cursor/` if you like.** Cursor support is removed. A
   project's existing `.cursor/` folder, and any `.cursor` lines in its
   `.gitignore`, are left exactly as they are and no longer get updates.
   Using Cursor as an editor is unaffected.
3. **Answer the Working agreements question.** The next time you run
   `/brief`, it asks whether the project uses feature branches and records
   the answer in BRIEF.md. Until then, no branch rules apply.
4. **Merge pull requests with a merge commit** (`gh pr merge --merge` or
   `git merge --no-ff`), not squash or rebase. Memory files quote commit
   hashes, and squashing breaks those references.

Existing memory files do not need converting. The new formats below apply
to entries written from now on.

### New

- **Tracked items.** Open questions, blockers and next steps get stable
  `ITEM-NNN` IDs and a status that starts with a state word (Open, In
  progress, Waiting on, Blocked on). An item's definition never changes;
  when it is finished, the session entry's `Closed:` field records how,
  in a fixed set of forms. CONTEXT.md's cap rises from 30 to 40 lines.
- **Memory ID check.** `scripts/check-memory-ids.sh` checks that DEC,
  SESS and ITEM numbers are never reused, that `Closed:` lines use the
  allowed forms, and that items are not silently dropped. The skills run
  it before they commit, and the CI workflow runs it on pull requests and
  pushes.
- **Plan statuses Paused and Superseded.** Six statuses in all: Draft,
  Approved, In Progress, Paused, Complete, Superseded. Complete and
  Superseded plans can no longer be edited.
- **Version marker.** The first line of AGENTS.md records the CAMP
  version. `projects-sync.sh` warns when it would change a project's files
  without a version change.
- **Release channels.** `main` is the release channel and `dev` the
  pre-release channel. `.camp-version` records which one a project follows,
  and session start checks weekly whether that channel has moved on.
- **Branch checks at session start.** Session start reports when the
  current branch has already merged and offers to switch, and notes newer
  memory on other branches or commits that no wrap-up followed.
- **Decisions archive and index.** Once DECISIONS.md passes 40 entries,
  `decide` archives older ones by quarter and keeps a one-line index at
  the top.

### Changed

- **Pre-implementation check.** Only a plan marked Approved or In Progress
  lets implementation start. Otherwise the agent names the plan and its
  status and asks. It also looks for a matching plan on unmerged branches.
- **Plans end at "ready to merge".** When work goes through a pull
  request, the merge, deploys and checks after a deploy are not plan
  steps. The plan is marked Complete before the merge.
- **Waiting is not Paused.** A plan stays In Progress while the agent
  waits for your answer.
- **Brief versions.** MAJOR only when you say a revision starts a new
  phase; MINOR for any other change in meaning; PATCH for wording.
- **Uncommitted files at a skill's commit.** These are normal mid-work.
  The skill asks whether to commit them first or make a memory-only
  commit.
- **Hooks work from any folder**, including subfolders and linked
  worktrees.
- **Subagent hook.** An explicitly named Opus agent is now allowed. A
  missing model and Fable are still blocked.
- **`wrap-up`** is reordered (merge the pull request first, then catch up
  from the default branch) and its branch-only steps moved to a separate
  reference file.
- AGENTS.md and the four skills were restructured for length and
  cohesion. No rule was dropped by accident; every rule is accounted for.

### Removed

- **Cursor support.** `project-init.sh` no longer scaffolds `.cursor/`
  and rejects `--cursor`; `projects-sync.sh` no longer updates Cursor
  hooks or skill copies.
- **Claude.ai support** (documentation only). Claude Code on the web is
  still supported.

## v1.2 (2026-06-28)

The last release before v2.0.0.
