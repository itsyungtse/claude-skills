---
name: navi3-setup
description: Ask for this machine's repo paths and accounts once, and write ~/.claude/navi3-setup.json
---

Establish the machine-specific settings the other skills in this repo need, by **asking the
user**, and write them to `~/.claude/navi3-setup.json`.

This is the one skill that is allowed to ask questions. That is the whole point of it: it
runs interactively once, so `/navi3-issue-research`, `/navi3-issue-ship`, and `/navi3-sync`
can keep running unattended off the file it leaves behind.

Re-running it is how settings change. Read the existing file first and offer each current
value as the default, then rewrite the whole file at the end.

## What the file holds

| key | what it is |
| --- | --- |
| `repo` | `owner/name` of the GitHub repo these skills operate on |
| `base_branch` | branch that PRs target and worktrees branch from — **not** necessarily the repo's default branch |
| `checkout` | absolute path to the main local clone |
| `worktrees_dir` | absolute path to the directory worktrees get created under |
| `github_login` | the account `gh` is authenticated as |
| `pr_assignee` | GitHub login that PRs get assigned to |
| `navi_project_id` | project id in the navi MCP tool that `/navi3-sync` writes into |
| `navi_assignee_user_id` | that project member's `user_id` — **not** the membership record's own `id` |

## Steps

Ask with `AskUserQuestion`, one value per question, worded in zh-TW. Where a value can be
detected, offer the detected value as the first option so the user is confirming rather than
typing. **Never write a value the user did not see**, and never fall back to a guess when an
answer is missing.

1. **Read the existing settings** if there are any — `cat ~/.claude/navi3-setup.json`. Its
   values become the defaults below. A missing or unparseable file is a normal first run, not
   an error: start from nothing.

2. **Check `gh` first** — `gh api user --jq .login`. If it fails, stop and tell the user to run
   `gh auth login`; nothing else here works without it. Otherwise that login is
   `github_login`, and you do not ask about it.

3. **`repo`** — default to the existing value, else parse the current directory's
   `git remote get-url origin` into `owner/name`. Confirm it with the user.

4. **`checkout`** — default to the existing value, else `git rev-parse --show-toplevel` when
   the current directory is inside a clone of `repo`. Confirm it, then verify: the path
   exists, and its `origin` really points at `repo`. If either check fails, say which one and
   ask again rather than storing a path that will break later.

5. **`base_branch`** — always ask, and offer real branch names to pick from:

   ```bash
   gh api repos/<repo>/branches --paginate --jq '.[].name'
   ```

   Put the existing value first if there is one, then the repo's default branch, then other
   plausible release branches. **Do not quietly use the default branch.** Teams routinely
   stack work on a release branch while the default branch sits far behind, and getting this
   wrong sends every PR to the wrong place.

6. **`worktrees_dir`** — default to the existing value, else `<parent of checkout>/<repo
   name>-worktrees`, which keeps worktrees beside the clone instead of inside it. Confirm it.
   Do not create the directory; `git worktree add` does that.

7. **`pr_assignee`** — default to `github_login`, since a solo user assigns PRs to themselves.
   Ask, because on a team it is usually someone else.

8. **The two navi ids** — only if the `mcp__navi__*` tools are available in this session. They
   are needed by `/navi3-sync` alone, so when the navi MCP server is not connected, store
   `null` for both, say so, and carry on. Do not treat it as a failure.
   - `mcp__navi__list_projects` → ask which project, showing each one's name **and** key.
     Names are often near-identical (`NAVI` next to `NAVI2`), so let the user pick; never
     infer from the name.
   - `mcp__navi__list_project_users` for that project → ask which member PRs and issues get
     assigned to, and store their `user_id`. The membership record's own `id` is a different
     value and silently matches nothing.

9. **Write `~/.claude/navi3-setup.json`** with the `Write` tool — all eight keys, pretty
   printed, `null` for anything skipped in step 8:

   ```json
   {
     "repo": "owner/name",
     "base_branch": "release-branch",
     "checkout": "/absolute/path/to/clone",
     "worktrees_dir": "/absolute/path/to/clone-worktrees",
     "github_login": "your-gh-login",
     "pr_assignee": "your-gh-login",
     "navi_project_id": null,
     "navi_assignee_user_id": null
   }
   ```

   The file is per-machine and stays out of git — it holds one person's paths and ids.

10. **Report** the stored values as a short table, and name which skills are now ready
    (`/new-task`, `/navi3-issue-research`, `/navi3-issue-ship`, and `/navi3-sync` only when
    both navi ids are set).
