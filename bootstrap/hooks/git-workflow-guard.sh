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
# Adapted from CyberstepsDE/VibeEngineering. Every defect below was found by
# RUNNING the guard, never by reading it - three rounds so far, and rounds two
# and three each found defects introduced by the round before:
#
#   1. FALSE POSITIVES on the whole payload. The original matched `git ...
#      commit` against the entire hook payload, so `git log --grep=commit` was
#      blocked - as was a plain `ls -la` whose *description* mentioned
#      committing. Fixed by extracting .tool_input.command with jq and matching
#      the git SUBCOMMAND, not a word in text.
#
#   2. ONE BRANCH NAME. The original compared against the literal "main", so a
#      repository on `master` got no protection at all. Fixed by resolving the
#      repository's own default branch from origin/HEAD.
#
#   3. TEXT-SCRAPED DIRECTORY (round two). The directory was pulled out of the
#      whole command line with sed, so an ordinary commit message that merely
#      CONTAINED a path walked past the guard: `git commit -m "fix the cd /tmp
#      path"` resolved to /tmp, `git -C /tmp rev-parse` failed, and the commit
#      landed on the default branch. The inverse happened too - `git -C
#      "$T/repo" commit` was judged against the wrong repository. Fixed: the
#      directory now comes only from git's OWN -C/--git-dir/--work-tree tokens
#      or from a real `cd` segment.
#
#   4. QUOTES AND HEREDOCS IGNORED (round two). Segments were cut with
#      `tr ';|&'`, blind to quoting, so honest work was refused:
#      `sed -e "s|@@|git commit|g"`, `echo "a; git commit"`, and writing any
#      document whose heredoc body mentions committing. Fixed by a quote-aware
#      scanner that also skips heredoc bodies.
#
#   5. THE ROUND-TWO FIXES OVERSHOT (round three). "Cannot resolve the
#      directory, so allow" is earned for `git -C X` - X is where git actually
#      runs. Applying it to `cd` as well silently un-guarded three ordinary
#      shapes: `cd ~/proj && git commit` (a tilde is expandable), `cd "$REPO"
#      && git commit`, and `cd /typo; git commit` (the cd fails and the commit
#      runs HERE). An unresolvable `cd` now falls back to the current
#      directory; only an explicit `git -C` still yields.
#
#      The round-two scanner also missed `<< EOF` written with a space, and
#      reset its quote state on every line, so a multi-line `printf "...git
#      commit..."` was still refused - the very defect round two claimed to fix.
#
#   6. IT COULD OUTLAST ITS OWN TIMEOUT (round three). The scanner is O(n^2) in
#      awk: 300k characters measured at 9.9s against a 10s hook timeout, which
#      hands the fail-open decision to the platform. Capped at 64k.
#
# Known limits, stated rather than hidden: this reads a command line, so a
# commit reached through an alias, a shell function, a script file, or a command
# substitution is not seen. A repository whose default branch is neither
# main/master/trunk AND whose origin/HEAD is unset gets no protection. It is a
# guardrail against the ordinary accident, not a sandbox against intent.
#
# Tests: ./test-git-workflow-guard.sh
# ---------------------------------------------------------------------------

set -uo pipefail

payload=$(cat)

# No jq, no reliable parse -> allow. See "fails open" above.
command -v jq >/dev/null 2>&1 || exit 0

cmd=$(printf '%s' "$payload" | jq -r '.tool_input.command // empty' 2>/dev/null) || exit 0
[ -n "$cmd" ] || exit 0

# The scanner below builds its segment one character at a time, which awk does
# in O(n^2): measured here, 150k characters take 2.1s and 300k take 9.9s - and
# templates/settings.json gives this hook a 10s timeout. Past that the PLATFORM
# decides what happens to the tool call, not this script, which breaks the
# fail-open promise above. A one-line command that big is rare (a base64 blob,
# a long `python3 -c`) and never a commit, so stop looking rather than stall.
[ "${#cmd}" -le 65536 ] || exit 0

