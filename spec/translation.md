# Natural-language translation through NUMS

A conversation, paragraph or passage can enter in its original language. The encoder runs
locally and produces a numeric context before a target language is chosen. Independent
renderers can reuse that context. The resulting words are proposals that a reader can
correct. The model and its tokenizer determine which languages and distinctions it can carry.

## Translate locally

For a local GGUF model, the [assisted translation recipe](assisted-translation.md) keeps the model's direct wording, records the source details it checked and can request one revision.

With an installed MLX Llama checkpoint, the document commands read UTF-8 on standard input.
The encoder creates a new private directory outside the checkout for the ordered contexts.
The renderer takes that directory and a target language tag. Keep the directory in the same
custody as the conversation. A reader with the model and states can recover wording from them.

```sh
export RELAY_MODEL=/absolute/path/to/local/MLX/checkpoint
export RELAY_DOCUMENT=/absolute/private/path/to/new-conversation
make -s relay-document-encode < conversation.txt
make -s relay-document-render RELAY_TARGET=id > conversation.id.txt
make -s relay-document-render RELAY_TARGET=fr > conversation.fr.txt
```

Each document section has a checked span in the original UTF-8 input. The planner keeps
layout separately and prefers word boundaries within a long turn. It can split a passage
without whitespace at a complete code point. The default section size is 512 bytes.
Larger sections can preserve more context across words, within the model’s budget.
A document render publishes its assembled text after every section has completed.

The single-context commands keep a passage together when surrounding turns help resolve a
reference. The manifest carries the decoder profile, numeric state identity and line layout.
The source wording and requested target stay outside the stored manifest.

```sh
export RELAY_CACHE=/absolute/private/path/to/new-state.safetensors
make -s relay-encode < conversation.txt > conversation.manifest
make -s relay-render RELAY_TARGET=fr < conversation.manifest > conversation.fr.txt
```

This provider uses the installed `mlx_lm.cache_prompt` and `mlx_lm.generate` commands,
a supported single-file Llama MLX checkpoint and its tokenizer, jq and OpenSSL. Each
decoder receives verified key/value tensors, the requested target and a line template.
The model, tokenizer, configuration, provider, state layout and state bytes are checked
before reuse. A single text span uses the complete response from the local decoder.
Seed accepts it only when the decoder exits successfully below its token limit and
returns nonblank text. A literal line label or end marker can occur in that text.
A context with several active lines requires their numbered responses in order.
The renderer can open states from the first released MLX encoder by reconstructing
its full receipt against the installed model, runtime and supplied state.
Incomplete output leaves a failed render. A completed render can still
change a speaker, add a detail or omit a condition.

## What is inside a context

A `relay.context` has a decoder descriptor and a numeric bytes leaf. Its detached
manifest identifies both that leaf and the full NUMS node. A trusted descriptor and
the exact payload reconstruct the node in another process. A different payload of the
same size or a different decoder descriptor fails the comparison. A dense encoder can
use `relay.f32`, an unpadded little-endian Float32 matrix with one row per source token,
its width and the identities of the encoder and vocabulary. An MLX decoder uses its
own typed cache descriptor. Each representation requires a compatible decoder.

`relay.document` holds an ordered list of manifests and the whitespace before, between
and after them. A rendering names the document, occurrence index, context and target.
Assembly checks all four, including when identical contexts occur twice. The same
trusted document can produce several target languages without reopening the source.

## What the paragraph tests established

A local M2M100-418M encoder processed a three-turn message and a one-word change
from withholding to sending. The target was chosen after encoding. Separate offline
processes rendered Indonesian and French from each NUMS-restored matrix. Both targets
preserved the before-noon condition and changed the negation when the source changed.
All four whole-passage outputs omitted the speaker’s final clarification, “I do not
mean everyone on the list.” Keeping the turns as three frames recovered that sentence
in both languages. Indonesian still used an exclusive “we” for a group that explicitly
included the listener.

The local Llama 3.2 3B MLX path also rendered an Indonesian dialogue into French and
Spanish from one retained state. It preserved the speakers and blank line. Spanish added
“in the afternoon” to an unspecified four o’clock. A saved Indonesian paragraph about
rain and a kitchen light rendered into both English and French. Both made *adiknya*
(younger sibling) a brother, adding gender and losing relative age.

