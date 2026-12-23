# Showcase 4 — Axiom-Native Control: `choice`, `fail`, `cut`, `after`, `timeout`, `nothing`, `rooms` & Crash-Safe Continuations

> **▶ [Try Showcase 4 Live in Browser (`ck.wasm` Control Sandbox)](https://seeker71.github.io/coherence-seed/#showcase=4)** · Edit and run `choice`, `fail`, `cut`, `all`, `after`, `hold` vs. `note`, `recover`, and `nothing` live in WebAssembly with instant rollback and settlement counters.

> **Most languages simulate search, transactional rollback, post-commit hooks, deadlines, and crash recovery using exceptions, manual cleanup, event loops, and external workflow engines.**
> **In `coherence-seed`, evaluation itself is an offer rooted in the five core axioms. `choice`, `fail`, `cut`, `all`, `recover`, `after`, `timeout`, `rooms`, and `nothing` are native primitives of the walker and compiler — with automatic allocation and cell-state undo across every branch, irreversible side effects held until settlement, and crash-safe durable continuations that resume multi-step deliveries across process interruptions.**

---

## Conventional Control Flow vs. `coherence-seed`

| Concept | Conventional Languages | `coherence-seed` |
| --- | --- | --- |
| **Three distinct outcomes** | Collapsed into return values, `null`, and thrown exceptions | Strictly separated into **node** (including `#32` `no` and `#33` `yes`), **nothing** (with undo-exempt reason), and **fault** (contract breach) |
| **Search & backtracking** | Hand-rolled stacks, iterators, or generator state machines | Native `choice` + `fail` + `all`: a choice stays open after answering so a later `fail` re-enters it |
| **Transactional state undo** | Manual save/restore or external DB transactions | `fail` rolls back allocations, cell writes, `obj.set`, and scoped `rooms` / `room-trail` automatically to the exact choice boundary |
| **Irreversible side effects** | Run speculatively and leak when a transaction rolls back | Native `after` (entry 103) holds irreversible calls back until the enclosing search settles; failed branches never fire |
| **Commitment** | Flag booleans or early returns | Native `cut` commits the enclosing choice so earlier alternatives are discarded while faults still unwind to `recover` |
| **Deadlines & waiting** | Thread interruption or callback cancellation | Native `timeout` / event waiting (`ground/wait-events.ck`) returning `nothing` with a deadline reason when time expires |
| **Crash-safe resumable jobs** | External workflow orchestrator (Temporal, Celery) | Native durable continuations (`continuation/`, `spec/continuations.md`) resuming multi-step delivery plans across process kills (`exit 76`) with stale-token and wrong-owner refusal |

---

## End-to-End Architecture

```mermaid
stateDiagram-v2
    [*] --> Offer: Evaluate Node
    Offer --> ChoicePoint: (choice A B C)
    ChoicePoint --> BranchA: Try A (snapshot cells, rooms & trail)
    BranchA --> Deferred: (after fn val) queues irreversible effect
    BranchA --> AnswerNode: Node (#33 yes / #32 no / value)
    AnswerNode --> Reenter: Enclosing (all ...) or later (fail)
    Reenter --> BranchB: Undo A's writes & drop A's deferred after
    BranchA --> Committed: (cut x) commits choice & settles
    Committed --> FireAfter: Run queued (after ...) hooks on settle
    FireAfter --> AnswerNode
    BranchB --> BranchC: (fail) rolls back B
    BranchC --> Nothing: All branches exhausted (nothing + reason)
    Offer --> Nothing: (timeout ms ...) expires cleanly
    Offer --> Fault: Contract violation / (fault r)
    Fault --> Recovered: Nearest (recover body handler)
    Recovered --> AnswerNode
```

---

## How the Flow Works

### 1. Re-Entered Choices and Cartesian Generation (`ground/choice-reentered.ck`)

In Form, `choice` is not a one-shot `if/else`: it remembers the runtime state and stays open after yielding an answer. When an outer `all` collects every answer, each answer triggers a controlled re-entry into the most recent open choice point — producing `(list 11 12 21 22)` from an outer `{10, 20}` choice and an inner `{1, 2}` choice with no loops or accumulators.

### 2. Commitment (`cut`) vs. Faults (`recover`) (`ground/cut-through.ck`)

`cut` commits the enclosing `choice`, pruning remaining sibling branches without blocking fault propagation:

- A `cut` inside a branch commits that choice (`(list 1)` instead of collecting later options).
- A fault (`(fault r)` or a runtime contract breach like `"kind"`) unwinds straight through every `choice`, `cut`, and `all` to the nearest `recover` handler, keeping contract errors strictly separate from normal search failure (`fail`).

### 3. Transactional Commit Hooks (`after`, Entry 103)

Irreversible host operations — such as waking another process's kernel bell via `share.channel-put` or sending over a door — fault `"irreversible"` if called directly inside an open `choice` or `outcome`. Wrapping them in `(after fn value)` holds the call until the enclosing search settles:

- Inside a branch that later `fail`s, `after` is silently undone and never runs (verified directly with `(first (choice (seq (after {v | (note "x" v)} 99) (fail)) (after {v | (note "x" v)} 7)))` → `7`, and used in Showcase 7's zero-copy substrate field push ringing so aborted events never wake a listening peer).
- Once the search settles (or with no choice open), `after` runs with the settled value.

### 4. Exhaustion, Scoped `rooms` & Event Deadlines (`ground/exhausted.ck`, `ground/wait-events.ck`, `ground/rooms-aarch64.ck`)

- Exhausted choices produce **nothing** with the undo-exempt failure reason preserved.
- Scoped mutable `rooms` track writes on `room-trail` and restore them automatically on `fail` (including under compiled AArch64 code).
- Event waits and deadlines (`ground/wait-events.ck`) resolve cleanly to `nothing` when the deadline elapses before an event arrives.

### 5. Crash-Safe Durable Continuations (`continuation/`, `spec/continuations.md`)

For multi-step deliveries that span process lifetimes and consents, `continuation/plan.ck`, `begin.ck`, `wake.ck`, and `resume.ck` persist an immutable continuation state beside the circle broker:

- **Interrupted mid-write (`exit 76`):** Killing `continuation/begin.ck` or `resume.ck` mid-flight (`ground/continuation-interrupt.ck`) leaves an orphan head that a subsequent `resume` reconciles cleanly to exact completion without duplicating or losing letters.
- **Strict authorization & wake freshness:** Re-running with a wrong owner faults `care.wrong-owner`; re-using an outdated wake token faults `care.stale`; an unchanged blocked condition faults `care.unchanged`; missing previously published letters fault `care.absent` before advancing.

### 6. Cross-Language Search Traces & 52-Case Continuation Sweep (`ground/search-trace.ck`, `ground/running-path.ck`)

`ground/search-trace.ck` runs the component search engine and emits a JSON step-by-step state trace matching across rendered host languages, while `ground/running-path.ck` verifies 52 compiled-vs-walked choice, cut, trail, and generator cases in one sweep.

---

## Reproduce Locally

```sh
# 1. Re-entered choices (Cartesian backtracking under `all`)
./ck run ground/choice-reentered.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck

# 2. Cut commitment vs. fault recovery
./ck run ground/cut-through.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck

# 3. Transactional `after` commit hook (failed branch never fires; winning branch commits)
printf '(seq (note "x" 0) (first (choice (seq (after {v | (note "x" v)} 99) (fail)) (after {v | (note "x" v)} 7))) (held "x"))' |
  ./ck text lens/to-nodes.ck lens/all.ck | ./ck run /dev/stdin

# 4. Exhausted choices and event/timeout waiting
printf %s ground/exhausted.ck | ./ck run ground/check-one.ck
./ck run ground/wait-events.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck

# 5. Deterministic search trace & 52-case continuation/generator sweep
./ck run ground/search-trace.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck
./ck run ground/running-path.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck
```

---

## Observed Results

These outputs were observed directly on macOS Apple Silicon from this checkout:

### 1. Re-Entered Choices (`ground/choice-reentered.ck`)

```text
(list 11 12 21 22)
check-one: node #33
```

### 2. Cut Commitment and Fault Recovery (`ground/cut-through.ck`)

```text
(list (list 1) (list "node" yes) (list "fault" "kind") (list "node" (list 14 15)) (list 21 22))
check-one: node #33
```

### 3. Transactional `after` Commit Hook

```text
node [#4 07]
```

(`99` from the failed branch never ran; `7` from the committed branch executed on settlement.)

### 4. Exhaustion & Event/Timeout Waiting (`ground/exhausted.ck`, `ground/wait-events.ck`)

```text
ground/exhausted.ck   → check-one: node #33
ground/wait-events.ck → yes
```

### 5. Deterministic Search Trace (`ground/search-trace.ck`)

```text
"[-1,[],[0]]\n[0,[10,40],[0,1,0,10,40]]\n[1,[12,40],[0,1,2,12,40]]\n[2,[12,30,40],[0,1,2,12,30,40]]\n[3,[12,30,false,0,40],[0,1,2,12,30,40]]\n[3,[14,31,false,0,41],[]]"
```

### 6. Generator & Continuation Sweep (`ground/running-path.ck`)

All 52 boundary checks returned `yes`.

### 7. Durable Multi-Job Continuations (`make -s flow-resume`)

```text
continuation: beta finished before alpha in one store; crossed wakes left both checkpoints unchanged and all four owner-specific letters retained their exact bytes
continuation: changing only the time woke the exact finite grant at 100; the same signal at the exclusive cutoff 110 left the original checkpoint and destination untouched
continuation: two intended letters, original consent and caller retained; dropped and stale wakes kept the checkpoint; another receiver reconciled an unacknowledged link
```

---

## Relevant Files

- [`axioms/core-axioms.form`](../axioms/core-axioms.form) — The five axioms grounding offer, silence, and boundary
- [`spec/core-operations.md`](../spec/core-operations.md) and [`spec/continuations.md`](../spec/continuations.md) — Semantics of `choice`, `fail`, `cut`, `all`, `after`, `recover`, `nothing`, `fault`, and crash-safe continuations
- [`continuation/`](../continuation/) and [`ground/checks/continuation.mk`](../ground/checks/continuation.mk) — Durable continuation planner, wake tokens, and crash-interruption verification
- [`ground/choice-reentered.ck`](../ground/choice-reentered.ck), [`ground/cut-through.ck`](../ground/cut-through.ck), [`ground/exhausted.ck`](../ground/exhausted.ck), [`ground/wait-events.ck`](../ground/wait-events.ck), [`ground/search-trace.ck`](../ground/search-trace.ck), [`ground/running-path.ck`](../ground/running-path.ck) — Core control-flow grounds

---

## Floor vs. Open Frontier

- **Standing today:** Full backtracking with automatic allocation/cell/room undo, `cut` commitment, `after` settlement hooks, strict node/nothing/fault separation, event and deadline waiting, crash-safe durable continuations, and verified parity between compiled code and the walker across choice/generator/cut boundaries.
- **Open frontier:** Deep self-recursive compiled searches that call `(self)` or run past a `take` still pass answers up frame-by-frame and decline to the walker when stack runs low. Ask the live tracker directly:

```sh
make ask Q='saved("open-gaps")'
```

---

[← Showcase 3](03-living-glass-box.md) · [All Showcases](README.md) · [Next: Showcase 5 — Sovereign Consent, Witness, Value, World, Voice & Local Learning →](05-sovereign-consent-learning.md)
