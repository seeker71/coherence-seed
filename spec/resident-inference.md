# Resident inference and request ownership

A worker can retain model weights and key/value history between predictions. A caller can hand its result to another process without relying on the order in which callbacks arrive. The seed uses separate content identities for the weights, vocabulary, token history, and each occurrence of a request. The occurrence distinguishes two callers who submit identical model input.

`resident/route.ck` defines the request, outcome, reply and assignment records. A request contains its three-part context, occurrence ID and input. A reply contains the ID of the entire request and a typed outcome. Status 1 carries an answer, 0 carries the reason for no answer, and 2 carries a fault. Zero and false are both ordinary answers.

| Operation | Behavior |
| --- | --- |
| `resident.issue(entries, request)` | Adds a waiting assignment. Reissuing identical content preserves the entries. Reusing its occurrence for a changed request faults. |
| `resident.execute(context, request, evaluate)` | Checks the expected context before calling the supplied evaluator. Wraps its typed outcome with the request ID. |
| `resident.accept(entries, reply)` | Completes the assignment with the matching request ID. Exact duplicate receipts preserve the result. Unknown owners, conflicting results and duplicate matching assignments fault. The caller retains its previous immutable entries. |

An entry list can be saved as a node between calls. The owner chooses how long to keep completed entries for replay detection. The request must identify the actual history selected by the local worker. Context ownership and association give the caller no independent proof of a worker's identity or the contents of a remote process.

## Calling a local worker

`resident/call.ck` accepts a canonical `resident.port(context, target, byte-limit)` through descriptor 3 and a canonical `resident.request(context, occurrence, resident.invocation(target, argument-IDs))` through descriptor 4. Descriptor 5 writes to the private request pipe of a mounted NUMS worker. Standard input reads its private reply pipe. Standard output returns a canonical `resident.reply`. The byte limit bounds each reply body before allocation. A short, malformed or content-ID-mismatched reply faults.

```sh
./ck text resident/call.ck 5>worker.requests <worker.replies 3<local-policy.ck 4<request.ck
```

Give a connection one in-flight invocation. The numeric worker replies in stream order and its raw frames carry a result hash. Bind each response to its outstanding call before combining asynchronous results from separate connections. The owner supplies trusted descriptors and preserves the model and its history on the selected worker. A lost reply can leave the worker's history advanced. Recovery requires the worker's checkpoint or a new history.

`make check-image` exercises one live NUMS worker through local pipes. Two distinct requests return the same integer, 42. The caller receives the second assignment first, applies it twice and then applies the first. The comparison checks the owners as well as the values. `ground/resident-owners.ck` also changes each context identity independently and supplies malformed and conflicting assignments.

## Replaying the neural turn

The optional replay takes a local 28-layer Llama 3.2 3B Q4_K_M GGUF, and its resolved eight-stream BOS Metal manifest. The recorded input uses the `form-llama-vital-ground-q4_k_m.gguf` checkpoint. All prompts in the replay are synthetic token IDs. The weight SHA-256 is `dba8d50e3c63bde16cd918bb4de8e7cde6c5a2dae9a8360bd14480e71d8d7fa4`. The vocabulary SHA-256 is `d6ee1fd04027c02870a12fa793d8e7506eeeee705f48bc4569d42b5b5eab489e`, over the complete GGUF metadata records with keys beginning `tokenizer.`, concatenated in key order. Changing a tokenizer, normalization rule, template or special token record changes that pin. For another model, identify its weights and embedded tokenizer from the actual local artifact before creating its context.

