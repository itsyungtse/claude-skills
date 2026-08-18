---
name: navi-checkout
description: Survey every worktree, turn the local-only work into a checklist you tick, and push only what you ticked
argument-hint: "[worktree or branch filter] [--dry-run]"
disable-model-invocation: true
---

Sweep every git worktree of the configured repo, find work that exists only locally — uncommitted edits, untracked files, commits sitting on a branch that never got pushed — and turn it into a **checklist the user ticks**. Only ticked items get committed and pushed. Nothing is pushed on your own judgement.

Optional argument:

$ARGUMENTS

- empty → sweep every worktree
- a string → only worktrees whose path or branch contains it
- `--dry-run` → survey and report only; build no checklist, ask nothing, push nothing

Nothing in this skill hardcodes a repo, a branch, a path, or an account. Every one of those comes from the setup file below, or is read from git at runtime. If you find yourself about to type a literal repo name, branch name, or absolute path, you are reading the wrong step.

## Setup

This machine's repo, base branch, paths and accounts live in `~/.claude/navi3-setup.json`, written by `/navi3-setup`. Read it before anything else:

```bash
cat ~/.claude/navi3-setup.json
```

Anything written `<cfg.key>` below is a value from that file: `<cfg.repo>`, `<cfg.base_branch>`, `<cfg.checkout>`, `<cfg.worktrees_dir>`, `<cfg.github_login>`, `<cfg.pr_assignee>`.

- File missing, unparseable, or `checkout` / `repo` / `base_branch` empty → run **`navi3-setup`** with the Skill tool to write it, then carry on. This skill is interactive, so the user is around to answer; do not guess a value and do not fall back to a path you saw in another skill or another session.
- `<cfg.checkout>` does not exist on disk → say so and stop. Re-running `/navi3-setup` is the fix, not searching the disk for something that looks like the repo.
- You are currently inside a **different** git repo than `<cfg.checkout>` (compare `git rev-parse --show-toplevel` against it) → ask with `AskUserQuestion` which one to sweep: the configured checkout, or the repo you are standing in. Default to the configured one. Sweeping a repo the user did not mean is how this skill pushes to a place nobody expected.

## Protected branches — computed, never assumed

A branch is **protected** for this skill if it is either:

- `<cfg.base_branch>`, or
- the remote's default branch, read at runtime:

  ```bash
  git -C <cfg.checkout> symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null \
    || gh repo view <cfg.repo> --json defaultBranchRef --jq .defaultBranchRef.name
  ```

Do **not** assume the default branch is `main`, `master`, or anything else — resolve it. Pushing to a protected branch needs the extra confirmation in step 6, on top of the checklist tick.

## What counts as "not pushed"

Four independent things, per worktree. A worktree can have all four at once, and the last two are the ones that get forgotten:

- **Uncommitted tracked changes** — `git status --porcelain` lines that do not start with `??`.
- **Untracked files** — the `??` lines. Gitignored paths never appear here, so build output and dependency directories are already out of scope.
- **Unpushed commits** — `git log @{upstream}..HEAD` is non-empty.
- **A branch with no upstream at all** — every commit on it is local; `git push` alone does nothing useful, it needs `-u`.

## Steps

1. **Resolve the target repo and the protected set** per the two sections above, then state both in one line before doing anything else, so the user can see which repo is about to be swept.

2. **Enumerate the worktrees** from the resolved checkout, with a fresh view of the remote:

   ```bash
   cd <cfg.checkout>
   git fetch origin --prune
   git worktree list --porcelain
   ```

   This includes the main checkout itself — in scope, but almost always on a protected branch. Entries marked `prunable` (the directory is gone) get **reported only**: do not run `git worktree prune`, the metadata is the only trace left of that branch. Only worktrees of the resolved checkout are in scope; unrelated clones elsewhere on the disk are not, even if they look related.

3. **Survey each worktree read-only.** Nothing is staged, committed, or pushed in this step:

   ```bash
   cd <worktree>
   git status --porcelain -b
   git log --oneline @{upstream}..HEAD 2>/dev/null \
     || git log --oneline origin/<cfg.base_branch>..HEAD
   git diff --stat
   git diff
   ```

   The `@{upstream}` fallback covers a branch with no upstream — without it you get a fatal error and no idea how much local history is sitting there. **Read the actual diff**, not just the stat: the checklist you are about to build has to describe what the change really is, and a previous session may have left more in a worktree than its branch name suggests. A worktree that is clean and in sync is recorded as `clean` and never appears in the checklist.

4. **Build the checklist.** One item per thing the user could reasonably want to push or not push, in the order the worktrees came back:

   - Default grouping is **one item per worktree** — its uncommitted edits, its untracked files, and its unpushed commits together, since they are usually one piece of work.
   - **Split into separate items** when a worktree holds work that is plainly unrelated: untracked files that have nothing to do with the branch, a stray edit in a different subsystem, a leftover commit from another task. Splitting is how the user gets to push the real work and leave the debris.
   - Each item states, in one or two lines: worktree path, branch, the ref it would push to (`origin/<branch>`, and whether that branch is **protected**), the files with their `+/-` counts, how many unpushed commits, and the exact commit subject you propose to use.
   - Items whose target branch is protected are marked as such in their label. They also need step 6.
   - Files that step 7 excludes (junk, oversized, secret-shaped) never become tickable items — they are listed in the report as skipped, not offered.

