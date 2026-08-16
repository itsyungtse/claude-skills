# claude-skills

Personal Claude Code skills and automation.

- `commands/` — slash commands, symlinked into `~/.claude/commands/`
- `scripts/navi3-sync.sh` — cron/launchd wrapper that runs `commands/navi3-sync.md` unattended

| command | what it does |
| --- | --- |
| `/navi3-setup` | asks for this machine's repo, branch, paths and account ids; writes `~/.claude/navi3-setup.json` |
| `/new-task` | opens a worktree, implements the task you typed, opens a draft PR |
| `/open-draft-pr` | commits, pushes, and opens a draft PR for work already finished on the current branch |
| `/navi3-issue-research` | researches each unresearched medium/low-priority issue and comments a plan |
| `/navi3-issue-ship` | implements one researched issue in a worktree and opens a draft PR |
| `/navi3-sync` | syncs GitHub issues into the navi project management tool |
| `/navi-checkout` | surveys every worktree, then pushes only the local work you tick off a checklist |
| `/tpm` | talks a feature through and writes a spec, stopping before any code |
| `/facts` | briefs you on the critical facts and implications of an effort, before or after it is built |
| `/bro` | restates the last message in plain language, no jargon |
| `/explain-in-sequence-diagram` | traces a flow in the real code and draws it as an ASCII sequence diagram, readable straight in the terminal |
| `/explain-in-activity-diagram` | traces a process in the real code and draws it as an ASCII activity diagram, readable straight in the terminal |
| `/explain-me` | explains one thing three times over — to a kid, a teenager, then a professional engineer |

A `skills/` directory is also linked if one exists; there is none right now — `/tpm`, `/facts`
and `/bro` are all commands. `/facts` and `/bro` started as skills in
[backnotprop/bro](https://github.com/backnotprop/bro) and were rewritten as commands here.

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

It symlinks every `skills/*/`, `commands/*.md`, and `scripts/*` into `~/.claude/skills`,
`~/.claude/commands`, and `~/.claude/scripts`. Because those are links and not copies,
editing a command from inside Claude Code edits the file **in this repo** — it shows up in
`git status` in the clone, and a commit + push is the whole sync. A later `git pull` updates
every machine that linked. Safe to re-run at any time.

Two things to know:

- **A real file at the destination wins.** `install.sh` will not clobber one: it prints
  `SKIP` and counts it in a summary at the end. That file shadows this repo, so editing the
  repo has no effect on it. Re-run with `--force` to replace them — each old copy is kept as
  `<destination>.bak`, so nothing is lost.
- **Don't move or rename the clone** after installing, or every link breaks. If you do move
  it, re-run `install.sh` from the new location to repoint them.

## First run: `/navi3-setup`

Nothing here hardcodes a machine. `/new-task`, `/navi3-issue-research`, `/navi3-issue-ship`,
and `/navi3-sync` read their repo, base branch, paths, and account ids from
`~/.claude/navi3-setup.json`, and `/navi3-setup` is the command that writes that file — it
asks for each value, offering whatever it can detect as the default. Run it once in Claude
Code after installing:

```
/navi3-setup
```

Re-run it any time to change a value. The file is per-machine and stays out of git, since it
holds one person's paths and ids.

`/navi3-setup` is the only command allowed to ask questions, which is what lets the other
three run unattended: they read the file and, if it isn't there, stop and say so rather than
blocking on a prompt nobody is around to answer. `/new-task` is interactive, so it just runs
`/navi3-setup` for you.

### Reusing these elsewhere

`/tpm` is generic. The `navi3-*` and `new-task` commands now take their repo, branch, paths,
and accounts from setup, but their **conventions still assume this specific codebase** —
Elixir/`mix` checks, `priv/repo/migrations` timestamps, re-seed migrations for node catalog
and agent prompt changes, `mix navi.eval`. Point them at an unrelated project and the setup
part will work while those steps won't apply.

Not handled by the script (per-machine setup):
- Run `/navi3-setup` once, as above
- The `navi` MCP server must be connected for navi3-sync's `mcp__navi__*` tools — and it must be connected *during* `/navi3-setup`, or the two navi ids are left null
- `gh` must be authenticated with access to the repo you configure
- navi3-sync's hourly run isn't wired to real cron/launchd anywhere yet — `scripts/navi3-sync.sh` is ready for a launchd job, or recreate the session-scoped `/loop` on the new machine
