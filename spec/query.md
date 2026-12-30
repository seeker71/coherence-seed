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

The package writer renders the query engine in all seven language views. For example,
`printf 'nums/query.ck\nnums/lang-python.ck\n' | ./ck text nums/write-text.ck`
shows its classes and methods in Python. Execution against the framebuffer uses Form.

## What a query is

A query is a node. Each step is an instance of a class of the package (`q.then`, `q.is`, `q.count`), and
running a step on a subject is a search: it answers nothing, one node or many, one at a time, as the
walker's own choice and fail give them. So a query is lazy: `take(3)` stops its source after three.
The general `q.step` interface takes an input kind and an answer kind. A dynamic query uses
`b.anything` for each. `(q.specialize kind step)` makes a checked projection. A self step
preserves the kind, an index uses the element or declared part kind, a field reads the
declared kind through reflect, and composition feeds the left result into the right.
An unknown result stays open. A subject or answer of the wrong kind yields no match.
Nodes are read in place by `child`, `blueprint` and `count`; nothing is copied or printed on the way.
The text below is a shorter way to write the same node: `make ask Q='node("** :child | count")'` shows
`(q.count (q.then (q.deep) (q.is child)))`, and a kept query is shown through the lens like any node
(`./ck text lens/to-words.ck lens/all.ck < nums/queries.ck`).

## Tools in a recipe

Load `nums/ask-libs.ck` once. Pass a step and a subject to `q.go`. Each answer is a node.
Use `first` to stop at one answer and `all` when the caller needs a list. A step can be
stored, passed to another recipe, or inspected with the same reflection queries as its input.
Only the optional command line reads a query from standard input.

```
(seq
  (step (read (file "nums/ask-libs.ck")))
  (let
    records (quote (list (q.stats 0 1 3) (q.stats 2 4 12)))
    project (quote (q.rq (q.part "tokens")))
    names (quote (q.then (q.values) (q.jq "name")))
    people (quote (json.array (json.object "name" "Ada")))
    (tuple (all (q.go project records)) (all (q.go names people)) (q.go (quote (q.id)) records))))
```

This gives the word counts `(list 1 4)`, the names `(list "Ada")` and the records' content ID.
Use `(q.go (join q.by-id (tuple digest)) no)` to recover a node still present in the region.

| Step | Result |
| --- | --- |
| `cat` | File bytes from a path, using `raw`. For a leaf already in memory, start with the next step. |
| `lines-of` | Lines split at LF, including empty lines and a final unterminated line. A line that cannot be text stays bytes. |
| `grep("abc")` | The whole matching text or byte leaf, once per input. The pattern is literal. |
| `wc` | A `q.stats` record with `.newlines`, `.tokens` (words separated by ASCII whitespace) and `.octets`. |
| `\| head(n)`, `\| tail(n)` | First or last n answers. Head uses `take`. Tail reads the stream once and reuses n slots. Nonpositive limits return no answers. |
| `rq(.name)` | Run any query on each child of a collection. The step receives the original records, including their blueprints. |
| `json`, `compact` | Decode JSON at input or encode a JSON node at output. Invalid input faults. |
| `jq("key")`, `values` | Select an object field with JSON null for a missing key, or iterate array elements and object values. Use `.0` for the first array element. |
| `id` | Hexadecimal NUMS content ID of the subject. |
| `git-index` | Read a regular SHA-1 Git index v2 byte leaf. Each `q.git-file` has `.path`, numeric `.mode`, hex `.oid` and `.conflict` (stage 0–3). Paths retain non-text bytes. The reader stops after the declared entries. It does not verify the checksum or interpret extensions such as split indexes. |

```sh
make ask Q='"README.md" cat lines-of grep("seed") | head(1)'
make ask Q='"items.json" cat json values jq("name") | distinct'
make ask Q="\"$(git rev-parse --git-path index)\" cat git-index [.path ~ \"nums/*.ck\"] {.path, .oid}"
```

The last example asks Git for the index location in this worktree. A recipe with the
index leaf calls `(q.go (quote (q.git-index)) index)` directly. The Git object ID describes
staged content. Opening `.path` reads the working copy, which may differ. The query steps
are a subset of the familiar tools. They use the NUMS query language throughout.

## Editing a NUMS program

An occurrence is one route from a program root to a node. Two operands
can share the same node ID and still have different routes. This recipe
changes only the right operand and returns the resulting program.

```
(seq
  (step (read (file "nums/edit-libs.ck")))
  (let
    tree (quote (r.plus (r.literal 2) (r.literal 2)))
    change (edit.set tree (list "right" "value") 3)
    revision (edit.apply tree change)
    (q.go (quote (q.part "root")) revision)))
```

`edit.find tree value` yields a location for every equal occurrence.
`edit.locate tree path` selects one. A location carries `root-id`, `path`,
`target-id` and `value`. IDs use the same hexadecimal form as `q.id`.
The empty path selects the root. Each step selects a direct child.

| Step | Selection |
| --- | --- |
| `"body"` | A single reflected field |
| `(edit.entry projection.mark)` | The unique declaration, method or member with that entry |
| `(edit.item "statements" 0)` | The first child in the named variadic field |
| `1` | The second child of the current node |

Positions are zero-based. Invalid paths, ambiguous entries, incompatible
operations and out-of-range splices fault before a change is applied.
Use `outcome` to inspect those faults. These calls produce change records.

| Call | Proposed change |
| --- | --- |
| `(edit.replace location value)` | Substitute one subtree |
| `(edit.set tree path value)` | Locate and replace in one call |
| `(edit.operation location r.multiply)` | Keep the operands when the reflected fields agree |
| `(edit.splice location "arguments" 1 2 values)` | Replace two arguments starting at the second with the children of a list |

Use an empty field name for a plain list. Removing zero items inserts,
and supplying an empty list deletes. A replacement can wrap the selected
value in a new node. These operations check structure. The caller still
needs to check binding, kinds and behavior before publishing the result.

