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
