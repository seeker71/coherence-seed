# The playground over HTTP

`ck` serves the Form playground of Coherence Network: its page, its endpoint and its examples. The
service is component packages in [`network/`](../network), from the bytes of a request to the bytes
of the answer.

```bash
make network NETWORK_PORT=8010
```

Then open `http://127.0.0.1:8010/substrate/form`. The service listens on this machine only.

| Route | Answer |
| --- | --- |
| `GET /substrate/form?expression=..&mode=..` | the page, with the answer and the examples |
| `POST /api/substrate/form` | the answer as JSON, for `{"expression": "..", "mode": ".."}` |
| `GET /api/substrate/form?expression=..&mode=..` | the same answer |
| `GET /api/substrate/form/atlas` | the examples as JSON |
| `GET /api/health` | whether it answers, and how many recipe rows it holds |

## The modes

- **`ast`** reads an expression as a recipe and answers its place in the lattice, or the cells, views
  and counts a query asks for.
- **`run`** runs it and answers its value.
- **`nums`** runs it, writes the same expression as a component package, runs that package on the NUMS
  engine and says whether the two values agree. The answer carries the package's nodes and its text in
  Python, TypeScript, C#, Java and BML, all written from those nodes by [`nums/write.ck`](nums.md).

## The parts

| Package | What it does |
| --- | --- |
| `network/http.ck` | reads a request from bytes, matches a route, writes a reply |
| `network/form.ck` | reads the notation into nodes, by the grammar in `network/form-grammar.ck` |
| `network/evaluate.ck` | interns recipes in the lattice and runs an expression |
| `network/compile.ck` | writes an expression as a component package |
| `network/service.ck` | answers as JSON |
| `network/page.ck` | writes the page as elements |
| `network/routing.ck` | hands a request to its route |

`network/port.ck` loads them and joins them to the host's sockets. A package sees the bindings made
before it, so routing, which calls the handlers, is loaded last. `network/seed.ck` holds the cells and
recipes the lattice begins with, and `network/atlas.ck` the examples.

State goes in with a request and comes out with its answer, so a method held in one request is there
for the next. An expression has a bounded number of steps, a range a bounded length and a request a
bounded size; one that passes them is answered with the reason. Names that would reach files of the
host are refused.

A package written for `nums` is loaded with `outside`, run, and unbound again. A recipe that loads one
in its own layer cannot call it, since what a definition steps sees the bindings that definition sees.

## How it is held

`ground/network-form.ck` asks the service the requests in `network/recorded.ck`. Their answers were
recorded from the Python evaluator of Coherence Network, at the last commit that carried one. The
program answers how many agree and names each expression that does not. Those are chosen:

- `?keywords` answers the reserved words, where the recorded answer is an empty list.
- `?project` tells a cell in the shape every other answer uses.
- `method .. on ..` answers what it held, where the recorded answer shows the evaluator's own objects.
- Some expressions the recorded evaluator refused have answers here: `.nchildren` read as a recipe, two
  tests joined by `and`, and a function without a name given to `map`.

It also runs expressions on both engines and compares them, and sends requests that are whole, cut
short, malformed and without a route.
