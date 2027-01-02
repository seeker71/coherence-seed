# Node encoding, version 1

This fixes what a node is as bytes, what its identity is, how it is written as text, and which
nodes exist before any other. It is meant to be enough to write a reader from this page alone.
`spec/node-vectors.ck` holds the conformance vectors as a node, and `ground/vectors.ck`, a program in
form, holds the readers to them through the operations read, print, id, encode and decode: the bootstrap's reader
of stored records, and the reader and printer of the print written in form (`form/read.ck`, `form/print.ck`). Where
the page, the vectors and a reader disagree, this page is right and the others are wrong.

Design nodes this stands on: 5.1.1, 5.1.4, 5.1.5, 5.2.2, 5.2.4, 5.2.8, 5.3.4. Choices made here that
those nodes left open are listed under "Choices" at the end.

## 1. A node

A node is one of two things:

- a **leaf**: a blueprint and a string of zero or more bytes;
- a **composite**: a blueprint and an ordered list of zero or more children.

A blueprint is a node. A child is a node. Nothing else is in a node: no name, no position, no
state, no length field.

## 2. Canonical bytes

```
leaf       00 | blueprint id (32 bytes) | the leaf's bytes
composite  01 | blueprint id (32 bytes) | child id (32 bytes), one per child, in order
```

The first byte is the kind. Any other first byte is refused; 02 to ff are kept for later versions.

## 3. Identity

A node's **content id** is the SHA-256 (FIPS 180-4) of its canonical bytes: 32 bytes.

The id of 32 zero bytes names **nothing**. It is not the id of a node. It may stand in the
blueprint position of exactly one node, the root (section 4), and never in a child position.

Two nodes are the same node exactly when their canonical bytes are equal.

An id names a node while something holds that node. Asking for an id (`id`, `encode`) keeps
nothing: when nothing else holds the node, it is given back like any other, on a fail, at a
round of a loop and when the store collects, walked and compiled alike. A read through an id
after that answers nothing: `decode` of bytes that name a given-back node refuses them with
`unknown` (section 7), a node asked by id from outside the run is not found, and code that names
a node by id keeps it for as long as the code is kept. A program that needs a node later holds
the node, in a cell, a binding or a value it carries, and not its id (graph node 5.2.8).

## 4. The catalogue

The **root** is the leaf with blueprint nothing and no bytes: the 33 bytes `00` then 32 zero
bytes. It is catalogue entry 0.

**Catalogue entry N**, for N from 1 to 9,223,372,036,854,775,807 (2^63 − 1), is the leaf whose
blueprint is the root and whose bytes are N as a `nat` (section 5), so one to eight bytes. Any
other leaf whose blueprint is the root is refused. The root is the blueprint of no composite.

An entry's content is its number. Its name is a row in a lens table beside the nodes, so a name
can change, and a new entry can be named, without changing any id. The names of version 1:

| N | name | a node with this blueprint is |
| --- | --- | --- |
| 0 | root | a catalogue entry |
| 1 | bytes | a leaf of any bytes |
| 2 | text | a leaf of well-formed UTF-8 |
| 3 | nat | a leaf: an unsigned integer |
| 4 | int | a leaf: a signed integer |
| 5, 6, 7, 8 | u8, u16, u32, u64 | a leaf of exactly 1, 2, 4, 8 bytes |
| 9, 10, 11, 12 | i8, i16, i32, i64 | a leaf of exactly 1, 2, 4, 8 bytes |
| 13, 14 | f32, f64 | a leaf of exactly 4, 8 bytes |
| 16 | list | a composite of any children |
| 15, 17 to 31 | (kept) | refused in version 1 |
| 32 and above | (unnamed) | any leaf or any composite |

Entries 32 and above are where the core operations are named (`spec/core-operations.md`). Naming
one adds a lens row and no rule, so no node written under version 1 becomes malformed.

A node whose blueprint is not a catalogue entry is any leaf or any composite.

