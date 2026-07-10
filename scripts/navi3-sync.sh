#!/bin/bash
LOG="$HOME/.claude/logs/navi3-sync.log"
PROMPT_FILE="$HOME/.claude/commands/navi3-sync.md"

{
  echo "===== $(date '+%Y-%m-%d %H:%M:%S') ====="
  cd "$HOME" || exit 1
  claude -p "$(tail -n +4 "$PROMPT_FILE")" \
    --allowedTools \
      "Bash(gh issue list --repo gaia-rd/navi3:*)" \
      "Bash(gh issue view --repo gaia-rd/navi3:*)" \
      "Bash(gh pr view --repo gaia-rd/navi3:*)" \
      "Bash(gh issue close --repo gaia-rd/navi3:*)" \
      "mcp__navi__list_issues" \
      "mcp__navi__get_issue" \
      "mcp__navi__create_issue" \
      "mcp__navi__transition_issue" \
      "mcp__navi__get_statuses" \
    --output-format text
} >> "$LOG" 2>&1
