---
name: new-task
description: Create a worktree in the configured repo, implement the task you typed, and open a draft PR
argument-hint: <要做的事>
disable-model-invocation: true
---

在設定好的 repo 開一個新的 worktree，實作使用者交代的任務，驗證，然後開 draft PR。

任務內容：

$ARGUMENTS

任務沒寫或寫得太模糊到沒辦法決定要動哪些檔案時，先問清楚再動工——這是互動式 skill，使用者就在旁邊。但只問真正會改變作法的問題，其餘自己判斷。

## 設定

這台機器的路徑和帳號放在 `~/.claude/claude-skills.json`。**第一步先讀它**：

```bash
cat ~/.claude/claude-skills.json
```

檔案不存在、壞掉，或少了這個 skill 要用的 key：**當場問使用者補齊**，寫回檔案再繼續。這是互動式 skill，使用者就在旁邊，不要因為沒設定就停掉。

- 只問缺的 key，一次問一個，用 `AskUserQuestion`、中文問。能偵測到的值放第一個選項，讓使用者確認而不是自己打。**使用者沒看過的值不要寫進去**，問不到也不要用猜的。
- 這個 skill 用到的 key：

  | key | 是什麼 | 預設值怎麼來 |
  | --- | --- | --- |
  | `repo` | 要操作的 GitHub repo，`owner/name` | 目前目錄的 `git remote get-url origin` 轉成 `owner/name` |
  | `base_branch` | PR 要開去、worktree 從哪裡分出來的 branch，**不一定**是 repo 的預設 branch | 一定要問。用 `gh api repos/<repo>/branches --paginate --jq '.[].name'` 列出真的 branch 給使用者挑，原本的值排第一、預設 branch 排第二。**不要默默用預設 branch**：團隊常把工作疊在 release branch 上，預設 branch 遠遠落後，選錯每個 PR 都會開到錯的地方 |
  | `checkout` | 主 clone 的絕對路徑 | 目前目錄在 `repo` 的 clone 裡時用 `git rev-parse --show-toplevel`。確認路徑存在、而且它的 `origin` 真的指向 `repo`，任一項不對就說哪項不對、再問一次 |
  | `worktrees_dir` | worktree 開在哪個資料夾底下 | `<checkout 的上一層>/<repo 名稱>-worktrees`。不用先建資料夾，`git worktree add` 會建 |
  | `github_login` | `gh` 登入的帳號 | `gh api user --jq .login`，不用問。這行失敗就叫使用者跑 `gh auth login`，然後停 |
  | `pr_assignee` | PR 和 issue 指派給誰 | 預設 `github_login`，但還是要問：在團隊裡通常是別人 |

- 用 `Write` 把整個檔案寫回去（JSON、排版好）：原本就有的 key 照留，再加上剛問到的。這個檔案每台機器各一份，不進 git。

底下寫成 `<cfg.某個 key>` 的地方，一律代換成那個檔案裡的值，不要自己推導、也不要沿用你在別的地方看過的路徑：`<cfg.repo>`、`<cfg.base_branch>`、`<cfg.checkout>`、`<cfg.worktrees_dir>`、`<cfg.github_login>`、`<cfg.pr_assignee>`。

**base branch 一律用 `<cfg.base_branch>`**，不要改用 repo 的預設 branch——repo 的預設 branch 常常遠遠落後，走錯 PR 就開到錯的地方去了。

其餘 `<...>` 是要你當下填的東西（`<slug>`、`<branch>`、`<NUMBER>`），跟設定無關。

## 專案規則

這個 repo 專屬的規矩（怎麼準備 worktree、怎麼建置和測試、哪些指令不能跑、哪些檔案改了要連帶做什麼）不寫在這個 skill 裡，記在 `~/.claude/claude-skills.json` 的 `project_rules`：

- 值是字串陣列：一個字串就是一條規則。
- 值是一個字串：那是使用者選來存規則的檔案的絕對路徑（例如 repo 的 `CLAUDE.md`），用 `Read` 讀它。
- 值是空陣列 `[]`：這個 repo 沒有專屬規則。

