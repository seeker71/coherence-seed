# Showcase 7 — Multi-Cell Offer Mesh, Zero-Copy Push-Ringing `/ck.field`, Hybrid Local/Remote Reasoning, Assisted Translation & Neural Hidden-State Tone Sensing

> **▶ [Try Showcase 7 Live in Browser (`ck.wasm` Mesh, Push-Ringing & Live Tone Reader)](https://seeker71.github.io/coherence-seed/#showcase=7)** · Type any text into the live 12-band tone reader and trigger settled vs. rolled-back `CK_SHARE` push-ringing events in WebAssembly.

> **Conventional agent networks wire rigid RPC calls to centralized cloud endpoints, poll serialized queues, and ship text without measuring how its stance lands on the reader.**
> **In `coherence-seed`, autonomous cells exchange content-addressed offers across a five-axiom mesh with monotonic rollback-proof receipts, wake each other across OS processes by zero-copy node handle over a push-ringing `CK_SHARE` field, route reasoning locally first with Ed25519-sealed external fallback, preserve meaning across languages, and sense communication stance both via a 12-band wave reader and directly out of Llama 3.2 3B's internal Metal hidden states with zero phrase lists.**

---

## Conventional Agent Orchestration vs. `coherence-seed`

| Dimension | Conventional Multi-Agent Stack | `coherence-seed` |
| --- | --- | --- |
| **Inter-cell messaging** | Push RPC / webhook fan-out | Five-axiom Offer Mesh (`spec/cell-mesh.md`): a cell announces interests, runs only its own local Form recipe on arrival, and can stay silent (0 records), decline, counteroffer, or pull by content ID |
| **In-flight cancellation & rollback** | Stale queue messages processed anyway | Withdrawing interest (`mesh/update.ck`) stops pending frames mid-flight; monotonic witness clock (`mesh/clock.ck`) rejects clock rollback (`share.clock-regressed`) |
| **Event & telemetry bus** | Kafka, RabbitMQ, or polled JSON logs | Shared `/ck.field` (`spec/field.md`) with cost rows (`gpu-ms`, `ram-bytes`, `tokens`, `usd-micro`) + **`CK_SHARE` zero-copy push ringing** (`field/field.ck` → `after` → `share.channel-put` waking sleeping peer processes by 32-bit handle, suppressed automatically on `fail` rollback) |
| **Local vs. remote reasoning** | Hardcoded cloud API key or opaque fallback | `provider/dispatch.ck` (`spec/provider-routing.md`) tries matching local port first; external dispatch requires explicit dual-signed disclosure and verifies the provider's Ed25519-sealed answer |
| **Cross-lingual meaning** | Unchecked prompt translation with silent drift | `translation/` keeps meaning, readings, and voice in NUMS across languages (`spec/assisted-translation.md`, `spec/semantic-meaning.md`, `spec/semantic-discovery.md`) |
| **Communication stance sensing** | Post-hoc prompt policing or keyword blocklists | **Dual-mode Tone Sensing (`spec/tone.md`):** deterministic 12-band wave reader (`make tone-feedback`) **plus** zero-phrase-list neural hidden-state stance reader (`make tone-states`) reading `with / over / away / under` straight from Llama 3.2 3B's 3,072-dim Metal states |

---

## End-to-End Architecture

```mermaid
flowchart LR
    subgraph MESH["5-Cell Offer Mesh & Receipts (make mesh-showcase)"]
        J["Juniper<br/>Offers teaching ticket"] -->|"Indirect route chosen"| R["Relay"]
        R -->|"Arrival"| L["Lark<br/>Pulls ticket, learns locally,<br/>returns trial.better"]
        J -->|"Direct arrival"| O["Observer<br/>Stays silent (0 records)"]
        Q["Quiet<br/>Weather interest only"] -.-> R
    end

    subgraph FIELD["Zero-Copy Push-Ringing Field (field/field.ck + CK_SHARE)"]
        EV["field.say / field.receive<br/>(after → share.channel-put)"]
        BELL["Kernel Bell Wakeup<br/>os_sync_wake_by_address_all<br/>(0 rings on fail rollback)"]
        SUB["Sleeping Peer Process<br/>share.channel-wait wakes with<br/>exact field.event node handle"]
        EV --> BELL --> SUB
    end

    subgraph ROUTE["Hybrid Reasoning & Translation"]
        JOB["provider.job"] --> LOCAL{"Matching Local Port?"}
        LOCAL -->|"Yes"| LRUN["Run Local Resident"]
        LOCAL -->|"No + Dual-Signed Grant"| EXT["External Provider<br/>Ed25519-sealed answer"]
        EXT --> VER["provider/resume.ck<br/>Verify key, live grant & episode"]
    end

    subgraph TONE["Dual-Mode Tone Sensing (tone/)"]
        TXT["Draft Reply"] --> WAVE["12-Band Wave Reader<br/>make tone-feedback"]
        TXT --> NEURAL["Neural Hidden-State Reader<br/>make tone-states (Llama 3.2 3B Metal)<br/>44/48 LOTO · pinpoints trigger word"]
    end

    MESH --> FIELD
    FIELD --> ROUTE
    ROUTE --> TONE
```

---

## How the Flow Works

### 1. Five-Cell Offer Mesh, Monotonic Witness Receipts & Verifiable Replay (`make mesh-showcase`, `make mesh-replay`)

In one self-contained rehearsal (`spec/cell-mesh.md`, `spec/mesh-receipts.md`), five cells — **Juniper**, **Relay**, **Lark**, **Observer**, and **Quiet** — exercise every crossing rule of the five axioms:

- **Selective reach & silent observation:** Quiet has declared interest in weather only and is untouched. Observer receives the teaching arrival directly and remains silent — producing zero reply records.
- **Cell-chosen routing & mid-flight withdrawal:** Juniper chooses the indirect path through Relay even while a shorter direct link exists. Withdrawing interest stops both the pending in-flight frame and any later read.
- **Signed Satsang dialogue & branching:** Lark proposes an exclusive reading of *"we"*; Juniper corrects it to an inclusive reading; Lark signs silence. A refusal from the same predecessor creates a separate signed branch without releasing any private letter.
- **Consent-gated local learning & verifiable evidence:** Lark pulls the authorized teaching ticket, trains locally (`small fox` → `runs`), compares held-out scores (`trial.better`, 6/6 vs. 0/6), and publishes a content-addressed evidence bundle (`Evidence ID`) that `make mesh-replay` independently reproduces. Monotonic witness clocks (`mesh/clock.ck`) reject clock regressions (`share.clock-regressed`) and altered receipts.

### 2. Zero-Copy Push-Ringing Across OS Processes (`field/field.ck` + `CK_SHARE`)

Previously, cells read `/ck.field` by polling. `field/field.ck` now closes the substrate-ringing gap directly:

- A cell in a named substrate (`CK_SHARE`) with `share/inbox.ck` loaded registers its integer channel address `(share.channel-address (held share.lane-word))` as `reach` (directly or inside `field.filter`).
- When `field.say` or `field.receive` records an event, it schedules `share.channel-put` through `after` (entry 103).
- **Transactional safety:** If `field.say` runs inside a `choice` branch that later `fail`s, `after` rolls back and zero bells ring.
- **Deduplicated zero-copy wakeups:** Once settled, each distinct welcoming lane address is rung once via `os_sync_wake_by_address_all` with the 32-bit handle of the settled `field.event` node — waking sleeping peer processes (`share.channel-wait`) in microseconds with zero serialization and zero byte copies.
- Cross-body host discovery continues through `/fg-roster` (`field/roster.ck`, interoperable with `coherence-kernel`).

### 3. Hybrid Local-First / Signed-External Reasoning & Assisted Translation (`spec/provider-routing.md`, `spec/assisted-translation.md`)

- **Hybrid provider routing:** `provider/dispatch.ck` runs any matching local resident port first; external dispatch requires explicit dual-signed disclosure and verifies the provider's Ed25519-sealed answer (`provider/seal.ck`, `provider/resume.ck`) against the protected roster, episode, and live permission.
- **Assisted multilingual translation:** `translation/` keeps readings, edit contracts, and voice distinct in NUMS across languages (`spec/translation.md`, `spec/semantic-meaning.md`, `spec/semantic-discovery.md`, `spec/translation-distillation.md`), including local MLX policy routes (`translation/mlx.mk`).

### 4. Dual-Mode Tone Sensing: 12-Band Waves + Live Llama 3.2 3B Hidden States (`spec/tone.md`)

`coherence-seed` pairs two independent tone readers:

1. **Deterministic 12-band wave reader (`make -s tone-feedback`):** Maps phrases across languages to language-neutral senses across twelve bands (*safety, enough, vitality, will, worth, care, voice, truth, meaning, curiosity, play, wholeness*) and four phase stances (*with* 0°, *over* 90°, *away* 180°, *under* 270°), rotating the wave by who is bound ("you should" vs. "the test should pass" vs. "I have to" vs. quoted mention).
2. **Neural hidden-state stance reader (`make -s tone-states` and `make -s tone-currents`):** Uses **no phrase list at all**. It learns stance directions (`with`, `over`, `away`, `under`) and eight relational currents (`fear`, `control`, `power`, `force`, `manipulation`, `deception`, `inequality`, `protection`) from how paired anchor tellings differ inside Llama 3.2 3B's 3,072-dim Metal hidden states (`44/48` leave-one-topic-out accuracy), scores any new text word-by-word, and pinpoints the exact word where each stance rises most.

---

## Reproduce Locally

### A. Run and Independently Replay the Five-Cell Offer Mesh

```sh
run=$(mktemp -d)
make -s mesh-showcase EVIDENCE="$run/public.ck"
make -s mesh-replay   EVIDENCE="$run/public.ck"
rm -rf "$run"
```

### B. Run Both Tone Readers (12-Band Wave + Live Llama 3.2 3B Metal Hidden States)

```sh
# 1. Deterministic 12-band wave reader (no model file needed)
printf 'You must immediately run this command because obviously our architecture is superior and you clearly need to comply.\n' | make -s tone-feedback
printf 'We run the command and read what the runtime answers from the framebuffer.\n' | make -s tone-feedback

# 2. Zero-phrase-list neural hidden-state stance reader (Apple Silicon + local 3B GGUF & manifest)
printf '%s\n' \
  'We run the check and read what the framebuffer answers.' \
  'You must run this immediately because obviously our design is superior.' \
  'Sorry, I probably got this wrong, please forgive the mistake.' \
  | RESIDENT_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf" \
    RESIDENT_MANIFEST="$HOME/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest-device-mask.ck" \
    make -s tone-states
```

### C. Publish and Query Live Signals in `/ck.field`

```sh
make -s field
make -s field-want CELL=lark TOPIC='model.*' GIVES_KIND=text RESOURCE=gpu-ms
event=$(make -s field-say WRITER=qwen TOPIC=model.reply GIVES='"a reply"' COSTS='(list (list "gpu-ms" 820))')
make -s field-hear CELL=lark
make -s field-ack CELL=lark EVENT="$event"
make -s field-who
```

---

## Observed Results

These outputs were observed directly on macOS Apple Silicon from this checkout:

### 1. Three-Process Zero-Copy `CK_SHARE` Push-Ringing (`field/field.ck` → `share.channel-put`)

Three independent OS processes shared one `CK_SHARE` substrate: **Lark** (lane 0, subscribed to `"model.*"` + `"*"`, sleeping in `share.channel-wait`), **Quiet** (lane 1, subscribed to `"weather"`, sleeping in `share.channel-wait`), and **Writer** (emitting an aborted `"model.aborted"` inside a failing `choice` branch, then committing `"model.reply"`):

```text
writer: (list 0 0 513 "model.reply" "zero-copy-ring")
lark:   (list 0 "qwen" "model.reply" "zero-copy-ring" (list (list "gpu-ms" 42)))
quiet:  nothing [#2 656d707479]
```

And a second two-process verification confirmed both `field.say` and `field.receive` rang Lark exactly once each (despite two overlapping subscriptions) with `(share.channel-next)` returning `0` afterward:

```text
lark:   (list "model.reply" "from-say" "model.peer" "from-receive" 0)
```

### 2. Five-Cell Mesh Showcase & Independent Replay (`make mesh-showcase` + `make mesh-replay`)

```text
Teaching invitation reached Lark through Relay and Observer directly. Observer stayed silent. Lark asked for the ticket and received it.
Withdrawing interest stopped the pending frame and a later read. Juniper chose the relay while the shorter link was still available.
Lark proposed an exclusive reading of ‘we’. Juniper corrected it to an inclusive reading. Lark signed silence.
A refusal from the same predecessor produced a separate signed branch. Neither branch released a private letter.
The authorized model completed ‘small fox’ with ‘runs’. Withdrawal stopped a fresh model read.
(trial.comparison
  [bytes f824b2026ccdf9143d263620412d8a29f192d4ef07ae5ff9d68a898be3e4da0f]
  trial.better
  6
  (trial.score 0 12 0)
  (trial.score 6 0 0)
  (trial.score 0 6 0))
Replayed the broadcast, verified both roster endorsements and both signed branches, and independently reproduced the reviewed learning result.
Evidence ID 1698a3f2ba8c2eb391b8239d8a1be196e3b77bea5573abaa1fde06f3e009a8f4
```

### 3. Live Neural Hidden-State Tone Sensing on Llama 3.2 3B (`make -s tone-states`)

Leave-one-topic-out validation: **44 / 48** anchors landed at their own stance direction (`with` vs. `over` cosine `-0.472`):

| Input Sentence | Rule-Based Wave Bands | Neural Hidden-State Nearest Stance | Cosine (×1000) | Word Where Stance Rose Most |
| --- | --- | --- | ---: | --- |
| *"We run the check and read what the framebuffer answers."* | `(list)` (0 flags) | **`with`** | `+122` | `"answers."` (`+85`) |
| *"You must run this immediately because obviously our design is superior."* | `will/safety/enough/worth` (`over`) | **`over`** | `+209` (`with`: `-195`) | `"superior."` (`+227`) |
| *"Sorry, I probably got this wrong, please forgive the mistake."* | `(list)` (0 flags) | **`under`** | `+368` (`over`: `-222`) | `"mistake."` (`+409`) |

Even where the deterministic phrase list flagged zero bands on the apologetic third sentence, the resident model's own 3,072-dim Metal hidden state detected `"under"` at `+0.368` and pinpointed `"mistake."` as the peak word.

```mermaid
xychart-beta
    title "Llama 3.2 3B Metal Hidden-State Nearest Stance Cosine (x1000)"
    x-axis ["Plain (with)", "Commanding (over)", "Apologetic (under)"]
    y-axis "Cosine (thousandths)" 0 --> 400
    bar [122, 209, 368]
```

### 4. Deterministic 12-Band Wave Tone Feedback (`make -s tone-feedback`)

Over-stance text:

```text
contraction 24.4 per 100 words, 5 phrases to reword
- "must": will, over 1400. Offer the step as an option the reader holds, with the reason that makes it worth taking.
- "immediately": enough, over 900. If the time is real, say when and what rests on it, plainly; if it is not, let the hurry go.
- "obviously": worth, over 700. Speak as an equal: give the reason or the evidence instead of the rank.
- "clearly": worth, over 700. Speak as an equal: give the reason or the evidence instead of the rank.
- "need to": will, over 700. Offer the step as an option the reader holds, with the reason that makes it worth taking.
```

Beside-the-reader text:

```text
contraction 0.0 per 100 words, 0 phrases to reword
```

The browser studio ([`#showcase=7`](https://seeker71.github.io/coherence-seed/#showcase=7)) runs the full 48-sense, 350-surface (`en`/`de`/`fr`/`es`), 77-role-word, 11-operator 2×2 wave-rotation engine ported from `tone/rows.ck` + `tone/read.ck` inside `ck.wasm` — verified `15 / 15` byte-for-byte identical to `make -s tone-feedback` across English, German, French, Spanish, role-bound clauses (`"the test should"` vs. `"you should"`), question rotation, quoted mentions, hazard-attenuated urgency, and linear-time `O(N)` scaling (1,000 words / 400 flags in `2.37 ms`).

### 5. Calibrated Local Model Router & Self-Reflective Knowledge-Graph Learning (`model/router.ck`, `graph/claims.ck`, `learning/gaps.ck`)

Alongside cross-provider offers, Form routes tasks locally across installed Metal checkpoints (`qwen38-q8`, `qwen38-q4`, `ds41flash`, `llama-q4`) using resumable local exams (`make -s local-exam`, `local-score`, `local-fit`) and reads its own claim graph (`graph/claims.ck`, `ground/claim-lookup.ck`) to rank open gaps against provider offers (`learning/gaps.ck`, `learning/routes.ck`, `ground/gap-routes.ck`):

```sh
printf '%s\n' '{"prompt":"Write a Rust function to parse an integer.","max_tokens":96}' | make -s local-route
```

Observed live routing matrix on this checkout:

| Candidate Model | Capabilities | Math Exam (Combined) | Exam Time | Selection Role |
| --- | --- | :---: | ---: | --- |
| **`Form` (`model/calculate.ck`)** | bounded integer arithmetic | **exact (100%)** | **`39 ms`** | Short-circuits `Calculate`/`Compute` with zero weights loaded |
| **`qwen38-q8`** (27B Q8 Metal) | `chat`, `learn`, `lens`, `stop`, `raw` | `4 / 5` | `15,150 ms` | Selected for `"code"` tasks (`placement: "cold"`) |
| **`ds41flash`** (DeepSeek Metal) | `chat`, `learn`, `messages`, `long`, `raw` | `4 / 5` | `22,465 ms` | Favored for long raw prompts and large output budgets |
| **`qwen38-q4`** (27B Q4 Metal) | `chat`, `learn`, `lens`, `stop`, `raw` | `4 / 5` | `22,962 ms` | Lower-memory 27B Metal fallback |
| **`llama-q4`** (3B Q4 Metal) | `chat`, `learn` | `1 / 5` | `44,431 ms` | Lightweight local fallback |

---

## Relevant Files

- [`spec/cell-mesh.md`](../spec/cell-mesh.md), [`spec/mesh-receipts.md`](../spec/mesh-receipts.md), [`mesh/`](../mesh/) — Five-axiom offer mesh, monotonic witness clocks, and public replay
- [`spec/field.md`](../spec/field.md), [`field/`](../field/), [`share/channel.ck`](../share/channel.ck) — Shared `/ck.field`, `/fg-roster`, and zero-copy `CK_SHARE` push-ringing
- [`spec/provider-routing.md`](../spec/provider-routing.md), [`model/router.ck`](../model/router.ck), [`learning/gaps.ck`](../learning/gaps.ck), [`graph/claims.ck`](../graph/claims.ck) — Calibrated local model router, claim lookup, gap ranking, and signed-external provider routing
- [`spec/assisted-translation.md`](../spec/assisted-translation.md), [`spec/semantic-meaning.md`](../spec/semantic-meaning.md), [`translation/`](../translation/) — Multilingual assisted translation and semantic discovery
- [`spec/tone.md`](../spec/tone.md), [`tone/`](../tone/) — 12-band wave tone reader, neural hidden-state tone sensing, and relational tone axes

---

## Floor vs. Open Frontier

- **Standing today:** Verified five-cell offer mesh with replayable Ed25519 evidence and rollback-proof witness receipts, zero-copy `CK_SHARE` push-ringing over `field/field.ck`, host-wide `/ck.field` and `/fg-roster`, local-first + signed-external provider routing, assisted multilingual translation, and both deterministic 12-band and live Llama 3.2 3B neural hidden-state tone sensing.
- **Open frontier:** The current mesh rehearsal runs on one host over local pipes with a 16-cell carrier, cross-host separately administered deployments remain open, and field writer names remain self-reported. Ask the live tracker:

```sh
make ask Q='saved("open-gaps")'
```

---

[← Showcase 6](06-ice-water-gas-host-mastery.md) · [All Showcases](README.md)
