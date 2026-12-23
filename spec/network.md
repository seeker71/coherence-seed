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
of one page; for one idea asked for by itself it is 1. A stored value that is no number, date or yes-or-no counts as absent.

For local routes, `OPTIONS` returns 204 with the allowed methods and no body. Browser preflights
allow any origin and the `Content-Type` header. They require no query or evaluation.

The statements are those of Coherence Network's own native routes. The paths under `/api/ideas/` that another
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

A search takes `%` and `_` as patterns, as Coherence Network does.

The connection to PostgreSQL is not encrypted, so it belongs on a private network. A URL that asks for TLS is
refused.

## Authentication and HTTPS

The NUMS package in `network/wire.ck` derives the SCRAM-SHA-256 key with PBKDF2 and HMAC.
It uses Form’s `id` operation on raw bytes for SHA-256 and asks the operating system for nonce
bytes with `getentropy`. The ground comparison derives the key from the password and server
challenge before comparing both proofs.

HTTPS requires TLS 1.2 or later. On macOS it uses the OS copy of LibreSSL at
`/usr/lib/libssl.48.dylib`, a private system interface. Linux uses libssl from
OpenSSL. The paths are in `network.platforms`. A missing provider or a failure
to configure the minimum version stops HTTPS startup.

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
| `network/queries.ck` | holds the statements, their routes and the values they want |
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
