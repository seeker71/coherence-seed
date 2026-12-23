# Showcase 1 — Executable Tokens, Neural Hidden-State Probing, Contextual Word Recipes & Live A/B Swap

> **▶ [Try Showcase 1 Live in Browser (`ck.wasm` Lab 1)](https://seeker71.github.io/coherence-seed/#showcase=1)** · Run token → Form recipe dispatch, contextual Sanskrit indexical resolution, and live A/B candidate races in WebAssembly (or locally via `python3 -m http.server -d docs 8080`).

> **In most AI runtimes, a token is inert text that leaves the GPU, crosses a JSON/HTTP boundary, and calls an untrusted host tool.**
> **In `coherence-seed`, tokens, recipes, contextual natural-language words, and compiled machine code live in one content-addressed numeric space: a predicted Llama 3.2 3B token dispatches a Form recipe directly on a mounted Metal worker, causal masks are built on-device with zero host upload, 3,072-coordinate Float32 hidden states are read straight back into Form, Sanskrit words carry executable referent recipes, and live A/B trials race candidate code beside incumbents in place.**

---

## Conventional AI Stack vs. `coherence-seed`

| Dimension | Conventional LLM + Tool Stack | `coherence-seed` |
| --- | --- | --- |
| **Token meaning** | Opaque integer decoded to UTF-8 text on the host | Content-addressed node ID inside the same numeric space as recipes and data |
| **Tokenizer** | External Rust/C++ library (`tiktoken`, `tokenizers`) | Pure-Form Llama 3 BPE tokenizer (`model/bpe.ck`) reading 128,256 tokens directly from GGUF pieces |
| **Action dispatch** | Regex or JSON tool parser over text output | Predicted token ID selects a registered Form recipe directly (`model/host-decode.ck`, `resident/route.ck`) |
| **Attention mask** | Rebuilt on CPU every turn and copied to GPU | Computed on device in the first stage of each batch (`causal_mask_f16`, `model/mask-manifest.ck`) |
| **Hidden-state access** | Separate embedding server or modified inference fork | Direct 3,072-dim Float32 last-layer RMS-norm & unit-norm mean-pooled readback (`model/text-states.ck`) |
| **Contextual language** | Prompt engineering with silent hallucination on missing context | Words carry executable NUMS recipes (`translation/sanskrit-recipes.ck`) that resolve speaker/place/day or preserve `sa.missing` |
| **Request ownership** | Implicit in callback order or connection state | Immutable `resident.request` carrying weights SHA-256, vocabulary SHA-256, history ID, and caller occurrence |
| **Implementation upgrades** | Full service restart or feature flag outside the VM | Live `ab` trial (`form/ab.ck`) runs candidate beside baseline in-process, promotes on parity + speed, drops on first mismatch, and persists winners as nodes |

---

## End-to-End Architecture

```mermaid
flowchart LR
    subgraph TOK["Pure-Form Tokenization & Contextual Word Recipes"]
        BPE["model/bpe.ck<br/>128,256 Llama 3 BPE vocab<br/>40 multilingual texts verified"]
        SA["translation/sanskrit-recipes.ck<br/>अहम् अत्र। श्वः। → Mira garden। 101।"]
    end

    subgraph GPU["Mounted Resident Metal Worker (Llama 3.2 3B Q4_K_M)"]
        M["causal_mask_f16<br/>Device-built causal mask<br/>(0 CPU mask bindings)"]
        D["28-Layer Decoder<br/>8 parallel lanes"]
        H["3,072-dim Float32 Hidden States<br/>+ Unit-Norm Mean Pooling"]
        M --> D --> H
    end

    subgraph FORM["Form Runtime & Content-Addressed Store"]
        BPE --> M
        D -->|"Token 128006"| R["Action Dispatch<br/>Registered Form subtraction recipe"]
        R -->|"25 - 5 = 20<br/>or 25 - 3 = 22"| F["Next Input Frame<br/>Selected on mounted worker"]
        F --> M
        D -->|"Token 14 (for 20)<br/>Token 56012 (for 22)"| O["Verified Next Token<br/>Matches greedy llama.cpp"]
    end

    subgraph AB["Live A/B Swap Inside the Runtime (form/ab.ck)"]
        B["Baseline Recipe"] --- T["Live A/B Trial<br/>Runs both on real inputs"]
        C["Candidate Code<br/>(Native CPU or Metal GPU)"] --- T
        T -->|"Parity + Faster"| KEEP["Promote & Persist Winner Node"]
        T -->|"Any Mismatch / Slower"| DROP["Drop & Retain Baseline"]
    end
```

---

## How the Flow Works

### 1. Pure-Form Llama 3 BPE Tokenization (`model/bpe.ck`)

`model/bpe.ck` reads `tokenizer.ggml.tokens` straight from the local GGUF file one piece at a time (`(file p (list at n))`), applies Llama 3's Unicode category split (`translation/unicode-categories.ck`), and merges adjacent pairs by lowest token ID — no Python, no Rust, no C tokenizer library. `make resident-tokens` verifies all 128,256 vocabulary entries across 40 texts spanning English, German, Greek, Russian, Arabic digits, Japanese, Chinese, emoji, code, and whitespace runs against `llama-tokenize --no-escape`.

### 2. Executable Tokens on a Mounted 8-Lane Metal GPU Worker (`make resident-replay`)

In [`spec/resident-inference.md`](../spec/resident-inference.md), a 28-layer Llama 3.2 3B (`Q4_K_M`) checkpoint is mounted as an eight-lane resident Metal image (`manifest-device-mask.ck`):

1. **Content-pinned identity.** Before executing a turn, the runtime pins the exact weights SHA-256 (`dba8d50e...`) and complete `tokenizer.*` vocabulary SHA-256 (`d6ee1fd0...`). Changing weights, normalization rules, or special tokens changes the pin.
2. **Zero-CPU causal mask.** Each turn's causal attention mask is written on the GPU by `causal_mask_f16` (`model/mask-manifest.ck`) directly from each lane's position buffer. A second process querying the live worker's framebuffer mid-inference confirms the mask buffer is never bound from the CPU.
3. **Token → Form recipe → feedback token.** All eight lanes start at BOS (`128000`). The decoder predicts `128006`, which selects a registered Form subtraction recipe. Feeding two counterfactual arguments through the same mounted worker produces two distinct feedback tokens and two distinct downstream model predictions:

| Arguments | Observed First Token | Form Recipe Result | Observed Next Token (All 8 Lanes) | Reference Match |
| --- | ---: | ---: | ---: | --- |
| `25, 5` | `128006` | `20` | `14` | Matches greedy `llama.cpp` |
| `25, 3` | `128006` | `22` | `56012` | Matches greedy `llama.cpp` |

4. **Grouped batching with strict request ownership.** `resident/route.ck` tracks each in-flight request by `(context, occurrence, input)`. Out-of-order replies, duplicate deliveries, and reused lanes stay bound to their exact owner, while an invalid token leaves its entire batch unpublished.

### 3. Direct 3,072-Coordinate Hidden-State & Embedding Readback (`make resident-states`)

`model/text-states.ck` reads both the next token and the full 3,072 Float32 last-layer post-RMS-norm state vector directly from allocation `256` on the Metal worker, verifying 17 texts, 816 sampled coordinates, 9 turns, and 18,432 device-built mask cells against Metal `llama-debug`, plus unit-norm native mean pooling. (Showcase 7 uses these exact internal states to sense communication stance with zero phrase lists.)

### 4. Contextual Sanskrit Words as Executable Form Recipes (`spec/sanskrit-recipes.md`)

Words themselves can carry executable Form recipes. In `translation/sanskrit-recipes.ck`, Sanskrit indexicals (`अहम्` *I*, `त्वम्` *you*, `अत्र` *here*, `अद्य` *today*, `श्वः` *tomorrow*, `ह्यः` *yesterday*) carry recipes that read the active utterance context (`sa.context speaker addressee place day`). Given `(sa.context "Mira" "Ravi" "garden" 100)`, the utterance `अहम् अत्र। श्वः।` resolves to `Mira garden। 101।` with full content-ID provenance — while an unattributed nested quotation preserves `sa.missing sa.day` rather than guessing.

### 5. Live A/B Swapping & Persistent Winner Promotion (`form/ab.ck`)

[`form/ab.ck`](../form/ab.ck) lets any bound recipe or compiled target be raced live against a candidate implementation without stopping the process:

- **Zero-trust parity:** Both baseline and candidate run on live inputs; every output is compared node-for-node.
- **First-mismatch drop:** On any answer or fault difference, the trial drops the candidate, logs the exact failing argument tuple, and leaves the baseline serving uninterrupted.
- **Performance gate & persistence:** A slower candidate is dropped after the sample window even at 100% parity; a faster candidate with 0 mismatches is promoted and stored as a node beside the recipe it replaced, re-checked on reload, and ignored if the underlying recipe ever changes (`make check-live`).

---

## Reproduce Locally

### A. Live A/B Swap Trial (runs on any checkout, no model file needed)

```sh
./ck run ground/ab-trial.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck
```

### B. Contextual Sanskrit Words as Executable Recipes (no model file needed)

```sh
dir=$(mktemp -d)
printf '%s' '(sa.context "Mira" "Ravi" "garden" 100)' | ./ck text lens/to-canonical.ck lens/all.ck > "$dir/context.nums"
printf '%s' 'अहम् अत्र। श्वः।' | make -s sanskrit-turn SANSKRIT_CONTEXT="$dir/context.nums" > "$dir/turns.nums"
make -s sanskrit-read < "$dir/turns.nums" > "$dir/reading.nums"
make -s sanskrit-gloss SANSKRIT_TURNS="$dir/turns.nums" < "$dir/reading.nums"
rm -rf "$dir"
```

### C. Pure-Form BPE Tokenizer, 8-Lane Metal Replay & Hidden-State Readback (Apple Silicon + local 3B GGUF & manifest)

```sh
export RESIDENT_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf"
export RESIDENT_MANIFEST="$HOME/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest-device-mask.ck"
make resident-tokens
make resident-replay
make resident-states
```

---

## Observed Results

These outputs were observed directly on macOS Apple Silicon from this checkout:

### 1. Live A/B Trial (`./ck run ground/ab-trial.ck`)

```text
(list
  (list yes yes yes no yes yes yes)
  (list #1200 "kept" 8 0 (list) yes)
  (list #1201 "dropped" 8 0 (list) yes)
  (list #1202 "dropped" 6 6 (list 25) yes)
  (list 820 820 325)
  (list
    (list #1203 "dropped" 1 1 (list 20) yes)
    (list #1204 "dropped" 1 1 (list 20) yes)
    (list #1205 "dropped" 1 1 (list 20) yes)
    no
    6
    (list 3 4))
  (list yes yes yes))
```

- `#1200`: `"kept"` after 8 samples, 0 mismatches (faster, exact parity → promoted).
- `#1201`: `"dropped"` after 8 samples, 0 mismatches (slower → baseline retained).
- `#1202`: `"dropped"` after 6 samples, 6 mismatches (wrong answer recorded on input `25`).
- `#1203`, `#1204`, `#1205`: dropped on the very first mismatch (`1 1 (list 20)`).

### 2. Contextual Sanskrit Indexical Resolution (`make sanskrit-gloss`)

```text
Mira garden। 101।
```

### 3. Pure-Form BPE Tokenizer, Resident Metal Replay & Hidden-State Verification

```text
resident tokens: (list yes 128256 40 263) (agrees, vocabulary, texts, tokens)
resident replay: the eight lanes of each frame answered the next token llama.cpp gives, after the action chose its frame
resident inference: two batches retained request ownership through lane reuse; a bad token left its batch unpublished
resident states: (list yes 17 816 9 6 18432) (agree, texts, values, turns whose mask was read back, of them with lanes at different positions, mask cells)
resident states: the worker, asked through its region, answered its bound inputs while its turns ran, the mask not among them, and between turns its held copied and bound inputs as its own cells hold them
resident mean pooling: the native vector agrees with the sampled reference and has unit norm
```

### 4. Pure-Form 27B Qwen 3.8 Metal Engine & 39 ms Arithmetic Short-Circuit (`spec/qwen.md`, `make -s local-ask`)

Beyond the 8-lane Llama 3.2 3B worker, `qwen/metal.ck` and `qwen/server.ck` run **Qwen 3.8 27B** (`Q4_K_M` and `Q8_0`, combining recurrent DeltaNet blocks with full attention) directly on Apple Silicon Metal via `metal.shared-weights` and `metal.advance` — with zero `llama.cpp`, zero Python, and zero Ollama sidecars.

Sitting in front of all four native Metal models (`qwen38-q8`, `qwen38-q4`, `ds41flash`, `llama-q4`), `model/calculate.ck` and `model/router.ck` intercept bounded integer prompts (`Calculate ...` / `Compute ...`) directly in Form **before loading a single model weight**:

```sh
printf '%s\n' '{"prompt":"Calculate 12 * 15 + 7","max_tokens":16}' | make -s local-ask
```

Observed output from this checkout (compared directly against the 5-item math exam timings carried in the router's own response):

```json
{"model":"Form","source":"computed","status":"stop","text":"187","routing":{"task":"math","model":"Form","placement":"computed","router":"Form","candidates":[{"model":"qwen38-q8","exam":{"combined":{"hits":4,"n":5,"ms":15150}}},{"model":"qwen38-q4","exam":{"combined":{"hits":4,"n":5,"ms":22962}}},{"model":"ds41flash","exam":{"combined":{"hits":4,"n":5,"ms":22465}}},{"model":"llama-q4","exam":{"combined":{"hits":1,"n":5,"ms":44431}}}]},"elapsed_ms":39}
```

```mermaid
xychart-beta
    title "Math Latency: Form Short-Circuit vs. Local Metal LLMs (ms — Lower Is Better)"
    x-axis ["Form (100%)", "qwen38-q8 (4/5)", "ds41flash (4/5)", "qwen38-q4 (4/5)", "llama-q4 (1/5)"]
    y-axis "Milliseconds" 0 --> 46000
    bar [39, 15150, 22465, 22962, 44431]
```

Form returned exact `"187"` in **39 ms** with zero weights mounted — **388× faster** than `qwen38-q8` (`15,150 ms`, `4/5`) and **1,139× faster** than `llama-q4` (`44,431 ms`, `1/5`). Open-ended prompts (`"Write a Rust function to parse an integer."`) bypass the calculator and route directly to the highest-ranked calibrated Metal model (`"model":"qwen38-q8"`, `"router":"Form"`).

---

## Relevant Files

- [`spec/resident-inference.md`](../spec/resident-inference.md), [`spec/qwen.md`](../spec/qwen.md), and [`spec/sanskrit-recipes.md`](../spec/sanskrit-recipes.md) — Resident Llama 3.2 3B and Qwen 3.8 27B Metal engines, local router, arithmetic short-circuit, and contextual Sanskrit word recipes
- [`resident/route.ck`](../resident/route.ck) and [`resident/call.ck`](../resident/call.ck) — Immutable request routing and typed local worker pipe calls
- [`model/bpe.ck`](../model/bpe.ck), [`model/calculate.ck`](../model/calculate.ck), [`model/router.ck`](../model/router.ck), [`qwen/server.mk`](../qwen/server.mk) — Pure-Form Llama 3 BPE, arithmetic short-circuit, calibrated model router, and Qwen 3.8 27B Metal runner
- [`form/ab.ck`](../form/ab.ck) and [`ground/ab-trial.ck`](../ground/ab-trial.ck) — Live A/B promotion and mismatch-drop ground program
- [`translation/sanskrit-recipes.ck`](../translation/sanskrit-recipes.ck) — Executable Sanskrit referent recipes

---

## Floor vs. Open Frontier

- **Standing today:** Pure-Form 128,256-token Llama 3 BPE matching `llama.cpp`, 8-lane Llama 3.2 3B Metal turns with device-built causal masks and 3,072-dim hidden-state readback, deterministic Form action feedback, executable Sanskrit indexicals, and live/persisted A/B swapping.
- **Open frontier:** Multi-position turns, broader multi-action vocabularies, open-ended text tool selection, and multi-client GPU scheduling remain open work. Ask the live tracker directly:

```sh
make ask Q='saved("open-gaps")'
```

---

[← All Showcases](README.md) · [Next: Showcase 2 — AnTT-Verified Polyglot Nodes & Objects →](02-antt-polyglot-cpu-gpu.md)
