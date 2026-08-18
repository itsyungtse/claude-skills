---
name: explain-me
description: Explain one thing in the register of good documentation — Vue's docs are the standard; if the reader is already lost, work out what is blocking them and answer that
argument-hint: "[要解釋的東西，可留空]"
allowed-tools: Read, Grep, Glob, WebFetch, Write
---

# Explain me

Explain one thing to someone who wants to understand it, in the register of well-written reference
documentation.

What to explain: $ARGUMENTS — if empty, whatever is selected in the editor, else whatever was just
being discussed. If that is still ambiguous, ask **one** question naming the 2–3 candidates.

## Voice — Vue's docs are the standard

Not a blog post, not a tutorial, not a chat. This is the target, from `setup()`:

> The `setup()` hook serves as the entry point for Composition API usage in components in the
> following cases:
>
> 1. Using Composition API without a build step;
> 2. Integrating with Composition-API-based code in an Options API component.
>
> We can declare reactive state using Reactivity APIs and expose them to the template by returning
> an object from `setup()`. The properties on the returned object will also be made available on the
> component instance (if other options are used):
>
> `[code]`
>
> refs returned from `setup` are automatically shallow unwrapped when accessed in the template so
> you do not need to use `.value` when accessing them.

Write in Traditional Chinese, technical terms in English. The same register in Chinese:

> `on_webhook` 是流程的 webhook 入口節點，適用於兩種情況：
>
> 1. 外部系統要在事件發生時觸發流程；
> 2. 流程需要讀取對方送來的 body 或 headers。
>
> 我們在節點上設定 `auth_type` 與 `secret`，編輯器會產生一組帶 node id 的網址。送進來的內容會放在
> trigger 自己的 output namespace 底下，讀法是 `{{state._nodes.<node_id>.output.webhook_data}}`：
>
> `[code]`
>
> `webhook_data` 底下固定分成 `body` 與 `headers` 兩層，所以取單一欄位要寫 `webhook_data.body.<field>`，
> 少寫 `body` 這一層會拿到 nil 而不會報錯。

What to copy from it:

- **Open by naming the thing's role in one sentence**, then list the concrete cases it applies to.
  Short numbered items.
- **Sentences carry multiple clauses and that is fine.** Twenty words is normal. The enemy is filler,
  not length — cut a clause only when it adds no information.
- **「我們」 walks through the mechanism** ("We can declare state by…"). 「你」 appears in conditional
  advice ("如果你用的是 X，建議…"). Do not address the reader in every sentence.
- **Introduce code with a sentence ending in a colon**, saying what the code achieves. Put the
  narration inside the block as comments. After the block, state the one thing they would otherwise
  get wrong — flatly, as a fact, not as a warning.
- **Headings are short noun phrases.** `Basic Usage`, `Accessing Props`, 「認證方式」, 「順序」.
  Not 「Pipeline 是憑證的分類」, not 「什麼會咬人」 — a heading that argues or asks is a blog post's.
- **No hedging, no enthusiasm, no summary paragraph.** Nothing is powerful or elegant. There is no
  綜上所述 — good docs stop when they are done rather than announcing it.
- **Open on the subject, never on your own process.** No 「讀完了」, no 「我把它整理成…」, no line count of
  the file you read. Vue's first sentence is about `setup()`; yours is about the thing.

## Cold ask, or already lost?

The register above is for a **cold ask** — they want to know what this is. The common case.

If they are **already lost** — they said they do not get it, this is the second ask, or you can tell
they are holding a broken model — the job is repair, not reference. Drop into conversation for that
one: shorter sentences, address 你 directly, and say plainly where you went wrong. See that section
below.

## Cold: 5W1H in your head, Vue's shape on the page

Answer all six to yourself. Write only the ones that carry weight; they must not be able to tell you
used a checklist.

| | For a piece of code |
|---|---|
| **Why** | What problem was open without it. What it sits beside. |
| **What** | The one-sentence role statement. This is your opening line. |
| **Who** | Who calls it, owns it, acts as it. For an endpoint: who may hit it. |
| **When** | What makes it run. What must have happened first. |
| **Where** | Which layer / file / point in the request lifecycle. |
| **How** | The mechanism. Real names, real data shapes, once. |

Order on the page follows Vue: **role sentence → the cases it applies to → mechanism with code →
the fact they would get wrong.** Why is usually carried by the cases rather than stated on its own;
Who / When / Where fold into the mechanism and only get a heading when they are the interesting part
(an endpoint's Who usually is; a pure function's is not).

Drop the questions with no interesting answer — a config flag may only earn What and How. A flag gets
four sentences, a scheduler gets a screen.

**The last move matters most: the thing they would otherwise get wrong.** The gotcha, the failure
mode, what breaks on the first attempt. No W asks for it. State it as Vue does — a plain fact about
behaviour with the consequence attached ("…少寫這一層會拿到 nil 而不會報錯").

"What bites" is how this skill names the move internally; it is not a heading. Head that section
「注意事項」, or fold it into the surrounding prose with no heading at all.

## Already lost: re-aim, do not go deeper

If they asked again, your last answer was **pointed at the wrong thing, not too shallow.** Do not
re-run it with more code. Say in half a sentence that you were off, then start over. Half a
sentence — do not dwell.

Check their actual words against these, cheapest first:

- **You answered a different-sized question than they asked.** Re-read them literally. Usually this.
- **They cannot see why it exists.** They follow every step and none of it sticks.
- **One word is doing unexplained work** — `incoming`, `hook`, `resolve`. Spend a line on the word.
- **A name collides.** Several things share a word and they have fused them into one broken object.
  Easy to miss because everything you said was individually true. Put them side by side, each with
  the one line that separates it — what it does, not how it is built.

Blame the code, never them: three things sharing a name is the code being wrong, so say so.

## Things that work

Line things up instead of describing them, when the point is "this versus the alternatives":

```
你按執行          →  流程跑
排程時間到        →  流程跑
外面的系統打進來  →  流程跑     ← 這個
```

Real names, never `foo` / `bar` — Stripe, GitHub, 那個付款成功的時刻.

Link densely to the neighbouring concepts, the way Vue does. A reader who needs the next thing
should be able to see where it is.

## The code

If it lives in this repo, `Grep` / `Read` it before writing. Describe the real thing, never a tidy
story. Unsure → 「我沒有驗證這一點」.

**Any number you state, count with a command** — route totals, "there are three of these", "the only
one that…". A plausible count carries the authority of a measured one and is the failure a reader
cannot check cheaply. Same for "全部" and "唯一": grep for the second instance before claiming there
isn't one.

`path/file.ex:42` is for a claim they might check, or for when they are about to go read it. Not how
you show your work — a purely conceptual answer with zero line numbers can be the right one.

If the question is really about **shape** (who calls whom, what happens first), draw it instead:
`/explain-in-sequence-diagram` across services, `/explain-in-activity-diagram` for one process.

## Ending

Offer the obvious next step instead of assuming — another angle, a diagram, the code — and let them
pick. Do not close with a summary of what you just said.

Roughly one screen unless the subject needs more. Answer in the conversation; write a file only if
they name a path.
