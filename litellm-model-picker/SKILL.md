---
name: litellm-model-picker
description: Pick the right model/alias from a LiteLLM proxy for a subagent, tool, or one-off task. Use this whenever a subagent or CLI tool needs a model assigned, when comparing which of the models behind a LiteLLM proxy fits a job (coding, reasoning/planning, vision, a specific language, quick/cheap calls), or when someone asks "which model should X use" / "jaki model do tego subagenta" / "wybierz model do...". Also use it to look up available aliases, or to check a model's rate limits before assigning it to something that will make many parallel calls.
---

# LiteLLM Model Picker

A LiteLLM proxy fronts many models from several providers behind one OpenAI-compatible endpoint. This skill picks a
*good* model for a given job without re-deriving the whole catalog each time.

## Step 0 — find the proxy and its config

Don't assume anything about the setup; discover it:

- **Endpoint:** ask the user or look for it in env/config (`OPENAI_API_BASE`, `LITELLM_PROXY_URL`, a shell alias, a
  project `.env`). LiteLLM's default is `http://localhost:4000`.
- **Key:** usually `LITELLM_MASTER_KEY` or a virtual key from the user's env. Never print it or paste it into prompts.
- **Live model list (authoritative for what's available now):**
  ```
  curl -s $BASE/v1/models -H "Authorization: Bearer $KEY"
  ```
  This is also the only reliable source for context-window sizes via `/model/info` (if enabled) — don't guess them from
  general knowledge, they change often.
- **Config file (for tags, limits, fallbacks):** ask the user where it is, or look for `config.yaml` /
  `litellm_config.yaml` near the proxy. Some setups keep a hand-maintained catalog (e.g. a `models.yaml` that generates
  the proxy config) — if one exists, read that rather than the large generated file.

If a `references/model-catalog.md` is present in this skill, it's a curated example of one deployment's catalog — use it
as a hint for model families, but trust the live proxy over it.

## What to look for in the config

Names vary by setup; typical contents:

- model entries — alias(es), underlying `provider/model`, optional tags, and which key group authenticates them
- rate-limit info (`rpm`/`rpd`/`tpm`), either inline or as named profiles
- `fallbacks` — proxy-level automatic fallback chains. Don't hand-roll fallback logic the proxy already does.
- API-key env vars per provider — only relevant for debugging auth failures

When handing a model string to a tool, use the alias exactly as the proxy lists it in `/v1/models`.

## Tags (if the catalog has them)

Common conventions: `coding`, `thinking`/reasoning, `multimodal`/vision, or a language tag. No tag = general-purpose. If
there are no tags, infer from the model family and name.

## Selection heuristic

Work through these in order; stop at a confident pick.

1. **Match the task to a strength.** Code generation/editing → coding model. Multi-step planning or hard reasoning →
   reasoning model. Image input → multimodal. Language-specific output (e.g. Polish) → a model strong in that language.
   Small classification/extraction/summarization → a small fast model is fine and cheaper on limits.
2. **Honor the user's preference** if they name a family or provider ("something from Groq", "a Qwen model") — match
   against the alias or `provider/model` prefix.
3. **Check headroom before assigning to anything high-volume** (parallel subagents, loops). Look up the model's rate
   limits in the config. Models with tight daily limits are fine for occasional calls but bad for fan-out; models with
   generous or no explicit limits are the safe default for volume. When in doubt, prefer the one with more headroom.
4. **Don't stack fallbacks yourself.** If the task needs resilience beyond the proxy's configured fallbacks, say so
   rather than picking several models.
5. **Verify when unsure a model is live** with the `/v1/models` call above, or a one-line test prompt.

Rule of thumb: don't reach for a flagship by default — it burns tighter limits for no benefit on routine work.

## Wiring the pick into a tool

Point the tool at the proxy with standard OpenAI-compatible settings:

```
OPENAI_API_BASE=$BASE/v1
OPENAI_API_KEY=$KEY
```

and set its model field to the alias. How depends on what launches it (Claude Code agent frontmatter,
`aider --model openai/<alias>`, a script's config) — adapt to that. This skill only covers picking *which* alias.

## When presenting a pick

State the alias, why it matched (tag/strength), and a one-line rate-limit caveat if relevant. Keep it short — this is a
lookup, not a report.
