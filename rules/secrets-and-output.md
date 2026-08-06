# Secrets — and the output that leaks them

> **Audience:** any AI agent working on my code, infrastructure or labs.
> **Load this when:** you touch configuration, deployment, an external service,
> anything that authenticates, or you are about to paste command output anywhere.

## The rule

**No key, token, password, connection string or certificate goes into a file
that gets committed.** Not in code, not in config, not in a comment, not in a
test fixture, not in an example, not in a commit message, not in a vault note.

## Why it is absolute

Version control is permanent. Deleting a secret in a later commit does not remove
it — it stays in history, and history gets cloned, forked, mirrored and backed
up. **A secret that has touched version control is burned and must be rotated**,
no matter how quickly it was removed. There is no such thing as a small exposure.

The same applies to a chat transcript, a screenshot, a log file, and a session
snapshot in the vault.

## Where secrets live instead

- **Locally:** an environment file listed in `.gitignore` *before* it is created.
- **In Azure:** Key Vault, referenced by a managed identity — never a value in a
  `.tf` file, and never a value in `terraform.tfvars` that is tracked.
- **In a hosting platform:** its own environment-variable store, set through its
  console or CLI.
- **In a pipeline:** its secret store, exposed to a job at run time.

Marking something as `sensitive = true` in Terraform does **not** protect it if
the real value is written in a tracked file — it only hides it from CLI output.
The file is what gets committed. The same is true of any "secret" field in a
config file: the label is not the protection.

## Before every commit

```bash
git diff --cached          # read it, actually read it
```

Look for anything resembling a key, a token, a password, a certificate, or a URL
containing credentials — and confirm `.gitignore` covers every location where
secrets live.

**Stage explicit paths.** `git add -A` and `git add .` sweep up whatever is lying
around: an env file created five minutes ago, a `terraform.tfstate` (which holds
secrets in plaintext), an export made while debugging, a screenshot with a token
in the corner. Name what you are committing.

> This is backed by a real mechanism here: the `gitleaks` pre-commit hook
> installed by `bootstrap/install.sh`. It blocks a commit containing a known
> secret pattern. It is a net, not a substitute for reading the diff — see
> [what-checks-prove.md](what-checks-prove.md) for what a clean scan does and
> does not prove.

## Diagnostics leak too — the failure nobody expects

The most common real exposure is not a committed key. **It is a broad read-only
command whose output nobody read before pasting it.**

This has happened: a read-only command, run for a legitimate reason, returned
configuration that included credentials, and the whole output went into a report.
*Reading is not the same as safe.*

The commands in my own stack that do this:

| Command | What can come back in it |
| --- | --- |
| `az webapp config appsettings list` | Every app setting, including connection strings |
| `az keyvault secret show` | The secret value itself, in plaintext |
| `az storage account keys list` | Both account keys |
| `terraform show` / `terraform state pull` | Every value in state, secrets included |
| `terraform apply` output on failure | The offending resource's attributes |
| `env`, `printenv`, `docker inspect` | Whatever is exported in the shell/container |
| `kubectl get secret -o yaml` | Base64 is not encryption |
| `git log -p` on an old range | Secrets that were removed in a later commit |

**Ask for the narrowest output that answers your question.** Request specific
fields (`--query`, `-o tsv`, a single key), not the whole object. Before pasting
any command output into a report, a snapshot, a vault note or a commit message,
**look at it first.**

## When you are handed a secret

1. Acknowledge it **without repeating the value back**. It is in the transcript
   once; do not make it twice.
2. Put it straight into its proper home.
3. Never write it to a file, even a temporary one, even in the scratchpad.
4. Say it should be rotated, because it has been in a chat log.

## If a secret appears anywhere

Say so immediately and plainly — in a log, a report, a transcript, a screenshot,
a snapshot, a commit. It has to be rotated, and the only thing that makes that
expensive is finding out late. Then: rotate first, clean up second. Cleaning the
file without rotating the credential fixes nothing.

## Related

- [facts-only.md](facts-only.md) — the habit of reading output rather than assuming
  what it contains is the same habit that catches this.
- The `security-reviewer` agent hunts committed secrets on a branch before merge.

*Adapted from the VibeEngineering template by Przemek (Cybersteps), extended with
the Azure/Terraform commands that leak in my own stack.*
