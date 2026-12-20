# Model catalog (characteristics)

**Example catalog from one deployment** — not a description of your proxy. Models and aliases here may not exist on
yours; check `/v1/models` first. Use it as a guide to what the model *families* are good at, grouped by purpose rather
than provider. Aliases are short/plain forms and may differ from yours.

**A note on confidence:** characteristics for well-established model families (Llama, Mistral, Gemini/Gemma, DeepSeek
R1, Cohere Command, Qwen, Phi) are based on known lineage. For versions newer than early-2026 (Gemini 3.5, Qwen 3.5,
GLM-5.1, Kimi k2.6, DeepSeek v4, MiniMax M2.7, Nemotron 3, Mistral Medium 3.5, StepFun 3.x, etc.), exact benchmarks
aren't reliably known — descriptions below are inferred from naming (size, tier word) and the base family's known
character, not verified numbers. If a choice is high-stakes, verify against your proxy's `/v1/models` or a quick test
prompt rather than trusting the blurb blindly. A few small/obscure entries have no reliable public info at all —
marked "unclear" rather than guessed.

## Coding (`tags: [coding]`)

| Alias                      | Family                 | Notes                                                                                                                                    |
|----------------------------|------------------------|------------------------------------------------------------------------------------------------------------------------------------------|
| `qwen3-coder`              | Qwen (OpenRouter free) | Qwen's dedicated coding line — strong general coding, good default for code-editing subagents                                            |
| `codestral`                | Mistral (Studio)       | Mistral's code-completion specialist — good for fill-in-the-middle / autocomplete-style work                                             |
| `devstral`                 | Mistral (Studio)       | Mistral's *agentic* coding model — tuned for multi-step tool use and editing, better fit than Codestral for an agentic CLI-tool subagent |
| `devstral-medium`          | Mistral (Studio)       | Larger Devstral — pick over `devstral` when task complexity is higher and Mistral Studio limits allow it                                 |
| `north-mini-code`          | Cohere / OpenCode Zen  | Cohere's small code-focused model — lightweight, decent for quick code Q&A rather than large diffs                                       |
| `qwen2.5-coder-1.5b-hailo` | Local (Hailo)          | Runs on local hardware, no rate limit — very small, use for trivial/fast completions only, weak on complex code                          |
| `qwen2.5-coder-7b-hailo`   | Local (Hailo)          | Bigger local coder, still no rate limit — better default than the 1.5b local variant when local/offline matters                          |

## Reasoning / multi-step thinking (`tags: [thinking]`)

| Alias                             | Family                                     | Notes                                                                                                                                     |
|-----------------------------------|--------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------|
| `nemotron-3-nano-omni-reasoning`  | NVIDIA Nemotron (MoE, 3B active/30B total) | Reasoning-tuned NVIDIA nano — cheap-ish reasoning, free on OpenRouter                                                                     |
| `lfm-2.5-1.2b-thinking`           | Liquid AI                                  | Tiny (1.2B) reasoning model — fast/cheap chain-of-thought for lightweight planning, not a substitute for a large model on hard problems   |
| `groq-compound` / `compound-mini` | Groq "Compound"                            | Groq's agentic/tool-orchestrating reasoning models, served on Groq's very fast inference — good when you want reasoning *and* low latency |
| `cohere-command-a-reasoning`      | Cohere Command A                           | Cohere's reasoning-tuned flagship-tier model                                                                                              |
| `deepseek-r1-distill-llama-70b`   | DeepSeek R1 distilled into Llama-70B       | Strong open-weight reasoning lineage (DeepSeek R1) at 70B scale — solid pick for genuinely hard planning/reasoning subagent work          |

## Multimodal / vision (`tags: [multimodal]`)

| Alias                     | Family             | Notes                                                                               |
|---------------------------|--------------------|-------------------------------------------------------------------------------------|
| `nemotron-nano-12b-v2-vl` | NVIDIA Nemotron VL | Small vision-language model, free on OpenRouter                                     |
| `phi-4-multimodal`        | Microsoft Phi-4    | Small but capable vision+text model — Phi line is known for punching above its size |
| `cohere-command-a-vision` | Cohere Command A   | Vision-capable Cohere flagship-tier model                                           |

## Polish language (`tags: [polish]`)

