---
name: navi3-issue-research
description: Research every unresearched medium/low-priority issue in the configured repo, one at a time, and post a research + execution plan comment on each
disallowed-tools: AskUserQuestion
---

Work through the open GitHub issues labelled `priority: medium` or `priority: low` in the configured repo. For each one, a single Opus subagent researches it against the codebase and this skill posts the research + execution plan as an issue comment. This runs unattended (cron / `/loop`) as well as on-demand — do not ask questions, and finish with a terse summary.

**One at a time, then keep going.** Never research two issues concurrently: finish an issue's research and land its comment before starting the next. But do not stop after one — as soon as an issue is done, move to the next candidate, and keep going until no candidates are left. When the list is empty, stop and idle until the next trigger fires; do not invent work, do not widen the label filter, do not start implementing anything.

## Setup

This machine's repo and account settings live in `~/.claude/navi3-setup.json`. Read it before anything else:

```bash
cat ~/.claude/navi3-setup.json
```

Missing or unparseable → **stop** and report `setup missing — run /navi3-setup once`. Do not ask the user for the values and do not guess them: this skill runs unattended, so there may be nobody there to answer.

Anything written `<cfg.key>` below is a value from that file — here, only `<cfg.repo>`. Every other `<...>` is a placeholder you fill in at runtime.

Fixed facts — use these directly, do not re-derive:
- Labels are exactly `priority: medium` and `priority: low` (with the space).
- Idempotency marker: `<!-- navi3-issue-research -->` — the first line of every comment this skill posts. An issue that already has a comment containing this marker is **done**; never research it again.

Steps 1–5 are one issue's cycle. Repeat the whole cycle until step 2 finds nothing.

1. **Fetch candidates in one call** — this single call gives both the label filter and the already-done check, because `gh issue list --json comments` returns full comment bodies:

   ```bash
   gh issue list --repo <cfg.repo> --state open --limit 300 \
     --json number,title,url,labels,comments
   ```

   Keep issues whose `labels[].name` contains `priority: medium` or `priority: low`. Drop any issue where some `comments[].body` contains the marker string above. Re-run this fetch at the start of every cycle rather than reusing the first cycle's list — it picks up issues filed or relabelled mid-run, and it is how the marker you just posted removes the issue you just finished.

2. **Pick the target — exactly one.** `priority: medium` before `priority: low`; within the same priority, the **lowest issue number** (oldest) first.
   - Also drop any issue number this run has already handled, even if it still looks like a candidate. If the top candidate is one you already posted on this run, the marker did not land — stop the run and report that instead of re-researching it. This guard is what keeps a failed comment post from becoming an infinite loop.
   - If nothing is left, the run is over: report `no candidates left` and stop. That is a successful run, not a failure — the next trigger will re-check.

3. **Read the target issue** with `gh issue view --repo <cfg.repo> <NUMBER> --json title,body,labels,comments,url` so the subagent gets the real text, and pass it inline in the prompt (the subagent should not need to guess what the issue says).

4. **Dispatch exactly one subagent** — `Agent` with `subagent_type: "general-purpose"`, `model: "opus"`, `run_in_background: false`. One agent per issue, one issue in flight at a time; never fan out across issues, never use a Workflow. The prompt must tell it:
   - Its job is **read-only research and planning**. It must not edit, create, or delete files, must not commit, must not push, must not touch GitHub.
   - The issue number, title, body, and any existing comments (inline, verbatim).
   - To find the real code: which modules/files/migrations/tests the issue actually touches, with `path:line` references, and what today's behaviour is.
   - To check whether the issue is stale — already fixed, superseded, or resting on an assumption the code contradicts. Saying "this is already done, here's the evidence" is a valid and valuable result.
   - To return its findings **as its final message text**, in the exact output shape below, written in zh-TW that reads as natural Taiwanese (no emoji, no English-word swaps). Code identifiers, paths, and commands stay in English.
   - Total 研究 + 計畫 under roughly 400 字 — specific and short beats exhaustive.
   - **Escalation goes last.** If anything genuinely blocks the work and needs the repo owner to decide — a schema or API change with no obvious right answer, two incompatible readings of the requirement, a data migration on live rows, scope that turns out much bigger than the issue implies, or the issue resting on a premise the code contradicts — it goes in a final `## 需要你決定` section at the very bottom, phrased as a direct question with the options and the subagent's own recommendation. Only real blockers: things that would make someone build the wrong thing or need rework. Ordinary caveats, nice-to-haves, and follow-up ideas stay in 風險與待確認. If there is no blocker, **omit the section entirely** — do not write it out with 無 in it.

   Required output shape from the subagent (Markdown, no marker line, no timestamp — this skill adds those):

   ```markdown
   ## 現況

   <what the code does today, with `path:line` references>

   ## 問題根因

   <why the issue happens, or evidence that it no longer applies>

   ## 執行計畫

   1. <concrete step> → 驗證：<how to check it>
   2. ...

   ## 風險與待確認

   - <ordinary caveats, or "無">

   ## 需要你決定

   - <blocking question> — 選項：<A / B>；建議：<which, and why in one line>
   ```

   The last section is conditional — present only when there is a real blocker.

5. **Post the comment.** Take the subagent's returned Markdown verbatim, prepend the header block, write it to a file in the scratchpad, and post with `--body-file` (never `--body` — the text is multi-line Chinese and shell-quoting it will mangle it):

   ```
   <!-- navi3-issue-research -->
   **產出時間**：<`date "+%Y-%m-%d %H:%M %Z"`>
   **模型**：Claude Opus 5 (`claude-opus-5`)

   <subagent output>
   ```

   ```bash
   gh issue comment --repo <cfg.repo> <NUMBER> --body-file <scratchpad>/issue-<NUMBER>-research.md
   ```

   If the subagent returned nothing usable, post nothing and say so — an empty or placeholder comment would permanently mark the issue done via the marker. Then stop the run rather than moving on: an issue that produced no usable research will still be a candidate next cycle, so continuing would just spin on it.

   Once the comment is posted, go back to step 1 for the next issue.

6. **Report terse, once, at the end of the run:** one line per issue researched (number, priority label, comment URL), then how many candidates remain (normally `0`, i.e. idling until the next trigger). If the run stopped early, say which issue and why.

   Then, **if any comment this run carried a `## 需要你決定` section**, list those issue numbers at the very end of the report under a short 「等你決定」 line with the one-sentence gist of each question — the whole point is that a blocker does not sit unread inside a GitHub comment while the loop keeps grinding. Do not stop the loop for it; the loop keeps going, the question just gets surfaced.

Do not change the issue's labels, assignees, or state — this skill only adds a comment.