The replay runs on this tree's `seed-run`. The model's source manifest was written at seed revision `55b5b95` and is kept under `55b5b95-resident-metal/single-bos/manifest.ck` in the local coherence-seed model cache. Its frames give each turn's attention mask from the CPU. `make resident-manifest` makes from it, on standard output, the manifest this tree runs, kept beside it as `manifest-device-mask.ck`: its library's modules (`model/library-modules.ck` lists them as an archive) linked with the kernels of `nums/matvec-source.ck`, and each frame's mask, held to the causal mask of its positions, taken out for a first stage of its batch, `causal_mask_f16` (`model/mask-manifest.ck`, `stream.masked-batch`). The source of the library's other kernels is not in this tree. It holds the compiled decoder, its Metal library and the GGUF regions; `ground/resident-inputs.ck` keeps those and gives the image a new opening, `metal.startup` at this tree's `metal.places`, so the worker opens Metal at the region layout it runs with. Supply absolute paths to the actual files. The replay checks the GGUF hash and verifies the matrix-file paths recorded in the manifest. `RESIDENT_NATIVE` names another built checkout to run instead.

```sh
RESIDENT_MANIFEST="$HOME/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest-device-mask.ck" \
RESIDENT_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf" \
make resident-replay
```

The build reads the existing native graph through its own lens. It preserves the compiled decoder and the second-position input frame. The two extra frames supply the public result values through the model's ordinary token input. At runtime all eight streams start with BOS token 128000. The actual first prediction, 128006, selects one registered Form subtraction recipe. The result selects the fitting input frame on the still-mounted worker. Each counterfactual starts with a fresh KV history.

| Public arguments | Observed first token | Actual recipe result | Observed next token in every lane |
| --- | ---: | ---: | ---: |
| 25, 5 | 128006 | 20 | 14 |
| 25, 3 | 128006 | 22 | 56012 |

An independent greedy llama.cpp decoder agreed at both positions. A separate control using feedback tokens 128006 and 128007 gave the same next token, 9125, on both histories. The replay establishes a causal difference for the two table rows. The model's vocabulary has one reviewed action in this fixture. General tool selection, open-ended text input and shared scheduling across clients require additional evidence.

Text becomes this model's token ids in Form. `model/bpe.ck` reads the vocabulary from the GGUF's own `tokenizer.ggml.tokens` record, one piece of the file at a time (`(file p (list at n))`), and binds each token's bytes to its id. It accepts `llama-bpe` and [Qwen's `qwen35`](qwen.md) with single digits. The Llama split uses contractions, letters after at most one character that is no letter, digit or line end, up to three digits, other characters, line ends and spaces, over the Unicode classes of `translation/unicode-categories.ck`. It maps each byte to the vocabulary's alphabet and merges the adjacent pair whose token has the lowest id until none is left. The merge records are not read: merging by lowest id gives the ids llama.cpp gives from them on the texts below. `make resident-tokens` holds the result against the ids llama.cpp's tokenizer (`llama-tokenize --no-escape`) gives forty texts in English, German, Greek, Russian, Arabic digits, Japanese, Chinese, emoji, code and runs of spaces, tabs and line ends. It answers the vocabulary's size, the texts and the tokens it covered. The next section gives a text's ids to the worker. Form host decode (`model/host-decode.ck`) checks the offer, scans the scores once and indexes the winning token or node directly. Equal maxima choose the first offer. The Form Metal path shares the score list with host decode. The ground program checks both answers against `model.step`. The resident Metal worker uses the image path below.

```sh
RESIDENT_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf" make resident-tokens
```

The reference token histories are also valid JSON prompts for `make resident-infer`. With `"n_predict":1,"return_tokens":true`, the histories `[128000]`, `[128000,20]` and `[128000,22]` return `[128006]`, `[14]` and `[56012]`.

## Using an existing local provider

The mounted Form graph handles the specified 3B model. A caller with another inference backend can select an existing private Unix socket using `LOCAL_MODEL_SOCKET`. Set `LOCAL_MODEL_RUNTIME` to the executable and `MEANING_GGUF` to its checkpoint. The caller owns that peer and its lifetime. Windows clients in MSYS use Windows curl for Win32 Unix sockets.

On macOS and Linux a chat caller checks the socket owner, mapped checkpoint, executable and libraries using the OS. Other chat clients, raw completion peers and external embedding peers use the following identity exchange. The peer serves `GET /identity` with a stable JSON object for the lifetime of a request. Its `weights_sha256` and `runtime_sha256` strings must match the hexadecimal SHA-256 digests of the supplied local files. A raw completion peer also declares a positive integer `gpu_layers` and accepts `POST /completion`. A translation peer accepts `POST /v1/chat/completions` with the requested chat template and JSON schema. The identity describes the configuration the trusted peer declares. Clients check it before sending model input and again before publishing an answer. Answer caches use the identity, weights, runtime and request.

