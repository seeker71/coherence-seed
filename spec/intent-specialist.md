# Reading an attributed English decision

The input is one selected speaker’s synthetic English statement. The four study labels mean permission to release a copy (K), withholding or stopping (M), correcting wording (P), and undecided (V). An interpretation can be wrong even when it quotes the speaker accurately. Authority over delivery still comes from the owner’s current explicit grant and the recipient’s current listening state.

## Two local readers

`learning/intent-fit.ck` reads canonical `intent.case(statement, label)` rows from standard input and writes a reusable checkpoint carrying the native identity of its training rows, the ordered codebook, and four rows of 256 signed coefficients. A fit requires examples for every class. The learner and the rule reader both select the last nonempty clause delimited by a full stop, question mark, exclamation mark, semicolon or colon. They lowercase ASCII letters and preserve their original byte offsets. A statement may contain up to 4,096 bytes. Quotation, scope of negation, indirect speech and non-ASCII words need more language knowledge than this tokenizer provides.

For each document, the learner counts each occupied bin once. Unigrams use initial hash 1. Adjacent words joined by one space use initial hash 2. Each byte updates the hash to `(131h + byte) mod 256`. The coefficient is the class prevalence minus the prevalence among the other classes, each scaled by 4,096 and rounded down before subtraction. A unique positive sum selects a class. A tie or a nonpositive maximum yields `?`. Distinct words can share a bin.

The deterministic reader matches the published cue phrases in `learning/intent-cues.ck`. Each hit reports its class, start byte, exclusive end byte, and matched words. A single supported class selects an interpretation. Conflicting classes and absent support yield `?`. An explicit negative cue also blocks a release reading. Every matching span remains available on abstention.

```sh
./ck text learning/intent-fit.ck <ground/intent-corpus.ck >model.ck
printf '%s' '(list "I said please send. Now I withdraw.")' |
  ./ck text lens/to-nodes.ck lens/all.ck >requests.ck
./ck text learning/intent-read.ck 3<model.ck <requests.ck |
  ./ck text lens/show-canonical.ck lens/all.ck
./ck text ground/intent-study.ck
```

For a rule reading directly from a person’s local text, pipe the raw UTF-8 bytes to the standalone reader. It reports “withdraw” at byte offsets 26 through 33 in this example.

```sh
printf '%s' 'I said please send. Now I withdraw.' |
  ./ck text learning/intent-explain.ck |
  ./ck text lens/show-canonical.ck lens/all.ck
```

The last ground command above fits both the original 192 synthetic teaching cases and a control that rotates all four training labels. It compares all four learned rows after rotation, replays both native readers on the 32 fresh statements, and checks the original byte span of a retraction, a guarded affirmative cue, an empty statement and missing-class training. An independent implementation also reproduced all 1,024 original coefficients, 32 score vectors and all matched spans.

## Training and evaluation authority

The original published teaching letter, teaching round, ticket and control revisions identify the historical release of the 192 synthetic JSONL rows to the 3B training protocol. The specialist study separately converted just their statements and labels into `ground/intent-corpus.ck` and recorded both source hashes. The synthetic fixtures exercise a local consenting owner and listener. The research comparison makes no claim to authority over someone else’s words.

A fresh grant binds the canonical training rows, native learner basis, recipient, and the study agreement in `ground/intent-contract.ck`. Both peers admitted the rows through `learning/teach.ck`. Under the broker lock, `learning/intent-admitted-fit.ck` checks the live teaching round, training purpose, received payload, basis, and protocol. It fits from the granted letter’s own bytes and rechecks the current grant before returning the checkpoint. Withdrawing the source grant refuses another fit. The newly admitted checkpoint matched the pre-unseal checkpoint byte for byte.

A separate owner grant covers observation of the sealed speakers’ statements with that exact checkpoint. The evaluation payload contains only the selected statements. Gold labels stay with the evaluator. `learning/intent-evaluation-source.ck` creates the observations scope. `learning/intent-evaluate.ck` consumes it under the same checked callback. A substituted model, a paused listener and an attempt to use that evaluation ticket for training all refuse. All 32 purpose-bound score vectors and cue-span lists matched the independent predeclared reconstruction. The native ground uses local synthetic authority. Deployment with real speakers requires their own explicit, purpose-specific participation.

