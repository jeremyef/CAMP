#!/usr/bin/env bash
# Usage: bash scripts/check-branch-memory.sh [--current]
#
# Branch memory check. AGENTS.md's session-start pre-check runs it
# with no argument; wrap-up runs it with --current before drafting.
# Prints zero or more "Note:" lines and always exits 0. It never merges,
# pulls or changes anything except the remote-tracking refs a fetch updates.
#
# Definitions:
#   memory          memory/ except the schema and template files that
#                   projects-sync.sh commits (*-SCHEMA.md, BRIEF-TEMPLATE.md)
#   wrap-up commit  a commit that changes memory/SESSIONS.md or
#                   memory/SESSIONS-ARCHIVE/
#
# Reports:
#   (1) the default branch (its remote copy when there is a remote) has memory
#       this checkout lacks: pull it (on the default branch) or merge it in
#   (2) the checked-out branch's own upstream has memory it lacks
#   (3) another unmerged local branch has memory newer than this checkout's
#       newest memory commit
#   (4) a branch has non-merge commits that no wrap-up commit follows, so a
#       session may have ended without a wrap-up. Covers the checked-out
#       branch, the default branch and unmerged local branches. Commits made
#       by projects-sync.sh ("chore(sync): ") do not count.
# --current gives (1) and (2) only: at wrap-up, the session being recorded
# always has commits after the last wrap-up.
#
# Silent (nothing printed) when: git is missing, this is not a work tree, the
# repo has no commits, it is a shallow clone, HEAD is detached, the remote or
# default branch cannot be decided without asking, or the fetch fails.

cd "$(dirname "$0")/.." 2>/dev/null || exit 0

CURRENT=false
[ "${1:-}" = "--current" ] && CURRENT=true

MEM=(memory/ ':(exclude)memory/*-SCHEMA.md' ':(exclude)memory/BRIEF-TEMPLATE.md')
WRAP=(memory/SESSIONS.md memory/SESSIONS-ARCHIVE/)

# Network calls get a time limit when timeout exists (the callers skip this
# script when it does not).
limit() { if command -v timeout >/dev/null 2>&1; then timeout 10 "$@"; else "$@"; fi; }

# names <git log range args...>: the memory commits in the range, by the IDs
# in their subjects ("SESS-012, DEC-004, brief v1.2.0"), or a count when none
# carries an ID.
names() {
  local subjects list n
  subjects="$(git log --reverse --format=%s "$@" -- "${MEM[@]}" 2>/dev/null)"
  [ -n "$subjects" ] || return 0
  list="$(grep -oE '\[(SESS|DEC)-[0-9]+\]|bump to v[0-9]+\.[0-9]+\.[0-9]+' <<<"$subjects" |
          sed -e 's/^\[//' -e 's/\]$//' -e 's/^bump to /brief /' |
          awk '!seen[$0]++' |
          awk '{ a[NR] = $0 } END {
                 if (NR > 5) print a[1] ", " a[2] ", ..., " a[NR-1] ", " a[NR] " (" NR " in all)"
                 else for (i = 1; i <= NR; i++) printf "%s%s", a[i], (i < NR ? ", " : "\n") }')"
  if [ -n "$list" ]; then
    echo "$list"
  else
    n="$(grep -c . <<<"$subjects")"
    [ "$n" = 1 ] && echo "1 memory commit" || echo "$n memory commits"
  fi
}

# merged <branch>: true when its tip is in the default branch, remote or local.
merged() {
  git merge-base --is-ancestor "$1" "$DEFREF" 2>/dev/null && return 0
  [ "$DEFREF" != "$DEFAULT" ] && git rev-parse -q --verify "refs/heads/$DEFAULT" >/dev/null &&
    git merge-base --is-ancestor "$1" "$DEFAULT" 2>/dev/null && return 0
  return 1
}

