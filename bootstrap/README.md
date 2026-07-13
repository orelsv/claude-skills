# Claude Code + Obsidian — portable bootstrap

A one-command setup of a **Claude Code** workflow around an **Obsidian knowledge vault**:
custom skills, `/save` + `/start` slash commands, MCP servers, a daily-log hook, security
rules, and a ready-to-use vault skeleton.

Designed to be installed on **any machine / any cloud subscription** by **anyone** —
it ships **no personal data and no secrets**. You provide your own tokens afterwards.

---

## What gets installed

| Area | What | Where |
|------|------|-------|
| Profile | Global `CLAUDE.md` (a fill-in template) | `~/.claude/CLAUDE.md` |
| Settings | `settings.json` — model-agnostic, minimal safe permissions, hooks, plugins | `~/.claude/settings.json` |
| Skills | `app-architecture`, `iac-azure-security`, `lab-writeup`, `security-review`, `ui-ux-animation`, `obsidian` | `~/.claude/skills/` |
| Commands | `/save`, `/start` (session snapshot ↔ restore, vault-aware) | `~/.claude/commands/` |
| MCP servers | `azure`, `filesystem` (Notion optional, token-gated) | `settings.json` |
| Hook | Stop hook that keeps a daily learning log | `~/.claude/hooks/` |
| Plugin | `superpowers` (auto-installs on first launch) | via marketplace |
| Vault | `wiki/` (8 categories) + `logs/` + `raw/` + `memory/` + rules + Obsidian graph filter | `$VAULT_DIR` |

### Security rules included
- `security-review` skill — OWASP / threat-modeling / secrets-handling audits.
- `iac-azure-security` skill — secure Terraform baselines + tfsec / Checkov / Trivy scanning.
- Global rule: never run destructive cloud commands without confirmation.
- Vault rule: never store credentials / API keys in the vault; secrets only in `.gitignore`-d `.env`.
- `/save` step: scrubs credentials/tokens to `<REDACTED>` before writing any snapshot.

---

## Prerequisites

- [Claude Code](https://claude.com/claude-code) (`claude`)
- Node.js (`npx`) — for the Azure & filesystem MCP servers
- `git`, `jq`, `python3`
- [Obsidian](https://obsidian.md) — to open the vault (optional but recommended)

The installer checks all of these and warns about anything missing (it won't crash).

---

## Install (one command)

```bash
git clone https://github.com/orelsv/claude-skills
cd claude-skills/bootstrap
./install.sh
```

### Customise the locations (optional)

```bash
VAULT_DIR="$HOME/mybrain" FS_MCP_DIR="$HOME/work" ./install.sh
```

| Variable | Default | Meaning |
|----------|---------|---------|
| `VAULT_DIR` | `~/vault_claude` | where the Obsidian vault lives |
| `FS_MCP_DIR` | `~/Documents` | root folder the filesystem MCP server may read |
| `NOTION_TOKEN` | *(unset)* | if set, a Notion MCP server is added using it |
| `DRY_RUN` | `0` | `1` = print actions, change nothing |

The installer **backs up** any existing `~/.claude/settings.json` and `CLAUDE.md`
(`.bak-<timestamp>`) and **never overwrites** an existing vault's notes.

Preview first if you like:

```bash
DRY_RUN=1 ./install.sh
```

---

## After install — manual steps

1. **Edit your profile:** open `~/.claude/CLAUDE.md` and replace every `[BRACKET]`
   placeholder (field, language, stack, level).
2. **Notion (optional):** get an integration token from
   <https://www.notion.so/my-integrations>, then:
   ```bash
   export NOTION_TOKEN="ntn_your_token"
   ./install.sh          # re-run: it injects the Notion MCP server
   ```
   Never commit this token.
3. **Azure:** `az login` once, so the `azure` MCP server can reach *your* subscription.
4. **Obsidian:** open the vault → Settings → Community plugins → enable → install
   **Local Images Plus** (already listed). Reload the Graph view to apply the
   `-path:logs` filter (logs stay out of the knowledge graph).
5. **superpowers:** just launch `claude` once — the plugin installs itself
   (it is enabled in `settings.json`).

### Optional extras (not bundled)
- **ui-ux-pro-max** skill — needs the 21st.dev *magic* MCP server.
- **oscan** — self-assessment security scanner: `pipx install oscan`.

---

## Verify

```bash
claude                 # start it; /save and /start should be listed
ls ~/.claude/skills    # the skills above
ls "$VAULT_DIR/wiki"   # the 8 category folders
```

In Claude Code, type `/start` — it should read the vault index and report a clean state.

---

## Uninstall / roll back
Restore the timestamped backups the installer made:

```bash
cp ~/.claude/settings.json.bak-* ~/.claude/settings.json
cp ~/.claude/CLAUDE.md.bak-*     ~/.claude/CLAUDE.md
```

Skills and commands are plain folders/files under `~/.claude/` — delete what you don't want.
