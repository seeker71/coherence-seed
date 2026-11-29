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

The adapter uses an offline llama.cpp worker on a private Unix socket, `jq`, `curl`, `xxd` and OpenSSL. Each passage may contain up to 4,096 UTF-8 bytes. An exhaustive search needs two inferences per candidate. Asking for a receipt writes a single file with both raw HTTP exchanges for every pair and digests of the local model and executable. It contains the supplied passage text. A new receipt path is required. Offline replay reconstructs the input requests and re-decodes their exact replies. Changing even a rationale can change the result’s identity.

For a checkpoint that spends its token budget in an internal reasoning channel, `MATCH_EDITION=direct` sets the recorded request option `chat_template_kwargs.enable_thinking=false`. Replay reads the edition from the receipt. To compare more than one study, put their receipt JSON files in a separate directory and run:

```sh
make -s meaning-combine-discovery MATCH_RECEIPTS="$dir/studies" \
  MATCH_CANDIDATES="$dir/case/candidates" < "$dir/case/query.nums" > "$dir/joint.nums"
```

This command replays each study against the same independently supplied voices before combining its observations. The source identifies the recorded weights and executable. A user who supplies a receipt supplies that provenance claim. Two directions from the same checkpoint are correlated judgments. Neither model agreement nor the label “unique” grants consent to merge, publish or speak for either voice. [Voice and semantic identity](semantic-meaning.md)

## What the blind comparison found

A sibling cell sealed 20 everyday queries, four candidates apiece, across English–Indonesian and English–French in both directions. Twelve queries have one equivalent, four have two faithful paraphrases and four have none. The supplier received only the two attributed passages for each inference. The candidate sets, reference positions and decision rule were fixed before scoring. These are internally authored cases, with five per direction. [Replayable corpus](../ground/discovery-corpus.ck)

With unbounded explanations and a 150-token budget, the established local 3B completed 98 of 160 judgments. All 20 cohorts had an unfinished direction. Before opening the key, the reader limited the reason to 96 characters and allowed 240 generated tokens. It completed all 160 directions. Of those explanations, 136 filled the character limit, with some ending mid-sentence.

The 3B supported 58 pairs. Sixteen were among the 20 reference equivalents, giving 80% recall and 27.6% precision. It supported 42 of the 60 distractors. The complete supported set matched the key in one of 20 cohorts. It missed all four no-counterpart cases. For “We missed the bus just now,” its sole supported French candidate described a bus passing cyclists. For a speaker who nodded to acknowledge hearing while withholding agreement, it also supported a candidate saying the speaker had **not** heard and nodded **in agreement**. No confidence cutoff was fitted to mask those errors.
