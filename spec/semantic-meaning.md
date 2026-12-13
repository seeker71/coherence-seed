# Keeping meaning and voice in NUMS

Mira says, “Rani handed me a cup.” Jaya writes, “Rani menyerahkan cangkir itu kepada Mira.” For this example a reader who knows who “me” refers to gives the two passages the same three roles. Rani gives, Mira receives and the cup changes hands. The normalized relation has the same NUMS identity in both accounts. The readings themselves have different identities. Each points back to its own speaker, occurrence, language, edition and exact words. Reversing the two people changes the relation.

Mira also says her shoulders tightened when a tray rattled, then loosened after the handoff. An ordered reading preserves her account of that experience. Rani bringing her palms together has its own observation. Mira’s “I couldn't tell what she meant” grounds an unresolved reading. A second reader can offer greeting and thanks as possibilities alongside it. Neither possibility becomes Mira’s testimony. The [kitchen example](../ground/semantic-readers.ck) runs these distinctions together.

## What a reading holds

| NUMS structure | Meaning of the structure |
| --- | --- |
| `sem.key` | An authority, an edition and a local number identify one concept. The authority can be as small as the vocabulary for one conversation. |
| `sem.label` | A wording and language tag for a key. Several labels can coexist. Changing a label leaves the expression's identity intact. |
| `sem.frame` and `sem.role` | A relation with named roles and recursively nested values. Role enumeration order is immaterial. Exchanging the values of two roles changes the claim. |
| `sem.datum` | A key gives a literal text, integer or byte value its local interpretation. |
| `sem.series` | An ordered sequence. Repetition matters. People can describe a sensation, an action and what followed without asserting a causal relation. |
| `sem.group` and `sem.options` | Unordered coexisting elements and alternative readings, respectively. Each has its own identity. |
| `sem.unresolved` | A question can stay open and carry the identity of the evidence that raised it. |
| `voice.reading` | One normalized expression anchored to an attributed utterance by a nonempty half-open UTF-8 byte span, its exact excerpt, a stated origin and evidence references. Readings may overlap. |
| `meaning.document` | The voice packet, its labels and the receipts from the readers that contributed them. A document may contain just the original utterance. |

There is no fixed list of emotions, social roles, relationships or grammatical cases. A reader can introduce a distinction by issuing a key. An authority and an edition make that choice visible. Equal English labels or nearby embedding vectors alone supply no cross-language mapping. A shared key records a reader’s deliberate alignment and can be challenged by offering another reading. The original words, including hesitation, punctuation, scripts and line breaks, remain available even where interpretation stops.

## Compare what two passages allow

Two readers can ask the same concrete question of different utterances. For example, an invitation mentions a clock time but leaves the time zone open. A reader might allow either of two named zones in the first passage and only one in its translation. NUMS can report exactly which reading disappeared. The question can name any concrete alternatives, including structured nodes with a quantity, unit and reference event. The reader supplies those distinctions.

`translation/compare-ballots.ck` takes a canonical `voice.alternative-question(focus, alternatives)` on standard input. The focus is a nonempty list describing what is being asked. The ordered alternatives are a list of at least two distinct NUMS values. With the raw word `identity` on descriptor 3 the port returns the checked question’s identity. With `compare` on descriptor 3 it reads the following canonical inputs.

| Descriptor | Input |
| --- | --- |
| 4, 5 | The attributed source and target utterances, respectively |
| 6, 7 | Each listener’s ballot, or `no` for a missing observation |

A `voice.alternative-ballot` contains the question identity, a focal `voice.anchor`, its selected alternatives, a reader origin, a list of evidence digests, and a list of supporting anchors. A supporting anchor can point to the earlier turn that identifies an occasion or a participant. Every anchor is checked against its own complete utterance by identity, UTF-8 byte range and exact words. An alternative must come from this question and can be selected once. Changing the question, its ordered alternatives, or an utterance requires the corresponding ballot to be reissued.

