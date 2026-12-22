# DeepSeek V4.1 Flash 1214 and resident LoRA

## Native 1214 text inference

The experimental Apple Silicon runner takes the five UD-IQ1_S shards from
[Unsloth](https://huggingface.co/unsloth/DeepSeek-V4.1-Flash-1214-GGUF/tree/main/UD-IQ1_S)
in `~/models/ds41-1214` or `DS41_DIR`. Keep their published filenames.
The first run checks the lengths and SHA-256 digests in `deepseek/files41.ck`.
Incomplete downloads stay outside the model. A new file identity triggers
another digest check.

```sh
make -s deepseek-1214-check
printf '%s\n' '{"prompt":"The capital of France is","max_tokens":6}' | make -s deepseek-1214
make -s deepseek-1214-bench
```

The runner supports raw text continuation and direct-answer text chat with
greedy selection. Use `"chat":1` with a prompt or send a `messages` array
with an optional leading system message and alternating user and assistant
messages ending in a user turn. Form checks the special token IDs against the
mounted vocabulary and applies the direct-answer branch of the
[1214 chat template](https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1214/blob/main/chat_template.jinja).
Reasoning mode, tools and non-text messages are outside this interface. BOS, prompt and requested output share the
[model's 1,048,576 positions](https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1214/blob/main/config.json).
The most recent 128 positions form a sliding window. Compression sources
retain earlier groups. Index sources project and rotate shared keys,
quantize them and their queries to FP4 with E8M0 scales, and select up to
512 compressed rows in position order. Above 16,384 rows the layer 20
indexer retains 2,048 blocks of eight by peak score, keeping the newest.
Later indexers rescore the candidates. The capacity check exercises
synthetic scores with shared page contents. A full-length forward pass
through the checkpoint remains unverified.

Form keeps a circular bank of 16 routed experts per layer across requests.
The three projections use private mappings of a sparse temporary file
with about 5.84 GB of combined capacity. Pages become active on demand.
The prediction fields `expert_slots_per_layer` and `expert_bank_bytes`
report the configured capacity across the three banks. This bounds
the expert banks alone. The [native memory guard](qwen.md#memory-guard) checks
capacity before allocation and at layer boundaries. While the model
is idle it checks at one-second intervals.
Both lanes pin their selections until the next submission. Missing rows
go directly into shared Metal storage. A short read faults and the worker
invalidates the mapping table before serving another request.

For longer prompts the worker pairs input positions. During generation
a matching two-token suffix in the recent history can propose one more
token. The two lanes share dense weight reads and run in causal order.
The target's greedy winner decides whether the second prediction is usable.
Each speculative position has its own KV row. Only the
accepted positions become eligible for reuse. Set `"batch":0,"speculate":0`
for the single-lane comparison.

The worker keeps up to eight token histories. A shared pool holds 256
pages of 4,096 original positions for compressed rows and index keys.
Each history keeps recent raw rows in a 512-position ring. A branch
that needs overwritten window state recomputes its input and reports
the unusable prefix in `expired_prefix_ids`. Form chooses the
longest exact token prefix of at least three tokens, then reevaluates at
least the last prompt token. A branch replaces the selected suffix.
When space runs out, the least recently used other histories are released.
Requests reserve space for their requested continuation and retain only
the prefix actually evaluated. Failed execution invalidates reuse.
Use `"reuse_prefix":0` to skip prefix lookup and retention for a request.
Expert weights stay resident in both modes.

This follows [vLLM's prefix caching](https://docs.vllm.ai/en/latest/features/automatic_prefix_caching/)
and [DS4's local inference design](https://github.com/antirez/ds4) with
native Form and Metal. The worker processes requests sequentially. Prefix
reuse saves input work. New output tokens still need model evaluation.
`cached_prompt_ids` counts skipped inputs. `request_ns` measures in-worker
time from request handling through generation, excluding queueing and rendering.
On intermediate prefill positions the worker stops once the last attention
state has been written, skipping the last expert gather and output head.

The reply counts proposals, acceptances and expert hits and misses.
Fields beginning with `decode_` exclude prefill. Read bytes count expert
requests to the filesystem, including pages already cached by macOS.
Metal time includes host encoding, completion and readback. Fire time
is the portion from submission through readback. Neither isolates GPU
execution or measures physical DRAM traffic.

The check reads the tensor tables, compares the active layout to the
headers, then checks sample projections and F32 unpacking against hashes
from ggml b10686. It checks sparse scoring and selection against known
positions at the selection boundary and maximum capacity. Sample timings include the Form batch submission and
readback. The benchmark measures effective read-plus-write bandwidth with two
128 MiB Metal buffers, including initialization and submission. It checks
the accumulated value after alternating directions. It also runs an
output-head probe and a
short generation with separate prefill and decode times in nanoseconds.
The first predicted token comes from prefill. The probe is a synthetic
input to the real head. A stable result alone cannot verify answer quality.

The [reference architecture](https://huggingface.co/deepseek-ai/DeepSeek-V4.1-Flash-1214/blob/main/inference/model.py)
also supports image inputs. These and 1214 adapter
training remain outside this text runner.
The Metal path uses F32 accumulation and approximates activation rounding.
Full checkpoint parity remains to be measured.

## Resident 1214 worker

Start the native 1214 worker in one terminal. It takes the same payloads as the one-shot command.

```sh
make deepseek-serve
```

After the ready message, use another terminal in the same checkout.

```sh
printf '%s\n' '{"prompt":"The capital of France is","max_tokens":6,"wait_ms":120000}' | make -s deepseek-ask
printf '%s\n' '{"messages":[{"role":"user","content":"What is 13 times 7?"}],"max_tokens":16}' | make -s deepseek-ask
make deepseek-stop
```

With the worker stopped, `make -s deepseek-1214-prefix-bench` runs two
questions about one document with an unrelated request between them.
It checks token IDs and stopping behavior against fresh evaluation and
prints the replies and timings.

The Qwen and DeepSeek
targets share a spool, lock and stop command. Use a distinct `QWEN_CACHE`
for an independent Qwen process. A per-user lock allows one DeepSeek worker
across cache directories.

### Watching and comparing next-token recipes

A named worker exposes its current prediction through the local
[framebuffer](framebuffer.md). Use a fresh name on a trusted machine.
Processes with access to the region can inspect the run and ask it to
evaluate Form. The region remains after exit until dropped.

```sh
export DS41_FB=/ck.ds41.example
make -s deepseek-serve
```

Send a request in another terminal. Use the same name in the observer
terminal. The request uses an alternating pattern to distinguish two
draft recipes that sometimes propose different tokens.

```sh
printf '%s\n' '{"prompt":" red blue green red blue yellow red blue green red blue yellow red blue green red blue yellow red blue","max_tokens":42,"reuse_prefix":0,"speculate":2,"wait_ms":300000}' | make -s deepseek-ask
```

```sh
export DS41_FB=/ck.ds41.example
make -s deepseek-1214-watch
make -s deepseek-1214-watch DS41_POLICY=recent
make -s deepseek-1214-watch DS41_POLICY=auto
```

Each read samples the current step and last completed prediction. Both
are Form notes, `ds41.live` and `ds41.last`. The request start clock
identifies the prediction run. During prefill the position counts prior
input tokens. During decode the position is the input to the next
prediction. Draft and actual are native vocabulary IDs. A draft of -1
means one lane. The latest choice is visible before Metal runs. The
next observation includes the target's verdict. An observer can miss
short steps. A request's `draft_ab` holds the totals.

The live override applies to adaptive requests from the next decision
until changed or the worker exits. Choices are single, recent, longest
and auto. The default request uses `"speculate":1` for recent matching.
Zero disables speculation. Two enables adaptive selection.

The recent recipe proposes the continuation of the latest two-token
match. The other recipe finds the longest suffix up to eight tokens,
breaking ties by recency. Both search the last 256 candidate end positions.
The model checks at most one draft alongside the ordinary prediction.
Both candidates score against that prediction, including when the policy
selected one lane. Only a matching draft can advance the sequence.

The policy tracks separate hit counts for agreement, disagreement and
one-token matches. It compares smoothed one-lane and two-lane costs with
the estimated number of accepted tokens. One-token matches need at least
three observations and half correct before using a second lane. The
worker retains this history across requests and saves it after adaptive decoding. Timing includes model work
and any contention during that step. A shadow hit estimates correctness
only. Run the independent comparison for elapsed times.

```sh
make -s deepseek-stop
make -s fb DO="drop $DS41_FB"
unset DS41_FB
make -s deepseek-1214-draft-bench
```

The comparison checks the choice on conflicting histories and the output
budget boundary. It runs single, recent and adaptive decoding in that
order on prose and a repeating prompt, checking token IDs and stop status.
Prefix reuse is off. Expert weights can warm across arms.

### Live prediction graph experiments

Use the named worker and observer above. These switches affect the next
eligible operation. Values are a, b and auto. Auto releases a manual
override. Isolated comparisons lock the arms for both passes.

```sh
make -s deepseek-1214-watch DS41_AXIS=attention DS41_POLICY=b
make -s deepseek-1214-watch DS41_AXIS=experts DS41_POLICY=b
make -s deepseek-1214-watch DS41_AXIS=attention DS41_POLICY=auto
make -s deepseek-1214-watch DS41_AXIS=experts DS41_POLICY=auto
```

| Axis | A | B | Switch boundary |
|---|---|---|---|
| attention | Read query and keys in the streaming loop | Keep query and a key row in local variables for reuse | Forward step, both lanes |
| experts | Recompute each lane's maximum for every winner | Refresh only the winning lane's maximum | Forward step, both lanes |
| retrieval | Score the whole key and value by question overlap | Score matching key tokens divided by key length plus one | Context assembly |
| computed | Insert a Form result and continue generating | Emit the exact native value when available | Entry into the auto route |

The two Metal choices use the same attention order and top-six expert
semantics. The retrieval choices honor the same revision, pins, priority
and token budget. The computed switch applies to the single-operation
auto route. A prediction decision still calls the model. Chains retain
their own verification rule. The observer also reads the active graph,
latest final-layer expert IDs, selected context keys and recommendations.

```sh
printf '%s\n' '{"prompt":"The capital of France is","max_tokens":4,"graph":{"mode":"ab","axis":"experts"}}' | make -s deepseek-ask
printf '%s\n' '{"route":"auto","prompt":"Reverse \"qX97\". Output only the reversed text.","graph":{"mode":"ab","axis":"computed","reference":"79Xq","slot":2}}' | make -s deepseek-ask
printf '%s\n' '{"route":"auto","prompt":"Reverse \"K8fj\". Output only the reversed text.","graph":{"axis":"all","slot":2}}' | make -s deepseek-ask
```

Use a prompt and select one axis for an A/B request. Update managed
context in a separate request before comparing retrieval. For attention,
experts and retrieval Form disables prompt reuse and alternates the
first arm per profile.
Attention and expert comparisons use single-lane decode, record ordered
expert IDs in temporary buffers and compare those, generated IDs, text
and stop status. A difference prevents promotion. Retrieval and computed
comparisons require a trusted reference string. The reference stays
outside the model input. Only exact answers that stopped qualify.
The faster qualifying arm wins. Both replies remain in the response.
A winner of none returns A for inspection and clears the win streak.

Use mode a or b to force one arm, or auto to apply a preference.
The all axis combines the recommendations in auto mode. Explicit graph
requests use profiles by axis, task slot (0 to 15, default 0), prompt
token range and input kind. Use separate slots for distinct tasks.
Two consecutive wins enable a preference. A change in winner or failed
check withdraws it. Run another ab comparison to recheck. Ordinary
requests without graph keep their defaults and honor live overrides.

The per-user model lock serializes writers. Form saves versioned
preferences, last timings, draft statistics and confirmed study plans
using an atomic file replacement. The default file is
`~/Library/Caches/coherence-seed/ds41-1214-graph-v1.json`.
Set `DS41_STATE` to a private path in an existing directory before
starting the process. An empty value keeps learning in memory.
Confirmed study plans include literal instructions outside the quoted
argument. Saved facts, prompt caches and live overrides clear on restart.
Use a trusted local worker and trusted calibration inputs.

With the worker stopped, `make -s deepseek-1214-graph-bench` runs all
four comparisons in an isolated process. The graph benchmark uses a
temporary in-memory learning record.


### Shared decisions and model-free replay

For a computed A/B trial, `first:"shared"` means Form routes once and
executes the selected operation once. B can return the value at that point.
A continues from the same decision using the cached prompt. Both elapsed
times start at routing, so adding them counts the shared work twice.
A prediction-only decision provides no computed comparison or winner.

To teach a text operation, use an available study slot from 0 to 7
and two trusted examples with different arguments. Run these with
the same worker and persistence enabled.

```sh
printf '%s\n' '{"route":"auto","prompt":"Reverse \"bQ7xY93mZ\". Output only the reversed text.","graph":{"axis":"computed","mode":"ab","reference":"Zm39Yx7Qb","slot":2,"study":4},"max_tokens":12,"wait_ms":240000}' | make -s deepseek-ask
printf '%s\n' '{"route":"auto","prompt":"Reverse \"ukT42yBx\". Output only the reversed text.","graph":{"axis":"computed","mode":"ab","reference":"xBy24Tku","slot":2,"study":4},"max_tokens":12,"wait_ms":240000}' | make -s deepseek-ask
```

Once the same exact plan is confirmed on both inputs, the worker can
stop. Use the same `DS41_STATE` file to run new arguments in order.

```sh
printf '%s\n' '{"study":4,"values":["pA3rVt8","Go💚文é",""]}' | make -s deepseek-1214-replay
```

Replay reads the saved plan once and passes strings directly to Form.
It needs no weights or GPU. It accepts deterministic plans that start
with reversal, ASCII uppercase or length and end with a direct answer.
Reversal and length use Unicode scalars. Output has no token limit.
Missing confirmations, unsupported plans and invalid arguments report
errors. Replay leaves the learning file unchanged.

### Learning and composing recipes

A trusted local client can send `route:"learn"` to the resident worker.
The prompt contains one double-quoted argument. The words around it,
the number of fact tables and the token limit identify a family of
questions. Keep these instructions specific. Use a separate state file
for each trust domain. The file retains instructions, choices and costs.
Fact maps and example arguments stay out of the saved plans.

For a demonstration from DeepSeek, give the first example an input alone.
Form asks for an answer and a first operation. It searches for a
composition that reproduces the demonstration, trying the proposed
operation first. If explicit operation words outside the quoted argument
imply a different result or the demonstration is incomplete, Form
can derive an alternative from that instruction. The response retains
the model output and records the repair. An origin of `model` means
the target came from the generated answer. An origin of `intent` means
Form supplied it from the instruction. An explicit first reference
gives an origin of `reference`.

```sh
printf '%s\n' '{"route":"learn","prompt":"Convert the basename of \"translation/route-replay.ck\" to an uppercase C identifier. Output only the identifier.","facts":[],"max_tokens":16,"wait_ms":900000,"examples":[{"input":"deepseek/verify-chain41.ck"},{"input":"nums/write-text.ck","reference":"WRITE_TEXT_CK"},{"input":"deepseek/verify-graph41.ck","reference":"VERIFY_GRAPH41_CK"}]}' | make -s deepseek-ask
```

The remaining examples provide two independent checks. Form keeps the
candidate fixed and compares it with plain prediction on each input.
A model demonstration contributes zero verified answers. The checks
require exact text within the output budget. If both paths answer
correctly, the measured recipe route must be faster. Failed checks
stop the course. Each result includes the lessons and the answer to
the separate question. With the same prompt pattern, omit examples
to use the saved decision. Send a reference on a later question to
audit it. A failed audit revokes the recipe and records the preference
for prediction. A missing lookup or oversized answer without a reference
uses prediction for that request and reports an outside-domain result.

Examples can also arrive individually with `reference` or an initial
`demonstrate:1`. Keep pending trials on the same worker. Only distinct
arguments advance verification. A saved recipe can serve a new process.
The worker never executes model-generated source code.

The vocabulary covers basename, file stem, ASCII identifiers and case changes,
Unicode scalar length and reversal, plus lookup in either of two ordered
string maps supplied in `facts`. Identifier conversion replaces each
non-identifier byte with an underscore and prefixes a leading digit
with an underscore. The predictor receives the same maps. Proposals
can use up to three primitives or join two verified plans for up to
six operations. Search ends before verification. The verification
answers never enter the model prompt. Passing these checks gives evidence
for the tested family and leaves generalization to further audits.

With the worker stopped, run a learned question through
`make -s deepseek-1214-replay` using the same state file. This path
uses tokenizer metadata from the first shard to enforce the token
limit. It leaves Metal and the weight shards closed. Omit references
and examples. If prediction is needed the command reports an error.

```sh
printf '%s\n' '{"route":"learn","prompt":"Convert the basename of \"deepseek/learn41.ck\" to an uppercase C identifier. Output only the identifier.","facts":[],"max_tokens":16,"wait_ms":300000}' | make -s deepseek-1214-replay
```

With the worker stopped, `make -s deepseek-1214-learning-bench`
runs the comparisons in memory. Each family starts with an unlabelled
demonstration and two distinct checks. Form then answers four fresh
questions without their references and compares the first with a
prediction. The repository maps come from `qwen/server.mk` and
`deepseek/run41.ck`. Timing fields
are nanoseconds. `route_ns` ends before the ordinary prediction control
on a checked example. `next.request_ns` includes that prediction.
For a model demonstration the initial prediction is part of routing.

### Managing the input

Each worker has eight shared context slots (0 through 7). Clients using
the same slot share its contents. Restarting clears them. The slots hold
explicit facts independently of token history eviction. With the worker
running, try a preview, a write and an update.

```sh
printf '%s\n' '{"prompt":"What is the project code?","chat":1,"max_tokens":6,"preview":1,"context":{"id":2,"revision":0,"budget":12,"changes":[{"key":"Project code","text":"739","pin":1}]}}' | make -s deepseek-ask
printf '%s\n' '{"prompt":"What is the project code?","chat":1,"max_tokens":6,"context":{"id":2,"revision":0,"budget":12,"changes":[{"key":"Project code","text":"739","pin":1}]}}' | make -s deepseek-ask
printf '%s\n' '{"prompt":"What is the project code?","chat":1,"max_tokens":6,"context":{"id":2,"revision":1,"budget":12,"changes":[{"key":"Project code","text":"482","pin":1}]}}' | make -s deepseek-ask
```

Preview reports the proposed revision, included and omitted keys, token
counts and positions available after input. It skips generation and storage.
Edits require the current revision. They replace entire entries by key or
remove them with `{"key":"Project code","delete":1}`. A successful generation
commits the batch. Omit changes to read. Stale revisions fail.

Form reserves room for the request and output, then fills the optional
token budget with whole entries. Pinned entries must fit. Higher priority
(0 to 1000) wins next, then the fraction of entry tokens present in the
latest question. Selected entries keep their insertion order and appear
as lines of `key = text` before the latest user text or raw prompt.

### Form execution and next-token comparison

```sh
printf '%s\n' '{"action":{"op":"multiply","a":37681,"b":9274},"route":"ab"}' | make -s deepseek-1214
make -s deepseek-1214-action-bench
```

Form creates an execute token from a structured action. This is a runtime
instruction separate from the learned vocabulary. It joins the selected
arithmetic blueprint with two canonical integer operands in the range
±1,000,000,000 and steps the resulting node. Operations are add, subtract
and multiply. The default route is `execute`. Route `next` asks the model
the corresponding question. Route `ab` returns both answers, generated IDs
and an exact text comparison, with the executed value as the top-level answer.
Compare `execute_ns` for action handling with `next.request_ns` for model
inference, including prompt evaluation. Neither includes worker startup.

### Letting the model choose the operation

```sh
printf '%s\n' '{"route":"auto_ab","prompt":"Reverse \"bQ7xY93mZ\". Output only the reversed text."}' | make -s deepseek-1214
make -s deepseek-1214-auto-bench
```

With `route` set to `auto`, Form asks the local model for one routing
token. It reads the last position's logits from the active Metal lane and
chooses the highest scoring allowed token. The decision includes its token
ID and the unconstrained winner in `unmasked_id`. The routing instruction
and constrained decoding use the installed weights unchanged.

| Token | Operation | Input |
|---|---|---|
| M, A, S | Multiply, add, subtract | Two plain integers in operand order |
| R, L | Reverse, count Unicode scalars | One double-quoted string |
| K | Read one saved context value | One double-quoted key and a lookup scope |
| P | Predict directly | Original question |

Only these operations can run. Form extracts the arguments from the
question. Keep the input unambiguous. For example, subtraction takes the
first integer minus the second. This interface handles a single operation.
There is no general expression parser. The model can choose incorrectly.
Missing inputs, stale revisions and unknown keys raise errors.

For execution and lookup, the worker inserts the decision and the
JSON-quoted result into the chat and asks the model to answer the original
question. This extra turn is local to the request. Compare `execute.text`
with `continuation.text` to detect changes. Use `"emit":"value"` to return
the exact result with its native BPE sequence in `value_ids` and skip
the extra generation. A P decision still generates normally.

To read a fact in a running worker, supply its slot and revision.
Here the fact was written in slot 2 at revision 2 in the context example.

```sh
printf '%s\n' '{"route":"auto","emit":"value","lookup":{"id":2,"revision":2},"prompt":"Look up the saved fact \"Project code\".","wait_ms":180000}' | make -s deepseek-ask
```

`auto_ab` also runs ordinary chat on the same original prompt with prefix
reuse disabled. Compare `auto_ns` with `next.request_ns`. Both exclude
startup. The automatic path can reuse the routing prompt. The baseline
runs second and can benefit from warm expert weights. It receives no
saved facts. Lookup cases measure access to additional knowledge.
`form_ns` measures dispatch and value encoding after routing. `value_ns`
includes routing. For P there is no intermediate value.

The benchmark checks operation boundaries separately, writes a test fact
in its own process, then scores the model's operation choice and exact
final answers. Each row preserves both replies or the failed operation.

### Chaining native decisions and learning a plan

`chain` asks DeepSeek for one operation at a time. Each step appends the
letter and its JSON-quoted result to the routing prompt. The next choice
uses that prompt and the next operation consumes the previous value.
The trace includes model decisions, unconstrained winners, execution
tokens and native value IDs. Six choices including termination are
available. Reaching the limit is an error.

The operation rows in `deepseek/operations41.ck` hold the letters, names,
descriptions and callable Form recipes. Chain mode adds U for ASCII
uppercase and D for returning the current value. K needs an explicit
lookup scope and can only start a chain. Consecutive U or consecutive R
choices are excluded because one repeats the same work and the other
undoes it. P generates an answer from the original question and current
result. With `"emit":"value"`, P is available only before execution.
Use that option for exact transformations. The single-step routes retain
their original seven choices.

Try these three requests in order against one running worker.

```sh
printf '%s\n' '{"route":"chain_ab","prompt":"Reverse \"bQ7xY93mZ\", then uppercase the result. Output only the final value.","study":0,"emit":"value","reference":"ZM39YX7QB","wait_ms":240000}' | make -s deepseek-ask
printf '%s\n' '{"route":"chain_ab","prompt":"Reverse \"ukT42yBx\", then uppercase the result. Output only the final value.","study":0,"emit":"value","reference":"XBY24TKU","wait_ms":240000}' | make -s deepseek-ask
printf '%s\n' '{"route":"chain","prompt":"Reverse \"pA3rVt8\", then uppercase the result. Output only the final value.","study":0,"emit":"value","wait_ms":240000}' | make -s deepseek-ask
```

Use a study slot from 0 to 7 for a trusted set of examples. The slots
are shared within the worker. Confirmed plans survive restart when saving is enabled. A study matches the
exact prompt outside a single double-quoted input, lookup availability,
output mode and token limit. `chain_ab` always asks the model again and
runs an independent plain chat comparison. A supplied text reference
is used for scoring only. An exact stopped answer can qualify a plan.
If both answers qualify, the study compares measured Form execution and
encoding time with plain generation time. That estimate excludes planning
and replay overhead. Plain prediction cannot replace a scoped lookup.
Two matching wins on different inputs enable replay. A conflicting
scored trial resets the streak. Two examples do not prove generalization.

On a matching `chain` request the worker runs the selected operations on
the new argument. It checks lookup revisions at execution time. The
trace identifies replay and marks skipped model decisions as null.
Omit study for fresh model decisions. To run the comparison and the
saved-fact test in an isolated process, stop the worker and run
`make -s deepseek-1214-chain-bench`.

## Earlier V4 Flash worker and adapters

The following LoRA and worker examples require the earlier IQ2_XXS checkpoint.
Set `DEEPSEEK_GGUF` to relocate the exact file named in `qwen/server.mk`.
The 1214 worker declines incompatible adapters.

The seed reads the GGUF vocabulary and uses the default thinking prefix.
Short continuations may end during reasoning. The prompt and continuation
share a 2048-token window. Longer contexts need the sparse indexer.
`model/projections.ck` resolves block-local references and builds NUMS Metal
stages from the layout and templates. The worker mounts the file once,
advances the graph for each token and reads back the greedy selection.
The numerical kernels in `deepseek/metal.ck` run on Metal. There is no
kernel checkout or model service in the execution path.


## Loading an adapter

Set one local path per family when starting the worker. Restart to change it.
The Llama example also needs the manifest and weights described in
[resident inference](resident-inference.md).

```sh
DEEPSEEK_LORA=/path/to/adapters.safetensors make qwen-serve QWEN_CONFIG='{"go":1,"models":["ds4flash"]}'
QWEN_LORA=/path/to/adapters.safetensors make qwen-serve
RESIDENT_LORA=/path/to/adapters.safetensors LORA_SCALE_MILLI=20000 make resident-infer
```

Use the adapter's scale in thousandths. The default is 1000 for a multiplier
of one. The loader reads F32 safetensors pairs named `.lora_a` and
`.lora_b` with shapes [input, rank] and [rank, output], respectively.
Ranks from 1 through 256 are accepted. The GPU adds scaled (X A) B to
the projected rows. The base weights stay unchanged. Transposed PEFT factors and
automatic adapter configuration are outside this interface.

Read the target rows through the lens, for example
`./ck text lens/to-words.ck lens/all.ck <lora/deep.ck`. Each row identifies
the projection, preceding stage, source and destination slots, dimensions,
row strides, lane count and whether to select the final prompt row.
Qwen and DeepSeek accept listed dense block projections, the kernel's
`model.output.weight` hidden-state correction and `lm_head` logits.
DeepSeek also exposes grouped and routed projections. Llama uses
the eight-lane device-mask manifest and layer names such as
`model.layers.20.mlp.down_proj`. Only use the corresponding graph layout.
A missing or unmatched pair or incompatible shape fails the mount.

`make lora-verify` builds both libraries and checks a rank-one update
against two known rows. With input rows (1, 2) and (3, 4), A equal to
(2, 1), unit B and scale 0.5, an initial row of ones must become threes
and the second row must become sixes.

## Training a candidate

A sample holds the selected projection's F32 input X followed by its base
output Y for the last prompt token. Run one trusted local request in an
isolated worker. A later request replaces the sample. Keep the configuration,
checkpoint, prompt and sample together. Stop the worker before fitting.

For a controlled example assign project Zelyx the code A. On these Qwen
checkpoints A is token 32. In the first terminal run

```sh
export LORA_SAMPLE="$PWD/fit.json"
printf '%s\n' '{"target":"lm_head","label":32,"margin":4}' >"$LORA_SAMPLE"
make qwen-serve
```

In the second terminal run

```sh
printf '%s\n' '{"prompt":"What is the single-letter code for project Zelyx? Answer with just one letter.","max_tokens":1}' | make -s qwen-ask
make qwen-stop
make lora-train LORA_FAMILY=qwen LORA_CONFIG="$PWD/fit.json" LORA_OUTPUT="$PWD/trial.safetensors"
```

For the earlier DeepSeek use `qwen-serve` with the ds4flash configuration and `LORA_FAMILY=deep`. For Llama set
`LORA_SAMPLE` on `resident-infer`, submit one text request in a fresh directory
and use `LORA_FAMILY=llama`. Choose a target from that family's rows.

The fit is a one-example minimum-norm correction. The rank-one factors
are A = Xᵀ / (X Xᵀ) and B = desired − Y. For a class label the desired
coordinate is the maximum score plus a positive margin. Other coordinates
stay fixed. For an internal projection use `"teacher":"/path/to/row.f32"`
instead of a label. Supply the desired local output as a little-endian
F32 vector. A hidden coordinate is not a token. This trains one projection
directly. It does not backpropagate a text loss through the network.

For an update that preserves a second example at this projection, capture
a separate prompt with the same model and target. Set `anchor` in the fit
configuration to that sample's .f32 path. The trainer removes the component
of X parallel to the anchor before normalizing A and refuses a degenerate
direction. Keep both prompts out of the evaluation cases. The runner checks
the declared training text. Paraphrases and anchor overlap need human review.

DeepSeek `blk.0.attn_output_a.weight` uses a zero-based `index` for the
attention group. The `ffn_gate_exps`, `ffn_up_exps` and `ffn_down_exps`
targets use the expert ID, independent of its place in the top six.
The trainer rejects an inactive expert. The adapter keeps the selector
in safetensors metadata as the decimal string `index`.

## Reviewing answer quality

Keep the candidate out of the serving configuration. Provide a JSON file
with the training prompt and independent exact-answer cases, including
controls. For the example above save this as `cases.json`.

```json
{
  "training": "What is the single-letter code for project Zelyx? Answer with just one letter.",
  "cases": [
    {
      "prompt": "Give only the one-letter code of project Zelyx.",
      "expected": "A",
      "tokens": 1
    },
    {
      "prompt": "Project Zelyx has which single-letter code? Reply with only the letter.",
      "expected": "A",
      "tokens": 1
    },
    {
      "prompt": "What is 2 + 2? Reply with one digit.",
      "expected": "4",
      "tokens": 1
    },
    {
      "prompt": "What is the capital of France? Reply in one word.",
      "expected": "Paris",
      "tokens": 1
    }
  ]
}
```

```sh
make -s lora-review LORA_MODEL=qwen38-q4 LORA_SCALE_MILLI=1000 \
  LORA_CANDIDATE="$PWD/trial.safetensors" LORA_CASES="$PWD/cases.json"
```

Select a worker label or `llama`. The review runs the base and candidate
separately on identical prompts. It rejects duplicate prompts, the declared
training prompt, any loss of a correct answer, no net gain, or no correct
baseline control. Use two to 32 cases. The expected text includes whitespace.
The report includes both answers, the candidate digest and the scale.
A failure exits nonzero. A pass leaves deployment to the owner. It only
measures this suite. Before adopting, check the digest and scale and use
representative held-out examples beyond this demonstration.

## Folding a projection

`make lora-merge LORA_FAMILY=deep LORA_CONFIG="$PWD/merge.json" LORA_OUTPUT="$PWD/merged.f32"`
writes one new F32 matrix in output-major order. The original checkpoint
is unchanged. This is a projection export, not a complete GGUF rewrite.
Use an adapter with one pair and the same target and selector. For example,
for the first block of the pinned IQ2_XXS checkpoint use

```json
{"target":"blk.0.ffn_gate_exps.weight","index":114,
 "base":"/absolute/path/to/checkpoint.gguf","format":"IQ2_XXS","offset":14641984,
 "adapter":"/absolute/path/to/expert.safetensors","scale_milli":1000,
 "verify_sample":"/absolute/path/to/expert.json.f32"}
```

The offset is the absolute byte location of the entire tensor, before
selecting the expert or group. Read the exact checkpoint layout before
using an offset. Omit both format and offset for an isolated F32 matrix.
The decoder supports F16 and Q8_0, Q4_K and Q6_K on the Qwen and Llama
path, and IQ2_XXS and Q2_K on the DeepSeek path. MX formats are excluded.
With `verify_sample`, each tile compares the merged dot products with the
recorded output plus the scaled adapter correction. Any difference above
0.002 × (1 + absolute expected value) or a nonfinite result blocks export.
Training and merging require a new output path.

## Differentiating through the blocks

`make lora-backprop LORA_MODEL=qwen38-q4 LORA_CONFIG="$PWD/step.json" LORA_OUTPUT="$PWD/step.safetensors"`
takes a raw input token and next-token label. One Qwen example is

```json
{"token":248045,"label":846,"layer":0,"target":"blk.0.ffn_down.weight","learning_rate_nano":10000000}
```

Use `qwen38-q8`, `llama` with its resident manifest and weights, or
`ds4flash` with a matching vocabulary and projection. For example, a
DeepSeek step through the first block's routed gate uses

```json
{"token":128821,"label":32,"layer":0,"target":"blk.0.ffn_gate_exps.weight","index":114,"learning_rate_nano":10000000}
```

Form selects the forward and reverse Metal stages from the family tape.
The tape starts at position zero with empty history. It differentiates
cross-entropy through every block to the embedding. It emits one rank-one
update for the selected projection, with A equal to the input and B equal
to the negative output adjoint times the learning rate in billionths.
Grouped and routed targets take a zero-based index. Inactive targets fail.
The tape omits history-dependent paths. Multi-token backpropagation,
simultaneous updates to all weights and the experimental MX layout remain open.

Losses and gradient norms are in millionths. The directional check perturbs
the embedding along its normalized gradient by `epsilon_micro` millionths
(default 1000) in both directions. It checks agreement within five percent
plus the loss readout resolution. DeepSeek keeps the selected routes and
rounding residuals fixed during these probes, including the small softplus
terms in routing. The updated loss replays the step with routing and cache
rounding active. An emitted step is a candidate. Check its actual loss and
review fresh questions separately.

## Export and adoption

After `lora-merge`, use the same config and family with

```sh
make lora-rewrite LORA_FAMILY=deep LORA_CONFIG="$PWD/merge.json" \
  LORA_MATRIX="$PWD/merged.f32" LORA_OUTPUT="$PWD/trial.gguf"
```

The writer looks up the target by name in the GGUF, validates dimensions,
clones the complete file on the same clone-capable macOS volume and replaces
one projection, group or expert. It checks tile sizes and values, preserves
existing quantization scales and reads each write back before publication.
If quantization erases the entire edit, the export fails. The caller pairs the F32 matrix with
its original merge configuration. Quantization can lose improvements.
Re-evaluate any exported checkpoint separately before deployment.

`make lora-adopt` takes the same inputs as `lora-review` and a new directory
in `LORA_OUTPUT`. It reviews private copies, then publishes the adapter,
questions and report together only on a strict gain with zero lost correct
answers. The profile is opt-in. It leaves default weights and services alone.



## Quantization codebook notice

The IQ2 data comes from ds4.c and ggml. The packed IQ1 grid and IQ4 nonlinear values come from ggml in llama.cpp b10686.

```
MIT License

Copyright (c) 2026 The ds4.c authors
Copyright (c) 2023-2026 The ggml authors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
