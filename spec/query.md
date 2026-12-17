# Asking the nodes

A question about the system is a query over its nodes: the stored files, and the region of a run that
is going or was kept. A derived table is asked for, not stored. The engine is the component package
[`nums/query.ck`](../nums/query.ck), written in Form; `nums/ask.ck` asks, `nums/save.ck` keeps a query
under a name, and the kept ones are rows of `nums/queries.ck`.

```sh
make ask Q='lines open ** :child | count'                   # over every stored node file under the tree
make ask Q='saved("bare-reads")'                            # a query kept under a name
git ls-files | make ask Q='saved("inventory")' IN=/dev/stdin    # `lines` are the lines of IN
make ask Q='region("/ck.name") saved("heaviest") | take(8)'    # a region, going or kept, by its name
printf '%s\n' 'file("lens/rows.ck") ** :hole | count' | ./ck text nums/ask.ck    # without make
make save NAME=holes Q='lines open ** :hole | count'        # keeps it by its name, for saved() to ask
```

## What a query is

A query is a node. Each step is an instance of a class of the package (`q.then`, `q.is`, `q.count`), and
running a step on a subject is a search: it answers nothing, one node or many, one at a time, as the
walker's own choice and fail give them. So a query is lazy: `take(3)` stops its source after three.
The interface `q.step` says so: `q.run` takes a subject of any value and answers any value
(`b.anything`, [`spec/kinds.md`](kinds.md)), a leaf, a number or a node, and every step declares the same.
Nodes are read in place by `child`, `blueprint` and `count`; nothing is copied or printed on the way.
The text below is a shorter way to write the same node: `make ask Q='node("** :child | count")'` shows
`(q.count (q.then (q.deep) (q.is child)))`, and a kept query is shown through the lens like any node
(`./ck text lens/to-words.ck lens/all.ck < nums/queries.ck`).

## The text form

Tokens stand apart: a space between steps and around `=`, `<` and the other signs.

| Written | Answers |
| --- | --- |
| `.` | the subject |
| `.name` | the part of that name: the lexicon's names for the blueprint, then the members its package declares (`nums/blueprints.ck` for the shapes packages are made of). A member declared variadic answers each of the rest. On a row of a region, the field. |
| `.2` | the part at that place, from 0 |
| `*` `**` `***` | each part; the subject and everything under it, in order, once for each place it stands; the same with blueprints entered too |
| `until(q)` | as `**`, but a node on which q answers is neither answered nor entered |
| `^` `#` `last` | the blueprint, an entry or, as for a package, a node; how many parts, or bytes of a leaf; the last part |
| `:word` | the subject, when its blueprint is that entry |
| `[q]` `[! q]` | the subject, when q answers something other than no; when it does not |
| `[a = b]` | also `!=` `<` `<=` `>` `>=`, between numbers, texts and entries by their words; `~` matches a text or an entry's word against a pattern in which `*` is any run of bytes |
| `{a, b}` | a list of what a and b answer, once for each pair of answers |
| `(a, b)` | what a answers, then what b answers |
| `"text"` `12` `'word` `word` | the text, the number, the entry. A bare word that is a step of the language is the step, so the entry `count` is written `'count`. |
| `word` `names` `declared` | the lexicon's word for an entry; the names beside a recipe (after `learn`); the shape a package declares for an entry |
| `parts` `methods` `up` | reflect ([`spec/reflect.md`](reflect.md)): the parts and the methods of a blueprint, an entry or a declared shape, each part a row with `.place` `.name` `.kind` `.many`; the blueprint of the subject, that one's, up to the root |
| `parameters` `result` `arity` | reflect, of any recipe: a declared function, a method, an operation of the bootstrap, a plain or closed recipe |
| `traits` `folded` | facts about the head of a node, or the answer of closed integer arithmetic |
| `hints` `power-shift` | a candidate for commuting a literal with a slot read, or the exponent of a positive integer power of two |
| `pattern` `family` | structural keys for grouping, preserving operators or grouping related operators |
| `skeleton` | compare bodies across helper names, or objects by named fields |
| `outliers` | positions where all but one subject agree, for groups of three or more |
| `complexity` | count composite nodes, depth, branches, calls and search forms |
| `differences` `generalize` | differing positions across a list of subjects, or a checked template with its arguments and differences |
| `made('kind)` `written('emit.words)` | emit: the subject, a list of parts, made an instance of that blueprint, refused if its parts do not fit; the subject written in a form (`emit.records`, `emit.print`, `emit.words`) |
| `file("p")` `open` `learn` `raw` | the node a file stores; the same for a subject that is a path, `learn` with the names beside it; the file's bytes |
| `lines` `words` | each line given to the query, which `make ask` fills with every stored node file under the tree; each row of the lexicon |
| `saved("bare-reads")` `node("text")` | the kept query of that name, asked; the node a text is |
| `by-id("hex")` | the node whose content id the 64 hex digits are, when the region holds it and its id has been made; nothing otherwise. A step that is given a node's id starts from that node without reading or printing it again |
| `region("/ck.name")` | the head of a published region, which the rest of the query then reads; without it, the region is the query's own run |
| `area("bindings")` | each record of that area as a row, its fields named by `region/layout.ck`: a handle answers the node, a number the number. `area("lanes")` is the substrate's. |
| `record("activations")` | the record of that area at the place the subject, a number, says |
| `machine` `member` `cell(key)` | the walker's registers as a row; the process's member record as a row; what the cell of that leaf holds |