`edit.apply` returns `status`, `prior`, `root` and `change`. Only `"applied"`
changes the root. `"stale-root"`, `"stale-target"` and `"unchanged"` keep the
supplied root. Even an unrelated change to the root requires a fresh
location. `(edit.undo current revision)` and `(edit.redo current revision)`
check the corresponding endpoint of the original revision. A rejected
revision gives `"not-applied"`. No call writes a file.

For a preview, load `nums/write-load.ck` and `nums/render.ck` before
`nums/edit-libs.ck`. Pass the original registered path and the candidate
root to `(write.render-node path candidate "nums/lang-csharp.ck" (list))`.
The path supplies package metadata and dependencies. The candidate
supplies the program. Use `nums/lang-python.ck` or `nums/lang-bml.ck`
for the other views.

Run `./ck run ground/edit.ck` for a complete example. It selects
`projection.mark` in a stored package, changes addition to multiplication,
runs both versions, asks `git.changes` which method changed, previews the
candidate and checks that undo restores every view.

### Editing a language view

Load `nums/view-edit-libs.ck` in the checkout to work with a rendered
package. `edit.project` takes the registered package path, the NUMS root,
the language file and a scope path. It returns a snapshot with fields
`file`, `root`, `language`, `scope` and `text`. An empty scope searches the
whole package. Use a class, method or expression path to narrow the
search. The text always shows the full package.

This recipe returns two functions for opening a Python view and accepting
an edited buffer. Keep the snapshot while the user types. Pass the latest
NUMS root to the second function so a competing change gives `"stale-root"`.

```
(seq
  (step (read (file "nums/view-edit-libs.ck")))
  (tuple
    {tree |
      (edit.project "ground/search-package.ck" tree "nums/lang-python.ck" (list))}
    {current snapshot buffer |
      (edit.apply current (edit.read-view snapshot buffer))}))
```

Get the buffer with `(q.go (quote (q.part "text")) snapshot)`.
In the example, change `return wadd(self.answer2, marker)` to
`return wmul(self.answer2, marker)`. The generated runtime import can stay
as it was. Render the returned root again to refresh it. In
`nums/lang-bml.ck` or `nums/lang-csharp.ck`, the equivalent edit changes
`+` to `*`. All three produce the same NUMS operation and preserve its
operands.

`edit.read-view` accepts one change to addition, subtraction or
multiplication, or to a nonnegative decimal integer in an expression.
It uses BMF tokens and the active writer's spelling rows to find candidate
occurrences. It renders each candidate and requires exactly one match to
the submitted text, allowing the original generated Python import header.
An unchanged buffer produces a no-op. Use `outcome` around the read to
keep an incomplete, ambiguous or unsupported buffer as a draft. Other
changes, including extra formatting or comments, are rejected. No text
from the buffer is executed.

When the scope already selects the exact operator or an explicit
`r.literal` integer, `(edit.token-change snapshot "wmul")` or
`(edit.token-change snapshot "29")` builds a proposal from just that
token. Apply it with `edit.apply` and render the resulting root to obtain
the new buffer. Language editing requires the writer. The standalone Git
image provides the underlying node edits.

### Writing a new implementation with a local model

Set `EDIT_TARGET` to a NUMS function or method name. For a method, also
set `EDIT_CLASS`. The local model writes a new return expression. NUMS
resolves the inputs and builds a replacement block. No plan is needed.

Try this on a copy of the query engine. Each example gives the inputs
followed by the expected result. Drop `EDIT_SAVE=1` to preview the
replacement function and run the examples without changing the file.

```sh
d=$(mktemp -d)
cp nums/query.ck "$d/query.ck"
printf %s 'Triple x and add 5.' |
  make -s local-edit EDIT_PACKAGE="$d/query.ck" EDIT_TARGET=q.nibble \
    EDIT_TESTS='[[0,5],[4,17],[-1,2]]' EDIT_SAVE=1
```

Use `make -s local-inputs` with the same package and target to see how the
model's variables map to nodes. Instance fields come first in declaration
order, then arguments. In this class, `x` reads the receiver's
`projection.answer2` field and `y` reads the method argument.

```sh
cp ground/search-package.ck "$d/example.ck"
make -s local-inputs EDIT_PACKAGE="$d/example.ck" \
  EDIT_CLASS=projection.reference EDIT_TARGET=projection.mark
printf %s 'Multiply x by y, then add 7.' |
  make -s local-edit EDIT_PACKAGE="$d/example.ck" \
    EDIT_CLASS=projection.reference EDIT_TARGET=projection.mark \
    EDIT_SCOPE=class EDIT_TESTS='[[4,3,19],[2,6,19],[-1,2,5]]' EDIT_SAVE=1
```

`EDIT_SCOPE` selects the node the revision replaces. The default is
`body`. Use `method` or `function` for the implementation, or `class` for
its enclosing object. Each edit changes one return block. The signature,
local declarations, fields and sibling methods stay intact. The whole
previous body is replaced, including any effects it contained.

The BMF cursor and source lexer read up to six inputs (`x y z a b c`),
decimal integers, parentheses, unary minus, integer `+ - *`, integer
comparisons, `len` (NUMS count) and `id` (raw bytes). A short
`(defn f (x y) (add (mul x y) 7))` reply also works. Only the named
inputs and supported operations can become code. The model cannot submit
an arbitrary Form program or choose where to save.

For a save, provide nonempty `EDIT_TESTS` using integers, booleans or
strings, or an independent `EDIT_VERIFY` recipe. If both are supplied,
both must pass. Examples check the decoded implementation on those
inputs only. A custom verifier can check other values such as raw bytes.
For example, use the unmodified query package with `EDIT_CLASS=q.id`,
`EDIT_TARGET=q.run`, `EDIT_SCOPE=method`, `EDIT_VERIFY=ground/edit-verify.ck`
and the task `Return id(x).`

