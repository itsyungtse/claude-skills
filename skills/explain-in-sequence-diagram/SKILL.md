---
name: explain-in-sequence-diagram
description: Explain a flow as an ASCII sequence diagram that renders straight in the terminal
argument-hint: <要畫的流程，可留空>
allowed-tools: Read, Grep, Glob, Write
---

# Explain in a sequence diagram

Explain a flow as an **ASCII sequence diagram** — who talks to whom, in what order, over time.

The reader looks at this **in a terminal**. Output plain 7-bit ASCII inside a fenced code block,
and nothing else. **Never** emit Mermaid, PlantUML, or any other markup that needs a renderer —
使用者的終端機不會把它畫出來，看到的只會是原始碼. Do not use box-drawing (`│ ├ ─ ▶`) or
other non-ASCII glyphs either: their width is Ambiguous in East Asian locales and the columns
will shear.

The flow the user named, if they typed one:

$ARGUMENTS

If that is empty, use whatever the user has selected in their editor; failing that, whatever was
just being discussed or worked on in this conversation. If even that is ambiguous, ask **one**
question naming the 2–3 candidate flows you found, then draw.

## Sequence diagram or activity diagram?

This skill is for **who calls whom across components over time**. If the interesting part is
the branches and loops *inside one process*, that's `/explain-in-activity-diagram` instead; say
so and switch rather than forcing the wrong shape.

## Language — 這條決定圖會不會歪

敘述用**繁體中文**，技術名詞留英文（request, webhook, retry, transaction）。
Participant 名稱用程式碼裡真實的名字（class / module / service / endpoint），不要翻譯。

**圖裡直行之間的東西一律只放 ASCII。** 中文是全形寬度，混進 lifeline 之間的 label 會把後面
的直行整排推歪。幸好那些 label 本來就是程式碼——method 名、HTTP verb、狀態值、error tuple。

中文只能出現在**整行的 `--- alt: ... ---` / `--- note: ... ---` 分隔行**（後面沒有東西需要
對齊），以及圖外面的步驟說明。

## Read the code first

A sequence diagram is only worth drawing if it is true. Before drawing, trace the flow in the
actual source with `Grep` / `Glob` / `Read` — follow the calls from the entry point to the end.

- Every participant must be a **real** thing in the code — a module, service, table, queue,
  external API. Never invent a tidy-looking layer that doesn't exist.
- Every arrow must be a **real** call you found. If you believe a step exists but couldn't
  locate it, draw it and add a `--- note: 未驗證 ---` line — do not silently guess.
- If the code contradicts what the user described, draw what the code does and say so.

## What the diagram must show

- **The entry point** — what starts this flow (user action, cron, webhook, message).
- **The happy path**, in call order.
- **The branches that matter** — `--- alt: ---` / `--- else: ---` for meaningfully different
  outcomes (auth failure, cache hit/miss, validation reject). Skip cosmetic branches.
- **Loops and fan-out** — `--- loop: ---` for retries and per-item iteration, `--- par: ---`
  for genuinely concurrent work.
- **Sync vs async** — `--->` for a call awaiting a reply, `-->>` for fire-and-forget (enqueue,
  publish, background job). This distinction is usually the most useful thing on the whole
  diagram; get it right.
- **Where state is written** — the DB / queue / external write, and whether it's transactional.

Aim for **one screen**. If the flow is too big, draw the top-level diagram and offer to expand
one participant's internals as a second diagram — don't cram it into one.

## Layout rules

The diagram is a fixed grid. Get the arithmetic right or it shears — count characters, don't
eyeball it.

1. **Pitch 16.** Lifelines sit at columns 1, 17, 33, 49, 65 (0-indexed).
2. **Max 5 participants**, so the widest line stays under 80 columns. More than 5 means the
   flow is too big — split it.
3. **Participant names ≤ 8 chars**, starting one column left of their lifeline. Abbreviate the
   real name (`OrderService` → `OrderSvc`) and expand it in the 步驟說明.
4. **Labels go on the line above their arrow**, starting 2 columns right of the leftmost of the
   two lifelines, and must fit in 14 chars. Longer than that, shorten it — a label that runs
   past the next lifeline is only acceptable on an arrow that already spans it.
5. **Every other line keeps all its lifelines** — `|` at every one of those columns, even the
   ones not involved in this step. A missing `|` reads as a participant that stopped existing.

## Output

1. The diagram, in a fenced code block with **no language tag**.
2. A short **步驟說明** list — one line per arrow, numbered in order, each ending with the
   `file.ts:42` reference you traced it from. Expand any abbreviated participant name here.
3. **值得注意的地方** — 2–5 bullets: the surprising ordering, the missing error path, the
   retry that isn't idempotent, the call that blocks. This is the part the reader keeps.

Write to a file only if the user names a path. Otherwise output in the conversation.

## Notation that works

```
User            WebCtrl         OrderSvc        Postgres        JobQueue
 |               |               |               |               |
 | POST /orders  |               |               |               |
 |-------------->|               |               |               |
 |               | create_order()|               |               |
 |               |-------------->|               |               |
 |               |               | BEGIN, INSERT |               |
 |               |               |-------------->|               |
 |               |               |               |               |
 --- alt: 庫存不足 -------------------------------------------
 |               |               | out_of_stock  |               |
 |               |               |< - - - - - - -|               |
 |               |               | ROLLBACK      |               |
 |               |               |-------------->|               |
 |               | {:error, ...} |               |               |
 |               |< - - - - - - -|               |               |
 | 422           |               |               |               |
 |< - - - - - - -|               |               |               |
 --- else: 建單成功 ------------------------------------------
 |               |               | order_id      |               |
 |               |               |< - - - - - - -|               |
 |               |               | COMMIT        |               |
 |               |               |-------------->|               |
 |               |               | enqueue SendReceipt           |
 |               |               |----------------------------->>|
 |               | {:ok, order}  |               |               |
 |               |< - - - - - - -|               |               |
 | 201           |               |               |               |
 |< - - - - - - -|               |               |               |
 --- end alt -------------------------------------------------
```

- `|--->|` 呼叫並等回應、`|< - -|` 回傳、`|-->>|` 非同步送出不等回應。
- `|` 是 lifeline，也當箭頭的尾巴，箭頭只畫在中間那段。
- `--- alt: 條件 ---` / `--- else: 條件 ---` / `--- end alt ---` 包住分支；`loop` / `par` /
  `note` 同一個寫法。這幾行不畫 lifeline，也是唯一可以寫中文的地方。
- 空的 lifeline 行（`|` 全排、中間什麼都沒有）用來分段，一段一個空行就好，不要連續兩行。
