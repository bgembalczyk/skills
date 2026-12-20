---
name: delegate-to-jules
description: Delegate substantial, self-contained coding tasks to Google Jules (an async cloud coding agent) via the jules-mcp-server MCP tools, instead of spawning a Task subagent, to save local tokens and compute. Use this whenever you are about to spawn a subagent (Agent tool) for a multi-step, independent coding task in a git repository that has a GitHub mirror remote connected to Jules — implementing a feature, a non-trivial refactor, adding a test suite, a dependency upgrade, a moderately complex bug fix. Do NOT use for tiny fixes (a few lines / an obvious one-shot diff) — those are faster inline or with a lightweight local tool. Do NOT use for read-only research/exploration, or anything needing tight interactive back-and-forth with the user mid-task. Always check this skill BEFORE calling the Agent tool for a coding task in a repo that might have a Jules-connected GitHub remote.
---

# Delegate to Jules

Jules is Google's asynchronous cloud coding agent. It works on its own clone of the
repo and opens a PR when done. Delegating to it instead of spawning a subagent means
the work happens off your machine, off your token budget, while you keep working on
something else — that's the entire point of this skill. Don't wait around for it
synchronously unless there's truly nothing else productive to do.

## Deciding whether this is a Jules job

- **Small, obvious fix (a few lines, one clear diff)** → do it inline or with a lightweight local tool, not Jules. Jules
  has real per-session overhead (spin-up, PR review, merge) that isn't worth it for trivial changes.
- **Substantial, independent, multi-step coding task** that you'd otherwise hand to a
  subagent (Agent tool) → delegate to Jules if the repo has a GitHub mirror remote
  connected to Jules (see step 1). This is the target case for this skill.
- **Exploration, research, or anything requiring your judgment mid-task** → do it
  yourself or with Explore/general-purpose agents as usual. Jules can't be interviewed
  the way a subagent can; give it a complete brief up front or don't use it.
- **No GitHub-connected repo, or task isn't git-based at all** → fall back to a normal
  subagent.

## Step 1 — Find the GitHub mirror remote and sync it

Jules only works against sources it has indexed on GitHub — never against local state
directly. Before creating a session:

1. Run `git remote -v` and find the remote whose URL host is `github.com`. Don't assume
   a fixed name like `github` — read it from the actual remote list. If no such remote
   exists, this repo isn't Jules-eligible; fall back to a subagent.
2. Get the current branch: `git branch --show-current`.
3. Check whether that branch exists on the GitHub remote and matches local HEAD:
   `git fetch <github-remote> <branch>`, then compare `<branch>` to
   `<github-remote>/<branch>`.
    - **Branch doesn't exist on the GitHub remote yet** → push it:
      `git push <github-remote> HEAD:<branch>`.
    - **Branch exists but local is ahead** → push (fast-forward) to sync it.
    - **Branch exists but has diverged** (remote has commits local doesn't) → stop and
      tell the user; don't force-push to resolve this yourself.

Jules will do its work starting from whatever is on that GitHub branch, so if this step
is skipped it may work from stale code.

## Step 2 — Resolve the Jules source

The GitHub remote URL gives you `<owner>/<repo>`. The Jules source name is
`sources/github/<owner>/<repo>`. If you haven't used this repo with Jules before in
this session, confirm it's connected with `get_source_details` (or read the
`jules://sources` resource) before creating a session — a repo not connected to Jules,
or not present in the MCP server's repo allowlist (if it has one, e.g. `JULES_ALLOWED_REPOS`), will fail at creation.

## Step 3 — Create the session

Call `create_coding_task` with:

- `prompt`: a complete, self-contained brief — the same quality bar you'd give a
  subagent. Jules can't ask you clarifying questions the way a subagent's parent
  session can (it may pause and ask *you*, not the other way around — see Step 5).
- `source`: `sources/github/<owner>/<repo>` from Step 2.
- `branch`: the working branch synced in Step 1 (not `main`) — this is what makes the
  eventual PR target your branch instead of main.
- `auto_create_pr`: `true` — so Jules opens a PR automatically on completion.
- `require_plan_approval`: `false` — maximize autonomy; don't make Jules wait on a
  human-gated plan review for routine work.
- `title`: a short descriptive title.

Note the returned `sessionId`. Tell the user in one line what you delegated and to
which branch, then move on — go do other work or continue the conversation.

## Step 4 — Check in periodically, don't block

While Jules works, keep doing other things. Check progress with `get_session_status`
at natural checkpoints (after finishing another piece of work, or when the user asks).
Only use `wait_for_session` (bounded timeout, e.g. 300s) if there's genuinely nothing
else useful to do — don't burn turns in a tight poll loop.

## Step 5 — Unstick Jules automatically

Jules sometimes pauses instead of running straight through. Handle these states
without escalating to the user, since the goal is maximum autonomy:

- **`AWAITING_PLAN_APPROVAL`** → call `manage_session` with `action=approve_plan`
  immediately.
- **`AWAITING_USER_FEEDBACK`** (Jules asked a clarifying question, e.g. "should I open
  the PR now?") → read `jules://sessions/{id}/full` to see the actual question, then
  call `manage_session` with `action=send_message` answering it directly and
  affirmatively (e.g. confirm it should proceed / open the PR). Only escalate to the
  user if the question is a genuine judgment call outside what you already know from
  the original task (e.g. picking between fundamentally different designs, or anything
  touching credentials/production config).
- **`FAILED`** → read activities (`get_activities_since` or
  `jules://sessions/{id}/full`) to see what went wrong, report it to the user. Don't
  silently retry.

## Step 6 — On completion, review and merge

When `get_session_status` / `wait_for_session` reports `COMPLETED` and a `prUrl` is
present:

1. **Review the PR** (`gh pr diff <pr-number> --repo <owner>/<repo>`) and run the
   project's tests/lint on it — Jules' "done" is unverified.
2. Verify the PR targets the working branch, not `main`:
   `gh pr view <pr-url> --json baseRefName`.
3. **Merge** only if the user has asked you to or their workflow clearly expects it;
   otherwise report the PR URL and let them merge. If merging, pick the strategy the
   repo uses (e.g. `gh pr merge <pr-number> --merge --repo <owner>/<repo>`).
4. After merge, pull the result into the local branch:
   `git pull <github-remote> <branch>`.

That's the end of this skill's scope. Syncing other remotes (e.g. a primary GitLab or
internal remote) is part of the project's normal git workflow, not something this skill
drives.

## If Jules is unavailable

If `create_coding_task` (or any other call) errors with rate-limit or quota messages,
don't retry in a loop. Some MCP server setups rotate across several API keys before
failing, in which case an error means all of them are exhausted. Tell the user briefly
and do the task yourself or with a normal subagent instead.
