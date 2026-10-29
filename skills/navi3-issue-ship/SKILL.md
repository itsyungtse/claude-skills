---
name: navi3-issue-ship
description: Implement the next researched medium/low-priority issue in a worktree and open a draft PR
disallowed-tools: AskUserQuestion
---

Take **one** open issue labelled `priority: medium` or `priority: low` in the configured repo that already carries a research + execution plan comment, implement that plan in a fresh worktree branched off the configured base branch, code-review it, and open a **draft** PR. This runs unattended (cron / `/loop`) as well as on-demand — do not ask questions, do **exactly one issue per invocation**, and finish with a terse summary.

## Setup

This machine's paths and accounts live in `~/.claude/navi3-setup.json`. Read it before anything else:

```bash
cat ~/.claude/navi3-setup.json
```

Missing or unparseable → **stop** and report `setup missing — run /navi3-setup once`. Do not ask the user for the values and do not guess them: this skill runs unattended, so there may be nobody there to answer.

Anything written `<cfg.key>` below is a value from that file: `<cfg.repo>`, `<cfg.base_branch>`, `<cfg.checkout>`, `<cfg.worktrees_dir>`, `<cfg.github_login>`, `<cfg.pr_assignee>`. Every other `<...>` — `<slug>`, `<branch>`, `<NUMBER>` — is a placeholder you fill in at runtime.

**Always branch from and target `<cfg.base_branch>`**, never the repo's default branch. Teams stack work on a release branch while the default branch sits far behind, so guessing here sends the PR to the wrong place.

Fixed facts — use these directly, do not re-derive:
- Labels are exactly `priority: medium` and `priority: low` (with the space).
- Plan marker: `<!-- navi3-issue-research -->` — a comment containing it holds the 現況 / 問題根因 / 執行計畫 / 風險與待確認 block written by `/navi3-issue-research`. **No such comment means the issue is not ready — skip it.**
- Done marker: `<!-- navi3-issue-ship -->` — the first line of the comment this skill posts after opening a PR. An issue that already has a comment containing it is **done**; never pick it again.
- Blocked marker: `<!-- navi3-issue-ship-blocked -->` — the first line of the comment this skill posts when the plan needs a human decision. An issue that already has one is **waiting on a human**; never pick it again until a person clears it.

## Steps

1. **Fetch candidates in one call** — `--json comments` returns full comment bodies, so this covers the label filter, the ready check, and the already-done check at once:

   ```bash
   gh issue list --repo <cfg.repo> --state open --limit 300 \
     --json number,title,url,labels,comments
   ```

   Keep an issue only if **all** hold: its `labels[].name` contains `priority: medium` or `priority: low`; some `comments[].body` contains the plan marker; no `comments[].body` contains the done marker or the blocked marker.

2. **Pick the target — exactly one.** `priority: medium` before `priority: low`; within the same priority, the **lowest issue number** (oldest) first. If nothing is left, do nothing, report `no ready candidates` and stop — that is a successful run, not a failure. Do not fall back to researching an unplanned issue; that is `/navi3-issue-research`'s job.

3. **Guard against a PR that already exists** for the picked issue (the done marker can be missing if a previous run died mid-way):

   ```bash
   gh pr list --repo <cfg.repo> --state all --search "#<NUMBER>" --json number,state,title,url
   ```

   If a PR already references it, skip this issue, post nothing, and re-run step 2 on the next candidate — once. Do not loop through the whole backlog.

4. **Read the plan verbatim** — `gh issue view --repo <cfg.repo> <NUMBER> --json title,body,labels,comments,url`. The newest plan-marker comment wins if there is more than one. Then branch on what the plan says:
   - Plan concludes the issue is **already fixed / stale / no code change needed** → open no PR. Post the done-marker comment quoting that conclusion, report it, and stop. Do **not** close or relabel the issue — a human decides that.
   - Plan's 風險與待確認 contains anything a human has to decide — a product call, a schema or architecture choice, "待決定 / 需要人拍板 / 需確認", or a step whose 驗證 depends on such a call → **stop before writing any code.** Do not create the worktree, do not implement the unblocked parts, do not open a PR. Instead:
     1. Post the blocked-marker comment on the issue with `--body-file`, listing each decision as its own bullet, in zh-TW:

        ```
        <!-- navi3-issue-ship-blocked -->
        **狀態**：等人決定,先不動工

        - <要決定的事 1>
        - <要決定的事 2>
        ```

     2. Send a `PushNotification` naming the issue number and the shortest possible statement of what needs deciding — the user may be away from the terminal, and this is the whole point of stopping.
     3. Report it and stop. Do not pick another candidate this run; one issue per invocation still holds.

     A 風險與待確認 of `無`, or notes that are purely informational (an observation, a limitation already handled, a "沒有 preset 需要遷移"), is **not** a blocker — carry on to step 5.

