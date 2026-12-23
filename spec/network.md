# Coherence Network's API

`ck` answers the graph routes of Coherence Network from its PostgreSQL database, and serves the Form
playground: its page, its endpoint and its examples. The service is component packages in
[`network/`](../network), from the bytes of a request to the bytes of the answer.

```bash
make network NETWORK_PORT=8010
```

Then open `http://127.0.0.1:8010/substrate/form`.

| Route | Answer |
| --- | --- |
| `GET /api/ideas`, `/api/ideas/{idea_id}`, `/api/ideas/resonance` | ideas ranked and paged, one idea, the ideas active in a window of hours |
| `GET /api/graph/nodes`, `/api/graph/nodes/{node_id}`, `/api/graph/nodes/count` | nodes by type, phase, words and workspace; one node by id or slug; counts by type |
| `GET /api/workspaces/{workspace_id}/vitality` | the vitality of a workspace |
| `GET /api/health`, `/api/native/health`, `/api/health/pulse`, `/api/ready` | whether the database answers and holds the graph tables; `/api/ready` answers 503 until it does |
| `GET /api/health/persistence`, `/api/health/db-contention` | the tables the service rests on; the oldest transaction and the waiters on locks |
| `GET /api/pulse/self`, `/api/pulse/now`, `/api/pulse/peers` | the breath of this instance and the last one held of each peer |
| `GET /api/substrate/lattice/stats` | counts of cells, recipes and blueprints |
| `GET /substrate/form?expression=..&mode=..` | the page, with the answer and the examples |
| `POST /api/substrate/form` | the answer as JSON, for `{"expression": "..", "mode": ".."}` |
| `GET /api/substrate/form?expression=..&mode=..` | the same answer |
| `GET /api/substrate/form/atlas` | the examples as JSON |

A list takes a `limit` from 1 to 500 (50 without one) and an `offset`, and `/api/ideas/resonance` a `window_hours` from 1
to 87600. The `selection_weight` of an idea is its share among all the ideas that match the request, not only those
of one page; for one idea asked for by itself it is 1. The members of an answer come in an order of their own. A stored value that is no number, date or yes-or-no counts as absent.

For local routes, `OPTIONS` returns 204 with the allowed methods and no body. Browser preflights
allow any origin and the `Content-Type` header. They require no query or evaluation.

The routes ask what Coherence Network's own native routes ask. The paths under `/api/ideas/` that another
service answers, such as `/api/ideas/progress`, are rows of `network.elsewhere`, looked at before `{idea_id}`. Every other request, of any method, is handed to
the service `NETWORK_UPSTREAM` names, so one address answers for both. Without that setting it is answered 404.

| Status | Its reason |
| --- | --- |
| 400 | a request that breaks HTTP's rules, such as two lengths that differ or no `Host`, or a value the route cannot read |
| 404 | no route, or no such value in the graph |
| 413, 414, 431 | a body past 65,536 octets with its head; a first line, or headers, past their limit |
| 422 | an expression or a mode the playground cannot take |
| 500 | the database refused a stored value; its code is written to standard error |
| 501 | a body sent in chunks |
| 503 | the database or the other service did not answer, or the answer is larger than a worker holds, or as many requests are handed on as a worker watches |

What is still to come is in `make ask Q='saved("open-gaps")'`.

## The settings

They are read from the environment. A wrong one ends the start with its name, and never its value.

| Setting | What it is | Without it |
| --- | --- | --- |
| `DATABASE_URL` | `postgresql://user:password@host:port/database` | only the playground is served |
| `NETWORK_ADDRESS` | the IPv4 address to listen on; `0.0.0.0` is every one | `127.0.0.1` |
| `NETWORK_PORT` | the port, 1 to 65535 | `8010` |
| `NETWORK_WORKERS` | how many processes answer from the database, 1 to 64 | `4` |
| `NETWORK_CERTIFICATE`, `NETWORK_KEY` | a certificate chain and its key as PEM files, for HTTPS | plain HTTP |
| `NETWORK_UPSTREAM` | `http://host:port` of the service that answers the other routes | they are answered 404 |
| `NETWORK_FRONTS` | the proxies in front whose `X-Forwarded-` headers are believed, as a JSON list of IPv4 addresses or ranges like `10.0.0.0/8` | `[]`: what a client says of itself there is left out |
| `NETWORK_INSTANCE` | the name this instance gives in its pulse | `local` |
| `NETWORK_PRIVATE_TYPES` | the node types no route shows, as a JSON list | `["grocery_spend"]` |

