# What each check proves, and what it cannot

> **Audience:** any AI agent working on my code, infrastructure or labs.
> **Load this when:** you are about to say a piece of work is done, verified,
> secure, or ready. Also load it when deciding what evidence to ask for.

## The rule

**Never report work as done on the strength of a check that could not have
detected the failure you are worried about.**

Every check answers one narrow question. Knowing which question is the whole
skill. The tables below are the entire rule; the rest is why.

## Software checks

| Check | What it proves | What it does NOT prove |
| --- | --- | --- |
| Type checking / a linter | The code is internally consistent, and matches the style rules | That it does the right thing |
| A unit test | The rule somebody asserted holds | Anything nobody thought to assert |
| A browser / E2E test | One path works, from one starting state | That a real person's state works |
| The whole suite green | Nothing you already knew about broke | That the new thing works |
| A successful build | It compiles and bundles | That it runs |
| A successful deploy | *Some* version is running | *Which* version, unless you check its identity |
| A health endpoint | The server answers | That any feature works |
| A code review | Somebody looked | That they looked at the right part |

## Security and infrastructure checks

This is the half that matters most in my work, and the half where a green result
is most often mistaken for an answer.

| Check | What it proves | What it does NOT prove |
| --- | --- | --- |
| `gitleaks` / secret scan clean | No pattern it knows is in the scanned range | That no secret leaked — a scan of the working tree says nothing about history, and a custom token format matches no pattern |
| `tfsec` / Checkov / Trivy clean | None of its rules fired on the code it parsed | That the deployed infrastructure is secure, or that it even parsed every file |
| `terraform plan` succeeds | The config is valid and the provider accepted it | That the result is what you intended, or that `apply` will succeed |
| `terraform apply` succeeded | The provider accepted the API calls | That the resource behaves as intended — read it back with `az ... show` |
| An NSG rule exists denying X | A rule is present in that NSG | That the traffic is blocked — check rule priority, direction, and every other path to the same resource |
| A port scan showing "closed" | That port, from that source, at that moment | Anything about other sources, other ports, or five minutes later |
| A vulnerability scanner finding nothing | It found none of the patterns it knows | That there is nothing to find |
| An RBAC role assignment exists | The assignment is present | That the effective permission is what you expect — inherited and deny assignments both change the answer |
| A `403` for an anonymous request | Anonymous access to that path is refused | Anything about an authenticated user's access, or another path |
| A secret is in Key Vault | It is stored there | That nothing else still holds a copy — the old one is burned until rotated |

## The two failures this exists to prevent

**A green suite that inherited the wrong assumption.** A first-login walkthrough
was covered by tests, and every one of them passed. Every test began by putting
something in the queue first, because that was how the author pictured it. A
genuinely new person has an empty queue — so the one state that every real
first-time user is in was the one state nothing exercised. The suite was not
weak. It was answering a question nobody had asked.

**A deploy reported as live that was not.** A watcher reported the deployment as
active. It had read a row from nine days earlier. "Active" is a status, not an
identity: without the version, the timestamp and the commit, it tells you that
*something* is running, not that *your* something is running.

## What to do instead

1. **Name the failure you are worried about, in one sentence.** "An anonymous
   visitor can read the storage container."
2. **Ask which check would have caught that.** If the honest answer is "none of
   them", you do not have evidence — you have a green pipeline, which is a
   different thing.
3. **Get the evidence at the level where the risk lives.** A rule about stored
   data belongs in a check against the real data. A rule about what somebody sees
   belongs in something that looks at the screen. A rule about network exposure
   belongs in a request made from outside the network, not in a config file that
   describes the intention.
4. **Say what you did not check.** Every report names the gap. "The rule is
   covered by a test, but nobody has opened this in a browser" is a complete and
   useful sentence, and it is worth more than a confident summary.

## The sentences to distrust most

**"All tests pass."** — almost always true and almost never the answer to the
question being asked.

**"The scan came back clean."** — the honest version is "this scanner found none
of the patterns it knows about, in the files it managed to parse."

## Related

- [facts-only.md](facts-only.md) — claim only what you verified.
- [critical-thinking.md](critical-thinking.md) — attack your own negative claims hardest.

*Adapted from the VibeEngineering template by Przemek (Cybersteps).*
