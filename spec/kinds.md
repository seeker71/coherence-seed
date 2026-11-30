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

Not proof: a declared parameter kind (a caller may pass anything), a declared result or local kind, the `b.member`
kinds of an object (any package may build the object), and the parts of a catalogue shape (`r.type`, `b.method`,
the `r.*` operations: an expression part is a node, or a number, a text or an entry, and a language's runtime
reads every part as a `Node`). Where the proof stops the kind is `b.any`.

`r.if` without an arm answers nothing when its condition fails, as `nums/search.ck` lowers it, which is how the
packages run. `nums/run.ck` lowers it to `yes`; a row about a function that ends in an `r.if` holds under the first.

## The inference

`nums/kind-infer.ck` is Form. It reads the packages of the scope that `nums/kinds.ck` names and runs to a fixpoint:

1. every function, and every method of an object, is declared in a table by its key (a name, or
   `(b.method owner name)`) with its signature, locals, body and the local declarations in the body;
2. a parameter takes the kind of its uses that fault;
3. a result starts at `b.void` and becomes the join of the kind of every `r.return` value of the function; a local
   becomes the join of the kind of every value it is bound to;
4. a round computes every result and local from the round before and stops when none moved. Kinds only rise, so
   it stops; a recursive function whose only returns are recursive stays `b.void` and gets no row.

A slot gets a row only where the proved kind is tighter than the declared one: a `b.any` that is proved to be
something, or a `list` that is proved to be a `(list K)` of a known `K`. The row is `(write.row KEY KIND)`, the shape
of every row beside the nodes: `KEY` is the function name for its result, `(b.parameter F i)` for a parameter,
`(b.local F j)` for a local, with `F` the function name or `(b.method owner name)`. A method that an interface of its
object declares gets no result or parameter row: its signature is the interface's. `nums/kinds.ck` is
`(list scope rows conflicts owed)`; the scope is the list of packages the solver reads together.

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
write one. No conflict is left in the twelve.

A declared kind the nodes cannot prove, or contradict, is a debt: the caller owes it. Every declared parameter kind is
one, and `nums/kinds.ck` stores them as its fourth part, `(list "owed" F i declared)`, so a new debt and a paid one are
read in the diff and the check fails until `make kinds` stores them. The language lenses pay a debt with a cast where
the static kind is `b.any`. The check also prints how many declared results and locals the nodes do not prove.

## How a language reads it

`nums/write-text.ck` applies the rows to each package it reads, before the writer sees it: a slot with a row is
written with the row's kind. Nothing in a lens changes, and the nodes the engine runs are not touched: the rows
are beside them, as the names are. A declared kind that is not tighter than its row is never replaced.

## How it is held true

A row is true when every run that answers has that kind. The rules above are the proof for each row; the check
holds the proof against change:

- `nums/kind-check.ck` re-infers the scope and compares rows and conflicts with `nums/kinds.ck`, as the seed's
  fixpoint compares what it makes with what is stored. A node change that moves a kind, or adds or removes a
  conflict, fails until `make kinds` stores the new answer, and the stored answer is read in the diff.
- `ground/checks/packages.mk` runs it, and plants one fault at a time and requires each refused with `differs`, not
  with a fault: a wrong row, a row with no proof, a dropped row, a node whose body changes the kind of a result, a
  node whose declaration conflicts with what it answers.
- The packages are written in five languages and the Java is compiled; its error budget is lowered as rows
  and declarations are fixed, and never raised.

What is not claimed, and what the next step needs: a kind per place inside a function (after
`(r.eq (r.call blueprint x) B)` or `(r.call leaf x)` a parameter is a `B` or a composite in that branch: most of
the remaining `any` is a part that is tested and then read, and the writer carries a kind per function, not per
place); the kinds of the parts of the catalogue shapes (the runtime says every part is a `Node` first); a parameter by
the kinds of its callers (the packages are open; a named closed world would give it); a run of each package with and
without the rows, compared byte for byte.

## What stays open

In the order of cost, for the next builder (the measures were taken on the stored nodes; the packages check holds
the rest):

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
- The closed-world pass: widen the scope to the 55 packages and pay the owed parameter kinds from the callers
  (1,042 are owed; 46 names are used outside the packages; a name used as a value stays open).
- Typed records per shape, and a kind per place (after a test of the blueprint, a parameter is that shape in the
  branch): worth the change in the writer only where a count of `any` and of Java errors says so.
- A typed run against an untyped one, byte for byte.

Tools, each a program in Form that the Makefile runs: `make mint NAMES="a.b c.d"` gives the names the lexicon
lacks their numbers and takes away only the second row of a word written twice (`lens/mint.ck`);
`printf '%s\n%s\n%s' FILE OLD NEW | make replace` changes one text of a package through its words view, and with a
fourth line `(r.type NAME` the first OLD after it, which retypes one function (`lens/replace.ck`); `make kinds`
stores the rows; `make held-back-packages` runs the packages check alone; `lens/unnamed.ck` lists the entries of
the files named on its input that the lexicon has no word for.

## The next piece: a blueprint of blueprints, and a reason for every `any`

