# Finding a corresponding passage across languages

Given an attributed passage and a directory of candidate utterances, the local reader compares each candidate twice. First it asks whether everything asserted by the candidate follows from the source. Then it poses the converse question with a fresh request. The model sees one ordered pair at a time. Its instructions, the language tags, the exact source words and the direction of the comparison are recorded. The search takes no translation key or shared vocabulary from the caller.

The distinction matters for “A wren perched on the red chair” and “A wren perched on a chair.” The second sentence leaves the chair’s color open. A model that reads both directions as equivalent adds a detail that one speaker never supplied.

## Read a search

- A **supported** pair has affirmative evidence in both directions. Identical language, authorship, permission and shared semantic keys are separate questions.
- A negative ballot means the hypothesis need not follow from the premise. A one-way result keeps the direction. Negative evidence in both directions can describe compatible accounts of different events.
- An **open** result can contain explicit uncertainty, a run that exhausted its token budget, or disagreement between readers. A truncated reply has its own observation type and keeps its exact evidence. Malformed replies fail replay.
- A cohort is **unique** when exactly one pair is supported and every other pair is excluded. With two or more supported pairs it is **ambiguous**. With one supported pair and an unresolved competitor the cohort stays **open**. Every individually supported position remains visible. These statuses describe the supplied evidence and candidate set.

Each assessment retains the original utterance identities, full source byte spans, method, provider identity and evidence for each direction. Reordering candidates changes the cohort and its positions. Replaying an inference twice cannot give it more weight. When two readers explicitly disagree on one direction, their votes remain visible in the combined result.

## Run and replay

Use `make meaning-utterance` to capture each voice, with its language, owner and occurrence. Put the candidates in a directory of `.nums` files. Names in C-locale lexical order determine their zero-based positions. For a reproducible case, these commands extract the blind inputs from the maintained corpus, run the local model and independently verify the search.

```sh
dir=$(mktemp -d)
make -s meaning-benchmark-case MATCH_QUERY=Q01 MATCH_BENCHMARK_DIR="$dir/case"
export MATCH_CANDIDATES="$dir/case/candidates"
make -s meaning-discover-local MEANING_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf" \
  MATCH_RECEIPT="$dir/3b.json" < "$dir/case/query.nums" > "$dir/3b.nums"
make -s meaning-verify-discovery MATCH_RECEIPT="$dir/3b.json" MATCH_RESULT="$dir/3b.nums" \
  < "$dir/case/query.nums"
make -s meaning-score-discovery MATCH_QUERY=Q01 < "$dir/3b.nums" | \
  ./ck text lens/show-canonical.ck lens/all.ck
```

The score gives the query ID, cohort status, supported positions, reference positions and exact-set agreement. `make -s meaning-benchmark-cases` lists the available queries. The reference positions enter only the scoring command. User-supplied searches need neither a corpus record nor a reference.

The adapter uses an offline llama.cpp worker on a private Unix socket and `curl`; its digests are Form's. Each passage may contain up to 4,096 UTF-8 bytes. An exhaustive search needs two inferences per candidate. Asking for a receipt writes a single file with both raw HTTP exchanges for every pair and digests of the local model and executable. It contains the supplied passage text. A new receipt path is required. Offline replay reconstructs the input requests and re-decodes their exact replies. Changing even a rationale can change the result’s identity.

For a checkpoint that spends its token budget in an internal reasoning channel, `MATCH_EDITION=direct` sets the recorded request option `chat_template_kwargs.enable_thinking=false`. Replay reads the edition from the receipt. To compare more than one study, put their receipt JSON files in a separate directory and run:

```sh
make -s meaning-combine-discovery MATCH_RECEIPTS="$dir/studies" \
  MATCH_CANDIDATES="$dir/case/candidates" < "$dir/case/query.nums" > "$dir/joint.nums"
```

This command replays each study against the same independently supplied voices before combining its observations. The source identifies the recorded weights and executable. A user who supplies a receipt supplies that provenance claim. Two directions from the same checkpoint are correlated judgments. Neither model agreement nor the label “unique” grants consent to merge, publish or speak for either voice. [Voice and semantic identity](semantic-meaning.md)

## Following a graph reference into model context

### Reading a permitted NUMS path

A caller can give a model a starting page, accept its choice of an outgoing address and retrieve the destination with `witness/read-path.ck`. A page is a `witness.page` with a text address, a list of content nodes and a list of outgoing addresses. The caller supplies the locally readable edition on file descriptor 3, permitted starting addresses on descriptor 4 and the complete requested path on standard input. Supply canonical NUMS on all three streams.

```sh
work=$(mktemp -d)
canonical() { ./ck text lens/to-canonical.ck lens/all.ck; }
printf '%s' '(list (witness.page "invitation" (list "See the reply.") (list "reply"))
                   (witness.page "reply" (list "The invitation is still open.") (list)))' |
  canonical > "$work/pages"
printf '%s' '(list "invitation")' | canonical > "$work/roots"
printf '%s' '(list "invitation" "reply")' | canonical |
  ./ck text witness/read-path.ck 3<"$work/pages" 4<"$work/roots" |
  ./ck text lens/show-canonical.ck lens/all.ck
```

