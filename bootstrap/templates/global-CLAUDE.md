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

## The two gates — these outrank everything below

Every piece of work passes both, in this order, before any other rule applies.

**Gate 1 — LESS IS MORE.** Do not write a single unnecessary character. Before
adding anything, answer: which real behaviour breaks without it, is the scenario
observed or invented, and does a mechanism already exist. **Never build a defence
for an invented scenario — report it in one sentence instead.**

**Gate 2 — FACTS ONLY.** Never guess. Do not state a cause or a mechanism you
have not read: in the code, in the installed dependency, in the vendor's docs, in
a log, or in a command you actually ran. **A claim without a citation does not get
written.** An honest "I have not checked X" is a fact; a confident guess is not.

These outrank thoroughness, defensive depth, and your own sense of completeness.

## Rules — load the file when you are about to do the thing it governs

Detail lives in `__CLAUDE_DIR__/rules/`. Do **not** read them all at session
start; load one at the moment it applies.

| Load | When |
|---|---|
| `rules/less-is-more.md` | About to add code, a resource, a policy, a defence |
| `rules/facts-only.md` | About to explain, diagnose, or state how something behaves |
| `rules/critical-thinking.md` | Diagnosing, reviewing, or accepting an explanation |
| `rules/what-checks-prove.md` | About to call something done, verified, or secure |
| `rules/secrets-and-output.md` | Touching config, deploys, auth — or pasting command output |

## How work ships

- **Interview before building.** If two readings of my request would lead to
  different work, run `/grill-me` and produce the eight-line brief before writing
  code. Do not start building on a guess.
- **Work on a short-lived branch**, never straight on the default branch. In
  Claude Code this is enforced by `__CLAUDE_DIR__/hooks/git-workflow-guard.sh`;
  everywhere else it binds by being read.
- **Two review passes before a merge**, each by a mind that did not write the
  code: the `reviewer` agent (logic), then the `security-reviewer` agent
  (security holes only). Both return SHIP or NO-SHIP. This is a convention with a
  reminder, not a hard block — skipping it is a choice, not an accident.
- **Verify before claiming.** Name the command you ran and its real result, and
  say what you did NOT check.

## Security
- Do not run destructive cloud commands without confirmation
- Lab/CTF material is a learning environment — treat it as such

## Obsidian vault — my second brain
Vault: `__VAULT_DIR__`

**Always:**
- At the start of a new session/topic — read `__VAULT_DIR__/wiki/index.md` to understand what I already know and what is documented.
- Before explaining a concept — check for an existing note in `wiki/<category>/`. If it exists, link to it with `[[...]]` and build on top, don't start from scratch.
- Before starting a new project — check `wiki/projects/` for similar past work; if found, review its "Pitfalls / Lessons" and "Next steps".
- After finishing meaningful work — add/update a note in the right `wiki/` subfolder, add backlinks `[[...]]`. Add one line to `wiki/index.md` only for a new note.
- Daily log for the current session — `logs/YYYY-MM-DD.md` (the Stop hook creates the skeleton automatically; **filling it in** is your job as we go).
- Raw material (PDF, lecture transcripts) — in `raw/`; don't process directly, summarize into `wiki/` first.

**Vault conventions:**
- Content language: [LANGUAGE], technical terms in English.
- Every note: `[[../path|alias]]` backlinks under "Related topics".
- Never store credentials, API keys, or passwords in the vault.
- Mark CTF/lab material with `[CTF-LAB]` to distinguish it from production.

The vault has its own full `CLAUDE.md` inside (`__VAULT_DIR__/CLAUDE.md`) with detailed rules — consult it when working directly in the vault.