**Stable references.** Below 128 an entry is declared by the bootstrap or the encoding.
Numbers from 2^56 to 2^62 (exclusive) are packed coordinates. Existing definitions retain
their assigned numbers, including the high range originally allocated from content.
`make mint` allocates a new entry from the first six bytes of the initial word's text id
plus 2^48. Allocation refuses a collision. Keep that number on rename. Editing a body
does not change the entry, and two entries may have identical bodies.

**Binding versions.** `make settle` reconstructs the numeric environment for SETTLED and
PACKAGES and publishes it locally as `.ck-bindings` after checking its rows and lexicon.
The snapshot is regenerable. Each `nums.binding-version` records the stable entry, the
full id of its active recipe, the full dependency digest from `form/content-name.ck`,
direct and quoted references and whether the manifest binds distinct bodies to
the entry. The dependency digest accounts for recursive groups.

Manifest entries follow their last occurrence in the source list. The snapshot
then includes imported definitions in depth-first order of first call, once per
entry. This lets a reader follow every call that contributed to a digest, even
when it crosses a file loaded by a step. A quotation names the entry alone and
does not pull its implementation into the graph. During derivation, both hosts
load the x86 translator at the same point in NUMS initialization. This keeps
its argument checks and their dependencies consistent. Execution still selects
the compiler for the running processor. Host loading order does not
enter the environment id. This id does not prove that a replacement satisfies
a contract or authorize its execution.

Within a running process, Form remembers each binding and the references
that entered its digest. When bindings change, it compares those inputs and
walks the reverse references from changed entries. It clears a visited entry
before following its callers, so cycles terminate. The next lookup rebuilds
the affected recursive groups. A quoted reference keeps its number. A
trailed marker distinguishes the current view from one undone by backtracking.
Each enumeration computes positions relative to its requested starting point.

Save the snapshot before an edit, run `make settle` again and use
`make -s binding-delta BEFORE=path` to inspect additions, removals, body edits,
dependency changes and changes of edges. Both snapshots must contain every
called definition. Regenerate an incomplete snapshot from its source revision
with the current derivation. A changed dependency digest alone cannot
decide whether a particular compiled caller needs to be rebuilt. The answer depends
on what its compiler consumed. `make identity-replay` exercises a NUMS argument-slot
edit in a private tree and compares the delta with the two views and the bytes of
all other tracked files.

`make identity-audit` exercises a clean tracked revision on a Mac with both
processor runners. The printed directory keeps the revision, a status log,
replay and installation results, an incremental compilation CSV, and native
and translated checks. The environment check compares the entire binary
snapshot on the two processors, including dependency lists in order. A
missing runner leaves that comparison incomplete. A successful run seals
the files with a SHA-256 manifest. `make bench-installations` installs each
package twice and compares both sets of plans with fresh compilation.
After timing, it derives the first occurrence of each full function content
ID across the run and checks exactly which positions compiled. The
audit requires the same packages and body counts as the incremental run
and no new compilations on the second installation. Installation timings
include checking and binding the declarations.

The runtime comparison captures the outcome of each batch before consuming
answers. A negative fixture names the expected fault and its payload and
checks every invocation. Missing dependencies and unlisted faults fail the
comparison. The audit tracks the original fixture cohort separately from
the editor, document, Git and transport packages and checks every package
against the incremental inventory. The TLS byte scan uses the walked
implementation so both compilers exercise the same Form dependency. The
comparison retains the earlier call with an extra argument and checks the
declared one-argument call against the same expected position.

`make bench-revision-edits` edits each function and method separately.
It wraps the original return value in a true branch with a distinct unreachable
fault, preserving the signature. For each installation it checks the published
declaration and history digest, compares the plans with independent lowering
and requires exactly the edited position to compile. Restoring the original
package must restore its plans and declaration with no compilation and publish
the rollback digest. The audit matches these rows to the incremental inventory.
To check every intermediate plan and compilation position too, run
`{ printf '**'; git ls-files '*.ck'; } | CK_NO_BOOT=1 CK_IMAGES= ./ck text ground/nums-incremental-measure.ck`.
Run the full and deep repository gates separately.

## 5. Leaf rules

All integers and floats are little-endian.