For an external embedding encoder set `RELAY_GGUF` to its checkpoint. The peer declares `pooling` as `"mean"`, `normalization` as `2` and `context_size` equal to `RELAY_EMBED_CONTEXT`. It supplies build and geometry through `/props` and `/v1/models`, token IDs through `/tokenize`, and base64 little-endian Float32 vectors through `/v1/embeddings`. The native 3B tokenizer and encoder use the GGUF and Metal manifest directly. External embedding peers on macOS and Linux also undergo the process mapping check.

## Feeding a text and reading its state

`model/text-image.ck` builds an image from the same manifest with a frame for every position of any number of texts, up to eight streams a batch. Consecutive texts can share a stream when the earlier token sequence is a strict prefix of the next. The image names each turn and lane that must return a state. A batch starts again at position 0; the mask hides the cache rows of the batch before it. It tokenizes the texts in Form with `model/bpe.ck`, after the BOS id the GGUF names, and takes the lanes, the cache's cells and the readbacks of each stream's token from the manifest. Each frame writes every stream's position, its cache row and the token at that position, and no mask: the batch's first stage, `causal_mask_f16`, writes every lane's mask on the device from the positions where their leaf is bound, so the CPU does no work for it a turn (`model/input-frame.ck` refuses a manifest whose batch does not begin so). A stream whose text has ended repeats its last position, which writes the same cache row again. The builder holds its frames for positions 0 and 1 against the ones the manifest was made with, byte for byte, and otherwise refuses with the first reason it finds: another file mapped, no text, or a text longer than the cache (256 positions).

`model/text-states.ck` mounts the model and runs one turn a position. On each requested turn it reads the selected stream's next token and its 3,072 Float32 values of allocation 256: the last layer's output after the final RMS norm and its weight, which the output projection reads. llama.cpp's `llama-debug --embeddings --pooling last --embd-normalize -1`, on its Metal backend with Q4_K's `d / 16` taken as a float, the format's weight (one line of its `dequantize_q4_K`), gives that state for a text, and without `--embeddings` its logits, whose largest names the next token. Its processor backend gives values 0.15 to 0.22 away from its Metal one on these texts, so the reference is the Metal one. Its Metal backend as released, with that scale rounded to a half, gives values 0.06 to 0.10 away from the format's on these texts; this tree's kernels give values within 0.02 of the format's, and the library made outside within 0.02 of the released backend. `ground/resident-states-rows.ck` keeps, for each text, that next token and 48 of those values (every 64th, as integers of 1/1024 truncated toward zero). `make resident-states` gives the eight texts of `ground/resident-states-rows.ck` in order, in reverse and the first again, three batches, and `ground/resident-states.ck` holds what comes back against those rows. A text agrees when it gives 48 values, its next token is the same, each value is within 51 of the reference (0.05), and its values are nearer its own reference than any other text's that differs from it. A value of NaN, infinity, or 2⁵³ or more in size faults, and one smaller than 1/1024 is 0. The tolerance holds for these texts. On texts of one or two words the next token still agreed, but values were up to 0.08 away. On each requested turn the image also reads back the positions and the mask, and the check holds the device mask to the causal mask of those positions, cell by cell, on turns whose lanes stand at different positions. While the turns run, the worker is asked through its region which inputs it holds bound (`ground/asked-worker.ck`), and the mask's view is not among them. The check answers the texts, the values, the turns whose mask it read, how many of them had lanes at different positions, and the cells it held. A mask kernel mutated to `<`, a flipped cell or a mask given as an input is refused. A swapped pair of references, or a changed word in one text, is named as the texts that differ.

```sh
RESIDENT_MANIFEST="$HOME/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest-device-mask.ck" \
RESIDENT_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf" \
make resident-states
```