After a `\|` a stage takes everything before it; a path may follow it directly. `count(q)` is `q \| count`.

| Stage | Answers |
| --- | --- |
| `count` `sum` | how many; their sum |
| `distinct` `repeated` | each once; each that came before |
| `tally(key)` `group(key)` | for each key in the order first seen, the key and how many, or the key and a list of them |
| `sort(key)` `rsort(key)` | in rising or falling order of the key, keeping the order of equals |
| `take(n)` | the first n, and no more is asked of the source |
| `join(other, mine, theirs)` | a pair for each answer and each answer of other whose key is the same |
| `cross(other)` `except(other)` | a pair with each answer of other; the answers that other does not give |

A step of the text form is a class of the package and its members say what it takes, so the table above
is itself asked: `make ask Q='file("nums/query.ck") .declarations [.shape :b.object * :b.interface] .name'`.
Text that cannot be read is a fault that says what and where: `unknown-word`, `trailing`, `unclosed`,
`unexpected`, `number`, `part-count` and `part-kind` for a step given parts its class does not take (the
step is made by `emit.instance`, against its blueprint), `literal` where a step takes a
value and was given a query.

## From a family to the exact differences

The same node can answer questions at several levels. Its identity keeps every detail.
[`nums/patterns.ck`](../nums/patterns.ck) computes coarser views on request. A key is a way
to find candidates. The comparison uses the originals.

```sh
make ask Q="'r.plus traits"
make ask Q="{{2, 3} made('r.multiply), 10} made('r.plus) folded"
make ask Q='file("nums/write.ck") saved("recipe-families") [* .shape arity > 0] differences'
make ask Q='file("nums/query.ck") saved("blueprint-families") generalize .template | take(1)'
```

`traits` follows the declared search lowering from `r.plus` to `add`. The family rows give
`pat.arithmetic`, `pat.binary` and `pat.commutative`. The declared result gives
`(pat.gives int)` and the operation row gives `op.reads`. A number gives `(pat.constant int)`.
The effect belongs to the operation itself. An operand may still write, fail or yield many
answers. Commutativity here concerns scalar values. Both keys keep operand order.

`folded` answers 16 for the second query. It accepts integer literals and binary arithmetic
with a direct primitive in the rule table, using that primitive's own overflow and division
behavior. An unknown call, a nonconstant operand or an operation without an answer gives
no fold. The declared search result does not predict the layout of mixed typed operands
in `run.math`. That runtime can choose a layout by operand order.

### From a structural match to a JIT hint

```sh
make ask Q="{48, {0} made('r.parameter)} made('r.plus) hints"
make ask Q='saved("jit-hints") | take(5)'
make ask Q="saved(\"jit-hints\") [.2 .operator = 'r.multiply] {.0, .1, .2 .value power-shift}"
```

