#!/usr/bin/env bash
# Git pre-commit hook — blocks secrets from being committed, using gitleaks.
# Installed as .git/hooks/pre-commit (see bootstrap/install.sh).
# Degrades gracefully: if gitleaks is absent it warns and lets the commit through.
# Bypass a false positive intentionally with:  git commit --no-verify
set -euo pipefail

c_warn=$'\033[1;33m'; c_err=$'\033[1;31m'; c_off=$'\033[0m'

if ! command -v gitleaks >/dev/null 2>&1; then
  printf '%s! gitleaks not installed — skipping secret scan (brew install gitleaks)%s\n' "$c_warn" "$c_off"
  exit 0
fi

# --staged: scan only what is about to be committed. --redact: never print the secret value.
if ! gitleaks git --staged --redact --no-banner; then
  printf '%s✗ gitleaks found a potential secret in staged changes — commit blocked.%s\n' "$c_err" "$c_off"
  printf '  Review the finding above. If it is a false positive: git commit --no-verify\n'
  exit 1
fi
