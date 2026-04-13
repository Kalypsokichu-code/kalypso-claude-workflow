# Project CLAUDE.md

> Delete this line and fill in the sections below. Anything you don't fill in,
> Claude will guess. The point of this file is to stop it guessing.

## What this project is

<One to two sentences. The kind of description you'd give a new hire on day one.>

## Stack

- Language:
- Framework:
- Package manager:
- Test runner:
- Linter / formatter:

## Commands

| What | Command |
|------|---------|
| Install deps | `bun install` |
| Run dev | `bun run dev` |
| Build | `bun run build` |
| Test | `bun test` |
| Lint | `bun run lint` |
| Typecheck | `bun run typecheck` |

## Conventions

- Commits: `<type>(<scope>): <summary>` (conventional commits).
- Branches: `<type>/<short-kebab-summary>` e.g. `feat/pr-reviewer-json`.
- PRs: small, single-concern. Use `/commit-split` if staged changes span multiple concerns.

## Off-limits paths

<Paths Claude should never touch. Examples:>

- `migrations/applied/` — frozen history, never edit
- `vendor/` — generated, never hand-edit
- `*.generated.ts` — regenerated from schema

## Project-specific overrides to the global workflow

<Anything that overrides rules in `~/.claude/CLAUDE.md` for this repo. Examples:>

- "Plan mode first" — skip for files under `scratch/`
- Tests live in `__tests__/` next to source, not in `test/`

## Update this file as you go

If you correct Claude on the same thing twice, add a rule here.
