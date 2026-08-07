#!/usr/bin/env bash
#
# Bootstrap installer for a Claude Code + Obsidian knowledge-vault setup.
# Installs: global profile, settings.json, custom skills + slash commands,
# MCP servers (azure, filesystem), a Stop hook, and an Obsidian vault skeleton.
#
# NO secrets are shipped. Notion/other tokens are added by you afterwards.
#
# Usage:
#   ./install.sh                       # uses defaults below
#   VAULT_DIR=~/mybrain ./install.sh   # override the vault location
#   FS_MCP_DIR=~/work ./install.sh     # override the filesystem-MCP root
#   DRY_RUN=1 ./install.sh             # show what would happen, change nothing
#
set -euo pipefail

# ---------- configuration (override via env) ----------
VAULT_DIR="${VAULT_DIR:-$HOME/vault_claude}"
FS_MCP_DIR="${FS_MCP_DIR:-$HOME/Documents}"
CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
DRY_RUN="${DRY_RUN:-0}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TPL="$SCRIPT_DIR/templates"
GH_REPO="https://github.com/orelsv/claude-skills"   # source for skills if run standalone

# ---------- pretty output ----------
c_head=$'\033[1;36m'; c_ok=$'\033[1;32m'; c_warn=$'\033[1;33m'; c_err=$'\033[1;31m'; c_off=$'\033[0m'
log()  { printf '%s▶ %s%s\n' "$c_head" "$*" "$c_off"; }
ok()   { printf '%s  ✓ %s%s\n' "$c_ok" "$*" "$c_off"; }
warn() { printf '%s  ! %s%s\n' "$c_warn" "$*" "$c_off"; }
# do_ runs a real command as an argv list - NO shell, NO eval. This used to be
# `eval "$*"`, and filenames were interpolated into that string: a directory
# named `$(touch${IFS}pwned)` under skills/ executed on install, so merging a
# pull request whose diff looked like harmless markdown was arbitrary code
# execution. Proved with a canary, fixed by deletion rather than by escaping.
do_()  { if [ "$DRY_RUN" = "1" ]; then printf '   (dry-run) %s\n' "$*"; else "$@"; fi; }
# For the few places that genuinely need shell (a redirect, a brace expansion).
# Nothing derived from a filename may reach these.
say()  { [ "$DRY_RUN" = "1" ] && printf '   (dry-run) %s\n' "$*"; return 0; }
# ok() states a fact that is true either way ("git present"). did() claims work
# was DONE, so it must stay silent in a dry run - a "✓ installed" for a file
# nobody wrote is the exact failure this whole repo argues against.
did()  { [ "$DRY_RUN" = "1" ] || ok "$*"; }

# sed that renders our placeholders into real paths
render() { sed -e "s|__VAULT_DIR__|$VAULT_DIR|g" \
               -e "s|__CLAUDE_DIR__|$CLAUDE_DIR|g" \
               -e "s|__FS_MCP_DIR__|$FS_MCP_DIR|g" "$1"; }

echo
log "Claude Code + Obsidian bootstrap"
echo "   VAULT_DIR   = $VAULT_DIR"
echo "   FS_MCP_DIR  = $FS_MCP_DIR"
echo "   CLAUDE_DIR  = $CLAUDE_DIR"
[ "$DRY_RUN" = "1" ] && warn "DRY-RUN mode — nothing will be written"
echo

# ---------- 0. prerequisites ----------
log "Checking prerequisites"
have() { command -v "$1" >/dev/null 2>&1; }
have claude  && ok "claude (Claude Code) present" || warn "claude MISSING — install: https://claude.com/claude-code"
have node    && ok "node/npx present"             || warn "node MISSING — needed for npx-based MCP servers (azure, filesystem)"
have git     && ok "git present"                  || warn "git MISSING — needed to fetch skills when run standalone"
have jq      && ok "jq present"                    || warn "jq MISSING — the daily-log hook needs /usr/bin/jq (macOS: brew install jq)"
have python3 && ok "python3 present"              || warn "python3 MISSING — some skills use it"
echo

# ---------- 1. backup existing config ----------
log "Backing up existing Claude config (if any)"
STAMP="$(date +%Y%m%d-%H%M%S)"
for f in settings.json CLAUDE.md; do
  if [ -e "$CLAUDE_DIR/$f" ]; then
    do_ cp "$CLAUDE_DIR/$f" "$CLAUDE_DIR/$f.bak-$STAMP"
    did "backed up $f → $f.bak-$STAMP"
  fi
done
echo

# ---------- 2. locate the skills source ----------
log "Locating custom skills"
SKILLS_SRC=""
if [ -d "$REPO_ROOT/skills" ]; then
  SKILLS_SRC="$REPO_ROOT/skills"
  ok "using local repo skills: $SKILLS_SRC"
else
  TMP="$(mktemp -d)"
  warn "no local skills/ — cloning $GH_REPO"
  do_ git clone --depth 1 "$GH_REPO" "$TMP/repo"
  SKILLS_SRC="$TMP/repo/skills"
fi

