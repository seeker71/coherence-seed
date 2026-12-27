# Classes from a database

`make types` reads which tables and columns a database has, and writes one package: a class for the rows of each table,
with annotations that say its table and columns ([`annotations.md`](annotations.md)), the table of each class for typed queries ([`queries.md`](queries.md)), and the words both are named with. The database is a
PostgreSQL server or a SQLite file.

```bash
export SHOP=postgres://reader@127.0.0.1/shop      # or the path of a SQLite file
make types FROM=SHOP NAME=shop INTO=shop.ck
make types-check FROM=SHOP FILE=shop.ck
```

`FROM` is the name of a setting of the environment. What the setting holds is neither printed nor written into the package. Nothing is
written to the database: the catalogue is read in one transaction that only reads.

## What is made

For a table `orders` the package `shop` has the class `shop.order` with a member such as `shop.total` for each column, and the
function `shop.orders-table`. A class has the singular of its table: `graph_nodes` gives `graph-node`, `statuses` gives `status`. The
endings are rows, `types.plurals`. Where another table or a column of its own has that word, the class keeps the word of the table. A column that can be left empty has a kind that can be missing, `(b.union text b.missing)`; any other is
always there. The names the database uses stay in the annotations, so `Unit Price` is asked for as it is spelled there while its member
is `unit-price`. Any name the database takes is asked for as it stands, also one with a line end in it. The sentences beside the classes carry the comments of the database.

In BML the class of a table `orders` and its table read:

```
@Json
@Stored("orders", "")
blueprint Order {
    @Key @Name("id") id: Int,
    @Name("customer_id") customer-id: Int,
    @Name("Unit Price") unit-price: Amount,
    @Name("note") note: String?
};

def orders-table(): Table<Order> = table-for<Order>();
```

- `@Stored` is the table and its space, `@Name` the column, `@Key` a member of the key. A key whose order differs from the order
  of the columns is said again in the function of the table, `table.keyed`, since a class says only which members are in it.
- `@Json` lets a row be written as JSON and read back, under the names of its columns: `json.to-json` and `json.from-json`. A type
  carried as the words of the database is a text there. A document comes back in the form a database answers it.

### Foreign keys

A foreign key between two tables of the package becomes a function that gives it, with the classes of both ends:

```
def customer-of-order(): Reference<Order, Customer> = reference-by(
    orders-table(), [Order.customer-id],
    customers-table(), [Customer.id]
);
```

The word is the column without its `-id`, then the class that refers: `payer_id` gives `payer-of-order`, and a `parent_id` into the
same table gives `parent-of-node`. A key of several columns has the word of the class it leads to. Where that word is taken, the
longer one names the columns: `branch-by-bank-place-of-transfer`.

A reference is followed from a row, from a query, or in a join, and what comes back is a query like any other:

| Call | What it is |
| --- | --- |
| `customer-of-order().followed(order)` | `Select<Customer>`: the customer of an order, no row where the column is missing |
| `customer-of-order().referring(customer)` | `Select<Order>`: the orders of a customer |
| `customer-of-order().followed-from(orders)` | `Select<Customer>`: the customers of all orders of a query, each once, in one question |
| `customer-of-order().referring-to(customers)` | `Select<Order>`: the orders whose customer is in a query |
| `customer-of-order().matched()` | the condition of a join, for `paired`, `left-paired` and `full-paired` |

A key into its own table is followed from a row. From a query, or in a join, it is refused, since a query does not hold one class twice.

### Times kept as whole numbers

A database without a kind for times keeps them as whole numbers, and its catalogue does not say so. `KEPT` says it:

```bash
make types FROM=SHOP NAME=shop INTO=shop.ck KEPT=customers.joined=seconds,customers.born=days
```

The member is then a time, `@Name("joined") @KeptAs("seconds") joined: Moment`, in queries, rows and JSON, and the column stays a whole
number. The ways are the rows of `mark.kept-ways`: `seconds`, `milliseconds` and `microseconds` since 1970 for a time, `days` for a date.
A column that is not there, or whose kind does not keep a member that way, is refused, all of them at once.

In the other languages the table says it, from `data/counts.ck`: `Column("joined", Customer.JOINED, CountedAs("seconds", TIME_KIND))`
in C#. A time that falls between two steps is refused there too.

## Asking

A query over the classes is a package of its own:

```
((b.instance b.package r.search)
  (r.type stall.large
    (write.named (list "from") (list)
      (r.function
        (b.function (b.instance table.select (list shop.order)) table.amount)
        (list)
        (r.block
          (r.return
            (r.call table.where
              (r.call table.rows-of (r.call shop.orders-table))
              (r.call table.above (r.literal (b.member-ref shop.order shop.total)) (r.parameter "from")))))))))
```

It becomes nodes with the file beside it, which gives its words: `printf 'large.txt\nshop.ck\n' | ./ck text nums/resolved.ck > large.ck`. A
program then takes in both and asks:

