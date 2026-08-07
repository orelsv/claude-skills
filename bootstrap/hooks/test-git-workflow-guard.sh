#!/usr/bin/env bash
#
# Tests for git-workflow-guard.sh.
#
# A guard nobody tested is a guard nobody knows the shape of. Both defects fixed
# in that hook were found by running it, not by reading it - so it ships with the
# cases that prove they stay fixed.
#
# Usage:  ./test-git-workflow-guard.sh
# Exit 0 = all cases pass.

set -uo pipefail

HOOK="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/git-workflow-guard.sh"
[ -f "$HOOK" ] || { echo "hook not found: $HOOK"; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
pass=0; fail=0

# --- fixtures ----------------------------------------------------------------
git init -q --bare "$TMP/origin"
git init -q -b main "$TMP/on-main"
git -C "$TMP/on-main" commit -q --allow-empty -m init
git -C "$TMP/on-main" remote add origin "$TMP/origin"
git -C "$TMP/on-main" push -q origin main
git -C "$TMP/on-main" remote set-head origin main >/dev/null 2>&1

git init -q -b master "$TMP/on-master"          # no remote at all
git -C "$TMP/on-master" commit -q --allow-empty -m init

git init -q -b main "$TMP/on-feature"
git -C "$TMP/on-feature" commit -q --allow-empty -m init
git -C "$TMP/on-feature" switch -q -c feature/x

git clone -q "$TMP/on-main" "$TMP/stale-master" 2>/dev/null
git -C "$TMP/stale-master" switch -q -c master  # 'master' that is NOT the default

record() { # record <ok|no> <label> <detail>
  if [ "$1" = ok ]; then pass=$((pass + 1)); printf '  ok    %s\n' "$2"
  else fail=$((fail + 1)); printf '  FAIL  %s%s\n' "$2" "$3"; fi
}

# check <BLOCK|ALLOW> <cwd> <json-payload> <label>
check() {
  local expect=$1 cwd=$2 json=$3 label=$4 rc verdict
  ( cd "$cwd" && printf '%s' "$json" | bash "$HOOK" ) >/dev/null 2>&1
  rc=$?
  # ALLOW means exit 0 DELIBERATELY. Treating every non-2 exit as ALLOW made a
  # hook replaced by `exit 1` score 17 of 31 - the suite proved the BLOCK half
  # and nothing else. A crash is its own verdict and matches no expectation.
  case "$rc" in
    2) verdict=BLOCK ;;
    0) verdict=ALLOW ;;
    *) verdict=CRASH ;;
  esac
  if [ "$verdict" = "$expect" ]; then record ok "$(printf '%-5s %s' "$verdict" "$label")"
  else record no "$label" "$(printf ' - expected %s, got %s (exit %s)' "$expect" "$verdict" "$rc")"; fi
}

# check_reminder <yes|no> <cwd> <json-payload> <label>
check_reminder() {
  local expect=$1 cwd=$2 json=$3 label=$4 out got
  out=$( cd "$cwd" && printf '%s' "$json" | bash "$HOOK" 2>/dev/null )
  case "$out" in *additionalContext*) got=yes ;; *) got=no ;; esac
  if [ "$got" = "$expect" ]; then record ok "$(printf 'remind=%-3s %s' "$got" "$label")"
  else record no "$label" "$(printf ' - expected remind=%s, got %s' "$expect" "$got")"; fi
}

echo "Blocks a real commit on the default branch:"
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git commit -m x"}}'                       'git commit'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git commit -am wip"}}'                    'git commit -am'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"npm test && git commit -m x"}}'           'chained after &&'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"npm test; git commit -m x"}}'             'chained after ;'
check BLOCK "$TMP/on-main" "{\"tool_input\":{\"command\":\"cd $TMP/on-main && git commit -m x\"}}" 'leading cd'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"GIT_AUTHOR_NAME=x git commit -m y"}}'     'leading env assignment'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git --no-pager commit -m x"}}'            'global flag before subcommand'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git -c user.name=x commit -m y"}}'        'git -c k=v commit'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git commit -F- <<EOF\nmsg\nEOF"}}'        'heredoc message'
check BLOCK "$TMP/on-feature" "{\"tool_input\":{\"command\":\"git -C $TMP/on-main commit -m x\"}}" 'git -C into a default-branch repo'

echo "Covers branch names other than 'main' (defect 2 in the original):"
check BLOCK "$TMP/on-master"    '{"tool_input":{"command":"git commit -m x"}}' "on 'master', no remote"
check ALLOW "$TMP/stale-master" '{"tool_input":{"command":"git commit -m x"}}' "on 'master' when origin/HEAD is main"
check ALLOW "$TMP/on-feature"   '{"tool_input":{"command":"git commit -m x"}}' "on a feature branch"

echo "Does not block honest work (defect 1 in the original):"
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"git log --oneline --grep=commit"}}'          'git log --grep=commit'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"ls -la","description":"before git commit"}}' 'description mentions commit'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"git commit-graph write"}}'                   'git commit-graph'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"git status --short"}}'                       'git status'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"git diff --cached"}}'                        'git diff --cached'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"git log -p -S commit"}}'                     'git log -S commit'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"echo \"git commit -m x\""}}'                 'echo of a commit string'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"gitleaks detect"}}'                          'gitleaks, not git'

