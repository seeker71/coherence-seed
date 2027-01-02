# coherence-seed

One numeric space of immutable nodes, one grammar over it, and a small C bootstrap that the system
replaces with machine code it compiles for itself. It is built from five axioms, and only they are
fixed: [`axioms/core-axioms.form`](axioms/core-axioms.form).

- [`NORTH_STAR.md`](NORTH_STAR.md): where this is going.
- [`FLOOR.md`](FLOOR.md): what stands today, with the date it was observed.
- `make network` serves [Coherence Network's graph routes and the Form playground](spec/network.md): from PostgreSQL, over HTTP or HTTPS, by several workers.
- [`showcases/README.md`](showcases/README.md): seven end-to-end showcases of executable tokens, polyglot AnTT/Rattle lenses, the live framebuffer, axiom-native control, sovereign consent and local learning, Ice/Water/Gas host mastery, and the multi-cell offer mesh — plus an interactive [WebAssembly `ck.wasm` browser studio and dynamic runtime WASM compiler](https://seeker71.github.io/coherence-seed/) (`docs/`).
- `make network` serves the [Form playground](spec/network.md) on this machine: read an expression, run it, or see it as a NUMS package in five languages.
- The [feature progress worksheet](spec/feature-progress.xlsx) tracks what has run; what is open is asked of the tracker, `make ask Q='saved("open-gaps")'`.
- [`AGENTS.md`](AGENTS.md): where a new session starts.

## Windows 11 x86-64

The experimental Windows build produces PE executables that depend on `msys-2.0.dll`.
Seed code uses System V registers. When the host opens on MSYS, the
[Form host package](host/host.ck) emits a Windows x64 call sequence for typed
functions. It places arguments in declaration order, mirrors the first four
slots into integer and floating-point registers for variadic calls, reserves
the Windows shadow space and passes later arguments on the stack. The same
sequence handles ordinary functions and mixed calls such as `snprintf`.
Form emits the fixed-arity Seed calls for both compiled expressions and
`seed-run`. At load time the Seed resolves `cygwin_internal` in the cell
after the door table. On MSYS the generated code moves the first four
arguments into Win64 registers and places the next two above the shadow
space. Other x86-64 hosts keep their System V argument registers.
Run `make header` after changing the emitter or the door table so the
Seed and standalone port agree on that cell.
Run `CK_NO_BOOT=1 ./ck run ground/host-parameters.ck` to exercise mixed
arguments, stack slots, floating-point returns and process identity.
The observer uses Form JIT calls to open a temporary file, map a sparse
snapshot and close the file. The bootstrap supplies the same NTFS mapping
primitive used at startup. Run `make check-replay` to record and replay frames.
The framebuffer uses sparse NTFS files for named regions. Keep the MSYS installation
on NTFS. Startup image reuse, cross-process lanes and the run monitor work here.
On x86-64 the header check builds the return and restore code with
`form/plain.ck`, then runs the walker and digest under the same startup memory
limit as AArch64. The AArch64 compiler still has its own self-hosting stage.
The native lean-swap comparison depends on AArch64 code, and the Windows
bootstrap additions exceed the repository's C line budget. Use
`make check-full` for the release verdict.

Install MSYS2 from PowerShell with `winget install -e --id MSYS2.MSYS2`. Open **MSYS2 MSYS**
and run `pacman -Syu`. If the update asks you to close the shell, reopen it and repeat the update.
Use the MSYS compiler for the POSIX headers. From the MSYS shell run

```bash
pacman -S --needed gcc make git time diffutils procps-ng openbsd-netcat
mkdir -p /ck-tmp
mount | grep -q ' on /ck-tmp ' || mount -o acl,binary "$(cygpath -am /ck-tmp)" /ck-tmp
export TMPDIR=/ck-tmp
cd /c/source/coherence-seed
gcc -dumpmachine  # x86_64-pc-cygwin
make
CK_NO_BOOT=1 ./ck run ground/recursion.ck
CK_NO_BOOT=1 ./ck run ground/host-parameters.ck
CK_NO_BOOT=1 ./ck run ground/intel-arithmetic.ck
make check
make kg
make check-native
```

Repeat the mount check and export when starting a new session. The live
translation tests use OpenBSD `nc -U` to answer requests on a Unix socket.
The image checks use `setfacl` on a private test directory under `TMPDIR`
and create MSYS links so the checks can distinguish a link from a copy.
The Windows full run keeps up to three lanes active because simultaneous
sparse framebuffer mappings can exhaust Windows commit space even with free RAM.
It starts the longest queues first and fills a free slot when a lane ends.
Use `make check-full LANE_JOBS=1` on a smaller machine.

For repeated validation with GCC, `make profile` builds the bootstrap twice.
The first build records which paths the lens round trip takes. GCC uses those
counts to optimize the second build. Both must reproduce the stored nodes
before the recipe replaces `ck` and `seed-run`. Run it with both programs idle,
then run `make check-full`. Replacing the executables invalidates previous
test results and any local signatures. Use `make -B ck seed-run` to return to
the ordinary build.

The default MSYS temporary directory ignores Unix permissions. Some tests create private directories
with mode 700. Keep LF endings for tracked pages so the tracker reads their headings.
If a previous experimental build left an incompatible startup image, compare
`printf hello | ./ck text translation/hex-stdin.ck` with the same command
using `CK_NO_BOOT=1 ./ck`. Both should print `68656c6c6f`. To test a fresh
cache without changing the previous one, set `XDG_CACHE_HOME` to a new
directory under your home, create it and rerun the command twice.
Adjust the checkout path as needed. The arithmetic program uses the x86-64 emitter.
Its tuple reports agreement (`#33`), then elapsed nanoseconds for the compiled and
walked loops as little-endian integers. Both include Form call overhead. The clock
starts after compilation. This comparison does not measure retired instructions.

If the build succeeds but starting `ck.exe` returns
“Permission denied”, check Event Viewer under Applications and Services Logs → Microsoft →
Windows → CodeIntegrity → Operational. Event 3077 naming the executable means Windows
blocked it. Use an approved signing or application control process before running the checks.

For NVIDIA, check the device with `nvidia-smi`. Run
`CK_NO_BOOT=1 ./ck run ground/cuda-square.ck` on an Ampere or newer GPU.
The expected answer is `node #33`. Form loads PTX through the driver, launches a block,
copies the results back and compares each 32-bit square with its own calculation.
`CK_CUDA=1 make check-native` runs this comparison and the dispatch test before the CPU matrix test.
Load [host/cuda.ck](host/cuda.ck); `(cuda.at "cuInit")`
is the address of `cuInit` in the system driver DLL, loaded once from System32, and
`(host (cuda.at "cuInit") 0)` calls it. The raw host door takes up to eight words. For a kernel
launch, call the Form recipe
`(call (held "cuda.launch1d") fn grid block shared stream args)`.
It supplies the remaining dimensions and calls the driver's eleven-argument
`cuLaunchKernel` through the typed host JIT. See [the square comparison](ground/cuda-square.ck)
for the kernel argument pointer array.
The caller owns the CUDA context, module and device memory. This interface does not
run Metal images or select CUDA for model inference.

### GPU queues on Windows CUDA and macOS Metal

Run `make gpu-queue`. On macOS this uses Xcode's `metal` and `metallib`
tools through `xcrun`, then submits the library through `metal.submit`.
On Windows it uses the NVIDIA driver. Both run the same Form comparison in
`ground/cuda-dispatch.ck`. A missing device or compiler fails this target.

`QUEUE_TIMING=1 make gpu-queue` also prints six little-endian nanosecond
values. The first warms the backend. Sum the next four (chain, fan-out,
mixed, idle) and compare with the last (all four together). Each interval
includes backend setup, submission, synchronization and readback, excluding
fixture generation and comparison. It measures host-visible dispatch cost.

Run `CK_FB=/ck.rtx ./ck run ground/cuda-dispatch.ck` from MSYS2. A passing run
prints `node #33`. Inspect it with `make -s fb DO="show /ck.rtx"` and release
the saved region with `make -s fb DO="drop /ck.rtx"`.

The recipes in `host/cuda-dispatch.ck` and `host/metal-dispatch.ck` accept
one to four contiguous 1024-byte queues. Dependencies stay inside each queue.
Metal uses one 32-thread group per queue. Each round snapshots the previous
results in threadgroup memory before any lane updates its state. The group
runs 32 rounds, enough for the longest acyclic chain.

On Windows, Form copies the queues into a page of framebuffer memory, registers
the page with CUDA and launches one warp per queue on device 0. Each warp selects ready
jobs, exchanges results between lanes and repeats until no job can advance.
Every productive round finishes at least one job. Form synchronizes once,
unregisters the page and returns its bytes. The caller can submit another batch.

Each of 32 slots holds eight little-endian unsigned 32-bit words.

| Input words | Meaning |
| --- | --- |
| Operation | 0 idle, 1 add, 2 multiply, with arithmetic modulo 2³² |
| Left, right | Operands |
| Dependency | 0 uses left, 1 through 32 replaces left with that slot's result |

The last four words receive the result, status, completion round and zero-based
lane. Status 1 means complete, 2 invalid, 3 blocked and 4 idle. Unfinished slots
have zero result and round. The ground comparison covers a reverse chain,
fan-out, overflowing arithmetic, cycles, malformed jobs and an empty queue.

This adapts GPU scheduling from [GCPU](https://github.com/Generated-Computers/GCPU)
to bounded batches. Its [engine](https://github.com/Generated-Computers/GCPU/blob/main/core/csrc/engine.cu)
selects inference work inside a conditional CUDA graph and samples tokens on device.
Its [agent workers](https://github.com/Generated-Computers/GCPU/blob/main/sandbox/csrc/agentd.cu)
claim jobs, encode tool replies and submit resumed requests. Here the CPU
still launches each batch. The GPU has no process lane of its own.

### Resident inference

`make resident-infer` mounts the provisioned Llama 3.2 3B Metal graph in one Form worker. Set the paths to its GGUF and manifest as in the [resident replay](spec/resident-inference.md#replaying-the-neural-turn). The worker reads the vocabulary once, keeps the model mounted across directories, and waits on a pipe between batches. The native entry point runs on macOS arm64 and x86_64.

Feed one directory path per line. Each directory holds one to 32 JSON completion requests named `01.json`, `02.json` and so on. Write one byte per
request to `groups` with no trailing newline. Use the same byte for requests
sharing a prompt prefix. The GPU ranks requests by that byte, breaking ties
by input position. On Metal each request sends one key byte and the GPU writes
its three-byte order entry directly. The mounted Metal worker loads the ranking
recipe on its first use and serves subsequent batches from the same Form
process and node store. With an external model provider, a local worker serves
ranking requests until EOF. CUDA uses the queue format above.
The host checks the permutation and reuses the plan when
the group bytes repeat. It still runs inference for every request. A single
request needs no sorting. Responses retain their input names in a new
`replies` directory. Existing reply directories are refused.

`CK_INFER_SLOTS` selects 1, 2, 4 or 8 active histories. Each active history gets one position per Metal turn. A completed history releases its lane for the next waiting request. The supplied graph computes eight lanes, including any inactive lanes. Each history has 256 positions. The worker accepts a UTF-8 prompt or an array of token IDs, a positive `n_predict`, and greedy decoding. Set `return_tokens` to include generated IDs and `ignore_eos` to continue across end tokens. The native graph recomputes each prompt. A failed request stops publication of the directory.

```bash
export RESIDENT_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf"
export RESIDENT_MANIFEST="$HOME/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest-device-mask.ck"
d=$(mktemp -d)
printf ABAB > "$d/groups"
printf '%s' '{"prompt":"Count by ones: 1, 2,","n_predict":8,"temperature":0,"cache_prompt":true}' > "$d/01.json"
printf '%s' '{"prompt":"Translate to French: Good morning.","n_predict":8,"temperature":0,"cache_prompt":true}' > "$d/02.json"
printf '%s' '{"prompt":"Count by ones: 5, 6,","n_predict":8,"temperature":0,"cache_prompt":true}' > "$d/03.json"
printf '%s' '{"prompt":"Translate to French: Good evening.","n_predict":8,"temperature":0,"cache_prompt":true}' > "$d/04.json"
printf '%s\n' "$d" | make -s resident-infer
```

Use `CK_INFER_ORDER=fifo` to compare arrival order with GPU ranking. End of input closes the session. The [local provider contract](spec/resident-inference.md#using-an-existing-local-provider) covers other checkpoints, chat requests and Windows CUDA deployments.

### Hearing

`make hear SOUND=talk.m4a LANGUAGE=en` turns a sound file into text with the times of its words, on the GPU of a Mac with Apple silicon. The language packs are fetched when first needed ([hearing](spec/hearing.md)).

### Interpreting

`make interpret SAYS='Good morning.' LANGUAGE=en TO=de` tells a text in another language on the same GPU, and `make interpret-sound SOUND=talk.m4a LANGUAGE=de TO=en` does it from a sound. `make interpret-pack` fetches the weights, 1.35 GB ([interpreting](spec/interpreting.md)).

## Build and run

```bash
make
```

```bash
./ck run ground/recursion.ck
```

Seed runs native code for macOS AArch64 and System V x86-64 on macOS and Linux. The same
numeric image selects a backend in the receiving process. Run `make check` to compile and
call a recipe by ID. [Native coverage and backend interface](spec/nums.md#execution-and-specialization)

`ck` is the bootstrap: [`bootstrap/ck.c`](bootstrap/ck.c) with the memory layout
[`bootstrap/fb.h`](bootstrap/fb.h), whose lines the build counts. It holds a node store, a reader
of stored records, a walker over the operations in [`spec/core-operations.md`](spec/core-operations.md),
and the birth of machine-code pages. Every process first holds the leaves of the seed, `ice/seed.ck` beside the
executable, in their cells. Frame return, choice restoration and SHA-256 come from shared
Form recipes. Each process installs the leaves for its own ABI. Both macOS AArch64 and
x86-64 processes regenerate the same seed and numeric port. [Seed builder](form/seed.ck)

The authoring commands are
`ck run` and `ck text`. The standalone `seed-run` executable and `ck execute` accept a frozen
image and calls by content id. A client can reuse a returned cell id or invoke the compiler
in the same session. The wire format and a runnable example are in [the NUMS specification](spec/nums.md).

For individual passages, the local 27B model translates and NUMS can check or revise its draft. An ordered NUMS document can also preserve a longer conversation for rendering into multiple languages. [Translate a passage](spec/assisted-translation.md) · [Translate a conversation](spec/translation.md)

A reader can anchor a NUMS meaning to exact words, keep competing interpretations and recover the original voice. [Read the same event in two voices](spec/semantic-meaning.md)

## Follow an offer through five cells

```sh
make -s mesh-showcase
```

Two subscribers see the same reference. One receives the teaching ticket, trains a model that completes six held-out sentences, and sends its evidence back. Two enrolled peers also sign different continuations of the same conversation. A fresh process verifies both branches and retrains the model using only public inputs. The rehearsal can save one signed Form node for replay on another checkout. [Run, inspect and replay the cell mesh](spec/cell-mesh.md#run-the-rehearsal)

## Read it and write it

What is stored is nodes as records, each node once with its blueprint and parts, and beside it
the names a person gave to arguments. Their canonical print is numbers and brackets. The lens ([`spec/lens.md`](spec/lens.md)), itself a program in form, shows a
stored node in words and names:

```bash
./ck text lens/to-words.ck lens/all.ck < lens/lens.ck
```

`ground/recursion.ck`, which is stored as `(#37 (#36 (#40 (#39 (#42 (#44 (#50 ..`, shows as

```
(call {n | (if (n < 2) n ((call (self) (n - 1)) + (call (self) (n - 2))))} 10)
```

The lens turns what is written that way into a node to store:

```bash
./ck text lens/to-nodes.ck lens/all.ck < words.txt > new.ck
```

## Watch it

All of the bootstrap's memory is one shared region, the **framebuffer**
([`spec/framebuffer.md`](spec/framebuffer.md)): every node, every frame, the walker's registers and
the machine stack. Each record starts with its blueprint and the program node that last wrote it.
A second process, [`tools/fb.ck`](tools/fb.ck), a program in Form, reads the region without the bootstrap knowing.

```bash
make watch
```

That runs a long recursion while a second process records its memory every 5 ms, replays the
recording, and reads from the last frame the answer and the node that wrote it. To look at any run:

```bash
CK_FB=/ck.demo ./ck run ground/recursion.ck
```

```bash
make -s fb DO='show /ck.demo'
```

or, from a program written in form, with every binding shown in the lens's words:

```bash
printf /ck.demo | ./ck text region/watch.ck
```

and where a run that is still going spends its time, by looking at it once a millisecond:

```bash
printf /ck.demo | ./ck text region/profile.ck
```

A running program can also be asked. A second process hands it a node, written in the lens's
words, and gets back how it ended, while the run goes on: put a counter on every addition, read
the count, take the counter off again.

```bash
printf '/ck.demo\n(held #1002)' | ./ck text region/ask.ck region/all.ck
```

It can be told to make itself faster. Start a recursion bound to a name that takes some seconds,
and from a second terminal have it asked to compile what it spends most steps in; it ends soon
after, with the same answer.

```bash
printf '(seq (layer (bind demo.fib {n | (if (n < 2) n ((demo.fib (n - 1)) + (demo.fib (n - 2))))})) (demo.fib 36))' | ./ck text lens/to-nodes.ck lens/all.ck > slow.ck
```

```bash
CK_FB=/ck.demo ./ck run slow.ck
```

```bash
printf /ck.demo | ./ck text region/warm.ck
```

That reads the bound recipes the run has spent the most steps in, `make ask
Q='region("/ck.demo") saved("heaviest")'`, and asks it to compile them.

## Check it

```bash
make check
```

The default has room for three end-to-end flows. It reads a BML source expression and executes
the resulting nodes, runs a packed image by content id, and changes a binding in a live process
while observing its answer. Each flow also runs on its own with `make check-bml`,
`make check-image`, or `make check-live`.

`make test-inventory` reports usage against the shared ceiling of **86 maintained tests**.
Each entry in `ground/expect.ck` and each named Makefile check occupies one place.
A property sweep occupies one place across all generated inputs and both ground runners.
At the ceiling, replace or consolidate an existing test when adding coverage.

`make check-full` also runs the ground catalogue, the flows, and bootstrap and framebuffer checks
within 213 seconds: it reuses the verdict of a target whose inputs are as they were and leaves
the longest targets to `make check-deep`, which runs everything with no budget. To compare a single ground program with its stored expectation:

```sh
printf %s ground/bmf-agrees.ck | ./ck run ground/check-one.ck
```

Agreement returns `node #33`. A difference reports the program and its outcome.

## Replace an operation

The bootstrap's C is one implementation of each operation. [`form/`](form) holds the same
operations written as nodes, and a running program can put any of them, or a new one, in place:

```bash
./ck run ground/recursion.ck form/add.ck form/sub.ck
```

`ground/on-form.ck` does it from inside a program, with `bind`, and `ground/native-add.ck` with the code of the same
four operations. The reader
and the printer of the stored form are operations like any other, and they too are written in
form; this runs every ground program on them:

```bash
./ck run ground/check.ck form/nodes.ck form/read.ck form/print.ck
```

`ground/compiles-a-recipe.ck` loads an emitter written in form (`form/compile.aarch64.ck`), has it
write machine code for a recipe, and runs the recipe on that code. `ground/warms-itself.ck` does
it without being asked: a watcher counts the calls of a running recursion, has the hot recipe
compiled, binds the code and takes itself away, and the run ends on machine code.

The walker's step is replaced the same way. This marks every node the program evaluates:

```bash
./ck run ground/recursion.ck form/step.traced.ck
```

## The knowledge graph

What is known, decided and open is held as a graph of claims under [`graph/`](graph). Each claim
carries its source, its date and how it is known. Its checker is a program in Form, `tools/kg.ck`, run by `make kg`.

Form recipes can load `graph/load.ck` and call `graph.lookup` with a dotted
address or a reference carrying a locator. `graph.field` reads each value
of a field. `graph.references` keeps the order and locators of the links.
For example, this prints the claim behind a reference.

```sh
printf '%s' '5.1.2' | ./ck text graph/show.ck graph/load.ck
```

```bash
make -s kg DO=brief | less
```

`graph/0.kg` is the root: ten hubs, each a one-line summary of everything under it.

| Hub | Holds |
| --- | --- |
| 1 ground | the five axioms word for word, their theorems, what they force on a kernel |
| 2 sources | every file, repository, paper and page a kept claim cites, with dates |
| 3 references read | NUMS.Go, Form, BML and an earlier kernel, as far as the design refers to them |
| 4 prior art | what systems outside this one show, as far as the design refers to it |
| 5 design | the architecture, decision by decision; 5.13 and 5.14 are what is built |
| 6 open | questions, assumptions and limits: everything that can move |
| 7 path | the stages ahead |
| 8 graph | how this graph is written, checked and reviewed |
| 9 reviews | independent readings that confirm single claims; none at present |

A node is one block of `key: value` lines. Its address (`n`) is the handle other nodes cite.
`status` says how the claim is known: `given` (guidance we hold together, or an axiom), `observed`, `relayed`, `inferred`,
`assumed` or `open`.

| Command | Does |
| --- | --- |
| `make kg` | enforces the graph's rules and counts confirmed and unreviewed claims |
| `make kg DO='link N'` | prints where the sources of node N can be read |
| `make kg DO=release` | takes out every source, piece of evidence and review that nothing living refers to |

## Layout

| Path | Holds |
| --- | --- |
| `axioms/` | the five axioms, the only fixed thing |
| `bootstrap/` | the C bootstrap and the framebuffer's layout |
| `spec/` | the node encoding and its vectors, the core operations, the framebuffer, the lens, and objects |
| `lens/` | the lens as nodes: its reader, printer and matcher, its words, its rows, and two programs that run it on standard input |
| `ice/` | freeze and thaw as nodes |
| `region/` | the layout of the region's records as a node, and the programs that write the C header from it, show a region, ask a running program, and say where it spends its time |
| `objects/` | shapes, cells and references as nodes |
| `ground/` | programs that witness the floor; `check.ck` runs them against the outcomes in `expect.ck` |
| `form/` | operations written in form and as machine code, the reader and printer of the stored form, the emitter, and the watcher |
| `tools/` | the graph checker `kg.ck` and the observer `fb.ck`, both in Form |
| `graph/` | the claims |
