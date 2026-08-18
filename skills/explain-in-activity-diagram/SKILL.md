---
name: explain-in-activity-diagram
description: Explain a process as an ASCII activity diagram — steps, decisions, branches, loops — rendered straight in the terminal
argument-hint: <要畫的流程或函式，可留空>
allowed-tools: Read, Grep, Glob, Write
---

# Explain in an activity diagram

Explain a process as an **activity diagram** — the steps, the decisions, and every path through
them.

The reader looks at this **in a terminal**. Output plain 7-bit ASCII inside a fenced code block,
and nothing else. **Never** emit Mermaid, PlantUML, or any other markup that needs a renderer —
使用者的終端機不會把它畫出來，看到的只會是原始碼. Do not use box-drawing (`│ ├ ─ ▼`) or
other non-ASCII glyphs either: their width is Ambiguous in East Asian locales and the diagram
will shear.

The layout is a **vertical tree**, not a 2-D flowchart: the main path runs straight down the
left, branches peel off to the right and end there. Boxes and diamonds drawn as art cost more
alignment than they buy — bracket style carries the shape instead.

The process the user named, if they typed one:

$ARGUMENTS

If that is empty, use whatever the user has selected in their editor; failing that, whatever was
just being discussed or worked on in this conversation. If even that is ambiguous, ask **one**
question naming the 2–3 candidate processes you found, then draw.

## Sequence diagram or activity diagram?

This skill is for **control flow inside one process** — the branches and loops. If the
interesting part is *who calls whom across components over time*, that's
`/explain-in-sequence-diagram` instead; say so and switch rather than forcing the wrong shape.

## Language

節點文字與敘述用**繁體中文**，技術名詞留英文（validate, retry, timeout, rollback）。
State names, statuses and flags keep the exact spelling from the code (`pending`, `is_locked`).

中文在這張圖裡是安全的——每個 label 都在行尾，後面沒有東西需要對齊。（sequence diagram 不
一樣，那邊 label 夾在直行中間，全形字會把後面整排推歪，所以圖裡只能放 ASCII。）唯一要守的是
**label 永遠放行尾**：不要在 label 後面補框線、補對齊用的空白，或再接一欄註解。

## Read the code first

Trace the real thing with `Grep` / `Glob` / `Read` before drawing. Every decision node must
correspond to a real condition in the source, worded so the reader can find it — prefer
`status == "pending"?` over a vague `有效嗎?`.

- Do not invent steps to make the shape symmetrical.
- If a branch has no handling in the code (an unhandled error, a silent `else`), **draw that**
  and mark it — the gaps are the most valuable output of this exercise.
- If the code contradicts what the user described, draw what the code does and say so.

## What the diagram must show

- **One start, and every real end** — success, each failure exit, early return. Early returns
  are the most commonly missed thing here; hunt for them.
- **Every decision that changes the outcome**, with both edges labelled (`是` / `否`, or the
  concrete value).
- **Loops** — retries, per-item iteration, polling. A loop is a `^ 回到 [n]` back edge, and the
  bound goes on that same line (max attempts, timeout). An unbounded loop is a finding, not a
  detail — say so in 值得注意的地方.
- **Parallel work** — a `par` / `join` block when steps genuinely run concurrently.
- **Side effects** — mark every node that writes to a DB, sends a message, or charges money
  with `[!]`. A step that isn't safe to re-run is worth calling out on the diagram.
- **Swimlanes** — prefix the node with `(Actor)` when the process crosses more than one
  system. Do not draw lane boxes.

Aim for **one screen**. If it's bigger, draw the top level and offer to expand one step as its
own diagram.

## Layout rules

1. **The main path hugs the left**, at a fixed 2-space indent, and only ever moves downward.
2. **A branch peels right and must terminate on its own** — at a `(( ... ))` end or a
   `^ 回到 [n]` back edge. A branch that rejoins the main path is a sign the main path was
   chosen wrong; re-pick it so the common case runs down the left.
3. **Nest at most one more level** to the right. Deeper than that means this process wants to be
   two diagrams — draw the top level and offer to expand.
4. **Number every node once, ascending**, and reuse those numbers in the 步驟說明.
5. Keep lines under 80 columns — remember 中文一個字算兩欄.

## Output

1. The diagram, in a fenced code block with **no language tag**.
2. **步驟說明** — one line per numbered node, each ending with the `file.ts:42` reference you
   traced it from.
3. **值得注意的地方** — 2–5 bullets: the unhandled branch, the unbounded retry, the step that
   isn't idempotent, the dead path that can never be reached. This is the part the reader keeps.

Write to a file only if the user names a path. Otherwise output in the conversation.

## Notation that works

```
  ( start ) 收到 webhook
      |
      v
  <1> signature 有效?
      |-- 否 --> [!] 記 log 並丟棄 --> (( 回 401 ))
      |
      +-- 是
      v
  [2] 讀取 order
      |
      v
  <3> 找到 order?
      |-- 否 --> (( 回 404 ))
      |
      +-- 是
      v
  <4> status 是什麼?
      |-- "paid" --> (( 回 200，重複請求直接略過 ))
      |
      +-- "pending"
      v
  [5] [!] 呼叫 payment provider
      |
      v
  <6> 付款成功?
      |-- 否 --> <7> attempts < 3?
      |              |-- 是 --> ^ 回到 [5]，上限 3 次
      |              +-- 否 --> [8] [!] 標記 failed --> (( 回 500 ))
      |
      +-- 是
      v
      ||== par =====================================
      ||  [9]  [!] [DB] orders.status = "paid"
      ||  [10] [!] 送出 receipt email
      ||== join：兩邊都完成才繼續 ====================
      |
      v
  (( 回 200 ))
```

- `( ... )` 起點、`(( ... ))` 終點（每個真實出口各一個）、`[n] ...` 動作、`<n> ...?` 決策。
- `[DB]` 標資料儲存的讀寫、`[!]` 標有 side effect 的節點（寫 DB、送訊息、扣款）。
- `|` 接 `v` 表示往下；`|-- 值 -->` 表示分支，分支上一定要標條件的值。
- 最後一條分支用 `+--`，其餘用 `|--`，這樣主線的直線不會被切斷。
- `^ 回到 [n]` 是回邊；上界寫在同一行，寫不出上界就是無界迴圈，要在下面點出來。
- `||== par ==` / `||== join ==` 包住真正並行的步驟。回邊不要跨進 par 區塊——要重試就把重試
  放在 par 之外，否則 join 會等一個永遠不會再來的分支。
- 跨系統時用 `(Actor)` 前綴當泳道：`[3] (Server) 寫入 DB`。
