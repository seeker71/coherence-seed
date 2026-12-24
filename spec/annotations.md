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

`data/marks.ck` has the first three of these, in every language; `data/json-marks.ck` has the others, which look at
declared functions while a package loads:

| | On | What it says |
| --- | --- | --- |
| `mark.key` | a member | part of the key; its member is always there |
| `mark.name` | a member, a class | the written name |
| `mark.stored` | a class | the table and its schema |
| `mark.through` | a member | two functions: to the written value, and back |
| `mark.default` | a member | the value when none is written: a text as it is, others as JSON |
| `mark.skip` | a member | neither written nor read; the member may be missing, or has a default |
| `mark.skip-missing` | a member | not written when it is missing |
| `mark.unknown` | a class | names no member has: `"refuse"`, as without it, or `"skip"` |

Tables and routes do not read them yet.

## What a load refuses

`part.load` looks at every annotation of a package. A wrong one faults with `(list e.annotation PROBLEMS)`, and
what the package bound is put back. Each problem is an `annotation.problem`: the class, the member or `no`, the
annotation, and what is wrong.

| What is wrong | |
| --- | --- |
| `e.annotation-class` | no class of this name is declared |
| `e.annotation-part` | its parts are not of the kinds its class says |
| `e.annotation-place` | its class does not stand on a thing of this sort |
| `e.annotation-twice` | one of its class stands here already |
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

- A member is a text, an int, yes or no, an amount, a list, or a class with `mark.json`; each may also be missing.
- A member that is not written has its default, or is missing where its kind allows it, or is refused.
- Writing a value its function has no answer for is a fault, `(list e.json-value MEMBER VALUE)`; no part of the
  JSON is answered.
- An amount keeps its digits. A whole number has 64 bits and no fraction.
- A name written twice is refused, and so is a source longer than 1048576 octets.
- A load refuses a class with a member without a name, two members of one written name, a kind without a JSON
  form, a default its member does not take, or functions that do not go from the member's kind and back.

`ground/json-package.ck` has these classes, and `ground/json-classes.ck` reads and writes them.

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
