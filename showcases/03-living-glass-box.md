# Showcase 3 — The Living Glass Box: Shared Framebuffer, "Glass" TUI, 5 ms Video Replay, Query/Reflection & Self-Healing

> **▶ [Try Showcase 3 Live in Browser (`ck.wasm` Glass Box Scrubber)](https://seeker71.github.io/coherence-seed/#showcase=3)** · Execute real binary `ground/recursion.ck`, `ground/cut-through.ck`, and custom Form programs inside `ck.wasm` and scrub frame by frame through live framebuffer tables.

> **Conventional software hides its execution behind debuggers, profilers, and logs that perturb or halt the running process.**
> **In `coherence-seed`, the entire runtime memory is one shared framebuffer. Any external observer or live query can watch every process in a 14 ms terminal monitor ("Glass"), record a run like video at 5 ms intervals, reflect over blueprints and emit code from queries, attach to an anonymous PID on the fly while GPU handles self-heal, lend ~1,000 bindings from a second process, and warm hot recipes into native code while running.**

---

## Conventional Runtime vs. `coherence-seed`

| Capability | Conventional Stack | `coherence-seed` |
| --- | --- | --- |
| **Live inspection** | Attach debugger (pauses threads) or inject instrumentation | Shared memory framebuffer (`region/layout.ck` → `bootstrap/fb.h`) read zero-copy from outside |
| **Live host & process monitor** | External `htop` / Prometheus / APM agent | **"Glass"** (`region/glance.ck`) — a live terminal monitor written entirely in Form rendering host RAM/CPU/disk, `/ck.seen` processes, and per-table utilization in ~14 ms |
| **Execution timeline** | Sampling flamegraphs or log scraping | 5 ms frame-by-frame recording and replay (`make watch`) with exact step, active Form expression, and node/frame/choice counts |
| **Late attachment to a running PID** | Restart with debug flags | `fb show PID` writes `?` in `/ck.seen`; the running walker migrates written pages into `/ck.pid.<pid>` at its next step without stopping |
| **GPU view self-healing** | Crash or invalid pointer if backing pages move | `metal.healed` detects moved pages, takes fresh Metal views, clears plan cache, logs `rebound` in `metal.events`, and retries cleanly |
| **Schema, query & code emission** | Separate AST parser, reflection metadata, and codegen tools | Queries are lazy Form nodes (`nums/query.ck`) supporting `region(...)`, `parts`, `methods`, typed `q.specialize`, `made('kind)`, and `written("nums/lang-python.ck")` |
| **Live self-warming & healing** | Restart process; stale state lost | `ground/warms-itself.ck` & `region/warm.ck` compile hot recipes live into `born-code`; `ev.watch` heals faults and persists winning A/B replacements as nodes |

---

## End-to-End Architecture

```mermaid
flowchart TB
    subgraph RUN["Running Form Process (Writer)"]
        W["Walker / Compiled Native Code"]
        FB["Shared Memory Framebuffer (Version 66)<br/>nodes · leaf-bytes · children · frames · activations<br/>choice-points · bindings · born-code · rooms · touched"]
        W <--> FB
    end

    subgraph OBS["External Observers (Zero-Copy Readers)"]
        SEEN["/ck.seen Process Registry (1,024 slots)"]
        GLANCE["Glass Live TUI (region/glance.ck)<br/>Host RAM/CPU/Disk + Processes + Table Bars"]
        WATCH["5 ms Video Recorder<br/>make watch / tools/fb.ck"]
        ASK["Query, Reflection & Emit Engine<br/>make ask / nums/query.ck"]
    end

    subgraph LIVE["Live Control, Warming & Self-Healing"]
        ASKPID["Ask Anonymous PID to Publish<br/>(zero restart + GPU metal.healed)"]
        LEND["Second-Process Live Bind, Events & A/B<br/>make check-live (~1,000 lent bindings)"]
        WARM["Self-Warming Compiler<br/>ground/warms-itself.ck · region/warm.ck"]
    end

    FB -.->|"Shared pages"| WATCH
    FB -.->|"Zero-copy query"| ASK
    FB -.->|"14 ms frame"| GLANCE
    SEEN <--> RUN
    SEEN -.-> GLANCE
    ASKPID -->|"?"| SEEN
    LEND -->|"Ask, watch & retract"| FB
    WARM -->|"Compiles hot recipes into born-code"| FB
```

---

## How the Flow Works

### 1. "Glass" — A Live Host & Framebuffer Monitor Written in Form (`region/glance.ck`)

Running `./ck text region/glance.ck` opens an interactive terminal monitor (`< /dev/null` prints one clean frame). Reading Darwin's per-process resource counters, `/ck.seen`, and its own framebuffer directly from Form, Glass renders host RAM/CPU/disk bars, every live `ck` process with resident memory, CPU time, faults, I/O, and region name, plus the live walker state and per-table utilization bars in 14 milliseconds.

### 2. Recording a Program Like Video (`make watch`)

Every area of the runtime lives at offsets generated from `region/layout.ck` into `bootstrap/fb.h`. An observer process maps the region and snapshots dirty pages every 5 milliseconds with no instrumentation hooks in the program under observation, playing back exact steps, active expressions, and outcome provenance.

### 3. Queries as Nodes, Structural Reflection & Code Emission (`spec/query.md`, `spec/reflect.md`)

`nums/query.ck` is a lazy search engine where every query is itself a Form node (`make ask Q='node("** :child | count")'` returns `(q.count (q.then (q.deep) (q.is child)))`):

- **Inspect running or kept regions:** `make ask Q='region("/ck.show3") saved("heaviest") | take(5)'` reads live profiling rows zero-copy.
- **Structural reflection:** `'r.function parts {.place, .name, .kind}` reads blueprint fields, methods, parameter types, and arities straight from the stored nodes.
- **Typed projections & emission:** `(q.specialize kind step)` builds a kind-checked projection; `made('kind)` constructs validated nodes from query results, and `written("nums/lang-python.ck")` emits target language code straight out of a query pipeline.

### 4. Late PID Publishing, Metal View Healing, Self-Warming & Live Event Healing

- **Late attachment to an unnamed PID:** Calling `fb show <PID>` writes `?` to that process's `/ck.seen` row. At its next step, the walker copies its written pages into `/ck.pid.<pid>` and keeps running uninterrupted.
- **GPU view healing (`metal.healed`):** If Metal GPU work was bound over pages that moved on publish, `metal.healed` detects the moved object, takes fresh views, clears its plan cache, records `rebound` in `metal.events`, and retries cleanly.
- **Self-warming (`ground/warms-itself.ck`, `region/warm.ck`):** The runtime profiles hot bindings inside its own framebuffer (`region/warm.ck`, now 0 bare reads) and compiles them into native code (`born-code`) on the fly.
- **Live event-driven healing & persistent winners (`make check-live`):** A second process lends ~1,000 bindings (retracted cleanly with zero cell leaks), watches live events (`ev.watch`), heals faults with original arguments across retries, runs concurrent A/B trials, and saves winning replacements as nodes beside the recipe they replaced.

---

## Reproduce Locally

### A. Capture a Live Frame From "Glass" (Form Terminal Monitor)

```sh
./ck text region/glance.ck < /dev/null
```

### B. Record and Replay a Live Run at 5 ms Resolution

```sh
make -s watch
```

### C. Publish a Run, Inspect Every Area, Query Hottest Ops & Reflect Over Blueprints

```sh
CK_FB=/ck.show3 ./ck run ground/recursion.ck
make -s fb DO='show /ck.show3'
make -s ask Q='region("/ck.show3") saved("heaviest") | take(5)'
make -s ask Q="'r.function parts {.place, .name, .kind}"
make -s fb DO='drop /ck.show3'
```

### D. Self-Warming and Live Cross-Process Control

```sh
printf %s ground/warms-itself.ck | ./ck run ground/check-one.ck
make check-live
```

---

## Observed Results

These outputs were observed directly on macOS Apple Silicon from this checkout:

### 1. Live "Glass" Frame (`./ck text region/glance.ck < /dev/null`)

```text
form on this host   this process   pid 33037   layout version 66
ok   failures 0   faults 0   allowance 7GiB   largest nodes 5MiB
ram   27GiB free of 128GiB         #######...  form 7GiB
cpu   29.2 of 16 cores             @@@@@@@@@@
disk  158GiB free of 1858GiB       #########.
processes  34 ck    up and down choose    return opens
 pid     resident share      cpu  thr  faults  read     write    region           program
>  33084 11MiB    #.........   1m   2     934 0B       0B       unpublished      /private/tmp/stable37/ck
   17747 14MiB    #.........   8m   2    1590 76KiB    7MiB     /ck.run.17130    /private/tmp/stable37/ck
...
the walker is returning   step 2935368   this picture took 14ms
tables   22 holding   7 at a peak   19 empty

name                 size     share      holding
nodes                5MiB     #########.   186556
leaf-bytes           1MiB     ##........  1747692
children             1MiB     #.........   274757
ids                  979KiB   #.........  1002816
foreign-cells        727KiB   #.........   186117
bindings             256KiB   #.........     3644
```

### 2. 5 ms Framebuffer Recording (`make -s watch`)

```text
node [#4 053d21]
fb: 85 frames, 1099 pages, 1675.7 ms; the last frame is done at step 21953306
frame    0       6.70 ms  step     4040157 moving  eval    nodes 36122   frames 26    links 7     activations 26       choices 0   pages 324   at (sub (arg 0n) 1)
frame    1      31.82 ms  step     4318641 moving  ret     nodes 36122   frames 24    links 6     activations 25       choices 0   pages 9     at (call (self) (sub (arg 0n) 2))
frame    2      55.60 ms  step     4531822 moving  eval    nodes 36122   frames 21    links 8     activations 22       choices 0   pages 8     at (choice (seq (cut (need (lt (arg 0n) 2))) (arg 0n)) (add (call (se...
frame   84    1668.11 ms  step    21953306         done    nodes 36365   frames 1     links 1     activations 2        choices 0   pages 70    at (add (call (self) (sub (arg 0n) 1)) (call (self) (sub (arg 0n) 2))...
outcome  node 2178309   (node 36125, written by (add (call (self) (sub (arg 0n) 1)) (call (self) (sub (arg 0n) 2))))
```

### 3. Live Region Query, Blueprint Reflection & Self-Warming

```text
--- heaviest (region("/ck.show3") saved("heaviest") | take(5)) ---
op.spread	632	57	6	0

--- reflection ('r.function parts {.place, .name, .kind}) ---
0	blueprint.signature	b.function
1	blueprint.locals	(list blueprint.kind)
2	blueprint.body	r.block
3	blueprint.attributes	(b.optional (list root))

--- self-warming (ground/warms-itself.ck) ---
node #33
```

### 4. Post-Mortem Ended-Region Forensics (`region/ended.ck`, `ground/ended-regions.ck`)

Even after a process exits or terminates, its shared framebuffer does not vanish blindly: `region/ended.ck` preserves ended runs in a queryable table until explicitly swept or released by their owning shell:

```sh
./ck run ground/ended-regions.ck
```

Observed output from this checkout:

```text
node (#16 [#2 797979797979797979797979797979797979] [#2 6e6e6e797979797979797979797979797979] #33 #33 [#2 6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e] #32 #32)
```

Decoding the returned ASCII flags: all 18 created ended regions are present oldest-first (`yyyyyyyyyyyyyyyyyy`), sweeping trims the 3 oldest while keeping 15 (`nnnyyyyyyyyyyyyyyy`), a re-run and a target run both stay (`#33 #33`), and once the owning shell releases them all 18 and both retained runs clean up cleanly (`nnnnnnnnnnnnnnnnnn`, `#32 #32`).

---

## Relevant Files

- [`spec/framebuffer.md`](../spec/framebuffer.md) — Shared region layout, `/ck.seen`, Glass monitor, late PID publishing, `region/ended.ck`, and `metal.healed`
- [`spec/query.md`](../spec/query.md) and [`spec/reflect.md`](../spec/reflect.md) — Lazy node query language, structural reflection, and code emission
- [`region/layout.ck`](../region/layout.ck), [`region/glance.ck`](../region/glance.ck), [`region/warm.ck`](../region/warm.ck), [`region/ended.ck`](../region/ended.ck), [`tools/fb.ck`](../tools/fb.ck) — Node-defined memory layout, Glass TUI, live warmer, post-mortem ended-region forensics, and framebuffer observer
- [`ground/warms-itself.ck`](../ground/warms-itself.ck) and [`ground/ended-regions.ck`](../ground/ended-regions.ck) — Runtime self-warming and ended-region forensic ground programs

---

## Floor vs. Open Frontier

- **Standing today:** Zero-copy shared framebuffer inspection, 14 ms Glass terminal monitor, 5 ms recording/replay, late PID publishing with Metal view healing, live query/reflection/emission over stored nodes and running regions, runtime self-warming, and cross-process live lending, event healing, and A/B control.
- **Open frontier:** A run blocked inside an external host call or compiled leaf without returning to a walker step answers a late-publish request only when it steps again; the thread stack stays private to the writer. Query the live tracker for current open work:

```sh
make ask Q='saved("open-gaps")'
```

---

[← Showcase 2](02-antt-polyglot-cpu-gpu.md) · [All Showcases](README.md) · [Next: Showcase 4 — Axiom-Native Control & Durable Continuations →](04-axiom-native-control.md)