5. **Ask the user to tick.** `AskUserQuestion`, `multiSelect: true`. The tool takes **2–4 options per question and at most 4 questions per call**, so:

   - Chunk the checklist into questions of up to 4 items, at most 4 questions per call, and repeat the call for as many rounds as it takes. Group each question by worktree or theme and label it accordingly.
   - Exactly one item overall → still ask, as a single question with the item and a "都不要 push" option.
   - Put the file/line counts in each option's `description`, so a tick is an informed one.
   - **Only ticked items proceed. Unticked items are left completely untouched** — not stashed, not staged, not reverted, not mentioned again except in the report. Nothing ticked → do nothing, report that, and stop; that is a successful run.
   - Do not re-ask about an item the user already declined in this run.

6. **Protected branch: confirm again, separately.** For every ticked item whose target branch is protected, ask a **second, dedicated** `AskUserQuestion` — one question per protected branch, never bundled with anything else and never `multiSelect`:

   - Name the branch explicitly in the question text, say it is the repo's base or default branch, and say that pushing puts these changes in everyone's next pull.
   - Options, in this order: **do not push (recommended, and the default)** / move the work onto a new `<type>/<slug>` branch and push that instead / push directly to `<branch>`.
   - No answer, or anything other than the explicit "push directly" choice → do not push. A tick in step 5 is **not** consent for a protected branch; both answers must line up.
   - "Move to a new branch" means `git switch -c <type>/<slug>` in that worktree carrying the uncommitted changes over, then commit and push the new branch. It never rewrites or resets what was on the protected branch. If the local work is already **committed** on the protected branch, do not move it — that needs a reset, which this skill does not do. Report it and leave it.
   - Detached HEAD has no branch to push at all: report it, offer the same new-branch route, never push.

7. **Stage exactly what the ticked item covers**, nothing more:

   - **Include** the source, tests, migrations, docs, and config named in that item.
   - **Never `git add -A` or `git add .`** — stage explicit paths.
   - **Exclude, and list as skipped in the report**: OS and editor droppings (`.DS_Store`, `*.swp`, `*~`), logs, compiled artifacts, dumps, tarballs, binaries, scratch or notes files, anything over ~1 MB, and anything under a build or dependency directory (`_build/`, `deps/`, `node_modules/`, `target/`, `vendor/`) that somehow shows as untracked.
   - **Stop on anything that looks like a secret** — `.env*`, `*.pem`, `*.key`, `id_rsa*`, `credentials*`, or a token/API-key-shaped string in the diff. Leave it unstaged and say so loudly in the report. If the secret is inside a **tracked, modified** file, commit nothing in that worktree at all and report it: a secret pushed to a remote has to be treated as leaked, and that is not a mistake this skill gets to make on the user's behalf, ticked or not.

8. **Commit** — English, Conventional Commits, no emoji, subject derived from the diff you read in step 3 rather than from the branch name:

   ```
   <type>(<scope>): <subject>

   Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
   ```

   Add `Refs #<NUMBER>` when the branch name or its existing commits reference an issue. One commit per ticked item. Do not reword, squash, or amend commits that are already there.

   **No build or test gate.** Compile, test, and typecheck commands are not run here: the job is to not lose work, and a rescued worktree may be missing its dependency install or symlinks entirely. Say plainly in the report that the pushed commit is unverified.

9. **Push, then verify it landed:**

   ```bash
   git push -u origin <branch>
   git status -sb
   ```

   `-u` covers the no-upstream case and is harmless when an upstream already exists. `git status -sb` must come back with no `ahead` — auto-push is unreliable in both directions here, and a push that silently did nothing reads exactly like success.

10. **Note any PR, change nothing about it:**

    ```bash
    gh pr list --repo <cfg.repo> --head <branch> --state all \
      --json number,url,state,isDraft
    ```

    An open PR now includes what you just pushed — report its URL so the user knows the PR moved. Do not comment on it, do not mark it ready for review, do not merge. If the branch has no PR, do **not** open one: that is `/new-task`'s job. Report the branch so the user can decide.

11. **Report**, one row per worktree — path, branch, what was found, whether it was ticked, what was done (commit subject + pushed, or why not), PR URL if any. Then, separately, only if non-empty:

    - items the user left unticked, exactly as found and untouched
    - protected branches that were offered and declined
    - files deliberately skipped, and why
    - anything secret-shaped that was found
    - worktrees left alone: diverged, detached HEAD, or failed
    - prunable worktrees, as a note for the user to clear by hand
    - a reminder that pushed commits ran no checks

## Hard rules

Every one of these exists because the alternative loses work or rewrites somebody else's:

- **Nothing is pushed without a tick**, and nothing reaches a protected branch without the step-6 confirmation on top of it.
- **Never force-push, rebase, reset, or amend.** If `git log HEAD..@{upstream}` is non-empty the branch has **diverged** — the remote has commits this worktree does not. Report it as needing a manual rebase or merge, do not offer it in the checklist, and move on. A plain `git push` failing with non-fast-forward is the same situation; do not "fix" it.
- **Never delete, stash, drop, revert, or check out over anything.** This skill only adds, commits, and pushes.
- A failure on one worktree does not end the sweep — record it and continue.
- Leave every worktree in place and every PR as it was: no pruning worktrees, no deleting branches, no opening PRs, no merging.
