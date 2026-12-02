# Kinds

What a part of a program is: a number, a text, a node of a blueprint, a list of something, yes or no. The packages
declare some of it in their signatures (`(b.function result parameters..)`, a list of local kinds, the `b.member`
kinds of an object); the rest is `b.any`, and every language lens writes `b.any` as its widest type (`Object`,
`unknown`, `any`). This page is how the nodes come to say more, and how what they say is held true.

## The kinds

A kind is a node of the same shape as a declared type. Nothing new is minted.

| kind | says |
| --- | --- |
| `int`, `text`, `b.bool` | a number, a text, `yes` or `no` |
| `root` | an entry: a blueprint or an operation named as a value |
| `node` | a composite that is not a list |
| `B` | an instance of the declared object, interface or union `B` |
| `list`, `(list K)` | a list; a list whose every part is of kind `K` |
| `recipe` | a recipe |
| `bytes`, `nat` | a leaf of that blueprint |
| `b.leaf` | a leaf of whatever blueprint |
| `b.anything` | any Form value, declared: the code takes anything, and its author says so |
| a union, or a list of one | one of the kinds the union names, declared: where the solver has no proof of it, a result or a local of it is said, as one of `b.anything` is: a join of two kinds is a union only where both are kinds a test can tell apart, and a union is not written in a language, so the proof it gives is kept in `nums/kinds.ck` and the code is written as before |
| `b.any` | nothing is said: the nodes do not prove more |
| `b.void` | no answer is known yet; only inside the solver, never stored |

A part that may answer nothing is not a kind. That is the effect kind the writer already infers
(`write.kind`: exactly once, may fail, may repeat), and a language that needs it reads it there.

The order is `b.void` below every kind, `(list K)` below `list`, every kind below `b.any`. The join of two kinds
is the one both fit: the same kind, `list` for two lists of different parts, `node` for two kinds of the catalogue, the union of the two (flattened, in the order met) for two other kinds a test can tell apart (`kinds.entry-checkable?`: not `b.any`, `b.anything`, `b.void` or an interface), `b.any` otherwise; a union fits a kind when each of its members does. A list is not a
node and a number is not a node. A declared `node` is this `node`, and it is tested where a function is entered and
where it answers; a value of a `b.anything` slot keeps that kind in the solver, so a local bound to it is *declared* too; no language is given it as a row.

## What proves a kind

A kind is stored only where the nodes prove it, from these and nothing else:

- **Literals.** A number, a text, `yes`, `no`, an entry, a list of literals, a composite.
- **Operations.** `count`, `byte`, `handle` answer a number; `leaf`, `eq`, `lt`, `ult` yes or no; `join` of a named
  blueprint a node; `pack text` a text. The `r.*` operations answer as the packages run them: arithmetic on two
  numbers is a number, a comparison is yes or no, `r.make` of a declared object is that object, `r.make` of another
  blueprint a node, `r.all` of kind `K` is `(list K)`, a part of a list of kind `(list K)` is `K`.
- **What a function answers.** The kind of a call to a function of the scope is the join of the kind of every
  `r.return` value of that function, as the solver has it, and not the declared result. A local is the join of
  everything it is bound to.
- **A use that faults.** `(r.member S k v)` is `(child v k S)`, which faults when `v` is not of blueprint `S`
  (`spec/nums.md`, "Reading a member"). A parameter that is read this way on every path on which the function
  answers is a `S` in every run that answers, whatever its callers pass. Only the first operand of `r.and` and `r.or`,
  the condition and both arms of an `r.if-else`, the condition and the arm of an `r.if`, and the strict arguments of a call
  count as read on every path. A parameter is `node` for a `S` that is not a declared object.

