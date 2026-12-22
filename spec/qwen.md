# Resident Qwen on the seed's Metal backend

See [DeepSeek and resident LoRA](deepseek.md) for adapter loading and the shared worker.

On Apple Silicon with the macOS Metal compiler installed, start Q4 in the foreground.

```sh
make qwen-serve
```

After the ready message, use a second terminal in the same checkout.

```sh
make -s qwen-status
printf '%s\n' '{"prompt":"What is 12 plus 15? Return the number only.","max_tokens":12,"wait_ms":60000}' | make -s qwen-ask
make qwen-stop
```

To load both checkpoints, wait for the previous server to exit and run

```sh
QWEN_CONFIG='{"go":1,"models":["qwen38-q4","qwen38-q8"]}' make qwen-serve
```

The first listed model is the default. Set `"model":"qwen38-q8"` in a request
to choose Q8. A worker keeps its model on the device and handles one request at
a time. Each request starts a fresh history. Simultaneous clients have separate
reply files. A stop message follows requests already in that worker's queue.

## Files and execution

`QWEN_MODELS` defaults to `$HOME/models/qwen38-27b`. The only model inputs are
`Qwen3.8-27B-Q4_K_M.gguf` and `Qwen3.8-27B-Q8_0.gguf`. Each tensor layout
is specific to one file. The launcher checks SHA-256 on first use and caches the
result by filesystem identity, size and timestamps. Keep the files immutable
while serving. To check again, remove the corresponding cache pin with the server stopped.

`make qwen-build` runs `ck` on `qwen/metal.ck` and compiles the resulting
Metal source with Xcode. The worker is `./ck text qwen/server.ck`. It opens
the seed's Metal backend, mounts GGUF regions with `metal.shared-weights` and
replays a resident batch with `metal.advance`. The seed reads the vocabulary
from GGUF and uses the Qwen single-digit split. No sidecars, network service,
kernel runtime or separate inference engine are used.

The two layout files contain the resource rows of the same four templates
in `qwen/templates.ck`. Each block names its template, first buffer slot and
allocations. A stage gives the shader, group count, thread count and buffer slots.
A negative slot counts from the block's first allocation, starting at −1.
An empty shader name selects the projection attached to the weight row.
Embedding, recurrent attention, full attention and the output head share this
format. The recurrent blocks update convolution history and delta state. Full
attention updates the key and value buffers. Position zero starts a new sequence.
Each prefill pass handles up to eight positions together. Only the last position
needs the vocabulary projection. Generation advances one position per pass.

## Local protocol and limits

Use absolute paths for `QWEN_CACHE`, `QWEN_MODELS` and `QWEN_DIR`.
The default cache is `$HOME/Library/Caches/coherence-seed/qwen`.
The launcher takes one lock per cache. Separate accounts and caches are independent.
The queue is local to the account, under `$QWEN_CACHE/spool` by default.
Clients put request IDs on a per-model FIFO. There is no network listener.

Send one JSON object with a nonempty text `prompt`. Chat mode uses the Qwen
user and assistant delimiters and an empty thinking block. Set `chat` to 0 for raw
completion. `max_tokens` defaults to 64 and must be positive. The prompt including
chat framing and the requested generation budget must fit 512 positions.
A `stop` array can supply nonempty stop strings. A positive `wait_ms` limits
client polling approximately. Expiry leaves the request and eventual reply in the
spool. It does not cancel inference. The default is to wait while the worker lives.

Decoding is greedy. Nonzero temperature, grammar and envelope requests are
refused. This worker has no cross-request prefix cache, speculative decoding,
priority scheduling or continuous batching of separate callers.
The client prints the reply and exits unsuccessfully on refusal, service failure
or invalid input. Its success cases are `stop`, `stop-string` and `length`.

## Automatic local routing

Run `make -s local-route` to inspect a decision without loading model
weights. Use `make -s local-ask` to execute it. Both take one JSON request.
A named model pins the request. An omitted model or `"model":"auto"`
lets Form choose. Direct `qwen-ask` clients keep their server default.

```sh
printf '%s\n' '{"prompt":"Write a Rust function to parse an integer.","max_tokens":96}' | make -s local-route
printf '%s\n' '{"prompt":"Return only the capital of Japan.","task":"knowledge","expected":"Tokyo"}' | make -s local-ask
```

Form classifies short English prompts by keywords and recognizes the
request shape of learning, message and lens calls. Use `task` to supply
`code`, `knowledge`, `math`, `summary`, `reasoning` or `chat` directly.
The router checks for a live worker or installed checkpoint files.
Worker startup still checks layout and file identity. A long raw prompt
or large output budget favors DeepSeek. The final context check belongs
to the model tokenizer. The size heuristic cannot guarantee a fit.

