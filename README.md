# claude-skills

Personal Claude Code skills and automation.

- `skills/<name>/SKILL.md` — one skill per directory, symlinked into `~/.claude/skills/`
- `scripts/navi3-sync.sh` — cron/launchd wrapper that runs `skills/navi3-sync/SKILL.md` unattended

| skill | what it does |
| --- | --- |
| `/navi3-setup` | asks for this machine's repo, branch, paths and account ids; writes `~/.claude/navi3-setup.json` |
| `/new-task` | opens a worktree, implements the task you typed, opens a draft PR |
| `/open-draft-pr` | commits, pushes, and opens a draft PR for work already finished on the current branch |
| `/open-gh-issue` | opens a GitHub issue kept deliberately short — title within 15 字, visible body within 30 字, everything else folded into `<details>` |
| `/navi3-issue-research` | researches each unresearched medium/low-priority issue and comments a plan |
| `/navi3-issue-ship` | implements one researched issue in a worktree and opens a draft PR |
| `/navi3-sync` | syncs GitHub issues into the navi project management tool |
| `/navi-checkout` | surveys every worktree, then pushes only the local work you tick off a checklist |
| `/wrap-up-feature` | summarises the branch's architecture, data flow and business decisions; after you reply ok, merges it into `main`, bumps the version and pushes |
| `/tpm` | talks a feature through and writes a spec, stopping before any code |
| `/facts` | briefs you on the critical facts and implications of an effort, before or after it is built |
| `/bro` | restates the last message in plain language, no jargon |
| `/explain-in-sequence-diagram` | traces a flow in the real code and writes it to the project root as a Mermaid sequence diagram |
| `/explain-in-activity-diagram` | traces a process in the real code and writes it to the project root as a Mermaid activity diagram |
| `/explain-me` | explains one thing in the register of Vue's reference docs; if the reader is already lost, works out what is blocking them and answers that instead |

## The skill format

Everything here is a skill: `skills/<name>/SKILL.md`, invoked as `/<name>`. Claude Code merged
custom commands into skills, so all of these used to be `commands/*.md` files. Same invocation,
but a skill gets a directory of its own for supporting files, and frontmatter that decides who is
allowed to start it.

The conventions this repo follows:

| field | where it is used |
| --- | --- |
| `name`, `description` | every skill. `description` is the only thing Claude sees until the skill is invoked, so it says what the skill does *and* when it applies |
| `argument-hint` | the skills that take an argument — shown while you autocomplete `/name` |
| `allowed-tools` | the read-only ones (`/tpm`, the three `explain-*`) — Read/Grep/Glob without a permission prompt |
| `disable-model-invocation: true` | `/new-task`, `/navi-checkout`, `/open-gh-issue`, `/wrap-up-feature` — they push branches, open PRs, file issues, push `main`. A person starts those, not Claude deciding the moment looks right |
| `disallowed-tools: AskUserQuestion` | `/navi3-sync`, `/navi3-issue-research`, `/navi3-issue-ship` — they run unattended, where a question waits forever for a person who isn't there |

`/navi3-setup` and `/open-draft-pr` are deliberately left model-invocable: `/new-task` and
`/navi-checkout` call them through the Skill tool, and `disable-model-invocation` would hide them
from exactly that caller.

`/facts` and `/bro` started as skills in
[backnotprop/bro](https://github.com/backnotprop/bro), became commands here, and are now skills
again.

## Install (a new Mac, or somebody else's)

Prerequisites (skip anything already installed):

```bash
npm install -g @anthropic-ai/claude-code
brew install gh && gh auth login
```

Then one line to clone (or update) and install. Keep the clone wherever you like —
`install.sh` works out its own location:

```bash
D=~/Documents/GitHub && mkdir -p $D && (gh repo clone itsyungtse/claude-skills $D/claude-skills 2>/dev/null || git -C $D/claude-skills pull -q) && $D/claude-skills/install.sh
```

This repo is **private**, so a `curl | bash` from raw.githubusercontent.com won't work without embedding a token — the line above uses `gh`, which is already authenticated, to clone or pull, then runs `install.sh`. Anyone else needs to be granted access to the repo first, otherwise the clone step fails.

### What install.sh does

It symlinks every `skills/*/` and `scripts/*` into `~/.claude/skills` and `~/.claude/scripts`
(plus any `commands/*.md`, though this repo no longer ships one). Because those are links and not
copies, editing a skill from inside Claude Code edits the file **in this repo** — it shows up in
`git status` in the clone, and a commit + push is the whole sync. A later `git pull` updates
every machine that linked. Safe to re-run at any time.

Three things to know:

- **A real file at the destination wins.** `install.sh` will not clobber one: it prints
  `SKIP` and counts it in a summary at the end. That file shadows this repo, so editing the
  repo has no effect on it. Re-run with `--force` to replace them — each old copy is kept as
  `<destination>.bak`, so nothing is lost.
- **Old command links get pruned.** Every skill here used to be a `~/.claude/commands/*.md`
  link, and those links dangle once the file moves into `skills/`. `install.sh` deletes the
  dangling ones that point into this clone, and leaves everything else alone — so a machine
  installed before the move just needs `git pull && ./install.sh`.
- **Don't move or rename the clone** after installing, or every link breaks. If you do move
  it, re-run `install.sh` from the new location to repoint them.

## First run: `/navi3-setup`

Nothing here hardcodes a machine. `/new-task`, `/open-draft-pr`, `/open-gh-issue`,
`/navi-checkout`, `/navi3-issue-research`, `/navi3-issue-ship`, and `/navi3-sync` read their
repo, base branch, paths, and account ids from `~/.claude/navi3-setup.json`, and `/navi3-setup`
is the skill that writes that file — it asks for each value, offering whatever it can detect as
the default. Run it once in Claude Code after installing:

```
/navi3-setup
```

Re-run it any time to change a value. The file is per-machine and stays out of git, since it
holds one person's paths and ids.

`/navi3-setup` is the only skill whose job is to ask questions, which is what lets the three
`navi3-*` runners work unattended: they read the file and, if it isn't there, stop and say so
rather than blocking on a prompt nobody is around to answer — `disallowed-tools:
AskUserQuestion` in their frontmatter makes that structural rather than a promise. The
interactive ones (`/new-task`, `/navi-checkout`, `/open-draft-pr`, `/open-gh-issue`) just run
`/navi3-setup` for you when the file is missing.

### Reusing these elsewhere

`/tpm`, `/bro`, `/facts`, and the three `explain-*` skills are generic. The `navi3-*`,
`new-task`, `open-draft-pr`, and `open-gh-issue` skills now take their repo, branch, paths, and
accounts from setup, but their **conventions still assume this specific codebase** —
Elixir/`mix` checks, `priv/repo/migrations` timestamps, re-seed migrations for node catalog
and agent prompt changes, `mix navi.eval`. Point them at an unrelated project and the setup
part will work while those steps won't apply.

Not handled by the script (per-machine setup):
- Run `/navi3-setup` once, as above
- The `navi` MCP server must be connected for navi3-sync's `mcp__navi__*` tools — and it must be connected *during* `/navi3-setup`, or the two navi ids are left null
- `gh` must be authenticated with access to the repo you configure
- navi3-sync's hourly run isn't wired to real cron/launchd anywhere yet — `scripts/navi3-sync.sh` is ready for a launchd job, or recreate the session-scoped `/loop` on the new machine