| Alias                      | Family                    | Notes                                                                                                               |
|----------------------------|---------------------------|---------------------------------------------------------------------------------------------------------------------|
| `pllum-12b-instruct`       | PLLuM (CYFRA/govt-backed) | Purpose-built for Polish — pick this over a general multilingual model whenever Polish quality specifically matters |
| `bielik-11b-v3.0-instruct` | Bielik (SpeakLeash)       | Popular community Polish open model, strong Polish fluency                                                          |

## General-purpose — fast/cheap tier

Good defaults for high-volume, low-complexity subagent work (classification, extraction, short summaries). Prefer these
over flagship models when the task doesn't need deep reasoning — cheaper on rate limits, faster responses.

| Alias                                            | Family                    | Notes                                                                                                      |
|--------------------------------------------------|---------------------------|------------------------------------------------------------------------------------------------------------|
| `gemini-flash-lite` (2.5 / 3.1)                  | Google Gemini             | Google's cheapest/fastest flash tier — tight `rpd` though (20–500), check `limits:` before high-volume use |
| `gemma-4-31b-it`, `gemma-4-26b-a4b-it`           | Google Gemma (open)       | Solid small open models, generous `rpd` (1500) — good default for volume work                              |
| `gemma-3n-e2b-it`, `gemma-3n-e4b-it`             | Google Gemma 3n           | Efficient "edge"-oriented small models                                                                     |
| `gemma-2-2b-it`                                  | Google Gemma 2            | Older/smaller Gemma, use only for trivial tasks                                                            |
| `llama-3.2-3b-instruct`, `llama-3.2-1b-instruct` | Meta Llama                | Very small/fast Meta models — weak reasoning, fine for simple deterministic-ish tasks                      |
| `llama-3.1-8b-instruct`                          | Meta Llama                | Meta's small mainstream model, well-rounded for its size                                                   |
| `nemotron-nano-9b-v2`, `nemotron-nano-30b-a3b`   | NVIDIA Nemotron nano tier | NVIDIA's efficient small/mid models                                                                        |
| `gpt-oss-20b`                                    | OpenAI (open-weight)      | Smaller of OpenAI's two open models, decent general quality                                                |
| `ministral-3b`, `ministral-8b`, `ministral-14b`  | Mistral                   | Mistral's efficient small tier                                                                             |
| `groq-llama-3.1-8b-instant`                      | Meta Llama via Groq       | Very fast inference (Groq hardware), generous `rpd` (14400) — great for parallel subagent fan-out          |
| `groq-allam-2-7b`                                | SDAIA ALLaM               | Arabic-focused base model — only relevant if Arabic-language handling comes up                             |
| `mistral-small-latest`                           | Mistral                   | Mistral's small mainstream tier                                                                            |
| `nemotron-mini-4b-instruct`                      | NVIDIA Nemotron           | Tiny/fast NVIDIA model                                                                                     |
| `solar-10.7b-instruct`                           | Upstage Solar             | Known for strong performance relative to its size                                                          |

## General-purpose — mainstream/mid tier

Reasonable default when a task is a normal coding/writing/analysis job that doesn't clearly need flagship-level quality.

| Alias                                      | Family                          | Notes                                                                                                            |
|--------------------------------------------|---------------------------------|------------------------------------------------------------------------------------------------------------------|
| `gemini-flash` (2.5 / 3 / 3.5)             | Google Gemini                   | Google's mainstream flash tier — capable general model, but tight `rpd` (5–20), not for high-volume parallel use |
| `llama-3.3-70b-instruct`                   | Meta Llama                      | Meta's current mainstream 70B — solid general reasoning and writing                                              |
| `groq-llama-3.3-70b-versatile`             | Meta Llama via Groq             | Same model family, fast Groq inference                                                                           |
| `mistral-medium` / `mistral-medium-latest` | Mistral                         | Mistral's mainstream mid-tier                                                                                    |
| `qwen3-next-80b-a3b-instruct`              | Qwen (MoE, 3B active/80B total) | Efficient MoE — good quality/cost tradeoff                                                                       |
| `gpt-oss-120b`                             | OpenAI (open-weight)            | Larger of OpenAI's two open models, strong general-purpose default                                               |
| `mixtral-8x7b-instruct`                    | Mistral (classic MoE)           | Older but well-understood MoE, dependable general quality                                                        |
| `glm-4.7`                                  | Zhipu GLM (via Cerebras)        | GLM line is generally strong at coding + general tasks; served on fast Cerebras inference                        |
| `llama-3.1-70b-instruct`                   | Meta Llama                      | Meta's previous-gen 70B mainstream model                                                                         |
| `sarvam-m`                                 | Sarvam AI                       | India-focused lab — likely a good pick if Indic-language handling comes up                                       |

