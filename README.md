<div align="center">

```
        ╔═══════════════════════════════════════════════╗
        ║  0 1 0 1 1 0   W A K E   U P   0 1 1 0 1 0    ║
        ║                                               ║
        ║        T H E   T U T O R I A L   H A S   Y O U ║
        ║                                               ║
        ║  1 0 1 0 0 1   f o l l o w   t h e   ✳   1 0  ║
        ╚═══════════════════════════════════════════════╝
```

# `> GETTING_STARTED_WITH_CLAUDE`

**A complete beginner's guide to Anthropic's AI assistant.**
*No prior experience with AI — or computers — assumed.*

![status](https://img.shields.io/badge/status-operational-00FF41?style=flat-square&labelColor=0D0208)
![docs](https://img.shields.io/badge/pages-27-00FF41?style=flat-square&labelColor=0D0208)
![slides](https://img.shields.io/badge/slides-25-00FF41?style=flat-square&labelColor=0D0208)
![prompts](https://img.shields.io/badge/prompts-15-00FF41?style=flat-square&labelColor=0D0208)
![claude](https://img.shields.io/badge/✳_built_for-Claude-CC785C?style=flat-square&labelColor=0D0208)

</div>

---

## `> whoami`

You have been using computers for years and something changed. Everyone around you is talking about AI as though the instructions came pre-installed. They did not.

This repository is the missing manual.

It teaches one thing properly: **how to actually use Claude** — not the theory of large language models, not what AI might do to society, but which button opens the file picker and why your prompt returned something useless.

```diff
+ For people who have never used an AI tool before.
+ Every term defined the first time it appears.
+ Every fact checked against official documentation, not memory.
- Not a course on how AI works internally.
- Not a guide to prompt engineering as a profession.
```

---

## `> ls -la`

```console
.
├── claude-tutorial.docx          # The guide. 27 pages, 16 sections.
├── claude-tutorial-deck.pptx     # 25 slides, ~22 min narration in speaker notes.
│
├── prompt-template.md            # The universal fill-in-the-blanks prompt.
├── prompt-library.md             # All 15 task prompts in one document.
│
└── prompts/                      # The same 15, one per file.
    ├── 00-index.md               #   <- start here if you're browsing
    ├── 01-research.md
    ├── 02-excel-spreadsheets.md
    ├── ...
    └── 15-cowork-handoff.md
```

---

## `> cat curriculum.txt`

Four parts, each building on the last.

### `PART_01` — Fundamentals

| | Signal |
|---|---|
| **What Claude is** | Accounts, plans, and what each tier actually unlocks. |
| **Writing a prompt** | The single skill everything else depends on. |
| **The basics** | Chats, models, file uploads, and Projects. |

### `PART_02` — Claude.ai Features

| | Signal |
|---|---|
| **Artifacts** | Content that opens in its own panel and updates in place. |
| **Connectors** | Authenticated links to Drive, Gmail, Slack, GitHub and more. |
| **Skills** | Teaching Claude to do a recurring task your way. |
| **Memory** | What Claude carries between conversations — and what it doesn't. |
| **Search & Research** | Getting past the training cutoff. |

### `PART_03` — Agentic Tools

> The point where Claude stops replying and starts *doing*.

| | Signal |
|---|---|
| **Claude Code** | Reads your codebase, edits files, runs commands. |
| **Cowork** | Hand over a goal, close the laptop, come back to finished work. |
| **Claude in Chrome** | Reads and acts on webpages. **Read the safety section.** |
| **Microsoft 365** | A sidebar inside Word, Excel, PowerPoint, Outlook. |
| **Claude Tag** | A shared teammate in your team's Slack. |

### `PART_04` — Putting It Together

| | Signal |
|---|---|
| **Goal walkthroughs** | Start from the outcome, work backwards to the tool. |
| **Troubleshooting** | Five real failure symptoms and how to diagnose them. |
| **Glossary** | Every term, one place. |

---

## `> ./start.sh`

There are two ways in. Choose one.

```diff
+ THE FAST WAY
+   Open claude-tutorial.docx and read the Quick Start page.
+   Five steps. Ten minutes. You'll have made Claude do something real.
+   Come back for the rest once it stops feeling abstract.
```

```diff
- THE THOROUGH WAY
-   Read the guide front to back, section by section.
-   Slower, but you'll understand *why* each feature exists,
-   not just which button it lives behind.
```

Either is fine. Reading for an hour before opening Claude is not — that is the single most common beginner mistake, and the guide says so on page three.

---

## `> man prompts`

The `prompts/` directory is the practical half of this repository.

Fifteen fill-in-the-blank prompts for the tasks people actually do — research, spreadsheets, documents, decks, Slack, email, meeting notes, summarising, rewriting, learning, feedback, decisions, planning, job applications, and delegating to Cowork.

Each one asks *different* questions, because each task fails differently:

```diff
+ The PowerPoint prompt asks whether the deck is presented or read.
+ The Excel prompt asks whether formulas must stay live.
+ The feedback prompt tells Claude not to rewrite your work for you.
```

Every prompt ends with an **Instructions for Claude** block. It looks like boilerplate. It is the part that converts a silent guess into a question, and it is the part most people delete.

Leave it in.

---

## `> tail -f status.log`

```console
[DONE]     Written guide ............... 27 pages, 16 sections
[DONE]     Slide deck .................. 25 slides + narration
[DONE]     Prompt template ............. universal version
[DONE]     Prompt library .............. 15 task-specific prompts
[DONE]     Individual prompt files ..... 15 + index
[PENDING]  Per-section diagrams
[PENDING]  Single-page overview map
```

---

## `> WARNING`

> **Anthropic ships fast. This guide will drift.**
>
> Every fact here was verified against `docs.claude.com` and `support.claude.com` in **August 2026**. Button names move, plans change, features launch.
>
> If something in this repository disagrees with the official documentation, **the documentation is right and this is stale.** Trust the source, then open an issue.

---

## `> notes`

**On accuracy.** No claim in the guide was written from memory. Where documentation was ambiguous or silent, the guide says so rather than guessing.

**On the deck.** Narration lives in the PowerPoint speaker notes, written to be *spoken* rather than read — contractions, spelled-out URLs, natural transitions. PowerPoint's *Record Slide Show → Export to Video* will read it directly.

**On what's missing.** There are no screenshots of the actual Claude interface. Every instruction is text. That's a real gap, and the pending diagrams will only partly close it.

---

<div align="center">

```
   the code is green.
   the ✳ is not.
```

*Built with — and about — Claude.*
*Guide content © its author. Claude and Anthropic are trademarks of Anthropic PBC.*

</div>
