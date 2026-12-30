# Kinds

What a part of a program is: a number, a text, a node of a blueprint, a list of something, yes or no. The packages
declare some of it in their signatures (`(b.function result parameters..)`, a list of local kinds, the `b.member`
kinds of an object); the rest is `b.any`, and every language lens writes `b.any` as its widest type (`Object`,
`unknown`, `any`). This page is how the nodes come to say more, and how what they say is held true.

The Java, TypeScript, Go and Rust writers include the solver’s reasons for broad types in the
documentation beside the declaration. The field name and status identify which result, member,
local or parameter the reason belongs to.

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
is the one both fit: the same kind, `list` for two lists of different parts, `node` for two kinds of the catalogue, the union of the two (flattened, in the order met, a member that fits another left out, though a declared object beside `node` stays named, since a language writes the two apart) for two other kinds a test can tell apart (`kinds.entry-checkable?`: not `b.any`, `b.anything`, `b.void` or an interface), `b.any` otherwise; a union fits a kind when each of its members does. A list is not a
node and a number is not a node. A declared `node` is this `node`, and it is tested where a function is entered and
where it answers; a value of a `b.anything` slot keeps that kind in the solver, so a local bound to it is *declared* too; no language is given it as a row. An interface and a kind that
fits it join to the interface. A union with a name fits what each of its kinds fits.

## What proves a kind

A kind is stored only where the nodes prove it, from these and nothing else:

- **Literals.** A number, a text, `yes`, `no`, an entry, a list of literals, a composite.
- **Operations.** `count`, `byte`, `handle` answer a number; `leaf`, `eq`, `lt`, `ult` yes or no; the kind of `join` follows its literal
  blueprint. `pack` proves a known scalar shape and otherwise a leaf. File reads yield bytes and
  stores a boolean. A computed mode keeps both possibilities. The `r.*` operations answer as the packages run them: arithmetic on two
  numbers is a number, a comparison is yes or no, `r.make` of a declared object is that object, `r.make` of another
  blueprint a node, `r.all` of kind `K` is `(list K)`, a part of a list of kind `(list K)` is `K`.
- **What a function answers.** The kind of a call to a function of the scope is the join of the kind of every
  `r.return` value of that function, as the solver has it, and not the declared result. A local is the join of
  everything it is bound to. A function whose every end is a fault is proved to answer nothing.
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
4. each round reads the preceding round's results, locals, caller parameters and bindings. The first
   change publishes every slot, including bindings whose absence had a different meaning from their
   initial kind. Only this first publication schedules a second full pass. Later changes wake the
   declaration itself and the declarations that read it. Reads on a path that failed still count.
   The solver keeps the original declaration order and publishes only after the whole round has read.
   A withdrawn parameter or member guarantee wakes its owner and the declarations that read it,
   including reads made while checking callers. The solver checks affected uses in declaration
   order. A reader already visited is reconsidered on the next pass. A recursive function whose
   only returns are recursive stays `b.void` and gets no row.

Within a round, each declaration has one immutable `kinds.approximation` with its result,
local kinds, caller contributions and binding kinds. Publication replaces that node in one
write. Re-registering a body clears the previous answer and parameter assumptions. Filtered
steps belong to the complete walk that produced them, so an edited body cannot inherit the
previous return or binding steps. `ground/kind-projections.ck` replaces a recursive body with
a local integer, changes the local to text and restores each earlier body in one session.

A complete call-site scan replaces the previous index. The same applies to scanning packages
for functions passed as values and scanning files for external callers. Each traversal shares
its visited set only within that scan. This lets the same session see a caller again, remove
one or restore one. A body edit alone cannot tell the solver which callers still exist.
Supply the complete current scope when rebuilding these indexes.

A request for rounds or paid parameters ends after inference. Requests for field evidence and
reason totals also compute the field accounting. Writing or checking the table and reporting
conflicts still include the checks for stale reasons.

In `check` mode the solver checks every use and computes every declaration once more from the
settled table, ignoring the scheduling decisions. A remaining withdrawal or a missing answer
faults with the declaration. A different result includes both answers.

