#!/usr/bin/env bash
# Installs or updates the agent workflow template (.github/agents, .ai/*) in another repository.
# Run it from the template repository. Template-owned files are copied; project-owned files are never touched.
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/ai-template.sh install|update <target-dir> [--dry-run] [--force] [--prune] [--verbose]

  install    First installation into <target-dir>. Fails if the template is already installed
             or if a template file already exists there with different content (use --force).
  update     Overwrites the template-owned files with this version. Fails if a template-owned
             file was edited in the target since the last install or update (use --force).

  --dry-run  Show what would change; write nothing.
  --force    Overwrite conflicting files, and allow installing over an existing install or a downgrade.
  --prune    Delete stale files (removed from the template) that were not edited in the target.
  --verbose  Also list every added file.

Template-owned (overwritten):  .github/agents/  .ai/workflow/  .ai/templates/  .ai/connectors/
                               .ai/rules/  .ai/catalog/  .ai/README.md  and the ai-template block
                               of .github/copilot-instructions.md
Seeded once (then project-owned): .ai/lessons/*  .github/pull_request_template.md  .ai/work/.gitkeep
                               .gitignore lines
Never touched:                 .ai/project/  .github/skills/  .github/instructions/  and everything else
EOF
}

OWNED_DIRS=".github/agents .ai/workflow .ai/templates .ai/connectors .ai/rules .ai/catalog"
OWNED_FILES=".ai/README.md"
MANIFEST=".ai/template-manifest.txt"
BEGIN_MARK='<!-- ai-template:begin'
END_MARK='<!-- ai-template:end -->'

die() { echo "error: $*" >&2; exit 1; }

hash_of() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | cut -d' ' -f1
  else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

version_of() { sed -n 's/^version:[[:space:]]*//p' "$1" | head -n 1; }

# Prints -1, 0 or 1 comparing two x.y.z versions.
compare_versions() {
  awk -v a="$1" -v b="$2" 'BEGIN {
    n = split(a, x, "."); m = split(b, y, "."); k = (n > m) ? n : m
    for (i = 1; i <= k; i++) { if (x[i] + 0 < y[i] + 0) { print -1; exit } if (x[i] + 0 > y[i] + 0) { print 1; exit } }
    print 0 }'
}

[ $# -ge 1 ] || { usage; exit 2; }
case "$1" in -h|--help) usage; exit 0 ;; install|update) ;; *) usage; exit 2 ;; esac
[ $# -ge 2 ] || { usage; exit 2; }
MODE=$1; TARGET_ARG=$2; shift 2
DRY=0; FORCE=0; PRUNE=0; VERBOSE=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY=1 ;; --force) FORCE=1 ;; --prune) PRUNE=1 ;; --verbose) VERBOSE=1 ;;
    *) usage; exit 2 ;;
  esac
done

SRC=$(cd "$(dirname "$0")/.." && pwd)
[ -d "$TARGET_ARG" ] || die "target '$TARGET_ARG' is not a directory"
TARGET=$(cd "$TARGET_ARG" && pwd)
[ "$TARGET" != "$SRC" ] || die "target is the template repository itself"
[ -f "$SRC/.ai/VERSION" ] || die "missing $SRC/.ai/VERSION"
grep -q '^role:[[:space:]]*source' "$SRC/.ai/VERSION" || die "$SRC is not the template source (.ai/VERSION role is not 'source')"
SRC_VERSION=$(version_of "$SRC/.ai/VERSION")
[ -n "$SRC_VERSION" ] || die "no version in $SRC/.ai/VERSION"
SRC_COMMIT=$(git -C "$SRC" rev-parse --short HEAD 2>/dev/null || echo unknown)
# shellcheck disable=SC2086
if [ "$SRC_COMMIT" != unknown ] && [ -n "$(git -C "$SRC" status --porcelain -- $OWNED_DIRS $OWNED_FILES .github/copilot-instructions.md 2>/dev/null)" ]; then
  SRC_COMMIT="$SRC_COMMIT+uncommitted"
fi

TGT_VERSION=none
if [ -f "$TARGET/.ai/VERSION" ]; then
  grep -q '^role:[[:space:]]*source' "$TARGET/.ai/VERSION" && die "target is a template source (.ai/VERSION role: source)"
  TGT_VERSION=$(version_of "$TARGET/.ai/VERSION"); [ -n "$TGT_VERSION" ] || TGT_VERSION=unknown
fi
if [ "$MODE" = install ] && [ "$TGT_VERSION" != none ] && [ $FORCE -eq 0 ]; then
  die "template $TGT_VERSION is already installed in $TARGET; use 'update' (or --force)"
fi
if [ "$MODE" = update ] && [ "$TGT_VERSION" = none ]; then
  die "no template installed in $TARGET (.ai/VERSION missing); use 'install'"
