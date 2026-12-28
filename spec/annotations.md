# Annotations

An annotation is a value of an ordinary class, kept on the member, class or function it describes.

```
@Name("soil")
@Stored("soil", "")
blueprint Soil {
    @Key @Name("nr") id: Int,
    label: String?
};
```

```
(r.type garden.soil
  (b.object
    (b.member garden.id int no (list (mark.key) (mark.name "nr")))
    (b.member garden.label (b.union text b.missing))
    (mark.name "soil")
    (mark.stored "soil" "")
    (b.template 2 (garden.soil (b.hole 0) (b.hole 1)))))
```

| On | Where it stands |
| --- | --- |
| a member | the fourth part of `b.member`, a list; the third is `no` when there is no starting value |
| a class | among the parts of `b.object` |
| a function or a method | among its attributes, beside `c.public` |

A class without annotations is the same nodes as before. A value names the entry of its class, so adding
an annotation leaves values, and what is stored of them, as they are.

## A class of one's own

An annotation class keeps `b.annotation` for each place it may stand: `b.member`, `b.object` or `r.function`.
Its method `annotation.refused` gets the annotation, the thing it stands on and the annotations beside it, and
answers missing, or a sentence that says what is wrong. It may use the other functions of its package.

```
(r.type mark.name
  (b.object
    (b.interface (b.instance b.annotation (list b.member)))
    (b.interface (b.instance b.annotation (list b.object)))
    (b.member mark.said text)
    (b.template 1 (mark.name (b.hole 0)))
    (b.method annotation.refused ..)))
```

`data/marks.ck` has the first four of these, in every language; `data/json-marks.ck` has the others, which look at
declared functions while a package loads:

| | On | What it says |
| --- | --- | --- |
| `mark.key` | a member | part of the key; its member is always there |
| `mark.name` | a member, a class | the written name |
| `mark.stored` | a class | the table and its schema |
| `mark.name-in` | a member, a class | the written name in one format |
| `mark.through` | a member | two functions: to the written value, and back |
| `mark.default` | a member | the value when none is written: a text as it is, others as JSON |
| `mark.skip` | a member | neither written nor read; the member may be missing, or has a default |
| `mark.skip-missing` | a member | not written when it is missing |
| `mark.unknown` | a class | names no member has: `"refuse"`, as without it, or `"skip"` |
| `mark.through-in` | a member | the two functions in one format |
| `mark.skip-in` | a member | left out of one format |
| `mark.kept-as` | a member | how its column keeps it: `"seconds"`, `"milliseconds"`, `"microseconds"`, `"days"`, `"json"`, `"json text"` |

The routes that write read their bodies by them ([`network.md`](network.md)).

## One class, several formats

What an annotation says holds for every format. One that ends in `-in` begins with a format and speaks of that one
alone, where it comes before the other. The formats are `"json"`, `"sql"` and `"xml"`,
the rows of `mark.formats`.

```
@Json
@Xml
@Name("bed")
blueprint Bed { @Name("nr") @Attribute number: Int, @Name("label") label: String };

@Json
@Xml
@Name("plant")
@Stored("plants", "")
blueprint Shrub {
    @Key @Name("id") @Attribute id: Int,
    @Name("plant_name") @NameIn("json", "plantName") name: String,
    @Name("beds") @NameIn("xml", "bed") @SkipIn("sql") @Default("[]") beds: List<Bed>,
    @Name("size") @ThroughIn("json", size-said, size-read) @ThroughIn("xml", size-said, size-read) size: Int,
    @Name("height") @NameIn("sql", "height_m") height: Amount?,
    @Name("note") @SkipIn("json") note: String?
};
```

In JSON the name is `plantName`, the size `"small"`, and there is no `note`. In XML the id is an attribute and each
bed an element `bed`. In the table the column is `plant_name`, the size a number, and there are no `beds`.

Several annotations of one class may stand on one thing when a member of that class has `mark.key` and their keys
differ: `mark.name-in` has its format as key. Two for one format are refused as `e.annotation-twice`, and a format
that is not among the rows is refused by the annotation itself.

| | Go | C# | here |
| --- | --- | --- | --- |
| formats beside each other | a key for each in the tag, `json:"a" xml:"b"` | an attribute class for each, `JsonPropertyName`, `XmlElement`, `Column` | one annotation with the format as its key |
| a name for all of them | written again for each | written again for each | `mark.name` |
| left out of one | `json:"-"` | `JsonIgnore`, `XmlIgnore`, `NotMapped` | `mark.skip-in` |
| one twice | not refused by the compiler | refused, unless the class says `AllowMultiple`, which lets any two stand | refused when the keys are the same |
| a format mistyped | not refused by the compiler | an unknown class | refused at the load |

C# writes such a class with `AllowMultiple`, and Java with `Repeatable` and the class that holds the repeats.

## Tables