The first query answers `(pat.commute r.plus (r.parameter 0) 48)`. Its parts are
`.operator`, `.operand` and `.value`. The matcher in [nums/instructions.ck](../nums/instructions.ck)
requires a binary recipe with an integer literal on the left and a parameter or local
read on the right. It follows the direct lowering and checks the same scalar law as
`traits`. Only commutative arithmetic and bitwise operations qualify. An expression
that calls a helper or updates a local in place fails the shape test.

The saved query walks function and method bodies outside `r.literal`. Each row gives
the file, enclosing declaration and hint. The last query asks which multipliers are
powers of two and gives their shift counts. For example, the scale 8 in `sysv.offset`
gives 3. A candidate says nothing about whether the enclosing function compiles.

The [AArch64 JIT](nums.md) runs the same matcher on the original operator node.
It resolves the slot in the current routine, requires a whole number and tries the
target's immediate template. An unsupported template or value leaves the original
operand order available. No query text is evaluated while compiling.

### Find calls that still need native work

For Form, run `form/compiler-asked.ck` with a named framebuffer and ask it
which definitions lacked code. A definition is tested alone, so a call through
a recipe value may have more information in the unit chosen by a running program.

```sh
CK_FB=/ck.survey CK_MEMORY_BYTES=6442450944 ./ck text form/compiler-asked.ck
make ask Q='region("/ck.survey") saved("form-unsupported") | tally(.1)'
make ask Q='region("/ck.survey") saved("form-unsupported") | tally(.3)'
make ask Q='region("/ck.survey") saved("form-unsupported") [.1 = "control-op"] | take(5)'
```

The four fields give the requested entry, cause, operation encountered and
owning definition. Group by cause to find a shared operation, then by owner
to see where one repair could reach several callers. A compiler fault or missing answer carries its reason in
the third field. In any kept Form run, `saved("form-declines")` retains
compilation misses through retries and cache reads. `saved("declines")` shows
the current AArch64 misses. Rank compiler attempts by cause and operation
with `form-decline-histogram`. A requested family can include recipes that
the input never calls, and one recipe can be tried more than once.

```sh
make ask Q='region("/ck.name") saved("form-decline-histogram") | take(10)'
make ask Q='region("/ck.name") saved("form-declines") [.1 = "control-op"] {.0,.2,.3}'
```

Read the event log alongside the binding totals. `walked` can lose sight of
a binding after its layer closes. `form-fallbacks` keeps each event, including
direct native calls (entry zero) and recipe values (entry minus one). A direct
call can report a decline without a recipe to run again. The positive entries
show which named calls to follow even when `walked` reports no handoffs.

Rank recurring events with `form-fallback-histogram`. Each row gives the
entry, offset, argument descriptor (`told`), return kind and reason, followed
by the count. Only the step is left out of the key. Different direct calls
can share a key, so follow their steps in `form-fallbacks` to locate the work.

Keep a histogram per workload. A comparison in `ground/` can deliberately
exercise arithmetic limits or call a leaf with the wrong arguments. To rank
work on a real program, give that invocation its own `CK_FB` and ask the
same region for `walked-share`. Its third field counts uses answered by code
for bindings present at the end. An empty histogram alone says nothing
about how much code ran.

```sh
make ask Q='region("/ck.name") saved("walked-share")'
make ask Q='region("/ck.name") saved("form-fallback-histogram") | take(10)'
make ask Q='region("/ck.name") saved("form-fallbacks") | tally(.1)'
make ask Q='region("/ck.name") saved("form-fallbacks") [.1 > 0] | tally(.1)'
make ask Q='region("/ck.name") area("declines") {.step, .entry, .offset, .told, .kind, .reason} | take(10)'
make ask Q='region("/ck.name") saved("walked") [.4 > 0]'
```

The event log survives undo. The second query counts events with a nonzero
entry, including `-1` for a binding without a catalogue number. Explicit
native calls use entry zero. The last query shows the handoff counters of
bindings still present. A binding can leave scope with its counter, so the
log can show more declines than those counters explain. A comparison requested through
`hands` can run both paths on purpose. Its successful native answer contributes
to `ran` and leaves the decline log alone.

For a NUMS program run with `CK_FB=/ck.name`, ask the kept region for the phase,
the reason and the declaration with its actual arguments.

