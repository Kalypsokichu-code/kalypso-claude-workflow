---
description: Audit dependencies for outdated or vulnerable packages across Node, Rust, Python, Swift
model: haiku
allowed-tools:
  - Read
  - Glob
  - Bash(bun outdated:*)
  - Bash(bun audit:*)
  - Bash(npm outdated:*)
  - Bash(npm audit:*)
  - Bash(pnpm outdated:*)
  - Bash(pnpm audit:*)
  - Bash(cargo outdated:*)
  - Bash(cargo audit:*)
  - Bash(cargo tree:*)
  - Bash(pip list:*)
  - Bash(pip-audit:*)
  - Bash(swift package show-dependencies)
---

# Audit Dependencies

Scan the current project for dependency issues. Do not modify any files.

## Steps

1. **Detect ecosystems** by checking for manifest files in the repo root and up to 2 levels deep:
   - `package.json` → Node/Bun
   - `Cargo.toml` → Rust
   - `pyproject.toml` / `requirements.txt` → Python
   - `Package.swift` → Swift
   - `Gemfile` → Ruby
   - `go.mod` → Go

2. **Check outdated** for each detected ecosystem:
   - Bun: `bun outdated`
   - npm: `npm outdated`
   - pnpm: `pnpm outdated`
   - Cargo: `cargo outdated` if installed, else `cargo tree --depth 1`
   - pip: `pip list --outdated`
   - Swift: `swift package show-dependencies`

3. **Check vulnerabilities**:
   - Node: `npm audit --json` or `bun audit` (silent failure tolerated)
   - Cargo: `cargo audit` if installed
   - Python: `pip-audit` if installed

4. **Report as a table** grouped by severity:
   | Package | Current | Latest | Severity | Notes |

## Guidance

- Only report. Never run `update`, `install`, or modify lockfiles.
- If a tool isn't installed, note it and skip.
- Flag major version bumps separately — they usually need human review.