- **An entry that faults.** A function is entered through a check of its declared parameter kinds ("Checked where a
  function is entered" below): a run that gives another kind faults there, so the parameter has its declared kind in
  every run that answers. This holds for the kinds the check has a test for, and for no other.
- **An answer that faults.** A declared result kind that has a test is held where the function answers ("Checked
  where a function answers" below), so a call of that function is of its declared kind, or of the narrower kind its
  returns prove.

Not proof by itself: a declared parameter or result kind that has no test (an interface, the parts of a
`(list K)`), a declared local kind, the `b.member` kinds of an object. Those become premises only as "A closed
world" says below: when every caller, or every make, in the tree is seen and proves it. Where the proof stops the kind
is `b.any`.

`r.if` without an arm answers nothing when its condition fails, as `nums/search.ck` lowers it, which is how the
packages run. `nums/run.ck` lowers it to `yes`; a row about a function that ends in an `r.if` holds under the first.

## The inference

`nums/kind-infer.ck` is Form. It reads the packages of its scope and runs to a fixpoint. The scope is asked of the tree: every component package
among the stored node files, but those under a prefix that a row of `nums/scope.ck` sets apart with its reason:

1. every function, and every method of an object, is declared in a table by its key (a name, or
   `(b.method owner name)`) with its signature, locals, body and the local declarations in the body;
2. a parameter takes the kind of its uses that fault and the kind its entry tests; in a closed function it takes its
   declared kind while every call pays it, or, declared `b.any`, the join of what its calls give it;
3. a result starts at `b.void` and becomes the join of the kind of every `r.return` value of the function; a local
   becomes the join of the kind of every value it is bound to;
4. a round computes every result and local from the round before and stops when none moved. Kinds only rise, so
   it stops; a recursive function whose only returns are recursive stays `b.void` and gets no row.

A slot gets a row only where the proved kind is tighter than the declared one: a `b.any` that is proved to be
something, or a `list` that is proved to be a `(list K)` of a known `K`. The row is `(write.row KEY KIND)`, the shape
of every row beside the nodes: `KEY` is the function name for its result, `(b.parameter F i)` for a parameter,
`(b.local F j)` for a local, with `F` the function name or `(b.method owner name)`. A method that an interface of its
object declares gets no result or parameter row: its signature is the interface's. `nums/kinds.ck` is
`(list scope rows conflicts reasons counts)`; the scope is the list of packages the solver reads together, and the
last two parts are "A reason for every field" below.

## Conflicts

A conflict is a use that contradicts a kind the nodes declare, found by the same run, and only against a kind the
nodes prove:

- `result F declared found`: a function declared to answer `declared` answers `found`;
- `local F j declared found`: a local declared one kind is bound to another;
- `used F i declared found`: a parameter declared `declared` is read as a part of `found`;
- `call F callee i declared found`: the call passes a part of kind `found` where `callee` declares `declared`;
- `make F B i declared found`: `r.make` builds `B` with a part of kind `found` where `B` declares `declared`.

Two kinds conflict when they are of different classes (number, text, yes or no, entry, list, node) or two declared
objects that do not fit; a `node` where a declared object is meant is unproven, not a conflict, and a declared
union is met by a part of kind of any of its members, while a part of a union kind meets a narrower kind only if every
member does. They are defects of the nodes: the declaration is too narrow (a part that is sometimes a number is
declared `node`) or the call is wrong. Fixed in the declarations as they were understood: `write.literal`,
`write.type`, `write.type-argument`, `write.children` and `bml.capture-names` take anything, `bmf.walk`,
`bmf.repeat-at` and `bmf.limited` take an operand, a local of `bmf.action` is a `nums.callable`. What remains is
`bmf.each`, which is called with nodes and with lists and is declared `(b.union node list)`; the Java overload row is
keyed on that declaration. A union is typed in each language: `Node | readonly unknown[]` in TypeScript, `Node | list[Any]`
in Python, `[]any` in Go (a list and a Node are one there), and the widest type where the language has no union value
type (Java, C#, BML). Where a language converts `any` to a union without a cast (TypeScript, Python) the writer does not
write one. A value read out of a union is read as `any`, so the use is written with its cast, unless the language has a
row for that very union (`write.static-type`); a union with no row is written from its members (`number | Entry | Node`).
The conflicts that stand are listed under "What the makes show".

A declared kind the nodes cannot prove, or contradict, is a debt: the caller owes it. `nums/kinds.ck`, the solver's answer, holds each
with its cause. It is made by `make kinds` and by every target that reads it, when a node file is newer than it, and
git does not hold it: a new debt and a paid one are asked of it (`saved("reasons-by-package")`), and the packages
check says whether the conflicts and the fields without a proof are more or fewer than the run before counted.
The language lenses pay a debt with a cast where the static kind is `b.any`.

## How a language reads it

`nums/write-text.ck` applies the rows to each package it reads, before the writer sees it: a slot with a row is
written with the row's kind. Nothing in a lens changes, and the nodes the engine runs are not touched: the rows
are beside them, as the names are. A declared kind that is not tighter than its row is never replaced.

## How it is held true

A row is true when every run that answers has that kind. The rules above are the proof for each row; the check
holds the proof against change:

- `nums/kind-check.ck` re-infers the scope and compares rows, conflicts, reasons and counts with the answer
  `nums/kinds.ck` holds, as the seed's fixpoint compares what it makes with what is stored. On the tree the answer is
  made fresh, so the two agree; in the copy below, a node change that moves a kind, adds or removes a conflict, or
  moves a field from one reason to another is refused against the answer made before it.
- `ground/checks/packages.mk` runs it on the tree, and `nums/blueprint-check.ck` beside it. In a copy with a scope of
  four packages it plants one fault at a time and requires each refused with `differs`: a wrong row, a row with no
  proof, a dropped row, a changed reason, a changed count, a node whose body changes the kind of a
  result, a declaration that conflicts with what the function answers, a caller that stops paying a parameter, a
  make of the wrong count, a reason written for a field that has its proof, a reason of an unknown word, a new file
  that names a function; and for the blueprints a part of another kind, a part too many, a node of no declared shape,
  a member without its kind, a wrong part in a literal of a declared object, and three changes of the blueprints
  themselves, the meta blueprint's among them.
- **What a run gives.** `nums/kind-observe.ck` is the solver's witness, a hot swap. `nums/kind-observing.ck` takes
  any program whose top is a `seq` and writes the same program with one change: before its last part the functions
  of the packages named are rebound from outside (`(outside (bind F wrapper))`) to a recipe that notes the kind of
  every argument it is given and of everything it answers, and calls the original; after it the originals are put back
  (`(outside (unbind F))`) and the table is the answer. Its input is the program, how many functions to pass over,
  and the packages to watch:

  ```bash
  printf 'nums/write-text.ck\n127\nnums/write.ck\n' | ./ck text nums/kind-observing.ck > flow.ck
  printf 'nums/arm.ck\nnums/lang-typescript.ck\n' | CK_MEMORY_BYTES=2147483648 ./ck text flow.ck
  ```

  Each `called F n` line counts the calls exactly; under it, for each parameter and the answer, stand `holds`,
  `breaks` or `any`, the status `nums/kinds.ck` stores for the slot, the declared kind and the kinds given (a list by
  the join of its parts). A `breaks` falsifies a declaration; a `breaks proved` would falsify the solver; an `owed`
  that `holds` is what the callers of that run paid. The region keeps 127 bindings from outside at once (the area
  `outside` of `region/layout.ck`), so a package of more functions is watched in passes. A function is seen when it
  is called through its name; a method, found in a table, is not. Observed over the render of `nums/part.ck` in Java
  and of `nums/arm.ck` in TypeScript, watching the writer's functions 127 to 253, it named five declarations real
  callers broke; they are mended ("Checked where a function is entered"). It observes a run and proves nothing about
  another.

A kind per place: in the branch of an `r.if-else` or `r.if` whose test is `(r.eq (r.call blueprint X) K)`, with `X` a parameter or a local and `K` a declared object, `int` or `text`, `X` is a `K` where its kind fits `K`, and in the else branch of an `r.if-else` it is its union without `K` (nested tests take away each). The context is the function key made into `(narrow key places)`; `kinds.walk-in` walks a body with it and the places that ask a kind of an argument (the conflicts, the sites a callee is called from, the check of what a call pays) use it. What is not claimed: a test by `(r.call leaf x)` or `(r.eq x no)`, a test inside `r.and`, a narrowing that outlives its branch (a `seq` after a failed need), the returns and the local decls of a function (they are joined without the context); a run of each package with and without the rows, compared byte for byte.

## Checked where a function is entered

`nums/search.ck` is where a package becomes recipes (`nums.install-types`), and there every function and every method
is wrapped (`nums.entry-guard`): before its body, each parameter whose declared kind has a test is tested, and a value
of another kind faults with `(list e.parameter-kind OWNER i KIND value)`, the owner a function's name or
`(list class method)`. The tests are rows (`nums.entry-tests`), one template per kind, and the solver reads the same
rule (`kinds.entry-checkable?`), so what one tests is what the other takes for a fact:

| declared | tested as |
| --- | --- |
| `int`, `text`, `bytes`, `nat`, `list`, `(list K)` | the blueprint of the value is that leaf blueprint, or `list` (the parts of a `(list K)` are not walked: they stay owed by the callers) |
| `b.bool` | `yes` or `no` |
| `root` | an entry that is neither |
| `recipe` | a `recipe` or a `closed` |
| a declared object, or a name nothing declares | the blueprint of the value is that name; an object with no member is also given as its bare entry (`bmf.eof` in a grammar) |
| a union, written or named | any of its members, when each has a test |
| `node` | a composite that is not a list |
| `b.leaf` | a leaf, of whatever blueprint |
| `b.anything`, an interface, `b.any`, a function type | not tested |

`node` is a composite, and it is tested. The packages had declared it also for any Form value, a leaf included
(`nums.expand-templates`, `bml.integer` and every tree walker take one and begin with `(r.call leaf ..)`); those say
`b.anything` now, the kind an author declares when the code takes any value, and a field declared so is counted
*declared*, not unproved. A language writes `b.anything` and `b.leaf` as it writes `node`: a leaf kind with no
declaration and no row is the lens's node type (`write.type`), so no output moved. How each declaration was settled:
a `node` parameter the body itself asks `leaf` of (33) is `b.anything`; for the rest the runs said it. Every package
was rendered in TypeScript, and seven in the six other languages, with refusals noted and not stopped ("A refusal is
a signal" below), which named thirteen slots of the writer at once (one of them, the expression `write.typed` is given, kept its union, widened by the leaves the runs gave it); the catalogue named the others one fault at a
time: the BML tree readers and the x64 expression walkers take leaves and composites (`b.anything`), `part.load` and
the three under it take a package or a list of types (`(b.union node list)`, the order the lenses have a row for), the validators of `voice` take what
they validate. 27 `node` parameters and 2 results stayed `node` and hold under the test.

## A refusal is a signal

A parameter or a result of another kind is refused by one rule, `nums.refusal`, and how it is handled is a row: the
cell `nums.surprise-handling`, read when a package is installed. With nothing held the refusal is the fault it was
(`(list WHAT OWNER PLACE KIND value)`, `WHAT` being `e.parameter-kind` or `e.result-kind`, `PLACE` the parameter or
`no`), in the same code as before, which the emitter compiles. With `nums.go-on` held the run goes on and the refusal
is noted in the region: the cell `(nums.surprise WHAT OWNER PLACE KIND)` holds how often and the first value, and
`nums.surprises` lists the cells. Nothing new is stored for it: it is an event in the region's cells, which a program
of the run reads with `held`, and which a query over a region can read. One run then shows every refusal, where a
fault shows the first. Going on past a refusal runs code on a value it did not expect, so what follows a first
refusal in one function is read with care (a later refusal can be its consequence).

Not there: `fb show` and `fb list` do not print these cells, and a region is asked (`region/ask.ck`) only while its
process runs, so after a run the cells are read by the run's own last step. The witness (`nums/kind-observe.ck`)
still rebinds functions from outside to see kinds; it is the same question and should read these cells.

Every such parameter is tested, also the 1,090 that every caller in the closed world already pays
(`printf 'paid\n' | ./ck text nums/kind-check.ck` lists them). Entering those without their test was built and taken
out again: the table of them, read by `nums/search.ck` at its start, made the start depend on the directory it runs
in and on a file `make kinds` writes with that same start, and a cold start of the image no longer replied as one
entered from it. The test of a paid parameter is what is left to save.

The check is written so the emitter compiles it (`choice`, `seq`, `cut`, `need`, `eq`, `blueprint`, `fault`): the image's
`compile bmf.width` answers code as before. What it does not reach: an `r.function` compiled from its declaration
without being installed (`run.code-of`), and a function written as a value inside another (`nums.search-callable`);
neither is a field of the table. A language that types its parameters holds the same by its compiler and its casts.

Known by running it. The whole catalogue (`make check-deep`) ran with the check on every parameter, and each fault was
a declaration that did not say what its callers give; they are mended in the nodes, as unions where the code takes
several shapes:

- `write.slice`, `write.find-byte`: `(b.union text bytes)` (the input file is bytes); `stream.flush-panel`:
  `(b.union bytes b.bool)` (no panel is `no`); `share.end`, `share.bury`: `(b.union int bytes)` (a name or its address;
  `share.bury` declared a number where the name goes);
- `write.typed`, `write.element-type`, `write.kind`: `(b.union node root int)`, `write.typed` also a `write.raw`;
  `write.offering`, `write.callee-kind-plain`, `write.method-owner`, `write.whole` and two locals:
  `(b.union root node int text b.bool bytes)`, what an expression is; `write.word`, `write.has-word`:
  `(b.union root node list)`, what a kind is written as; `bmf.at`, `x64.ordered-children`: `(b.union list node)`;
- `match.ballot?` takes anything, being the test; `relay.validate` answers yes or no.

Four expectations named a function's own fault for an argument of another kind (`relay.plan-of` with a text for its
count, `match.observe` with `yes` for a ballot and a text for a method, `speech.align` with `yes` for its list). The
entry refuses those first now, and the expectations name that fault (`ground/document-plan.ck`,
`ground/translation-discovery.ck`, `ground/translation-alignment.ck`).

Its cost, measured on today's tree on the render of `nums/write.ck` in TypeScript through the framebuffer (`CK_FB`,
`fb show`), the same output under each: 180.1 million steps with no test, 196.0 with every parameter tested (8.8%
more), 201.9 with the results held too (12.1% more than none, 3.0% more than the entry alone). By `/usr/bin/time -l`
the three runs retired 141, 140 and 147 thousand million instructions, which is no more than two runs of one tree
differ by: the 31% once read from that counter is not there. The steps are the measure.

## Checked where a function answers

The same wrap holds the declared result (`nums.result-check`). A result whose kind has a test is tested with that
test, and another kind is refused with `(list e.result-kind OWNER no KIND value)`. Two things keep it true to what ran before:

- **Nothing passes with its reason.** A function may answer nothing (`(r.call nothing reason)`); that is not a kind.
  The check asks first whether there is a value at all, before any operation reads it, so the reason arrives as it
  was given; `no`, which is a value, is told from nothing by `(count (all value))` and is tested like any other.
- **What the tree already shows is not tested.** `nums.result-held?` reads the returned expression: a literal of the
  kind, arithmetic, a comparison, `r.all`, a make of the declared shape, a parameter the entry tested as the same
  kind, a call of a function declared to answer the same kind (it is held there), a form that answers no value
  (`r.throw`, `r.fail`, `nothing`), and `r.if-else`, `r.choice`, `r.local-decl`, `r.and`, `r.or` over those. The rows
  are `nums.result-gives`. Such a function keeps its body as it was, tail call included; only what the tree does not
  show is wrapped.

`code` has a row among the tests: a leaf of blueprint `code` or of `(code TARGET)`, the two forms the assemblers make.

Known by running the catalogue with it on, which is its test: the full run, the packages check and the three
independent runs passed after four declarations their own runs refused were mended. `write.package-of` was declared
`(list r.type)` and answers a package, which is not a list: `(b.union node list)`. `bml.leaves` was declared a union of
four leaf kinds and answers a leaf of any blueprint (`[bml.identifier ..]`): `b.any`, open, with its reason.
`ed25519.fault-result` was declared an entry and also answers a `(fault (quote ..))` node: `(b.union root node)`.
`x64.assemble` answers `(code amd64-sysv)` bytes, which the row for `code` now takes. The render of `nums/write.ck` in
TypeScript takes 3.0% more steps with it ("Checked where a function is entered" has the three figures); the instructions
(`/usr/bin/time -l`) moved less than they move between two runs of one tree.

## The meta blueprint

`nums/blueprints.ck` is a component package of declarations and no functions. It says what a blueprint is made of, in
the catalogue's own words: a blueprint is a `b.object`, named by the `r.type` that declares it, whose parts in order are
`b.member` (a key and the kind of the part), with its `b.method`s, the `b.interface`s it fits and the `b.template` that
says its arity. `b.object` is the meta blueprint: its instances are blueprints, and its own declaration,
`(r.type b.object (b.object (b.member blueprint.parts (b.variadic blueprint.part))))`, is one of them and is checked
like the rest. Nothing new was minted for the shape; the 46 words minted are keys of parts (`blueprint.target`,
`blueprint.arguments`) and the names of four unions.

The kind of a part is a kind of this page, and three forms more that the catalogue already had:

| written | says |
| --- | --- |
| `(b.variadic K)` | the last part and every part after it are of kind `K`; the arity is open |
| `(b.optional K)` | the part may be absent (only at the end); when it is there it is a `K` |
| `(b.union K..)`, or the name of a declared union | a part of any of these kinds: a shape written in two forms is declared here |
| `bytes`, `nat` | a leaf of that blueprint |

Declared there: `b.object`, `b.member`, `b.method`, `b.interface`, `b.union`, `b.template`, `b.hole`, `b.instance`,
`b.function`, `b.variadic`, `b.optional`, `b.nominal`, the layouts the packages use (`b.integer`, `b.twos`, `b.decimal`,
`b.float`), `r.type`, the package itself (`(b.instance b.package r.search)`: any number of `r.type`), and the 37 `r.*`
shapes of a function's tree (`r.function`, `r.block`, `r.return`, `r.literal`, `r.parameter`, `r.local`, `r.member`,
`r.call`, `r.make`, `r.local-decl`, the tests, the arithmetic). The unions are `blueprint.kind` (what may stand where a
kind is written), `blueprint.part` (a part of an object), `blueprint.body` (what an `r.type` declares) and
`blueprint.expression` (a leaf, or a node of one of the `r.*` shapes). A hole (`b.hole`) fits any kind: it stands for a
part a template has not filled.

Measured on the stored packages, the shapes are sharp: `r.parameter` and `r.local` hold a number, `r.member` an entry, a
number and an expression, `b.method` an entry and a function or its signature. They are declared so, and not as the
union with the named forms that `nums/resolve.ck` takes and a few `ground/` fixtures hold; a package that stores such a
form is refused, and the declaration is where it would be widened.

**The check.** `nums/blueprint-check.ck` walks every composite of every file of the scope (each distinct node once,
its blueprint included) and holds it against the declaration of its blueprint: the count of parts against the
members, the variadic and the optional ones, and each part against its kind. A package's own objects are blueprints
like the catalogue's, so a literal `(bmf.range 48 57)` is checked against `bmf.range` by the same rule. It answers
`ok` with the counts or `differs` with each composite that does not conform, the place and what stood there. Known by
running it: 28,035 composites of a declared blueprint, of 29,103 in the 81 files, and none differs. The other 1,068
are of blueprints nothing declares (the engine's operations inside a quoted recipe, lists).

What the check does not reach: a composite built while a program runs. `r.make` of a declared shape is checked by the
solver where it is written (below); a `join` whose blueprint is computed (`(r.call join (r.call blueprint x) parts)`,
as the substitution rebuilds a node) is not. `nums.value-fits` in `nums/classes.ck` already holds a value against a
declared kind at a constructor; the same test at every make of a declared shape is the next step, and its cost has to
be measured through the framebuffer before it is put on the path.

## A closed world

The scope is every component package of the tree but the fixtures in `ground/`: 80 files, and `nums/blueprints.ck`.
The solver reads every stored node file as the possible callers (the Makefile lists them at each run, `KIND_FILES`, so a
new file cannot be missed) and, with all of them in view, takes three steps it could not take before:

- **A declared parameter kind is paid by its callers.** A function is closed when no file outside the scope names it
  and no package uses it as a value. Every declared parameter kind of a closed function starts as trusted; then, with
  those kinds as premises, each call is held against them, and a parameter that some call does not prove loses its
  trust, with the caller noted. This repeats until nothing moves. What is left is the largest set of declared kinds
  that hold each other up: in any run, the first value that broke one would have had to pass a call that was proved.
- **A parameter declared `b.any` takes the kind its callers give it**: the join over every call of a closed function,
  inside the same fixpoint as results and locals.
- **A part read through a declared shape has the declared kind** (`kinds.part`), as long as every `r.make` of that
  shape in the scope, and every `join` that names it, proves the part it gives; one that does not takes the trust from
  that member and is named. This is the class *declared in a blueprint and checked*: it stands on the check of the
  stored composites and of the makes in the scope, and not on a proof about a computed `join`.

The files that hold names beside the nodes (`lens/words.ck`, `nums/names.ck`, `nums/names-merged.ck`, `nums/kinds.ck`,
`nums/reasons.ck`) name every function and call none; the row `kinds.beside` of `nums/reasons.ck` lists them, and the
solver does not take them for callers. `kinds.operation` reads from `form/operations.ck` which operations give a
number, where it had a list of its own.

A row that names a shape of the catalogue is written by a language as `node`, and one that names a union of it as the
widest type, until the runtimes write a record per shape (`kinds.nameable`); the stored row keeps the kind the nodes
prove. Two shapes of the catalogue join to `node`; two objects a package declares join to `b.any`, since a language
writes each as a record of its own and neither is its `Node`. The row `kinds.unwritten` of `nums/reasons.ck` lists
the rows the nodes prove and no language is given: one, `bml.field-read`, which answers a node where the Java wrote a
`Stream<Object>` and cannot take a `Stream<Node>`.

## A reason for every field

Every field of every package of the scope is counted: the result, each parameter and each local of every function and
method, and each member of every object. `nums/kinds.ck` stores, as its fourth part, each field that has no proof with
its reason, `(list KEY STATUS CAUSE)`, and as its fifth the fields of each package by reason,
`(list path fields proved checked open declared unproved owed unread)`. `KEY` is the function for its result,
`(b.parameter F i)`, `(b.local F j)` or `(b.member S j)`.

| status | says |
| --- | --- |
| proved | the solver proves the kind: a row, a declared kind the nodes prove, or a declared parameter kind every caller pays |
| checked | declared in a blueprint and checked: a member whose kind the stored composites and every make in the scope hold |
| open | `b.any` by design; a row of `nums/reasons.ck` says what the design is |
| declared | `b.anything`: the author declared that the code takes any value |
| unproved | the nodes do not prove a kind; the cause names what blocks the proof |
| owed | a declared kind its callers or its makers have not paid; the cause names them |
| unread | a declared kind the solver does not read (a function type as the kind of a member) |

The causes are the solver's, read from the same tree it could not type:

| cause | says |
| --- | --- |
| `(list "outside" files)` | a file outside the scope names the function: its callers are not seen |
| `(list "value")` | a package uses the function as a value, so a call of it can be anywhere |
| `(list "method")` | a method is found in a table and called through what was found |
| `(list "caller" F)` | `F` calls it with a part it does not prove |
| `(list "maker" S j F)` | `F` makes an `S` whose part `j` it does not prove |
| `(list "result" F)`, `(list "parameter" i)`, `(list "local" j)` | the value comes from there, and that is not proved |
| `(list "operation" f)` | the engine's `f` answers any node (`held`, `blueprint`, `note`) |
| `(list "member" S j)`, `(list "member")` | a member that is declared `b.any` |
| `(list "shape" S)` | a part of a shape nothing declares |
| `(list "joins" kinds)` | the branches answer different kinds: a union of forms |
| `(list "elements" K)` | a part of a list whose parts are not of one kind |
| `(list "computed")` | the callee or the shape is computed |
| `(list "uncalled")` | nothing in the tree calls it |

`nums/reasons.ck` holds the rows a person writes: `(write.row KEY (list "open" TEXT))` or `"declared"`. A row for a
field that has its proof, and a row whose word is neither, are findings of the check. An `any` with no row is
`unproved` with its cause, so no `any` is without a reason, and one that appears is a line of the diff: the check
compares every field and every count with what is stored. `printf 'reasons\n' | ./ck text nums/kind-check.ck` prints
the table, `fields` every field without a proof.

Known by running it on the tree (the counts move with every change of a package, and the check prints the present
ones): 8,563 fields in the 81 files; 5,067 proved, 1,252 checked, 10 open by design, 83 declared any value, 1,983
unproved, 167 owed, 1 unread. Before results were held and `node` was settled they were 4,353, 1,224, 9, none, 2,512
and 304 of 8,403 (origin/main gained 160 fields since); before a declared kind was checked at the entry, 2,241 proved, 1,115 checked, 2,740 unproved and 2,252 owed.
The owed are 150 by a maker, 10 by a file outside the scope, 6 by a caller that does not prove what it passes and 1
as a value: an interface or the parts of a list, which have no test, and the members whose makes are of another
count. The unproved are 350 by a result that is not proved, 305 by a caller, 289 by a member declared `b.any`, 271 by
an operation that answers any node, 152 by the parts of a list, 102 outside, 99 as a method, 73 computed, 68 as a
value, 71 by a maker, 64 by a local, 56 by a parameter, 53 a union of forms, 12 a shape nothing declares, 3
uncalled, 1 made of a
computed shape. The largest are `nums/write.ck` (1,244 fields: 857 proved, 17 checked, 43 declared, 311 unproved, 16
owed; it stood at 743, 17, 0, 405 and 79) and `nums/compile.ck` (1,081: 680, 50, 2 open, 334, 15; from 589, 49, 2,
425, 16).

## What a generic call returns for these arguments

For a function with a generic result, the solver can sometimes prove a more precise result at a particular call. It examines the current function body after registering the packages. A subscript of a formal at a literal index, or over that formal’s full range, yields its known list element kind on a successful call. A guard can establish that a value is a composite with the blueprint supplied in another formal. When every supported success path returns that value and the caller supplied a literal declared object, the result has that nominal kind. The proof leaves nested member validity to the member checks.

The solver verifies the formal and local slots, argument count and argument kinds. An unrecognized body, an unsupported control path or a dynamic blueprint leaves the ordinary result inference in place. Replacing a function under the same name recalculates its projection. A call can still fault or yield no value. In the translation ballot study the two rules reduced unproved fields from 2,365 to 2,329 on the same 9,377 fields. [Runtime comparison and changed-body controls](../ground/kind-projections.ck)

## What the makes show

The solver also reads the count of parts of every `r.make` of a declared shape. 23 makes build a shape with another
count than its blueprint says, and they are stored with the 24 conflicts as `(list "shape" F S n)`:

- `(r.make r.type name)` and `(r.make b.method owner name faces)` are keys of the tables `hold` and `held` keep, built
  on the blueprint of the thing they look up (`nums/classes.ck`, `nums/generics.ck`, `nums/view-patterns.ck`,
  `nums/bml-link.ck`);
- `x64.label` and `x64.relative` are declared with one member and made with two (`nums/assembler-x86.ck`);
  `stream.slot` is declared with four and made with one as a key (`host/streams.ck`);
- `bmf.cut` and `bmf.stop` are declared with no member and thrown with a position (`bmf/items.ck`).

Each is one blueprint in two forms. They are not mended here: the trust of those members is withdrawn (their fields
are owed, with the maker named), and each is either a key that wants a blueprint of its own or a declaration that wants
its second form.

One conflict is of kinds, where there were eleven: `stream.flush-panel` gives `nums.run-panel` its panel, bytes or
`no`, in the branch where it has tested that it is not `no`. It is true in the run and waits for a kind per place. The
others were mended in the declarations ("Checked where a function is entered"), and two were the solver's: a literal
recipe is a `recipe`, and a union meets itself.

## What stays open

- **What a function answers.** A generic result can now be established when a caller supplies the element kind
  of a list or the literal blueprint of a guarded result. Calls with unknown operands and functions whose bodies
  do not establish a projection retain the general result. Six generic results have reasons in `nums/reasons.ck`.
- **`b.anything` is wide.** 83 fields are declared any value. Some are narrower in truth (a leaf or a node of a few
  shapes, as the BML items are) and want their union; `b.leaf` is declared and tested and no signature uses it yet.
  The locals and members declared `node` were not gone through, only signatures.
- **The signals are not shown from outside.** `fb show` and `fb list` do not print the refusals a run noted, and the
  witness is still a second mechanism.
- **The tests are rows of the loader.** What a kind is tested as (`nums.entry-tests`) and what an expression is known
  to give (`nums.result-gives`) are rows in `nums/search.ck`, and the solver has its own reading of the same
  (`kinds.entry-checkable?`, `kinds.operation`). They are one fact about a kind and about an operation, and belong on
  the blueprint and the recipe's own declaration, where reflecting on it answers them.
- **What `nums/kinds.ck` stores is an answer, not a decision.** Its rows, conflicts, reasons and counts are what the
  solver computes from the nodes; each is a question a query over the nodes can ask (which fields have no proof and
  why, how many by package, which uses contradict a declaration). Only `nums/reasons.ck`'s open reasons and the
  declarations are decided by someone. The check still compares with the stored copy.
- **A kind per place.** After a test of a blueprint, of `leaf` or against `no`, a value is narrower in that branch. The
  one conflict of kinds left is such a place, and so are the functions that validate what they are given.
- **The cost of the tests**: 12.1% more steps on the writer's render, 8.8% of it the parameters. A parameter every
  caller pays needs no test; that saving is not taken.
- **A composite made with a computed blueprint** is still not checked where it is made.
- **The lenses do not print the reason yet.** The reasons are stored beside the nodes with their keys; no language
  writes one beside the `any` it writes.
- **No record per shape.** The runtimes still read every part as a `Node`; `kinds.nameable` is where a shape's name
  is given up for `node`. The one proved row kept from the languages (`bml.field-read`) is still kept.
- **`nums/search.ck` reads by name and has no bare read**, and its entry tests are rows; its ladder over
  `(blueprint tree)` in `nums.search-expression` and its hand-written kind tests are as they were.
- **The makes of another count** (23): keys built on `r.type` and `b.method`, `x64.label`, `x64.relative`,
  `stream.slot`, `bmf.cut`, `bmf.stop`.
- The conformance functions and the solver are Form bound by name (`kinds.*`), not a component package.
- A kind per place inside a function, and a typed run against an untyped one, as before.
- The heavier BML functions as components: `bml.lower`, `bml.scope-local`, `bml.function-locals`,
  `bml.index-rules`, `bml.invocation-type` and `-path`, `bml.show`, `lens.emit`. The helper chain (`bml.leaves`,
  `bml.item`, `bml.unquote`, `bml.digits-end`, `bml.integer`) is done. Each port is compared with the form-level
  definition it replaces, over the edges of what it takes, with a planted fault (`ground/bml-captures.ck` does it
  for the tree readers). `lens.ch`, `lens.digit?`, `lens.hexval` and `nums.expect-token` are still form-level; the
  methods package already holds `bml.char-at` and `bml.digit-value` for the same work. A package that passes a
  blueprint constant (`bml.numeric`) needs the writer to say it as a value.
- The loaders (`searchFunction`, `loadSearch`, `searchPlace`, `readTree`, `showArchive`) cannot be packages:
  `nums/search.ck` is what makes recipes run. Each language's runtime row is a lookup in a registry of rendered
  functions by name, which the writer generates beside that language's output.

Tools, each a program in Form that the Makefile runs: `make mint NAMES="a.b c.d"` gives the names the lexicon
lacks their numbers and takes away only the second row of a word written twice (`lens/mint.ck`);
`printf '%s\n%s\n%s' FILE OLD NEW | make replace` changes one text of a package through its words view, and with a
fourth line `(r.type NAME` the first OLD after it, which retypes one function (`lens/replace.ck`); `make kinds`
stores the rows; `make held-back-packages` runs the packages check alone; the kept query `saved("words-lacking")`
lists the entries of the files given to it that the lexicon has no word for (`spec/query.md`).

What this table stores can also be asked (`spec/query.md`, worked queries 5 to 8). `saved("reasons-by-package")`
joins the reasons to the package that declares each owner, and its rows are the columns open, unproved, owed and
unread of the counts by package; `saved("makes-off-blueprint")` answers the `shape` findings from the packages
themselves. The kind rows, the proofs and the three other columns are the solver's and are not in the nodes it reads.

The words of the solver are entries 51001 and up in `lens/words.ck`, those of the blueprints 52001 to 52046. The
solver, the checks and the witness are stored as nodes (`nums/kind-infer.ck`, `nums/kind-check.ck`,
`nums/blueprint-check.ck`, `nums/kind-observe.ck`, `nums/kind-observing.ck`) and are edited through their words view.
