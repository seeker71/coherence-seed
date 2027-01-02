# The engine: blueprints, recipes and cells

This page fixes the design of what the seed stores and runs. It follows NUMS (`NUMS.Go`, read on
2026-11-26; graph hubs 3.1 and 3.2) and the five axioms. Of this page only what its last
section names is built; the rest is the design the work follows.

## What is stored, and what runs

- **Only nodes are stored.** A node is a category and ordered children, or a category and bytes
  (`spec/node-encoding.md`). Nothing else is in the repository beside the bootstrap.
- **Three roots.** A *blueprint* says what a thing is. A *recipe* says what is done. A *cell*
  holds a present value of a blueprint. Every node belongs to one of them.
- **At the altitude of languages.** The catalogue names what programs mean: a struct, a list, a
  template; an if, a loop, a write, a call, a new. A program in Go, BML or any other language
  becomes these nodes without loss, and is shown again in any of them.
- **Run as they stand.** The engine executes a recipe node on cells directly. There is no lower
  form that a recipe is first turned into.
- **Words are beside.** Names of blueprints, members, locals and functions, and the spelling of
  each catalogue entry in each language, are rows in tables keyed by node. They change no node.
- **Text is a view.** A lens writes a language's text from nodes. That text may be kept in a
  local cache; it is never stored here.
- **The runtime reads no words.** It loads nodes as their numbers and runs them by their ids:
  what a node is, is its blueprint's id, and what runs it is the binding of a recipe's id.
  Nothing is left to resolve, and no text is in it except what is shown to a person.
- **Two runtimes from one description.** The generic runtime runs the nodes as they stand; a
  compiler writes machine code for any recipe from the same nodes, for the CPU or the GPU, with
  or without tracking and tracing, boxed or unboxed, its stack and loops unrolled as the
  hardware wants. Either can stand in for the other while the system runs.

## Loading and calling a resolved image

`nums.image` is the entry at 16.2.4.1. Its first child initializes the bindings. Its second
child is a list that keeps the public recipes, blueprints and constants reachable. The packer
expands module imports once per image and freezes the resulting graph in dependency order;
a file that a statement of the initialization reads as data, such as a package handed to
`part.load`, is read when the image is packed, since the image runs where there are no files.
The packer follows initialization through `let` bindings, including module imports
in their bodies. Quoted data remains untouched.
The export list can carry arbitrary user data. Argument names and the lexicon live in the
authoring lens. The `nums.image` method `image.then(dependency, application)` in
`nums/images.ck` composes two manifests. Initialization runs in that order, and public
entries from both manifests keep their content IDs. The generic NUMS library with its float
definition, the compilers, a small conditional model and the example exports pack together with zero text leaves.

```sh
make
./ck text nums/pack.ck < ground/nums-image.ck > /tmp/nums.ice
./ck text ground/nums-requests.ck | ./seed-run /tmp/nums.ice | ./ck run ground/nums-replies.ck
```

`seed-run` loads the canonical binary records from the image. Its input and output are byte
streams. It initializes once. Each request consists of one unsigned byte giving the number
of arguments, a 32-byte target id, and one 32-byte id per argument. The direct port accepts
as many arguments as its count byte numbers, zero to 255; a list node carries a longer vector.
A request that cannot be read to its end is answered `short`. A bound operation
receives its arguments as values. A recipe is called. A closed executable expression runs.
Each reply has a one-byte outcome (0 nothing, 1 node, 2 fault), the 32-byte id of its value
or reason, a four-byte little-endian archive length and that many bytes of frozen graph.
The graph is the value's closure, found from the value itself, each part before what holds it, in
the order of the node's blueprint and children: the bytes depend on the content alone, not on where
its nodes lie, so a member of a substrate replies what a process alone does.
Further requests in the session can refer to returned ids, including a constructed cell with
mutable room storage. The returned graph preserves immutable structure. Resuming a live room
across processes also needs the state of its framebuffer.

Bootstrap status nodes belong to 16.2.3. The words `e.arity`, `e.range` and their peers
belong to the display lens. A numeric host call dispatches a bound capability by id. The
numeric observer submits and receives content ids. The `ck run` and `ck text` tools retain
their text-facing diagnostic convention.

## Execution and specialization

The generic evaluator defines the observable result, including the writes restored by a
failed choice. A machine implementation uses the same recipe id. A target specialization
also depends on the processor and instruction set, input layouts, calling convention and the
observations requested by the caller. A bare machine-code leaf is meaningful for the target
that produced it. The choice of boxed or unboxed values belongs to the calling convention.
Stack expansion and loop unrolling belong to a compilation decision for a particular shape
and target. A variant that omits observation points can run where those observations are
optional. The walker supplies the common, observable execution path.

A packed image carries the recipes and backend declarations. At startup, `host-target`
reports the calling convention of the running process. The runtime selects a `cpu.backend`
row by that numeric identity and invokes its setup recipe. The row provides a compiler for
declared NUMS functions and can supply a compiler for Form recipes. A compiler can decline
a body, and generated code can decline particular arguments. Frames evaluate either case.

| Process target | Native coverage |
| --- | --- |
| macOS AArch64 | The existing Form emitter and optimizing NUMS compiler, including calls, branches, typed integer operations, and floating point. |
| macOS and Linux x86-64, System V ABI | Up to six register inputs. NUMS supports typed integer and binary32/64 arithmetic, comparisons, casts, conditionals, local writes, loops, scalar calls and self calls. Form also supplies checked arithmetic, wrapping arithmetic and unsigned less-than. |

`nums/word-target.ck` holds the expression compiler as a NUMS component. The target supplies
argument encodings, instruction and result-kind rows, literal and return encodings, and the
entry convention. The compiler recursively combines fragments and keeps the required argument
count and result kind alongside the bytes. The separate checked Form word templates restore
the entry stack on overflow. A result that overflows gives `range`. A missing operand gives
`nothing-in`. The compiler carries operand use through both arms of a conditional. NUMS integer
addition wraps at its layout's width.

The seed and numeric port carry both ABI implementations. The x86-64 floor compiler consumes
the placed expressions used to build the walker and digest. Its assembler resolves labels and
relative displacements. Both Form targets recognize `eq`, `lt` and `ult` returned
directly or through an `if` that gives `yes` and `no` in either order. The x86-64
entry reads the caller's handle bits for argument slots and accepts literals and
quoted values on either side. It follows operand order even when a slot is repeated.
Equality compares like representations and answers false
for a number paired with a nonnumeric node. Ordering such a node faults with `kind`.
The NUMS procedure compiler uses the same assembler.
`x64.loop` places the test, body, continuation and exit for all three loop forms.
A counted loop continues through its post expression. A do loop enters the body first.

`nums/procedure-x86.ck` owns the register, extension and operator tables and builds
the native frame. Its layouts list starts with the result, followed by parameters and
locals. Each slot uses eight bytes. Calls evaluate arguments in order and save each
result before filling the argument registers. Wider internal calls leave all operands
on the stack. The callee copies them into slots below the frame pointer, and the
caller removes the saved operands and the two metadata words on return. The
external entry still takes up to six register arguments. For a call by ID the emitter
resolves the declaration in the current compiler era. The linker emits each distinct
direct callee once per procedure, sharing it across call sites and conditional arms.
An active declaration cannot be expanded again through a cycle of IDs.
An explicit `r.callee` reloads the region pointer saved below the slots and enters
through the stack-space check. `ground/profile-clock.ck` compares a call by content
ID with frames and runs the resulting floating-point code on both targets.

`nums/scalar-x86.ck` uses the same arithmetic for a single return and for an expression
inside a procedure. It loads the left operand in RAX and the right in R10. Floating
operations use XMM0 and XMM1. An unordered comparison selects the NaN payload before
arithmetic, giving a signalling operand priority. A procedure assembles each operation
with its own labels. It checks the returned status before using the result and unwinds
the native frame on a terminal reason.

For casts, `run.x64-unpack` separates the magnitude in RAX, its power of two in R8
and a sign mask in R9. `run.x64-scale` computes the shift to the target unit and
the exponent prefix. `run.x64-round` checks the discarded bits for exact conversion
and keeps the guard and sticky bits for nearest even. `run.x64-encode` applies the
range rule and restores the sign. This also works for binary16 without requiring
half-precision instructions.

Both Form and NUMS word-expression conditionals lower through the same branch component. The target describes
each forward jump by its opcode bytes and displacement width. The compiler measures the distance
from the end of that instruction, including the jump past the alternative when appropriate.
Only the selected arm executes.

To add a backend, assign its ABI a numeric node, list it in `fb.targets`, and select that
identity in the host port. Supply its setup and compilation recipes in a backend row in
`nums/run.ck`. A backend can reuse the word-expression compiler or provide its own lowering.
The OS port supplies executable memory and instruction-cache synchronization. Add the target
to the applicable ground witnesses as its capabilities run. Recipe IDs and image requests
stay portable.

`make check` sends the same recipe ID for `x + 2*y` before and after compilation and receives
42 both times. It also calls a generated NUMS function directly, and compiles the resident
word-subtraction instance by ID. A conditional recipe returns 2 and 42 for opposite orderings
both before and after compilation. A NUMS function with guarded returns also handles equality
and returns 0. A separate cold replay sent 39 requests to an image packed on AArch64.
The macOS x86-64 process and a dynamically linked musl build in an x86-64 Linux guest
returned identical bytes. The port resolves read, write and its allocator from the process
library. The replay included applying a template, executing its compiled procedure by ID,
linking a class from BML and invoking its specialized method.

### Folding integer constants on AArch64

The compiler and Lean declaration replay call the same `ks.nat-primitive`
in [the shared kernel](../nums/slots.ck). It takes a numeric operation
identity. Lean names are decoded by `ks.lean-natural` in the replay
package. The packed compiler needs no text for arithmetic or branch
labels. The compiler’s `jit.natural-rules`
table maps addition, subtraction, multiplication, division and remainder to
their natural number operations. Only plain, nonnegative integer literals
qualify. A negative difference, overflow, zero divisor or typed operand
keeps the ordinary lowering. This matters for division by zero, which
returns zero on naturals and signals a fault in NUMS word arithmetic.

Form can compile the NUMS compiler through `jit.compile`. Operator
lowering checks both operands before attempting a natural fold, so a
nonliteral can stay in native code without entering a failing fold.
Frame offsets and bit positions use wrapping word arithmetic. The shared
kernel computes the space left for a nonnegative addend by flipping its
low 63 bits. The sign check comes first. The general subtraction adapter
remains replaceable. `ground/nums-compiled.ck` compares the raw compiler
outcomes before and after installation in a separate layer.

The AArch64 compiler records the mapping it reads, including a missing
mapping, as a specialization input. Use `run.declare` with the
`jit.natural-of` key to turn a mapping off with `no` or restore the
operation in `jit.natural-rules`. An unknown key in this family or a
different operation faults before the declaration era changes. A change
can affect the native program without changing the semantic digest.

`make bench-nums` compiles one loop twice. It removes the division mapping
for the baseline and restores it for the optimized version. The loop sums
`i * (4096 / 8)` for indices starting at zero. The folded stride lets
the ordinary immediate selector replace the multiplication with a shift.
The benchmark checks both programs against the evaluator on small inputs
and checks every timed sum against the arithmetic series. It warms both
programs, alternates which runs first, and reports code bytes, median
nanoseconds and every pair of timings. Compilation is outside the timed
interval. Each timed invocation checks the active program. The benchmark
also checks that the old program is refused after the rule changes.

### Metal word maps

The macOS GPU maps two packed word vectors through a NUMS function or a stored Form
recipe. A NUMS entry can use zero, one or both inputs. Input and result kinds are
`int` or `b.bool`. Each lane returns one 64-bit word, with false and true encoded
as zero and one. A Form entry receives both integers and can ignore either.

`metal.words` in `nums/metal.ck` gives each operator its input and result kinds
and the text between operands. Single expressions can use the CPU's return-shape
recognition directly. `nums/metal-program.ck` uses the same rules for procedures
with mutable slots, short-circuit conditions, loops, break and continue, early
returns, calls to embedded functions and tail calls to self outside loops.
It evaluates arguments in order and saves every next argument before replacing
any parameter. The generated loop uses volatile temporaries to keep Metal from
turning word recurrences into arithmetic wider than 64 bits.

`nums/metal-form.ck` translates scalar Form operations, lets, guarded choices,
embedded calls and integer tail calls into that procedure representation. A let passes the value
and its status to the body. A failed guard takes the next arm. An operation that
uses a missing operand gives `e.nothing-in`. The builder reports the source ID,
source and failing part when it cannot lower a program. Host effects, dynamic
dispatch and general recursion remain outside this map.

For a recipe that calls named helpers, capture the bindings while they are in
scope. The resulting recipe contains its callees, so changing a helper changes
the map's identity. Both targets take the same captured recipe.

```
(call (read (file "nums/metal-close.ck"))
  (child (bound emit.disp) 1 binding)
  (tuple (bound emit.signed)))
```

`ground/metal-programs.ck` compares both targets with the original bindings.
Before capturing `lens.unmarked?`, the comparison checks the lens cache against
the marked rows over all bytes. It flips the last byte of a copy and requires
the same check to refuse it before the Metal compiler runs.
It compares the captured recipe with `lens.wordchar?` and runs `lens.hexval` over all bytes, `emit.jump-kind` and
`emit.disp` over Arm encoding rows, and `emit.fits` at displacement boundaries.

```sh
work=$(mktemp -d)
root=$PWD
make metal-image METAL_RECIPE=ground/metal-polynomial.ck \
  METAL_INPUTS=ground/metal-vectors.ck METAL_APPLICATION=ground/metal-application.ck \
  METAL_IMAGE="$work/image"
./ck text ground/metal-requests.ck | (cd "$work" && "$root/seed-run" image) | ./ck run ground/metal-replies.ck
```

The builder projects the declaration to temporary Metal source and invokes Apple's Metal compiler
and library linker. The image holds the compiled library, the numeric map entry
`(b.instance b.gpu declaration)` and the supplied operands. A request addresses that entry
and two operands by content ID. Each operand packs one 64-bit word per lane. The entry ID
depends on the declaration and stays the same across builds of its Metal library.
The optional `METAL_APPLICATION` supplies a `nums.image` manifest or a zero-argument
recipe that builds one during packing. In this example its
caller receives the map entry and two byte operands by ID. One search calls the map in
both operand orders and returns the direct, attached and batched results in a single reply.

