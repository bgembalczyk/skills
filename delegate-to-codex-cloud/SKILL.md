---
name: delegate-to-codex-cloud
description: Delegate substantial, self-contained coding tasks to Codex Cloud — OpenAI's async cloud coding agent that runs in its own container off your machine — via the non-interactive `codex cloud exec` CLI, instead of spawning a Task subagent or running Codex locally. Use this whenever you are about to hand a multi-step, independent coding job to an agent in a git repo that has a Git provider (GitHub/GitLab) connected to a Codex Cloud environment — implementing a feature, a non-trivial refactor, adding a test suite, a dependency bump, a bounded bug fix — or the user says "puść to w chmurze", "codex cloud", "delegate to Codex", "run this in the cloud", "have Codex do X in the background", or wants several coding tasks running in parallel while staying the reviewer. Do NOT use for tiny one-line fixes (do those inline or with a lightweight local tool), for read-only research/exploration, or for anything needing tight interactive back-and-forth mid-task. Check this skill BEFORE calling the Agent tool for a coding task in a repo that might have a Codex Cloud environment.
compatibility: Requires the `codex` CLI installed and logged in (`codex login status` → "Logged in"), git, and a Codex Cloud environment configured for the repo at chatgpt.com/codex/settings/environments. `codex cloud` is marked EXPERIMENTAL — subcommand flags may shift between versions; re-check `codex cloud <sub> -h` if a call errors.
metadata:
  version: 0.1.0
---

# Delegate to Codex Cloud

Codex Cloud runs a coding agent in an OpenAI-managed container: it checks out your
branch from the connected Git provider, runs the environment's setup script, does the
task, and produces a diff you review and apply. Delegating here instead of spawning a
subagent means the work happens off your machine and off your token budget while you
keep working — that's the whole point. Don't block on it synchronously unless there's
genuinely nothing else to do.

You are the **orchestrator**: you write the brief, you review the diff, you commit.
The cloud agent does the typing in its own sandbox with no access to this
conversation.

## Deciding whether this is a Codex Cloud job

- **Small, obvious fix (a few lines, one clear diff)** → do it inline or with a
  lightweight local tool, not this. Cloud has real per-task overhead (container
  spin-up, setup script, diff review, apply).
- **Substantial, independent, multi-step coding task** you'd otherwise give a
  subagent → delegate here if the repo has a connected Codex Cloud environment
  (see Prerequisites). This is the target case.
- **Exploration, research, judgment calls mid-task** → do it yourself or with
  Explore/general-purpose agents. The cloud agent can't be interviewed; give it a
  complete brief up front or don't use it.
- **No Codex Cloud environment for this repo, or task isn't git-based** → fall back
  to a normal subagent.
- **Deploys, migrations, anything irreversible** → never delegate; bring the diff
  back and let the user decide.

## Prerequisites (check once per session)

