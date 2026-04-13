---
description: Onboarding summary for a codebase — what it is, how to run it, key files, conventions
argument-hint: "[area-to-focus]"
model: sonnet
context: fork
allowed-tools:
  - Read
  - Grep
  - Glob
  - Bash(git log:*)
  - Bash(git remote -v)
  - Bash(ls:*)
---

# Explain Repo

Produce an onboarding summary for the current repo. If `$ARGUMENTS` is provided, focus on that area (e.g., `auth`, `frontend`, `migrations`).

## Steps

1. **Identify the repo**
   - Read `README.md`, `CLAUDE.md` (if present), `package.json`/`Cargo.toml`/`pyproject.toml` name+description.
   - Detect primary language and frameworks from manifests and file extensions.

2. **Map the structure**
   - List top-level directories with 1-line purpose each. Infer from names and peek inside unclear ones.
   - Identify entry points (main files, CLI binaries, HTTP server bootstrap).

3. **How to run it**
   - Extract run/build/test commands from `package.json` scripts, `Makefile`, `justfile`, `Cargo.toml` bins.
   - Note required env vars from `.env.example` or config docs.
   - Note any service dependencies (databases, Redis, etc.) from `docker-compose.yml`.

4. **Conventions & patterns**
   - Testing framework and where tests live
   - Linter/formatter config
   - Commit message style (sample recent commits)
   - Anything called out in `CLAUDE.md` or `CONTRIBUTING.md`

5. **Critical files to know** — 5-10 highest-leverage files, each with 1 sentence on why.

## Output format

```
# <Project Name>
<1-sentence what-it-is>

## Stack
<languages, frameworks, key libs>

## Run it
<commands>

## Structure
<tree with purposes>

## Critical files
- path/to/file.ts — why

## Conventions
<bullets>

## Next steps for a new contributor
<3 bullets>
```

Keep the whole report under ~300 lines.
