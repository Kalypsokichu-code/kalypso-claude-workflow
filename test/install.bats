#!/usr/bin/env bats
# Smoke tests for install.sh. Run with: bats test/
#
# Each test gets a fresh $HOME under $BATS_TEST_TMPDIR so real ~/.claude is
# never touched.

setup() {
  REPO="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME"
}

@test "dry-run on empty home writes nothing" {
  run "$REPO/install.sh" --dry-run --force
  [ "$status" -eq 0 ]
  [ ! -e "$HOME/.claude/settings.json" ]
  [ ! -e "$HOME/.claude/hooks/router.sh" ]
}

@test "clean install creates all expected files" {
  run "$REPO/install.sh" --force
  [ "$status" -eq 0 ]
  [ -f "$HOME/.claude/settings.json" ]
  [ -f "$HOME/.claude/CLAUDE.md" ]
  [ -x "$HOME/.claude/hooks/router.sh" ]
  [ -x "$HOME/.claude/bin/claude-init" ]
  [ -f "$HOME/.claude/VERSION" ]
  [ -f "$HOME/.claude/agents/pr-reviewer.md" ]
  [ -f "$HOME/.claude/commands/pr-ready.md" ]
}

@test "installed settings.json is valid JSON" {
  "$REPO/install.sh" --force >/dev/null
  run jq empty "$HOME/.claude/settings.json"
  [ "$status" -eq 0 ]
}

@test "re-run on clean install is idempotent (no backup needed)" {
  "$REPO/install.sh" --force >/dev/null
  run "$REPO/install.sh" --force
  [ "$status" -eq 0 ]
  # No backup dir should have been created — nothing differed.
  run bash -c "ls -d $HOME/.claude/.backup-* 2>/dev/null | wc -l"
  [ "$output" -eq 0 ]
}

@test "merge preserves existing top-level keys" {
  mkdir -p "$HOME/.claude"
  cat > "$HOME/.claude/settings.json" <<'JSON'
{
  "enabledPlugins": { "my-plugin": true },
  "customKey": "preserved",
  "permissions": { "allow": ["mcp__custom"] }
}
JSON
  "$REPO/install.sh" --force >/dev/null
  run jq -r '.enabledPlugins["my-plugin"]' "$HOME/.claude/settings.json"
  [ "$output" = "true" ]
  run jq -r '.customKey' "$HOME/.claude/settings.json"
  [ "$output" = "preserved" ]
  run jq -r '.permissions.allow | index("mcp__custom")' "$HOME/.claude/settings.json"
  [ "$output" != "null" ]
}

@test "merge unions permissions.allow without duplicates" {
  mkdir -p "$HOME/.claude"
  cat > "$HOME/.claude/settings.json" <<'JSON'
{ "permissions": { "allow": ["Bash(ls:*)", "mcp__custom"] } }
JSON
  "$REPO/install.sh" --force >/dev/null
  # ls:* is in both files — should appear exactly once.
  run bash -c "jq '.permissions.allow | map(select(. == \"Bash(ls:*)\")) | length' '$HOME/.claude/settings.json'"
  [ "$output" = "1" ]
  # Custom entry survives.
  run jq -r '.permissions.allow | index("mcp__custom")' "$HOME/.claude/settings.json"
  [ "$output" != "null" ]
}

@test "--replace overwrites settings.json" {
  mkdir -p "$HOME/.claude"
  cat > "$HOME/.claude/settings.json" <<'JSON'
{ "customKey": "should-be-gone" }
JSON
  "$REPO/install.sh" --force --replace >/dev/null
  run jq -r '.customKey // "absent"' "$HOME/.claude/settings.json"
  [ "$output" = "absent" ]
}

@test "uninstall restores the most recent backup" {
  mkdir -p "$HOME/.claude"
  # User's original file: no hooks, no model.
  echo '{"marker": "original"}' > "$HOME/.claude/settings.json"
  "$REPO/install.sh" --force >/dev/null
  # After install, shipped keys (model, hooks) should exist.
  run jq -r '.model' "$HOME/.claude/settings.json"
  [ "$output" = "opus" ]

  "$REPO/install.sh" --uninstall >/dev/null
  # Backup restored: original content returns, shipped keys are gone.
  run jq -r '.marker' "$HOME/.claude/settings.json"
  [ "$output" = "original" ]
  run jq -r '.model // "absent"' "$HOME/.claude/settings.json"
  [ "$output" = "absent" ]
}

@test "router.sh exits 0 on unknown event" {
  "$REPO/install.sh" --force >/dev/null
  run "$HOME/.claude/hooks/router.sh" NonexistentEvent
  [ "$status" -eq 0 ]
}

@test "router.sh blocks rm -rf on home" {
  "$REPO/install.sh" --force >/dev/null
  run bash -c 'echo "{\"tool_input\":{\"command\":\"rm -rf ~\"}}" | "$HOME/.claude/hooks/router.sh" PreToolUse'
  [ "$status" -eq 2 ]
}

@test "router.sh blocks --no-verify" {
  "$REPO/install.sh" --force >/dev/null
  run bash -c 'echo "{\"tool_input\":{\"command\":\"git commit --no-verify -m x\"}}" | "$HOME/.claude/hooks/router.sh" PreToolUse'
  [ "$status" -eq 2 ]
  [[ "$output" == *"--no-verify"* ]]
}

@test "router.sh blocks --no-gpg-sign" {
  "$REPO/install.sh" --force >/dev/null
  run bash -c 'echo "{\"tool_input\":{\"command\":\"git commit --no-gpg-sign -m x\"}}" | "$HOME/.claude/hooks/router.sh" PreToolUse'
  [ "$status" -eq 2 ]
}

@test "router.sh blocks force-push to main" {
  "$REPO/install.sh" --force >/dev/null
  run bash -c 'echo "{\"tool_input\":{\"command\":\"git push --force origin main\"}}" | "$HOME/.claude/hooks/router.sh" PreToolUse'
  [ "$status" -eq 2 ]
  [[ "$output" == *"shared branch"* ]]
}

@test "router.sh blocks force-push to master" {
  "$REPO/install.sh" --force >/dev/null
  run bash -c 'echo "{\"tool_input\":{\"command\":\"git push -f origin master\"}}" | "$HOME/.claude/hooks/router.sh" PreToolUse'
  [ "$status" -eq 2 ]
}

@test "router.sh allows force-push to feature branch" {
  "$REPO/install.sh" --force >/dev/null
  run bash -c 'echo "{\"tool_input\":{\"command\":\"git push --force origin feat/my-branch\"}}" | "$HOME/.claude/hooks/router.sh" PreToolUse'
  [ "$status" -eq 0 ]
}

@test "router.sh allows clean git commit" {
  "$REPO/install.sh" --force >/dev/null
  run bash -c 'echo "{\"tool_input\":{\"command\":\"git commit -m ok\"}}" | "$HOME/.claude/hooks/router.sh" PreToolUse'
  [ "$status" -eq 0 ]
}