`make -s profile-kinds` runs inference from the stored tree and prints one Form row per round.
An `infer` row gives the trust pass, round within that pass, declarations in scope, declarations
visited, answers changed, elapsed nanoseconds through comparison and the first changed key
(`no` at convergence). A `trust` row gives the pass, number of withdrawn guarantees, elapsed
nanoseconds checking uses and the witnesses. Each witness names an argument or member, its
owner, its zero-based slot and the declaration whose use could not prove the guarantee.
The times exclude publication, reporting and the final verification sweep.

A slot gets a row only where the proved kind is tighter than the declared one: a `b.any` that is proved to be
something, or a `list` that is proved to be a `(list K)` of a known `K`. The row is `(write.row KEY KIND)`, the shape
of every row beside the nodes: `KEY` is the function name for its result, `(b.parameter F i)` for a parameter,
`(b.local F j)` for a local, with `F` the function name or `(b.method owner name)`. A method that an interface of its
object declares gets no result or parameter row: its signature is the interface's. A call of such a method through a
receiver whose kind is the interface answers the result the interface declares, and `b.anything` where that result is
one of its holes, since the solver keeps no arguments of an instance (`kinds.through`). `nums/kinds.ck` is
`(list scope rows conflicts reasons counts)`; the scope is the list of packages the solver reads together, and the
last two parts are "A reason for every field" below.

## Conflicts

A conflict is a use that contradicts a kind the nodes declare, found by the same run, and only against a kind the
nodes prove:

- `result F declared found`: a function declared to answer `declared` answers `found`;
- `local F j declared found`: a local declared one kind is bound to another;
- `used F i declared found`: a parameter declared `declared` is read as a part of `found`;
- `call F callee i declared found`: the call passes a part of kind `found` where `callee` declares `declared`;
- `make F B i declared found`: `r.make` builds `B` with a part of kind `found` where `B` declares `declared`;
- `kinds F callee i declared found`: a call of a function or method with kinds of its own passes a part of kind `found` where
  `declared` is wanted once the kinds of the call are filled in. The compiler's own check, `nums.judged-function`, tells it
  (`kinds.misfits-of`), so a condition over another class than the query's is named here. With `r.return` as the
  callee it is the function's own result: one that declares `Select<Count>` and gives a `Select<Plant>`.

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
  a program whose top is a `seq` and observes its last part. It wraps named functions through
  `outside` and methods at the receiver's dispatch key. The wrapper records argument and answer
  kinds and calls the original. The report restores both the bindings and the dispatch entries.
  A `reflect.trace` of the observed key exposes names, calls, answers, returned kinds and the sum of walker steps to each answer. Steps include the wrapper and nested calls, so a generator’s second answer includes the path to the first.
  Give the program, how many declarations to skip and the packages to watch.

  ```bash
  printf 'nums/write-text.ck\n127\nnums/write.ck\n' | ./ck text nums/kind-observing.ck > flow.ck
  printf 'nums/arm.ck\nnums/lang-typescript.ck\n' | CK_MEMORY_BYTES=2147483648 ./ck text flow.ck
  ```

  Each `called F n` line counts the calls exactly; under it, for each parameter and the answer, stand `holds`,
  `breaks` or `any`, the status `nums/kinds.ck` stores for the slot, the declared kind and the kinds given (a list by
  the join of its parts). A `breaks` falsifies a declaration; a `breaks proved` would falsify the solver; an `owed`
  that `holds` is what the callers of that run paid. It watches as many functions at once as bindings
  can stand from outside, the room left in the area `outside` (`kinds.outside-room`). A method call is seen when it goes through that receiver’s dispatch entry. Observed over the render of `nums/part.ck` in Java
  and of `nums/arm.ck` in TypeScript, watching the writer's functions 127 to 253, it named five declarations real
  callers broke; they are mended ("Checked where a function is entered"). It observes a run and proves nothing about
  another.

**What a test shows.** A part that may be missing, `(b.union K table.null)`, is read as a `K` where the program has
shown that it is there. A fact is kept of a parameter, of a local, and of a member or a part at a written place in one of
them. These give facts:

