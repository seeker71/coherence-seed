# SQLite files

The component packages in [`sqlite/`](../sqlite) read and write the files of SQLite. No library stands behind them:
the pages, the trees, the records, the locks and the journal are Form's own, and sqlite3 opens the same files.
This is the layer below queries: tables, rows and indexes. `sqlite/questions.ck` asks a file typed queries, and
[`queries.md`](queries.md) tells how; `data/all.ck` loads it.

`sqlite/all.ck` loads the packages. `sqlite/quick.ck` loads them too and, on AArch64, compiles the four steps that a scan,
a seek and a split of a page spend their time in; the answers are the same. Load either at the top level of a program, so
that it is saved with the program's start and the host's door is opened after it ([`queries.md`](queries.md)).

| Package | Holds |
| --- | --- |
| `pages` | the header, the locks and a bounded store of pages |
| `fractions`, `values` | fractions and their text, records, serial types, affinities, collations |
| `journal` | reading, `begin`, `commit`, `rollback`, a cut transaction taken back, a write-ahead log read |
| `trees` | the b-trees, first to last, last to first and by key |
| `schema` | the statements of the schema, parsed through the BMF cursor into tables, columns, indexes, links and checks |
| `balance` | entries put in and taken out, pages split, joined, given and freed |
| `tables` | `open`, `create`, `close`, `scan`, `row-numbered`, `seek`, `next-entry`, `row-found`, `row-keyed` |
| `changes` | `create-table`, `create-index`, `insert`, `update`, `delete` |

The cut follows what each part needs to know: a reader of files loads no writer, and a query engine needs `tables` and `changes` only.

## Reading and changing

```
(let none (quote (b.missing))
     base (sqlite.open "people.db" yes 1000)
     open (sqlite.begin base)
     person (sqlite.table-named base "person")
     number (sqlite.insert base person (tuple none "Ada" 1815))
     kept (sqlite.commit base)
  (sqlite.close base))
```

A scan answers the rows of one page at a time (`rows-here`, then `beyond`). A `seek` stands at the first entry of an index that
does not come before a key, or after all that begin with it; the key may have fewer values than the index has parts.

A value a database keeps is `sqlite.stored`, one union: a whole number, a fraction, a text, bytes or nothing. Nothing is
`b.missing`, and it also stands wherever a place, a row or a default may be missing; `no` is an answer to a question and never a
missing value. What can be refused says so in its kind: `insert` answers `sqlite.insert-answer`, which is a number, yes or a
`sqlite.refusal`. These kinds are tested where a function is entered and where it answers. A list is tested to be a list, its
members when they are used. The seven steps a compiled scan is made of declare no result, since the compiler takes a tested result only where
it can prove it. A column a statement leaves out is `sqlite.unsaid`, and its default takes the place.

A constraint that would be broken is an answer: a `sqlite.refusal` with a code (`unique`, `key`, `null`, `kind`, `link`), words and what it is about,
and the row is not touched. A damaged file, a lock held elsewhere, a step out of order or a request that is not covered throws a refusal.

A change goes into the pages kept in memory. `commit` writes the old pages to the rollback journal and waits until they are kept, takes the whole
lock, writes the new pages, waits again, and removes the journal; that removal is the moment the change stands. When another
program is reading, `commit` answers that the file is busy and the change stays open to be tried again; `commit-or-give-up`
puts it back instead. Whoever opens
the file after a cut, here or in sqlite3, puts the old pages back. The locks are the byte ranges sqlite3 uses.

## How it is known

`ground/sqlite.ck` reads a file sqlite3 made, kept in it as bytes, writes one of its own, and takes back a change cut halfway.
Beyond it, these were compared by hand with sqlite3 3.51 in a session on macOS, and no target repeats them:

- files of page sizes 512 to 65,536, in UTF-8 and UTF-16, with a log and with auto vacuum, read row for row;
- random inserts, updates and deletes, row for row, with `integrity_check` on every file;
- every stop between the writes and syncs of a transaction, also with writes no sync covered lost or torn: sqlite3 and this engine
  found the old rows or the new ones, each from journals of the other as well;
- readers and writers of both at one file, each refused while the other holds the lock;
- 9,000 files with octets changed at random, read or written: each was read, or refused with a reason. Those that sqlite3 still finds sound
  were read row for row and were sound after the writes;
- 890 CREATE TABLE and 93 CREATE INDEX statements, sound and not: none is taken here that sqlite3 cannot read;
- random changes to tables linked in five ways, step by step beside sqlite3 with `foreign_keys` on;
- two writers of sqlite3, one of this engine and readers of both moving amounts in one file, whose total stayed.

## What is not covered

- A file with a write-ahead log or with auto vacuum is read; a change to it is refused.
- A table with a check, a trigger, a generated column, a conflict clause, or an index over an expression or some of its rows is read;
  a change to its rows is refused, since what would be left undone is not worked out here. A default that is an expression is refused where it is needed.
- A foreign key is held at every insert, update and delete, as sqlite3 does when `foreign_keys` is on: a row points to one that is there,
  and a row that others point to stays. One that is DEFERRED is held at once as well. Where the other rows would have to be deleted or changed
  (CASCADE, SET NULL, SET DEFAULT), the change is refused.
- `create-table` takes what it understands and refuses the rest: a check, a generated column, a conflict clause, a key over an expression,
  a default that is an expression, an option after the columns that it does not know. Words sqlite3 cannot read would close the file to it.
- A text that is not sound in the encoding of the database is refused, where sqlite3 hands it on as it is.
- Views and triggers are known by name. There is no `DROP`, `ALTER` or `VACUUM`, and no virtual table.
- A new row number after the greatest there can be is refused as `full`; sqlite3 tries others at random.
- A text that writes a fraction becomes the nearest one; sqlite3 3.51 is at times one step beside it.
- A fraction put into a text column is written with 15 digits, as sqlite3 3.51 does; 3.54 writes up to 17.
- One process opens a file once at a time: the system's locks belong to the process and would be lost when either is closed.
- The locks and file flags of Linux are rows that have not run on a Linux host. Windows has none.
