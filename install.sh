#!/bin/bash
# Symlinks this repo's skills/scripts into ~/.claude/*, and prunes command links this repo left behind.
# Run from anywhere after cloning, from wherever you keep the clone:
#   ~/repos/claude-skills/install.sh            link, keep anything already there
#   ~/repos/claude-skills/install.sh --force    replace real files, keeping a .bak

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
FORCE=0
shadowed=0

usage() {
  echo "usage: install.sh [--force]"
  echo "  --force  replace a real file/dir at the destination with the symlink,"
  echo "           moving the old one to <destination>.bak"
}

for arg in "$@"; do
  case "$arg" in
    -f|--force) FORCE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $arg" >&2; usage >&2; exit 1 ;;
  esac
done

link() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    # -n, or a dst that already links to a directory gets followed and the new
    # link lands inside that directory instead of replacing it.
    ln -sfn "$src" "$dst"
    echo "  linked  $dst"
  elif [ -e "$dst" ]; then
    if [ "$FORCE" -eq 1 ]; then
      rm -rf "$dst.bak"
      mv "$dst" "$dst.bak"
      ln -s "$src" "$dst"
      echo "  replaced $dst (old copy kept at $dst.bak)"
    else
      echo "  SKIP    $dst — a real file/dir is already there, so this repo's version is NOT in use"
      shadowed=$((shadowed + 1))
    fi
  else
    ln -s "$src" "$dst"
    echo "  linked  $dst"
  fi
}

echo "Checking prerequisites..."
command -v claude >/dev/null 2>&1 || echo "  warn    'claude' CLI not found — install with: npm install -g @anthropic-ai/claude-code"
command -v gh >/dev/null 2>&1 || echo "  warn    'gh' CLI not found — install with: brew install gh"
if command -v gh >/dev/null 2>&1 && ! gh auth status >/dev/null 2>&1; then
  echo "  warn    gh is not authenticated — run: gh auth login"
fi

# An unmatched glob stays literal, so every loop skips a path that isn't really there —
# without this an empty skills/ would link a file named '*' pointing at nothing.
echo "Linking skills..."
for dir in "$REPO_DIR"/skills/*/; do
  [ -d "$dir" ] || continue
  name="$(basename "$dir")"
  link "$dir" "$CLAUDE_DIR/skills/$name"
done

echo "Linking commands..."
for file in "$REPO_DIR"/commands/*.md; do
  [ -f "$file" ] || continue
  name="$(basename "$file")"
  link "$file" "$CLAUDE_DIR/commands/$name"
done

# Everything here used to live in commands/ and is now a skill, so a machine that installed
# an earlier version has ~/.claude/commands links pointing at files that no longer exist.
# Only dangling links into this repo are removed — real files and live links are left alone.
echo "Pruning stale command links..."
for dst in "$CLAUDE_DIR"/commands/*; do
  [ -L "$dst" ] || continue
  [ -e "$dst" ] && continue
  case "$(readlink "$dst")" in
    "$REPO_DIR"/*) rm "$dst"; echo "  removed $dst — moved to skills/" ;;
  esac
done

echo "Linking scripts..."
for file in "$REPO_DIR"/scripts/*; do
  [ -f "$file" ] || continue
  name="$(basename "$file")"
  link "$file" "$CLAUDE_DIR/scripts/$name"
done

echo ""
if [ "$shadowed" -gt 0 ]; then
  echo "$shadowed destination(s) were SKIPPED — real files already sitting there shadow this"
  echo "repo, so editing the repo will have no effect on them. Re-run with --force to replace"
  echo "them (each old copy is kept as <destination>.bak)."
  echo ""
fi
echo "Done. Not handled by this script (do these separately):"
echo "  - run /navi3-setup once in Claude Code — it asks for this machine's repo, base branch,"
echo "    paths and account ids and writes ~/.claude/navi3-setup.json, which the other skills read"
echo "  - navi MCP server must be connected for navi3-sync's mcp__navi__* tools to work, and"
echo "    connected during /navi3-setup or the two navi ids are left null"
echo "  - navi3-sync's hourly automation is not wired to real cron/launchd yet — scripts/navi3-sync.sh is ready but needs a launchd job, or recreate the session-scoped loop with /loop"
