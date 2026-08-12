---
description: Explain a flow as a Mermaid sequence diagram, grounded in the real code
argument-hint: <要畫的流程，可留空>
allowed-tools: Read, Grep, Glob, Write
---

# Explain in a sequence diagram

Explain a flow as a **Mermaid `sequenceDiagram`** — who talks to whom, in what order, over time.

The flow the user named, if they typed one:

$ARGUMENTS

If that is empty, use whatever was just being discussed or worked on in this conversation. If
even that is ambiguous, ask **one** question naming the 2–3 candidate flows you found, then draw.

**Language:** 敘述用**繁體中文**，技術名詞留英文（request, webhook, retry, transaction）。
Participant 名稱用程式碼裡真實的名字（class / module / service / endpoint），不要翻譯。

## Read the code first

A sequence diagram is only worth drawing if it is true. Before drawing, trace the flow in the
actual source with `Grep` / `Glob` / `Read` — follow the calls from the entry point to the end.

- Every participant must be a **real** thing in the code — a module, service, table, queue,
  external API. Never invent a tidy-looking layer that doesn't exist.
- Every arrow must be a **real** call you found. If you believe a step exists but couldn't
  locate it, draw it and add a `Note` saying it's unverified — do not silently guess.
- If the code contradicts what the user described, draw what the code does and say so.

## What the diagram must show

- **The entry point** — what starts this flow (user action, cron, webhook, message).
- **The happy path**, in call order.
- **The branches that matter** — `alt` / `else` for meaningfully different outcomes (auth
  failure, cache hit/miss, validation reject). Skip cosmetic branches.
- **Loops and fan-out** — `loop` for retries and per-item iteration, `par` for genuinely
  concurrent work.
- **Sync vs async** — solid `->>` for a call awaiting a reply, `-)` for fire-and-forget
  (enqueue, publish, background job). This distinction is usually the most useful thing on
  the whole diagram; get it right.
- **Where state is written** — the DB / queue / external write, and whether it's transactional.

Aim for **one screen**. If the flow is too big, draw the top-level diagram and offer to expand
one participant's internals as a second diagram — don't cram it into one.

## Output

1. The Mermaid block.
2. A short **步驟說明** list — one line per numbered step (that's what `autonumber` is for),
   each ending with the `file.ts:42` reference you traced it from.
3. **值得注意的地方** — 2–5 bullets: the surprising ordering, the missing error path, the
   retry that isn't idempotent, the call that blocks. This is the part the reader keeps.

Write to a file only if the user names a path. Otherwise output in the conversation.

## Syntax that works

```mermaid
sequenceDiagram
    autonumber
    actor User as 使用者
    participant Web as WebController
    participant Svc as OrderService
    participant DB as Postgres
    participant MQ as JobQueue
    participant Pay as StripeAPI

    User->>Web: POST /orders
    Web->>Svc: create_order(params)
    Svc->>DB: BEGIN + INSERT orders
    Note over Svc,DB: 同一個 transaction

    Svc->>Pay: charge(amount)
    alt 付款失敗
        Pay-->>Svc: card_declined
        Svc->>DB: ROLLBACK
        Svc-->>Web: {:error, :declined}
        Web-->>User: 422
    else 付款成功
        Pay-->>Svc: charge_id
        Svc->>DB: COMMIT
        Svc-)MQ: enqueue SendReceipt
        Note right of MQ: 非同步，不等回應
        Svc-->>Web: {:ok, order}
        Web-->>User: 201
    end
```

- `->>` 有回應的呼叫、`-->>` 回傳、`-)` 非同步不等回應。
- `actor` 給人、`participant` 給系統。用 `as` 給短別名，圖才不會被長名字撐開。
- Wrap a label in quotes when it contains `(` `)` `:` `,` — `participant A as "load(id)"`.
- `activate` / `deactivate` 只在需要強調某個 participant 一直持有連線時才用；平常省略。
