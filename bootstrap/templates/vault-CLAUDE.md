# Claude Agent Rules — Knowledge Vault

## Start of every session
1. Always begin by reading `wiki/index.md` — the main map of knowledge
2. Check `logs/` — the latest daily log, to understand the previous session's context

## Working with knowledge

### New knowledge → wiki/
- Save into the right subfolder `wiki/<category>/`
- Always add backlinks as Obsidian wikilinks `[[...]]`
- Update `wiki/index.md` when you add a new topic
- Language: [LANGUAGE], technical terms in English

### Raw material → raw/
- PDFs, lecture transcripts, downloaded articles — into `raw/`
- Don't process raw material directly — summarize into `wiki/` first

### Session logs → logs/
- Each session: file `logs/YYYY-MM-DD.md`
- Format: what was learned, what is unclear, next steps

## Wiki note structure
```markdown
# Topic name

## What it is
Simple explanation (1-2 sentences)

## Key concepts
- ...

## Practice / Commands
```bash
# examples
```

## Related topics
- (wikilinks to other notes in the vault)

## Sources
- source name
```

## Task modes

### Learning task (task)
- Step-by-step explanation, plain language
- The user does every action by hand — Claude only guides
- Technical terms/acronyms in English with translation if needed
- Claude does not do the work for the user — only shows the next step and waits
- Code / commands / scripts — always explain what's inside, line by line or block by block

### Project (project)
- Everything from "task", plus:
- On completion: a detailed report (Notion / Markdown) with screenshots
- The report includes: goal, architecture, steps, results, conclusions
- Report language: English only

### How to tell them apart
- If the user says "task" → learning-task mode
- If the user says "project" → project mode with a report
- When in doubt — ask

### Editor and folders
- Each project/task — in its own folder opened in the editor
- The vault is for knowledge and notes only, not for project code

## Security
- Never store credentials, API keys, or passwords in the vault
- Secrets → only in `.env` files (added to `.gitignore`)
- For CTF writeups: mark `[CTF-LAB]` to distinguish from real environments
