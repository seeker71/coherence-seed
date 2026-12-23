# A private account and a shared excerpt

Recording a first-person account is optional. With no account, the circle can
remain quiet. A journal entry keeps its author's exact words in their own key
directory. Sharing requires a separately chosen excerpt and a fresh, exact
decision by both the owner and listener. The listener sees the author’s label
and selected words. An account reports what its author said. Health outcomes,
reasons for a pause and anyone else's experience require their own evidence.

These commands run from a built seed checkout with Make. Signing uses the system corecrypto symbols on macOS and libsodium on Linux and Windows.
Commands that accept wording read literal standard input, including
line breaks. The examples use fictional wording. Run the role commands in each
participant's own environment. Keep private inputs and outputs in a directory that
only its owner can access. Set `umask 077` before creating redirected files.

## A first exchange with two independent cells

The study requires two independent cells. Each cell controls its own signing
key and private journal and decides each turn for itself. A person or an
independently acting agent can hold a cell. Check who can read each private
store and who chose each action. Two keys driven by one script exercise the
protocol but leave independence untested.

The cells can begin with a fictional sentence of their choosing. The speaker
chooses an excerpt, the listener decides whether to receive it, and either
can stop. If they try a return turn, each reviews the
reversed roles before signing. If someone pauses or withdraws, the broker can
check the same invitation again without requesting a new signature. Record
what the recipient already held when the stop took effect. For the study,
also offer a separate invitation that the recipient can leave unanswered.
Distinguish an explicit turn choosing silence from an invitation with no reply.
Silence records no reason.

For the feature sheet, the participants may share just the actions they chose
and what reached the recipient before and after the stop. Either may separately
offer a private account and choose the exact words to share. Only a person can
speak for their experience of trust or vitality. A cell's signature records
the choice it made.

## Establish the circle

1. Each cell chooses a new local directory for `KEY_DIR` and runs
   `make -s circle-key`. Exchange the 32-byte `public` file. The private
   `signing.pem` stays with the cell that created it. Protect it using local
   account permissions and device storage controls. The journal stores canonical
   records locally without encryption. Use separate operating-system accounts
   or devices when the participants need private custody from one another.
   A process with direct read access to a journal can inspect its files.
2. The organizer sets `OWNER`, `LISTENER`, `CIRCLE`, `OWNER_PUBLIC` and
   `LISTENER_PUBLIC`, then runs `make -s circle-propose > roster.ck`. Both
   participants get the same proposed public roster. Each sets `ROSTER` to
   that file and uses `make -s circle-inspect` to review the proposal. The
   display lists the episode, speaker, circle, listener, speaker’s public key
   and listener’s public key in that order. Compare both roles and keys against
   the agreement you intended. Inspection also accepts the roster as CKNODES
   records and needs only the public roster file.
3. The owner runs `ROLE=owner make -s circle-endorse > owner.ok` with their
   own `KEY_DIR`. The listener runs `ROLE=listener make -s circle-endorse >
   listener.ok` with theirs. Only endorsements and public material go to the
   broker. Its operator sets `BROKER`, `ROSTER`, `OWNER_ENDORSEMENT` and
   `LISTENER_ENDORSEMENT` and runs `make -s circle-establish`.
4. Either participant can independently opt into a private journal with
   `make -s circle-join`, using the original `ROSTER` and their own `KEY_DIR`.
   They may also leave it untouched. Joining opens an empty journal. Each
   author has a separate local history bearing their enrolled identity.

The broker commands below use its protected directory. A participant operating
elsewhere exchanges portable revision, ticket and signed packet files with the
broker. The broker alone needs its register and delivery directories. Both
roles use their respective trusted copy of the roster.

## Write, review or retract

In either participant’s own environment, make the first private entry and save its revision.

```sh
printf '%s\n' 'Private context for me.' 'I would like a quiet moment.' |
  make -s circle-record > edition.ck
make -s circle-show
```

`circle-edition` prints the current revision to a file. To correct, pass the
revision you reviewed with `EDITION=edition.ck make -s circle-correct` and
supply the complete replacement wording on standard input. Capture the new
revision. A stale edit is refused. To retract the statement, run
`EDITION=edition.ck make -s circle-retract > retracted.ck`. To resume,
supply new wording to `EDITION=retracted.ck make -s circle-resume`.
A private retraction and a broker withdrawal are independent decisions.
Retraction preserves private history. Already delivered words remain with
their recipient.