The resident decoder keeps one eight-byte GGUF offset per vocabulary entry in
its region. It reads each output piece from that offset. Encoding uses the
piece-to-ID bindings. The replay checks the decoded text and token ID of each
reply across two batches that reuse the same lanes, and the eight lanes' tokens
before them. The Metal door's send refuses `setArgument:atIndex:` past what an
invocation's selector takes before the host is called, with a fault naming the
send, the invocation's selector and the counts given and taken
(`ground/metal-holds.ck`).

## A late command and a turn's CPU form

A run sets its own deadline in `metal.until`. A command whose deadline has passed is not committed: the
run notes a `late` row with entry `commit` and status 0 in `metal.events`, and the device never sees it.
Metal cannot stop a command once it is committed, so a committed command that outlives its deadline runs
to its end. The run takes no answer from it. It notes a `late` row with entry `device` and the command's
status, keeps the command in `metal.outstanding`, and keeps the GPU claim of its turn. A mounted model is
kept too, because the turn failed only by time. `metal.reap` asks each kept command its status, releases
the finished ones with a `returned` row, and gives back the claims once none is left (`metal.settle`).

A turn of a mounted model has a CPU form when every stage's kernel has a row in `metal.cpu-forms`.
A row names the kernel, its form and the bound, in units in the last place, within which the form's
answer counts as the kernel's. Every kernel of `nums/matvec-source.ck` has one, with bound 0:
`metal.copy-words`, `metal.causal-mask`, `metal.f16-rows` for `matvec_rows` and `metal.q8-rows` for
`form_q8_0_matvec_wide_f32`. They are written in Form, with the exact floats of `nums/f32.ck`
(`f32.fma` rounds once), and follow the device's arithmetic: this machine's GPU flushes every
Float32 subnormal, operand and result, to a zero of its sign, and `simd_sum` adds neighbouring lanes,
then neighbouring pairs, up to 32. Both were measured against the kernel and are held by the ground.
`nums/decoder-source.ck` writes the 3B decoder's Q4_K and Q6_K projections, `kernel_mul_mv_mma_q4_K_f32_nt4_rt1`
and `kernel_mul_mv_mma_q6_K_f32_nt4_rt1`, under the names of the library made outside this tree, so
`make resident-manifest` links them in place of its modules. Their block structs are emitted from the
rows of `gguf.blocks` (`nums/gguf-blocks.ck`): each part's size, where each code's bits lie, and where
each group's scale and minimum lie. The same rows give `metal.gguf-weights`, which `metal.mma-rows`
reads for the CPU forms `metal.q4k-mma` and `metal.q6k-mma`, with bound 0. They also write
`metal.block-weight`: `gguf.code-node` and `gguf.scale-node` make, from each kind's row, the node that
reads one weight from its block with nothing looked up while it runs, and the weights' halves and
fused steps are the hardware's (`f32.fma` is an op.vector word, flushed as the GPU flushes). When
`metal.cpu-ready` compiles `metal.fast-sum`, it notes `metal.fast-rows`, and `metal.mma-rows` reads each
row's blocks through that compiled code, in the kernel's order, about 20 ns a weight a token. When
`metal.lanes` says more than one lane may run, the rows are shared over threads (`metal.lane-rows`): each
runs `metal.lane-code`, the compiled `metal.lane-store`, over its span of rows and writes its sums where
the device writes them, and the answer is byte for byte the one lane's. The lanes are chosen as the full
run chooses them: one more than the processors that stood idle, from the machine's ticks since the last
projection (`metric.ticks`), or the count held in `metal.lanes-given`; `metal.lanes-used` holds the most a
projection ran on. A lane that cannot start is noted as `metal.lane-fault`, and from then on the rows run
on one lane; `make resident-states` refuses a turn that holds one. The CPU turn writes each input of its
frame into the allocation it names before the first stage, so a stage that writes there, as the next token
is written over the last, writes the allocation and never the frame's payload. The attention, norm, rope,
SwiGLU and reduce forms call compiled steps as well
(`metal.key-dot`, `metal.weigh`, `metal.norm-lane`, `metal.rope-pair` and the others `metal.cpu-ready`
compiles), each held against its walked form by `ground/matvec-pair.ck`. They follow the kernel's
order, measured on this GPU: each simdgroup takes every eighth chunk of 64, a chunk is eight 8×8
multiplies, a multiply is one fused chain over its eight products, and the simdgroups' sums are added
from zero in order. `metal.fused` is that fused step in exact integers, with flushed inputs. Weights
are the format's: for Q4_K, the half `d` and `dmin` read as floats, `d × scale × code − dmin × min`;
for Q6_K, `d × scale × (code − 32)`. The library made outside rounds Q4_K's `d / 16` to a half for
the high codes, which moves the weight whenever `d` is below 2⁻¹⁰; that is 8,766,842 of the 3B file's
9,461,760 Q4_K blocks. llama.cpp takes the format's weights on its other paths (`kernel_mul_mv_q4_K_f32`,
which it runs for a few tokens). The other eleven kernels of a 3B turn have no source here, but each
has a CPU form written from what it does, so a whole 3B turn has one. A run can try another form by noting its own rows in `metal.cpu-forms`. The CPU form reads each
input where it lies in the region and writes the station's own buffers in place, so nothing is
staged. It answers through the same readback as the device. When the
turn's command was not committed in time, or the device declined it, the CPU form answers and a
`fallback` row says so. While `metal.trial` is held, each turn runs both ways. The readback places are
filled with 0xa5 before the CPU form runs, and the two answers are compared. Each trial adds to
`metal.trials`: turns, turns that answered the same, bytes compared, and nanoseconds on the device and on
the CPU. Each also adds a `metal.trial-cost` row to `metal.trial-costs`: the CPU turn's nanoseconds by the
clock, its microseconds of the processor, the load average of the last minute when it ended, and whether it
agreed. A held count in `metal.trial` is spent one a turn. While the CPU form runs, `metal.cpu-stage` holds
the stage it is at. A fault of the CPU form is kept as `metal.trial-fault`, and the device's answer stands. The answers are the same when their bytes are, or, for a turn whose largest stated bound is
above 0, when each Float32 word is within that many units in the last place. A difference is a
`trial` row. The cheaper form that answered the same is kept as a
`metal.turn-chosen` row of `metal.turn-choices`, naming the plan and the model mounted (its identity, so its
library), and later turns of that plan on that model run in it; another model with the same stages learns its own.

