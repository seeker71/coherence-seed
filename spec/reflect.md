# Reflect, emit and query

Three interfaces belong on the things themselves: a blueprint and a recipe say what they are
(**reflect**), an instance is made from parts and a thing is written out in a form (**emit**), and
what lies under a thing is asked (**query**, [`spec/query.md`](query.md)). Each is declared as a
component interface, a node, and implemented once at the meta level, so every blueprint and every
recipe has it and nothing is told twice.

## The two meta levels

A blueprint is an instance of the meta blueprint `b.object` (`nums/blueprints.ck`): its parts in order,
each a member with its key and kind, a method, an interface it keeps, or a template. `b.object` is
declared by itself. A method declared on `b.object` therefore runs for every blueprint: the method
call finds it by the blueprint of the receiver, and the receiver is the declaration.

A recipe is said by a signature, `(b.function result parameter..)`. The shapes a recipe is written in
are `r.function` (a signature, the kinds of its locals, a body), `b.method` (a name and a function)
and `b.function` itself; each implements the recipe interface. What is not written in one of them is
brought to a signature by the adapter table in `reflect.recipe-of`, so it reads through the same interface:

| Thing | Its signature |
| --- | --- |
| an entry a package declares as a function | the declaration's |
| an operation of the bootstrap | its row of `form/operations.ck`: what it gives (`int`, `b.bool` for a yes or no, `b.void` for one that answers nothing, `node` for any other node, `no` where it gives what it runs), then what it takes |
| an entry bound to a recipe | that recipe's |
| a plain `recipe` | any, for each name kept beside it, or for each argument its body reads |
| a `closed` recipe | the arity left after its captures, with an extra capture refused |
| a template | any, for each hole its arity says |

## The interfaces

They are declared in `nums/blueprints.ck`, beside the shapes they describe:

```
(r.type reflect.blueprint
  (b.interface
    (b.method reflect.parts (b.function reflect.part reflect.blueprint))
    (b.method reflect.methods (b.function b.method reflect.blueprint))
    (b.method reflect.faces (b.function b.any reflect.blueprint))))
(r.type reflect.recipe
  (b.interface
    (b.method reflect.parameters (b.function reflect.part reflect.recipe))
    (b.method reflect.result (b.function b.any reflect.recipe))
    (b.method reflect.arity (b.function int reflect.recipe))))
(r.type reflect.part
  (b.object (b.member reflect.place int) (b.member reflect.name b.any)
    (b.member reflect.kind b.any) (b.member reflect.many b.bool)))
```

