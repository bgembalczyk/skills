---
name: aider-cli
description: Drive aider (the AI pair-programming CLI) non-interactively to make code changes in a git repo. Use this whenever the user wants to delegate a coding task to aider, says things like "use aider", "let aider handle this file/refactor", "użyj aidera", "puść aidera na to", or wants a small, well-scoped coding job done by an external CLI agent rather than editing inline.
---

# Aider CLI

Aider is an AI pair-programming CLI that edits files in a git repo and auto-commits the result. This skill covers
driving it non-interactively.

## Step 0 — check setup

- `aider --version` — confirm it's installed. If not, tell the user (`pipx install aider-chat` /
  `uv tool install aider-chat`), don't install silently.
- Check how models are configured: an alias or wrapper in the shell profile, `~/.aider.conf.yml` / `.aider.conf.yml`,
  `.env`, or provider env vars (`OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `OPENAI_API_BASE` for OpenAI-compatible proxies).
  Use whatever is already set up; don't invent endpoints or keys.
- Run inside a git repo. Aider needs one for edits and commits.

## Step 1 — pick models

Aider has three model roles. Defaults come from the user's config; only override when the task calls for it:

| Flag             | Role                                      | Guidance                                                                                                                              |
|------------------|-------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------|
| `--model`        | Main model, writes the code               | Use a coding-capable model. Go stronger for multi-file refactors or tricky logic; a mid-tier one is plenty for small mechanical edits |
| `--editor-model` | Applies edits in architect mode           | Usually same as `--model`; cheaper/faster is fine                                                                                     |
| `--weak-model`   | Commit messages and history summarization | Cheap and fast, never needs coding strength                                                                                           |

If the user has a model-selection skill or a list of available models (e.g. a proxy catalog), consult it. Otherwise ask
which model to use, or keep the configured default.

Model names use aider's/LiteLLM's format. For an OpenAI-compatible proxy, prefix the proxy's alias with `openai/` (e.g.
`--model openai/my-alias`) and set `OPENAI_API_BASE` / `OPENAI_API_KEY`.

## Step 2 — run non-interactively

- `--message "..."` (`-m`) — give the instruction directly instead of opening the chat
- `--yes-always` — auto-accept confirmations so it doesn't block on input
- Pass target files as trailing arguments so aider doesn't guess scope: `aider <files...> --message "..."`
- Aider with `--message` processes it and exits. Add `--exit` if it lingers.
- A later `--model` overrides an earlier one, so appending your own flag after an aliased `aider` works.

Mechanical fix, single file:

```
aider src/utils/parser.py \
  --message "Fix the off-by-one error in parse_range()" \
  --yes-always
```

Larger refactor, explicit models:

```
aider src/api/ src/models/ \
  --model <strong-coding-model> \
  --editor-model <strong-coding-model> \
  --weak-model <cheap-model> \
  --message "Extract the shared validation logic in src/api/*.py into src/models/validation.py and update call sites" \
  --yes-always
```

Useful extras: `--no-auto-commits` to leave changes uncommitted for review, `--dry-run` to preview, `--read <file>` to
give context without allowing edits.

## After it runs

Check `git status` / `git diff` (or `git log -p` if auto-commit was on) before calling the task done. Aider may not
follow the instruction exactly. If the diff is wrong, refine the `--message` and rerun, or revert and fix by hand.