## Select and deliver

The owner selects the exact part of the current wording to share, reviews the
destination, signed window and exact wording locally, then creates a separate invitation. Set `UNTIL` to the exclusive
Unix expiry second of this offer. The local permit contains the selected words.
The invitation contains only a random nonce and a commitment to the exact scope.

```sh
printf %s 'I would like a quiet moment.' |
  EDITION=edition.ck UNTIL="$end_second" make -s circle-select > permit.ck
make -s circle-preview < permit.ck
make -s circle-ticket < permit.ck > invitation.ck
```

The broker returns the current revision of each role with `circle-owner-head`
and `circle-listener-head`. Each participant receives only the revision needed
for their decision. The owner signs the grant in their own environment. The
listener can sign the invitation in theirs or leave it unanswered. The signed
owner grant contains the excerpt. Send it privately to the broker. The opaque
invitation can go directly to the listener.

```sh
# Owner
ACTION=share HEAD=owner-head.ck make -s circle-sign < permit.ck > grant.ck

# Listener
ACTION=listen HEAD=listener-head.ck make -s circle-sign < invitation.ck > listen.ck

# Broker
make -s circle-submit < grant.ck > next-owner.ck
make -s circle-submit < listen.ck > next-listener.ck
make -s circle-read < invitation.ck
```

Successful read publishes one letter through the regular broker and renders
the owner's attributed words. Repeating the read while consent remains valid
reuses the same letter. To pause, the listener signs with `ACTION=pause` and
their current `HEAD`. To withdraw a grant, the owner signs with `ACTION=withdraw`
and theirs. Both commands take empty standard input and produce a signed packet
that takes effect when submitted. A subsequent offer, including corrected
wording, needs its own current grant and matching invitation.

For example, after a successful read the listener can pause using the revision
returned for their last decision. The broker can verify when the pause takes
effect using the original invitation.

```sh
# Listener
ACTION=pause HEAD=next-listener.ck make -s circle-sign </dev/null > pause.ck

# Broker
make -s circle-submit < pause.ck > paused-listener.ck
make -s circle-read < invitation.ck
```

The last command returns the fault for `inbox.paused` while the original owner
grant remains current. The letter from the earlier read stays with its recipient.

The owner can run `make -s circle-source < permit.ck` to recover the exact
private edition from which that particular excerpt was selected.
Two offers for the same words can lead to different private editions. The
private origin, surrounding wording and earlier editions stay in the journal.
A selected permit documents a proposal. The broker’s signed registers document
actual permission.

## Send an excerpt back to the original speaker

The original listener can record, review, correct, retract and resume privately
under the original roster. The original owner's revisions and offers give the
listener no access to the owner's private journal. If the listener chooses to
send an excerpt back, they use the revision from their own original journal.

```sh
# Original listener, still using the original ROSTER and their own KEY_DIR
printf %s 'I can listen for a while.' |
  EDITION=my-edition.ck UNTIL="$end_second" make -s circle-select-return > return-permit.ck
make -s circle-source < return-permit.ck
make -s circle-propose-return > return-roster.ck
```

The proposed return roster identifies the same circle and two keys, reverses
their roles and binds a distinct episode to the original roster. Each cell
inspects and endorses that roster. The original listener endorses as its owner, and
the original speaker endorses as its listener. A broker operator establishes
the return roster in a separate `BROKER` directory. With `ROSTER` set to
`return-roster.ck`, use the ordinary preview, ticket, head, sign, submit and
read commands above. The return channel starts without a grant or invitation.
The original listener grants the excerpt and the original speaker chooses
whether to receive it. Returning to the original `ROSTER` lets each cell
continue their private journal. The complete entry stays there.

## What two independent cells observed

Birch and Reed, two independently acting agent cells, each reviewed the same
roster, signed it and wrote in their own journal. Both ran on one host. From
each of the two participant profiles and the broker profile, a probe could
read its own private marker and was denied access to the other two. This
exercise used separate process profiles under one operating-system account.