- **nat**: the shortest little-endian bytes of the number. Zero is the empty string. The last
  byte is never `00`.
- **int**: the shortest little-endian two's-complement bytes. Zero is the empty string. Refused:
  a last byte of `00` when it is the only byte or the byte before it has its top bit clear; a last
  byte of `ff` when there is a byte before it with its top bit set.
- **u8 to i64**: exactly the stated width.
- **f32, f64**: IEEE 754 binary32 and binary64. Negative zero is its own value. The only NaN is
  the quiet one with a clear sign and an empty payload: `00 00 c0 7f` and
  `00 00 00 00 00 00 f8 7f`. Any other NaN is refused.
- **text**: UTF-8 with no overlong form, no surrogate (U+D800 to U+DFFF) and nothing above
  U+10FFFF. No normalisation is applied: two spellings of one visible character are two leaves.

## 6. The canonical print

Every node has exactly one printed form. It is ASCII.

```
node = "#" number                  catalogue entry
     | "^" number                  the node opened k-th in this print, counting from 0
     | "[" node [ " " hex ] "]"    leaf: blueprint, then bytes
     | "(" node *( " " node ) ")"  composite: blueprint, then children
number = "0" | a digit 1-9 followed by digits; at most 9223372036854775807
hex    = one or more pairs of 0-9 a-f
```

Rules that make it canonical:

1. One space between items and no other white space. A print ends where the text ends or at a
   line feed. A file of nodes is stored as records (section 8), and the names a lens keeps for
   parts of the node (`spec/lens.md`) lie beside it as records of their own; the bootstrap reads
   only records, and the print is read and written in form.
2. A catalogue entry is always written `#N` and never as a leaf in brackets.
3. Each `[` and each `(` opens a node and gives it the next number, starting at 0. `#N` and `^k`
   open nothing.
4. A node that is not a catalogue entry is written in full the first time it appears, reading
   left to right, and as `^k` every time after, where k is the number it was given.
5. `^k` may name only a node whose closing bracket has already been read.
6. A leaf with no bytes is written with no space: `[#1]`.

A reader refuses text that breaks any of these, so reading and printing are inverse: a printed
node reads back to the same node, and accepted text prints back to the same text.

A reader goes through the text once, left to right, and stops at the first fault it meets. A
number is read to its last digit before it is used, so `^00` is outside the grammar whatever `^0`
would name. A node is checked when its closing bracket is read: first its bytes against section 7,
then rule 2, then rule 4. Text that leaves the grammar only after such a fault is refused for that
fault: `(#16 [#3 00] x)` is refused as `minimal`.

The print has no forms of its own beyond these four. Nobody writes in it except to bring the
first seed into being.

## 7. Refusals

A reader names the first rule broken. For a node's bytes that is the first in the order of this
table. The vectors use these words:

| word | meaning |
| --- | --- |
| `short` | fewer than 33 bytes |
| `kind` | first byte is not 00 or 01 |
| `nothing-blueprint` | blueprint is nothing and the node is not the root |
| `child-length` | a composite's bytes after the blueprint are not a multiple of 32 |
| `nothing-child` | a child id is nothing |
| `unknown` | the blueprint id or a child id is the id of no node the reader holds |
| `leaf-only` | a composite under the root or under entries 1 to 14 |
| `composite-only` | a leaf under entry 16 |
| `kept` | a node under entry 15 or 17 to 31 |
| `ordinal` | a leaf under the root that is not a nat from 1 to 2^63 − 1 |
| `width` | a fixed-width leaf of the wrong length |
| `minimal` | a nat or int that is not the shortest form |
| `utf8` | text that is not well-formed UTF-8 |
| `nan` | a NaN other than the one allowed |
| `syntax` | text outside the grammar of section 6 |
| `not-canonical` | text inside the grammar that breaks rule 2 or 4 |
| `forward` | `^k` naming a node not yet closed or never opened |