```
(seq
  (step (read (file "data/all.ck")))
  (let
    shop (types.load "shop.ck")
    added (part.load (read (file "large.ck")))
    opened (sqlite.open "shop.db" no 1000)
    shop-file (join sqlite.database (tuple opened))
    large (stall.large (quote (table.amount "5")))
    rows (table.answers shop-file (table.question-of "large" large) (list) (list))
    done (sqlite.close opened)
    rows))
```

The number of a word follows from the word alone, so the words of `shop.ck` need no row in `lens/words.ck`. A name such as `shop` that the
lexicon already uses for something else is refused, by `make types` and by `types.load`.

The file is also what the writers read: `shop.ck` can be given to `nums/write-text.ck` and shown in BML, C#, Go, Java, Python, Rust and
TypeScript. BML shows it as it stands. The other languages do not hold the nodes of a class while they run, so there `types.spelled` writes each table out
column by column, and `@Json` is left out. Beside the package it holds the description it was made from. The tables stand in the order of their names, so the same
tables give the same octets, whatever order the server tells them in.

## What is left out

The report names each table that is left out, and why:

- A backup, by its name. `types.usual-marks` holds the marks as rows: a word of the name is `backup`, `backups`, `bak`, `bkp` or `old`,
  also with digits after it, or the name ends in a date such as `20240131` or `2024_01_31`. `WITH=orders_20240131` keeps a table all the
  same, and `WITH='*'` keeps them all. A program can give `types.file-for` its own rows, or none.
- A partition, whose rows are read through its parent. A table that belongs to an extension, or that this role may not read.
- In a SQLite file, a view and a virtual table; a virtual column is left out of its table.
- A table without columns.

A foreign key into a table that is left out stays a plain column, and the report says so. One whose columns are of two kinds, or of a kind that
is not compared, has no function, with a note. When `KEPT` keeps one end as a time and the other not, the package is refused. A key whose columns can be missing, or cannot be
compared, is left out of the class with a note.

A type that no kind stands for is carried as `table.as-written`: the words the database writes for it. It can be read and shown, and not
compared. In PostgreSQL these are `bytea`, `time`, `interval`, arrays and others without a row in `postgres.known-types`.

Two names that would become one word are refused, all of them at once. `NAMED=orders.note=remark` gives a table or a column another word, and the class of
a table named so has that word as it stands.

## When the database moves on

`make types-check` reads the database again and says each difference. A line that starts with `differs` is a change that breaks what was
made: a table or a column that is gone, another kind, a column that can now be missing, another key or reference. The command then ends with a failure. A line that starts with
`also` is a change the package can live with, such as a new column. A new table is said too, unless it bears the mark of a backup.

## One package, two databases

The kinds are the same in both databases, so a package made from one reads the same tables in the other, with the same query. A SQLite
file made by hand often says less than a PostgreSQL schema: a column declared without `NOT NULL` can be missing there, also when it is in the
key, and a type SQLite does not know follows its affinity. `make types-check` against the other database shows where the two differ.

## How it is known

`ground/queries.ck` holds the catalogue rows of a made-up shop as PostgreSQL 14 gave them. From them, in both orders, it makes the
same octets twice. It compares what is left out, sees clashing words and a used name refused, finds each of three planted changes and
none in an unchanged database. It makes a SQLite file with the same tables, finds the same classes in it, and asks two queries over the
made classes, one a join, of the file and of lists. Each of the seven tables its class describes is compared with the same table
written out column by column. Rows go to JSON and back, a whole number is kept as a time, and three ways that do not fit are
refused together. Foreign keys are followed both ways, from a row and from a query, over the file and over lists, and one join goes by
its key. A made-up bank has two keys into one table, two of two columns, one into its own table and one that is not compared. The package
check follows a key from a row of a made class in C# and in Java, and compares the statements Java makes of two queries over the classes
with Form's.

By hand, in a session on macOS with PostgreSQL 14: the two targets on servers with the locales `en_US` and `C`, which gave the same
octets; the two queries on the server, with the same rows but for the digits of an amount, `12.50` beside `12.5`; a schema of 83
tables; and nine foreign keys of a small shop, two keys into one table, one of two columns and one into its own table among them,
each followed from every row and from a query on PostgreSQL and on a SQLite file, with the same rows but for the digits of an
amount.

## What is not covered

- PostgreSQL 15 to 18 were not run. A server was signed in to without a password and with one (SCRAM), and one that takes TLS 1.3 only
  was read with `sslmode=verify-full` without a password.
- Unique sets of columns are in the description only. A unique index counts as such a set when it covers whole columns and
  every row; one over an expression or over some rows does not.
- A text column that holds JSON for a class stays a text, since the class is not known.
- A list, a range and an enumeration of PostgreSQL are carried as written, and so is a time without a zone.
- The classes and tables are written in every language and compile in Java and C#. A query over them is made in Form, C# and Java, with the
  same statements. The Java compiler does not check the kind of a member: a text compared with a number is refused when the query is made,
  and a member of another class when it is made ready.
- When a database is not reached, a line says why, in words of its own: what PostgreSQL writes can name a user or a database.