`data/table-class.ck` makes the table of a class that has `mark.stored`: `table-for<Shrub>()` gives a `Table<Shrub>`
for the queries of [`queries.md`](queries.md). Its columns are the members with their names for SQL, the kind of a
column follows from the kind of its member, and the members with `mark.key` are its key.

A member left out of SQL has no column. Every row has its default there, or missing, and a query that asks for it is
refused. A table is also refused when a member has no name or no column kind, when two have one name, and when a key is
left out.

`ground/formats-package.ck` has the class above, and `ground/formats.ck` compares its table with one described by hand
and asks lists and a SQLite file the same questions. It also writes and reads the class as XML.

## A column that keeps something else

A database often keeps a time as a number, or a whole object as JSON in a text. The member has the kind the program
wants, and the annotation says how the column keeps it:

```
@Stored("visits", "")
blueprint Visit {
    @Key @Name("id") id: Int,
    @Name("seen") @KeptAs("seconds") seen: Moment,
    @Name("heard") @KeptAs("milliseconds") heard: Moment?,
    @Name("day") @KeptAs("days") day: LocalDate?,
    @Name("size") @ThroughIn("sql", size-said, size-read) size: Int,
    @Name("beds") @KeptAs("json text") beds: List<Bed>
};
```

| | Member | Column |
| --- | --- | --- |
| `"seconds"`, `"milliseconds"`, `"microseconds"` | `Moment`, or `LocalDateTime` | a whole number, counted from 1970 |
| `"days"` | `LocalDate` | a whole number, counted from 1970 |
| `"json text"` | a class with `mark.json`, or a list of one | a text |
| `"json"` | the same | `json` or `jsonb` |
| `mark.through`, `mark.through-in` for `"sql"` | what the first function takes | what the first function answers |

Queries are written with the kinds of the members, and rows have them:

```
visits.where(equals(Visit.day, LocalDate { said: "2026-12-24" }))
visits.where(above(Visit.seen, hours-ago(24)))
```

- The column stands alone on its side of a comparison, so an index on it is of use: the second one is
  `WHERE t0."seen" > floor(..)`, with the count worked out on the other side.
- A time that falls between two steps is compared as the times are: a column of seconds is above `08:00:00.5` from
  `08:00:01` on, and equal to it nowhere.
- Everything a query does with a time, it does with one kept as a number: groups, joins, orders, operations.
- A database does not run the functions of a class. A member that goes through them is asked for equal, unequal or missing.
  Its first function answers one written value for one member, or equal values are not found. An order by it is the order of what is stored.
- One value has many ways to be written as JSON, so a member kept so is only asked for missing.
- What is asked beyond that is refused when the question is made, `(list "table" "conversion" ..)`. A row whose column
  holds something its member does not take is refused when it is read, with the member and the reason.

A table described by hand has the same: `column("seen", Visit.seen, kept-as<Moment>("seconds"))`, and
`kept-through<Int>(size-said, size-read)`. A conversion is a class with `plan.conversion`, and a package may bring its own.

`ground/formats.ck` asks a table of such columns, in lists and in a SQLite file, what it asks a table that holds each member
as it is, and the answers are the same. PostgreSQL 14 was asked the same questions by hand, back to 44 BC.

## What a load refuses

`part.load` looks at every annotation of a package. A wrong one faults with `(list e.annotation PROBLEMS)`, and
what the package bound is put back. Each problem is an `annotation.problem`: the class, the member or `no`, the
annotation, and what is wrong.

| What is wrong | |
| --- | --- |
| `e.annotation-class` | no class of this name is declared |
| `e.annotation-part` | its parts are not of the kinds its class says |
| `e.annotation-place` | its class does not stand on a thing of this sort |
| `e.annotation-twice` | one of its class, with the same key, stands here already |
| a sentence | the class's own answer |

## JSON

`data/json-class.ck` writes a value of an annotated class as JSON and reads JSON into the class. The class has
`mark.json`, and each member has a written name or is skipped.

```
@Json
blueprint Plant {
    @Key @Name("id") id: Int,
    @Name("plant_name") name: String,
    @Name("latin") @SkipMissing latin: String?,
    @Name("size") @Through(size-said, size-read) size: Int,
    @Name("seeds") @Default("12") seeds: Int,
    @Name("alive") alive: Bool,
    @Name("height") height: Amount?,
    @Name("beds") beds: List<Bed>,
    @Skip note: String?
};

def told(plant: Plant): String = to-json<Plant>(plant);
```

```
{"id":7,"plant_name":"Rose \"R\"","latin":"Rosa","size":"small","seeds":40,"alive":true,"height":12.50,
 "beds":[{"nr":1,"label":"north"},{"nr":2,"label":"é"}]}
```

`from-json<Plant>(source)` answers a `Plant`, or a `data.refusal` with the place and what is wrong there, such
as `$.beds[1].nr`: `a whole number of 64 bits is wanted, a text stands here`. The value itself is not repeated.

