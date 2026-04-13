#!/usr/bin/env bash
# ~/.claude/hooks/router.sh
# Single entry point for all Claude Code hook events.
# Logs to jsonl when HOOK_LOG=1. Extend with per-event behaviour below.
#
# Usage (from settings.json): router.sh <EventName>
#   The event name is passed as $1; Claude Code also pipes JSON on stdin.

set -u
event="${1:-unknown}"
log_file="${HOME}/.claude/hooks/log.jsonl"

# Read stdin once (events with payload) — non-blocking if empty
payload=""
if [ -p /dev/stdin ] || [ ! -t 0 ]; then
  payload="$(cat 2>/dev/null || true)"
fi

# Optional logging (set HOOK_LOG=1 to enable)
if [ "${HOOK_LOG:-0}" = "1" ]; then
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  # Minimal JSON line; payload is already JSON (or empty)
  printf '{"ts":"%s","event":"%s","cwd":"%s","payload":%s}\n' \
    "$ts" "$event" "$PWD" "${payload:-null}" >> "$log_file" 2>/dev/null || true
fi

# Add your own per-event behaviour below. A few examples:
#
#   case "$event" in
#     Stop)
#       # Desktop notification when a long task finishes (macOS)
#       osascript -e 'display notification "Claude finished" with title "cc"' ;;
#     PreToolUse)
#       # Inspect $payload, block a tool by exiting non-zero with a message on stderr
#       ;;
#   esac

exit 0