`b.object` and `b.interface` keep `reflect.blueprint`; `b.function`, `r.function` and `b.method` keep
`reflect.recipe`. A part or a parameter is answered as a `reflect.part`: its place, its name (a
member's key; a parameter has none in the node, its name lies beside), its kind, and whether it takes
the rest. Each method is a search: `reflect.parts` answers the parts one at a time, in order.

`nums/reflect.ck` is the level of a thing in hand, a component package of functions over those methods:

| Function | Answers |
| --- | --- |
| `reflect.lookup` entry | the declaration cell, including the absence of a declaration. Entry checks use this same recipe before the classes are installed. |
| `reflect.shape` entry | the shape its package declares |
| `reflect.of` node | the shape of its blueprint |
| `reflect.up` node | its blueprint, that one's, and so on to the root |
| `reflect.parts-of` blueprint | its declared parts, or its lexicon fields with their declared kinds. A name alone has kind `any` |
| `reflect.methods-of` blueprint | its methods |
| `reflect.place` blueprint, name | where the part of that name stands; found once and kept in a cell |
| `reflect.part-of` node, name | the part of that name, each of the rest for one that takes the rest |
| `reflect.recipe-of` thing | its signature, as in the table above |
| `reflect.parameters-of`, `reflect.result-of`, `reflect.arity-of` | the recipe interface on any recipe |

Emit is in the same package:

| Function | Does |
| --- | --- |
| `emit.instance` blueprint, parts | makes the instance, and refuses it at the make: `part-count` for too few or too many, `part-kind` with the place, the kind declared and the part given, `no-blueprint` for an entry nothing describes |
| `emit.written` thing, form | writes the thing in the form: one act, the form an argument |

A form is an instance of a class that keeps `emit.target`, an interface of one method, `emit.write`:
`(emit.records)` gives the stored records, `(emit.print)` the canonical print, `(emit.words)` the
lens's words, `(emit.code)` what `compile` answers for a recipe where the emitter is loaded. A recipe is built by
`emit.instance` of `r.function` from a signature, its locals and a body, checked like any instance.

The solver and blueprint checker read the members and faces of each object through its methods.
The observer enumerates method declarations the same way. A computed `r.make` checks the fields of a
declared object against its constructor signature before joining them. Lists still accept arbitrary parts.

## Query stands on them

The query engine reads through reflect and makes through emit. A part by name (`.kind`) is
`reflect.part-of`. The text form finds a step's class by `reflect.faces` and what it takes by
`reflect.parts-of`, and builds the step with `emit.instance`, so a step given the wrong number of parts
or a part of the wrong kind is refused where it is made. Reflection is asked as steps, and its answers
are nodes like any others:

```sh
make ask Q="'r.function parts {.place, .name, .kind}"         # the parts of a blueprint
make ask Q="'q.step methods .name"                           # the methods of an interface
make ask Q="'add parameters .kind"                            # an operation of the bootstrap
make ask Q="'part.load {arity, result}"                       # a function of a loaded package
make ask Q='file("lens/rows.ck") up'                          # a node's blueprint, up to the root
make ask Q='lines open .declarations [.shape :b.object] {.name, count(.shape parts)} | rsort(.1) | take(3)'
```

Where a thing is declared and who uses it are queries over the files (`spec/query.md`, 4 and 9).

## What an expression gives

What an expression gives is declared on its shape in `nums/blueprints.ck`: `r.plus` keeps the method
`blueprint.gives`, declared by its signature alone as in an interface, which says `int`, `r.eq` says `b.bool`, `r.fail` says `b.void`, so
`'r.plus methods [.name = 'blueprint.gives] result` answers `int`. A shape that gives one of its
parts (`r.and`, `r.if`) declares none. The scalar kinds are declared the same way, each an interface whose
method `blueprint.test` says how a value is known to be of it: `int` tests that the blueprint is `int`,
`node` that the value is no leaf and no list, `b.bool` that it is `yes` or `no`; `b.any` and `b.anything`
declare no test. The search inlines a kind's test, lowered once, at the place it checks
(`nums.kind-test`), where a table `nums.entry-tests` stood. `make ask Q="'int methods {.name, result}"`
answers `blueprint.test b.bool`. What an expression shape lowers to in the search is declared on it too: its
method `blueprint.lowers` returns the operation (`r.plus` gives `add`) or the template (`r.if-else`) it
becomes, and `nums.lowerings` holds them, where a table `nums.search-ops` stood. The result tests of the search (`nums.gives` in `nums/search.ck`)
read these declarations and the rows of the operations, where a table of their own stood.

## Asked by a query

`emit.instance` is asked by the query engine; the makes in the packages (`r.make`) are checked afterwards, by
`nums/blueprint-check.ck`. Seen by asking, 2026-11-30: `{3} made('q.at)` answers `(q.at 3)`, `{"x"} made('q.at)` is
refused `(list "part-kind" q.at 0 int "x")`, `{1, 2} made('q.at)` `(list "part-count" q.at 1 2)`;
`node(". .1") written('emit.words)` answers `(q.then (q.self) (q.at 1))`, and the print and the records of a node are
written the same way.
A package path such as `"nums/arm.ck" written("nums/lang-java.ck")` uses the same renderer and dependency rows as the command line. The query loads the writer only when requested.

Open: `make ask Q='saved("open-parts") [.0 = "kinds"]'`.

An observed function name or receiver method key can be wrapped in `reflect.trace`.
Its methods `reflect.names`, `reflect.calls`, `reflect.answers`, `reflect.steps` and
`reflect.leaves` read the witness cells described in [kinds](kinds.md).
A missing name table yields an empty list. Counts start at zero.

### Which call returned a value

To keep individual results, add `answers` and a limit after the skip
count in the [package observer](kinds.md). For example, to observe the
writer while it prepares a TypeScript view, run

```sh
make kinds
printf 'nums/write-text.ck\n127\nanswers\n20\nnums/write.ck\n' | ./ck text nums/kind-observing.ck > flow.ck
printf 'nums/arm.ck\nnums/lang-typescript.ck\n' | CK_MEMORY_BYTES=2147483648 ./ck text flow.ck > returns.ck
make ask Q='"returns.ck" open .reports * {.who, .when .ordinal, .how .call-number, .how .answer-number, .what .form}'
make ask Q='"returns.ck" open .omitted'
```

`who` names the wrapped function or receiver method. `where.content`
identifies its original recipe. `when` gives the local window, return
order and machine steps sampled at call entry and answer. Nested calls
can finish before their callers. Call and answer numbers in `how` count
separately for each watched key. A generator can answer several times
with the same call number, even with the same value. `what` describes
the actual result. `why.arguments-id` identifies the argument tuple,
including a method's receiver. It cannot establish the caller's intent.

For a nested result, `why.caller` gives the nearest watched call active
at entry. Ask for its key and call number alongside the nested result.

```sh
make ask Q='"returns.ck" open .reports * [.why blueprint = reflect.called-by] {.who, .how .call-number, .why .caller .watched, .why .caller .call-number}'
```

The caller includes its recipe ID, argument ID, window and entry step.
It can be identified even when its own answer falls outside the limit.
A resumed generator keeps its original caller. A failed alternative
leaves no caller on the next branch. Between watched calls there may
be unwatched calls. A report with `reflect.applied-to` records arguments
alone. It makes no claim that the call was the program's entry point.
Call numbers are local to a watched key in one run. Compare links only
within the same recorded window. Nesting alone cannot establish which
returned value a caller used.

Read `activations` in entry order and `reports` in return order. Each
entry pairs `started` with the nearest watched `caller` or `b.missing`.
The observer keeps entries even when an alternative backtracks. At
close it checks each retained caller against earlier entries and
matches returns to their recorded calls wherever both are retained.

```sh
make ask Q='"returns.ck" open .activations * {.started .watched, .started .call-number, .caller blueprint}'
make ask Q='"returns.ck" open {.omitted-calls, .omitted}'
```

The limit applies separately to each list. `omitted-calls` counts later
entries and `omitted` counts later answers. A nested call can return
within the answer limit after the entry list fills. A call without a
retained return has no recorded outcome here. Its absence alone cannot
distinguish failure, a fault or a return beyond the limit.

A saved window includes the values, which may themselves contain private
data. Keep it within the original access boundary. To share a subset,
project only the fields the reader may see.

In Form, load `nums/kind-observe.ck` before the packages being observed.
Use `kinds.begin-answers` with the limit before installing wrappers.
`kinds.observe-keys` installs a selection together so nested calls can
see each other. Pass the returned keys to `kinds.restore-keys` before
calling `kinds.end-answers` with the window number. A wrapper from an
earlier window cannot publish into a later one.

### Recording a generated call

The observation lenses record selected functions during ordinary calls.
Generate the Python view with `ground/reflect-python.ck` in place of
`nums/lang-python.ck`. For a thread's completed work use `form.drain()`
in Python, `CallWindow.drain()` in Java, `CallWindow.Drain()` in C#
or `observe::drain()` in Rust. TypeScript's `drain()` covers its module
instance. A drain takes the accumulated window and starts another. Each
retains up to 4096 entries and 4096 deliveries, with counts for omissions.
Finish iterators before draining. Use explicit windows to separate
interleaved work. Plain language views have no observation hooks.
These windows may include private arguments' identifiers and actual
return values. The caller chooses where to save them.

The Python runtime also supports explicit selection.
Generate `form.py` and `reflect.py` as described below. With both modules
on the import path, a consumer can save the returns as numeric nodes.

```python
from pathlib import Path
import reflect
from form import CallWindow, stored

watch = CallWindow(reflect, ["occurrences", "route"], 128)
hits = list(watch["occurrences"](42, [[42], 42], "sample"))
Path("calls.ck").write_bytes(stored(watch.finish()))
```

```sh
./ck run nums/check-returns.ck < calls.ck
make ask Q='"calls.ck" open .reports * {.who, .when .ordinal, .how .call-number}'
```

The window uses a private copy of the module's function bindings on one
thread. Unwatched package functions can call watched ones in that copy.
Calls through the original module, imported functions and methods are
outside this observation. An iterator enters on first demand. Each
resumption restores its caller, and yielding releases the active call.
Closing the window ends observation and refuses further resumptions.

For these calls the key names the Python module and function. The code
ID covers the marshalled Python code object, which can include the file
path and varies with the interpreter. It does not identify a Form recipe,
a source revision or the contents of globals. Window numbers are local
to the runtime module. Positions count entries and deliveries. They
carry neither a wall time nor a Form step count.

The checker rebuilds witnesses from the reports and runs the Form window
checks in a fresh process. It checks retained ancestry, event order,
per-key sequences and omitted counts, then reconstructs the reports and
returns the window ID. The first counter for a key can reflect activity
before capture. A consistent recording does not authenticate the producer
or recover omitted events.

### Recording compiled Rust returns

The writer can add observation to selected package functions. The
[example lens](../ground/reflect-rust.ck) extends the Rust observation
templates and names the functions to watch in a `write.openings` row.
The writer supplies the parameter names and the content ID of the
resolved NUMS function it renders. Openings are shared by equal bodies,
so the selection must explicitly include their aliases. The writer
also refuses a selection that emits a constant without a callable
opening. Reports use
the Rust module path and emitted function name to distinguish calls.

Generate the observer and the instrumented package in a fresh `out`
directory. The reference program exercises the ordinary comparisons,
captures a recursive walk, and writes the window and its ID.

```sh
./ck text nums/runtime-rust.ck > "$out/form.rs"
./ck text nums/observe-rust.ck > "$out/observe.rs"
for fixture in aliases both
do
    printf %s "$fixture" | ./ck text ground/observe-aliases.ck > "$out/$fixture.ck"
done
printf '%s/aliases.ck\n%s/both.ck\n' "$out" "$out" | ./ck text nums/write-text.ck > "$out/twins.rs"
printf 'nums/reflect.ck\nground/reflect-rust.ck\n' | ./ck text nums/write-text.ck > "$out/reflect.rs"
printf rust-observed | ./ck text nums/reflect-reference.ck > "$out/main.rs"
(cd "$out" && rustc --edition 2021 main.rs && ./main)
./ck run nums/check-returns.ck < "$out/observed.ck" | cmp - "$out/observed.id"
```

Use `observe::capture(limit, || ...)` for a synchronous window on the
current thread. It returns the original result and an `AnswerWindow`.
A search returns a vector in this view. The observer records its elements
in order when that vector returns. These events describe deliveries
at the function boundary. They do not date intermediate yields or the
steps of a Form evaluator. Unwinding restores the caller. Report
construction runs outside the capture so it cannot observe itself.
The code ID identifies the rendered function node. It makes no claim
about the bytes produced by the Rust compiler.

### Recording compiled Go returns

The [reflection](../ground/reflect-go.ck) and [arithmetic](../ground/antt-go.ck)
lenses select functions by definition. For example, generate the two files
in the arithmetic package alongside the Go runtime and reflection package.

```sh
printf 'nums/antt.ck\nground/antt-go.ck\n' | ./ck text nums/write-text.ck > body.go
printf nums/antt.ck | ./ck text nums/observe-go.ck > observe.go
```

Call `w := WordArithmetic.NewCallWindow(512)`, then
`w.WrappingAdd(1, 2)`. Save `form.NodeRecords(w.Finish())` for replay with
`./ck run nums/check-returns.ck`. The window belongs to one caller. Parallel
readers use separate receivers. The runtime assigns serials across packages
within one process. Each ordinary observed Go call owns its receiver
until it publishes the completed window for its package. `TakeLastCall()`
claims this slot once and returns nil when empty. Concurrent completions
can replace it. Only a displaced, unclaimed window can supply storage
for another call. The runtime clears its private values before reuse.

The Go lens uses `(write.binders "form.Detached(" write.name ")")` to
copy each input at the public boundary. Nested calls share private Form
values. Each delivery keeps its value and the immediate call edge.
The public result is a separate copy, so changing a returned slice
cannot change the recorded result or the input. This relies on immutable
Form values inside the observed call. Shared slices within a copied
value remain shared, and cycles fault. `Finish()` constructs identifiers
and reports. Explicit receivers still check retained results for
mutation when closed.
A selected body calls other selected functions through its receiver.
An unselected helper ends that chain. A compiled loop records one entry,
even when the source uses tail recursion. For a function returning several
answers, delivery order is the order in the completed result slice.

The package check compares concurrent walks of the same shape with different
source labels. It also follows the carry calculation and audits two AArch64
images as data. Changing the first operand of the sum from register one
to register zero conflicts with the supplied goal. Neither image runs.

### Recording TypeScript generators

The [TypeScript lens](../ground/reflect-typescript.ck) uses the same
openings. Run `./ck text nums/observe-typescript.ck </dev/null > observe.ts`
beside the generated modules. Append the output of
`printf nums/reflect.ck | ./ck text nums/observe-typescript.ck` to the
selected reflection module, giving its registered path. Do the same for
each selected package with its own path.

Import `CallWindow` from `./observe.ts`. Use `w.run(() => walk.next())`
for each synchronous step of a generator. The first step assigns its
window. Each yield restores the caller until the generator resumes.
Resuming in another window faults and closes the walk. Exhaust it or
call `w.run(() => walk.return(undefined))` before `w.finish()`.
The scope ends when the callback returns, including a callback that
returns a promise. Save the answer with `nodeRecords` from `./form.ts`.

The package check alternates two walks and makes unrelated calls between
yields. When both tools are present, it also compares the ordered recipe,
argument and result identities, call numbers and return ordinals from
the Go and TypeScript carry and image audits.

### Recording C# iterators

Generate `Observe.cs` with `./ck text nums/observe-csharp.ck` alongside the
[observed reflection package](../ground/reflect-csharp.ck). Generated
classes register their entries before their first method runs, so the
first watched call can identify a quoted argument. A key combines the
emitted name and the recipe digest. Identical names with identical bodies
share that key. It carries no claim about which file called the method.

Use `w.Run(iterator.MoveNext)` for each step on the same thread. Between
steps another window can advance a different iterator. Exhaust or dispose
the iterator before calling `w.Finish()`. Save the result with
`Runtime.NodeRecords`. The AnTT example calls AddBits recursively, so
the C# history retains the recursive entries and their individual returns.

### Recording Java streams

Generate `form/CallWindow.java` with `./ck text nums/observe-java.ck`.
Use the [selected Java lens](../ground/reflect-java.ck) and call
`w.run(() -> Reflection.occurrences(subject, tree, source))`. Run each
pull under the same window on its creating thread. Exhaust the stream
or use try-with-resources to close it. Save `Runtime.nodeRecords(w.finish())`.
A stream records its opening when constructed. Delivery counts values
actually pulled through each observed boundary. An inner stream can
supply several values before the outer stream delivers its first one.

The package check compares Java and C# on the recursive arithmetic path.
It also tests two forms of changed evidence. Form rejects a report with
an old content ID beside a new value. A replacement consistent within
itself passes structural replay. Comparing the reconstructed window ID
with the separately retained original detects that substitution. Anyone
able to replace both the window and its receipt can change this evidence.

## A value and its occurrences

`reflect.inspect` returns a `reflect.report` in NUMS. The fields are nodes, so a second
`inspect` can describe the report itself. Reading a report neither evaluates its
subject nor creates a history of observations.

The generated Java view exposes `form.reflect.Reflection.inspect(value)`.
For example, `Reflection.inspect(42L).what().extent()` returns one.
The Java runtime can inspect a local value without a host. It uses the
generated numeric bindings for entries, UTF-8 for text, signed octets
for integers and eight octets for fractions, NaN in its one form. `Runtime.Raw.bytes` wraps octets and `Runtime.Raw.composite`
takes a numbered blueprint and ordered parts. Named access on an anonymous
node faults. Generated records provide their own blueprint and field order.
A report can itself be passed to `inspect`.

An installed `Runtime.withNodeOperations` binding takes precedence. Without
one, only blueprint, leaf, count and single-input ID have local fallbacks.
An unnumbered entry, cycle, conflicting registration or unsupported host
value faults. Numeric registration establishes spelling and identity. It
confers no authority. A local report cannot recover an unrecorded origin
or intent.

The TypeScript view can run `inspect(value)` locally. The writer includes
each entry's numeric identity alongside its spelling. With no evaluator
registered, the runtime uses those numbers to compute content IDs for
values and reports. An unknown entry or a cycle faults. The view has no
access to a source location, writer or purpose unless supplied separately.

The C# writer emits numbered entries for the same purpose. In the
generated assembly, call `Form.Reflect.Reflection.Inspect(value)`.
With no host operation bound, `Runtime.Id` walks the local structure
using an explicit stack. Equal children contribute at each position.
A cycle, invalid UTF-16 or an unknown entry faults. A supplied node
operation still handles identity during its binding. A local ID says
nothing about who wrote the value or why.

The Python module exposes `inspect`, `occurrences` and `ancestors`.
Generate the runtime and the view together. In a new output directory
pointed to by `out`, run the comparison from the repository.

```sh
printf form.py | ./ck text nums/runtime-text.ck > "$out/form.py"
printf 'nums/reflect.ck\nnums/lang-python.ck\n' | ./ck text nums/write-text.ck > "$out/reflect.py"
printf python | ./ck text nums/reflect-reference.ck > "$out/reports.py"
python3 -B "$out/reports.py"
```

The local Python runtime checks numbered entries, reads generated records
in declaration order and hashes shared structures without traversing a
shared child twice. Each position still contributes its own child ID.
A list containing `True` differs from one containing `1`, including inside
a report used to recover ancestors. For external operations,
`with form.node_operations(handler)` supplies a callable receiving the
numbered operation and its arguments. Leaving the context restores the
previous binding. An unbound external operation raises `Fault`.

Go and Rust can read a generated record locally, including a report
returned by the same package. Go exposes `Reflection.Inspect(value)`.
Rust exposes `reflect::inspect(value.into())` and projects fields in
declaration order when read. Both use the entry numbers emitted by the
writer and reuse the identity of a shared child at each occurrence.
A bound evaluator handles single-argument identity while installed.

The package check builds standalone programs with `go` and `rust` as
inputs to `nums/reflect-reference.ck`. They compare the IDs of each
value, its report and the report about that report against Form.
The programs include a merge with distinct author and commit times,
repeated returns from a nested call and a rejected self-parent.
They replay evidence collected in Form. They do not establish that
a host observed the original execution.

To compare a generated view with Form, put `nums-reflect.ts` beside its
generated imports and `form.ts`. Run `./ck text nums/reflect-reference.ck </dev/null`
from the repository and save the output beside them as `reflect-reference.ts`.
Run `deno check reflect-reference.ts` and `deno run reflect-reference.ts`
there. The package check does this when Deno is available. Form supplies
the expected IDs of the input, the report and the report's own report.
For Java, pipe `printf java` into the same reference program and save the
result as `Reports.java`. Run it with the generated Java packages and
runtime on the classpath. For C#, pipe `printf csharp` into the reference
program, compile the resulting `Reports.cs` with the generated packages
and `Form.cs`, and call `Reports.Check()`. The package check compares
these views along with Go and Rust when their tools are available. Each reconstructs
returns from a watched Form call with a failed alternative and repeated
answers. Each checks that a call cannot be its own parent. The recorded
step readings belong to the Form run.

* **What** includes the value, content identifier, blueprint, leaf flag and extent.
  The root has no enclosing blueprint.
* **Who** names the nearest syntactic declaration in a file, or the recorded entry
  in a fallback. A name in quoted data describes syntax. It establishes neither
  execution nor authorship.
* **Where** gives the supplied file path, the content identifier of its root and
  zero-based child positions. Compare the root identifier before reusing positions.
  An execution fallback carries a code offset instead.
* **When** gives the recorded step within the observed run. Steps from separate
  runs do not establish an order between them.
* **How** gives a declaration's body or the argument mask of a fallback.
* **Why** gives the return kind and reason recorded for that fallback.

`(b.missing)` marks an answer without evidence in this context. A zero offset,
an empty path and a false value each retain their own meaning. Equal values share
a content identifier. Each visit through `reflect.walk` keeps its own path and owner.
A bare value carries no claim about the file or run that produced it.

For an explicit NUMS call or construction, `inspect-tree` reports the site
in `how`. Its operator is `r.call` or `r.make`. The site keeps the target,
argument count and source position. Each immediate child points back to
that site through `why.enclosing`. The target has `why.child-index` zero
and the arguments start at one. Any reason already carried by that child
remains under `why.basis`.

A site beneath Form `quote` or NUMS `r.literal` has `quoted` set to yes.
This describes syntax. Even an unquoted site can be in an untaken branch.
The walk follows stored children only, so a recursive call contributes a
site without causing another visit to the callee's definition.

A declaration inside a quote belongs to the enclosing definition. It
cannot change the owner of its descendants or supply a method statement.
An unquoted method keeps the class as owner and reports its body in
`how.recipe-body`. Quoted calls still show their target and arguments.

To check one component, run the following command. The Form ground
program reads the source and constructs the expected reports directly
from its children. It compares all six fields in occurrence order with
`inspect-tree`. Missing times and reasons are part of the comparison.

```sh
printf '%s\n' nums/reflect.ck | ./ck text ground/inspect-occurrences.ck | ./ck text lens/to-words.ck lens/all.ck
```

`make identity-audit` applies the comparison to every discovered search
package. Its `occurrences` file pairs each path with the number compared.

Use `ancestors` on an unmodified `inspect-tree` report to see the surrounding
expressions, nearest parent first. Select the source explicitly. The reader
reconstructs the occurrence from that tree and checks the entire report before
returning any parent. A different path, changed edition, invalid position or
altered report gives no rows. A root has no parents either.

```sh
make ask Q='"nums/antt.ck" inspect-tree [.who = math.add-bits] [.what .form = r.parameter] | take(1) | ancestors("nums/antt.ck") {.where .position, .what .form}'
```

Each parent is a report. Apply `intent` after `ancestors` to read declared
purpose, or `inspect` to examine the report itself.

### Finding every occurrence of a value

Start from a value and choose a source path and its expected root ID.
For example, save the lowercase ID from a reviewed edition before
looking for the entry in a later process.

```sh
edition=$(printf '"nums/antt.ck" open id\n' | ./ck text nums/ask.ck)
printf 'math.add-bits find-value("nums/antt.ck","%s") .why .reports * {.who, .where .position, .why}\n' "$edition" | ./ck text nums/ask.ck
```

A framebuffer value works too. Select the cell in its own region,
then apply `find-value` to the value. For an inspection report use
`.what .value` first to search for its subject. Without that step
the report itself is the subject.

The result keeps the subject's inspection, including its prior reason
in `.why .basis`. Read `.why .comparison .verdict` before interpreting
`.why .reports`. A `match` with an empty list means the supplied value
does not occur in that edition. A conflict, invalid pin, unavailable file
or unreadable node yields no occurrences. Lookup uses the same read for
the source comparison and the walk. A pin checks content. It grants
no access and does not establish authorship.

Each match has the same content ID as the subject. Reports follow
source order and retain every position, including repeated references,
anonymous values and quoted syntax. Use `ancestors` or `intent` on
each report. An equal subtree cannot tell us which occurrence produced
a runtime value. No declaration is run and no other file is searched.

For an in-memory tree, `(reflect.occurrences subject tree source)`
returns the individual reports. The tree supplies the edition ID.
The caller supplies the source label. The generated Java and TypeScript
functions are `Reflection.occurrences` and `occurrences` respectively.

### Declared purpose

Use `intent` on an inspection report to see what the language writers
were told about a package, definition or method.

```sh
make ask Q='"nums/antt.ck" inspect-file intent .why .statements * .message'
make ask Q='"nums/antt.ck" inspect-tree [.who = math.add-bits] intent .why .statements * {.target, .where .source, .where .position, .message} | take(1)'
```

The query indexes the two writer tables when it prepares an `intent` step.
A package root matches its exact path in `nums/packages.ck`. A declaration
and its occurrences use the enclosing name in `nums/names.ck`. A method
declaration uses both the owner and the method name. Each statement carries
its lookup key, the table path, the table's content ID and a zero-based row
position. The table ID identifies the edition of the statement. A name
match alone cannot establish that it describes this version of the code.

`why.statements` retains every matching text in table order, including
disagreements. `why.basis` keeps the prior reason, such as an argument's
role in a call. The statement describes the owner even for a quoted
occurrence. It supplies no evidence that a call ran or that a particular
person wrote it. With no match the original report stands. Applying
`intent` twice leaves a declared reason unchanged.

In Form, bind `(reflect.index-docs path rows)` to a catalog and pass it to
`(reflect.intent report catalog)` in the same process. The index belongs
to that path and content ID. A changed table gets its own catalog. The
report retains the statements as nodes and can itself be inspected.

## Evidence from a run or a compiler

In a selected region, `inspect-node` resolves a positive handle through the node
table. Its location includes the region and collection. A change of collection
during the read leaves no report. The writer is the program stamped on the row.
A zero stamp supplies no program. A handle can be reused, so retain the content
identifier with the observation. The collection is an observation context and
does not date the last write.

For a room reference, `who.program` still names the writer of the immutable
reference. The room header separately records the program that allocated
the room or most recently stored into it (`how.last-writer`), its declared
layout and its capacity in bytes. `when.writes` is the room's 32-bit store
counter. A failed compare-and-swap leaves it alone. A rolled-back store
restores the counter and writer together. It can wrap, so it cannot serve
as a timestamp or an ordering between rooms.

The reader follows room boundaries from the start of the selected region
and rechecks the counter, writer and reclamation state. An unresolved
reference supplies no room evidence. Metadata describes the room currently
at that offset. Reuse can change the room, and concurrent reads do not
provide an atomic snapshot. Reading metadata never loads the room payload.

A handle is local to one mapping. After a restart even the region name,
handle and collection together can point to a different subject. The Form
reader gives each successful watch a local number and marks cached nodes
with that number. Reopening the region rebuilds the cached value on first
use. The number stays local to the reader.

For comparison across observations, `where.process-id` is the PID in the
framebuffer header. It identifies the publishing process as recorded there.
It does not identify the author of a node. `where.reclaims` counts
reclamations observed in that region. The reader checks these fields and
the collection again after loading a report.

Use `at-node` after `inspect-node`, `inspect-writes` or `inspect-cell-writes`
to require the recorded location and content. It recomputes the subject
facts before comparing the content ID. A mismatch leaves no row. Process
IDs can be reused and counters can wrap. Matching observations cannot
prove continuity, an unchanged mutable payload or the authenticity of an
event.

### What native code answered

The comparison fence can retain the first checked answer of a watched
entry. Use a private run. Before calling the entry, clear the old sample
with `(note fence.matched no)` and select it with
`(hold fence.watch entry)`. The existing `hands` comparison must be armed
and the call within its comparison budget. Read `(held fence.matched)`
before leaving the scope. Restore the previous watch and clear the sample
when finished. The next matching invocation replaces the sample. Other calls
leave an earlier sample in place. A match covers only the first answer. An
unfenced call, an observed machine read, a skipped check and an installed
implementation alone give no positive evidence.

```sh
make ask Q='region("/ck.name") cell(fence.matched) inspect {.who, .where .content, .when .call-number, .how .answer-number, .why .disposition}'
make ask Q='"healed.ck" open * inspect {.who, .how .taken-id, .why .native-id, .why .walker-id, .why .withdrawn}'
make ask Q='"skipped.ck" open * inspect {.who, .how .walk-id, .why .skip-id}'
```

The source is the content ID of the recipe. The walk ID includes the
arguments. Call numbers order comparisons within a run and answer numbers
start at one. A match names the two outcome IDs. The fence treats two
non-exhausting kinds of nothing alike, so the IDs can differ. Healing
records the removed image or entry when available and lists dependent
withdrawals. A skip supplies a reason. The older healing and skip records
have no comparison serial. A plain match carries no image ID.

Inspection checks record structure and the comparison relation. Invalid
rows get the ordinary structural report. A saved record is a claim from
its writer. It cannot authorize an installation or prove the identity of
an executing image. The records and the report's value include arguments
and answers. Keep them inside the run's access boundary and share only
authorized fields.

### Which image ran

A watched entry can also retain the content ID of the image or entry
point supplied to native execution. Use the tagged form of `hands` with
the matching fence in a private run. For an already compiled entry
`e` and a comparison limit `limit` the setup is

```
(note fence.dispatch no)
(hold fence.watch e)
(hold hands (join hands (all (choice (bound fence.compare) limit))))
```

Read `(held fence.dispatch)` after the call and before another watched
comparison. Restore both controls and clear the sample afterward. The
limit counts calls per binding, including earlier calls. An absent
sample proves nothing about execution. The ordinary two-element list
still selects the original comparison protocol.

```sh
make ask Q='region("/ck.name") cell(fence.dispatch) inspect {.who, .when .call-number, .how .image-id, .why .disposition}'
make ask Q='"dispatch.ck" open inspect {.where .content, .how .walk-id, .how .answer-number, .how .image-id, .how .taken-id}'
```

The dispatch record links the selected image ID and call number to
the comparison. A first match, a disagreement that faults
(`fence.rejected`), a withdrawal or a skipped comparison can replace
the sample. A later disagreement can supersede an earlier match.
The executing image and any image removed afterward have separate
fields. Replacing the installed image cannot change an earlier record.
The fence compares a native result after execution. It does not verify
the image before running it. A reader checks the digest shape and
agreement of any repeated call numbers. The writer and the retained
record still need a trusted source.

### Watching more than one comparison

Before arming the tagged watch, initialize a private window with a
positive capacity, zero omissions and an empty list. For example,
`(note fence.window (join fence.window (tuple 8 0 (list))))` keeps
the last eight observations. Each update copies the retained list,
so choose a small capacity for a busy entry. Without a window the
watch keeps only the latest sample.

```sh
make ask Q='region("/ck.name") cell(fence.window) inspect .how {.capacity, .omitted}'
make ask Q='region("/ck.name") cell(fence.window) inspect .how .reports * {.who, .when .call-number, .how .answer-number, .how .image-id, .why .disposition}'
make ask Q='"window.ck" open inspect .how .reports * .how inspect .what .form'
```

Read `(held fence.window)` to take an immutable snapshot. Save that
node with `bin.write` for the file query. Clear the window with
`(note fence.window no)` when finished. Like the latest sample,
these notes survive backtracking, including a disagreement that faults.
The records contain closed calls and answers. Keep the window within
the same access boundary as the watched call.

The reports are in observation order, oldest first. A first match
and a later disagreement can share one call number. Omitted counts
displaced observations only. Unwatched calls, later matching answers
and comparisons beyond the budget leave no rows. Numbers from separate
runs cannot order their events. A new run starts its own window.

NUMS checks the capacity, occupancy and each dispatch before exposing
the history. Positive omissions require a full window. Malformed
windows, including nested windows, receive
a structural description. Inspection never follows nested histories.
The shape of a window cannot establish its origin or completeness.

### Continuing a watched entry across a restart

Load the watched definitions and the native fence before
`nums/ask-libs.ck`. Run this in a private process with the selected
image installed. The action is a local zero-argument recipe.

```
(nums.watch-segment raw expected entry contextId capacity limit action)
```

For the first segment pass `no` for raw and `(id (list))` for expected.
Supply a fresh context ID, for example the content ID of a distinct
run record. Capacity and comparison limit must be positive integers.
The limit still counts earlier calls on the binding. The result pairs
the first outcome of the action with a `fence.segment`. Keep the
segment's canonical bytes from `bin.write` private. Keep its node ID
separately as the trusted expectation for the next process.

On restart pass the saved bytes, their expected node ID, the same
entry and a new context ID. The helper checks the encoding, ID, entry,
immediate context change and window before calling the local action.
A mismatch faults `e.image`. No recipe or image from the saved bytes
is installed or run. The caller selects the new image and budgets.
After the action the previous watch, comparison controls and samples
are restored. Previously empty controls and samples are disabled
with `no`. Other effects of the action and the fence remain visible.

```sh
make ask Q='"segment.ck" open inspect {.who, .what .content, .when .parent, .when .context-id}'
make ask Q='"segment.ck" open inspect .how .reports * {.when .call-number, .how .image-id, .why .disposition}'
```

Each segment contains its own window. Match a child's parent ID to
the previous segment's content ID. Two children can name the same
parent. Their call numbers are local to their own runs. Inspection
does not follow the link, replay the action, or prove the identity of
the writer. The caller owns the context labels and the trust placed in
the expected ID. The helper cannot detect reuse of an older context
or a stale pair of bytes and matching expectation.

### Auditing and extending a whole watch path

Use `nums.watch-chain` when an earlier segment matters for the decision
to resume. It takes the same arguments as `nums.watch-segment`. Start
with `no` and `(id (list))`. Its result pairs the action outcome with
a nonempty list of segments in parent order. Save the canonical bytes of
the **whole list** privately and pin the list ID separately. Supply both
to the next process. A segment ID identifies the parent inside the list.
The list ID identifies exactly the checkpoint the caller expects.

```sh
make ask Q='"history.ck" open audit-chain {.who, .when .context-id, .what .content, .why .verdict, .why .position}'
make ask Q='"history.ck" open audit-chain .how .reports * {.what .content, .when .parent, .when .context-id, .how .omitted}'
make ask Q='"history.ck" open audit-chain .how .reports * .how .reports * .what .value audit-wadd .why .verdict'
```

The query checks the list itself without trusting a pin. A linked path
starts at the empty list ID, follows exact parent IDs, names one entry,
uses each context once and passes the publication checks in every
retained window. Its position is the length. The report describes the
list, the tip's entry and order, and each segment in turn. On failure
the position is the zero-based index of the first bad segment. A non-list
or empty list gives `invalid-chain` at zero. Inspect the input at that
position to distinguish an invalid segment, entry or parent conflict,
reused context or refused publication. No prefix is returned as verified.

Restart additionally checks canonical bytes, the caller's pin and entry,
and freshness of the proposed context across the whole path before the
action. Two processes can extend the same pin independently. Neither
child orders its sibling. This check reads every segment and compares
each context with the preceding ones. Use a single segment when only its
immediate evidence is required. Neither operation recovers omitted
records, authenticates a writer or detects a stale checkpoint paired
with its old pin.

### Recording Form evaluation

Load `nums/reflect.ck`, `nums/evaluate.ck` and `nums/evaluation-trace.ck`
through `part.load`. Ordinary `eval.run` returns the stopped machine
without keeping a transition history. To record one walk, use
`(eval.drive machine (list))` in its place. Keep the returned chain or
serialize it with `bin.write`. Use `(eval.recorded-run chain)` to project
the events and terminal machine without stepping again. The chain belongs
to the caller and survives other evaluations. Storage grows with the
walk. This records the independent NUMS interpreter. Validate a saved
history with `eval.matches?` before relying on it. The
[package selector](nums.md) can request this walk at a compiled call site.

For bounded execution, given an evaluator machine from `eval.start`, call
`(eval.capture machine limit)` to execute up to that many transitions.
A zero limit preserves the machine. A negative limit faults. Done, broken
and parked states stop the walk, including a request for an external
operation. The caller can resume from the returned machine. Recording
builds each event while its step is current. Use bounded
windows for a long evaluation.

Run `inspect-event` on each event for a report. Each report describes a step of the NUMS evaluator. `who` names
`eval.step`. The two IDs under `where` identify the input and output
machines. The output ID of one transition matches the input ID of the
next, including across windows. `when.step` counts from zero in each
window. The same machine state can recur. State IDs alone cannot tell
which process ran it or distinguish two identical runs.

`how` gives both modes and the expression being evaluated, resumed or
retried when present. `why` describes the pending continuation or choice
by its kind and place. `what.value` depends on the output mode. For
`eval.mode-eval` it is the next goal, for `eval.mode-fail` the failure
reason, and otherwise the value register, including a fault or a parked
invocation. Filter on the mode before interpreting a value as a result.

```sh
make ask Q='"run.ck" open .events * inspect-event [.how .after-mode = eval.mode-return] {.when .step, .how .goal, .what .value}'
make ask Q='"run.ck" open .final-state .mode'
make ask Q='region("/ck.name") cell("reports") * inspect-event {.where .before-id, .where .after-id}'
```

A recording contains its final machine, including bindings, cells and
pending work. Keep it within the same access boundary. For a framebuffer
reader that only needs events, publish the event list alone with
`note`, after checking the visible goals, keys and results. Querying those
reports does not run the program or certify its claims.

For writes and rollbacks inside a captured evaluation, select the events
whose `how` is a `reflect.cell-step`.

```sh
make ask Q='"run.ck" open .events * inspect-event [.how blueprint = reflect.cell-step] {.when .step, .how .action, .how .key, .what .value, .how .removed, .how .added, .why .target}'
```

For `hold` and `note`, the key is the evaluated first argument and the
value is the returned second argument. The recorder checks the argument
continuation and both machine modes. A rebound recipe enters its body
instead of returning a primitive write at that step. A failed argument
or arity error supplies no write. Identical holds still yield distinct
events even when the held cells stay the same.

The lists under `removed` and `added` contain content IDs of changed
`eval.cell` records, including their note counters. A note updates the
ambient store and leaves these lists empty. It can supersede a held
value. On `eval.rewind` the machine restored held cells. Match the
removed IDs to earlier additions, and read `why` for the control that
restored them. A restoration can affect several keys. Its key is missing
and the output register still describes the next evaluator state.
A restored hold can remain hidden behind a later note.

The recording keeps these changes even after a branch ends. The IDs
alone do not identify a unique occurrence or reveal a prior ambient
note. A window can start after the original write. The query checks
structure and action consistency. Replay from the initial machine is
needed to verify the computed key and the changes. Older events with
only a pending control still display without these claims.

To see which store supplied a direct `held` read, ask for its event.

```sh
make ask Q='"run.ck" open .events * inspect-event [.how blueprint = reflect.cell-read] {.when .step, .how .supplier, .how .key, .what .value, .how .cell-id, .how .writer-step}'
```

The recorder checks the visible cell against the returned value at
that step, before running the next one. The evaluator and recorder
share the selection rule. A newer note wins and a hold wins a tie.
For `eval.held-source`, the single ID in `cell-id` links to a held
cell, including one restored by a rewind. Identical writes can share
that ID. For `eval.note-source` and `eval.empty-source` the list is
empty. A note can come from outside the recording. A miss returns
the evaluator's empty value.

`writer-step` contains the ordinal of the visible write in this
recording. It is empty on a miss, an inherited value or an older
read without a link. Look up that step in the same recording.
For example, to follow a link to step 5, ask

```sh
make ask Q='"run.ck" open .events * inspect-event [.when .step = 5] {.how .action, .how .key, .what .value, .how .added}'
```

The recorder tracks write occurrences separately from cell contents.
When a choice retries or an outcome settles, the recorder drops
holds made since that point opened, even if the cells compare equal.
Notes survive. The query checks that a link points backward.
Replay checks that it selects the visible write. A step number alone
has no meaning across recordings.

`(eval.matches? machine limit candidate)` replays from a trusted initial
machine under the supplied limit and compares the complete recording.
It never resumes from the candidate. Evaluator notes made during replay
are reversible holds, visible to later steps of that replay. Ordinary
execution keeps its notes. The evaluator's ambient note store is outside
the machine, so a restart or comparison that reads earlier notes also
needs the corresponding environment. An equal recording establishes
agreement under those inputs. It cannot prove authorship or authority.

### Replaying after ambient notes change

Use `(eval.freeze initial limit)` for a bounded observation that keeps its
note inputs. It runs with reversible notes. The resulting `eval.frozen`
contains the starting machine ID, limit, starting note counter, original
note cells in read order and the recording. A repeated external read can
appear more than once. A read supplied by a writer in the recording needs
no external cell. Keep this evidence within the original access boundary.
The recording still contains the final machine and expressions.

Retain the content ID of this result separately from the saved file.
Supply that trusted ID as bytes, the original initial machine and the
same limit to `(eval.frozen-transfers initial limit expected saved)`.
The check reconstructs the entire observation with a private note store.
Unlisted keys start empty there. It returns one list of transfers on
agreement and no answer on mismatch. The caller supplies the trusted
inputs. An ID taken from an untrusted file proves no authority.

```sh
make ask Q='"saved.ck" open {.initial-id, .window-limit, .starting-order}'
make ask Q='"saved.ck" open .observed-notes * {.key, .order}'
make ask Q='"saved.ck" open .recorded .events * inspect-event {.when .step, .what .value}'
```

The queries display recorded claims. The saved inputs cover that window.
A later step can read another key, so extending a recording still needs
the original environment.

### Restart inside a recorded window

Use `(eval.frozen-suffix initial limit expected saved split)` to restart
after `split` events. A machine on its own lacks the ambient notes. This
operation verifies the whole window, privately reconstructs notes at the
boundary and records only the remaining execution. It checks the sequence
of machine IDs and the final machine against the original. A stale pin,
changed start or split outside the recorded events gives no answer.

Keep the returned `eval.checkpoint` private. It pairs `.suffix-start`
and `.suffix-window` with the parent recording ID and split. Use the
suffix's own limit and trusted digest for replay. Ordinals start again
at zero. A writer in the prefix can supply a value while its local step
is missing. Consult the checked parent window for that earlier event.
To authenticate a copied checkpoint, rebuild it from the independently
pinned parent and compare the whole result. The checkpoint supplies no
authority to extend the recording past its original end.

### Which rooms a replay reserved or gave back

Use `(eval.frozen-rooms initial limit expected saved)` in the private
replay process. It verifies the window with `eval.checked-path` before
returning any rows. A valid window with no movement gives an empty list.

Each `eval.room-move` pairs the window digest with the event and the
room area's previous and next end offsets. Growth carries the evaluated
blueprint's digest and the requested byte count. A rewind carries
`b.missing` for both. Ask `q.inspect-event` about the event. Match it to
`eval.frozen-sites` by window and event to find the source when known.
An offset can be reused after a failure, even within one window.

The evaluator models `take` with the framebuffer header size and word
alignment. A virtual offset never grants access to live memory. Use a
private process and start from trusted inputs. A saved state with only
a nonzero room frontier lacks the bytes needed here. Record it again
from the original program. The prior digest still names the old state.

### Which writes supplied a read

Ask `(eval.frozen-accesses initial limit expected saved)` with the same
inputs. Each `eval.room-use` links the pinned window and event to a
completed `load`, `store` or `cas`. Its prior word is the little-endian
value before this access. Its suppliers give one event ordinal per byte,
low address first. An untouched byte points to allocation. A supplier
before this window is `b.missing`. Match ordinals within the same window.

A failed comparison leaves the prior writers in place. A successful
swap counts as a write even if the bytes stay equal. Backtracking
restores the saved byte history. The events on the discarded branch
remain visible. Invalid accesses stay in the full event stream.

For a saved list of access rows, use `open * {.action, .offset, .width,
.prior-word, .suppliers, .written}` after the file name. Follow
`.event inspect-event` to ask about the step. Keep these rows private.
A display alone cannot validate a copied list. Recompute it from the
pinned window and compare the complete result.

### Why a room survived a rewind

Ask `(eval.frozen-retentions initial limit expected saved)` in the private
replay process. Each `eval.room-retention` identifies the window and the
rewind event. Compare `.previous-end`, `.saved-end` and `.rooms-end`.
A note can keep the frontier above the checkpoint even when the rewind
leaves the frontier unchanged.

The `.anchors` list describes the notes that kept rooms beyond the
checkpoint. Each `eval.anchor` records a key digest, the end of the
required prefix and the note order. The corresponding `.anchor-events`
entry gives its event ordinal in this window, or `b.missing` for a note
already present at the start. Ask `.event inspect-event` about the rewind.
Use the same window to look up the responsible note and allocation.

Replay keeps sparse changes and active room references in `eval.state`.
A direct room key or value retains the allocation prefix through that
room. A reference nested in a tuple does not. Replacing a note updates
its reference. A rewind still undoes writes since the checkpoint. A
later read of a newly retained, unwritten byte points to allocation.
Replay refuses unbacked direct room references in notes, physical area
numbers and unsupported allocation arithmetic.

### Which compiler output ran

Use `(q.plan-events initial limit windowId saved replayId replay)` in the
private evaluator process. Keep the [compiler replay](nums.md) and its
pin when choosing the plan. Start the evaluator on a call whose first
child is that recipe or a quote of it. Freeze the recording and retain
its pin separately. Supply both original pins when reading after restart.
A pin mismatch, a different recipe or an invalid recording gives no
answer. A checked run with no matched positions gives an empty list.

Each `q.plan-event` pairs a checked `location` with a `lowering` report.
Follow `location.event` for the runtime observation. Use the independent
step number in `lowering.when.step` to ask about the compiler's work.

```sh
make ask Q='"visits.ck" open * {.location .event .ordinal, .location .source-path, .lowering .when .step, .lowering .what .value}'
make ask Q='region("/ck.name") cell("visits") * .location .event inspect-event {.when .step, .what .value}'
```

Use `q.plan-history` with the same arguments to distinguish seeing the
recipe from entering it. Each `q.plan-visit` keeps the event location
and lowering together with a phase and an output path. Both paths start
at the call. `location.source-path` leads to the event goal. The
`output-path` leads to the exact node emitted by the lowering.

* `q.output-goal` means the goal occupies that output path. These are
  the visits that `q.plan-events` projects to its original pairs.
* `q.quoted-plan` means the quote returned the recipe. Its output path
  descends one child deeper than the quote. The arguments can still fail.
* `q.entered-plan` means the outer call received its last operand and
  switched to evaluating this recipe's body. Its output path leads to
  the recipe. Searching for more answers can enter it again. Entry
  alone says nothing about whether the body succeeded.

```sh
make ask Q='"history.ck" open * {.location .event .ordinal, .phase, .output-path, .lowering .when .step}'
make ask Q='region("/ck.name") cell("history") * [.phase = q.entered-plan] .location .event inspect-event'
```

For a constant body with no separate lowering, the recipe can be the
only compiler output. A quoted invocation can then have both a quote
return and an entry with no exact goal matches. A prefix ending earlier
can only show the transitions already observed.

The join follows the recipe body, direct primitive operands and recorded
branch templates. For a folded choice it follows the endpoint selected by
the lowered test. It checks emitted subtrees along the path. Equal values
can belong to different arms. Repeated visits stay separate. Other
rewrites and computed callees can leave events without a match.

These rows establish positional agreement with the supplied replay.
Several declarations can produce one recipe. Only a separate record of
the installation or invocation can establish which declaration was
chosen. The join grants no approval to execute a stored plan.

### Which installation supplied the invocation

In the private process that called `nums.revise-search` or
`nums.resume-search`, load the evaluator, reflection, evaluation trace,
query step and query packages as in [the restart comparison](../ground/nums-restart.ck).
Keep the authorized history and its head. For a directly installed
function use its entry as `owner` and `no` as `method`. For a concrete
method use its class and method names.

```
(q.capture-installed packages head owner method arguments limit (operations))
(q.check-installed packages head captureId saved (operations))
```

Keep the ID of the returned capture separately from its bytes. Checking
after restart requires the same live installation and the original pins.
The selector checks the entry's revision head, unique declaration,
signature, approved lowering and guarded binding. For a method it also
checks the dispatch cell. A changed binding, a stale head or a rollback
to equal code under a later head cannot stand in for that selection.

For a generic function or class pass its explicit `b.instance` as
`owner`. For a generic method pass a separate `b.instance` as `method`.
For example, the restart comparison calls the method
`(b.instance q.run (list text))` on `(b.instance garden.plant (list int))`.
The argument lists belong to different templates. The selector requires
the declared arity for each. Omitting an instance leaves the template
without a concrete selection.

Selection can populate the ordinary specialization and lowering caches.
It reconstructs the specialized function from the installed declaration,
checks the compiler replay and compares the guarded recipe with the one
resolved by `nums.function-now` or `nums.method-now`. The declaration
report points through the template to the original function. The replay
starts with the specialized function, including any checks discharged by
the compiler. To compare them on a checked run, ask

```sh
make ask Q='"run.ck" open {.selection .owner, .selection .method, .declaration .what .value, .selection .replay .declaration}'
```

The evaluator reads a field under its declared blueprint. A mismatched
record or missing field retains the shape or index fault in the trace.
The [evaluator comparison](../ground/independent-evaluate.ck) checks
these answers against the bootstrap.

Capture quotes the supplied argument values and the actual executable
before starting a fresh NUMS evaluator. The installed recipe can wrap
the lowering in parameter and result checks. `selection.body-path`
locates the original expression inside that recipe. `entries` lists
transitions into the guarded recipe. `locations` retains guard decisions,
including refusals. `matches` only includes goals within the checked
lowering. The declaration report uses the history ID and numeric path.
Its empty source name records that no filename was supplied.

```sh
make ask Q='"run.ck" open {.selection .owner, .selection .method, .declaration .where .position, .declaration .when .revision, .entries}'
make ask Q='"run.ck" open .matches * {.location .event .ordinal, .lowering .when .step, .location .event .value}'
make ask Q='region("/ck.name") cell("restart selection") .locations * .event inspect-event {.when .step, .what .value}'
```

The record covers this captured invocation. It cannot attribute a
separate execution by recipe equality. A capture ID identifies content.
The approval and who may read or publish it remain with the caller.

### Why isolated execution stopped before a call

Use `(q.freeze-unrun initial limit)` on a trusted isolated machine.
The limit bounds how many steps may precede a refusal. The probe can
try one more step to observe the refusal. It stops at a pending host
request. A successful run, a program raising a lookalike fault or a
limit reached before the arguments are complete gives no prefix.

Keep the returned `eval.frozen` node. Pin its ID and window length
independently of the saved data. To check it after restart, restore
the same trusted initial machine and call
`(q.check-unrun initial length captureId saved)`. The query replays
the window and attempts the next isolated step. It requires the
evaluator's `eval.unrun` signal to name the operation whose last
argument was ready. Native execution and direct file hashing remain
unavailable. The query supplies no host response.

```sh
make ask Q='"refusal.ck" open {.who, .where .edition, .where .position, .when .step, .what .value, .how .told, .why .content, .why .capture-id}'
```

The report identifies the operation, the final machine and the path
to the pending instruction within it. The step counts completed
transitions from this window's start. The facts describe the refusal.
The report keeps the argument count, instruction ID and capture ID.
It omits argument values. The saved window can contain them and
belongs with the private inputs. Equal instruction IDs alone cannot
identify a unique source declaration or prove that native code ran.

### Why an installed entry refused a value

Keep the history, capture and grant IDs independently of the records.
For a plain installed call use an empty grant list and its ID. For a
linked or scoped call pass the same grants and pins used for capture.

```
(q.check-refusal history head captureId saved (operations) grants grantId)
```

NUMS replays the call, then follows the final fault back through its
uninterrupted unwind. It checks that the raising instruction belongs to
the entry guard outside the lowered body and that the expected kind
agrees with the selected signature. The report identifies the declaration
and its history position, the raising step, the refused value and its
content ID, and the transition that raised the fault. The reason keeps
the guard rule, target, zero-based argument index or `no` for a result,
expected kind, capture ID and path in the recorded call.

```sh
make ask Q='"reports.ck" open * {.who, .where .position, .when .step, .what .value, .how .goal, .why .rule, .why .expected}'
make ask Q='region("/ck.name") cell("guards") * {.why .target, .why .argument, .why .capture-id, .why .position}'
```

A missing report leaves the outcome open. Check the capture separately
to distinguish success, an incomplete trace, an unrelated fault and
invalid evidence. The [restart comparison](../ground/nums-restart.ck)
includes a body that raises the same fault as a result guard. Only the
guard receives this attribution. The same comparison exercises
`world.choose`, whose empty search returns its preferred guess or `no`.

### Which dependency supplied a call

In the same private installation, supply an ordered list of
grants. A `(q.grant owner history head-id)` names a function,
its package history and the head approved for that history. Install
each history first. Pin the ID of the whole list separately. Use a
scope only when the named functions may call one another. The
evaluator gives them a single layer, so recursive calls can resolve
their peers. An empty list gives the original isolated execution.
A failed lookup grants no access to another package.

A scope may also contain a direct Form definition. Supply
`(q.form-grant owner form-source source-id position)` with the numeric
source tree, its independently approved ID and the zero-based path
to a `bind`. For example, the path to `nums.member-access` in
`nums/access.ck` is `(list 0)`. The resolver follows `seq` and
`layer` children and the body of a well-formed `let`. It checks the name
and requires a literal recipe equal to the live binding. It never steps
the supplied tree. After restart load the trusted definitions before
checking the saved scope.

When you know the names, use `(q.form-grants source sourceId owners)`
with a separately approved tree ID and an ordered list of names. It
returns the same grants with their positions filled in. Include helpers
that the recipes call. The lookup only searches the supplied tree and
never runs it. Initializers, quotes and recipe bodies stay opaque.
It checks the live bindings before returning the list.
A missing name, repeated request, changed recipe or second declaration
of the same name leaves the entire request unanswered.

Use `(all (q.form-positions source owner))` to inspect the candidate
paths, including duplicates, before selecting a specific occurrence.
A path identifies a declaration in that tree. It conveys no permission.
For example, moving a definition into a new sequence changes the source
ID and position. After approving that tree, the same name can locate
the moved declaration. The old recording retains its original scope.

A Form dependency has a `q.form-selection` with the owner, source ID,
position and executable. The declaration report describes the bind
at that position. Matching code establishes agreement with the supplied
occurrence. It cannot establish which identical copy was loaded or who
wrote it. The scope shares no ambient cells with the host.

```sh
make ask Q='"checked.ck" open .dependencies * {.selection .owner, .declaration .where .edition, .declaration .where .position}'
```

```
(q.capture-linked packages head owner method arguments limit (operations) grants grantId)
(q.check-linked packages head captureId saved (operations) grants grantId)
```

Keep the returned capture and its ID separately. Reinstall the same
approved histories before checking after restart. The checker verifies
the ordered grant list and each live selection. It rejects duplicate
names, stale heads, switched recordings and changed recipes. The top
level `capture-id` covers the linked capture. The nested `run.capture-id`
identifies its invocation.

`dependencies` records what was available, including unused grants.
`calls` records entry into an initial binding. Its zero-based
`binding-index` selects the source and implementation in `dependencies`.
The checker uses the visibility at dispatch and the transition into
the selected frame. Identical recipes can have different owners. A
shadowing local binding, a quoted recipe or an argument that never
returned cannot establish entry into a granted function. Repeated
calls retain distinct ordinals.

```sh
make ask Q='"checked.ck" open .dependencies * {.selection .owner, .selection .head-id, .declaration .where .position}'
make ask Q='"checked.ck" open .calls * {.binding-index, .owner, .location .event .ordinal, .location .event .goal}'
make ask Q='region("/ck.name") cell("linked") .calls * .location .event inspect-event {.when .step, .what .value}'
```

The root may be a function or method. Grants cover direct named
functions with leaf names. They do not add dynamic method dispatch,
ambient bindings or external permissions. A reported entry can still
end in a guard fault. The [restart comparison](../ground/nums-restart.ck)
checks equal recipes, recursion, shadowing, unfinished arguments,
replacement and rollback.

### Which Form recipe supplied a stored value

A loader can read a recipe by key without calling a named binding.
For example, the NUMS loader reads the interface check from the key
`(nums.entry-test b.interface)` in [nums/search.ck](../nums/search.ck).
The interface declaration alone cannot tell replay how to check it.

Use `(all (q.form-sites source key yes))` to find the declaration paths
for a quoted key. Each path starts at the root of the approved source.
Pass `(q.held-grant key source source-id position)` in the ordered scope
for each selected recipe. The resolver checks the source ID, follows
the same declaration positions as for a direct binding and requires
`(hold (quote key) recipe)` with a literal recipe equal to the live
cell. It never runs the supplied tree. A computed initializer, a
different live value or a repeated cell key leaves the scope unanswered.

Use `q.check-scoped` to match each recorded read to its initial cell
and the cell's declaration report. A matching recipe establishes
agreement at that position. It cannot establish which writer last
installed an identical value. Supply any helpers and type declarations
separately. The [restart comparison](../ground/nums-restart.ck) checks
the loader's answer against direct Form for the unrestricted `b.any`
interface and follows both stored recipes to their read events.

### Which installed declarations supplied a read

Add `(q.cell-grant owner history head-id no)` to the ordered grants
for a call that reads a declared type. This supplies the exact value
of the `(r.type owner)` cell. Use `c.constructor` in place of `no` for
the unique direct constructor template of a declared object. Grant
each cell separately. An input grants no callable entry. The resolver
checks the history ID, the owner's installed head, its declaration and
the live cell. It rejects repeated keys. No other host cells, caches
or external permissions come with these grants.

For a direct lowering use `(q.cell-grant owner history head-id nums.search-op)`.
The loader reads the operation, template or recipe from the owner's
`blueprint.lowers` method. The grant requires the exact literal in a
unique method and the same value in the live lowering cell. A specialized
branch that replaced the template needs its own evidence. The direct
grant declines it.

For a recipe read from the cell named by its function, pass
`(q.cell-grant owner history head-id recipe)`. This grants the stored
value, including the ability to call it through `held`. It adds no
binding for the function name. The declaration must be a function.
The live cell must equal the executable selected from the pinned
installation. A different recipe that returns the same value fails
this check. The input's declaration identifies the selected source.
Its read event identifies the occurrence that fetched the recipe.
[The restart comparison](../ground/nums-restart.ck) exercises a call
through the cell, substitution, rollback and a changed revision.

Capture with `q.capture-linked` and retain both pins. Use
`(q.check-scoped packages head captureId saved (operations) grants grantId)`
to see the full evidence. Its `run` is the answer from `q.check-linked`.
Callable slots and cell slots each follow their own order within the
grant list. `inputs` includes unused permissions. Each `reads` entry
selects an input by zero-based `cell-index` and points to the checked
event. The source position starts with the package revision index.

```sh
make ask Q='"report.ck" open .inputs * {.owner, .method, .declaration .where .position, .head-id}'
make ask Q='region("/ck.name") cell("scoped") .reads * {.cell-index, .location .event .ordinal, .location .event .value}'
make ask Q='"report.ck" open .run .run .locations * .event inspect-event [.how blueprint = reflect.cell-read] {.when .step, .how .supplier, .how .writer-step}'
```

Order zero in an initial cell marks the start of this evaluation.
It gives no wall time for installation. A subsequent write has its
own evidence even if it repeats the value. The read after such a write
belongs to that writer. Reinstall the approved histories before checking
in a fresh process. A later head with equal contents still changes the
evidence.

### Which specialization replaced a branch template

Ask `(q.branch-proof owner)` for the optimizer evidence available here.
For example, `r.if-else` uses a three-argument template. The two-argument
`r.and` and `r.or` record the AnTT face operation and the results for
the high and low arms. The answer is a `reflect.specialization` with
the recipe's content ID and a `nums.branch-rule` that includes the
original template. The revision loader records the rule and its basis
together when approving lowerings.

After reviewing the evidence, supply
`(q.cell-grant owner history head-id specialization)` with that answer
as the fourth field. Pin the complete scope independently. The checker
requires the live recipe and its basis to match the loader's approvals,
the requested evidence to match both and the original template to match
the unique installed lowering method. The initial cell holds the actual
recipe. Its declaration report gives the template's position and the
specialization under `.why`.

The loader's observations establish which transformation was installed.
They cannot by themselves prove semantic equivalence or identify a human
author. The [restart comparison](../ground/nums-restart.ck) replays
a nested branch through all three cells, compares the generated recipe
with direct Form and checks the result against the source expression.


### Which receiver ran

A method name can select different implementations during one call.
Supply a `(q.dispatch-grant owner history head-id method)` for each
receiver. Use its exact owner, including the type arguments, and the
method name. For an ordinary specialized function use its instance as
owner and `no` as method. Include nested calls explicitly. A cold method
can install a lazy function cell, so place that method first.

For a specialized method, both the selector and the receiver's
implementation are stored cells. Pass separate grants for their exact
keys. In [the restart comparison](../ground/nums-restart.ck), the
receiver is `(b.instance kept.kept (list int))`. The method grant uses
`(b.instance kept.change (list text))` as its last field. The selector
grant uses `(nums.called-now (b.instance kept.change (list text)) 2 no)`
in that field with the same receiver and history. Both refer to the
method declaration that selected the specialization. The selector must
match the recipe generated by `nums.stub` at the selected arity.
The receiver cell must match the selected executable. Neither adds a
method binding. For a shared selector grant its key once.

The resolver checks the live selector and the selected plan against the
pinned installation. Receivers sharing an ordinary method share one selector in
the bindings. A separate binding with that name conflicts. Each receiver
still has its own cell and declaration. Replay uses the checked guarded
body for an ordinary lazy function. It describes the computation after
selection and gives no timing for native compilation.

Use `(q.check-dispatched packages head captureId saved (operations) grants grantId)`
to obtain the scoped report under `run` and the direct calls under
`entries`. Each entry links an input read to the ordinal where the call
entered its recipe. The evaluator follows the writer of the callee
operand through rollback and unchanged returns from `need` and `cut`.
Reading a recipe or passing it as another
argument establishes no call. The two ordinals refer to the same frozen
window. Use `q.check-scoped` when the reads alone suffice.

```sh
make ask Q='"report.ck" open .entries * {.cell-index, .read-step, .application-step}'
make ask Q='region("/ck.name") cell("dispatch") .run .inputs * {.owner, .method, .declaration .where .position}'
```

### Which source occurrence ran

Use `(eval.frozen-sites initial limit expected saved)` in the private
replay process. Start at the original `eval.start` machine. The function
checks that start and the whole frozen window with `eval.checked-path`
before projecting any event. A changed recording, wrong pin or start
from the middle gives no answer. A valid zero-step recording gives an
empty list. Extend the prefix from its original start to retain context.

Each `eval.located` row carries the starting expression's content ID,
the frozen window ID, a zero-based child path or `b.missing`, and the
event. The empty path names the root. A step can refer to a pending
application or choice as well as the current expression. Its path
locates the event's goal. A returned value need not be stored there.

Replay follows direct operands, sequences and lexical bindings. Each
saved choice carries its caller and the operands received so far.
A retry restores that prefix. Identical recipes from two alternatives
therefore retain distinct positions. A recursive `self` call returns
to the active recipe body even if its last argument ran another call.

The returned expression and its executable body can have different
origins. A quote identifies its payload when consumed by `step`. A
closure keeps the body and the ordered captures of earlier closures,
then appends new captures. Its assembled value has no literal path.
A lazy definition receives the unevaluated call, so `child` can
select an operand and `up` or `base` can evaluate it in the saved
caller. A quotation by itself never executes the expression inside.

Execution and replay use `eval.binding-index` to select the visible
slot. Replay checks the implementation, frame and entered body.
Rebinding can hide older evidence. A binding supplied before the
expression has no local path. A recipe built by `join` can enter a body
with a construction origin even when an equal node occurs elsewhere.
Synthetic completion can lack a goal.

The isolated evaluator keeps program and [outside](core-operations.md#entry-101-outside-a-scope-above-the-program)
bindings in the recorded machine. An outside binding takes precedence
even inside an earlier program layer. It sees the program as its caller
does and the outside slots beneath it. A layer shares visibility among
the bindings made in its own domain. `bound` reports the visible recipe
and its layer flag. Pass another entry as the second argument to ask
what that binding sees.

A failed branch restores program bindings. Outside bindings and
releases survive. Replay follows the selected declaration across the
change in slot positions. Compare `source-path` on both entries into the recipe in the
collision case of [the evaluator comparison](../ground/independent-evaluate.ck).
Both enter the same outside definition even though the failed branch
installed identical code. The scope exists only inside this evaluator.
It grants no access to the host's binding table.

Keep these rows private like the recording. Compare any saved copy
with `(eval.matches-sites? initial limit expected saved candidate)`.
This check replays the whole window and compares every row, including
order and positions. It catches switching two identical expressions
between branches even when both paths resolve in the source.

```sh
make ask Q='"sites.ck" open * [.event .after-mode = eval.mode-return] {.event .ordinal, .source-path, .event .value}'
make ask Q='"sites.ck" open * [.event .value = 42] [.event .after-mode = eval.mode-return] source-event("program.ck") {.where .position, .what .value}'
make ask Q='region("/ck.name") cell("sites") * .event inspect-event {.when .step, .how .goal}'
```

The caller selects the file containing the original expression.
`source-event` checks its edition, follows the supplied path and requires
the stored expression to equal the goal. It returns the ordinary source
report for use with `ancestors` and `intent`. Missing positions, invalid
event headers, changed editions or mismatched goals yield no source
report. This reader establishes agreement with the file. Only the
separate replay checks the claimed execution path.

### Which rule created a goal

Use `(eval.frozen-derivations initial limit expected saved)` on the
same private recording. Each row pairs the usual `location` with an
`origin`. A template goal has no literal path. Its expansion
names the earlier event by ordinal, the selected rule by content ID
and the fragment by path within the rule's output template. The empty
template path means the entire output. The input site can itself be
an expansion or a constructed occurrence. The input count determines how many children a rest
splice supplies. A hole or splice takes its position from the input,
so repeated arguments can lead back to one source occurrence.

Compare a received list with
`(eval.matches-derivations? initial limit expected saved candidate)`
before relying on it. A missing origin with a missing path leaves
the goal unexplained. To see the generated steps in a checked copy,
ask for their event ordinals, introducing events and template paths.

```sh
make ask Q='"derived.ck" open * {.location .event .ordinal, .origin .from-step, .origin .template-path}'
```

### Which operation constructed a value

For a replay from the original start, use
`(eval.frozen-constructions initial limit expected saved)`. Each
`eval.construction` gives the builder, result ID, producing control
step and strict operand links. Follow the links to the returned
arguments of `join`, `pack` or `close`. For a completed collection
follow the control step's ordered contributors instead. These include
the implicit outer collection. A user binding with the same name does
not count as a primitive construction. An earlier result can remain
in the history after rollback without contributing to the final answer.

A goal reached through a constructed value can carry `eval.constructed`
as its derivation origin. Read `from-step` in the same recording and
verify the result ID. Walk `result-path` from that returned value. The
empty path denotes the whole result. For a recipe assembled by `join`,
its body is at child zero. A closure can retain an earlier recipe's
own body position. Neither an equal result nor a matching content ID
alone identifies the operation that produced this occurrence.

Keep both views private. Check each saved copy by replay with
`eval.matches-derivations?` or
`(eval.matches-constructions? initial limit expected saved candidate)`.
For example, query the two lists separately.

```sh
make ask Q='"derived.ck" open * {.location .event .ordinal, .origin .from-step, .origin .result-path}'
make ask Q='region("/ck.name") cell("builds") * {.control-step .derivation .location .event .ordinal, .builder, .operands, .control-step .contributors}'
```

### Why a step ran and which answers survived

Use `(eval.frozen-controls initial limit expected saved)` for a private
recording from a fresh start. This adds three fields to each step's
derivation. The pending control identifies the current continuation or
choice, even when the event itself describes a cell. The delivery edge
names the sending step. The initial step has no sender.

* An enter edge follows the transition that scheduled the goal.
* A return edge identifies the step that supplied the value register.
  A finish edge follows the final delivery into the done state.
* A retry edge follows the request to backtrack, including the search
  for another answer after collection.
* A fault edge refers to the step that raised the fault throughout
  unwinding, including entry into a handler or termination. A new
  fault in the handler has its own origin.

When a collection closes, `contributors` lists the producer ordinals
in answer order. An empty collection has an empty list. Other steps
have a missing field value. Follow a finish edge to the closing step
to inspect the final answers. Rollback drops discarded ordinals even
when a handler returns the same value. Delivery alone says nothing
about whether an input affects the result. Ordinals are local to the
verified window. Check a saved claim with
`(eval.matches-controls? initial limit expected saved candidate)`.

```sh
make ask Q='"controls.ck" open * {.derivation .location .event .ordinal, .delivery, .contributors}'
make ask Q='region("/ck.name") cell("controls") * .derivation .location .event inspect-event id'
```

Compare numeric records or report IDs across readers. A lens can
supply different argument names for the same recipe. Those names
do not establish which occurrence supplied a value.

### Which step received a returned value

Use `(eval.transfers initial limit recording)` with the same trusted inputs
as `eval.matches?`. It checks the entire recording before answering.
A mismatch gives no answer. A valid recording gives one list, possibly
empty. Each `eval.transfer` names the initial machine by content ID and
pairs a producer ending in `eval.mode-return` with its next event. There
is no pair across an unfinished boundary. Extend the recording first.

For `((20 + 22) + (21 * 2))`, both inner expressions return 42. Inspect
the receiver's pending argument position to see which supplied each input.
A return can also go to a sequence that discards it. The pair establishes
delivery to a step. It cannot by itself establish dependence of the final
result on that value. Identical runs can produce identical pairs.

Save the list with `bin.write` or publish it in a cell within the same
access boundary. The events include expressions and values. Reading a
saved list displays its claims. Replay the original recording and compare
the list before trusting a copy.

```sh
make ask Q='"transfers.ck" open * [.producer .value = 42] {.producer .ordinal, .producer .goal, .receiver .goal, .receiver .context}'
make ask Q='region("/ck.name") cell("transfers") * .receiver inspect-event {.when .step, .how .goal, .why}'
```

### Following links without exposing the events

Use `(eval.frozen-edges initial limit expected saved)` in the private
process. It runs the same `eval.checked-window` replay as
`eval.frozen-transfers`. A rejected recording gives no answer. A valid
one gives a list of `eval.trace-edge` rows, possibly empty. Each row
carries two step ordinals and one label.

* `eval.return-link` follows a return to the receiving step.
* `eval.read-link` follows the visible writer to its read. A writer
  outside the recording has no such edge.

Returns come first, then reads, each in receiver order. Ordinals belong
to one recording. Keep projections from different windows separate.
A saved list shows a claim. To verify a copy, compare it with a fresh
projection under the original trusted inputs.

```sh
make ask Q='"edges.ck" open * [.link-kind = eval.read-link] {.from-step, .to-step}'
make ask Q='region("/ck.name") cell("edges") * {.from-step, .to-step, .link-kind}'
```

The list omits values, keys, expressions, notes and content IDs. The
execution pattern can still be sensitive. Share it only with authorized
readers. For a separate framebuffer, serialize only this list with
`bin.write` and pass it to a fresh publisher. A cell in the evaluator's
own framebuffer leaves the rest of that region visible to its readers.

### Which arguments reached an application

Use `(eval.frozen-operands initial limit expected saved)` with the same
trusted inputs as `eval.frozen-edges`. It yields one list on agreement,
including an empty list if no strict argument list was completed.
An invalid recording gives no answer.

Each `eval.operand` names the step that returned the argument, the step
that attempted the application and the zero-based argument position.
The first step is missing if the recording starts after that return.
Pending arguments produce no rows until the evaluator reaches the last
slot. An application that starts a function body, parks or faults can
still have received arguments. This view covers `eval.k-args`. It does
not claim that a result depended on every argument.

For example, in `((10 + (choice 1 1)) + (10 + 100))` the two attempts
at the left addition use the same original 10 and distinct returns of 1.
The right addition has its own 10. Replay restores argument writers at
choice points, so equal values and reused slots remain distinguishable.

```sh
make ask Q='"operands.ck" open * {.from-step, .to-step, .argument-index}'
make ask Q='region("/ck.name") cell("operands") * [.argument-index = 0] {.from-step, .to-step}'
```

These rows disclose positions and execution patterns. Apply the same
publication boundary as for return links. Keep `eval.checked-path` in
the private process. It contains intermediate machines, including
bindings, pending work and values that a rollback can later remove.

### Which parameters a function read

Use `(eval.frozen-uses initial limit expected saved)` with the same
trusted inputs as `eval.frozen-operands`. A mismatch gives no answer.
A verified window gives one list. Every successful `arg` evaluation
has a row. Quoted occurrences and untaken branches produce no reads.

```sh
make ask Q='"uses.ck" open * {.to-step, .parameter-index, .application-step, .argument-index}'
make ask Q='region("/ck.name") cell("uses") * [.parameter-index = 0] .to-step'
```

The read is at `to-step` and looks up `parameter-index` in the current
frame. Within the same window match `application-step` and `argument-index`
to the operand row's `to-step` and `argument-index` to find the producer.
For `(call {a b c | ((a + a) + c)} 7 7 7)`, the first parameter is read
twice and the second goes unread. The explicit operands start at one
because the recipe occupies position zero. Named recipes start at zero.

Use `(eval.frozen-origins initial limit expected saved)` to see how the
slot entered the frame. Each `reader` is the same parameter row as above.

```sh
make ask Q='"origins.ck" open * {.reader .to-step, .reader .parameter-index, .supplier, .source-step}'
make ask Q='region("/ck.name") cell("origins") * [.supplier = eval.local-source] .source-step'
```

`source-step` is the transition that installed the binding. For
`eval.direct-source` it applies an explicit operand. For
`eval.capture-source` it installs an already closed value, whose earlier
construction may be outside the window. A local (`eval.local-source`)
receives the returned value of its initializer. A lazy call
(`eval.lazy-source`) receives the unevaluated goal. A recovery handler
(`eval.handler-source`) receives the fault held by its continuation.
These last three have no strict operand link.

Replay follows the continuation that supplied the frame, including
when a sibling resumes, a choice retries or a lazy body steps back into
its caller. An entry outside the observed history leaves the supplier
and source step missing. A read establishes access to a value. A later
step can still discard it. The rows omit values but expose usage patterns,
so apply the publication boundary above.

### Where a captured argument came from

Use `(eval.frozen-captures initial limit expected saved)` for the
captured reads in a verified window. A mismatched pin gives no answer.
A verified recording without captured reads gives an empty list.

```sh
make ask Q='"captures.ck" open * {.reader .to-step, .reader .parameter-index, .source-step, .capture-edge}'
make ask Q='region("/ck.name") cell("captures") * .capture-edge {.from-step, .to-step, .argument-index}'
```

For `(call (close (close {a b c | ((a + b) + c)} 7) 7) 7)`, both
captured positions have the same value. They enter the frame together
at `source-step`. The first comes from the inner `close`, the second
from the outer one. Each `capture-edge` identifies that construction
at `to-step`, its operand at `argument-index` and the return that
supplied the operand at `from-step`. The third position is a direct
argument and appears in `eval.frozen-uses`.

Replay follows earlier operand and frame links, including a closure
passed through a parameter, another capture, a local or a recovery
handler. A quoted closure or an unobserved construction leaves the edge
missing. A visible construction can have a missing producer when the
operand predates the window. Keep these usage patterns within the same
publication boundary as the other projections.

### Continuing a recording after restart

Use `(eval.extend-recording initial prefixLimit candidate extra)` to
verify a saved recording and follow its writers across the checkpoint.
Supply the original trusted machine and transition budget separately
from the candidate. Both budgets must be nonnegative.

```
(let
  saved (read (file "prefix.ck"))
  result (eval.extend-recording initial 34 saved 56)
  (if (result = (list)) (fail "checkpoint refused") (child result 0 list)))
```

The result is an empty list on refusal or a single recording inside a
list. Replay compares each event, including writer links, then compares
the entire boundary machine before the first new step. It uses the
reconstructed machine, live writers and note environment to run up to
`extra` further steps. A stopped machine stays stopped. The result
retains the prefix and continues its numbering. It can itself serve as
a checkpoint. The combined recording is queried with `inspect-event`.

This is isolated evaluation. Notes from either part remain visible
inside the resumed computation and leave no writes in the caller.
Supply the same ambient inputs as for `eval.matches?`. Each restart
replays the prefix. Bound the total history as well as each extension.
A fresh `eval.capture` on the final machine begins a separate window.

### Following source positions across host replies

Load the evaluator, evaluation trace, reflection and query packages
as for a linked capture. Start at the original fresh machine. Save one
`eval.freeze` window up to each pending request. Between consecutive
windows keep a `q.recorded-reply` with the ID of the parked invocation,
the disposition (`async.done`, `async.faulted` or `fail`) and the private
value. Start the next window with the result of `eval.deliver` on that
parked machine. Finish with a window, which can be a partial prefix.

`(q.reply-derivations initial budget expected chain)` takes the ordered
list of alternating windows and replies. Pin its ID independently in
`expected` and bound the sum of window limits by `budget`. Replay
reconstructs each parked machine, checks the request ID and the file
response extent, then derives the next start. A changed window, wrong
start, unknown disposition or missing successor yields no answer.
No request is issued. A consistent reply alone cannot establish the
provider's identity or authority. Use the settlement receipt and
`async.replay?` for the separate task history.

The result is an ordered list of derivations. Caller positions, choice
marks, bindings and source identity cross the boundary. External data
has no invented source expression. Event ordinals restart in each
window. Pair them with the recording ID and retain list order for
repeated visits. Expansion and construction indices count evaluator steps across
the whole list. Replies themselves do not count as evaluator steps.
Keep both the chain and its full events within the inputs' access
boundary.

```sh
make ask Q='"visits.ck" open * .location {.source-id, .recording-id, .event .ordinal, .source-path}'
make ask Q='region("/ck.name") cell("visits") * .location .event inspect-event {.when .step, .how .goal}'
```

When the last window ends just before a refused operation, ask
`(q.reply-refusal initial budget expected chain)`. It checks the
same chain, probes the final machine and retains the refusal report,
the active recipe ID when available, and every binding in that
machine with an equal implementation. Each candidate gives its slot
and entry ID. A slot can be shadowed. Matching an implementation
alone cannot distinguish aliases or establish which call selected it.
The result omits argument and reply values. The refusal step is
relative to the final window. The chain ID binds its earlier history.

```sh
make ask Q='"frame.ck" open {.chain-id, .recipe-id, .refusal .who, .refusal .why .content}'
make ask Q='region("/ck.name") cell("refusal") .candidates * {.binding-index, .entry-id}'
```

Use the two checked queries above at the trust boundary. The internal
walkers and single-step probe take already verified inputs.

### Which installed declaration reached a refused operation

Use `(q.reply-selection initial budget expected chain grants grantId)`
with the same private windows and independently pinned chain ID as
`q.reply-refusal`. Supply the ordered grants and their expected ID from
the installation. Restore the approved implementations before checking.
The query resolves the live declarations again and requires the
starting bindings and cells to agree with that scope.

The pending instruction keeps its caller in the argument continuation.
The machine evaluating the final argument can be executing a different
recipe. Both refusal queries use the caller for recipe attribution.
The selection query walks the checked transitions back from that
caller across replies. On retry it skips abandoned work back to the
saved choice. It stops at entry to the requested activation, even
when a different binding has an identical implementation. The entry
check resolves the visible binding at the actual call, compares the
binding, visibility limit and entered body with the approved dependency,
and returns that dependency's declaration.

`window-index` is the zero-based window in reply order. The
`recording-id` and `ordinal` locate entry within that window.
`refused.refusal.when.step` counts steps within the final window.
Keep the result with the approved source since its declaration can
include the implementation. A direct anonymous call, local shadow or
unverified scope gives no installed attribution. The separate refusal
query can still show candidate bindings. Neither query executes the
refused instruction.

```sh
make ask Q='"selected.ck" open {.declaration .who, .declaration .where .position, .window-index, .ordinal, .binding-index}'
make ask Q='region("/ck.name") cell("selected") {.refused .refusal .who, .refused .recipe-id, .grant-id}'
```

### Which calls returned this value?

Use `(q.reply-returns initial budget expected chain grants grantId)` with
the private inputs above. A checked chain can have no returns. A failed
check gives no answer. The query replays on demand. Keep the reports
private alongside the recordings since they include operands, values
and source.

Each returned frame links its entry, first body step and delivery.
Follow each site's location to the recording and source path, and its
origin to expansion or construction evidence when available. The report
names the binding selected at entry if verified. A quoted recipe alone
has no binding. The report gives the delivery transition, step across
windows (excluding replies), value facts, argument count and argument
identity. That last link explains the invocation. It says nothing about
human intent.

A return here means a value passed to a shallower continuation. Tail
calls share a delivery, innermost first. Later failure or retry can
discard a delivered value. Check the final machine for committed
answers. The query walks back through history for each delivery, so
many deliveries can require repeated scans.

For an installed plan call
`(q.linked-returns packages headId captureId saved operations grants grantId budget expected chain)`.
Supply the independently approved head, capture, grant and chain IDs.
The first window must be the verified capture's window. The result
pairs the checked run with the returns. Each zero-based root index
links a return to the installed declaration through a verified
top-level entry and executable identity. This preserves the distinction
between the compiler's direct quote and a nested quote of equal content.

```sh
make ask Q='"history.ck" open .returns * {.report .who, .report .when .step, .report .what .value, .body-site .location .source-path}'
make ask Q='region("/ck.name") cell("history") {.run .run .declaration .who, .root-returns}'
```

### Which deliveries survived collection?

Use `(q.reply-collections initial budget expected chain)` with a fresh
start and the independently pinned private chain. The query checks
every window and reply. A failed check gives no answer. A checked
prefix can have an empty list of changes.

Each change names the chain, transition and source derivation. Steps
are zero-based across windows, excluding the replies. A closed change
lists the deliveries gathered into that collection in order, including
an empty list for a collection with no answers. When closed is false,
the listed deliveries were withdrawn from the buffer. Finished is true
only when the next verified transition enters the done state. A nested
collection can close even if its result is later discarded.

Each delivery names the step and site that appended the value.
`first-step` reaches back through continuations that forwarded the same
register. Match the chain ID and the inclusive range from `first-step`
to `delivery-step` against a returned frame's chain ID and report step.
Multiple tail frames can explain one answer. A computed replacement
can have equal contents without a forwarding link. Intermediate values
consumed before collection and pending buffer entries have no such
disposition here.

```sh
make ask Q='"changes.ck" open * {.change-step, .closed, .finished, .deliveries}'
make ask Q='region("/ck.name") cell("changes") * .deliveries * {.first-step, .delivery-step, .delivery-site .location .source-path}'
```

### What was still in flight?

Use `(q.reply-flow initial budget expected chain)` with the same
independently pinned private chain as `q.reply-collections`. The result
interleaves those collection changes with value deliveries and one
buffer snapshot per verified window. A failed check gives no answer.
The query includes intermediate values and source. Keep it private.

A value delivery describes the return register before a transition.
Its sender is the producing derivation, or the zero-based index of the
reply **in the alternating chain** when the window opens with a host
value. The pending control identifies the intended receiver. The
receiver site shows what ran. Forwarded means a transparent continuation
passed the register through. Appended means the answer buffer grew.
Both can be false, for instance when an argument is consumed. These
observations alone cannot prove that the final answer depended on it.

A prefix can stop before that transition. Then receiver, forwarded and
appended are missing. Within a verified continuation of the same run,
match the delivery step and before-state ID to follow the occurrence.
A longer recording has its own chain ID. Equal machine states alone
cannot distinguish separate executions.

Each buffer snapshot gives the machine ID, mode and next global step.
Its pending deliveries are in buffer order, including outer collections.
They may later be withdrawn. A pause with a value waiting for a receiver
does not put that value in the buffer.

```sh
make ask Q='"flow.ck" open * :q.value-delivery {.delivery-step, .control, .what .value, .forwarded, .appended}'
make ask Q='region("/ck.name") cell("flow") * :q.buffer-state {.window-index, .mode, .next-step, .pending #}'
```

### Which deliveries supplied a strict application?

In `q.reply-flow`, each `q.argument-link` names the application step,
zero-based argument index and delivery step within the pinned chain.
Look up that delivery in the same flow to see its sender. The delivery
is the transition that received the operand. In a single recording the
ordinary producer is one step earlier. At a host boundary the sender
can instead be a recorded reply.

The query follows argument slots across windows and restores their
writers on retry. An earlier operand can supply several attempts.
The links appear when the last slot is received, including an attempt
that later fails or parks. A partially filled call has no links yet.
A delivery step can receive a control marker with no value report.
These links describe what the application received. Parameter reads
and dependence on a result require separate evidence.

```sh
make ask Q='"flow.ck" open * :q.argument-link {.application-step, .argument-index, .delivery-step}'
```

### Which arguments did the function read across replies?

Use `q.reply-flow` on the original machine and pinned chain.
Each successful `arg` evaluation produces a `q.parameter-link`.
Its read site locates the lookup. The frame read names the parameter,
the kind of supplier and the global source step when available.
The source site shows the transition that supplied the frame slot.
A missing source stays missing. Quoted parameters and untaken branches
produce no reads.

For a direct argument, match the reader's application step and argument
index with a `q.argument-link` in the same chain. Follow its delivery
step to the sender. The explicit recipe of a `call` occupies slot zero.
A read of parameter zero can therefore refer to argument one. To follow
the read forward, look for the delivery immediately after the reader's
`to-step`. Its control may pass the value on or discard it.

The read and its supplier can belong to different windows. Global steps
exclude host replies. At the first transition of a new window the
lookup uses the resumed machine, including the host reply. The reader
can use one parameter more than once. A read establishes access, while
a claim about influence on an answer also needs evidence of how the
receiver used the value.

```sh
make ask Q='"flow.ck" open * :q.parameter-link .frame-read .reader {.to-step, .parameter-index, .application-step, .argument-index}'
make ask Q='region("/ck.name") cell("flow") * :q.parameter-link {.frame-read .supplier, .frame-read .source-step, .read-site .location .source-path}'
```

### Where was a captured value supplied across replies?

Use `(q.reply-captures initial budget expected chain)` on the same
fresh machine and independently pinned private chain as `q.reply-flow`.
A failed replay gives no answer. An empty list means no captured
parameter read was observed. A closure can be constructed without any
of its captured slots being read.

Each link pairs the reader and its frame entry (`source-step`) with
the verified input to the particular `close` that supplied that slot.
The capture edge's application step identifies the construction, its
argument index identifies the input, and its delivery step locates the
receiver in the flow. The sender is a source derivation or the index of
a recorded host reply in the alternating chain. A reply has no local
producer. A quoted closure may have a known entry and no observed
construction. In that case the capture edge and sender stay missing.

For nested closures, an outer `close` preserves the slots already held
by the inner one. Replay follows those slots through actual applications,
frame reads and transparent continuations. Matching values alone cannot
establish their origin. Keep the links private with their recordings.

```sh
make ask Q='"captures.ck" open * {.reader .parameter-index, .source-step, .capture-edge .application-step, .capture-edge .delivery-step}'
make ask Q='region("/ck.name") cell("captures") * {.reader .to-step, .capture-edge .argument-index, .sender}'
```

### When an installed call needs the clock

The isolated evaluator computes unary `id` on the supplied value. It
does not open files for `id`. A zero-argument `clock` parks with
`(eval.invocation clock (list))`. Replaying the prefix reaches the same
request without reading a new time. An unanswered request has no reading.

[The scheduler comparison](../ground/async.ck) selects the installed
`nums.time-expression`, verifies the capture and checks the final machine
is parked before handing it to `async.drive`. The caller then supplies each
observed reading through `async.capture`. The two requests are identical.
Their tickets, ordered settlements and response IDs distinguish them. A
reply to the spent ticket is stale. These readings are host monotonic
times, with no implied calendar date or ordering on a different host.

Keep the checked run, pending result and receipts together. Use
`inspect-effect` on each receipt as described under
[following an external operation](#following-an-external-operation).
A stopped prefix alone does not establish the eventual answer.

### Which host a call observed

An isolated `(host-target)` parks with the request
`(eval.invocation host-target (list))`. The stopped prefix records the
question. It gives no ABI until a provider answers.

After checking the prefix, pass its parked machine to `async.drive`.
The owner can call `(async.observe-target pending)` to sample the ABI
of the process answering the request. The `async.target-reading` holds
the returned `target` and the `outcome` from `async.capture`. A generic
runtime can report `no`. A spent ticket or a different request gives
no reading. The answer identifies a calling convention and says
nothing about machine ownership or permission to execute code.

Keep the target with the private replies and the settlement receipt
with the ordered evidence. Use `async.replay?` with those original
replies, even on another architecture. Use `inspect-effect` on the
receipt to follow the task, request and response IDs. A matching
receipt checks consistency with the recorded reply. It does not
authenticate the process that supplied it.

### Following a file into a decoded node

An isolated `(read (file "form/start-keep.ck"))` parks before any bytes
arrive. Its request is `(eval.invocation file (list "form/start-keep.ck"))`.
A piece request also keeps the pair of offset and length. The evaluator
opens no path. Peer requests and writes remain unsupported.

The isolated evaluator distinguishes `(id value)`, the content ID of a
node, from `(id value bytes)`, the digest of a leaf's payload. For
example, `(id (file "form/start-keep.ck") bytes)` parks for a file reply.
It computes the digest only after the owner supplies the bytes. The
receipt pins the response node by its content ID. The payload digest
cannot replace that pin. A composite value faults in byte mode.
Direct `(id path file)` remains outside the isolated evaluator.

Check the frozen prefix, then call `async.drive` on its parked machine.
The owner selects an allowed request and a response from a source it
trusts. For a local file the owner can read a known path directly. Never
use a path from an untrusted request as permission to open it.

```form
(async.supply-file pending expected response responseId)
```

Pass the exact expected invocation and the retained node ID of the
response. The response is a bytes leaf or `(eval.nothing "no-file")`.
A piece can be shorter than requested at EOF. A longer answer, wrong
kind, different invocation, changed ID or spent ticket gives no
settlement. A mismatch leaves a live ticket available. The ID pins
the supplied answer. It cannot establish who read a path or when.

Keep the response private alongside its receipt. Replay with
`async.replay?` uses the supplied bytes even if the path has changed.
The request and response IDs in `inspect-effect` join the recorded
occurrence to the operands and exact bytes. The decoded node has its
own identity. A malformed record keeps the decoder's refusal reason.

### When data looks like a machine signal

A quoted or decoded `(eval.nothing "no-file")` is a node. A missing file
can produce an absence with the same reason. In Form, `outcome` gives
`("node" value)` for the first and `("nothing" reason)` for the second.
The [scheduler comparison](../ground/async.ck) checks the distinction.

NUMS keeps a single `eval.protected` layer in a machine value slot for
data with the blueprint `eval.nothing`, `eval.broken` or `eval.protected`.
This includes a literal envelope. `eval.observed` projects the outcome
of a returned slot. Collections, construction IDs and the facts from
`inspect-event` on a return refer to the original data. The event itself
keeps the encoded slot so replay can distinguish the two cases.

```
make ask Q='"events.ck" open * [.after-mode = eval.mode-return] inspect-event {.when .step, .what .value, .what .content}'
```

An explicit external reply still follows its operation's protocol. A
file reply carries bytes or the absence signal. Decoding the bytes
is a separate step with its own outcome.

### Following an external operation

Load `form/async.ck`. When a task parks, pass its complete pending
result to `(async.capture pending disposition value)` in place of a
ticket-only reply. Use `(quote async.done)` for an answer,
`(quote async.faulted)` for a fault, `(quote fail)` to decline or
`(quote async.cancelled)` with `no` to cancel. This consumes the live
ticket once. A different task, request or generation returns
`async.stale` with missing evidence and leaves the live request alone.

Keep the outcome with the owner. To share the observation, publish only
the receipt after checking access. Even IDs can reveal equality or
identify a predictable answer. For a list of receipts, ask

```
make ask Q='region("/ck.name") cell("receipts") * inspect-effect {.who .task, .when .step, .how .disposition, .how .status}'
make ask Q='"receipts.ck" open * inspect-effect {.where .before-id, .where .after-id, .why .request-id}'
```

`who` gives the task and ticket generation. `when.step` counts successful
captures within this scheduler, starting at one. Ordinary replies do
not advance it. `where` connects the pending result to the next result by
content ID. If the task parks again, the next capture starts at that ID.
`what.value` is the receipt. `how` distinguishes a provider fault from
the outcome after recovery. `why` links the invocation and the supplied
answer or reason. Cancellation has no response. The query checks the
record shape and combinations of outcomes. A saved receipt alone cannot
establish who operated the provider, external I/O or a global time.

### Following a provider settlement

`provider/resume.ck` keeps its latest settlement check in the owner's
framebuffer. Read it from the owner's region, or inspect a saved
`reflect.provider-check` with the same query step.

```sh
make ask Q='region("/ck.name") cell("provider-check") inspect-effect {.who, .when .unix-seconds, .how .disposition, .how .status}'
```

On external acceptance, `who` records IDs for the pinned roster,
listener key, dispatch ticket, authorized letter and signed answer.
The broker checks the signature, rechecks the grant and matches the
resident reply before recording this attribution. Local results and
refusals carry `b.missing`. The key identifies a signing credential.
The person operating it can remain unknown.

`where` links the saved decision to the settlement. Time is the
broker's host clock in Unix seconds at observation. `what.value`
contains the check, including the input envelope and reason IDs.
`how` gives the selected route and the acceptance or refusal.
For a NUMS task using that route as its external effect with job ID
and decision ID as arguments, `why.request-id` identifies the
invocation and `why.response-id` identifies the settlement. Match
both with the task receipt and retain the task's occurrence separately.

The query checks structure and consistency. A copied check can be
forged. It grants no access and does not replace verification against
the signed answer and the current grant. Keep the region and its IDs
private unless sharing is authorized.

### Replaying a task after restart

Keep the initial machine, first pending result and ordered receipts
from a trusted run. Keep the provider responses private. With the
same starting environment, ask

```
(async.replay? initial limit firstPending receipts replies)
```

Supply one task's receipts in capture order and one response per
receipt. Use the fault or decline reason for a rejected request and
`no` for a cancellation. The limit covers evaluator steps and replies
together. The verifier reconstructs each request and checks the task,
ticket generation, capture order, response ID, links between pending
results and the final outcome. Other tasks can account for gaps in
the scheduler's sequence. A partial chain, a mismatch or an exhausted
budget answers `no`.

Replay uses the evaluator's isolated notes and leaves the live
scheduler alone. It never asks the provider again. The initial
machine must have the same external bindings as the recorded task.
A match checks consistency with the supplied evidence. A party
able to replace both receipts and answers can invent a consistent
exchange. Retain the trusted evidence separately.

### Following the allocating expression

After `inspect-node`, use `inspect-producer` once for each writer link you
want to follow. Each step returns a new inspection report. For example,
the writer of a computed number can be an addition, and the writer of
the addition can be the expression that joined its operands.

```sh
make ask Q="region(\"$region\") $handle inspect-node inspect-producer {.where .handle, .what .value}"
make ask Q="region(\"$region\") $handle inspect-node inspect-producer inspect-producer .what .value"
```

The writer stamp records the expression active when the runtime
allocated the node. Equal results can share one handle. A later use of
that handle leaves the original stamp in place. The stamp alone cannot
tell which use supplied an argument, or when the expression ran.

The selected region must still agree with the entire input report before
and after reading the producer. The producer's value must also match the
recorded program. A missing stamp, a changed report or an out-of-range
handle gives no row. These checks sample the region and cannot detect
every change between reads. The query follows only the requested links.

### Writes still on the rollback trail

`inspect-writes` starts from the same room reference as `inspect-node`.
For each retained store the runtime saves the old writer, the previous
write count and one to three aligned four-byte words. The query groups
these rows into one report. It reads the writer stamp of the operation
that made the change. It does not interpret saved data bytes as handles.

The trail index orders entries in this observation only. The previous
count belongs to the selected room. The first word is a byte offset
relative to its payload. The span covers the words needed for undo, which
can extend beyond the exact bytes written. Open choices whose marks cover
the store explain where it could be undone. A saved record alone cannot
establish whether a change will commit or what the writer intended.

The reader checks the room report, trail length and reclamation count
again before releasing the answers. The trail can disappear on rollback
or when the runtime releases it. An empty result cannot establish that
no store occurred. For a consistent comparison, hold the writer at a
known checkpoint while reading.

`inspect-cell-writes` takes a region handle for any node used as a cell
key. A room can also be a key. Its cell and its payload have separate
trails, so the same handle can answer both queries.

Each report identifies the key in `what` and `where`, the observed writer
in `who` when available and the cell trail index in `when`. For a hold,
`how` is `reflect.was-empty` or `reflect.undo-hold` with the prior value.
For a note, `reflect.keep-note` carries the noted value. Failure keeps
that note, so only holds report covering rollback checkpoints in `why`.
A hold saves the state at that step. A note on the same key can survive
a rollback past earlier holds. The saved value alone cannot tell us
what a hold wrote or what the final value will be.

The reader checks the key, trail length and reclamation count again.
Indices order one observation within one trail. They cannot order cell
writes against room stores. Pause the writer for a consistent view.
Once entries are released the query can return nothing even when a
note still has a value.

A `nums.artifact` describes a compilation. Its entry names the declaration.
The content identifier locates its source version when there is no file path.
The semantic and execution identifiers describe the build.

```
make ask Q='"artifact.ck" open inspect-inputs {.where .position, .who, .how .role, .how .digest, .why .consumer}'
make ask Q='"artifact.ck" open inspect-inputs .what .value check-input("candidate.ck") {.verdict, .observed}'
```

Use paths to stored nodes. The first query asks `reflect.inspect-inputs` for
one report per occurrence in list order. Positions start at zero within the
input list. The edition identifies the whole artifact, so two builds of the
same declaration can name different occurrences. Each report names the
recorded supplier, retains the input row and links it to the consumer's
source, semantic and execution IDs. The artifact supplies no time.

Reflection checks the outer shape, identifier widths and every row before
reporting dependencies. It recognizes interface, implementation, computation,
specialization, runtime and proof inputs. An unknown role or malformed row
leaves the whole node available through `inspect .what` without interpreting
it as a build. An empty input list on a well-formed build yields no rows
and `inspect .how` still describes the build.

The second query compares one independently supplied node with each digest.
A match establishes content equality with that claim. For the `verified.wadd` proof input the
candidate must be the stored goal and receipt pair. Only the
[compiler and verifier](nums.md) establish correspondence to a program.

`inspect-history` reads a list of packages under an expected content identifier.
Each occurrence gets the ordinal of its package, the digest of the preceding
prefix and the digest through that package. This is the parent relation used by
`nums.install-history`. Two children of a prefix can disagree without either
preceding the other. Returning to an earlier package restores its content while
extending the history. Matching a history digest establishes neither approval
nor the identity of the publisher. Restart still checks the approval and head.

Ask how two histories are related with their expected content IDs.

```
make ask Q='"left.ck" compare-history("left-id","right.ck","right-id") {.relation, .common, .left, .right}'
```

Replace the IDs with the full lowercase hexadecimal revisions. The query
checks both stored nodes before comparing their package sequences. A stale
ID, unreadable file or value outside the package-list shape yields no answer.
Both history queries require the canonical stored bytes used by restart.
A matching first node followed by unrelated data cannot establish a checkpoint.

`reflect.compare-history` reports the left history relative to the right.
The relation is `before` or `after` for a strict prefix, `same` for equal
sequences and `diverged` when each has a distinct next package. The common
tip gives the number of shared packages and the revision through them.
Each side supplies its final tip and the first version beyond the common
tip, or a missing value when that side ends there. The versions use the
same ordinals and parent IDs as `inspect-history`.

A rollback can restore the original compiler and still come after the edit.
Two branches that later reach equal package content can still have different
histories. Divergence alone cannot tell which writer published first or
whether the writers ran at the same time.

The verified AArch64 addition installer also records its latest attempt in
the cell `"verified.wadd.install"`, separate from the active artifact.
Query the retained framebuffer with

```sh
make ask Q='region("/ck.name") cell("verified.wadd.install") inspect {.who, .when, .how, .why}'
```

The entry and source ID identify the declaration. `when.previous` links
to the preceding decision by content ID when one was available.

### Installation history

`nums.record-install` retains each superseded decision in the same region.
A decision records an attempt, including a refusal. Its position in a chain
orders it relative to earlier attempts. It supplies no wall-clock time.
Recording a successor keeps a reference to the previous node. It does not
copy the chain or write a file.

Load `form/nodes.ck` and use `part.load` on `nums/reflect.ck` beside the
installer. In Form, `(nums.attempts "verified.wadd.install")` returns the
resumed prefix, earlier local decisions and the latest attempt in order.
To keep that list, bind it to `history` and call
`(nums.save-attempts path history)` with a dedicated destination. Keep the
returned content ID separately. To expose the same snapshot in a named
framebuffer, use `(note "wadd attempts" history)`.

```sh
make ask Q='region("/ck.name") cell("wadd attempts") attempts {.who, .when .previous, .why .check-result}'
make ask Q='"decisions.ck" inspect-attempts("expected-id") {.where .position, .what .content, .how .publication blueprint, .why .check-result}'
```

Replace the expected ID with its full lowercase hexadecimal digits. Both
queries check the entire sequence before returning a report. The first
decision has no predecessor. Each later decision must identify the preceding
one and all must name the same entry. Files must also match the pinned
content ID and canonical encoding.

In a fresh process, call
`(nums.resume-attempts "verified.wadd.install" (quote verified.wadd) path expected)`
before the first attempt. Here `expected` is the 32-byte ID. A successful
resume attaches the prefix once. The current decision cell stays empty
until the next installation attempt. The installer still checks the candidate
and proof before publication. Saved decisions neither authorize execution
nor establish the authorship or freshness of the supplied checkpoint.
Separate processes can extend a common prefix independently. Keep each
branch in its own file.

`how.execution` names the attempted code on its target. `how.publication`
holds the artifact published by this attempt or a missing value.
`why.check-result` distinguishes an unsupported target, a source or encoding
that did not match, a refused proof and a proved goal. When decoding
succeeded, `why.goal` and `why.receipt` hold the equality and proposed proof.
A proof alone cannot establish publication. Reflection checks the recorded
shape and compares a claimed publication with the entry, source, execution
and verdict. For `verified.wadd` it also compares the four ordered inputs
with the signature, source ID, target and recorded goal and receipt. Mixing
the proof from a different implementation into the decision leaves the raw
node inspectable without presenting it as a publication. Reflection grants
no authority to install code.

### Which installed declaration ran as native code?

For a live NUMS integer function, call
`(run.observe-installed packages head owner args expected)`.
This runs the selected declaration once. The observation includes the
installed plan and its source position, the build artifact, target, image,
arguments, result and expected integer. Frame fallback cannot supply the
answer. Reference mode, an obsolete head or an unsupported signature gives
no observation. The expectation compares the result after execution.
Installation checks and any required proof still precede execution.

Keep the observation private. Save its digest independently. In a process
with the same installation and backend, ask
`(q.check-native packages source head owner pin observation)`.
The checker resolves the current declaration and its lowering again,
compares the native build and checks the supplied pin. It does not invoke
the saved image. The source label comes from the caller. A trusted pin
identifies the recorded result. Recomputing a pin from untrusted input
cannot establish that a call happened.

`make identity-restart` reads the report from a private cold process.
While the region is available, ask the report for the observation, then
follow its selection into the steps that constructed the plan.

```sh
make ask Q='region("/ck.name") cell("restart native") {.who, .where .position, .when .ordinal, .what .value, .how .target, .why .expected, .why .agreement}'
make ask Q='region("/ck.name") cell("restart native") .how .selection .replay inspect-plan {.who, .how .operands, .how .emitted}'
```

The same result can come from competing revisions. Compare
`.when .revision` and `.when .parent` to the journals. The artifact under
`.how` identifies content, meaning and target-specific execution separately.

The cold process also compares native alignment with the Form reference.
Rounding 33 up to a multiple of 8 gives 40. An already aligned 40 gives
the same result. Each observation binds its arguments and expectation,
so their pins differ. The framebuffer keeps the case with a deliberately
wrong expectation of 41.

```sh
make ask Q='region("/ck.name") cell("restart alignment") {.who, .how .arguments, .what .value, .why .expected, .why .agreement}'
```

### Which publication matches a native call

For a tagged comparison in a private window, the fence looks up the
last publication recorded by `nums.record-install` for the watched
entry. It attaches the installation decision when the bound recipe
and selected image match the recorded pair. A refusal adds to the
attempts journal and leaves the earlier publication in place.
Installing the original image again records a new decision even if
the code bytes are unchanged.

```sh
make ask Q='region("/ck.name") cell(fence.window) inspect .how .reports * {.who, .when .call-number, .where .decision-id, .how .image-id, .why .disposition}'
make ask Q='region("/ck.name") cell(fence.window) inspect .how .reports * .where .decision inspect {.when .previous, .how .execution, .why .check-result, .why .goal}'
```

The comparison disposition concerns an observed answer. The nested
decision describes the review before installation. For `verified.wadd`
the installer checks the decoded goal and AnTT receipt before it
publishes the image. The ground comparison repeats the proof check
on the linked receipt. Inspection itself checks the entry, recipe,
image digest, target-specific execution ID and publication evidence.
It never runs code or checks a proof supplied by the inspected node.

A matching decision identifies recorded evidence for these contents.
It cannot prove that an installation outside the journal did not
intervene or that a saved record is authentic. Without a matching
publication the fence retains the ordinary dispatch. A malformed
attribution receives a structural report and invalidates the window's
history claim. The latest `fence.dispatch` sample keeps its original
shape. The window and any saved segment can now include native code
and proof inputs. Keep them inside the installation's access boundary.

### Rechecking an attributed addition

`inspect` reports the claims in a recorded comparison. Use
`audit-wadd` on its raw `fence.attributed` node to recheck the
implementation with the local NUMS arithmetic checker. For example,
the first query reads a live window. The second reads a saved segment.

```sh
make ask Q='region("/ck.name") cell(fence.window) .dispatches * audit-wadd {.who, .when .call-number, .why .verdict, .why .comparison .disposition}'
make ask Q='"segment.ck" open inspect .how .reports * .what .value audit-wadd {.where .decision-id, .how .image-id, .why .verdict}'
```

The answer is a reflection report. Its `why` carries the fresh verdict
and the recorded comparison side by side. The reader checks the
publication link, target, source and semantic IDs. It decodes the
actual instruction bytes with `antt.decode-wadd`, compares the goal
and canonical carry receipt, then checks the equality with `antt.check`.
No saved call or candidate code runs.

| Verdict | Evidence |
| --- | --- |
| `unlinked` | Missing or inconsistent publication link |
| `unrelated-entry`, `target-conflict`, `source-conflict`, `meaning-conflict` | The claim does not identify the expected entry, AArch64 target, recipe or sum |
| `unmatched-image` | The bytes fall outside the supported instruction pattern |
| `goal-conflict`, `receipt-conflict` | The decoded equality or reconstructed receipt differs from the supplied one |
| `proof-refused` | The carry check rejects the equality |
| `proved` | The implementation satisfies the restricted addition model |

The verdict says nothing about who wrote the record, whether the
reported call actually happened, or whether its saved result is true.
Both `nums.watch-segment` and `nums.watch-chain` check retained
attributed calls against the installation journal for the entry.
Restore the journal and install the verified image before resuming.
Each call needs a proved comparison and a review tip at which its
publication was current. Positions may repeat or advance across the
supplied windows. A missing tip, a sibling branch or a move backwards
refuses the action. A single segment cannot establish the order of
earlier windows. Ordinary dispatch rows still get structural checks.
Omitted calls remain unknown.

A successful native installation survives a failed Form choice.
The publication record and the verified addition evidence survive
with it. A rejected replacement advances the review history while
the prior publication stays selected.

### Which installation history fits a watched call?

A watched native comparison can identify two different decisions. The
publication supplied the selected image. The journal tip is the digest
of the latest review visible when the call began. A refused replacement
advances the tip while the old publication continues to supply calls.
A rollback can publish identical bytes under a new decision.

Use a trusted digest for each private journal. Check the watch recording
against its own trusted digest before drawing conclusions about a call.
The query below checks each retained comparison in a saved watch chain.
The same step works on a live window.

```sh
make ask Q='"watch.ck" open audit-chain .how .reports * .how .reports * .what .value audit-journal("attempts.ck","digest") {.when .call-number, .why .publication-index, .why .tip-index, .why .verdict}'
make ask Q='region("/ck.name") cell(fence.window) .dispatches * audit-journal("attempts.ck","digest") {.where .decision-id, .what .value .journal-tip, .why .verdict}'
```

In memory, `(reflect.check-journal history pin record)` returns the
comparison report with the journal digest, zero-based positions and
verdict under `.why`. The original comparison is under `.why .comparison`.
A bad pin, broken history or invalid attribution gives no report.

| Verdict | What the journal establishes |
| --- | --- |
| `current-at-call` | The publication was still current at the recorded tip. Later reviews are outside this comparison. |
| `publication-absent` or `tip-absent` | The corresponding decision is missing from this history. |
| `tip-unobserved` | A legacy recording identifies the publication alone. |
| `out-of-order` or `superseded` | The review preceded publication, or another image was published before or at the tip. |

A call in a shared prefix can match both branches. The journal alone
cannot identify which process ran it. The recorded ordering carries no
wall time or authorship claim. Use `audit-wadd` for the arithmetic proof.

For a restart tied to a specific installation, use
`(nums.watch-journal stream pin raw expected entry runKey capacity limit action)`.
The first two arguments identify the live attempts stream and its
approved digest. The rest match `nums.watch-chain`. Before invoking
the action, this path also requires the pinned journal to agree with
the installed entry's history for retained calls. Every retained row
needs attribution. Use `audit-chain` to inspect earlier recordings
without a review tip.

### Comparing two installation journals

Use the same `compare-history` step with two pinned journals for one entry.
For example, this asks about the first decision on the left after the two
journals separate.

```sh
make ask Q='"left.ck" compare-history("left-id","right.ck","right-id") .left .value inspect {.who, .when .previous, .how .execution, .why .check-result}'
```

Replace the paths and IDs with the two saved paths and their full content IDs.
The in-memory operation is `(reflect.compare-history left right)`. The comparison checks
the links and entry in both journals. Mixed package and decision histories,
broken chains and unrelated entries yield no comparison.

The shared depth counts identical records. Even two refusals of the same
candidate can have different supporting evidence. Each branch carries the
first unshared record as `value`, or `(b.missing)` at the end. This works
for package histories too. The revision in `next` identifies the prefix
including that record. A decision's `previous` identifies the preceding
decision itself. Equal journals establish equal recorded evidence. They
cannot establish that two processes were the same writer or ran at the
same time.

### Selecting generated returns

A language file can hold a selection with two lens paths and the exact
function keys to observe. For example, store this through the lens and
use the resulting file as the second input line to `nums/write-text.ck`.

```text
(write.openings "nums/lang-python.ck" "ground/reflect-python.ck" (list reflect.occurrences))
```

An empty list chooses the plain language before rendering. A nonempty
list overrides the observation lens's function list. The usual checks
for shared implementations apply. Select the public function alone
when only its deliveries are needed. Internal returns then have no
recorded history. Use the original observation lens for nested evidence.
For the Go reflection observer include `reflect.return-in` in the list
because its window projects through that method. Follow each host's
normal instructions for linking the observation runtime.
