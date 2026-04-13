---
description: Split currently-staged changes into per-file commits with descriptive messages
model: sonnet
allowed-tools:
  - Read
  - Bash(git status:*)
  - Bash(git diff:*)
  - Bash(git log:*)
  - Bash(git add:*)
  - Bash(git reset:*)
  - Bash(git commit:*)
---

# Commit Split

Split staged changes into one commit per file, each with a message specific to that file's changes.

## Pre-flight

1. Run `git status --short`. If nothing is staged, stop and report.
2. Run `git diff --cached --name-only` to list staged files.
3. If any file has both staged and unstaged changes, show them and ask whether to include or skip the unstaged portion.

## Per-file loop

For each staged file:

1. Show `git diff --cached -- <file>`.
2. Determine commit type (`feat`, `fix`, `refactor`, `chore`, `docs`, `test`, `style`, `build`).
3. Draft a message in conventional format:
   ```
   <type>(<scope>): <summary>

   <body — optional, only if the why is non-obvious>
   ```
4. Unstage everything (`git reset HEAD --`), then re-stage only that one file (`git add <file>`), then commit:
   ```
   git commit -m "$(cat <<'EOF'
   <message>

   Co-Authored-By: Claude <noreply@anthropic.com>
   EOF
   )"
   ```
5. Report the created commit SHA.

## After all commits

- Run `git log --oneline -n <N>` where N = number of commits created, and show the user.
- Do NOT push. The user pushes when they're satisfied.

## Guardrails

- If any commit fails a pre-commit hook, STOP. Report the failure. Don't `--no-verify`.
- If a file contains what looks like a secret, skip the file and flag it — do not commit.
