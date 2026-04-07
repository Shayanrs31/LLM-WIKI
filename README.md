# LLM Wiki

A persistent, AI-maintained knowledge base that grows richer as you use it. Based on [Andrej Karpathy's LLM Wiki pattern](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f), this project allows an LLM to write, organize, and cross-reference a wiki for you using the **Diataxis framework**.

Knowledge compounds here—every source you ingest and every deep-dive exploration you trigger makes the wiki a more powerful tool for future queries.

---

##  Quick Start

### 1. Initialize the Project
Copy `init-llm-wiki.ps1` to your project folder and run it in a terminal:

```powershell
.\init-llm-wiki.ps1 -ProjectName "My Research" -Path "C:\Projects\research"
```

The script is **idempotent**—it’s safe to re-run and will only create missing files.

### 2. Connect Your AI Tool
* **Claude Code:** Just run `claude` in the root folder. It automatically loads `CLAUDE.md`.
* **GitHub Copilot:** Open the folder in VS Code. It uses `.github/copilot-instructions.md` and the provided `.prompt.md` files in **Agent Mode**.

---

##  Project Structure

| Folder/File | Description | Responsibility |
| :--- | :--- | :--- |
| **`raw/`** | The landing zone for your source documents. | **User** (You) |
| **`wiki/`** | The structured knowledge base. | **AI** (Claude/Copilot) |
| `wiki/concepts/` | Conceptual explanations (Understanding). | AI |
| `wiki/reference/` | Technical facts and stubs (Information). | AI |
| `wiki/howto/` | Task-oriented guides (Execution). | AI |
| `wiki/sources/` | Summaries of ingested documents. | AI |
| `wiki/index.md` | The master catalog and entry point. | AI |
| `wiki/log.md` | An append-only audit trail of all operations. | AI |
| **`CLAUDE.md`** | Configuration/Schema for Claude Code. | System |
| **`.github/`** | Prompts and instructions for Copilot. | System |

---

##  Core Operations

###  Ingest
Drop a file into `raw/` and ask the AI to **"Ingest raw/filename.md"**. 
The AI will summarize the source, update the index, create cross-references, and log the work. A single source can update 5–15 wiki pages simultaneously.

###  Explore
Use this when you want to learn a new topic from scratch (even with an empty `raw/` folder).
Trigger it with `/llmwiki-explore [topic]`. The AI follows the **Diataxis framework** to generate:
1.  **Explanation:** High-level mental models in `wiki/concepts/`.
2.  **Reference:** Quick-lookup facts in `wiki/reference/`.
3.  **How-to:** Goal-oriented steps in `wiki/howto/`.

###  Query
Ask questions against the existing wiki knowledge. The AI reads `wiki/index.md` to find relevant pages and synthesizes an answer with citations. You can then ask the AI to **"File that answer as a wiki page"** to save the knowledge permanently.

###  Lint
Periodically run `/llmwiki-lint` to have the AI find contradictions, broken links, stale claims, or missing concept pages.

---

##  Page Conventions & Diataxis

All pages use standard Frontmatter to track metadata:

```yaml
---
title: "Page Title"
tags: [explanation]        # explanation | reference | howto | source | synthesis
updated: 2026-04-07
source_count: 0
---
```

### Diataxis Type Map

| Tag | Folder | Purpose | Writing Style |
| :--- | :--- | :--- | :--- |
| **`explanation`** | `concepts/` | Build mental models and "why". | Discursive prose |
| **`reference`** | `reference/` | Technical facts and limits. | Tables and lists |
| **`howto`** | `howto/` | Steps to complete a specific task. | Imperative verbs |
| **`source`** | `sources/` | Summary of an ingested file. | Key takeaways |
| **`synthesis`** | `wiki/` | Answers generated from queries. | Prose with citations |

---

##  Workflow Summary

1.  **Init:** Run `.\init-llm-wiki.ps1`.
2.  **Launch:** Start `claude` or open Copilot Agent Mode.
3.  **Build:** * *No sources?* Use `/llmwiki-explore [topic]` to build the foundation.
    * *Have sources?* Drop them in `raw/` and ask the AI to "Ingest".
4.  **Refine:** Ask questions and "File the answer" to compound knowledge.
5.  **Maintain:** Run `/llmwiki-lint` periodically.
6.  **Visualize (Optional):** Open the `wiki/` folder as a vault in **Obsidian** to see the knowledge graph and link connections.

---