## General-purpose — flagship / hardest tasks

Reach for these when a task genuinely needs the strongest reasoning/quality available, not for routine work — they tend
to have tighter limits or be larger/slower.

| Alias                                                                | Family                                       | Notes                                                                                                                                           |
|----------------------------------------------------------------------|----------------------------------------------|-------------------------------------------------------------------------------------------------------------------------------------------------|
| `nemotron-3-ultra-550b-a55b`                                         | NVIDIA Nemotron (MoE, 55B active/550B total) | NVIDIA's largest available here — flagship-tier                                                                                                 |
| `nemotron-3-super-120b-a12b`                                         | NVIDIA Nemotron                              | Upper-mid flagship, cheaper than Ultra                                                                                                          |
| `mistral-large-3-675b-instruct`                                      | Mistral                                      | Mistral's largest/flagship model                                                                                                                |
| `qwen3.5-397b-a17b`, `qwen3.5-122b-a10b`                             | Qwen (MoE flagships)                         | Qwen's largest available tiers                                                                                                                  |
| `glm-5.1`                                                            | Zhipu GLM                                    | Zhipu's flagship line                                                                                                                           |
| `minimax-m2.7`                                                       | MiniMax                                      | MiniMax models have historically emphasized long context                                                                                        |
| `kimi-k2.6`                                                          | Moonshot AI Kimi                             | Kimi line has historically emphasized very long context handling                                                                                |
| `deepseek-v4-pro`, `deepseek-v4-flash`                               | DeepSeek                                     | DeepSeek line is known for strong reasoning/coding at competitive size — `flash` = faster/cheaper variant, `pro` = higher quality               |
| `hermes-3-llama-3.1-405b`                                            | Nous Research (Llama-405B fine-tune)         | Large, less-filtered instruction-following fine-tune — strong raw capability, fewer guardrails than a typical vendor model                      |
| `cohere-command-a-plus`, `cohere-command-r-plus`, `cohere-command-r` | Cohere Command                               | Cohere's mainstream-to-flagship line — historically strong at RAG and tool-use specifically                                                     |
| `llama-3.3-nemotron-super-49b` (v1 / v1.5)                           | NVIDIA fine-tune of Llama                    | Reasoning-boosted Llama fine-tune                                                                                                               |
| `mistral-medium-3.5`                                                 | Mistral                                      | Newer mid/flagship Mistral tier                                                                                                                 |
| `magistral-medium`                                                   | Mistral                                      | Mistral's reasoning-oriented line (despite lacking the `thinking` tag in that config) — worth considering alongside the tagged reasoning models |
| `dracarys-llama-3.1-70b-instruct`                                    | Abacus.AI (Llama fine-tune)                  | Community fine-tune historically oriented toward coding, despite lacking the `coding` tag in that config                                        |
| `dolphin-mistral-24b-venice-edition`                                 | Cognitive Computations (Mistral fine-tune)   | "Dolphin" fine-tunes are typically less filtered/more permissive than the base model                                                            |
| `step-3.7-flash`, `step-3.5-flash`                                   | StepFun                                      | "Flash" here means StepFun's faster tier, not necessarily small                                                                                 |
| `mistral-nemotron`                                                   | NVIDIA/Mistral collab                        | Cross-vendor tuned model                                                                                                                        |

## Unclear / no reliable info

These appeared in that deployment's config but there's no confident public information to characterize them — don't
assume capability from the name, test directly if you need to use one:

- `nex-n2-pro` (OpenRouter)
- `owl-alpha` (OpenRouter)
- `big-pickle` (OpenCode Zen)
- `laguna-xs.2`, `laguna-m.1` (Poolside) — Poolside is a coding-focused AI lab, so these plausibly lean toward code, but
  no verified specifics
- `mimo-v2.5` (OpenCode Zen)
