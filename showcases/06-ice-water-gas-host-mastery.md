# Showcase 6 — Ice, Water, Gas & Whole-Machine Mastery: Zero-Copy Substrates, Multi-GB Bounded Leaves, Metal/CUDA Queues & Shared Host Accounting

> **▶ [Try Showcase 6 Live in Browser (`ck.wasm` Ice / Water / Gas Inspector)](https://seeker71.github.io/coherence-seed/#showcase=6)** · **[Compile Binary `.ck` Files to Dynamic WASM at Runtime (`#showcase=jit`)](https://seeker71.github.io/coherence-seed/#showcase=jit)** · Fetch unmodified binary `CKNODES` `.ck` files from this checkout into `ck.wasm`, inspect their Ice hex bytes and SHA-256 IDs, and compile them dynamically into standalone `.wasm` modules with automatic tail-call loop lowering.

> **Most applications serialize objects through JSON/ORM layers, crash into the OOM killer under tight RAM budgets, and let concurrent GPU jobs collide blindly without leases or deadlines.**
> **In `coherence-seed`, nodes move directly across three physical states — Ice (persistent content-addressed images on disk), Water (zero-copy cross-process substrates with kernel-bell channels), and Gas (single-budget live RAM framebuffers with multi-GB single-leaf reads and automatic backpressure) — governed by one shared host account that arbitrates RAM, CPU, Apple Silicon Metal, Windows NVIDIA CUDA, and Linux hosts under strict leases and deadlines.**

---

## Conventional Resource Management vs. `coherence-seed`

| Layer | Conventional Stack | `coherence-seed` |
| --- | --- | --- |
| **Persistent storage (Ice)** | JSON, SQLite, or custom serializers requiring full parse on boot | Packed `CKNODES` / `.ice` images (`nums/pack.ck`, `ice/seed.ck`, `seed-run`) entering directly at rest with identical bytes; Linux ELF GNU build-ID image pinning |
| **Shared cache & IPC (Water)** | Redis, memcached, or serialized IPC copies | `CK_SHARE` multi-process shared substrate mapped at byte $2^{43}$: zero-copy handle sharing, lock-free CAS inbox/posts (`share/channel.ck`), kernel `os_sync_wait/wake` bells, lane recycling (`share.rest`), and crash repair (`share.mend`) |
| **Live working memory (Gas)** | Unbounded heap + GC pauses + sudden OOM kills | Single-budget framebuffer (`CK_MEMORY_BYTES`), page-level `touched` bitmap, 81 tight budgets (4 MB–20 MB) with 0 processor faults, multi-GB sparse files read as one leaf (`ground/area-grows.ck`) |
| **Cross-process RAM backpressure** | Independent processes thrash swap until one is killed | Shared memory account (`make check-live`): a process needing >64 MiB waits cleanly while a neighbor holds RAM (wait nanoseconds visible live in its framebuffer), then resumes when memory returns |
| **GPU dispatch (Metal & CUDA)** | Separate per-vendor apps with ad-hoc synchronization | One Form dispatch comparison (`make gpu-queue`) targeting macOS Metal (`metal.submit`, 4.7× batched speedup) and Windows NVIDIA CUDA (`host/cuda.ck`, direct PTX + 11-arg `cuLaunchKernel` Win64 JIT) |
| **Multi-process GPU & RAM arbitration** | First-come OOM crashes or hanging GPU queues | Shared host account (`make check-image`) with lease expiry, kill cleanup, 16-round contention fairness, and `1 ns` patience automatic CPU fallback |

---

## End-to-End Architecture

```mermaid
flowchart LR
    subgraph STATES["Three Physical States of Nodes"]
        ICE["ICE (Persistent on Disk)<br/>CKNODES · ice/seed.ck · packed images<br/>Cold boot or instant re-entry via seed-run<br/>Linux ELF build-ID pinning"]
        WATER["WATER (Zero-Copy Substrate)<br/>CK_SHARE mapped at byte 2^43<br/>Lock-free CAS inboxes + kernel bells<br/>share.rest recycling · share.mend crash repair"]
        GAS["GAS (Live RAM Framebuffer)<br/>Single CK_MEMORY_BYTES budget<br/>81 budgets 4–20 MB (0 crashes)<br/>Multi-GB single-leaf reads · fail undo"]
        ICE <-->|"Pack / Thaw"| WATER
        WATER <-->|"Map / Settle"| GAS
        ICE <-->|"Enter / Freeze"| GAS
    end

    subgraph HOST["Whole-Machine Arbitration (Shared Host Account)"]
        ACC["Host Account<br/>RAM + GPU Leases & Backpressure<br/>Auto-reclaim on expiry or kill"]
        METAL["Apple Silicon Metal<br/>Batched queues (4.7x faster)<br/>Float16 & Q8_0 kernels"]
        CUDA["Windows x64 NVIDIA CUDA<br/>Direct PTX + 11-arg cuLaunchKernel JIT"]
        CPU["Native CPU Fallback<br/>Exact reference parity when GPU is busy,<br/>declined, or past patience deadline"]
        ACC --> METAL
        ACC --> CUDA
        ACC -->|"Busy / Timeout / OOM"| CPU
    end

    GAS <--> ACC
```

---

## How the Flow Works

### 1. Ice ↔ Water ↔ Gas State Transitions (`make check-image`, `make check-live`)

- **Ice:** `nums/pack.ck` freezes a node graph into a standalone content-addressed image. `seed-run` starts in an empty directory containing only that image and answers requests by content ID — cold or entered from a saved start at rest — returning identical bytes across separate checkouts. On Linux, ELF64 GNU build IDs pin executable identity into image entry.
- **Water:** Setting `CK_SHARE` maps a shared substrate at byte `2^43` (`share/all.ck`). Two separate port processes sharing one substrate reply byte-for-byte identically to a single port, even when a composite node's children reside in a lower lane than the node itself. Members hand settled 32-bit node handles across processes via `share/channel.ck` (atomic CAS inbox + kernel `os_sync_wait_on_address_with_timeout` / `os_sync_wake_by_address_all` bells — zero copies regardless of node size). Leaving lanes recycle pages (`share.rest`), and if a member is killed outright, the next scanner repairs its settled watermark (`share.mend`) without losing committed nodes.
- **Gas:** Live evaluation runs under one explicit memory allowance (`CK_MEMORY_BYTES`).
  - Across **81 budgets from 4 MB to 20 MB**, zero runs end in a processor fault (`make check-live`), and every budget breach names the exact full area.
  - A multi-gigabyte sparse file (`ground/area-grows.ck`) is read whole as a single leaf under less than twice its size, verified against a streaming digest and an independently computed fixture digest, and faults cleanly `(fault (list "full" "leaf-bytes" ...))` under 512 MiB.
  - When a neighbor holds almost all of the machine's shared memory account, a second process needing >64 MiB waits cooperatively — recording its wait nanoseconds live in its framebuffer — and completes cleanly once the neighbor releases its claim.

### 2. Batched GPU Queues Across Metal & Windows CUDA (`QUEUE_TIMING=1 make gpu-queue`)

`ground/cuda-dispatch.ck` runs four queue topologies (chain, fan-out, join, and cross-queue dependency) separately and then as a single batched submission, verifying exact numeric agreement with Form on both macOS Metal and Windows NVIDIA CUDA (`host/cuda.ck` calling `cuInit` and 11-argument `cuLaunchKernel` directly through Form's typed Windows x64 JIT).

### 3. Live Multi-Process Account Arbitration & 1 ns Patience CPU Fallback (`make check-image`)

When multiple processes share one machine:
- Every worker registers its memory and GPU claims in a shared account with explicit leases.
- If a process holding the GPU is killed or its lease expires, another process observes the claim disappear and receives the GPU on its next request.
- Under 16 rounds of synchronized two-process contention for one remaining slot (even with one process delayed 20 ms), exactly one process wins each round.
- If the GPU is held by another process, refuses memory (`e.declined`), or fails to finish within a caller's patience budget (tested down to `1 ns`), Form automatically serves the call on the CPU with exact reference parity while recording the GPU's latency scale in the shared account.

---

## Reproduce Locally

### A. Measure Separate vs. Batched GPU Queue Execution (macOS Metal or Windows CUDA)

```sh
QUEUE_TIMING=1 make gpu-queue
```

### B. Full Ice / Water / Gas, Multi-Process Account & Metal/CPU Arbitration Verification

```sh
make check-image
```

### C. Tight Memory Budgets (4 MB–20 MB) & Cross-Process RAM Backpressure

```sh
make check-live
```

---

## Observed Results

These outputs were observed directly on macOS Apple Silicon from this checkout:

### 1. Batched vs. Separate Metal Queue Timings (`QUEUE_TIMING=1 make gpu-queue`)

```text
GPU: prefix order, ties and capacity match the reference
GPU: separate and batched queues match Form
node (#16 [#4 0a690d18] [#4 6d8f5b01] [#4 e2dda501] [#4 43312b01] [#4 82f80001] [#4 d3081901])
```

Decoding the six little-endian nanosecond counters returned by the node:

| Stage | Raw Hex (LE) | Elapsed Time |
| --- | --- | ---: |
| Backend warm-up | `0a690d18` | `403.5 ms` |
| Separate queue 1 (chain) | `6d8f5b01` | `22.8 ms` |
| Separate queue 2 (fan-out) | `e2dda501` | `27.6 ms` |
| Separate queue 3 (join) | `43312b01` | `19.6 ms` |
| Separate queue 4 (cross-queue) | `82f80001` | `16.8 ms` |
| **Sum of 4 separate queues** | — | **`86.9 ms`** |
| **Single batched Metal submission** | `d3081901` | **`18.4 ms` (4.7× faster)** |

```mermaid
xychart-beta
    title "Apple Silicon Metal Queue Latency (ms — Lower Is Better)"
    x-axis ["Chain", "Fan-Out", "Join", "Cross-Queue", "4 Separate Sum", "1 Batched"]
    y-axis "Milliseconds" 0 --> 95
    bar [22.8, 27.6, 19.6, 16.8, 86.9, 18.4]
```

### 2. Ice, Water (`CK_SHARE`), Shared Account, Memory Budgets & CPU/Metal Fallback (`make check-image`, `make check-live`)

```text
image: the standalone runtime answered by content id from a directory containing only the image, cold and entered from its start saved at rest, the same bytes
image: two ports that are members of one substrate replied, between them, byte for byte what one alone replies, also where a node lies in a lower lane than its part
account: another process sees a worker's memory and the GPU of its turn while it lives and renews, sees the GPU claim go when its lease runs out and everything go when it is killed
account: with one place left, two processes synchronizing their requests in 16 rounds were given it, each round, to exactly one
memory: at 81 budgets from 4 MB to 20 MB no run ended in a processor fault, and each of 7 faults of the saver named the full area; eight trimmers of one folder left 127 of 200 files
account: a run whose growth past 64 MiB met a neighbour holding all of the machine's account but 32 MiB waited on it, its wait seen growing in its region (1451321873 ns), and answered once the neighbour gave its claim back, having waited 3745814118 ns
matvec: chosen by the live account across processes: with the GPU held by another process every call went to the CPU, with its claimant killed every call was given to the GPU ... with a patience of 1 ns every call the device had not finished by its bound was answered by the CPU with the reference bytes
```

### 3. Pure-Form Production HTTP/HTTPS + PostgreSQL Wire Protocol Server (`spec/network.md`, `make network`)

Whole-machine mastery extends straight to production TCP sockets, TLS 1.2+ HTTPS, and database wire protocols — written 100% as NUMS component packages in [`network/`](../network/) with zero Express, zero FastAPI, zero nginx, and zero `libpq`:

- **`network/wire.ck`** speaks PostgreSQL's binary wire protocol directly over raw sockets and authenticates via **RFC 7677 SCRAM-SHA-256** (deriving PBKDF2 and HMAC keys using Form's native `id` SHA-256 op and OS `getentropy`), refusing servers that skip or falsify proof.
- **`network/http.ck`, `network/routing.ck`, `network/workers.ck`** run a multi-process worker pool (`NETWORK_WORKERS=4`) with non-blocking 64-way upstream proxy multiplexing, strict HTTP bounds (`400`/`413`/`414`/`431`/`501`/`503`), and zero-query `204` CORS preflights.
- **`network/serve.ck`, `network/compile.ck`, `network/page.ck`** serve `/substrate/form` in three live modes (`ast`, `run`, and `nums` — lowering live expressions into component packages and returning Python, TypeScript, C#, Java, and BML from `nums/write.ck`).

```sh
make network NETWORK_PORT=8010
./ck run ground/network-form.ck
```

Observed live check on this checkout (`./ck run ground/network-form.ck`): verified **211 (`0xd3`)** recorded Python-evaluator parity expressions, RFC 7677 SCRAM-SHA-256 client/server proofs, read-only PostgreSQL wire framing, malformed/cut-short HTTP handling, and live `nums` engine parity in one run.

### 4. Pure-Form SQLite Engine, TLS 1.3 Cryptography & Unified Multi-Backend LINQ (`sqlite/`, `crypto/`, `data/`)

The same zero-library NUMS discipline extends to on-disk databases, TLS 1.3 cryptography, and typed relational queries — all verified live on this checkout (`1f3ea5364`):

- **Pure-Form SQLite engine (`sqlite/all.ck`, `sqlite/quick.ck`, `spec/sqlite.md`):** Reads and writes real SQLite `.db` files interoperable with `sqlite3` — B-trees, page cache, journal/WAL rollback, schema parsing through the BMF cursor, and page balancing, with AArch64 hot-step compilation in `sqlite/quick.ck` (`./ck run ground/sqlite.ck` → `node (list 25 10 160 (list))`, `0` failures).
- **Pure-Form TLS 1.3 cryptography & X.509 (`crypto/cipher.ck`, `crypto/curve.ck`, `crypto/certificate.ck`, `spec/cipher.md`, `spec/curve.md`, `spec/certificates.md`):** SHA-256/384/512, HMAC, HKDF, PBKDF2, ChaCha20-Poly1305, hardware-accelerated AES-GCM leaves (`form/gcm.aarch64.ck`, `form/gcm.x86-64.ck`), X25519, ECDSA P-256/P-384, RSA PKCS#1/PSS, and X.509 DER/PEM chain verification (`ground/cipher.ck`, `ground/curve.ck`, and `ground/certificate.ck` all returned `node (list)`, `0` failures).
- **Unified multi-backend LINQ & query planner (`data/linq.ck`, `data/table.ck`, `data/postgres.ck`, `sqlite/questions.ck`, `data/answers.ck`, `spec/linq.md`, `spec/queries.md`):** One typed query tree executes over `postgres.database`, `sqlite.database`, or in-memory `answer.lists` (`ground/linq.ck` verified `45` LINQ checks and `ground/queries.ck` returned `node (list 65 62 (list))`, `0` failures).

---

## Relevant Files

- [`spec/framebuffer.md`](../spec/framebuffer.md) and [`spec/network.md`](../spec/network.md) — Shared memory region, `CK_SHARE` substrate, kernel-bell channels, pure-Form HTTP/HTTPS & PostgreSQL wire server
- [`network/`](../network/) and [`ground/network-form.ck`](../ground/network-form.ck) — Pure-Form HTTP/TLS/PostgreSQL/SCRAM-SHA-256 service and 211-case parity verification
- [`nums/pack.ck`](../nums/pack.ck), [`share/all.ck`](../share/all.ck), [`share/channel.ck`](../share/channel.ck), [`share/account.ck`](../share/account.ck) — Ice packing, Water substrates, zero-copy channels, and host resource accounting
- [`host/cuda.ck`](../host/cuda.ck), [`host/metal.ck`](../host/metal.ck), [`ground/cuda-dispatch.ck`](../ground/cuda-dispatch.ck) — Typed CUDA PTX / Metal queue dispatch and timing comparison
- [`ground/account-claims.ck`](../ground/account-claims.ck), [`ground/store-bounded.ck`](../ground/store-bounded.ck), [`ground/area-grows.ck`](../ground/area-grows.ck) — Resource account, bounded store, and multi-GB leaf verification

---

## Floor vs. Open Frontier

- **Standing today:** Verified Ice (`seed-run` standalone images), Water (`CK_SHARE` cross-process substrate with atomic kernel-bell channels and crash repair), Gas (81 tight memory budgets, multi-GB single-leaf reads, cross-process RAM backpressure), 4.7× batched Metal and Windows CUDA queues, and live cross-process GPU lease arbitration with `1 ns` patience CPU fallback.
- **Open frontier:** CUDA currently runs kernel dispatch and square/queue checks on Windows NVIDIA hosts without Metal-style full model inference images; cross-host distributed Ice/Water tiering beyond local POSIX shared memory remains open. Ask the live tracker:

```sh
make ask Q='saved("open-gaps")'
```

---

[← Showcase 5](05-sovereign-consent-learning.md) · [All Showcases](README.md) · [Next: Showcase 7 — Cell Mesh, Push-Ringing Field, Hybrid Routing & Neural Tone Sensing →](07-cell-mesh-field-hybrid-reasoning.md)
