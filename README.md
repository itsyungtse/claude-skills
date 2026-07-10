# claude-skills

Personal Claude Code skills and automation.

- `skills/` — custom skills, symlink or copy into `~/.claude/skills/`
- `commands/` — slash commands, symlink or copy into `~/.claude/commands/`
- `scripts/navi3-sync.sh` — cron/launchd wrapper that runs `commands/navi3-sync.md` unattended

## Install on a new Mac

Prerequisites (skip anything already installed):

```bash
npm install -g @anthropic-ai/claude-code
brew install gh && gh auth login
```

Then, one line to clone (or update) and install:

```bash
mkdir -p ~/repos && (gh repo clone itsyungtse/claude-skills ~/repos/claude-skills 2>/dev/null || git -C ~/repos/claude-skills pull -q) && ~/repos/claude-skills/install.sh
```

This repo is **private**, so a `curl | bash` from raw.githubusercontent.com won't work without embedding a token — the line above uses `gh`, which is already authenticated, to clone or pull, then runs `install.sh`. Safe to re-run any time; it's idempotent.

`install.sh` symlinks everything into `~/.claude/skills`, `~/.claude/commands`, and `~/.claude/scripts`, so a later `git pull` in this repo keeps them current. It won't overwrite anything that already exists at the destination and isn't a symlink.

Not handled by the script (per-machine setup):
- The `navi` MCP server must be connected for navi3-sync's `mcp__navi__*` tools
- `gh` must be authenticated with access to `gaia-rd/navi3`
- navi3-sync's hourly run isn't wired to real cron/launchd anywhere yet — `scripts/navi3-sync.sh` is ready for a launchd job, or recreate the session-scoped `/loop` on the new machine
