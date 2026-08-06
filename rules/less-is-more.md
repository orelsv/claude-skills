# Less is more — the first gate on every line

> **Audience:** any AI agent working on my code, infrastructure or labs.
> **Load this when:** you are about to add code, a Terraform resource, a policy,
> a script, a config block, or a defence of any kind.
> **Status:** hard rule. This gate runs BEFORE every other rule, including your
> own sense of thoroughness.

## The rule

**You may not write a single unnecessary character.** Not one extra file, module,
abstraction, flag, resource, NSG rule, policy assignment or branch. Only what a
real, currently-running behaviour actually needs in order to work correctly and
safely.

## The gate: answer before writing, not after

For every unit you are about to add, answer all three. If any answer fails, do
not write it.

1. **Which real behaviour breaks without this?** Name the thing and the person.
   "The lab VM cannot reach the Key Vault" passes. "Someone might one day want
   to rotate this automatically" fails.
2. **Is the scenario observed or invented?** Observed means someone reported it,
   a log line shows it, a scan flagged it, or a command failed. Invented means
   you thought of it while reading. **You may not build defences for invented
   scenarios.** Report them instead.
3. **Does a mechanism for this already exist?** Reuse beats extend, extend beats
   add. A new file, module or resource is the LAST resort, and it has to be
   justified against the existing thing you rejected.

## Spotting risk is still required. Building for it is not.

This rule does not make you incurious — hunting for real threats and
inconsistencies is the job. What changes is what you do with an *unverified*
finding:

- **Verified** against real code, real output, or real data: fix it, minimally.
- **Suspected, hypothetical, or theoretical:** write it in your report, do not
  build for it. One sentence costs nothing. A speculative resource costs a
  `terraform apply`, a state change, a decision to document, and rounds of review.

## The security-specific version of this trap

Security work invites over-building more than anything else, because every
imagined attacker feels like a justification. It is not.

- Do not add a firewall rule, WAF policy, rate limit, or lockout for a path
  nobody has observed being used.
- Do not add a guard that blocks honest work in order to close a hole nobody can
  reach. A rule that stops legitimate use is as damaging as the hole it closes,
  and it gets reported far less often.
- A hardening step you cannot explain the concrete attack for is a cargo cult,
  not a control. Name the attack or drop the step.

## A reviewer's finding is not an order

An external reviewer — another model, a linter, tfsec, Checkov, a scanner —
reads the code without the context. It does not know how many people use this,
what is a throwaway lab, or what is reversible. So it reports every theoretically
reachable sequence as a blocker, and it is right to. That is its job.

**Its findings go through this gate like everything else.** Before building a
defence a scanner asked for, answer the same three questions, plus one more:

**What does the bad outcome actually cost, and is it reversible?** If the worst
case is "the lab VM has to be rebuilt", that is not worth an afternoon of
machinery. Irreversible loss — a leaked secret, deleted work, a destroyed
resource group — is a different matter and does earn the code.

When you decline a finding, say so in your report with the reason. **A declined
finding is a decision, not an oversight.**

## Where this came from

A team asked for three specific behaviours and added, in writing: "do not
overcomplicate this, the system is complicated enough already."

What arrived was a new state model, a database trigger, four new columns, a
migration with a backfill, a recovery runbook, two decision records and a
serialized writer. **69 files, over 8,000 lines.** The trigger for all of it was
a scenario nobody had reported.

Then the external reviewer returned a blocking verdict with six findings. **Five
of the six were defects in the invented machinery, not in the work that had been
asked for.** Seven review rounds went into reviewing an invention, while the
three requested behaviours had passed review in round one.

The lesson is not "review harder". It is: **the code that cannot contain a bug
is the code you did not write.**

## Related

- [facts-only.md](facts-only.md) — the second gate: claim only what you verified.
- [critical-thinking.md](critical-thinking.md) — including scepticism about your own conclusions.

*Adapted from the VibeEngineering template by Przemek (Cybersteps).*
