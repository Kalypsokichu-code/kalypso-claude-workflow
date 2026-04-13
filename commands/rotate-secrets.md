---
description: Scan the repo for hardcoded secrets and suggest 1Password/env-based alternatives
model: sonnet
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(rg:*)
  - Bash(git log:*)
  - Bash(git ls-files:*)
---

# Rotate Secrets

Scan the current project for hardcoded secrets and suggest how to rotate them. Do not modify files.

## Steps

1. **Scan** using `rg` (ripgrep) with these patterns (respect `.gitignore`):
   - API key formats: `sk-[a-zA-Z0-9]{20,}`, `AIza[0-9A-Za-z_-]{35}`, `ghp_[0-9A-Za-z]{36}`, `glpat-[0-9A-Za-z_-]{20}`
   - Generic: `(api[_-]?key|secret|token|password|passwd|bearer)\s*[=:]\s*['"][^'"]{8,}['"]`
   - AWS: `AKIA[0-9A-Z]{16}`, `aws_secret_access_key`
   - URLs with creds: `://[^:]+:[^@]+@`
   - Private keys: `-----BEGIN (RSA|DSA|EC|OPENSSH) PRIVATE KEY-----`

2. **Exclude** common false-positive paths: `node_modules/`, `.git/`, `dist/`, `build/`, test fixtures named `*.test.*` or `*.spec.*` (note them separately for review).

3. **Classify each finding**:
   - 🔴 **Rotate immediately** — live-looking credentials in source code
   - 🟡 **Review** — looks like a token but could be a placeholder/test fixture
   - ⚪ **Likely safe** — matches pattern but in `.env.example`, docs, or comments

4. **Report** as a table:
   | Severity | File:line | Pattern | Suggested replacement |

5. **For each finding** in 🔴 or 🟡, suggest a replacement:
   - `process.env.X` / `os.getenv("X")` etc.
   - 1Password CLI reference: `op://<vault>/<item>/<field>`
   - Reference the project's existing secrets management if detected (`.env`, Doppler, Vault, etc.)

## Guardrails

- Read-only. Never delete, modify, or commit anything.
- Never echo the full secret value in the report — truncate to first 4 and last 4 chars: `sk-abcd...wxyz`.
- If the scan finds a secret in a file that's already git-tracked, include a callout that rotation is mandatory (git history already contains it).
