#!/usr/bin/env bash
# Usage: scripts/check-memory-ids.sh [memory-dir]     (default: memory)
#
# Catches duplicate or reused memory IDs. Runs the same way locally and in
# CI (.github/workflows/memory-id-check.yml). Exit 0 = clean, 1 = problem.
#
# Checks:
#   DEC-NNN   one defining heading per ID across DECISIONS.md + DECISIONS-ARCHIVE/
#   SESS-NNN  one defining heading per ID across SESSIONS.md + SESSIONS-ARCHIVE/
#   ITEM-NNN  one defining bullet per ID in CONTEXT.md
#   ITEM-NNN  no ID open in CONTEXT.md may be recorded as closed in SESSIONS.md
#             or SESSIONS-ARCHIVE/ (retired numbers are never reused)
#   ITEM-NNN  an item line "- ITEM-NNN: <definition> Status: <status>" keeps
#             the same definition everywhere the ID appears in that form
#             (CONTEXT.md, and Next steps in SESSIONS.md and SESSIONS-ARCHIVE/)
#   ITEM-NNN  once any line uses that form, every item in CONTEXT.md and in
#             the latest entry's Next steps must use it too
#   ITEM-NNN  an ID in the previous entry's Next steps is still in the latest
#             entry's Next steps, open in CONTEXT.md, or recorded as closed
#   ITEM-NNN  in CONTEXT.md and the latest entry, a status starts with a state
#             word: Open, In progress, Waiting on <what>, Blocked on <what>;
#             every Active blockers item is Blocked, a Blocked item is in
#             Active blockers and never under Open questions, and an ID in
#             both CONTEXT.md and the latest Next steps has the same state
#             word in both
#
# The script reads each ID only from where the schemas say it is defined (see
# the comments on each check). Anything else that mentions an ID is a
# reference and is ignored, so an Index line, an archive-pointer line, or a
# title that names another entry is never mistaken for a second definition.
# Closed entries in SESSIONS.md are validated against a strict whitelist
# (the forms memory/SESSIONS-SCHEMA.md lists), and each item in CONTEXT.md must
# start as a canonical bullet ("- ITEM-NNN:", a dash, one space, the ID, a
# colon); the full form is "- ITEM-NNN: <definition> Status: <status>".
# Warnings (::warning::) never change the exit code.
#
# Known limits (deliberate, not oversights):
#   - IDs are compared as text. DEC-001 and DEC-0001 count as different IDs.
#     The schemas fix 3-digit zero-padding and the skills always mint it that
#     way, so only a hand-edit can produce a variant.
#   - Archive folders are read flat, *.md only, matching the schema's
#     <year>-<quarter>.md layout. If the layout changes, update the globs here.
#   - Only the subject of a Closed entry is treated as retired. An ID named
#     only as a merge/split/re-mint target is not, so a child item that vanishes
#     without its own closure note is not caught here. wrap-up's minting rule
#     and its no-silent-drops rule are the guard for that.
#   - A heading quoted inside an entry body, or a malformed heading, produces a
#     warning and is never counted as a definition, so it cannot fail the check.
#   - Only the current CONTEXT.md is read, never its earlier versions, so an
#     item kept only in CONTEXT.md (not in Next steps) that disappears without
#     a Closed line is not caught. wrap-up's no-silent-drops rule covers it.
#   - Definitions are compared as text after joining wrapped lines and
#     collapsing runs of spaces. The check cannot tell whether a status still
#     fits its definition, or whether a definition was narrowed in the same
#     session it was first written.
#   - Staleness (a state word unchanged for 3 sessions) is not checked here:
#     it is a question wrap-up asks the user, not a failure.
set -euo pipefail
shopt -s nullglob

dir="${1:-memory}"
fail=0

# A wrong path must not look like a pass: every file below is skipped when
# missing, so with no directory (or none of the three files) nothing is checked.
if [ ! -d "$dir" ]; then
  echo "::error::memory directory not found: $dir"
  exit 1