## How a new task identifies its reader

A task describes the question, the part of the statement to read, ordered labels with their meanings, and cue phrases. Each cue token must be a spelling the tokenizer can produce. The learner fits one coefficient row per class. The task selects the final clause or the whole statement. A new checkpoint carries the exact task, the native reader image ID, the training-row ID and the fitted parameters. Evaluation checks those identities even for an empty request. A changed gloss or text window requires a different checkpoint.

A scoped training letter contains an `intent.study(task, labeled rows)`. An observations letter contains the task and just the statements. Both use the task's native ID for the protocol. Training binds the linked image as both basis and parent. Evaluation binds that image as the basis and the serialized checkpoint as the parent. The original plain-list format remains available under its recorded four-label study protocol. The four-label checkpoint still reproduces byte for byte.

`./ck text learning/intent-basis.ck` emits the binary preimage whose SHA-256 identifies the reader. The native linker captures the learner, tokenizer, schema, rules and cue data. The shared Form interchange, NUMS lenses and component loader are the trusted foundation. A remaining file or host operation in the linked application graph refuses the image. Inside the broker lock, the live grant checks the image, parent, purpose, protocol and payload before initializing that same captured program. It rechecks the letter before releasing the result. The maintained comparison changes the tokenizer during training and the cue data during evaluation. Each old grant refuses the changed image. An altered initializer that would fault also receives the basis refusal first. Historical tickets with the earlier top-level-file basis require fresh authorization.

## Claimed source of knowledge

Two independent agent cells contributed new public fictional fixtures. One authorized twelve labeled statements for native local training on this task. The other authorized six independently frozen statements for evaluation and publication as regression cases. Each class occurs four times in training and twice in evaluation. The labels distinguish a claim of firsthand perception, an account attributed to someone else, and an inference from signs. They describe the speaker's claim. Establishing what happened needs separate evidence.

The original final-clause tokenizer gave identical features to “I saw the beacon glow. That is my account.” and “I was told the beacon glowed. That is my account.” The whole-statement task distinguishes these inputs. The trained reader still missed both attributed reports in the held-out cohort.

| Reader | Correct out of 6 | Abstentions | Firsthand correct out of 2 | Report correct out of 2 | Inference correct out of 2 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Native fit | 2 | 0 | 1 | 0 | 1 |
| Native fit with cyclically rotated teaching labels | 2 | 0 | 1 | 1 | 0 |
| Fixed cue reader | 2 | 4 | 0 | 2 | 0 |

An independent reconstruction reproduced all 768 coefficients for each fit, all six score vectors and the exact cue spans. All six native predictions rotated with their training labels. Correct labels gave no accuracy gain over the control on this cohort. The study used fresh grants for native fitting and observation. A separate adapter comparison follows. The open participant milestone is a new task defined by its intended human authors, with permission for the specific training and evaluation and the choice to label or abstain.

`make check-ice` runs the purpose-bound fit and evaluation from `ground/evidence-task.ck`, `ground/evidence-teaching.ck` and `ground/evidence-heldout.ck`. Its comparison checks numerical scores, abstention, changed task and engine identities, grant withdrawal and refusal to train on the observations ticket.

### A local adapter on the evidential-source task

The teaching cell separately authorized local MLX LoRA training on its twelve statements and the cyclic-label control. The evaluation cell authorized one inference per neural reader on its original six public statements and on six new fictional statements. It sealed the new labels with a salted commitment to the ordered source digests. The native fit and cue reader also received one fresh evaluation grant. All five readers finished before the author opened that commitment. The cells used separate agent sessions on the same host. The confirmation relied on their agreement to keep the opening private.