main() {
  command -v git >/dev/null 2>&1 || return 0
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 0
  git rev-parse -q --verify HEAD >/dev/null || return 0
  [ "$(git rev-parse --is-shallow-repository 2>/dev/null)" = "true" ] && return 0
  BRANCH="$(git symbolic-ref -q --short HEAD)" || return 0

  # Remote: origin, or the only remote; several with no origin is undecidable.
  local remotes
  remotes="$(git remote)"
  REMOTE=""
  if grep -qx origin <<<"$remotes"; then
    REMOTE=origin
  elif [ -n "$remotes" ]; then
    [ "$(grep -c . <<<"$remotes")" = 1 ] || return 0
    REMOTE="$remotes"
  fi

  if [ -n "$REMOTE" ]; then
    GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o BatchMode=yes}" \
      limit git fetch --quiet "$REMOTE" >/dev/null 2>&1 || return 0
  fi

  # Default branch: what <remote>/HEAD points to, else main or master when
  # exactly one exists (on the remote, or locally without one).
  DEFAULT=""
  if [ -n "$REMOTE" ]; then
    DEFAULT="$(git symbolic-ref -q --short "refs/remotes/$REMOTE/HEAD" 2>/dev/null)"
    DEFAULT="${DEFAULT#"$REMOTE"/}"
  fi
  if [ -z "$DEFAULT" ]; then
    local found=() b prefix="refs/heads"
    [ -n "$REMOTE" ] && prefix="refs/remotes/$REMOTE"
    for b in main master; do
      git show-ref --verify -q "$prefix/$b" && found+=("$b")
    done
    [ "${#found[@]}" = 1 ] || return 0
    DEFAULT="${found[0]}"
  fi
  DEFREF="$DEFAULT"
  [ -n "$REMOTE" ] && DEFREF="$REMOTE/$DEFAULT"
  git rev-parse -q --verify "$DEFREF" >/dev/null || return 0

  local list up state="" merged_note=""

  # (0) This branch is already merged: say so first, so no work
  # starts on a branch whose commits will never reach the default branch.
  # gh is asked when installed and the remote is on GitHub (it also sees
  # squash and rebase merges); otherwise git containment is the signal.
  if [ "$BRANCH" != "$DEFAULT" ]; then
    if [ -n "$REMOTE" ] && command -v gh >/dev/null 2>&1 &&
       git remote get-url "$REMOTE" 2>/dev/null | grep -q 'github\.com'; then
      state="$(limit gh pr view --json state -q .state 2>/dev/null)"
    fi
    if [ "$state" = "MERGED" ]; then
      echo "Note: this branch's pull request is merged. Switch to $DEFAULT before working: git switch $DEFAULT && git pull --no-rebase"
      merged_note=1
    elif merged HEAD; then
      echo "Note: this branch is already in $DEFAULT (merged, or new with no commits of its own). If it is merged, switch to $DEFAULT before working: git switch $DEFAULT && git pull --no-rebase"
      merged_note=1
    fi
  fi

  # (1) The default branch has memory this checkout lacks.
  if [ "$BRANCH" != "$DEFREF" ]; then
    list="$(names "HEAD..$DEFREF")"
    if [ -n "$list" ]; then
      if [ "$BRANCH" = "$DEFAULT" ]; then
        echo "Note: $DEFREF has memory this checkout lacks ($list). Pull it in first: git pull --no-rebase $REMOTE $DEFAULT"
      elif [ -n "$merged_note" ]; then
        # Already merged (note 0): merging the default branch in would make
        # it look unmerged to the merged-branch check, so do not suggest it.
        echo "Note: $DEFREF has memory this branch lacks ($list); the switch above brings it in."
      else
        echo "Note: $DEFREF has memory this branch lacks ($list). Merge it in first: git merge --no-edit $DEFREF"
      fi
    fi
  fi

  # (2) This branch's own upstream has memory it lacks (skipped when the
  # upstream is the default branch, which (1) already covered).
  up="$(git rev-parse -q --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null)"
  if [ -n "$up" ] && [ "$up" != "$DEFREF" ]; then
    list="$(names "HEAD..$up")"
    [ -n "$list" ] && echo "Note: $up has memory this branch lacks ($list). Pull it in first: git pull --no-rebase"
  fi

  $CURRENT && return 0

  # Unmerged local branches other than this one and the default branch.
  local others=() b
  while IFS= read -r b; do
    [ -n "$b" ] || continue
    [ "$b" = "$BRANCH" ] || [ "$b" = "$DEFAULT" ] && continue
    merged "$b" && continue
    others+=("$b")
  done < <(git for-each-ref --format='%(refname:short)' refs/heads/)

  # (3) Another branch has memory newer than this checkout's newest.
  local mine theirs
  mine="$(git log -1 --format=%ct HEAD -- "${MEM[@]}" 2>/dev/null)"
  for b in "${others[@]}"; do
    theirs="$(git log -1 --format=%ct "HEAD..$b" -- "${MEM[@]}" 2>/dev/null)"
    [ -n "$theirs" ] || continue
    if [ -z "$mine" ] || [ "$theirs" -gt "$mine" ]; then
      echo "Note: branch $b has memory newer than this checkout's ($(names "HEAD..$b"))."
    fi
  done

  # (4) Commits that no wrap-up commit follows.
  local check=("$BRANCH") wraps last n stop
  [ "$BRANCH" != "$DEFAULT" ] && git rev-parse -q --verify "refs/heads/$DEFAULT" >/dev/null && check+=("$DEFAULT")
  check+=("${others[@]}")
  for b in "${check[@]}"; do
    [ "$b" != "$DEFAULT" ] && [ "$b" = "$BRANCH" ] && merged "$b" && continue
    mapfile -t wraps < <(git rev-list "$b" -- "${WRAP[@]}" 2>/dev/null)
    stop=()
    if [ "$b" = "$DEFAULT" ]; then
      [ "${#wraps[@]}" -gt 0 ] || continue
    else
      stop+=("^$DEFREF")
    fi
    n="$(git log --no-merges --format=%s "$b" "${stop[@]}" "${wraps[@]/#/^}" 2>/dev/null |
         grep -vc '^chore(sync): ')"
    [ "$n" -gt 0 ] 2>/dev/null || continue
    last="$(git log -1 --format=%s "$b" -- "${WRAP[@]}" 2>/dev/null | grep -oE 'SESS-[0-9]+' | head -n 1)"
    if [ -n "$last" ]; then
      echo "Note: $b has $n commit(s) since its last wrap-up ($last); a session may have ended without one."
    else
      echo "Note: $b has $n commit(s) and no wrap-up yet; a session may have ended without one."
    fi
  done
}

main 2>/dev/null
exit 0
