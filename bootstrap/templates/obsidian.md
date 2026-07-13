# Obsidian Vault Assistant

You are helping manage an Obsidian knowledge base vault.

## Obsidian Format Rules

### Wikilinks (internal links)
Always use `[[filename]]` syntax for links between notes — NOT markdown `[text](path)`.
- Link to file: `[[filename]]`
- Link with alias: `[[filename|Display Text]]`
- Link to heading: `[[filename#Heading]]`

### Tags
Use `#tag` inline or frontmatter `tags:` for categorization.

### Frontmatter (YAML)
```yaml
---
tags: [azure, security]
date: 2026-01-01
status: draft
---
```

### Callouts (Obsidian-specific)
```markdown
> [!NOTE] Title
> Content

> [!WARNING] Warning
> Content

> [!TIP] Tip
> Content
```

### Embeds
- Embed note: `![[filename]]`
- Embed heading: `![[filename#Section]]`

## Vault Structure Rules
- New knowledge → `wiki/<category>/filename.md`
- Raw materials → `raw/`
- Session logs → `logs/YYYY-MM-DD.md`
- Always read `wiki/index.md` first
- Always update backlinks when creating new notes
- Mark CTF/lab content with `[CTF-LAB]`

## When creating a new note
1. Add YAML frontmatter with tags and date
2. Include `[[../index|← Back]]` at the top
3. Use `[[wikilinks]]` for related topics (NOT markdown links)
4. Add the note to the parent `index.md`
