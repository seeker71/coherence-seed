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
not have. `nums/rows-read.ck` reads both C# forms back into the same nodes, and
`ground/nums-lenses.ck` holds that.

## What the operators mean

- A query runs when its rows are asked for, and asks its source for no more rows than it needs. `Take`
  ends over a source that has no end.
- Orders are stable. `ThenBy` adds a key to the order before it, so the rows are sorted once.
- Groups, distinct rows and joins go through a table of keys. Groups stand in the order their keys
  first appeared, and a join keeps the order of the outer rows. A missing key matches nothing.
- An operator that has to keep rows keeps at most `linq.most-rows` of them and then faults by name.
- `Single` faults over two rows, `First`, `Average`, `Min` and `Max` fault over none, and a sum of
  whole numbers faults past 64 bits. The faults are `(list "linq" NAME WHAT)`.

Where C# decides by the static type of a list, this package decides by its rows: the sum of an empty
list is the whole number 0, `MinBy` of nothing is missing, and `Average`, `Min` and `Max` of nothing
fault for nullable rows too. `CountBy` and `ToDictionary` keep a missing key. Texts stand in the order
of their octets, which is C#'s `StringComparer.Ordinal` except between a character beyond 16 bits and
one from U+E000 up.

## What a query tree reuses

A tree of a query over rows held elsewhere calls the cores with its own key maker and comparer:
`linq.sorting` and `linq.ordering`, `linq.grouping`, `linq.joining`, `linq.distinct-rows`,
`linq.sifted`, `linq.skipped` and `linq.taken`, `linq.total` and `linq.mean`. The defaults are
`linq.key-of` and `linq.weights`.

`ground/linq.ck` runs every operator against a plain reference over generated lists, counts how many
rows each asks of its source, and runs the refusals.

`IQueryable`, a query kept as a tree and given to a database, is the work of the typed queries, not of
this package. PLINQ and the asynchronous operators are left out. What is open is in
`make ask Q='saved("open-gaps")'`.
