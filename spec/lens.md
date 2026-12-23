# The lens

A lens reads text into nodes and prints nodes back as text (graph hub 5.3). This is the first
one, and it is written in form: `lens/lens.ck` is its reader, its printer and its matcher,
`lens/words.ck` its words and `lens/rows.ck` its rows. What is stored is nodes as
records (`spec/node-encoding.md`, section 8), with the canonical print as their plain view; the
lens is how a stored node is read by a person and how a new one is written.

It has three parts. Words and leaves turn text into nodes and back. Names stand for a recipe's
arguments and for the parts a `let` gives a place. Rows turn the surface a person writes into the
core the walker runs, and back.

Form grammar and lens readers use the BMF cursor for text and binary input. The words
and query lenses keep byte offsets into the original leaf. The words lens installs the
BMF `bmf.octet` declaration as `lens.ch` once when it loads. The grammar cursor
`bmf.at` reads packed leaves directly. Both return −1 outside the input. The canonical text
lens uses this accessor too. The standalone reader can still start from the seed.
The NUMS projection and archive lenses match their literal delimiters through `bmf.exact-end`.
BML uses Unicode scalar positions. Its terminal callback receives the current BMF
position, including when a choice retries.

## Words and leaves

```
node = "(" node { space node } ")"        a composite: its blueprint, then its children
     | "{" { name } "|" node "}"          a recipe, with a name for each of its arguments
     | "(" "let" { bind node } node ")"   parts given a name, then the body that uses them
     | "(" "if" { node node } node ")"    conditions and what each gives, then what is left
     | "(" node { sign node } ")"         a chain of binary operations, such as (a + b * c)
     | "[" node [ space hex ] "]"         a leaf of any blueprint, its bytes in hex
     | '"' bytes '"'                      text with \" for a quote, \\ a backslash, \n a line feed and \r a carriage return
     | [ "-" ] digits                     an int leaf
     | "0x" hex                           an int leaf, written in hexadecimal
     | digits "n"                         a nat leaf
     | "$" digits                         an argument by its number: $0 is (arg 0n)
     | name                               an argument by its name
     | name "." part                      a part of what a name of a known shape names: row.ints
     | "'" byte "'"                       the int of one byte: '(' is 40
     | "#" digits                         a catalogue entry by its number
     | word                               a catalogue entry by its word
bind = name [ ":" word ] | "$" digits        a name, and the shape of what it names
sign = "+" | "-" | "*" | "/" | "%" | "<" | "="     add sub mul div mod lt eq
space = one or more spaces, tabs or line ends
```

`(add 20 (mul 2 11))` is the node `(#46 [#4 14] (#48 [#4 02] [#4 0b]))`. A node written twice is
one node; nothing marks sharing, and nothing needs to.

Reading takes any of these forms. Showing chooses one for each node: the word when the entry has
one and `#N` when it has none, the number for an `int` of at most eight bytes, in hexadecimal
from 2 to the 28th up, and for a `nat` of at most seven, the name of an argument that has one and `$k` otherwise, braces for a recipe, the
quoted form for a text whose only control byte is the line end, the bracket form for every
other leaf, and the sign between its two children for an operation that has one. What fits in a hundred columns is shown on one line. So showing is total: every node
has a showing, and reading it gives back that node.

