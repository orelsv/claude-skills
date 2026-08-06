#!/usr/bin/env bash
#
# PreToolUse[Bash] guard for the git workflow. Two jobs, one command parser:
#
#   git commit  on the repository's DEFAULT branch  -> BLOCKED (exit 2)
#   git push    anywhere                            -> a review reminder is
#                                                      injected into context
#
# Work belongs on a short-lived branch, and nothing merges on the word of the
# mind that wrote it. The commit half is a real mechanism. The push half only
# reminds - skipping review is a choice you make, not something this prevents.
# Honesty about what a guard actually covers is part of the guard.
#
# EXIT CODES MATTER: in Claude Code hooks, ONLY exit 2 blocks the tool call.
# Exit 1 is a non-blocking error and the action proceeds anyway. This script
# FAILS OPEN everywhere: a payload it cannot parse must never become an
# unexplained refusal.
#
# ---------------------------------------------------------------------------
# Adapted from CyberstepsDE/VibeEngineering, with two defects fixed. Both were
# found by TESTING the guard, not by reading it:
#
#   1. FALSE POSITIVES. The original matched `git ... commit` against the WHOLE
#      hook payload, so the read-only command `git log --oneline --grep=commit`
#      was blocked with exit 2 - as was any command whose *description* field
#      merely mentioned committing (verified: plain `ls -la` was refused).
#      A guard that blocks honest work is as damaging as the hole it closes.
#      Fixed by extracting .tool_input.command with jq first, then matching the
#      git SUBCOMMAND rather than searching for the word anywhere in the text.
#
#   2. ONE BRANCH NAME. The original compared against the literal string "main",
#      so a repository whose default branch is `master` got no protection at all
#      (verified: exit 0). Fixed by resolving the repository's own default
#      branch from origin/HEAD, with a name list as the fallback.
#
# Known limits, stated rather than hidden: this reads a command line, so a
# commit reached through an alias, a shell function, a script file, or a command
# substitution is not seen. It is a guardrail, not a sandbox.
#
# Tests: ./test-git-workflow-guard.sh
# ---------------------------------------------------------------------------

set -uo pipefail

payload=$(cat)

# No jq, no reliable parse -> allow. See "fails open" above.
command -v jq >/dev/null 2>&1 || exit 0

cmd=$(printf '%s' "$payload" | jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
[ -n "$cmd" ] || exit 0

# --- which git subcommand, if any, does this segment invoke? -----------------
# Tokenise and walk: skip leading env assignments and wrappers, find `git`, skip
# git's global options, then print the FIRST subcommand token. Matching the
# subcommand - rather than searching the text for a word - is what keeps
# `git commit-graph` and `git log --grep=commit` out of it.
git_subcommand_of() {
  local seg="$1" tok seen_git=0
  # shellcheck disable=SC2086  # deliberate word splitting: we want tokens
  set -- $seg
  while [ $# -gt 0 ]; do
    tok=$1; shift
    if [ "$seen_git" -eq 0 ]; then
      case "$tok" in
        '('|'{'|'!') continue ;;                       # subshell / group / negation
        sudo|command|env|nice|time|nohup) continue ;;  # wrappers
        *=*) continue ;;                               # leading env assignment
        git|*/git|git.exe) seen_git=1; continue ;;
        *) return 1 ;;                                 # segment does not start a git call
      esac
    fi
    case "$tok" in
      -C|-c|--git-dir|--work-tree|--namespace|--exec-path)
        [ $# -gt 0 ] && shift                          # option takes a separate value
        continue ;;
      -*) continue ;;                                  # --git-dir=x, --no-pager, ...
      *) printf '%s' "$tok"; return 0 ;;               # the subcommand
    esac
  done
  return 1
}

# --- which working directory would the command run in? -----------------------
resolve_dir() {
  local line="$1" dir=""
  # git -C <dir>  (also -C=<dir>)
  dir=$(printf '%s' "$line" | sed -n 's/.*[[:space:]]-C[[:space:]=]*\([^ "'"'"';|&]*\).*/\1/p' | awk 'NR==1')
  if [ -n "$dir" ] && [ -d "$dir" ]; then printf '%s' "$dir"; return; fi
  # git --git-dir=<dir>/.git  -> the repository is its parent
  dir=$(printf '%s' "$line" | sed -n 's/.*--git-dir[[:space:]=]*\([^ "'"'"';|&]*\).*/\1/p' | awk 'NR==1')
  if [ -n "$dir" ]; then
    dir=${dir%/.git}
    if [ -d "$dir" ]; then printf '%s' "$dir"; return; fi
  fi
  # --work-tree=<dir>
  dir=$(printf '%s' "$line" | sed -n 's/.*--work-tree[[:space:]=]*\([^ "'"'"';|&]*\).*/\1/p' | awk 'NR==1')
  if [ -n "$dir" ] && [ -d "$dir" ]; then printf '%s' "$dir"; return; fi
  # a leading `cd <dir> && ...`
  dir=$(printf '%s' "$line" | sed -n 's/.*[[:space:]]*cd[[:space:]]\{1,\}\([^ "'"'"';|&]*\).*/\1/p' | awk 'NR==1')
  if [ -n "$dir" ] && [ -d "$dir" ]; then printf '%s' "$dir"; return; fi
  # nothing named a directory: the shell's own working directory
  printf '%s' "$(pwd)"
}

# --- the repository's own default branch, not a guessed name -----------------
# Only origin/HEAD is authoritative. `init.defaultBranch` is deliberately NOT
# consulted: it says what name NEW repositories get on this machine, a different
# question - a machine configured with `main` would leave a repo on `master`
# unprotected, which is the exact defect this file exists to fix.
default_branch_of() {
  local ref
  ref=$(git -C "$1" symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)
  [ -n "$ref" ] && printf '%s' "${ref#origin/}"
}

# --- walk the command's segments ---------------------------------------------
# tr maps every separator to a newline: `;` `|` and `&`. `&&` and `||` become
# two newlines, which is harmless.
found=""
while IFS= read -r segment; do
  [ -n "${segment// /}" ] || continue
  sub=$(git_subcommand_of "$segment") || continue
  case "$sub" in
    commit|push) found="$sub"; break ;;
  esac
done < <(printf '%s\n' "$cmd" | tr ';|&' '\n\n\n')

[ -n "$found" ] || exit 0

# --- git push: remind, never block -------------------------------------------
if [ "$found" = "push" ]; then
  cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"Before this push: have BOTH review passes read this branch - the reviewer agent (logic) and the security-reviewer agent (security holes only), or an independent second tool? Neither one is the author. A push without review is a choice, not an accident."}}
JSON
  exit 0
fi

# --- git commit: block on the default branch ---------------------------------
dir=$(resolve_dir "$cmd")
branch=$(git -C "$dir" rev-parse --abbrev-ref HEAD 2>/dev/null) || exit 0
[ -n "$branch" ] || exit 0

protected=$(default_branch_of "$dir")
if [ -n "$protected" ]; then
  [ "$branch" = "$protected" ] || exit 0
else
  case "$branch" in
    main|master|trunk) protected="$branch" ;;
    *) exit 0 ;;
  esac
fi

echo "BLOCKED: HEAD in $dir is on '$protected', the default branch - work belongs on a branch." 1>&2
echo "Run: git switch -c <branch-name>   then commit." 1>&2
exit 2
