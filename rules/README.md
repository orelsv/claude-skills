# Rules — the detail behind the two gates

These are **load-on-demand instruction files** for an AI agent. They are not read
at session start. Each one says at the top *when* it applies, and the agent loads
it at the moment it is about to do the thing that rule governs.

That is the whole design: a short always-on profile (`~/.claude/CLAUDE.md`) that
names the gates, plus detail that only costs context when it is relevant. A rule
file nobody loads is free; a 3,000-word profile is paid for in every single
session.

## The files

| Rule | Load it when | The one-line version |
| --- | --- | --- |
| [less-is-more.md](less-is-more.md) | About to add code, a resource, a policy, a defence | You may not write a single unnecessary character |
| [facts-only.md](facts-only.md) | About to explain, diagnose, or state how something behaves | No claim without a citation. Never guess |
| [critical-thinking.md](critical-thinking.md) | Diagnosing, reviewing, or accepting an explanation | Assume an error already happened. Attack negative claims hardest |
| [what-checks-prove.md](what-checks-prove.md) | About to call something done, verified, or secure | Never report done on a check that could not have caught the failure |
| [secrets-and-output.md](secrets-and-output.md) | Touching config, deploys, auth — or pasting command output | Version control is permanent; and diagnostics leak too |

The first two are **gates**: they run before everything else, including the
agent's own sense of thoroughness. The other three are loaded by situation.

## Install

```bash
mkdir -p ~/.claude/rules
curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz \
  | tar -xz --strip-components=1 -C ~/.claude/rules claude-skills-main/rules
```

Then make sure `~/.claude/CLAUDE.md` names the gates and points at this folder —
`bootstrap/install.sh` does both automatically.

## Why these rules and not a longer list

Every rule here exists because of a specific, recorded failure — an agent that
built 8,000 lines for an invented scenario, an agent that blamed a repository it
could not open while the real defect sat two file reads away, a test suite that
passed while never exercising the one state every new user is in. A rule with a
cost attached gets followed. A rule that reads like good advice gets skipped.

If a rule cannot name what went wrong without it, it does not belong here.

## Credit

Adapted from **VibeEngineering** by Przemek (Cybersteps) — the original is a
project-scoped `AGENTS.md` + `rules/` template. This version is user-scoped
(applies to every project on the machine) and extended with the Azure /
Terraform / security-scanning cases from my own stack.
