---
name: explain-in-activity-diagram
description: Explain a process as a Mermaid activity diagram — steps, decisions, branches, loops — written to a markdown file in the project root
argument-hint: <要畫的流程或函式，可留空>
allowed-tools: Read, Grep, Glob, Write
---

# Explain in an activity diagram

Explain a process as an **activity diagram** — the steps, the decisions, and every path through
them — drawn as a **Mermaid flowchart**.

The output is a **markdown file written to the project root**, not a reply in the terminal. The
reader opens it in an editor or on GitHub, where the ```mermaid fence renders as a real diagram.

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

### Mermaid 語法上會咬人的地方

- 節點文字只要含 `()` `[]` `{}` `:` `,` `"` 就整段用雙引號包起來：`A["讀取 order (含 items)"]`。
- 邊上的 label 用 `-->|是|`，同樣有符號就 `-->|"status == pending"|`。
- 分號會被當語句結尾，不要用；要斷行用 `<br/>`。
- 節點 id 用純英數（`n1`、`checkSig`），中文只放在顯示文字裡。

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
- **Loops** — retries, per-item iteration, polling. A loop is an edge pointing back at an
  earlier node, and the bound goes on that edge's label (max attempts, timeout). An unbounded
  loop is a finding, not a detail — say so in 值得注意的地方.
- **Parallel work** — a fork node splitting to a join node when steps genuinely run
  concurrently.
- **Side effects** — put every node that writes to a DB, sends a message, or charges money in
  the `sideEffect` class. A step that isn't safe to re-run is worth calling out on the diagram.
- **Swimlanes** — a `subgraph` per system when the process crosses more than one.

Aim for **one screen**. If it's bigger, draw the top level and offer to expand one step as its
own diagram in the same file.

## Layout rules

1. `flowchart TD` — the main path runs top to bottom, branches peel off to the side.
2. **Number every node in its display text** (`[1]`、`[2]`) and reuse those numbers in the
   步驟說明. Mermaid 不會自動編號，所以編號要自己寫進文字裡。
3. **A branch must terminate on its own** — at an end node or a back edge. A branch that
   rejoins the main path is a sign the main path was chosen wrong; re-pick it so the common
   case runs straight down.
4. Node text 一行寫不完就 `<br/>` 斷行，不要讓一個節點吃掉整張圖的寬度。

## Output

Write **one markdown file to the project root**, named `activity-<process>.md` with the process
in kebab-case (`activity-handle-payment-webhook.md`). If that file already exists, read it first
and update it rather than starting a new one. Then tell the user the path and give them the
值得注意的地方 bullets in the reply — those are the part they act on.

The file's structure:

1. An `#` title naming the process.
2. The diagram, in a ```mermaid fenced code block.
3. **步驟說明** — one line per numbered node, each ending with the `file.ts:42` reference you
   traced it from.
4. **值得注意的地方** — 2–5 bullets: the unhandled branch, the unbounded retry, the step that
   isn't idempotent, the dead path that can never be reached. This is the part the reader keeps.

## Notation that works

````markdown
# 處理付款 webhook

```mermaid
flowchart TD
    classDef sideEffect stroke-width:3px
    classDef bar fill:#333,stroke:#333,height:4px

    s([收到 webhook]) --> d1{"[1] signature 有效?"}
    d1 -->|否| n1["[2] 記 log 並丟棄"]:::sideEffect --> e401([回 401])
    d1 -->|是| n2["[3] 讀取 order"] --> d3{"[4] 找到 order?"}

    d3 -->|否| e404([回 404])
    d3 -->|是| d4{"[5] status 是什麼?"}

    d4 -->|"paid"| edup([回 200，重複請求直接略過])
    d4 -->|"pending"| n5["[6] 呼叫 payment provider"]:::sideEffect

    n5 --> d6{"[7] 付款成功?"}
    d6 -->|否| d7{"[8] attempts 小於 3?"}
    d7 -->|"是，上限 3 次"| n5
    d7 -->|否| n8["[9] 標記 failed"]:::sideEffect --> e500([回 500])

    d6 -->|是| fork([" "]):::bar
    fork --> n9["[10] orders.status = 'paid'"]:::sideEffect --> join([" "]):::bar
    fork --> n10["[11] 送出 receipt email"]:::sideEffect --> join
    join --> e200([回 200])
```
````

- `([ ... ])` 起點與終點（每個真實出口各一個）、`[ ... ]` 動作、`{ ... }` 決策。
- `:::sideEffect` 標有 side effect 的節點（寫 DB、送訊息、扣款），用 `classDef` 加粗邊框。
- `-->|條件|` 一定要標分支的值；回邊就是指回上游節點的一條邊，上界寫在 label 上。
- 條件裡不要寫 `<` `>`，Mermaid 會當成 HTML 吃掉。改用「小於」「大於」，或把條件翻面
  （`attempts 已達 3 次?`）。
- 真正並行用一個扁節點展開、另一個扁節點收合；回邊不要跨進 fork/join 區塊——要重試就把重試
  放在 fork 之前，否則 join 會等一個永遠不會再來的分支。
- 跨系統時一個系統一個 `subgraph Server["Server"]` 當泳道。