```sh
make ask Q='region("/ck.name") saved("jit-fallbacks") | tally(.phase)'
make ask Q='region("/ck.name") saved("jit-fallbacks") {.phase, .reason, .subject, .inputs} | take(3)'
```

The record also gives the host target and declaration epoch. The region keeps
each occurrence, including repeats of a cached compilation miss. An explicit
reference run leaves no such record. A compiled division by zero returns its
reason directly and also leaves this query empty. The comparison on both targets
checks the empty trace before deliberately calling code with the wrong arity
to check that the decline is visible.

### Comparing structures

`pattern` keeps constructors, nesting, arity, parameter and local positions, member reads
and call targets. It groups constants by kind, abstracts declaration and field names, and
uses `pat.type` for entries in type positions. For example, `(list int)` and `(list text)`
share a key. A dictionary retains its own constructor and key and value positions.
`family` also groups operators such as addition and subtraction. The saved queries group
declarations within one package by the key of their shape and return each nonsingleton
group. Use `lines open .declarations .shape :r.function | group(family)` across packages.

The third query finds `write.deeper` and `write.shallower`. Besides their names, the
change is `r.plus` versus `r.minus` in the expression that updates the indentation.
This is an intentional difference. To check a suspected missed edit, compare a list of
known siblings directly, even when an added guard has changed one sibling's key.

For comparisons across files, `saved("recipe-siblings")` groups functions with inputs by
`skeleton`. This key keeps the number of parameters and the body. It ignores the declared
parameter, result and local types and abstracts direct helper names. Primitive call targets,
operators and binding positions remain distinct. For objects, `saved("blueprint-siblings")`
uses the same key to retain field and method names. Each query returns groups of original
declarations. Keep the group together to ask for a template or a difference.

```sh
make ask Q='saved("recipe-siblings") outliers {.item .name, .path, .common, .value}'
make ask Q="saved(\"blueprint-siblings\") [* .name = 'r.parameter] generalize .template"
```

An outlier carries its original `.item` and zero-based `.place`. For instance,
`share.channel-turn` reads a value with `share.get` where the other selectors use
`share.address`. The callers need that distinction. A helper can change effects or
failure behavior. Check both helpers and their callers before sharing code.

`differences` answers a `pat.change` for each differing position. Its `.path` contains
zero-based child positions and `blueprint` for a change of head. Its `.values` follow
input order. A leaf, a change of arity or a nested template ends descent at that position.
`generalize` takes a list of at least two nodes and answers a `pat.match` with
`.template`, `.arguments` and `.changes`. Each distinct column of values gets one hole.

```sh
make ask Q='{ {1, 1, 3}, {2, 2, 3}, {4, 4, 3} } generalize .template'
# (b.template 1 (list (b.hole 0) (b.hole 0) 3))
```

The repeated hole records that both positions vary together. A shared free hole would
be captured and is refused. Before returning a match, Form applies the template to every
argument list with `nums.apply-template` and checks exact equality with the input group.
That proves reconstruction of the examples. Whether other substitutions make valid
programs still depends on the declarations and behavior being compared.
[`ground/patterns.ck`](../ground/patterns.ck) exercises these boundaries in `make check`.

### Reviewing large recipes

```sh
make ask Q='saved("recipe-complexity") | rsort(.2 .branches) | take(8)'
make ask Q='saved("method-complexity") | rsort(.3 .depth) | take(8)'
make ask Q='saved("bound-complexity") | rsort(.2 .size) | take(8)'
```

The first two queries cover package functions and object methods. Each row gives the
file, declaration name, method name when present, and measures. The third walks
`bind` nodes outside quotes with a direct `recipe` as their value. A bound recipe
includes its local recipes. To see those directly inside it, start at the body
and stop at the next recipe boundary.

```sh
make ask Q='file("translation/route.ck") until(:quote) :bind [.0 = route.run] .1 .0 until(:recipe) * :recipe complexity | rsort(.size) | take(5)'
```

`complexity` measures syntax. It visits the body of an `r.function`, counts each
composite once per occurrence and treats a quotation or literal as one node. A leaf
has depth zero. Branches count conditionals, short-circuit operators, loops, choices
and `need`. Calls count explicit `call` and `r.call` nodes. Direct uses of named Form
recipes have their own heads. Searches count collection, range, choice and
`r.commit` forms. A choice contributes to both branches and searches.
Large tables can have few decisions. A short loop can still do quadratic work.
Use these measures to choose what to inspect, then compare behavior with a reference.