fi
if [ ! -f "$dir/DECISIONS.md" ] && [ ! -f "$dir/SESSIONS.md" ] && [ ! -f "$dir/CONTEXT.md" ]; then
  echo "::error::no DECISIONS.md, SESSIONS.md or CONTEXT.md found in $dir, wrong path?"
  exit 1
fi

# Where each ID is defined (from the schema files). Only these positions count;
# an ID mentioned anywhere else (Index line, archive pointer, title, prose,
# Next steps) is a reference, never a definition.
#   DEC   heading line of a DECISIONS entry, followed by its first field
#   SESS  heading line of a SESSIONS entry, followed by its first field
# The separator after the ID is any single token (this does not hard-code a
# dash style) and the date is required. A heading-shaped line that fails the
# heading-plus-first-field test is reported as a warning, not an error: it may
# be a quoted example or a malformed entry, and the script cannot tell which.
# Patterns avoid {n,} intervals so they work in mawk as well as gawk.
ITEM_ID='ITEM-[0-9][0-9][0-9]+'
DEC_HEADING='^### DEC-[0-9][0-9][0-9]+ [^ ]+ [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
SESS_HEADING='^## SESS-[0-9][0-9][0-9]+ [^ ]+ [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'

# entry_ids FILE KIND HEADING_RE FIRST_FIELD_RE : one defining ID per real entry.
entry_ids() {
  awk -v file="$1" -v kind="$2" -v head="$3" -v first="$4" '
    { sub(/\r$/, ""); line[NR] = $0 }
    END {
      loose = "^[[:space:]]*#+[[:space:]]*" kind "-[0-9]+"
      for (i = 1; i <= NR; i++) {
        if (line[i] !~ loose) continue
        ok = 0
        if (line[i] ~ head) {
          j = i + 1
          while (j <= NR && line[j] ~ /^[[:space:]]*$/) j++
          if (j <= NR && line[j] ~ first) ok = 1
        }
        if (ok) {
          match(line[i], kind "-[0-9]+")
          print substr(line[i], RSTART, RLENGTH)
        } else {
          printf "::warning file=%s,line=%d::looks like a %s entry heading but is not in the schema shape (strict heading, then %s): %s\n", file, i, kind, first, line[i] > "/dev/stderr"
        }
      }
    }' "$1"
}

# check LABEL KIND HEADING_RE FIRST_FIELD_RE HOW_TO_FIX FILE...
check() {
  local label="$1" kind="$2" heading="$3" firstfield="$4" fix="$5"; shift 5
  local f dupes
  dupes=$(
    for f in "$@"; do
      [ -f "$f" ] || continue
      entry_ids "$f" "$kind" "$heading" "$firstfield" | sed "s|\$|\t$f|"
    done | awk -F'\t' '
      { n[$1]++; where[$1] = where[$1] " " $2 }
      END { for (id in n) if (n[id] > 1) print id "\t" where[id] }' | sort
  )
  if [ -n "$dupes" ]; then
    while IFS=$'\t' read -r id where; do
      echo "::error::Duplicate $label $id is defined more than once, in:$where. $fix"
    done <<<"$dupes"
    fail=1
  fi
}

