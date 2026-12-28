# One query for any database

A query is a tree made with `data/table.ck`; how it reads is told in [`network.md`](network.md), "Tables, queries and
rows". It says nothing of a database. A database is a class that takes part in the interface `table.backend`:

- `table.prepare` takes a question and makes it ready. What the database cannot do is refused here, by name.
- `table.rows` takes a question that is ready, with the values it asks for, and gives rows as objects of its class.

Three classes stand behind it, and the same query goes to each of them:

| Class | Package | What it does |
| --- | --- | --- |
| `postgres.database` | `data/postgres.ck` | writes the query as SQL and lets the server answer |
| `sqlite.database` | `sqlite/questions.ck` | walks the query over the trees of a SQLite file |
| `answer.lists` | `data/answers.ck` | walks the query over lists in memory |

```
(seq
  (step (read (file "data/all.ck")))
  (part.load (read (file "ground/query-package.ck")))
  (let
    opened (sqlite.open "garden.db" no 1000)
    garden-file (join sqlite.database (tuple opened))
    height (quote (b.member-ref garden.plant garden.height))
    tall (table.where (table.rows-of (garden.plants)) (table.above height 10))
    rows (table.answers garden-file (table.question-of "tall" tall) (tuple) (tuple))
    done (sqlite.close opened)
    rows))
```

A server is given as `(postgres.database-at link "public")`, where `link` is what `network.linked` gives, and lists as
an `answer.lists` of `answer.shelf`. Nothing else in the program changes.

`data/all.ck` puts the packages into one layer. A method sees the names that its caller sees, so a method of a
package loaded in a later layer than its caller does not find its own functions.

Load it at the top level of the program, as above. The packages are then part of the program's start: they are saved
once, later runs go on from there, and what those runs walk most is compiled. The host's door opens after the start. A
program that loads the packages later has the door opened as they load, and loads them on every run. Loaded while a
choice is open, they leave the door shut, since nothing done to the host can be put back: the program opens it with
`(step (held after))` once the choice is over.

The classes and tables of a query need not be written by hand: `make types` makes them from a database
([`types.md`](types.md)), and the table of a class with annotations follows from them ([`annotations.md`](annotations.md), "Tables").

## What a query knows

The class of the rows goes with a query from its table to its answer:

| Kind | What it is |
| --- | --- |
| `Table<T>` | the table whose rows are of the class `T` |
| `Select<T>` | a query that gives rows of `T`. `where`, `order-by`, `limit` and `offset` keep the `T`; `extended`, `gathered`, `drawn`, `paired` and `unfolded` name the class they give |
| `Question<T>`, `Prepared<T>` | a query with its name, and the same made ready for one database |
| `Field<T, V>` | a member of `T` whose kind is `V`: `(b.member-ref garden.plant garden.bed)` in the nodes, `Plant.bed` in a view |
| `Reference<L, R>` | a foreign key from `L` to `R`: `followed`, `referring`, `followed-from`, `referring-to` and `matched` give queries and a condition from it ([`types.md`](types.md), "Foreign keys") |
| `Expression<T, V>` | something worked out for a row of `T`, of the kind `V`. A condition has the kind `Bool` |

`rows` gives a `List<T>`. In the nodes a kind is written `(b.instance table.select (list garden.plant))`; a call need not say its
kinds, they follow from what it is given.

In BML a condition reads as in the language itself, `Plant.bed == "south" && Plant.seeds > 3`. In Python it has `&`, `|` and `~`,
since `and` cannot be given a meaning there, and in C#, Java and TypeScript it is a call, `and(equals(..), above(..))`: a C# record has
its own `==`, which answers whether two members are the same one. The signs are rows of each language, `write.operated`. The reader gives the
same nodes back from all five. A comparison between two parameters stays a call everywhere: with the sign it would read as a plain comparison.

What does not fit is refused twice. The kind solver names it without running anything ([`kinds.md`](kinds.md), "Conflicts"), and the
function that is called refuses it when the query is made: `Plant.bed == 7`, a condition over another class, an order by a member of
another class, a column whose kind is not its member's.

