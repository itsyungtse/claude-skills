# claude-skills

Personal Claude Code skills, one per directory: `skills/<name>/SKILL.md`. The layout follows
the [`npx skills`](https://github.com/vercel-labs/skills) spec.

| skill | what it does |
| --- | --- |
| `/new-task` | opens a worktree, implements the task you typed, opens a draft PR |
| `/open-draft-pr` | commits, pushes, and opens a draft PR for work already finished on the current branch |
| `/open-gh-issue` | opens a GitHub issue kept deliberately short — title within 15 字, visible body within 30 字, everything else folded into `<details>` |
| `/wrap-up-feature` | summarises the branch's architecture, data flow and business decisions; after you reply ok, merges it into `main`, bumps the version and pushes |
| `/tpm` | talks a feature through and writes a spec, stopping before any code |
| `/facts` | briefs you on the critical facts and implications of an effort, before or after it is built |
| `/bro` | restates the last message in plain language, no jargon |
| `/explain-in-sequence-diagram` | traces a flow in the real code and writes it to the project root as a Mermaid sequence diagram |
| `/explain-in-activity-diagram` | traces a process in the real code and writes it to the project root as a Mermaid activity diagram |

## The skill format

Everything here is a skill: `skills/<name>/SKILL.md`, invoked as `/<name>`. Claude Code merged
custom commands into skills, so all of these used to be `commands/*.md` files. Same invocation,
but a skill gets a directory of its own for supporting files, and frontmatter that decides who is
allowed to start it.

The conventions this repo follows:

| field | where it is used |
| --- | --- |
| `name`, `description` | every skill. `description` is the only thing Claude sees until the skill is invoked, so it says what the skill does *and* when it applies |
| `argument-hint` | the skills that take an argument — shown while you autocomplete `/name` |
| `allowed-tools` | the read-only ones (`/tpm`, the two `explain-*`) — Read/Grep/Glob without a permission prompt |
| `disable-model-invocation: true` | `/new-task`, `/open-gh-issue`, `/wrap-up-feature` — they push branches, open PRs, file issues, push `main`. A person starts those, not Claude deciding the moment looks right |

`/open-draft-pr` is deliberately left model-invocable: `/new-task` calls it through the Skill
tool, and `disable-model-invocation` would hide it from exactly that caller.

`/facts` and `/bro` started as skills in
[backnotprop/bro](https://github.com/backnotprop/bro), became commands here, and are now skills
again.

## Install

Prerequisites (skip anything already installed):

```bash
npm install -g @anthropic-ai/claude-code
brew install gh && gh auth login
```

Then:

```bash
npx skills add itsyungtse/claude-skills                   # pick from the list
npx skills add itsyungtse/claude-skills --skill tpm       # just one
```

- **This repo is private.** `npx skills` clones it with your own git, so that git needs read
  access to the repo; without it the clone fails before anything is installed.
- **It installs copies.** Editing an installed skill does not touch this repo, and a later
  change here reaches a machine only when you run `npx skills add` again.

## Per-machine settings

`/new-task`, `/open-draft-pr` and `/open-gh-issue` read their repo, base branch, paths and
GitHub accounts from `~/.claude/claude-skills.json`. Nothing here hardcodes a machine. When the
file is missing, or lacks a value one of them needs, that skill asks you for it — offering
whatever it can detect as the default — and writes it back, keeping the values already there.
It is per-machine and stays out of git, since it holds one person's paths and ids.

`gh` must be authenticated with access to the repo you configure.

### Project rules

The skills themselves are generic. Whatever is specific to one repo — how to prepare a
worktree, which build and test commands to run, commands that must never run, files that need
a follow-up change — lives in `project_rules` in the same file:

```json
{
  "repo": "owner/name",
  "project_rules": [
    "Run `npm ci` in a new worktree before anything else.",
    "Never run the full test suite; run only the test files you touched."
  ]
}
```

`project_rules` can also be the absolute path to a file that holds the rules (the repo's
`CLAUDE.md`, say), or `[]` for none. When it is missing, the skill asks once where you want the
rules kept. Where a project rule and a skill's generic step disagree, the project rule wins.
