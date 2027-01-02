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
| `GET /api/graph/nodes/{node_id}/revisions` | what a node was before each of its changes, newest first: [its history](#what-a-node-was) |
| `GET /api/ideas/{idea_id}/children`, `/api/ideas/{idea_id}/activity`, `/api/ideas/{idea_id}/specs` | what belongs to an idea: the ideas under it, what happened to it, its specs |
| `GET /api/edges`, `/api/edges/{edge_id}`, `/api/graph/nodes/{node_id}/edges`, `/api/concepts/{concept_id}/edges` | edges by type and end, one edge, the edges at a node, each with a few words of the nodes it joins |
| `GET /api/concepts/{concept_id}`, `/api/concepts/domain/{domain}` | one concept with its story, the concepts of a domain |
| `GET /api/concepts`, `/api/concepts/scenes`, `/api/concepts/stories` | the concepts, scenes and stories, newest change first, with `limit` and, for the concepts, `offset` |
| `GET /api/concepts/search` | the concepts whose name or words hold `q`, then those with it among their keywords |
| `GET /api/concepts/stats` | how many concepts, kinds of relation and axes there are |
| `GET /api/places/{place_id}/presences` | who is rooted at a place |
| `GET /api/interest/community`, `/api/interest/stats` | who feels drawn and may be found, and how many there are ([below](#who-feels-drawn)) |
| `POST /api/resolve/query` (with `NETWORK_WRITES`) | the concepts and presences that hold the words of a question, and the edges among them; it writes nothing |
| `GET /api/concepts/{concept_id}/voices`, `/api/concepts/voices/recent` | what people said of a concept |
| `GET /api/concepts/{concept_id}/carried-by`, `/api/presences/{presence_id}/resonances`, `/api/presences/{presence_id}/places` | who resonates with a concept, what a presence resonates with and where it is rooted |
| `GET /api/reactions/recent`, `/api/reactions/{entity_type}/{entity_id}`, with `/summary` or `/threads` | reactions, counted or as conversations |
| `GET /api/inspired-by`, `/api/contributions`, `/api/proposals/by-idea/{idea_id}` | who inspires a contributor, contributions, the proposal an idea came from |
| `GET /api/translations/{entity_type}/{entity_id}?lang=..` | the wordings of a thing, all current ones or the history of one language |
| `GET /api/substrate/equivalent/{domain}/{name}` | the cells with the shape of one |
| `GET` and `POST /api/federation/nodes`, `GET /api/federation/nodes/count` | the machines that lend a hand; one makes itself known; how many there are |
| `GET /api/federation/nodes/{node_id}/messages` | what was written to a machine or to all, which counts as read from then on unless `mark_read=false` |
| `GET /api/workspaces`, `/api/workspaces/{workspace_id}`, `/api/workspaces/{workspace_id}/vitality` | the workspaces, one of them, its vitality |
| `GET /api/health`, `/api/native/health`, `/api/health/pulse`, `/api/ready` | whether the database answers and holds the graph tables, with the version and how long the worker that answers has run; 503 and `degraded` when it does not; `/api/ready` answers 503 until it does |
| `GET /api/substrate/cell/{domain}/{name}` | one named cell with the numbers of its blueprint, its base, and the recipes that read and make it; the name may hold slashes |
| `GET /api/health/persistence`, `/api/health/db-contention` | the tables the service rests on; the oldest transaction and the waiters on locks |
| `GET /api/pulse/self`, `/api/pulse/now`, `/api/pulse/peers` | the breath of this instance and the last one held of each peer |
| `GET /api/substrate/lattice/stats` | counts of cells, recipes and blueprints |
| `GET /api/ping` | that the service answers, and its time |
| `POST /api/views/ping` | keeps one view of a page and counts it for the day; it pays nobody, and `attention_contribution_id` is null |
| `GET /api/views/stats/{asset_id}?days=30` | the views of one page over 1 to 365 days, by day and by who sent people there |
| `POST /api/meetings/anonymous-traces` | keeps a visit without a name, and answers what is known of that visitor |
| `GET /api/views/discovery/{asset_id}`, `/api/views/contributor/{contributor_id}` | who found a page through whom; what a contributor looked at |
| `GET /api/contributors`, `/api/assets`, `/api/assets/{asset_id}`, `/api/assets/{asset_id}/contributions` | contributors, the things that were made, and what was given to one |
| `GET /api/contributors/{contributor_id}` | one contributor, by id or by name |
| `GET /api/spec-registry`, `/api/spec-registry/{spec_id}` | the specs, and one of them |
| `GET /api/coherence/score` | how well the network holds together, signal by signal, with what each was worked out from |
| `GET /api/inventory/flow?idea_id=..` | the flow of one idea: its specs, the way there, what was made, how it was checked, who took part, and where the work halts |
| `GET /api/concepts/{concept_id}/related`, `/api/ideas/{idea_id}/concepts`, `/api/specs/{spec_id}/concepts` | what is tagged with a concept, and the concepts of an idea or a spec: no route tags any more, so these are empty |
| `GET` and `POST /api/evidence`, `GET /api/evidence/asset/{asset_id}`, `POST /api/evidence/{evidence_id}/verify` | what was handed in as evidence, and that it was verified |
| `GET /api/substrate/histogram/{domain}` | how the cells of a domain are spread |
| `POST /api/hati/mesh/organs/announce`, `/api/hati/mesh/organs/heartbeat`, `/api/hati/mesh/channels/offer` | an organ of the mesh says who it is, that it listens, and what channel it offers |
| `GET /api/hati/mesh/organs`, `/api/hati/mesh/channels` | the organs heard lately and how each stands; the channels they offer |
| `POST /api/runtime/events` | keeps what a service measured of one request |
| `GET /api/feed/personal` | what happened around one contributor |
| `GET /api/ideas/{idea_id}/translations/{lens_id}` | an idea seen through a lens, with the concepts nearest to both |
| `GET /api/field-stories/{slug}/trace/{selector}/{value}` | one line of the traces kept beside a story, found by month, language, source and the like |
| `GET /api/runtime/change-token`, `/api/runtime/events` | a word that changes when the rows do; the requests measured lately |
| `GET /api/agent/tasks`, `/api/agent/tasks/{task_id}`, `/api/agent/tasks/{task_id}/log` | the tasks of the agents, one of them, and what it said |
| `GET /api/agent/tasks/count` | how many tasks have each status and what changed lately |
| `GET /api/ideas/count`, `/api/pipeline/pulse` | how many ideas there are by how far they are proven; where the work on them stands, kind by kind, which ideas move, and the first thing that holds the work up |
| `GET /api/doors` | whether the [doors people use](#the-doors) are open, as each device that looks at them said last |
| `GET /api/news/feed` | the [news](#the-news) that is held, the newest first, of all sources or of those with a word in their name |
| `GET /api/vision/aligned` | who and what is aligned with the vision: communities, places, gatherings, practices and networks |
| `GET /api/vision/{domain}/hub`, `/realize` | what the page of a domain is made of, and how its vision becomes real |
| `GET /api/agent/tasks/active`, `/api/agent/tasks/activity` | what is at work and what happened, while no task is stored |
| `POST` and `GET /api/presence/{entity_type}/{entity_id}`, `GET /api/presence/summary` | that someone is here, and how many are, over the last 90 seconds |
| `GET` and `POST /spark`, `GET` and `POST /spark/{tag}`, `GET /spark/{tag}/still` | [a wish](#a-wish): the page it is written on, the wish sent, looked at, forgotten |
| `POST /api/onboard`, `POST` and `GET /api/auth/keys`, `DELETE /api/auth/keys/{key_id}`, `GET /api/auth/whoami` | [a contributor's keys](#keys): asked for, listed, taken back, and who a key says is here |
| `POST /api/contributors/graduate`, `POST /api/contributors/claim-by-identity` | [a visitor becomes a contributor](#people), and is found again |
| `POST /api/edges`, `DELETE /api/edges/{edge_id}`, `PATCH /api/graph/nodes/{node_id}`, `POST /api/graph/nodes/{node_id}/revisions/{revision_number}/restore` | [joining and refining nodes](#joining-and-refining), with a contributor's key |
| `POST /api/entity-views/{entity_type}/{entity_id}`, `DELETE /api/entity-views/{entity_type}/{entity_id}/{lang}` | a concept or an idea [told in another language](#told-in-another-language), and that taken back, with a contributor's key |
| `POST /api/inspired-by`, `DELETE /api/inspired-by/{edge_id}` | who inspired a contributor, by name |
| `POST /api/ideas`, `PATCH /api/ideas/{idea_id}` | [an idea kept, and changed](#ideas-voices-and-arrivals) |
| `POST /api/concepts/{concept_id}/voices`, `POST /api/reactions/{entity_type}/{entity_id}`, `POST /api/federation/nodes/{node_id}/messages` | a voice, a reaction and a message kept |
| `POST /api/interest/register` | someone who feels drawn arrives |
| `GET /substrate/form?expression=..&mode=..` | the page, with the answer and the examples |
| `POST /api/substrate/form` | the answer as JSON, for `{"expression": "..", "mode": ".."}` |
| `GET /api/substrate/form?expression=..&mode=..` | the same answer |
| `GET /api/substrate/form/atlas` | the examples as JSON |

A list takes a `limit` from 1 to 500 (50 without one) and an `offset`, and `/api/ideas/resonance` a `window_hours` from 1
to 87600. The `selection_weight` of an idea is its share among all the ideas that match the request, not only those
of one page; for one idea asked for by itself it is 1. A page of
contributions has 100 rows without a `limit` and 1000 at most. The members of an answer come in an order of their own. A stored value that is no number, date or yes-or-no counts as absent.

For local routes, `OPTIONS` returns 204 with the allowed methods and no body. Browser preflights
allow any origin and the headers these routes read, such as `X-Contributor-Id`. They require no query or evaluation.

A moment is written the way each route has always written it. The routes Coherence Network answers natively, such as `/api/ideas` and
`/api/graph/nodes`, leave out the zeros behind a second. The others write six digits or none, some with `Z` for the zone and some
with `+00:00`; `network.form-of` has the lists.

A path is unescaped before it is parted, so `%2F` parts it as `/` does, as in the Python service.

The routes ask what Coherence Network's own native routes ask. The paths under `/api/ideas/` that another
service answers, such as `/api/ideas/progress`, are rows of `network.elsewhere`, looked at before `{idea_id}`. `/api/providers/stats` reads
measurements that the other service keeps in files, and `/api/inventory/system-lineage` the files of its specs; both stay there. `/api/profile/{entity_id}`
tells a hash that `/verify` and `/sign` work out again from what that process holds, so the profile stays beside them. Every other request, of any method, is handed to
the service `NETWORK_UPSTREAM` names, so one address answers for both.
Without that setting nothing is handed on: a path this service does not know is answered 404, a known path with a method it does not take 405 with the methods it takes in `Allow`,
and a question only another service could answer 501. `OPTIONS` names the methods of each path this service answers, from the same table (`network.ways-here`), and any origin may ask.

| Status | Its reason |
| --- | --- |
| 400 | a request that breaks HTTP's rules, such as two lengths that differ or no `Host` |
| 404 | no route, or no such value in the graph |
| 408 | a request whose body stops coming, or comes too slowly |
| 413, 414, 431 | a body past 65,536 octets, or past 1,048,576 where another service answers; a first line, or headers, past their limit |
| 422 | a value the route cannot read, such as a `limit` out of bounds; an expression or a mode the playground cannot take; a body a route that writes cannot take, with the place in it and the reason, a body that is not UTF-8, or a text with the character U+0000, which no text column holds |
| 500 | the database refused a stored value, and its code is written to standard error; or an answer could not be written from what was found. That request alone is lost, and its route is named there |
| 501 | a body in chunks that is in another coding too, such as `gzip, chunked` |
| 503 | the database or the other service did not answer, or the answer is larger than a worker holds, or as many requests are handed on as a worker watches, or a change could not be kept. When the database is lost while it keeps one, the answer says it is not known whether it was kept |

What is still to come is in `make ask Q='saved("open-gaps")'`.

### Where the answers differ from the Python service

- `/api/concepts`, `/api/concepts/domain/{domain}` and `/api/concepts/{concept_id}` tell `name` and `description` in the language of `lang`, else in the first one of
  `Accept-Language` that is among `network.tongues`, from the `canonical` row of `entity_views`; without one they come as they were written. Python has a missing wording made by a machine.
  One concept asked for without a language comes in the one it was last written in, as in Python, and `language_meta` says which.
  Its story comes in that language too when a person wrote or translated it. A machine's translation of a story is told in French and Portuguese (`network.wordings-asked`); in another language the story stays
  as it was written, and `GET /api/translations/concept/{concept_id}?lang=..` still tells the one that is kept.
- Elsewhere a name written in another language is that service's own work: a request with `lang` or `Accept-Language` for one goes to
  `NETWORK_UPSTREAM`.
- `/api/graph/nodes/{node_id}/edges` takes an old name of a node as well as its present one. The Python service looks for old names
  too, in a way that finds none in PostgreSQL.
- Where two nodes are joined by more than one edge, `/api/concepts/{concept_id}/edges` tells the oldest. The Python service
  tells the first its database gives, which has no order.
- Where the Python service sets no order, there is one here: the cells of one shape come by id, and the current wordings of a
  thing with the newest first.
- The edges of a node of a private kind are an empty list, as for a node that is not there. Python says 403, which tells that
  there is one.
- An idea nobody stored is known here where a spec or a lineage link names it, or where it is one the service has of itself.
  Python also finds ideas in what its process saw lately, in commit evidence and in contributions.
- An idea with a number that is none or out of bounds, or with no name, is told here. Python leaves it out.
- Without `NETWORK_UPSTREAM`, a request for another language is answered in English, also for one the network does not have.
- The name of a domain comes back with its ASCII letters small; Python makes all letters small. Both find the same concepts.
- A time stored without a zone is told in UTC, and a contribution without an id has null for it, where Python makes one up.
- A refused value is answered 422 with one sentence, where Python tells it as a list of errors.
- A contributor without a stored id has one worked out from the name, the same each time. Python makes up another for each answer.
  Contributors, assets and contributions tell when they were stored, where Python tells the moment of the question.
- The log of a task comes from its row. Python looks first for a file on its own disk.
- What a runner tells of its work is held in the memory of the Python process. No runner tells
  this service anything, so `/api/agent/tasks/active` and `/activity` are empty here. The header `X-Live-Mark`, by which a page asks Python whether anything moved, is not sent here.
- Who is present is held by one process here, for at most 10,000 heartbeats in all; past that a new one is answered 503 until older
  ones are over, while those already counted go on. So one client that makes up visitors can fill it for a while. The name of what is
  met has 512 octets at most. Those the other service was told of are not known here.
- An idea through a lens always says `cached: false` with the moment of the question, since each is worked out anew. Python says
  `true`, with the moment it was first told, for one it has kept.
- `/api/runtime/events` reads the newest 5000 events as Python does, which keeps what it read for 45 seconds; here each request asks.

- The flow of an idea is told from the rows of the moment; Python keeps an answer for 30 seconds and more. All ideas at once, an idea
  nobody stored, more than 200 files of evidence, and any flow once contributions or evidence are stored in the database, go to `NETWORK_UPSTREAM`; without it they are answered 501.
- The pages of the vision are made of all nodes that name them, where Python looks among the 500 of each type that changed last. A property that is no text
  is told as JSON writes it (`true`, not `True`).
- The news is put in order by the moment it was published, where Python compares the dates as they are spelled. `refresh=true` asks no source. An order by a
  point of view (`pov`) and another language are left to `NETWORK_UPSTREAM`; without one the news is told in its own order and words.
- The score, the count of the ideas and the pulse of the work count the ideas that are stored. Python adds those only named elsewhere. The samples of a histogram have an order of their own.
- Evidence that is posted here is held in memory, as Python holds it, and is gone after a restart. It is kept only
  where `NETWORK_WRITES` is `yes`; elsewhere its routes go to `NETWORK_UPSTREAM`.
  When there is no more room the oldest evidence goes first. `/api/evidence` shows the newest first, 100 at a time, with `limit` and
  `offset`. The settlement of the Python service does not know of it.
- A contributor's stored mail address is not shown. The field holds an address made from the name.
- One event of an idea weighs at most a million in its flow.
- An organ of the mesh is told by the newest it said, and the one heard last comes first. Python goes on to the older events, so there the
  oldest one it looks at counts, and is the time the organ was seen.

- `/api/federation/nodes` tells every machine as idle: what each did for the tasks was in the memory of the Python process.
  The machines come in the order they were first known.
- `limit` counts the unread messages of a machine, so poll after poll reaches the oldest. Python takes the newest `limit` first and leaves out
  the read ones after, so an unread message behind them is never shown.
- A message written with `POST /api/federation/nodes/{node_id}/messages` is kept as a row and found by the readers of messages. It is not put into the graph of recipes on a disk, so the answer has no `graph_ack`,
  and no open stream is told of it. A message is read here by its row. `since` compares moments by their octets,
  so one a part of a second later is later; Python leaves that to the rules of the database.

- Traces of visits, the nodes whose id begins with `anonymous-meeting:`, are in no list, count, search or neighbourhood (`network.visible-in-list?`), as in Python's list. One of them is told by its id.
- The scene and story lists answer in English whatever `lang` says. `/api/concepts/stats` tells `user_edges` and `user_concepts` as 0, since no route makes them.
- `/api/resolve/query` looks for up to eight telling words of the question inside the name, the words, the story, the tagline and the note of a node, so `sing` is met in `singing`. Two of them have to be there, or
  the only one. Python takes whole words, asks for two also of a question with one, and reads what a presence has made as well.
- A place that is not here, or is private, answers with no name and no presences. A presence whose node is not here is left out.

### Who feels drawn

`GET /api/interest/community` tells those who set `consent_findable`. The name, the place and the skills are told only with the consent for each; without it the name is "A resonant soul". What a person offers and
the roles they feel are told of everyone who may be found, as in Python. The address, the message and the consents are told to nobody. In `GET /api/interest/stats` a region counts only for a person who shares the
place; Python counts it for all.

### Routes that write

They are answered here only where `NETWORK_WRITES` is `yes`; otherwise they go to `NETWORK_UPSTREAM` like any path this
service has no route for. Each is a row of `network.acts` in [`network/acts.ck`](../network/acts.ck): what it hears, what it
asks the database, what it changes and what it tells. The body is read into an annotated class
([`annotations.md`](annotations.md)), and the questions and the changes are typed ([`queries.md`](queries.md)).

The worker takes the route list and the additional views and projections at startup. The dispatcher in `network/queries.ck` and the worker compile against these types. The concrete actions in `network/acts.ck` read class declarations through Form at runtime.

The changes of a request are kept together or not at all. A view is counted by the database itself, with
`adding-or-changing`, so a page many open at once loses no count and no request is tried again for it. A visit's facts are
worked out here: where two requests write the same visit, the later one asks again and goes on from what the first one left,
40 times at most.

What differs from the Python service:

- A view kept here is not in the list the Python process holds in its memory for its settlement. The rows in the database are the same.
- A number written as `5.0` or `"5"` where a whole number belongs is refused, and so is a key of spaces only (422, where Python says 400).
- A concept is counted with its entries in PostgreSQL's order. Where the day's concepts are not an object of numbers, the view is still counted.
- `GET /api/meetings/anonymous-traces`, the list of all visits, is answered by `NETWORK_UPSTREAM`.

### Keys

**What is shared here is tended by everyone.** Whoever has a name here, by a key or a `claim_token`, may refine any public node or idea and may join or part public nodes, whoever made them. Two things stay with the
person they belong to: a contributor's own profile, and what is said in that person's name. Your name goes with each change, and the state before it is kept beside it. A parted edge comes back whole in the answer,
so sending it to `POST /api/edges` joins it again. For a node, everyone can see [what it was](#what-a-node-was), and whoever may tend it can bring that back; that is a change like any other.

**A proof is believed, a claim never.** Every route that writes asks one place who the request proves to be: `network.proven-names`, with `network.operator?` beside it.
A proof is a contributor's key (`Authorization: Bearer` or `X-API-Key`), that contributor's `claim_token` (a member of the body, or `X-Claim-Token` where there is no body; the body goes first),
or the operator's key and the admin's key. A name, a mail address, a wallet, a public key, a device, an `author_id` and `X-Contributor-Id` are claims: they are kept as such, and open nothing.
Names and ids are compared whole; nothing is cut off what was sent.

`network/keys.ck` gives a contributor a key, lists those that person has, takes one back and says who is asking. The rows are those the
Python service writes, so a key given by either one is taken by the other. Only the SHA-256 digest of a key is stored; the key itself is
in the one answer that gives it, and nowhere else.

A name nobody has yet is given to whoever asks first. It is held as soon as a key or a row is here under it, with or without `contributor:` before the id and
whatever the case of its letters. One address belongs to one node: what is already the `slug` or `presence_slug` of a node is no new name (409), and neither is it the id of a new idea. A new name holds no `/`, `:`, `,` or backslash, and `system`, `operator`, `admin`, `anonymous` and `coherence` are kept for the service. A name whose contributor is
here without a key is given only to who shows the `claim_token` that [graduate](#people) gave, or `NETWORK_ADMIN_KEY` in `X-Admin-Key`; anyone else is told 409, and how to claim it.
Python gives such a name to whoever asks. Once there is a key, another key needs one of that name that still stands, or the admin's. A name whose keys were all taken back stays held.
A person sees and takes back only keys of their own name; the key of another is answered 404.

Every text has a longest length, asked before its letters are gone through. A form has at most 32,768 octets, one for an idea or a node 65,536, and at most 64 levels (`network.form-within`); beyond that it is 422.

Two requests may ask for one free name at the same moment. Each takes a lock of PostgreSQL by that name before it writes, and afterwards
makes sure its row is the only one, so the first is given the key and the other one is told 409. `network.alone` names what a change is to be
alone with. The Python service takes no such lock, and what is made sure of afterwards holds beside it too.

What differs from the Python service:

- The key, the contributor's node and the link to an identity are kept together or not at all. Python gives the key also where the others fail.
- No row is added to `graph_node_revisions` for a new contributor, and no `X-Attributed-To` header is sent back.
- A header whose octets are not UTF-8 counts as not sent, except `X-Admin-Key`, which is then refused.
- An object that says one member twice is refused, and half of a surrogate pair is refused with 422.
- What may be a letter in a name goes by Unicode 17.
- `/api/auth/keys/recover`, `/api/auth/verify/` and `/api/identity/` are not here; a lost key is given anew by the admin.

### People

`network/weave.ck` writes the people of the network. Whichever route brings somebody new, the row is made in one place, `network.person-arrives`, alone with the name. `graduate` makes a contributor of a visitor, with an id from the name and the device. The answer holds a `claim_token`, which is kept only as a digest
and proves that contributor from then on. Who sends a proof is told their own id. Without one there is always somebody new, also for a name, a device or an address that is here already:
the id then ends in letters of its own. An address, a public key and a wallet are kept as `unverified` and shown by no route. Python answers with the contributor who has that address.

`claim-by-identity` tells the id, the name and the inviter of whom a key or a `claim_token` proves. For an address, a key of another kind or a wallet it is the same 404, known or not.

The routes that show nodes leave out `email`, `unverified` and `claim_digest`; Python's show the address.

### Joining and refining

`network/ties.ck` writes edges and changes nodes. Each route asks who you are (401 without a proof):

| what | who |
|---|---|
| `POST /api/edges` | anyone with a name here; an edge that starts at a contributor is that person's own word |
| `DELETE /api/edges/{edge_id}` | anyone with a name here; an edge that starts at a contributor is parted by that person or by who made it |
| `POST`, `DELETE /api/inspired-by` | the contributor it starts at; `DELETE` also who made it |
| `PATCH` of a contributor | that person; one nobody has claimed yet (`claimed` is false) is tended by anyone with a name here |
| `PATCH` of another node, or of an idea | anyone with a name here |

What is somebody else's own is answered 403; the operator and the admin may do each of these. A maker is kept as the whole node id (`created_by` of an edge, `made_by` of an idea).

A private kind (`NETWORK_PRIVATE_TYPES`, and every kind that begins with `household` or `grocery` and `service_request`, also when the setting leaves one out) is told as one that is not there, by reads and writes alike (`network.closed-type`).
The properties sent with `PATCH` are laid over those kept; together they have at most 65,536 octets. What the keys, the claims and the cleaning read (`network.guarded-names`) is kept as it is: sent back unchanged it is passed over, and with another value it is 422.
A node is found by its id or its `slug`, as by `GET`. An address that belongs to another node is 409. What changes nothing writes nothing: the answer is 200 with the node as it stands, and `1.0` and `1` are one number.
The row as it was before each change goes to `graph_node_revisions` in the same transaction, with the names of what changed; Python keeps the row as it is afterwards. The answer to a removed edge holds the whole edge.

### What a node was

`GET /api/graph/nodes/{node_id}/revisions` tells the changes of a node with `limit` (20, at most 100) and `offset`: `revision_number`, `captured_at`, `author` (null when nobody knows), `fields_changed` and `snapshot`.
`snapshot` is the state before that change, with the fields `GET` of the node shows and no others. A row of Python holds the state after its change (its id is a UUID with hyphens, `network.kept-after?`), so
the state before is taken from the row of the number below it. Where that one is not there, as before the first, `snapshot` is null.

`POST .../revisions/{revision_number}/restore` brings that state back: name, description, phase and properties, also taking out what came later. It needs no body. It goes the way of `PATCH`: whoever may refine
the node may do it, their name is kept with it, and the state it replaces is one more revision, so it can be undone the same way. What `PATCH` may not change stays as it is now. A snapshot that is null is 409,
and so is an address that belongs to another node by now.

`POST /api/inspired-by` keeps the name as given and does not look for it on the web, as Python does, so `presences` and `creations` are empty and the weight is 0.4. A name that is here already
is met again, whatever its letters' case. It does not attune the node to concepts anew.

### Told in another language

`POST /api/entity-views/{entity_type}/{entity_id}` tells a `concept` or an `idea` in one language. Anyone with a name here may, as with `PATCH`; the author is who proves it, and an `author_id` in the body is passed over.
The body holds `lang`, one of `network.tongues`, and what is said: `content_title`, `content_description`, `content_markdown`. A part that is left out stays as that language has it.
`author_type` is `original_human`, `translation_human` or `translation_machine`. A translation names `translated_from_lang`; `translated_from_hash` is taken from the wording told in that language now, for English without one from the node itself.
A translation by a machine never becomes the language a concept is told in when nobody asks for one. `translator_model` and `notes` are kept as given.

The new wording is `canonical` at once, and the one before it stays as `superseded`, so `GET /api/translations/{entity_type}/{entity_id}?lang=..` tells all of them. What says the same again writes nothing. Changes to one language of one thing take turns.

`DELETE /api/entity-views/{entity_type}/{entity_id}/{lang}` takes back what is told in a language: the thing is told as it was written again, the row stays, and its `notes` say who took it back.

### Ideas, voices and arrivals

`network/planting.ck` keeps ideas. Anyone may offer one, as in Python; its id has letters, digits, `-`, `.` and `_` only, so that no idea can stand where a contributor would. With a proof its maker is kept, and anyone with a name here may [refine it](#joining-and-refining).
The answer is the node of the idea; the scores are in `GET /api/ideas/{idea_id}`. `interfaces`, `tags`, `open_questions` and the check of a pillar are left out.

`network/voicing.ck` keeps voices, reactions and messages. An `author_id`, with or without `contributor:` before it, is kept as that person's id with that contributor's proof; otherwise the words are kept under the name given, without an id, and the answer is 201 all the same. Who speaks without an `author_id` and without a proof
becomes a [contributor](#people) by name and device when nobody is here under that id, and the answer holds the `claim_token` once. A reaction to a concept, an idea, a spec, a contributor, a community, an asset or a voice asks that it is here (404); the
other kinds are pages without a row, and nothing is looked for. A message needs a proof. A `from_node` that names a contributor or the service itself needs that one's (403); a machine's name is kept with anyone's. `sent_by` in the payload tells who was proven, whatever was sent there.

`network/interest.ck` keeps who feels drawn: a node of the kind `interested-person`, a contributor as `graduate` makes one, and an edge to each role whose concept is here. Without `consent_share_name` the contributor is called `someone`, in the name and in the id. That kind is private besides those of `NETWORK_PRIVATE_TYPES`
(`network.kinds-apart`), so no route for nodes and edges shows it. Python's shows these people with address, place and message whatever they consented to.

### What is cleared away

With `NETWORK_RETENTION_DAYS`, `NETWORK_NEWS_SOURCES` or `NETWORK_DOORS` one more process stands beside the workers (`network/gather.ck`). It answers nobody. With a number of days it clears away: at the start and every six hours it takes out
what is older than those days and belongs to nobody: the measured requests in `runtime_events` (`network.measured?`), the views in `asset_view_events` without a
contributor, and the visits without a name that nobody came back to with one. It goes on in steps of a thousand rows, each kept by itself with a rest
after it, over a link of its own. What the database did not do is tried again after ten minutes. `network.trimmings` has the kinds.

A measured request is a row whose `source` is `web` or `web_api`, as the website and Python's middleware write them, or whose notes carry the `tracking_kind`
`api_route_request` or `api_route_request_aggregate`, Python's mark for one request and for a minute of them. Whatever else that table holds stays for good, above all what the organs of the
mesh say of themselves (`/api/hati/mesh/organs/announce`, `/organs/heartbeat` and `/channels/offer`): that is its memory, not a measurement. The three routes write rows with neither mark.
`GET /api/hati/mesh/organs` reads the newest notes of all organs together, four for each organ asked for and 100 at least, along the index on `recorded_at`, and takes from them the last word of each organ.
Its time follows the requests that lie between those notes, not the notes kept before them. An organ silent for longer than those notes reach is not listed, as in Python.

### The doors

With `NETWORK_DOORS` the same process looks at the pages and answers people come for, and says on the mesh what it saw (`network/doors.ck`).
The file has `doors`, each with a `name`, a `url` and the texts it `holds`, and `broken`, the texts of a page that went wrong. A door is open when it
answers 200 and its body has every text of `holds` and none of `broken`; they are searched as they are written. Other members are passed over, and the file is read anew for each round.

A round begins half a minute after the start, and then five minutes after the last one ended. It comes before clearing away and before the next source of news, so it waits for one of those at
most. A door has 15 seconds in all. Where one was closed, the closed ones are asked once more 20 seconds later, and only that second look counts.
Where no door answers and no name server says where any of them is, this side is blind, and nothing is claimed of the doors.

The process speaks as the organ `nums-<NETWORK_INSTANCE>`, through the rows of `/api/hati/mesh/organs/announce` and `/organs/heartbeat`, with one text as its active channel:

    doors 9/9 open
    doors 7/9 open; closed: Website (answered 502), Ideas page (no answer)
    doors unseen

It writes when the text changed, else a quarter of an hour after it last wrote. What the database did not keep is said again after the next round.

Any organ whose active channels have a text that begins with `doors ` is a witness: a phone, a laptop, this process. `GET /api/doors` tells the last word of
each: `said`, `open` and `of` (null where it saw nothing), the `closed` doors with their reasons, `last_seen_at`, and `fresh`, which is so for 45 minutes. `overall` counts the fresh ones:
`closed` where one of them saw a closed door, else `open` where one saw them, else `unseen`.
It reads the newest 800 notes of all organs, or as many as `reach` says, 100 to 800. A channel may hold a comma: such a list is kept as a JSON list, others with commas between.

### The news

A request for `/api/news/feed` never waits for a source. The process beside the workers asks the sources one after the other, each for at
most eight seconds of its answer and 4 MB, and holds up to a hundred items of each. An answer in chunks is taken in by the reader that takes the body of a
request, and by its rules: it is whole once the last chunk, its trailers and the empty line are read. We ask for the text as it is: a feed is small and
asked for four times an hour, and plain text needs no step that can fail. One that comes in gzip all the same is unpacked after the chunks are off, up to the same 4 MB of text (`data/deflate.ck`). It is taken
whole, with its sum and its size, or not at all: the error stream then says that the source sent a packed answer that ends too early, that does not agree with its sum, or what else it was. Another coding is not read. A quarter of an hour after a round it begins the next, with the file of sources read
anew. It writes the items on a board, a file without a name that the first process opened, and each worker reads the board when it was written anew.
While nothing is on it the answer is an empty list at once, and its `gathered_at` is null; after that it says when the board was written.
Where that file names no active source, the news goes and `gathered_at` says when; where the file is gone or is not a JSON list, the news
stays and the file is read again after the same time.

What a source sends is data. RSS, RSS 1.0 and Atom are read, by marks and without a schema. A name counts by the namespace its prefix is bound to where it stands,
whatever the prefix is; one that is bound to nothing counts as it is written (`network.feed-schemas` has the namespaces). An address that is not `http` or `https` is left empty, and octets that are no UTF-8
are read as Latin-1. Markup in a title or a text is gone through and its words kept, with a blank where a paragraph or another block begins or ends.
Most sources send a page as the words of a story, in marks of its own or written out with references: RSS always may, Atom says so by the type `html`. What it says is read the same way once more, so a reader sees words
and no markup, one blank between two of them, without the last line that says where a post appeared first (`network.shown-words`). The address of an item is
the text of its link; else the link that says `alternate` or no relation, a page before another form; else a `guid` that is an address. A link to the feed itself, to an enclosure or to the
answers is not the item: where there is no other, the address is empty. A relative one is seen from `xml:base`, which
the feed, its channel, the item and the link may each give, every one seen from the one around it; or from the address that was asked.
The date is when the item was published, else when it changed last; a day alone is its beginning, and a date without a zone is UTC. Only the host in the file is asked, with or without `www.` before it: a source that sends one on to another host, or from
`https` to `http`, is not followed. A source that does not answer keeps the items it sent before, and the error stream names it once.

## The settings

They are read from the environment. A wrong one ends the start with its name, and never its value.

| Setting | What it is | Without it |
| --- | --- | --- |
| `DATABASE_URL` | `postgresql://user:password@host:port/database`, an address of version 6 in brackets, with `?sslmode=` and `&sslrootcert=` for TLS | only the playground is served |
| `NETWORK_ADDRESS` | the IPv4 address to listen on; `0.0.0.0` is every one | `127.0.0.1` |
| `NETWORK_PORT` | the port, 1 to 65535 | `8010` |
| `NETWORK_WORKERS` | how many processes answer from the database, 1 to 64 | `4` |
| `NETWORK_LINKS` | how many questions each of them asks the database at once, 1 to 32 | `4` |
| `NETWORK_CERTIFICATE`, `NETWORK_KEY` | a certificate chain and its P-256 key as PEM files, for HTTPS | plain HTTP |
| `NETWORK_SELF_SIGNED` | the names of a certificate to write into those two files when neither is there, as a JSON list | nothing is written |
| `NETWORK_UPSTREAM` | `http://host:port` or `https://host:port` of the service that answers the other routes | they are answered 404 |
| `NETWORK_UPSTREAM_ROOTS` | a PEM file with the roots that service is trusted by | the machine's own: `/etc/ssl/cert.pem`, on Linux `/etc/ssl/certs/ca-certificates.crt` |
| `NETWORK_KEEPS` | how many connections each worker keeps open to that service between requests, 0 to 64 | `16` |
| `NETWORK_RESOLVER` | a file like `/etc/resolv.conf` with the name servers to ask, with `port` for one that listens elsewhere | the ones the machine uses |
| `NETWORK_FRONTS` | the proxies in front whose `X-Forwarded-` headers are believed, as a JSON list of IPv4 addresses or ranges like `10.0.0.0/8` | `[]`: what a client says of itself there is left out |
| `NETWORK_WRITES` | `yes` answers the routes that write, over as many links of their own as `NETWORK_LINKS` says, each opened when it is needed | `no` |
| `NETWORK_FIELD_STORIES` | the folders with the traces of the stories, as a JSON list | the traces go to `NETWORK_UPSTREAM`, or are answered 404 |
| `NETWORK_COMMIT_EVIDENCE` | the folder with the JSON files of commit evidence; each worker reads it once, at its start | the flow of an idea goes to `NETWORK_UPSTREAM`, or is answered 404 |
| `NETWORK_NEWS_SOURCES` | the file with the [sources of news](#the-news), the `news-sources.json` of the Python service | `/api/news/feed` goes to `NETWORK_UPSTREAM`, or is answered 404 |
| `NETWORK_DOORS` | the file with the [doors people use](#the-doors); it needs `DATABASE_URL` and `NETWORK_WRITES` | nobody here looks at them; `/api/doors` tells what others saw |
| `NETWORK_NEWS_ROOTS` | a PEM file with the roots those sources and the doors are trusted by | the machine's own |
| `NETWORK_OPERATOR_KEY` | the key `X-API-Key` holds for the operator, who is told apart by `whoami` and may do what any [person here](#people) may; only its digest is held | nobody is the operator |
| `NETWORK_ADMIN_KEY` | the key `X-Admin-Key` holds to give a further key for a name that is held; only its digest is held | every `X-Admin-Key` is refused |
| `NETWORK_RETENTION_DAYS` | after how many days what belongs to nobody is [cleared away](#what-is-cleared-away), 0 to 36500; it needs `NETWORK_WRITES` | `0`: everything is kept |
| `NETWORK_SPARK` | the folder a resident model takes requests from, the `QWEN_DIR` of [`make qwen-serve`](qwen.md) | the page of a wish says the model is asleep |
| `NETWORK_INSTANCE` | the name this instance gives in its pulse, and as an organ of the mesh | `local` |
| `NETWORK_VERSION` | the name of what runs here, told by `/api/health` | none: `null` |
| `NETWORK_PRIVATE_TYPES` | the node types no route shows, as a JSON list | `["grocery_spend","household_gathering","household_member","household_place","service_request"]` |

The list names what belongs to the household and the groceries: the nodes of a household's members hold their tokens. A list given
here takes the place of this one, so it names them too.

### What a worker remembers

Some answers are costly to work out and are asked for all the time. Each worker keeps them for itself:

| What | How long | Without it |
| --- | --- | --- |
| the change token, unless a request says `force_refresh` | 5 seconds, as the Python service keeps it | it counts every measured request in the table |
| the concepts an idea is compared with for a lens, with their words made ready | 60 seconds | each request would read and part the words of all of them |
| the tasks at work that carry the mark of a halt, for the flow of an idea | 10 seconds | each request would search the notes of all tasks |
| the coherence score | 5 minutes | each request would count the whole graph |

So a concept that was just changed can be told in its old words for a minute. When the time is over the first request to come
asks anew, and the others are told the old answer for up to two seconds more, so one asks and not all at once. After those two
seconds nobody is told it. Where nothing is held, as many ask as the worker has links; those waiting in line behind them are told
what the first one learned. The concepts are asked for in the round trip of the idea that needs them.

The traces of a story stay in their files, and a worker keeps where each one stands. At most once a second, when a trace is asked
for, it looks whether a file was changed and reads it anew, which takes it about half a second for 30 MB. A file that cannot be read as
traces, or is gone, leaves what was known. A trace that is no longer where it stood is answered 503.

## The database

`network/wire.ck` speaks PostgreSQL's own protocol. It signs in by SCRAM-SHA-256 and goes on only when the
server has proved that it knows the password as well. A URL without a password is for a server that asks for none;
a server that skips the proof while the URL holds a password is refused, and so is one that asks for more than a
million rounds of PBKDF2, which would hold a worker too long. A sign-in that asks for an extension by `m=` is
refused, as RFC 5802 says, and so is a salt that is not written exactly as base64 writes it. The statements are prepared
together when a connection opens; one whose table was missing then is prepared again when it is asked for. The values of a request travel apart from the SQL. The connection is read-only, so a statement that writes is
refused by the database; the routes that write have their own, opened with `network.linked-for-changes`. How the
database folds letters is asked once for each connection. A lost connection is opened once more within the same request; when that does not
help, the answer is 503, and the worker asks the database again after a second. Opening a connection takes three
seconds at most once the host's name is looked up. A code the database refuses with is written to standard error
beside the statement's name.

PostgreSQL 16 or later answers every statement. On an older one the peers, the lattice counts and what happened
to an idea are answered 503, since they read a stored text only where it is sound JSON.

What a route asks for is read in one transaction, so a page and its count speak of the same rows.

A search takes `%` and `_` as patterns, as Coherence Network does.

### TLS to the database

`sslmode` in the URL says how the database has to show who it is, in PostgreSQL's own words:

| `sslmode` | What happens |
| --- | --- |
| absent, `disable`, `allow`, `prefer` | the connection is plain, so it belongs on a private network. With `sslrootcert` beside it the start is refused, since nothing would be checked with that root |
| `verify-full` | TLS; a trusted root has to have signed the certificate, and it has to name the host. `sslrootcert` names the file with the root; without it the machine's own roots are used |
| `verify-ca` | TLS; a root of `sslrootcert` has to have signed the certificate, and its name is not looked at |
| `require` | the same as `verify-ca` when `sslrootcert` is given, and refused at the start without it: TLS that trusts anyone hides that nobody was checked |

A database that offers no TLS, or whose certificate is not trusted, gets no sign-in. Whatever ends a sign-in is written to
standard error in words that name no address, user or database: `network.said-states` holds them by PostgreSQL's code. SCRAM goes on inside TLS without binding itself to the connection.

## Tables, queries and rows

A class describes a row and its members are the columns. One description gives both the question and the reading of
its answer. In the C# view of `network/queries.ck` it reads:

```csharp
TableOf(GRAPH_NODE, "graph_nodes", [Column("id", GraphNode.ID, TEXT_KIND), ..,
    Column("updated_at", GraphNode.UPDATED, TIME_KIND), ..]);

RowsOf(GraphNodes()).Where(Equals<GraphNode, GraphNode, string>(GraphNode.TYPE, Asks("type")))
    .OrderBy(Descending<GraphNode, Moment>(GraphNode.UPDATED)).Limit(50)
```

- **Fields**: `GraphNode.TYPE` is a value of its own in the nodes, a `b.member-ref`. A member the class lacks is
  refused, both by the query and by the view.
- **Classes**: a query carries the class of its rows, `Select<GraphNode>`, and its rows are a list of `GraphNode`. A condition over
  another class and a value of another kind are refused before the query runs ([`queries.md`](queries.md), "What a query knows").
- **Null**: a member that may be null is declared so, `string?` in C# and BML, `str | None` in Python, and its column
  is `Nullable`. A class and a column that say different things about it are refused.
- **Order**: a text is ordered by its octets, unless `as-database-orders` leaves it to the database. The routes that
  Coherence Network orders by the rules of its database do so.
- **Kinds**: text, whole number of 64 bits, fraction, truth, time, date, time without a zone, uuid and JSON. A fraction, a
  time and a JSON value keep the text the database wrote, so no digit is lost.
- **Queries**: `where`, `order-by`, `limit` and `offset` on a select; `extended` adds columns worked out from a
  query's rows, `gathered` groups or counts them, `drawn` makes rows of another class, `paired`, `left-paired` and `full-paired` join two queries and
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
The worker compiles the readers in `postgres.column-types` with positive protocol type
numbers. Dispatch uses reader identity because different readers can share a type number.
Other readers retain the ordinary dynamic call.

`data/json.ck` writes objects as JSON when the answer leaves. The database has judged a stored JSON value
sound, so only its two ends are looked at here. A time in the usual spelling is judged eight octets at a time and any
other by the strict reader, and a run of values with nothing to quote is written at once. Both answer what the strict
way does, which `ground/network-form.ck` compares.

Whether what an expression works out may be null is what its column says, and is seen when an answer is read, not before. A time comes in UTC.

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
it gets no `close_notify`. Over plain HTTP its length or its last chunk tells it, and nothing does where it has neither.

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

A greeting has ten seconds in all, as the request after it does, and neither holds the worker: it takes in what a client
has sent when it is there and serves the others meanwhile. Request, handshake and retry deadlines use Form’s monotonic clock in milliseconds.
Certificate issuance and trust checks use wall time.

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

### How the routes are held

`ground/queries.ck` asks the routes above for a small invented garden, `ground/network-garden.ck`, through the same path,
query, class and JSON as a request. The queries run there over lists in memory. An answer is kept there only once the Python
routers of Coherence Network, asked over the same rows in PostgreSQL, had answered with the same values; the differences
named above are left out. A view that waits for a part of a file gets it with no choice open, so the same view runs in a request and in
the comparison. The garden has the rows that are easy to get wrong: a wording that was replaced later than the one
that stands, tags in a table of their own, scores that tie or are null, words outside their list.

## The workers

The first process reserves the public port and starts the playground. Beside it, one process loads and compiles the code that all
data workers share, keeps it and ends; then the data workers start and find it there, and with them the process that [clears away, looks at the doors and gathers news](#what-is-cleared-away).
That one compiles nothing ahead and nobody waits for it. What hangs on the settings, such as
the ciphers for TLS, the stories and the evidence, each worker still makes ready itself. With one worker there is no
preparation. If it fails or takes longer than 45 minutes, or if the compiled code cannot be kept, each worker compiles for
itself, and the terminal says so, with the seconds it ran. The first data worker to finish TLS
preparation, route setup and its initial database connection attempt starts listening. Connections can be
refused until then. Check `/api/ready` for database readiness. Each worker has its own nodes and database
connection. Data workers and their replacements share the listening socket. A worker that ends is started
again after a second, and all workers end when the first process does. The first process ends when the one that started
it does, so run it under `launchd`, `systemd` or a shell that stays.

On Linux it runs in a container too: an image with `gcc`, `libc6-dev`, `make` and CA certificates builds it with `make ck`.
The regions live in `/dev/shm`, of which Docker gives 64 MB unless told otherwise, so give it 2 GB (`--shm-size=2g`), and a
volume for `HOME`, where the compiled code is kept. A start from an empty `HOME` prepares the workers' code
first. With four workers and no evidence that was 293 seconds on x86-64 under Rosetta and 24 on an Apple M-series machine; from a `HOME` that was kept, 2 seconds and less than one.
On a Linux host with 1,539 files in `NETWORK_COMMIT_EVIDENCE`, where each worker still compiled for itself, a start took about four minutes.

A data worker avoids pausing for compilation while a client waits. When clients, the database or
the upstream service use TLS, it loads matching compiled ciphers and curves or builds them before
taking its first client. Both processors use the same entry IDs from `network/worker-code.ck`.
`network.work` prepares descriptors and waits. `network.polled` consumes readiness flags and hands
the next wait back to the caller. The worker also names request parsing, TLS input and database
helpers as compilation roots so the walker can enter their code independently when a larger unit
declines. A helper compiled inside another unit may otherwise have no entry of its own.
PostgreSQL column kinds and writers supply `emit.call-rows` for dispatch to the matching recipe.
Where the class of the receiver decides what a call reaches, the unit holds the methods of the
classes declared and opened by then, and the call chooses among them. A class that comes later is
answered by the walker (`ground/method-calls.ck`).
For infrequent work such as opening a link, `network.seldom` resolves a recipe ID through
`nums.search-callable`, keeping that work outside the loop compilation unit. The compiler builds
its own helpers first.
Loading a second copy of the compiler as outside bindings would trigger the observation
guard, so TLS startup reuses the loaded bindings.

One more worker holds the playground and who is present, since what one request leaves there is wanted by the next. The
others hand it those requests over a port only this machine reaches.
Each data worker builds the same playground route table without the atlas payload. When no
upstream is configured and neither table matches, the worker can answer 404 locally and
reuse a persistent connection. HEAD goes through the playground on a data
route miss so that the owner can handle those methods. A full relay queue rejects handoffs
with 503 while local misses still receive 404.

The data workers run `network/worker.ck` and the playground runs `network/playground.ck`. Each loads its packages at the
top level of its program, so they are part of its start and are saved with it, and `network/worker-code.ck` has the code
prepared for TLS saved the same way. The door to the host opens after the start, once in each process.
The worker then resolves the socket and parent process calls once. Their addresses
stay in process-local cells. Calls without a resolved address still use the symbol name.
The data worker reviews compiled calls that fall back to the walker. It postpones retries
when a binding repeatedly declines, then tries the binding again as traffic changes. The
[framebuffer](framebuffer.md) describes the shared policy. The worker handles these reviews
without compiling during service. The query `saved("declined")` over its region reports
which recipes gave back control and why.

Each worker holds up to 256 clients: those that greet, send a request, take a reply, stay idle or close, and those whose
request was handed on. When every place is held, a new client takes the place of the one with the least time left, and
one that waits for another service keeps its place. A wait takes no more places than the process may hold files, so a worker
raises that number at its start, and holds fewer clients where the system does not let it. A request has ten seconds from its first octets, however slowly the
rest comes. What a client does not take of a reply at once is kept for it and sent when it has room. It has ten seconds
from each time it took something, and another service is not read further until it has taken all.
It serves one request per ready client on each pass and carries the resulting worker state to the next client.
A local HTTP/1.1 reply can keep its connection after a successful write. The request must end exactly at its
declared boundary and have either no Connection header or one keep-alive value. A worker stops waiting for
another request after ten seconds, checked when the event loop wakes. A client that sends the next request before the
reply gets the first one answered and the connection closed. Empty lines before a request are passed over, and a target
may name the whole address.
An idle connection can retain one validated bodyless request head of at most 4096 bytes together with its
method, path and query. An exact byte match reuses those fields and the framing. Dispatch uses the current
worker state. A worker retains one local OPTIONS header for paths up to 4096 bytes, keyed by the route
table, path and connection policy. It writes each reply through the current transport session. A socket
read takes at most the remaining TLS header or record bytes. With no pending output the worker keeps the
resulting TLS session directly.

A question to the database does not hold its worker. The client steps aside, the worker goes on with the others, and
whichever answer is whole first goes out first. Each worker has `NETWORK_LINKS` links for reading and opens one when a
question finds none free, with a 16 MiB room of its own. Where all are busy, up to 128 questions wait, and the oldest
takes the next free link; past that a question gets 503. A question waits 20 seconds for a link and 20 for each next part of its answer. A client that
leaves while its question waits in line gives its place back; a question that has gone out is answered to nobody.
The system asks after a link that is silent for a minute, so an idle one is not dropped on its way and one that is gone is
noticed. Where a question hears nothing in its whole time, the idle links are closed with its own.
A link that is lost under a question is opened once more and the question is asked again.
The first link prepares every statement before the worker serves, so a statement the database refuses is named at
the start. Later links prepare a view's statements in the round trip of the first question that needs them.
Locks are the database's: a reader has one snapshot
for all statements of its question and stops no writer, and writers of one row wait for each other there.

A fault costs one client, not the worker. Where an answer cannot be made, its client gets 500 and the link goes on; where the
turn of a question ends with a fault, its client gets 500 and its link is closed. Both are said on the error stream.

Opening a link does not hold the worker either. The question it is opened for goes through it step by step: the connection,
the TLS greeting where `sslmode` asks for it, the sign-in, and for a link that writes how the database folds letters. Each
address of the host has a second to connect while there is another to try, else three, the sign-in with its TLS greeting three, and the letters three. A database that does not let a
worker in is asked again after 50 ms, then after as long as it has been away, and once a second at most. One question at a
time tries. In the first second the others wait, so a restart of the database is mostly not noticed; after that they get 503
at once, unless another link of the worker is at work, whose turn they wait for. A question keeps its place and its 20
seconds through all of it. A link for changes goes past a server that only reads (PostgreSQL 14 and later say so
in the sign-in) to the next address. The link opened at the start comes before the worker serves.

Looking a host up is a step like the others. `network.lookup-begun` answers the addresses where they are known: an address
in digits, one still kept, one in `/etc/hosts`, and `localhost`. Otherwise it asks the name servers over UDP and answers a
`network.lookup`, whose socket the worker watches with all the others. Which servers and which domains to search is read anew for each
lookup: on macOS from what the system keeps, so a private network's own servers are asked for its names and `.local` goes
out as multicast, elsewhere from `/etc/resolv.conf`.

- Both kinds of address are asked for at once. Once there is one this machine can speak to, the other kind has 50 ms (RFC 8305), and
  it counts even where the server cannot say the other. Where the kind that came first is out of reach, as an address of version 6
  is on a machine without one, the other kind has its whole turn and is asked for again in the next. If it never comes, the
  addresses known before are used, else what is there, for a second.
- A server that is silent for a second, or cannot say, is left for the next. With one server there are three turns, with more two for each, and ten seconds in
  all. From the second round on a turn waits two seconds, and the last question listens until the ten are over: a resolver between, such as Docker's, waits four
  seconds for its own server before it answers. A server that was silent is asked behind the others for half a minute.
- When every server said that it cannot say, they are asked again after a rest, of a quarter of a second and then of one: what they could not
  find out is often there a moment later.
- A worker that comes back to a lookup late reads what came in meanwhile before it takes the server for silent.
- The error stream names the host nobody could say, and tells it apart from one whose last known addresses are used.
- One lookup serves all who ask for the same name at once.
- An answer counts when it comes from the server asked, over the socket the question left by, with its number and its question. The
  number is random, and the system gives the socket a random port.
- An answer cut short is asked for again over TCP, and a server that does not take EDNS is asked without it.
- Addresses are tried in the order of RFC 6724, by the address this host would send from.
- An address has a second to connect while there is another to try, else three. One that did not answer is tried behind the others for
  half a minute.
- They are kept as long as the answer says, from one second to 30, and a second more where none of them led to a connection. Where
  the server asked is silent for a second, the last known ones are used for five more (RFC 8767). A name that is gone loses its addresses.
- While one request has a name looked up again, the others go on with the addresses it had. A name that led nowhere is not
  asked for again within a second.

The order in `nsswitch.conf` is not read: the hosts file comes first, then the name servers. A name in other letters is
given in its `xn--` form.

A request handed to the service of `NETWORK_UPSTREAM` goes the same way: the name, the connection, the TLS greeting and the sending
are steps, so a service that is slow, silent or gone keeps its own clients waiting. It holds a place
of its worker meanwhile, and when every place is taken the next request gets 503.

A route that writes waits the same way, over as many links of its own, so writers never take a link from readers. It goes
from step to step, and between two steps the worker serves the others. `network.deed-stages` has a row for each: what goes on
from its answer, and what is so when no answer comes.

| step | what goes to the database | when its link is lost |
|---|---|---|
| reads | the question of the route | asked again on another link |
| keeps | changes that only add, in one round trip | it is not known whether it was kept, and the client is told so |
| holds | BEGIN and the changes | nothing was kept, so asked again |
| commits | COMMIT, once each change met the rows it was worked out from | as for keeps |
| undoes | ROLLBACK, when a row was gone or changed; the route reads again | nothing was kept |
| rereads | the question again, for a route that tells what it left | the change stands, and the client is told it is not known |

Where somebody else took the row away before it was read again, the client gets 500 and reads that its change was kept.

A worker passes each part of a forwarded answer on as it comes, once its head is whole. The answer ends as RFC 9112 has it in 6.3:
with its head (HEAD, 204, 304), by its length, by its last chunk, or when the service closes. In the first three cases
the client keeps its connection, and no octet past the end reaches it. An answer that ends early or breaks its framing
ends the client's connection too. An answer that goes on until its service closes cannot be told from a part of it
by a client on plain HTTP; over HTTPS the worker says that it was the end only where the service itself closed, not after a broken connection
or a minute of silence. The client reads a 503 where a service sends nothing for a minute,
closes without an answer, or sends a head the worker cannot vouch for: lines that end in LF alone, a line that goes on in
the next one, a space before a colon, a length that is no number, two lines of length that differ, a length beside chunks,
a coding without a name, chunks for a client of HTTP/1.0, a 101, or more than 65,536 octets. For such a head the 503 says that the answer cannot be read, and the terminal says it once. Up to 16 heads that only say an answer is to come (1xx)
are left out. Trailers are held to the same limit and form as those of a request.

The connection to the service stays open after an answer that came whole, and the next request for that service
goes over it. A worker keeps as many as `NETWORK_KEEPS` says, each for 30 seconds without use and five minutes at most, so that a name
that moves is asked for again. A service that serves one connection at a time, or few, is better off with 0: a kept connection holds its place there. Before one is used, the worker looks whether anything came on it: then the service has closed it, or
said what nobody asked, and it is ended. A service may still close just as a request leaves. GET, HEAD, OPTIONS, PUT, DELETE and TRACE are
then asked again, once, on a new connection, as RFC 9110 allows in 9.2.2, if no head of an answer was read and the time was not over. Every other
request is sent once: it takes a kept connection only within a second of its last use, since services end
an idle one after two seconds or more, and where the service closes even then, the client reads a 503. A connection is not
kept where either side said `close` or speaks HTTP/1.0, and where the service sends more than its answer, announces a body beside a 204, or answers
before the whole request was sent. When a service stays silent for a minute, what else is kept to it is ended too. A service that sends
a body after its answer to HEAD breaks the protocol; if it comes after the next request has left, that request is asked again or answered 503.

A body comes by its length or in chunks, in as many reads as it takes, and other clients are served between them. What a route takes that is
answered here has 65,536 octets at most (`network.most-body`), what is handed on to `NETWORK_UPSTREAM` 1,048,576 (`network.longest-body`). Which it is, the worker asks its routes
as soon as the head is there, so a body that is too long is refused before it is read. The service behind
gets either kind with a `Content-Length`: extensions of a chunk and trailers are read and left out, as RFC 9112 allows, and so is
`Transfer-Encoding`. One turn takes what one read brings: up to 65,536 octets behind the head or of a body by its length, and 16,384 of one in
chunks. What frames the chunks (sizes, extensions, trailers, line ends) may take 16,384 octets and eight more for each octet of the
body, and a line of it 4,096 octets. A body has twenty seconds for its next octets, and in all twenty seconds beyond what 500 octets a second take; the socket is
asked once more before a client hears that it was too slow. When every place is taken, whoever has been sending the longest gives way
to a new client.
Two lengths that differ, a length beside chunks, a coding that does not end in chunks, a size that is no hexadecimal number, a line
that ends otherwise than in CR LF, a header or trailer whose name is no token, or framing past
its limit is refused with 400 and nothing of the request is
handed on, so both services agree where a request ends.


## A wish

`/spark` is one page for a phone. Somebody writes a sentence about what they care about, and six lines come back in the
language of the sentence, each as soon as it is made: what it is about, whether it was heard right, a question, a step of ten
minutes, an idea from another field, and how somebody with other values might see it. Answering the question lets the wish
grow. Any of the seven viewpoints can be chosen. No database is needed.

```bash
make qwen-serve
NETWORK_SPARK="$HOME/Library/Caches/coherence-seed/qwen/spool" make network
```

The model runs on this machine, and the words go to no other. The page holds no script: while lines are missing it asks for
itself again every two seconds, and a link on it, `/spark/{tag}/still`, stops that for who reads slowly or by ear. The
viewpoint is a row of `network.eyes`, drawn by chance or chosen. The idea is borrowed from the one of four fields that fits
best, and those four are drawn from `network.fields-near`.

A wish is a folder that only its writer is told the name of: `sp` and ten random letters and digits. The folder is all there
is to know of a wish. The playground looks through them twice a minute and removes what is older than an hour, also after a
new start; a writer can remove it at once when it is answered. Requests others put into the same folder are left alone. A
wish the model was handed before it started anew is told to be lost, with its words still in the form.

A form is taken only from a page of this service, by the `Origin` a browser sends. Up to eight wishes wait at a time, whoever
they come from, so one visitor can fill the queue: the page is made for people who trust each other. Over plain HTTP on
`0.0.0.0` everyone on the way can read along, so for phones serve it with a certificate.

`ground/network-sparks.ck` plays the model with files and holds all of this.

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
| `network/spark.ck` | a wish: what the model is asked, the folder between them, and the pages |
| `network/routing.ck` | hands a request to its route |
| `crypto/cipher.ck`, `crypto/curve.ck`, `crypto/limbs.ck`, `crypto/certificate.ck` | digests, sealed text, shared secrets, signatures and certificates |
| `network/tls.ck` | speaks TLS 1.3 over octets |
| `network/resolver.ck` | writes questions to name servers, reads their answers and says in what order addresses are tried |
| `network/wire.ck` | looks names up, speaks to PostgreSQL, moves octets over sockets, with TLS where it is asked for |
| `data/table.ck` | describes tables by classes and holds typed queries as trees |
| `data/postgres.ck` | writes those queries as PostgreSQL's SQL and reads its rows into objects |
| `data/json.ck` | writes objects as JSON |
| `network/queries.ck` | describes the graph's tables, asks them, and says what each route answers |
| `network/acts.ck` | says what each route that writes hears, asks, changes and tells |
| `network/doors.ck` | looks at the doors people use and says on the mesh what it saw |
| `network/workers.ck` | starts the workers and answers requests in each |

A data worker supplies the known TLS suites to the compiler as method rows. The compiler
reads the method ID from the selected record once and branches to a prepared recipe on
a match. An unfamiliar ID resumes normal lookup. Empty tables for handshake turns and the request handler
keep those calls in the walker. Socket reads and writes still cross the walker.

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

`ground/queries.ck` runs the routes that write over lists and over a SQLite file: the answers and the rows left are the same,
and a view pays nobody. A script outside the repository sent the same requests to this service and to the Python one, on two
PostgreSQL databases; they differed in what "Routes that write" names, in the order of referrers with equal counts, and in the
order of visits that came at once.

`ground/network-waits.ck` takes the answer of a source of news over a socket pair, writes it on a board and reads it back, holds small feeds against what RSS, Atom and XML say of them, unpacks what gzip packed at three levels, cut at each octet and with octets changed, by the recipes and by their compiled code, and asks questions over two links that are socket pairs. It holds that the later question can be answered first,
that a waiting one takes the next free link, and how an answer in single bytes, a lost link and a late answer end.
`ground/network-names.ck` asks two name servers it plays itself: both kinds of address, one that is silent, cannot say, answers for
one kind only or for somebody else, sends an answer that is cut short, and names that are gone. It also cuts an answer at each octet, changes each octet, and
holds the order of addresses against the examples of RFC 6724.
`ground/network-doors.ck` plays the doors: open, 404, 502, a missing text, a text of an error, an answer cut short, silent, not listening, without an address, and all of them behind silent name servers.
It holds the words, when a door is asked again and when a word is told again, and reads what was said on the mesh back into `/api/doors`.
`ground/network-bodies.ck` cuts chunks at any two places and changes each octet, and holds the reading against a reader of the whole
text. It cuts a request at each place and looks at what reaches the service behind, sends 131,072 octets both ways, bodies that break
the rules or a limit, and bodies that come too late.
It also cuts the forms of an answer at each place and reads them octet by octet, plays a service that answers, leaves or stays silent, and
holds which requests come twice and when a kept connection is lent, refused or ended.
`ground/network-writes.ck` replays what PostgreSQL 14 sent a worker, `ground/network-dialogue.ck`: a visit that is new, one met
again, one whose row was taken away meanwhile and one another writer added first. The steps and the answers must be the recorded
ones. The first-key cases
replay both answers to the letter-folding probe. With folding the worker
checks ownership under the lock. Without it the worker refuses before
submitting the change. It also loses the link at each step, lets the database refuse, and takes the row away until the tries end.

`ground/network-form.ck` also reads database answers that are whole, empty, refused and cut short, the values of data requests and
their bounds, and which route takes a path. The sign-in is compared with the example of RFC 7677, and with
servers that skip or falsify their proof.
It runs expressions on both engines and compares them, and sends requests that are whole, cut
short, malformed and without a route.

The second part of `ground/network-form.ck` holds the SQL and the values of five queries, the queries and values that
are refused, rows read from the octets of an answer, the answers that are refused, and JSON with every octet
below 128, read back by `translation/json.ck`. It asks all of it as loaded, and again once the package's
functions are machine code. Inside the check the host is not called, so JSON is escaped octet by octet
there; `make check-native` runs the same program by itself, where the host finds the octets to escape.
