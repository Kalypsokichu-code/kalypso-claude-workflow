# kalypso-claude-workflow

My Claude Code setup, packaged so I can drop it into any new machine, and so
anyone curious can see how it all fits together.

It's opinionated. These are the habits I actually use after a year of
tinkering, not the shiny ones I tried for a week.

---

## What's in here

```
.
├── settings.json       # three-tier permissions, hooks wired to router.sh
├── CLAUDE.md           # global workflow rules
├── hooks/
│   └── router.sh       # single entry point for every hook event
├── commands/           # five global slash commands
│   ├── pr-ready.md
│   ├── audit-deps.md
│   ├── rotate-secrets.md
│   ├── explain-repo.md
│   └── commit-split.md
├── agents/
│   └── pr-reviewer.md  # read-only reviewer in isolated context
├── bin/
│   └── claude-init.sh  # scaffold .claude/ in a new project
└── install.sh          # drop everything into ~/.claude/
```

---

## Install

```bash
git clone https://github.com/Kalypsokichu-code/kalypso-claude-workflow.git
cd kalypso-claude-workflow
./install.sh            # interactive, asks before overwriting
./install.sh --dry-run  # see what would change first
./install.sh --force    # skip prompts
```

Overwritten files are backed up to `~/.claude/.backup-<timestamp>/`.
Start a new Claude Code session after installing so the settings pick up.

### Read before you install

A few opinionated defaults you'll want to know about. All of these live in
`settings.json` and are easy to change.

- **`"model": "opus"`** sets Opus as the default for every session. It's the
  best model for hard work and the most expensive. If you don't want that,
  drop this key or set it to `"sonnet"` / `"haiku"`.
- **`CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=80`** compacts your context at 80%
  instead of the default 92%, which I find keeps the model sharper on long
  sessions. Remove it if you'd rather use the default.
- **`MAX_THINKING_TOKENS=10000`** gives the model more headroom on extended
  thinking. Lower it if you want faster, cheaper responses.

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

**When I use it**

Anything that feels bigger than a one-liner. Multi-file refactors, new
features, cross-stack changes, anything where the approach isn't obvious. If
I'm tempted to type a long vague prompt, that's my signal to plan first.

**Why I use it**

Claude guesses less when it has to outline before writing. I catch a wrong
approach in 30 seconds of reading, instead of watching 400 lines appear and
throwing them away. The plan also stays in the session as a reference, so
"wait, did we decide to use X or Y?" stops happening halfway through.

---

### 2. Three-tier permissions

Three lists in `settings.json` (allow, ask, deny) give you safety without
being interrupted on every command.

**Prompt**

```text
Open ~/.claude/settings.json and set up three permission tiers for me
using Claude Code's proper tool-pattern syntax.

Allow (run silently): gh, git status, git diff, git log, bun test,
bun lint, ls, cat.

Ask (prompt once per session): npm install, bun install, docker,
git push, git commit, and plain rm without -rf.

Deny (hard-block even under skip-permissions): rm -rf, git push
--force to main or master, any Read(./.env*), Read(~/.ssh/**),
Read(~/.aws/**).

Show me a diff before you write the file, and preserve anything
already in there.
```

**When I use it**

Configured once, globally. I only revisit when a new tool earns silent trust,
or when something blew up and I want to promote a pattern to deny.

**Why I use it**

A three-tier system strikes a balance. The safe 80% runs quietly,
state-changing actions prompt me once, and truly destructive actions are
blocked, even if I try to bypass them. `--dangerously-skip-permissions` felt
faster for about two sessions, then it nuked a branch. Being prompted on
every command is the opposite problem, because you end up approving things
on autopilot.

---

### 3. Write a real CLAUDE.md

Defaults are generic. A per-project `CLAUDE.md` that layers on top of the
global one cuts hallucinations noticeably.

**Prompt**

```text
My global ~/.claude/CLAUDE.md already has workflow rules that apply
everywhere.

Help me scaffold a per-project CLAUDE.md that layers on top of it. If
the repo already has code, read what's there first (package manager,
test runner, linter, framework, commit style from git log) and fill
in what you can.

If the repo is fresh, leave clearly-labelled placeholders for stack,
run commands, and conventions, and add a short "update this as you
go" note at the top so future-me knows the file is meant to grow.

Add: a two-sentence project description, exact run/test/lint/build
commands, commit and branch conventions, any paths that are
off-limits, and any project-specific overrides to my global workflow
rules. Keep it under 200 lines and write it like notes to myself,
not a README. Place it at the repo root.
```

**When I use it**

First thing I do in any new repo, before I ask Claude to do anything real.
Even if the repo is empty, the file gets created with placeholders, so
there's somewhere obvious to add context as I go. Then I update it whenever
I correct Claude on the same thing twice.

**Why I use it**

Global handles the parts of how I work that don't change project to project.
Per-project `CLAUDE.md` is where the specifics live, and those specifics are
almost never fully known on day one. Treating it as a growing file instead
of a one-shot write means I'm not guessing in advance. Every correction
gets folded back in.