- a comparison with the missing value, with a written number or text, or with `yes` or `no`; a comparison of
  `(blueprint x)` with a written blueprint; and a part that is itself yes or no, asked as the condition;
- `r.not` turns the arms round. Both sides hold where an `r.and` holds, and both fail where an `r.or` fails. Where an
  `r.or` holds, or an `r.and` fails, a part is of the kind either side leaves it;
- both arms of an `r.if-else`, the arm of an `r.if`, and the options after one of a committed choice whose test did not hold.
  A test that itself can fail shows nothing to the options after it: they are also reached when it gave no answer;
- a local bound to a part shares its facts, and a local bound to a test, or to a call of a function that answers one,
  gives what the test gives;
- after a statement whose one arm returns, faults or fails, the other arm holds. After a call of a function that faults
  unless its test holds, the test holds. After an `r.while` its condition fails.

A fact ends where its local is bound again, also inside a condition or an operand that is reached before, and a loop that
binds a local ends what was known of it before the body.
A failed comparison with one number or text leaves the other values of that kind. A part whose blueprint is a shape
that no package declares is an entry or a node, and is said to be no more than that. A call of a function that declares
no more than `b.any` or a `list` is also read with the kinds and the written blueprints of its own arguments, so a
reader that takes a blueprint and answers the parts of that blueprint says so at the call.

`ground/kind-projections.ck` holds the cases: a missing value tested in each of these ways has no conflict, and one used
untested, in the wrong arm, or tested and then written over is named as a conflict each time. It also checks results that
depend on the argument.
`ground/independent-operators.ck` compares a typed call and the same body with unrestricted kinds.

## Checked where a function is entered

`nums/search.ck` is where a package becomes recipes (`nums.install-types`), and there every function and every method
is wrapped (`nums.entry-guard`): before its body, each parameter whose declared kind has a test is tested, and a value
of another kind faults with `(list e.parameter-kind OWNER i KIND value)`, the owner a function's name or
`(list class method)`. The loader selects a check by the blueprint of the declared shape under
`(nums.entry-test blueprint)`. The solver uses the same rule (`kinds.entry-checkable?`), so what one tests is what the other takes for a fact:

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
| `b.anything`, an interface without a nontrivial `blueprint.test`, `b.any`, a function type | not tested |

The loader builds the two fixed choices for a union and a memberless object
directly from their tests. An interface test already uses argument zero.
At that position the loader keeps the test body. At other positions it
substitutes the argument outside quotations. It checks that the saved
substitution was issued for that body and position. A test that always
rejects produces the expression `(quote no)`. A bare `no` here means
the loader has no check to apply.

The loader reads the current declaration and refusal policy at each
installation. During bootstrap it lowers interface tests directly.
Once `nums/revisions.ck` has registered the lowering rules, interface
tests and ordinary bodies use the same plan compiler in `nums/search.ck`.
A test plan belongs to the function that implements `blueprint.test`.
Its history includes the lowering inputs and a recipe that reads those
cells together. NUMS checks the exact history against its approval
before running that recipe. A changed input calls for a fresh check.

The comparison in `ground/nums-incremental-measure.ck` checks placement
against direct substitution, reinstalls a function across interface
changes and rollback, and exercises refusal of altered plans and rules.

A `node` is a composite. A reader that takes any value declares `b.anything`.
The BML integer reader takes the packed token from `bmf.span` as a leaf, as do
its byte readers. The TypeScript writer represents `b.leaf` as
`Node | string | number | boolean | Entry` so a computed packing blueprint can return
a native value. A kind without a declaration or a language row defaults to the
lens's node type (`write.type`).

During one call to `nums.declare-types`, the first replacement that
requires proof retirement resets the shared proofs. Each affected type
still clears its own entries. This reuse holds because no declaration in
the loop creates a proof. Installation, which can create proofs, follows
the declaration pass. The next call starts with no assumption about what
is still valid, including during rollback.

### What a generic check depends on

`nums.fits-now` keeps an ordinary kind decision with the declarations
it read, including missing names. A checked lookup compares the declaration cells
with their recorded values before reuse. As in `nums.declared`, an absent
cell reads as `no`. This covers indirect interfaces and
declarations visible only inside a temporary scope. Member references
also check the current declaration of their owner.