An independent cell fixed the inputs and expected meanings of two further paragraphs
before running the document commands. Spanish dialogue rendered into English with both
speakers, the red and blue chairs and the deadline intact. “Should I move” became
“Do I take.” A German explanation rendered into French with the sequence of heating,
opening and closing intact. The general valve became a tap and the container a basin.
In a separate Spanish-to-French run the decoder appended an unsolicited English note
after the translated paragraph. Seed preserves the whole proposal for review.

A Chinese paragraph gave the model no whitespace between words. English preserved the
blue key and “Friday, not Thursday.” It changed Xiaolin’s name, placed the key on the
door instead of at the doorway and dropped the reason for coming, to collect the key.

Across the two whole-passage states and three individual turns, NUMS restored
1,081,344 bytes exactly. Ten source-free decodes reproduced their corresponding
reference tokens through end-of-sequence. Four matched direct translation of the
whole inputs and six matched the separate turn references. The public study used revision `55c2e61bbf05dfb8d7abccdc3fae6fc8512fd636`,
greedy CPU Float32 decode, one beam and a 192-token output cap. The checkpoint and
tokenizer support a shared numeric space across the languages the model learned.
Paraphrases can have different numeric states, and other models can use different
coordinates. [M2M100 model card](https://huggingface.co/facebook/m2m100_418M)

## How much meaning is shared across source languages?

An independent cell fixed two ordinary paragraphs and their Spanish translations before
running the same encoder. One concerned a library, the other an orchard. The comparison
averaged the final encoder vectors over the text tokens, excluding language and end
markers, and measured cosine similarity. Both English paragraphs were closer to their
Spanish translations (0.955 and 0.945) than to the other topic (0.771 and 0.805).

Changing one word exposed a limit. English *before* scored **0.94503** against Spanish
*after*, slightly higher than the **0.94474** for the faithful *before*. French decoding
from the full token sequences kept the event order in all four versions, yet turned
pears into pearls on both original orchard inputs. Seed retains the full sequence.
These observations distinguish reusable numerical context, similarity of topic and
faithful translation. Only the first was established by exact replay.

<details>
<summary>Replay the cross-language comparison</summary>

Use the M2M100 revision above with the actual source language for each passage,
CPU Float32, one unpadded passage per call. Compute the mean and cosine in
Float64. Include special tokens in encoder attention and exclude them from the
mean. Decode French greedily from the full states.

| Passage | English | Spanish |
| --- | --- | --- |
| Library | On Thursday the library opens an hour late. Please leave the blue book in the wooden box beside the door, even if the reading room is closed. | El jueves la biblioteca abre una hora más tarde. Por favor, deja el libro azul en la caja de madera junto a la puerta, aunque la sala de lectura esté cerrada. |
| Orchard | Yesterday the storm broke two branches in the orchard. The gardener will pick up the fallen pears before she repairs the fence on Saturday. | Ayer la tormenta rompió dos ramas en el huerto. La jardinera recogerá las peras caídas antes de reparar la valla el sábado. |

For the second comparison, change only *before* to *after* in the English orchard
passage and *antes* to *después* in the Spanish. Compare each original state to
both versions in the other language.

</details>

## Sanskrit and the local 3B embedding encoder

The established GGUF can embed romanized and Devanagari Sanskrit. A frozen
seven-way comparison tests replay, cross-script retrieval, negation and who
gives what to whom. [Inputs and results](sanskrit-embeddings.md)

## Wording, review and consent

The existing translation study preserves an utterance, the bounded grammar’s readings,
a local model’s free-text proposals and the owner’s decisions. The direct model study
has its own request and reply format. Use it to examine an interpretation and the
history of a correction.


Create an utterance from raw UTF-8. Descriptors 3 and 4 carry source and target
language tags, 5 the owner, 6 a caller-selected occurrence and optionally 7 a source
edition or attribution. These text files contain the value exactly, including any
line break. Standard input is the complete passage.

```sh
printf en >from; printf id >into; printf 'local speaker' >owner
printf 'first turn' >occurrence
printf 'We may listen' |
  ./ck text translation/utterance.ck 3<from 4<into 5<owner 6<occurrence >utterance.ck
TRANSLATION_MODEL=/absolute/local/MLX/checkpoint TRANSLATION_UTTERANCE=utterance.ck \
  make -s translate-local >study.ck
./ck text lens/show-canonical.ck lens/all.ck <study.ck
```

The optional target invokes an installed `mlx_lm.generate` with a local single-file
checkpoint and tokenizer, in Hugging Face offline mode. The seed supplies the exact
prompt and decoding options. The operator needs MLX-LM, OpenSSL and shasum for this
path. Before and after generation the driver compares the raw SHA-256 identities of
the weights, tokenizer and configuration assets. The model record also carries the
launcher identity and available package versions. Protect the local model installation
and worker. These identities allow replay and comparison of inputs.

## Reading the result

The legacy three-line grammar input still returns its readings. To prepare a model
request, prefix a canonical utterance with the line `@review` and supply a canonical
model record on descriptor 3 of `lens/translate.ck`. The resulting `resident.request`
binds the occurrence, exact source and target, edition, model, grammar version, all
grammar readings and the full prompt. A worker's reply must name that request.
`translation/review.ck` compares it to the expected request on descriptor 3. It keeps
the raw reply and every offered alternative with its origin.

The single-line protocol expects one complete `T: ` line per proposed reading and a
separate `END` or `END.` line. A multiline passage uses its physical line numbers.
Every numbered source line must appear in order in each proposed reading, followed
by its end marker. The renderer supplies the copyable marker `[END] END`. The seed
restores blank lines and the final newline from the source. An explicit `UNKNOWN`, malformed framing, an
unterminated response, a provider error or an unconfigured language leaves the model
status unknown with a reason. A study can still contain grammar readings in those
cases. A complete frame establishes what the provider proposed. A well-framed
translation can still omit a condition within a line, change a pronoun or add a claim.
Provider failures keep the exit code, partial standard output and diagnostic output.

A fresh reader can supply an independently retained utterance on descriptor 3 and
model record on 4 to `translation/recheck.ck`, with the study on standard input.
Another edition, another target, a substituted report or a different model prevents
replay from succeeding. Replay uses the installed grammar and prompt policy. Archived
versions can be used to recheck studies created with an earlier policy.

## Comparing readings

The same three-line entry reads both languages. For “We may share”, English leaves open
whether the listener is included and whether sharing is permitted or merely possible.
Indonesian distinguishes these readings with *kita* or *kami* and *boleh* or *mungkin*.
The original occurrence keeps every reading. A statement of permission is descriptive.
An actual delivery still requires the owner’s grant and the listener’s invitation.

Each well-framed model option retains its reply reference and ordinal in `lingua.evidence`.
Seed reads the proposed wording in the target language. The attached `speech.alignment`
carries the distinct source meanings, target meanings, their intersection and a relation.
Equivalent means the two nonempty sets agree. Narrowed and broadened indicate strict
containment relative to the source. Overlap records a partial intersection. Disjoint means
both sides have readings and none agree. Uncovered means at least one side has no reading
under the installed grammar. These relations describe the grammar’s evidence. The speaker
can still attest, correct or decline the exact wording.

In a fresh local MLX run, Llama 3.2 3B proposed “Saya mungkin berbagi.” for “We may share”.
Seed read four plural meanings on the source side and one singular possibility on the
target side. The resulting option is disjoint. `ground/translation-modal-reply.ck`
retains the actual request and reply and `ground/translation-alignment.ck` checks their
association and the semantic comparison.

## A participant’s decision

`translation/choice.ck` takes the current study or previous position on descriptor 3
and the raw text `attest`, `correct` or `decline` on 4. To attest, supply the zero-based
option index in canonical Form on standard input. To correct, supply the participant’s
own UTF-8 wording. A decline needs no wording. This produces a proposed change bound
to that specific version.

`translation/amend.ck` takes that change on standard input, the original study on 3,
the previous position or canonical `no` on 4 and the trusted owner's canonical name
on 5. A correction preserves the earlier position, all alternatives and the proposed
model output. Other owners, stale proposed changes and invented option references
are refused. Host authentication and durable ownership of the current position belong
to the caller.

## Offering chosen wording to a reader

`translation/scope.ck` takes the queued position on stdin, a protected channel
on fd 3 and the owner's current retained position on fd 4. It compares the two
positions and checks the owner against the channel. Replaying the original study once
recovers its offered choices. The seed checks each retained position, including
every ancestor, for the same study and owner and a valid choice. An impossible
earlier attestation prevents a later correction from inheriting that provenance. An attestation selects the offered wording. A correction
selects the owner's exact replacement. A decline produces no scope. The
result binds the recipient, circle, review purpose, study and position IDs,
both language tags and exact UTF-8 payload. The translation alternatives and
private notes stay with the owner.

This command prepares a proposed scope. The owner still issues a separate
grant, and the recipient decides whether to invite the resulting ticket.
Correction changes the proposed scope. An already issued grant must be
withdrawn at its broker. The current position is supplied from the owner's
trusted local custody. A disconnected broker learns a change when its owner
sends the appropriate control.

In the maintained replay a local model had rendered “We may listen.” as
“Kami mungkin mendengarkan.” A new owner position changed *mungkin* to
*boleh*. The stale queued position failed, the old ticket failed after the
grant was withdrawn, and the corrected ticket waited until the listener
invited it. The new ticket delivered only “Kami boleh mendengarkan.” A
subsequent decline produced no scope. A bilingual person's judgment of this
distinction is an independent observation.

## What was observed

A local MLX-LM run used the 4-bit Llama 3.2 3B Instruct checkpoint, greedy decoding
and a 128-token limit. Eleven recorded passages covered Indonesian to English, French
to English, German to English, English to Indonesian and English to Spanish. Fresh
native replay checks the actual resulting bytes in `ground/translation-samples.ck`.
The model card lists eight supported languages. Indonesian is an experimental route
here. [Meta model card](https://huggingface.co/meta-llama/Llama-3.2-3B-Instruct)

The Indonesian source containing *kita* produced the public English reference exactly.
For the *kami* source the model wrote “We will contact you if we have further questions.”
The linked English uses a contraction and includes “any”. English *we* alone does not
recover Indonesian addressee inclusion. The pairs are public Tatoeba data, CC BY 2.0
FR. Bilmanda contributed the links. English #68806 comes from the Tanaka Corpus and
was edited by CK, who contributed #3142557. [Inclusive pair](https://tatoeba.org/en/sentences/show/13043619) · [English #68806](https://tatoeba.org/en/sentences/show/68806) · [Exclusive pair](https://tatoeba.org/en/sentences/show/3991849) · [English #3142557](https://tatoeba.org/en/sentences/show/3142557) · [License](https://creativecommons.org/licenses/by/2.0/fr/)

Changing three to four in German changed the English number. Changing French polarity
changed the English polarity, and the negative version generalized one Tuesday to
“Tuesdays”. For “We may listen.” the model chose *kami* and *mungkin*, introducing an
exclusive group and a reading of possibility. A German two-line source initially produced only “Please stay.”, omitting a direction
to keep the door closed. With the indexed format, the live provider translated both
lines and the seed restored the final newline. A separate German example used ambiguous
*Sie* and the model supplied only third-person *they*. The bounded grammar preserves both
pronoun readings and both modalities for “We may listen”, with or without a final period. A fresh-reader
comparison separately changed just the edition and just the target of the public
*kita* study. Both returned `lingua.stale`. A speaker’s
endorsement is recorded through a separate attributed decision.

Two fresh English passages about photographing a map are available for
independent Indonesian review. One begins “We may photograph” and the other
“We have permission to photograph”. The same local 3B checkpoint returned
one framed candidate for each. The first begins “Kita mungkin”; the second
begins “Kami memiliki izin”. Both studies retain the complete source and raw
reply. Neither has a participant decision. The local review sheet places the
two English passages before the proposals so readers can record their own
interpretations first.