In C# the compiler itself refuses a column whose kind is not its member's: `Column("bed", Plant.BED, TEXT_KIND)` does not build where
`Bed` is a whole number. The two sides of a comparison are each written as any value there, so a wrong one is refused when the query is
made. The package check compiles the C# of every package, with classes `make types` wrote, on the runtime `nums/runtime-text.ck` writes
(`Form.cs`), and compares the statements of `network/queries.ck` with the ones Form makes. A member that can be missing has the kind of
what it holds there, `Field<Plant, long>`, and a list of members of any kind is a list of `Field<Plant>`.

`data/table.ck` holds these kinds, and `data/plan.ck` the plain tree under them that the databases read.

## Two queries side by side

`paired` puts the rows of two queries beside each other where a condition holds. `left-paired` does the same and keeps every row of the
first query: one that has no partner stands alone, and what is read from the second side is missing there, a column with a fixed value
too. To keep the rows of the other side, name it first. `full-paired` keeps every row of both. A plain column of a side that can be
missing goes into a member that can be missing, and is refused as the query is made where it cannot; `otherwise` gives such a column a
value.

```
left-paired(
    GARDEN_ENTRY,
    rows-of(plants()),
    rows-of(pickings()),
    Picking.plant-id == Plant.id,
    [
        computed("key", Entry.key, TEXT_KIND, Plant.name),
        nullable(computed("value", Entry.value, TEXT_KIND, Picking.time))
    ]
)
```

PostgreSQL refuses a `FULL JOIN` whose condition it can neither sort nor hash by, such as `Picking.weight > Plant.height`. The statement
written for it holds one more comparison, which is always true and can be sorted, so any condition is taken. Where nothing better is
there, PostgreSQL then compares each row of one side with each of the other.

## How a query is walked

`data/answers.ck` holds the walk, once, for lists and for SQLite. A store gives a table as `answer.reading`: its
columns, and the rows within some bounds. It may give more rows than that, since every condition is asked again. Another
way to store rows is another such class. `data/values.ck` holds what the values do: their order, their sums, their
times, patterns and JSON.

`answer.workings` has a row for each operator of `table.operators`. It says which function works it out, or that it is
refused: `exponential`, `logarithm`, and what a server alone knows, its size and its process.

A file is reached in one of three ways, the first that helps: by row number; by the index whose first parts are bound to equal
values, with a range on the next; or by reading every row. An index is used where its order is the order the question
compares by: a whole index on plain columns, by octets, on a column whose affinity fits. For times, dates, uuids, JSON and
for ranges of text in a UTF-16 file every row is read.

A question holds the file's lock for reading as long as it takes. When the tables have changed since it was made ready, it is
made ready again.

## Writing rows

A change is said with the same classes and the same fields as a query, so a value of the wrong kind is refused before
anything is written.

| Change | What it does |
| --- | --- |
| `adding(table, rows)` | adds whole rows |
| `adding-one(table, [becomes(field, value)])` | adds one row from the members named; the database fills in the others |
| `adding-from(table, select)` | adds what a query answers |
| `changing-rows(select, [becomes(field, value), emptied(field)])` | sets members of the rows a query finds; a value may be worked out from the row |
| `removing(select)` | removes the rows a query finds |
| `adding-or-changing(adding, [becomes(field, value)])` | adds one row, or sets members of the row that has its key already |
| `surely(change)` | the same change, refused as `gone` where it meets no row |

`keep(changes, names, values)` makes a list of changes in one transaction, on `in-postgres(database)`, `in-file(database)`
or `in-lists(lists)`. It answers `Kept`, with the rows each change touched as they stand afterwards and the keeper to go on
with, or `Refused`: why, which change, and which table. Why is one of `unique`, `null`, `link`, `check`, `kind`, `full` and `gone`.
Either every change is kept or none is. A rule PostgreSQL judges only at the end is refused with the number of changes and
no table. Anything else that goes wrong is a fault, and nothing is kept. When a PostgreSQL link is lost while the end is
being written, the fault says that it is not known whether the changes were kept. `kept-there`, for PostgreSQL alone,
answers `BrokenOff` with that reason in place of the fault, so a service can go on.