A union can inspect the contents of a value. NUMS keeps the expanded
alternatives and tests each incoming value against them. For example,
after accepting a list of integers it still checks every element of the
next list. Callable values bypass the cache.

The cell `(nums.proofs (nums.fits-now wanted description))` holds the
alternatives, the ordinary decision and the declaration reads.
`nums.told-by-value` gives the description. The alternatives take
precedence when present. Reading the cell alone cannot establish that
its declarations still apply. The comparison in
`ground/nums-incremental-measure.ck` exercises changes and rollback
against fresh checks and calls a compiled entry with both kinds of list.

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

A region is asked (`region/ask.ck`) only while its process runs, so after a run the cells are read by the run's own
last step.

When an interface tests exactly whether its argument has the named blueprint, the compiler
can emit that same comparison directly. It matches the full predicate declaration and checks
the current equality operation and the approved call and literal lowerings. A different rule,
a request to record dependencies or the checked plan cache keeps its ordinary compilation
path. The comparison in `ground/nums-compiled-agrees.ck` runs both ways and changes the rules.

When several parameters need checks, the successful path moves directly to the next test.
A refusal that returns resumes at the following test, so each mismatch is reported once in
parameter order. Both paths finish before the one copy of the body. This keeps a code writer
such as the pack in `x64.assemble` on a single path when the seed inspects the recipe.
`ground/nums-compiled-agrees.ck` compares the chain with separate checks, including a
returning fault handler and the order of the recorded surprises.

Every such parameter is tested, also those that every caller in the closed world already pays
(`nums/kind-check.ck` lists them when its input is a line `paid` and a line that names a stored list of the node files). Entering those without their test was built and taken
out again: the table of them, read by `nums/search.ck` at its start, made the start depend on the directory it runs
in and on a file `make kinds` writes with that same start, and a cold start of the image no longer replied as one
entered from it.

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

The entry guard checks the declared result in the returning recipe. It binds each answer once,
tests its kind and, on a mismatch, reports `(list e.result-kind OWNER no KIND value)`.
The compiler can lower both the successful path and the refusal without entering a second
recipe. When collecting surprises, the handler records the mismatch and the caller receives
the original value.

- **Nothing passes with its reason.** A failed kind test on a truthy answer goes directly
  to the handler. For a false or absent answer, `(count (all value))` distinguishes a present
  `no` from nothing. A missing answer keeps its reason.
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

Ask `make ask Q='saved("reasons-by-package")'` for the current distribution.
The package check compares the stored proof with a fresh inference over all callers.

## What a generic call returns for these arguments

For a function with a generic result, the solver can sometimes prove a more precise result at a particular call. It examines the current function body after registering the packages. A subscript of a formal at a literal index, or over that formal’s full range, yields its known list element kind on a successful call. A guard can establish that a value is a composite with the blueprint supplied in another formal. When every supported success path returns that value and the caller supplied a literal declared object, the result has that nominal kind. The proof leaves nested member validity to the member checks.

The solver verifies the formal and local slots, argument count and argument kinds. An unrecognized body, an unsupported control path or a dynamic blueprint leaves the ordinary result inference in place. Replacing a function under the same name recalculates its projection. A call can still fault or yield no value. [Runtime comparison and changed-body controls](../ground/kind-projections.ck)

A call that names its kinds, `(r.call (b.instance table.rows-in (list postgres.index)) …)`, has the declared answer of the
template with those kinds filled in, since the runtime looks at what such a call answers ([`nums.md`](nums.md)). Where one of
the kinds is itself a hole of the caller, nothing is concluded.

## What the makes show

Run `make kinds`, then `make ask Q='file("nums/kinds.ck") .2 *'` to read the current conflicts.
A `shape` row names a maker whose part count differs from its declaration. The solver
withholds trust in those members. Other rows show the kind expected and the kind inferred.
The generated answer can be restored by `make kinds` from a cache keyed by the executable
and the stored nodes. The package check compares it with a fresh inference.

## Tools

Open: `make ask Q='saved("open-parts") [.0 = "kinds"]'`.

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
