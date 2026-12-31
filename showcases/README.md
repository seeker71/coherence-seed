# `coherence-seed` — Seven End-to-End Showcases

> **▶ [Launch the Interactive Browser Studio (`ck.wasm` · 6-PL ↔ NUMS + Dynamic Runtime WASM JIT)](https://seeker71.github.io/coherence-seed/)** — Write interfaces, classes, methods, and functions in **Python, C#, Java, TypeScript, Rust, or Go**, lower them into one lossless content-addressed NUMS graph with **6/6 identical SHA-256 invariance** (`#showcase=2`, also available natively via `./ck text nums/pl-view.ck`), **dynamically compile NUMS nodes into standalone WebAssembly 1.0 `.wasm` binaries (`#showcase=jit`)**, scrub the Glass Box framebuffer step by step, and test the live 12-band tone reader right in the browser (GitHub Pages from [`docs/`](../docs/), or locally via `python3 -m http.server -d docs 8080`).

One numeric space of immutable nodes, five core axioms ([`axioms/core-axioms.form`](../axioms/core-axioms.form)), one grammar, and a ~3,043-line C bootstrap that the system replaces with machine code it compiles for itself.

## What Exists Together Only Here

| Exclusive Capability | What Happens End to End | Live Browser Lab | Native `./ck` Entry |
| --- | --- | --- | --- |
| **1 · 6-PL ↔ Lossless NUMS Invariance** | Author interfaces, classes, fields, methods, locals, and docstrings in Python, C#, Java, TypeScript, Rust, or Go → lower to one NUMS `b.package` → **6/6 round-trip to the exact same 256-bit SHA-256** | [`#showcase=2`](https://seeker71.github.io/coherence-seed/#showcase=2) | `./ck text nums/pl-view.ck` |
| **2 · Four-Target Codegen & Self-Hosted WebAssembly 1.0 Compilers** | Compile one NUMS graph to AArch64, x86-64 (`ground/compile-unary-x86.ck`), Apple Metal GPU, or WebAssembly 1.0 — natively in pure Form (`form/wasm.ck`, `0` bare reads, `80/80` parity including binary `ground/recursion.ck`) and in the browser (`docs/ck.wasm`, `78/78` 4-way + `1,000/1,000` fuzz parity, `0` traps, `6.44×` checked TCO speedup) | [`#showcase=jit`](https://seeker71.github.io/coherence-seed/#showcase=jit) | `./ck text form/wasm.ck` · `ground/compile-unary-x86.ck` |
| **3 · 39 ms Form Short-Circuit Ahead of 27B/1M Metal LLMs** | Form intercepts bounded integer calculations in **39 ms** (`source: "computed"`) with zero weights loaded — **388× faster** than Qwen 3.8 27B Q8 (`15,150 ms`, `4/5`) alongside DeepSeek V4.1 Flash 1214 (1M context) | [`#showcase=1`](https://seeker71.github.io/coherence-seed/#showcase=1) | `make -s local-ask` · `make qwen-serve` · `make deepseek-1214` |
| **4 · Pure-Form SQLite, TLS 1.3 Crypto, LINQ & HTTP/Postgres** | Zero libsqlite3, OpenSSL, Express, or `libpq`: `sqlite/`, `crypto/`, `data/`, and `network/` implement SQLite B-trees, hardware AES-GCM/X25519/X.509, unified queries, and HTTP/PostgreSQL SCRAM-SHA-256 (`0` failures across all 5 ground suites) | [`#showcase=6`](https://seeker71.github.io/coherence-seed/#showcase=6) | `./ck run ground/sqlite.ck` · `ground/cipher.ck` · `ground/queries.ck` |
| **5 · Pure-Form Git, DocLens & Structural View Editing** | Read Git objects/images (`nums/git.ck`), inspect docs (`nums/doclens.ck`), and edit one NUMS AST through any language view (`nums/view-edit.ck`, `ground/edit.ck` → `yes`) | [`#showcase=2`](https://seeker71.github.io/coherence-seed/#showcase=2) | `./ck run ground/git.ck` · `ground/edit.ck` |
| **6 · Living Glass Box + Post-Mortem Forensics** | Zero-copy shared framebuffer (`make watch`, 5 ms replay, live SVG sparkline scrubber) plus `region/ended.ck` post-mortem inspection of all 18 ended runs after process exit | [`#showcase=3`](https://seeker71.github.io/coherence-seed/#showcase=3) | `./ck run ground/ended-regions.ck` |
| **7 · Sovereign Ed25519 Consent + 22/22 Zero-Regression Rank Adapter** | Dual-signed RFC 8032 Ed25519 circles with immediate `pause` and live tamper rejection (`#showcase=5`, verified against RFC 8032 §7.1 TV1–TV3 + OpenSSL) + caller-scoped integer rank adapter (`22/22` exact, `0` parent regressions) + neural 3,072-dim Metal tone sensing (`44/48` LOTO) | [`#showcase=5`](https://seeker71.github.io/coherence-seed/#showcase=5) · [`#showcase=7`](https://seeker71.github.io/coherence-seed/#showcase=7) | `make -s tone-states` · `learning/train.ck` |

Each showcase below pairs a complete architectural story with copy-pasteable commands and observed outputs captured directly on macOS Apple Silicon from this checkout.

---

## How the Seven Showcases Fit Together

```mermaid
flowchart TB
    AX["Five Core Axioms & One Numeric Node Space<br/>axioms/core-axioms.form"]

    S4["4 · Axiom-Native Control & Durable Continuations<br/>choice · fail · cut · after · timeout · rooms · continuation/"]
    S2["2 · One Node, 9 Lenses, Objects & Native/GPU Codegen<br/>AnTT · Rattle · Python · Rust · objects/ · AArch64 · Metal"]
    S3["3 · The Living Glass Box<br/>Shared Framebuffer · Glass TUI · 5 ms Replay · Reflection · Self-Warming"]
    S6["6 · Ice, Water, Gas & Whole-Machine Mastery<br/>CKNODES · CK_SHARE · Metal/CUDA Queues · Host Account"]
    S1["1 · Executable Tokens, Hidden States & Live A/B Swap<br/>Form BPE · Llama 3.2 3B Metal → Form Recipe · Sanskrit Recipes · A/B"]
    S5["5 · Sovereign Consent, Witness, Value, World, Voice & Learning<br/>Ed25519 Circles · Rank Adapters (22/22) · Key Recovery"]
    S7["7 · Cell Mesh, Push-Ringing Field, Hybrid Routing & Neural Tone<br/>5-Cell Offer Mesh · CK_SHARE Field Ring · Providers · Neural Tone"]

    AX --> S4
    AX --> S2
    S4 --> S3
    S2 --> S6
    S3 --> S1
    S6 --> S1
    S1 --> S5
    S5 --> S7
```

---

## Showcase Index

| # | Showcase | Headline Capabilities Demonstrated | Live Verification Entry |
| :---: | --- | --- | --- |
| **1** | **[Executable Tokens, Hidden States, Word Recipes & Live A/B Swap](01-executable-tokens-gpu.md)** | Pure-Form 128,256-token Llama 3 BPE, 8-lane Metal worker dispatching Form recipes with device-built causal masks, 3,072-dim hidden-state readback, contextual Sanskrit word recipes, live & persisted A/B swapping | `make resident-tokens` · `make resident-replay` · `make resident-states` · `ground/ab-trial.ck` |
| **2** | **[Any PL ↔ Lossless NUMS: Python, C#, Java, TS, Rust, Go, AnTT / Rattle, Objects, JIT & Metal](02-antt-polyglot-cpu-gpu.md)** | Author interfaces, classes, fields, methods, locals, and docs in any of 6 PLs (`nums/pl-view.ck` natively + `ck.wasm` in browser) → 6/6 exact SHA-256 invariance → project to 9 lenses (Python, C#, Java, TS, Rust, Go, AnTT, Rattle, BML), zero-bootstrap objects, native AArch64/x86-64/Metal & dynamic WASM | `./ck text nums/pl-view.ck` · `nums/write-text.ck` · `ground/two-parents.ck` · `make metal-expressions` |
| **3** | **[The Living Glass Box: Framebuffer, "Glass" TUI, 5 ms Replay & Self-Healing](03-living-glass-box.md)** | Zero-copy shared memory framebuffer, 14 ms Form "Glass" TUI, 5 ms video recording/replay, lazy query/reflection/emission, late PID publishing with Metal view healing, runtime self-warming, second-process live lending & event healing | `./ck text region/glance.ck` · `make watch` · `make ask` · `make check-live` |
| **4** | **[Axiom-Native Control: `choice`, `fail`, `cut`, `after`, `rooms` & Continuations](04-axiom-native-control.md)** | Strict node / nothing / fault outcomes, automatic transactional state undo on `fail`, `after` commit hooks suppressing rolled-back effects, `cut` commitment, deadline waits, crash-safe durable continuations, cross-language search trace parity | `ground/choice-reentered.ck` · `ground/cut-through.ck` · `continuation/` · `ground/running-path.ck` |
| **5** | **[Sovereign Consent, Witness, Value, World, Voice, Learning & Key Recovery](05-sovereign-consent-learning.md)** | Dual-signed Ed25519 consent circles with pause/withdraw, claim & silence witnessing, voluntary stewardship ledgers, dual-reader physical world observations, resumable 16 kHz spoken voice turns, caller-scoped zero-regression rank adapters (`22/22`), crash-safe key recovery | `circle-*` · `learning/train.ck` · `witness/` · `value/` · `world/` · `voice/` · `recovery/` |
| **6** | **[Ice, Water, Gas & Whole-Machine Mastery](06-ice-water-gas-host-mastery.md)** | Persistent `.ice` images (`seed-run`), `CK_SHARE` zero-copy substrates with kernel bells & crash repair (`share.mend`), 81 tight memory budgets (4–20 MB, 0 crashes), multi-GB single-leaf reads, cross-process RAM backpressure, 4.7× batched Metal queues + Windows CUDA PTX, `1 ns` patience CPU fallback | `QUEUE_TIMING=1 make gpu-queue` · `make check-image` · `make check-live` |
| **7** | **[Cell Mesh, Push-Ringing `/ck.field`, Hybrid Routing & Neural Tone Sensing](07-cell-mesh-field-hybrid-reasoning.md)** | Five-cell offer mesh with rollback-proof witness receipts, **zero-copy 3-process `CK_SHARE` push-ringing over `field/field.ck`**, `/fg-roster` interop, local-first / Ed25519-sealed external routing, assisted translation, 12-band wave tone + live Llama 3.2 3B hidden-state stance sensing | `make mesh-showcase` · `make mesh-replay` · `make tone-feedback` · `make tone-states` |

---

## Complete Feature-to-Showcase Traceability Matrix

Every unique Form capability and subsystem in this repository maps directly to a showcase:

| Subsystem / Capability | Repository Location | Showcased In |
| --- | --- | --- |
| Five core axioms (offer, silence, boundary, cell, content ID) | [`axioms/core-axioms.form`](../axioms/core-axioms.form) | [All (Hub)](README.md), [4](04-axiom-native-control.md), [7](07-cell-mesh-field-hybrid-reasoning.md) |
| Executable tokens, mounted 8-lane Metal decoder, device causal mask | [`model/`](../model/), [`resident/`](../resident/) | [1](01-executable-tokens-gpu.md) |
| Pure-Form Llama 3 BPE tokenizer (128,256 vocab) & hidden-state readback | [`model/bpe.ck`](../model/bpe.ck), [`model/text-states.ck`](../model/text-states.ck) | [1](01-executable-tokens-gpu.md), [7](07-cell-mesh-field-hybrid-reasoning.md) |
| Live in-process & cross-process A/B trial swapping + persisted winners | [`form/ab.ck`](../form/ab.ck), [`ground/ab-trial.ck`](../ground/ab-trial.ck) | [1](01-executable-tokens-gpu.md), [3](03-living-glass-box.md) |
| Contextual Sanskrit words as executable NUMS recipes | [`translation/sanskrit-recipes.ck`](../translation/sanskrit-recipes.ck), [`spec/sanskrit-recipes.md`](../spec/sanskrit-recipes.md) | [1](01-executable-tokens-gpu.md) |
| Content-addressed numeric space, BMF grammar, lens & settled IDs | [`bmf/`](../bmf/), [`lens/`](../lens/), [`spec/node-encoding.md`](../spec/node-encoding.md) | [2](02-antt-polyglot-cpu-gpu.md) |
| Kind solver, AnTT proof holes, Rattle contracts & 7 polyglot language lenses | [`nums/`](../nums/), [`spec/nums.md`](../spec/nums.md), [`spec/kinds.md`](../spec/kinds.md) | [2](02-antt-polyglot-cpu-gpu.md) |
| Zero-bootstrap transactional objects, post-hoc structural views (`obj.through`) | [`objects/objects.ck`](../objects/objects.ck), [`spec/objects.md`](../spec/objects.md) | [2](02-antt-polyglot-cpu-gpu.md) |
| Self-hosted AArch64/x86-64/Win64 JIT, hardware SHA-256 & Metal GPU codegen | [`form/`](../form/), [`host/`](../host/) | [2](02-antt-polyglot-cpu-gpu.md), [6](06-ice-water-gas-host-mastery.md) |
| Shared memory framebuffer, Glass TUI, 5 ms video replay, late PID publish | [`region/`](../region/), [`tools/fb.ck`](../tools/fb.ck), [`bootstrap/fb.h`](../bootstrap/fb.h) | [3](03-living-glass-box.md) |
| Lazy query engine, structural reflection, typed projections & emission | [`nums/query.ck`](../nums/query.ck), [`spec/query.md`](../spec/query.md), [`spec/reflect.md`](../spec/reflect.md) | [3](03-living-glass-box.md) |
| Runtime self-warming, second-process lending & live event fault healing | [`region/warm.ck`](../region/warm.ck), [`ground/warms-itself.ck`](../ground/warms-itself.ck) | [3](03-living-glass-box.md) |
| Native `choice`, `fail`, `cut`, `all`, `after`, `timeout`, `nothing`, `rooms` | [`spec/core-operations.md`](../spec/core-operations.md), [`ground/`](../ground/) | [4](04-axiom-native-control.md) |
| Crash-safe durable continuations with wake tokens & owner checks | [`continuation/`](../continuation/), [`spec/continuations.md`](../spec/continuations.md) | [4](04-axiom-native-control.md) |
| Dual-signed Ed25519 consent circles & Satsang dialogue branching | [`circle/`](../circle/), [`participant/`](../participant/) | [5](05-sovereign-consent-learning.md), [7](07-cell-mesh-field-hybrid-reasoning.md) |
| Claim auditing, silence vs. pause witnessing & versioned accounts | [`witness/`](../witness/), [`spec/witness-and-teaching.md`](../spec/witness-and-teaching.md) | [5](05-sovereign-consent-learning.md) |
| Voluntary stewardship value ledgers & overflow/dispute proofs | [`value/`](../value/), [`spec/value.md`](../spec/value.md) | [5](05-sovereign-consent-learning.md) |
| Calibrated dual-reader physical world observations & hypothesis ranking | [`world/`](../world/), [`spec/observations.md`](../spec/observations.md) | [5](05-sovereign-consent-learning.md) |
| Consent-gated resumable 16 kHz spoken voice turns | [`voice/`](../voice/), [`spec/voice.md`](../spec/voice.md) | [5](05-sovereign-consent-learning.md) |
| Owned Form language learning, blind intent & zero-regression rank adapters | [`learning/`](../learning/), [`spec/rank-adapter.md`](../spec/rank-adapter.md) | [5](05-sovereign-consent-learning.md) |
| Crash-safe pre-enrolled Ed25519 owner key recovery | [`recovery/`](../recovery/), [`spec/key-recovery.md`](../spec/key-recovery.md) | [5](05-sovereign-consent-learning.md) |
| Ice packed images (`seed-run`), Water `CK_SHARE` substrates & kernel bells | [`ice/`](../ice/), [`share/`](../share/) | [6](06-ice-water-gas-host-mastery.md), [7](07-cell-mesh-field-hybrid-reasoning.md) |
| Multi-GB single-leaf reads, 81 memory budgets, Metal/CUDA queues & host account | [`host/`](../host/), [`share/account.ck`](../share/account.ck) | [6](06-ice-water-gas-host-mastery.md) |
| Five-cell offer mesh, monotonic witness clocks & verifiable public replay | [`mesh/`](../mesh/), [`spec/cell-mesh.md`](../spec/cell-mesh.md) | [7](07-cell-mesh-field-hybrid-reasoning.md) |
| Zero-copy push-ringing `/ck.field` & cross-body `/fg-roster` discovery | [`field/`](../field/), [`spec/field.md`](../spec/field.md) | [7](07-cell-mesh-field-hybrid-reasoning.md) |
| Hybrid local-first / Ed25519-sealed external reasoning & assisted translation | [`provider/`](../provider/), [`translation/`](../translation/) | [7](07-cell-mesh-field-hybrid-reasoning.md) |
| Dual-mode Tone Sensing (12-band waves + Llama 3.2 3B hidden states) | [`tone/`](../tone/), [`spec/tone.md`](../spec/tone.md) | [7](07-cell-mesh-field-hybrid-reasoning.md) |

---

## Quick Start

Build the ~3,005-line C bootstrap and verify the checkout:

```sh
make && make check && make kg
```

Inspect what is currently open across the whole system directly from the live node tracker:

```sh
make ask Q='saved("open-gaps")'
make ask Q='saved("ready-gaps")'
```

Read any stored `.ck` node file through the lens:

```sh
./ck text lens/to-words.ck lens/all.ck < ground/ab-trial.ck
```