Recipes load `nums/view-edit-libs.ck` and call
`(edit.author-request tree owner name task)` for the request. Use `no`
for a free function's owner. Consume the reply with
`(edit.author-answer tree current owner name "body" reply)`. To work
directly from an expression, apply
`(edit.author-change tree owner name "body" source)`. Run
`(edit.author-check candidate owner name cases)` with native lists of
examples and pass its verdict to `edit.verified`. The caller retains the
original tree throughout. See `ground/edit.ck` for the round trip and undo.

### Choosing an edit with a small local model

With the local `llama-q4` worker installed, try

```
printf %s 'Change mark to multiply instead of add.' | make -s local-edit
```

The default package is `ground/search-package.ck`. Set `EDIT_PACKAGE` to
another registered package path to preview it. The command keeps the
original package during inference, checks the current root on return and
prints a Python preview or `unchanged`. The default mode leaves the package unchanged.

In a recipe, load `nums/view-edit-libs.ck` and retain the menu while the
model answers. For example, these bindings produce a local router request
and a function to consume its JSON response.

```
(seq
  (step (read (file "nums/view-edit-libs.ck")))
  (let
    tree (read (file "ground/search-package.ck"))
    options (edit.menu tree (list))
    (tuple
      (edit.request options "Change mark to multiply instead of add.")
      {current reply | (edit.answer current options reply)})))
```

`edit.menu` offers zero to keep the original and two alternatives for
each addition, subtraction or multiplication. Quoted data stays opaque.
If labels repeat or the menu would need more than one digit, narrow the
scope from `(list)` to a class, method or expression path. For other
changes, supply a list of proposals yourself. For example, with a
location `ten` for an integer operand in `tree`, use

```
(tuple
  (edit.offer "Keep unchanged" (edit.set tree (list) tree))
  (edit.offer "Use 29" (edit.replace ten 29)))
```

`edit.prompt` shows only the task and numbered labels. With a raw reply,
`(edit.pick options "2")` returns the held proposal and
`(edit.choose current options "2")` applies it in memory. Only one offered
digit with optional surrounding whitespace is accepted. Use `outcome` to
inspect malformed replies. Check the revision status, semantic diff and
behavior before saving. A valid digit can still select the wrong edit.

### Choosing implementations and saving a verified package

`make -s local-edit` previews by default. A trusted `EDIT_PLAN` recipe
receives the original package and returns a list of proposals. Begin
with `(edit.keep tree)` and wrap each change in `(edit.offer label change)`.
The model sees the labels. NUMS retains the actual proposals across
inference. A recipe may build replacements from other stored nodes.

| Proposal | What changes |
| --- | --- |
| `(edit.class-change tree owner object)` | The named class's `b.object` shape |
| `(edit.function-change tree owner name function)` | A method or function's `r.function` with the same signature |
| `(edit.body-change tree owner name block)` | Its `r.block`, keeping the signature and local declarations |

Use `no` as the owner for a free function. `edit.function-path` takes
the same first three arguments and returns the implementation's path.
The recipe decides which replacements make sense for that package.
A matching shape alone cannot establish behavior.

To try a save on a disposable copy of the query engine, run

```sh
d=$(mktemp -d)
cp nums/query.ck "$d/query.ck"
printf %s 'Change the q.id class to return raw ID bytes.' |
  make -s local-edit EDIT_PACKAGE="$d/query.ck" EDIT_SAVE=1 \
    EDIT_PLAN=ground/edit-options.ck EDIT_VERIFY=ground/edit-verify.ck
```

The example verifier runs the candidate's `q.id` method against the
native ID operation. It rejects the other proposed implementations.
Supply your own trusted verifier for a different task. It receives the
original and the candidate decoded from its proposed storage bytes.
It must answer exactly one `yes`. Plan and verifier files are executable
Form and run with the caller's permissions.

A menu-based save requires `EDIT_SAVE=1` and `EDIT_VERIFY`. NUMS checks the revision
against its proposal and checks the storage round trip. The launcher
compares the original bytes again under a per-file lock and renames a
sibling file into place. The lock coordinates other `local-edit` saves.
An unrelated writer can still race the final comparison and rename.
A declined choice, stale snapshot or failed verification leaves the
package alone. Recipes working in memory can use
`(edit.verified revision verdict)` to obtain the checked root.

### Choosing native tools

```sh
printf %s 'Count the words' | make -s local-tool TOOL_FILE=README.md
printf %s 'Read text values at path' |
  make -s local-tool TOOL_GROUP=document TOOL_FILE=README.md TOOL_ARG='//paragraph[2]'
printf %s 'Show git status' | make -s local-tool TOOL_GROUP=git TOOL_FILE=nums/query.ck
```

| Group | Choices and arguments |
| --- | --- |
| `file` (default) | Word counts, literal grep with `TOOL_ARG`, first or last ten lines, lines or bytes |
| `query` | JSON field or values, compact JSON, field on each JSON value, NUMS ID, reflected field or `rq`. Pass the field as `TOOL_ARG`. |
| `document` | Select parts, values or links with `TOOL_ARG` as the selector, parse the document or list formats |
| `git` | Status, working or staged diff, recent log, show a revision from `TOOL_ARG`, semantic changes or index entries. Supply the index path for the last choice. |

For recipes, load `nums/view-edit-libs.ck`. The menu builder in
`model/native-tools.ck` takes group, path and argument. Each choice
holds a delayed call. Only the selected call reads its input. For example,
this runs the same word count with a raw model reply of `"1"`.

```
(let
  tools (step (read (file "model/native-tools.ck")))
  options (call tools "file" "README.md" "")
  action (edit.route options "1")
  (all (call action)))
```

Use `edit.request` with these menus too. For a custom menu, pair a
description and any held value with `edit.action`. For query steps use
`(edit.run-query options digit subject)` to stream the answers directly
from `q.go`. Query steps can include a complete pipeline. Paths, arguments
and code come from the caller. The only model input to dispatch is the
single digit.


## Git in recipes

