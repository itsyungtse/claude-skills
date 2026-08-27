---
name: explain-in-sequence-diagram
description: Explain a flow as a Mermaid sequence diagram, written to a markdown file in the project root
argument-hint: <要畫的流程，可留空>
allowed-tools: Read, Grep, Glob, Write
---

# Explain in a sequence diagram

Explain a flow as a **Mermaid sequence diagram** — who talks to whom, in what order, over time.

The output is a **markdown file written to the project root**, not a reply in the terminal. The
reader opens it in an editor or on GitHub, where the ```mermaid fence renders as a real diagram.

The flow the user named, if they typed one:

$ARGUMENTS

If that is empty, use whatever the user has selected in their editor; failing that, whatever was
just being discussed or worked on in this conversation. If even that is ambiguous, ask **one**
question naming the 2–3 candidate flows you found, then draw.

## Sequence diagram or activity diagram?

This skill is for **who calls whom across components over time**. If the interesting part is
the branches and loops *inside one process*, that's `/explain-in-activity-diagram` instead; say
so and switch rather than forcing the wrong shape.

## Language

敘述用**繁體中文**，技術名詞留英文（request, webhook, retry, transaction）。
Participant 名稱用程式碼裡真實的名字（class / module / service / endpoint），不要翻譯。

Mermaid 會自己排版，中文不會把圖推歪，所以 message 的 label 可以中英文混寫——
用實際的呼叫（`create_order()`、`POST /orders`、`{:error, :out_of_stock}`）當主體，
需要補一句話再用中文。`alt` / `loop` / `note` 的條件用中文寫，讀起來最清楚。

### Mermaid 語法上會咬人的地方

- Message 只吃**第一個冒號**當分隔，後面都是文字，所以 `A->>B: GET /x: retry` 沒問題。
- 分號會被當成語句結尾，label 裡不要用；要斷行用 `<br/>`。
- Participant 顯示名有空白或符號時用 `participant Svc as "Order Service"`。
- 保險起見，label 裡避開 `#`（entity 前綴）跟裸的引號。

## Read the code first

A sequence diagram is only worth drawing if it is true. Before drawing, trace the flow in the
actual source with `Grep` / `Glob` / `Read` — follow the calls from the entry point to the end.

- Every participant must be a **real** thing in the code — a module, service, table, queue,
  external API. Never invent a tidy-looking layer that doesn't exist.
- Every arrow must be a **real** call you found. If you believe a step exists but couldn't
  locate it, draw it and add a `Note over` line saying `未驗證` — do not silently guess.
- If the code contradicts what the user described, draw what the code does and say so.

## What the diagram must show

- **The entry point** — what starts this flow (user action, cron, webhook, message).
- **The happy path**, in call order.
- **The branches that matter** — `alt` / `else` for meaningfully different outcomes (auth
  failure, cache hit/miss, validation reject). Skip cosmetic branches.
- **Loops and fan-out** — `loop` for retries and per-item iteration, `par` for genuinely
  concurrent work.
- **Sync vs async** — `->>` for a call awaiting a reply, `-->>` for its return, `-)` for
  fire-and-forget (enqueue, publish, background job). This distinction is usually the most
  useful thing on the whole diagram; get it right.
- **Where state is written** — the DB / queue / external write, and whether it's transactional.

Aim for **one screen**. Keep it to **5 participants or fewer**; more than that means the flow is
too big — draw the top-level diagram and offer to expand one participant's internals as a
second diagram in the same file.

## Output

Write **one markdown file to the project root**, named `sequence-<flow>.md` with the flow in
kebab-case (`sequence-create-order.md`). If that file already exists, read it first and update
it rather than starting a new one. Then tell the user the path and give them the 值得注意的地方
bullets in the reply — those are the part they act on.

The file's structure:

1. An `#` title naming the flow.
2. The diagram, in a ```mermaid fenced code block.
3. **步驟說明** — one line per arrow, numbered in order, each ending with the `file.ts:42`
   reference you traced it from. Expand any abbreviated participant name here.
4. **值得注意的地方** — 2–5 bullets: the surprising ordering, the missing error path, the
   retry that isn't idempotent, the call that blocks. This is the part the reader keeps.

## Notation that works

````markdown
# 建立訂單

```mermaid
sequenceDiagram
    autonumber
    actor User
    participant WebCtrl
    participant OrderSvc
    participant Postgres
    participant JobQueue

    User->>WebCtrl: POST /orders
    WebCtrl->>OrderSvc: create_order()
    OrderSvc->>Postgres: BEGIN, INSERT

    alt 庫存不足
        Postgres-->>OrderSvc: out_of_stock
        OrderSvc->>Postgres: ROLLBACK
        OrderSvc-->>WebCtrl: {:error, :out_of_stock}
        WebCtrl-->>User: 422
    else 建單成功
        Postgres-->>OrderSvc: order_id
        OrderSvc->>Postgres: COMMIT
        OrderSvc-)JobQueue: enqueue SendReceipt
        OrderSvc-->>WebCtrl: {:ok, order}
        WebCtrl-->>User: 201
    end
```
````

- `->>` 呼叫並等回應、`-->>` 回傳、`-)` 非同步送出不等回應。
- `alt` / `else` / `end` 包住分支；`loop 最多 3 次` / `par` / `end` 同一個寫法。
- `Note over OrderSvc,Postgres: 同一個 transaction` 標註跨 participant 的事實。
- `autonumber` 讓圖上的編號對得起下面的步驟說明，一定要開。
- 人用 `actor`，其餘（service、DB、queue、外部 API）用 `participant`。
