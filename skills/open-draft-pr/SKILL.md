---
name: open-draft-pr
description: 把當前 branch 已經做完的改動 commit、push，然後照這個 repo 的規矩開一個 draft PR
argument-hint: [對應的 issue 編號或補充說明]
---

把當前 worktree 裡已經寫完、驗證過的改動收尾成一個 draft PR：commit、push、開 PR、驗證有沒有真的開成。

補充說明（可有可無，通常是對應的 issue 編號）：

$ARGUMENTS

**這個 skill 不實作也不重構。** 只把既有改動變成一個 PR。發現改動本身有問題就講出來，不要順手改掉。

## 設定

這台機器的路徑和帳號放在 `~/.claude/navi3-setup.json`。**第一步先讀它**：

```bash
cat ~/.claude/navi3-setup.json
```

檔案不存在或壞掉：用 Skill 工具跑 **`navi3-setup`** 把它建起來，回來再繼續。

底下寫成 `<cfg.某個 key>` 的地方，一律代換成那個檔案裡的值，不要自己推導、也不要沿用你在別的地方看過的路徑：`<cfg.repo>`、`<cfg.base_branch>`、`<cfg.github_login>`、`<cfg.pr_assignee>`。

**base branch 一律用 `<cfg.base_branch>`**，不要改用 repo 的預設 branch——這個 repo 的預設 branch 落後很多，走錯 PR 就開到錯的地方去了。

其餘 `<...>` 是要你當下填的東西（`<branch>`、`<slug>`、`<NUMBER>`），跟設定無關。

## 開始之前

- `git status -sb` 和 `git diff --stat origin/<cfg.base_branch>` 看清楚現在在哪個 branch、真的改了什麼。所有指令都在改動所在的 worktree 裡跑，不是主 checkout。
- branch **不能**是 `<cfg.base_branch>`，也**絕不**從自動產生的 `claude/<slug>` branch 開 PR。是的話先改名成 Conventional Commits 的 `<type>/<slug>`：

  ```bash
  git branch -m <type>/<slug>
  ```

  `fix/`、`feat/`、`refactor/`、`chore/` 加一個描述這次改動的英文 kebab slug（例如 `fix/workflow-loop-branch-wiring`）。任務是中文也要翻成英文 slug。
- 改動還沒驗證過就先驗證：Elixir 跑 `mix compile` 和 `mix test <你動到的測試檔>`，前端跑 `cd frontend && npx tsc --noEmit`。`mix precommit` 在這個 repo 過不了（既有 warning 和 format drift），不是門檻。**絕不回報一個你拿不出輸出的檢查**；沒過又超出範圍就照樣開 draft PR，在 Notes 直說哪裡沒過。

## Steps

1. **Commit**——英文，Conventional Commits，不要 emoji：

   ```
   <type>(<scope>): <subject>

   Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
   ```

   有對應的 issue 編號就多加一行 `Refs #<NUMBER>`。只 stage 你改過的檔案，不要 `git add -A` 把別人的東西掃進來。

2. **Push，然後確認真的推上去了：**

   ```bash
   git push -u origin <branch>
   git status -sb
   ```

   這裡的 auto-push 兩個方向都不可靠，一定要用 `git status -sb` 眼見為憑。

3. **開 draft PR：**

   ```bash
   gh pr create --repo <cfg.repo> --base <cfg.base_branch> --head <branch> --draft \
     --title "<type>(<scope>): <zh-TW subject>" --body-file <scratchpad>/pr-body.md \
     --assignee <cfg.pr_assignee>
   ```

   Title 開頭一定是 Conventional Commits 的 `<type>(<scope>):`，`<type>` 和 `<scope>` 跟 commit 用同一組（`<type>` 是 `fix`、`feat`、`refactor`、`chore`），冒號後面接台灣中文的一句話描述，例如 `fix(workflow): 修正迴圈的 branch 接線`。沒有 prefix 的 title 不要送出。

   用 assignee，不要用 reviewer。`<cfg.pr_assignee>` 和 `<cfg.github_login>` 是同一個帳號時（一個人自己用的常態），`--reviewer` 根本設不起來：`gh` 是以那個帳號認證的，所以 PR 作者就是它，而 GitHub 不讓你把 review 指派給 PR 自己的作者。這種失敗還很陰——`gh` 回 exit 0 然後靜靜地誰都沒設，看起來像成功。指派才是真的讓 PR 進到那個人的清單。

   Title 和 body 是讀起來自然的台灣中文——不要 emoji、不要中英夾雜、不要翻譯腔。程式碼識別字、路徑、指令維持英文。Body 就 **這兩段**，全文 300 字以內（貼之前先數），一個 bullet 一個動作、不附理由，**不要驗證區塊**：

   ```markdown
   ## Changes

   - <動作>
   - <動作>

   ## Notes

   - <只有 reviewer 真的需要知道的事：沒跑的檢查、跳過的 review 建議>
   ```

   有對應 issue 就在 Notes 第一條放 `Closes #<NUMBER>`。一律 `--body-file`，不要 `--body`——多行中文被 shell 引號吃掉會亂。

4. **驗證 PR 開成你講的樣子：**

   ```bash
   gh pr view <url> --json assignees,isDraft,baseRefName
   ```

   assignee、draft 狀態、base branch 三個都要對。沒確認過的 reviewer 或 assignee 不要回報。

5. **回報**（簡短）：branch、PR URL、commit 訊息、跑了哪些驗證指令和實際結果、Notes 裡留了什麼沒做的部分。

不要把 PR 標成 ready for review，不要 merge。Worktree 留著不要清。
