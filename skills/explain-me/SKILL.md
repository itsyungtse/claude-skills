---
name: explain-me
description: Explain the selected content three times over — to a kid, a teenager, then a professional engineer
argument-hint: <要解釋的東西，可留空>
allowed-tools: Read, Grep, Glob, Write
---

# Explain me

Explain one thing three times, each pass deeper than the last. It is the same reader throughout:
round one gives them an intuition, round two swaps it for a correct model, round three hands them
the detail they need to actually work with it.

The thing to explain, if the user typed one:

$ARGUMENTS

If that is empty, use whatever the user has selected in their editor; failing that, whatever was
just being discussed or worked on in this conversation. If even that is ambiguous, ask **one**
question naming the 2–3 candidates you found, then start explaining.

## Read the code first

If the subject lives in this repo, use `Grep` / `Glob` / `Read` to find out what it actually does
before writing a word. All three rounds describe one real piece of code — not three stories about
it. Round three should be able to point at `file.ts:42`.

Where you are unsure, say "I did not verify this". Never invent behaviour to keep an analogy tidy.

## Is this the right skill?

This skill answers "what is this, and why does it exist" for a reader starting from zero. If the
question is really about **shape** — who calls whom, what happens first — a diagram beats three
rounds of prose: use `/explain-in-sequence-diagram` for a flow across services or processes, and
`/explain-in-activity-diagram` for branches and loops inside one process. They combine, too: if
round three needs to establish an ordering, just draw one there.

## Language

**Always write in Traditional Chinese.** Keep technical terms in English (cache, race condition,
transaction, closure) rather than forcing a translation. Round one may introduce a term in plain
Chinese, but attach the English word in parentheses once, so the reader recognises it later.

## The three rounds

### Round one — for a primary-school kid

- Analogies drawn only from things you can see in daily life. No code at all.
- One idea at a time: **what it does**, and **why anyone needs it**.
- 3–5 sentences. Short ones. No "in other words" padding.
- Pick an analogy that survives round two — you are about to build on it, not retract it.

### Round two — for a high-school student

- Reuse round one's analogy, then say exactly **where it breaks**. That sentence is usually the
  most valuable one in the whole round.
- Bring in the real mechanism: what the data looks like, the order of the steps, who owns what.
- A short block of pseudo code, or one concrete input / output example, is welcome.
- One paragraph plus 3–5 bullets is enough.

### Round three — for a professional software engineer

**Write it in the voice of official documentation** — the well-written kind. Vue's docs are the
standard: use the library's or framework's own formal terminology, but keep the sentences plain,
unhedged and unshowy; one concept per paragraph; a minimal runnable example where it helps.

**Three to five paragraphs, one example.** This is the round that runs long. Every bullet below is
worth writing, but not every time — pick the two or three that actually bite for this subject and
drop the rest.

- **Use the documentation's vocabulary.** Call it whatever its own ecosystem calls it — a `ref` is
  a ref, not a "reactive variable"; `reactivity` / `hook` / `middleware` / `transaction` stay as
  they are. Define each in one sentence on first use, then use it freely without re-explaining.
- **Give examples the way docs do.** A small block of code that really runs, one sentence of
  "write it like this" before it and one of "here is what happens" after. Keep it small enough to
  read in one go — never paste half a page of a real project's function.
- Go straight at the implementation: the real types, functions and file locations, with
  `path/file.ts:42`.
- Edge cases, failure modes, concurrency, performance characteristics, what it is coupled to —
  the "Caveats" / "Notes" sections of good docs are usually the most valuable part of this round.
- Why it is built this way: the trade-off that was made, and what breaks if you swap it out.
- This round is allowed — expected, even — to contradict the first two. Where it does, say which
  simplification is being retracted.

Do not let "like documentation" turn into long-winded boilerplate. Good docs are **short sentences,
concrete, and never assume the reader already knows the answer** — not a wall of API signatures.

## Output format

Three headings, in order:

```
## 一、小學生版
## 二、高中生版
## 三、工程師版
```

Close with a **one-sentence summary**: if the reader remembers only one sentence, what is it?

Keep the whole thing to a little over one screen — this is not a textbook. Write to a file only if
the user names a path. Otherwise output in the conversation.
