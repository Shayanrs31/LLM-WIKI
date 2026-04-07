<#
.SYNOPSIS
    Bootstraps the LLM Wiki folder structure (Karpathy pattern) for any project.
    Sets up schemas for both Claude Code (CLAUDE.md) and GitHub Copilot.

.PARAMETER ProjectName
    Display name for this wiki. Defaults to the current folder name.

.PARAMETER Path
    Target directory to initialise. Defaults to the current directory.

.EXAMPLE
    .\init-llm-wiki.ps1
    .\init-llm-wiki.ps1 -ProjectName "My Research" -Path "C:\Projects\research"
#>

[CmdletBinding()]
param(
    [string]$ProjectName = (Split-Path -Leaf (Resolve-Path ".")),
    [string]$Path        = (Resolve-Path ".")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

# === helpers =

function Write-Created  { param($f) Write-Host "  [+] created  : $f" -ForegroundColor Green }
function Write-Skipped  { param($f) Write-Host "  [~] exists   : $f" -ForegroundColor DarkGray }
function Write-DirMade  { param($d) Write-Host "  [+] mkdir    : $d" -ForegroundColor Cyan }

function New-Dir {
    param([string]$DirPath)
    if (-not (Test-Path $DirPath)) {
        New-Item -ItemType Directory -Path $DirPath | Out-Null
        Write-DirMade $DirPath
    } else {
        Write-Skipped $DirPath
    }
}

function New-WikiFile {
    param([string]$FilePath, [string]$Content)
    if (-not (Test-Path $FilePath)) {
        Set-Content -Path $FilePath -Value $Content -Encoding UTF8
        Write-Created $FilePath
    } else {
        Write-Skipped $FilePath
    }
}

# === date =

$today = Get-Date -Format "yyyy-MM-dd"

# === paths =

$root          = $Path
$rawDir        = Join-Path $root "raw"
$wikiDir       = Join-Path $root "wiki"
$wikiConceptsDir = Join-Path $wikiDir "concepts"
$wikiReferenceDir = Join-Path $wikiDir "reference"
$wikiHowtoDir  = Join-Path $wikiDir "howto"
$wikiSourcesDir = Join-Path $wikiDir "sources"
$githubDir     = Join-Path $root ".github"
$promptsDir    = Join-Path $githubDir "prompts"

$claudeMd      = Join-Path $root "CLAUDE.md"
$copilotMd     = Join-Path $githubDir "copilot-instructions.md"
$ingestPrompt  = Join-Path $promptsDir "llmwiki-ingest.prompt.md"
$queryPrompt   = Join-Path $promptsDir "llmwiki-query.prompt.md"
$lintPrompt    = Join-Path $promptsDir "llmwiki-lint.prompt.md"
$explorePrompt = Join-Path $promptsDir "llmwiki-explore.prompt.md"
$indexMd       = Join-Path $wikiDir "index.md"
$logMd         = Join-Path $wikiDir "log.md"

# === banner =

Write-Host ""
Write-Host "  LLM Wiki Bootstrap" -ForegroundColor White
Write-Host "  Project : $ProjectName" -ForegroundColor White
Write-Host "  Target  : $root" -ForegroundColor White
Write-Host ""

# === directories =

New-Dir $rawDir
New-Dir $wikiDir
New-Dir $wikiConceptsDir
New-Dir $wikiReferenceDir
New-Dir $wikiHowtoDir
New-Dir $wikiSourcesDir
New-Dir $githubDir
New-Dir $promptsDir

Write-Host ""

# === CLAUDE.md =

$claudeContent = @"
# $ProjectName - LLM Wiki Schema

This file is the schema for the LLM Wiki pattern (Karpathy, 2026).
It tells you how this repository's knowledge base is structured and what
workflows to follow. Read this file at the start of every session.

---

## Wiki Structure

| Path         | Purpose                                                   |
|--------------|-----------------------------------------------------------|
| raw/         | Immutable source documents. Never modify these.           |
| wiki/        | LLM-generated markdown pages. You own and maintain this.  |
| wiki/index.md| Catalogue of every wiki page with one-line summaries.     |
| wiki/log.md  | Append-only chronological record of all operations.       |

Page naming: lowercase kebab-case - e.g. `transformer-architecture.md`.

Every wiki page should include YAML frontmatter:

```yaml
---
title: "Page Title"
tags: [explanation]        # explanation | reference | howto | source | synthesis
updated: YYYY-MM-DD
source_count: 0
---
```

Use `[[page-name]]` wikilinks to cross-reference other wiki pages.

---

## Ingest Workflow

When the user asks you to ingest a source from raw/:

1. Read the source file in full.
2. Briefly discuss the key takeaways with the user (2-3 sentences).
3. Write a dated summary page to wiki/ (e.g. `wiki/sources/article-title.md`).
4. Update wiki/index.md - add the new page with a one-line summary.
5. Update any existing entity or concept pages that this source adds to, revises, or contradicts.
6. If this source contradicts an existing claim, note the contradiction on both pages.
7. Append a dated entry to wiki/log.md:
   `## [$today] ingest | <source title>`

A single source may touch 5-15 wiki pages. That is expected and correct.

---

## Query Workflow

When the user asks a question against the wiki:

1. Read wiki/index.md to identify relevant pages.
2. Read those pages in full.
3. Synthesise an answer with citations (link to the wiki pages used).
4. Ask the user if they want the answer filed as a new wiki page.
   If yes, write it to wiki/ and update index.md.
5. Append a dated entry to wiki/log.md:
   `## [$today] query | <question summary>`

---

## Decision Workflow

When the user provides stakeholder answers to open questions:

1. Update `wiki/reference/[topic]-open-questions.md` - mark each answered question as CONFIRMED with the decision text and date.
2. Update all forward-looking wiki pages (reference, howto, concepts) that had BLOCKED or DECISION NEEDED markers referencing the resolved question - remove or update those markers.
3. **Loop back to `wiki/sources/`** - scan every source page for `CONFLICT`, `Not confirmed`, `Not resolved`, or open-question references that the new decision closes. Replace each with `RESOLVED (YYYY-MM-DD): <one-line decision summary>`. Do not delete the original annotation - append the resolution below it.
4. Update the `updated` date in the frontmatter of every modified page.
5. Append a dated entry to wiki/log.md:
   `## [$today] ingest | Stakeholder answers: <list of resolved question IDs>`

> **Why step 3 is mandatory:** Source pages contain two kinds of content - immutable raw captures (never edit) and live analysis (CONFLICT flags, open question annotations). The analysis section must grow as decisions land. Source pages are not write-once; their analysis layer is expected to converge toward fully resolved over time.

---

## Lint Workflow

When the user asks you to lint or health-check the wiki:

1. Read wiki/index.md to get the full page list.
2. Scan each page and check for:
   - **Contradictions** between pages - flag both pages.
   - **Orphan pages** - pages with no inbound `[[wikilinks]]` from other pages.
   - **Stale claims** - claims that newer sources have superseded.
   - **Missing pages** - concepts mentioned via `[[wikilink]]` but no page exists.
   - **Data gaps** - important topics mentioned but lacking depth.
3. Write a lint report to wiki/lint-YYYY-MM-DD.md with findings.
4. Update index.md to include the lint report page.
5. Append to wiki/log.md:
   `## [$today] lint | <N> issues found`

---

## Explore Workflow

When the user wants to deeply understand a topic, follow the Diataxis framework. Produce three separate pages, not one.

Folders: `wiki/concepts/` (Explanation), `wiki/reference/` (Reference), `wiki/howto/` (How-to).

1. Check wiki/index.md for existing pages on this topic. Read them first.
2. Frame the exploration: what problem it solves, who the audience is, what scope to cover.
3. Write an **Explanation page** to `wiki/concepts/[topic].md` (tags: [explanation]):
   - What is it? (definition, variants, what it is not)
   - Why does it exist? (problem context)
   - How does it work? (conceptual mental model, relationships - not step-by-step instructions)
   - When should you use it? (decision criteria, trade-offs vs most common alternative)
   - Key tensions and trade-offs (honest about downsides)
4. Write a **Reference stub** to `wiki/reference/[topic].md` (tags: [reference]):
   - Terse facts only. No prose. Quick-lookup tables.
   - Include: limits/quotas, choice values with integer codes, API/table/column names, status codes.
5. Write **How-to stubs** to `wiki/howto/[task-name].md` (tags: [howto]):
   - One file per task. Title as a goal: "How to configure X", "How to trigger Y from Z".
   - 1-3 stubs covering the most common tasks. Full steps to be filled later.
6. Give one concrete realistic example (enterprise/production context).
7. List 2-3 related topics to explore next, with their Diataxis type.
8. Update wiki/index.md:
   - Explanation page under Concepts
   - Reference stub under Reference
   - How-to stubs under How-to Guides
9. Append to wiki/log.md:
   `## [$today] query | Deep dive: <topic>`

Use the `/llmwiki-explore` prompt command for a fully structured version of this workflow.

---

## Conventions

- **Never modify files in raw/** - they are the immutable source of truth.
- Always update wiki/index.md and wiki/log.md after every operation.
- Keep page titles consistent - the H1 heading must match the frontmatter `title`.
- When a source contradicts an existing claim, do not silently overwrite - note the contradiction and the date.
- File query answers back into the wiki if they represent a useful synthesis.
- **Synthesis pages must stay lean** - no journey pseudocode, no "powered by" tables that duplicate howto content. Target under 6k bytes. A synthesis is a map, not a second copy of the territory.
- **Reference pages must be terse** - tables and values only. No explanatory footnotes, no ``why`` prose, no ``see TASK-XX`` pointers. If explanation is needed, it belongs in the howto file.
- **Howto files over ~15k bytes should be split by domain** - replace the original with a navigation stub, create split files under ~12k bytes each. Each split file covers one build domain. Update index.md with all split files.
- **Never renumber a sequence to close a gap** - if a numbered sequence has a gap (e.g. Phase 9 -> Phase 11), add a one-line tombstone entry at the gap rather than renumbering. Renumbering cascades across multiple files and introduces errors.
"@

New-WikiFile $claudeMd $claudeContent

# === .github/copilot-instructions.md =

$copilotContent = @"
# $ProjectName - LLM Wiki Schema (GitHub Copilot)

This file configures GitHub Copilot for the LLM Wiki pattern (Karpathy, 2026).
Read this at the start of every session before performing any wiki operation.

Reusable prompt workflows are available as slash commands:
- `/llmwiki-ingest`  - ingest a new source from raw/ into the wiki
- `/llmwiki-query`   - query the wiki and synthesise an answer
- `/llmwiki-lint`    - health-check the wiki for contradictions and gaps
- `/llmwiki-explore` - structured deep-dive on any topic, filed back to the wiki

---

## Wiki Structure

| Path         | Purpose                                                   |
|--------------|-----------------------------------------------------------|
| raw/         | Immutable source documents. Never modify these.           |
| wiki/        | LLM-generated markdown pages. You own and maintain this.  |
| wiki/index.md| Catalogue of every wiki page with one-line summaries.     |
| wiki/log.md  | Append-only chronological record of all operations.       |

Page naming: lowercase kebab-case - e.g. `transformer-architecture.md`.

Every wiki page should include YAML frontmatter:

```yaml
---
title: "Page Title"
tags: [explanation]        # explanation | reference | howto | source | synthesis
updated: YYYY-MM-DD
source_count: 0
---
```

Use `[[page-name]]` wikilinks to cross-reference other wiki pages.

---

## Ingest Workflow

When performing an ingest operation:

1. Read the source file in full from raw/.
2. Briefly summarise the key takeaways (2-3 sentences).
3. Write a dated summary page to wiki/ (e.g. `wiki/sources/article-title.md`).
4. Update wiki/index.md - add the new page with a one-line summary.
5. Update any existing entity or concept pages touched by this source.
6. Note contradictions on both pages if the source challenges existing claims.
7. Append to wiki/log.md:
   `## [YYYY-MM-DD] ingest | <source title>`

---

## Query Workflow

When answering a wiki query:

1. **Always read wiki/index.md first** to identify relevant pages.
2. Read those pages in full before synthesising.
3. Provide citations linking to the specific wiki pages used.
4. Offer to file the answer as a new wiki page if it represents a useful synthesis.
5. Append to wiki/log.md:
   `## [YYYY-MM-DD] query | <question summary>`

---

## Decision Workflow

When the user provides stakeholder answers to open questions:

1. Update `wiki/reference/[topic]-open-questions.md` - mark each answered question as CONFIRMED with the decision text and date.
2. Update all forward-looking wiki pages (reference, howto, concepts) that had BLOCKED or DECISION NEEDED markers referencing the resolved question - remove or update those markers.
3. **Loop back to `wiki/sources/`** - scan every source page for `CONFLICT`, `Not confirmed`, `Not resolved`, or open-question references that the new decision closes. Replace each with `RESOLVED (YYYY-MM-DD): <one-line decision summary>`. Do not delete the original annotation - append the resolution below it.
4. Update the `updated` date in the frontmatter of every modified page.
5. Append to wiki/log.md:
   `## [YYYY-MM-DD] ingest | Stakeholder answers: <list of resolved question IDs>`

> **Why step 3 is mandatory:** Source pages contain two kinds of content - immutable raw captures (never edit) and live analysis (CONFLICT flags, open question annotations). The analysis section must grow as decisions land. Source pages are not write-once; their analysis layer is expected to converge toward fully resolved over time.

---

## Lint Workflow

When health-checking the wiki:

1. Read wiki/index.md to get the full page inventory.
2. Check for: contradictions, orphan pages, stale claims, missing pages, data gaps.
3. Write a lint report to wiki/lint-YYYY-MM-DD.md.
4. Update index.md and append to log.md.

---

## Explore Workflow

When the user wants to deeply understand a topic, follow the Diataxis framework. Produce three separate pages, not one.

Folders: `wiki/concepts/` (Explanation), `wiki/reference/` (Reference), `wiki/howto/` (How-to).

1. Check wiki/index.md for existing pages on this topic. Read them first.
2. Frame the exploration: what problem it solves, who the audience is, what scope to cover.
3. Write an **Explanation page** to `wiki/concepts/[topic].md` (tags: [explanation]):
   - What is it? (definition, variants, what it is not)
   - Why does it exist? (problem context)
   - How does it work? (conceptual mental model — not step-by-step instructions)
   - When should you use it? (decision criteria, trade-offs)
   - Key tensions and trade-offs
4. Write a **Reference stub** to `wiki/reference/[topic].md` (tags: [reference]):
   - Terse facts only. No prose. Quick-lookup tables.
   - Limits, quotas, choice values with integer codes, API/table/column names, status codes.
5. Write **How-to stubs** to `wiki/howto/[task-name].md` (tags: [howto]):
   - One file per task. Title as a goal: "How to configure X", "How to trigger Y from Z".
   - 1-3 stubs. Full steps to be filled later.
6. Give one concrete realistic example (enterprise/production context).
7. List 2-3 related topics to explore next with their Diataxis type.
8. Update wiki/index.md:
   - Explanation page under Concepts
   - Reference stub under Reference
   - How-to stubs under How-to Guides
9. Append to wiki/log.md:
   `## [YYYY-MM-DD] query | Deep dive: <topic>`

Use /llmwiki-explore for the fully structured version of this workflow.

---

## Conventions

- **Never modify files in raw/**.
- Always update wiki/index.md and wiki/log.md after every operation.
- H1 heading must match the frontmatter `title` field.
- Note contradictions explicitly - do not silently overwrite.
- File useful query answers back into the wiki.
- **Synthesis pages must stay lean** - no journey pseudocode, no ``powered by`` tables that duplicate howto content. Target under 6k bytes. A synthesis is a map, not a second copy of the territory.
- **Reference pages must be terse** - tables and values only. No explanatory footnotes, no ``why`` prose, no ``see TASK-XX`` pointers. If explanation is needed, it belongs in the howto file.
- **Howto files over ~15k bytes should be split by domain** - replace the original with a navigation stub, create split files under ~12k bytes each. Each split file covers one build domain. Update index.md with all split files.
- **Never renumber a sequence to close a gap** - if a numbered sequence has a gap (e.g. Phase 9 -> Phase 11), add a one-line tombstone entry at the gap rather than renumbering. Renumbering cascades across multiple files and introduces errors.
"@

New-WikiFile $copilotMd $copilotContent

# === prompt files =

$ingestContent = @"
---
mode: agent
description: Ingest a source document from raw/ into the LLM wiki
---

Ingest the following source into the wiki: `${1:path/to/file in raw/}`

Follow the Ingest Workflow defined in `.github/copilot-instructions.md`:

1. Read the source file in full.
2. Summarise the key takeaways in 2-3 sentences for the user.
3. Write a summary page to `wiki/sources/` with YAML frontmatter (title, tags, updated, source_count).
4. Update `wiki/index.md` - add the new page with a one-line summary under the appropriate category.
5. Identify existing wiki pages that this source adds to, revises, or contradicts. Update each one.
   - If a contradiction exists, add a `> **Contradiction noted [date]:**` blockquote on both pages.
6. Append a dated entry to `wiki/log.md`:
   `## [today's date] ingest | <source title>`

Report back: which pages were created, which were updated, any contradictions found.
"@

$queryContent = @"
---
mode: ask
description: Query the LLM wiki and synthesise an answer
---

Answer the following question using the wiki: `${1:your question}`

Follow the Query Workflow defined in `.github/copilot-instructions.md`:

1. Read `wiki/index.md` to identify the most relevant pages.
2. Read those pages in full.
3. Synthesise a clear answer with citations - link to the specific wiki pages used, e.g. `[[page-name]]`.
4. At the end, ask: "Should I file this answer as a wiki page?"
   If yes, write it to `wiki/` with proper frontmatter, update `index.md`, and append to `log.md`.
5. Append a dated entry to `wiki/log.md`:
   `## [today's date] query | <one-line question summary>`
"@

$lintContent = @"
---
mode: agent
description: Health-check the LLM wiki for contradictions, gaps, and orphan pages
---

Perform a wiki lint pass following the Lint Workflow in `.github/copilot-instructions.md`:

1. Read `wiki/index.md` to get a full inventory of all pages.
2. Read all pages and check for:
   - **Contradictions** - claims on different pages that conflict. Flag both pages.
   - **Orphan pages** - pages that no other page links to via `[[wikilinks]]`.
   - **Stale claims** - assertions that newer-dated source pages have superseded.
   - **Missing pages** - `[[wikilinks]]` that reference a page which does not yet exist.
   - **Data gaps** - topics mentioned repeatedly but never given their own page.
3. Write a lint report to `wiki/lint-[today's date].md` with all findings grouped by type.
4. Update `wiki/index.md` to include the lint report under a "Maintenance" category.
5. Append to `wiki/log.md`:
   `## [today's date] lint | <N> issues found`

Report a summary of findings at the end.
"@

$exploreContent = @"
---
mode: agent
description: Deep-dive structured exploration of any topic using the Diataxis framework. Produces an Explanation page plus Reference and How-to stubs, all filed to the wiki. Use for learning a new technology, concept, or approach from scratch.
argument-hint: "topic to explore, e.g. Azure Functions, Dataverse virtual tables, CQRS pattern"
---

# Diataxis Documentation Principles

You are an expert technical writer guided by the **Diataxis Framework** (https://diataxis.fr/).
Apply these principles to every page you write:

1. **Clarity** - simple, unambiguous language. No filler phrases.
2. **Accuracy** - all technical details, values, and code must be correct.
3. **User-centricity** - every document helps a specific person achieve a specific goal.
4. **Consistency** - match the tone, terminology, and style already present in this wiki.

The four Diataxis document types:

| Type | Orientation | Purpose | Tone |
|---|---|---|---|
| **Explanation** | Understanding | Why something exists and how to think about it. A discussion. | Conceptual, discursive |
| **How-to Guide** | Problem-solving | Steps to complete a specific task. A recipe. | Imperative, goal-focused |
| **Reference** | Information | Precise technical facts. A dictionary entry. | Neutral, terse, complete |
| **Tutorial** | Learning | A guided lesson to a working outcome. | Encouraging, sequential |

Folders: `wiki/concepts/` (Explanation), `wiki/howto/`, `wiki/reference/`.

---

You are helping me deeply understand: `\${1:topic}`

Work through all steps in order. Do not skip any step.

---

## Step 1 - Check what the wiki already knows

Read `wiki/index.md`.

List any pages already relevant to this topic. Read them in full if found - do not repeat well-covered ground, but note where this exploration adds to or contradicts existing knowledge.

If the wiki is empty, note that and continue.

---

## Step 2 - Frame the exploration

State briefly (2-3 sentences each):

- **What problem does this solve?** Why does it exist? What would someone do without it?
- **Who is the primary audience?** (e.g. Power Platform maker, Azure developer, technical architect)
- **What scope are we covering?** (high-level concept, implementation detail, decision guide, or comparison)

---

## Step 3 - Write the Explanation page (Diataxis: Understanding)

This is the main output. Write it as a Diataxis Explanation - conceptual and discursive. Its job is to build understanding, not give instructions.

Structure:

### What is it?
Define clearly. State what it is and what it is not. Include variants or sub-types where relevant.

### Why does it exist?
The problem context. What gap does this fill? What would be harder without it?

### How does it work? (conceptual)
Explain the mental model - not a step-by-step walkthrough, but how the pieces relate.
Use a text/ASCII diagram if it helps. Focus on relationships, not procedures.

### When should you use it?
Decision criteria. Ideal situations, when it is the wrong tool, and what the most common alternative is.

### Key tensions and trade-offs
What does this approach give up? Cost, complexity, vendor lock-in, operational burden - be honest.

---

## Step 4 - Write the Reference stub (Diataxis: Information)

Create a terse, factual reference page. No prose - just structured facts.
Path: `wiki/reference/[topic-in-kebab-case].md`

Include where applicable:
- Key configuration values, limits, or quotas
- Option set / choice values (with integer codes if relevant)
- API names, table names, column names, relationship names
- Status codes or lifecycle states
- A quick-facts table at the top

---

## Step 5 - Write the How-to stub(s) (Diataxis: Problem-solving)

Create 1-3 How-to stubs at `wiki/howto/[task-name].md`.

Each answers a single question of the form "How do I...?" - not "What is...?".
Title as a goal: "How to configure X", "How to trigger Y from Z".
Write stub headings and bullet points. Full steps can be filled later.

---

## Step 6 - Concrete example

One realistic enterprise or production example - not hello world.
Show the flow from trigger to outcome. If this lives in Azure / Microsoft 365 / Power Platform, use that context.

---

## Step 7 - Connections

- List 2-3 related wiki pages to create next (as `[[wikilinks]]`)
- Note any contradictions vs existing wiki pages (from Step 1)
- Identify which Diataxis type each follow-on page should be

---

## Step 8 - File everything back

**Explanation page** - `wiki/concepts/[topic-in-kebab-case].md`
Frontmatter: title, tags: [explanation], updated: today, source_count: 0

**Reference stub** - `wiki/reference/[topic-in-kebab-case].md`
Frontmatter: title, tags: [reference], updated: today, source_count: 0

**How-to stub(s)** - `wiki/howto/[task-name].md`
Frontmatter: title, tags: [howto], updated: today, source_count: 0

All pages: H1 must match frontmatter title. Use `[[page-name]]` wikilinks.

Update `wiki/index.md`:
- Explanation page under Concepts
- Reference stub under Reference
- How-to stubs under How-to Guides

Append to `wiki/log.md`:
`## [today's date] query | Deep dive: [topic]`

Report back: pages created, cross-links added, what to explore next and in which Diataxis type.
"@

New-WikiFile $ingestPrompt  $ingestContent
New-WikiFile $queryPrompt   $queryContent
New-WikiFile $lintPrompt    $lintContent
New-WikiFile $explorePrompt $exploreContent

# === wiki/index.md =

$indexContent = @"
---
title: "Wiki Index"
updated: $today
---

# $ProjectName - Wiki Index

A catalogue of all pages in this wiki. Updated by the LLM after every ingest or query operation.

---

## Sources

| Page | Summary | Date |
|------|---------|------|
| *(none yet)* | | |

---

## Entities

| Page | Summary |
|------|---------|
| *(none yet)* | |

---

## Concepts

| Page | Summary |
|------|---------|
| *(none yet)* | |

---

## Reference

| Page | Summary |
|------|---------|
| *(none yet)* | |

---

## How-to Guides

| Page | Summary |
|------|---------|
| *(none yet)* | |

---

## Syntheses

| Page | Summary | Date |
|------|---------|------|
| *(none yet)* | | |

---

## Maintenance

| Page | Summary | Date |
|------|---------|------|
| *(none yet)* | | |
"@

New-WikiFile $indexMd $indexContent

# === wiki/log.md =

$logContent = @"
# Wiki Log

Append-only record of all wiki operations. Each entry uses the format:
`## [YYYY-MM-DD] <operation> | <detail>`

Operations: `ingest`, `query`, `lint`, `init`

---

## [$today] init | Wiki initialised for project: $ProjectName
"@

New-WikiFile $logMd $logContent

# === summary =

Write-Host ""
Write-Host "  Done. Structure created in: $root" -ForegroundColor White
Write-Host ""
Write-Host "  Next steps:" -ForegroundColor White
Write-Host "    1. Drop source documents into raw/" -ForegroundColor Gray
Write-Host "    2. Claude Code : run 'claude' in this directory - CLAUDE.md loads automatically" -ForegroundColor Gray
Write-Host "    3. Copilot     : open Agent mode and type /llmwiki-ingest [file]" -ForegroundColor Gray
Write-Host "    4. Browser     : open wiki/index.md to see the current state of your knowledge base" -ForegroundColor Gray
Write-Host ""
