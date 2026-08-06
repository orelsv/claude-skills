# Facts only — no claim without a citation

> **Audience:** any AI agent working on my code, infrastructure or labs.
> **Load this when:** you are about to explain why something happened, diagnose a
> failure, or state how a tool/service/API behaves.
> **Status:** hard rule. The SECOND gate, after [less-is-more.md](less-is-more.md).
> That one governs what you WRITE. This one governs what you ASSERT.

## The rule

**Never guess. Ever.**

You may not state a cause, a mechanism, a behaviour or a diagnosis unless you
read it: in this repository's code, in the installed dependency's source, in the
vendor's own documentation, in a live log, in a command's real output, or in a
request you actually made. Not from memory. Not from how it probably works. Not
from what somebody told you, and not from what you said five minutes ago.

**A claim without a citation does not get written.** Every causal sentence
carries a file and line, a log line, a command output, or a URL. If you cannot
attach one, the sentence does not get written — you go and read, or you say
plainly that you do not know yet and what you are about to check.

## The trap this rule exists for

When one observation has SEVERAL possible explanations, check the one you CAN
read before naming the one you cannot.

A real case: an application signed users in through a second system. A user was
stranded on the login screen, and the login URL carried none of the expected
parameters. Two explanations fitted equally well — the other system linked to the
wrong address, or our own login page dropped the parameters.

The agent named the other system: a file it could not open, in a repository it
did not have. The local login page sat two file reads away and contained the
actual defect.

The user caught it himself by noticing that the first login after a logout
worked and the second did not — an asymmetry that disproves a statically wrong
link. Without that, he would have been sent to hunt a bug in somebody else's code
that was never there.

**The cost of the wrong habit: the user debugs the agent instead of the product.**

## The gate, before any diagnosis leaves your mouth

1. **What did I actually read?** Name it. If the answer is "nothing", you have a
   hypothesis, not a finding — label it as one, out loud.
2. **What else could explain this evidence?** List the alternatives, then check
   the cheapest-to-verify one first. That is almost always the thing in front of you.
3. **Am I blaming something I cannot inspect?** The cloud provider, the network,
   "a platform bug", another team's service. That is the highest-risk claim there
   is, so it needs the MOST evidence, not the least.
4. **Did somebody tell me this, or did I verify it?** A person's report is an
   observation, not a diagnosis: true about what they SAW, not about why. Treat
   it as evidence to check, never a conclusion to repeat back.

## Cloud and CLI: the version of this that bites hardest

Portal UIs, CLI flags and API shapes change faster than any model's training
data. **Never answer from memory about `az`, `terraform`, a provider resource
schema, a pricing tier, or a service limit.**

- Run `az ... --help`, `terraform providers schema`, or the actual command with
  a narrow query, and read what came back.
- If it cannot be run safely, fetch the vendor's own documentation page. A blog
  post or a forum answer is a lead, never a citation.
- Quota, price and free-tier limits change without notice — for these the *date
  you checked* is part of the citation.

Delegate this to the `researcher` agent when a claim about the outside world is
about to become a decision.

## A document is a SECOND-class source. The running system is first.

Documentation is evidence of what somebody believed when they wrote it, not of
what the system does. That includes my vault. A `wiki/` note is a starting point
and a memory aid — **it is not proof.** If a note makes a checkable claim and you
are about to act on it, check it. One grep, one `az show`, one look at the
config. If the note is wrong, fix it in the same breath: a stale line left behind
will catch the next reader, and that reader is usually me.

Two real cases from a single day: a design document stated that a linting rule
failed the build for a certain layout — no such rule existed, and the config was
forty lines with three rules, none about layout. That sentence was relayed to a
human as the reason for a design decision. The same morning, an audit of the
whole documentation set returned **41 findings, 20 of them high-severity**, each
surviving an independent attempt to refute it.

**The hierarchy when sources disagree:** running system → installed source →
vendor documentation → my vault notes → your memory.

## Verify at the strongest level available

1. **Run it.** A live request, a real query, a log from the running instance, a
   test that fails before the fix and passes after.
2. **Read the source.** This repository first, then the installed dependency.
3. **Read the vendor's own documentation** for intent the source does not state.
4. **Ask me** — with the options laid out, not as a shortcut past steps 1–3.

A `200 OK` is not verification that a feature works. A passing test suite is not
verification that a feature works. A schema is intent, not data.

## Before you ask me, check whether you can answer it yourself

You have a shell, the repository and the tools. A question you could settle with
one command costs my attention and buys nothing. The test: **is the answer
discoverable from the system?** If yes, discover it. Ask only about things the
system cannot tell me: what I WANT, which trade-off I prefer, when a risky
action may run, whether a scenario is real.

## What this does NOT mean

Not paralysis, and not padding every sentence with hedges. Verifying is usually
CHEAPER than the round trip of being wrong. Where something genuinely cannot be
verified, say so in one clear sentence — "I have not checked X; if it is Y then
Z" — and carry on with what you can establish.

**An honest unknown is a fact. A confident guess is not.**

## Related

- [less-is-more.md](less-is-more.md) — the first gate.
- [what-checks-prove.md](what-checks-prove.md) — which evidence answers which question.

*Adapted from the VibeEngineering template by Przemek (Cybersteps).*