# --- cut the command line into segments that are really commands -------------
# A quote-aware scanner. Separators (; | & and parentheses) split only OUTSIDE
# quotes, and a heredoc body is skipped entirely - it is data somebody is
# writing, not a command they are running. Without this, `sed "s|x|git commit|"`
# and every document that mentions committing get refused.
segments_of() {
  printf '%s\n' "$1" | awk '
    function flush(  s) {
      s = seg; gsub(/^[ \t]+|[ \t]+$/, "", s)
      if (s != "") print s
      seg = ""
    }
    {
      if (hd != "") {                          # inside a heredoc body
        t = $0; sub(/^[ \t]+/, "", t)
        if (t == hd) hd = ""
        next
      }
      # A quote opened on an earlier line is STILL OPEN: keep filling the same
      # segment rather than starting a new one. Without this, every line of a
      # multi-line string looks like its own command, and a `printf "...\ngit
      # commit ...\n..."` of instructions gets refused.
      if (q == "") { seg = "" } else { seg = seg " " }
      n = length($0)
      for (i = 1; i <= n; i++) {
        c = substr($0, i, 1)
        if (q != "") {
          # inside double quotes a backslash escapes the next character; inside
          # single quotes it is literal, so only the double-quote case applies
          if (q == "\"" && c == "\\") { seg = seg c substr($0, i+1, 1); i++; continue }
          if (c == q) q = ""
          seg = seg c
          continue
        }
        if (c == "\\") { seg = seg c substr($0, i+1, 1); i++; continue }
        if (c == "\"" || c == "'"'"'") { q = c; seg = seg c; continue }
        if (c == "<" && substr($0, i+1, 1) == "<") {
          j = i + 2
          if (substr($0, j, 1) == "-") j++
          if (substr($0, j, 1) == "<") { i = j; continue }   # <<< here-string
          while (j <= n && substr($0, j, 1) ~ /[ \t]/) j++   # `<< EOF` is legal bash
          w = ""; qc = substr($0, j, 1)
          if (qc == "\"" || qc == "'"'"'") {
            j++
            while (j <= n && substr($0, j, 1) != qc) { w = w substr($0, j, 1); j++ }
            j++
          } else {
            while (j <= n && substr($0, j, 1) ~ /[A-Za-z0-9_.-]/) { w = w substr($0, j, 1); j++ }
          }
          # `$((1 << 3))` is arithmetic. A delimiter that is all digits would
          # make the guard blind to everything after it, so it is not one.
          if (w != "" && w !~ /^[0-9]+$/) hd = w
          i = j - 1
          continue
        }
        if (c == ";" || c == "|" || c == "&" || c == "(" || c == ")") { flush(); continue }
        seg = seg c
      }
      if (q == "") flush()
    }
    END { if (seg != "") flush() }             # unterminated quote at end of input
  '
}

unquote() {
  local t="$1"
  t=${t#\"}; t=${t%\"}
  t=${t#\'}; t=${t%\'}
  printf '%s' "$t"
}

# --- which git subcommand does this segment invoke, and in which directory? --
# Walks tokens: skips leading env assignments and wrappers, finds `git`, then
# reads git's own global options - so a directory is only believed when GIT was
# told it, never because the string appeared somewhere in a commit message.
GIT_SUB=""; GIT_DIR=""; GIT_DIR_SET=0
parse_git_segment() {
  local seg="$1" tok val seen_git=0
  GIT_SUB=""; GIT_DIR=""; GIT_DIR_SET=0
  set -f
  # shellcheck disable=SC2086  # deliberate word splitting: we want tokens
  set -- $seg
  set +f
  while [ $# -gt 0 ]; do
    tok=$(unquote "$1"); shift
    if [ "$seen_git" -eq 0 ]; then
      case "$tok" in
        '{'|'!') continue ;;                           # group / negation
        sudo|command|env|nice|time|nohup) continue ;;  # wrappers
        *=*) continue ;;                               # leading env assignment
        git|*/git|git.exe) seen_git=1; continue ;;
        *) return 1 ;;                                 # not a git call
      esac
    fi
    case "$tok" in
      -C|--work-tree|--namespace|--git-dir)
        [ $# -gt 0 ] || return 1
        val=$(unquote "$1"); shift
        case "$tok" in
          -C|--work-tree) GIT_DIR="$val";        GIT_DIR_SET=1 ;;
          --git-dir)      GIT_DIR="${val%/.git}"; GIT_DIR_SET=1 ;;
        esac
        continue ;;
      --work-tree=*) GIT_DIR="${tok#--work-tree=}";  GIT_DIR_SET=1; continue ;;
      --git-dir=*)   val="${tok#--git-dir=}"
                     GIT_DIR="${val%/.git}";         GIT_DIR_SET=1; continue ;;
      -c|--exec-path) [ $# -gt 0 ] && shift; continue ;;
      -*) continue ;;                                  # --no-pager, ...
      *) GIT_SUB="$tok"; return 0 ;;                   # the subcommand
    esac
  done
  return 1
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

