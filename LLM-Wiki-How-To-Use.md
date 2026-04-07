# LLM Wiki — How to Use

Based on [Andrej Karpathy's LLM Wiki pattern](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f).
The idea: instead of asking an AI the same question from scratch every time, you build a persistent wiki that an LLM writes and maintains for you. Knowledge compounds — every source you add, every question you ask, makes the wiki richer.

---

## 1. Set up a new project

Copy `init-llm-wiki.ps1` to anywhere on your machine (or keep it in one place and call it by path).

Open a terminal in your project folder and run:

```powershell
.\init-llm-wiki.ps1
```

Or with explicit options:

```powershell
.\init-llm-wiki.ps1 -ProjectName "My Research" -Path "C:\Projects\research"
```

The script is **idempotent** — safe to re-run. It skips files that already exist.

### What gets created

```
your-project/
├── raw/                                    ← drop your source docs here
├── wiki/
│   ├── concepts/                           ← Explanation pages (Diataxis: understanding)
│   ├── reference/                          ← Reference stubs (Diataxis: facts)
│   ├── howto/                              ← How-to stubs (Diataxis: tasks)
│   ├── sources/                            ← Ingested source summaries
│   ├── index.md                            ← master catalogue of all wiki pages
│   └── log.md                              ← append-only record of all operations
├── CLAUDE.md                               ← schema for Claude Code
└── .github/
    ├── copilot-instructions.md             ← schema for GitHub Copilot
    └── prompts/
        ├── llmwiki-ingest.prompt.md        ← reusable ingest workflow
        ├── llmwiki-query.prompt.md         ← reusable query workflow
        ├── llmwiki-lint.prompt.md          ← reusable lint/health-check workflow
        └── llmwiki-explore.prompt.md       ← Diataxis-structured deep-dive
```

**`raw/`** is the only folder you write to. Everything in `wiki/` is written by the AI.

---

## 2. The four operations

### Ingest
You drop a source document into `raw/` and ask the AI to process it.
The AI reads it, writes a summary page, updates the index, updates related pages, and logs the operation.
A single source might touch 5–15 wiki pages as cross-references are maintained.

### Explore
You want to deeply understand a topic — even with no sources and an empty wiki.
The AI follows the **Diataxis framework**: it separates understanding (Explanation), task instructions (How-to), and technical facts (Reference) into distinct pages rather than collapsing everything into one.

A single `/llmwiki-explore` call produces three pages:
- `wiki/concepts/` — an Explanation page (conceptual, discursive, builds mental model)
- `wiki/reference/` — a Reference stub (terse facts, limits, choice values, quick lookup)
- `wiki/howto/` — one or more How-to stubs (task-oriented, imperative, goal-titled)

This is the operation to use when `raw/` is empty and you just have a question.

### Query
You ask a question against what the wiki already knows.
The AI reads `wiki/index.md` first to find relevant pages, then synthesises an answer with citations. Good answers can be filed back as new pages — so explorations compound too.

### Lint
Periodically ask the AI to health-check the wiki: find contradictions between pages, orphaned pages with no inbound links, stale claims superseded by new sources, concepts that are mentioned but don't have their own page yet. Results are written back into the wiki.

---

## 3. Using with Claude Code

Claude Code is the primary target for this pattern. `CLAUDE.md` in the project root is automatically loaded by Claude Code at the start of every session.

### Setup

1. [Install Claude Code](https://docs.anthropic.com/en/docs/claude-code) if you haven't already
2. Run `init-llm-wiki.ps1` in your project folder
3. Open a terminal in the project folder and run:
   ```
   claude
   ```
   Claude Code picks up `CLAUDE.md` automatically — no extra configuration needed.

### Ingest a source

Drop a file into `raw/`, then tell Claude:

```
Ingest raw/my-article.md into the wiki
```

Claude will:
- Read the source
- Write a summary page to `wiki/sources/`
- Update `wiki/index.md`
- Update any related entity or concept pages
- Append a dated entry to `wiki/log.md`

### Query the wiki

```
What does the wiki say about [topic]?
```

Claude reads the index first, drills into relevant pages, and synthesises an answer with citations. You can then say:

```
File that answer as a wiki page
```

### Explore a topic (starting from nothing)

This is the key operation when `raw/` is empty or you simply want to learn something new.
Just tell Claude what you want to understand:

```
I want to deeply understand Azure Functions
```

Or trigger the structured workflow explicitly:

```
/llmwiki-explore Azure Functions
```

Claude works through **8 steps** automatically, following the Diataxis framework:
1. Check if the wiki already covers this topic
2. Frame what problem it solves, who the audience is, and what scope to cover
3. Write an **Explanation page** to `wiki/concepts/` — conceptual, discursive, builds mental model
4. Write a **Reference stub** to `wiki/reference/` — terse facts, limits, choice values, quick-lookup table
5. Write **How-to stubs** to `wiki/howto/` — one file per task, titled as a goal ("How to configure X")
6. Give a concrete realistic example (enterprise/production context)
7. Suggest related topics and which Diataxis type each should be
8. Update `wiki/index.md` and `wiki/log.md`

You end up with three distinct pages instead of one — each optimised for a different reading purpose.

### Lint the wiki

```
Lint the wiki and check for contradictions and gaps
```

Claude will scan all pages, write a lint report to `wiki/`, and append to the log.

### Tips for Claude Code

- Claude Code has full filesystem access — it can touch many files in one pass without you managing file-by-file
- Keep sessions focused: ingest one source at a time and review what changed before moving on
- If Claude makes a mistake (wrong page name, wrong category), correct it and say "update CLAUDE.md to remember this" — corrections filed into the schema never repeat
- Use `git init` in the project folder for free version history on the wiki

---

## 4. Using with GitHub Copilot

GitHub Copilot reads `.github/copilot-instructions.md` automatically for repo-level context. The prompt files give you slash commands in Chat.

### Setup

1. Open the project folder in VS Code
2. Run `init-llm-wiki.ps1` in the folder (or the script will have already created the files)
3. Open **Copilot Chat** → switch to **Agent mode** (the dropdown in the chat input)

Copilot now has the wiki schema loaded from `.github/copilot-instructions.md`.

### Ingest a source

In Copilot Chat (Agent mode), use the slash command:

```
/llmwiki-ingest raw/my-article.md
```

Or type it naturally:

```
Ingest raw/my-article.md into the wiki
```

### Query the wiki

```
/llmwiki-query What does the wiki say about [topic]?
```

Or:

```
Using the wiki, what do we know about [topic]?
```

Copilot reads `wiki/index.md` first before answering — this is baked into the schema.

### Explore a topic (starting from nothing)

This is what to use when `raw/` is empty or you have a question and no sources.

```
/llmwiki-explore Azure Functions
```

The prompt file instructs Copilot to follow the **Diataxis framework** across 8 steps:
1. Check what the wiki already knows
2. Frame scope and audience
3. Write an **Explanation page** to `wiki/concepts/` — conceptual, builds mental model
4. Write a **Reference stub** to `wiki/reference/` — terse facts and quick-lookup values
5. Write **How-to stubs** to `wiki/howto/` — one per task, titled as a goal
6. Give a concrete realistic example
7. Suggest follow-on topics and their Diataxis type
8. Update `index.md` and `log.md`

You can also trigger it naturally:

```
I want to deeply understand Azure Functions — explore and file it to the wiki
```

### Lint the wiki

```
/llmwiki-lint
```

### Tips for Copilot

- Agent mode is required — Copilot needs file access to read and write wiki pages
- The `.prompt.md` files show up as `/` slash commands in the Copilot Chat input — click or type `/` to see them
- Copilot is more turn-by-turn than Claude Code; for large ingests you may need to prompt it through each step
- The `wiki/index.md` file is the key navigation aid — keep it open in a VS Code tab while you work

---

## 5. Page conventions (both tools)

All wiki pages use the same format. The `tags` field in frontmatter signals the Diataxis type.

**Frontmatter** (top of every page):
```yaml
---
title: "Page Title"
tags: [explanation]        # explanation | reference | howto | source | synthesis
updated: 2026-04-07
source_count: 0
---
```

**Naming**: `lowercase-kebab-case.md` — e.g. `azure-functions.md`, `how-to-configure-retry-policy.md`

**Cross-references**: `[[page-name]]` wikilinks — both Claude and Copilot recognise these, and Obsidian renders them as clickable links if you open the `wiki/` folder as a vault.

**The four Diataxis page types:**

| Tag | Folder | Purpose | Written like... |
|-----|--------|---------|----------------|
| `explanation` | `wiki/concepts/` | Build understanding. Why it exists, how to think about it. | Discursive prose |
| `reference` | `wiki/reference/` | Precise technical facts. Quick lookup. | Tables, lists, no prose |
| `howto` | `wiki/howto/` | Steps to complete one specific task. | Imperative verbs, numbered steps |
| `source` | `wiki/sources/` | Summary of an ingested raw document. | Summary + key takeaways |
| `synthesis` | `wiki/` | Answer filed back from a query. | Prose with citations |

**Categories in index.md**:
| Category | What goes here | Diataxis type | Created by |
|----------|----------------|---------------|------------|
| Sources | One page per raw document ingested | source | Ingest |
| Entities | People, organisations, products | reference | Ingest |
| Concepts | Explanation pages — understanding-oriented | explanation | Explore |
| Reference | Technical fact pages — lookup-oriented | reference | Explore |
| How-to Guides | Task pages — one task per file | howto | Explore |
| Syntheses | Answers and analyses filed from queries | synthesis | Query |
| Maintenance | Lint reports | — | Lint |

**Operational rules (apply to all page types):**

- **Synthesis pages must stay lean** — no journey pseudocode, no "powered by" tables that duplicate howto content. Target under 6k bytes. A synthesis is a map, not a second copy of the territory.
- **Reference pages must be terse** — tables and values only. No explanatory footnotes, no "why" prose, no "see TASK-XX" pointers. If explanation is needed, it belongs in the howto file.
- **Howto files over ~15k bytes should be split by domain** — replace the original with a navigation stub, create split files under ~12k bytes each. Each split file covers one build domain. Update index.md with all split files.
- **Never renumber a sequence to close a gap** — if a numbered sequence has a gap (e.g. Phase 9 → Phase 11), add a one-line tombstone entry at the gap rather than renumbering. Renumbering cascades across multiple files and introduces errors.

> **Keeping conventions in sync:** This file is standalone — it is NOT generated by `init-llm-wiki.ps1`. If you add a new convention to `CLAUDE.md` or `copilot-instructions.md`, add it here too.

---

## 6. Optional: browse in Obsidian

The `wiki/` folder is just plain markdown — you can open it as an Obsidian vault at any time:

1. Open Obsidian → **Open folder as vault** → select the `wiki/` folder
2. The graph view shows which pages link to which — good for spotting orphans
3. Obsidian's Web Clipper (browser extension) converts web articles to markdown; clip articles directly into your `raw/` folder

You don't need Obsidian — VS Code's markdown preview works fine — but the graph view is genuinely useful once the wiki grows.

---

## 7. Workflow summary

```
1. cd into your project folder
2. .\init-llm-wiki.ps1                         (once per project)
3. claude  OR  open VS Code + Copilot Agent mode

--- Starting with no sources (most common) ---
4. /llmwiki-explore [topic]                    (learn + file a concept page)
5. Review wiki/concepts/[topic].md
6. "What else connects to this?" → explore next topic

--- When you have source documents ---
4. Drop file into raw/
5. "Ingest raw/[file] into the wiki"
6. Review what changed in wiki/

--- Ongoing ---
7. "What does the wiki say about X?"           (query with citations)
8. "File that as a wiki page"                  (compound your explorations)
9. Periodically: /llmwiki-lint                 (health-check)
10. git commit wiki/                           (optional but recommended)
```

The wiki gets richer with every step. The Explore operation is the fastest way to build it up from nothing — one `/llmwiki-explore` call creates three Diataxis-typed pages (Explanation + Reference + How-to) that every future query and ingest can build on.