Both cells corrected their own readings of “We may share”. Birch heard an
invitation. Reed read “may” as possibility and wanted to clarify who “we”
included. With only Reed's signature, the forward broker produced no letter.
Once Birch granted the excerpt, Reed received 109 bytes of attributed text.
Reed left a distinct second ticket unanswered. Its arrival left the listening
revision unchanged, and the broker refused to reuse the first grant for it.

Reed then signed a pause. Reading the first ticket again returned
`inbox.paused` with the original owner grant still current. The one stored
letter kept its inode, size and digest, and Reed retained the same 109 bytes.
Both cells separately endorsed a reverse roster and consented to a return
excerpt. Birch received it, and Reed compared all 127 rendered bytes with
the selected words and attribution.

Birch acknowledged their different readings in conversation and both chose
to end. Neither chose the explicit silence action in that exchange. The cells authorized
reporting their operational choices and excerpts. Their full accounts stayed
private.

## Signed Satsang turns

Each cell retains its agreed public `ROSTER`. The cells independently construct
the same opening from the exact source bytes and languages, compare opening
identities, and inspect the available readings before choosing a turn.

```sh
printf %s 'We may share' |
  SOURCE_LANGUAGE=en TARGET_LANGUAGE=id make -s circle-turn-open > opening
TURN_HEAD=opening make -s circle-turn-inspect
```

Inspection shows the wording, the complete readings with their content IDs,
and each actor's latest action. With its own `KEY_DIR`, a listener can
`propose` a reading and an owner can `correct` it. Either may choose
`refuse` or `silence`, with `READING_ID` empty. Leaving a turn unanswered
produces no signed action.

```sh
TURN_HEAD=opening ACTION=propose READING_ID="$chosen_id" make -s circle-turn-sign > proposal
TURN_HEAD=opening make -s circle-turn-advance < proposal > proposed
TURN_HEAD=proposed make -s circle-turn-inspect
```

The signature binds the choice to this roster, role and exact predecessor.
Each recipient verifies the packet against its own accepted predecessor.
Keep signed packets and successive heads in separate files and adopt the
new head only after a successful command. Replaying from the same predecessor
reconstructs the same head. Two participants may hold different branches.
A packet for one predecessor cannot advance a later head. A new participant
can verify the history by replaying from an independently reproduced opening.
Consent to send an excerpt still goes through the separate delivery registers.

In a fresh episode, Ash and Elm independently reproduced “We may share”.
Elm proposed the exclusive reading “Kami boleh berbagi”. Ash verified it
and corrected the intended wording to the inclusive “Kita boleh berbagi”.
Elm verified that correction, signed an explicit silence against it and chose
to end. Ash verified the silence and also ended. A third cell replayed all
three signatures using only public records. The final head preserved the
source and Ash's correction. Elm's earlier proposal remained in its
predecessor. Reusing that proposal at the final head returned `satsang.stale`.

## What the protocol checks cover

Two synthetic role keys exercised these ordinary commands. They recorded
identical words in separate private journals and obtained distinct revisions.
Both authors corrected, retracted and resumed their own accounts. One listener
excerpt reached the original speaker through its separately endorsed return
channel and fresh decisions. Withdrawing the return grant stopped later reads. An unanswered offer
left the recipient directory empty. With both decisions, the recipient read
exactly the selected excerpt attributed to its owner. Pause and withdrawal
stopped subsequent reads. Fresh decisions delivered the corrected excerpt.
Even with two valid signatures, inconsistent source attribution and payload
were refused before a file was published. Another episode with the same names
and keys rejected the original selection and signed read.

A separate upgrade run created both journals, signed the first grant and
invitation, and delivered the first excerpt with the earlier text-based seed.
The records-based seed reopened that same broker. Both revisions and the
previously heard excerpt matched byte for byte. The listener then paused
with the original key and revision, and the broker refused another read.

The private journal retains a unique successor for every committed revision.
Restart can follow a complete stored successor if a cached head is behind.
Missing, malformed or unreadable heads fail closed. Complete rollback or loss
of the trusted journal, loss of private keys, and the identity of a human
holding a local credential need additional evidence. These fictional entries
provide no participant testimony.