The example returns the complete `reply` page. A single address reads a permitted root. At each subsequent step the preceding page must name the requested address and the edition must contain exactly one matching page. An empty path, a missing edge or an ambiguous address returns `no`. Revisits are possible over declared edges. A malformed link on a selected page faults. An unrelated record without a matching page address leaves the readable path intact. Entries may contain arbitrary NUMS values. The caller chooses the readable edition and retains it for replay. A model still needs to establish that a returned passage supports its answer.

### What the model did with graph records

A local 27B prototype started at observation `5.19.52` and could request up to two records named by a `from` or `src` edge in records it had already received. The caller looked up the requested record, supplied its text and kept its ID and SHA-256 digest. The model chose `5.19.45` and quoted the sentence saying the Persian and German sources pointed to *offer*, while the submitted interpretation claimed *trust*. With linked records withheld, the model tried both available edges and answered unknown. The quotation can be checked against the [graph record](../graph/5.19.kg). Its status is an observation based on synthetic accounts.

These commands inspect the recorded relationship and locate the starting observation’s source in a built checkout.

```sh
rg -A10 '^n: 5\.19\.(52|45)$' graph/5.19.kg
make -s kg DO='link 5.19.52'
```

The source link resolves to `ground/translation-reference.ck`. A resolved path identifies where evidence lives. The caller must read its contents before a model can cite what it says. This experiment supplied the first node and ran outside the translation commands. The starting address supplied in this run bypassed search.

### Local 27B reading through the NUMS path port

A model can ask for a linked record during inference. The caller gives it a question and a permitted starting page, runs the requested path through `witness/read-path.ck`, and returns the fields of the page that NUMS admits. The model can then answer with a page address and a literal quotation. The local host retains the graph edition, paths, requests, replies and cited text. In this prototype the host supplies the graph in context. It does not train or modify the model. The path port and its runnable example are in this repository. The model loop and the conversion of the local knowledge graph into pages were exercised in a private study.

On the earlier interpretation question, the 27B followed the permitted edge and cited the record that explains the correction. With only the starting record available, it attached an authentic but irrelevant sentence to an incorrect answer. A separate reading of the cited record rejected both answers. Asking specifically what the graph record *reports* preserved the supported answer and withheld the incorrect one on that same example.

Two cells then supplied four fresh questions with sealed reference facts and graded every distinct answer independently. Three questions had a recorded answer within two edges of the supplied root. One asked for an unavailable measurement. In an initial loop, six of eight runs requested another read when none remained and two exhausted their output tokens. The host delivered no answer from those runs. A final request with only answer and unknown actions gave the following results after citation review.

| Records provided for the final answer | Supported answers out of three available | Outcome on the missing measurement |
| --- | ---: | --- |
| Starting record alone | 0 | Withheld |
| Starting record and up to two model-selected reads | 2 | Withheld |
| All reachable records within two links | 3 | Withheld |

The selected reads missed the answer requiring two particular edges. In one raw response the text said “unknown” under an `answer` action. Both cells graded its meaning as abstention, and citation review withheld it. The two cells agreed on all nine distinct question/response pairs. This comparison used supplied roots, a local graph snapshot and a four-question test. It leaves the costs of broad traversal and retrieval from free text open. The frozen local study is `translation-graph-and-edits.zip`.

### What changes with a smaller model or an open question

On the same graph question, the established local 3B requested the starting node again. The caller rejected that request because it was outside the visible edges. Supplying an explicit menu of edge IDs allowed the 3B to visit both linked records, including the relevant one. Its final reply there exhausted the output budget. With access withheld it fabricated a quotation. In a further run the caller offered exact sentences by ID and copied the selected sentence itself. The withheld run then produced an authentic quotation that did not answer the question.

A separate local prototype accepted questions without a node ID. It indexed all 1,528 graph records in SQLite FTS5, selected the three highest BM25 matches and allowed the 27B two further reads along visible edges. The model could select a source sentence by ID or answer unknown. An independent cell supplied three new questions and kept its answers sealed until the model exchanges were frozen. Of two answerable questions, the expected record appeared in the initial three for one. Neither answer was supported. In the first, the model selected a sentence about a related state even though the correct record ranked first. In the second, the model abstained after retrieval missed the needed record. The third question asked for an unrecorded measurement and the model correctly abstained. It chose no further reads in these three trials.

On a second independently authored set, the same three-match search gave two answers with exact quotations that failed to establish their conclusions. It correctly abstained on the one unrecorded fact. A second edition asked the 27B for two additional search queries, combined the three BM25 rankings, and supplied up to eight records. A separate request checked the proposed answer against the selected sentence and original question. This edition gave two supported answers and one justified abstention. Two cells independently agreed on all six outcomes. In each answerable case the needed record appeared in the expanded starting set and was absent from the original three. Neither edition followed another edge, and the combined comparison cannot assign the gain to the final citation check alone. All six decisions replayed against the exact graph snapshot. The local bundle is `graph-evidence-review.zip`.

