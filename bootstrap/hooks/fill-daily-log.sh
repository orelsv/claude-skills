#!/bin/bash
# Stop hook — fills the vault daily log.
# If today's log is still an UNTOUCHED skeleton (byte-for-byte == TEMPLATE),
# it blocks completion and asks Claude to fill it from the session context.
# As soon as the file has any real text, it != skeleton and the block lifts.
# So it fires at most once per day.
#
# __VAULT_DIR__ is substituted by install.sh at install time.
set -u

LOGDIR="__VAULT_DIR__/logs"
DATE="$(date +%Y-%m-%d)"
L="$LOGDIR/$DATE.md"
TPL="$LOGDIR/TEMPLATE.md"

# stdin from the harness (JSON). Extract transcript_path if present.
input="$(cat)"
transcript="$(printf '%s' "$input" | /usr/bin/jq -r '.transcript_path // empty' 2>/dev/null)"

# Log not created yet (another Stop hook does that) or no template — do nothing.
[ -f "$L" ]   || exit 0
[ -f "$TPL" ] || exit 0

# Rendered skeleton for today.
rendered="$(sed "s/YYYY-MM-DD/$DATE/" "$TPL")"
current="$(cat "$L")"

# Log already filled (differs from skeleton) → allow completion.
[ "$current" != "$rendered" ] && exit 0

# Session still very short → don't nag too early (let it gather substance).
if [ -n "$transcript" ] && [ -f "$transcript" ]; then
  lines="$(wc -l < "$transcript" 2>/dev/null | tr -d ' ')"
  if [ -n "$lines" ] && [ "$lines" -lt 20 ]; then
    exit 0
  fi
fi

# Block completion and ask Claude to fill the log.
/usr/bin/jq -cn --arg p "$L" '{
  decision: "block",
  reason: ("Before finishing, update today'"'"'s learning log: " + $p +
    "\nBriefly fill, based on THIS session, the sections: \"What I learned\", \"Commands / code to remember\", \"Unclear / Questions\", \"Next time\".\n" +
    "IMPORTANT: keep non-topic / private work (crypto, trading, personal apps) OUT of the knowledge vault — leave only a one-line pointer that work happened in that project.\n" +
    "If nothing in the session was worth logging — write one short summary line (so the file changes and the nag does not repeat).\n" +
    "After updating the log you may finish — I will not block again.")
}'
exit 0
