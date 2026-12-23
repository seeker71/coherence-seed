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
| `DATABASE_URL` | `postgresql://user:password@host:port/database`, with `?sslmode=` and `&sslrootcert=` for TLS | only the playground is served |
| `NETWORK_ADDRESS` | the IPv4 address to listen on; `0.0.0.0` is every one | `127.0.0.1` |
| `NETWORK_PORT` | the port, 1 to 65535 | `8010` |
| `NETWORK_WORKERS` | how many processes answer from the database, 1 to 64 | `4` |
| `NETWORK_CERTIFICATE`, `NETWORK_KEY` | a certificate chain and its P-256 key as PEM files, for HTTPS | plain HTTP |
| `NETWORK_SELF_SIGNED` | the names of a certificate to write into those two files when neither is there, as a JSON list | nothing is written |
| `NETWORK_UPSTREAM` | `http://host:port` or `https://host:port` of the service that answers the other routes | they are answered 404 |
| `NETWORK_UPSTREAM_ROOTS` | a PEM file with the roots that service is trusted by | the machine's own: `/etc/ssl/cert.pem`, on Linux `/etc/ssl/certs/ca-certificates.crt` |
| `NETWORK_FRONTS` | the proxies in front whose `X-Forwarded-` headers are believed, as a JSON list of IPv4 addresses or ranges like `10.0.0.0/8` | `[]`: what a client says of itself there is left out |
| `NETWORK_INSTANCE` | the name this instance gives in its pulse | `local` |
| `NETWORK_PRIVATE_TYPES` | the node types no route shows, as a JSON list | `["grocery_spend"]` |

`NETWORK_PRIVATE_TYPES` is `private_graph_types` of Coherence Network's `native_api.json`: a type added there is
added here too.

## The database

`network/wire.ck` speaks PostgreSQL's own protocol. It signs in by SCRAM-SHA-256 and goes on only when the
server has proved that it knows the password as well. A URL without a password is for a server that asks for none;
a server that skips the proof while the URL holds a password is refused, and so is one that asks for more than a
million rounds of PBKDF2, which would hold a worker too long. A sign-in that asks for an extension by `m=` is
refused, as RFC 5802 says, and so is a salt that is not written exactly as base64 writes it. The statements are prepared
together when a connection opens; one whose table was missing then is prepared again when it is asked for. The values of a request travel apart from the SQL. The connection is read-only, so a statement that writes is
refused by the database. A lost connection is opened once more within the same request; when that does not
help, the answer is 503, and the worker asks the database again after a second. Opening a connection takes three
seconds at most once the host's name is looked up. A code the database refuses with is written to standard error
beside the statement's name.

PostgreSQL 16 or later answers every statement. On an older one the peers and the lattice counts are answered 503,
since they read a stored text only where it is sound JSON.

A search takes `%` and `_` as patterns, as Coherence Network does.

### TLS to the database

`sslmode` in the URL says how the database has to show who it is, in PostgreSQL's own words:

| `sslmode` | What happens |
| --- | --- |
| absent, `disable`, `allow`, `prefer` | the connection is plain, so it belongs on a private network. With `sslrootcert` beside it the start is refused, since nothing would be checked with that root |
| `verify-full` | TLS; a trusted root has to have signed the certificate, and it has to name the host. `sslrootcert` names the file with the root; without it the machine's own roots are used |
| `verify-ca` | TLS; a root of `sslrootcert` has to have signed the certificate, and its name is not looked at |
| `require` | the same as `verify-ca` when `sslrootcert` is given, and refused at the start without it: TLS that trusts anyone hides that nobody was checked |

A database that offers no TLS, or whose certificate is not trusted, gets no sign-in, and the reason is written to
standard error. SCRAM goes on inside TLS without binding itself to the connection.

## HTTPS and TLS 1.3

[`network/tls.ck`](../network/tls.ck) speaks TLS 1.3 (RFC 8446), as a client and as a server, in NUMS. No TLS library is
called. It is handed octets and answers octets, and opens no socket itself, so a greeting can be run and altered in memory.

| It speaks | |
| --- | --- |
| Cipher suites | `TLS_AES_128_GCM_SHA256`, `TLS_AES_256_GCM_SHA384` and `TLS_CHACHA20_POLY1305_SHA256` |
| Groups | X25519, then P-256. A side that starts with another group is asked again (HelloRetryRequest) |
| Signatures it checks | ECDSA with P-256 and SHA-256 or P-384 and SHA-384; RSA-PSS with SHA-256, SHA-384 or SHA-512 |
| Signature it makes | ECDSA with P-256 and SHA-256 |
| Beside them | the host's name (SNI), the protocol above (`http/1.1`), key updates, padding, and the records older machines between the two wait for |