# closed_item_ids FILE... : reads each SESSIONS entry's Closed field against a
# strict whitelist (vocabulary from CONTEXT-SCHEMA.md). Output lines:
#   CLOSED<TAB>ITEM-NNN          the subject of a real closure (it is now retired)
#   BAD<TAB>file<TAB>line<TAB>text   an entry that matches none of the forms
# The field runs from "Closed:" to the next field label or heading; blank lines
# inside it are ignored; an indented line continues the entry above it. Entries
# must be "- " bullets, one item each (or inline after "Closed:"); "None" is ok.
# "moved to" and "re-minted as" are valid but not closures, so they retire
# nothing: the item is still open.
closed_item_ids() {
  [ "$#" -gt 0 ] || return 0
  awk -v id="$ITEM_ID" -v dec="DEC-[0-9][0-9][0-9]+" '
    function flush(   t) {
      if (cur == "") return
      t = cur; cur = ""
      if (t ~ ("^" id " (resolved|dropped)$") || \
          t ~ ("^" id " (decided|deferred) per " dec "$") || \
          t ~ ("^" id " merged into " id "$") || \
          t ~ ("^" id " split into " id "(, " id ")*$")) {
        match(t, id); print "CLOSED\t" substr(t, RSTART, RLENGTH)
      } else if (t ~ ("^" id " moved to .+$") || t ~ ("^" id " re-minted as " id "$")) {
        # valid, but not a closure
      } else {
        printf "BAD\t%s\t%d\t%s\n", curfile, curline, t
      }
    }
    function begin(s, n) { flush(); cur = s; curline = n; curfile = FILENAME }
    FNR == 1 { flush(); inblock = 0 }
    { sub(/\r$/, "") }
    /^Closed:/ {
      flush(); inblock = 1
      rest = $0; sub(/^Closed:[ \t]*/, "", rest)
      if (rest != "" && rest != "None") begin(rest, FNR)
      next
    }
    inblock && /^[A-Z][A-Za-z ]*:/ { flush(); inblock = 0; next }
    inblock && /^#/                { flush(); inblock = 0; next }
    inblock && /^[ \t]*$/          { next }
    inblock && /^[ \t]+/ && cur != "" { s = $0; sub(/^[ \t]+/, "", s); cur = cur " " s; next }
    inblock {
      s = $0
      if (s ~ /^- /) { sub(/^- /, "", s) } else { s = "(not a - bullet) " s }
      begin(s, FNR); next
    }
    END { flush() }
  ' "$@"
}

# context_items FILE : open ITEM IDs, one per line. ITEMs are defined only by a
# canonical "- ITEM-NNN:" bullet under "## Active blockers" or "## Open
# questions" (CONTEXT-SCHEMA.md). Other sections (e.g. Recently completed) may
# mention an ID without it counting as open. A bullet in those two sections that
# starts like an item but is not canonical ("* ITEM-5:", indented, bold, a space
# before the colon) is an error line "BAD<TAB>line<TAB>text". Wrapped
# continuation lines (no bullet marker) are ignored. Warns if neither section
# exists at all.
context_items() {
  awk -v file="$1" -v id="$ITEM_ID" '
    { sub(/\r$/, "") }
    /^## / { insec = ($0 ~ /^## Active blockers/ || $0 ~ /^## Open questions/); if (insec) seen = 1; next }
    insec && $0 ~ ("^- " id ":") { match($0, id); print substr($0, RSTART, RLENGTH); next }
    insec && $0 ~ ("^[[:space:]]*[-*+][[:space:]]+[*_]*" id) { printf "BAD\t%d\t%s\n", FNR, $0 }
    FNR == 1 && /^# See memory\/CONTEXT-SCHEMA\.md/ { stub = 1 }
    END { if (!seen && !stub) printf "::warning file=%s::no \"## Active blockers\" or \"## Open questions\" section found, ITEM checks have nothing to read\n", file > "/dev/stderr" }
  ' "$1"
}

