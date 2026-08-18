#!/bin/bash
LOG="$HOME/.claude/logs/navi3-sync.log"
PROMPT_FILE="$HOME/.claude/skills/navi3-sync/SKILL.md"

# The prompt is the skill body without its YAML frontmatter — passed as plain text rather than
# as /navi3-sync so the run doesn't depend on how a -p session resolves a skill name.
strip_frontmatter() {
  awk 'NR==1 && $0=="---" { fm=1; next } fm && $0=="---" { fm=0; next } !fm' "$1"
}

{
  echo "===== $(date '+%Y-%m-%d %H:%M:%S') ====="
  cd "$HOME" || exit 1
  claude -p "$(strip_frontmatter "$PROMPT_FILE")" \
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
