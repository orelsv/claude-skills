# Agents — a review team that did not write the code

Four **subagents** for Claude Code. Each runs in its own context window with its
own system prompt and a restricted tool set, and returns only its report.

The point is independence: **an author checks whether the code does what they
intended; a reviewer checks whether the intention was right.** One mind does not
ask both questions at once, and a fresh agent does not inherit the author's
assumptions.

## The team

| Agent | Role | Gate? |
| --- | --- | --- |
| [reviewer](reviewer.md) | Review pass 1 of 2 — attacks the **logic** of a branch | Yes |
| [security-reviewer](security-reviewer.md) | Review pass 2 of 2 — **security holes only** | Yes |
| [researcher](researcher.md) | Checks a claim about the outside world against the live source | No — a helper |
| [ux-reviewer](ux-reviewer.md) | Walks a UI change as a first-time user | No — a helper |

## How the two passes are meant to run

```
build on a branch  →  commit  →  reviewer  →  security-reviewer  →  merge
                                    ↓ NO-SHIP        ↓ NO-SHIP
                                  fix, then re-read the fix
```

Both return **SHIP** or **NO-SHIP** with findings, worst first. Every blocking
finding must carry the concrete sequence that triggers it — file, line, input,
result. **A finding without such a sequence is a note, not a blocker.**

If a second, independent tool is available (Codex CLI, for example), let it run
one of the passes instead. A different model has different blind spots than the
model that wrote the code, and that independence is the actual value.

## Read-only is a convention, not a wall

None of these agents has `Write`, `Edit` or `NotebookEdit` in its `tools` list.
That removes the easy path — the agent is not handed an editor — and in practice
it is enough. They report; the author fixes; the reviewer re-reads.

It is **not** enforcement, and this file used to claim it was. Every one of these
agents keeps `Bash`, and `Bash` writes: `> file`, `sed -i`, `tee`, `git checkout`.
This was demonstrated, not theorised — the `reviewer` agent reviewing this repo
created a probe script with a heredoc while holding no `Write` tool.

`Bash` stays anyway. A reviewer that cannot run the project's own checks has to
take the author's word for them, which is exactly what this arrangement exists to
avoid. The trade is deliberate: real verification is worth more than a wall that
was never a wall.

## `security-reviewer` vs the `security-review` skill

They are not the same thing and both are worth having:

| | `security-reviewer` agent | `security-review` skill |
| --- | --- | --- |
| Scope | The diff of one branch | A whole project, config, or design |
| When | Before a merge, as a gate | Any time you ask for an audit |
| Output | SHIP / NO-SHIP + attack sequences | Findings, threat model, hardening plan |
| Can it edit? | No | Yes, it can apply fixes |

## Install

```bash
mkdir -p ~/.claude/agents
curl -sL https://github.com/orelsv/claude-skills/archive/main.tar.gz \
  | tar -xz --strip-components=2 -C ~/.claude/agents claude-skills-main/agents
```

Or let `bootstrap/install.sh` do it. Files in `~/.claude/agents/` are available in
every project; to scope one to a single project, move it to that project's
`.claude/agents/`.

Invoke one explicitly: *"use the security-reviewer agent on this branch"*.

## A note on the frontmatter

`tools` is a **comma-separated string**, not a YAML list, and it accepts exact
tool names only — a pattern such as `Bash(git diff:*)` is permission syntax for
`settings.json` and does **not** resolve here. An agent whose `tools` list
resolves to nothing usually fails to launch; one whose list resolves partially
launches silently missing the rest. Verified against
<https://code.claude.com/docs/en/sub-agents>, checked 2026-08-06.

## Credit

Adapted from **VibeEngineering** by Przemek (Cybersteps).
