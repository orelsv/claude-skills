# Claude Skills

Custom **skills** and **slash commands** for [Claude Code](https://claude.com/claude-code). Each skill lives in its own folder — install only what you need.

## What's inside

| Skill | What it does |
|---|---|
| [app-architecture](skills/app-architecture/SKILL.md) | Application architecture design: tech stack, folder structure, diagrams, ADRs |
| [iac-azure-security](skills/iac-azure-security/SKILL.md) | Secure Terraform for Azure: NSG, Key Vault, RBAC, managed identity + scanning (tfsec, Checkov, Trivy) |
| [lab-writeup](skills/lab-writeup/SKILL.md) | Document a finished lab/project: Obsidian note, LinkedIn post, summary |
| [security-review](skills/security-review/SKILL.md) | Security audit of code and configs: OWASP, threat modeling, auth/secrets review |
| [ui-ux-animation](skills/ui-ux-animation/SKILL.md) | UI/UX with animations: scroll effects, parallax, hover, micro-interactions |

> **Looking for `orel_cybersecurity_check`?** It moved to its own dedicated repo,
> bundled with the `oscan` scanner it drives:
> [github.com/orelsv/orel-cybersecurity-check](https://github.com/orelsv/orel-cybersecurity-check).

| Command | What it does |
|---|---|
| [/save](commands/save.md) | Save session context — snapshot to an Obsidian vault, daily log, git state |
| [/start](commands/start.md) | Restore context in a new session — loads the latest snapshot |
| [/grill-me](commands/grill-me.md) | The agent interviews *you* before building — then writes an eight-line brief |

| Agent | What it does |
|---|---|
| [reviewer](agents/reviewer.md) | Review pass 1 of 2 — attacks the **logic** of a committed branch |
| [security-reviewer](agents/security-reviewer.md) | Review pass 2 of 2 — **security holes only**, with the attack sequence |
| [researcher](agents/researcher.md) | Checks a claim about the outside world against the live source, with a date |
| [ux-reviewer](agents/ux-reviewer.md) | Walks a UI change as a person seeing the screen for the first time |

| Rule (load-on-demand) | The one-line version |
|---|---|
| [less-is-more](rules/less-is-more.md) | You may not write a single unnecessary character |
| [facts-only](rules/facts-only.md) | No claim without a citation. Never guess |
| [critical-thinking](rules/critical-thinking.md) | Assume an error already happened. Attack negative claims hardest |
| [what-checks-prove](rules/what-checks-prove.md) | Never report done on a check that could not have caught the failure |
| [secrets-and-output](rules/secrets-and-output.md) | Version control is permanent — and diagnostics leak too |

See [rules/README.md](rules/README.md) and [agents/README.md](agents/README.md) for how
they are meant to be used together.

## Install a skill (one line)

Copy the command for the skill you want — it installs globally for all projects (`~/.claude/skills/`):

```bash
# app-architecture
mkdir -p ~/.claude/skills && curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz | tar -xz --strip-components=2 -C ~/.claude/skills claude-skills-main/skills/app-architecture
```

```bash
# iac-azure-security
mkdir -p ~/.claude/skills && curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz | tar -xz --strip-components=2 -C ~/.claude/skills claude-skills-main/skills/iac-azure-security
```

```bash
# lab-writeup
mkdir -p ~/.claude/skills && curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz | tar -xz --strip-components=2 -C ~/.claude/skills claude-skills-main/skills/lab-writeup
```

```bash
# security-review
mkdir -p ~/.claude/skills && curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz | tar -xz --strip-components=2 -C ~/.claude/skills claude-skills-main/skills/security-review
```

```bash
# ui-ux-animation
mkdir -p ~/.claude/skills && curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz | tar -xz --strip-components=2 -C ~/.claude/skills claude-skills-main/skills/ui-ux-animation
```

How it works:

```bash
mkdir -p ~/.claude/skills \                      # create the skills folder if missing
&& curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz \  # download the repo as tar.gz
| tar -xz --strip-components=2 \                 # extract, dropping the first 2 path levels
  -C ~/.claude/skills \                          # target — the global skills folder
  claude-skills-main/skills/<skill-name>         # extract only the skill you need
```

> To install for a single project instead of globally: replace `~/.claude/skills` with `.claude/skills` in the project root.

## Install the rules and the review agents

```bash
# rules — loaded by the agent when the situation calls for them, not at every session start
mkdir -p ~/.claude/rules && curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz | tar -xz --exclude='*/README.md' --strip-components=2 -C ~/.claude/rules claude-skills-main/rules
```

```bash
# agents — the two review passes plus two helpers
mkdir -p ~/.claude/agents && curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz | tar -xz --exclude='*/README.md' --strip-components=2 -C ~/.claude/agents claude-skills-main/agents
```

For the rules to actually fire, `~/.claude/CLAUDE.md` has to name the two gates and
point at `~/.claude/rules/`. `bootstrap/install.sh` does that for you; if you install
by hand, copy the "two gates" and "rules" sections from
[bootstrap/templates/global-CLAUDE.md](bootstrap/templates/global-CLAUDE.md).

## Install /save + /start + /grill-me (session workflow)

The `/save` → `/clear` → `/start` cycle: saves the session state into an Obsidian vault and restores it in a new session (the Claude Code context is limited, but a snapshot survives `/clear`). `/grill-me` sits in front of the build: it interviews you before any code is written.

```bash
# create the commands folder if missing
mkdir -p ~/.claude/commands
# download all three commands
curl -sL https://raw.githubusercontent.com/orelsv/claude-skills/main/commands/save.md -o ~/.claude/commands/save.md
curl -sL https://raw.githubusercontent.com/orelsv/claude-skills/main/commands/start.md -o ~/.claude/commands/start.md
curl -sL https://raw.githubusercontent.com/orelsv/claude-skills/main/commands/grill-me.md -o ~/.claude/commands/grill-me.md
```

⚠️ **Required after install**: these files reference the vault path `/Users/orel/vault_claude/` — replace it with yours:

```bash
# replace YOUR_VAULT_PATH with your own path (e.g. ~/my-vault)
sed -i '' 's|/Users/orel/vault_claude|YOUR_VAULT_PATH|g' ~/.claude/commands/save.md ~/.claude/commands/start.md ~/.claude/commands/grill-me.md
```

The commands expect the vault to contain `logs/`, `logs/sessions/`, and `wiki/index.md` — create that structure or adapt the files to your own.

## Install everything at once

Use [bootstrap/install.sh](bootstrap/README.md) — it installs the skills, commands,
rules, agents, hooks and settings, and backs up whatever it replaces. Or by hand:

```bash
# clone the repo into a temp folder
git clone --depth 1 https://github.com/orelsv/claude-skills.git /tmp/claude-skills
# copy all skills globally
mkdir -p ~/.claude/skills && cp -r /tmp/claude-skills/skills/* ~/.claude/skills/
# copy the /save, /start and /grill-me commands
mkdir -p ~/.claude/commands && cp /tmp/claude-skills/commands/*.md ~/.claude/commands/
# copy the rules and the review agents
mkdir -p ~/.claude/rules  && cp /tmp/claude-skills/rules/*.md  ~/.claude/rules/
mkdir -p ~/.claude/agents && cp /tmp/claude-skills/agents/*.md ~/.claude/agents/ && rm -f ~/.claude/agents/README.md
# remove the temp folder
rm -rf /tmp/claude-skills
```

## Skill vs command vs agent vs rule

| | Lives in | How it runs |
|---|---|---|
| **Skill** | `skills/<name>/SKILL.md` | Claude picks it up when the request matches its `description`; manually `/<name>` |
| **Slash command** | `commands/<name>.md` | Only manually: `/save`, `/start`, `/grill-me`. Supports `$ARGUMENTS` |
| **Agent** | `agents/<name>.md` | A separate context window with its own tools; you ask for it by name |
| **Rule** | `rules/<name>.md` | Plain instructions the agent loads when the situation calls for them |

After installing, restart your Claude Code session (or open a new one) so the new
pieces show up.

## What is actually enforced, and what is convention

An instruction file is context, not a mechanism — an agent can drift past it. Being
honest about which rules have teeth is the point:

| Rule | What actually holds it | Honest label |
|---|---|---|
| No secret in a commit | `gitleaks` pre-commit hook, installed by `bootstrap/install.sh` | **Blocks** — for the patterns gitleaks knows, in this repo's clone |
| No commit on the default branch | `hooks/git-workflow-guard.sh` exits 2 | **Blocks, in Claude Code only.** A human terminal never runs it. Fails open without `jq`, by design |
| Review both passes before a push | The same hook injects a reminder on `git push` | **Reminds only.** It never blocks. Skipping review is a choice, not an accident |
| A review agent cannot "fix" what it reviews | No `Write`/`Edit` in its `tools` list — but every one of them keeps `Bash` | **Convention.** No file-editing tool is *offered*, which removes the easy path. `Bash` writes perfectly well (`> file`, `sed -i`, `tee`), so nothing prevents it |
| The two gates, and everything in `rules/` | The agent reading the file | **Convention.** It binds by being read, which is why the profile stays short |

The guard's own claims are tested: `bootstrap/hooks/test-git-workflow-guard.sh`
runs 51 cases, covering the two defects it was adapted to fix and the four more
found by re-running it against the real hook over two review rounds.

What that number does and does not prove: the suite reads exit codes, and an
earlier version counted *any* non-blocking exit as "allowed" — so a hook replaced
by `exit 1` scored 17 of 31. It now separates a deliberate allow (exit 0) from a
crash, and the same dead hook fails 49 of 51. That is not academic: a stray `'`
in an awk comment made the scanner exit with a syntax error mid-review, and the
suite caught it. It still says nothing about whether Claude Code consumes the
reminder it prints.

## Credit

`rules/`, `agents/`, `/grill-me` and the git workflow guard are adapted from
**VibeEngineering** by Przemek (Cybersteps) — a project-scoped `AGENTS.md` +
`rules/` template for working with an AI coding agent. This repo's version is
user-scoped (it applies to every project on the machine) and extended with the
Azure / Terraform / security-scanning cases from my own stack.