The native Form router checks required features against
`model/features.ck`. Each candidate lists its features, missing requirements,
placement, grades and relevant exam results. A pin still requires a compatible
worker. The long-context rule is a conservative routing heuristic.

### Calibrate locally

For a plain prompt beginning with `Calculate` or `Compute`, Form can
answer a complete integer expression directly. It supports nonnegative
decimal operands, addition, subtraction, multiplication and exact division
with ordinary precedence. It bounds every intermediate magnitude at
one billion. A pin, a different task, unsupported syntax or a request
for explanation leaves the request with the model router. A computed
answer has source `computed` and never contributes a model grade.

Run one worker at a time under the memory guard. Choose a label from
`make -s local-route`. Keep the log if the guard interrupts a run.

```sh
make -s local-exam LOCAL_MODEL=qwen38-q4 > answers.json 2> progress.log
make -s local-score < answers.json
make -s local-fit < answers.json
```

To resume, pass `LOCAL_RESUME=progress.log` to the exam and redirect stderr
to a **different** file. For another interruption, concatenate the successive
logs in order. The worker checks the saved prefix before continuing.
Use trusted local logs only. Form verifies the checkpoint label, questions,
references, split, status and timing. The records are self-reported.
Fitting replaces that label's profile under the same lock as `local-rate`
and preserves individual task grades. Recalibrate after changing weights.

The questions in `model/questions.ck` measure short code answers, arithmetic,
recall, reasoning and following instructions (chat). Each worker gets the
prompt alone with greedy chat decoding and a twelve-token limit. The grader
compares case-sensitive text after trimming outer whitespace and accepts
trailing decimal zeros in math. Time covers prediction with the worker loaded.
These probes cannot establish long-form quality or independent engineering
ability. With `local-fit`, only the train split informs selection. Test results
remain visible for independent comparison. After evaluating those choices,
`make -s local-refit < answers.json` pools both splits for deployment.
Run it for each model being compared. The receipt shows `combined` when
this is active. Use fresh questions to assess the resulting choices.

For ordinary chat prompts up to 512 bytes and outputs up to 64 tokens,
Form compares calibrated task accuracy using `(hits + 1) / (n + 2)`,
with one half for an unmeasured model. Ties favor residency, live scores
and then faster calibration. Outside this scope the exam has no weight.
Three live grades for a task, size and placement take priority over calibration.
A model below 80 percent after three grades leaves automatic selection for
that group. A pin allows a recheck. Among established candidates Form
prefers resident workers, then correct answers per thousand seconds scaled
by `trials / (trials + 2)`. The final tie favors Qwen Q8 for general requests
and DeepSeek V4.1 for reasoning. With multiple warm choices and no evidence
for a short unclassified chat, resident Qwen Q8 can choose an eligible warm
worker with one digit. The receipt records the choice and exclusions.

For a learning query without teaching inputs, Form tries verified plans
from eligible local models before prediction. A pin restricts replay too.
Byte BPE starts with at most one token per input byte and merges units.
An answer within that byte bound needs no vocabulary read. Longer answers
still use the model tokenizer. Set `LOCAL_REPLAY_ONLY=1` to prohibit
generation or `LOCAL_COLD=0` to consider only running workers.
Cold starts use the memory guard. Llama Q4 requires its matching
`RESIDENT_GGUF` and `RESIDENT_MANIFEST`. The defaults use the local
vital-ground checkpoint and single-BOS device-mask manifest.

A supplied `expected` string stays outside the worker request. Form grades
the returned text by exact match and records the result with elapsed
milliseconds, including any router vote and worker startup. Recipe hits
are separate from model grades. Without a reference, use an independent
assessment to record an observation.

```sh
printf '%s\n' '{"request":{"prompt":"Return only the capital of Japan.","task":"knowledge"},"model":"qwen38-q8","placement":"warm","elapsed_ms":980,"correct":1}' | make -s local-rate
```

The example illustrates the input format. Use actual measurements.
The local file `LOCAL_ROUTER_DIR/stats.json` stores aggregate counts and
time by task, route, prompt and output size buckets, model and placement.
After 64 samples the next observation halves earlier totals. Use a fresh
directory when changing checkpoints, adapters or evaluation criteria.
An ungraded response does not change this history.

## Memory guard