`adding-or-changing` is one step of the database (`INSERT ... ON CONFLICT ... DO UPDATE`), so many who count on one row
wait for each other and none has to ask again. The new values are worked out from the row as it is by then. Its statement is
written once where every member of the key is asked by name. A row without its whole key is refused. For JSON,
`with-entry(object, key, value)` is an object with one entry more, or in place of the one with that name, and missing
where the value is not an object; `number-document` makes a JSON value of a number and `document-text` writes one out.

Changes that only add rows, or add or change one, go to PostgreSQL in one message, which it runs as one transaction. When
it refuses them they are sent again one by one, to say which change it was.

A PostgreSQL link is read-only unless it is opened with `linked-for-changes`; the HTTP service opens one of those only for its routes that write ([`network.md`](network.md)). A
member kept as something else, such as a time as whole seconds or a list as JSON text, is written the way it is read
([`annotations.md`](annotations.md)).

Where the three differ:

- A key left out is the highest one plus one in lists and SQLite, and the next of the column's own sequence in PostgreSQL.
- Lists know no links and no checks between tables. They judge `unique` when a change is over, the databases row by row.
- A row that breaks two rules at once is refused for the one that store meets first.
- The order in which changed rows come back is the store's own.

## What the values mean

The meaning is PostgreSQL's, and it is said in the query and not left to a server's settings:

- Texts are compared and ordered by their octets. `table.as-database-orders` leaves an order to the rules of the
  database; only PostgreSQL takes it.
- A missing value comes last going up and first going down, or last both ways with `descending-known`. A comparison
  with one is neither yes nor no.
- A query whose rows are cut by a limit is ordered to the end by the key of its table, so that ties do not change places.
- A fraction is a number of 64 bits, in every sum and product. A sum over no rows is missing and a count is 0.
- Whole numbers are of 64 bits. A sum, a difference or a product past them is refused. In lists and in SQLite a sum over
  rows is refused as soon as it goes past them on the way; PostgreSQL looks at the end of it.
- `counted-down(time, step)` answers how many whole steps of so many microseconds lie before a time, counted from 1970: the
  hour or the day it falls in, as a number.
- A date, and a day and clock without a zone, have kinds of their own and are compared with their like. Neither stands beside
  a time: `table.as-utc` says that a clock without a zone is UTC's. A uuid is compared by its octets, whatever letters it was written in.
- A time is a moment in UTC, to the microsecond. The link to PostgreSQL sets its zone and refuses a server that writes
  in another encoding than UTF-8. Lists and SQLite count from 290308 BC to 9 January 294247; a time further away is refused there.
- What is said after a `limit` or an `offset` is done after it, as with LINQ's `Take` and `Skip`: a `where` or an `order-by`
  then looks at the limited rows only, and a second `limit` cuts what the first left. One `limit` and one `offset` side by
  side are a page, whichever is written first: the offset is passed over, then the rows are counted.
- A `where` after a `limit` keeps the order of the limited rows, and an `order-by` there gives a new one. An order by a value
  counted beside the rows is not kept, since that value would be counted over other rows.
- `holds-text(document, key, text)` asks for a text under a key of a JSON column, and `lists-text` for one in a list there. PostgreSQL
  gets them as containment, `document @> ..`, which an index on the column answers; equality with `text-at` reads every row.
- `contains` and `listed` look past capitals beyond ASCII too. A PostgreSQL database that does not, one of the locale `C` for
  example, refuses the two. `postgres.database-at` asks the server which it is.
- The words of `listed` are cut at commas, and the blanks around them are those of ASCII. A wide blank stays part of its word.
- A value counted beside the rows, such as `table.sum-beside`, is taken over the rows its own query keeps. A condition put on a query
  around it does not change it.

