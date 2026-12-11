#!/usr/bin/env bash
# Regenerates the Index section of .ai/catalog/README.md from the front matter of every PACK.md.
# --check: exit 1 if the Index is out of date, write nothing.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
CATALOG="$ROOT/.ai/catalog"
README="$CATALOG/README.md"
MARK='<!-- Generated from the PACK.md front matter.'
CHECK=0
case "${1:-}" in --check) CHECK=1 ;; "") ;; *) echo "Usage: scripts/catalog-index.sh [--check]" >&2; exit 2 ;; esac

grep -q "^$MARK" "$README" || { echo "error: index marker not found in $README" >&2; exit 1; }

table() {
  echo '| Area | Pack | Target | Requires | Conflicts | Description |'
  echo '|---|---|---|---|---|---|'
  find "$CATALOG" -mindepth 3 -maxdepth 3 -name PACK.md | LC_ALL=C sort | while read -r f; do
    awk '
      NR == 1 && $0 == "---" { fm = 1; next }
      fm && $0 == "---" { exit }
      fm {
        k = $0; sub(/:.*/, "", k); v = $0; sub(/^[^:]*:[[:space:]]*/, "", v)
        if (v ~ /^".*"$/) v = substr(v, 2, length(v) - 2)
        if (k == "requires" || k == "conflicts") { gsub(/[][]/, "", v); gsub(/,[[:space:]]*/, ", ", v); if (v == "") v = "-" }
        f[k] = v
      }
      END {
        d = f["description"]; i = index(d, ". Use when"); if (i > 0) d = substr(d, 1, i)
        gsub(/\|/, "\\|", d)
        printf "| %s | `%s` | %s | %s | %s | %s |\n", f["area"], f["name"], f["target"], f["requires"], f["conflicts"], d
      }' "$f"
  done
}

NEW=$(mktemp); trap 'rm -f "$NEW"' EXIT
{ sed "/^$MARK/q" "$README"; echo; table; } > "$NEW"

if cmp -s "$NEW" "$README"; then echo "Index is up to date."; exit 0; fi
if [ $CHECK -eq 1 ]; then echo "Index is out of date. Run scripts/catalog-index.sh" >&2; exit 1; fi
cp "$NEW" "$README"
echo "Index regenerated: $(grep -c '^| [a-z]' "$README") packs."
