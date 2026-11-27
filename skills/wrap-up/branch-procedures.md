# wrap-up: branch procedures

Read by the `wrap-up` skill at the steps that point here; `decide` and
`brief` also read "Merged-branch check" at their commit step. Each section
runs only on a branch other than the default branch.

## Pull request order
Wrap-up is the last thing in a sitting. On a branch other than the
default branch, where `gh` is installed and the remote is on GitHub, look for
an open pull request for this branch (`timeout 10 gh pr view --json
number,state`; anything other than OPEN, or an error, means none). If one is
open, ask: "PR #N is open. Will it be merged in this sitting?"
- Yes, and the working tree is clean with nothing unpushed (`git rev-list
  --count @{upstream}..HEAD` is 0): stop before writing anything and suggest
  merging first, so this session's record covers the merge and whatever
  follows it. The user merges, or, with an explicit yes, run `gh pr merge <N>
  --merge` (never `--squash`, `--rebase` or `--delete-branch`). Then wrap-up
  runs again where the default branch is checked out. If another worktree
  holds the default branch, say which folder and stop: git will not check
  out a branch another worktree holds. Otherwise `git switch <default>` and
  `git pull --no-rebase`, then start wrap-up again. Nothing drafted on this
  branch is carried across.
- Yes, but there is uncommitted or unpushed work: say what the pull request
  would not contain, and ask whether the user wants to commit and push it
  first (the user pushes; skills never push), then check again, or to carry
  on wrapping up here.
- No: carry on here. Next steps record the merge as waiting (see "Drafting
  CONTEXT.md's new content").

## Merged-branch check
The aim: do not commit memory files onto a branch whose work is already merged.
Run this at the commit step, just before staging, on any branch that is not the
default branch; `decide` and `brief` do the same at their commit step. It is
a backstop: session start already reports a merged branch and offers the
switch, so this catches a merge that happened during the session, or a
switch the user declined. The memory files are already written by then, so
stopping leaves them written and uncommitted. Never carry them to another
branch: they were drafted from this branch's memory and would replace newer
memory on the default branch.

Find the default branch once and reuse it, including for the stale-branch list:
the branch `origin/HEAD` points to; if that is not set, `main` or `master` when
exactly one of them exists on the remote (locally, if there is no remote);
otherwise ask once (unattended: skip the check and say so in the closing line).
The remote is `origin`, or the only remote if there is just one; with several
and none called `origin`, ask once (unattended, as above). Below,
`<remote>/<default>` means the remote's copy of the default branch, or the local
default branch if there is no remote.

If a remote exists, start with `git fetch --prune <remote>`. Run every network
command with a time limit (`timeout 10 <command>`). A command that is missing, errors or
times out counts as "could not run", never as "no" (but `--is-ancestor` exiting 1
is a real "no", 128 is an error, and `gh pr view` saying "no pull requests found"
is a real "no"): carry on with what is local and say so in the closing line.

The branch is merged if any of these says so:
- its tip is contained in `<remote>/<default>` (`git merge-base --is-ancestor
  HEAD <remote>/<default>`; test the remote's copy, not your local default
  branch, which may be behind). A brand-new branch with no commits is contained
  too, so if this is the only sign, ask whether the branch is simply new and
  carry on if it is;
- its remote copy is gone after the prune
  (`git for-each-ref --format='%(upstream:track)' refs/heads/<branch>` shows
  `[gone]`), which usually means the pull request merged;
- `gh pr view --json state` says MERGED (when `gh` is installed and the remote is
  on GitHub), which also catches squash and rebase merges;
- its tip is contained in the local default branch (`git merge-base
  --is-ancestor HEAD <default>`), which catches a merge made locally and not
  yet pushed. A brand-new branch is contained here too, so treat it
  as in the first bullet.

This check is best effort. It cannot see a squash or rebase merge, or a merged
branch that has gained commits since, when the remote branch was kept and `gh` is
missing, a merge into a fork's upstream, work done in another clone, or anything
when the fetch fails. The closing line names the branch
and the result of the check, so a miss is visible.

If the branch is merged, stop before staging anything and say so. List the
branch's commits that the default branch does not contain (`git log
<remote>/<default>..HEAD`), so work added after the merge is visible. Leave
the written memory files as they are and tell the user the way forward, in
this order:
1. Discard the memory files written here (`git restore` on those paths, and
   delete any new file this run created, such as a DECISIONS-ARCHIVE file;
   only with the user's explicit yes). They must go first: uncommitted files
   come along on a switch, or make git refuse it.
2. If uncommitted code edits remain, they also block the switch: with the
   user's yes, stash them (`git stash`). Never commit them onto the merged
   branch.
3. Switch to the default branch (`git switch <default>`, then
   `git pull --no-rebase` if there is a remote), or use the folder of the
   worktree that holds it. If step 2 stashed edits, bring them back here
   (`git stash pop`).
4. Run the skill again there (wrap-up, or `decide` for the same decision, or
   `brief` for the same revision), so it writes from the default branch's
   memory.
Never discard, stash, switch or carry anything unasked. If the user says no to
step 1 or 2, stop and leave everything as it is.

## Branch cleanup
After switching away from a merged branch, offer to tidy up the branch you
left; never act unasked.

Before deleting any branch, here or whenever the user asks, list the memory
commits it holds that the default branch lacks (`git log
<remote>/<default>..<branch> -- memory/ ':(exclude)memory/*-SCHEMA.md' ':(exclude)memory/BRIEF-TEMPLATE.md'`),
by the IDs in their subjects, and any `brief-vX.Y` tags on those commits (`git
tag --points-at <commit>`). If there are any, ask what to do with them, with no
default:
- (a) carry them to the default branch: each decision re-logged there through
  `decide` with a new number, its Context naming the original; the sessions
  summarised in the next wrap-up there; a brief revision re-run through
  `brief`, after asking whether to delete the local tag that would block its
  `git tag` (never a remote tag);
- (b) record the drop: a short `decide` entry on the default branch saying
  what was tried and why it was dropped;
- (c) delete anyway.

To delete: remove the worktree first if it has one (`git worktree remove
<path>`), never the one this session is standing in; if git refuses because it holds
untracked or modified files, do not use `--force`: say what it holds and ask.
Then delete the local branch with `git branch -d <branch>`. If that refuses (for
example after a squash merge), or the user says the work is abandoned, show the
commits that would be lost (`git log <remote>/<default>..<branch>`), say whether the pull request was merged, and use
`git branch -D <branch>` only after an explicit yes. Never delete a remote branch;
if the user asks, mention GitHub's "automatically delete head branches" setting.