What a turn costs is held in the worker's region as `metal.turn-costs`, a `metal.turn-cost` row: turns,
command buffers, copies made inside turns, copies made once when a plan was recorded, inputs copied into
place and readbacks copied out. Any shell asks it while the worker runs:
`printf '/ck.resident.N\n(held metal.turn-costs)' | ./ck text region/ask.ck region/all.ck`. Each turn is one
command buffer, and nothing is copied inside it: a recorded plan's argument bytes and constants are bound
from a buffer its call list owns, its inputs are led to where their leaves lie and its readbacks are read
where they were written. `make resident-states` and `ground/matvec-pair.ck` hold that.

`make resident-states` also runs one whole 3B turn on the CPU. Before the turns, it asks the worker to
compile its CPU forms and hold `metal.trial` for one turn. The worker's image steps `form/compile.ck`
before `metal.startup`, because a definition sees only the bindings made before its layer. Stepping the
compiler through an ask would bind `compile` from outside, and every faster form would step aside while
something watches. After the turns, it asks for `metal.trials` and `metal.trial-costs`, and refuses a CPU turn that
did not answer the GPU's bytes. The trial first fills the turn's readbacks with the byte 165 and reads it
back, so bytes the device left cannot pass for the CPU's; the texts of the later batches, held against
llama.cpp's states, say that the turn left nothing else changed. Its last line gives both rows, so the time the CPU turn took is read there,
with a `metal.stage-cost` row for each kernel (its stages, nanoseconds by the clock and microseconds of the
processor) and the most lanes a projection ran on.