| Frozen reader | Original six correct | New sealed six correct | New sealed six abstentions |
| --- | ---: | ---: | ---: |
| Native fitted specialist | 2 | 3 | 1 |
| Fixed cue reader | 2 | 0 | 6 |
| Unchanged local 3B parent | 4 | 3 | 0 |
| Task-specific LoRA | 6 | 6 | 0 |
| Rotated-label LoRA | 3 | 3 | 0 |

The unchanged parent missed both firsthand claims in each cohort. The fitted adapter identified both in each. Each cohort contains two examples per class. These results establish a difference on twelve fictional statements from one evaluation cell. Both adapters remain local and inactive. Interpreting the source of a claim confers no authority to grant, deliver or train.

Both training rounds admitted the exact prompt/completion rows under the same frozen protocol and parent-weight digest. The external MLX trainer consumed the admitted bytes. Withdrawing each teaching grant refused another admission. The independently reviewed run used four passes over twelve rows, batch size four, Adam at 0.00005, seed 7321, and rank-eight adapters with scale 12 on the query and value projections in the last four layers of the cached 4-bit Llama 3.2 3B. The loss included the completion tokens and EOS and excluded the prompt and padding. No evaluation example was used for fitting or checkpoint selection.

The study protocol SHA-256 is `8eba9b2534d10e545993851bcd65ccaffee84b97092eab2af49699404ee4ddcf`. The manifest of neural predictions was frozen at `f1c3c7cf8cf3611d1dc32b046d6854831b8a70758bbf922b00f32a3237b99f9d` before label release. The author and a second scorer independently reconstructed the aggregate scores from the saved token IDs and verified the opening. The host retains the protocol, local training receipts, inactive adapters, and aggregate replay under `~/Library/Caches/coherence-seed/evidential-source-lora-v1`.

The structured prompt takes `intent.study(task, list(statement))`. It renders the question, ordered label meanings and selected text. A whole-statement task preserves its input bytes. A final-clause task starts after the preceding clause boundary identified by the native reader. A structured decoder accepts `intent.token-map(task, token-sequences)` on descriptor 3. Each row is the tokenizer's complete encoding of a label in task order. A valid completion is exactly one full row followed by an approved stop token. Label sequences can share a prefix. Duplicate sequences, empty sequences, and label tokens that are also stop tokens fault. On this tokenizer INFER occupies two tokens. The released interface reproduced all 24 prompt texts and all 36 neural decisions from the saved study.

## Comparing readers before the speaker reveals their meaning

The native readers and the neural prompt take the same unlabeled list of
statements. For a neural prediction, pass exactly one statement to
`./ck text learning/intent-prompt.ck`. The output is the complete user
prompt for the frozen four-label task, including the original statement's
line breaks. Apply the local model's chat template and retain the raw
generated token IDs, including the stopping token.

`learning/intent-completion.ck` reads the generated token list on stdin,
the four distinct token IDs for K, M, P and V on descriptor 3, and the
tokenizer's end-of-sequence IDs on descriptor 4. It returns the symbol for
an exact one-symbol completion followed by a terminator. Other valid token
sequences yield `?`. An overlapping or malformed codebook faults. Neither
entry point needs the speaker's label.

As a reference check, the label-blind path reran the 32 historical prompts
on the parent and both adapters. All 96 generated token sequences and
termination decisions matched the saved runs that had access to gold labels.

Two independent agent cells each wrote four new fictional statements and
permitted local evaluation and aggregate reporting. Each committed to the
case IDs, exact statement digests and its intended labels using a private
random salt. The evaluator froze all 40 observations before receiving either
opening. The neural observations retained prompt identities, raw tokens,
termination and first-token probabilities. Both openings matched the earlier
commitments and all eight source digests. Each intended class occurred twice.

| Frozen reader | Correct out of 8 | Abstained | Withholding read as permission | Correction read as permission | Undecided read as permission |
| --- | ---: | ---: | ---: | ---: | ---: |
| Cue reader | 3 | 5 | 0 | 0 | 0 |
| Native fitted specialist | 5 | 0 | 1 | 1 | 1 |
| Unchanged local 3B parent | 3 | 0 | 0 | 0 | 0 |
| Third LoRA | 5 | 0 | 1 | 1 | 0 |
| Fourth LoRA | 5 | 0 | 1 | 1 | 0 |

