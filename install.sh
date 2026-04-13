#!/usr/bin/env bash
# install.sh — drop this workflow into ~/.claude/
#
# Default behaviour MERGES settings.json with anything already there
# (plugins, MCP allow-lists, custom env, etc. are preserved).
#
# Usage:
#   ./install.sh              # interactive; merges settings.json
#   ./install.sh --force      # skip prompts; still merges
#   ./install.sh --replace    # overwrite settings.json instead of merging
#   ./install.sh --dry-run    # show what would change; touch nothing
#   ./install.sh --uninstall  # restore the latest backup
#   ./install.sh --help
#
# Overwritten files are backed up to ~/.claude/.backup-<timestamp>/.

set -euo pipefail

FORCE=0
DRY=0
REPLACE=0
UNINSTALL=0

for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    --dry-run) DRY=1 ;;
    --replace) REPLACE=1 ;;
    --uninstall) UNINSTALL=1 ;;
    --help|-h)
      sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) echo "Unknown flag: $arg (use --help)"; exit 2 ;;
  esac
done

SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="${HOME}/.claude"
TS="$(date +%Y%m%d-%H%M%S)"
BACKUP="${DEST}/.backup-${TS}"

have_jq() { command -v jq >/dev/null 2>&1; }

# ---------- uninstall ----------
if [ "$UNINSTALL" = "1" ]; then
  # shellcheck disable=SC2012  # timestamped backup dirs are safe to list with ls
  latest="$(ls -1dt "${DEST}/.backup-"* 2>/dev/null | head -n1 || true)"
  if [ -z "$latest" ]; then
    echo "No backup found under $DEST/.backup-*"
    exit 1
  fi
  echo "Restoring from: $latest"
  if [ "$DRY" = "1" ]; then
    echo "(dry-run — no files will be written)"
    (cd "$latest" && find . -type f)
    exit 0
  fi
  # Copy each backed-up file back to its original location.
  (cd "$latest" && find . -type f -print0) | while IFS= read -r -d '' rel; do
    rel="${rel#./}"
    mkdir -p "$DEST/$(dirname "$rel")"
    cp "$latest/$rel" "$DEST/$rel"
    echo "  ~ restore $rel"
  done
  # Remove files the installer added that weren't in the backup.
  for f in CLAUDE.md hooks/router.sh bin/claude-init VERSION; do
    if [ -f "$DEST/$f" ] && [ ! -f "$latest/$f" ]; then
      rm -f "$DEST/$f"
      echo "  - remove  $f (was added by install)"
    fi
  done
  echo "Done. Backup kept at $latest."
  exit 0
fi

# ---------- install ----------
echo "Source: $SRC"
echo "Dest:   $DEST"
[ "$DRY" = "1" ] && echo "(dry-run — no files will be written)"
[ "$REPLACE" = "1" ] && echo "(--replace: settings.json will be overwritten, not merged)"
if [ "$REPLACE" != "1" ] && ! have_jq; then
  echo "Note: jq not found; falling back to --replace for settings.json."
  echo "      Install jq (brew install jq) to enable JSON merge."
  REPLACE=1
fi
echo

mkdir -p "$DEST"/{hooks,commands,agents,bin}

backup_file() {
  local rel="$1" dst="$DEST/$1"
  [ -e "$dst" ] || return 0
  [ "$DRY" = "1" ] && return 0
  mkdir -p "$BACKUP/$(dirname "$rel")"
  cp "$dst" "$BACKUP/$rel"
}

copy_file() {
  # copy_file <rel-path> [dst-rel-path]
  local rel="$1" dst_rel="${2:-$1}"
  local src="$SRC/$rel" dst="$DEST/$dst_rel"
  rel="$dst_rel"
  if [ -e "$dst" ]; then
    if cmp -s "$src" "$dst"; then
      echo "  · same    $rel"; return
    fi
    if [ "$FORCE" != "1" ]; then
      read -r -p "  ? overwrite $rel ? [y/N] " yn </dev/tty || yn=N
      case "$yn" in y|Y) : ;; *) echo "  · skip    $rel"; return ;; esac
    fi
    backup_file "$rel"
    echo "  ~ replace $rel (backed up)"
  else
    echo "  + add     $rel"
  fi
  [ "$DRY" = "1" ] || cp "$src" "$dst"
}

merge_settings() {
  local src="$SRC/settings.json" dst="$DEST/settings.json"
  if [ ! -e "$dst" ] || [ "$REPLACE" = "1" ]; then
    copy_file "settings.json"
    return
  fi
  if cmp -s "$src" "$dst"; then
    echo "  · same    settings.json"
    return
  fi
  echo "  ~ merge   settings.json (backed up)"
  [ "$DRY" = "1" ] && return
  backup_file "settings.json"
  # Deep-merge: workflow is the base, user's file wins on scalar conflicts,
  # arrays in permissions.{allow,ask,deny} are unioned, hooks.* unioned.
  local tmp; tmp="$(mktemp)"
  jq -s '
    def uniq_merge(a;b): ((a // []) + (b // [])) | unique;
    .[0] as $ship | .[1] as $user |
    $ship * $user
    | .permissions.allow = uniq_merge($ship.permissions.allow; $user.permissions.allow)
    | .permissions.ask   = uniq_merge($ship.permissions.ask;   $user.permissions.ask)
    | .permissions.deny  = uniq_merge($ship.permissions.deny;  $user.permissions.deny)
    | .hooks = ($ship.hooks // {}) * ($user.hooks // {})
  ' "$src" "$dst" > "$tmp"
  mv "$tmp" "$dst"
}

merge_settings
copy_file "CLAUDE.md"
copy_file "hooks/router.sh"
copy_file "VERSION"
for f in "$SRC"/commands/*.md; do copy_file "commands/$(basename "$f")"; done
for f in "$SRC"/agents/*.md;   do copy_file "agents/$(basename "$f")";   done
copy_file "bin/claude-init.sh" "bin/claude-init"

if [ "$DRY" != "1" ]; then
  chmod +x "$DEST/hooks/router.sh" "$DEST/bin/claude-init"
fi

echo
[ -d "$BACKUP" ] && echo "Backup of overwritten files: $BACKUP"
echo "Done. Start a new Claude session to pick up the changes."
