#!/usr/bin/env bash
# ~/.claude/hooks/router.sh — single entry point for every Claude Code hook event.
#
# Usage (from settings.json):  router.sh <EventName>
#   The event name is $1. Claude Code also pipes JSON on stdin for most events.
#
# Design rules:
#   - Never block Claude on a router bug: unknown events exit 0.
#   - Per-event logic goes in the case below; keep each branch small and read-only
#     unless you explicitly want to block a tool (PreToolUse, exit 2 + stderr).
#   - Opt-in audit log: HOOK_LOG=1 claude  →  tails at ~/.claude/hooks/log.jsonl
#   - Opt-in desktop notifications (macOS): HOOK_NOTIFY=1

set -u

event="${1:-unknown}"
log_file="${HOME}/.claude/hooks/log.jsonl"

# Read stdin once; events without payload leave it empty.
payload=""
if [ ! -t 0 ]; then
  payload="$(cat 2>/dev/null || true)"
fi

# ---------- optional audit log ----------
if [ "${HOOK_LOG:-0}" = "1" ]; then
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  printf '{"ts":"%s","event":"%s","cwd":"%s","payload":%s}\n' \
    "$ts" "$event" "$PWD" "${payload:-null}" >> "$log_file" 2>/dev/null || true
fi

# ---------- helpers ----------
notify() {
  # Desktop notification on macOS; no-op elsewhere or if disabled.
  [ "${HOOK_NOTIFY:-0}" = "1" ] || return 0
  command -v osascript >/dev/null 2>&1 || return 0
  osascript -e "display notification \"$1\" with title \"Claude Code\"" >/dev/null 2>&1 || true
}

jq_get() {
  # Safe jq extraction; empty string on any failure (missing jq, bad JSON, null).
  command -v jq >/dev/null 2>&1 || { echo ""; return; }
  printf '%s' "$payload" | jq -r "$1 // empty" 2>/dev/null || echo ""
}

# ---------- per-event behaviour ----------
case "$event" in

  PreToolUse)
    # Defensive guards — exit 2 + stderr blocks the tool even if permissions slip.
    cmd="$(jq_get '.tool_input.command')"
    case "$cmd" in
      *"rm -rf /"*|*"rm -rf \$HOME"*|*"rm -rf ~"*)
        printf 'blocked by router: rm -rf targeting home/root\n' >&2
        exit 2
        ;;
      *"--no-verify"*)
        printf 'blocked by router: --no-verify bypasses hooks; fix the hook failure instead\n' >&2
        exit 2
        ;;
      *"--no-gpg-sign"*)
        printf 'blocked by router: --no-gpg-sign bypasses commit signing\n' >&2
        exit 2
        ;;
    esac
    # Block force-push to shared branches (main/master/develop/release/*).
    case "$cmd" in
      *"git push"*"--force"*|*"git push"*" -f "*|*"git push"*" -f")
        case "$cmd" in
          *" main"*|*" master"*|*" develop"*|*" release"*)
            printf 'blocked by router: force-push to shared branch — rebase or open a PR\n' >&2
            exit 2
            ;;
        esac
        ;;
    esac
    ;;

  PostToolUse|PostToolUseFailure)
    # No-op by default. Add tool-specific follow-ups here.
    :
    ;;

  UserPromptSubmit)
    # Could inject context (e.g. current git branch) via stdout; off by default.
    :
    ;;

  Stop|StopFailure)
    notify "Session finished"
    ;;

  Notification)
    # Claude surfaced a notification to the user; mirror to desktop if enabled.
    msg="$(jq_get '.message')"
    [ -n "$msg" ] && notify "$msg"
    ;;

  PermissionRequest)
    :
    ;;

  SessionStart)
    # Warn if the installed workflow is behind the latest tagged VERSION.
    local_ver="$(cat "${HOME}/.claude/VERSION" 2>/dev/null || echo "")"
    if [ -n "$local_ver" ] && [ -n "${CLAUDE_WORKFLOW_REMOTE_VERSION:-}" ]; then
      if [ "$local_ver" != "$CLAUDE_WORKFLOW_REMOTE_VERSION" ]; then
        echo "workflow: installed ${local_ver}, latest ${CLAUDE_WORKFLOW_REMOTE_VERSION} — run install.sh to update" >&2
      fi
    fi
    ;;

  SessionEnd|PreCompact)
    :
    ;;

  *)
    # Unknown event — log and exit 0. Never block Claude on a router bug.
    if [ "${HOOK_LOG:-0}" = "1" ]; then
      printf '{"ts":"%s","event":"unknown:%s"}\n' \
        "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$event" >> "$log_file" 2>/dev/null || true
    fi
    ;;
esac

exit 0