The suites stand in the order of the table where the processor has instructions for AES, since AES-GCM then takes about a
quarter of the time of ChaCha20-Poly1305. Where it has none, ChaCha20-Poly1305 comes first, being the faster
one there (`tls.suites-wanted`, [`spec/cipher.md`](cipher.md)). A server takes the first suite of its own order that the
client names. After a question for another group the suite stays the one the question named.

One key seals at most 2^24 records with AES-GCM, which is below the limit of RFC 8446, section 5.5. A side that has sent
that many changes its key before it sends more. When the other side goes on past it, this side asks it for a new key.

TLS 1.2 is not spoken: the greeting ends with `protocol_version`. Tickets for a later connection are read past, early data is not taken, and a client certificate is
never sent: a server that insists on one ends the connection.

What may come next is a table, `tls.turns`. A message that is not waited for, one that goes on past a change of keys, a
record inside a message, a record, message or greeting that is too long, and a hello with more than 16 keys are refused
with an alert of the standard. An end of the line without `close_notify` is told apart from a sound end. When the service behind
`NETWORK_UPSTREAM` ends that way, the client of a half-given answer is not told that it is whole either: over HTTPS
it gets no `close_notify`. Over plain HTTP nothing can tell it.

A client checks the chain, the host's name and the time, by [`crypto/certificate.ck`](certificates.md). No setting skips
that. Someone with a certificate of their own names it as the root.

### Serving HTTPS

`NETWORK_CERTIFICATE` and `NETWORK_KEY` name PEM files. The key is a P-256 key; another kind, or one that does not go with
the certificate, ends the start with a text that says so. With `NETWORK_SELF_SIGNED` the first start writes both files
itself, a certificate that signs itself for 397 days and a key only its owner can read, and later starts use them. One
file without the other ends the start. A client is told to trust that certificate, and no trust store is touched:

```bash
NETWORK_SELF_SIGNED='["localhost", "127.0.0.1"]' NETWORK_CERTIFICATE=here.pem NETWORK_KEY=here.key make network
curl --cacert here.pem https://localhost:8010/api/health
```

A greeting has ten seconds in all, as the request after it does, and five for each wait. The greeting holds the worker, as
reading a request does.

### Before relying on it

- **No one outside this project has reviewed it.** What holds is what is compared below.
- **Its timing is not proven constant**, in the greeting or in the ciphers under it. Finding where a record's padding
  begins reads every octet, whatever they are; what is done with the content after that takes time by its length.
- **Secrets stay in the process.** They leave the connection's record when they are no longer needed, and the nodes that held
  them are not written over.
- Revocation is not asked, and the limits of the certificate checks are in [`spec/certificates.md`](certificates.md).

### How it is held

`ground/network-form.ck` replays two greetings recorded once with OpenSSL, a server's and a client's, each with a question for
another group and with `TLS_AES_256_GCM_SHA384`: whole, and octet by octet, with the end of the line judged after every
octet. The two traces of RFC 8448 with a full greeting, sections 3 and 5, use AES-128: their key schedules and end-of-greeting
values are compared, and every protected record is written and opened as it stands there. With each suite, data passes before and after a change of
keys, and over the limit on records. Octets of every message are altered one
at a time and refused; the version in the head of an open record is the one thing the standard says to ignore.
Every kind of message is offered in every state, under the right keys, and only the awaited ones pass. The
rest are fragments, padding, an empty list of protocols, limits, wrong hosts, roots, times and signatures, and a suite that was not offered or is another than the question named.

## The workers

The first process opens the port and starts the others, which take clients from it side by side. They are
processes, not threads: each has its own nodes and its own database connection. One that ends is started
again after a second, and all of them end when the first one does.

A run of `ck` stops now and then to compile what it walks most, which takes seconds. A worker that answers from the
database does not, since a client would wait them out: where the clients, the database or the other service speak TLS, the
ciphers and curves are compiled before it takes the first one.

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
| `crypto/cipher.ck`, `crypto/curve.ck`, `crypto/certificate.ck` | digests, sealed text, shared secrets, signatures and certificates |
| `network/tls.ck` | speaks TLS 1.3 over octets |
| `network/wire.ck` | speaks to PostgreSQL, moves octets over sockets, with TLS where it is asked for |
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
