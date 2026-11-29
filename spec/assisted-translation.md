# Local model translation with NUMS assistance

A direct translation is the first candidate. The model sees the complete original, including its line breaks, and a requested target language tag. Assistance starts after that draft exists. Both paths use the same request builder, GGUF, local runtime and decoding settings. A paired comparison uses the actual first response stored in the receipt, since a second invocation can differ.

## Translate and inspect

These commands use a local GGUF, `llama-server`, jq and OpenSSL. Each invocation starts an offline server on a private Unix socket. Give a passage or conversation turn an attributed occurrence and keep the files in a private directory. The local adapter accepts 1–4,096 UTF-8 bytes and caps each generation at 1,024 tokens. The [document workflow](translation.md#translate-locally) handles longer inputs in sections.

```sh
export MEANING_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf"
export ASSIST_TARGET=fr
make -s meaning-utterance MEANING_LANGUAGE=en MEANING_OWNER=reader \
  MEANING_OCCURRENCE=turn-1 < passage.txt > original.nums
make -s translate-direct-local < original.nums > direct.txt

# Record the independent trace at generation time. Use a fresh receipt filename.
export ASSIST_RECEIPT="$PWD/exchanges.json"
make -s translate-assist-record-local < original.nums > trace.nums
make -s translate-assist-verify ASSIST_TRACE=trace.nums < original.nums
make -s translate-assist-replay < original.nums > translated.txt
./ck text lens/show-canonical.ck lens/all.ck < trace.nums
```

For wording immediately, `make -s translate-assist-local < original.nums` writes the selected draft to stdout. Set `ASSIST_RECEIPT` to a fresh path to keep its exchanges. Replay and verification work offline without the weights. `translate-assist-trace` reconstructs the NUMS trace from the exchanges. The receipt contains the original, drafts and model responses. Comparing against a separately retained generation-time trace detects changed evidence, including changes to a reply that leave the selected wording identical.

## What the recipe checks

1. **Capture.** The model proposes up to six source excerpts together with a free-form description of what matters. The blueprint holds the original utterance, target, capture evidence and every literal byte span for each excerpt. The source stays available when the capture is empty. Model-invented wording, repeated excerpts and unmatched cues remain unresolved.
2. **Review.** Each uniquely anchored cue gets its own observation against the full source and exact draft. The model can report preserved, changed, missing or uncertain. NUMS independently locates quoted target evidence. Preserved and changed need a unique literal target quotation. Missing is a model observation about a uniquely anchored source detail. An incomplete observation leaves that cue open.
3. **Choose and retry.** The native recipe requests one whole-passage revision when a grounded cue is marked changed or missing. It reviews the new draft by the same procedure. A revision can win only if a changed or missing cue becomes preserved and every other cue keeps its effective verdict or becomes preserved. A failed attempt, a new regression or an inconclusive comparison keeps the first draft.
4. **Replay.** The trace binds the original occurrence, source and target, the model and runtime digests, and each stage's exact request and response evidence. The verifier reconstructs the requests, checks their order, reruns capture and assessment, and compares the recomputed choice against the retained trace. A malformed byte sequence or a transport failure can be retained as base64 evidence. A failed initial translation returns an error.

`assist.covered` means every captured cue has a grounded model report of preservation and at least one cue exists. The model can misread a passage, overlook an entire proposition or quote words that support a mistaken judgment. A person's acceptance, correction and permission to share continue through the [translation review and consent flow](translation.md#offering-chosen-wording-to-a-reader).

## Evaluation

Two independent cells froze source-only criteria before seeing anonymous wordings. They judged whether a recipient could use each whole translation and inspected roles, negation, uncertainty, pragmatic meaning and voice. The direct arm was the exact first draft. A separate generic retry received that same draft and original, with the same generation settings and budget. Only NUMS-guided retries received the captured cues and findings. Assignment labels were concealed. Some outputs mentioned drafting, so their wording could reveal clues.

In the initial eight-passage 3B pilot, a batch reviewer often returned no usable marks. All eight assisted outputs equaled their direct drafts byte for byte. Each cell graded four as materially flawed and four as unusable. Generic retries won zero comparisons. The cells preferred direct to generic on three and four passages respectively. That pilot led to per-cue review and a plain-text first translation request.

A separate controlled test supplied a French draft that reversed “Please don't send a copy to anyone.” The live local 27B model reviewed the source, requested a repair and restored the prohibition. The selected wording was “Vous pouvez lire la lettre ici. Veuillez ne pas envoyer de copie à quiconque.” The synthetic initial error makes this an exercise of the repair mechanism. Natural first-draft comparisons are reported separately.