`NETWORK_PRIVATE_TYPES` is `private_graph_types` of Coherence Network's `native_api.json`: a type added there is
added here too.

## The database

`network/wire.ck` speaks PostgreSQL's own protocol. It signs in by SCRAM-SHA-256 and goes on only when the
server has proved that it knows the password as well. A URL without a password is for a server that asks for none;
a server that skips the proof while the URL holds a password is refused. The statements are prepared
together when a connection opens; one whose table was missing then is prepared again when it is asked for. The values of a request travel apart from the SQL. The connection is read-only, so a statement that writes is
refused by the database. A lost connection is opened once more within the same request; when that does not
help, the answer is 503, and the worker asks the database again after a second. Opening a connection takes three
seconds at most once the host's name is looked up. A code the database refuses with is written to standard error
beside the statement's name.

PostgreSQL 16 or later answers every statement. On an older one the peers and the lattice counts are answered 503,
since they read a stored text only where it is sound JSON.

What a route asks for is read in one transaction, so a page and its count speak of the same rows.

A search takes `%` and `_` as patterns, as Coherence Network does.

The connection to PostgreSQL is not encrypted, so it belongs on a private network. A URL that asks for TLS is
refused.

## Tables, queries and rows

A class describes a row and its members are the columns. One description gives both the question and the reading of
its answer. In the C# view of `network/queries.ck` it reads:

```csharp
TableOf(GRAPH_NODE, "graph_nodes", [Column("id", GraphNode.Id, TEXT_KIND), ..,
    Column("updated_at", GraphNode.Updated, TIME_KIND), ..]);

RowsOf(GraphNodes()).Where(GraphNode.Type == Asks("type"))
    .OrderBy(Descending(GraphNode.Updated)).Limit(50)
```

- **Fields**: `GraphNode.Type` is a value of its own in the nodes, a `b.member-ref`. A member the class lacks is
  refused, both by the query and by the view.
- **Classes**: a query carries the class of its rows, `Select<GraphNode>`, and its rows are a `List<GraphNode>`. A condition over
  another class and a value of another kind are refused before the query runs ([`queries.md`](queries.md), "What a query knows").
- **Null**: a member that may be null is declared so, `string?` in C# and BML, `str | None` in Python, and its column
  is `Nullable`. A class and a column that say different things about it are refused.
- **Order**: a text is ordered by its octets, unless `as-database-orders` leaves it to the database. The routes that
  Coherence Network orders by the rules of its database do so.
- **Kinds**: text, whole number of 64 bits, fraction, truth, time, date, time without a zone, uuid and JSON. A fraction, a
  time and a JSON value keep the text the database wrote, so no digit is lost.
- **Queries**: `where`, `order-by`, `limit` and `offset` on a select; `extended` adds columns worked out from a
  query's rows, `gathered` groups or counts them, `drawn` makes rows of another class, `paired` joins two queries and
  `unfolded` makes rows of a JSON object. The operators are the rows of `table.operators`: a new one is a row, a
  function of one line and a row for each database that has it.
- **Values**: every value given travels beside the SQL as a parameter, a plain value in a query as well as one that
  comes with a request. The latter comes as text and is read by its kind before it is sent.
- **Refused while the query is made**: a member that is no column of the table, a value or a column of the
  wrong kind, a member left without a column, a count or a sum where one row is at hand, a field beside a count that
  nothing gathers by, a limit that differs from row to row, and a class whose rows are already in reach. The last
  would leave open which of the two is meant; `drawn` gives one of them a class of its own.

