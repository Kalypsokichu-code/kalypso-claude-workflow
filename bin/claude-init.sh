#!/usr/bin/env bash
# claude-init.sh — scaffold a .claude/ directory for a new project.
#
# Usage:
#   claude-init            # default: settings + gitignore only
#   claude-init --full     # also create rules/, agents/, commands/, hooks/ with stubs
#   claude-init --help
#
# Idempotent: never overwrites existing files. Safe to re-run.

set -euo pipefail
# shellcheck disable=SC2016  # heredoc-like string literals are intentional

FULL=0
case "${1:-}" in
  --help|-h)
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
    exit 0
    ;;
  --full) FULL=1 ;;
  "") : ;;
  *) echo "Unknown flag: $1 (use --help)"; exit 2 ;;
esac

# Must be inside a git repo (scaffold is meant for projects, not home dirs)
if ! git rev-parse --git-dir > /dev/null 2>&1; then
  echo "✗ Not a git repository. cd into a project first, or run 'git init'."
  exit 1
fi

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

# ---- helpers ----
created=0
skipped=0

write_if_absent() {
  local path="$1" content="$2"
  if [ -e "$path" ]; then
    echo "  · skip  $path (exists)"
    skipped=$((skipped+1))
    return
  fi
  mkdir -p "$(dirname "$path")"
  printf '%s' "$content" > "$path"
  echo "  + add   $path"
  created=$((created+1))
}

add_gitignore_entry() {
  local entry="$1"
  touch .gitignore
  if ! grep -Fxq "$entry" .gitignore; then
    printf '%s\n' "$entry" >> .gitignore
    echo "  + .gitignore += $entry"
    created=$((created+1))
  else
    echo "  · .gitignore already has $entry"
    skipped=$((skipped+1))
  fi
}

echo "Scaffolding .claude/ in $ROOT"
echo

# ---- 1. settings.json (committed team defaults) ----
write_if_absent ".claude/settings.json" '{
  "$schema": "https://json.schemastore.org/claude-code-settings.json",
  "permissions": {
    "allow": [],
    "ask": [],
    "deny": []
  },
  "env": {},
  "plansDirectory": "./reports"
}
'

# ---- 2. settings.local.json (git-ignored personal overrides) ----
write_if_absent ".claude/settings.local.json" '{
  "permissions": {
    "allow": [],
    "ask": [],
    "deny": []
  }
}
'

# ---- 3. gitignore entries ----
add_gitignore_entry ".claude/settings.local.json"
add_gitignore_entry ".claude/hooks/config/hooks-config.local.json"
add_gitignore_entry ".claude/agent-memory/"
add_gitignore_entry "reports/"

# ---- 4. full mode: extra dirs with stub examples ----
if [ "$FULL" = "1" ]; then
  # Rules — glob-scoped instructions
  write_if_absent ".claude/rules/example.md" '# Glob: **/*.example

Delete this file and create your own rules scoped to file globs.

Pattern:
- First line must be `# Glob: <pattern>` (the glob that activates this rule).
- Body: instructions Claude follows when touching matching files.

Examples worth creating:
- `# Glob: **/migrations/**` — "show the migration plan and dry-run before applying"
- `# Glob: **/*.env*` — "never echo contents; suggest op:// reference"
- `# Glob: **/package.json` — "never bump deps silently; link changelog"
'

  # Agents — project-specific subagents
  write_if_absent ".claude/agents/example-agent.md" '---
name: example-agent
description: Delete this file. Template for a project-specific subagent.
model: haiku
color: blue
maxTurns: 5
tools: Read, Grep, Glob
permissionMode: default
---

# Example Agent

Describe what this agent does and the constraints it operates under.

Tools granted (in frontmatter) should be the minimum needed — principle of least privilege.
'

  # Commands — project-specific slash commands
  write_if_absent ".claude/commands/example.md" '---
description: Delete this file. Template for a project-specific slash command.
argument-hint: "[optional-arg]"
model: sonnet
---

# Example Command

Instructions for what `/example` should do in this project.

Reference `$ARGUMENTS` for anything the user passes after `/example`.
'

  # Hooks config split (team vs personal)
  write_if_absent ".claude/hooks/config/hooks-config.json" '{
  "description": "Team-shared hook configuration. Commit this file.",
  "disableAllHooks": false,
  "disableLogging": false
}
'
  write_if_absent ".claude/hooks/config/hooks-config.local.json" '{
  "description": "Personal hook overrides. This file is git-ignored."
}
'

  # Agent memory readme
  write_if_absent ".claude/agent-memory/README.md" 'Per-agent persistent state lives here as `<agent-name>/MEMORY.md`.

This whole directory is git-ignored by default — treat as local/personal.
'
fi

echo
echo "Done. Created: $created | Skipped: $skipped"
echo
echo "Next steps:"
echo "  1. Edit .claude/settings.json to add project-specific allow/deny."
echo "  2. Start Claude from this directory: \`claude\`"
if [ "$FULL" != "1" ]; then
  echo "  3. Run with --full to also scaffold rules/, agents/, commands/, hooks/."
fi