fi
if [ "$MODE" = update ] && [ "$TGT_VERSION" != unknown ] && [ "$(compare_versions "$SRC_VERSION" "$TGT_VERSION")" = -1 ] && [ $FORCE -eq 0 ]; then
  die "target has template $TGT_VERSION, newer than this source $SRC_VERSION; refusing to downgrade (use --force)"
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
OLD_MANIFEST="$WORK/old-manifest"; NEW_MANIFEST="$WORK/new-manifest"
if [ -f "$TARGET/$MANIFEST" ]; then cp "$TARGET/$MANIFEST" "$OLD_MANIFEST"; else : > "$OLD_MANIFEST"; fi
: > "$NEW_MANIFEST"

old_hash() { awk -F '\t' -v p="$1" '$2 == p { print $1 }' "$OLD_MANIFEST"; }

# --- Plan the template-owned files -------------------------------------------------------
# shellcheck disable=SC2086
( cd "$SRC" && { find $OWNED_DIRS -type f ! -name '.DS_Store'; for f in $OWNED_FILES; do echo "$f"; done; } | LC_ALL=C sort ) > "$WORK/files"
ADD=0; UPD=0; SAME=0; CONFLICTS=0; STALE=0; PRUNED=0; SEEDED=0
: > "$WORK/actions"
while IFS= read -r path; do
  src_hash=$(hash_of "$SRC/$path")
  printf '%s\t%s\n' "$src_hash" "$path" >> "$NEW_MANIFEST"
  dst="$TARGET/$path"
  if [ ! -e "$dst" ]; then
    echo "add $path" >> "$WORK/actions"; ADD=$((ADD + 1))
  else
    dst_hash=$(hash_of "$dst")
    if [ "$dst_hash" = "$src_hash" ]; then
      SAME=$((SAME + 1))
    else
      prev=$(old_hash "$path")
      if [ "$MODE" = update ] && [ -n "$prev" ] && [ "$prev" = "$dst_hash" ]; then
        echo "update $path" >> "$WORK/actions"; UPD=$((UPD + 1))
      else
        echo "conflict $path" >> "$WORK/actions"; CONFLICTS=$((CONFLICTS + 1))
      fi
    fi
  fi
done < "$WORK/files"

# Stale: installed by an earlier version, no longer in the template.
TAB=$(printf '\t')
while IFS="$TAB" read -r prev path; do
  [ -n "$path" ] || continue
  awk -F '\t' -v p="$path" '$2 == p { found = 1 } END { exit !found }' "$NEW_MANIFEST" && continue
  [ -e "$TARGET/$path" ] || continue
  if [ "$(hash_of "$TARGET/$path")" = "$prev" ]; then
    if [ $PRUNE -eq 1 ]; then echo "prune $path" >> "$WORK/actions"; PRUNED=$((PRUNED + 1))
    else echo "stale $path" >> "$WORK/actions"; STALE=$((STALE + 1)); fi
  else
    echo "stale-modified $path" >> "$WORK/actions"; STALE=$((STALE + 1))
  fi
done < "$OLD_MANIFEST"

# --- Report ------------------------------------------------------------------------------
note=""; [ $DRY -eq 1 ] && note=" (dry run: nothing is written)"
echo "ai-template $MODE: $SRC_VERSION ($SRC_COMMIT) -> $TARGET$note"
echo "installed version: $TGT_VERSION"
while read -r action path; do
  case "$action" in
    add) [ $VERBOSE -eq 1 ] && echo "  add            $path" ;;
    update) echo "  update         $path" ;;
    conflict)
      if [ $FORCE -eq 1 ]; then echo "  overwrite      $path (differs in the target; --force)"
      else echo "  CONFLICT       $path (differs in the target and is not the copy the template installed)"; fi ;;
    stale) echo "  stale          $path (removed from the template, unchanged; delete it or rerun with --prune)" ;;
    stale-modified) echo "  stale, edited  $path (removed from the template and edited in the target; review by hand)" ;;
    prune) echo "  delete         $path (stale)" ;;
  esac
done < "$WORK/actions"

if [ $CONFLICTS -gt 0 ] && [ $FORCE -eq 0 ]; then
  echo
  echo "Stopped: $CONFLICTS template-owned file(s) would be overwritten. Nothing was written."
  echo "Move project-specific changes into .ai/project/ or a local pack (project-setup), or propose them"
  echo "to the template repository; then rerun, or rerun with --force to overwrite them."
  exit 1
fi

# --- Apply -------------------------------------------------------------------------------
copy_file() { mkdir -p "$(dirname "$TARGET/$1")"; cp "$SRC/$1" "$TARGET/$1"; }

if [ $DRY -eq 0 ]; then
  while read -r action path; do
    case "$action" in
      add|update|conflict) copy_file "$path" ;;
      prune) rm -f -- "$TARGET/$path" ;;
    esac
  done < "$WORK/actions"
fi