## Worked queries

Each was run on this tree on 2026-11-30; a count moves with the tree, which is the point.

1. **Every read of a part by a bare number**, which `make check-bare` asks of this tree and of the tree it came from, in under a second each.
   `lines open until(:quote) :child [# = 2] [.1 :int] | count`, kept as `saved("bare-reads")`;
   `saved("bare-reads-by-file") | rsort(.1) | take(3)` answers `region/rest.ck 244`, `nums/kind-infer.ck 140`,
   `lens/lens.ck 135`.
2. **A word written twice in the lexicon**: `lines open .1 .0 .0 * .0 | repeated` over `lens/words.ck`
   answers nothing (`saved("words-twice")`).
3. **Entries a file uses that the lexicon has no word for**: `lines {., open *** :root [! word]} | distinct`
   (`saved("words-lacking")`); over the packages the writer shows, nothing.
4. **Every use of a word**: `lines {., count(open *** [. = 'r.while])} [.1 > 0] | rsort(.1)` answers
   `nums/compile.ck 3` first, in 3 s.
5. **The members of a package with their declared kinds, and those with none**:
   `"nums/query.ck" open .declarations {.name, .shape :b.object .parts :b.member} {.0, .1 .key, .1 .type}`
   answers `q.row q.kind text` first; `saved("members") [.2 = 'b.any] | count` answers 235 over the tree.
6. **The parameters declared any, by package**:
   `lines {., open .declarations .shape :r.function .signature .parameters} [.1 = 'b.any] | tally(.0) | rsort(.1)`
   answers `nums/write.ck 108`, `nums/compile.ck 99`.
7. **Every make whose part count differs from its blueprint** (`saved("makes-off-blueprint")`): the same
   makes that `nums/kinds.ck`, the solver's answer, holds as its `shape` findings (`r.type 1` twelve times, `stream.slot 1` four).
8. **The fields without a proof, by package and reason** (`saved("reasons-by-package")`): the reasons of
   `nums/kinds.ck` joined to the package that declares each owner. Its rows are, byte for byte, the
   columns open, unproved, owed and unread of the counts by package in the same answer.
9. **Which packages a package calls into**:
   `"nums/part.ck" open ** :r.call .target | distinct | join(lines {., open .declarations .name}, ., .1) {.0, .1 .0}`
   answers `nums.argument-places nums/classes.ck` first.
10. **The repository by kind of file** (`saved("inventory")`, over the tracked files): `nodes 582`,
    `undecided 67`, `page 36`, `makefile 26`, `bootstrap 2`. `saved("files-without-a-row")` and
    `saved("node-files-not-stored")` are what `make check` holds the tree to.
11. **The heaviest bindings of a run**:
    `region("/ck.name") area("bindings") [.steps > 0] {.entry, .steps, .made, .uses} | rsort(.1) | take(3)`
    answered, of a run that read every file through the lens, `lens.bare 9261579 35498 489372`: the rows
    `fb cost` shows, with the entry in its word. Without `region(..)` the query asks its own run.
12. **The recipe each frame stands in**: `region("/ck.name") area("frames") {.node, .env record("activations") .recipe}`.
13. **The targets of a full run and their state**, while it goes:
    `region("/ck.run.N") cell("run") * | group(.0) {.0, .1 last .1}` (`saved("run")`); `fb list` names the region.

## Limits

- No variables: an inner query cannot name an outer subject. A pair made by `{a, b}`, `cross` or `join`
  carries what a later step needs.
- Arithmetic on query streams is limited to `count` and `sum`. `folded` reads an expression node.
- One region to a query, watched before the search begins. A region's nodes are read through
  `region/region.ck`, which builds each far node once on this side; its own run's are read in place.
  A cell of a far region is found by the handle of a leaf key in its first lane. A recording is not a source.
- The files of the tree are given to a query as its lines, by the Makefile's `find`.
- The engine walks a query: each step of a path costs a method call, about 10 walker
  steps.