The port returns the canonical `speech.alignment` with the source set, target set, common set and relation. An empty selection on either side gives `uncovered`. Selecting every alternative expresses a positive reading that the wording allows them all. A nonempty pair can be equivalent, narrowed, broadened, overlapping or disjoint. Interpretation still requires attention to the event and speaker. An authentic quotation of a reported statement can describe a different person’s commitment. Equal selections can also come from correlated model calls. The maintained ground runs both the original translation alignment and the voice-bound comparisons. [Set relations](translation.md#reading-the-result) · [Voice grounding](../ground/voice-meaning.ck)

## Apply corrections to an attributed wording

`translation/apply-edits.ck` reads an original canonical `lingua.utterance` on standard input. With the raw word `identity` on descriptor 3 it emits that utterance’s canonical identity. With `apply` on descriptor 3 and a canonical list of `voice.substitution(anchor, replacement_text)` values on descriptor 4, it returns the resulting text bytes. Each `voice.anchor` supplies the original utterance identity, start, end and exact excerpt. Positions are zero-based, half-open UTF-8 byte offsets in the original. Repeated text can be edited at a specific occurrence. A replacement may be empty.

Supply edits in ascending order. Adjacent spans are permitted. The complete plan must match the original voice, edition, byte boundaries and quoted text before any edits take effect. Bytes between spans, including line endings, are copied from the original. The result is a proposed wording that can be reviewed or captured as its own utterance.

## Use an attributed passage

From the repository root, these commands capture any UTF-8 passage, attach an initially empty set of readings and recover the supplied bytes. Choose a distinct occurrence for each turn. Keep the independently retained utterance available for replay.

```sh
make -s meaning-utterance MEANING_OWNER=Mira MEANING_OCCURRENCE=kitchen-1 \
  MEANING_LANGUAGE=en < passage.txt > turn.nums
make -s meaning-read < turn.nums > reading.nums
make -s meaning-voice MEANING_UTTERANCE=turn.nums < reading.nums > recovered.txt
cmp passage.txt recovered.txt
```

To add an authored reading, pass canonical lists of `meaning.offer(start, end, expression, origin, evidence)` and `sem.label` nodes. The [executable example](../ground/semantic-readers.ck) constructs both lists. The original document can be kept alongside its extension.

```sh
make -s meaning-extend MEANING_UTTERANCE=turn.nums MEANING_OFFERS=offers.nums \
  MEANING_LABELS=labels.nums < reading.nums > extended.nums
./ck text lens/show-canonical.ck lens/all.ck < extended.nums
```

A Sanskrit reader can supply a `sa.context` through `SANSKRIT_CONTEXT` on `meaning-read`. The reader runs contextual recipes on matching words, records their identities and binds each result to its turn. A missing speaker or place stays unresolved. Supply `SANSKRIT_ENTRIES` with the context to add a local lexicon. The document carries those entries and replays them through the same checked evaluator. With a local *iha* (“here”) entry, `अहम् इह।` identified the speaker and the supplied place, “garden”. Replay recovered the exact Sanskrit and line ending without either input file. Other languages and unrecognized passages can retain their original voice independently. [Sanskrit contextual recipes](sanskrit-recipes.md)

## Ask the local model for a reading

```sh
make -s meaning-read-local MEANING_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf" \
  MEANING_EVIDENCE_DIR=receipt < turn.nums > model-reading.nums
make -s meaning-verify-local MEANING_EVIDENCE_DIR=receipt \
  MEANING_DOCUMENT=model-reading.nums < turn.nums
```

The local reading adapter uses the selected [chat provider](resident-inference.md#using-an-existing-local-provider). It accepts up to 4,096 source bytes per inference and up to six suggested readings with eight roles each. Its current prompt and example use English. The model may choose labels. Each suggestion must uniquely locate the exact excerpt and quote each role’s wording from it. An ASCII word fragment such as “he” inside “the” cannot supply an argument. For scripts without ASCII word boundaries the reader checks exact spans, leaving word segmentation to review. Rejected suggestions keep their reason and the untouched reply.

In a local 3B run “Nora greeted Ivo.” produced a greeting proposal. Repeating the identical sentence made its location ambiguous. For a Sanskrit gesture the model changed the final danda to a period. A separate reading quoted “the bowl” where the speaker said “a blue bowl.” All three failed anchoring. Even a perfectly copied span can receive an inaccurate interpretation. Model keys are provisional within a particular study and passage.

A native document check replays its stored readers, checks the raw reply digest and recovers the independently supplied utterance. For a standalone model document, `meaning-verify-local` also re-decodes the separately retained raw HTTP response and compares the regenerated document. This rejects a substituted relation even if its anchor and internal NUMS structure are consistent. The study also commits to the complete request, including the prompt and sampling settings. Altering one byte of the system prompt failed replay with identical source and response bytes. The receipt directory contains the passage, raw reply and digests of the local weights and executable. Treat it as part of the private conversation. A digest can identify those bytes. Authority to speak for a person or share their words belongs to the existing consent flow. [Offering chosen wording to a reader](translation.md#offering-chosen-wording-to-a-reader)

The general translation encoder still supplies target-language rendering. This semantic layer can express and compare an interpretation across languages when there is evidence for the correspondence. The seed can also propose correspondences by testing a pair of passages in both directions. A blind multilingual comparison showed substantial errors in model judgments. Reliable open-text alignment, independent evaluation of voice in a new language, and a learned NUMS-to-embedding mapping for these structures remain open. [Cross-language discovery and measured errors](semantic-discovery.md) [Translation](translation.md) · [Existing embedding experiment](sanskrit-embeddings.md)