Sixteen of these depend only on the bytes or the text at hand. `unknown` depends on what the reader
holds: a reader that takes nodes in from bytes keeps each one it accepts, and can place a node
only under a blueprint and over children it already has. It holds the root and entries 1 to 31
from the start, and may hold more; the bootstrap starts with entries 0 to 99. A node read from
text is never `unknown`, because its blueprint and children are written before it closes.

## 8. Stored nodes

A node file can hold its node as records instead of a print. The records are content, not a
region's pages, so they stand across layouts and catalogues. Little-endian throughout:

| Bytes | What |
| --- | --- |
| 8 | `CKNODES` and a line end |
| 4 | the format word, 1 |
| 4 | how many records |
| 4 | how many bytes the records take |
| each record | its kind (0 a leaf, 1 a composite) in one byte, its blueprint in 4, how many parts in 4, then that many bytes, or that many parts of 4 bytes each |

A blueprint or a part is a number: an entry of the catalogue below 128 (0 is the root), or 128
more than the place of an earlier record. Every other node is a record, an entry from 128 up too
(a leaf of blueprint root), and each is written once, after its blueprint and its parts. The last
record is the node. What follows the records lies beside the node and is no part of it, as the
second line of a print is. A reader refuses a part that names no earlier record (`forward`), a
record that is a catalogue entry below 128 or one met before (`not-canonical`), a kind above 1
(`kind`), records that run past their bytes or a format word that is not 1 (`short`), and bytes
left between the last record and the count (`trailing`); a record the encoding refuses is refused
for that rule.

The bootstrap reads them by making each record through the store, which finds equal content, so
reading needs no id and no hash: the ids are taken when asked for. `form/nodes.ck` writes them:
`(bin.write x)` is the bytes of x stored, and `(bin.read raw)` reads them again in Form, for a
program that binds entry 76 to the reader in form (`form/read.ck` hands it records); it trusts
well-formed records and refuses nothing, so the refusals above are the bootstrap's reader's alone. For every stored file, the node read from its print and
the node read from the bytes `bin.write` makes of it are one node, and writing that node again
gives the same bytes (`ground/lens-round-trip.ck`).

## Choices

Made here, neither held as guidance nor measured. Each can be reopened; changing any changes ids.

- **SHA-256 as the content id.** Version one uses all 256 bits of the digest across stores.
  Inside a live store a hash selects candidates and exact content decides equality.
  A handle names a location in that store.
- **A kind byte and no length.** The hash covers the whole message, so a length adds nothing to
  identity. A store frames its records itself.
- **Child ids, not child bytes.** A node's bytes stay small whatever it holds, and a reader can
  check one node without its children.
- **Catalogue entries are numbers under one root.** The numeric space is the root; a symbol is a
  row beside it. The numbers are fixed by this page, not by arrival order.
- **Entries up to 2^63 − 1.** The catalogue of `spec/nums.md` packs a coordinate, package,
  level, type and instance, into one number of 64 bits. Below 2^63 a signed machine word holds
  every entry, so the walker, emitted code and integer arithmetic in form read one as a number.
- **Little-endian throughout.** Both first targets are little-endian and frozen nodes are read
  where they lie (5.7.1).
- **Both sized and unsized integers are seeded.** Which one arithmetic uses is question 6.1.11
  and is not decided here.
- **Sharing is written as `^k`.** Without it a node that names one child twice doubles its print
  at every level; the 2026-11-05 carrier measured that limit (3.13.2.11).
- **Text is not normalised.** Normalising would make the encoding depend on a Unicode version.

## Limits

- Two readers hold the vectors: the bootstrap's, and one written in form and kept as nodes:
  `form/read.ck` and `form/print.ck` for the print, `form/id.ck` for the canonical bytes and the
  id, `form/decode.ck` for the bytes. Both are by the hand that wrote this page. The ids in the
  vectors were checked against the system's `shasum`, and so was the SHA-256 written in form.
- The reader in form checks every rule itself; a node is then made by the
  bootstrap's `pack` or `join`, which is the store and not a reader.
- The id in form is slow: about a tenth of a millisecond for each node on the walker, where the
  bootstrap's takes far less. It holds the vectors; it is not what runs every day.
