---
description: Explain a process as a Mermaid activity diagram (flowchart) — steps, decisions, branches, loops
argument-hint: <要畫的流程或函式，可留空>
allowed-tools: Read, Grep, Glob, Write
---

# Explain in an activity diagram

Explain a process as an **activity diagram** — the steps, the decisions, and every path through
them. Mermaid has no dedicated activity-diagram type, so use **`flowchart TD`**: rectangles for
actions, diamonds for decisions, stadium shapes for start/end, `subgraph` as swimlanes when more
than one actor is involved. That is the standard mapping — don't go looking for UML syntax.

The process the user named, if they typed one:

$ARGUMENTS

If that is empty, use whatever was just being discussed or worked on in this conversation. If
even that is ambiguous, ask **one** question naming the 2–3 candidate processes you found, then
draw.

**Language:** 節點文字與敘述用**繁體中文**，技術名詞留英文（validate, retry, timeout, rollback）。
State names, statuses and flags keep the exact spelling from the code (`pending`, `is_locked`).

## Sequence diagram or activity diagram?

This command is for **control flow inside one process** — the branches and loops. If the
interesting part is *who calls whom across components over time*, that's `/explain-in-sequence-diagram`
instead; say so and switch rather than forcing the wrong shape.

## Read the code first

Trace the real thing with `Grep` / `Glob` / `Read` before drawing. Every decision diamond must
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
- **Loops** — retries, per-item iteration, polling. Label the exit condition on the edge that
  leaves the loop, and say what bounds it (max attempts, timeout). An unbounded loop is a
  finding, not a detail.
- **Parallel work** — a fork/join bar when steps genuinely run concurrently.
- **Side effects** — mark the nodes that write to a DB, send a message, or charge money. A step
  that isn't safe to re-run is worth calling out on the diagram.
- **Swimlanes** — a `subgraph` per actor/system when the process crosses more than one.

Aim for **one screen**. If it's bigger, draw the top level and offer to expand one step as its
own diagram.

## Output

1. The Mermaid block.
2. **步驟說明** — one line per node, each ending with the `file.ts:42` reference you traced it from.
3. **值得注意的地方** — 2–5 bullets: the unhandled branch, the unbounded retry, the step that
   isn't idempotent, the dead path that can never be reached. This is the part the reader keeps.

Write to a file only if the user names a path. Otherwise output in the conversation.

## Syntax that works

```mermaid
flowchart TD
    Start([收到 webhook]) --> Verify{signature 有效?}
    Verify -- 否 --> Reject[記 log 並丟棄]:::sideEffect
    Reject --> EndBad([回 401])

    Verify -- 是 --> Load[讀取 order]
    Load --> Found{找到 order?}
    Found -- 否 --> EndMissing([回 404])

    Found -- 是 --> Status{status 是什麼?}
    Status -- paid --> EndDup([回 200，直接略過])
    Status -- pending --> Fork[ ]

    Fork --> Charge[呼叫 payment provider]:::sideEffect
    Fork --> Audit[寫 audit log]:::sideEffect
    Charge --> Join[ ]
    Audit --> Join

    Join --> Ok{付款成功?}
    Ok -- 否 --> Retry{重試次數 < 3?}
    Retry -- 是 --> Charge
    Retry -- 否 --> Fail[標記 failed]:::sideEffect
    Fail --> EndFail([回 500])

    Ok -- 是 --> Done[標記 paid]:::sideEffect
    Done --> EndOk([回 200])

    classDef sideEffect stroke-width:2px,stroke-dasharray:0,fill:#fff3cd,color:#000
```

- `([...])` 起點/終點、`[...]` 動作、`{...}` 決策、`[( )]` 資料儲存。
- Fork/join：用 `Fork[ ]` 這種空 label 的節點當同步棒。
- Wrap a label in quotes when it contains `(` `)` `:` `,` `#` — `A["charge(amount)"]`.
- Swimlanes:

```mermaid
flowchart TD
    subgraph Client
        A[送出表單]
    end
    subgraph Server
        B{validate 通過?} --> C[寫入 DB]
    end
    A --> B
```

- `classDef` 標出有 side effect 的節點；顏色寫死時同時給 `fill` 和 `color`，深色模式才不會看不見。