Load `nums/git-libs.ck` once. This recipe collects the changed methods in a
working copy, with both versions of each method still available as nodes.

```
(seq
  (step (read (file "nums/git-libs.ck")))
  (let
    repo (git.open "." (list) (quote (list "nums/query.ck")))
    files (git.diff repo "INDEX" "WORKTREE")
    (all
      (let
        row (q.go (quote (q.each)) files)
        item (git.file-changes row)
        (when ((q.go (quote (q.part "kind")) item) = "method") item)))))
```

| Call | Answer |
| --- | --- |
| `(git.status repo)` | Changed paths with separate `.staged`, `.unstaged` and `.conflict` fields. |
| `(git.diff repo "HEAD" "INDEX")` | Staged file deltas with path, kind, modes, object IDs, before and after values, lines and a binary flag. Two revisions compare trees. `"EMPTY"` starts from an empty tree. |
| `(git.log repo "HEAD" 5)` | Up to five first-parent commits with `.oid`, `.parents`, `.tree`, `.author`, `.email`, `.authored`, `.committer`, `.time` and `.message`. |
| `(git.show repo "HEAD~1")` | A `.commit` and its `.files` relative to its first parent, or the empty tree for a root. |
| `(git.show repo "HEAD:nums/query.ck")` | A blob with `.oid`, raw `.content` and the decoded `.node` for stored Form. |

`git.file-changes` answers one change at a time. For nodes already in hand use
`(git.changes before after)`. Equal node IDs skip whole subtrees. Package
declarations, members and methods match by entry, so inserting a method
leaves its unchanged siblings out of the answer. Other children match by
position. Each change carries `.kind`, `.action`, the enclosing `.owner` and
`.method`, a reflected `.field` and `.path`, both `.before-id` and `.after-id`
and the actual `.before` and `.after` nodes. Missing sides use `git.absent`.
`git.unreadable` marks an undecodable side. Reading a revision never runs it.

Use `git.inspect` on a revision from `git.show` to ask about each changed
node relative to the first parent. A deletion reports the removed value.
An unreadable side yields no claim about edits. The time is the committer's
Unix timestamp. All parent IDs remain available, including on merge commits.
The author and message come from the commit. Neither proves who wrote a
particular expression or why it was necessary.

```
(seq
  (step (read (file "nums/git-libs.ck")))
  (let
    repo (git.open "." (list) (quote (list "nums/query.ck")))
    revision (git.show repo "HEAD")
    (all
      (let
        report (git.inspect revision)
        (q.go (quote (q.part "when")) report)))))
```

### Contributions to a value

Start with a value, including one from a report. Supply a repository path,
a starting revision and a maximum number of commits. A full commit ID
pins the starting point.

```sh
make ask Q='42 contributions(".","HEAD",3) {.when .oid, .where .path, .where .selector, .who .owner, .how .action}'
make ask Q='42 contributions(".","HEAD",3) {.who .author, .when .authored, .who .committer, .when .unix-time}'
```

In Form, load `nums/git-libs.ck` and use
`(git.contributions repo revision limit subject)` with an open repository.
The query step opens a local repository with no pack list. For packed
history, supply the pack list through `git.open`. The same operation works
with `git.memory`. To keep reports in a framebuffer, bind
`(all (git.contributions repo revision limit subject))` to `reports` and
use `(note "contributions" reports)`.

Each first-parent comparison visits changed stored nodes and looks for
the exact value on either side, including inside added or removed bodies.
Equal subtrees are skipped. Named declarations, members and methods match
by entry. Other children follow position. Shared values can yield several
selectors in one commit. `what.value` is the requested value. Compare its
`id` with `how.before-id` and `how.after-id` to tell which side matched.
The reserved markers `git.absent` and `git.unreadable` yield no claim.

The limit counts distinct commits across all parents, including commits
without a match. The walk starts at the requested revision and visits
parents breadth first in recorded order. Two paths to one commit use
one place in the limit. Each merge shows what changed relative to its
first parent. A side branch can therefore show the original change and
the merge can show its arrival on the receiving branch. Follow
`when.parents` for causal links. Neither display order nor timestamps
establish an order between branches.

Both names and times are recorded claims. A match links
a change to an occurrence, without establishing authorship of identical
values elsewhere. A bounded search can end before an earlier change.
The query does not infer a time from the file or a reason beyond the
recorded message. Older seven-field commit nodes give `(b.missing)` for
the committer name and author time.

To ask whether one recorded change precedes another, compare its commit ID
with a second revision. For example, on a repository with loose commits,

```sh
make ask Q='"HEAD~1" commit-order(".","HEAD",8) {.left, .right, .relation, .unresolved}'
make ask Q='42 contributions(".","HEAD",3) .when .oid commit-order(".","HEAD",8) .relation'
```

In Form use `(git.commit-order repo left right limit)`. The positive limit
covers distinct commits across both endpoints. The walk starts with the
resolved IDs in byte order so reversing a comparison visits the same set.
The result retains both IDs, the `reflect.commit` stamps in `evidence` and
the references that lack a stamp in `unresolved`. A repeated reference can
appear more than once. The comparison uses parent links alone.

* `same` means the two observed IDs agree. `before` means the left ID
  occurs among the right's ancestors. `after` means the converse. A
  witnessed path suffices even if older history is missing.
* `incomparable` means neither endpoint can reach the other. An unresolved
  parent shared by both cannot lead back to either without a cycle.
  This conclusion assumes acyclic history. It says nothing about simultaneous execution.
* `incomplete` means an endpoint is missing or the available links leave
  the question open. Missing repository objects can also fault at read time.
* `conflict` identifies different stamps for one ID or a cycle found while
  comparing observed endpoints. Malformed stamps yield no comparison.

To replay an answer, retain it with `(note "revision-order" answer)`. Use
the full endpoint IDs from that answer in place of the example labels.

```sh
make ask Q='region("/ck.name") cell("revision-order") .evidence causal-order("left-id","right-id") .relation'
```

