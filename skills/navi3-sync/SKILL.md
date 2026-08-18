---
name: navi3-sync
description: Sync the configured repo's GitHub issues into the navi project management tool
disallowed-tools: AskUserQuestion
---

Sync GitHub issues from the configured repo into the configured project in the navi MCP project management tool. This runs unattended (cron/launchd) as well as on-demand — do not ask questions, just do the sync and report a terse summary at the end.

## Setup

This machine's repo and project ids live in `~/.claude/navi3-setup.json`. Read it before anything else:

```bash
cat ~/.claude/navi3-setup.json
```

Missing or unparseable → **stop** and report `setup missing — run /navi3-setup once`. Do not ask the user for the values and do not guess them: this skill runs unattended, so there may be nobody there to answer. Same if `navi_project_id` or `navi_assignee_user_id` is `null` — those two are set only when the navi MCP server was connected during setup, and this skill cannot work without them. Report `navi ids missing — re-run /navi3-setup with the navi MCP server connected` and stop.

Values written `<cfg.key>` below come from that file: `<cfg.repo>`, `<cfg.navi_project_id>`, `<cfg.navi_assignee_user_id>`. Use them exactly as stored — never re-derive an id by listing projects and matching on a name, because project names come in near-identical pairs (`NAVI` next to `NAVI2`) and writing to the wrong tracker is not something a later run can undo.

Steps:

1. Fetch all GitHub issues: `gh issue list --repo <cfg.repo> --state all --limit 300 --json number,title,state,labels,url`.
2. Fetch existing Navi issues: `mcp__navi__list_issues` with `project_id` = `<cfg.navi_project_id>`, `assignee_user_id` = `<cfg.navi_assignee_user_id>`, `status: "all"` (critical — the default is open-only and silently excludes closed issues, which causes duplicate creates on every run), `limit: 100`. For each issue returned, fetch full detail with `mcp__navi__get_issue` and search **both** its `body` and every entry in its `comments` array for a `github.com/<cfg.repo>/issues/<N>` URL — take the first match found, reading `<N>` as the run of digits immediately after `/issues/` up to the next non-digit character (so a reference to issue 1330 can never be mistaken for issue 133). Build a map from that GitHub issue number to the Navi issue. Checking comments is not optional: several existing issues (e.g. #67–#70) have `body: null` with the GitHub link recorded only in a comment — a body-only check would miss them and create duplicates. An issue with no such URL anywhere isn't GitHub-sourced — leave it out of the map and don't touch it in step 4.
3. **Auto-close GitHub issues whose resolving PR has already merged.** For every issue from step 1 that is currently **open**:
   - Fetch its body + comments: `gh issue view --repo <cfg.repo> <NUMBER> --json body,comments`.
   - Look for exactly one comment or body passage that states a specific PR resolved this issue, using resolving language directly attached to a `#<N>` reference. Real examples observed in this repo's history: "resolved on #N", "resolved in #N", "已於 #N merge 進 ...", "已於 #N 修正並 merge 進 ...", "已於/已在 #N 解決". Treat clear equivalents the same way (e.g. "fixed by/in #N", "closes #N").
   - Do **not** count weaker cross-references as resolving — e.g. "tracking on #N", "見/see #N", "相關/related to #N", or any bare `#N` with no resolving verb attached. These mean "related", not "this closes it" (confirmed real example: issue #87 was cross-linked to PR #88 via "tracking on #88", which is not a resolving claim).
   - Zero candidates, more than one distinct PR candidate, or the issue reads as a multi-PR roadmap/breakdown/tracking issue (checklist of sub-tasks, "roadmap"/"拆解"/"路線圖") → skip. Never guess which PR is "the" one.
   - Exactly one candidate `#N` → confirm it's actually a merged PR in one call: `gh pr view --repo <cfg.repo> <N> --json state,mergedAt,title`. If the command errors, `#N` is a plain issue, not a PR — discard the candidate (skip, same bucket as above). If it succeeds but `mergedAt` is null, the PR hasn't merged yet — take no action this run, leave the issue open for a future run to re-check.
   - If `mergedAt` is set (merged) → close the issue with the reason in one call: `gh issue close --repo <cfg.repo> <NUMBER> --comment "Closing — resolved by #<N>, which has merged." --reason completed`.
   - Treat any issue closed in this step as closed for the rest of *this run* — step 4 below must use that closed state when it reconciles against Navi, not the stale "open" snapshot from step 1. This is what makes the Navi kanban board update in the same pass instead of waiting for the next run. Don't remove this dependency thinking it's redundant.
   - Idempotent by construction: this only ever considers issues still open per step 1's fetch, so an issue closed here can't be re-matched and re-closed on a later run.
   - Known limitation: if an issue is manually reopened after a resolving comment like this was written, and nobody adds a new comment, this step can't detect that and could re-close it. No such case has occurred in this repo's history; if it ever becomes a real problem, add a reopened-timeline check.
4. Match GitHub issues to Navi issues using the number map from step 2 — not by title (titles get renamed on GitHub; a title-only match would silently create a duplicate instead of recognizing the existing issue — this happened for real: issue #133 was renamed and produced duplicate Navi issues #80/#84 before this fix). (Use each GitHub issue's state *after* step 3 — an issue closed in step 3 counts as closed here, not its step-1 snapshot.)
   - **No Navi issue found for this GitHub number** → `mcp__navi__create_issue` with `project_id` = `<cfg.navi_project_id>`, `title`, `body` = `GitHub: <url>`, `labels` = that GitHub issue's label names, `assignee_user_id` = `<cfg.navi_assignee_user_id>`. Then immediately `mcp__navi__transition_issue` on the new issue with `status_name: "todo"` (new issues land in the `backlog` column by default — move them off it).
   - **Matched, but GitHub state disagrees with Navi status** (GitHub closed but Navi open, or GitHub reopened but Navi closed) → `mcp__navi__transition_issue` to the matching status: for closed, pick a status from `mcp__navi__get_statuses` where `is_closed: true`; for reopened, use `"todo"`.
   - **Matched and states agree** → no action. Don't touch the Navi issue's title even if GitHub's title has since changed — a human may have deliberately retitled the Navi issue for their own reasons, and this sync should never silently overwrite that.
5. Report a short summary: how many created, how many transitioned, how many no-ops, how many auto-closed (merged PR detected), how many left open (candidate PR not yet merged), how many skipped (ambiguous / no confident candidate). Keep it terse.