The `metal-map64` ABI binds the output word buffer at index 0, the two input leaves where they
lie at indexes 1 and 2, and the unsigned 32-bit lane count at index 3. For `n` lanes the output
starts at word 0, and the host reserves a zeroed 32-bit status word at byte offset `8*n`. A batch that
uses a generated kernel with fallible operations must also provide that word and read it
after dispatch. The host reads the word and the output before the dispatch's guard ends
(`metal.attempt`): the guard puts back what was stored inside it, the cleared word with it. Bit zero records division by zero, bit one records arithmetic overflow
or a shift outside 0 through 63, and bit two records a missing operand. If lanes
fail, the whole map returns nothing. Both targets choose the first reason present
in the order `e.zero`, `e.range`, `e.nothing-in`.
The device must advertise Apple GPU family 3 or Metal family 3 for 64-bit
integer arithmetic. [Metal feature tables](https://developer.apple.com/metal/Metal-Feature-Set-Tables.pdf)

The bootstrap recognizes the process CPU. Form binds the Metal target, opens the host
functions and selectors during image startup, and owns the encoder, buffers and pipeline.
The same image runs on macOS arm64 and x86-64 under Rosetta. The two 24-byte grid sizes
pass indirectly on arm64 and by value on the System V stack on x86-64. Entry 98 retains
its ordinary open-choice behavior. The driver runs its prepared calls, finishes the encoder,
waits for completion and returns immutable bytes. One process-owned word per resource
holds its live handle until the driver releases it. Backtracking leaves these words
available to the cleanup recipe, including the encoder when a buffer binding faults.

For a replaceable map, load `nums/run.ck` before `host/metal-all.ck` and open the device
with `(step (held after))`. Register the map before linking consumers. The same entry then
keeps its identity while the caller switches targets.

```text
(metal.adapt entry (run.word-map declaration))
(fast entry library)
(metal.compare key entry left right)
(metal.select entry b.cpu)
(metal.select entry b.gpu)
```

`run.word-map` applies the CPU compiler to the scalar declaration. A supplied reference
recipe can also take the two byte vectors directly. Installing a CPU leaf with `fast` on
this binding requires that same packed-vector interface. It replaces only the CPU alternative.
`metal.selected` reports the selected alternative, or `no` before selection. Attaching a
library to an ordinary binding leaves earlier lexical callers on their original binding.

`metal.compare` measures the two installed bodies on the same operands without changing
the selection. `nums.same-content` compares their answer IDs. A dispatch failure or
reference fallback during sampling leaves the previous pair at `key` intact.
The [event records](framebuffer.md#where-a-run-spends-its-time) retain the reason.
`make check-image` compares the operator rows with frames on both macOS ABIs and
checks repeated swaps, a deliberate mismatch and recovery after invalid inputs.

For a word entry with both variants installed, call
`(call (read (file "host/metal-choose.ck")) entry left right)` to measure
and select. Each call uses one checked pair and updates the estimates.
Replacing either body starts fresh measurements. A mismatch raises a
Metal event and preserves the selection.

With the Metal host open, `run.word-map` uses `host/word-map.ck` to wrap a compiled
NUMS function in a loop over both input buffers. The loop calls the same scalar
code once per lane, normalizes Boolean inputs, and combines terminal reasons.
`nums/map-arm.ck` and `nums/map-x86.ck` emit the two native calling conventions.
The cache key includes the actual scalar code and parameter kinds. A changed
function therefore gets the loop for its new code. The frame reference and
stored Form recipes use the lane-by-lane adapter.

For repeated dispatches of a compiled word kernel, keep the library, queue and
pipeline alive with the model owner. The input and output buffer is per call.
Mount before selecting the GPU and retire the token when the caller finishes.

```
(let token (call (read (file "host/metal-word-mount.ck")) kernel)
  result (outcome (call work))
  released (metal.retire token)
  result)
```

Only the matching mounted library on the same device lends its resources.
Other kernels and calls after retirement use the ordinary dispatch path.

#### Measuring CPU and Metal

```sh
make -s bench-metal
make -s bench-metal METAL_CASE=recurrence METAL_LANES='4096 65536 1048576'
make -s bench-metal METAL_CASE=lens
make -s bench-metal METAL_CASE=emit.disp
make -s bench-metal METAL_CASE=expressions
```

The default is `ground/metal-polynomial.ck`. Supply a stored map with
`METAL_RECIPE`, select a case from `ground/metal-programs.ck` with `METAL_CASE`,
set `METAL_RESIDENT=no` for a fresh word-map dispatch, or change `METAL_ROUNDS`.
The lens and Arm cases repeat their reference inputs. Other maps repeat pairs
of integers from 0 through 31, with the second column seven positions ahead.
The expression case compares parsing and x86-64 emission for the same texts.

`ground/metal-measure.ck` alternates target order, checks every result and
reports unexpected fallback or dispatch events. The CSV keeps trial zero so
first use can be read separately. Wall times bracket the selected call, excluding
input construction, offline compilation and the mount. Host counters include a
sampling interval. The probe columns give an empty measurement for comparison.
RSS and peak physical footprint are process readings in bytes, shared by both
targets. A separate replay records Metal allocation during buffer creation and
the command's GPU timestamps. Unavailable command timing is −1. For a word
map, divide 24 times the lane count by elapsed nanoseconds for effective GB/s.
That counts the two inputs and the output once. Hardware traffic can differ.

#### Resident word chains

Give `nums/metal-source.ck` an ordered list of word maps to compile one Metal
library. The first map gets both input words. Each later map gets the previous
result and the original right word at the same index. A Boolean crosses the
boundary as zero or one. The kernel name includes the content ID of the list.

Load `nums/run.ck`, load the `nums/metal.ck` package with `part.load`, and open
the Metal host as in `ground/metal-measure.ck`. For three maps, the following
places the first on CPU and the next two on the GPU.

```
(let
  owner (call (read (file "host/metal-chain.ck")) library declarations left right)
  token (child owner 0 list)
  prepare (child owner 1 list)
  result (recover
           (let plan (call prepare (tuple b.cpu b.gpu b.gpu) "fused")
             (call (child plan 1 list) yes))
           {why | (seq (metal.retire token) (fault why))})
  retired (metal.retire token)
  result)
```

Prepare several placements on one mount and switch between them. The first
part of each plan lists the processor and half-open recipe range for each
submission or CPU call. The second part runs it. Pass yes for a byte leaf or
no for the final buffer index. Call the third part of the owner with
two new byte leaves of the same lengths to replace both inputs. Each prepared
call checks its owner before using the buffers. Retire the token when done.

The two inputs are never copied: each GPU submission gives them as the frame's
inputs, so they are bound where their leaves lie, and a CPU stage reads them at
the leaves' addresses; replacing them binds the new leaves at the next call.
The two alternating result buffers and stage status words use shared Metal
storage. Native loops and Form word access use the CPU address of each binding. A GPU submission completes before CPU access. The three
schedules keep the same placement and differ in how GPU work is grouped.

- `separate` submits each GPU stage on its own.
- `batch` groups adjacent GPU stages with buffer barriers.
- `fused` keeps the intermediate word inside one kernel for each compatible
  range. `nums/metal-chain-plan.ck` checks the scalar laws from
  `nums/instructions.ck` and the structure of local operations. CPU placements
  and unclassified operations end a fused range. Order and error checks stay
  in place. A chain event identifies the ordered list and failing stage.

#### Automatic placement and grouping

Use `(call prepare "auto" "auto")` on the same owner. The first part of
the returned plan shows the predicted spans. Keep calling the second part
to follow changes. Call the third part with the readback flag to see the
current targets, spans, measurements, prediction, grouping, whether a
checkpoint was restored and how many calls have accrued since the last
accepted comparison. Call the fourth part with a target
list and the flag to race that placement against CPU and update the plan.
Use `"fused"`, `"batch"` or `"separate"` as the second argument of
`prepare` to fix the grouping. Explicit target lists keep their placement.

`nums/metal-placement.ck` estimates stage costs from lane count, execution
kind, loop bounds, size, depth, branches, calls and searches. It analyzes
the chain once, reuses those features across lane counts and works
backwards for each grouping, pricing submissions,
shared buffer accesses and compatible fusion spans. Related abstract terms
can suggest a first trial. Measurements belong to the exact chain, library,
device registry ID, CPU target, runtime era, lane count, grouping policy
and readback choice.

A CPU prediction delays the first comparison until the fourth call.
Other predictions race on first use. Calibration runs the CPU reference
once. It times a second GPU call when GPU work looks competitive or the
CPU time reaches a quarter of the estimated dispatch cost. Adjacent GPU
stages can then try the other grouping against the same reference.
When one fused span covers the whole GPU chain, the first comparison
defers the batch alternative to a later probe. Fusion boundaries keep
both groupings in the initial comparison. Each
candidate must match the CPU answer. After execution, `host/metal-content.ck`
computes the canonical byte leaf ID with SHA-256 over the prefix and the
result bytes. Resident results stay in shared storage during verification.

`nums/metal-learn.ck` tracks smoothed elapsed time, sample count, absolute
deviation and the latest timing for each schedule. `nums/metal-confidence.ck`
compares both recent and smoothed costs. A challenger needs a smoothed
gain above ten percent and a second win in the same direction. A twofold
advantage on both measures can switch on the first comparison.

The seventh part of the measurements contains the confidence reason,
retry target, leader, runner-up, agreement streak, retry count, gap and
combined deviation. Confidence is a scheduling heuristic. Close results,
reversals and variation as large as the gap bring the next comparison
forward. When a material lead over CPU needs confirmation, the first
retry comes four calls after the accepted pair, even after a reversal. If CPU came second,
the retry can omit the slower GPU grouping. Repeated ties and expensive
probes lengthen the interval. A retry compares the contender with the
current schedule on the same inputs.
Regular probes alternate order and also explore mixed placements.
An error, fallback or mismatch leaves the measured costs unchanged.
A mismatch blocks the affected placement and invalidates its checkpoint.

`host/metal-cache.ck` saves decisions in
`~/Library/Caches/coherence-seed/metal`. Set `CK_METAL_CACHE` to a private
directory to isolate a run, or set it empty to disable disk reuse.
Checkpoints hold numeric features, timings, choices, content IDs and
progress toward the next comparison. Accepted comparisons reset progress
and save immediately. Successful ordinary calls advance it in memory.
`metal.retire` saves changed counters for each placement and readback
choice, including calls before the first comparison. Saving progress
preserves the age of the evidence. An interrupted process loses calls
since its last checkpoint.
Buffers, executable plans and device addresses stay in the process.
A fresh mount rebuilds the selected plan. The reader checks the key and
content digest and ignores records older than a day. A damaged record
or failed write raises a Metal cache event. Writers replace a complete
file atomically. The last writer for a key wins.

```sh
make -s bench-metal-chain METAL_LANES='128 4096 1048576' METAL_ROUNDS=8
make -s bench-metal-chain METAL_CASE=recurrence
make -s bench-metal-chain METAL_CASE=lens
```

The benchmark appends two maps to the chosen recipe. It compares packed CPU
results, resident placements, and a fused call including both input
uploads and readback from the shared room. A placement such as `gcg` means GPU, CPU, GPU. Wall time for a resident
call stops before reading the answer for verification. A replay sums GPU
command times and counts payload bytes passed through the Metal host copy
operation. It checks both the zero-copy schedules and the full round trip.
The `auto` rows report the prediction, chosen targets, grouping, number
of measured candidates and whether a checkpoint was restored.
`tuning_ns` repeats the one-time preparation and calibration cost for
each size. `calibration_ns` isolates the forced comparison on a cache
miss and is zero on a hit. `confidence`, `gap_ns`, `deviation_ns`,
`streak` and `interval` describe the current decision. `comparisons` counts
accepted races. A row with `recheck` set to one includes the cost of a new
comparison in `wall_ns`. `restored_calls` gives the starting count and
`elapsed_calls` the count after that call. `retire_ns` includes saving
progress and releasing the mount, counted once per size. The instrumented
replay follows the selected placement and grouping. `pressure_level` records
the host reading just before the timed call. A failed sample includes
the declaration ID, lane count, measurement phase, reason, pressure history
and available event and fallback records.
Run the same command twice with a fresh `CK_METAL_CACHE` directory to
compare first use with a restart.
The expression compiler has its own text and tree buffers and uses
`bench-metal METAL_CASE=expressions`.

#### Parsing and compiling expressions on Metal

On a Mac with Metal and its command-line compiler, give one expression per line.

```sh
printf '%s\n' '(20 + (2 * 11))' '(4 / 2)' '(4 ** 2)' '(-9 >= -7)' | make -s metal-expressions
```

Each success prints the NUMS tree and a zero-argument x86-64 System V code leaf.
The command displays the code without executing it. The input language is the
word projection in `nums/go.ck`, with signed decimal integers, parentheses
and the exact spaces in the operator rows. Arithmetic, bit operations and shifts
produce words. A comparison can produce the final Boolean result. Constructor expressions, full Go
programs, BML and general Form recipes are outside this path.

`nums/metal-expressions.ck` takes a compiled Metal library and a list of texts.
Form supplies the projection delimiters and the instruction fragments from
`word.x64`. The first kernel in `host/metal-expression-source.ck` parses each
source into a postfix tree. The second reads that tree on the device and emits
the native code. Form unpacks both results after the batch completes. Each
lane has room for the longest line, so group similarly sized sources together.

A rejected line returns its reason, phase, byte offset and source. Its event
and tally use the source ID. The double asterisk leaves a lens event at byte 2
and the comparison still compiles. `make check-image` compares trees with
`nums.read-expr` and code bytes with `word.declared`. On x86-64 it executes the
matching bytes and compares with frames. On arm64 the execution comparison
uses the CPU JIT for the same declaration.

#### Named Metal batches

`host/metal-batch.ck` runs functions from a compiled Metal library. A request addresses
`metal.submit` and two immutable arguments by content ID. The first is a `metal.batch`
with library bytes, an ordered list of stages and a concurrency flag. The second is a list
of nonempty byte buffers or a `metal.resources` record. A plain list returns each complete
buffer in order. A resource record names the allocations and the readbacks separately.
Stages in the submission share the allocations and one pipeline per distinct entry.

| Form | Fields in order |
| --- | --- |
| `metal.resources` | Ordered allocation list, ordered readback list |
| `metal.file-region` | UTF-8 path bytes, file offset, logical length |
| `metal.weight` | A file region that kernels read as immutable model weights |
| `metal.scratch` | Length in bytes of a zero-initialized buffer in shared storage |
| `metal.readback` | Allocation index, byte offset, length of the requested reply |
| `metal.stage` | Entry-name bytes or a `metal.specialization`, ordered buffer views or inline arguments, trailing unsigned 32-bit constants, grid |
| `metal.specialization` | UTF-8 function name and an ordered list of `metal.constant-value` nodes |
| `metal.constant-value` | Metal function constant index, Metal scalar data type and its native payload bytes |
| `launch.view` | Zero-based input buffer index, byte offset |
| `launch.inline` | An immutable byte leaf of 1–4,096 bytes. A recorded turn copies it once, when its plan is recorded, into a buffer the plan's call list owns, and binds that buffer; a turn encoded directly has Metal copy it into the slot |
| `launch.grid` | `launch.threads` or `launch.groups`, extent, threads per group, dynamic threadgroup bytes at index zero, buffer barrier before dispatch |
| `launch.dimensions` | Positive X, Y and Z sizes for the extent or the threadgroup |

A scalar extent runs along X. An explicit threadgroup shape must fit the pipeline's
thread limit as a whole. Both launch modes pass all six dimensions to Metal.
The word-map lens uses the X-fastest linear index over the dispatched grid.

A model image can take a `metal.projection-plan` with operations, a kernel catalogue and
a concurrency flag. A projection identifies the GGML type from the tensor directory,
columns, rows and the allocation containing exactly that packed matrix. Its other two
views address Float32 activations and results. `metal.resolve-plan` binds the matching
entry, row geometry and buffer views once when the image is built. Ordinary Metal stages
keep their place in the same sequence. A resident model can use the resolved batch by ID.

A `metal.binary-map` declares an entry, two input views, an output view, columns,
rows, thread cap and barrier. Its kernel takes three contiguous Float32 buffers
and a UInt32 element count. Image construction binds all rows in one dispatch.
Each participating range must fit its allocation. An input may coincide with the
output or occupy disjoint bytes. This layout serves both in-place residual addition
and SwiGLU with a separate destination.

`nums/projection.ck` supplies `metal.gguf-simd32` for libraries with the 32-lane Q8_0,
Q4_K and Q6_K matrix-vector entries. These read 34 bytes per 32 values, 144 per 256 and
210 per 256 respectively. Each evaluates the dot product on the mapped blocks. Q8_0 assigns two output rows to a
128-thread group and uses 64-bit byte offsets. The Q8_0 entry in `nums/matvec-source.ck`
reads signed coefficients and a binary16 scale directly from each block. Two 32-lane
groups reduce alternating blocks of a row and share their partial sums within
the threadgroup. Q4_K and Q6_K assign one SIMD group
to each output row and use 32-bit offsets within the matrix. The
matrix extent must match its file region and each vector must fit its view. An unlisted
format answers `e.kind`. A different library can supply its own matching rows. The
compiled library is an input to `make metal-image` through `METAL_LIBRARY`.

A specialization binds its constants when Metal creates the pipeline. For example,
`(metal.constant-value 1700 53 [bytes 00])` sets the boolean at index 1700 to false.
The mounted library caches the pipeline by the content ID of the complete specialization.
A command encoder keeps its selected entry and threadgroup limit across consecutive
dispatches. A new encoder starts with an empty selection.

On the M4 Max, Seed ran llama.cpp's Q4_K and Q6_K SIMD-group matrix kernels and
its weighted RMS normalization directly from the upstream Metal library by numeric
ID. The matrix kernels take their original GGUF blocks and the normalization kernel
takes one row per stream. The library can be built from the pinned
[matrix kernel](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/kernels/mul_mv_mma.metal)
and [normalization kernel](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/kernels/norm.metal).

A `metal.mma-product` pairs a compact projection panel with a residual view (or
`no`) and the pipeline's thread limit. It reads Q4_K or Q6_K blocks directly
from the declared weight file region and supports one through sixteen Float32
input rows. The panel dimensions determine the number of SIMD groups, the
eight-row weight and activation tiles, the reduction scratch and the grid.
The residual can be the destination itself. A partial overlap with that output
would overwrite another lane's input and faults during plan resolution.

On the 40-core M4 Max, compiling the upstream matrix source with Metal 4.0 and
`-O2` produced the same GPU instruction bytes as llama.cpp's runtime compiler
for all 197 matrix dispatches in the eight-stream Llama 3.2 3B comparison.
For that comparison the model graph supplied residuals at the same 55 sites
as llama.cpp. The caller can also supply the final attention residual directly.

A `metal.projection-panel` pairs a projection with a stream count. Its input is
a compact Float32 array indexed by stream and column. Its output is a disjoint
writable array indexed by stream and row. Each view can start at a byte offset.
With `metal.gguf-batched` as the plan catalogue, the image builder chooses an entry
for the stored GGML type and the panel width. A fixed-width kernel can handle a
prefix and the remaining streams can use another entry. A scalar-only catalogue
runs the same panel using individual views. Dependent work sees the barrier before
the first dispatch. A single stream can use the ordinary projection directly. On the
M4 Max Llama replay that path was faster than a width-one QMV panel.

For Q6_K, one 256-thread group processes an output row using vLLM Metal's raw-block
QMV kernel. Each lane unpacks a group of weights once and contributes to every active
stream before reduction. Q4_K uses the same flow with the affine dot product and the
index and bit expressions in `nums/packed-gguf.ck`. The image builder supports
specializations for one through eight streams. The catalogue also describes the Q4_K
32-row matrix tile for wider panels and the Q8_0 eight-row, eight-stream tile.
One dispatch receives the weight, input and output views followed by the row count,
column count, stream count and output row stride.

The Metal lens reads the prologue, epilogue, Q6_K body and common affine dot from
the vLLM Metal source used for the comparison. To build the Q4_K and Q6_K
specializations from that checkout, run the following commands from Seed.

```sh
./ck text nums/qmv-source.ck < "$VLLM_METAL/vllm_metal/gguf/raw_block.py" > "$TMPDIR/qmv.metal"
xcrun -sdk macosx metal -std=metal3.1 -O3 -c "$TMPDIR/qmv.metal" -o "$TMPDIR/qmv.air"
```

Link the AIR object with the scalar and tiled entries used by the model and supply
the resulting library through `METAL_LIBRARY`. The imported source was verified at
[vLLM Metal commit 7119049](https://github.com/vllm-project/vllm-metal/blob/71190490ba5fce4cfbc450f579e3a6e46f39cb96/vllm_metal/gguf/raw_block.py).
The BMF literal matcher reads the named triple-quoted fragments at build time.

Views bind in order, followed by the constants. A thread grid accepts a width of zero to
choose one that fits the pipeline and extent. A group grid takes an explicit width within
the pipeline limit. A concurrent batch can place a buffer barrier before a dependent stage.
The GPU works in the region's own pages and reads a leaf where it lies. The device sees memory
through spans, shared Metal buffers made without a copy (`metal.view-of`,
`newBufferWithBytesNoCopy`). Each covers what is bound and grows as needed: the first is 16 MiB, or the
next power of two that is twice what is bound there; one made beside a kept span is twice as long as
that one; none is longer than the rooms area (`metal.span-fitting`, `metal.span-near`). The device holds
every page of a span, wired while it works and kept with the region after, so a span as long as the
rooms area holds 4 GiB of zero pages whatever the run uses. A span starts at the first page of
the mapped region that holds it or every half of its length after, so a room or a leaf no
longer than half a span lies whole in one and is bound by its offset there. The region grows by
mapping more pages, so a room can lie across two mapped regions: a span reaches over the mapped
regions that follow one another from its start (`metal.reach`). It is made the first time
something in it is bound and kept in one list (`metal.span`): a later binding takes any kept span
made over the memory object under its address that holds its bytes within half a span of its
start (`metal.view-in`), whatever mapped region the host now says starts where; when bytes reach past every kept span a longer
one is made and the shorter kept beside it, since a mounted station may be bound through it. Each leaf starts at a 4-byte
boundary, the offset the device keeps when it binds a buffer (it rounds a smaller step down), so
both operands of a word map and the bytes allocations of a station are bound in place, and
nothing is copied into a room for the GPU to read. A leaf bound where it lies is never written: when
the device makes an entry's pipeline with its bindings it reports which buffers the kernel
writes (`metal.written-by`), and a stage that binds a bytes allocation at one of them faults
before anything is encoded (`metal.leaf-check`). A span sees the pages it was made over: when
the region is mapped again, as publishing a run by its process id does, it would read and write
pages the region no longer holds. Each use therefore asks the host for the mapped region at the
address and the memory object under it (`metal.region-of`, `mach_vm_region_recurse`); as GPU work
opens its pool it releases every kept span whose start no longer lies on the object it was made over
(`metal.views-held`), so the spans of an earlier mapping are not kept beside those of the new one,
and GPU work bound through an old span takes new views and runs again (`metal.healed`).
`ground/matvec-pair.ck` publishes its own region between turns and holds the device's allocated
bytes level across the turns before it and no higher after it, and holds the device's allocated bytes
of its small turns and of a room longer than the first span to a few times that room. A weight file that fits one buffer is mapped whole the first time a
turn binds it and kept for the turns after (`metal.weight-mapped`), its pages counted with the
spans: a turn that mapped its window and gave it back left the release to Metal, which under load
came after the turn had answered and was read as growth. A station takes one room for
its scratch allocations, each at an aligned place in it. A frame's input is bound where its leaf
lies, for the stages before any that writes its place (`metal.led-place`), and copied into its
scratch view only when that cannot be (`(held metal.input-copied)` names each). A readback is read where the device wrote it; only a mapped file, which lies outside the
region, is copied into a room first. The driver measures the page-rounded allocations against
the GPU's working set and each buffer against its single-allocation limit. Metal counts every
span as allocated; the driver takes the spans out of that count (`metal.spans`), since their
pages are the region's own. Memory pressure has no say: a room is taken as any growth of the
region is, through the process's allowance. The framebuffer rehearses the largest requested
readback.

A plain file region gets its own private mapping. A `metal.weight` uses a shared,
read-only mapping. When every file region in a model holds immutable weights,
`metal.shared-weights(model)` returns the corresponding model declaration. Use individual
`metal.weight` declarations for a model that also needs private file regions.

At mount, the station groups consecutive weights from the same file while their page
ranges overlap or touch and the combined buffer fits the device's `maxBufferLength`.
Each tensor keeps its numeric slot, byte offset within the buffer, and logical length.
The memory budget counts each physical mapping once. Kernels and readbacks use the
original tensor slots, including when several tensors share a page. The Metal buffer
owns the mapping until release. Callers keep the backing file stable for that lifetime.
The llama.cpp loader likewise maps weights read-only and exposes file pages directly
to Metal. [llama.cpp file mapping](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/src/llama-mmap.cpp#L446) · [Metal buffer allocation](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/ggml-metal-device.m#L2064)

Build an image from an existing library with a numeric batch declaration and buffer list.
The builder fills the declaration's library field from the supplied file and exports
`metal.submit`, the completed batch and the buffers.

```sh
make metal-image METAL_RECIPE=batch.ck METAL_INPUTS=buffers.ck \
  METAL_LIBRARY=program.metallib METAL_IMAGE=/tmp/batch.image
```

The maintained image runs the word map directly, through a registered fast recipe, and
as two dependent batch stages. The second stage reads the first stage's output through an
offset view. Its reply is compared with two applications of the NUMS frame evaluator.
The same batch interface has run the previous kernel's float, Q8, Q4_K and Q6_K fills and
two Llama reductions, including dynamic threadgroup memory. Thirteen Q8 matrix-product
implementations and the recurrent delta update also matched CPU references on both ABIs.
An external library emitted by the previous kernel ran two positions of the local
28-layer Llama 3.2 3B Q4_K_M file. The two greedy IDs agreed with its resident decoder.
A Qwen 3.8 Q8 weight projection returned the expected bytes for four independent inputs.

For a resident model, `metal.mount` takes a `metal.model` containing a library and its
allocation descriptors. It returns the content ID of that declaration. Within a worker,
mounting the same declaration again returns the same ID and keeps the existing state.
The caller keeps the mapped weight file stable for the lifetime of the model.
`metal.advance` takes that ID, a batch (or an input frame wrapping it), and the desired
readbacks. At mount, each allocation gets a numeric binding with its Metal buffer
handle, logical length and starting byte offset. A scratch binding also keeps its CPU
address until the station releases the buffer. Both stage views and readbacks
resolve ranges through that binding. Turns reuse the device, library, pipeline
cache, buffers and queue. On first use, Form resolves the batch into a list of Metal calls under its content ID.
Subsequent frames replay that list on a fresh encoder. The station owns the cache,
so eviction or a fresh mount can prepare the list again. A `metal.input-frame`
pairs the batch with inputs to declared scratch views. This lets one plan
serve changing rotary positions, KV slots, masks and initial token IDs. An input
that fills a scratch allocation from its start, where no kernel of the batch binds
that allocation for writing (`metal.written-places`, from the pipelines' bindings), is
bound where its leaf lies: the turn's station binds the allocation to the leaf, the
recorded calls that bind it are pointed there before the replay (`metal.bind-calls`),
and a readback of it reads the leaf. It stays bound on later turns until another input
takes its place; `metal.inputs-bound` holds each with its binding. A batch whose kernel
would write a place bound so, or an input copied into one, faults `metal.leaf-written`
before anything is encoded. What a kernel writes is what its pipeline's bindings report,
except where the report cannot know: Metal reports a `device const void *` argument,
like every untyped pointer, as read and written, and a row of `metal.declared-accesses`
names such an argument that the kernel's source only reads (`metal.declared`, asked only
where the binding's data type is none). An input whose allocation a later stage writes
is bound for the stages before its first writer when every view that writer has of the
allocation is declared written without being read (`metal.led-place`); the writer and
what follows use the allocation itself, so a turn without that input reads what the
writer left there. Each turn points the calls of those earlier stages at the leaf, or
back at scratch when no input is given, and `metal.inputs-led` holds each such place with
its binding. The recorded bundle shares one call among stages whose call is the same; a
reader call shared with its writer is first given its own (`metal.reader-call`), or the
writer would write the leaf. An input that fills part of an allocation, or one a kernel
writes without such a writer, is copied into scratch, and `metal.input-copied` names each
view a turn copied into since mount, with its bytes summed, until retire. `metal.retire`
releases the worker's ownership and makes the ID available for a fresh mount.

During recording, `metal.invocation-book` indexes each encoder action by the
content ID of its recipe closed over the actual arguments. On first use it
records the sequence of native invocations emitted by that action. The next
occurrence appends the same sequence to the batch in order. Inline bytes, word
values and grid dimensions enter the key before they pass through native scratch
storage. The index belongs to one recording. The finished batch owns the
invocations and copied argument data it needs for replay. Recording a new invocation
replaces any buffer metadata at its address, including when the new selector has
no buffer arguments. Each new plan replaces its original and most recent binding
lists together. A cache hit can reuse the latest list for the same input slots.

A worker can call `metal.schedule-batch(batch, boundary)` by ID. A positive boundary
counts the stages in the first submission and must leave at least one stage in the
second. Zero restores single-buffer execution. The choice belongs to that exact
batch in the worker and takes effect on its next resident turn.

The station prepares both call lists before submitting either. Each encoder starts
with its own pipeline and argument bindings. Both command buffers use the station's
queue, so the GPU can execute the prefix while Form replays the suffix onto the
second encoder. Readback follows completion of both buffers. [Metal command ordering](https://developer.apple.com/library/archive/documentation/Miscellaneous/Conceptual/MetalProgrammingGuide/Cmd-Submiss/Cmd-Submiss.html)

For Metal maps, batches and resident advances, Form installs a completion
handler before submitting the final command. The handler owns a reference
to a one-shot dispatch event. Form waits on that event until the monotonic
deadline in `metal.until`, defaulting to the interval in `metal.wait-limit`.
The Darwin bridge `ck_completion` creates the event and copies the unary
callback that signals it. The callback uses no Form rooms or walker state.
An expired wait records `metal.late` and skips readback. The automatic matrix
selector can then retry on the CPU. The device can finish submitted work
after the caller returns. Command buffers retain their resources to completion.
The earlier of the caller deadline and the local limit bounds the device and pipeline waits.
Form checks again before dispatching setup and before committing each command, including
the first part of a split submission. Work already handed to the host can finish later.

The station keeps the layout of its most recent readback list. When the list changes,
Form validates each selection against the allocation, then groups consecutive selections
of the same buffer whose combined span fits within one logical VM page. A selection
already covered by a window can reuse it even when that window spans pages. If the
temporary room can hold only the largest individual selection, the turn reads each
selection separately. After the GPU finishes, the worker reads the fresh bytes where the
device wrote them and returns one node per selection in caller order, including overlapping and repeated selections.

Each resident turn runs at a committed boundary, on the station it already holds: it writes
its inputs into the station's room and takes no new memory, so the pressure level does not
enter. A fault inside submission releases the station, so a later mount
starts with fresh mutable state. Two interleaved Llama contexts used the same mapped
weights and returned the previous decoder's token IDs on both macOS process ABIs.

### Independent local decode streams

`host/streams.ck` serves independent clients on one mounted Metal model. The owner
supplies one connected Darwin Unix datagram socket per physical lane of the decode
plan. Each client controls its own prompt, generation pace and context resets.
The worker polls the sockets together and advances all ready token requests in
one resident batch. It sleeps in the host poll when every client is idle. A
paused sequence keeps its KV history while other sequences advance or start.
The Metal plan still dispatches its declared panel width.

With the resident Metal bindings loaded, step `host/stream-image.ck` while building the
image and compose the returned service with the application using `image.then`. The
builder compiles the stream word operations once. On startup, the service attaches each
compiled entry when the host ABI, framebuffer version and bound recipe match the build.
What a compiled entry's checks hold of where it runs (its callees' entries and recipes, the
bindings it sees) is written again in the process that starts the image (`emit.relink`; the
service's start steps the emitter's rows for it), so the code the image carries answers by code
there. The check written again leaves out the process id that other code compares, since a start
saved from that process keeps the same nodes and bindings, and its code answers in every process
that enters it. The image carries the portable recipes and can serve without loading the compiler.
For an interpreted session, step `host/streams-all.ck` after the Metal bindings.

Construct `stream.decode-model` with the model ID,
batch, flash layout, decode input views, one disjoint four-byte feedback
readback per lane, and vocabulary size. Each readback addresses the token used by
that lane's next embedding gather. The model owner mounts once, calls
`stream.start(decoder, descriptors)`, then invokes `stream.run` by ID. It
returns after the clients finish. An event loop can instead call
`stream.step(timeoutMilliseconds)` for one poll and batch, followed by
`stream.stop` when done. A step returns the number of lanes advanced, zero for
control or timeout, and minus one after the last lane closes. The owner keeps
the model mounted and the descriptors open through service, then retires the
model and closes its descriptors.

Each request contains two little-endian unsigned 32-bit words. Ordinary replies
use the same layout. The worker reads the pair from its socket buffer as one integer.
A lane holds its own reply until the socket accepts it, so other lanes can reuse
the buffer. Clients with recipe tokens enabled receive up to 48 bytes. One request permits one token
step, so a client can pause simply by waiting before its next request.

| Request word | Second word | Effect on the lane |
| --- | --- | --- |
| 0 | Token ID | Start a new context at position zero |
| 1 | Token ID | Append a prompt token at the next position |
| 2 | Ignored | Accept the previous prediction and advance one position |
| 3 | Ignored | Finish using this channel |

Reply status 0 carries the predicted token. Status 1 rejects the datagram and
preserves the cursor. Status 2 acknowledges closure. Status 3 reports a terminal
model fault to the clients and the owner receives the original numeric reason.
A full reply queue holds its datagram until writable while other channels run.
A connected channel can start another request with operation 0 after any token.

Eight client processes exercised nine requests on one Llama 3.2 3B Q4_K_M
worker, including staggered arrivals, pause and resume, and reuse of a lane.
All 106 prompt and generation positions matched llama.cpp at the same batch
width on both supported macOS process architectures. The maintained Metal image
comparison drives two socket pairs through the same service and checks the
ordinary predictions against an identity batch. A mapped prediction constructs
a Metal input frame, runs a compiled NUMS polynomial, feeds back the result and
returns its content ID while the other socket continues.

The word instance of subtraction is shared by signed and unsigned integer layouts. The layout
recipe reads the operands and packs the result at its own width. The word recipe works on the
64 bits in between. On the M4 Max the same call by instance id took 18 walker steps, then 5
with the 252-byte code leaf attached. Both returned the id of the maximum signed word for the
minimum signed word minus one.

The generic runtime shares one word instance across unsigned `<`, `>`, `<=` and `>=`.
Operand order and Boolean negation express the four relations. In the resolved image,
`r.gt` places 2⁶³ above 2⁶³ − 1 through that instance. Calling the instance by its own id
on the M4 Max took 21 walker steps, then 5 after Seed attached its 296-byte AArch64 body.

#### Llama decode by operation

For Llama 3.2 3B Q4_K_M, an eight-stream decode produced the following ggml graph.
The graph callback recorded tensor operations. The separate Metal encoder trace
showed fusion, which can absorb several graph operations into one encoder call.

| ggml operation | Calls per turn | Seed execution in the measured image |
| --- | ---: | --- |
| `GET_ROWS` | 4 | One packed Q6_K row gather reads eight GPU-selected token IDs. The ggml trace also contains a mixed-input lookup and two final output-row gathers. Seed returns dense rows for this batch. |
| `DUP` | 1 | ggml builds a mixed embedding buffer. The Seed replay takes token IDs directly. |
| `RMS_NORM`, `MUL` | 57 each | The two operations share one upstream weighted RMS dispatch at each site. |
| `MUL_MAT` | 197 | All 197 live weight bindings, tile entries, grids, threadgroups, scratch sizes and defined argument bytes matched llama.cpp for the 168 Q4_K and 29 Q6_K projections. |
| `ROPE` | 56 | One upstream normal Float32 rotation per Q or K tensor, covering all streams. |
| `SET_ROWS` | 57 | ggml writes 56 K/V tensors and populates the mixed-input buffer once. Seed uses the same 56 indexed Float16 writes into the shared K and V buffers. |
| `FLASH_ATTN_EXT` | 28 | Each layer runs one Float16 vector attention dispatch and its reduction across the eight streams. |
| `ADD` | 56 | The reference-shaped Seed image fuses the same 55 residual additions into the matrix stores and issues one separate add. |
| `GLU` | 28 | Seed dispatches SwiGLU across each contiguous activation panel. |
| `RESHAPE`, `VIEW`, `PERMUTE` | 168, 140, 84 | Seed expresses the measured layouts through allocation offsets, dimensions and strides. |

Sampling sits outside that ggml graph. The Seed token replay uses two argmax stages per
stream. [Llama graph builder](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/src/models/llama.cpp)

A `metal.flash128-layout` describes the query and KV heads, stream count, padded
cache capacity and scale for the upstream 128-wide vector kernel. The decode frame
maps each stream's current position to an indexed cache row and writes its Float16
causal mask. Positions and tokens can change while the batch ID stays the same.
The next embedding gather reads the preceding GPU argmax results. A stream decoder
(`stream.decode-model`, `host/streams.ck`) gives no mask at all: its batch begins with
`stream.mask-stage`, which runs `causal_mask_f16` from `nums/matvec-source.ck` over
every lane and cell, Float16 zero up to the lane's position and minus infinity past it,
reading the positions where their leaf is bound. A concurrent batch gets a barrier
before its first own stage. The mounted library holds that kernel beside the model's.
`ground/metal-orders.ck` reads the positions and the mask after turns whose lanes
stand at different positions and holds the mask to `metal.kv-causal-mask`, byte for
byte, with the ledger empty. The resident text turn's batch begins with the same stage
(`model/mask-manifest.ck` puts it there when `make resident-manifest` links the kernel
into the manifest's library), so its frames give positions, cache rows and tokens only
([resident inference](resident-inference.md)).

For Llama 3.2 3B Q4_K_M on the 40-core M4 Max, the encoder trace matched all 112
attention-family dispatches per turn in order, kernel entry, grid, threadgroup,
shared memory and defined inline argument bytes. On identical captured operands,
the two processes produced identical bits for all 131,072 Float16 cache entries
and all 196,608 Float32 attention outputs across eight positions. Seed reproduced
the comparison under both the native arm64 and translated x86_64 process ABIs.

Eight concurrent streams generated eight tokens each through Seed's numeric port.
All 64 selected tokens matched llama.cpp for a shared start and all 64 matched for
independently seeded streams. With matching matrix launches and the same 55
residuals fused, Seed issued 468 compute dispatches per turn, including its
16 GPU sampling dispatches. The reference issued 453 before CPU sampling.
Across 64 independently seeded stream-position pairs, the maximum absolute
difference over 8,208,384 final logits was 0.007782. The first turn includes
call-list preparation. These comparisons cover short-context decode on one model.

A `metal.rotary-panel` holds a compact Float32 layout (head width, heads, tokens),
scaling parameters, source, positions, frequency factors, destination and barrier.
Scaling carries the original context length and the six Float32 parameter bit patterns
in ggml order. The lowerer builds the 160-byte argument record at slot zero, binds four
buffer views and launches a grid of heads × tokens × 1. It handles full-width forward
rotation in normal pair order, with either disjoint tensors or an in-place update.
On captured first-layer Q and K, all 524,288 Float32 values across two position
schedules matched llama.cpp byte for byte on each Mac process ABI.
[Reference encoder](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/ggml-metal-ops.cpp#L4538) · [Reference shader](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/kernels/rope.metal#L48)

### Qwen recurrent decode

`metal.delta-step` advances one token per active stream. Its layout gives the head width,
query/key heads, value heads, stream count and the distance in Float32 values between
consecutive streams in the value input. Query and key panels are compact. Each value
head has a scalar log gate and beta. The operation takes views of those five inputs,
its mutable state and an attention destination. One dispatch reads and updates the
transposed state in place. The caller owns that state across positions.

The layout specializes a NUMS pipeline template for the upstream 32-, 64- or
128-element Float32 head kernel. The rotary and recurrent layouts share
`metal.tensor-abi` for GGML dimensions and byte strides. Plan resolution checks each
span, permits shared read-only inputs and requires disjoint writable state and
attention ranges. A resolved batch runs by ID on the resident Metal port.

The local Qwen3.8-27B Q4_K_M checkpoint uses head width 128, 16 query/key heads,
48 value heads and a value stride of 10,240. On the M4 Max, all 48 recurrent layers
matched llama.cpp at two successive positions with one and eight distinct streams.
The reference supplied each layer's five pre-update inputs. Seed started with zero state
and carried its first update into the second. Every Float32 attention and state value
matched byte for byte. At eight streams Seed and llama.cpp used identical GPU instruction bytes, a grid of 32 × 48 × 8 groups and 32 × 4 × 1 threads
per group. Capture and comparison run outside the timed decoder.
[Reference encoder](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/ggml-metal-ops.cpp#L1926) · [Reference shader](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/kernels/gated_delta_net.metal)

The packed projection path reads the GGUF directory's type, dimensions and file region.
A projection can use either a private region or an immutable shared weight. Both resolve
to the same dispatch. The activation layout determines which operation to use. A panel
with eight adjacent vectors uses `metal.mma-product`. A Q4_K matrix broadcast across
independent one-vector batches uses `metal.batched-vector`. Its NUMS pipeline template
places the batch count on the third grid axis. The two operations share the matrix
argument encoder and the GGML tensor layout recipe.

Across all 64 decoder blocks and the vocabulary output, Seed replayed 497 packed
projections from the original GGUF at each of two successive eight-stream positions.
449 took the matrix path and 48 recurrent output projections took the batched-vector
path. All 994 Float32 output tensors matched llama.cpp byte for byte on captured
activations. In a separate run Seed mounted all weights once, resolved the 497
independent projections into one concurrent batch, and ran it by ID. With the first
position's activations it reproduced all 132,874,240 output bytes, including the
vocabulary logits. The resident decoder produces those activations in layer order.

The batched-vector planner matches the stored GGUF type, input width, output
width and stream count. A `metal.vector-variant` chooses a threadgroup size
for the stock two-row Q4_K entry. A `metal.vector-rows` pairs that variant
with the number of output rows per SIMD group and the compiled entry's name
as Metal ABI bytes. One Form method uses the profile for the specialization,
the argument buffer and the dispatch grid. The output width must divide
evenly into whole threadgroups. Without a matching row, the planner uses
two rows and two SIMD groups.

On the M4 Max, `metal.apple9-recurrent-rows8()` selects eight output rows and
eight SIMD groups for each 6,144-to-5,120 Q4_K recurrent output projection
at 64 streams. Include it in the decoder's product variants and build the
matching Metal library. Feed ggml's `ggml-metal/kernels/mul_mv.metal` to
`./ck text nums/vector-entry-source.ck`, append its output to that translation
unit and compile it with the model's other kernels. The Form lens specializes
ggml's existing Q4_K implementation. Each SIMD group reuses its activation
loads across eight output rows and retains the stock reduction order within
each row. The older `metal.apple9-vector64()` profile uses the stock entry
with sixteen SIMD groups and two rows.

At 4,096 tokens of context the framebuffer timed both Form layouts and
stock ggml on the same queue with each layer's live activations. All three
wrote identical Float32 outputs across 48 weights (62,914,560 unique bytes).
The eight-row layout had a lower median GPU time on 47 of 48 weights versus
the two-row profile and on all 48 versus ggml. The median paired savings
were 0.47 ms and 2.14 ms per weight respectively, on this shared host.

On one resident model, two passes exchanged the layout assigned to each
position. Both layouts reproduced all 8,704 token IDs from llama.cpp. After
eight warm-up positions, aggregate decode throughput was 72.25 tok/s with
two rows and 73.34 with eight. Stock llama.cpp delivered 83.76 tok/s in a
separate run. The eight-row layout won 65 of the 128 paired positions. During a second
run alongside build and verification work, uninterrupted decode measured
33.14 tok/s with eight rows first and 39.09 with two rows second. The
dispatch improvement repeated across weights. Whole-model throughput varied
with run order and host load, so the eight-row profile is opt-in.
The local cache `2026-11-30-qwen27b-vector-rows` holds the receipts, per-weight
GPU timings, native library and replay images.

#### A shared prefix for FP16 attention

For streams starting from the same immutable KV prefix, `metal.shared-prefix`
takes the prefix length in rows, the private capacity in rows per stream,
and the stream count. The first prefix-length rows are stored once. Private rows
follow in position-major order. For example, with two shared rows and two
private rows per stream, stream zero reads rows `[0, 1, 2, 4]` and stream one
reads `[0, 1, 3, 5]`. A write at position three goes to rows four and five.
Recurrent state stays private for each stream.

`metal.physical-row` resolves an individual stream and position.
`metal.row-index-table` emits the Int32 row table for ggml. At session
construction, `metal.prefix-attention-layout` specializes the existing
attention layout carrying a `metal.flash-vector-profile`. It binds the index
table, the KV row width in bytes, and the stock Metal sparse-vector entry. The table maps reads back into each stream's
original logical order. The prepared layout includes both KV writes and the
extra threadgroup memory used for indices. This path accepts single-query,
masked, whole 32-row blocks. It uses the stored GGUF and existing Metal library.

`metal.cache-storage` sizes each allocation. `metal.prefix-restore-stage`
copies the prefix once per K or V buffer. For streams advancing together,
`metal.append-slots` emits the Int64 write indices. `metal.visible-mask`
initializes the FP16 mask and `metal.cache-mask-update` exposes the next row
for every stream in one contiguous write.

With 4,096 shared rows, 256 private rows and 64 streams, each of the 32 KV
buffers had 20,480 physical rows. The dense layout had 278,528. The mounted
model's page-rounded allocation requirement fell from 45,446,547,200 to
28,535,711,488 bytes, including the new index table. Across two framebuffer passes per
layout, reversing the order on the second pair, dense and shared decode
delivered 61.08 and 61.31 aggregate tok/s pooled over equal numbers of tokens.
Each layout won one pair. On the same queue, the first attention dispatch and
its reduction took median GPU times of 5.09 and 5.12 ms on identical inputs
and produced identical results. An uninstrumented shared run reached 72.58
tok/s. Each run
matched all 8,704 IDs from fresh llama.cpp decode. At positions 4,096 and
4,099 the hidden state, every stream's newest K and V rows in all 16 attention
layers, and the last prefix row on the first and last stream matched byte for
byte. The local cache `2026-11-30-qwen27b-shared-prefix` holds the production
session, timing receipts and state readbacks.

#### Recurrent decoder block

`nums/recurrent-block.ck` defines the block once as a NUMS template. A block binds
three records containing weights, tensor views and operator layouts. `metal.recurrent-plan`
specializes that template. The projection planner resolves it into a batch that
`metal.advance` runs by ID. `metal.qwen35-eight` supplies the Metal kernel layouts
for one position per stream on this checkpoint.

The block reads a hidden-state panel, updates the three-sample convolution history,
normalizes query and key heads, advances the Gated DeltaNet state and applies the
attention residual. Its feed-forward path normalizes that residual and adds the gated
projection to produce the block output. Each layer owns persistent history and delta
buffers. The query, key and value views address slices of the convolution output.
The history-tail view starts one Float32 into the convolution window.

Two instances using the first two recurrent layers' weights matched the fused llama.cpp
decoder at two successive positions of eight independent streams. The comparison read
the complete residual, convolution history and delta state for every layer and position.
Observing the reference at the block boundary preserves its internal GPU fusions.

#### Full 27B decoder and stream width

Seed runs all 64 blocks of the Qwen3.8-27B Q4_K_M checkpoint in a resident Metal
batch. Its 48 recurrent blocks and 16 gated attention blocks bind their own weights,
views and operator geometry. Both specialize the same feed-forward template.
The attention block normalizes into the rotary destination before applying IMROPE
in place. This preserves the unrotated part of each head. Separate Float16 key and
value caches persist across positions. The row-gather lens promotes the Q4_K
high-nibble scale division to Float32 in the embedding kernel's translation unit.
The packed matrix kernels retain their original arithmetic.

A `metal.decoder-plan` holds the ordered blocks and the available matrix variants.
A variant is selected by GGUF type, input and output dimensions, stream count and
support for the requested residual addition. The projection planner resolves the
remaining operations. The measured 8–16-stream geometries use the few-row MMA
kernels. The wider profiles use the tiled matrix kernels and a separate residual
addition. The caller selects the profile when building the session.

`nums/metal-pack.ck` accepts a `metal.decoder-session` as its first input.
The second input is a `metal.resources` record and the third is the compiled Metal
library. The session supplies per-position updates and a batch that clears the
persistent recurrent state for a new sweep. The packed image exports the resident
port recipes, model, model ID, readbacks, input frames, reset batch and empty
readback list in that order. During generation the GPU reads the initial token IDs,
gathers embeddings, computes logits, selects each stream's next ID and feeds it
into the next position. The host submits position, mask and cache-slot updates and
receives the generated IDs.

On a 40-core M4 Max with 128 GiB, Seed and llama.cpp `620d2225c` produced identical
greedy tokens at eleven widths from 8 through 256 streams. Each trial advanced
eight consecutive positions with distinct starting IDs and shared model weights.
One complete sweep covered 7,008 emitted IDs. The fastest warm medians in the width
sweep were 103.4 aggregate tok/s for NUMS at 16 streams and 106.1 for llama.cpp at
64 streams. A later comparison repeated five widths in both engine orders. Both
peaked at 64 streams in those runs, yielding 80.30 tok/s for NUMS and 68.78 for
llama.cpp across six warm trials per engine. Both timers include decode and
sampling. The NUMS timer also includes the numeric request and reply for each
position. Loading, compilation and resetting for a new trial occur outside that interval.
The local replay directory `2026-11-29-qwen27b-decoder` in the Coherence Seed cache
contains the numeric sessions and images, compiler inputs, all token IDs, and the
paired measurements.

#### Long-context decode

A `metal.attention-layout` accepts a ready Flash Attention template or a
`metal.flash-vector-profile`. The profile specializes a one-SIMD-group prototype
for the populated, padded KV extent. The first eligible entry in its ordered
variant table supplies the kernel. The recipe doubles the SIMD groups while the
additional groups cover new cache rows and fit the supplied thread and shared-memory
limits. It updates the kernel's subgroup constant, threadgroup shape and shared
bytes together. The tensor ABI, buffer views, partitions and reduction stay with
the prototype. The compiler resolves the profile before the resident batch runs.

`metal.apple9-flash256` supplies the Apple GPU family 9 profile for one query row,
Float16 KV, 256-wide keys and values, and 32 parallel cache partitions. The
tested Qwen block uses `q1_ne2` from 4,096 padded cache rows. At 4,352 rows its
vector dispatch uses 32 × 4 threads and 7,168 shared bytes. Each of the 16 full
attention layers then uses the same entry and grid as llama.cpp.
[Reference tuning table](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/ggml-metal-tuning.cpp) · [Reference dispatch](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/ggml-metal-ops.cpp)

On the M4 Max, llama.cpp prefilled a 4,096-token passage once. Both decoders
restored its FP16 K/V, convolution history and recurrent state into 64 streams.
Each stream received a distinct next input and then fed back its own greedy
outputs. After eight warm-up positions, all 8,192 IDs across the next 128
positions matched in both runs of each engine. NUMS delivered 43.1 and 21.4
aggregate tok/s. The two llama.cpp runs delivered 34.1 and 23.4. Timings sum
decode and sampling per position, including the numeric request and reply for
NUMS. The host was shared and release checks overlapped part of the NUMS repeat.
The short-context geometry first diverged on stream 46 at position 4,120.

With one model mounted, alternating the two geometries on the same populated
buffers took a median 211.8 ms and 205.5 ms respectively for all 16 vector
dispatches. Of 1,620 NUMS dispatches, 1,618 matched a llama.cpp dispatch in
entry, grid, threads and shared memory, counting repeated launches. The 449
tiled matrix products took 829.4 ms in a separate replay.
The local cache directory `2026-11-30-qwen27b-long-context` holds the prefix,
numeric session, reference client, traces and per-position token and timing records.

#### Scheduling wide matrix products

A `metal.decoder-session` can wrap its decoder in `metal.product-schedule`.
During image construction, the scheduler resolves the same product templates as
the ordered decoder. For a product with an immutable packed weight, a private
input and a private output, it can issue the product alongside earlier commands.
Their bindings determine whether they can overlap. Two products can read the
same activation. A write to an allocation that another active command reads or
writes keeps the barrier. Other kernels claim every private allocation they
bind for both reading and writing. Unknown storage may alias any allocation.

The scheduler starts each group at an existing barrier and requires a joining
barrier before the next dependent operation. It preserves explicitly unfenced
regions and the order of all dispatches. The resulting batch runs by content ID.

At position 4,098 of Qwen3.8-27B-Q4_K_M on the M4 Max, all 449 wide products
matched llama.cpp by GGUF weight offset, GPU instruction bytes, defined ABI
bytes, grid, threadgroup shape and shared memory. The ordered decoder inserted
a barrier before every product. The scheduled decoder omitted 240, including
all 176 that llama.cpp issued without a preceding barrier in its operation order.

Given identical Float32 input panels, all 449 products reproduced all
1,000,079,360 output bytes. The largest group was the 128 feed-forward gate and
up projections. Across 12 alternating four-run trials on one mounted worker,
their mean GPU command-buffer time fell from 484.8 to 471.0 ms. Nine trials
favored the scheduled batch.

For a dispatch-by-dispatch comparison, Form and the stock ggml Metal encoder
alternated on one resident command queue. Each used the same packed weight,
Float32 panel and output buffer. The caller filled the output with a different
byte before each engine ran. The framebuffer receipts contain the output hash,
the command buffer’s GPU start and end times, and the host times at submission
and completion. All 449 hashes matched the independent reference. The largest
initial GPU difference, 2.605 ms, fell to 0.035 ms on repetition.

The repeatable difference was on the host. Before the completion wait, the
median difference across weights was 0.534 ms. Each resident submission built
an NSData key to find its replay cache in the station’s pipeline dictionary.
The station now resolves the cache once at mount and holds it through that
dictionary. Previously mounted stations retain the lookup path. Alternating
the two layouts on the same station, queue and cache reduced pre-wait time
for all 449 weights, by a median 0.067 ms per isolated submission. The full
decoder replays many products in one submission.

Recording the scheduled 27B batch on one resident station took a median 6.69 s
with the previous recorder and 5.29 s with action reuse. Four paired comparisons
alternated which recorder ran first. The 12,103 scheduled calls used 2,689
distinct invocation objects and 39 owned inline argument copies. Reading both
native call lists in order matched all 28,286 arguments, including inline
payload contents. The ordered batch matched all 12,343 calls and 28,526
arguments. Both schedules reproduced every reference token across 136 positions
and 64 streams after restoring the 4,096-token prefix. The local cache
`2026-11-30-qwen27b-recording` holds the framebuffer receipts and replay images.

With this cache, scheduled and ordered decode each matched all 8,704 tokens
from a fresh llama.cpp run at 4K context and 64 streams. After eight warm-up
positions, the 128 measured positions delivered 37.37 aggregate tok/s for
scheduled NUMS, 20.47 for ordered NUMS and 17.39 for llama.cpp. These ran
in separate time windows on the shared M4 Max. The paired dispatch receipts
isolate the cache saving. The per-weight comparisons, all 272 full-model
receipts and the replay programs are in the local cache directory
`2026-11-30-qwen27b-dispatch-framebuffer`.

The full-model comparison mounted the model once, restored the same 4,096-token
prefix before each pass, then ran ordered and scheduled NUMS back to back.
Both fed each of the 64 streams its own greedy output. A fresh llama.cpp run
restored the same prefix after the NUMS worker retired. Every lane agreed at
every position, including the eight warm-up positions. A second mount ran the
schedules in reverse order using `nums.measure-answer`. Its 272 saved CKICE
receipts independently reproduced the request IDs, elapsed times and all
17,408 token comparisons. The first schedule to run was faster on each mount.
Both schedules ran above and below llama.cpp's throughput on this shared host.

| Resident run | Decoder | Seconds for 128 positions | Aggregate tok/s |
| --- | --- | ---: | ---: |
| First mount, first pass | Ordered NUMS | 303.328 | 27.01 |
| First mount, second pass | Scheduled NUMS | 311.688 | 26.28 |
| Fresh reference | llama.cpp | 264.044 | 31.03 |
| Second mount, first pass | Scheduled NUMS | 215.620 | 37.99 |
| Second mount, second pass | Ordered NUMS | 235.446 | 34.79 |

Worker-clock receipts bracketed `metal.advance` for every position. They
accounted for 303.100 and 311.421 seconds of the first mount’s two client
times. The full-model comparison gave no consistent winner between schedules.
On the same mount, four shorter runs used split, single, single and split
submissions over identical positions. Both comparisons favored the single buffer.
Submitting after dispatch 64 took 50.094 seconds across the two timed legs,
against 47.994 seconds for one submission. Every output agreed. The reference
chooses its first submission boundary in ggml graph nodes. A graph node may
produce several Metal dispatches. [llama.cpp Metal submission](https://github.com/ggml-org/llama.cpp/blob/620d2225cc436ab0b001e3200e590e3b286ef9ab/ggml/src/ggml-metal/ggml-metal-context.m#L485-L512)

In a diagnostic replay of positions 4,097–4,101, Form read each completed
Metal command buffer's GPU timestamps before its owner released it. Scheduled
NUMS averaged 1,441 ms per position. The GPU interval averaged 1,415 ms and
host dispatch replay averaged 7.5 ms. A Form caller timed the corresponding
llama.cpp public calls at the same positions. Submission averaged 6.7 ms,
synchronization 1,360 ms and greedy sampling across all lanes 29.7 ms.
The reference synchronization interval is host elapsed time. These shorter
runs occupied separate time windows on the shared GPU.

Four isolated replays per kernel family on populated NUMS buffers put the
449 wide products first in every round. Their median GPU interval was 579 ms,
followed by 283 ms for the 1,091 remaining stages, 88 ms for the 32 Flash
Attention and reduction stages, and 45 ms for the 48 gated delta stages.
The products alone ranged from 291 to 981 ms. These measurements identify
where Seed spends GPU time.

The local caches `2026-11-30-qwen27b-wide-matrices` and
`2026-11-30-qwen27b-resident-framebuffer` hold the per-weight comparison and
the resident images, per-position receipts, full token streams and phase traces.

### Recipe tokens and live variants

`nums.token-request` takes a vocabulary, a token number and the argument ids. A vocabulary is
a list of target ids with `no` in ordinary token slots. A mapped token produces the same binary
request as a direct call. An ordinary token or an index outside the vocabulary answers nothing
with `e.unbound`. The vocabulary has its own content id, so two models can give the same token
number different meanings. In the image example, token 1 calls the word instance of subtraction.
The categorical model in `nums/conditional.ck` fits counts from context/token pairs. A unique
highest count selects a token. An unseen context and a tied maximum give different reasons.
The vocabulary and weights travel together. In `make check-image` the client chooses subtraction
or unsigned comparison, calls the image, and the reply checker continues from the value the port
actually returned. The image serves its fitted checkpoint to that checker. Faults and unanswered
requests keep their outcomes. This flow uses ordered replies and a small discrete vocabulary.
The [owned language model](local-learning.md) trains from seeded weights. The [resident inference route](resident-inference.md) exercises a pinned 3B decoder with an actual recipe result.

The resident decoder accepts a sparse vocabulary per lane. The owner calls
`stream.attach-tokens(lane, map)` after starting the worker. A `nums.token-map`
holds sorted, disjoint `nums.token-window(firstToken, targets)` ranges. Each target
is the content ID of a resident recipe or panel descriptor, or `no` for an ordinary
token. Attaching resolves the whole map, including each panel planner, before
replacing the lane’s binding and clearing its previous tool result. An empty map
clears the binding.

A generation request accepts the previous prediction. An ordinary token enters
the embedding gather directly. A mapped token calls its recipe by ID with a
`stream.invocation(modelID, lane, position, prediction, previousResultID)`.
The first invocation carries `no` for the previous result. The recipe can look up
a node with `nums.node-by-id(id)`, assemble a composite with
`nums.node-form(blueprintID, childIDs).assemble()`, and invoke a target with
`nums.call-by-id(targetID, argumentIDs)`. These use the resident content index.
Each argument reaches the target as a value.

A planner returns `stream.yield(value, feedbackToken)` or
`nums.metal-effect(commands, readbacks, continuationID)`. For an effect the
worker submits the frame or batch to the mounted model through `metal.advance`.
The continuation receives the invocation and readbacks by ID and returns a yield.
Planning and completion use Form’s reversible `outcome`. The GPU submission
runs once between them. The feedback token enters the next decode in that lane.
Explicit prompt tokens leave intermediate predictions unconsumed.

A successful invocation replies with four little-endian 32-bit words
`[4, nextPrediction, selectedToken, feedbackToken]` and the 32-byte value ID.
A lane-local failure replies with `[5, selectedToken, selectedToken, 0]` and the
32-byte reason ID. The same generation request repeats that failure until the
client appends a token, resets, or the owner rebinds the map. A reset clears the
previous result. A full socket queues the materialized reply. If the Metal
station retires on a device fault, the service uses its terminal model-fault reply.

Two client processes asked one resident Llama 3.2 3B Q4_K_M for the operator
in “7 plus 5” and “7 minus 5”. The model selected tokens 10 and 12.
Their Form recipes submitted an addition of signed vectors followed by a GPU
argmax. The first result was `[12, 7, 3]`, the second `[2, -1, -1]`.
Both operators used the same continuation. It read the winning Float32 value
and looked it up in a numeric table of the model’s tokens for integers 0 to 20,
returning the tokens for `12` and `2`. Both subsequent predictions matched
llama.cpp supplied with those feedback tokens.

A token bound to `nums.panel-call(plannerID, input)` offers its argument to a
shared recipe. During one socket poll, ready calls with the same planner ID
form an ordered list of `nums.panel-input(invocation, input)` records. An idle
lane or ordinary vocabulary token leaves the group open. Another planner, a
scalar tool, or the end of the poll closes it. The worker submits the ready
group immediately, including a singleton. A scalar tool runs after the
preceding group has published its results.

The planner receives the list by ID and supplies a yield per member in that
order. It can also supply one `nums.metal-effect`; its continuation receives
the same list and the GPU readbacks and returns the yields. The planner owns
the kernel geometry, data packing and result partition. A planning fault or
wrong result count reaches every member of that group. An invalid feedback
token reaches just its lane. Each socket retains its own reply and result ID.

On an M4 Max with eight ready clients, eight scalar add/argmax tools and one
Llama decode used nine command buffers and 484 compute dispatches. The shared
planner ran one vector addition across all eight inputs, eight independent
argmax dispatches and the same 468-dispatch decode, in two command buffers.
Across batch widths one through eight, all 36 signed-vector results, feedback
tokens, next predictions and content IDs agreed with scalar execution.
The decode still waits for the feedback from the tool batch.

A recipe body has an immutable id. Its instance has a binding that a trial can replace.
A candidate genome can therefore hold recipes or typed subtrees. Development fills a template,
the evaluator calls the candidate on the task's cells, and `outcome` restores the cells and
bindings covered by the choice. The evaluator can compare the returned observations and select
a body for that instance. A compiled body runs under the same binding. For a stateful method,
the comparison includes the resulting cell state observed inside the trial.

## Coordinates

A catalogue entry is addressed by four numbers, `package.level.type.instance`, as axiom 2 and
NUMS have it. Packed into one number, which is the bytes of the entry's leaf:

| field | bits | meaning |
| --- | --- | --- |
| instance | 0 to 31 | the member of the family |
| type | 32 to 47 | the family |
| level | 48 to 55 | 1 trivial (a leaf), 2 basic (the fixed catalogue) |
| package | 56 to 63 | 0 the bootstrap's own kinds, 1 blueprints, 2 recipes, 3 cells, 16 the engine's own definitions, 17 and up one per language or module |

- The number is a catalogue entry (`spec/node-encoding.md`), which holds up to 2^63 − 1, so a
  package is 0 to 127. Instance 0 of a family is the family itself, as NUMS's `Undefined`, and
  the members follow from 1 in NUMS's order (`nums_consts.go`).
- NUMS tells its blueprint space from its recipe space only by a type of the host language. Here
  the root is the package, so one number says which it is.
- A composite has no coordinate of its own. Its identity is its content id; its level is one
  more than the highest level among its category and children, computed when asked.
- A language that has a meaning no neutral entry matches keeps it under its own package, and an
  equivalence to a neutral entry is a recorded relation, not an assumption.

## Blueprints (package 1)

The families are NUMS's, with three added (Layout, Part, FloatKind).

| level.type | family | members |
| --- | --- | --- |
| 1.1 | Void | |
| 1.2 | Numeric | Bool, Integer, Decimal, Imag, Complex, Char, String, Tensor, Time, Binary, Pixel |
| 1.3 | Control | Mutex, Lock, Semaphore, Wait, Barrier |
| 1.4 | Runtime | Thread, Process |
| 1.5 | Resource | Handle, Device, CPU, GPU, TPU, Network, Disk, IO |
| 1.6 | Variadic | |
| 2.1 | Reference | Pointer, Reference, Symbol, Member, Optional |
| 2.2 | Container | List, Dictionary, Object, Package, Interface, Any, Matrix, Location, Set, Template, Union, Tuple |
| 2.3 | Recipe | Function, MemberFunction, Local, Parameter, Global |
| 2.4 | Data | Channel, Event |
| 2.5 | Layout | Bits, TwosComplement, Float, Fixed, Affine, Block, Table, Utf8, CodePoint |
| 2.6 | Part | Member, Method, Nominal, Hole, Instance |
| 2.7 | FloatKind | Ieee, Fn, Fnuz, Finite, Scale |

A blueprint in use is a node over these:

- **A number with its layout.** `(Integer (TwosComplement 32))` is a signed 32-bit integer,
  `(Integer (Bits 8))` an unsigned byte. A float is `(Decimal (Float e m kind))`: a sign bit, e
  bits of exponent and m of fraction, and a kind that says what the highest exponent means.
  Ieee has infinities and NaN: binary16, 32 and 64, bfloat16 `(Float 8 7 Ieee)`, E5M2. Fn has
  no infinity and NaN only at all ones: E4M3. Fnuz has no negative zero and NaN where it would
  be. Finite makes every pattern a number: the 6- and 4-bit floats of microscaling. Scale is an
  exponent alone: E8M0. `(Fixed B k)` is B with k fraction bits, `(Affine B scale zero)` a
  quantized weight, `(Block B n scale)` n values sharing one scale, and `(Table B values)` a
  value chosen from a list by an index, as NF4. `Integer` or `Decimal` with no layout is the
  number of a language that does not say its width.
- **References.** `(Pointer B)`, `(Reference B)`, `(Optional B)`.
- **Containers.** `(List B)`, `(List B n)`, `(Tuple B..)`, `(Dictionary K V)`, `(Set B)`,
  `(Matrix B n..)`, `(Union B..)`, `Any`.
- **Objects.** `(Object part..)`. A part is `(Member B attributes init)` or `(Method signature
  body attributes)`. The attributes are on the reference to B, as in NUMS: public, static,
  const, embed, parent, has-default. A struct is an object of members; a class has methods and
  parents; a parent is a member with the parent attribute, and the parents' members are
  composed into one shape (graph 5.5.4). `(Interface signature..)` is a set of methods a shape
  may fit by structure.
- **Signatures.** `(Function result parameter..)`, each parameter a blueprint with its
  direction: in, out, receiver, variadic.
- **Nominal blueprints.** By axiom 3 two equal shapes are one blueprint. Where a language keeps
  two equal declarations apart, the blueprint is `(Nominal B mint)` with a leaf minted once.
- **Templates.** `(Template n body)` is a blueprint with n holes, written `(Hole k)` in its
  body; `(Instance template B..)` is it filled. An instance's identity is its content, so the
  same template with the same arguments is the same blueprint everywhere (graph 5.5.5).

## Recipes (package 2)

The catalogue is NUMS's levels 1 and 2, with the families of the axioms added (Search, Offer).

| level.type | family | members |
| --- | --- | --- |
| 1.1 to 1.7 | literals | Null, Bool, Integer, Decimal, Imag, String, Literal |
| 1.8 | BuiltIn | This, Super |
| 1.9, 1.10 | Local | declare, access |
| 1.11 to 1.14 | Parameter, Member, Global, Blueprint | |
| 1.15 to 1.18 | Label, Empty, Jump, Exception | |
| 2.1 | Compare | ==, !=, >, <, >=, <=, <=>, ===, !==, ~== |
| 2.2 | Logic | not, and, or |
| 2.3 | Math | +, -, *, /, //, % |
| 2.4 | BitMath | not, and, or, xor, shift left, shift right, signed shifts, and-not |
| 2.5, 2.6 | TempWrite, Write | =, the compound writes, pre and post increment and decrement, send |
| 2.7 | Access | dereference, select, subscript, point-to, reference, receive, range |
| 2.8 | Block | parenthesis, compound, comma, new line |
| 2.9 | Sync | lock, yield, wait |
| 2.10 | Cond | ternary, if, if-else, statement switch, expression switch, is, in |
| 2.11 | Loop | for, foreach, while, do |
| 2.12 | Jump | return, continue, break, yield, goto, case, label |
| 2.13 | Flow | go, defer |
| 2.14 | Memory | new, make, delete, malloc, free |
| 2.15 | Transform | cast |
| 2.16 | Exception | try, catch, throw |
| 2.17 to 2.19 | Call, FunctionDecl, TypeDecl | |
| 2.20 | Search | choice, fail, commit, all |
| 2.21 | Offer | outcome, recover, deadline |

- **An operator is a recipe.** The category of a recipe node is the recipe that is applied: a
  catalogue entry, an instance of one for given blueprints, or a declared function. `+` on two
  signed 32-bit integers is a node whose category is `(Instance Plus (Integer (TwosComplement
  32)))`. A call of a function is a node whose category is the function's declaration.
- **Every use has a blueprint.** A literal is a leaf under its blueprint. A local or a
  parameter is read by its place, and its blueprint is in the function's declaration. A member
  is `(Member B k)`: the blueprint and the place, so the node says of which shape it is a part.
  The blueprint of any recipe node follows from these without running it.
- **A function** is `(FunctionDecl signature locals body)`: the blueprints of its local cells in
  order, and a block. A method is a function whose first parameter is the receiver.
- **A generic recipe** is `(Template n body)` over recipes and blueprints with holes, and an
  instance of it is a recipe. The operators of the catalogue are generic in this sense.
- **Effect is in the category.** TempWrite changes a cell that no one outside the running
  function can see; Write changes one that others can. Which it is, is part of the node.

## Cells (package 3)

A cell is a present value of a blueprint, held somewhere. The kinds are Global, Local,
Parameter and Member. A declared cell has a blueprint, the recipe that reads it and the recipe
that constructs it.

- **Unboxed.** A value whose blueprint has a fixed layout is held as its bytes in the place
  that holds it: a local's place in a frame, a member's place in an object, an element's place
  in a list. The blueprint is not stored with it; it is that of the place.
- **Boxed.** A value whose blueprint the place does not fix (`Any`, an interface, a union) is
  held as a blueprint and a payload.
- **Objects.** An object's layout is computed from its blueprint: its members in order, each
  aligned, the parents' members composed in. An object that is allocated is a record in the
  region and starts, like every record there, with its blueprint and its last writer
  (`spec/framebuffer.md`), so it is seen from outside as what it is.
- **A reference** is a cell and a view of it (graph 5.5.1). A view through an interface is
  found once for a pair of interface and shape and remembered.
- **Making a cell.** `new B args` takes room for B's layout, runs the init recipe of each
  member that has one, then B's constructor on the new cell with the arguments. `make` does the
  same for a container.
- **Undo.** A write to a cell older than the newest open choice puts what it held on the trail,
  and a fail puts it back (graph 5.4.2, 5.4.9).

## Values and conversions

- `cast` between two numbers is one of five rules, named in the instance: exact, round to
  nearest even, truncate, saturate, wrap. A lens chooses the rule its language means.
- A conversion is one recipe over the layouts' parameters: the value is taken apart into sign,
  significand, power and special, and put together in the target layout by the cast's rule.
  Fixed, Affine, Block and Table are recipes over the layouts they name.
- A cast of a reference changes the view: up to a parent or an interface always, down to a
  shape only if the cell is one, and otherwise the answer is nothing.
- A cast to `Any` boxes; a cast from it unboxes if the blueprint is the one asked for.
- Arithmetic on floats is one recipe over the layouts' parameters, the same for every layout:
  the operands are taken apart into sign, significand, power and special, the result is
  computed exactly, kept to 62 bits with every bit beyond folded into the last one, and put
  together by the layout's encoder rounding to nearest even. An invalid operation answers the
  layout's quiet NaN, and a NaN operand passes on quieted, a signalling one first, as AArch64
  does. A comparison is the exact order of the two values; a NaN makes every comparison false
  but not-equal.
- An untyped number beside a typed one takes the typed one's blueprint, and an integer beside a
  float is converted by value. A value written to a typed place or returned from a typed
  function is converted the same way.

## Running

- A call makes a frame: a record in the region with the function, and its parameters and
  locals laid out by their blueprints.
- A recipe node is run by what its category says. Control is run as it is written: an if
  chooses, a loop repeats, a return leaves the frame. Nothing is rewritten first.
- An operator instance on fixed layouts is run on the unboxed values. An operator used without
  its blueprints is resolved from its operands when it runs, and the instance is remembered.
- The answer to running any node is the acknowledgment of axiom 5: nothing, 0, 1 or a node. A
  typed value is a node. A statement that completes answers 1.
- Choice, fail, commit and all are recipes of the catalogue and keep their meaning (graph 5.4).
- Each catalogue entry is bound to a recipe in form that runs it. A node whose category is a
  composite, such as an instance, runs that composite's own binding, so code specialised for
  an instance is bound to the instance node; with no binding it is data. Each binding can be
  replaced while the system runs, by machine code written from rows keyed by the instance.
  What form cannot yet do becomes an operation of the bootstrap.
- The engine is one layer. A recipe handed to a definition runs on the bindings that
  definition sees (`spec/core-operations.md`), so the parts that hand recipes to one another,
  the runtime, the float definition, the machine's rows and the compiler, are bound together.
  Each part's tables are written once the layer stands.

## Words and lenses

- The engine's own definitions are entries of package 16, numbered in the order they are
  named; 16.0.0.1 is the catalogue. The float definition is at 16.0.1, the machine's rows at
  16.0.2 and the compiler at 16.0.3.
- A symbol table is rows keyed by node and lens: the name of a nominal blueprint, of a member
  (blueprint and place), of a function, of a global, of a local or parameter (function and
  place).
- A lens for a language is rows: for each catalogue entry a template with numbered places
  (`{0} == {1}`, `if {0} {1} else {2}`), the spelling of each blueprint, and the forms of a
  declaration. One small engine fills templates from nodes to write text. Reading text is the
  same rows run the other way and comes after writing.
- A language can give one numeric recipe several target signatures. A row keyed by the
  ordinary opening and the complete `r.function` selects the headers. Each receives the
  usual header operands followed by the parameter names, and the writer emits the same body
  for each. Java exposes BMF's traversal as `each(Node)` and `<T> each(List<T>)`.
  Changing the traversal body changes the key. A recipe without a matching row uses its
  ordinary signature.
- The first lens that reads is the bracket notation of `spec/lens.md`, with the catalogue's
  words.

### Reading a member

A member read `(r.member S k v)` whose shape S is an entry and whose place k is a number is
lowered to the field `(child v k S)` (entry 66): one operation, which checks v's blueprint
and the place where the read runs and faults as `nums.member-access` does. A shape that is
computed, a place that is computed and `nums.unary` lower to `nums.member-access`, which reads
a field for every shape but `nums.unary`. Walked, a field costs what a child read costs and one
part more (about 4,300 instructions against 2,850); compiled, the emitter checks the blueprint
inline and it costs what `child` costs (about 210).

### Viewing a component declaration

Local adapters can call `nums.member-named shape key value` to read a fixed record field by
its declared member identity. It consults the installed class, counts only member declarations,
and checks the record shape and resulting position. Missing or repeated keys and positions at
or beyond a variadic field are refused. The local inbox uses this for records shared between
its control and receiving processes.

The BML terminal matcher calls the typed predicates in `nums/bml-alphabet.ck`. Both the matcher and
the BMF range matcher use `bmf.in-range` from `bmf/items.ck`. The interval has two
declared members and a positional constructor. The alphabet declares its three constant
intervals and composes the start and continuation predicates from them.

`lens/identifier.ck` prints this part of the installed model. Select Java, C#, TypeScript,
Python or BML with 0, 1, 2, 3 or 4 respectively. For example, this prints Python:

```sh
printf '3\n' | ./ck text lens/identifier.ck
```

`lens/identifier-model.ck` selects the range fields and constructor and the six function
declarations. The terminal's search method has a separate contract. In
`lens/identifier-views.ck` each row pairs a NUMS template with its five surface spellings.
The renderer in `nums/view-patterns.ck` extracts the template arguments and reapplies the
template to confirm the entire node matches. Reading the emitted spelling rebuilds the
declarations, including field order, types, formal positions and scoped template holes.
This inverse reads the emitted layouts. Each host's compiler or interpreter can also run the
host view. The TypeScript view uses `bigint` for Seed's signed integer arguments.

`ground/nums-portable.ck` round-trips the live declarations and a variant with a wider
uppercase range through all five views. It installs the variant read from BML, observes the
changed answer for U+005B, then observes the original answer after the trial.

## Templates, generics and variation

A blueprint and a recipe use the same template node, `(b.template arity body)`.
`nums/substitution.ck` declares the positional substitution recipes. They replace holes in
blueprints as well as children, preserve the bytes of a typed leaf, and leave a nested
template for its own application. An argument inserted into a hole keeps its original identity.
The search compiler uses substitution to lower its own conditionals. Its cold bindings in
`nums/templates.ck` come from these declarations. `make header` regenerates them and
`make check-header` compares the bytes produced by the running compiler.
With `nums/run.ck` loaded, `nums.instantiate(source, arguments)` accepts the template itself,
an `r.type` declaration containing it, or the numeric entry of that loaded declaration.
The result is `(b.instance definition arguments)`. The key contains the definition and
the ordered argument nodes. Looking up the declaration first gives the same key as passing
it directly. Changing the definition gives a different key.

- **Blueprints.** A class template specializes its fields, constructor, method signatures and
  implementations. References to the declaring owner become the application. Construct an
  immutable value with `nums.construct-value(application, fields)`. Its blueprint is the
  application. For a mutable shape made by `nums.build-shape`, `r.new(application, arguments)`
  allocates a cell from the specialized layout and runs its constructor.
- **Recipes.** A template can produce a Form callable or a declared `r.function`. The
  application ID calls the specialized recipe. `nums.instantiate` uses the package search
  evaluator. For a procedural function with frame locals, statements or loops, pass
  `nums.method-body(nums.frame-function)` as the third argument to `nums.instantiate-with`.
  Its adapter uses the ordinary `run.enter` path. The concrete function remains available
  under `(r.type application)` for the frame engine and compiler.
- **Composition and scope.** `(b.hole index)` belongs to the nearest template. Inside a
  nested constructor or template, `(b.parameter owner index)` captures an argument of that
  numeric declaration. Inserted arguments retain their identity, including recipes and other
  templates. A nested `(b.instance source argument-list)` can appear in a field, a recipe
  signature or a call target.
- **Recursive declarations.** The runtime collects concrete dependencies before installing
  the group in one declaration layer. Peers may refer to one another. When recursion changes
  the arguments of an enclosing generic, the declaration retains the next application key.
  Constructing that type or reaching that call materializes it on demand with the enclosing
  application’s evaluator. Reapplying the same
  definition and arguments with the installed evaluator reuses the binding.
- **Classes, methods and functions with kinds of their own.** In a component package a class, an interface, a
  method or a function may be a template. `(b.hole i)` is a place of the nearest one and `(b.parameter owner i)` one of the
  class around a method. A call says its kinds, `(r.call (b.instance linq.select (list text)) …)`, and a value carries those
  it was made with. `nums/classes.ck` opens each when it is first called and keeps it until it is declared again. What is
  given and what is answered are looked at, but not where the kind is proved before the function runs (`nums.proof-of`): a call
  given what was made there, looked at on the way in, or answered by a function without kinds goes to a form that does not look
  again (`nums.sure-call`). What a member, a private function's argument or an argument of a function written in place is only said
  to be is no proof.
  `nums.kind-of` checks the most common expression shapes first. Each test
  compares the same blueprint against distinct tags. Only the selected arm
  reads the typing context. The call arm keeps inferred results separate
  from results justified by `nums.proof-of`.
  During settlement, a leaf target keeps its ordinary call. Only an applied
  template can qualify for `nums.sure-call`. The compiler still resolves the
  expected kinds and settles every argument, including nested generic calls.
  For a compound argument, settlement first reads the expected kind. That
  lookup can observe a replacement of the index operation. A literal or a
  local or parameter reference with one leaf index then passes through intact.
  Other shapes still enter settlement, so an expression inside a malformed
  reference gets the same treatment as before.
  For a leaf target, `nums.settled-parts` emits the target first and collects
  the arguments in the same pass. The argument positions still start at one.
  An applied or indirect call needs the settled arguments before it can choose
  its target or call kind. Pass `no` as the fourth argument for the original
  arguments-only result. Pass `yes` only to include a plain call target.
  A checked generic call keeps a first-call recipe until it selects its implementation.
  Only the selected recipe enters the shared retirement list. A proved call registers
  at creation because its first invocation can already omit checks. The selector verifies
  both registration and the current generation for that specialization and argument count.
  An unregistered or retired selector takes the checked path, including when a caller
  kept the first-call recipe across an edit or rollback. A copied implementation that
  has already been selected does not consult the selector again.
  Retirement restores the checked first-call recipes and drains the shared list. Only
  retiring a proved dispatch advances its generation. A function marked `(list c.private)` trusts what it is given. `nums.with` gives
  a program in Form the recipe for some kinds. `ground/kept-package.ck` is the small example, and `spec/linq.md` a whole package.
  The Go and Rust writers do not take them.
- **Interfaces with holes.** An interface is declared as a template, `(r.type step (b.template 2 (b.interface (b.method run
  (b.function (b.hole 1) step (b.hole 0))))))`, and a class instances it, `(b.interface (b.instance step (list int text)))`.
  `nums.interface-declaration` fills the holes by `nums.apply-template` (the wrong number of arguments is `e.template-arity`),
  and the class's method must have the type the filled interface gives with the receiver put in (`e.interface-method-type`).
  A value fits `(b.instance step (list A B))` where its class instances `step` with arguments each equal to the one asked for,
  or `b.any` or `b.anything` there (`nums.instance-fits`). A method called through such an interface is written with
  the signature its receiver gives: the interface's or the class's, with the instance's arguments in its holes
  (`write.call-signature`); a receiver of no known kind is read through the interface with a kind the nodes do not say
  in each hole. `ground/holes-package.ck` is written in every language that has generics and run against what the
  engine answers, a class that runs another step on the first answer of a choice among them; `ground/bmf-items.ck`
  holds the engine's faults.
- **Value specialization.** `nums.specialize` retains the filled-value convention for an
  anonymous data template and returns an application for a callable or named declaration.
  The grammar bootstrap uses `nums.apply-template` for positional tree substitution.

For example, specializing a one-field box with `int` and `text` gives two blueprint IDs.
A reader template with the box and its element type in its signature gives two recipe IDs.
The numeric port can call either reader with its matching value ID. `ground/nums-types.ck`
also constructs a box of boxes, passes a recipe as a template argument, captures an outer
type in an inner recipe, and follows a call that requests a deeper specialization.

- Genetic algorithms run on a population of immutable genomes. A genome may be a sequence of
  alleles or a recipe tree. A development recipe maps a genome to the value or recipe to be
  evaluated. A fitness recipe observes that phenotype on a particular task. A score belongs to
  the genome, evaluator and task together. Occurrence in the store alone gives no fitness.
- A generation selects parents, applies crossover and mutation, evaluates the offspring and
  chooses survivors. Random choices are explicit inputs so replay of the same generation gives
  the same offspring. Parent nodes persist. A typed replacement uses the required blueprint
  at the destination. A recipe with local references also needs a compatible scope.
- Selection, development, fitness and variation are ordinary replaceable recipes. A population
  can contain repeated references to one genome. This preserves selection pressure even when
  equal content shares one node.

The distinction between chromosome and expression tree follows Ferreira's gene expression
programming. DEAP's genetic programming model supplies the typed argument constraint. Its
variation operators also distinguish a changed individual from its parent's fitness.
[Ferreira](https://arxiv.org/abs/cs/0102027) ·
[Typed trees](https://deap.readthedocs.io/en/stable/tutorials/advanced/gp.html) ·
[Variation operators](https://deap.readthedocs.io/en/stable/api/tools.html)

## The bootstrap's earlier catalogue

The 75 operations of `spec/core-operations.md` are package 0. They are how the present lens,
emitter and tools are written. They stay while those are written again as recipes of this
catalogue, and go when nothing is left on them.

## What is built

The first of the steps of graph node 7.23 stands. `nums/catalogue.ck` is the catalogue as one node: every
entry of the tables above, family by family, as a catalogue entry whose number is its
coordinate, 282 in 54 families, each with its word in the lexicon. `nums/coordinate.ck` reads an
entry's number and makes the entry of a number. `ground/catalogue-at-coordinates.ck` holds
every family to one package, level and type with instances from 0, the families in order, seven
entries to the coordinates `nums_consts.go` gives them, and every entry to its number and back.
`ground/instance-runs-its-binding.ck` binds `(Instance Plus (Integer (TwosComplement 32)))` and
runs a node of it. An instance with no binding answers itself.

The following paths run on that catalogue. The ground programs with the prefix
`ground/nums-` observe their results.

- `nums/objects.ck` creates an object from its parents, members, methods and constructor.
  A field with a fixed layout occupies aligned bytes in one room labelled with the object declaration. Its declaration
  supplies the blueprint when read. An Any field holds the complete node. A cell reference
  carries the actual declaration, the visible view and the same room through each cast. Method calls, explicit parent
  calls, structural views and recipe specialization all operate on that reference.
- `nums/numbers.ck` implements the five cast policies in Form. It converts signed and unsigned
  integer layouts of 1 to 64 bits, the native fixed-width leaves and binary floating layouts
  specified by exponent width, fraction width and special-value convention. The witnesses
  include binary16/32/64, bfloat16, FP4, both FP6 formats, FP8, and unsigned E8M0. Exact casts can answer
  nothing. Integer wrap uses the target width. NaN payloads are canonicalized.
- `nums/quantized.ck` reads and writes a `Fixed` point as an integer times a power of two.
  An `Affine` layout rounds the quotient of the value and positive scale, adds its zero point
  and applies the integer policy. A `Table` layout stores an index into a numeric codebook.
  Magnitudes in `nums/magnitude.ck` are sequences of bytes. Integer products, sums and
  quotient/remainder can span multiple machine words before the target rounds.
  Named Form recipes take the operands and carry at each step. This keeps
  decoding, digit arithmetic and nearest-codebook search available to the
  native compiler without capturing a local loop. Subtraction faults with
  `e.negative-magnitude` for a wider subtrahend or a final borrow.
  Whole-byte shifts copy the surviving bytes. Multiplication sums one output column
  at a time and carries into the next. For a divisor of at most 55 bits, long division
  takes one byte per step. The remainder is smaller than the divisor, so appending
  eight bits still fits a signed 64-bit integer. Wider divisors use the bitwise path.
  `ground/nums-numbers.ck` checks both paths against repeated doubling.
- `nums.block-pack` takes the element values, a block blueprint, its shared E8M0 scale and
  the cast policy, with the blueprint first. The leaf holds the shared scale byte followed by
  the element bits from least significant upward. `nums.block-unpack` reads that leaf into
  the requested scalar layout. Three FP4 elements at scale two occupy the bytes `80 0a 05`
  for the values −2, 0 and 6. The caller selects the scale. The quantization and block
  conventions are described by [ONNX](https://onnx.ai/onnx/operators/onnx__QuantizeLinear.html)
  and [OCP](https://www.opencompute.org/documents/ocp-microscaling-formats-mx-v1-0-spec-final-pdf).
- `nums/genetics.ck` develops each genome and scores the resulting phenotype. A generation
  carries its specimens, random seed, development recipe and fitness recipe. Changing either
  recipe rescores the parents. The default is two-way tournament selection, a supplied
  variation recipe and generational replacement. A path can select a subtree for typed
  replacement. The caller supplies the type judgment for its program representation.
- `nums/read.ck` reads the lens path on the first line of stdin and the whole source after it.
  `nums/show.ck` takes the same path followed by a canonical node. The Go lens uses projection
  rows. The BML lens uses its BMF grammar for expressions and whole source files. Both read
  entries, leaves and composites through constructor expressions and print arithmetic directly.
  The row files `nums/go-bytes.ck` and `nums/bml-bytes.ck` project any node as a native byte
  sequence literal carrying its frozen graph. This gives a language a direct way to produce
  nodes, including references to shared children. A Go program writing the generated literal
  for `(#9999 (#46 [#4 11] [#4 19]) [#1 ff00] ^1)` produced the same 510 bytes as
  `ice.freeze`. The repository checks the round trip in Form.

- `nums/run.ck` is the generic runtime. The catalogue's recipes are bound to recipes in form,
  so a recipe node runs as it stands and the walker is at that node. A call of `(FunctionDecl
  signature locals body)` makes its frame, a room under the declaration laid out by the
  blueprints of its parameters and locals: a number of fixed layout as its bytes, a Bool as one
  byte, anything else as the handle of its node. What a slot holds for a value is one recipe,
  `run.slot-value`, which the machine's entry uses too: an integer slot holds the value's
  number, yes as 1, no as 0 and a typed integer by its own sign, kept to the slot's width; a
  Bool holds 0 or 1; a float slot holds the value converted by value. A value no slot of that
  layout takes fails the call. Block, if, the loops, return, break and continue run as written; a jump answers the
  node that says it, and a continue in a do loop goes to its test. An operator takes its
  instance from its operands' blueprint, makes the recipe for it once and keeps it under the
  instance node, and an integer of any Bits or TwosComplement width wraps at that width. An
  unsigned layout divides, shifts and compares as unsigned. For plain integers, package
  addition, subtraction and multiplication wrap at 64 bits. Generated Python and TypeScript
  call the wrapping operations too. The TypeScript writer and runtime use bigint for literals and results
  outside the contiguous range of exactly representable integers (−2⁵³ through 2⁵³).
  A logical right shift clears the bits above a signed operand's width before shifting.
  A floor quotient rounds toward negative infinity. A compound write stores the result
  of the corresponding operation on the target. Bitwise complement takes the target alone.
- In Form, `r.approx-eq` compares integers exactly. Two floats of the same layout compare
  equal when they are equal or adjacent finite values in that layout. Signed zeros coincide.
  NaNs never compare equal and an infinity matches only the same infinity. Mixing a float
  with a different layout or an integer faults with `e.kind`. The independent language
  drivers exercise integer comparison. [Operator comparisons](../ground/operations-as-described.ck)
  cover float boundaries in Form.
- On frames a nothing ends the call with no answer, wherever it stands: returned, passed,
  written, tested or left as a statement, a division by zero makes the call answer nothing
  with the reason `zero`. The arguments of a call are evaluated one after another and each
  keeps what it changed, so `g(i++)` leaves i one higher.
  `ground/nums-runs-as-written.ck` runs four functions written as nodes, a sum in a for loop, a
  recursion through Callee, a while that writes its parameters and a loop left by break, and two
  numbers that wrap. Its nodes hold no word and no text.
- `nums/float.ck` is the float definition above, over the magnitudes of `nums/magnitude.ck`
  and the encoder of `nums/numbers.ck`. Run in a session sweep over zeros, subnormals, the
  largest numbers, infinities and NaNs in both signs, it matched this machine's hardware bit
  for bit: 3,600 sums, differences, products and quotients each in binary16, 32 and 64, and
  6,264 comparisons. For bfloat16, E5M2, E4M3 and E4M3 with an unsigned zero it matched the
  hardware's binary32 result rounded back, except that it keeps a NaN's payload and names an
  overflow `range`.
- `nums/arm.ck` is the AArch64 encoder as a component package, loaded with `part.load`. A
  `Field` is an offset, a width and a kind, unsigned, signed or a condition taken inverted, and
  says whether a value `fits` and where it is `place`d; a `Format` holds its fields and `pack`s
  the operands into a base word, failing when one does not fit; an `Encoding` is an opcode, a
  base word and a format. The fields and formats the rows share are named (`rd`, `imm12`,
  `three-registers`, `register-pair`, ...). The encodings, the condition codes (`Condition`: a
  name, a number and the inverse) and the target's facts (`Fact`: a role and its value, such as
  which registers hold the region, the count, the answer and its kind, the arguments, the temps
  and the homes of each family, and how the stack floor is read) are rows, and each row keeps
  itself where the compiler reads it. `encode`, `bytes` and `pieces` are functions.
  The `arm.pack` method checks arity before looking up a word by format, base,
  instruction and the binding of `arm.number-of`. On a miss it can pack integer
  operands directly when every field is present and none is inverted. It checks
  their ranges before keeping the word. This shortcut belongs to the resolver
  loaded with the compiler. A replacement can depend on mutable state even when
  it returns its input once. Other calls resolve the operands before lookup by
  format, base and resolved values. Named and inverse conditions therefore read
  the current rows. Dispatch still selects the current method on a hit.
  `arm.bytes` checks the word size and byte width once per call. For four
  octets it emits the low byte and the bytes at shifts 8, 16 and 24 in
  order. Replacing either width keeps the general shift and mask loop.
  On AArch64, `ground/nums-compiled.ck` compares
  the walked recipe, its native image, the compiler service and the
  service after removing the image. It also checks fixed bytes, bad
  arguments and restoration of any previous fast binding.
- `nums/instructions.ck` shares scalar laws and structural hints with the query engine.
  It defines the record for a native call that still needs frames, and keeps repeated
  events in a list of trees. Appending joins equal-sized trees, leaving the newest
  events first. It also owns the target-independent emission recipes. `jit.encode` calls
  the encoder held under `jit.encoder` and streams its words. `jit.word` selects the first
  usable word and faults with `jit.broken` when the search is exhausted. `jit.encoded` builds
  the instruction from an opcode and ordered operands. Callers use the same three numeric IDs
  when the active target changes.
- `nums/compile.ck` writes AArch64 for a whole declared function from the same nodes the
  generic runtime runs. It is a component package, loaded with `part.load`:
  - A `Compilation` is what lowering a node carries: the `Routine` (the declaration, the homes
    of its parameters and locals, how many parameters there are, the declared result and the
    `Frame`), its `Exits` (the labels out, decline and early, where the stack floor is
    reached), the innermost `Loop` and the depth. Lowered code is a `Code`: the class of the
    value it leaves and its items, each a word, a `Mark` of a label or a `Jump` that names one.
  - Kinds vary behind interfaces. A `Lowering` for each kind of node is kept under its category
    by a table of `Rule` rows; the operators, compound writes and steps are built from the
    runtime's own tables. A `Family` of values, `Whole`, `Truth` or `Real`, loads a constant,
    answers a value and says where its temps spill. An `Operation` for each operator writes its
    words: an `Arithmetic` with its templates per column and its immediates, a `Relation` with
    its conditions. A `Crossing` for each pair of families converts and casts between them, and
    a `CalleeForm` finds the declaration a call names.
  - Knowledge is rows, kept where the compiler reads them: each family with its bank of
    registers, its rank and its templates; each operator with the families that admit it; the
    float formats, the cast rules, and the layouts of a function, the door, a call, a branch
    and each loop. A template is a list of `Piece`s: an `Instruction` whose holes are named
    roles, a `Mark`, a `Jump`, a `Splice` of items bound by name or a `Fragment` of a shared
    guard. When a template is kept it is specialized to the target's facts, and an instruction
    with no role left is kept as its word.
  - For signed 32-bit and 64-bit expressions, `run.optimize` gives each
    pass its own value numbers. `run.reduce-value` reduces equal operands
    once. Parameters already name their argument rows. When distinct
    subexpressions can share work, Form opens an index before visiting
    the left operand. A lookup uses two bits of the content ID per level
    and compares the complete expression and arguments at each entry.
    An empty index needs no lookup. After reducing a child, insertion uses
    the current root so it keeps any entries the child added. Leaving the
    pass restores the enclosing root on both success and decline.
    The optimizer calls `run.argument-weight` and `run.index-value` by
    name. The compiler can follow this recursion without considering
    unrelated runtime closures as possible callees. This lets ordinary
    startup install the optimizer when the recorded work pays for it.
    The NUMS compiler comparison checks this separation against floating-point
    dispatch and compares installed reductions with their interpreted results.
    Form also limits which local closures it specializes at a dynamic
    call. It counts captured arguments together with supplied arguments.
    For a leading local binding it looks for a matching first local slot.
    For a body without local bindings it checks that the supplied slots
    cover the argument reads. Other bodies keep the general set of choices.
    A skipped specialization leaves the ordinary call available. An unused
    argument may be absent, and a missing argument still faults when read.
    This keeps the binary floating-point handlers out of the unary backend
    call in `run.machine` while preserving them for `run.math`.
  - The encoder's `encode`, `pieces`, `invert` and `bytes`, the runtime's number of a literal
    and its float encoder reach the package as `Services`, which `nums/run.ck` hands to
    `jit.setup` with the runtime's tables of operators, compound writes and steps.
  - Records have named parts. A rule binds every part it builds before it puts them together,
    so a part that does not lower fails the whole function and never leaves a gap in its code.
    `jit.place-marks` records each label at its instruction position. `jit.without-marks`
    keeps the words and unresolved jumps in order. NUMS can compile this pass independently
    of the target encoder. `jit.assemble` resolves each jump relative to its position in that
    list, so consecutive labels occupy no instruction slots.
  - Where there is more than one way, ordered choice takes the first that holds: a constant is
    one move, an inverted move, or a move and up to three keeps; an immediate is tried before
    a register. An operand is compiled once and both forms are chosen over its code, so the
    time to compile grows with the size of a function and not with the depth of its nesting.
  - A lookup in a table fails, so a construct the rows do not cover refuses the function. A
    word that cannot be encoded, or a target fact, label or template that is not there, is the
    fault `jit.broken`, a mistake of the compiler. Under `(run.refused declaration)` is noted
    the innermost category the lowering refused. A refusal outside lowering records the target,
    declaration kind, signature and body kind. A fault records the target, declaration kind and
    reason. A successful retry clears the note.
  - [Structural hints](query.md#from-a-structural-match-to-a-jit-hint) let a left integer
    literal use the immediate path with a whole parameter or local. For instance,
    `48 + x` in `start.digit` can use the same instruction as `x + 48`. For multiplication
    by a positive power of two on either side of a slot read, `pat.power-shift` gives
    the shift. The immediate template adds the shifted value to the zero register.
    Shifting by k and multiplying by 2 to the power k have identical low bits. Both
    paths apply the same final sign or zero extension. The rule also applies to a
    computed left operand with a literal multiplier on the right.
  - On both targets the runtime can
    specialize a pure return for the actual result layout, eliminate a local copy
    through an untyped slot, or fold a literal using its peer's layout. A generic
    parameter carrying a typed number can use a cached variant with a concrete
    signature. The caller still receives the conversion specified by `run.as`.
  - A node compiled at depth d leaves its value in the temp at d of its class and may use the
    temps above it; the temps below d hold values still waiting, and a call saves them beside
    the frame. Compiled code changes nothing outside its own frame and registers before it
    answers; the cells its notes write are put back when it declines, so the whole call can run
    again on frames.
  - The AArch64 whole-number bank uses X9 through X15 and X17. X16 stays
    available to the templates. X17 holds a temporary only between calls.
    The eighth temporary can supply the final argument or take the result
    of a nested call. At most seven earlier whole-number values need saving.
    The frame keeps its existing spill offsets. The compiler checks the
    depth against both spill regions before emitting a save or reload.
    A refusal at a depth beyond both banks records the expression, depth
    and both register lists in `jit.register-pressure` beside the declaration.
    See `run.refused` and the fallback query below.
  Parameters and locals stay unboxed in registers for the whole call, integers and hardware
  floats each in their homes, values being computed in temps saved beside the frame across a
  call. Integers are kept at their width after every operation. Signed division
  by −1 checks the minimum word separately. Division by zero, out-of-range shifts
  and failed conversions return a [kind 5 reason](core-operations.md) through the
  same restore path as a value. A compiled caller forwards it before using the
  result register. At the outer boundary `run.resolve-attempt` restores the corresponding
  nothing or fault, including the distinction between `e.kind` and the text `"kind"`.
  A function's first call asks `run.compiler` and caches the code for that declaration.
  Both `run.attempt` and `run.on-machine` take the declaration, arguments
  and requested program. The latter resolves the active publication before
  entering native code. Pass `no` to use that program directly. An explicit
  program must equal the current one, even if it was previously approved for
  another declaration or an earlier version of the same caller. A mismatch
  faults with `e.image` before arguments reach the native program.
  On a cache hit, `run.select-publication` checks approval for the exact
  compiler, declaration and publication before comparing the era. It returns
  the current publication or passes the key, era and history to `run.code-of`
  for dependency checks. This lets Form compile the lookup independently
  of the code that publishes a replacement.
  For implicit calls, `run.try-current` uses the same approval check. The
  AArch64 service has six operand registers before the operation selector.
  A local code leaf occupies the first register, leaving five arguments.
  An empty list means no invocation was made. A native answer, failure or
  fault carries its outcome so dispatch never retries a completed call.
  Explicit requests, misses, foreign programs and wider calls go through
  `run.on-machine`. The result layout and any ABI conversion are applied
  by `run.finish-entry` before the caller sees the answer.
  `run.call-head` prepares the callee expression. A generic application
  names an instance, so the helper quotes it for lookup. Other callees
  keep their original expression. `run.call` evaluates the prepared
  expression in the caller's bindings and resolves it before the operands.
  An empty argument list needs no collection. For one argument the
  caller evaluates the operand before passing each answer to
  `run.one-argument`. This keeps choices and effects outside the tuple's
  collection scope. An empty collection stops the call.
  Wider calls bind from left to right, extending the list once per pair
  and once for any last operand. A missing answer or fault stops the call.
  In reference mode `run.enter` goes straight to frames. Otherwise it
  checks the current attempt with `run.returned?`. Form can install the
  nonempty check and status comparison together. A native value passes
  directly to `run.finish-entry`. For a miss or a nonanswer it shares
  `run.resolve-attempt` with `run.attempt`.
  Only an empty attempt requests a lookup and invocation.
  `run.machine-inputs` converts arguments in order against the signature
  using the same slot conversions as frames. A plain `int` parameter accepts
  only an `int`. The caller checks the converted count before entering code
  and preserves the distinction between an unsupported slot and an empty
  conversion. For up to eight arguments, `run.on-machine` steps a stored
  call with the current program and converted values. Wider calls build
  the operand list at invocation time.
  A float instance's machine form is the compiler applied
  to the function that returns the operator on its two parameters, and it is given only what
  its form would take: numbers of its layout, ints and integer layouts.
- A function compiles together with every declaration it calls into one leaf: the callee is
  the running function (`r.callee`), a declaration written in the call, or an entry given one
  by `run.declare`. Each has its own frame, and a call is a branch with its arguments in x0 to
  x7 and its answer in x0 and x1, so two declarations that call each other stay in machine
  code. Between declarations an argument is converted to the callee's parameter as a slot
  converts it, a whole number extended by its own sign. A callee that
  does not compile fails the whole leaf. Both emitters record the declarations
  they read, including absent targets. A program stays current within the
  declaration era. After `run.declare`, `run.code-of` compares those reads to
  live declarations. It reuses a matching program with its result layout
  and refusal information, or compiles a new version. The history belongs to
  the compiler and declaration in the running process. `ground/profile-clock.ck`
  counts compiler calls across unrelated edits, callee replacement and rollback.
  It also checks an indirect caller and a call whose missing target appears.

Both CPU backends run `run.optimize` on a declaration before emission.
It admits a single return over signed 32- or 64-bit parameters of one kind.
Parameter reads, addition, subtraction, multiplication and calls whose bodies
and arguments pass the same test are pure here. A cycle, a conversion, a
possible effect or an unknown operation leaves the declaration to the ordinary
compiler. Calls by ID go through `run.call-target` even when inlined.

Within the pass, an expression and its argument values identify a computation.
The index follows digest bits and checks the whole key. Its entries leave with
the pass. Equal addends share one scaled expression. Positive constant factors
combine only while the coefficient fits a signed 32-bit immediate. An inlined
result can add at most one operand to the weight of its inputs. Commutative
operations evaluate the side needing more registers first. Arm uses its existing
depth-indexed register bank. The x86 scalar emitter can keep a left result in
R11 across a right expression using RAX and R10. A tree needing more registers
can still take the procedure path.

For ahead-of-time preparation, call `(run.compile-unit entries)` with an ordered
list of registered IDs in a start. It returns the corresponding artifacts when
every entry has native code. The same publications serve later `run.code-of`
lookups. A restart can reuse the prepared code when that start qualifies for a
[saved image](framebuffer.md). Replacement still checks the original reads.
The artifacts describe a compilation and are never an unchecked way to install
executable bytes. `ground/nums-compiled.ck` compares execution with frames,
checks replacement after preparation and exercises expression sharing.

`run.explain-code` takes an entry registered by `run.declare`. For a native
program it returns a `nums.artifact` node. The entry stays fixed. Content
identifies the source declaration. The semantic digest covers the declaration and
the actual callees read by the compiler. For the two-parameter word functions
recognized below, meaning records the signature and operation on parameter slots.
A single return block and a direct return agree. Only a symmetric rule permits
reordering the slots. Other declarations retain their full structure.

For each compiled callee the interface input identifies its signature, the
implementation input identifies its exact declaration and the computation input
identifies its meaning. An equivalent rewrite can preserve the computation input
while invalidating code that used the earlier implementation. Execution identity
still covers the host target and program bytes. Proof evidence is checked against
the selected program, independently of semantic identity. `ground/profile-clock.ck`
compares both source forms, operand orders, repeated slots and caller rollback.

For a function with two integer parameters, `nums.word-goal` recognizes a
direct return or a one-return block with no locals. Both operands may name
the same slot. `nums.word-rules` describes wrapping addition, subtraction
and multiplication, AND, OR, XOR, AND-NOT, signed quotient and remainder,
left and arithmetic right shifts, equality, inequality and signed order.
Comparisons require a Boolean result. The other operations return integers.
The rule states whether exchanging the operands preserves the result.

For these declarations `run.machine` checks the selected compiler's answer
with `nums.word-proof`, including when the built-in compiler is selected.
The verifier checks the code kind, target, length, entry and exit sequences,
argument transfers, operation and result path. It checks the exceptional
exits for zero divisors, signed division overflow and invalid shift counts.
On AArch64 it checks branch displacements and the inverted condition of a
conditional increment. On x86-64 it checks the condition byte, widening of
the Boolean and the return tag for both register and stack transfers.
The verifier trusts the specified instruction
fragments and calling convention. A replacement needs no reference emission.
The artifact's proof input records the decoded operands and checked rule.
Each proof request checks the full rule against the verifier's operation
table and decodes the candidate again. A previous proof cannot authorize
another program. The runtime reuses the approved publication on subsequent
calls. The x86-64 block compiler indexes its own word target rules at load time.

A proof can be replaced separately for one exact declaration. Pass
`(join nums.uses-proof (tuple decl))` and the proposed receipt to
`run.declare`. All aliases sharing that declaration share the proof.
The runtime decodes the current program and compares the entire receipt.
A symmetric rule also admits a proof of the reversed goal for those same
bytes. A rejected replacement leaves the previous approval intact.
Changing the receipt advances the environment. The next lookup checks it
before publishing retained code, even when returning to a previous compiler.
A different encoding needs its own proof. Passing `no` restores automatic
proof derivation. The proof input can change while content, meaning and
execution identities stay fixed.

`ground/profile-clock.ck` tests both source forms, presents a mismatched proof
and a rule with changed operand order requirements, disables reference emission
for operand swaps and checks that the semantic id survives an accepted swap.
It presents a wrong operation, repeated operand and single-byte changes
at every position with both emitters set to the same wrong implementation.
For accepted code it compares native outcomes with Form over pairs including
the signed extremes, zero and the shift boundary. A failure must agree in
its reason as well as its status.

For other declarations the host backend supplies reference bytes. The
runtime requires exactly one matching replacement. A mismatch uses frames. The
cache key includes the compiler and declaration. The runtime records approval
of the exact publication, including its era, program and dependency history.
A changed cache row faults before native entry. These checks assume trusted
Form bindings and runtime state. They do not isolate an arbitrary Form program
with authority to write that state. Verified addition separately accepts
alternative encodings by checking the proof against the decoded instructions.

For verified addition the semantic digest names the checked sum. The installer
holds its artifact at `a64.wadd-evidence` after successful publication. A
commuted addition keeps that semantic identity while its proof input and
execution change. Rejection preserves the incumbent evidence. The evidence
describes a check and does not authorize another installation.
- `(r.cast value B rule)` compiles between integer layouts and hardware float layouts.
  The rounding and range rules are separate columns. Exact conversion checks the
  round trip. Truncation corrects a rounded magnitude that went too far. Saturation
  clamps an overflow. Integer wrap takes the low bits, including those reconstructed
  from the significand of a large finite float. Float results use the destination's
  quiet NaN. An impossible conversion answers nothing with `e.conversion` and
  wrapping into a float faults with `e.float-wrap`.
- With `run.reference` held, every call and every float operator runs on frames all the way
  down. `ground/nums-compiled-agrees.ck` runs each of its cases that way and as machine code
  and answers the cases whose outcomes differ:
  - every class, int and Bool among them, as result and as parameter, over six shapes: the
    parameter, a sum, an equality, a bit and, a ternary, and a local of the result's class;
  - each kind of value, a number, yes, no, a typed integer, a float and a NaN, passed to each
    class;
  - literals on the right, and on the left for addition, subtraction and multiplication,
    powers of two in both orders, NaN, the infinities and −0, and a product nested twenty
    deep. On AArch64 the encodable examples also have to produce identical native code
    in either order for addition and multiplication;
  - every operator on six integer and two float layouts through a call of a second function
    that takes its arguments swapped, over fourteen boundary values on both sides;
  - every cast between nine layouts by each rule over the same values;
  - thirteen edges, among them returns between widths, a continue in a do loop, a literal
    beyond 64 bits, an argument that changes a local, and a nothing as a condition and as an
    argument;
  - the encoder, against the rows and recipe it replaced, kept in the program as its
    reference: every instruction row with each field at its smallest and largest value, one
    past each, every condition and four operands that are no field's number, with one operand
    fewer and one more; every inversion, the pieces of eight constants, the bytes of two lists
    of words and the target's facts. Two encodings agree when they give the same word, both
    refuse or both fault for the same reason.
  Every outcome must agree and every planned encoding must be compared. Both targets
  exercise rounding boundaries and raw floating-point bit patterns. The trace must
  be empty after those calls. A separate wrong-arity probe must then leave its exact
  decline record.
  `ground/nums-compiled.ck` runs fib on frames
  to 15 and as machine code to 30, Newton's root of 2 in binary64, a harmonic sum to 1,000 in
  binary32, and the area under x² by 1,000 rectangles, each a call of a second declaration,
  cast to an integer by nearest. A quoted declaration compiles into the same leaf.
  Two reads of `r.callee` in one equality identify the same declaration. The
  comparison checks both the result and the presence of native code.
  Both backends compile a balanced sum with 128 calls and an internal
  eight-argument recursive call whose final argument calls a helper. AArch64
  also checks the refusal when a deeper expression needs another register.

If NUMS still needs frames during ordinary execution, `run.signal` records the
phase, declaration, inputs, reason, host and declaration epoch in the region.
The [fallback query](query.md#find-calls-that-still-need-native-work) reads
compilation misses, argument failures and runtime declines, including nested
float operations. Explicit reference execution is excluded.

## BML and its BMF character cursor

The BML productions are numeric nodes in `nums/bml.ck`. Each production refers to other
productions by number. The BMF cursor in `bmf/cursor.ck` serves both those productions
and the rules a BML program declares inside `syntax { … }`. The language-specific terminals
and the translation to NUMS live in `nums/bml-reader.ck`. Its `bml.terminal-matcher`
returns the callback BMF invokes with the expected terminal, input and position.
An ASCII literal whose first byte differs from the next scalar fails before it is matched.

What a reading has learned about a place belongs to that reading. `bmf.learning` opens a cell
for it and lets go of it when the reading answers, refuses or faults; a reading begun inside
another has a cell of its own. The cell holds the end of whitespace and comments, and the
outcome of a rule by position: its answer with the end, or that it refused. A rule asked again
at the same place takes that outcome, so nested calls that are never closed cost what their
length asks. `bmf.kept-of` says of a grammar which rules may be kept: those under `bmf.once`
that cannot come back to themselves at their own place. What a rule gives there depends on the
rules already open around it, so it is matched each time, as are rules with several answers.
`bmf.match` keeps nothing and is the reference: `ground/store-bounded.ck` runs both over
grammars whose rules lead back to themselves.

### Parse items and the search protocol

`bmf/items.ck` is a NUMS package of declarations. `bmf/cursor.ck` loads the package and
its execution support. The package runs independently of BML. The JBMF `ParseItem.match`,
`next` and `undo` protocol appears as one method, `bmf.match-item`. Its receiver is the
item. Its other parameters are the parser, the input units, the cursor position and the
active rule path. Each answer is a pair of captured nodes and an end position. Asking for
the next answer resumes Form's choice point. Failing back over the answer restores trailed
writes. `bmf.match` exposes those ordered answers. `bmf.run-stream` selects the first
complete rule result.

A bounded repetition declares three members, an element and two integer bounds. Its
three-hole constructor template builds the value `(bmf.between element lower upper)`.
Its method invokes the repetition algorithm shared with unbounded repetition. The algorithm
tries another repetition before yielding the current match. It visits the child's answers
in their declared order and carries each answer's captures into the recursive call.
The range terminal declares its bounds and implements its own method. It reads one
input unit through `bmf.at` and emits its value when it falls within the closed
interval. The same accessor reads a scalar from a vector or an octet from a packed leaf.

A grammar can declare its own `b.object` with `(b.interface bmf.item)` and a typed
`b.method` for `bmf.match-item`. `nums.construct-value` constructs the immutable value
from the declared fields and constructor. Sequence, branch and exact-string nodes take
variadic fields. An operand can be an item, rule number, terminal word, literal or formal
slot. `bmf.external` passes an application's terminal value, input and current position to its terminal matcher.
`bmf.match`, `bmf.walk` and the repetition recipes take this operand union. Registration and
execution use the same `bmf.match-key` recipe. A rule number selects the reference matcher,
an entry selects its own matcher, and a composite selects its blueprint's matcher. The parser's
terminal handles an operand whose match key has no binding. A bound matcher owns its answer
stream, including an empty stream.
`ground/bmf-items.ck` gives a complete example of a grammar-owned class.

The NUMS reference in `ground/bmf-reference.ck` pairs a spelling with its capture tree.
For two items, sequence takes the ordered product of their paths and branch appends their
path lists. Filtering those spellings against an input prefix gives the expected captures
and end positions, including duplicate answers. `./ck run ground/bmf-sweep.ck` reports the
planned count, the count each evaluator completed, and each differing case with its expected
and actual answers. `make check-full` requires complete agreement for the generated cases.

### Execution of a search declaration

Bulk proof passes can prepare the current search bindings once. After loading
the session libraries, step `nums/prepare-search.ck` and evaluate
`(outcome (step (nums.prepare-search work)))` with the expected number of
declarations. The plan skips small batches and other targets. On AArch64 it
compiles the missing workers together. The answer names each installation or
decline. A decline leaves the Form recipe in use. The outcome releases temporary
compiler bindings. Installed code belongs to the binding and survives rollback,
so prepare again after replacing the search library. Ordinary package loads
need no preparation.

During a prepared proof pass, `nums.together` combines the kinds of two
branches and `nums.said-only?` checks the current declaration of a call
target. The compiled worker reads that declaration on each use. Replacing
a template with a function can change what a call proves. Rolling back
the replacement restores the previous answer. The recursive inference
and settlement recipes still use the current arithmetic bindings.

`nums.places-known` enumerates parameter numbers starting at zero. The
signature stores the result first, so parameter i reads position i + 1.
Each parameter contributes a kind row and a proof row. The proof
is `no` for an unchecked argument. A checked list uses the outer
list kind in both rows. Empty and result-only signatures contribute no parameter rows.
The prepared worker uses this same traversal. The arity and position now
use `wadd` instead of per-parameter `wsub`. Other uses of subtraction, including the
argument lookup in `nums.settled-parts`, still consult the current binding.

`nums.known-kind` reads the first binding for a local or parameter. In proof
mode it looks up the proved key, so an unproved inner binding can shadow an
outer proof. The same lookup serves walked and compiled searches. Preparing
it separately leaves the recursive kind rules free to call the current
integer operations.

`nums.callee` and `nums.call-kind` use `nums.base-of` to find the name of
an applied call. Only a well-shaped application supplies a base. A plain
function gives its signature directly. A bare template keeps its signature
but gives no result kind until applied. Each lookup reads the current
declaration, so replacement and rollback reach both questions together.

`nums.declare-prefix` writes new and unchanged declarations in order. It stops
before the first replacement. The loader withdraws obsolete methods and retires
affected proofs before writing the new shape, then resumes the prefix. Both
paths use the same reversible declaration cells.

A package has the blueprint `(b.instance b.package r.search)`. Each `r.type` associates
a resolved identity with its declaration. Loading declares the whole package before
installing methods, so one declaration can refer to another by id. `nums.load-search` takes
the package and the evaluator for its methods. With `nums.search-direct`, the body stays
as NUMS. Form visits the selected expression at the point of use with the caller's slots
and cut scope. With `nums.search-function`, the loader specializes the same operations for
the whole body once. This is the default for a package loaded by `step`. Both modes share
the operation table in `nums/search.ck`.

`nums.index-methods` in `nums/classes.ck` maintains the owners of each method.
Declaration withdraws a replaced class's old implementations and its place in
each owner list. Installation registers the class once, after its parts and
interfaces have been checked. Both changes use reversible cells. A search
that backs out restores the previous methods and owner order.

At startup, a blueprint can already have an older object in its declaration
cell. The loader reads the class package beside the blueprints so the linker
includes it in a self-contained image. If the helper is unbound after loading
the lowering rules, the loader
compiles a provisional binding from the same
`nums.index-methods` definition into the layer that declares the blueprints.
This makes withdrawal available before the full class package is installed.
`ground/nums-types.ck` exercises this startup case and checks replacement,
dispatch and rollback with both evaluators.

Direct execution can reuse the lowering of one selected expression. The key
contains the expression and its slot layout. The stored step identifies the
rule and its value. Each use checks approval of that exact record and compares
the live rule. A changed rule runs through the ordinary dispatcher. Restoring
the previous rule makes its step usable again. Nested expressions stay delayed,
so each consults its own rule when selected. Calls with computed targets and
binary operations that can consult a constant reducer still lower on demand.
Dependency collection during installation bypasses this cache.

Special handlers for slots, calls, members, literals
and constructors are held under `(nums.search-op blueprint)`. The signature and locals determine
the places available to `r.parameter` and `r.local`. A scoped `r.local-decl` binds a
value for its body. `r.choice`, `r.fail`, `r.commit` and `r.all` use Form's search. `r.throw` faults with its
reason, and `r.outcome` is the try: it answers a list of `node` and its part's answer, or of `fault` and the reason, as
Form's `outcome` does (a writer writes it with the try of its language, `attempt` in each runtime).
`r.make` constructs a value for each combination of its field arguments. When a constructor
copies consecutive trailing fields from the same argument at their original positions, the
builder receives the source and shape once. Each copied field checks against that same shape
argument, so generated code can reuse its handle. Earlier arguments
keep their evaluation order. The builder reads the copied fields in order and checks each index.
`r.lambda` is a function written where it is used: its parameters are locals, and it keeps the values
it reads from around it. `r.last` answers a value and says whether it is the function's last one, so that
nothing after it is asked for. Both are lowered in `nums/blueprints.ck` and written by the language rows
`write.lambda`, `write.lambda-one` and `write.yield-end`; `spec/linq.md` shows them at work.
The grammar package and the class installer in `nums/classes.ck` use this same representation.
The ordinary NUMS frame engine serves procedural functions.

### Optimizing generated Form plans

The NUMS search compiler uses the same AnTT face reducer as kernel replay.
It fixes the left operand of a meet or union to each endpoint and leaves
the right operand symbolic. These results determine which arm returns a
constant and which evaluates the right operand. The compiler specializes
a lowering only when its derived template matches the installed blueprint.
A known Boolean condition leaves only the selected arm in the plan. A
single-arm choice retains the cut boundary. Dynamic conditions preserve
operand order and short-circuit behavior.

When both operands are integer constants, including literal leaves, the compiler tries the
bounded natural evaluator used by Lean replay. The operation and its
installed lowering must both match. Negative operands, a negative
difference, overflow and zero divisors keep the original operation.
A folded comparison can select an arm of a conditional. A constructor
with a fixed shape and only literal or quoted fields becomes a single
quoted value. For a fixed shape with one field read from an argument or
local slot, a truthy value lets the returning recipe build the record
directly. A false or absent value takes the original builder so delayed
execution keeps its failure reason. Dynamic shapes retain their checks and dynamic fields
retain their ordered combinations.

Literal leaves take part in equality and negation so that the AnTT-derived
branches can select an arm after folding. The Lean replay evaluator also
reduces natural bitwise AND, OR and XOR. For the installed comparison
templates the compiler emits primitive comparisons when evaluation order
is preserved. Reversing two dynamic operands keeps the original helper.

Both evaluators prepare a zero-argument body of fixed constructors, literals and leaves
as data once, while the standard constructor and literal handlers are installed. Other
direct expressions stay delayed. Preparation costs are measured separately.

### Explaining a generated plan

After a package installation, pass the complete function node to
`(nums.explain-plan fn)` in the same compilation environment. The function
comes from `nums.package-bodies`. An absent or stale cache entry gives no
answer. An unapproved cache row faults. The explanation does not install a
plan, repair the cache or run the generated recipe.

The compiler replays the lowering with observation enabled. It requires
both the generated recipe and the complete sequence of rule reads to equal
the approved row. It restores the previous observation state before checking
that equality. The result is a `nums.plan-replay` containing the declaration,
the recipe, the content ID of the ordered reads and the completed steps.
A repeated source node can occur more than once. The positions distinguish
its occurrences in this replay.

Bind the result to `replay` and keep it with `(note "plan" replay)`, or
write it as a node with `bin.write`. Then ask through either view.

```sh
make ask Q='region("/ck.name") cell("plan") inspect-plan {.when .step, .who, .how .operands, .how .emitted}'
make ask Q='"plan.ck" open inspect-plan {.what .value, .how .begin, .why .basis}'
```

The interval from `how.begin` through `when.step` includes nested work.
Use `how.substeps` to follow just the direct children, in completion order.
Each number is a `when.step` in the same replay. A reducer and its enclosing
operation can emit the same value and still have different positions.
The links describe compiler calls, including work a fold discards.
They do not establish runtime data flow.
The final step relates the entire function to its recipe. The rule key
identifies the handler. The reason carries content IDs for the handler
when present, the function, the plan and the reads. For a natural reduction,
`why.basis` names the evaluator, its content ID and the primitive. A rejected
fold can leave the original operation in the output. For a specialized branch
the basis records the matched template and both endpoint results. AnTT meet
and union supply the results for conjunction and disjunction. An ordinary
conditional uses its two arms directly.

The order describes the compiler replay. It cannot establish which arm ran
at execution time. A stored replay is a claim. Reflection checks the record
shapes, indices, interval nesting and final recipe. Only the compiler
with its live environment can repeat the comparison against an approved cache entry.

`make bench-plan-replay` checks the package registry. It compares installation
and reuse with fresh compilation and checks each replay against the fresh
plan. The replay interval includes validation. Ordinary compilation does
not collect the observations.

### Reusing plans during a build

`nums.plan-revisions` takes a list of ordered function lists and a timing flag.
Call it within one compilation environment. It returns one `nums.plan-version`
per revision with plans in input order, the positions it compiled and the
elapsed nanoseconds (zero with timing off). `nums.executable-key` takes the
same inputs that determine the eager recipe in `nums.search-plan`. It keeps
the full return block, signature width and local count. Types still belong
to the declaration and its entry guards. A change to lowering that reads
more declaration fields must also extend this key.
The compiler compares adjacent revisions by position. Within one call it
carries forward the plan and compilation origin of each identical function.
Moved or changed declarations go through lookup again, even when a signature
change leaves the executable key intact. This gives each alias its own
source evidence. The first revision still checks retained lowering evidence
when installing. Standalone planning clears occupied keys before compiling
each distinct executable once and restores the table on return. A direct call by entry keeps the entry in the plan.

`nums.revise-search` takes an ordered list of search packages and the trusted
content digest of that list. It checks the digest and requires the same ordered
interface throughout the history, including method signatures. It builds the interface from the
first package and checks each changed declaration against that original
position, including intermediate revisions before a rollback. It compiles
the history in one environment and installs the last package through
`nums.load-search`. The loader rebuilds the entry guards and binds callers
and callees in one layer. The temporary table supplies only locally compiled
plans. The caller chooses the authorized history, including its head. A digest
alone cannot establish that a program meets a specification or that the head
is newer than another one.
The loader holds the accepted history id at each declared entry. Within
that environment the ordinary search loader refuses a package that would
overwrite a protected entry. A later revision must repeat the same history or
extend it by one package. Rollback appends a previously checked package.

Installation also reuses plans across requests in the same running image.
After registering the lowering rules, `nums/revisions.ck` records the eager
evaluator in the `nums.lowering-plan` cell. The package loader routes that
recipe through the shared plan table. A direct evaluator, a replacement
recipe and the revision installer's own evaluator keep their normal paths.
Early bootstrap uses fresh lowering. Calling `nums.search-function` itself
still lowers from source and serves as an independent comparison.

During ordinary lowering, `nums.search-operation` reads the live rule
directly. Replacing the rule changes the next lookup. Replacing the
dependency reader alone leaves that path untouched. When
`nums.lowering-reads` holds a list, even an empty one, operation lookup
goes through `nums.lowering-input`. Constant reducers use that reader in
both modes. During installation and replay the reader checks the live
rule against its approval before calling a handler. The plan
retains each read in order, including repeated operands, absent constant
reducers and the slot table when used. The folding comparison in
`ground/nums-incremental-measure.ck` changes each rule in turn and
checks the refusal and the restored result.

Each plan carries a Form recipe that checks each distinct dependency
against both the live cell and its approval. Construction clears the
markers for this plan's keys inside an `all`, then keeps the first read
of each key. A later read of the same key with a different value faults.
Leaving the search restores any markers the caller held. The ordered
reads, including repeats, remain the evidence for independent replay.

An absent rule requires an absent or false approval.
Revocation invalidates reuse even when the rule is unchanged.
The same check applies to ordinary plans and kind tests. A miss searches
earlier versions before lowering again. Rollback can reuse the original
version. A local approval covers the key, inputs, plan and previous
versions. An unapproved cache row faults. Each complete
function keeps a reference to each approved row it used. Rollback restores
the earlier explanation before another installation. An unseen function
cannot obtain replay evidence merely by matching a stored executable.
Replay lowers the requested function again and keeps its own declaration
and final lowering step. The package still supplies the owner, method,
path and edition. Calls and return values are never memoized here.
A fresh process reconstructs these plans from the authorized source.

The bootstrap interns the emitted operations by blueprint and children.
Two identical fragments therefore share a node even across different
recipes. Lowering checks the operands in their own slot layouts and
records the applicable rules for each recipe. No separate fragment table
can authorize code. Each use still executes the read. Replay visits each
occurrence separately, including two uses in the same function.
The standalone timing operation keeps its own temporary index so a
previous installation cannot warm a first build.

The compiler shares the recipe for assembling a value across expressions
of the same arity, constructor operation and slot table. It still lowers
each field from its own source. A direct call to a named entry lowers its
arguments in order. The first local follows the parameters and uses the
same slot table as later locals.

To create an installation, load `nums/history.ck` and call
`nums.initialize-search directory` once with a private directory. This step
needs no compiler. For publication and restart, `nums/checkpoint.ck` loads
the same history operations and the compiler. Initialization refuses to reset an
existing installation. It writes and reads back the empty selector at
`HEAD.init` under the directory lock, then creates `HEAD` with a hard link
that fails if the name already exists. The directory must support hard links.
After an interruption before the link, retry initialization. After the link,
`HEAD` is complete even if the staging name remains. The empty head
authorizes no compiler.

`nums.publish-search directory packages expected` takes a history and its
independently approved digest. Under the directory lock it checks that the
history repeats the approved head or extends it by one revision. It checks
the packages in an isolated scope and writes their canonical numeric source
under the full digest. After verifying the stored bytes, it replaces HEAD by
atomic rename. Publication returns the owner's receipt, the pair
`(tuple directory expected)`. Keep the latest receipt separately from
the installation. A crash before the rename leaves the previous head
in force. If the head changed before the receipt was saved, repeat the
approved publication to recover the receipt.

`nums.resume-search receipt` compares the receipt with HEAD under the
directory lock before loading a package. It checks the selected history,
compiles only its active revision and restores component dispatch. A
stale receipt or a restored older directory fails before compilation.
The owner supplies the current receipt. Restoring both the receipt and
the directory to the same past state defeats this check. The lower-level
`nums.save-search` and `nums.restore-search` operate on a single object
with a supplied digest.

For a compiler installation, load `nums/checkpoint.ck` first. Hold the
receipt at `nums.boot-directory` before loading `nums/run.ck`. The
installed compiler starts without its source checkout. With no installation
configured the source bootstrap loads `nums/compile.ck`.

`make identity-restart` interrupts a staging write, races two edits from
one parent, checks the winning digest, refuses stale and damaged records,
and appends a rollback. A fresh process checks that the edited function
has an approved plan equal to fresh compilation while active and has no
plan after rollback. A separate probe substitutes an unapproved literal
handler. With a current receipt the compiler identifies the rejected rule
before calling it. A stale receipt fails before the compiler reads that rule.
The restored compiler builds and runs native addition in a tree without
`nums/compile.ck`. A compilation report carries no permission to execute
a retained native image.

`make bench-incremental` compares the plans for every tracked search package
with fresh compilation and checks a repeated package installation. It measures
a repeated input and a revision with the
first body replaced in each executable package. It checks which positions
were compiled and fails on any difference. Timings exclude loading the
packages and running the resulting plans.

`make bench-revision-runtime` runs the package fixtures through an edit and
rollback. A leading `+` on the file stream selects this mode. For each fixture
the benchmark appends an unused integer local to the selected function. It
checks the exact compilation positions, compares both resulting plans with
fresh compilation and runs each against the ordinary eager answers. The
revision column times execution of the edited plan. Direct execution and
clean package compilation retain their usual columns.

Ordinary package and revision runs use unwrapped plans. Request a
recording by setting `NUMS_ARCHIVE` to a fresh file path. Both targets
then verify and save the baseline, edit and rollback in that file.

`make -s bench-provenance` compares each raw compiled invocation with
the unselected invocation prepared by NUMS. Each side runs 128 times
per fixture. The comparison requires equal invocation nodes and equal
answers. Set `NORMAL_FIRST=1` to reverse the order. Across alternating
runs, compare the sum of `normal_ns` and `selection_delta_ns` with
`raw_ns`. The delta charges selection once per fixture. The comparison
excludes compilation, package discovery and the shared input setup.
A negative delta is possible at clock resolution.

For fresh calls run `make -s bench-invocations`. The reference quotes the
plan and current arguments for each execution. The route reads the current
arguments and observation flag on every call. Each side receives the same
fixture inputs. The benchmark checks a recording and the next ordinary
call against the original invocation. Compare `raw_ns` and `routed_ns`.
`route_setup_delta_ns` measures the extra one-time preparation. Reverse
the order with `NORMAL_FIRST=1`.

`make -s bench-recording` compares fresh invocations with an active batch
on the same fixtures. The clock stops before projecting the receipts.
Each indexed receipt must match the corresponding delivery. The check
also compares zero-capacity recording and a route prepared for a different
width against the original call, then returns to ordinary execution.
Use `NORMAL_FIRST=1` to reverse the measurement order.

`make -s bench-route-coverage` builds a route for every compiled body.
It supplies distinct argument values at the declared width and requests
zero repetitions. The retained invocation must match a call built
independently from the plan and quoted arguments. The `checked_routes`
column measures construction. The `fixtures` column counts execution
cases and `fixture_sites` counts distinct bodies invoked by those cases.

For remaining sites the check recognizes simple returns built from
leaves, literals, parameters and fixed record constructors. It computes
the expected value from the source with distinct argument markers, then
compares ordinary and recorded execution with that value. The
`generated_sites` column counts these additional bodies. These probes
exercise argument placement and construction with synthetic data.
Other bodies receive only the construction check. Packages without
bodies still pass through resolution, compilation and reuse.

`make -s bench-body-execution` retains those two checks and directly
invokes every remaining body. Each row names a package and its local
site index. Compare the site and plan digests before comparing rows
across changes. The site digest includes the position in this edition.
Packages without bodies appear in `bench-route-coverage` only.

The Form probe in `nums/plan-probe.ck` indexes declarations, functions
and methods from the packages under test. It runs compiled dependencies
and chooses methods by the receiver's blueprint. Explicit type arguments
on a call and its receiver pass through `nums.applied` in separate steps.
The method retains its own template while the receiver binds its parameters.
The probe uses Form library bindings for the JSON reader, lens, compiler
and region layout. When a dependency needs a fresh interface test,
the probe runs the compiler's own lowering and, when revisions are
active, its guard cache checks. The Metal host, Metal batch and PostgreSQL packages
are loaded through `part.load` so requests for bound recipes can build
closures from their actual implementations. Loading a package supplies
bindings. It gives no additional permission to run a native leaf or
contact a database. The probe indexes constructors alongside methods. Each invocation gets private writes with Form's hold and note
behavior. Reads also see the source declarations and existing cells.
The probe can allocate up to 64 KiB of rooms per attempt. The three
executions of one input share allocation identities by ordinal, kind
and size. Each execution must acquire its own access to each room.
For DEFLATE and other callers that address the rooms area by offset,
the probe maps the entire access back to one live allocation. It uses
the room token so writes roll back with the attempt. Room headers,
padding, adjacent rooms and allocations from earlier attempts grant
no access. The Git inflate fixture checks the decoded byte.
A fixture can lend a buffer for its exact argument tuple. The probe charges
its size, checks the bytes after the last store and verifies that
rollback clears them.
Controls check rollback, fresh reads, foreign tokens and the size limit.

The x86 emitter and rendering helpers come from the named recipe
bindings in the stored Form libraries. The editor can read the complete
Python language table. The probe checks the path and content identity
and accepts only the corresponding stored nodes for decoding. Range
requests, peer requests and file writes remain blocked.

The probe checks the native region lookup against the address in the
region header. Only that exact leaf with zero arguments can run inside
the probe. The effect comparison identifies the region by role.
An unavailable operation such as host I/O blocks that attempt. Calls
have a higher limit for explicit inputs and a smaller increase for
zero-argument bodies. Plain calls to template functions and methods
use `nums.applied` to supply omitted type arguments before lowering.
Ordinary attempts stop at 65,536 steps. A concrete specialization or
a retry after exhausting indexed dispatch gets a threshold of 2,600
dependency calls and a ceiling of 196,608 steps. The room and result
limits stay fixed. The compiler setup comparison uses the AAPCS64
service recipes from `nums/run.ck` and its arithmetic, compound and
increment rules. Only this supplied plan and argument pair can use
8,192 dependency calls within the same 196,608 steps.

On AArch64 the probe uses the parameter homes and frame of a real
two-argument addition to exercise assignment, increment, clipping
and casts. Frame construction borrows the integer family inside a
backtracking scope and checks that the previous cache state survives.
The probe checks a move instruction against its encoding. The
driver keeps the digests of the instruction list and emitted bytes,
then builds the reference after probing. Doing this earlier advances
the compiler's fresh labels and warms its tables for unrelated calls.

With both digests checked, `run.on-machine` compares the requested
bytes with the installed program before native entry. The comparison
requires refusal of subtraction for the addition declaration, then
checks native addition against `wadd` over pairs including the signed
limits. This compares a particular compiler workload. The independent
instruction and proof checks for `wadd` live in `ground/verified-wadd.ck`.

After the search, the driver runs the repository's `network.here` plan
on fresh buffers through ordinary, delayed and recorded execution.
It compares each write with a direct `uname` call and the complete
result with the unique matching platform record. The `live_host`
column carries this separate result digest. The original search keeps
its own status. Run this target in a separate process on a supported
host with trusted repository packages. It cannot isolate untrusted code.

In NUMS core, `nums.value-fits` checks typed lists element by element,
including nested lists. A `b.leaf` accepts any leaf. A `node` accepts a
composite other than a list.

The probe builds arguments from signatures, substitutes generic fields
and uses examples from fixtures. A receiver and method can select a
specific input together. An input row can also carry an expected answer.
Every supplied input must run on the selected route, fit its signature
and complete. The driver checks any supplied answer and rejects
duplicate input keys. Compare `offered_input` with
`input` to see whether the selected call used the supplied arguments.
An empty `offered_input` means the driver supplied no explicit input.
For generated arguments, a first fault or blocked call adds
profiles with a record or list example, populated collections, positive
scalars and a second width. The selected profile prefers an answer,
then an empty search. `arguments` reports whether NUMS accepted the
selected arguments against the signature. That check cannot establish
application invariants. An unchecked result needs further inspection.

For a generic interface the probe tries the first indexed template witness
when its filled interface matches the requested type. When all ordinary
profiles of a template method remain open, the probe looks up its source
by owner and method and checks it against the reflected body. It lowers a
concrete instance and tests it with the same comparisons. Only a completed
search with accepted arguments can replace the open result. The site and
plan columns always describe the original. The instance columns identify
the attempted type arguments and executable, status, input check, selection
and any blocked operation. The evidence digest includes failed attempts.
An exhausted result buffer counts as blocked. A specialized example
establishes behavior only for its chosen type arguments.

A free template function can answer with generated arguments that fail
its signature check. If the original call answers or remains blocked
with such arguments, the probe saves a continuation with the original
evidence. The probe resumes after ordinary measurements so that
specialization leaves their dependency traces intact. Only a checked
answer can replace an existing answer.
The probe checks its reflected body against the registered declaration.
For an applied union it fills the first alternative and follows the
first arm of any inner union. For parameters used by these inputs it
tries the function's example kind, defaulting to `int`. The probe uses
`b.void` for the rest and leaves nested template parameters alone.
The driver provides time inputs for earliest and latest and typed
examples for documents and timestamps. Only concrete free functions
use these examples. Comparing two integer literals reads no table rows. The result
is an expression over `b.void` with a Boolean value. An instance can
supply the result only if the arguments fit and every answer passes
`nums.value-fits` against the specialized return kind. An empty search
remains distinct from an answer. A supplied input stays on its original
plan. It gets no generated replacement or specialization retry.

If all profiles remain open after an initial dispatch limit, the probe
can retry the original plan with the larger budget. This requires
generated arguments that pass the signature check. Their digest and
signature verdict must match on retry. The longer run supplies the
selected result even when it uncovers a fault. See `extended`,
`extended_reason` and `extended_blocked_op` for that attempt. A fault
or another blocked call still leaves the case open.

Profiles with identical arguments reuse the comparison within the
same body, plan and budget. Each distinct attempt checks the invocation, operands and body entry.
The probe compares the compiled plan, delayed lowering and a recorded
route, including the bounded result, dependency calls and cell effects.
The recording retains the original invocation and capacity. For nested
component calls the delayed path looks up the source declaration and
resolves the function or method again. Within the loaded registry it
caches the lowered recipe by declaration, owner, operation and applied
receiver. A control replaces an indexed x86 callee, checks both results
on disagreement, restores the entry and verifies the next invocation.
The paths share argument collection, receiver recognition, library
bindings and compiler operations. Agreement alone cannot establish that
the program meets its specification. Missing entry, step exhaustion,
disagreement or a failed negative control faults the run.

`fixture` and `generated` identify the earlier checks. For other sites,
`real` indicates dependency execution and `isolated` indicates no
observed external call. `first_issue` and `blocked_op` describe the
initial attempt. A `refusal` requires a matching reason from the ground
expectations. Report these separately from answers, empty searches,
faults, blocked attempts and bounded prefixes (`full`). `steps` counts
instrumented steps in the selected compiled call. The evidence digest
covers all input profiles. Use `bench-shared` and `bench-invocations`
for ordinary execution timings.

`make bench-revision-control` runs each edited plan twice and checks the
answers for agreement. It times the unrecorded control first (a leading
`-`). Set `RECORDED_FIRST=1` to reverse the order (`=`). Compare
`control_ns` and `recorded_ns` over alternating runs. The timer covers
execution and capture. It excludes
flattening, projecting reports and writing the archive. Time the whole
`?` command separately to include those costs.

Startup builds common argument positions once, reads the blueprints once
and specializes conditionals before lowering the class library. Argument
and result guards are assembled directly. The compiler still checks caller
slots against the signature, including positions outside the cached range.
For parameters zero and one, `nums.search-child` checks the signature and
quotes its own first or second argument node. Quoting `tree` or `layout`
preserves the position without evaluating its value. The compiled agreement
check compares these positions with independently encoded arguments and
checks the exact fault at the signature boundary in both modes.

### Which dependency changed the execution?

Run `make -s identity-execution` to follow `network.remarks-asked` through
query construction, publication, restart, an edit to `network.asks`, a second
restart and rollback. It prints the execution and answer digests separately.
The first observation has index zero. A control takes a proof-cache write
from the trace and primes the next call with it. The query must agree and
the first difference must be a read of that cell. The nested edit must
change the query while keeping the caller and its arguments fixed.
The test constructs a typed query locally. No database is contacted.

In a loaded NUMS component environment, load `nums/history.ck` and use
`(call (nums.identify-call) registry site args)`. The registry has one
`(list path package)` per package. Select a site from
`(nums.body-sites package yes)` and supply the complete argument list.
The returned recipe runs in the caller's binding environment. Keep that
environment with one registry. Preparation is shared across calls.
Changing registries requires a fresh process to avoid using cached
declarations from the previous one.

The result is a `nums.execution`. Its content ID includes the owner,
method, body, lowering proof, probe implementation, host ABI, compiled
plan, inputs, ordered observations and answer stream. The request omits
the position in the package. Nested dispatch records the invoked name,
evaluated arguments, source declaration when available and selected recipe.
Cell reads retain their result, including absence. Private writes retain
the operation, key and value. Room observations use local allocation
numbers. The existing body census keeps its original trace format.

Use `(nums.execution-steps receipt)` for chronological order.
`(nums.execution-change left right)` returns `no` for agreement. It checks
the request, plan, arguments, events and answer in that order. For an
event difference it returns the index and both `nums.execution-step`
records, with `no` on an exhausted side. The first item of a step is
the operation. A dependency call, a read and a write have different
meanings even when their arguments share a digest.

Use a dedicated directory and keep the approved version ID independently.
`(nums.initialize-execution directory)` returns the first parent.
`(call (nums.publish-execution) directory parent registry site args expected)`
runs the call and requires the expected execution ID. Under the directory
lock it rechecks the parent and reads back the stored version before
advancing the head. It returns the new version ID. A version contains
its parent, receipt and registry. `(nums.open-execution directory expected)`
checks the pinned current version. `(nums.execution-at directory ancestor)`
checks a historical version by its ID. Rollback publishes the ancestor's
registry and expected execution under the current parent. The recovered
execution ID can agree while the history advances.

This is an on-demand check for bounded component calls. Direct, delayed
and recorded execution must agree. The observer deliberately uses private
writes. An execution receipt cannot attest to a remote commit, a network
delivery or effects outside its observation boundary. Restart still needs
the Form runtime and the same library environment. A stored version
contains the whole registry, inputs and observations. Keep it private.

### Did the external change commit?

Run `make -s identity-postgres` as an unprivileged user with PostgreSQL
server and client tools and `uuidgen` on PATH. It creates a private cluster
on loopback and uses a restricted login for Form. The test opens the pinned
remarks execution, checks the query against a fresh call, lowers it to SQL
and uses it to check the inserted remark before commit. A separate client
observes the tables. The published file holds the query and request ID.
Credentials stay outside the journal.

Keep one private journal per owner and a stable scope per destination.
`(nums.effect-request scope command execution action)` separates the
logical command key from the fingerprint of the actual execution and
action. A changed binding under the same command is a conflict.

Use `(nums.effect-prepare journal request)` to store an immutable intent
before handing work to another process. Keep its ticket with the owning
command and direction. `(nums.effect-resume journal scope command ticket)`
derives the expected key from the requested scope and command, then checks
the ticket and stored request. Use a trusted scope and command to select
the work. A ticket carries a key and request ID, never credentials. The
journal itself can contain sensitive SQL and values.

For a file that follows a transaction, wrap the action before preparing
the request with `(join nums.effect-projection (tuple contract payload))`.
After the database confirms its state, `(nums.effect-projection request result)`
checks the result belongs to the parent and derives the file request
from the saved payload. Use the confirmed state to choose publication
or withdrawal. A reversal before first publication writes only a withdrawal
marker. A missing file with a recorded publication needs investigation.

The live test interrupts two commands between commit and publication,
restarts PostgreSQL and takes the execution pin and instance file offline.
It swaps tickets, cancels one command before publication and finishes
the other. Independent reads compare the surviving row versions across
retries. Recovery still requires the adapter, a connection and the
journal. The owner can reopen the session without individual tickets.

`(call (nums.effect-transaction) journal request reversing adapter)` records
intent before beginning work. Pass the same direction again after an
interruption. The adapter identifies its request. It claims or inspects the
key, applies or compensates when needed and verifies the result. The reply
holds the request ID, state, movement and receipt or diagnostic. An
uncertain commit needs reconciliation against the destination before
reporting success. A refusal carries the observed claim and abort reply.

* `data/postgres-effects.ck` takes an exclusive live connection and a
  trusted request. The action holds the adapter ID, apply, compensation
  and verification statements, their bindings and a destination ID.
  The database checks the destination, serializes the key and stores its
  outcome in the business transaction. Keep the ledger with the data
  through backup and restore. Compensation is a new transaction. The
  example compares PostgreSQL row versions to protect intervening edits.
  For long-lived data use an application revision that survives restores
  and transaction ID wraparound.
* `(nums.publish-artifact directory request reversing)` makes a file adapter
  for a private directory with cooperating writers. It rechecks the old
  bytes under the directory lock before atomic replacement. Withdrawal
  leaves a marker. A retry can reconcile the file after database recovery.
  The database and file commit separately.

This protocol covers process restarts with intact storage. It needs a
destination that remembers commands. It gives no delivery guarantee for
arbitrary network sends or host power loss. Existing database calls opt in
by using the adapter. The exercise uses a dedicated schema.

### How does an owner recover pending files at startup?

Load the network environment and NUMS history. Open the owner's connection
with `(call (step (read (file "data/postgres-start.ck"))) target journal output)`.
The target is a parsed PostgreSQL source. The result holds the live link
and a list of recovery events. Use the link for the session and close it
with `network.shut`. Use one private journal and output directory per
ledger. Ordinary connections have no recovery authority.

The schema in `ground/nums-live.ck` gives the ledger a nullable `pending`
request ID, a format check and a partial index. Projected writes and
compensations store that ID within their business transaction. An
existing database needs this schema before opting in. Keep the matching
adapter version with the journal. A deployment must finish outstanding
work with the adapter pinned by its requests.

The opener scans pending commands in key order, one page at a time.
`nums.effect-dispatch` opens each local intent by key and ID. It reports
unavailable intents and incompatible adapters and continues to later
commands. `nums.effect-deliver` locks the ledger row, checks the
destination, fingerprint, current state and local reversal receipt,
and verifies the business row. It publishes or withdraws the file
under the directory lock before clearing the pending ID in PostgreSQL.
A competing owner can find the command already settled. Recovery never
submits a business write. Retrying a lost acknowledgement compares the
file bytes before replacing anything.

Inspect the returned events for pending and uncertain outcomes.
Coordinate restores across the database, journal and output.

### How does an open owner recover new work?

Use the session returned by `data/postgres-start.ck`. Its fields are the
work link, startup events, owner binding and destination ID. The binding
covers the endpoint, user, transport settings, directories, live link
and destination. The destination ID identifies the single nonempty
instance row in `public.nums_target`. Keep it stable across restarts
and distinct across deployments. The binding excludes the password.

```text
(call (step (read (file "data/postgres-watch.ck")))
  target session journal output waitMillis observer)
```

The result is `(list status currentSession)`. Use the returned session
for subsequent work. A disconnected link is retired. If the observer
stops during replacement, the session can be `no`. Close only a returned
live link. The observer takes `reason events currentSession` and returns
whether to continue. A callback that uses the work link uses the
current session and finishes its queries and transactions before returning.

The watcher uses the unnamed statement and checks ReadyForQuery before
scanning. An open transaction returns `busy` with the caller's link.
A mismatched owner returns `wrong owner`. A replacement connection
reports the original database identity before any work is resumed.
A mismatch returns `wrong destination` and leaves the ledger untouched.

A separate listener commits `LISTEN nums_effects` before each catch-up
scan. The writer sets the pending ID and sends a notification within the
same transaction. A rollback sends no hint. A hint can repeat or coalesce.
Only verified pending ledger rows can move a file.

* `listening` follows subscription. `notification` follows listener input.
  A positive wait interval in milliseconds bounds idle waits. An `idle`
  callback allows cancellation without a database scan. Readable work
  sockets are checked for a disconnect even with no notification.
* `lost` signals listener loss. `disconnected` retires the work link.
  `unavailable` signals a failed connection or subscription. Returning
  yes allows NUMS to retry with delays from 100 to 1,600 milliseconds.
  A replacement work connection starts with a new listener and catch-up
  scan. Completed events from earlier pages accompany an interrupted scan.
* A scan error or unsynchronized protocol needs owner attention.
  Inspect pending and uncertain outcomes. After repairing a blocked
  publication, an operator can issue `NOTIFY nums_effects` to retry it.

Recovery resumes the durable NUMS command by its request ID and
fingerprint. A PostgreSQL backend, uncommitted transaction, savepoint,
temporary table or arbitrary caller statement cannot be restored by
this protocol. The watcher never resubmits a business write. Keep the
pinned adapter with outstanding work. The live comparison is part of
`make -s identity-postgres`.

### Which declaration ran before and after an edit?

`(nums.body-sites package yes)` lists the owner, optional method, source
position and original declaration in the same order as
`nums.package-bodies`. Equal declarations may share a compiled plan.
The fixture selects the body by name and uses the receiver when method
names coincide. An ambiguous match faults. Its body index belongs to this
package edition and can differ from the first slot that compiled the plan.

`make identity-audit` keeps the observations in `runtime-reports.ck`.
To inspect a single package, run the following on a private path.

```sh
work=$(mktemp -d)
printf '?model/rate.ck\n' | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck > "$work/runs.ck"
printf '"%s" open * at(1) * * [.who = model.rate-dispatch-cap] {.where .position, .when .ordinal, .how .body-index, .how .compiled, .how .arguments, .what .value at(0), .why .agreement}\n' "$work/runs.ck" | ./ck text nums/ask.ck
```

Each row contains a path, its fixture groups and the package digest. Packages
without functions have an empty list. Each group covers the original
plan, an unused local added at the selected slot and rollback. The
source position and package digest refer to the original file.
Version digests cover successive prefixes of the body lists in this
exercise. The report records the declaration at that step, plan digest,
arguments, compiled slots and elapsed batch time in nanoseconds.

The answers use the benchmark's normalizations, including the value
inside timed answers. Agreement compares them with the direct plan.
The fixture's own expectation is separate and can be missing. The
ground program compares the serialized reports with the source,
recompiled plans and execution results. A saved report alone cannot
prove execution or establish a trusted history. Keep the file private
because it contains arguments and results.

### Which invocation delivered each answer?

Each observed stage keeps its invocations in `how.calls`. Call numbers
start at zero within the stage. Answer numbers start at zero within the
call. Keep the package, fixture and stage with the pair. Equal returned
values can have different positions. The batch time applies to the
whole observation. It does not locate an individual answer in time.

For example, capture the x86 compiler and the channel fixtures. The
first query selects the first call of each search fixture. The second shows a
fault and its reason.

```sh
work=$(mktemp -d)
printf '?nums/floor-x86.ck\nshare/channel.ck\n' |
  CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck > "$work/calls.ck"
printf '"%s" open * at(1) * at(0) [.who = x64.skip-reload] .how .calls at(0) .answers * {.call-number, .answer-number, .value}\n' "$work/calls.ck" | ./ck text nums/ask.ck
printf '"%s" open * at(1) * at(0) [.who = share.channel-open] .how .calls at(0) {.status, .reason, .answers}\n' "$work/calls.ck" | ./ck text nums/ask.ck
```

For a package loaded with `nums/revisions.ck`, choose a body from
`(nums.body-sites pkg yes)`. A site includes its owner, optional method,
position and function. Use the same package edition for both arguments.

```
(let
  prepared (nums.prepare-site pkg site args selected repeats capacity)
  (step prepared))
```

With `no` or a different site from this package as `selected`, stepping
the result makes the ordinary call once, preserving search and fault
behavior. With the same site, it runs a bounded observation and returns
a batch. A stale or foreign site absent from the package faults before
execution. Prepare again when the package changes. Retain the prepared
node to reuse the selection without another lookup. This API compiles a
body in the current binding context. For guarded installed code use
`q.capture-installed` and the installation head described in
[reflection](reflect.md).

When the compiler already knows the site and has constructed the
invocation, `(nums.plan-on-demand invocation site selected repeats capacity)`
performs just the selection. Its caller supplies the site associated with
the invocation. No selection installs a global watch. An earlier ordinary
call has no saved delivery history to read.

For a compiled plan in the current binding environment prepare a reusable
call route with `(nums.invocation-route plan width)`. Width is the expected
argument count. Use `(call route args no)` for an ordinary invocation and
`(call route args yes repeats capacity)` for a recorded batch. The latter
keeps the quoted invocation alongside its deliveries. The ordinary branch
reads the argument list directly. A different width falls back to the
original invocation rules, including the treatment of extra arguments.
Regenerate the route when the plan or binding environment changes.

Load `nums/plan-reports.ck` for receipt projection and `nums.plan-call`.
Keeping report labels here lets the execution image remain numeric.

In Form, `(call (nums.plan-call) number capacity action)` runs a
zero-argument action in the caller's binding context. For a compiled plan
use `(nums.plan-invocation plan args)` to quote the plan and arguments,
then `(call (nums.plan-batch) invocation repeats capacity)`. Keep the
returned node to retain the invocation, capacity, ordered results and
repeat count. Each result uses the bounded `outcome` representation.
`(all (nums.plan-deliveries batch))` constructs numbered receipts from
those nodes without executing the plan again. The reported execution
times exclude archive projection and writing. The paired control releases
its batches. The status is `node` for a completed search with answers,
`empty` for none and `fault` for a fault, including one after earlier
deliveries. A returned `no` counts as an answer. The first answer past
capacity stops observation with status `limit` and the capacity in
`reason`. Reaching the limit can therefore run the action far enough
to produce one additional value.

The direct comparison path runs without the observer. The ground
checks the grouped answers against that run, including their order.
Replay compares the saved calls as well as the flat answers. Earlier
archives without call boundaries need a new capture for this check.

### Replaying a saved package run

Capture the node ID at the time you trust the recording. Keep it
independently of the file. For the example above, the first command
captures the ID. The second starts a fresh process.

```sh
pin=$(printf '"%s" open id\n' "$work/runs.ck" | ./ck text nums/ask.ck)
printf '!%s\n%s\nmodel/rate.ck\n' "$pin" "$work/runs.ck" |
  CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck > "$work/verified.ck"
cmp "$work/runs.ck" "$work/verified.ck"
```

The first line contains `!` and the 64 lowercase hexadecimal digits.
The next line names the archive. Supply the same ordered package paths
on the remaining lines. Only the caller chooses these files. A package
with no functions still has an edition digest.

`nums.open-revisions` checks canonical bytes, the supplied ID, the paths,
the package editions and the three stages per group. The runner then
uses those same local package nodes and its own fixtures. It never steps
a saved recipe. `nums.check-revisions` compares the opened record with
the fresh results. It keeps the original nonnegative elapsed times and
requires every other field to match. A mismatch faults before the
runner returns any verified rows.

`make identity-audit` saves the ID in `runtime.pin` and checks that
replay returns the original bytes. That local comparison measures
reproducibility. Recomputing an ID from an untrusted file cannot
establish its origin or the accuracy of its recorded timing.

### Measuring a complete package pass

Run `make -s bench-packages` for a CSV file with times in nanoseconds.
It reads the tracked node files and selects the
`(b.instance b.package r.search)` blueprint.

* **compile** lowers every function and concrete method into a Form plan.
  File reads, installation and native code generation are outside the timer.
* **resolve** measures `write.resolve` on the package with its names
  restored. Before compiling, the driver requires the result to equal
  the original stored nodes. It uses the compiled Form resolver from the
  editing path. Building the named view is outside the resolution timer.
* **direct** and **eager** each run every registered fixture sixteen
  times. [The fixtures](../ground/nums-package-measure.ck) include small
  accessors, boundary inputs and larger computations. A type-only package reports zero
  bodies and zero placeholders for the invocation columns.

The benchmark checks resolved declarations and compares ordered answers
between the two evaluators. For the timing wrapper it compares the value
without its timestamps. A missing fixture fails the run. Three digest
columns identify the raw answers, generated plans and named answers by content.
The named digest hashes the lens rendering of the ordered answers, recording
a repeated value once with its multiplicity. This keeps references comparable
when a definition acquires a new numeric identity.
The fixtures column counts distinct registered cases for that package.
The direct_setup_ns column sums the time to prepare the direct recipes.
Add it to direct_ns for the preparation and execution cost of the batch.

To compare the working tree with two local revisions, run

```sh
make -s bench-package-compare BENCH_BASE=ca587ac4 BENCH_PRIOR=e12fcf36 BENCH_RUNS=18 > timings.csv
```

Each group of six passes covers every ordering. Each version runs in a
fresh process with its own packages, bootstrap and seed. The current
compiler flags build historical bootstraps outside the timers. Changes
to the bootstrap or package mix contribute to revision comparisons.
The benchmark programs are resolved by name in each revision and
checked through the lens. The comparison requires
matching package paths, fixture counts and named answer identities. Plan identities may change.
For each pass, sum the package times in each column. Use the startup time
once per version and pass, as the same value appears on each package row.
Startup measures loading the search compiler inside a fresh process.
Compare medians of the pass totals. The individual fixtures sample runtime
behavior and do not cover every API.

`nums/classes.ck` derives constructors and method dispatch from the declared shape.
A method must have the result and argument types of its interface with the concrete
receiver in the first parameter position. The declaration stays available for a lens after
installation. In a local Java projection, the range declaration produced a two-field record
implementing the projected interface. Its compiled method and Seed agreed on the capture
and end position for eleven boundary cases, including EOF, U+FFFF and U+1F600. That
projection covers the scalar terminal and its cursor accessor.

The grammar input type, `bmf.input`, holds a scalar vector or a packed bytes leaf.
`bmf.run` decodes text into Unicode scalars and passes binary input through as the
original leaf. Matchers use `bmf.at` with a position. A binary span copies the octets
of that span, including zero and values above 127. For example, UTF-8 `é` occupies
one position in text. Its two encoded octets occupy two positions in binary and match
`(bmf.exact 195 169)`. `ground/bmf-items.ck` checks that a grammar receives the
original packed input and exercises all 256 octets through both evaluators.

The first position is zero. A choice
saves that position. Failure can return to it across a token, a comment or a newline. BML
terminals skip whitespace and comments, including nested block comments. An embedded BMF
rule sees each character, including spaces. `EndOfLine` consumes LF or CRLF. CRLF occupies
two cursor positions. `EndOfFile` succeeds at the end of the character stream.

| BMF element | What the matcher does |
| --- | --- |
| Sequence and ordered choice | Continue each match into the following element. Try the next alternative when a later element fails. |
| Optional and repetition | Optional offers the child's answers before the empty answer. Repetition extends each path first and can give characters back until the suffix matches or the minimum is reached. An empty match counts toward the minimum, carries its captures, and ends that path when the minimum is satisfied. |
| `Fail` | Resume the nearest available choice. Form restores trailed cell writes on that path. |
| `Cut` | Succeed going forward. A retry across this position ends the parse with the numeric cut reason and the saved position. |
| `Stop` | End the parse immediately with the numeric stop reason and the current position. |
| `MultiMatch(part, retries)` | Offer the first match and at most that many retries. Close the operand's choice points as its last allowed answer leaves. Enclosing alternatives remain available. |

Each match carries the characters or production nodes it captured and the position where it
ended. Sequence and repetition share immutable capture groups while a choice is open. They
deliver the groups in source order when they yield an answer. The active rule calls form a
separate immutable chain. Re-entering the same rule with the same arguments at the same
character position fails that branch. Recursion after consuming input and nested invocations
with different arguments remain available. Grammars that grow a result through left recursion
still need to express that growth as repetition or consuming recursion.

`bmf.on` associates a pattern kind with a numeric recipe in a trailed cell. The recipe takes
the parser, pattern, input stream, position and active rule chain, and yields matches in order.
A literal entry is registered as `(bmf.atom entry)`, so a terminal and a blueprint may
share the same number. An unregistered terminal goes to the grammar's terminal matcher
at the same cursor position. The caller receives that matcher's rejection reason. In
`ground/nums-lenses.ck`, an alternate range matcher accepts the character `2` through an existing word rule. Leaving the trial restores
the original range matcher and the same word rule declines that input.

Urs C. Muff describes these cursor, branch, repeat and cut semantics in *Backtracking Model
Languages* (2000), pp. 10–13. The separate immediate `Stop` follows the later kernel. Form's
scoped `first` closes local alternatives when a grammar production explicitly commits to its
first match. It also chooses the first complete parse at the public entry point.

The thesis and the original JBML grammar supply packages, interfaces, classes with multiple
parents, templates, sections, properties, declarations, expressions and statements. The
`section [form.bml]` productions cover the later kernel's blueprints, methods with contracts,
class members, collection literals, slices, lambdas, match arms and pipelines. The enclosing
grammar selects associativity. At the root, `10 - 3 - 2` follows the thesis's expression
example on pp. 23–25 and evaluates to 9. In a `form.bml` definition it evaluates to 5.

Reading a source file returns a syntax tree with numbered productions and typed token leaves.
Showing it emits normalized spacing. Reading that spelling reconstructs the tree.
`bml.recipe` turns an untyped, expression-bodied `form.bml` definition in the supported
operator subset into a recipe, resolving parameters to argument positions.

For a parsed `form.bml` blueprint, `bml.blueprint-decl(syntax, resolve)` produces an
`r.type` containing the ordered `b.member` declarations and a `b.template` constructor.
The resolver receives a scope and a spelling. Type names resolve at the root and members
resolve under their owner. Qualified names and nested type applications are supported.
An unresolved or ambiguous name, duplicate member identity or array suffix produces a
link fault. The runtime receives the resolved declaration.

`bml.class-decl(grammar, syntax, blueprint, resolve)` extends a resolved object declaration
with the methods of a parsed `class`. Existing members, interfaces, methods and the
constructor keep their order. For example, a class can add this method to the BMF
range blueprint and keep using the same range in a grammar.

```bml
class ScalarRange {
  def fits(n: Int): Bool = low <= n && n <= high;
}
```

A method declares its parameter and result types. Its body is an expression or a block
with sequential `let` bindings and a final expression, with an optional semicolon. A local can infer its type or
declare it. A use resolves first to a local, then a parameter, then a receiver field.
The result is a `b.method` with a typed `r.function`. The receiver occupies parameter zero.
`self.high` selects the receiver's field even when a parameter is also named `high`.
A parameter of the enclosing class type can supply the receiver as in `other.high`.
Field reads carry the resolved owner and field slot. Consistently renaming parameters and
locals gives the same numeric declaration. Applied types such as `Box<Int>` retain their
type arguments through linking and execution.

The method linker covers integer addition, subtraction, multiplication, bitwise AND and OR,
right shift, `<`, `<=`, same-type equality, and boolean AND and negation.
`ground/nums-portable.ck` runs the resulting methods directly and after specialization.
It projects linked classes through `write.text` with `nums/lang-bml.ck`, parses the output
and compares the entire linked declaration. The comparison includes a nominal receiver and
`Pair<Box<Int>, Int>`. Source spellings live beside the declarations.
Typed method bodies also link guarded alternatives, ordered `choice`, `fail`, `first`,
`??` and `all`. The declared return type and boolean guards are checked. The portable
comparison projects a method to BML, links it again and invokes both versions with both
search evaluators. A failed fallback yields 22 where an earlier successful branch yields 11.
False and zero are separate list entries.

`bml.function-decl(grammar, syntax, resolve)` links a typed free function. A top-level
`let SPACE: Int = 32;` gives the same zero-argument NUMS declaration as the writer's
`write.space`. Text initializers use the BMF cursor's Unicode codec. The linker checks
the initializer against the declared result type. List literals, including empty and nested
lists, use the same expression reader as arguments. Free calls resolve under the root.
The linker checks a loaded function or a catalogued operation against its signature.
`ground/independent-operators.ck` executes a list containing calls to a function read back
from the writer. Its two divisions can fail independently. A call
on another object resolves the method under the receiver's declared type, checks the
argument count and types, and emits ordinary NUMS receiver dispatch. Nested bindings keep
their lexical slots. `bml.interface-decl` reads a caller-designated contract whose method
bodies are `fail`. A concrete class may implement previously declared interfaces.
The blueprint and class linkers share a scope for ordered type parameters. For example,
`blueprint Point<A,B> { low: A, high: B }` can acquire methods from
`class Point<X,Y> { def keep(): Y = self.high; }`. The owner and parameter position give
each formal its numeric identity. Applying that declaration to `Int, Text` specializes both
the constructor and the method. A method may take its own applied type as a receiver, and
a field may hold another declared generic class. Duplicate formal names and a known
application with the wrong number of arguments fault during linking.

The linker uses the supplied name resolver and declarations.

`bml.bmf` links a syntax block's rule references and formal parameters to numbers. Its
linker indexes all rule signatures before resolving bodies. A reference carries its rule number
and a formal parameter is a NUMS template hole. A generic rule stores a
`b.template` over its production. Invocation applies the shared `nums.apply-template`. Repeated formal names have no unique slot
and produce a link fault. Given a start rule and source text, `bmf.run` executes the result.
For example,
`List(item, separator) ::= item { separator item };` accepts another rule and a literal as
arguments. The count syntax follows `Java/JBMF/library/BMFBasis.BMF` in the Angelic archive.
`2{ Blank }3` takes two to three matches. Either bound can be omitted. Character ranges,
literal strings, grouping and the control elements above execute.
`nums/bml-link.ck` resolves capture names while it links a syntax block. Each distinct
name gets its ordinal at first occurrence. Thus `$name:item` wraps the item's captures
under `(bmf.label k)`, and `:item` wraps them under `(bmf.label)`. An anonymous tag
uses no ordinal. Tags have their own scope alongside rule names and formal parameters.
Consistently renaming the tags gives identical linked rules.

```bml
syntax {
  Expr ::= Term { $op:('*' | '/') Term };
  Term ::= :< '0'..'9' >;
}
```

On `12*3/4`, the captures for `*` and `/` share label zero. The first term's anonymous
capture contains both digits of `12`. `ground/bml-captures.ck` runs this example and
compares the linked grammar with independently written numeric rules.

At the numeric API, `bmf.negated` performs zero-width negative lookahead,
`bmf.tagged` groups a match under a numeric label, and `bmf.action` calls a resolved
function from capture list to capture list. A transformation can offer several answers.
`ground/nums-lenses.ck` reads, shows, links and runs embedded rules in the same
process as a BML definition.

The numeric entry `bmf.run-stream` takes linked rules, a start rule and a vector of Unicode
scalars. A standalone image of the BMF package parsed `Alpha,B_e,C` with a parameterized
list in a directory containing only the image. Its reply carried the same tree id as the
authoring process. The image contains 1,747 records and zero text leaves.
A separate image linked from BML matched `aa` through a tagged, parameterized rule.
Its 1,727 records contained zero text leaves, and invoking `bmf.run-stream` by id returned
the tree id predicted by the numeric grammar. Under `make check` the numeric port constructs
a two-digit capture through a rule template. The arm64 requests also call the UTF-8 width function by id,
compile its recipe and call the same id on a four-byte lead.

The public lens also reads a thesis expression from stdin.

```sh
printf 'nums/bml.ck\n10 - 3 - 2\n' | ./ck text nums/read.ck
```

## Core terms from AnTT and Lean

[`nums/core-terms.ck`](../nums/core-terms.ck) checks terms represented as
numeric nodes. The entry names identify the constructors. Load the checker
after `nums/search.ck` to use its judgments in a package. The standard
evaluator loads [the shared index and arithmetic operations](../nums/slots.ck) so startup
images can use them without importing text from the checker. The AArch64
compiler uses `ks.slot-index` to select an argument or local before looking up
its register. The two ranges stay distinct even when both use index zero.
The same `ks.in-range` operation bounds projections and variables in the
cubical checker and numeric references in `write.substitute`. When a package
resolves a named function, its signature and local declarations determine
the available slots. A missing name leaves a slot accessible by index.
An extra name grants no access to another slot. A quoted reference remains data.
The bootstrap evaluator still validates its own slots while loading the
core. To ask the loaded package directly, use terms such as

```
(tt.check antt.term (quote (antt.lam (antt.variable 0))))
(tt.check lean4.expr (quote (lean4.bvar 0)))
(lean4.level-value (quote (lean4.imax (lean4.param "u") (lean4.zero)))
  (quote (list (list (lean4.param "u") 3))))
```

These answer yes, no and zero. The nearest binder has index zero.
`tt.rules` describes each constructor's result class and its children,
including where a binder enters scope. The AnTT context distinguishes
terms, dimensions, cofibrations and proofs. A record type extends that
context one field at a time. Even a face that cannot hold has to contain
well-formed raw terms.

`tt.admit` also checks references against a list of
`(tt.signature kind name arity)` rows and refuses unresolved Lean
metavariables. The arity counts level arguments for globals and fields
for AnTT constructors. A constructor carries its expected arity beside
its fields. Names and IDs are nonempty text, record projections use
positions, metadata uses key and literal pairs, and naturals fit the
nonnegative signed word range. An extension admits up to 256 binders.

`tt.reduce` takes one supported head step on a closed term. It substitutes
under binders, projects records and handles equal endpoints for transport
and homogeneous composition. It checks the raw result. The grammar alone
cannot establish that a function accepts the argument's type or that a
proof establishes its claim.

### Measuring the grammar

[`ground/core-terms.ck`](../ground/core-terms.ck) has a separate inventory
from the implementation. Each [AnTT grammar row in section 3](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt/docs/kernel/raw-terms.md#3-the-formers)
and each Lean 4.33.1 [Expr](https://github.com/leanprover/lean4/blob/v4.33.1/src/Lean/Expr.lean#L298-L469)
and [Level](https://github.com/leanprover/lean4/blob/v4.33.1/src/Lean/Level.lean#L90-L96)
constructor has a positive and a negative example. Both must answer
explicitly as expected. A fault or missing answer fails the comparison.
Extra AnTT variants and classes run separately from the denominator.
Each result gives the group, passing pairs, total pairs and differences.

```sh
./ck run ground/core-terms.ck | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck
```

The first groups measure raw constructors and scope. The groups that
follow count individual comparisons by language and by behavior. Each
generated group checks that every input gave an answer. The first
difference faults with the input, observed outcome and expected result.
The generator chooses the expected answers independently of `tt.rules`.
For example, a variable at index *j* under *n* binders must satisfy
*j* < *n*. An identity specialized to a universe must accept exactly
the argument level specified by its domain.

### Checking closed dependent terms

`tt.typed` checks a term against a type. `tt.type-of` returns the universe
index of a type. `tt.same` checks both terms against the supplied type and
compares their reduced forms. The Boolean judgments return no on rejection.
An unavailable level or a failed formation judgment gives no answer.

```
(tt.typed antt.term
  (quote (antt.lam (antt.lam (antt.variable 0))))
  (quote (antt.pi (antt.type 0) (antt.pi (antt.variable 0) (antt.variable 1)))))
(tt.type-of lean4.expr
  (quote (lean4.forallE "P" (lean4.sort (lean4.zero)) (lean4.bvar 0) lean4.default)))
```

These answer yes and zero. Both inputs pass the raw grammar before
typing. The shared fragment has closed universes, dependent products,
bound variables, lambdas, applications and lets. AnTT lambdas need an
expected product or an ascription. Lean lambdas supply a domain. The
checker erases Lean binder names, binder information and metadata when
comparing terms. AnTT products take the maximum of their universe levels.
Lean products in Prop stay in Prop regardless of the domain level.

The context stores each domain in its original scope. Lookup shifts it
past intervening binders. Application checks the argument, substitutes
it into the codomain and contracts any lambda exposed by substitution.
The ground program compares both projections of a two-argument function
to detect variable capture. It also checks higher-order application,
universe overflow and the distinction between raw and typed terms.

`antt.face-value` evaluates closed interval equations and Boolean
combinations under explicit assignments to face symbols. Each assignment
is a pair of a symbol and a bit. It checks both branches even when one
determines the answer. General entailment remains outside this evaluator.

### Upstream kernel suites

Run from the seed with a checkout of
[Rattle](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt)
and the sources and executable for
[Lean 4.33.1](https://github.com/leanprover/lean4/tree/819816b2e0a3bf405af45ae5c7af2491d8f5bee6/tests).
The target checks revisions and tracked changes. Use absolute paths.

```sh
make kernel-suites ANTT_ROOT=/path/to/rattle/antt LEAN_ROOT=/path/to/lean4 \
  LEAN=/path/to/bin/lean LEAN_OBSERVER=/path/to/lean-observe \
  LEAN_EXPORT=/path/to/lean-export-events
```

Each row has one vote. Read the tab-separated output for the files, verdicts
and totals. Both ratios must reach nine tenths for the target to pass.
Unsupported cases, incomplete translations, faults and disagreements all
cost a vote. A broken reference installation stops the measurement.
The target pins the SHA-256 of the sorted kernel and case names, separated
by a tab with one pair per line in the C locale. It retries a failed or
incomplete AnTT batch one file at a time. The batch has fifteen seconds
and each retry has five. A timeout still costs that file its vote.

* AnTT includes every tracked `.core.antt` in `fixtures/accept` and
  `fixtures/reject`. Cargo runs the upstream fixture gate.
  [The Form reader](../ground/antt-suite.ck) uses the BMF cursor to read
  declarations independently of the expectation in the opening comment.
  [NUMS](../nums/core-terms.ck) checks the declarations in order. A
  rejection must match the error kind and declaration exactly. For a
  normal-form header, NUMS reads the named value from the checked
  environment. It prints global and local references, applications,
  sealed names, interval and extension binders and higher constructors.
  When applying a named function exposes a lambda, the reader drops
  consumed binder names from the function's source prefix. Constructor metadata
  identifies omitted parameters. The suite compares the result with the
  sidecar byte for byte after removing final newlines. An unsupported
  form or a missing result fails the file.
  Each test listed by Cargo in `antt-judge`, `antt-proved*` and
  `antt-core` also counts, including tests of the checker as a program.
  These Rust tests are untranslated. Surface elaboration, editor tests
  and benchmarks outside those kernels and the core checker are excluded.
* Lean mixes kernel tests with other tests. The inventory takes the union
  of tracked `tests/**/*.lean` files whose path or contents contain
  `kernel` in any letter case and those containing the identifiers
  `addDecl`, `addDeclCore`, `addDeclWithoutChecking`, `toKernelEnv`
  or `ofExceptKernelException`. Comments, strings, package examples and
  benchmarks count. Expected-output files, scripts and tests that use
  the kernel only indirectly without these markers are outside this rule.
  It can miss calls through aliases. [The Lean cases](../ground/lean-suite.ck)
  exercise individual kernel operations by hand. These checks alone earn
  no file credit. A positive file must run
  with its own upstream guards. The suite requires silence unless the
  file has a tracked `elab` transcript or a benchmark timing report
  marked `.out.ignored`. It compares transcripts byte for byte and
  checks timing reports in order,
  allowing durations to vary. A file under `elab_fail` must
  exit with status one and match its upstream diagnostic byte for byte
  after Lean's `normalize_mvar_suffixes` step from `tests/util.sh`.
  A file also needs complete declaration replay. Files outside the
  supported observer flow count as failures.

For `tests/elab`, stock Lean builds the module. For `tests/elab_fail`,
both runs must exit with status one and reproduce the expected messages
after the upstream normalization of metavariable numbers. The exporter
reads the source header for imports when there is no saved module.
A second build of the
same Lean revision records each call to the kernel's declaration
checker, including temporary declarations and examples absent from
the saved module. Its transcript must match the stock run. The observer
writes a numbered compacted declaration to `LEAN_DECLARATIONS` and
records whether checking ran and returned normally. An unhandled
direct query, unmatched unchecked attempt, rejection without a supported
reason, missing sequence number or empty trace prevents credit. Each
provisional addition needs its own byte-identical later checked addition.
NUMS checks both in their respective environments. The observer
records the name and error separately for duplicate declarations,
metavariables, free variables, declaration and let type mismatches,
invalid projections and nonpropositional theorems. It also records
errors in mutual definition headers and unsafe or partial dependencies. The
exporter receives the attempts without the reason files.
Only read compacted data produced by the local observer in this invocation.

The two external tools are separate from the bootstrap. The exporter
uses lean4export v4.33.0 with the pinned Lean toolchain. It takes a
module name or `--source` and the failing source path, followed by
`--` and the ordered attempt files. Its NDJSON
stream carries the Lean revision, interned names, universe levels and
expressions, imported signatures, an ordered root list and local
declarations. Each attempt names the earlier environment from which
it starts. Zero means the initial imports. The observer records the
identity of the kernel constant map and keeps it alive for the run.
For an axiom it can record a cancellation request already present on
entry. NUMS checks that input independently of the observed exception.
The observer supplies no local typing judgments. Imported aliases,
projection and constructor definitions, constructor indices and
single-constructor layouts are trusted environment inputs.
The exporter also supplies safe imported definitions whose bodies
start with equality or a logical connective after removing lambdas.
Local types and bodies come from the
attempts. Unsupported blocks fail export.

[The Form reader](../ground/lean-replay.ck) resolves backward references
and checks the root inventory in order, including repeated temporary
names. It reads natural literals in base 65536, retaining digits beyond
the signed word range. [NUMS core](../nums/core-terms.ck)
instantiates universe parameters simultaneously, checks the declared
type and body and requires a proposition for a theorem. It adds a local
signature only after checking the declaration. Definitions may unfold.
Opaque and theorem bodies stay hidden. References to partial or unsafe
members retain their declared types and safety restrictions after a
mutual group closes. NUMS retains checked environments
by attempt number. Temporary bindings are visible only on their branch.
Missing, forward and rejected parents prevent replay. Temporary unsafe and partial definitions must check as
opaque definitions. For mutual definitions NUMS checks all headers
before making recursive signatures available to the bodies. The group
enters the environment only if every body checks. For a recognized
rejection the reader records the refusal without publishing a snapshot.
Lean's imported `sorryAx` has its usual polymorphic
type, including in recovery declarations. Checking a term that uses
this axiom provides no axiom-free proof of its conclusion. Unsupported
attempts stop replay. The gate compares one verdict
per attempt, including the diagnostic and name for a rejection.
It counts incomplete files as failures even if all their saved
declarations passed.

For supported monomorphic inductive declarations, NUMS checks the
family and constructor telescopes before publishing any signature.
A constructor type may not name a constant or projection under
Lean's reserved `_nested` prefix. The exporter keeps unresolved
references in the term without inventing signatures for them.
A field of a predicate may live in a higher universe. The checker
normalizes the result universe to recognize this case. For a closed
nonindexed data type with nonrecursive fields, NUMS builds the
dependent recursor from the checked constructor telescopes. It binds
the motive, a method per constructor and the major premise, then
reduces a constructor application by applying its method to its fields.
For an empty monomorphic family, NUMS can abstract a telescope of
dependent parameters. The parameters move under the motive when the
checker constructs the major premise. A nonindexed family with one
uniform parameter and fieldless constructors can also eliminate on
a constructor. Its argument must agree with the recursor parameter
before NUMS selects a method.
A single nonrecursive constructor also supplies the layout for field
projections. For a parameterized import NUMS instantiates the owner
and constructor universes, then checks the field count and substitutes
parameters and earlier projections into the selected field type.
Other recursor names remain reserved and unusable.

AnTT checks include dimension and proof binders, face restrictions,
overlap of components, dependent fields and nominal record parameters.
An extension binds its dimensions over both the family and its faces.
Each face condition must use only those dimensions and admit a solution.
Application instantiates all dimensions together. A neutral application
keeps its boundary so later substitution can select a face. Conversion
on a face restricts the comparison type along with both terms before
comparing record projections, functions or paths.
For two presentations of a boundary, NUMS checks that the union of
each set of faces implies the other, then compares values on every
intersection. A unary path contributes only the endpoints it specifies.
For dependent products the comparison continues under the common
domain, so a proof binder can restrict a later comparison.
NUMS compares proof functions by applying them to the unique proof
where the domain holds. A system of types must cover the context,
have a common sort and agree on overlaps. When no single component
applies yet, a later dimension substitution can select one.

Record and data declarations bind universe parameters in source order.
The declared universe bounds each field. An omitted constructor
instance takes its levels from the expected family. Recursive references
use the declaration's own levels. The last level of an eliminator
belongs to its motive. Earlier levels instantiate the family and each
constructor before checking the methods. For higher constructors with
ordinary fields, NUMS introduces those fields before the dimensions
and maps the boundary through earlier methods. It binds each recursive
field beside its induction hypothesis. For a function field the
hypothesis applies pointwise. A formal coercion transports the result
of eliminating its operand in the motive. A formal composition moves
the results of eliminating the cap and the tubes to a common endpoint.
When a face equation exposes a constructor, NUMS resumes suspended
transport on the restricted operand. Printing a coercion gives its
line a fresh dimension and keeps the indices and operand in the
outer scope.

For consecutive applications, `tt.arguments` collects the arguments in
source order. `tt.spine` checks each against its domain and substitutes
into dependent codomains immediately. Consecutive lambda bodies can
share one innermost-first substitution. The kernel comparison checks
that result against successive single substitutions under binders.

Point constructors recover parameters
from the expected family and check their fields before comparing indices.
For indexed families, `fcoe` checks that the parameters agree with
their values at the source. `tcoe` checks the explicit indices in order,
transporting earlier ones before computing the next index type. Both
reduce at equal endpoints. Coercion in a data type with no parameters
or indices preserves its argument. `ks.move-spine` moves constructor
fields in order, using each running filler in later domains. Higher
constructors use those fillers to correct their faces. For an indexed
family the resulting coercion keeps the line of transported indices.
On a plain sort, `ks.family-hcom` composes the fields when every
tube visibly shares the cap's constructor. The written field type
determines dependence before reduction can erase a reference. A variable cap or mismatched
tube leaves the composition in place after the diagonal and total-face
rules. Conversion between general indexed coercions and compositions
remains incomplete.

For a dependent function, transport moves the argument back to the
source and instantiates the codomain along that moving argument.
The normalizer keeps function and path operations intact until
application so substitution can still make their endpoints coincide.
For a path, transport exchanges the path and transport dimensions.
It supplies each prescribed endpoint as a tube. An open line only
needs the transported cap. Homogeneous composition acts pointwise
on functions and paths. `ks.hcom-agree` compares the caps, checks
coverage in both directions and compares all overlapping tube bodies
under a fresh dimension. A redundant tube can agree with a split cover.

When reading a higher constructor boundary, `ks.hit-expand` opens a
recursive function field at a fresh argument. `ks.hit-coercion` checks
the endpoints, sort, arity, uniform parameters and external indices
before the face test, including inside a tube with an impossible face.
For first-order data the eliminator checks its motive over the indices
and scrutinee. Each recursive field binds an induction hypothesis in the
method. Reduction selects the constructor's method and stays neutral on
variables. Higher constructor checks include dimension arguments, repeated
faces, agreement on overlaps and the sorts of inactive tubes. Elimination
over higher constructors and full cubical conversion remain open.

For `V`, the base type is checked throughout the cube. The other type
and the equivalence are checked on the zero face. Introduction compares
the forward image there, and projection can reduce after restriction.
For a universe composite, `box` checks the sides on their overlaps and
compares their transports with the cap. A stuck transport can still
leave a case unsupported. Local definitions unfold during conversion.
Symbol bounds and seal conditions admit conjunctions of earlier symbols
and top. The checker keeps each symbol with the hypotheses it implies.
A sealed constant stays neutral outside its face. Under that face the
checker can expose the value and its type, including when the type
determines whether application or path evaluation is legal. The reader
currently handles seals with a single boundary clause.
The AnTT reader lowers a chain of positional products to one record
type, keeping a parenthesized product nested. Each field can name
earlier fields. For applications with a common neutral head, conversion
compares arguments at the successive parameter types, substituting
each argument before comparing the next one.

The AnTT reader scopes named universe parameters to the containing
declaration. A polymorphic definition keeps the parameters in source
order. A reference supplies the same number of level arguments and
specializes the type and body together. Constructors keep their family
even when it has no parameters. The checker compares dependent indices
at their declared types. The cubical checker preserves symbolic successors and
maxima in products and field telescopes. Mixed integer and symbolic
maxima support concrete offsets through 64. Transport from zero to
one across the defining dimension of a V type applies the forward map
and transports the result in the base family. A constant neutral base
still retains that coercion.

The reader keeps quotes through tokenization and interprets a mark
only when the name, `@` and decimal index touch. `ks.skip-name`
skips nearer bindings of that spelling. It distinguishes a reference
to a global from a mark beyond the scope. Escaped quoted names and
ambiguous constructor names still have gaps.

Record transport and composition build two prefixes in field order.
The first holds the fillers at a variable dimension so later field
types can depend on them. The second holds the endpoint values.
Composition projects each tube at its own dimension and transports
later components to the endpoint before composing them.
When comparing checked path applications under matching projections,
the path and dimension determine the result. Endpoint annotations can
differ by record eta. A line constructor with two computed endpoints
can use earlier methods to check its path method before reduction.

Lean checks include dependent application, let types, symbolic universe
bounds, some mutual declarations, projections, arithmetic, inductive telescopes
and recursor name collisions. Natural literal reductions include bitwise
operations and shifts within the exact range of the evaluator. For
size-limited multiplication, powers and left shifts, the checker uses
base-65536 digits and counts storage in 64-bit words. The suite verifies
the byte limit against the upstream numeral test's setup script.

During declaration replay, word-sized natural division by zero yields
zero and the remainder is the dividend. NUMS reduces a closed
`BitVec.ofFin` when the supplied finite bound agrees with the width
and the value fits. A natural decision procedure reduces only for its
corresponding comparison and operands. The arithmetic checker also
evaluates constant modular subtraction and nonzero certificates used
by Lean's commutative ring solver. It compares the proposed residue
with the computed one. Symbolic polynomials remain outside these rules.

`ks.lean-generalize` checks a goal before and after abstracting a
discriminant. A match with a dependent result can require explicit
transport when splitting changes its index.

`ks.lean-decide` checks the sort of a closed proposition before
reducing it. It handles natural comparisons, proof-independent
quantification below a literal natural through 4096 and equality
over a singleton `PUnit`. An opaque operand can leave a decision
open. The comparison exercises the kernel terms. Lean's own guards
check tactic diagnostics and proof caching.

`ks.lean-reflect` reports the assumption introduced by a successful
native decision. Rechecking a proof using that assumption retains it
as a dependency. Existential natural multiples use a quotient witness
checked against the original equation. `ks.lean-reprove` checks a
replacement term at a declaration's type under a fresh name.

For monomorphic data records, projection reduction follows the function
spine through transparent definitions, beta steps and lets. A saturated
constructor exposes just the selected field. The other arguments stay
unevaluated. List constructor indices and natural Boolean equality can
feed kernel reductions of shifts, masks and reflexivity proofs. Lean
checks its own elaboration diagnostics and heartbeat limits.

The `Nat.rec` reduction handles literal scrutinees through 512 and
function-valued results. The Ackermann comparison uses nested natural
recursors for the two equations and checks the resulting equality.
Lean checks the simplifier and kernel counters in its own transcript.
For the two-variable integer arithmetic comparison, NUMS enumerates
pairs of right-hand sides. It checks divisibility by the determinant,
charging a step per row and pair. A singular system, excessive word
bounds or insufficient budget leaves the check open. Lean runs its
own arithmetic solver with the fixture's budgets.

The indexed singleton comparisons use specialized accessibility
recursors with the original padding and index permutations. Reduction,
application congruence and proof irrelevance compare each pair directly.
The comparisons check a stuck recursive field and a stuck result sort
separately. The projection example checks that a data field stays
inaccessible through a proposition alias. Lean builds the full
declarations and checks the upstream error guards.

Refinement keeps earlier goals in order and inserts only new goals
referenced by the replacement. Delayed assignment checks cover both
the signature and body, including an assigned function applied to
only some of its arguments. The comparison uses explicit proof
arguments and imported instances after elaboration.

For a private constant whose name has already been resolved,
`ks.lean-alias` checks the alias at the same universe parameters.
It refuses a name used at any universe instance and preserves the
restriction on unsafe declarations. Lean handles module lookup,
scope changes and compilation of the command.

The constructor checker compares a nonrecursive field telescope
with the result universe under a uniform sort parameter. For
`noConfusionType`, the comparison starts after constructor selection.
It constructs the diagonal continuation with equality at convertible
field types and heterogeneous equality across different fibers.

Nested declarations can resolve ordered delayed assignments and close
over the variables their bodies and binder types use. The comparison
supplies the pattern constructors for strict subterm checks. It does
not infer a termination measure for a general recursive group.

`ks.level-equivalent` compares normalized maxima by base and successor
offset. Conditional `imax` components retain their argument structure.
Lean reduces `imax 1 u` to `u` but rejects reassociating nested
conditional maxima even when they agree at every concrete assignment.

`ks.projection-register` checks a projection declaration before recording
its abbreviation hint and reducibility. Class fields default to
semireducible. Changing this status preserves the hint. `ks.share-common`
unfolds marked abbreviations under binders and folds kernel projections
to the registered functions unless folding is disabled. `ks.share-inc`
reuses already admitted terms within the same environment and policy.

`ks.nat-gcd` uses binary gcd on these digits and Euclidean division for
small operands. Addition and truncated subtraction propagate carry and
borrow. Division currently accepts operands fitting a nonnegative
signed word. `ks.nat-law` compares closed natural expressions. It can
factor a shared multiplier out of gcd, reduce two Mersenne operands
using the gcd of their exponents, and recognize an odd product coprime
to a power of two. This checks the large equations without allocating
their full values. The upstream timing guard runs in Lean only.
For subtraction, `ks.subtraction` compares digit arithmetic with
the word evaluator. It checks the borrow across the UInt64 boundary
separately from truncation at zero for small naturals.

For string literals, BMF supplies Unicode scalar lists. Following
[Lean's string literal proofs](https://github.com/leanprover/lean4/blob/819816b2e0a3bf405af45ae5c7af2491d8f5bee6/src/Lean/Meta/StringLitProof.lean),
`ks.string-witness` locates a differing character or the end of a
prefix. `ks.string-check` checks the projection, the direction of the
prefix claim or reflexivity. Its bound measures positions visited by
the projection. Lean checks its own unfolding threshold separately.

The call-by-value benchmarks run with `TEST_BENCH=1`. Lean checks its
generated proofs. NUMS checks the underlying computations using a
bounded decision for prime powers, replay of the divisor filter and
replay of merge trees down to individual list elements. For the
imperative-language benchmark, `ks.imp-run` evaluates skip, assignment
and sequence with a depth bound. It checks signed arithmetic for
overflow and keeps exhaustion distinct from an unsupported operation.
NUMS does not import Lean's tactic proof objects. A file still gets
one verdict across all inputs.

`ks.finite` checks bounded natural comparisons with a tail call and
short-circuits on the first counterexample or witness. `ks.finite-fin`
gets the bound from a literal `Fin` type. The Boolean match comparison
checks both quantified theorems and the exclusion conditions for
their patterns. `ks.match-proof` specializes constructor disjointness
at the first unequal position. A condition must conclude `False`,
even when the surrounding goal has more binders.

`ks.float-decimal` converts nonnegative decimal significands with
exponents from −400 through 400. `ks.float-op` adds or multiplies
nonnegative finite binary64 encodings. Both paths round an exact ratio
to nearest with even ties, including at the subnormal boundary.
Negative encodings, nonfinite operands and overflow remain open.

`ks.cbv-eval` separates conversion from kernel unfolding. An opaque
call retains its arguments under both inline hints. A directed equation
can rewrite the call after its two sides agree under kernel reduction
on the declared pattern. The comparisons cover variable and literal
patterns, stuck matches and projections. `ks.cbv-goal` permits kernel
reflexivity for whole goals and keeps the conversion result for a
decision or a rewrite on one side.

`ks.zero-proof` checks the endpoints of additive identity rewrites
by congruence under sums, equality and nondependent implications.
`ks.zero-telescope` extends this comparison under natural lambda and
universal binders. The simplifier benchmarks reconstruct the source
and simplified terms at each upstream depth, including open bodies.
Lean checks its own generated proof. NUMS checks the corresponding
equality, without importing Lean's proof term. The oracle requires a
kernel timing and a nonempty proof for each expected benchmark row.
`ks.zero-congr` extends the comparison to applications and products.
`ks.have-normal` tracks binder positions as it simplifies nondependent
natural lets. A removed zero binding leaves a marker so a surviving
reference to it blocks the reduction.

`ks.imp-exec` shares sequencing, assignment and fuel accounting between
checked integer execution and symbolic word execution. In the word
fragment, `ks.word-exec` requires one input followed by local assignments
and skips. Each value records a coefficient of the input and an offset,
both modulo 2³². The final local must have coefficient one and offset
zero. For the natural state benchmarks, `ks.state-loop` tracks displacement
from the arbitrary starting state and checks guarded subtraction against
the state before each addition.

`ks.and-check` follows matching natural binders in a theorem and
proof, then checks the shared tails, constructor arguments and
reflexivity witnesses in a chain of conjunctions. The upstream
benchmark runs with its tracked argument and expected output.
`ks.exception-loop` checks the state and exception behavior of the
get, throw and set example. Its Lean run builds the case and driver
in a temporary module directory and requires zero residual obligations.

`ks.affine-proof` checks signed linear combinations of equalities
and order bounds. It checks both directions for equality and requires
nonnegative weights on order bounds. `ks.linear-call` uses congruence
when the function heads agree. The comparison supplies coefficients
and represents repeated opaque applications by a common variable.
Out-of-range products and overflowing sums cannot certify a goal.

`ks.rat-derive` clears positive scalar denominators before calling
the affine checker. It keeps the original variable indices and requires
a nonzero multiplier to infer a strict order split from disequality.
An identically zero difference contradicts a disequality.

`ks.lean-mutual` handles unary families from Type to Type with one
direct recursive field per constructor. It compares the parameters by
conversion and returns the signatures as written. For nonrecursive
families without parameters, constructor fields may use sorts, bound
variables and function spaces within the declared universe.
`ks.lean-uniform` visits recursive occurrences before reduction,
including unused arguments and indices. `ks.nested-signature` checks
unary nesting through supplied strictly positive type constructors.
It checks a single signature. It does not generate nested recursors.

For an applied record, `ks.applied-project` looks up the precise
universe instance and substitutes the parameters behind preceding
fields. A projection from a proposition must pass the proof check
for every field up to and including the requested one. Conversion
of projections compares the owner, index and receiver. Conversion
of constants compares their universe arguments in order.

`ks.lean-list-rule` reduces specialized length and structural recursion
on lists. `ks.lean-iota` uses the registered constructor and arity for
a specialized single-constructor eliminator. A neutral scrutinee
leaves the elimination in place.

`ks.lean-branch` checks definitions and theorems in order. A subsequent
alternative starts from the original environment after a rejected
declaration. An unsupported check stops the search.

`ks.lean-structural` builds the history used by specialized natural and
list recursors. A step can read results for earlier inputs through pair
projections. The translation specializes the helper signatures and erases
the type arguments of those pairs. `ks.lean-wf` reduces natural-valued
recursion after erasing decrease proofs, checking strict descent on each
call. Both evaluators bound literal natural inputs or initial measures
at 256. A neutral measure keeps the application available for conversion.
Declarations using `sorry` retain an explicit assumption in their
translation. A successful check of such a declaration says nothing
about the truth of the assumed proposition.
`ks.lean-recover-goals` retains unsolved goals in the diagnostic and
can construct a pending value with explicit `sorryAx` dependencies.
It never extends the checked environment.

`ks.lean-zeta-check` checks the input and output types and compares
the proposed output with capture-avoiding let substitution under
binders. A projection reduces on the saturated constructor of a
matching nonparametric data record.

Bit-vector literals reduce modulo their width, including width zero.
`ks.bit-eval` evaluates primitive expressions under literal bindings.
It handles arithmetic, comparisons, bit access, extraction, shifts,
rotations and width changes on nonnegative immediate payloads through
64 bits. Concatenating two words can also return a wide digit vector.
Operations requiring an unsupported intermediate return `ks.open`.
For identities involving two variables and only pointwise Boolean
operations, `ks.bit-table` checks all four assignments at each bit.
Array reductions read literal
lists. `ks.lean-define` registers a checked transparent definition at a
supplied universe instance. Conversion descends under paired binders
and uses imported structure descriptions for empty-record equality.
For a closed monomorphic partial block, NUMS checks the signatures before
allowing recursive calls. It checks every body before returning the new
environment. Safe declarations cannot use those partial constants.
An exported partial constant becomes an unsafe axiom stub. Import checks
its type in the receiving environment and preserves the safety flag.
The module tests build the producer with Lean in a temporary directory
and read its compiled interface from the consumer. NUMS models the
interface as nodes. It does not decode Lean's binary module format.

`ks.lean-axiom` checks cancellation on entry. The interrupt test sets
the token before the declaration reaches the kernel. NUMS does not
exercise the C++ exception path. `ks.local-eval` checks and reduces an
expression with a temporary helper and returns the caller's original
environment. The evaluation test checks Boolean and list case reduction
and adds the persistent declaration to that original environment.

`ks.stage-theorem` keeps unchecked syntax in a pending record outside
the trusted context. `ks.replay-theorem` checks it in the receiving
environment. `ks.replay-ctor` checks a nullary constructor against the
original closed family's ordered signatures. The LeanChecker comparison
builds each translated module with Lake and runs the upstream checker
in a temporary copy. A rejection must match the expected exit code and
diagnostic. NUMS compares the corresponding declaration and error kind.

Local expression checking can resolve a free variable from the context.
Global declarations reject free variables, including those hidden in
annotations. For diagnostics, `ks.recover-decl` checks a failed opaque
declaration with a local placeholder type from `sorryAx`, or a failed
theorem with its declared type. Its recovery record retains the original
error, the local branch and the assumptions introduced by recovery.
The caller's environment stays unchanged. The comparison checks the
recovered dependencies and the rejection independently of log timing.

`ks.lean-instance-decl` takes a postponed class goal and candidate
expressions in the context of a definition's first binder. It checks
their inferred types in order and lifts the selected term under nested
binders. The resulting declaration goes through `ks.lean-declare`.
An unsolved class goal reports `lean.synthInstanceFailed`. Submitting
the unresolved declaration directly fails the kernel closure check.
The translator supplies the candidates and their type arguments.
`ks.lean-apply` checks an instantiated rule against the goal. When the
next premise is an instance binder it checks the supplied candidates
in order and infers the type again after application. Missing
instances make the rule inapplicable.

For the deterministic timeout comparison `ks.lean-recurrence` counts
the nodes of the recursive call tree while sharing the two most recent
values. `ks.lean-fib-rfl` budgets a thousand unfoldings per unit and
checks the witness and the claimed value if evaluation finishes.
This models exhaustion on the upstream input. The unfolding count
does not predict Lean's allocation counter on other inputs.

The quotient preflight checks the equality signature, its reflexivity
constructor and all four reserved names before any insertion.
`ks.replay-quot` builds a local signature context in dependency order
for `Eq`, `Eq.refl`, `Quot`, `Quot.mk` and the supplied soundness axiom.
It uses the universe name `u` and does not install quotient reduction rules.
The replacement-axiom comparison specializes natural number operations
and checks the same proof with both types of `propext`. Application
checking reports a mismatch for a function type where a constant type
is expected after reduction.

For derived theorems, `ks.realize-group` uses the first declared name
as its key. The other names can belong to different namespaces.
The first use returns the extended branch and its trace only after
all declarations check. Reusing that
branch suppresses a duplicate trace. The test supplies the branches
explicitly and does not exercise Lean's asynchronous scheduler.
The bit-vector tests check explicit proof terms after unfolding notation.
They do not run Lean's tactic engine inside NUMS.

`ks.lean-audit` checks a follow-up theorem in a local context with
assumptions for definitions rejected for unresolved metavariables. It reports
direct dependencies on those assumptions and exports no declarations.
`ks.lean-depth` walks nested unary applications with constant domains and
codomains. It uses the [pinned kernel's depth multiplier](https://github.com/leanprover/lean4/blob/819816b2e0a3bf405af45ae5c7af2491d8f5bee6/src/runtime/interrupt.cpp#L57-L81).
The ordinary declaration checker has no general recursion budget yet.
The family checker handles empty families, nullary constructors and
the restricted constructor telescopes described above. It can report
an invalid projection in a larger signature. General inductive admission,
elaboration and tactic execution remain open. The local universe grid
compares normalization and positive bounds against concrete assignments.
It contributes no votes to the upstream suite. To inspect
the NUMS package with its dependencies, run
`printf '%s\n' nums/core-terms.ck nums/lang-python.ck | ./ck text nums/write-text.ck`.

### Comparing kernel judgments

The local grids above check examples against calculated answers.
The separate [kernel comparison](../ground/kernel-cases.ck) sends
the same NUMS trees to two upstream checkers. Build the
[AnTT executable](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt)
with `cargo build --locked -p antt` from its workspace. Use the
[Lean 4.33.1 release](https://github.com/leanprover/lean4/releases/tag/v4.33.1).

```sh
make compare-kernels ANTT=/path/to/antt/target/debug/antt LEAN=/path/to/bin/lean
./ck text ground/kernel-cases.ck
```

The second command shows the generated inputs and NUMS verdicts.
The first runs AnTT on fresh core declarations with caching disabled.
Lean receives expression objects in a definition passed directly to
`Kernel.Environment.addDeclCore`. Each trial starts in the original
environment. A parser failure, missing result, unexpected exception
or checker disagreement fails the run. The native gate runs the NUMS
side without requiring either external executable.

The denominator for each language is the constructor inventory above.
A row earns credit for an accepted declaration and a rejected neighbor
that agree across all tested contexts. The same pair runs closed and
under one and two additional binders in AnTT or lets in Lean. Repetitions
add no credit. Unsupported rows stay in the denominator. The comparison
requires at least four fifths in each language. The score describes
these judgments only. It gives no estimate of the fraction of upstream
programs, inference rules or libraries that NUMS can check.

`tt.judge` takes the same inputs as `tt.typed` plus trusted
`(tt.entry reference canonical-type)` rows. The comparison supplies a
small signature corresponding to the AnTT declarations and Lean imports.
This comparison assumes their types. The upstream suite exercises
declaration checking separately. The Lean fragment includes literals, selected
constant instances, pair projection and a declared level parameter.
Open free variables and term and level metavariables have no positive
declaration case here.

AnTT checks dependent record formation and introduction, total subtype
boundaries, systems with closed faces, interval and proof domains,
unary extensions with empty boundaries, coercion, single-index transport
in a constant family and composition, boxes and caps with empty tubes.
`antt.dlam` introduces an interval function and `antt.elam` introduces
an extension. They have different checking rules. General face contexts,
nonempty tubes and V-types remain open. Conversion omits general eta,
proof irrelevance and unfolding globals. The carry proof in
`nums/antt.ck` remains a separate arithmetic judgment.

## Writing a package in a language

A component package is shown in a language by one writer and that language's rows. The writer
is itself a component package, `nums/write.ck`: classes for its context, rows and template
parts, and functions that answer the pieces of text in order. Each language is a file of rows,
`nums/lang-python.ck`, `nums/lang-csharp.ck`, `nums/lang-typescript.ck`, `nums/lang-java.ck`
and `nums/lang-bml.ck`: a template with numbered places for each operation, declaration and
statement, the spelling of each blueprint, a case for each kind of name, the reserved words and
how the language answers a search.

A typed byte leaf in a component projects as a call to `pack` with its blueprint and payload
bytes in order. For a composite literal, the writer reconstructs its blueprint and children
recursively. This preserves instruction bytes, including leading zeros, in every language view.

```sh
printf 'nums/write.ck\nnums/lang-python.ck\n' | ./ck text nums/write-text.ck
```

- **Names are beside.** A package is written with names (`write.named`, parameters and locals by
  name); `nums/resolve.ck` turns them into places and gives the names as rows keyed by declaration
  and method, kept in `nums/names.ck`, and puts them back (`write.named-package`).
  `write.named-packages` scans the supplied names once for a batch of packages.
  It preserves package order, empty packages and repeated declarations.
  The single-package operation uses the same path. Within Form's `all`,
  `write.group-names` first holds an empty list for each declaration owner,
  then adds the selected rows in source order. It splits each interval in
  half to keep stack depth logarithmic. Leaving the search restores the
  previous cells. The first row matching the method wins.
  Parameter and local names are separate. When a spelling repeats, only the first slot
  uses it in the body. Later references retain their numeric positions so
  resolving them selects the original slot. The names list keeps every spelling.
  Literal payloads stay untouched. The package benchmarks check the round trip
  against the stored nodes before compiling. Edit a package through its named view
  with these commands.

  ```sh
  printf 'nums/part.ck\n' | ./ck text nums/named-view.ck > part.txt      # edit part.txt
  printf 'part.txt\n' | ./ck text nums/resolved.ck > nums/part.ck
  printf 'part.txt\n' | ./ck text nums/names-merged.ck > names.ck && mv names.ck nums/names.ck
  ```
 A member's name is its `b.member` entry, or the
  part names the lexicon gives an entry (`r.type` has a name and a shape). A local that would take
  the name of a function of the package gets a suffix, as does a reserved word.
  A language can give a function a spelling by its numeric entry in a `write.import` row.
  Its declaration, imported name and calls use that spelling. This keeps the playground
  and HTTP helpers distinct when a TypeScript module uses both. The independent driver
  calls the linked helpers with Unicode text and present and missing query fields.
  The generated Java, TypeScript, Rust and Go network calls pass host and memory requests
  through the registered evaluator by entry. A missing evaluator faults. Rendering
  a package gives it no access to host resources. The Go driver checks that a scalar
  and a stream keep their entry numbers and receive quoted arguments.
  `nums/runtime-ports.ck` gives the Go, Rust and TypeScript writers the numeric entry
  for each recipe and whether it returns a stream. The Rust driver verifies that
  `host.call` reaches its own binding with both arguments quoted. The TypeScript
  adapter refuses a host integer outside the safe range of a JavaScript number.
- **How often a recipe answers.** The writer finds for each function and method whether it answers
  exactly once, at most once, at least once or any number of times, two bits joined over the
  package until they stand. A function that answers exactly once is written as statements that
  return; any other is written as the language's search: generators in Python, C# and TypeScript
  (`yield`, `yield from`, `foreach … yield return`, `function*`), `Stream` with `flatMap` in Java,
  and Form's own choice in BML. `all` over a search is a comprehension in Python, a LINQ query in
  C#, a generator in TypeScript and a stream chain in Java. A first answer is `next(…, fallback)`,
  `FirstOrDefault`, or the first element of a Java stream with a deferred fallback. The Java
  stream takes its element type from both arms, so a scalar can follow a search for a record.
  An `if-else` commits to its condition's first
  truth; a condition that is not a comparison is tested by Form's truth, where only no and nothing
  are false.
- **BML** is written as `section [form.search]`, the old kernel's `[form.bml]` read as Form reads
  its nodes; `nums/bml.ck` takes both. Its first lines say so: `choice { a; b }` answers each
  answer of a and then of b, `fail` answers nothing, `let` binds each answer in turn, `first` and
  `all` keep the first answer or every one, `a ?? b` is `first(choice { a; b })`, a `match` is a
  ladder on one subject, and a declaration carries its NUMS result type. A blueprint holds a class's data
  and a class its methods, whose receiver is `self` and no parameter. A def that does not answer
  exactly once is preceded by a note saying how often it answers. The writer's own package and
  the encoder's, written as BML, read back into syntax trees. The writer's constant signatures
  retain their list element types. Its integer and text constants rebuild as executable recipes.
  The writer's `Margin` blueprint and a version with a positional constructor template
  have distinct declaration IDs and identical BML. The blueprint reader supplies that
  constructor.
- **A method is called on its receiver.** `part.load` (`nums/part.ck`) binds each method a package
  declares to a recipe that calls the receiver's own method, held under `(CLASS nums.method-key METHOD)`, in one layer with
  the package's own declarations, so that a method can call the package's functions and they its
  methods. A call `(r.call M receiver …)` dispatches by the receiver's blueprint and is written
  `receiver.m(…)`. Replacing a class retires its old methods and removes the class from their
  dispatch lists. Only the final declaration of a class in a package installs its methods.
  Backtracking restores the prior dispatch entries and their owners.
- **Constants and layout.** A function without parameters whose body is a literal is written as a
  constant, and a number it names is written by that name (`LOWER_A <= letter`). Each function
  numbers its own fresh names, and a loop over a list named in the plural takes the singular
  when it is free. A call or list whose flat text passes the language's width (`write.width`)
  puts its arguments one per line.

The packages check writes the writer's package in all five languages, and `ground/writer-reads-back.ck` reads the BML
back. It compares every emitted constant signature with its numeric original, installs the
rebuilt integer and text recipes and invokes their numeric entries. The encoder and compiler
packages are written the same way. On this machine the
Python is parsed with its own parser. The package gate requires the generated Java and
TypeScript to check against their generated runtimes when javac and Deno are available.
The independent comparisons exercise the answer streams and their effects. A record takes as many fields as
memory holds: its fields are the arguments of one call, and the walker holds a call's values in
the region. To show a component with its dependencies, give `nums/write-text.ck` the subject and
language rows on the first two lines, then one dependency package path per line. For example,
`printf '%s\n' lens/participation.ck nums/lang-python.ck nums/view-patterns.ck bmf/items.ck | ./ck text nums/write-text.ck`
shows the participating declarations together. The writer follows references through the supplied
packages and computes how often their calls can answer. In a search, keeping the first result
still yields an iterable with zero or one element. A linked example, run as Python, C# and
TypeScript, agreed with the walker on empty input, a first answer of false, and a first answer of zero
with more candidates available. Repeated identical declarations coalesce.

Two tables of rows sit beside the packages. `nums/libraries.ck` lists, for a package, the packages it
calls into; given no dependency lines, `nums/write-text.ck` links those. `nums/packages.ck` gives a
package its package name, class name and one line of what it is, which the Java rows place in the
file's header. A name is a package-name row for a class, a function or a record; a union whose members
are not all records of the package is not declared and is spelled as the language's any type. A function
the package calls and no package declares is a row of `write.answers`, with how often it answers. A
block, a `let` or an `if-else` in a place that holds a value is written as statements that assign a
declared local where the language has `write.assign`, and as `seq(...)` or `let(value, name -> body)`
where it does not. Where a language has a `write.doc` row, each record, interface, function and method is
preceded by one line. The line is a sentence kept beside the node as a row of `nums/names.ck`,
`(write.row (write.doc owner method) "what it answers or builds")` for a method and
`(write.row (write.doc name) "...")` for the rest, which the Java, Python, C# and TypeScript rows print as a comment; a
declaration with no such row gets a line made from its name, its package and how often it answers. Where the Java rows have `write.composed`, a package that `nums/libraries.ck` links is not written again: its
class is imported and its declarations stay in it. The Java writer qualifies calls to linked
functions with their owning class. Thus a compiler call to `Instructions.encode` retains its
target even when the runtime also exports a method named `encode`. The component packages are
written in all five languages by the check `ground/checks/packages.mk`; the Java of each stands alone
in its own package and class, and the check refuses a part without its line.

The Java writer represents a leaf as `Object` because text and numeric leaves
can reach the same byte reader. Stream choices defer both alternatives and
evaluate only the selected one. The runtime writer derives shorter calls for
routed operations from the optional operands in `form/operations.ck`. It forwards
the supplied operands in order, including one-argument `file` and `id` calls.


The Java substitution package uses `Runtime.withNodeOperations(operations, body)` to work
with a host's numeric values. The host receives the numeric entry and evaluated operands
for blueprint, count, child, byte, leaf, pack, join and the checked member read. It supplies
boxed Java integers (`Long`) for counts, byte values and integer slots, Boolean leaf results,
and values with structural equality for comparisons. Catalogue entries compare with `Entry.of`.
A value read as a Form integer must be a `Long`. Other values raise the native `e.kind` fault.
`Fault.reason()` retains the original Form value, including a composite returned by the host.
The Java node constructor passes its entry and parts to join and expects a `Node` result.
The binding belongs to the calling thread for the duration of the body. A nested evaluation
restores its caller's binding on return or exception. A lazy computation that uses the binding
must be consumed inside that scope.

The instruction emitter uses the same host binding. A cell read (90) returns its value, or
Java `null` for an empty cell. A note (92) stores and returns its value. A recipe call (37)
receives the recipe followed by its evaluated operands in order. The host returns a
`Stream<?>` of answers, including an empty stream for a call with no answers. A Form fault
propagates with its original reason. `Runtime.need` yields an input once when it holds.
Both `false` and `null` exhaust that search. Numeric zero and an empty list each yield once.

The nested search in `ground/search-package.ck` calls an observer inside
guards, ordinary alternatives and first-answer alternatives.
`ground/search-trace.ck` supplies an observer that records every actual call
and compares both its history and the returned list with five explicit
references. The emitted Python, C#, TypeScript and Java ran against ordinary
language observers with the same results. One result contained both false
and integer zero. An unselected branch with an observable method call stayed
unvisited. A sixth invocation uses a concrete receiver whose field changes the result.
The caller names a local `answer2` and a parameter `answer2_`. The extra first iterator
required by query syntax uses the same normalized clause and name allocator as the other
iterators. Its generated binding becomes `answer2__`. The caller observes the receiver’s
field in all four foreign runtimes. `ground/search-reenter.ck` rebuilds the abstract
contract, concrete class and free function from the emitted BML. It dispatches on an
independently supplied observer and runs the six cases through the same observation
recipe. The portable comparison separately rejects an unknown method, a wrong argument
count, a wrong type inside a later alternative, and an implemented method presented as
an abstract contract. The target fixtures provide the small part of each runtime used by
this package. They run in `make check-held-back` when their toolchain is
available. `JAVA_HOME` selects a JDK; without it the host's own or Homebrew's openjdk is found, and with none the Java is said not judged.
Different declarations of the same name fault. A native search target can declare an operation's
answer count in its language rows. The BML row for `recover` lets the writer show the signature
provider's cleanup path. An external operation whose answer contract is unknown still faults
with `e.unbound` of `write.answers`. The shared writer rows for Form's integer division
and remainder admit an empty answer at a zero divisor. The projected PCM progress component
preserves this behavior through its frame and remainder calculations. Where an expression is
expected the writer takes no throw, Java no `let` and BML no sequence; the BML reader takes a
class of one interface only.

### Rattle and AnTT

`nums/lang-rattle.ck` is the Rust lens with a few rows of its own: its first row, `write.extends`, names
`nums/lang-rust.ck`, and `write.language` (`nums/render.ck`) takes the rows a lens has and then each row of
the lens it extends whose key it does not have. Before each function's body it writes what the nodes say the
function takes and gives, as AnTT clauses: `requires left { specs.int left }` for a parameter whose kind has
a claim row, `ensures { specs.int result }` for a result that answers once. The kinds are the signature's
after `kinds.apply`, so they are the solver's where it proved one. `nums/lang-antt.ck` writes a blueprint as
a record, a function as its signature and definition, and after it the statement of what it takes and
gives, `plus-meets : (left : Form.Val) → (right : Form.Val) → Form.Int left → Form.Int right → Form.Int
(plus left right)`, whose proof is a hole. The writer (`write.contract`, `write.claims`, `write.binders-of`)
writes these where a lens has a `write.contract-close` row for the function's head.

`nums/rows-read.ck` reads the text of any lens back to nodes by the same rows. A template's text is matched,
its holes are read as names, kinds or expressions, and Form's ordered choice tries every row, so the reader
also finds a text that more than one node is written as. An expression is read by the precedence its rows
give; a body may be lets, conditionals, throws and returns, as statements or as one expression. A name is
read as the entry whose spelling in the lens's casing and escapes it is; a kind the text does not name, a
local's or one written as the lens's catch-all, is left to the solver (`kinds.apply-decl`), as the writer
took it from there.

Where two nodes would be written alike, the lens names the node: Python writes `strict_eq(a, b)` and
`ne(a, b)` where it writes `same(a, b)` for `eq`, and the other statement lenses say the same in their
casing; each runtime has the operation under that name. Rust names an int, a text, a bool and a recipe
(`form::Int` and the others, each a `Val`). `ground/proof-lenses.ck`, which
`ground/nums-lenses.ck` runs, writes `ground/package-operations.ck` and `nums/substitution.ck` through every
lens, reads them back, and holds for each lens and package the count of functions read back to one node,
the one they were written from, and each other function with what came back: `unread`, `folded` (more than
one node) or `differs`. A row planted in Python's rows that writes `shift-left-logical` as `shl(` is refused:
`shift-left` then reads to two nodes; and a contract planted to say a text where the nodes say an int is
refused in AnTT and in Rattle. Six conditions over the members of a class are written in BML, C#, Python, Java and
TypeScript, with signs where the language has rows for them (`write.operated`) and as calls where it has none, and each reads back to its
nodes. C# says the kinds of such a call, `UnlessEmpty<Plant>(Plant.BED)`; the reader takes that for one call, as C# does, and not for two comparisons. What is still not read back, a loop among it, is in `proof-lenses`
(`floor/records.ck`), with checking the files with `antt check` and Rattle's bootstrap.

### Kept compiler identity

The compiler key combines the target ABI and native executable digest with the layout,
operations, doors, node definitions, emitters and unsigned-word dependencies. A staged
compiler also contributes the identity of its compiled leaves. A normal unit adds its
resolved call rows and values. The walker comparison changes the binary-word adapter
in a private copy, checks that the key moves, then restores the file and the original key.

The Java writer projects public methods and interfaces with `Fault`. An indexed read
checks the full-width index and the receiver before access. An out-of-range index
has no value. A non-indexable receiver faults with `e.kind`. The language row
`write.line-limit` sets the wrapping column for Java. The writer splits long
string literals into parenthesized concatenations between complete UTF-8
characters and escape sequences. Comment continuations stay inside the comment.

### Where does the compiler spend its work?

Use `make -s profile-shared` for package totals, then ask
`make -s profile-lowering` for individual sites. To inspect just the
compiler in a fresh environment, use

```sh
printf '?nums/compile.ck\n' | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-package-measure.ck
```

Each tab-separated line names the package, zero-based body position,
lower or reuse, elapsed nanoseconds, dependency reads including repeats,
replay steps, owner, method (a dash for a function), then the site, plan
and dependency chain IDs. Earlier sites can supply plans. A site timing
covers lookup and lowering. It excludes replay, formatting and the fresh
lowering comparison. These checks can affect later timings. Compare
several runs and keep the package order with a measurement.

`(nums.measure-lowering site)` takes a body site from
`(nums.body-sites package yes)`. The sample keeps the site, whether it
required fresh work, elapsed time, actual inputs and replay. Follow
the replay to see the source, rule, operands and emitted node for each
step. The query checks the plan against fresh lowering and the reads
against replay. It populates the ordinary plan history. Ordinary builds
do not collect these samples.

On macOS, `make -s profile-proofs` asks `nums.trusted` about each reflected
body with its package declarations in scope. Each package has its own choice
so its declarations unwind before the next one. The CSV records the path,
body count, ordered site and result digests, elapsed nanoseconds and retired
instructions. The samples include declaring the package, finding its bodies
and checking them. Computing the two digests and printing the row come after
the sample. A missing answer or fault identifies the package and site.
A successful result can still keep runtime checks.

Compare the first four columns with `make -s profile-proofs-installed`.
That run also installs executable bodies using the normal search loader.
The same inputs and answers let a reader compare the cost of those two paths.

On Apple silicon, `make -s profile-compiler` runs the native compiler on
the declarations in `ground/nums-compiler-cases.ck`. Each CSV row gives
the time and retired instructions for obtaining code, the time for a
typed call and IDs for the declaration, code, answer, execution and
compiler inputs. Counters come from the Darwin process sampler. Startup
is outside the measurement. Each case runs once, with the compiler
environment shared in row order. The comparison forces the reference
call tree through frames, requires an answer, checks the code against
the execution record and refuses a native fallback. Compare code and
answers across builds. The execution and inputs can change with the
compiler.

The profile loads host metrics before the compiler. Both install an Arm
encoder. That order leaves the compiler’s binding visible to the runtime
when it chooses which recipes to compile. The timing target uses the seed
alone. For a normal start, run `./ck text ground/nums-compiler-profile.ck </dev/null`
with a named `CK_FB` region and inspect `saved("walked")` there. Check the
uses, native answers and fallbacks for `arm.bytes` alongside its walked steps.

To inspect real compiler calls on Apple silicon, run
`make -s profile-compiler-calls > /tmp/compiler-calls.ck`. Read the
result with `./ck text lens/to-words.ck lens/all.ck < /tmp/compiler-calls.ck`.
Each case holds the label, original declaration, execution ID, code ID,
answer ID and observations. Each observation holds the body index, the
complete site from `nums.body-sites` and a `nums.call-sample` with the
number of answers, arguments of the first answer and that answer. The
site includes the owner and function. Its index is local to this package.
A recursive call can answer before its caller. Failed alternatives give
no answer. A sample carries real values and can contain private inputs.
It does not capture the surrounding store for replay of stateful calls.

To observe a source package, hold its nodes at
`(tuple nums.sample-calls nums.load-search)` during loading. The loader
wraps guarded function recipes as it installs them. It gives each concrete
method its own observer under both lookup keys. Template instances retain
their normal dispatch. Clear the selection
after loading. Set `nums.sample-calls` to a fresh request key during the
work of interest and to `no` afterwards. Read
`(held (tuple nums.call-sample request (tuple owner fn)))` for the
sample. For a method, use the pair of its class and method name as the
owner. Notes survive backtracking. Reusing a request accumulates answers.
An ordinary load installs no observers. A restored compiler cannot be
instrumented this way. Keep timing runs separate from collection.

The compiler profile checks each case against the reference evaluator.
Collection observes the active backend once per successful compilation and
checks its actual argument, including ABI specialization, and published code.
A direct recipe backend such as x86_64 reports a site with no body index
and the pair of `run.compiler` and the target as its owner. AArch64 reports
the package body sites, checks its compilation sample and replays
the first successful operand lookup against an independent linear scan.
The compiler substitutes leaf operands while walking their parent and
recurses into nested forms. Integer literals stay fixed. The first two
role names are compared directly when both exist. Other lookups scan in
order. A match needs a value at the same position. A missing value leaves
the operand in place, while an explicit false or zero replaces it.
For a splice, the value supplies a list of instructions. A missing pair
faults during expansion. A supplied empty list emits no words.

The profile compares substitution with a recursive walk using a linear
lookup. It checks a captured call before invoking the compiled code and tests
nested forms, empty lists, repeated names and unequal binding lengths.

The AArch64 compiler walks the pending functions by cursor. A duplicate
or a function with no callees advances the cursor. New callees follow
the remaining queue. The comparison checks the order on a shared callee
reached both directly and through another function.

During AArch64 label placement, a mark records the current instruction
position without consuming a word. An encoded word or a jump consumes one
position. When the following item is already encoded, the compiler scans
to the next structured item or the end and advances by the span length.
This keeps jumps and labels on the ordinary path and avoids a recursive
call for each word in a run.

Before invoking a sampled AArch64 program, the compiler profile walks the
captured assembly one item at a time. It checks the final position,
each label's last recorded offset and the packed bytes against the
published program. Synthetic inputs exercise nonzero starts, repeated
and adjacent labels, jumps, trailing words and wrapping positions.

### Asking the compiler about shared plans

Run `make -s bench-shared` to time an initial build, a repeated build
and execution of the resulting recipes across the package fixtures.
Both builds must match fresh lowering. The repeated build must lower
zero functions. When checking first use, the installation sweep accounts
for executable keys already populated by startup before timing the install.
Initial builds share the current process's history in
package order. Execution is checked against the direct evaluator.

`make -s plan-bindings` gives one line per package. After the path each
field follows body-site order and holds the site, complete function,
executable key and emitted recipe IDs, separated by colons. Group by
executable key within one compilation environment. Keep the package and
site beside every reference. The digest alone cannot authorize a recipe.

`make -s expression-bindings` reports subscript fragments in replay order.
After each package path, a field gives the zero-based body position,
zero-based replay step, fragment key ID and emitted code ID, separated by
colons. Join the body position to the corresponding field in plan-bindings.
The fragment key identifies a source tree in a slot layout. Group by
emitted code ID to find equal instructions. The census checks each
fragment against independent lowering and the entire plan against replay.
It measures neither heap bytes nor instructions skipped.

On Darwin, `make -s profile-shared` samples the compiler process around
initial and repeat builds in package order. It checks both against fresh
lowering and requires an empty repeat compilation list. Each row gives
elapsed nanoseconds, process CPU microseconds, retired instructions,
cycles, process peak footprint in bytes and the plan digest. The peak is
cumulative. Hardware counters depend on host support. Sampling has a
fixed cost, so compare corpus totals across interleaved runs and use
`bench-shared` for execution times.

When searching by content, `reflect.occurrences` skips leaves with a
different digest before constructing their reports. A matching leaf gets
its own origin, owner and enclosing use without descending again.
Composite nodes preserve quotation and declaration context. The final
test still checks the report digest. The unfiltered walk remains the
reference for report order and content.

To observe the search itself, select `reflect.matching-route` alongside
`reflect.occurrences`. Filtered searches call this entry directly.
`reflect.walk`, `reflect.visit` and `reflect.route` describe ordinary
walks and selected paths. A subscription to those entries alone does
not observe a filtered search.

Run `make -s plan-sharing` to see package-local pairs of declarations
that lower to the same plan. Each line gives the path, first and later
body positions, the two owner and method pairs, and whether the bodies
themselves agree. A missing method denotes a top-level declaration.
`make -s plan-census` includes every package and every body in site
order. Each field after the path gives the first matching zero-based
position and the dotted bytes of the plan ID, separated by a colon.

`(nums.plan-census plans)` checks structural equality on digest matches.
The query runs outside the compilation path. Equal code may share storage
within the same binding environment. Preserve each site's owner, signature,
arguments and receipt when considering reuse. Equality alone says nothing
about effects or whether a result can be reused.

### Reading one recorded delivery

`(nums.plan-receipt-at batch index)` projects one zero-based call from a
retained batch. It checks the batch count and index and uses the same
receipt projection as `nums.plan-deliveries`. It does not replay the
invocation or validate unrelated rows. Use the full projection when
checking every row.

`make -s bench-receipts` records the same fixtures as the invocation
benchmark. It times recording once per batch, projecting every call
and taking the last, and looking up the last directly. It compares
those receipts and the underlying answers against ordinary execution.
