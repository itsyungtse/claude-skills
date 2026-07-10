#!/bin/bash
# Symlinks this repo's skills/commands/scripts into ~/.claude/*.
# Run from anywhere after cloning: ~/repos/claude-skills/install.sh

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="$HOME/.claude"

link() {
  local src="$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    ln -sf "$src" "$dst"
    echo "  linked  $dst"
  elif [ -e "$dst" ]; then
    echo "  skip    $dst (already exists, not a symlink — remove it manually first if you want to replace it)"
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

echo "Linking skills..."
for dir in "$REPO_DIR"/skills/*/; do
  name="$(basename "$dir")"
  link "$dir" "$CLAUDE_DIR/skills/$name"
done

echo "Linking commands..."
for file in "$REPO_DIR"/commands/*.md; do
  name="$(basename "$file")"
  link "$file" "$CLAUDE_DIR/commands/$name"
done

echo "Linking scripts..."
for file in "$REPO_DIR"/scripts/*; do
  name="$(basename "$file")"
  link "$file" "$CLAUDE_DIR/scripts/$name"
done

echo ""
echo "Done. Not handled by this script (do these separately):"
echo "  - navi MCP server must be connected for navi3-sync's mcp__navi__* tools to work"
echo "  - gh must be authed with access to gaia-rd/navi3 for navi3-sync's gh commands"
echo "  - navi3-sync's hourly automation is not wired to real cron/launchd yet — scripts/navi3-sync.sh is ready but needs a launchd job, or recreate the session-scoped loop with /loop"