# item_lines KIND FILE : every ITEM line, one record per item, wrapped lines
# joined (an indented line continues the bullet above it). KIND is C for
# CONTEXT.md (items under "## Active blockers" / "## Open questions") or S for
# a SESSIONS file (items in each entry's Next steps field, as bullets or
# inline after "Next steps:"). Output, tab-separated:
#   KIND file line entry id form definition status section
# entry is the entry's position in the file (1 = first; 0 for CONTEXT.md),
# form is NEW when the text holds " Status: " and OLD otherwise, definition is
# the text before the first " Status: " and status the text after it
# (whitespace collapsed), and section is blockers, questions or next.
item_lines() {
  awk -v kind="$1" -v id="$ITEM_ID" '
    function flush(   t, d, form, p) {
      if (cur == "") return
      t = cur; cur = ""
      gsub(/[ \t]+/, " ", t); sub(/ $/, "", t)
      match(t, id); iid = substr(t, RSTART, RLENGTH)
      d = substr(t, RSTART + RLENGTH); sub(/^: */, "", d)
      p = index(d, " Status: ")
      if (p == 0 && d ~ /^Status: /) p = 0.5
      st = ""
      if (p > 0) {
        form = "NEW"
        if (p == 0.5) { st = substr(d, 9); d = "" } else { st = substr(d, p + 9); d = substr(d, 1, p - 1) }
      } else form = "OLD"
      sub(/ $/, "", d)
      printf "%s\t%s\t%d\t%d\t%s\t%s\t%s\t%s\t%s\n", kind, FILENAME, curline, entry, iid, form, d, st, sec
    }
    function start(s, n) { flush(); cur = s; curline = n }
    { sub(/\r$/, "") }
    kind == "C" && /^## / {
      flush(); insec = ($0 ~ /^## Active blockers/ || $0 ~ /^## Open questions/)
      sec = ($0 ~ /^## Active blockers/) ? "blockers" : "questions"; next
    }
    kind == "S" && /^## SESS-/ { flush(); entry++; insec = 0; next }
    kind == "S" && /^Next steps:/ {
      flush(); insec = 1; sec = "next"
      rest = $0; sub(/^Next steps:[ \t]*/, "", rest)
      if (rest ~ ("^" id ":")) start(rest, FNR)
      next
    }
    kind == "S" && insec && (/^[A-Z][A-Za-z ]*:/ || /^#/) { flush(); insec = 0; next }
    !insec { next }
    $0 ~ ("^- " id ":") { s = $0; sub(/^- /, "", s); start(s, FNR); next }
    /^[ \t]+[^ \t]/ && cur != "" { s = $0; sub(/^[ \t]+/, "", s); cur = cur " " s; next }
    { flush() }
    END { flush() }
  ' "$2"
}

# --- DEC / SESS -------------------------------------------------------------
check DEC DEC "$DEC_HEADING" '^Context:' \
  "Resolve by hand at merge time: keep the earlier entry, renumber the later one (in file order) to the next unused DEC number, and fix any references to it." \
  "$dir"/DECISIONS.md "$dir"/DECISIONS-ARCHIVE/*.md

check SESS SESS "$SESS_HEADING" '^Summary:' \
  "Resolve by hand at merge time: keep the earlier entry, renumber the later one (in file order) to the next unused SESS number." \
  "$dir"/SESSIONS.md "$dir"/SESSIONS-ARCHIVE/*.md

# --- Closed entries (SESSIONS) ---------------------------------------------
# Validated whenever a SESSIONS file exists, whether or not CONTEXT.md does.
sessions=("$dir"/SESSIONS.md "$dir"/SESSIONS-ARCHIVE/*.md)
existing=()
for f in "${sessions[@]}"; do [ -f "$f" ] && existing+=("$f"); done

closed_out=$(closed_item_ids "${existing[@]}")
while IFS=$'\t' read -r tag file lineno text; do
  [ "$tag" = BAD ] || continue
  echo "::error file=$file,line=$lineno::Closed entry does not match an allowed form: \"$text\". One item per line, exactly one of: ITEM-NNN resolved | ITEM-NNN decided per DEC-NNN | ITEM-NNN deferred per DEC-NNN | ITEM-NNN merged into ITEM-MMM | ITEM-NNN split into ITEM-MMM, ITEM-NNN | ITEM-NNN dropped | ITEM-NNN moved to <section> | ITEM-NNN re-minted as ITEM-MMM. No extra words on the line."
  fail=1
done <<<"$closed_out"
closed_ids=$(printf '%s\n' "$closed_out" | awk -F'\t' '$1 == "CLOSED" { print $2 }' | sort -u)

# --- ITEM (CONTEXT) ---------------------------------------------------------
context="$dir/CONTEXT.md"
if [ -f "$context" ]; then
  items_out=$(context_items "$context")
  while IFS=$'\t' read -r tag lineno text; do
    [ "$tag" = BAD ] || continue
    echo "::error file=$context,line=$lineno::Not a canonical item bullet: \"$text\". Items under Active blockers / Open questions must start \"- ITEM-NNN:\" (a dash, one space, the ID, a colon), in the form \"- ITEM-NNN: <definition> Status: <status>\"."
    fail=1
  done <<<"$items_out"
  open_list=$(printf '%s\n' "$items_out" | grep -E "^$ITEM_ID\$" || true)

  dupes=$(printf '%s\n' "$open_list" | sort | uniq -d)
  for id in $dupes; do
    echo "::error::Duplicate ITEM $id appears more than once in $context. Re-mint the later one (in file order) under a fresh ITEM number (one above the highest ever used, open or closed) and note 'ITEM-NNN re-minted as ITEM-MMM' in that session's SESSIONS.md entry."
    fail=1
  done

  open_ids=$(printf '%s\n' "$open_list" | sort -u)
  reused=$(comm -12 <(printf '%s\n' "$open_ids") <(printf '%s\n' "$closed_ids") | grep -v '^$' || true)
  for id in $reused; do
    echo "::error::$id is open in $context but a SESSIONS entry already records it as closed. Retired ITEM numbers are never reused. Re-mint the open item under a fresh ITEM number (one above the highest ever used, open or closed) and note '$id re-minted as ITEM-MMM' in that session's SESSIONS.md entry."
    fail=1
  done
fi

# --- ITEM definitions and carry-forward --------------------------------------
records=$(
  [ -f "$context" ] && item_lines C "$context"
  for f in "${existing[@]}"; do item_lines S "$f"; done
)

# Same definition everywhere an ID appears in the item line form.
changed=$(printf '%s\n' "$records" | awk -F'\t' '
  $6 == "NEW" {
    if (!($5 in def)) { def[$5] = $7; first[$5] = $2 ":" $3; next }
    if ($7 != def[$5] && !($5 in bad)) { bad[$5] = 1; print $5 "\t" first[$5] "\t" def[$5] "\t" $2 ":" $3 "\t" $7 }
  }')
while IFS=$'\t' read -r id where1 def1 where2 def2; do
  [ -n "$id" ] || continue
  echo "::error::$id has two different definitions: \"$def1\" ($where1) and \"$def2\" ($where2). An item's definition never changes; only its Status does. If what the item covers changed, close it in Closed (split into / merged into / resolved ...) and mint new IDs for the work that continues."
  fail=1
done <<<"$changed"

# The latest and previous entries are the last two in SESSIONS.md.
latest=0
if [ -f "$dir/SESSIONS.md" ]; then
  latest=$(grep -c '^## SESS-' "$dir/SESSIONS.md" || true)
fi
in_scope=$(printf '%s\n' "$records" | awk -F'\t' -v f="$dir/SESSIONS.md" -v n="$latest" '
  $1 == "C" || ($2 == f && $4 == n)')

# Once the item line form is in use, CONTEXT.md and the latest entry use only it.
if printf '%s\n' "$records" | awk -F'\t' '$6 == "NEW" { found = 1 } END { exit !found }'; then
  while IFS=$'\t' read -r kind file lineno entry id form def status section; do
    [ "$form" = OLD ] || continue
    echo "::error file=$file,line=$lineno::$id is not in the item line form \"- ITEM-NNN: <definition> Status: <status>\". This project already uses that form, so every item in CONTEXT.md and in the latest entry's Next steps must too."
    fail=1
  done <<<"$in_scope"
elif printf '%s\n' "$in_scope" | grep -q .; then
  echo "::warning::Items are still in the older \"- ITEM-NNN: text\" form. The next wrap-up rewrites them as \"- ITEM-NNN: <definition> Status: <status>\"."
fi

# State words, in CONTEXT.md and the latest entry only (older statuses are
# history). Blocked and Active blockers must match.
blocked_ids=$(printf '%s\n' "$in_scope" | awk -F'\t' '$1 == "C" && $9 == "blockers" { print $5 }' | sort -u)
while IFS=$'\t' read -r kind file lineno entry id form def status section; do
  [ "$form" = NEW ] || continue
  state_ok=0
  if [[ "$status" =~ ^(Open|In\ progress)($|\.|\;) ]]; then state_ok=1
  elif [[ "$status" =~ ^(Waiting|Blocked)\ on\ [^\ .\;] ]]; then state_ok=1
  fi
  if [ "$state_ok" -eq 0 ]; then
    echo "::error file=$file,line=$lineno::$id has status \"$status\". A status starts with one of: Open | In progress | Waiting on <what> | Blocked on <what> (sentence case), then an optional \"; <note>\". Waiting and Blocked must name what they are on."
    fail=1
    continue
  fi
  if [ "$section" = blockers ] && [[ "$status" != Blocked\ on\ * ]]; then
    echo "::error file=$file,line=$lineno::$id is in Active blockers but its status is not \"Blocked on <what>\". Every item in Active blockers is Blocked; an item that is not blocked moves to Open questions or Next steps."
    fail=1
  elif [ "$section" != blockers ] && [[ "$status" == Blocked\ on\ * ]] && ! grep -qx -- "$id" <<<"$blocked_ids"; then
    echo "::error file=$file,line=$lineno::$id is Blocked but is not in CONTEXT.md's Active blockers. A Blocked item lives in Active blockers."
    fail=1
  elif [ "$section" = questions ] && [[ "$status" == Blocked\ on\ * ]]; then
    echo "::error file=$file,line=$lineno::$id is Blocked but listed under Open questions. A Blocked item lives in Active blockers."
    fail=1
  fi
done <<<"$in_scope"

# An ID in both CONTEXT.md and the latest Next steps has one state word.
mismatch=$(printf '%s\n' "$in_scope" | awk -F'\t' '
  $6 != "NEW" { next }
  { st = $8; w = ""
    if (st ~ /^Open/) w = "Open"; else if (st ~ /^In progress/) w = "In progress"
    else if (st ~ /^Waiting on /) w = "Waiting"; else if (st ~ /^Blocked on /) w = "Blocked"
    if (w == "") next
    if ($1 == "C") { c[$5] = w; cw[$5] = $2 ":" $3 } else { n[$5] = w; nw[$5] = $2 ":" $3 } }
  END { for (id in c) if ((id in n) && c[id] != n[id]) print id "\t" c[id] "\t" cw[id] "\t" n[id] "\t" nw[id] }')
while IFS=$'\t' read -r id cst cwhere nst nwhere; do
  [ -n "$id" ] || continue
  echo "::error::$id is $cst in CONTEXT.md ($cwhere) but $nst in the latest Next steps ($nwhere). An item has one state at a time; write the same state word in both."
  fail=1
done <<<"$mismatch"

# Nothing in the previous entry's Next steps disappears without a closure.
if [ "$latest" -ge 2 ]; then
  prev_ids=$(printf '%s\n' "$records" | awk -F'\t' -v f="$dir/SESSIONS.md" -v n="$((latest - 1))" '$1 == "S" && $2 == f && $4 == n { print $5 }' | sort -u)
  kept_ids=$(printf '%s\n' "$in_scope" | awk -F'\t' '{ print $5 }' | sort -u)
  for id in $prev_ids; do
    grep -qx -- "$id" <<<"$kept_ids" && continue
    grep -qx -- "$id" <<<"$closed_ids" && continue
    echo "::error file=$dir/SESSIONS.md::$id is in the previous entry's Next steps but not in the latest entry's Next steps, not open in CONTEXT.md, and not recorded as closed. An item never disappears silently: carry it forward, or record why in the latest entry's Closed field."
    fail=1
  done
fi

exit "$fail"