A column of a SQLite file is read as the kind the query gives it: truth as 1 and 0, a time as text in ISO form or as
PostgreSQL writes one, a date and a uuid as text, JSON as text or as the number SQLite makes of it (`1.50` is `1.5` there). A stored value that is of another kind is a fault that names the table, the
column, the kind and the row number, and so is a time or a date that no calendar has, as 30 February. A PostgreSQL column that was made whole and holds fractions now is refused
where it is shown, in arithmetic, and inside a sum, a mean, a least and a greatest. A plain comparison compares what it holds. A kind the column's affinity cannot hold is refused before a row is read, and so are a
view, a virtual table, a virtual column and a space other than `main`.

## How it is known

`ground/query-package.ck` holds queries over made-up tables, with ties, missing values, capitals, `É`, patterns, an empty
table and JSON. `ground/queries.ck` asks them of lists, of a file sqlite3 made and of a file written here, and compares
the rows with the reference answers in the ground program. It also compares pages read with and without an index, asks a question that was made
ready before the index was there, and sees each refusal above, a wrong value found, and the file unchanged. `ground/kind-projections.ck` has eight wrong queries, each
named by the solver, and a right one it leaves alone. `ground/proof-lenses.ck` writes six conditions in the five languages and reads them back to the same nodes.

PostgreSQL is not asked by any target. By hand, in a session on macOS, these were the same row for row:

- the 54 queries, on PostgreSQL 14 with the locale `en_US`, and the first 42 with `C` but for the two that use `contains` and `listed`; the servers'
  zone was not UTC;
- 1,050 queries made at random over the same tables, on PostgreSQL 14, on lists, and on files of sqlite3 with and without
  indexes, one of them in UTF-16 and one with falling, partial and `NOCASE` indexes. All but two were the same: there a mean
  over numbers past 2^53 differed in its last digit;
- some 4,200 queries over 60 schemas made at random with dates, local times, uuids and JSON, on lists, PostgreSQL 14 and SQLite
  files, beside sqlite3 where it has the operation;
- 7,700 queries over 77 schemas made at random, with joins, groups, windows and queries within queries, compared with SQL written
  beside them for PostgreSQL and for sqlite3. What differed was a sum of fractions in its last digits;
- 2,940 queries over 41 schemas in the same way once a query carried the class of its rows. All rows were the same. The two seeds
  that once met a refusal late in a run, and two new ones, were asked again on the same day the guard of the host was marked as
  observing: 240 queries, all answered alike;
- 400 fractions written by the short way and by the long one;
- the queries of the package, nine more that keep every left row and the same nine keeping the rows of both sides, on PostgreSQL 14, a
  SQLite file and lists: 83 queries, all answered alike.

Changes were tried on lists, a SQLite file and PostgreSQL 14 with the same 17 lists of changes: the answers and the rows left behind
were alike but for the keys PostgreSQL gives out itself. Among them were every refusal but `kind` and `full`, a refusal at the end of the
transaction, and members kept as seconds, milliseconds, words and JSON text. `ground/queries.ck` holds the lists against the
file, and the statements PostgreSQL is sent. 5,000 rows were added, changed and removed on each.

The 17 statements of Coherence Network's routes were prepared on PostgreSQL 14 over empty tables of the same shape: 15 were taken, and the
two that ask whether a text is sound JSON need PostgreSQL 16.

A file with a log of sqlite3 beside it was read with the row that stood only in the log. Files cut short at each page, with pages emptied and
with octets changed at random in the heads of their pages gave their own rows or a refusal, 94 files in all. Tables changed while a program ran
gave rows that fit the made classes or a refusal.

## What is not covered

- `as-json` needs PostgreSQL 16 and was not compared.
- A row that is already there is refused, not written over: there is no upsert.
- Whole rows are kept in memory for an order, a group or a limit.
- A sum of fractions, and any mean, follows the order the rows are read in, so its last digit can differ between databases.
- The letters of `contains` follow Unicode here and server's locale in PostgreSQL. They were compared for Latin letters.
- A PostgreSQL column of type `real` is compared by the number it holds, as PostgreSQL does: one that shows `0.1` is not
  equal to the fraction `0.1`. In lists the shown one is what there is, and it is equal.
- SQLite has no kind for a time. One stored as a whole number is read by a column that says so, `kept-as<Moment>("seconds")`
  ([`annotations.md`](annotations.md)); a fraction of seconds is refused.