# --- walk the segments in order ----------------------------------------------
# `cd <dir>` sets the directory for the segments that follow it. A commit
# outranks a push: `git push && git commit` must be judged as a commit.
cd_dir=""; commit_found=0; commit_dir=""; commit_explicit=0; push_found=0
while IFS= read -r segment; do
  [ -n "$segment" ] || continue
  case "$segment" in
    cd|cd\ *|cd$'\t'*)
      set -f
      # shellcheck disable=SC2086
      set -- $segment
      set +f
      if [ $# -ge 2 ]; then
        cd_dir=$(unquote "$2")
        case "$cd_dir" in                      # `cd ~/proj` is an ordinary shape
          '~')   cd_dir="$HOME" ;;
          '~/'*) cd_dir="$HOME/${cd_dir#\~/}" ;;
        esac
      fi
      continue ;;
  esac
  parse_git_segment "$segment" || continue
  case "$GIT_SUB" in
    commit)
      commit_found=1
      commit_explicit="$GIT_DIR_SET"
      if [ "$GIT_DIR_SET" -eq 1 ]; then commit_dir="$GIT_DIR"; else commit_dir="$cd_dir"; fi
      break ;;
    push) push_found=1 ;;
  esac
done < <(segments_of "$cmd")

# --- git push: remind, never block -------------------------------------------
if [ "$commit_found" -eq 0 ]; then
  [ "$push_found" -eq 1 ] || exit 0
  cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"Before this push: have BOTH review passes read this branch - the reviewer agent (logic) and the security-reviewer agent (security holes only), or an independent second tool? Neither one is the author. A push without review is a choice, not an accident."}}
JSON
  exit 0
fi

# --- git commit: block on the default branch ---------------------------------
# Where the commit lands, and what to do when that cannot be established:
#
#   git -C X commit   X is where git RUNS. If X does not exist here - an
#                     unexpanded $VAR, a path from another machine - the
#                     repository is genuinely unknown, so we do not judge it.
#   cd X && commit    NOT the same. If the cd fails the commit runs in the
#                     CURRENT directory, and if the chain aborts nothing runs
#                     at all. Both are safe to judge here, so an unresolvable
#                     cd falls back to the current directory rather than
#                     giving up - treating it as unknown silently un-guarded
#                     `cd "$REPO" && git commit` and `cd /typo; git commit`.
if [ "$commit_explicit" -eq 1 ]; then
  [ -d "$commit_dir" ] || exit 0
  dir="$commit_dir"
elif [ -n "$commit_dir" ] && [ -d "$commit_dir" ]; then
  dir="$commit_dir"
else
  dir=$(pwd)
fi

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
