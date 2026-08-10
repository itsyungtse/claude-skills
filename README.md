# claude-skills

Personal Claude Code skills and automation.

- `skills/` — custom skills, symlink or copy into `~/.claude/skills/`
- `commands/` — slash commands, symlink or copy into `~/.claude/commands/`
- `scripts/navi3-sync.sh` — cron/launchd wrapper that runs `commands/navi3-sync.md` unattended

## Install (a new Mac, or somebody else's)

Prerequisites (skip anything already installed):

```bash
npm install -g @anthropic-ai/claude-code
brew install gh && gh auth login
```

Then one line to clone (or update) and install. Keep the clone wherever you like —
`install.sh` works out its own location:

```bash
mkdir -p ~/repos && (gh repo clone itsyungtse/claude-skills ~/repos/claude-skills 2>/dev/null || git -C ~/repos/claude-skills pull -q) && ~/repos/claude-skills/install.sh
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

### Reusing these elsewhere

`skills/tpm` is generic. The `navi3-*` and `new-task` commands are not — they hardcode the
`gaia-rd/navi3` repo, its `v1.0-release` base branch, the `itsyungtse` GitHub account, and
absolute paths under `/Users/jayce`. Edit those before expecting them to work on another
machine or another project.

Not handled by the script (per-machine setup):
- The `navi` MCP server must be connected for navi3-sync's `mcp__navi__*` tools
- `gh` must be authenticated with access to `gaia-rd/navi3`
- navi3-sync's hourly run isn't wired to real cron/launchd anywhere yet — `scripts/navi3-sync.sh` is ready for a launchd job, or recreate the session-scoped `/loop` on the new machine
