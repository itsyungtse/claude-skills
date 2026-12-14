---
name: wrap-up-feature
description: 整理當前分支的技術架構、數據流和商業決策給使用者確認；使用者回 ok 後，把分支合進 main、更新版本、push
argument-hint: [補充說明，可留空]
disable-model-invocation: true
---

把當前分支做完的功能收尾：先整理給使用者看，使用者點頭才合進 main。

補充說明（可有可無）：

$ARGUMENTS

**這個 skill 不實作也不修 bug。** 整理時發現改動有問題就講出來，不要順手改掉。

## 第一段：整理（不動任何東西）

1. **確認狀態**：

   ```bash
   git status -sb
   git fetch origin
   git log --oneline origin/main..HEAD
   git diff --stat origin/main...HEAD
   ```

   - 分支是 `main` 本身、或跟 `origin/main` 比沒有任何 commit：停下來說明，不要往下做。
   - 有還沒 commit 的改動：停下來列出來，問使用者要先 commit 還是捨棄。不要自己決定。

2. **讀懂改動**：逐一讀 diff 裡動到的檔案，不要只看檔名猜。另外找這次改動的來由，有的話都讀：
   - 這個分支的 PR：`gh pr view --json title,body,url,comments`
   - PR 或 commit 提到的 issue：`gh issue view <NUMBER> --comments`
   - 這段對話裡已經講過的需求和取捨

3. **算出新版本**：
   - 找版本放在哪：`mix.exs` 的 `version:`、`package.json`、`pyproject.toml`、`Cargo.toml`、`VERSION` 檔，或 `git tag --list 'v*' --sort=-v:refname | head -1`。
   - 照專案以前的習慣升版號：用 `git tag --list 'v*' --sort=-v:refname | head -5` 看最近幾個標籤，再用 `git log --oneline <前一個標籤>..<後一個標籤>` 看每次升版之間有哪些 commit，照同樣的規律升。例如以前不管 `feat` 還是 `fix` 都只升最後一碼，這次也只升最後一碼。
   - 只有一個標籤或完全沒有標籤、看不出習慣時，一律升最後一碼。
   - 找不到任何版本：在整理裡直說「這個專案沒有版本號」，問使用者要不要新增、放哪裡。不要自己發明一個版本檔。

4. **寫給使用者看**，台灣中文、白話，就下面四段，全文 600 字以內：

   ```markdown
   ## 技術架構
   新增或改了哪些模組、它們之間誰呼叫誰、為什麼放在這裡。

   ## 數據流
   一筆資料從哪裡進來、經過哪些地方、最後寫到哪裡或回給誰。照實際程式碼的順序寫。

   ## 商業決策
   這次做了哪些取捨：做了什麼、刻意不做什麼、為什麼。每一條都要有來源（PR、issue、commit、對話）。
   找不到理由的就寫「沒查到為什麼這樣決定」，不要自己編理由。

   ## 合併內容
   - 分支：<branch>，<N> 個 commit
   - 版本：<舊版本> → <新版本>（改 <版本檔>，<會／不會> 打 tag）
   ```

   有發現問題（測試沒過、看起來像 bug、半成品）就在最後多加一段「合併前要知道的事」。

5. **停下來**，最後一行單獨問：

   > 回 ok 我就把 <branch> 合進 main、把版本改成 <新版本>，然後 push main。

   這一輪到此結束，不要先做任何合併動作。

## 第二段：使用者回 ok 之後才做

使用者的回覆明確同意（ok、好、合吧）才往下。回的是修改意見或問題，就照著改整理內容再問一次，不要合併。

1. **找到 main 所在的位置**。分支可能在另一個 worktree 裡，`main` 被別的 checkout 拿著時不能直接切過去：

   ```bash
   git worktree list
   ```

   有 worktree 已經 checkout 了 `main`，底下指令都在那個目錄跑；沒有就在目前目錄 `git switch main`。那個 checkout 有未 commit 的改動就停下來說明。

2. **合併**：

   ```bash
   git pull --ff-only origin main
   git merge --no-ff <branch> -m "Merge branch '<branch>'"
   ```

   有衝突：`git merge --abort`，列出衝突的檔案，停下來問使用者。不要自己解衝突。

3. **更新版本**：有版本檔就只改裡面的版本號（同一個版本號出現在好幾個檔案，例如 `package.json`、`package-lock.json`、SKILL.md 的 `metadata.version`，就全部一起改），commit：

   ```
   chore(release): bump version to <新版本>

   Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
   ```

   沒有版本檔、只靠標籤記版本的專案，跳過這個 commit。

   專案原本就有 `v*` 標籤才打標籤，打在 main 最新的 commit 上，用帶說明的標籤、說明就寫版本號本身：`git tag -a v<新版本> -m v<新版本>`。原本沒有就不打。

4. **Push 並確認**：

   ```bash
   git push origin main
   git push origin v<新版本>   # 有打 tag 才跑
   git status -sb
   git log --oneline -3 origin/main
   ```

   `origin/main` 最上面要是剛才的版本 commit（沒有版本檔時是合併 commit），`git status -sb` 不能顯示 ahead。push 被拒（例如 main 有保護）就照實回報錯誤訊息，不要改用 force push。

5. **回報**（簡短）：合了哪個分支、新版本號、`origin/main` 最新的 commit。分支和 worktree 留著不刪，跟使用者說可以自己刪。
