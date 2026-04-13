# kalypso-claude-workflow

My Claude Code setup, packaged so I can drop it into any new machine — and so
anyone curious can see how it all fits together.

It's opinionated. These are the habits I actually use after a year of
tinkering, not the shiny ones I tried for a week.

![ci](https://github.com/Kalypsokichu-code/kalypso-claude-workflow/actions/workflows/ci.yml/badge.svg)

---

## How it fits together

```
                   ┌──────────────────────────┐
                   │    your terminal         │
                   │    $ claude              │
                   └──────────────┬───────────┘
                                  │
                                  ▼
  ┌──────────────────────────────────────────────────────────┐
  │                      ~/.claude/                          │
  │                                                          │
  │   settings.json ─────── three-tier permissions           │
  │       │                 hooks wired to router.sh         │
  │       │                                                  │
  │       ▼                                                  │
  │   hooks/router.sh ────────────────────────┐              │
  │       │                                   │              │
  │       │  case $event in                   │              │
  │       │    PreToolUse)    safety guards   │   HOOK_LOG=1 │
  │       │    Stop)          notify          │  ──────────► │
  │       │    SessionStart)  version check   │  log.jsonl   │
  │       │    *)             no-op (safe)    │              │
  │       │  esac                             │              │
  │       └───────────────────────────────────┘              │
  │                                                          │
  │   CLAUDE.md ─────────── global workflow rules            │
  │   commands/ ─────────── /pr-ready, /audit-deps, etc.     │
  │   agents/pr-reviewer ── read-only subagent, JSON verdict │
  │   bin/claude-init ───── per-project scaffold             │
  └──────────────────────────────────────────────────────────┘
```

The three load-bearing pieces are **`settings.json`** (permissions + hook
wiring), **`router.sh`** (one entry point for every hook event), and the
**pr-reviewer subagent**. Everything else is convenience on top.

---

## What's in here

```
.
├── settings.json          # three-tier permissions + hooks → router.sh
├── settings.example.json  # opt-in knobs (thinking tokens, autocompact)
├── CLAUDE.md              # global workflow rules
├── CLAUDE.example.md      # template for per-project CLAUDE.md
├── hooks/router.sh        # single entry point for every hook event
├── commands/              # five global slash commands
├── agents/pr-reviewer.md  # read-only reviewer, JSON verdict
├── bin/claude-init.sh     # scaffold .claude/ in a new project
├── install.sh             # jq-merges settings; backs up anything overwritten
├── Makefile               # make install / test / uninstall
├── VERSION
└── test/install.bats      # smoke tests (run with `make test`)
```

---

## Install

```bash
git clone https://github.com/Kalypsokichu-code/kalypso-claude-workflow.git
cd kalypso-claude-workflow
make install          # interactive; MERGES into existing ~/.claude/settings.json
make install-force    # skip prompts (still merges)
make install-replace  # overwrite settings.json instead of merging
make dry-run          # show what would change, touch nothing
make uninstall        # restore the latest backup
```

`install.sh` uses `jq` to deep-merge `settings.json` — your `enabledPlugins`,
custom MCP allow-lists, `model`, env vars, and any unknown top-level keys are
preserved. `permissions.allow/ask/deny` arrays are unioned (no duplicates).
Overwritten files are copied to `~/.claude/.backup-<timestamp>/` and
`make uninstall` restores them.

If `jq` isn't installed, the installer falls back to `--replace`. Install it
first (`brew install jq`) for the merge path.

Start a new Claude Code session after installing so the settings pick up.

---

## What this is NOT

- **Not a plugin manager.** It writes files into `~/.claude/` — no marketplace,
  no registry, no sandbox.
- **Not multi-user.** It installs into `$HOME`. If you share a box, install
  per-user.
- **Not a framework.** You're not supposed to depend on the filenames or
  internal structure. Fork it, rip out what you don't want.
- **Not frozen.** I change this repo when my habits change. The `VERSION` file
  reflects the shape at install time.

---

## Opinionated defaults worth knowing

These live in `settings.json` and are easy to change.

- **`"model": "opus"`** as the session default. Best model, highest cost.
  Change to `"sonnet"` / `"haiku"` if that's too much.
- **Three-tier permissions.** Safe commands run silently, state-changing
  commands prompt once, destructive ones are hard-denied even under
  skip-permissions.
- **`MAX_THINKING_TOKENS` and `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` are NOT
  enabled by default.** They're personal preferences. If you want them,
  see `settings.example.json`.

---

## The 7 habits this is built on

Each tip below is self-contained. The **Prompt** block is copy-pasteable
into a Claude Code session so it does the setup for you.

> **Heads up:** the prompts describe the setup in plain English, and Claude
> will produce something close to what's in this repo, but not identical.
> If anything the model generates conflicts with the shipped files
> (`settings.json`, `hooks/router.sh`, `agents/pr-reviewer.md`), trust the
> repo. It's the canonical version.

---

### 1. Plan before you prompt

Any task touching more than two files should start in plan mode. Claude
guesses less when it has to outline first.

**Prompt**

```text
From now on, when I give you any task that touches more than two files
(a refactor, a new feature, anything cross-stack), start by entering
plan mode (shift+tab twice) and write out the plan before touching
code. Include the files you'd change, the approach you'd take, and
anything you're unsure about. Wait for my sign-off before you write a
line of code.

Add this as a persistent rule in my ~/.claude/CLAUDE.md under a
"Workflow" section so it carries across every session.
```

**Why I use it.** Claude guesses less when it has to outline before writing.
I catch a wrong approach in 30 seconds of reading, instead of watching 400
lines appear and throwing them away.

---

### 2. Three-tier permissions

Three lists in `settings.json` (allow, ask, deny) give you safety without
being interrupted on every command.

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   ALLOW     │    │     ASK     │    │    DENY     │
│  (silent)   │    │  (prompt)   │    │  (blocked)  │
├─────────────┤    ├─────────────┤    ├─────────────┤
│ gh          │    │ npm install │    │ rm -rf      │
│ git status  │    │ docker      │    │ git push -f │
│ git diff    │    │ git push    │    │ Read(.env*) │
│ git log     │    │ git commit  │    │ Read(~/.ssh)│
│ bun test    │    │ rm          │    │ Read(~/.aws)│
│ ls          │    │ chmod       │    │ *.pem       │
└─────────────┘    └─────────────┘    └─────────────┘
```

**Prompt**

```text
Open ~/.claude/settings.json and set up three permission tiers for me
using Claude Code's proper tool-pattern syntax.

Allow (run silently): gh, git status, git diff, git log, bun test,
bun lint, ls.

Ask (prompt once per session): npm install, bun install, docker,
git push, git commit, and plain rm without -rf.

Deny (hard-block even under skip-permissions): rm -rf, git push
--force, --no-verify, --no-gpg-sign, force-push to shared branches,
Read(**/.env*), Read(~/.ssh/**), Read(~/.aws/**), *.pem.

Show me a diff before you write the file, and preserve anything
already in there.
```

**Why.** `--dangerously-skip-permissions` felt faster for about two
sessions, then it nuked a branch. Being prompted on every command is the
opposite problem — you end up approving things on autopilot. Three tiers
splits the difference.

---

### 3. Write a real CLAUDE.md

Defaults are generic. A per-project `CLAUDE.md` that layers on top of the
global one cuts hallucinations noticeably. See `CLAUDE.example.md` in this
repo for a template.

**Prompt**

```text
My global ~/.claude/CLAUDE.md already has workflow rules that apply
everywhere.

Help me scaffold a per-project CLAUDE.md that layers on top of it. If
the repo already has code, read what's there first (package manager,
test runner, linter, framework, commit style from git log) and fill
in what you can.

If the repo is fresh, leave clearly-labelled placeholders and add a
short "update this as you go" note at the top so future-me knows the
file is meant to grow.

Add: a two-sentence project description, exact run/test/lint/build
commands, commit and branch conventions, any paths that are
off-limits, and any project-specific overrides to my global workflow
rules. Keep it under 200 lines and write it like notes to myself,
not a README.
```

---

### 4. One router script for every hook

Point every Claude Code hook at the same script. JSON config stays flat,
behaviour lives in bash.

```
  PreToolUse ──┐
  PostToolUse ─┤
  Stop ────────┤    ┌────────────┐    case $1 in
  Notification ┼───►│ router.sh  ├───►   PreToolUse) safety guards
  SessionStart ┤    └────────────┘       Stop)       notify
  … (all 11 events)                      *)          no-op (safe)
                                       esac
```

**Design rule:** unknown events exit 0. A router bug must never block
Claude.

**Prompt**

```text
Set up a single router script at ~/.claude/hooks/router.sh that
handles every Claude Code hook event. Use a bash case statement keyed
off the first argument. Include optional audit logging: if HOOK_LOG=1
is set, append one JSON line per event to ~/.claude/hooks/log.jsonl.
Default-deny (exit 0) on unknown events.

Then update ~/.claude/settings.json to point all hook events at
router.sh, passing the event name as the first argument. Make it
executable.
```

Opt-in flags from your shell rc:

```bash
export HOOK_LOG=1       # append one JSON line per event to log.jsonl
export HOOK_NOTIFY=1    # desktop notification on Stop / Notification (macOS)
```

---

### 5. If you've typed it 3 times, make a slash command

Global slash commands live in `~/.claude/commands/` and apply to every
project. Five are shipped:

| Command           | What it does                                               |
|-------------------|------------------------------------------------------------|
| `/pr-ready`       | typecheck + tests + lint + diff summary + PR title suggest |
| `/audit-deps`     | outdated & vulnerable packages across Node/Rust/Python/Go  |
| `/rotate-secrets` | scan for hardcoded secrets, suggest env/1Password swap     |
| `/explain-repo`   | 1-minute onboarding brief on any repo                      |
| `/commit-split`   | split staged changes into one commit per file              |

Each ships with `allowed-tools` frontmatter so the commands run without
hitting permission prompts mid-execution.

---

### 6. Run Claudes in parallel with worktrees

`claude -w` starts a session in a fresh git worktree, so you can run
several at once on the same repo without branch-switching friction.

---

### 7. Use subagents for review

A subagent runs in its own isolated context with its own model, so the
review doesn't inherit your main session's assumptions.

**`pr-reviewer`** (shipped in `agents/pr-reviewer.md`) is:

- Read-only (tools: `Read`, `Grep`, `Glob`, `Bash(git diff/log/show:*)`,
  `Bash(gh pr view/diff:*)`). It can't write or run tests.
- Opus-powered. Fresh context, no inherited assumptions.
- Required to end with a JSON verdict block:

```json
{
  "verdict": "ship" | "ship-with-changes" | "rethink",
  "must_fix_count": 0,
  "should_address_count": 2,
  "suggestions_count": 1,
  "summary": "one-sentence disposition",
  "top_risks": ["short phrase", "short phrase"]
}
```

That lets you pipe the verdict into `gh pr comment` or a merge gate
without parsing prose.

**Invoke it:**

```text
Use the pr-reviewer subagent to look at my staged changes.
```

---

## Per-project scaffold

`bin/claude-init.sh` installs as `claude-init` on your PATH (add
`~/.claude/bin` to `PATH` after running `install.sh`). In any new repo:

```bash
cd ~/code/new-thing
git init
claude-init           # settings.json + .gitignore entries
claude-init --full    # also adds rules/, agents/, commands/ stubs
```

Idempotent, safe to re-run, never overwrites an existing file.

---

## Development

```bash
make check       # shellcheck + bats (install: brew install bats-core shellcheck)
make test        # smoke tests only
make lint        # shellcheck only
make dry-run     # preview installer changes
```

CI runs on every push and PR — shellcheck, bats, and JSON validation for
`settings.json` and `settings.example.json`.

---

## Demos

Coming soon: short VHS-recorded casts showing `/pr-ready`, the
`pr-reviewer` subagent, and a clean install. Reproduce them with
`vhs demos/<name>.tape`.

---

## License

MIT. Use it, fork it, improve it.