# ---------- 3. install skills ----------
log "Installing skills → $CLAUDE_DIR/skills"
do_ mkdir -p "$CLAUDE_DIR/skills"
if [ -d "$SKILLS_SRC" ]; then
  for s in "$SKILLS_SRC"/*/; do
    s="${s%/}"                 # strip trailing slash so cp copies the folder, not its contents
    name="$(basename "$s")"
    do_ rm -rf "$CLAUDE_DIR/skills/$name"
    do_ cp -R "$s" "$CLAUDE_DIR/skills/$name"
    did "skill: $name"
  done
fi
# the small Obsidian-assistant skill ships in templates/
do_ cp "$TPL/obsidian.md" "$CLAUDE_DIR/skills/obsidian.md"
did "skill: obsidian.md"
echo

# ---------- 3b. install rules (load-on-demand agent instructions) ----------
log "Installing rules → $CLAUDE_DIR/rules"
do_ mkdir -p "$CLAUDE_DIR/rules"
RULES_SRC="$REPO_ROOT/rules"
[ -d "$RULES_SRC" ] || RULES_SRC="${TMP:-}/repo/rules"
if [ -d "$RULES_SRC" ]; then
  for r in "$RULES_SRC"/*.md; do
    [ -f "$r" ] || continue
    name="$(basename "$r")"
    [ "$name" = "README.md" ] && continue    # index for humans; the profile carries it for the agent
    do_ cp "$r" "$CLAUDE_DIR/rules/$name"
    did "rule: ${name%.md}"
  done
fi
echo

# ---------- 3c. install review agents ----------
log "Installing agents → $CLAUDE_DIR/agents"
do_ mkdir -p "$CLAUDE_DIR/agents"
AGENTS_SRC="$REPO_ROOT/agents"
[ -d "$AGENTS_SRC" ] || AGENTS_SRC="${TMP:-}/repo/agents"
if [ -d "$AGENTS_SRC" ]; then
  for a in "$AGENTS_SRC"/*.md; do
    [ -f "$a" ] || continue
    name="$(basename "$a")"
    [ "$name" = "README.md" ] && continue    # docs for humans, not an agent definition
    do_ cp "$a" "$CLAUDE_DIR/agents/$name"
    did "agent: ${name%.md}"
  done
fi
echo

# ---------- 4. install slash commands (/save, /start, /grill-me) ----------
log "Installing slash commands → $CLAUDE_DIR/commands"
do_ mkdir -p "$CLAUDE_DIR/commands"
CMD_SRC="$REPO_ROOT/commands"
[ -d "$CMD_SRC" ] || CMD_SRC="${TMP:-}/repo/commands"
if [ -d "$CMD_SRC" ]; then
  for cmd in save start grill-me; do
    if [ -f "$CMD_SRC/$cmd.md" ]; then
      # point the vault path at the chosen location; genericise the example project name
      say "sed $CMD_SRC/$cmd.md → $CLAUDE_DIR/commands/$cmd.md"
      [ "$DRY_RUN" = "1" ] || sed -e "s|/Users/orel/vault_claude|$VAULT_DIR|g" \
                                  -e "s|okx-options-assistant|my-app|g" \
                                  "$CMD_SRC/$cmd.md" > "$CLAUDE_DIR/commands/$cmd.md"
      did "command: /$cmd"
    fi
  done
fi
echo

# ---------- 5. settings.json ----------
log "Writing settings.json"
if [ "$DRY_RUN" != "1" ]; then
  render "$TPL/settings.json" > "$CLAUDE_DIR/settings.json"
  # optional: inject a Notion MCP server ONLY if you exported NOTION_TOKEN yourself
  if [ -n "${NOTION_TOKEN:-}" ] && have jq; then
    tmp="$(mktemp)"
    jq --arg t "$NOTION_TOKEN" \
       '.mcpServers.notionApi = {command:"npx", args:["-y","@notionhq/notion-mcp-server"], env:{NOTION_TOKEN:$t}}' \
       "$CLAUDE_DIR/settings.json" > "$tmp" && mv "$tmp" "$CLAUDE_DIR/settings.json"
    did "settings.json written (Notion MCP included from \$NOTION_TOKEN)"
  else
    did "settings.json written (no Notion token — add it later, see README)"
  fi
else
  say "render settings.json → $CLAUDE_DIR/settings.json"
fi
echo

# ---------- 6. global profile ----------
log "Writing global profile → $CLAUDE_DIR/CLAUDE.md"
say "render global-CLAUDE.md → $CLAUDE_DIR/CLAUDE.md"
[ "$DRY_RUN" = "1" ] || render "$TPL/global-CLAUDE.md" > "$CLAUDE_DIR/CLAUDE.md"
did "profile written — EDIT IT to replace the [BRACKET] placeholders"
echo

# ---------- 7. Stop hook ----------
log "Installing daily-log hook → $CLAUDE_DIR/hooks"
do_ mkdir -p "$CLAUDE_DIR/hooks"
if [ "$DRY_RUN" != "1" ]; then
  render "$SCRIPT_DIR/hooks/fill-daily-log.sh" > "$CLAUDE_DIR/hooks/fill-daily-log.sh"
  chmod +x "$CLAUDE_DIR/hooks/fill-daily-log.sh"
fi
did "hook installed"
echo

# ---------- 7a. git workflow guard (PreToolUse) ----------
# Blocks a commit on the default branch; reminds about review on push.
log "Installing git workflow guard → $CLAUDE_DIR/hooks"
have jq || warn "jq MISSING — the guard fails OPEN without it (it will never block)"
if [ "$DRY_RUN" != "1" ]; then
  cp "$SCRIPT_DIR/hooks/git-workflow-guard.sh" "$CLAUDE_DIR/hooks/git-workflow-guard.sh"
  chmod +x "$CLAUDE_DIR/hooks/git-workflow-guard.sh"
  # its own test suite travels with it - a guard nobody can re-test is a guess
  cp "$SCRIPT_DIR/hooks/test-git-workflow-guard.sh" "$CLAUDE_DIR/hooks/test-git-workflow-guard.sh"
  chmod +x "$CLAUDE_DIR/hooks/test-git-workflow-guard.sh"
fi
did "guard installed (self-test: $CLAUDE_DIR/hooks/test-git-workflow-guard.sh)"
echo

# ---------- 7b. Git pre-commit secret scanner (gitleaks) ----------
# Protects this repo clone from accidentally committing secrets.
if [ -d "$REPO_ROOT/.git" ]; then
  log "Installing gitleaks pre-commit hook → $REPO_ROOT/.git/hooks/pre-commit"
  if ! command -v gitleaks >/dev/null 2>&1; then
    warn "gitleaks MISSING — hook installed but will no-op until you: brew install gitleaks"
  fi
  if [ "$DRY_RUN" != "1" ]; then
    cp "$SCRIPT_DIR/hooks/git-pre-commit.sh" "$REPO_ROOT/.git/hooks/pre-commit"
    chmod +x "$REPO_ROOT/.git/hooks/pre-commit"
  fi
  did "pre-commit secret scanner installed"
  echo
fi

# ---------- 8. Obsidian vault skeleton ----------
log "Seeding Obsidian vault → $VAULT_DIR"
if [ -f "$VAULT_DIR/wiki/index.md" ]; then
  warn "vault already has wiki/index.md — leaving vault content untouched (safe)"
else
  for d in azure-cloud-security soc-blue-team devsecops networking-fundamentals \
           linux-bash python-security certifications tools projects; do
    do_ mkdir -p "$VAULT_DIR/wiki/$d"
  done
  do_ mkdir -p "$VAULT_DIR/logs" "$VAULT_DIR/raw" "$VAULT_DIR/memory"
  if [ "$DRY_RUN" != "1" ]; then
    render "$TPL/vault-CLAUDE.md" > "$VAULT_DIR/CLAUDE.md"
    cp "$TPL/vault-index.md"   "$VAULT_DIR/wiki/index.md"
    cp "$TPL/logs-TEMPLATE.md" "$VAULT_DIR/logs/TEMPLATE.md"
  fi
  did "vault folders, CLAUDE.md, wiki/index.md, logs/TEMPLATE.md created"
fi
# Obsidian app config (safe to write; won't clobber notes)
do_ mkdir -p "$VAULT_DIR/.obsidian"
if [ "$DRY_RUN" != "1" ]; then
  cp "$TPL/obsidian/graph.json"              "$VAULT_DIR/.obsidian/graph.json"
  cp "$TPL/obsidian/core-plugins.json"       "$VAULT_DIR/.obsidian/core-plugins.json"
  cp "$TPL/obsidian/community-plugins.json"  "$VAULT_DIR/.obsidian/community-plugins.json"
fi
did "Obsidian config written (graph filter -path:logs, core plugins, community plugin list)"
echo

# ---------- done ----------
log "Done. Manual steps that cannot be automated:"
cat <<EOF
   1. Edit  $CLAUDE_DIR/CLAUDE.md  — replace every [BRACKET] with your details.
   2. Notion MCP (optional): export your own token and re-run, or add it by hand:
        export NOTION_TOKEN="ntn_xxx"   &&   ./install.sh
      (never commit that token anywhere).
   3. Azure MCP: run  az login  once so the azure server can reach your subscription.
   4. Obsidian: open the vault, enable community plugins, install "Local Images Plus"
      (already listed in community-plugins.json — Obsidian will offer to install it).
   5. superpowers plugin installs automatically on the next  claude  launch
      (it is enabled in settings.json). Just start Claude Code once.
   6. Optional extras (not bundled):
        - ui-ux-pro-max skill (needs the 21st.dev "magic" MCP)
        - oscan security scanner:  pipx install oscan   (or see its own repo)

   Verify:
     claude               # start it, then /start, /save and /grill-me should exist
     ls $CLAUDE_DIR/skills
     ls $CLAUDE_DIR/rules     # 5 load-on-demand rule files
     ls $CLAUDE_DIR/agents    # reviewer, security-reviewer, researcher, ux-reviewer
     ls "$VAULT_DIR/wiki"
     $CLAUDE_DIR/hooks/test-git-workflow-guard.sh   # 51 cases, should all pass
EOF
echo