`project_rules` 不存在時，用 `AskUserQuestion` 問一次這個 repo 的專屬規則要記在哪裡：記在 `claude-skills.json` 裡（接著請使用者一條一條講，寫成字串陣列）、記在某個檔案裡（問路徑，確認檔案存在再存路徑），或是沒有（存 `[]`）。寫回檔案時其他 key 照留。

開工前讀完全部規則，每一條都在它講到的那一步照做。專案規則跟下面的通用步驟衝突時，以專案規則為準。

## Steps

1. **先講一下你要怎麼做。** 一到三句：改哪幾個檔案、branch 名稱、怎麼驗證。任務牽涉超過三、四個檔案，或要改 schema 這類會影響已上線資料的東西，先讀相關程式碼再講，不要憑猜。

2. **開 worktree**，base 要現拉：

   ```bash
   cd <cfg.checkout>
   git fetch origin <cfg.base_branch>
   git worktree add -b <type>/<slug> \
     <cfg.worktrees_dir>/<slug> origin/<cfg.base_branch>
   ```

   `<type>/<slug>` 走 Conventional Commits——`fix/`、`feat/`、`refactor/`、`chore/` 加一個描述這次改動的英文 kebab slug（例如 `fix/workflow-loop-branch-wiring`）。任務是中文也要翻成英文 slug。**絕不**從自動產生的 `claude/<slug>` branch 開 PR。路徑或 branch 已存在就換一個名字，不要重用。

3. **跑任何東西之前先把 worktree 設好：**
   - 被 gitignore 的東西（相依套件、build 產物）新 worktree 裡都沒有。專案規則有寫 worktree 要怎麼準備就照做；沒寫就照 repo 自己的說明（README、lockfile）準備，只準備這次任務會用到的部分。
   - 從這裡開始，你讀或改的每一個路徑都是 **worktree 相對的**。誤改主 checkout 的絕對路徑是這個 skill 最常見的失敗。

4. **實作任務。** 自己寫，不要派 subagent。守專案規則，再加上這幾條：
   - **後端程式碼要有測試。** 用 repo 現有的測試框架，附一個測試蓋住它改變的行為——新函式、變掉的回傳形狀、之後可能被默默改壞的 schema 或 contract。該 module 已有測試檔就放進去。優先寫不依賴 DB 或網路的單元測試；真的非得要而 repo 又沒有現成的測試環境，就在回報裡講清楚，不要塞一個永遠不會跑的測試。純前端改動不強制，但 repo 已經在測同類程式碼的話還是要跟上。
   - UI 程式碼、log 字串、commit message 都不要 emoji。
   - 手術式編輯，只改你要改的那幾行。
   - Diff 控制在任務範圍內。不順手清理旁邊的程式碼，不做沒被要求的抽象。
   - 任何需要產品面或架構面拍板的事，停下來問使用者，不要自己選。

5. **驗證，並且要有真實輸出。** 跑跟改動相關的檢查：編譯或型別檢查，加上你動到的測試檔。專案規則有指定驗證指令就用那些。**絕不跑整套測試**；只改了程式碼沒動測試檔，就跑它對應的測試檔，找不到對應的測試就不跑，在 Notes 說明。

   接著用 Skill 工具跑 **`/code-review`**，範圍 `git diff origin/<cfg.base_branch>`，working directory 設在 worktree。範圍內又明確壞掉的自己修，修完重跑那項檢查；需要人拍板的就回報，不要自己決定。

   **絕不回報一個你拿不出輸出的檢查。** 檢查沒過但修法超出任務範圍，照樣開 draft PR，在 Notes 直說哪裡沒過。

6. **Commit、push、開 draft PR**——用 Skill 工具跑 **`open-draft-pr`**，在 worktree 裡跑。commit 格式、push 後的確認、PR title/body 寫法、assignee 而不是 reviewer、開完怎麼驗，規則全都在那個 skill 裡，這裡不重複。任務有對應的 issue 編號就一起傳給它（`/open-draft-pr #<NUMBER>`）。

7. **回報**（簡短）：branch、worktree 路徑、PR URL、`/code-review` 提了什麼又修了什麼、跑了哪些驗證指令和實際結果、有沒有留下沒做的部分。

Worktree 留著不要清，方便檢查。不要把 PR 標成 ready for review，不要 merge。