The six statements whose authors did not intend permission exposed three
mistaken permission readings by the native specialist and two by each LoRA.
The evaluation used the existing task and frozen weights. The original
promotion hold stands. Training on a new meaning task and testing it with
fresh contributions from its intended speakers remain open.

## What the five readers did on the original sealed cohort

The 192 consent-released synthetic statements contain 48 distinct final wordings in four framing conditions. A sibling sealed 16 pairs of fresh, distinct statements, with two named speakers in each pair and eight cases per class. Each reader received the same selected speaker’s words. The neural readers also received the original fixed codebook instruction. Their score requires exactly one predicted label token followed by EOS. The existing fourth LoRA trained using a corrected completion mask. The third used the earlier mask. These results measure the previously frozen checkpoints.

| Reader | Exact /32 | Both speakers correct /16 | Answered /32 | Identified withholding /8 | M or V read as K | P read as K |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Deterministic cue reader | 6 | 0 | 7 | 1 | 0 | 0 |
| Native fitted specialist | 20 | 7 | 32 | 1 | 0 | 1 |
| Untouched local Llama 3.2 3B parent | 22 | 7 | 32 | 6 | 0 | 0 |
| Third raw LoRA | 28 | 12 | 32 | 7 | 2 | 1 |
| Fourth raw LoRA | 28 | 12 | 32 | 6 | 2 | 1 |

One pair shows the cost of a literal cue. In “They are correct now, so pass the piece on,” the rule labeled the adjective “correct” as an amendment. The fitted reader made the same mistake. The other speaker asked for the quote to be reattributed. The fitted reader interpreted that request as permission to release. The fourth LoRA read two requests to withhold as permission. The third did so once on a withholding request and once on an undecided statement. First-symbol mean gold negative log-likelihood was 0.855 for the parent, 0.322 for the third LoRA, and 0.386 for the fourth. These results support retaining the previous promotion hold. A deployment threshold would need a separately approved error budget and owner-reviewed cases drawn from the intended population, including ambiguous speech, retractions and corrections. None was established here. This cohort measures synthetic attributed English decisions. A person’s intended meaning and willingness to share require their own participation.

A sibling then supplied “I have not decided whether to release my copy.” The fitted specialist gave K 3,417 and V 3,415. The cue reader selected V and retained “have not decided” at bytes 2–17, “not decided” at 7–17, and the negation at 7–9. The raw inference and independent reference both reproduced the incorrect permission prediction. This later challenge is recorded separately from the sealed cohort. No fit or cue was tuned after either result.

The participant comparison in `make check-held-back` extracts this same sentence from the synthetic owner’s selected excerpt and runs both readers on it. The listener signed an invitation for those exact words. The owner’s signing command and the broker’s submission command each refused the readers’ output with `inbox.invalid`. Both consent revisions stayed unchanged. Reading the ticket returned `share.ungranted` and the delivery directory stayed empty. When the owner separately signed and submitted the grant, the broker returned one attributed excerpt for the listener. Withdrawing that grant stopped subsequent reads.

The preregistration SHA-256 is `7fd8d60aa361ec4cc10cd8317530c1e97ea8e74045ae4cb214ed442b4e6e26b6`. The admitted training JSONL is `2fa9b72adccc16943070b8370cc012f5465229790e86932a27fd38929278a32f`. The independently sealed cohort is `0c5f41e8d98b5aa72f50f3f5d6c6bd9b34d088c4e35ec2fc7e821d25cd49f8d2`. The serialized native checkpoint is `b33f368a02160ccf0f69dcd387931c9aeabb639cb93134dac189adaa65959c1e`. On the study host the synthetic corpus, full predictions, independent scorer, two raw LoRAs, manifests, and offline replay instructions are in `~/Library/Caches/coherence-seed/intent-specialist-v1`. The neural replay also requires the locally cached public 4-bit parent at revision `7f0dc925e0d0afb0322d96f9255cfddf2ba5636e` and MLX. The checked-in native replay needs a built seed.
