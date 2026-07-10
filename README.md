# claude-skills

Personal Claude Code skills and automation.

- `skills/` — custom skills, symlink or copy into `~/.claude/skills/`
- `commands/` — slash commands, symlink or copy into `~/.claude/commands/`
- `scripts/navi3-sync.sh` — cron/launchd wrapper that runs `commands/navi3-sync.md` unattended

## Install on a new Mac

```bash
npm install -g @anthropic-ai/claude-code   # if not already installed
brew install gh && gh auth login           # if not already installed

mkdir -p ~/repos && gh repo clone itsyungtse/claude-skills ~/repos/claude-skills
~/repos/claude-skills/install.sh
```

`install.sh` symlinks everything into `~/.claude/skills`, `~/.claude/commands`, and `~/.claude/scripts`, so `git pull` in this repo keeps them current. It won't overwrite anything that already exists at the destination and isn't a symlink.

Not handled by the script (per-machine setup):
- The `navi` MCP server must be connected for navi3-sync's `mcp__navi__*` tools
- `gh` must be authenticated with access to `gaia-rd/navi3`
- navi3-sync's hourly run isn't wired to real cron/launchd anywhere yet — `scripts/navi3-sync.sh` is ready for a launchd job, or recreate the session-scoped `/loop` on the new machine
