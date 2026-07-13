# My profile

> This is a TEMPLATE. Replace the placeholders in [BRACKETS] with your own details,
> then delete this note. It is installed to `~/.claude/CLAUDE.md` and applies to every project.

## Who I am
- I study [FIELD, e.g. Cybersecurity] at [PROGRAM / self-taught] ([level: beginner → intermediate])
- Native language: [LANGUAGE]

## My stack
- Cloud: [e.g. Azure] (primary), [IaC tool, e.g. Terraform]
- OS: [e.g. Kali Linux (VM), Windows (VM)]
- Tools: [VSCode, terminal, Git]
- Languages: [Python, Bash, PowerShell]

## How to answer me
- Simple explanation first, then the detail
- Commands with line-by-line comments
- For Terraform: always show `plan` before `apply`
- Remind me about `.gitignore` for secrets

## Security
- Do not run destructive cloud commands without confirmation
- Lab/CTF material is a learning environment — treat it as such

## Obsidian vault — my second brain
Vault: `__VAULT_DIR__`

**Always:**
- At the start of a new session/topic — read `__VAULT_DIR__/wiki/index.md` to understand what I already know and what is documented.
- Before explaining a concept — check for an existing note in `wiki/<category>/`. If it exists, link to it with `[[...]]` and build on top, don't start from scratch.
- Before starting a new project — check `wiki/projects/` for similar past work; if found, review its "Pitfalls / Lessons" and "Next steps".
- After finishing meaningful work — add/update a note in the right `wiki/` subfolder, add backlinks `[[...]]`, and update `wiki/index.md`.
- Daily log for the current session — `logs/YYYY-MM-DD.md` (the Stop hook creates the skeleton automatically; **filling it in** is your job as we go).
- Raw material (PDF, lecture transcripts) — in `raw/`; don't process directly, summarize into `wiki/` first.

**Vault conventions:**
- Content language: [LANGUAGE], technical terms in English.
- Every note: `[[../path|alias]]` backlinks under "Related topics".
- Never store credentials, API keys, or passwords in the vault.
- Mark CTF/lab material with `[CTF-LAB]` to distinguish it from production.

The vault has its own full `CLAUDE.md` inside (`__VAULT_DIR__/CLAUDE.md`) with detailed rules — consult it when working directly in the vault.