- A member is a text, an int, yes or no, an amount, a time, a date, a uuid, stored JSON, a list, or a class with
  `mark.json`; each may also be missing.
- A `Moment` is written in UTC, `2024-03-01T08:00:00.5Z`, and read from any text of RFC 3339 that names its zone. One
  finer than a microsecond is refused, not rounded. A day and clock is the same without a zone, a date is `2024-03-01`. A
  year before 1 or after 9999 and an endless time have no JSON form, so writing one is a fault.
- A `Document` is written as the JSON it holds, not as a text, and takes any JSON value when read. Where the member may be
  missing, `null` is read as missing.
- A member that is not written has its default, or is missing where its kind allows it, or is refused.
- What the annotations of a class say, its defaults among them, is worked out once and kept until something is declared again.
- Writing a value its function has no answer for is a fault, `(list e.json-value MEMBER VALUE)`; no part of the
  JSON is answered.
- An amount keeps its digits. A whole number has 64 bits and no fraction.
- A name written twice is refused, and so is a source longer than 1048576 octets.
- A load refuses a class with a member without a name, two members of one written name, a kind without a JSON
  form, a default its member does not take, or functions that do not go from the member's kind and back.

`ground/json-package.ck` has these classes, and `ground/json-classes.ck` reads and writes them. `ground/formats.ck` does so with times, dates,
uuids and stored JSON.

## XML

`data/xml-class.ck` writes a value of a class with `mark.xml` as XML and reads it back. The written name of the class
is that of its outermost element.

```
def shown(shrub: Shrub): String = to-xml<Shrub>(shrub);
```

```
<plant id="7"><plant_name>Rose</plant_name><bed nr="2"><label>é</label></bed><size>small</size><height>12.5</height><note>mine</note></plant>
```

- A member is an element, one with `mark.attribute` an attribute, and a list an element for each of its values. One
  that is missing is left out, so a list itself is never missing.
- Times, dates and uuids are written as in JSON. Stored JSON has no XML form: such a member is skipped with `mark.skip-in`.
- Members are written in their order and read in any. `mark.default`, `mark.through` and `mark.skip` do what they do
  for JSON.
- `from-xml<Shrub>(source)` answers a `Shrub` or a `data.refusal` with the place, such as `$.bed[1].nr`.
- What is read is XML 1.0 in UTF-8 with elements, attributes, comments, sections of plain text, the five entities
  every reader knows and numbered characters. A document type is refused before anything in it is read, so no entity
  can grow and no file is asked for. Instructions, prefixes and text between elements are refused too.
- At most 1048576 octets, 64 elements inside each other and 100 attributes on one are read.
- A text with a character XML 1.0 cannot hold, such as U+FFFF, is refused when read. Writing one is a fault,
  `(list e.xml-character PLACE)`.

## Reading them

With `nums/reflect.ck` loaded, `(reflect.annotations thing)` answers each annotation of a class, a function or a
member, and `(reflect.annotation thing class)` the one of that class, or missing.

## The views

Every language writes them, each in its own way:

| | A member | A class or a function | What keeps it |
| --- | --- | --- | --- |
| BML | `@Name("nr") id: Int` | `@Name("soil")` | the nodes |
| C# | `[property: Name("nr")] long Id` | `[Name("soil")]` | an attribute, `NameAttribute` |
| Java | `@NameMark(said = "nr") long id` | `@NameMark(said = "soil")` | an annotation kept at run time |
| Python | `id: Annotated[int, Name("nr")]` | `@annotated(Name("soil"))` | the hints of the class; `annotations_of` |
| TypeScript | `annotated(Soil, "id", new Name("nr"))` | `annotated(Soil, "", new Name("soil"))` | `annotationsOf` |
| Go | `form.Annotated(Soil{}, "Id", Name{"nr"})` | `form.Annotated(Soil{}, "", Name{"soil"})` | `form.AnnotationsOf` |
| Rust | a row `("id", ..)` of `soil_annotations()` | a row `("", ..)` | the function itself |

An annotation class that has `annotation.refused` is written in C# and Java with the attribute that carries it.
Which way a language takes is in its rows (`nums/lang-*.ck`, `write.annotation..` and `write.annotated-..`). A
language without such rows, or one that names the parts and does not know the class, faults with
`e.annotation`: none is left out unsaid.

BML is also read back: `bml.annotated-blueprint` and `bml.function-decl` give the same nodes, and a name no
annotation has is refused by the resolver. Arguments are texts, whole numbers, yes or no, and names of functions;
C# and Java, whose attributes hold only constants, write such a name as its text.

`ground/marked-package.ck` is one package with annotations on a class, its members, its method and a function.
The package check writes it in the six other languages, builds and runs each, and reads the annotations back by
what that language keeps.

`ground/annotations.ck` holds the annotations themselves, and `ground/nums-lenses.ck` runs it with the JSON. What is open:
`make ask Q='saved("open-parts") [.0 = "annotations"]'`.
