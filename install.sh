#!/usr/bin/env bash
# install.sh — drop this workflow into ~/.claude/
#
# Usage:
#   ./install.sh           # interactive: asks before overwriting
#   ./install.sh --force   # overwrite without prompting
#   ./install.sh --dry-run # show what would change, don't touch anything
#
# Idempotent by default. Backs up anything it overwrites to ~/.claude/.backup-<timestamp>/.

set -euo pipefail

FORCE=0
DRY=0
for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    --dry-run) DRY=1 ;;
    --help|-h)
      sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "Unknown flag: $arg (use --help)"; exit 2 ;;
  esac
done

SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="${HOME}/.claude"
BACKUP="${DEST}/.backup-$(date +%Y%m%d-%H%M%S)"

echo "Source: $SRC"
echo "Dest:   $DEST"
[ "$DRY" = "1" ] && echo "(dry-run — no files will be written)"
echo

mkdir -p "$DEST"/{hooks,commands,agents,bin}

copy_file() {
  # Usage: copy_file <rel-path> [dst-rel-path]
  # If dst-rel-path is omitted, the file is copied to the same relative path.
  local rel="$1"
  local dst_rel="${2:-$1}"
  local src="$SRC/$rel"
  local dst="$DEST/$dst_rel"
  rel="$dst_rel"

  if [ -e "$dst" ]; then
    if cmp -s "$src" "$dst"; then
      echo "  · same    $rel"
      return
    fi
    if [ "$FORCE" != "1" ]; then
      read -r -p "  ? overwrite $rel ? [y/N] " yn
      case "$yn" in
        y|Y) : ;;
        *) echo "  · skip    $rel"; return ;;
      esac
    fi
    if [ "$DRY" != "1" ]; then
      mkdir -p "$BACKUP/$(dirname "$rel")"
      cp "$dst" "$BACKUP/$rel"
    fi
    echo "  ~ replace $rel (backed up)"
  else
    echo "  + add     $rel"
  fi

  if [ "$DRY" != "1" ]; then
    cp "$src" "$dst"
  fi
}

# Files to install
copy_file "settings.json"
copy_file "CLAUDE.md"
copy_file "hooks/router.sh"
for f in "$SRC"/commands/*.md; do copy_file "commands/$(basename "$f")"; done
for f in "$SRC"/agents/*.md; do copy_file "agents/$(basename "$f")"; done
# Install the scaffold script as `claude-init` (no .sh) so it matches
# the command shown in the README once ~/.claude/bin is on PATH.
copy_file "bin/claude-init.sh" "bin/claude-init"

# Make scripts executable
if [ "$DRY" != "1" ]; then
  chmod +x "$DEST/hooks/router.sh" "$DEST/bin/claude-init"
fi

echo
if [ -d "$BACKUP" ]; then
  echo "Backup of overwritten files: $BACKUP"
fi
echo "Done. Start a new Claude session to pick up the changes."