seed() { # seed <path-in-template or empty> <target-path>
  [ -e "$TARGET/$2" ] && return 0
  echo "  seed           $2"; SEEDED=$((SEEDED + 1))
  [ $DRY -eq 1 ] && return 0
  mkdir -p "$(dirname "$TARGET/$2")"
  if [ -n "$1" ]; then cp "$SRC/$1" "$TARGET/$2"; else : > "$TARGET/$2"; fi
}
seed .ai/templates/lessons/lessons-learned.md .ai/lessons/lessons-learned.md
seed .ai/templates/lessons/rules-changelog.md .ai/lessons/rules-changelog.md
seed .github/pull_request_template.md .github/pull_request_template.md
seed "" .ai/work/.gitkeep

# .gitignore: work items are local state.
GI="$TARGET/.gitignore"
if [ ! -f "$GI" ] || ! grep -qxF '.ai/work/*' "$GI"; then
  echo "  gitignore      add .ai/work/* (local work items)"
  if [ $DRY -eq 0 ]; then
    {
      if [ -s "$GI" ]; then [ -n "$(tail -c 1 "$GI")" ] && echo; echo; fi
      echo "# AI agent work items: local working state, never committed (see .ai/workflow/workflow.md)"
      echo '.ai/work/*'
      echo '!.ai/work/.gitkeep'
    } >> "$GI"
  fi
fi

# copilot-instructions.md: replace the template block, keep everything else.
CI_SRC="$SRC/.github/copilot-instructions.md"; CI="$TARGET/.github/copilot-instructions.md"
awk -v b="$BEGIN_MARK" -v e="$END_MARK" 'index($0, b) == 1 { on = 1 } on { print } on && index($0, e) == 1 { exit }' "$CI_SRC" > "$WORK/block"
grep -qF "$END_MARK" "$WORK/block" || die "template block markers missing in $CI_SRC"
cat > "$WORK/project-block" <<'EOF'
<!-- project-setup:begin (written by the project-setup agent) -->
## This project

Not set up yet. Run the `project-setup` agent ("Set up this project") before the first work item.
<!-- project-setup:end -->
EOF
if [ ! -f "$CI" ]; then
  { echo "# Copilot instructions"; echo; cat "$WORK/block"; echo; cat "$WORK/project-block"; } > "$WORK/ci"
  ci_action="create"
else
  has_begin=$(grep -c "^$BEGIN_MARK" "$CI" || true); has_end=$(grep -cxF "$END_MARK" "$CI" || true)
  if [ "$has_begin" = 1 ] && [ "$has_end" = 1 ]; then
    awk -v b="$BEGIN_MARK" -v e="$END_MARK" -v f="$WORK/block" '
      index($0, b) == 1 { while ((getline l < f) > 0) print l; skip = 1; next }
      skip && index($0, e) == 1 { skip = 0; next }
      !skip { print }' "$CI" > "$WORK/ci"
    ci_action="replace the template block"
  elif [ "$has_begin" = 0 ] && [ "$has_end" = 0 ]; then
    awk -v f="$WORK/block" '
      NR == 1 && /^# / { print; print ""; while ((getline l < f) > 0) print l; print ""; next }
      NR == 1 { while ((getline l < f) > 0) print l; print "" }
      { print }' "$CI" > "$WORK/ci"
    ci_action="insert the template block at the top (existing text kept below it)"
  else
    die "$CI has unbalanced '$BEGIN_MARK' / '$END_MARK' markers; fix them by hand"
  fi
  if ! grep -q '^<!-- project-setup:begin' "$WORK/ci"; then { echo; cat "$WORK/project-block"; } >> "$WORK/ci"; fi
fi
if [ ! -f "$CI" ] || ! cmp -s "$WORK/ci" "$CI"; then
  echo "  copilot        .github/copilot-instructions.md: $ci_action"
  if [ $DRY -eq 0 ]; then mkdir -p "$TARGET/.github"; cp "$WORK/ci" "$CI"; fi
fi

if [ $DRY -eq 0 ]; then
  cp "$NEW_MANIFEST" "$TARGET/$MANIFEST"
  {
    echo "version: $SRC_VERSION"
    echo "role: installed"
    echo "source: $SRC"
    echo "source_commit: $SRC_COMMIT"
    echo "updated: $(date +%Y-%m-%d)"
  } > "$TARGET/.ai/VERSION"
fi

forced=""; [ $FORCE -eq 1 ] && [ $CONFLICTS -gt 0 ] && forced=" (overwritten)"
echo
echo "Summary: $ADD added, $UPD updated, $SAME unchanged, $CONFLICTS conflicts$forced, $STALE stale, $PRUNED deleted, $SEEDED seeded."
[ $DRY -eq 1 ] && exit 0
if [ "$MODE" = install ]; then
  echo "Next: open Copilot Chat in $TARGET, pick the 'project-setup' agent and say \"Set up this project\" (gate G0)."
else
  echo "Next: run the 'project-setup' agent in upgrade mode (\"Upgrade the project setup to template $SRC_VERSION\") and approve G0."
fi
