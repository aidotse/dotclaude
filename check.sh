#!/usr/bin/env bash
# Consistency checks for the templates in global/. Read-only: changes nothing outside a temp dir.
#   ./check.sh               check the templates against each other
#   ./check.sh --installed   also diff them against an installed config dir ($CLAUDE_CONFIG_DIR or ~/.claude)
# Exits 1 if any check fails. Warnings (missing tools, drift from the installed copy) don't fail.
set -u
cd "$(dirname "$0")" || exit 1
G=global
FAILED=0

ok()   { printf '  ok    %s\n' "$*"; }
bad()  { printf '  FAIL  %s\n' "$*"; FAILED=1; }
warn() { printf '  warn  %s\n' "$*"; }

# Every file in global/ keeps its name under ~/.claude/, except the CLAUDE.md template (see README)
installed_name() { case "$1" in CLAUDE.user.md) echo CLAUDE.md ;; *) echo "$1" ;; esac; }
repo_name()      { case "$1" in CLAUDE.md) echo CLAUDE.user.md ;; *) echo "$1" ;; esac; }

command -v jq >/dev/null || { echo "check.sh needs jq"; exit 1; }

echo "== Syntax"
if jq empty "$G/settings.json" 2>/dev/null; then ok settings.json; else bad "settings.json is not valid JSON"; exit 1; fi
for f in "$G"/*.sh; do
    if bash -n "$f"; then ok "${f#"$G/"}"; else bad "${f#"$G/"} has syntax errors"; fi
done

# Files reached from the two roots (CLAUDE.md, settings.json); anything else in global/ is an orphan
REACHED="CLAUDE.user.md settings.json"

echo "== @imports in CLAUDE.user.md"
# Claude Code skips imports inside code spans and fenced blocks, so strip those first
IMPORTS=$(awk '/^[[:space:]]*```/ { fence = !fence; next }
               !fence { gsub(/`[^`]*`/, ""); for (i = 1; i <= NF; i++) if ($i ~ /^@./) print substr($i, 2) }' \
          "$G/CLAUDE.user.md")
for p in $IMPORTS; do
    case "$p" in
        "~/.claude/"*) name=${p#"~/.claude/"} ;;
        /*|"~"*)       bad "@$p points outside ~/.claude/, so it isn't shipped"; continue ;;
        *)             name=${p#./} ;;   # relative imports resolve against ~/.claude/
    esac
    name=$(repo_name "$name")
    if [ -f "$G/$name" ]; then ok "@$p"; REACHED="$REACHED $name"; else bad "@$p is imported, but global/$name doesn't exist"; fi
done

echo "== ~/.claude paths in settings.json"
REFS=$(jq -r '.. | strings' "$G/settings.json" | grep -oE '(~|\$HOME|\$\{HOME\})/\.claude/[^ "'\'']+' | sort -u)
for r in $REFS; do
    name=$(repo_name "${r#*/.claude/}")
    if [ -f "$G/$name" ]; then ok "$r"; REACHED="$REACHED $name"; else bad "$r is referenced, but global/$name doesn't exist"; fi
done

echo "== Orphans"
ORPHANS=0
for f in "$G"/*; do
    case " $REACHED " in *" ${f#"$G/"} "*) ;; *) bad "${f#"$G/"} isn't imported or referenced by anything"; ORPHANS=1 ;; esac
done
[ "$ORPHANS" = 0 ] && ok "every file in global/ is reached"

echo "== External commands"
CMDS=$(jq -r '[.hooks[]?[]?.hooks[]?.command, .statusLine.command] | .[] | select(. != null) | split(" ")[0]' \
       "$G/settings.json" | sort -u)
for c in $CMDS jq; do
    if command -v "$c" >/dev/null; then ok "$c"; else warn "$c isn't on PATH here (settings.json needs it)"; fi
done

echo "== Status line smoke test"
TMP=$(mktemp -d) && trap 'rm -rf "$TMP"' EXIT
PAYLOAD='{"model":{"display_name":"Opus"},"context_window":{"used_percentage":42},
          "rate_limits":{"five_hour":{"used_percentage":30,"resets_at":'$(( $(date +%s) + 3600 ))'}}}'
OUT=$(printf '%s' "$PAYLOAD" | env -u CLAUDE_CONFIG_DIR -u ANTHROPIC_API_KEY HOME="$TMP" TMPDIR="$TMP" \
      bash "$G/statusline.sh"); RC=$?
LINES=$(printf '%s\n' "$OUT" | grep -c .)
if [ "$RC" = 0 ] && [ "$LINES" = 2 ]; then ok "2 lines, exit 0"; else bad "statusline.sh: exit $RC, $LINES lines"; fi

if [ "${1:-}" = --installed ]; then
    DEST=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
    echo "== Drift from $DEST (Claude Code writes to settings.json itself, so some drift is normal)"
    for f in "$G"/*; do
        b=${f#"$G/"}; i="$DEST/$(installed_name "$b")"
        if [ ! -f "$i" ]; then warn "$i doesn't exist"; continue; fi
        if [ "$b" = settings.json ]; then
            D=$(diff -u <(jq -S . "$f") <(jq -S . "$i" 2>/dev/null) | tail -n +3)
        else
            D=$(diff -u "$f" "$i" | tail -n +3)
        fi
        if [ -z "$D" ]; then ok "$b"; else warn "$b differs (- template, + installed):"; printf '%s\n' "$D" | sed 's/^/        /'; fi
    done
fi

[ "$FAILED" = 0 ] && echo "All checks passed." || echo "Some checks failed."
exit "$FAILED"