5. **Create the worktree** off the freshly fetched base:

   ```bash
   cd <cfg.checkout>
   git fetch origin <cfg.base_branch>
   git worktree add -b <type>/<slug> \
     <cfg.worktrees_dir>/<slug> origin/<cfg.base_branch>
   ```

   `<type>/<slug>` follows Conventional Commits — `fix/`, `feat/`, `refactor/`, `chore/` plus a short English kebab slug describing the change (e.g. `fix/workflow-loop-branch-wiring`). **Never** open a PR from an auto-generated `claude/<slug>` branch. If that path or branch already exists, pick the next candidate from step 2 instead of reusing it.

6. **Set the worktree up before running anything in it:**
   - `ln -s <cfg.checkout>/deps <worktree>/deps` — `deps/` is gitignored and absent in a fresh worktree. Leave `_build` local so the branch compiles into its own build dir.
   - Only if the task will run `mix` (the change touches `lib/`, `test/`, or `config/`; skip this, and every `mix` command, for frontend-only work): clone the main checkout's Rust build dirs. `native/*/target` is gitignored and absent in a fresh worktree, so the first `mix` command rebuilds every crate in release mode — dozens of `rustc` at once that saturate every core on the machine (it happened on 2026-10-02 and 2026-10-20). On macOS `cp -c` is an APFS clone and costs almost no time or disk (a 1.4G `target` took under a second and 3 MB):

     ```bash
     for crate_dir in <cfg.checkout>/native/*/; do
       crate=$(basename "$crate_dir")
       [ -d "$crate_dir/target" ] && [ ! -e "<worktree>/native/$crate/target" ] \
         && cp -cR "$crate_dir/target" "<worktree>/native/$crate/target"
     done
     uptime
     sysctl -n hw.ncpu
     ```

     If the load average is already above the core count, another build is running — wait for it instead of piling on.
   - Only if the change touches `frontend/`: `cd <worktree>/frontend && npm ci` — `node_modules` is gitignored, and without this every command dies with `Cannot find module 'react'`.
   - Every path you read or edit from here on is **worktree-relative**. Editing the main checkout's absolute paths by mistake is the single most common failure of this skill.

7. **Dispatch the builder subagent to write the code.** You do not implement the plan yourself — you set up the worktree, brief the builder, then hand its work to a separate checker in step 8. `Agent` with `subagent_type: "general-purpose"`, `run_in_background: false`, no `model` override (it inherits the session model; implementation is harder than the research pass and should not be downgraded).

   **Exactly two subagents per invocation: one builder here, one checker in step 8.** Never fan out, never use a Workflow, never spawn a third to finish what one of them left. If the builder comes back short, you finish the remainder yourself.

   The prompt must carry, inline and verbatim so the subagent never has to guess or re-fetch:
   - The absolute worktree path, and that **every path it reads or edits is inside that worktree**. Editing the main checkout by mistake is this skill's most common failure.
   - The issue number, title, body, and the full 執行計畫 comment.
   - Its boundaries: implement the plan and leave the worktree in a state the step-8 checks can pass. It must **not** commit, push, create branches or worktrees, comment on GitHub, open a PR, or touch anything outside the worktree.
   - That it must **not** make a product or architecture decision. Anything the plan left open, or that turns out to need a human call, it reports back untouched instead of picking for you — the same rule step 4 applies to the plan as a whole.
   - The repo conventions below, which are easy to get wrong and expensive to undo.
   - That it returns, as its final message: what it changed and why, which checks it ran with real output, anything in the plan it did not do, and anything it noticed that the plan missed.

   Repo conventions to pass through:
   - **Backend code gets a test.** Any change under `lib/` ships with an ExUnit test covering the behaviour it changed — a new function, a changed return shape, a schema or contract a later edit could silently break. Put it in the existing test file for that module when there is one. Prefer a pure `async: true` unit test over a DB- or conn-backed one; if the behaviour genuinely can't be reached without a live conn or DB and no harness exists, say so in the report rather than shipping a test that never runs. Frontend-only changes are exempt from this, but still get a test where the repo already tests comparable code.
   - Migrations need a full `YYYYMMDDHHMMSS` timestamp that sorts **after** every existing file in `priv/repo/migrations/`.
   - Edits to `node_ui_schemas.ex`, the node catalog, agent template seeds, or workflow presets do nothing until a re-seed migration ships with them — the frontend and the agents read those from the DB, not the module.
   - No emoji in UI code, log strings, or commit messages.
   - Do **not** run `mix format` on a file you did not create — this repo is not `.formatter.exs`-clean, so it rewrites the whole file into a thousand-line diff. Edit surgically.
   - Keep the diff scoped to the plan. No adjacent cleanups, no speculative abstractions.

   Its summary is a claim about the diff, not the diff. Carry forward only the facts you will need for the PR — what it left undone, what it flagged — and let step 8's checker form its own view of the code.

