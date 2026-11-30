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
| `b.any` | anything: the code takes anything, or the nodes do not prove more |
| `b.void` | no answer is known yet; only inside the solver, never stored |

A part that may answer nothing is not a kind. That is the effect kind the writer already infers
(`write.kind`: exactly once, may fail, may repeat), and a language that needs it reads it there.

The order is `b.void` below every kind, `(list K)` below `list`, every kind below `b.any`. The join of two kinds
is the one both fit: the same kind, `list` for two lists of different parts, `b.any` otherwise. A list is not a
node and a number is not a node. A declared `node` is not read as this `node`: the packages declare `node` for
what is any Form node, a number or a text included (`view.capture` is declared to take a `node` and is given a
captured number), so a declaration is a claim to check, never a fact to build on.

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

Not proof by itself: a declared parameter or result kind that has no test (`node`, an interface, the parts of a
`(list K)`), a declared local kind, the `b.member` kinds of an object. Those become premises only as "A closed
world" says below: when every caller, or every make, in the tree is seen and proves it. Where the proof stops the kind
is `b.any`.

`r.if` without an arm answers nothing when its condition fails, as `nums/search.ck` lowers it, which is how the
packages run. `nums/run.ck` lowers it to `yes`; a row about a function that ends in an `r.if` holds under the first.

## The inference

`nums/kind-infer.ck` is Form. It reads the packages of the scope that `nums/kinds.ck` names and runs to a fixpoint:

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

A declared kind the nodes cannot prove, or contradict, is a debt: the caller owes it. `nums/kinds.ck` stores each
with its cause, so a new debt and a paid one are read in the diff and the check fails until `make kinds` stores them.
The language lenses pay a debt with a cast where the static kind is `b.any`.

## How a language reads it

`nums/write-text.ck` applies the rows to each package it reads, before the writer sees it: a slot with a row is
written with the row's kind. Nothing in a lens changes, and the nodes the engine runs are not touched: the rows
are beside them, as the names are. A declared kind that is not tighter than its row is never replaced.

## How it is held true

A row is true when every run that answers has that kind. The rules above are the proof for each row; the check
holds the proof against change:

- `nums/kind-check.ck` re-infers the scope and compares rows, conflicts, reasons and counts with `nums/kinds.ck`, as
  the seed's fixpoint compares what it makes with what is stored. A node change that moves a kind, adds or removes a
  conflict, or moves a field from one reason to another fails until `make kinds` stores the new answer, and the stored
  answer is read in the diff.
- `ground/checks/packages.mk` runs it on the tree, and `nums/blueprint-check.ck` beside it. In a copy with a scope of
  four packages it plants one fault at a time and requires each refused with `differs`: a wrong row, a row with no
  proof, a dropped row, a dropped reason, a changed reason, a changed count, a node whose body changes the kind of a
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

What is not claimed: a kind per place inside a function (after `(r.eq (r.call blueprint x) B)`, `(r.call leaf x)` or
`(r.eq x no)` a parameter is a `B`, a composite or the rest of its union in that branch, and the solver and the writer
carry a kind per function, not per place); a run of each package with and without the rows, compared byte for byte.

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
| `node`, an interface, `b.any`, a function type | not tested |

`node` is not tested because the packages declare it for any Form value, a leaf included: `nums.expand-templates`,
`bml.integer` and every tree walker take a `node` and begin with `(r.call leaf ..)`. Tested as a composite it faults
at the start of every run. Until the declarations say which they mean, a declared `node` is paid by the callers or owed.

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

Its cost, measured on the render of `nums/write.ck` in TypeScript through the framebuffer (`CK_FB`, `fb show`):
495.3 million steps before and 581.7 million with every parameter tested (17% more; 518.4 million, 4.7% more, when
the paid ones were entered without a test); by `/usr/bin/time -l`, 164 thousand million instructions before and 215
after (31% more). The instructions rise more than the steps, and where they go is not found: it is not the fault's
payload and not the test of `write.find-byte`'s union, both tried. A cold start leaves about 102,500 nodes where it
left 100,500, most of them the recipes of the check itself. The full run took 110 to 167 s of its 213 s with the
check on.

## Checked where a function answers

The same wrap holds the declared result (`nums.result-check`). A result whose kind has a test is tested with that
test, and another kind faults with `(list e.result-kind OWNER KIND value)`. Two things keep it true to what ran before:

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
`(list r.type)` and answers a package, which is not a list: `(b.union list node)`. `bml.leaves` was declared a union of
four leaf kinds and answers a leaf of any blueprint (`[bml.identifier ..]`): `b.any`, open, with its reason.
`ed25519.fault-result` was declared an entry and also answers a `(fault (quote ..))` node: `(b.union root node)`.
`x64.assemble` answers `(code amd64-sysv)` bytes, which the row for `code` now takes. The render of `nums/write.ck` in
TypeScript takes 200.2 million steps with it and 195.0 without (2.7% more), by `CK_FB` and `fb show`; the instructions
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
| declared | `b.any` because the author declared it so; a row of `nums/reasons.ck` says what was meant |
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
ones): 8,403 fields in the 81 files; 4,900 proved, 1,250 checked, 10 open by design, none declared, 1,965 unproved, 277
owed, 1 unread. Before a declared result was held where a function answers they were 4,353, 1,224, 9, 2,512 and 304;
before a declared kind was checked at the entry, 2,241 proved, 1,115 checked, 2,740 unproved and 2,252 owed. The owed
are 144 by a maker, 89 by a caller that does not prove what it passes, 32 by a file outside the scope and 12 as a
value: a `node`, an interface or the parts of a list, which have no test. The unproved are 368 by a result that is not
proved, 312 by a caller, 256 by an operation that answers any node, 284 by a member declared `b.any`, 130 by the parts
of a list, 66 by a local, 103 outside, 99 as a method, 75 by a parameter, 73 computed, 68 by a maker, 48 a union of
forms, 67 as a value, 12 a shape nothing declares, 3 uncalled, 1 made of a
computed shape. The largest are `nums/write.ck` (1,244 fields: 743 proved, 17 checked, 405 unproved, 79 owed; it stood
at 457, 16, 415 and 355) and `nums/compile.ck` (1,081: 589, 49, 2 open, 425, 16; from 334, 44, 439, 264).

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

- **What a function answers.** 368 fields are unproved through a result, where there were 716. What is left is
  declared `b.any`: generic by design (`bmf.each` answers a part of what it is given, `part.checked` the value it was
  given), and the solver has no kind that depends on an argument; six have their reason written (`nums/reasons.ck`).
  `share.ask`, `bmf.each`, `part.checked` and `jit.kept` stand behind 119 of them.
- **`node` means two things, and a leaf has no kind.** The solver's `node` is a composite; the packages' is any Form
  value. Neither the entry nor the answer can test it, so 277 fields stay owed, and every language writes it `Node`.
  The mended results show the three kinds that are missing: any leaf (`bml.leaves`), any composite
  (`write.package-of`), any value.
- **A surprise is kept nowhere.** A refused parameter or result is a fault that ends the run. It is not yet a signal
  the runtime keeps in the region (what, where, how often, the first instance) for a flow to handle by a row and for
  `fb show` to show while it runs; the witness (`nums/kind-observe.ck`) is a second mechanism for the same thing.
- **A kind per place.** After a test of a blueprint, of `leaf` or against `no`, a value is narrower in that branch. The
  one conflict of kinds left is such a place, and so are the functions that validate what they are given.
- **The cost of the entry check**: 17% more steps and 31% more instructions on the writer's render. A parameter every
  caller pays (1,090) needs no test, and where the instructions go beyond the steps is not found.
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
