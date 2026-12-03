# Offers between cells

Juniper offers a teaching ticket. Observer wants to hear such offers and leaves this one open. Lark hears the same offer through a relay, asks for the ticket, learns locally, and offers its measurements back to Juniper. Each cell supplies the recipe that speaks for it.

## Run the rehearsal

```sh
run=$(mktemp -d)
make -s mesh-showcase EVIDENCE="$run/public.ck"
make -s mesh-replay EVIDENCE="$run/public.ck"
```

The rehearsal uses five cells on one host. Two hear the teaching offer. Quiet has expressed interest in weather. Juniper can choose an indirect path even while a shorter one remains available. A cell can withdraw interest while a frame is in flight.

```mermaid
flowchart LR
    J[Juniper] -->|Teaching reference| R[Relay]
    R -->|Teaching reference| L[Lark]
    J -->|Teaching reference| O[Observer]
    Q[Quiet] -->|Offers a weather interest| R
    L -.->|Asks for the ticket| J
    J -.->|Releases the object| L
```

## The five axioms at a crossing

| Axiom | What the running mesh does |
| --- | --- |
| States | A listener can leave an offer unanswered and revisit the same arrival. Silence produces zero reply records. An explicit 0 produces one. |
| Cell | An endpoint and a relay each supply their own interface. A cell can play both roles. |
| Content addressing | A reference names the same object across paths. The holder and recipient both check the material against that reference. |
| Boundary | Each cell chooses what interests and neighbors to expose. The recipient supplies its own listening recipe, and the holder chooses which material to release to which peer. |
| Offer | The cell’s recipe receives the arrival as an argument. Its first answer can be nothing, 0, 1 or a node. A node can offer something different in return. |