1. `codex login status` → "Logged in using ChatGPT" (or API key). If not, stop and
   tell the user to run `codex login` themselves (browser OAuth — you can't do it).
2. The repo has a Codex Cloud **environment**. List recent cloud tasks to see which
   environments exist and their labels:
   ```bash
   codex cloud list --json
   ```
   Each task carries an `environment_label` (typically the repo name). `codex cloud exec --env`
   accepts that label directly. If no environment covers this repo, the user creates
   one at chatgpt.com/codex/settings/environments — you can't provision it from the
   CLI. (There is currently **no** non-interactive command to enumerate environments
   themselves — only `codex cloud` interactively, the web settings page, or inferring
   the label from `codex cloud list`.)

## Step 1 — Sync the branch to the connected remote

Codex Cloud checks out the branch from GitHub/GitLab, never your local working tree.
Before submitting:

1. `git branch --show-current` — get the working branch (not `main`).
2. Find the remote pointing at the connected provider (`git remote -v`; read the
   host, don't assume the name).
3. Make sure that branch on the remote matches local HEAD:
    - Not pushed yet → `git push <remote> HEAD:<branch>`.
    - Local ahead → push to fast-forward.
    - Diverged (remote has commits you don't) → stop, tell the user; don't force-push
      to resolve it yourself.

Skip this and the cloud agent works from stale code.

## Step 2 — Write the brief

The container sees **only** the repo plus your prompt text — no chat history, no
shared context. Put everything in the brief:

- **Goal**, concrete and bounded ("add retry-with-backoff to `client.post` in
  `api/http.py`", not "improve the HTTP client").
- **Where to look** — specific paths, entry points, the repo's own
  `AGENTS.md`/`CLAUDE.md` if it has rules the work must respect.
- **Constraints** — what to leave untouched, scope limits, style rules.
- **Gate commands** — the project's actual test/lint/build commands (discover them
  from the repo, don't guess) so the agent can self-check.
- **Output expectation** — that it should finish with a working diff and a short
  summary of what changed.

Keep one task per brief.

## Step 3 — Submit the task

```bash
codex cloud exec --env <label-or-env-id> --branch <working-branch> "<brief>"
```

- `--env` is **required** — the environment label (see Prerequisites) or an `env_...` id.
- `--branch` defaults to the current branch; pass it explicitly to be safe.
- `--attempts N` runs best-of-N (the agent tries N times, you pick the best diff at
  apply time). Use 2–3 for a gnarly task where the first shot often misses; costs
  more, so default to 1 otherwise.
- For a long brief, put it in a file and pass `"$(cat brief.txt)"`.

The command prints a task URL like
`https://chatgpt.com/codex/tasks/task_e_<hex>`. The trailing `task_e_<hex>` is the
**task id** — save it. Tell the user in one line what you delegated, to which
branch, and the task URL, then move on.

## Step 4 — Check in periodically, don't block

While it runs, do other work. Check progress at natural checkpoints (after finishing
another piece, or when the user asks):

```bash
codex cloud status <task_id>          # single task
codex cloud list                      # all recent, with status + diff size
```

Status values you'll see: `PENDING` (running), `READY` (done, diff available),
`ERROR` (failed). Don't poll in a tight loop — check when you have a reason to.

If `ERROR`: open the task URL to read what went wrong, report it to the user, don't
silently resubmit.

## Step 5 — Review the diff, then apply

When the task is `READY`:

```bash
codex cloud diff <task_id>                    # inspect (add --attempt N for best-of-N)
codex cloud apply <task_id>                   # apply to local working tree
#                              --attempt N     to pick a specific best-of-N attempt
```

`apply` drops the changes into your working tree as unstaged edits — it does **not**
commit. Then, as orchestrator:

1. **Re-run the project's gates yourself** — never trust the agent's "tests pass".
2. **Read the diff against the brief** — did it do what was asked, nothing more
   (scope creep), nothing less?
3. Run any review/guard skills or checks available in your setup on the diff.
4. Only then **commit it yourself** with a clear message.

Alternatively, open the task URL to create a PR/MR directly from the cloud side —
useful when you want the provider's review UI rather than a local apply. Either way,
the diff is unverified until you've read it and run the gates.

## Step 6 — Rework if needed

Codex Cloud tasks aren't a resumable CLI conversation. If the diff is wrong, the
lean path is: fix it yourself if it's small, or submit a fresh `codex cloud exec`
with a tighter brief that names what the last attempt got wrong. Reference the
prior task URL in the new brief for context.

## If Codex Cloud is unavailable

- **Not logged in** → `codex login` (user does it; browser flow).
- **`--env` rejected / environment not found** → re-run `codex cloud list --json` to
  get the right label, or the user checks chatgpt.com/codex/settings/environments.
- **Rate-limited / quota** (ChatGPT plan limits) → don't retry in a loop; tell the
  user and do the task with a normal subagent or a local tool instead.
- **`codex cloud <sub>` errors on a flag** → it's EXPERIMENTAL; check
  `codex cloud <sub> -h` for the current flag set on this version.
