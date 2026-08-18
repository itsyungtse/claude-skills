---
name: open-gh-issue
description: 在設定好的 repo 開一個 GitHub issue——標題 15 字以內、可見內文 30 字以內，細節全部收進 <details>
argument-hint: <issue 要講的事；可以順便寫 priority>
disable-model-invocation: true
---

把使用者交代的事情開成 `<cfg.repo>` 的一個 GitHub issue。

這個 skill 的重點是**格式**：issue 清單上看到的那一眼要短到能一次讀完，但細節一個都不能少——全部收進 `<details>` 裡。

要開的 issue：

$ARGUMENTS

**這個 skill 不實作、不修東西。** 只開 issue。發現順手就能修也不要修，寫進 issue 裡。

## 設定

這台機器的路徑和帳號放在 `~/.claude/navi3-setup.json`。**第一步先讀它**：

```bash
cat ~/.claude/navi3-setup.json
```

檔案不存在或壞掉：用 Skill 工具跑 **`navi3-setup`** 把它建起來，回來再繼續。

底下寫成 `<cfg.某個 key>` 的地方，一律代換成那個檔案裡的值，不要自己推導、也不要沿用你在別的地方看過的路徑：`<cfg.repo>`、`<cfg.checkout>`、`<cfg.pr_assignee>`。

`$ARGUMENTS` 裡明確指定了別的 repo 才用那個，其餘一律開在 `<cfg.repo>`。

## 規範（不可協商）

| 位置 | 上限 |
| --- | --- |
| 標題 | 15 字 |
| 可見內文（`<details>` 以外的全部） | 30 字 |
| `<details>` 裡面 | 不限，但只寫你查證過的 |

字數這樣算：中文一個字算 1，英文單字、數字、路徑、識別字整串算 1，標點不算。**貼之前用這個數過，不要目測**：

```bash
python3 -c 'import re,sys; print(len(re.findall(r"[一-鿿]|[A-Za-z0-9_./#@-]+", sys.argv[1])))' "<要數的字串>"
```

超了就砍字。不要用換行硬塞、不要把細節塞進標題、也不要把可見內文留成空的——留空等於沒有摘要，那一眼就白費了。

**標題**：一句話講哪裡出了什麼事，或要加什麼，不寫解法。不要 emoji，不要 `[bug]` 這種前綴（那是 label 的事）。程式碼識別字和路徑維持英文。

**可見內文**：一行，讓人不展開 `<details>` 也知道這件事是什麼、該不該接。不要寫「詳見下方」這類沒有資訊的句子。

## Issue body 長什麼樣

```markdown
<一行摘要，30 字以內>

<details>
<summary>細節</summary>

## 現況

- <實際發生什麼，含 error 訊息原文>

## 期待

- <應該要怎樣>

## 相關位置

- `path/to/file.ex:120`

</details>
```

- `<summary>` 後面**一定要空一行**，不然 GitHub 不把裡面的內容當 Markdown 算，整段會擠成一行純文字。
- 段落照事情性質挑：bug 寫現況／期待／重現步驟／相關位置；功能寫現況／期待／範圍界線。查不到的段落整段砍掉，不要留「TBD」，也不要為了湊格式編一個。
- 一律 `--body-file`，不要 `--body`——多行中文夾 HTML tag 被 shell 引號吃掉會亂掉。

## Steps

1. **先搞清楚要開什麼。** `$ARGUMENTS` 只有一個詞、或看不出是 bug 還是需求，就用 `AskUserQuestion` 問——這是互動式 skill，使用者就在旁邊。但只問真的會改變 issue 內容的問題。

   碰得到程式碼就查證：在 `<cfg.checkout>` 裡把使用者講的東西對到真實的檔案和行號，寫進「相關位置」。查不到就不要寫，**絕不編一個看起來很合理的路徑**。

2. **確認不是重複的：**

   ```bash
   gh issue list --repo <cfg.repo> --state all --search "<關鍵字>" --limit 20
   ```

   有很像的就停下來，把那個 issue 的編號和標題報給使用者，問要開新的還是補在舊的下面（`gh issue comment`）。不要自己決定開一個重複的。

3. **Priority label。** `$ARGUMENTS` 有寫就照寫；沒寫就用 `AskUserQuestion` 問一次（`priority: high` / `priority: medium` / `priority: low` / 不加）。這個決定會決定 `/navi3-issue-research` 和 `/navi3-issue-ship` 會不會自動接手把它做掉，所以不要自己猜。

   只用 repo 真的有的 label：

   ```bash
   gh label list --repo <cfg.repo> --limit 100
   ```

   想加的 label 不存在就不要加，也不要現場建一個，回報時說一聲。

4. **把 body 寫成檔案，數過字數，再開：**

   ```bash
   gh issue create --repo <cfg.repo> --title "<15 字以內>" \
     --body-file <scratchpad>/issue-body.md \
     --label "<priority label>" --assignee <cfg.pr_assignee>
   ```

   assignee 給 `<cfg.pr_assignee>`；使用者說不要指派人就整個 flag 不要加。

5. **驗證真的開成你講的樣子：**

   ```bash
   gh issue view <url> --json number,title,labels,assignees,body
   ```

   標題、label、assignee 三個都要對，`body` 裡要看得到 `<details>`。沒確認過的東西不要回報。

6. **回報**（簡短）：issue URL 和編號、標題、可見內文那一行、數出來的字數（標題 N 字／內文 N 字）、加了什麼 label 和 assignee、`<details>` 裡收了哪幾段、有沒有撞到很像的舊 issue。

開完就停。不要自己把 issue 關掉，也不要接著實作——要做的話另外跑 `/navi3-issue-ship` 或 `/new-task`。