The same operation in NUMS is `(reflect.causal-order leftId rightId evidence)`.
Each stamp needs a nonempty text ID, a list of nonempty parent IDs, an
integer committer time and an integer author time or `(b.missing)`.
Replay compares the supplied claims. It cannot authenticate the source
or detect a moved branch. Pin the stored evidence ID separately when
the distinction matters.

The last argument of `git.open` selects repository-relative paths for status
and working files. An empty list checks tracked paths. Include untracked
paths explicitly. There is no directory scan, ignore matching or working
file mode detection. Renames appear as deletion and addition. Text edits
use bounded line matching. Each `git.line` gives the origin, one-based old
and new line numbers (−1 when absent) and content.

For a repository supplied as bytes, use `(git.memory inputs packs paths)`.
`inputs` is a list of `git.input` records keyed by paths such as `.git/HEAD`,
`.git/index`, loose object paths and working filenames. See `ground/git.ck`
for a complete in-memory comparison. Both constructors take pack stems
such as `"pack-…"` without extensions. An empty pack list uses the
multi-pack-index or `objects/info/packs` when present.

For registered source files, `git.diff` keeps the original leaves and
line edits. Ask `git.file-changes` on a delta to parse both sides on demand.
It returns the same `git.change` record as stored Form. See
[Source nodes](#source-nodes) for the path and identity rules.

The reader supports SHA-1 repositories, index v2, loose objects and v2
pack indexes with offset and reference deltas. `data/deflate.ck` unpacks
its objects; zlib checksums are checked and an unpacked object is
bounded at 64 MiB. It assumes trusted repository data
and does not recompute Git object hashes. Use full lowercase object IDs,
branch names, refs, `HEAD` or first-parent suffixes such as `~2`.

### Standalone Git and source queries

`nums/git-image.ck` links a stored recipe with Git, the structural editor,
BMF source grammars, document selectors, links, field reflection and query steps. Build once
in the checkout. The resulting CKNODES image includes its input data.
Use a binary-safe shell such as the repository's Cygwin shell on Windows.

```sh
./ck text nums/git-image.ck < ground/git-image.ck > .ck-source-image.ck
./ck run .ck-source-image.ck
```

Pass the same image bytes to `ck_eval_cknodes` in `docs/ck.wasm`.
The example answers `yes` after comparing an indexed TypeScript blob with
its working copy, selecting the changed number, checking its owner, method
and ID, following a link and rejecting that link against a different
document. It also reads a Unicode identifier in Python.

Use `ground/git.ck` as the input to exercise status, diff, log and show
against the same in-memory repository as the native test. It checks
untracked paths and the reflected field and node IDs of a changed method.
It applies the changed value to the indexed method, checks that the
result equals the working copy and undoes the edit. The standalone image
edits nodes in memory. Language previews use the checkout's writer.
The builder decodes valid loose objects in literal `git.input` records
under `.git/objects/` once and stores the result alongside the original
bytes. This trades image size for fewer steps in the browser. A lookup
reuses the result only for identical bytes. Other inputs, including
malformed objects, still go through the reader when requested.

For your own image, replace `ground/git-image.ck` with a stored recipe.
Supply repository leaves through `git.memory`, or pass source leaves
directly to `doclens.parse` and `doclens.diff`. The builder supplies the
bindings. Omit the usual library-loading step. The linked recipe needs
no source checkout, Git executable or standard streams. WASM takes the
image bytes directly. For a minimal native distribution keep `ice/seed.ck`
and `form/print.ck` beside the executable in those subdirectories and set
`CK_NO_BOOT=1` when running the image with `ck run`.

The image supports `doclens.path` with `q.go`, including projections,
composition, filtering and ID queries. The `queryTypes` list in the builder
selects the included steps. The browser evaluator has a 250,000-step
budget for the entire call. Select paths and limit the source supplied
to one call. Parsing a source again with the same format and input reuses
its tree within the run.

## Paths into files

Load `nums/doclens-libs.ck` and pass a document to `doclens.select`. Each
answer is a `doclens.part` with `.kind`, `.name`, `.value`, `.children`,
`.start` and `.end`. A recipe can use `q.part` on these answers, pass the
nodes on or collect them with `all`. No file access is needed when the
caller already holds the input.

```
(seq
  (step (read (file "nums/doclens-libs.ck")))
  (let
    doc (doclens.parse "markdown" "# Plan\n\nFirst.\n\nSecond.")
    addr (first (doclens.links doc "//paragraph[2]"))
    para (doclens.follow doc addr)
    (q.go (quote (q.part "value")) para)))
```

This returns `"Second."`. For a local path use `(doclens.open "README.md")`.
For a revision pass the `.content` of a Git blob to `doclens.parse`.
`(doclens.formats)` gives the registered names and extensions.
The `doclens.path` query step composes with other steps. Given the same
document, this projects the paragraph value directly.

```
(q.go (quote (q.then (doclens.path "//paragraph[2]") (q.part "value"))) doc)
```

| Selector | What it returns |
| --- | --- |
| `//paragraph[2]` | Second paragraph in document order, including across PDF streams. |
| `//function[@name='run']` | Functions named run. Stored NUMS declarations retain the original node. |
| `/svg/g[@name='logo']/path/attribute[@name='d']` | Path data in the SVG group with ID logo. |
| `/object/array[@name='items']/*[2]` | The second child of a JSON array named items. |
| `/row[2]/cell[3]` | Third cell of the second CSV or TSV record. |
| `/chunk[@name='IHDR']/width` | Width in the PNG header. |

This is a path subset. `/` steps to children and `//` searches descendants.
Each step takes a kind or `*`, an optional exact `[@name='…']` and an
optional one-based position among matches under the current parent.
An absent part gives no answer. A malformed selector faults.

`doclens.links` gives a source ID, selector, result ordinal and part ID.
Keep the repository path or other locator alongside the link.
`doclens.follow` checks both IDs and gives no answer for a stale link.
Spans are zero-based half-open byte ranges in the input. PDF children
use offsets in the decoded stream. Stored NUMS uses the whole file span
and the actual declaration node for finer navigation.

The readers use BMF grammars with scalar cursors for text and octets for
byte-addressed structures. Their scope varies by format.

* Markdown groups consecutive paragraph lines and recognizes ATX headings,
  list items, quotes and fenced blocks. The text lens groups paragraphs
  separated by blank lines.
* Source readers group declarations and their bodies as described below.
* XML and SVG read balanced elements, quoted attributes and text, retaining
  entity spellings. JSON uses named children for object fields. Delimited
  records support quoted fields, doubled quotes and embedded newlines.
* PDF reads plain and Flate streams in file order. Each text object with
  literal text-show strings counts as a paragraph. This approximation
  does not recover page layout, custom font mappings, scans or reading
  order. Unsupported filters remain visible as streams.
* Raster readers expose header dimensions, with PNG chunks and their
  payloads. They do not decode pixels or validate the entire image.

### Source nodes

The BMF cursor reads Unicode scalars and retains UTF-8 byte spans.
The source grammar recognizes comments, quoted literals and operators,
then matches declarations and balanced groups on the resulting tokens.
Class parts contain methods and members. A method or function has a
signature and a body when the source provides one. The declaration
value spans the whole definition. A body contains statements and nested
blocks. Expressions expose identifiers, operators, literals, groups,
calls and arguments. A selector can go directly to one of these parts.

```
(seq
  (step (read (file "nums/doclens-libs.ck")))
  (let
    doc (doclens.parse "typescript" "class A { f(x: number) { return scale(x, 2); } }")
    selector "/class[@name='A']/method[@name='f']/body/return/call[@name='scale']/argument[2]/number"
    part (first (doclens.select doc selector))
    address (first (doclens.address doc part))
    (doclens.follow doc address)))
```

This returns the number part with value `"2"`. For the parameter use
`//method[@name='f']/signature/parameters/parameter[@name='x']`.
The same paths work with `doclens.path` in a query.

`(doclens.diff "typescript" before after)` compares two supplied sources.
Either side may be `git.absent`. Each changed ancestor precedes its
changed descendants. Each path segment holds kind, name and one-based
occurrence among siblings of that kind and name. Inserting a differently
named method leaves the other methods aligned. Anonymous siblings and
overloads use occurrence order. Renames appear as removal and addition.
Comparison ignores byte offsets, whitespace between tokens and comments.
The IDs on each emitted row identify its actual before and after parts,
including spans. Use `doclens.address` with the corresponding document
and operand to make a checked link.

This example selects the after side of each changed number in one
working file. A deleted number gives `git.absent`.

```
(seq
  (step (read (file "nums/git-libs.ck")))
  (let
    repo (git.open "." (list) (quote (list "Counter.ts")))
    files (git.diff repo "INDEX" "WORKTREE")
    (all
      (let
        delta (q.go (quote (q.each)) files)
        edit (git.file-changes delta)
        (when ((q.go (quote (q.part "kind")) edit) = "number")
          (q.go (quote (q.part "after")) edit))))))
```

The grammars cover common brace-delimited declarations in the C family,
JavaScript, TypeScript, Go, Rust, Swift and Kotlin, Python suites and
Ruby blocks. They provide a structural view. They do not resolve types,
expand macros or implement every language production. Unusual generics,
decorators, regular expression literals and embedded languages may group
incorrectly. Strings, including template strings, remain single tokens.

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
| `listed` | the entry a catalogue number names, as a region's row holds a recipe by its number; any other subject as it is |
| `parts` `methods` `up` | reflect ([`spec/reflect.md`](reflect.md)): the parts and the methods of a blueprint, an entry or a declared shape, each part a row with `.place` `.name` `.kind` `.many`; the blueprint of the subject, that one's, up to the root. A row of a region is read the same way: its blueprint is the `bp` its record carries, and its parts are its record's fields in `region/layout.ck`, of kind `node` for a handle, `int` for a number and `bytes` otherwise, so `^`, `up`, `*` and `.2` read a row as they read a node |
| `parameters` `result` `arity` | reflect, of any recipe: a declared function, a method, an operation of the bootstrap, a plain or closed recipe |
| `made('kind)` `written('emit.words)` | emit: the subject, a list of parts, made an instance of that blueprint, refused if its parts do not fit; the subject written in a form (`emit.records`, `emit.print`, `emit.words`), or a package path rendered with `written("nums/lang-java.ck")` |
| `file("p")` `open` `learn` `raw` | the node a file stores, a package's declarations made known but for those the running query holds with another body; the same for a subject that is a path, `learn` with the names beside it; the file's bytes |
| `ledger` | read a packed walked ledger, one occupied row per answer |
| `frames` | read the frame index, step, changed page count, packed elapsed milliseconds and page data offset from a recording |
| `from("/ck.name",.pid)` | collect the projected leaf values from a region before running the enclosing query |
| `starts` | read the start counters once for each distinct named region supplied on the input lines |
| `let("v",2,plus(var("v"),3))` | bind each answer within the body. Integer operations include `plus`, `minus`, `times` and `divide` |
| `traits` `folded` | facts about the head of a node, or the answer of closed integer arithmetic |
| `hints` `power-shift` | a candidate for commuting a literal with a slot read, or the exponent of a positive integer power of two |
| `pattern` `family` | structural keys for grouping, preserving operators or grouping related operators |
| `skeleton` | compare bodies across helper names, or objects by named fields |
| `outliers` | positions where all but one subject agree, for groups of three or more |
| `complexity` | count composite nodes, depth, branches, calls and search forms |
| `differences` `generalize` | differing positions across a list of subjects, or a checked template with its arguments and differences |
| `lines` `words` | each line given to the query, which `make ask` fills with every stored node file under the tree; each row of the lexicon |
| `saved("bare-reads")` `node("text")` | the kept query of that name, asked; the node a text is |
| `by-id("hex")` | the node whose content id the 64 hex digits are, when the region holds it and its id has been made; nothing otherwise. A step that is given a node's id starts from that node without reading or printing it again |
| `region("/ck.name")` `region("PID")` | the head of a published region, which the rest of the query then reads; without it, the region is the query's own run. A process id asks a run with no name for one, as `fb show PID` does (`spec/framebuffer.md`); the id of a process that has ended reads its kept `/ck.pid.PID` |
| `area("bindings")` | each record of that area as a row, its fields named by `region/layout.ck`: a handle answers the node, a number the number. `area("lanes")` is the substrate's. |
| `record("activations")` | the record of that area at the place the subject, a number, says |
| `machine` `member` `cell(key)` | the walker's registers as a row; the process's member record as a row; what the cell of that leaf holds |

A watched member opens its separately published substrate read-only. Both mappings must agree on its address in the framebuffer. Switching regions releases both mappings. For a watched region, `cell(key)` follows the settled content index and compares the leaf at each candidate slot. It checks the key and value against their lanes. If a collection moved the nodes, it looks up the key again in the new generation. An unsettled value or a collection still in progress yields no answer for that read.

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

The saved queries `declines` and `jit-fallbacks` keep the full signal, and `form-fallbacks` the
newest 65,536 calls code gave back; what `declined` and `form-fallback-histogram` count is counted over those.
Prefix each name with `negative-` to see events a ground test explicitly checked,
or `production-` to see the rest. For example, `saved("production-form-fallbacks")`
includes unmarked events even in tests. A repeated row stays visible in the production
view when the test marked only one occurrence.

For a running Form program, `saved("declines")` reads the current compiler
refusals. Use `saved("walked")` to inspect bindings and their handoff counts.
The framebuffer records native declines even when the walker later answers.
The histogram groups repeated events by binding, code offset, argument mask,
return kind and reason. The first column of each individual event is its step.
Binding zero covers calls without a named binding, so a single row can combine
different recipes. The low byte of the mask counts arguments. Bits 8 through 38
mark node handles and bit 39 marks a resumed call. A fault delivered directly
to the caller is an answer. A fault that requires replay through a recovery
handler still appears in the histogram.

```sh
make ask Q='region("/ck.name") saved("form-fallback-histogram") | take(10)'
make ask Q='region("/ck.name") saved("form-fallbacks") | take(3)'
```

`saved("declined")` says the same events by recipe, kind and reason, with how many calls: the
recipe by its word (`listed`), so a run says which of its recipes the walker answered in place of
code. Before a region of `make check`'s flows is dropped its rows are kept, and after the flows
each recipe, kind and reason that no record of `ground/kept-declines.ck` keeps is named, as
guidance and not failed, as are the records this tree keeps and the tree it came from did not. A
decline a change means to keep is a record there, with why it stays.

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

Run these on the current tree to see which files contribute each result.

1. **Every read of a part by a bare number**, which `make check-bare` asks of this tree and of the tree it came from.
   `lines open until(:quote) :child [# = 2] [.1 :int] | count`, kept as `saved("bare-reads")`.
   `saved("bare-reads-by-file") | rsort(.1) | take(3)` shows the three files with the most remaining reads.
   A name bound by a number the lexicon has no word for, one chosen by hand:
   `lines {., count(open ** :bind .0 :root [! word] | distinct)} [.1 > 0]`, kept as `saved("bare-names-by-file")`;
   `lines {., open ** :bind .0 :root [! word]} | distinct | group(.1) [.1 # > 1]` gives each one more than one program binds.
2. **A word written twice in the lexicon**: `lines open .1 .0 .0 * .0 | repeated` over `lens/words.ck`
   answers nothing (`saved("words-twice")`).
3. **Entries a file uses that the lexicon has no word for**: `lines {., open *** :root [! word]} | distinct`
   (`saved("words-lacking")`); over the packages the writer shows, nothing.
   `saved("words-unused")` lists lexicon entries that no supplied stored file outside the lexicon
   reaches. A name used only by an external caller can appear in this result.
   `saved("undescribed")` lists the entries of the packages given to it that `nums/names.ck` has no description for, and
   `saved("misnamed")` those it does not name each parameter and binding of; a package is written in no language while it
   holds one it uses. `make check-bare` asks both of this tree and of the tree it came from, and names what is new.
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
    `region("/ck.name") saved("recipe-cost") | rsort(.3) | take(8)` gives one row per
    used recipe binding. The columns are entry, recipe size in node occurrences, uses,
    walked steps, steps per node occurrence, nodes made, outer compiled nanoseconds,
    steps per use and compiled nanoseconds per use. Ratios use integer division. Steps
    are charged to the active binding. Nested compiled time belongs to the outer call.

    `region("/ck.name") area("bindings") [.steps > 0] {.entry, .steps, .made, .uses} | rsort(.1) | take(3)`
    answered, of a run that read every file through the lens, `lens.bare 9261579 35498 489372`: the rows
    `fb cost` shows, with the entry in its word. Without `region(..)` the query asks its own run.
12. **The recipe each frame stands in**: `region("/ck.name") area("frames") {.node, .env record("activations") .recipe}`.
    In a query, `.charged` is the zero-based binding position or −1 for an uncharged activation.
    The layout declares the stored base. `record("bindings")` follows outside positions into their own area.
    Use `"binding" parts` for the record schema and `'binding parts` for the operation.
    The entry each frame is charged to, innermost last, is `saved("running")`; `region("PID") saved("running") | tally(.)`
    says what a run is doing now, and without `region(..)` the query says it of itself.
    The same question over shapes answers alike over the stored layout, a kept region, a running one and the
    asking run: `'activation parts {.place, .name, .kind}`, `region("PID") area("activations") | take(1) parts {.place, .name, .kind}`
    (`make check-live` holds the four to each other).
13. **The targets of a full run and their state**, while it goes:
    `region("/ck.run.N") cell("run") * | group(.0) {.0, .1 last .1}` (`saved("run")`); `fb list` names the region.
14. **What a run took on trust**: `region("/ck.name") saved("trusted") | tally(.0)`, rows of a kind, what and a
    detail: verdicts reused, starts entered, landings no writer vouched for, kept code taken (held to its probe or
    to its own bytes) or refused, operations still bootstrap calls and kinds the solver did not prove.
    `make recheck` walks again, with the seed alone, what does not need that trust, and refuses an answer that differs.

Both the command and `q.ask` use `q.prepare` to expand saved queries and load the packages
named by their `load` steps before starting the search. A caller using `q.go` directly should
pass the prepared query. A load step checks its package is present and passes on the subject.

## Limits

- Asked of a running region, these answer: what it is running (`saved("running")`), which bindings are hot
  (`area("bindings")`, `saved("recipe-cost")`), each binding's implementation, the one before it and its code
  (`.impl`, `.prev`, `.fast`), the recipe interface of an implementation (`.impl parameters`, `arity`), what it made
  by blueprint (`area("nodes") .bp`, about 0.3 ms a row) and each row's parts through reflect.
  `.entry declared` and `.entry parameters` read the asking process's packages. A process
  in a host call or executing supplied code handles an inspection request when it resumes stepping.
- A single region can be watched throughout a search. A region's nodes are read through
  `region/region.ck`, which builds each far node once on this side; its own run's are read in place.
  A cell of a far region is found by the handle of a leaf key in its first lane. A recording supplies frame metadata through `frames`.
- The files of the tree are given to a query as its lines, by the Makefile's `find`.
- The engine walks a query: each step of a path costs a method call, about 10 walker
  steps.

### Comparing runs

Pass two region names on separate lines to `make ask Q='saved("flow-starts")' IN=/dev/stdin`.
The columns give total runs, cold starts, chooser runs, chooser steps, claims, images saved
and unchosen entries. Each mapping is released after projection. Different processes are
sampled in succession. For example, `minus(from("/ck.a",.pid),from("/ck.b",.pid))`
computes a difference over two regions. Byte and word tables expose a numeric `.value`
on each row. Use `0 record("children") .value` for a single indexed read.

To inspect a completed ledger or recording, give its path on an input line and ask
`lines raw ledger` or `lines raw frames`. The columns are kind, identity, walked steps, steps at compilation or image cost in nanoseconds,
state, compile steps or claims, entry bytes or per-recipe estimate, handoffs, lifetime steps,
last claimed steps and decoded recipe entry. The last three counters belong to start rows
(kind 2). A recipe (kind 1) has a group in the state column when that value exceeds one.
Each image folder keeps its own `.walked` file even when folders share a digest cache.

On the same input, `saved("ledger-recipes")` gives the entry, group or state, walked steps,
steps at compilation, compilation steps and implementation ID. `saved("ledger-groups")`
gives the group number, recipe count and sum of their compilation steps. Group numbers
are local to one ledger. Compare implementations by ID when names coincide.
Use a completed snapshot for comparisons while other processes are writing the ledger.
The frame reader checks lengths and page offsets. For the reconstructed state, use
`make fb DO='play recording.rec -1'`. The stack sample reports blocks containing nonzero
bytes, which can include earlier calls.

## Inspecting a node

```sh
make ask Q='42 inspect .what'
make ask Q='42 inspect inspect .what .form'
make ask Q='"nums/reflect.ck" inspect-file .where'
make ask Q='"nums/reflect.ck" inspect-tree {.where .position, .who, .what .form} | take(8)'
make ask Q='"nums/antt.ck" inspect-tree [.who = math.add-bits] {.where .position, .how .target, .how .quoted}'
make ask Q='region("/ck.name") inspect-declines {.when .step, .who, .where .offset, .how .told, .why .return-kind, .why .reason}'
```

`inspect-file` reads the stored root. `inspect-tree` visits each occurrence in
preorder, including quoted children. `ancestors("nums/antt.ck")` checks a
report against that source and returns its parents up to the root.
`inspect-declines` reads the selected run's
fallback records. [Reflection](reflect.md) describes the evidence for each field.

For a retained run, replace the region and handle with the ones being examined.
For a checkpoint, use the object path and the expected lowercase digest from the
approval. A mismatch returns no rows. Querying a snapshot does not install it.

Use `check-source` to compare the stored root with an expected lowercase
content ID. Its `requested` and `observed` fields preserve both sides of a
`match` or `conflict`. An `invalid` digest stops before reading the path.
`unavailable` means no file data was accessible and `unreadable` means the
bytes supplied no stored node. Neither identifies the cause. Each query
reads independently, so keep the digest guard on the history request.

```sh
make ask Q='region("/ck.name") 10000 inspect-node {.where, .who, .what .form}'
make ask Q='region("/ck.name") 10000 inspect-node inspect-producer {.where .handle, .what .value}'
make ask Q='region("/ck.name") 48728 inspect-node {.who .program, .when .writes, .how .last-writer}'
make ask Q='region("/ck.name") 48728 inspect-writes {.when .trail-index, .when .previous-writes, .who .program, .how, .why}'
make ask Q='region("/ck.name") 48728 inspect-cell-writes {.where, .when .trail-index, .who, .how, .why}'
make ask Q='"path/to/object" check-source("expected-digest") {.verdict, .requested, .observed}'
make ask Q='"path/to/object" inspect-history("expected-digest") [.where .position # = 1] {.when, .what .content}'
```

To compare a later report with a previous observation, first project
`{.where, .what .content}`. Pass the region, handle, collection, process
ID and reclamation count from that location, followed by the lowercase
hex content ID. Use the earlier values even if the current ones differ.
For example, a caller with those values in shell variables can ask

```sh
make ask Q="region(\"$region\") $handle inspect-cell-writes at-node(\"$region\",$handle,$collection,$pid,$reclaims,\"$digest\") {.who, .how}"
```