A view's layout is read too, because it is the second signal of where a form ends. The printer starts a
part on a new line two places past the indent of the form that holds it (four for a long `if`'s odd parts),
and the parts of one form that start lines share a column. So a part that starts a line at or left of where
its form's parts must stand, or left or right of its siblings, is refused as `nesting`: a closing
parenthesis left out or added. A refusal about where a form ends (`nesting`, `unclosed`, `trailing`,
`unexpected`, `if`, `infix`, `empty`, `let`) is the tuple of its word, the line and column where reading
stopped matching, and the opening line of the form it was in.

`lens/words.ck` binds `lens.words` to a list of `lens.lexeme` rows. Each names a word and its entry. A part can be a name alone or `(lens.part-type "name" kind)`. Both expose the name to the reader. Reflection also reads the declared kind. A word
is a row beside the node and no part of it: changing a word changes no id.
A new word gets a stable reference when minted. Keep it on rename. `make settle`
derives a separate snapshot of binding versions (see `spec/node-encoding.md`, section 4).
`make merge-nodes` reads each lexicon as literal data and merges by word. A surviving
word keeps its number, even if both sides proposed the same reassignment. The root
stays first. New words follow it in numeric order, then surviving rows in base order.
A duplicate word, a shared number or incompatible edits leave our file unchanged.
`make views` installs
the driver for merges and rebases. `lens/hands.ck` reports how entries were allocated.

`make binding-continuity` compares the prior lexicon with the current one.
A name present in both must keep its entry, even if every caller was
rewritten to match a new number. The check reports the name and both
numbers. It runs before reuse of a settled verdict. The comparison uses
`BASE` by default. For recovery from a coordinated rewrite, set
`IDENTITY_BASE` to the last revision with verified entries. Other checks
still compare against `BASE`. A source archive without Git history can
verify the current graph but cannot establish continuity with its parent.

The home lens reads through the BMF cursor. The half-open byte ranges in `lens.patterns`
separate words. A row of `lens.ops` gives a spelling, a two-hole template and its precedence.
For example, `>` fills the holes of `lt` in reverse order. Printing always uses the direct
spelling, so `a > b` means exactly `(b < a)`, including evaluation order.

A whole expression or recipe body may omit the outside parentheses. Within a call, group
an argument containing a sign. Separate signs from adjacent words with spaces. Multiplication,
division and remainder bind first, then addition and subtraction, then comparison, then
equality. Operators at the same precedence group to the left. The printer shows the grouping
explicitly, so `{n | n + 2 * 3}` comes back as `{n | (n + (2 * 3))}`.

## Names

An argument is a number in the node: `$0`, `$1`. A name is what a person calls it, and it is
kept beside the node (graph node 5.2.4).

- `{a b | (a + b)}` is the recipe `(recipe (add $0 $1))`. Inside the braces a is `$0` and b is
  `$1`. `{| x}` is a recipe whose arguments have no names.
- A recipe written inside another sees the outer names. `{x | (x + sum)}`, where sum is a name
  outside the braces, is the inner recipe closed over the outer arguments
  (`spec/core-operations.md`, entries 105 and 106): they come first among its arguments and x
  after them. It is closed only when it uses an outer name; `{x | (x * 2)}` in the same place
  is a plain recipe. A closed recipe is a value that `call` runs, not a recipe: `bind` takes a
  recipe, a lazy or a leaf, and binding a closed one faults `kind`, since the walker and every faster
  form run an entry's binding as a recipe entered on the arguments of the call alone. A recipe that
  holds a value loaded once is made from that value where it is loaded,
  `(bind e (join recipe (tuple (join quote (tuple v)))))`: each call answers v, and nothing reads it again. A name of its own that repeats an outer one hides it, and so does writing
  an argument by its number: then the recipe is read by itself, and an outer name it then uses is
  refused at the name that hid it (`shadow`), or at the number (`named`).
  A cached position belongs to one name, ordered scope and generation of name
  annotations. A miss searches the scope in order, including after a rollback.
- `(let sum (add a b) twice (mul sum 2) (tuple sum twice))` gives two parts a name, each seen by
  what comes after it. It is two nodes of entry 100, one inside the other
  (`spec/core-operations.md`): a new name takes the next argument number, so sum is `$2` and
  twice `$3` when the recipe has two arguments. A name that is already there is given its place
  again: `(let n (add n 1) ..)` hides the old n inside the let and nowhere else.
- A name is any word that is not in the lexicon and does not begin like a number, `$`, `#`, `'`
  or `-`. Where a place has a name, its number is refused, written `$k` or `(arg kn)`, so one text does
  not say one thing two ways; and showing gives the name wherever the place stands, however deep, never
  its number, which an edit that adds a place above it would move.

The names of a recipe's arguments and the name a let gives are rows keyed by that node: a list
whose first item is the node's content id. A file of nodes holds them after the node's records,
as records of their own (a file stored as a print holds them on its second line). Reading a file learns its rows; storing writes the rows of the names met, in
the order the node holds them. A node is its own records alone: giving a name, or another name,
changes no id. Where a stored name cannot be read back as it stands, because it has become a word or
would land on another number, showing refuses (`unshown`, with the names of that node) rather than
show the number: a `$k` in a view is a place, and a local added above it in an edit would move it to
another one with no sign. The name is changed where it is stored, or the word that hides it is minted
under another word. Before publishing, `make mint` checks new spellings against the local names
stored beside tracked nodes. A collision reports the spelling and source file and leaves the lexicon unchanged.

`(lens.name-in! binder language names)` registers another spelling with the same arity.
`(lens.names-in binder language)` answers that spelling or the home names. Select a view
with `(note lens.lexicon language)` and restore the home view with `(note lens.lexicon no)`.
The optional `lens.variants` record beside the home row holds the language and name lists.
Reading a file that lacks this record clears the alternatives for that binder.

## Shapes

A shape is an entry that is the blueprint of its instances, and it needs nothing new in the
core. `(bind emit.row {key body ints | (join emit.row (tuple key body ints))})` binds the entry
to a recipe that joins its arguments under it. The lens takes that recipe's names for the names
of the entry's parts.

A name may say what shape it names: `{mine:emit.row | ..}` or `(let mine:emit.row (child rows
k) ..)`. Then `mine.ints` is `(child mine 2 emit.row)`: the part is found when the text is read, so
reading a part by its name costs nothing when the program runs, and the stored node holds no
names. Showing gives `mine.ints` back wherever a part of a name with a shape is read by a
number that the shape has a name for. A name with a shape is refused (`name`) where one of its parts
written that way, `mine.ints`, is a word of the lexicon too: the text would say two things, and reading
takes neither. Its parts are the ones the shape has when the name is read, so a shape learned later in
the same text gives it none. A plain name that is a word of the lexicon is refused the same way, and
the refusal carries the place and the name: `(let up 2 up)` answers `fault ("name" 5 "up")`. The lexicon can name the parts of an entry as well: its
row for `let` is the word, the entry, and `place`, `value`, `body`, so `{x:let | x.value}`
reads the value of a let node. An entry that only names parts, with no meaning of its own, is
an interface: `emit.two` names `left` and `right` for any operation of two. Both `{vf:form.values | vf.vector}` and
`{vf::form.values | vf.vector}` read `(child vf 10 form.values)`. A different blueprint faults.
For a list on the wire, `{x:!rest.read-parts | x.path}` resolves the name through the declared parts and checks the list blueprint.

For a structural interface shared by different blueprints, `{x:?emit.two | x.left}` explicitly
asks for a positional read. Previously stored reads keep their original semantics. The allocator of
`form/compile.aarch64.ck` reads the places of its rooms' records that way. The shape is written into the name as it is stored
beside the node (`mine:emit.row`), so the names stored after the node carry it.

## Rows

A row is two shapes with holes: the surface a person writes and the core it stands for.
`lens/rows.ck` binds `lens.rows` to the list of them, written in this lens:

| surface | core |
| --- | --- |
| `(if c a b)` | `(choice (seq (cut (need c)) a) b)`; `(if c a d b e)` is `(if c a (if d b e))`, and so on for any number |
| `(first x)` | `(choice (cut x))` |
| `(when c x)` | `(seq (need c) x)` |
| `(not x)` | `(eq x no)` |
| `(tuple a..)` | `(join list (all (choice a..)))`, a list of what a.. answer |

A hole is `(hole k)`; `(rest k)` holds every child from its place on, and a shape may have one.
One matcher runs a row both ways. Reading lowers: where a node has a row's surface shape, the core
shape is built from what the holes held, and those are lowered in turn. Showing raises, with the
two shapes changed over. The first row that fits is used, and what is under a `quote` is data and
is left as it is. No printer is written for a row: adding a row to the list is all it takes for
the lens to read it and to show it.

The surface words are catalogue entries. When the lens loads it checks that each row is two
shapes, and binds each surface word to lower itself where the walker meets it: a node that was
never lowered still runs, more slowly, and lowering ahead of time is a saving and not a need.
Without the lens loaded such a node faults `unbound`, naming its word, as any entry with no binding does.

A `tuple` gathers what its parts answer, and a part that answers nothing, or fails, gives none, and a
part that answers twice gives two: right for a search, wrong for a record. So where `(join k (tuple a..))`
builds a record, the lens refuses a part that can answer nothing or more than once (`record`), at the
part; and where a `seq` throws away the answer of a part that
is not its last, it refuses a part whose operation `form/operations.ck` marks `op.reads` and that can
answer nothing (`discarded`), at the part: it changes nothing, so its answer, perhaps a nothing, is all it
has. What can answer nothing is said by `lens.answers` in `lens/rows.ck`: a row is a word and the places
its answer comes from (`(list if 1 2)`, `(list seq -1)` for the last), and a word with no places may give
none: the tests (`need`, `when`), and the reads that answer nothing at the edge of what they read
(`child`, `byte`, `held`, `file`, `read` and the rest). A `choice` is judged by its last alternative, and
by a read before it, since a nothing stops a choice where it is; an `if` whose answer is its own test,
`(if raw raw (fault ..))`, answers that test only where it held. Any other operation can answer nothing
when one of its parts can: the edges of a number (a sum past 2^63, a divisor of zero) are the number's
and are not judged here. A part read by its name (`x.end`), by its place with the record's blueprint
(`(child x 1 lens.pair)`, which faults rather than answers nothing), or over the range of its own count
(`(child x (range 1 (count x)))`) never answers nothing.

What can answer more than once is said the same way. A `range` gives many (its row in `lens.answers` has
the kind `lens.many`), and so does a `choice` of more than one alternative, unless every alternative but
the last commits with a cut, `(choice (seq (cut (need c)) a) b)`, so that it gives one alternative's answers.
Any other operation gives many when one of its parts does, since it runs once for each answer of that
part: a `let` over a `choice`, a `when` whose test is one, a call of a recipe whose body gives many, and
what is done to each part of a spread, `(count (child x (range 1 (count x))))`. A read of a range of a
node's parts written as the part itself, `(join k (tuple a (child x (range 1 (count x)))))`, is a splice:
it gives those parts, the way `(rest k)` does in a row, which is what it was written for, and only a
nothing is judged there. `lens.once` in `lens/rows.ck` names the places taken once: every
part of `all` and `tuple`, which gather, of `first`, `cut` and `outcome`, which take the first answer, and of `quote`,
`recipe` and `lazy`, which do not run theirs; and an `if`'s test, place 0, since the `if` commits to its
first answer. A name is one value: what answers many is the `let` that binds it.

A name is judged by what it was bound to: reading carries each `let`'s binding with its place, so in
`(let v (child x 9) (join k (tuple v)))` the part `v` is refused, and so is a recipe that closes over it,
since a closed recipe takes every outer place and a nothing among them leaves no recipe. A part that can
answer nothing is tested where it is bound (`(let raw (file path) (if raw raw (fault ..)))`, or a read
with the record's blueprint). A recipe's argument is a value: what it holds is its caller's.

A call is judged by what is known of its callee. A recipe the same text binds, `(bind f {..})`, is judged
by its body, wherever the bind stands, and an entry the text binds more than once by every body it is
given, since a call may meet any of them. A recipe closed over outer names is judged by its own body: the
places it takes from outside are values there, since a closure over a part that answered nothing is never
made. The judgements are made when the whole text is read, after each such recipe's answer has settled (it
can answer nothing, or many, when its body can, through the calls it makes in turn). Any other call is a
value. A function of a component package is declared to answer its kind and fails where it has none, and
an entry bound in another file, or bound in this one to what is not written as a recipe, cannot be known
when the text is read, nor which binding a call meets where another file binds the entry too; the kinds
the solver infers (`nums/kinds.ck`) do not say it either, since a part that may answer nothing is not a
kind there (`spec/kinds.md`).

## Refusals

Text the lens cannot read is a fault, and its reason says what and where: a word and the place as
a count of bytes from the start. `(add 1 (mull 2 3))` faults with
`(list "unknown-word" (list 8 "mull"))`. The words are `unknown-word`, `unclosed`, `empty`,
`odd-hex`, `too-large`, `number`, `char`, `unexpected`, `trailing`, `name` for a name that is a
word, is written twice or cannot be one, or whose shape gives it a part that reads as a word, `named` for the number of a place that has a name, `shadow` for a recipe's own name that hides an
outer one the recipe uses, at that name, `record` for a part of a record that can answer nothing or more than once,
`discarded` for a read whose answer a `seq` throws away, `let`
for a let with nothing to bind, `if` for an if of several conditions with nothing left at its end, `infix` for a sign between more than two, `row` for a row whose two shapes do not hold the same holes, and
`refused` when the encoding refuses the node that was written. Showing refuses only `unshown`, above.

## Using it

```bash
./ck text lens/to-words.ck lens/all.ck < ground/check.ck
```

shows a stored node, with the names its file holds.

```bash
./ck text lens/to-nodes.ck lens/all.ck < words.txt > node.ck
```

reads what was written and gives what to store: the node as records, and after them, as records
too, the names when there are any. `./ck text lens/to-print.ck < node.ck` is its canonical print. Two
changes to one stored file are merged by `make merge-nodes`: through their views, the base, ours and theirs shown with
`lens/to-words.ck`, joined by `git merge-file`, and the result read back with `lens/to-nodes.ck`. The lexicon is not
merged by its view, which shows a number by the word it names in the tree that reads it: `lens/merge-words.ck` merges
its words, takes what each side changed and names the words that cannot both stand. Write to a new file: the shell empties the file it writes before `ck`
reads anything. `lens/all.ck` evaluates the three files of the lens. Inside a program, after
`(step (read (file "lens/all.ck")))`, `(lens.read t)` answers the node a text leaf shows,
`(lens.show x)` the one-line text of x, `(lens.lower x)` and `(lens.raise x)` run the rows,
`(lens.stored raw)` reads the stored records and learns their names; `(lens.to-store x)`
writes those records. At a text protocol boundary, `./ck text lens/to-canonical.ck lens/all.ck`
converts words to the canonical print and its optional line of names. Its inverse,
`./ck text lens/show-canonical.ck lens/all.ck`, renders a canonical protocol value as words.
A standalone catalogue entry such as `yes` prints as `#33`; it has no record of its own.

For a protocol that exchanges canonical text, the two text lenses preserve the
value and its optional line of names. This also works for a single catalogue
entry such as `yes`, whose canonical print is `#33`.

```sh
printf %s '{left right | (left + right)}' |
  ./ck text lens/to-canonical.ck lens/all.ck |
  ./ck text lens/show-canonical.ck lens/all.ck
```

## How it is known

- The lens shows its own definition through its own rows and with its own names, and reads that
  text back to the file it is stored as, byte for byte, the node and its names. It was brought into being
  once by a substitution of numbers for words; since then its source is its own showing. Names
  were read by a second lens written in the first, and its own arguments were then named without
  one byte of its node changing.
- `ground/lens-round-trip.ck`, written in the lens, shows, reads and stores again the files a start noted,
  every stored node file under the tree as `make ground-files` runs it, part by part: none differs, its node or its names; and for each, the node read
  back from the records `bin.write` makes of it is the same node, and writing it again gives the
  same bytes.

## Readings of a human utterance

`lens/participation-views.ck` holds a bounded English and Indonesian vocabulary of speakers,
listeners and actions. For “We may share”, the reader varies both who “we” includes and
whether “may” expresses permission or possibility. It retains the complete source, each
meaning and its first target wording. A final period is accepted on these clauses.
An explicitly permissive reading renders in English as “We have permission to share”.
A known source meaning survives a missing target wording or an unsupported target language.
A reader who chooses one interpretation can refer to its complete node. Permission to send
the wording is a separate offer to the recipient's port. An explicit model request through
this same command preserves grammar readings alongside owned free-text candidates.
[Local translation and owned corrections](translation.md)

`circle/turns.ck` keeps an original utterance, its participants and the candidate readings in
an immutable statement. Each new turn names its predecessor. A listener can propose a reading,
the speaker can correct it, and either role can explicitly refuse or choose silence.
`satsang.position` retrieves the named participant's latest turn. `satsang.selected` retrieves
the speaker's correction even after the listener disagrees. An absent turn has no recorded
stance. A request against an earlier or divergent head is stale. Use a distinct circle identity
for an independently intended episode with the same opening. `ground/circle-turns.ck` exercises
these choices through both language directions; `make check-held-back` carries them across
processes and checks the independently granted delivery.

The same check runs a small ordered decision through the native component runtime and the
Python writer. On hosts with Python 3, three executable examples exercise the emitted function.
An empty proposal returns its first applicable answer before any later branch reads a field.

## Limits

- A part is read by name only from a name, not from an expression, and only where the shape's
  constructor was read before in the same reading. Nothing checks that what a name is given
  has the shape it says.
- A recipe closes over the outer names only where every outer argument has a name. In a recipe
  whose arguments have no names, or at the top of a program, the first name a let gives takes
  `$0`. A closed recipe takes every outer place before its own arguments.
- A binder has one spelling per lens. Identical binders within a lens share that spelling.
- A row's hole may stand only once on each side; a shape with the same hole twice is not checked.
- Every row is tried at every node. Words are found through cells, indexed once when the lens loads.
- The observer prints words from a table of its own in C, not from these rows, and shows no names.
- Which numbers a module's entries take is a convention of the lexicon: the engine's own
  definitions take package 16 (`spec/nums.md`).
