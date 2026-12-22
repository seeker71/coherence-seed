# Showcase 2 — One Content-Addressed Node: AnTT / Rattle Proofs, 9 Language Lenses, Transactional Objects, Native JIT & Metal GPU Kernels

> **▶ [Try Showcase 2 Live in Browser (`ck.wasm` Lab 2)](https://seeker71.github.io/coherence-seed/#showcase=2)** · **[Open Dynamic Runtime WASM JIT (`#showcase=jit`)](https://seeker71.github.io/coherence-seed/#showcase=jit)** · Hash any Form expression into one content-addressed NUMS node, switch across AnTT/Rattle/Python/Rust/TypeScript lenses, or **dynamically compile NUMS nodes into live WebAssembly 1.0 `.wasm` binaries and execute them inside the browser JIT**.

> **Conventional engineering maintains separate source trees, IDLs, object models, proof scripts, CPU compilers, and GPU shader languages that inevitably drift apart.**
> **In `coherence-seed`, one immutable node package in the numeric space is simultaneously rendered as AnTT dependent proof obligations, Rattle contracts, Python, Rust, TypeScript, Go, Java, C#, and BML — supports a zero-bootstrap transactional object system with post-hoc structural interfaces — and compiles directly via Form's self-hosted compilers to native AArch64 (including hardware SHA-256 and nested quotients), x86-64/Win64, and Metal GPU expression-compiler kernels.**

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
    NODE["One Content-Addressed Component Package<br/>(e.g. ground/package-operations.ck)"]
    KINDS["Kind Solver<br/>make kinds → nums/kinds.ck"]
    OBJ["Zero-Bootstrap Object System<br/>objects/objects.ck (0 bare reads)<br/>Diamond dedup · obj.through · fail undo"]
    NODE --> KINDS

    subgraph PROOF["Formal Verification Lenses"]
        ANTT["AnTT (nums/lang-antt.ck)<br/>29/29 ops + dependent proof holes (?)"]
        RATTLE["Rattle (nums/lang-rattle.ck)<br/>Rust + requires/ensures clauses"]
    end

    subgraph HOST["Polyglot Language Lenses"]
        PY["Python · TypeScript · Go<br/>Java · C# · Rust · BML"]
    end

    subgraph MACHINE["Self-Hosted Native & GPU Execution"]
        CPU["Native CPU JIT (ice/seed.ck)<br/>AArch64: sdiv/udiv, SHA-256 leaf, cross-process check<br/>x86-64: System V & Windows x64 ABI"]
        GPU["Metal GPU Kernels<br/>On-device expression parsing & codegen<br/>0 stream.word declines on packed images"]
    end

    KINDS --> ANTT
    KINDS --> RATTLE
    KINDS --> PY
    NODE --> CPU
    NODE --> GPU
    OBJ --> NODE
```

---

## How the Flow Works

### 1. One Node Package Viewed Through Four Interactive Lenses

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

### 3. Self-Hosted Native Compilation & Hardware Leaves

Form compiles itself into `ice/seed.ck` (`make header`), replacing the ~3,005-line C bootstrap at startup:

- **Nested native AArch64 quotients (`form/base.aarch64.ck`):** `div`, `mod`, `udiv`, and `umod` emit native `sdiv`, `udiv`, and `msub` instructions even when nested inside larger expressions, verified across a 1,620-case boundary sweep (`INT64_MIN`, `-1`, `0`, `1`, `2`, `7`, `INT64_MAX`, text, and tuples) with zero differences from the walker.
- **Cross-process sibling call validation (`form/baseline.aarch64.ck`):** Compiled units with sibling callees verify visible callee bindings across process boundaries and packed startup images (`seed-run`), eliminating all 10 `stream.word` declines in `make check-image` (now **0 declines** across all `make check` flows).
- **Hardware SHA-256 emitted from Form (`form/digest.aarch64.ck`):** On AArch64, Form emits native ARMv8 SHA-256 instructions matching `shasum` across 14 boundary sizes and 16 MiB streams (`make check-live`).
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

### D. Verify Compiled vs. Walked Parity & 0-Decline Packed Metal Images

```sh
printf %s ground/code-or-walker.ck | ./ck run ground/check-one.ck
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

---

## Relevant Files

- [`spec/nums.md`](../spec/nums.md), [`spec/kinds.md`](../spec/kinds.md), and [`spec/objects.md`](../spec/objects.md) — Component packages, kind solver, and zero-bootstrap transactional objects
- [`nums/write-text.ck`](../nums/write-text.ck), [`nums/lang-antt.ck`](../nums/lang-antt.ck), [`nums/lang-rattle.ck`](../nums/lang-rattle.ck) — Polyglot writer and proof lenses
- [`objects/objects.ck`](../objects/objects.ck) and [`ground/two-parents.ck`](../ground/two-parents.ck) — Form object system (0 bare reads) and ground verification
- [`form/base.aarch64.ck`](../form/base.aarch64.ck), [`form/baseline.aarch64.ck`](../form/baseline.aarch64.ck), [`form/digest.aarch64.ck`](../form/digest.aarch64.ck) — Self-hosted AArch64 compilers and hardware SHA-256 emitter

---

## Floor vs. Open Frontier

- **Standing today:** Nine language and proof lenses rendered from one canonical node store, zero-bootstrap transactional objects with structural views, self-hosted AArch64/x86-64 compilation with hardware SHA-256 and 0 `stream.word` declines on packed Metal images, and Metal GPU expression parsing and codegen.
- **Open frontier:** External `antt` / `rattle` proof-checker binaries run when installed on the host (`nums/lang-antt.ck` emits the proof obligations with `?` holes ready for discharge); remaining compiler coverage items are queried directly from the tracker:

```sh
make ask Q='saved("open-gaps")'
```

---

[← Showcase 1](01-executable-tokens-gpu.md) · [All Showcases](README.md) · [Next: Showcase 3 — The Living Glass Box →](03-living-glass-box.md)