8. **Dispatch the checker subagent to verify and review.** A second `Agent`, same settings as the builder (`general-purpose`, `run_in_background: false`, no `model` override), in a fresh context. Fresh is the point: it did not write this code, so it has no stake in the code being right.

   Do **not** tell it what the builder claimed. Give it only the worktree path, the issue number + title + 執行計畫, and the job:

   - **Run the scoped checks and report their real output.** `mix precommit` does not pass repo-wide here (pre-existing warnings and format drift), so it is not the gate:
     - Elixir: `mix compile` then `mix test <the specific test files touched>`.
     - **If the diff touches `lib/` and adds no test, that is a finding, not a note.** Write the missing test itself, put it in the module's existing test file, and report its real output. Only when the behaviour truly needs a conn or DB harness the repo doesn't have does it report the gap instead.
     - Frontend: `cd frontend && npx tsc --noEmit`, plus `npm run build` if the change could break the build.
     - Agent prompt or tool-surface changes: `mix navi.eval --case <file>/<case>`.
     - Do **not** run `mix ecto.migrate` — the app auto-migrates on boot against `gaia_dev`, and a worktree-only migration is not visible to the main checkout anyway.
     - RAG fixture tests failing on a tantivy lock is the dev server holding `/tmp` (issue #244), not this change.
   - **Run `/code-review`** via the Skill tool over `git diff origin/<cfg.base_branch>`, with the worktree as the working directory.
   - **Check the change against data already shipped**, not just the diff: presets in `priv/workflow_presets/`, seeded catalog rows, existing workflow jsonb. A behaviour change that reads as correct in the code can still be wrong for records already out there. This is where a regression hides that no test will catch.
   - **Fix what is clearly in scope and broken**, then re-run the affected check. Anything needing a product or architecture call, it reports instead — it has no more authority to decide than the builder did.
   - It must **not** commit, push, comment on GitHub, or open a PR.

   It returns: each command it ran with **verbatim output** (not a summary — "85 tests, 0 failures" is the evidence, "tests pass" is not), what `/code-review` raised, what it fixed, what it deliberately left, and any consequence for shipped data.

9. **Gate on evidence, not on either agent's word.** Read the diff yourself (`git diff origin/<cfg.base_branch>`) before going near a PR — two agents have now told you a story about this code and you have read neither line of it.

   Then check the checker's report is actually evidence: if it claims a check passed without the command's real output, run that command yourself before you report it. **Never report a check nobody can show you the output of.**

   If something fails and the fix is outside the plan's scope, still open the draft PR and state the failure plainly in Notes. If it fails inside the plan's scope and the checker did not fix it, fix it yourself — do not spawn a third subagent.

   The same applies to a missing test: if the diff touches `lib/` and neither agent wrote one, write it yourself before committing and run it. A backend change reaching a PR with no test is an incomplete PR, not a Notes bullet.

10. **Commit** — English, Conventional Commits, no emoji:

    ```
    <type>(<scope>): <subject>

    Refs #<NUMBER>

    Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
    ```

    Stage only the files you changed. Then `git push -u origin <branch>` and immediately `git status -sb` to confirm the push actually landed — auto-push is unreliable in both directions here.

11. **Open the draft PR:**

    ```bash
    gh pr create --repo <cfg.repo> --base <cfg.base_branch> --head <branch> --draft \
      --title "<zh-TW title>" --body-file <scratchpad>/pr-<NUMBER>-body.md \
      --assignee <cfg.pr_assignee>
    ```

    Assignee, not reviewer. When `<cfg.pr_assignee>` and `<cfg.github_login>` are the same account — the normal case for one person working alone — a reviewer cannot be set at all: `gh` authenticates AS that account, so it authors the PR, and GitHub refuses to request a review from a PR's own author. The failure is silent, too: `--reviewer <cfg.pr_assignee>` exits 0 and sets nobody, which reads as success. Assigning is what actually puts the PR on that person's list. Verify either way with `gh pr view <url> --json assignees,isDraft,baseRefName`; never report a reviewer you did not confirm.

    Title and body are zh-TW that reads as natural Taiwanese — no emoji, no English-word swaps, no calques. Code identifiers, paths, and commands stay in English. The body is **exactly these two sections**, under 300 字 total (count before posting), one action per bullet with no reason attached, and **no verification section**:

    ```markdown
    ## Changes

    - <動作>
    - <動作>

    ## Notes

    - Closes #<NUMBER>
    - <只有 reviewer 真的需要知道的事：未跑的檢查、跳過的 review 建議>
    ```

    Always `--body-file`, never `--body` — the text is multi-line Chinese and shell-quoting mangles it.

12. **Post the done-marker comment** on the issue with `--body-file`:

    ```
    <!-- navi3-issue-ship -->
    **PR**：<pr url>
    **分支**：<branch>
    ```

13. **Report terse:** issue number and priority, branch, worktree path, PR URL, anything the builder left undone, what the checker's `/code-review` raised and what got fixed, which verification commands ran and their actual result, and how many ready candidates remain. If you stopped at step 4 because the plan needs a decision, report that instead: issue number, the decisions waiting, and that nothing was built.

Leave the worktree in place for inspection. Do not mark the PR ready for review, do not merge, and do not change the issue's labels, assignees, or state — this skill only comments.