`data/table.ck` holds a query as a tree of these expressions and says nothing of SQL. `data/postgres.ck` goes through
the tree and writes PostgreSQL's form of it. The type numbers, casts, JSON functions and the SQL of each operator are
rows there and nowhere else, and an operator without a row is refused. [`queries.md`](queries.md) tells how the same
query is asked of a SQLite file and of lists in memory.
Names are written in quotes, whatever they hold; one past PostgreSQL's 63 octets is refused.

`postgres.objects-in` compares the columns an answer declares by number, name, type and form, and reads each value
strictly. A null where none may be, a length that does not fit, text that is not UTF-8 or a number that does not read
makes the whole answer lost, and the route answers 503.

`data/json.ck` writes objects as JSON when the answer leaves. The database has judged a stored JSON value
sound, so only its two ends are looked at here. A time in the usual spelling is judged eight octets at a time and any
other by the strict reader, and a run of values with nothing to quote is written at once. Both answer what the strict
way does, which `ground/network-form.ck` compares.

There is no insert, update or delete, and no other way to join than the inner one. Whether what an expression works
out may be null is what its column says, and is seen when an answer is read, not before. A time comes in UTC.

## Authentication and HTTPS

The NUMS package in `network/wire.ck` derives the SCRAM-SHA-256 key with PBKDF2 and HMAC.
It uses Form’s `id` operation on raw bytes for SHA-256 and asks the operating system for nonce
bytes with `getentropy`. The ground comparison derives the key from the password and server
challenge before comparing both proofs.

Only HTTPS opens OpenSSL, using the paths in `network.platforms`. It requires TLS 1.2 or later.

## The workers

The first process opens the port and starts the others, which take clients from it side by side. They are
processes, not threads: each has its own nodes and its own database connection. One that ends is started
again after a second, and all of them end when the first one does.

One more worker holds the playground, since a method held in one request is there for the next. The
others hand it the playground's requests over a port only this machine reaches.

A request handed on does not hold its worker. The worker watches up to 64 of them beside its door, passes each part
of an answer on as it comes, and takes other clients meanwhile. One whose service sends nothing for a minute,
or closes without an answer, is answered 503. When a client closes its side, its request is given five seconds
more. While 64 are held, the next one to hand on is answered 503, and the routes the database answers go on.

After an answer the worker closes its sending side and waits up to a second for the client to close, so what a
client sends late does not cut its answer short.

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
| `network/wire.ck` | speaks to PostgreSQL, opens TLS sessions, moves octets over sockets |
| `data/table.ck` | describes tables by classes and holds typed queries as trees |
| `data/postgres.ck` | writes those queries as PostgreSQL's SQL and reads its rows into objects |
| `data/json.ck` | writes objects as JSON |
| `network/queries.ck` | describes the graph's tables, asks them, and says what each route answers |
| `network/workers.ck` | starts the workers and answers requests in each |

`network/server.ck` loads what a data worker needs and `network/port.ck` what the playground needs. A
package sees the bindings made before it, so routing, which calls the handlers, is loaded last.
`network/seed.ck` holds the cells and recipes the lattice begins with, and `network/atlas.ck` the examples.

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

It also reads database answers that are whole, empty, refused and cut short, the values of data requests and
their bounds, and which route takes a path. The sign-in is compared with the example of RFC 7677, and with
servers that skip or falsify their proof.
It runs expressions on both engines and compares them, and sends requests that are whole, cut
short, malformed and without a route.

The second part of `ground/network-form.ck` holds the SQL and the values of five queries, the queries and values that
are refused, rows read from the octets of an answer, the answers that are refused, and JSON with every octet
below 128, read back by `translation/json.ck`. It asks all of it as loaded, and again once the package's
functions are machine code. Inside the check the host is not called, so JSON is escaped octet by octet
there; `make check-native` runs the same program by itself, where the host finds the octets to escape.