---

### 4. One router script for every hook

Point every Claude Code hook at the same script. JSON config stays flat,
behaviour lives in bash.

**Prompt**

```text
Set up a single router script at ~/.claude/hooks/router.sh that
handles every Claude Code hook event (PreToolUse, PostToolUse, Stop,
Notification, SessionStart, UserPromptSubmit, all of them).

Use a bash case statement keyed off the first argument (the event
name). Include optional audit logging: if the env var HOOK_LOG=1 is
set, append one JSON line per event to ~/.claude/hooks/log.jsonl
with timestamp, event name, and the payload.

Then update ~/.claude/settings.json to point all hook events at
router.sh, passing the event name as the first argument. Make the
script executable (chmod +x).
```

**When I use it**

Any time I want Claude to do something automatic on an event. Blocking a
command before it runs, logging a tool call, pinging me when a long task
finishes. I edit the one script, not the JSON.

**Why I use it**

JSON hook config gets grim fast. Duplicated commands, escaped quotes, no
comments, no logic. One bash script with a case statement is easier to
read, extend, and debug. The audit log is the quiet bonus. Running
`HOOK_LOG=1 claude` then `tail -f ~/.claude/hooks/log.jsonl | jq` lets me
see exactly what a session did, which has saved me when something "worked"
but somehow broke anyway.

---

### 5. If you've typed it 3 times, make a slash command

Global slash commands live in `~/.claude/commands/` and apply to every
project.

**Prompt**

```text
Create five global slash commands in ~/.claude/commands/, each as a
markdown file with YAML frontmatter (name, description,
allowed-tools).

(1) pr-ready.md: runs typecheck, tests, and lint, then summarises
the diff and suggests a commit message.

(2) audit-deps.md: scans the project for outdated or vulnerable
packages across whichever ecosystem it detects.

(3) rotate-secrets.md: finds hardcoded secrets and suggests
1Password or env-based alternatives.

(4) explain-repo.md: produces a one-minute onboarding brief (what
this repo is, how to run it, the five files I'd read first).

(5) commit-split.md: takes currently staged changes and splits them
into one clean commit per file with real messages.
```

**When I use it**

The moment I catch myself typing the same multi-step prompt a third time.
If I've asked Claude to "run typecheck, then tests, then lint, then
summarise the diff" twice, the third time it becomes `/pr-ready`.

**Why I use it**

Five minutes to write a command, hours saved across a month. Once they're
global, every project I touch inherits them with no per-repo setup. Same
compounding payoff as aliasing `gco` for `git checkout` ten years ago.
Small, invisible, constant.

---

### 6. Run Claudes in parallel with worktrees

`claude -w` starts a session in a fresh git worktree, so you can run
several at once on the same repo without branch-switching friction.

**Prompt**

```text
Walk me through using claude -w on this repo. Explain how the
worktree lifecycle works (when it's auto-cleaned up, when it isn't)
and help me set a tab naming convention so I can run three or four
sessions in parallel without losing track of which is which.

Show me the exact commands to start one, how to bring finished work
back to my main branch, and how to clean up leftover worktrees if a
session ended without committing. If my shell config supports
coloured tab titles, wire up a helper so each claude -w session gets
a distinct colour.
```

**When I use it**

When one Claude is stuck on a slow build, a long plan, or a big refactor,
and I want to start something unrelated without waiting. Also when I want
to try two approaches to the same problem side by side and compare the
outputs.

**Why I use it**

Branch switching costs real time. Stashing, dev server restart, Claude
losing the thread. Worktrees sidestep all of it. Each session has its own
checkout, its own working directory, its own Claude context. Three or four
in parallel is a normal afternoon.

---

### 7. Use subagents for review

A subagent runs in its own isolated context with its own model, so the
review doesn't inherit your main session's assumptions.

**Prompt**

```text
Create a global pr-reviewer subagent for me at
~/.claude/agents/pr-reviewer.md.

Write it as a proper subagent markdown file with YAML frontmatter.
Use Opus as the model. Give it read-only tools only (Read, Grep,
Glob, and Bash scoped to git diff, git log, and git show).

The system prompt should focus on correctness, security, clarity,
and whether the change respects the repo's CLAUDE.md. It should run
in its own isolated context so it doesn't inherit my main session's
assumptions, and it should flag real issues (not lint-level
nitpicks). Tell it to finish with a short verdict: ship,
ship-with-changes, or rethink.
```

**When I use it**

Before I open a pull request. Or after any chunky piece of work where I
want a real second read before calling it done. I invoke it by saying
something like *"use the pr-reviewer subagent to look at my staged
changes"* in my main session.

**Why I use it**

My main session is the worst possible judge of its own work. It's already
sold on the approach and full of my assumptions. A fresh subagent with no
history is the only way to get an honest second opinion without starting a
whole new session.

---

## Bonus: per-project scaffold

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

## License

MIT. Use it, fork it, improve it.
