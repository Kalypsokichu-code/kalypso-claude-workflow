---
description: Verify the branch is ready to open a PR — typecheck, tests, lint, diff summary, commit message suggestion
argument-hint: "[base-branch]"
model: sonnet
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git status)
  - Bash(git diff:*)
  - Bash(git log:*)
  - Bash(bun run:*)
  - Bash(bun test:*)
  - Bash(npm run:*)
  - Bash(npm test:*)
  - Bash(pnpm run:*)
  - Bash(pnpm test:*)
  - Bash(cargo check:*)
  - Bash(cargo test:*)
  - Bash(cargo clippy:*)
  - Bash(pytest:*)
  - Bash(mypy:*)
  - Bash(ruff check:*)
  - Bash(swift build:*)
  - Bash(swift test:*)
---

# PR Ready

Check that the current branch is ready to open a pull request against `$ARGUMENTS` (default: `main`).

## Steps

1. **Branch state**
   - Run `git status` and list any uncommitted changes. If the tree is dirty, stop and report.
   - Run `git log --oneline <base>..HEAD` to list commits that will be in the PR.
   - Run `git diff <base>...HEAD --stat` for a file-level summary.

2. **Verification** (run in parallel where possible)
   - Detect the project type from the repo root:
     - Node/Bun: `package.json` → run `bun run typecheck`, `bun run test`, `bun run lint` if the scripts exist.
     - Rust: `Cargo.toml` → run `cargo check`, `cargo test`, `cargo clippy`.
     - Python: `pyproject.toml`/`requirements.txt` → run `pytest`, `mypy`, `ruff check` if configured.
     - Swift: `Package.swift` → run `swift build` and `swift test`.
   - Skip any check the project doesn't define. Report what you ran and what you skipped.

3. **Diff review**
   - Scan the diff for: `console.log`, `TODO`, `FIXME`, `dbg!`, `print()` debug prints, commented-out code blocks, hardcoded secrets (API keys, tokens, URLs with credentials).
   - Report each with file:line.

4. **Commit message suggestion**
   - If there are multiple commits, suggest a PR title (conventional commits style: `type(scope): summary`).
   - Draft a 2-3 bullet PR description covering what and why.

## Final report

```
✓/✗ Typecheck
✓/✗ Tests
✓/✗ Lint
✓/✗ No debug leftovers
Suggested PR title: ...
Suggested description: ...
```

Do NOT commit, push, or open the PR — this command only diagnoses readiness.
