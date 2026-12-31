# Showcase 5 — Sovereign Consent, Satsang Circles, Witness & Value Ledgers, World Observations, Spoken Voice, Local Learning & Key Recovery

> **▶ [Try Showcase 5 Live in Browser (`ck.wasm` Live RFC 8032 Ed25519 Consent & Rank Adapter Lab)](https://seeker71.github.io/coherence-seed/#showcase=5)** · Generate live RFC 8032 Ed25519 keypairs inside WebAssembly (verified against RFC 8032 §7.1 test vectors 1–3, OpenSSL cross-verification, and small-order point rejection), sign Alice ↔ Bob share/listen/pause grants, test live excerpt tampering (`fault "signature.invalid"`), and rotate owner keys through signed recovery charters.

> **Most AI platforms treat user data as a default-readable feed, merge unverified claims into global weights with silent regressions, and treat key loss as either permanent lockout or centralized admin override.**
> **In `coherence-seed`, every human-facing and agent-facing boundary — private journals, witness claim audits, voluntary stewardship ledgers, calibrated physical world observations, resumable spoken voice turns, regression-proof local rank adapters, and crash-safe key recovery — runs on the same explicit, revocable, Ed25519-signed consent protocol.**

---

## Conventional Data & Learning Pipeline vs. `coherence-seed`

| Dimension | Conventional Cloud / ML Stack | `coherence-seed` |
| --- | --- | --- |
| **Default visibility** | Shared or logged unless opted out | Private journal stays local; silence produces zero reply records (`spec/participant-circle.md`) |
| **Consent granularity** | Broad terms-of-service checkbox | Separate signed grants per excerpt, expiry second (`UNTIL`), recipient, and purpose (`circle/apply.ck`) |
| **Stopping / pausing** | Best-effort deletion ticket | Listener `ACTION=pause` or owner `ACTION=withdraw` halts reads (`inbox.paused` / `share.ungranted`) |
| **Claim & silence witnessing** | Unverified LLM assertions; silence conflated with consent | `witness/` checks claims against grounded sources, distinguishes `witness.unanswered` from `witness.stopped`, and versions first-person accounts |
| **Value & stewardship accounting** | Proprietary billing DB or opaque karma points | `value/` posts consent-gated voluntary service entries with overflow checks (`value.overflow`), replay idempotency, and cryptographic dispute records |
| **World observations & forecasts** | Uncalibrated telemetry logs | `world/` pairs dual physical readers (`meter.station`) with overlapping time brackets, ranks hypotheses, and refuses conflicts/gaps (`world.conflict`, `world.gap`) |
| **Spoken voice delivery** | Unauthenticated audio streams | `voice/` gates ordered 16 kHz PCM clips by consent, supports resumable byte windows (`voice/window.ck`), and refuses tampered prefixes (`voice.different`) |
| **Local learning & adapters** | Full weight overwrite; silent regressions | Integer factor adapter *Wh + A(Bh)* (`spec/rank-adapter.md`) bound to parent SHA-256 and caller history scope (`22/22` protected cases, `0` regressions) |
| **Key loss recovery** | Centralized password reset or permanent lockout | Pre-enrolled independent + replacement Ed25519 signatures transfer control safely even across a mid-rename crash (`spec/key-recovery.md`) |

---

## End-to-End Architecture

```mermaid
sequenceDiagram
    participant Alice as Alice (Owner Cell)
    participant Broker as Circle Broker & Ledgers
    participant Bob as Bob (Listener Cell)
    participant Learn as Owned Learner & Rank Adapter

    Alice->>Bob: Propose Ed25519 peer.roster (episode ID + both public keys)
    Alice->>Broker: Endorse roster (owner)
    Bob->>Broker: Endorse roster (listener)
    Note over Alice: Writes private journal entry locally (ed1.ck)
    Alice->>Alice: Select exact excerpt + UNTIL expiry (permit.ck)
    Alice->>Bob: Send opaque invitation (nonce + scope commitment only)
    Alice->>Broker: Sign ACTION=share grant with owner head
    Bob->>Broker: Sign ACTION=listen acceptance with listener head
    Broker->>Bob: Publish consented letter ("I am ready to share one quiet insight.")
    Note over Broker: Same consent lock gates witness/, value/, voice/, world/ & learning/
    Bob->>Broker: Sign ACTION=pause with new listener head
    Bob->>Broker: Retry circle-read on same invitation
    Broker-->>Bob: Refused (inbox.paused) — witness.stopped distinguishes explicit pause from silence
    Note over Learn: Authorized teaching bytes → learning/train.ck → lm.parameters
    Note over Learn: Rank-3 adapter Wh + A(Bh) → 22/22 protected cases, 0 regressions
```

---

## How the Flow Works

### 1. Two-Cell Consent Protocol (`spec/participant-circle.md`)

1. **Independent keys & mutual roster.** Each cell creates its own private Ed25519 key directory (`circle-key`). Both inspect the public `peer.roster` (`circle-inspect`), independently sign endorsements (`circle-endorse`), and establish the broker (`circle-establish`).
2. **Private journal vs. selected excerpt.** Alice writes a multi-line entry to her private journal (`circle-record`). Only the exact line she selects (`circle-select` with an explicit Unix `UNTIL` deadline) enters `permit.ck`. Surrounding private wording never leaves her journal.
3. **Opaque invitation & dual-signed release.** `circle-ticket` creates an invitation containing only a random nonce and a commitment to the exact scope. Alice signs `ACTION=share`; Bob signs `ACTION=listen`. Only when both match under the broker's lock does `circle-read` publish the letter. When Bob submits `ACTION=pause`, retrying the exact same invitation returns `inbox.paused`.

### 2. Witnessing, Voluntary Value Ledgers, Physical World Instruments & Spoken Voice

The same consent-and-provenance discipline extends across four sibling Form subsystems:

- **Witnessing & claim auditing (`witness/`, `spec/witness-and-teaching.md`):** `witness/check.ck` audits claims against grounded source records, `witness/observe.ck` records `witness.unanswered` separately from `witness.stopped` (so silence is never misread as refusal or consent), and `witness/account.ck` chains versioned first-person corrections.
- **Voluntary stewardship ledgers (`value/`, `spec/value.md`):** `value/post.ck` and `value/statement.ck` record consented service contributions with exact replay idempotency, 64-bit overflow refusal (`value.overflow`), and verifiable dispute proofs when two claims conflict.
- **Physical world observations & hypothesis ranking (`world/`, `spec/observations.md`):** `world/open.ck`, `predict.ck`, and `observe.ck` track dual-reader instruments (`meter.station`) with overlapping time brackets, reject out-of-window, wrong-reader, duplicate-conflict, or gapped samples (`meter.outside-window`, `meter.wrong-reader`, `world.conflict`, `world.gap`), and survive restarts with exact rankings intact.
- **Consent-gated spoken voice (`voice/`, `spec/voice.md`):** `voice/prepare.ck`, `render.ck`, and `window.ck` assemble ordered 16 kHz `voice.s16le` PCM clips across languages (e.g., English and Indonesian turns), reconcile interrupted partial frames and concurrent resumes against a private playback file, and refuse tampered prefixes (`voice.different`) or missing slots (`voice.gap`).

### 3. Native Local Language Learning, Blind Intent & Regression-Proof Rank Adapters

- **Owned seed language model (`spec/local-learning.md`):** `learning/train.ck` trains `lm.parameters` entirely inside Form from authorized teaching bytes (`ground/language-corpus.ck`), and `learning/generate.ck` completes `(lm.request (list 2 6) 3)` ("small fox") with `(lm.completion (list 12) lm.eos)` ("runs" + EOS).
- **Blind intent classification (`spec/intent-specialist.md`):** `learning/intent-prompt.ck` and `intent-completion.ck` verify exact token maps and label boundaries while refusing unlabeled, leaked-label, or ambiguous token definitions (`lm.invalid`).
- **Caller-scoped integer rank adapter (`spec/rank-adapter.md`):** Rather than overwriting frozen parent weights, `learning/rank-fit.ck` fits two integer factor matrices *A* and *B* computing *Wh + A(Bh)* pinned to the exact parent SHA-256 and vocabulary order. Fixing scope eligibility to the caller's original history eliminated every regression in the 22-case finite grammar study:

| 22 Protected Cases (`spec/rank-adapter.md`) | Exact | Token Errors | Previously Correct Parent Cases Lost |
| --- | ---: | ---: | ---: |
| Frozen parent | 16 | 6 | 0 |
| Raw fitted factors (unscoped) | 13 | 14 | 9 |
| Dynamic step-by-step scope rule | 17 | 5 | 5 |
| **Caller-bound fitted child (`learning/rank-compose.ck`)** | **22** | **0** | **0** |

```mermaid
xychart-beta
    title "22 Protected Grammar Cases — Exact Matches (Higher Is Better)"
    x-axis ["Frozen Parent", "Raw Factors", "Dynamic Scope", "Caller-Bound Child"]
    y-axis "Exact Cases (out of 22)" 0 --> 22
    bar [16, 13, 17, 22]
```

### 4. Crash-Safe Sovereign Key Recovery (`spec/key-recovery.md`)

A circle can pre-enroll a recovery plan (`recovery/enroll.ck`) before any loss occurs. If the owner loses their signing key, pre-enrolled independent and replacement Ed25519 signatures transfer control through `recovery/apply.ck` — archiving retired registers (`retired-register-*`), refusing stale owner signatures and receipts (`peer.wrong-control`, `ed25519.invalid-signature`, `rekey.wrong-episode`), and recovering cleanly even across a mid-rename crash (`ground/continuation-interrupt.ck`).

---

## Reproduce Locally

### A. Live Two-Cell Consent & Pause Rehearsal

```sh
set -eu
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT; umask 077
KEY_DIR="$d/alice" make -s circle-key
KEY_DIR="$d/bob"   make -s circle-key
OWNER=Alice LISTENER=Bob CIRCLE=satsang-demo \
  OWNER_PUBLIC="$d/alice/public" LISTENER_PUBLIC="$d/bob/public" \
  make -s circle-propose > "$d/roster.ck"
export ROSTER="$d/roster.ck"

make -s circle-inspect
ROLE=owner    KEY_DIR="$d/alice" make -s circle-endorse > "$d/alice.ok"
ROLE=listener KEY_DIR="$d/bob"   make -s circle-endorse > "$d/bob.ok"
BROKER="$d/broker" OWNER_ENDORSEMENT="$d/alice.ok" LISTENER_ENDORSEMENT="$d/bob.ok" make -s circle-establish
KEY_DIR="$d/alice" make -s circle-join
KEY_DIR="$d/bob"   make -s circle-join

printf '%s\n' 'Private note for myself.' 'I am ready to share one quiet insight.' |
  KEY_DIR="$d/alice" make -s circle-record > "$d/ed1.ck"
end_second=$(( $(date +%s) + 3600 ))
printf %s 'I am ready to share one quiet insight.' |
  KEY_DIR="$d/alice" EDITION="$d/ed1.ck" UNTIL="$end_second" make -s circle-select > "$d/permit.ck"

KEY_DIR="$d/alice" make -s circle-preview < "$d/permit.ck"
KEY_DIR="$d/alice" make -s circle-ticket  < "$d/permit.ck" > "$d/invite.ck"
BROKER="$d/broker" make -s circle-owner-head    > "$d/oh.ck"
BROKER="$d/broker" make -s circle-listener-head > "$d/lh.ck"

ACTION=share  HEAD="$d/oh.ck" KEY_DIR="$d/alice" make -s circle-sign < "$d/permit.ck" > "$d/grant.ck"
ACTION=listen HEAD="$d/lh.ck" KEY_DIR="$d/bob"   make -s circle-sign < "$d/invite.ck" > "$d/listen.ck"
BROKER="$d/broker" make -s circle-submit < "$d/grant.ck"  > "$d/oh2.ck"
BROKER="$d/broker" make -s circle-submit < "$d/listen.ck" > "$d/lh2.ck"

BROKER="$d/broker" make -s circle-read < "$d/invite.ck"

ACTION=pause HEAD="$d/lh2.ck" KEY_DIR="$d/bob" make -s circle-sign </dev/null > "$d/pause.ck"
BROKER="$d/broker" make -s circle-submit < "$d/pause.ck" > "$d/lh3.ck"
BROKER="$d/broker" make -s circle-read < "$d/invite.ck" || true
```

### B. Native Local Language Learning in Form

```sh
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
./ck text learning/train.ck < ground/language-corpus.ck > "$d/model.ck"
printf '%s' '(lm.request (list 2 6) 3)' | ./ck text lens/to-nodes.ck lens/all.ck > "$d/request.ck"
./ck text learning/generate.ck 3<"$d/model.ck" <"$d/request.ck" | ./ck text lens/show-canonical.ck lens/all.ck
```

---

## Observed Results

These outputs were observed directly on macOS Apple Silicon from this checkout:

### 1. Two-Cell Consent Circle & Pause Enforcement

```text
=== circle-inspect ===
(peer.roster
  [bytes 98a485f97bc2b4d36e1a9b4ac53cc1cb8b9328a40a4945ae08ef9f402dc5b66c]
  "Alice"
  "satsang-demo"
  "Bob"
  [bytes a93ca976707da5501b6129584708cbc032c530897f2481ac6d49984566fd063d]
  [bytes 2d41c1ef0a89b92323b448374b9773a77c8cddd2c2142766be6cc33783b4411d])

=== circle-preview ===
Alice to Bob (first-person account)
Permission to read from Unix second 0 until 1797933713 (exclusive).
I am ready to share one quiet insight.

=== circle-read (consented) ===
Alice (first-person account)
I am ready to share one quiet insight.

=== circle-read (after listener pause) ===
The listener has paused or has yet to accept this invitation.
fault #1801439850948198464
```

(`#1801439850948198464` is `inbox.paused`.)

### 2. Local Learning Completion (`learning/train.ck` + `learning/generate.ck`)

```text
(lm.completion (list 12) lm.eos)
```

Token `12` is `"runs"`, completing `"small fox"` (`(list 2 6)`) followed by `lm.eos`.

### 3. Crash-Safe Owner Key Recovery (`make -s flow-key-recovery`)

```text
recovery: pre-enrolled independent and replacement signatures restored control after owner key loss and interruption; stale owner and receipt refused, fresh control and delivery verified
```

### 4. Voluntary Stewardship Value Ledger (`make -s flow-stewardship`)

```text
stewardship: metered resource, four protected sources, explicit contribution and two process-interruption boundaries verified
stewardship: an uncertain occurrence withheld its own retry while unrelated work completed
stewardship: the collected letter withheld replay; returning the original reconciled accounting once
```

### 5. Resident 1M-Context DeepSeek V4.1 Flash 1214 & LoRA (`spec/deepseek.md`)

Alongside the owned seed model and caller-bound integer rank adapters, `deepseek/` runs native Apple Silicon Metal inference over the five SHA-256-verified `UD-IQ1_S` shards of DeepSeek V4.1 Flash 1214 (`deepseek/files41.ck`, 1,048,576-position context window with 128-position sliding window and FP4/E8M0 shared-key indexing) and resident LoRA adaptation directly from Form.

---

## Relevant Files

- [`spec/participant-circle.md`](../spec/participant-circle.md), [`spec/witness-and-teaching.md`](../spec/witness-and-teaching.md), [`spec/key-recovery.md`](../spec/key-recovery.md) — Consent circles, witnessing, and crash-safe key recovery
- [`spec/value.md`](../spec/value.md), [`spec/observations.md`](../spec/observations.md), [`spec/voice.md`](../spec/voice.md) — Voluntary stewardship ledgers, calibrated physical observations, and spoken voice turns
- [`spec/local-learning.md`](../spec/local-learning.md), [`spec/rank-adapter.md`](../spec/rank-adapter.md), [`spec/intent-specialist.md`](../spec/intent-specialist.md) — Owned learning, zero-regression rank adapters, and blind intent classification
- [`circle/`](../circle/), [`witness/`](../witness/), [`value/`](../value/), [`world/`](../world/), [`voice/`](../voice/), [`learning/`](../learning/), [`recovery/`](../recovery/) — Form recipes for every layer

---

## Floor vs. Open Frontier

- **Standing today:** End-to-end Ed25519-signed two-cell consent circles with pause/withdraw enforcement, claim witnessing, stewardship value ledgers, calibrated dual-reader world instruments, resumable 16 kHz spoken voice rendering, native Form language training with caller-scoped zero-regression rank adapters, and crash-safe pre-enrolled key recovery.
- **Open frontier:** Two keys driven by one script exercise the protocol mechanically, while real-world participant independence requires separate OS accounts or devices; larger 3B adapter and distributed aggregation studies remain tracked in the live tracker:

```sh
make ask Q='saved("open-gaps")'
```

---

[← Showcase 4](04-axiom-native-control.md) · [All Showcases](README.md) · [Next: Showcase 6 — Ice, Water, Gas & Whole-Machine Mastery →](06-ice-water-gas-host-mastery.md)