echo "Round two - a directory is only believed when git was told it (defect 3):"
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git commit -m \"fix the cd /tmp path\""}}'   'commit message mentioning cd /tmp'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git commit -m \"pass -C /tmp to tar\""}}'    'commit message mentioning -C /tmp'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"tar -xf a.tgz -C /tmp && git commit -m x"}}' 'another command owns the -C'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git \"commit\" -m x"}}'                      'quoted subcommand'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"git push && git commit -m x"}}'              'commit outranks push'
# A directory we cannot resolve is a repository we cannot judge - allow, and say so.
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"git -C \"$T/repo\" commit -m x"}}'           'unexpanded $VAR as -C (stated limit)'

echo "Round two - quotes and heredocs are not commands (defect 4):"
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"sed -e \"s|@@|git commit|g\" notes.txt"}}'   'git commit inside a sed script'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"echo \"then: a; git commit -m x\""}}'        'separator inside a quoted string'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"cat > DOC.md <<EOF\ngit commit -m x\nEOF"}}' 'heredoc body documenting a commit'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"grep -C 3 commit README.md"}}'               'grep -C is not a directory'

echo "Round three - a cd is not a git -C, and neither is unknowable (regression):"
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"cd \"$REPO\" && git commit -m x"}}'     'cd to an unexpanded $VAR still judges here'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"cd /nonexistent-xyz; git commit -m x"}}' 'a cd that fails leaves the commit here'
# `cd ~/x` must expand. HOME points at the fixture root so the case is hermetic.
rc=0
( cd "$TMP/on-feature" && printf '%s' '{"tool_input":{"command":"cd ~/on-main && git commit -m x"}}' \
    | HOME="$TMP" bash "$HOOK" ) >/dev/null 2>&1 || rc=$?
if [ "$rc" -eq 2 ]; then record ok 'BLOCK cd ~/on-main (tilde expanded)'
else record no 'cd ~ should expand' "$(printf ' - expected BLOCK, got exit %s' "$rc")"; fi

echo "Round three - the rest of the shell the scanner has to survive:"
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"cat > D.md << EOF\ngit commit -m x\nEOF"}}'      'heredoc with a SPACE before the delimiter'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"cat > D.md <<- EOF\n\tgit commit -m x\n\tEOF"}}' 'heredoc <<- with a tab-indented terminator'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"printf \"%s\" \"step 1\ngit commit -m msg\nstep 2\""}}' 'multi-line quoted string'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":"echo \"a \\\" ; git commit -m x\""}}'           'escaped quote inside double quotes'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"x=$((1<<3))\ngit commit -m x"}}'                'arithmetic shift is not a heredoc'
check BLOCK "$TMP/on-main" '{"tool_input":{"command":"cat > D.md <<END-OF-DOC\nnotes\nEND-OF-DOC\ngit commit -m x"}}' 'delimiter containing a dash ends correctly'
# Above 64k the scanner would cost more than this hook's own 10s timeout.
BIG="$(printf 'A%.0s' $(seq 1 70000))"
check ALLOW "$TMP/on-main" "{\"tool_input\":{\"command\":\"git commit -m $BIG\"}}"                    'oversized command fails open, does not stall'

echo "Reminds on push, and never blocks it:"
check          ALLOW "$TMP/on-feature" '{"tool_input":{"command":"git push -u origin HEAD"}}' 'git push is allowed'
check_reminder yes   "$TMP/on-feature" '{"tool_input":{"command":"git push -u origin HEAD"}}' 'git push'
check_reminder yes   "$TMP/on-main"    '{"tool_input":{"command":"git push --force-with-lease"}}' 'git push --force-with-lease'
check_reminder no    "$TMP/on-feature" '{"tool_input":{"command":"git status"}}'              'git status'
check_reminder no    "$TMP/on-feature" '{"tool_input":{"command":"ls -la","description":"then git push"}}' 'description mentions push'

echo "Fails open on anything it cannot read:"
check ALLOW "$TMP/on-main" '{"not_json_at_all":'                          'malformed payload'
check ALLOW "$TMP/on-main" '{"tool_input":{"command":""}}'                'empty command'
check ALLOW "$TMP/on-main" '{"tool_input":{}}'                            'no command key'
check ALLOW "/tmp"         '{"tool_input":{"command":"git commit -m x"}}' 'not a git repository'

# jq missing: build a PATH with everything the script needs except jq
BIN="$TMP/bin"; mkdir -p "$BIN"
for b in bash cat git sed awk tr; do p="$(command -v "$b")" && ln -s "$p" "$BIN/$b"; done
if ( cd "$TMP/on-main" && printf '%s' '{"tool_input":{"command":"git commit -m x"}}' \
       | env PATH="$BIN" "$BIN/bash" "$HOOK" ) >/dev/null 2>&1
then record ok 'ALLOW jq not installed'
else record no 'jq not installed should fail open' ''
fi

echo
if [ "$fail" -eq 0 ]; then
  echo "All $pass cases passed."
  exit 0
fi
echo "$fail of $((pass + fail)) cases FAILED."
exit 1
