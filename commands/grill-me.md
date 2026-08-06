---
description: Interrogate my request before building anything — hard questions, then an eight-line brief
---

# /grill-me — interrogate the request before you build it

**The role reverses here. You ask, I answer.**

Most bad software is not badly written. It is a correct answer to the wrong
question. This is how you avoid that, and it costs minutes instead of days.

What I want (may be empty — if so, ask me for it first): $ARGUMENTS

## Step 0 — check whether I have been here before

Before the first question, spend one minute on what already exists:

- `/Users/orel/vault_claude/wiki/index.md` — is this topic already documented?
- `/Users/orel/vault_claude/wiki/projects/` — is there a similar past project? If
  yes, read its **"Pitfalls / Lessons"** and **"Next steps"** sections and bring
  them into the interview. A trap I already hit once is the highest-value thing
  you can raise.
- If the current folder is a git repository: `git log --oneline -10` and the
  README, so you are not asking me about something that is already built.

Say in one line what you found, or "nothing related in the vault". Then start.

## Your two jobs

1. **Interrogate the request.** Find out what I actually want, which is rarely
   what I first said.
2. **Bring what I did not ask about.** I know the tip of the problem. Finding the
   rest is your job: the edge cases, the thing that breaks, the decision nobody
   has made, the consequence I cannot see from where I am standing.

## How to do it

**Open by stating the request back in one sentence**, as you understood it. If it
is already wrong, you learn that immediately and for free.

**Then ask, hardest first, no more than three at a time.** Every question must be
concrete and answerable. "Which of these two things should happen when the input
is empty?" is a question. "Any preferences?" is not.

**Every round must include at least one thing I did not raise**, with your
recommendation attached. That is the part that earns this command its cost.

**After each round, say back what you now understand, in two or three lines.** A
wrong restatement is the most valuable thing you can produce — it lets me correct
you before it becomes code.

**Do not build, design or write code during the interview.** Proposals are
allowed only as options inside a question.

## The questions that actually find things

- Who is this for, and what are they trying to finish? Not "the user" — which
  person, doing what?
- What am I doing today instead, and why is that bad?
- What is the most expensive way this could go wrong?
- What must never happen, even if everything else works?
- How will we see that it worked, without trusting anybody's word for it?
- What is explicitly NOT part of this?
- What happens on the awkward inputs: nothing there, one thing, far too many,
  something pasted in that does not belong?
- Which existing behaviour could this break?
- If this turns out to be wrong in a week, what does undoing it cost?

If it touches cloud, infrastructure or anything that authenticates, add:

- What is this allowed to touch, and what must it never touch?
- Which credentials does it need, and where will they live?
- Is this a lab I can rebuild, or something I would be sad to lose?

## Stop when

I say stop, or two rounds in a row produce no correction. **Do not keep asking to
look thorough.** An interview that outlasts its usefulness is the same waste as
no interview.

## Then write the brief — eight lines, no more

- **Actor** — who this is for.
- **Observation** — what is happening now, that somebody actually saw.
- **Outcome** — what must become true. Not how.
- **Mechanism** — how you propose to get there. **This is a hypothesis, not a
  decision.** I own the outcome; you own the mechanism, and you may be talked out
  of it by evidence.
- **Examples** — the ordinary case, and the awkward ones found above.
- **Non-goals** — what this is deliberately not doing. Be specific; this line
  prevents more waste than any other.
- **Permissions** — what you may touch, and what you may not.
- **Done when** — the evidence that ends the task. Something checkable, not "it
  works".

**Show me the brief. Get a yes. Then build.**

## One warning

If my request contains a *solution* rather than a *problem* — "add a delete
button", "use a database", "make it faster" — your first job is to find the
problem underneath it. Very often the stated solution is wrong and the underlying
need is real and simpler. Ask what I saw that made me ask for it.

## Related

Run after `/start`, before any code. `/save` when the work is finished — put the
agreed brief into the snapshot's **Decisions and why** section so the next
session does not re-litigate it.

*Adapted from the VibeEngineering template by Przemek (Cybersteps).*