`ground/matvec-pair.ck` checks these paths on a mounted copy model. A turn past its deadline is answered
by the CPU form, a `late commit` row and a `fallback` row are written, and the device answers the next
turn. Another turn's committed command waits behind an enqueued command that is not yet committed: it cannot run before
that one, and its deadline passes. The run says `metal.late`, keeps the claim while the command runs, and gives the claim
back after the `returned` row. The trial covers four grid sizes and seven input values, the values at each
byte's edges. A planted short CPU form gives one difference. Each other form runs under the trial
against its kernel: `matvec_rows` over halves and floats at their edges (zeros of both signs,
subnormals, the smallest normals, the largest finite values, infinities, NaN), one product to a row
and then mixed sums; the Q8_0 projection over those scales, the codes −128, −1, 0, 1 and 127 and those
inputs, in eleven rows, so the last threadgroup is half full; the mask over positions −1, 0, the last
and first cells past the end, and the extremes of an int. A planted form of `matvec_rows` that does
not flush gives one difference, and one a unit in the last place off gives one at bound 0 and none at
bound 1. A decoder turn of three stages (mask, Q8_0 projection, Float16 projection to eight logits)
made late answers through the CPU forms with the device's bytes and so its token, and its trial says
the time each way. The Q4_K and Q6_K kernels run against their CPU forms over halves and floats at
their edges, codes and scales set from every byte value, in 33 rows of 256 and in one row of 768 for
eight tokens, so a last group is half full. When `DECODER_OUTSIDE` names a manifest whose library was
made outside this tree, the same turns run on its modules of those names: Q6_K answers the same, and
Q4_K answers as the CPU form with `d / 16` taken as a half (`matvec.half-scaled`) and differs from
the format's.

## Fractional Q8_0 projection

`ground/matvec-pair.ck` checks physical row order with a second input to the
same Q8_0 projection. Three 96-column rows each have two opposite products
of magnitude 1,065,353,216. Their remaining products are 0.5, −1 and 1.5.
Even one Float32 unit roundoff times the sum of absolute products exceeds
the separation of these results. A second vector selects only column 32,
whose three products are exactly representable. The check requires the
expected bytes at every position, then exchanges the edge rows in storage
and requires only their output positions to change. The third row also
exercises a partially filled threadgroup.

The same native revision ran 1 × 32, 3 × 96 and 65 × 3,072 GGUF Q8_0 matrices with mixed binary16 scales, signed coefficients, and Float32 activations. An independent CPU decoder fed the dequantized matrix to Apple Accelerate. Exact dyadic arithmetic supplied a third result for every row. All 69 physical Metal and CPU results met a forward-error bound based on the sum of absolute products. Their values differed on 60 rows. Nineteen rows had enough cancellation to make their exact magnitude less than one millionth of that sum. On the 1 × 32 row, the exact dot was −3.279456 × 10⁻⁸, Metal returned zero, and Accelerate returned +1.281500 × 10⁻⁶.

Recomputing the kernel's lane-level fused multiply-add operations gave a tighter absolute bound that held for all 69 GPU rows. The last row of the largest matrix differed from each of nine tested CPU reduction orders. Reversing a coefficient failed exactly its physical output row. Swapping the first and last rows of the 3 × 96 matrix failed exactly their two positional comparisons. For the 65 × 3,072 matrix, exchanging the two heavily cancelling edge rows falls inside both error envelopes. Those bounds alone cannot establish positional identity for every row. The measured boundary covers finite inputs at these extents on the observed Apple backend. Subnormal handling, additional quantizations and other devices need separate comparisons.

The local witness directory `~/Library/Caches/coherence-seed/55b5b95-q8-fraction` contains the public binary fixtures, native Form readback, independent CPU and exact-arithmetic references, row-level observations, Metal library and checksums. From a local checkout, replay it with the native checkout built above.

```sh
probe="$HOME/Library/Caches/coherence-seed/55b5b95-q8-fraction"
python3 "$probe/compare.py" "$RESIDENT_NATIVE" "$probe/qwen.lib"
```