A separate blind control supplied a starting node whose answer lived two edges away. The prototype incorrectly dropped a source reference with a section fragment because it treated the entire reference as a node ID. The 27B took two available edges and answered unknown. Reading the same neighborhood out to depth two also missed the source. Using the repository’s `kg link` resolver preserved the source ID and fragment. On the same question, the 27B selected both edges, reached the source record and cited the requested fact. Bounded breadth-first traversal also supplied that record. With access restricted to the starting node, both repaired paths answered unknown. These runs read local graph records. The external document named in a source record was never fetched. This was a retest of the observed failure on one path.

These experiments run outside the translation commands. Retrieving a record, following an edge, copying an exact sentence and establishing that it answers the question are four separately observable outcomes.

## What the blind comparison found

A sibling cell sealed 20 everyday queries, four candidates apiece, across English–Indonesian and English–French in both directions. Twelve queries have one equivalent, four have two faithful paraphrases and four have none. The supplier received only the two attributed passages for each inference. The candidate sets, reference positions and decision rule were fixed before scoring. These are internally authored cases, with five per direction. [Replayable corpus](../ground/discovery-corpus.ck)

With unbounded explanations and a 150-token budget, the established local 3B completed 98 of 160 judgments. All 20 cohorts had an unfinished direction. Before opening the key, the reader limited the reason to 96 characters and allowed 240 generated tokens. It completed all 160 directions. Of those explanations, 136 filled the character limit, with some ending mid-sentence.

The 3B supported 58 pairs. Sixteen were among the 20 reference equivalents, giving 80% recall and 27.6% precision. It supported 42 of the 60 distractors. The complete supported set matched the key in one of 20 cohorts. It missed all four no-counterpart cases. For “We missed the bus just now,” its sole supported French candidate described a bus passing cyclists. For a speaker who nodded to acknowledge hearing while withholding agreement, it also supported a candidate saying the speaker had **not** heard and nodded **in agreement**. No confidence cutoff was fitted to mask those errors.

A second local checkpoint, Qwen3.8-27B Q4_K_M, exhausted the same token budget on 31 of 32 directions in a prespecified four-cohort check. Its raw replies showed an internal reasoning channel consuming that budget. On a separate development pair, disabling that channel let it distinguish “a red chair” from “a chair.” The direct request edition was then fixed before scoring the unchanged 20 cohorts. All 160 directions completed. The two providers used the same passages, schema, questions and candidate order.

| Reader or combination | Exact supported sets | Correct set and cohort status | Reference pairs supported | Distractors supported |
| --- | ---: | ---: | ---: | ---: |
| Local 3B, bounded explanation | 1/20 | 1/20 | 16/20 | 42/60 |
| Local 27B, direct request | 18/20 | 18/20 | 18/20 | 0/60 |
| Both studies combined in NUMS | 15/20 | 7/20 | 14/20 | 0/60 |

The 27B recovered all four pairs of valid paraphrases and explicitly excluded every candidate in the four cases with no counterpart. Combining the two studies preserved 65 candidate-level conflicts, including all four candidates for the acknowledgment and consent case. All 80 combined candidate assessments and their cohort statuses matched an independent calculation. Eight combined searches supported the correct singleton while a competing candidate was still in dispute. Counting only the supported positions would hide that difference.

The two 27B disagreements with the reference illustrate a limit of the question itself. In one passage the French reportative conditional *aurait* becomes English *may*. In another, Indonesian *ia* leaves gender open where English *he* specifies it. Those are plausible everyday translations. Strict mutual entailment can still leave one direction unsupported. The frozen key records one cell’s judgments about ordinary translation. It does not establish a universal equivalence standard or the accuracy of all individual directional ballots.

For a directory holding one retained result named `Q01.nums` through `Q20.nums`, the native study scorer rechecks each result against its original cohort, compares position sets and sums the counts.

```sh
make -s meaning-score-study MATCH_RESULTS="$dir/results" | \
  ./ck text lens/show-canonical.ck lens/all.ck
```

The old kernel demonstrates a complementary case where an authored English–Indonesian lexicon intentionally maps two surfaces to the same pivot. Its translation-link manifest records human-contributed links as unreviewed. The seed keeps authorship, a discovered correspondence and permission as distinct claims. [Old lexicon example](https://github.com/seeker71/coherence-kernel/blob/14b1c8661cb690346417eb26ffdcb3ceb67bde37/form/form-stdlib/nl-translate.fk) · [Old translation-link manifest](https://github.com/seeker71/coherence-kernel/blob/14b1c8661cb690346417eb26ffdcb3ceb67bde37/cognition/fixtures/human-aligned-tatoeba-13/SOURCE-MANIFEST.tsv)