Today a blueprint (`b.nominal`, `b.member`, `b.method`, `b.template`, `b.hole`, a record shape) is a composite that
lists ids by convention. Nothing in the nodes says what a blueprint is made of: its name, its parts and the kind of
each part, its members and methods, whether it is a union, its arity. That is why the solver infers part kinds, why
61 of 373 part names seem to disagree across shapes, and why every lens guesses.

**The meta blueprint** is a blueprint whose instances are blueprints. It is declared once. Every blueprint is an
instance of it, with each part's kind written in the blueprint. Then a check reads any composite against its
blueprint at the make, the solver reads the declared part kinds where it now infers them, the lenses read types from
the blueprints, and the runtimes write their typed records from them. A first step: the meta blueprint; then the
blueprints of the shapes the packages use (`r.function`, `r.block`, `r.call`, `r.make`, `r.member`, `r.literal`,
`r.parameter`, `r.local`, `b.nominal`, `b.instance`, `b.function`) as its instances; then the check.

What was measured about it, on the stored nodes (524 files, 100,751 distinct composites, 12,530 shape-and-place pairs,
1.5 seconds): 4,402 pairs are `node`, 3,662 `list`, 3,476 `b.any`, 295 `int`, 275 `root`, 52 `text`, 32 yes-or-no. The
sharp pairs are few (46 of the kinds the solver proves are rows); the shapes the packages read are `b.any` in the
nodes themselves because fixtures in `ground/` write one blueprint in two forms (a number in one and a text in
another: the resolved and the named `r.parameter`; an entry and a composite key). The meta blueprint is where such a
shape is declared a union of its forms.

**`nums/search.ck` shows what the lack costs.** It is the translation of a package's `r.*` tree into walker recipes
(`nums.search-expression`, `search-slot`, `search-plan`, `value-builder`, `load-search`), and rendered through
`write-text` it faults, because it is not a package. Its 216 lines hold 27 reads of a part by bare number
(`(child tree 0 r.call)`, `(child fn 1 r.function)`, `(child $0 1 nums.search-step)`), 18 tests of a blueprint, and
these shapes the meta blueprint has to describe:

1. The kinds of tree node are a ladder, not rows: `nums.search-expression` is one `if` over `(blueprint tree)`
   against `b.instance`, `r.literal`, `r.parameter`, `r.local`, `r.call`, `r.make` and `r.member`, with the table of
   operations (`nums.search-ops`) as the fall-through. The translation of each `r.*` kind belongs in one rows table
   keyed by its blueprint, taken by ordered choice, so a new kind is a row and the blueprint says what each kind is.
2. Parts are read by number and the kind is written again by hand. Each is a named part of its blueprint (`r.call`'s
   target and arguments, `r.function`'s signature, locals and body), read by name; these are the reads the bare-read
   budget counts.
3. Type tests are written in the code (`((blueprint index) = int)`, `((blueprint sig) = b.function)`,
   `((blueprint locals) = list)`, `(0 < (count sig))`). The meta blueprint's check does each once, at the make.
4. Boolean logic is nested `if`, up to four deep (`(if (if (leaf target) yes ((blueprint target) = b.nominal)) ...)`
   is an `or`). An `either` and `both`, or a predicate row such as "is a callable target", reads once and shows the
   solver something it can see.
5. Faults lose their context: `(fault e.kind)` and `(fault (tuple e.kind body))` name no function, and
   `e.no-method` names the operation only. A fault carries the owner and the part.
6. Slots go through a byte pack: `nums.search-place` builds `(pack nat (all (nums.natural-bytes i)))` and recurses by
   hand over the digits. The place of a parameter or a local is a typed value of its blueprint.
7. A step is a lazy `up` with a positional `$0` (`nums.search-step`).

**A reason for every `any`.** An `any` is one of four things, written beside it as a row:

- open by design: the part takes anything (a generic container, the catalogue's hole, a deliberate pass-through);
  the row says which;
- declared: the author declared it, and the row says what was meant;
- unproved: the solver could not prove a kind, and the row names what blocked it (a call from outside the packages,
  a part tested and then read, a union of forms, a name no package defines);
- owed: a declared kind its callers have not yet paid.

The check lists an `any` with no reason as a finding, and each language lens prints the reason as a comment beside
the `any` or `Object` it writes, so a reader of the output sees why. A new unexplained `any` fails; an explained one
is a counted, shown fact. Not built yet. The first coarse table, from `nums/kinds.ck` and the TypeScript budget: 1,042
declared parameter kinds are owed by their callers (the owed reason), 1,523 declared kinds are not proved by the
nodes (declared or unproved, not yet told apart), and the twelve packages write 1,002 `any` in TypeScript. The
unproved ones are the work; the open-by-design ones are the meta blueprint's to declare.

**The order after that:** every component package (the 55 the closed-world scan counts, in `nums/`, `bmf/` and
`lens/`), every field in each (parameters, locals, results, record and object members, template parameters, class
parts) has a stated kind, proved, declared in a blueprint and checked at the make, or an `any` with its reason. The
reason table by package is the measure: unproved and owed fall to zero, open by design stays explained. Packages are
taken from the highest `any` count down, each landing when its checks pass and the independent runs agree, and each
reported with its fields by reason before and after.