Form reads host VM statistics, swap and the macOS pressure level in
`model/memory.ck`. The free count already includes speculative pages.
`model/limits.ck` stops inference below 36 GiB of free plus inactive
memory, above 38 GiB wired, above 16 GiB compressed, above 160 MiB
of swap in use, or outside normal pressure. These are system-wide
limits. Cached file pages can make unused memory alone look low.

Before starting a worker, the launcher asks `model/watch.ck` to check
current pressure. It then runs the same monitor alongside the worker.
It checks twice a second, including while Metal blocks. If the
watcher faults, the launcher reports the failure and terminates
the worker. Sampling can overshoot a limit between readings.
A stop reports headroom, wired, compressor and swap in bytes,
then the pressure level. Keep completed results and restart only
when memory has recovered.

## Learning with local models

The Qwen Q4 and Q8 workers accept the same `route:"learn"` requests
as [DeepSeek](deepseek.md#learning-and-composing-recipes). Use
`make -s qwen-ask` while the chosen worker runs. For the Llama Q4
Metal manifest, set `RESIDENT_GGUF` and `RESIDENT_MANIFEST` as in
[resident inference](resident-inference.md) and pipe a request to
`make -s llama-learn`. Send the entire course in one request because
that command releases the model on exit. The model selector is
`llama-q4` for this command.

Form stores decisions separately for each worker label under
`MODEL_LESSONS_DIR`, which defaults to the Qwen cache. Use a fresh
directory when switching checkpoints or adapters. Qwen and Llama
use ordinary one-token generation for suggestions. When the proposed
token cannot start a matching recipe, Form reports the repair and
searches the registered operations. A reference-free demonstration
that fails its checks provides no verified plan.

Use `make -s model-replay LOCAL_REPLAY_MODEL=qwen38-q4` with a new
`learn` request to run a verified recipe after the worker exits.
Select `llama-q4` with its `RESIDENT_GGUF`, `qwen38-q8` with
`QWEN_MODELS`, or `ds41flash` with `DS41_STATE` for other learning files.
Replay loads tokenizer metadata to check the output limit. It reports
missing plans or facts without launching a model. Use the same question
pattern, number of fact maps and output limit as in the original course.

The Q8 benchmark allows 1.25 GiB for the Form runtime. Metal weights
and system allocations are separate. This setting does not cap total
memory use. The native check reads macOS pressure during decoding.

With the worker stopped, run these benchmarks separately. Each starts
with a temporary learning file. The first example never includes an answer.
See the [teaching protocol](deepseek.md#learning-and-composing-recipes)
for the distinction between generated and instruction-derived targets.
A failed verification stays visible and ends that course. Inspect
each result's `exact`, `source`, `origin` and `next` fields.
Each completed family writes a JSON receipt to standard error before
the next family starts. Save that stream to retain completed comparisons
if memory pressure stops the worker. Standard output carries the full
array on completion.

```sh
make -s llama-learning-bench
make -s qwen-learning-bench QWEN_LEARN_MODEL=qwen38-q4
make -s qwen-learning-bench QWEN_LEARN_MODEL=qwen38-q8
```

## Reproduce a comparison

With the server ready, submit identical greedy requests to the two implementations.
Save the reference server's single JSON reply as `reference.json` and run

```sh
make -s qwen-ask <request.json >actual.json
./ck text qwen/compare.ck 3<reference.json <actual.json
```

The comparison checks model, finish reason, prompt and generation lengths and
answer text. It returns the actual receipt. Compare successful requests with
matching caps and no reused prefixes. The seed's `prefill_ms` includes the first
prediction. `decode_ms` covers subsequent passes, including the end marker if
reached. `wall_ms` covers both and excludes tokenization, queueing and client
startup. Measure the client separately for end-to-end latency.

## Offline compiler work on Apple silicon

`make -s local-work-check` compiles signed and unsigned quotient expressions
and compares native answers and dynamic fault outcomes with the walker. It
also checks signed divide instructions so a correct delegated answer cannot
pass for native lowering. This comparison needs no model weights.

`make -s local-work` runs one bounded repair under a macOS network denial.
It expects a trusted tree with the open tail-only quotient item in
`compiler-coverage` and the matching AArch64 emitter. To reproduce it after
the change, point `LOCAL_WORK_TREE` at a trusted pre-fix checkout containing
`floor/records.ck` and `form/base.aarch64.ck`. The compiler input executes
locally. The network restriction does not isolate the filesystem.

Form routes planning and review as reasoning, diagnosis and editing as code.
The plan chooses the probe order. The editor proposes a disjunction of
conjunctions over tail position, numerator shape and divisor ranges. Form
checks the scope and allowed conditions, builds the guard as nodes and
compiles the candidate in a separate process. A rejected edit gets one
retry. Review and native comparisons must both pass. The printed directory
retains requests, routing scores, replies, timing logs, failed attempts and
the candidate. Inspect the candidate through the lens before adoption.
The job leaves the checkout untouched.

Set `LOCAL_WORK_RESUME` to a trusted receipts directory to reuse a completed
reply when the request bytes match. A `.reused` file points to its source.
The job recompiles both inputs and repeats the comparison. The cold load
reserve and live memory guard still apply to new requests.

Use `LOCAL_WORK_REVIEW=compact` to request the smaller Llama reviewer
when memory is constrained. With `LOCAL_WORK_REPLAY=1`, all requests must
match saved replies. No model is loaded. Both compilations run again and
must reproduce every reported field except elapsed time. The original
timings remain in the prompts and the new timings go into the fresh reports.

### Choosing a compiler repair

Run `make -s local-work-next` on Apple silicon with local Qwen Q4 and
Llama Q4 installed. This target denies network access and starts a fresh
job. It reads open compiler parts, offers the supported quotient patterns
to Qwen and asks for a gap, operation, numerator shape, constants and
input. Form validates the test, builds a recipe and checks that it
reproduces a missing instruction. The walker supplies the expected answer.

Qwen receives the baseline measurements and proposes an additional
condition for the quotient branch in `base.node`. The condition describes
an opcode or family, a numerator pattern and a divisor class. Form accepts
only combinations proven safe for that gap. An invalid test or rejected
edit gets one revision. Model text never becomes a shell command.

The worker compiles the candidate, checks the proposed test and a fresh
case against the walker, and runs the existing division and fault checks.
A family rule also has to work for the sibling operation. Llama reviews
the measured result. The job keeps the candidate and all decisions in its
printed directory. A verified result is ready for inspection. The worker
does not install it or close the tracker item. Missing operations outside
this editing vocabulary stay in the tracker.

The picker and editor try Qwen for up to 24 seconds of preflight, then try
Llama if its own memory check passes. Each revision tries Qwen again.
The compact model selects a numbered test. Form checks its proposed guards
individually, saves each decision and requires exactly one eligible guard from the
choices. Its clarification uses a single Y or N. The job waits for a
stable memory reserve before each call. A memory stop ends the run and
keeps the receipts.

The control keeps the operation fixed and changes one operand. The editor
must identify the differing field before its guard is built. A review
without a clear verdict triggers one clarification. Rejection stops
the run. For a receipt-only run, set `LOCAL_WORK_REPLAY=1` and point
`LOCAL_WORK_RESUME` at the saved directory. This requires byte-identical
requests and repeats the native compilations.

With replay disabled, `LOCAL_WORK_RESUME` reuses exact completed requests
and runs the rest locally. `LOCAL_WORK_COMPACT=1` selects Llama for editing
and clarification as well. This saves wired memory but can produce invalid
edits. The guard and reference comparisons are the same in both modes.
A Qwen Q4 launch requires 12 quiet samples with more than 80 GiB of free
plus inactive memory and at most 5.5 GiB wired. These are launch estimates.
The runtime memory guard continues to check system pressure during inference.

### Publishing a checked repair

On Apple silicon, `make -s local-work-next LOCAL_WORK_APPLY=1` uses the
same picker as a proposal. The worker records each open compiler part
in `inventory.tsv` and labels parts without an edit capability unavailable.
Qwen selects from the available entries. Publication requires a family
rule. Form checks the cross product of its operations and operand shapes
against the walker and requires the expected machine instruction in each
case. It removes the covered item or keeps the remaining scope in the
tracker. The broader group stays open.

The worker stages the compiler and tracker in a private copy of the tracked
working files, regenerates the seed and runs `local-work-check`,
`check-full COLD=1` and `kg`. Cold mode runs every full target without
reusing verdicts. It uses the normal timing calibration and budget. The
engine and host fixtures run independently under one native check.
Inference denies network access. The checks permit local fixtures and
deny external IP connections. The worker verifies source hashes before
replacing the compiler, seed and tracker. A failed check leaves them
unchanged. Publication neither commits nor pushes.

For replay after installation, point `LOCAL_WORK_TREE` at the saved
`prior` directory and `LOCAL_WORK_RESUME` at the receipts, and set
`LOCAL_WORK_REPLAY=1`. Historical loop and quotient proposals use
`LOCAL_WORK_SCOPE=apply` and `LOCAL_WORK_SCOPE=proposal` respectively.
Replay cannot publish.
