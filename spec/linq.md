# Asking lists in memory

`data/linq.ck` holds the operators of C#'s LINQ to objects as a component package. A query runs over
any source that answers its rows one at a time (`linq.source`, one method `linq.each`); a list and a
range are such sources. The package names nothing of databases.

`ground/linq-package.ck` is a small example, written here as C# and as BML:

```csharp
nodes.Where(n => n.Type == "idea").OrderBy(n => n.Name).Select(n => n.Name)
from n in nodes where n.Type == "idea" orderby n.Name select n.Name
```

```
nodes.where(n => n.type == "idea").order-by(n => n.name).select(n => n.name)
```

```sh
printf 'ground/linq-package.ck\nnums/lang-csharp.ck\n' | ./ck text nums/write-text.ck         # the chain
printf 'ground/linq-package.ck\nnums/lang-csharp-query.ck\n' | ./ck text nums/write-text.ck   # the query form
```

A function written in its place is an `r.lambda`. A member read in it names its class, so it is shown
as `n.type`, and it faults when it runs over a row of another class or names a place the class does
not have. `nums/rows-read.ck` reads both C# forms back into the same nodes: the kinds a call leaves
out are told by what it is given, as in C#, and a member is one of the class of the value before it.
`ground/nums-lenses.ck` holds that.

## What is typed

A sequence says what its rows are, and an operator that changes them has a kind of its own:
`def select<R>(change: (T) => R): Sequence<R>`. The kinds are in the nodes. They are looked at when a
value is made and when a call answers, so `Sequence<Int>` given where `Sequence<String>` is said is
refused with `e.result-kind` or `e.parameter-kind`. A list given to `linq.from` is not walked to look
at its rows: a row of another kind is refused when it is read, once, and what runs behind takes it as looked at. A value that may be missing is
`b.missing` or of its kind, written `T?`.

From a program in Form, `(nums.with linq.from (tuple int))` is `from<Int>`. A call that leaves the
kinds out runs with `Value` in their places and refuses nothing.

`Value` is left where a kind cannot be said: a key as it is ordered, filed and compared, since the
rules of one order have keys of different kinds; a kind that is itself given, in `of-type`; and what a
fault says was refused.

## What the operators mean

- A query runs when its rows are asked for, and asks its source for no more rows than it needs. `Take`
  ends over a source that has no end.
- Orders are stable. `ThenBy` adds a key to the order before it, so the rows are sorted once.
- Groups, distinct rows and joins go through a table of keys. Groups stand in the order their keys
  first appeared, and a join keeps the order of the outer rows. A missing key matches nothing.
- An operator that has to keep rows keeps at most `linq.most-rows` of them and then faults by name.
- `Single` faults over two rows, `First` faults over none, and a sum of whole
  numbers faults past 64 bits. The faults are `(list "linq" NAME WHAT)`.

An answer over no rows goes by the kind of the rows, as in C#: a sum is 0 of that kind, and `Average`,
`Min` and `Max` are missing where the kind has a missing value and are refused where it has not. A
call that leaves the kind out gets the whole number 0 and the refusal. `MinBy` of nothing is missing
for every kind. A missing value stands before every other in an order. `Select` gives a row for each
answer of its function, and none where it fails. Where a key or a number is wanted, a function that
answers none or several is refused by name. `CountBy` and `ToDictionary` keep a missing key. Texts
stand in the order of their octets, which is C#'s `StringComparer.Ordinal` except between a character
beyond 16 bits and one from U+E000 up.

## What a query tree reuses

A tree of a query over rows held elsewhere calls the cores with its own key maker and comparer:
`linq.sorting` and `linq.ordering`, `linq.grouping`, `linq.matched` and `linq.joined`, `linq.distinct-rows`,
`linq.sifted`, `linq.skipped` and `linq.taken`, `linq.total` and `linq.mean`. `linq.gathered` keeps
rows up to `linq.most-rows`. A key or a step given by a caller goes through `linq.answering` or
`linq.answering-next`, which hold it to one answer; the cores take that as done. The defaults are
`linq.key-of` and `linq.weights`.

`ground/linq.ck` runs every operator against a plain reference over generated lists, counts how many
rows each asks of its source, and runs the refusals.

The package is also written in C# and in Java, where it compiles on the runtime `nums/runtime-text.ck` writes. The package
check asks it there the same questions as .NET's own LINQ and Java's streams, and compares the answers.

`IQueryable`, a query kept as a tree and given to a database, is the work of the typed queries, not of
this package. PLINQ and the asynchronous operators are left out. What is open is in
`make ask Q='saved("open-gaps")'`.
