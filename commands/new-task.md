---
description: Create a navi3 worktree off v1.0-release, implement the task you typed, and open a draft PR
argument-hint: <要做的事>
---

在 `gaia-rd/navi3` 開一個新的 worktree，實作使用者交代的任務，驗證，然後開 draft PR。

任務內容：

$ARGUMENTS

任務沒寫或寫得太模糊到沒辦法決定要動哪些檔案時，先問清楚再動工——這是互動式指令，使用者就在旁邊。但只問真正會改變作法的問題，其餘自己判斷。

固定事實，直接用，不要重新推導：
- Repo `gaia-rd/navi3`。主 checkout `/Users/jayce/Documents/GitHub/navi3`。base branch 是 **`v1.0-release`**，永遠不是 `main`（main 落後約 1250 個 commit）。
- Worktree 放在 `/Users/jayce/Documents/GitHub/navi3-worktrees/<slug>`。
- PR 指派給 GitHub 帳號 `itsyungtse`（Jayce Deng）。

## Steps

1. **先講一下你要怎麼做。** 一到三句：改哪幾個檔案、branch 名稱、怎麼驗證。任務牽涉超過三、四個檔案，或要改 schema、agent prompt、workflow preset 這類影響已出貨資料的東西，先讀相關程式碼再講，不要憑猜。

2. **開 worktree**，base 要現拉：

   ```bash
   cd /Users/jayce/Documents/GitHub/navi3
   git fetch origin v1.0-release
   git worktree add -b <type>/<slug> \
     /Users/jayce/Documents/GitHub/navi3-worktrees/<slug> origin/v1.0-release
   ```

   `<type>/<slug>` 走 Conventional Commits——`fix/`、`feat/`、`refactor/`、`chore/` 加一個描述這次改動的英文 kebab slug（例如 `fix/workflow-loop-branch-wiring`）。任務是中文也要翻成英文 slug。**絕不**從自動產生的 `claude/<slug>` branch 開 PR。路徑或 branch 已存在就換一個名字，不要重用。

3. **跑任何東西之前先把 worktree 設好：**
   - `ln -s /Users/jayce/Documents/GitHub/navi3/deps <worktree>/deps`——`deps/` 是 gitignored，新 worktree 裡沒有。`_build` 留在本地，讓這個 branch 編到自己的 build dir。
   - 只有改動碰到 `frontend/` 才需要：`cd <worktree>/frontend && npm ci`——`node_modules` 是 gitignored，沒跑這個每個指令都會死在 `Cannot find module 'react'`。
   - 從這裡開始，你讀或改的每一個路徑都是 **worktree 相對的**。誤改主 checkout 的絕對路徑是這個指令最常見的失敗。

4. **實作任務。** 自己寫，不要派 subagent。守這個 repo 的規矩：
   - **後端程式碼要有測試。** 動到 `lib/` 的改動要附一個 ExUnit 測試，蓋住它改變的行為——新函式、變掉的回傳形狀、之後可能被默默改壞的 schema 或 contract。該 module 已有測試檔就放進去。優先寫純 `async: true` 的單元測試，勝過依賴 DB 或 conn 的；真的非得要 live conn/DB 而 repo 又沒有現成 harness，就在回報裡講清楚，不要塞一個永遠不會跑的測試。純前端改動不強制，但 repo 已經在測同類程式碼的話還是要跟上。
   - Migration 的 `YYYYMMDDHHMMSS` timestamp 要排在 `priv/repo/migrations/` 現有所有檔案**之後**。
   - 改 `node_ui_schemas.ex`、node catalog、agent template seeds、workflow presets，沒有一起出一個 re-seed migration 就等於沒改——前端和 agent 是從 DB 讀的，不是從 module。
   - UI 程式碼、log 字串、commit message 都不要 emoji。
   - **不要**對不是你新建的檔案跑 `mix format`——這個 repo 不是 `.formatter.exs`-clean，跑下去會把整個檔案重寫成上千行的 diff。手術式編輯。
   - Diff 控制在任務範圍內。不順手清理旁邊的程式碼，不做沒被要求的抽象。
   - 任何需要產品面或架構面拍板的事，停下來問使用者，不要自己選。

5. **驗證，並且要有真實輸出。** `mix precommit` 在這個 repo 過不了（既有 warning 和 format drift），所以它不是門檻。跑跟改動相關的：
   - Elixir：`mix compile`，然後 `mix test <你動到的測試檔>`。
   - 前端：`cd frontend && npx tsc --noEmit`；改動可能影響 build 就再加 `npm run build`。
   - 動到 agent prompt 或 tool surface：`mix navi.eval --case <file>/<case>`。
   - **不要**跑 `mix ecto.migrate`——app 開機時會自己對 `gaia_dev` migrate，而且 worktree 裡的 migration 主 checkout 也看不到。
   - RAG fixture 測試掛在 tantivy lock 是 dev server 佔著 `/tmp`（issue #244），不是你這次改動造成的。

   接著用 Skill 工具跑 **`/code-review`**，範圍 `git diff origin/v1.0-release`，working directory 設在 worktree。範圍內又明確壞掉的自己修，修完重跑那項檢查；需要人拍板的就回報，不要自己決定。

   **絕不回報一個你拿不出輸出的檢查。** 檢查沒過但修法超出任務範圍，照樣開 draft PR，在 Notes 直說哪裡沒過。

6. **Commit**——英文，Conventional Commits，不要 emoji：

   ```
   <type>(<scope>): <subject>

   Co-Authored-By: Claude Opus 5 (1M context) <noreply@anthropic.com>
   ```

   任務有對應的 issue 編號就多加一行 `Refs #<NUMBER>`。只 stage 你改過的檔案。然後 `git push -u origin <branch>`，緊接著 `git status -sb` 確認真的推上去了——這裡的 auto-push 兩個方向都不可靠。

7. **開 draft PR：**

   ```bash
   gh pr create --repo gaia-rd/navi3 --base v1.0-release --head <branch> --draft \
     --title "<zh-TW title>" --body-file <scratchpad>/pr-body.md \
     --assignee itsyungtse
   ```

   是 assignee 不是 reviewer：`gh` token 就是以 `itsyungtse` 身分認證，所以 PR 的作者是那個帳號，而 GitHub 不讓你把 review 指派給 PR 自己的作者。`--reviewer itsyungtse` 不會報錯——`gh` 回 exit 0 然後靜靜地誰都沒設，看起來像成功。指派才是真的讓這個 PR 進 Jayce 的清單。兩種情況都用 `gh pr view <url> --json assignees,isDraft,baseRefName` 驗，沒確認過的 reviewer 不要回報。

   Title 和 body 是讀起來自然的台灣中文——不要 emoji、不要中英夾雜、不要翻譯腔。程式碼識別字、路徑、指令維持英文。Body 就 **這兩段**，全文 300 字以內（貼之前先數），一個 bullet 一個動作、不附理由，**不要驗證區塊**：

   ```markdown
   ## Changes

   - <動作>
   - <動作>

   ## Notes

   - <只有 reviewer 真的需要知道的事：沒跑的檢查、跳過的 review 建議>
   ```

   有對應 issue 就在 Notes 第一條放 `Closes #<NUMBER>`。一律 `--body-file`，不要 `--body`——多行中文被 shell 引號吃掉會亂。

8. **回報**（簡短）：branch、worktree 路徑、PR URL、`/code-review` 提了什麼又修了什麼、跑了哪些驗證指令和實際結果、有沒有留下沒做的部分。

Worktree 留著不要清，方便檢查。不要把 PR 標成 ready for review，不要 merge。