The signed Satsang layer records choices that participants elect to communicate. An explicit signed silence advances its dialogue branch. A missing network answer leaves the prior head available. [Core axioms](../axioms/core-axioms.form) · [Signed Satsang turns](participant-circle.md#signed-satsang-turns)

## Read OSI as a description of the carrier

| OSI layer | What serves that role here |
| --- | --- |
| 1 · Physical | Local files and process pipes carry the rehearsal. |
| 2 · Data link | The channel owner identifies the immediately adjacent peer. |
| 3 · Network | A cell announces reachable topics and listeners. An upstream cell orders its own neighboring interfaces. |
| 4 · Transport | A complete immutable node crosses at a time. An application can correlate a retry by content ID, ticket or predecessor. |
| 5 · Session | An endorsed roster and the previous signed turn identify where a dialogue may continue. |
| 6 · Presentation | Stored records and canonical print describe the same node. A language lens can show its meaning to a reader. |
| 7 · Application | The addressed cell runs its own recipe and chooses an acknowledgment. Learning, interpretation and adoption remain separate choices. |

OSI describes services offered between layers and exchanges between peers. Here the five axioms supply the account of what occurs between cells. The path format, the 16-cell capacity of this carrier and its ordered private links are replaceable engineering choices. [ITU-T X.200, sections 5–7](https://www.itu.int/rec/T-REC-X.200/en/)

## Offer a path

The local node `(mesh.interface cell interests neighbors)` describes the interface a cell is offering now. Cell and topic names on the wire are content IDs. Each neighbor has an address and a snapshot of the paths offered through that link. A cell can adopt an updated snapshot, withdraw a neighbor, or reorder its choices. For a given topic and endpoint, the first available path in the cell’s own order is used. A downstream cell checks its interface again before forwarding. A withdrawn or changed path can yield no onward action.

| Port | Input and result |
| --- | --- |
| `mesh/reference.ck` | Reads an object and returns its content ID. |
| `mesh/advertise.ck` | Reads the local interface and returns the paths it offers. |
| `mesh/update.ck` | Reads a peer’s snapshot, with the local interface on fd 3 and immediate peer ID on fd 4. Returns the successor interface for the owner to adopt. |
| `mesh/announce.ck` | Reads `(mesh.ask topic recipient ref)`, with the local interface on fd 3. A named recipient selects one cell. The selector `no` asks for all reachable listeners of that topic. |
| `mesh/forward.ck` | Reads a selected frame with the local interface on fd 3. Returns the current action, if any. |
| `mesh/peer.ck` | Reads an addressed action with the local interface on fd 3 and the adjacent sender’s ID on fd 4. Returns the next action or a local arrival. |
| `mesh/replay-route.ck` | Reads the saved interfaces, request and observed arrivals in a `mesh.trace`. Repeats the normal forwarding calls and compares their results. |

A channel owner supplies the interface and peer identity independently of incoming data. The local carrier rejects malformed identities, repeated hops and ambiguous neighbor rows. A cell can share just the paths it is willing to serve. Participants on those links can see the announced addresses, topics and paths.

## Answer an offer

`mesh/meet.ck` takes the arrival on stdin, the recipient’s current interface on fd 3 and its own Form recipe on fd 4. It checks that the arrival belongs to this cell and the topic is still welcome. When the cell has withdrawn its interest, the port returns an empty list before reading its recipe. Only the local recipe is called. The wire input is data. The result is an empty list for silence or a single `(mesh.reply arrival answer)` bound to this exact offer.

| Local recipe in words | What its peer can observe |
| --- | --- |
| `{offered \| (when no offered)}` | No reply. The same offer can be considered later. |
| `{offered \| 0}` | An explicit 0. |
| `{offered \| 1}` | An explicit 1. |
| `{offered \| "Please offer the examples first"}` | A counteroffer in the cell’s own words. |
| `{offered \| mesh.pull}` | A request for the material this arrival names. |

For example, Lark chooses to request the object. Each invocation below uses files held by the named participant or supplied by the private channel.

```sh
printf '%s' '{offered | mesh.pull}' |
  ./ck text lens/to-canonical.ck lens/all.ck > lark-recipe
./ck text mesh/meet.ck 3<lark-interface 4<lark-recipe <lark-arrival >lark-reply
./ck text mesh/export.ck 3<topic 4<lark-id <selected-object >juniper-publication
./ck text mesh/provide.ck 3<juniper-publication 4<channel-peer-id 5<selected-object <lark-reply >wire
./ck text mesh/take.ck 3<lark-interface 4<lark-reply <wire >received-object
```

Juniper releases the bytes when its publication, the pull reply and the channel peer agree. Lark checks its own interest again when receiving them. An arrival alone, a positive acknowledgment, or another listener’s reply cannot retrieve the object. Withdrawing a publication closes later pulls. The receiver retains material already released to it. A receiver already holding an object can use `mesh/open.ck` with the arrival on fd 3 to check its identity.

## Satsang, learning and replay

Lark proposes an exclusive reading of “We may share.” Juniper corrects it to an inclusive reading. From that correction the participants try signed silence and refusal as separate continuations. Both branches retain their own content-addressed heads.

The mesh learns reachability from offers of passage. Lark learns the finite grammar from 18 synthetic sentences after a separate teaching invitation and source grant. The fitted model answers six of six held-out cases. Its parent and a rotated-label control each answer zero. The learner sends the comparison back through the relay. Later withdrawal stops a fresh use of the model. [Local learning and evaluation](local-learning.md#an-admitted-model-in-use) · [Signed delivery receipts](mesh-receipts.md)

The public rehearsal is one reviewer-signed Form node. A second process verifies the roster endorsements, repeats both routes, checks the recorded pull and absence of an Observer reply, reconstructs the signed dialogue branches, and independently fits all three models. This establishes consistency with the recorded exchange. The reviewer attests what it observed about the mesh. Each dialogue participant signs its own turns.

Replay uses this revision of the seed, the public fixtures, Make and OpenSSL. Supply a separately retained 64-digit hexadecimal `EXPECTED_ID` to pin a particular rehearsal. To inspect the evidence or routing program through a lens:

```sh
./ck text lens/to-words.ck lens/all.ck < "$run/public.ck"
printf 'mesh/routing.ck\nnums/lang-python.ck\n' | ./ck text nums/write-text.ck
```

The package check renders both mesh packages in Python, Java, C#, TypeScript and BML. On a host with Deno it runs the generated TypeScript against both neighbor orders and the same silence, acknowledgment and pull distinctions.

Authenticated transport across untrusted networks and distributed model-weight aggregation remain open. This release exercises provisioned local channels and local training.
