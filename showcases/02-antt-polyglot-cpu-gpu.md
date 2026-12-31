# Showcase 2 — Any PL ↔ One Lossless NUMS Graph: Python, C#, Java, TypeScript, Rust, Go, AnTT / Rattle Proofs, Objects, Native JIT & Metal GPU

> **▶ [Try Showcase 2 Live in Browser (Bidirectional 6-PL ↔ NUMS + Live WASM)](https://seeker71.github.io/coherence-seed/#showcase=2)** · **[Open Dynamic Runtime WASM JIT (`#showcase=jit`)](https://seeker71.github.io/coherence-seed/#showcase=jit)** · Write interfaces, classes/structs, fields, methods, locals, conditionals, docstrings, and recursive functions in **Python, C#, Java, TypeScript, Rust, or Go**, lower them into one lossless content-addressed NUMS `b.package` graph, verify **6/6 identical 256-bit SHA-256 round-trip invariance**, view in any language or proof lens, and execute live.

> **Conventional engineering locks source code to one programming language, duplicates interfaces and business logic across microservices, and loses structural fidelity in lossy transpilers.**
> **In `coherence-seed`, any supported programming language — Python, C#, Java, TypeScript, Rust, or Go — compiles natively in Form (`nums/pl-view.ck`) or in the browser (`docs/ck.wasm`) into the exact same lossless, content-addressed NUMS component package (`b.package`, `b.interface`, `b.object`, `b.member`, `b.method`, `r.function`, `write.names`, `write.doc`), preserving every interface, class, field, method, local variable, control branch, and docstring. That single NUMS graph projects directly via `nums/write.ck` into Python, C#, Java, TypeScript, Rust, Go, AnTT proof holes, Rattle contracts, and BML — and compiles to native AArch64, x86-64/Win64, Metal GPU kernels, and dynamic WebAssembly 1.0.**

---

## Conventional Multi-Target Stack vs. `coherence-seed`

| Layer | Conventional Engineering Stack | `coherence-seed` |
| --- | --- | --- |
| **Canonical source of truth** | Language-specific text files + handwritten OpenAPI / Protobuf / FFI bindings | Language-neutral immutable nodes in one content-addressed numeric space (`spec/node-encoding.md`, `make settle`) |
| **Human & proof views** | Separate docs, types, and proof assistant files | 9 declarative lenses (`nums/lang-*.ck`) over the exact same node package (`nums/write-text.ck`) |
| **Formal specifications** | Hand-maintained beside code | Generated directly from inferred node kinds (`nums/kinds.ck`) into AnTT (`nums/lang-antt.ck`) and Rattle (`nums/lang-rattle.ck`) |
| **Object system** | Fixed runtime vtables, fragile multiple inheritance, non-transactional mutation | Zero-bootstrap `objects/objects.ck` (`spec/objects.md`): content-addressed shapes, diamond deduplication, strict `e.ambiguous` refusal, post-hoc structural views (`obj.through`), and automatic `fail` rollback |
| **Native CPU compilation** | Separate C++/LLVM toolchain | Self-hosted Form compilers (`form/base.aarch64.ck`, `form/baseline.aarch64.ck`, `form/digest.aarch64.ck`) replacing the 3,000-line C bootstrap at startup (`ice/seed.ck`), plus dynamic runtime NUMS → WebAssembly 1.0 JIT (`docs/ck.wasm`) in the browser |
| **GPU execution** | Separate CUDA/Metal C++ codebase | Expression trees parsed, lowered, and compiled *inside Metal GPU kernels* (`make metal-expressions`, `make check-image`) with zero fallback on valid lanes |

---

## End-to-End Architecture

```mermaid
flowchart TB
    SRC["Author in ANY Language<br/>Python · C# · Java · TypeScript · Rust · Go<br/>(Interfaces · Classes · Fields · Methods · Locals · Docs)"]
    READ["Generic Lossless PL → NUMS Reader<br/>Native Form: nums/pl-view.ck (0 bare reads)<br/>Browser: docs/ck.wasm (ck_pl_to_nums)"]
    NODE["One Content-Addressed NUMS Component Package<br/>b.package · b.interface · b.object · r.function · write.names<br/>SHA-256 invariant across all 6 languages"]
    KINDS["Kind Solver<br/>make kinds → nums/kinds.ck"]
    OBJ["Zero-Bootstrap Object System<br/>objects/objects.ck (0 bare reads)<br/>Diamond dedup · obj.through · fail undo"]

    SRC --> READ --> NODE
    NODE --> KINDS

    subgraph PROOF["Formal Verification Lenses"]
        ANTT["AnTT (nums/lang-antt.ck)<br/>Dependent proof obligations + holes (?)"]
        RATTLE["Rattle (nums/lang-rattle.ck)<br/>Rust + requires/ensures clauses"]
    end

    subgraph HOST["Polyglot Language Views (nums/write.ck)"]
        PY["Python · C# · Java · TypeScript · Rust · Go · BML<br/>6/6 re-parse to the EXACT SAME NUMS SHA-256"]
    end

    subgraph MACHINE["Self-Hosted Native, GPU & Browser Execution"]
        CPU["Native CPU JIT (ice/seed.ck)<br/>AArch64 · x86-64 System V & Win64"]
        GPU["Metal & CUDA GPU Kernels<br/>On-device expression parsing & codegen"]
        WASM["Dynamic Runtime WebAssembly 1.0 JIT<br/>Automatic TCO loop lowering in browser"]
    end

    KINDS --> ANTT
    KINDS --> RATTLE
    NODE --> PY
    PY -. "6/6 lossless round-trip" .-> READ
    NODE --> CPU
    NODE --> GPU
    NODE --> WASM
    OBJ --> NODE
```

---

## How the Flow Works

### 0. Native Generic 6-PL ↔ Lossless NUMS Round-Trip (`nums/pl-view.ck` on `./ck`)

`nums/pl-view.ck` is written in pure Form (0 bare reads, 0 lines of C) and runs directly on `./ck` on any host (macOS, Linux, or Windows — not limited to WebAssembly). It parses structured packages written in **Python, C#, Java, TypeScript, Rust, or Go** into authentic `((b.instance b.package r.search) ...)` NUMS nodes plus `write.names` / `write.doc` symbol rows, then feeds that exact NUMS graph into the repository's own `nums/write.ck` + `nums/lang-*.ck` writers.

Running `verify` mode on a real `billing` package (`PricingRule` interface, `TieredPlan` class implementing `PricingRule` with fields `unit_price`/`min_charge` and method `net_total` containing 3 local variables and an `if`/`else`, plus tail-recursive `compound_bonus` and 4 docstrings):

```bash
./ck text nums/pl-view.ck <<'EOF'
python
verify
# package: billing
from typing import Protocol

# Contract for computing a discounted total.
class PricingRule(Protocol):
    def net_total(self, quantity: int, discount_pct: int) -> int: ...

# Tiered unit pricing with floor cap.
class TieredPlan(PricingRule):
    unit_price: int
    min_charge: int

    # Compute discounted total bounded below by min_charge.
    def net_total(self, quantity: int, discount_pct: int) -> int:
        gross: int = self.unit_price * quantity
        saved: int = (gross * discount_pct) // 100
        net: int = gross - saved
        if net < self.min_charge:
            return self.min_charge
        else:
            return net

# Tail-recursive bonus accumulator.
def compound_bonus(steps: int, acc: int) -> int:
    if steps == 0:
        return acc
    else:
        return compound_bonus(steps - 1, acc + steps)
EOF
```

Observed native `./ck` output (all 6 languages rendered by `nums/write.ck` + `nums/lang-{python,csharp,java,typescript,rust,go}.ck` and re-parsed by `nums/pl-view.ck` back into NUMS):

```text
source: python | NUMS SHA-256: 9115a8193b633fb4bafb59bfcb646c27a4607a8d5c741947cb19e43b340b8fa6
  python -> 9115a8193b633fb4bafb59bfcb646c27a4607a8d5c741947cb19e43b340b8fa6 [EXACT MATCH]
  csharp -> 9115a8193b633fb4bafb59bfcb646c27a4607a8d5c741947cb19e43b340b8fa6 [EXACT MATCH]
  java -> 9115a8193b633fb4bafb59bfcb646c27a4607a8d5c741947cb19e43b340b8fa6 [EXACT MATCH]
  typescript -> 9115a8193b633fb4bafb59bfcb646c27a4607a8d5c741947cb19e43b340b8fa6 [EXACT MATCH]
  rust -> 9115a8193b633fb4bafb59bfcb646c27a4607a8d5c741947cb19e43b340b8fa6 [EXACT MATCH]
  go -> 9115a8193b633fb4bafb59bfcb646c27a4607a8d5c741947cb19e43b340b8fa6 [EXACT MATCH]
```

Starting directly from C#, Java, TypeScript, Rust, or Go source instead of Python yields the exact same 256-bit content ID `9115a8193b633fb4bafb59bfcb646c27a4607a8d5c741947cb19e43b340b8fa6`. Swap `verify` on line 2 for `python`, `csharp`, `java`, `typescript`, `rust`, `go`, `antt`, `id`, or `nums` to emit any target view natively on stdout.

<details>
<summary><strong>Observed Native <code>nums/pl-view.ck</code> Projections (C#, Java, TypeScript, Rust, Go from One NUMS Graph)</strong></summary>

```csharp
// C# (nums/lang-csharp.ck)
public record TieredPlan(long UnitPrice, long MinCharge) : Record(TIERED_PLAN), PricingRule {
    /// <summary>Compute discounted total bounded below by min_charge.</summary>
    public long NetTotal(long quantity, long discountPct) {
        long gross = this.UnitPrice * quantity;
        long saved = Divide(gross * discountPct, 100);
        long net = gross - saved;
        if (net < this.MinCharge) { return this.MinCharge; }
        return net;
    }
}
```

```java
// Java (nums/lang-java.ck)
public record TieredPlan(long unitPrice, long minCharge) implements PricingRule, Blueprinted {
    @Override public Entry blueprint() { return TIERED_PLAN; }
    /** Compute discounted total bounded below by min_charge. */
    public long netTotal(long quantity, long discountPct) throws Fault {
        var gross = this.unitPrice() * quantity;
        var saved = divide(gross * discountPct, 100L);
        var net = gross - saved;
        if (net < this.minCharge()) { return this.minCharge(); }
        return net;
    }
}
```

```go
// Go (nums/lang-go.ck)
type PricingRule interface {
    NetTotal(quantity int64, discountPct int64) int64
}
type TieredPlan struct { UnitPrice int64; MinCharge int64 }
func (self TieredPlan) NetTotal(quantity int64, discountPct int64) int64 {
    gross := self.UnitPrice * quantity; _ = gross
    saved := form.Divide(gross * discountPct, 100); _ = saved
    net := gross - saved; _ = net
    if net < self.MinCharge { return self.MinCharge }
    return net
}
```

</details>

### 1. Structural Multi-Language View Editing, Pure-Form Git & DocLens (`ground/edit.ck`, `ground/git.ck`, `ground/doclens.ck`)

Because every language view projects from one content-addressed NUMS graph, edits and repository tooling operate directly on the nodes themselves in pure Form:

- **Structural view editing (`nums/edit.ck`, `nums/view-edit.ck`, `model/edit-preview.ck`):** modifies a NUMS package through its projected language view while keeping every node invariant intact (`./ck run ground/edit.ck` → `node #33`).
- **Pure-Form Git & image reader (`nums/git.ck`, `nums/git-image.ck`):** reads Git objects, commits, trees, and packed `.ice` images directly from Form (`./ck run ground/git.ck` → `node #33`).
- **Pure-Form DocLens (`nums/doclens.ck`):** extracts and checks structured documentation directly from node records (`./ck run ground/doclens.ck` → `node #33`).
- **Counted AArch64 loop lowering (`form/base.aarch64.ck`):** self-hosted compiler lowers carried integer chains and 16-byte taking streams into one counted register loop that suspends once per answer.

### 2. One Node Package Viewed Through Four Interactive Lenses

Passing `ground/package-operations.ck` through `nums/write-text.ck` renders the exact same content-addressed functions into nine target lenses without editing a single node. Expand any lens below:

<details open>
<summary><strong>AnTT (<code>nums/lang-antt.ck</code>) — Dependent Proof Obligations (29/29 ops)</strong></summary>

```text
plus : (left : Form.Val) → (right : Form.Val) → Form.Val
plus left right = (Form.Op.plus left right)
plus-meets : (left : Form.Val) → (right : Form.Val) → Form.Int left → Form.Int right → Form.Int (plus left right)
plus-meets left right = ?

offered : (left : Form.Val) → (right : Form.Val) → Form.Val
offered left right = (Form.first-or (Form.need (Form.div 7 (Form.need (Form.div left right)))) 99)
offered-meets : (left : Form.Val) → (right : Form.Val) → Form.Int left → Form.Int right → Form.Int (offered left right)
offered-meets left right = ?
```

</details>

<details>
<summary><strong>Rattle (<code>nums/lang-rattle.ck</code>) — Rust With <code>requires</code> / <code>ensures</code> Contracts</strong></summary>

```rust
fn plus(left: form::Int, right: form::Int) -> form::Int
	requires left { specs.int left }
	requires right { specs.int right }
	ensures { specs.int result }
{
	return form::add(left.clone(), right.clone());
}
```

</details>

<details>
<summary><strong>Python (<code>nums/lang-python.ck</code>)</strong></summary>

```python
# The quotient of 7 and the quotient of the arguments, or 99 when either division fails.
def offered(left: int, right: int) -> int:
    for answer in offer(div(left, right)):
        for answer2 in offer(div(7, answer)):
            for answer3 in need(answer2):
                return answer3
    return 99
```

</details>

<details>
<summary><strong>Rust (<code>nums/lang-rust.ck</code>)</strong></summary>

```rust
pub fn offered(left: form::Int, right: form::Int) -> form::Int {
	for answer in form::answers(form::offer(form::div(left.clone(), right.clone()))) {
		for answer2 in form::answers(form::offer(form::div(Val::Int(7), answer))) {
			for answer3 in form::answers(form::each(form::need(answer2))) {
				return form::as_::<form::Int>(answer3);
			}
		}
	}
	return Val::Int(99);
}
```

</details>

### 2. Zero-Bootstrap Transactional Object System (`objects/objects.ck`)

Written entirely in Form with zero special bootstrap opcodes (and 0 bare positional reads), [`objects/objects.ck`](../objects/objects.ck) builds objects out of immutable shapes, trail-backed cells, and views ([`spec/objects.md`](../spec/objects.md)):

- **Content-addressed shapes & diamond deduplication:** `(obj.make name parents slots methods)` builds a shape node. A shared ancestor (`Thing` under both `Named` and `Flat` in `ground/two-parents.ck`) contributes its `id` slot once; conflicting slots or un-overridden conflicting methods fault `e.ambiguous` rather than guessing.
- **View-scoped encapsulation & post-hoc structural interfaces:** A reference is `(cell, view)`. Reading `w` through the `Named` view faults `(list e.no-slot "w" "Named")` even though the underlying cell holds `w`. `(obj.through ref face)` projects any cell through a structural interface defined *after* the class existed, faulting `e.no-fit` if any slot or method is absent.
- **Content-addressed generic templates:** A template is an ordinary Form recipe returning a shape — calling it twice with the same argument yields the exact same content-addressed node.
- **Automatic transactional rollback:** Because every slot lives in a walker cell, `obj.set` and `obj.new` inside a `choice` branch that `fail`s roll back automatically.

### 3. Self-Hosted Four-Target Native Compilation & Hardware Leaves (AArch64, x86-64, Metal GPU, Dynamic WASM)

Form compiles itself into `ice/seed.ck` (`make header`), replacing the ~3,043-line C bootstrap at startup and targeting four execution backends from the same NUMS graph:

- **Nested native AArch64 quotients (`form/base.aarch64.ck`):** `div`, `mod`, `udiv`, and `umod` emit native `sdiv`, `udiv`, and `msub` instructions even when nested inside larger expressions, verified across a 1,620-case boundary sweep (`INT64_MIN`, `-1`, `0`, `1`, `2`, `7`, `INT64_MAX`, text, and tuples) with zero differences from the walker.
- **Pure-Form x86-64 machine code & compiled answer line (`nums/floor-x86.ck`, `form/floor-x86.ck`, `ground/compile-unary-x86.ck`):** Form emits native x86-64 code leaves directly from NUMS (verified via `./ck run ground/compile-unary-x86.ck` → `node #33` `yes`), including entering the x86-64 answer line from compiled leaves (`c1c9430e`).
- **Cross-process sibling call validation (`form/baseline.aarch64.ck`):** Compiled units with sibling callees verify visible callee bindings across process boundaries and packed startup images (`seed-run`), eliminating all 10 `stream.word` declines in `make check-image` (now **0 declines** across all `make check` flows).
- **Hardware SHA-256 emitted from Form (`form/digest.aarch64.ck`):** On AArch64, Form emits native ARMv8 SHA-256 instructions matching `shasum` across 14 boundary sizes and 16 MiB streams (`make check-live`).
- **Self-hosted pure-Form WebAssembly 1.0 compiler (`form/wasm.ck`, 0 bare reads, 0 lines of C):** Compiles Form words, `"hex\n..."` mode, or unmodified binary `CKNODES` v1 `.ck` files directly into validated `\0asm` WebAssembly 1.0 modules on `./ck` (`./ck text form/wasm.ck < ground/recursion.ck`) with checked overflow/div0/shift guards, TCO `loop` lowering, interprocedural scalar type inference, and GHC-style Worker/Wrapper lazy-`nothing` status parameters (`80 / 80` exact parity vs. native `./ck` + V8).
- **Dynamic browser WebAssembly 1.0 JIT (`docs/ck.wasm`):** Compiles Form recipes or unmodified binary `.ck` files directly into fresh `\0asm` binaries with automatic TCO `loop` lowering, signed 64-bit interval range analysis, and Worker/Wrapper lazy-`nothing` ABI inside a Web Worker.
- **Content-derived settled IDs (`make settle`):** Definition numbers are derived directly from their content identity across 111+ settled definitions (`settled-held`), keeping names decoupled in the lexicon.

### 4. Expression Parsing and Code Generation Inside Metal GPU Kernels (`make metal-expressions`)

`make metal-expressions` feeds source expressions straight into Metal GPU kernels that parse expressions into structured Form trees (`r.plus`, `r.divide`, `r.ge`), emit machine code leaves (`(code amd64-sysv)`), and cleanly decline unsupported syntax (`e.declined "lens"`) instead of guessing.

---

## Reproduce Locally

### A. Solve Package Kinds and Render Across All Nine Lenses

```sh
make kinds
for lang in antt rattle python rust typescript go java csharp bml; do
  printf 'ground/package-operations.ck\nnums/lang-%s.ck\n' "$lang" | ./ck text nums/write-text.ck | head -n 30
done
```

### B. Verify Nine-Lens Proof Ground & Zero-Bootstrap Object System

```sh
./ck run ground/proof-lenses.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck
./ck run ground/two-parents.ck  | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck
```

### C. Parse and Compile Expressions Inside Metal GPU Kernels (macOS Apple Silicon)

```sh
printf '%s\n' '(20 + (2 * 11))' '(4 / 2)' '(4 ** 2)' '(-9 >= -7)' | make -s metal-expressions
```

### D. Verify Compiled vs. Walked Parity, Self-Hosted `form/wasm.ck` & 0-Decline Packed Metal Images

```sh
printf %s ground/code-or-walker.ck | ./ck run ground/check-one.ck
./ck text form/wasm.ck < ground/recursion.ck | node -e 'const fs=require("fs");const b=fs.readFileSync(0);WebAssembly.instantiate(b).then(({instance})=>console.log("valid:",WebAssembly.validate(b),"run():",instance.exports.run(),"status:",instance.exports.__ck_status.value));'
make check-image
```

---

## Observed Results

These outputs were observed directly on macOS Apple Silicon from this checkout:

### 1. Metal GPU Expression Parsing & Codegen (`make -s metal-expressions`)

```text
(list (r.plus 20 (r.multiply 2 11))
  [(code amd64-sysv) 4989e349837b10007406ba03000000c348b814000000000000005048b802000000000000005048b80b0000000000000050415a58490fafc250415a584c01d0505831d2c3])
(list (r.divide 4 2)
  [(code amd64-sysv) 4989e349837b10007406ba03000000c348b804000000000000005048b8020000000000000050415a584d85d2750e4c89dcb800010000ba05000000c348b900000000000000804831c1498d52014809d1750e4c89dcb810000000ba05000000c3489949f7fa505831d2c3])
(list e.declined "lens" 2 "(4 ** 2)")
(list (r.ge -9 -7)
  [(code amd64-sysv) 4989e349837b10007406ba03000000c348b8f7ffffffffffffff5048b8f9ffffffffffffff50415a584c39d00f9dc00fb6c05058ba01000000c3])
```

### 2. Zero-Bootstrap Transactional Object System (`./ck run ground/two-parents.ck`)

```text
(list
  (list "id" "name" "w" "h" "color")
  (list "checker" 6 "red")
  (list "Tile" "Named")
  (list "fault" (list e.no-slot "w" "Named"))
  2
  (list "fault" (list e.ambiguous "describe" "Both")))
check-one: node #33
```

### 3. Nine-Lens Proof Ground & Native/Metal Image Parity

```text
nums/lang-antt.ck → 29/29 operations rendered cleanly with dependent proof obligations
ground/code-or-walker.ck → node #33
Metal: arm64 native and GPU word operators agree with frames without a fallback on valid lanes (coverage, differences: node (#16 [#4 af00] (#16)))
Metal: arm64 expression trees, machine code and results agree (coverage, differences: node (#16 [#4 3f] (#16)))
declines: the flows' code declined 0 times, each a decline ground/kept-declines.ck keeps with its reason
```

### 4. Self-Hosted `form/wasm.ck` & Sound Optimizing Dynamic NUMS → WebAssembly 1.0 JIT (`docs/ck.wasm` `O0` vs. `O1`)

Verified via 5-way differential testing across native `./ck`, the self-hosted pure-Form `form/wasm.ck` compiler, the `ck.wasm` NUMS tree-walker, and freshly JIT-compiled `O0` and `O1` WebAssembly 1.0 binaries (`WebAssembly.validate()` + execution in Node.js V8), plus a 10,000-call zero-linear-memory-leak soak test and headless Google Chrome 159 CDP verification across all 8 studio tabs (desktop `1440px` and mobile `390px`, including live infinite-loop Worker termination and recovery):

- **Self-hosted pure-Form `form/wasm.ck` differential suite:** `80 / 80` exact matches against native `./ck` (`0` failures, `0` bare reads added to the repo's `87` total), compiling both Form source and unmodified binary `CKNODES` (`ground/recursion.ck` → `run() = 55n`, `__ck_status = 0`) with GHC-style Worker/Wrapper lazy-`nothing` status parameters and bound-name TCO (`100,000`-iteration depth).
- **4-way boundary & soundness suite (`ck.wasm`):** `78 / 78` exact matches (`0` failures, `0` WASM traps — covering `(div 10 0)` → `nothing "zero"`, `(div -9223372036854775808 -1)` → `nothing "range"`, `(shl 1 64)` → `nothing "range"`, `(not (div 1 0))` → `nothing "nothing-in"`, `(seq (div 1 0) 42)` → `42`, checked signed overflow in `add`/`sub`/`mul`, exact square overflow boundaries at `±3,037,000,499` vs. `±3,037,000,500`, 4-way parameter demand analysis (`Unused`, `StrictDirect`, `StrictBinop`, `Conditional`) with Worker/Wrapper lazy `i32` status parameters and per-parameter TCO status locals, non-tail self-call & `let`-shadowing specialization guards, uncut `need` + `choice` parity, and `(eq 1 yes)` → `no` via monomorphic static `Int`/`Bool`/`Mixed` scalar tracking), plus `15 / 15` bind, mutual-recursion, honest-decline, and direct export `__ck_status`-reset checks.
- **1,000-case randomized differential fuzzer:** `1,000 / 1,000` exact matches (`0` mismatches, `0` WASM traps; `60 / 60` native `./ck` 4-way spot-checks matched, covering parameterized calls and `let`-bound booleans).
- **Adversarial resilience & zero-leak soak:** `5,000`-deep `add`/`let`/`if` nesting and `300`-deep `CKNODES` chains rejected cleanly (`0` traps), `20`-level exponential `CKNODES` DAG bomb declined in `4.31 ms`, `20` corrupted binary payloads handled with `0` traps, and `10,000` mixed eval/JIT/tone/6-PL calls completed in `4.14 s` (`2,417 calls/s`) with `0 B` linear-memory growth (`10,813,440 B → 10,813,440 B`).
- **Measured `O0` (baseline sound with Worker/Wrapper lazy-`nothing` ABI) vs. `O1` (`WasmInst` IR, signed 64-bit interval range analysis + branch refinement, closed-world TCO loop specialization with clone profitability gating, small leaf inlining, power-of-2 strength reduction, multi-pass peephole & dead-local compaction), batched to ≥10 ms/sample after warmup with an XOR sink:**

| Workload | Walker | JIT `O0` Size / Ops / p50 | JIT `O1` Size / Ops / p50 | `O1` Improvement |
| --- | ---: | --- | --- | --- |
| `fib(24)` (tree recursion) | skipped | `427 B` / `177` ops / `430.39 µs` | **`197 B` / `56` ops / `179.69 µs`** | `3.2×` fewer ops, `2.40×` faster (range refinement eliminates lazy status param) |
| `fib(14)` (walker parity) | `3,475 µs` | `427 B` / `177` ops / `3.27 µs` | **`197 B` / `56` ops / `1.48 µs`** | `2,354×` faster than walker |
| `sum_tco(1M)` checked | skipped | `391 B` / `159` ops / `2,558.05 µs` | **`419 B` / `168` ops / `397.37 µs`** | `6.44×` faster (specialized TCO clone matches wrapping speed) |
| `sum_tco(1M)` wrapping | skipped | `349 B` / `133` ops / `1,924.00 µs` | **`144 B` / `24` ops / `392.14 µs`** | `5.5×` fewer ops, `4.91×` faster (`0.39 ns/iter`) |
| `collatz(837799)` 3-br TCO | `stack-depth` | `757 B` / `356` ops / `2.08 µs` | **`725 B` / `315` ops / `1.83 µs`** | `1.13×` faster, `O(1)` stack (`524` steps) |
| `gcd_tco(1071, 462)` | `249 µs` | `357 B` / `134` ops / `0.022 µs` | **`357 B` / `134` ops / `0.018 µs`** | `1.24×` faster, `13,800×` faster than walker |
| `const_fold_heavy` | `224 µs` | `590 B` / `277` ops / `0.013 µs` | **`87 B` / `3` ops / `0.013 µs`** | `6.8×` smaller, `92.3×` fewer ops |
| `prng_mix(200k)` | skipped | `478 B` / `195` ops / `601.10 µs` | **`173 B` / `30` ops / `403.73 µs`** | `6.5×` fewer ops, `1.49×` faster |

---

## Relevant Files

- [`spec/nums.md`](../spec/nums.md), [`spec/kinds.md`](../spec/kinds.md), and [`spec/objects.md`](../spec/objects.md) — Component packages, kind solver, and zero-bootstrap transactional objects
- [`nums/write-text.ck`](../nums/write-text.ck), [`nums/lang-antt.ck`](../nums/lang-antt.ck), [`nums/lang-rattle.ck`](../nums/lang-rattle.ck) — Polyglot writer and proof lenses
- [`objects/objects.ck`](../objects/objects.ck) and [`ground/two-parents.ck`](../ground/two-parents.ck) — Form object system (0 bare reads) and ground verification
- [`form/base.aarch64.ck`](../form/base.aarch64.ck), [`form/baseline.aarch64.ck`](../form/baseline.aarch64.ck), [`form/digest.aarch64.ck`](../form/digest.aarch64.ck), [`form/wasm.ck`](../form/wasm.ck) — Self-hosted AArch64 and WebAssembly 1.0 compilers plus hardware SHA-256 emitter

---

## Floor vs. Open Frontier

- **Standing today:** Nine language and proof lenses rendered from one canonical node store, zero-bootstrap transactional objects with structural views, self-hosted AArch64/x86-64 compilation with hardware SHA-256 and 0 `stream.word` declines on packed Metal images, and Metal GPU expression parsing and codegen.
- **Open frontier:** External `antt` / `rattle` proof-checker binaries run when installed on the host (`nums/lang-antt.ck` emits the proof obligations with `?` holes ready for discharge); remaining compiler coverage items are queried directly from the tracker:

```sh
make ask Q='saved("open-gaps")'
```

---

[← Showcase 1](01-executable-tokens-gpu.md) · [All Showcases](README.md) · [Next: Showcase 3 — The Living Glass Box →](03-living-glass-box.md)
