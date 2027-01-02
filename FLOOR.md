# Floor

Form stores programs and data as numeric nodes. The bootstrap runs them, and the same nodes can be read through the lens, walked, compiled or inspected while a process is running. The repository's ground programs compare those paths. [North star](NORTH_STAR.md) · [Ground expectations](ground/expect.ck)

## What runs

| Area | Present capability | Where to check |
| --- | --- | --- |
| Encoding and identity | A stored node is a blueprint with ordered children or a leaf of bytes. Its canonical encoding gives it a content ID. A process uses handles to reach nodes in memory. | [Encoding and vectors](spec/node-encoding.md) · [Store and handle visibility](spec/framebuffer.md) |
| Execution | The walker evaluates recipes, closes over bindings, backtracks to an open choice and resumes continuations. The compiler can install machine code for supported recipes. A declined operation retains its evaluator path. | [Core operations](spec/core-operations.md) · [Compiled evaluation](ground/compiled-eval.ck) |
| Components and languages | NUMS resolves named packages, applies inferred kinds and writes supported packages through language-specific views. Blueprints and recipes expose their structure to reflection and queries, and so does a row of a region, kept or running, asked by its name or its process id. A resident worker on the numeric port is asked the same way while its turns run and while it waits for the next one, and an ask that a run never takes is taken back and answered as not taken. A loaded package and run code agree on signed 64-bit wrapping, shifts and floor division. Both CPU compilers compare their answers with frames. The independent operator comparison runs the same integer boundaries in Python, TypeScript, Go, Rust, Java and C# and reads the BML back into nodes. Python and C# have operator runtimes only. | [NUMS](spec/nums.md) · [Kinds](spec/kinds.md) · [Reflection](spec/reflect.md) · [Objects](spec/objects.md) |
| Source and queries | The lens reads words into nodes and prints stored records. Queries can inspect stored files and the contents of a named execution region. The claim graph records design decisions and open work. | [Lens](spec/lens.md) · [Queries](spec/query.md) · `make -s kg DO=brief` |
| Images and the shared region | An image can preserve a start across processes. Members of a named substrate use lanes and a shared content index. A member gives back what it has not settled, so a long walked loop runs in a bounded substrate. A handle keeps what the run holds and not what was made before it, so a loop that takes numbers runs in bounded room too: alone, and in a member past an eighth of the allowance. The region exposes the owning lane, settled marks, choices and process state. A second process, the observer `tools/fb.ck` in Form, lists the processes and shows, costs, records and replays a region. | [Framebuffer](spec/framebuffer.md) · `make check-image` · `make ground-isolated` · `make check-replay` · `make -s fb DO='show NAME'` |
| Host calls and resource choice | Form calls typed host functions. On macOS, synchronous and asynchronous waiters share the event-driven CPU/GPU admission path. It handles preference, an absolute deadline, cancellation and ordering among waiting requests. | [Host operations and waits](spec/core-operations.md) · [Event comparisons](ground/wait-events.ck) |
| Knowledge and participation | Form can follow references from a permitted root, preserve the evidence for a claim, replay a scoped invitation and recover a key. Retrieval and delivery depend on the caller's scope. | [Witness and teaching](spec/witness-and-teaching.md) · [Semantic discovery](spec/semantic-discovery.md) · [Delivery](spec/cell-mesh.md) · [Recovery](spec/key-recovery.md) |
| Learning and inference | A local learner fits parameters that a separate process can load. A resident Metal worker generates greedy completions in reusable lanes and mean-pools token states for the provisioned 3B model. A tool result changes the next prediction in the replay. | [Local learning](spec/local-learning.md) · [Adapter evaluation](spec/rank-adapter.md) · [Resident inference](spec/resident-inference.md) |
| Translation and voice | Translation has reference and delivery flows. Voice programs exercise utterance and pause boundaries. A sound file becomes text with word times on this Mac's GPU, and a text or a sound is told in another language there. Tone judgments are checked against the declared corpus. | [Translation](spec/translation.md) · [Voice](spec/voice.md) · [Hearing](spec/hearing.md) · [Interpreting](spec/interpreting.md) · [Tone](spec/tone.md) |
| Service | Form answers HTTP and HTTPS requests with component packages. Several processes answer Coherence Network's graph routes from PostgreSQL. The Form playground is served as a page and as JSON, and runs an expression on its evaluator and on the NUMS engine side by side. | [Coherence Network's API](spec/network.md) · `ground/network-form.ck` |
| SQLite files | Form reads and writes the files of SQLite with component packages: pages, trees, records, schema, locks and the rollback journal. Files go back and forth with sqlite3. A write-ahead log is read. | [SQLite files](spec/sqlite.md) · `ground/sqlite.ck` |
| Field events | A resource tells the field what it did, what topic and what it spent; a cell tells it what it wants to hear and is answered the events it welcomes. The field is one published region that any process reads in place. | [The field](spec/field.md) · `ground/cells.ck` |

## The bootstrap's size

The C bootstrap supplies the cold start, the evaluator and host facilities used by Form. Run `make` for its current line count. The generated layout and machine-code leaves can be regenerated from the nodes with `make header`. The compiler, store operations and native emitters have different coverage on different targets. [Native comparisons](Makefile) · [Runtime operations](spec/core-operations.md)

## Memory and measurement

The runtime asks the host how much memory it can give: without `CK_MEMORY_BYTES` a process takes its share of the machine's memory, divided among the processors plus one, not the free pages of the moment it starts, and each megabyte of growth asks again, also under a named allowance (`make check-live` holds a start made while a neighbour holds free pages to the allowance one at rest gets). Past 64 MiB a process claims what it touched in the machine's account (`share/account.ck`, bytes), and a growth waits, up to ten seconds, while the living claims would pass the machine's memory or the host says its memory is critical; the lane's `waited` says for how long as it waits, and `make check-live` holds a run that waits beside a neighbour holding all of the account but 32 MiB and answers once it is given back. A growth still refused after that faults `full`, which a program listening for events takes as an `ev.full` row, and its region says how many growths it stopped (`make fb`, the lane's `starved`, whatever area it was; the lane's `refused` counts a shared area's refusals of any cause, so a host's stop there is in both). The GPU takes no memory apart from the region: it reads and writes the region's rooms, and reads its leaves where they lie, each starting at a 4-byte boundary, through shared buffers made without a copy (`metal.view-of`, each made again when the region is mapped again, as publishing it by its process id does, and the ones made before given back), and binds a weight file through one mapping of the whole file kept across turns, so a turn leaves the device's allocated bytes where it found them, under load as alone: `ground/matvec-pair.ck` reads them after every turn, before and after publishing its own region. A resident turn's frame input that fills a scratch allocation no kernel of its batch writes is bound where its leaf lies, the station's recorded calls pointed at it, so nothing is copied for it before the turn dispatches; `(held metal.inputs-bound)` shows each with its binding's address and `(held metal.input-copied)` each view the turns since mount still copied into, with its bytes summed, and a batch whose kernel would write a bound input faults before it is encoded. Where the library cannot say a binding is only read, because it is declared `device const void *` and Metal reports every untyped pointer as read and written, a row of `metal.declared-accesses` says so from the kernel's source (the KV slot indices kernel_set_rows reads). An input that a later stage writes, declared to write without reading, is bound for the stages before that writer and left in its own place after it, so the argmax still writes the token where the next turn without an input reads it; a reader call that the writer shares in the recorded bundle is given its own before it is pointed at the leaf, and `(held metal.inputs-led)` shows each such place with its binding. A resident text turn copies nothing (`ground/matvec-pair.ck`), and neither do metal-chain's two operands, given as each submission's inputs and read by a CPU stage at their leaves (`ground/metal-chain-check.ck`), nor a stream decoder (`ground/metal-orders.ck`): its token slots are given whole for every lane on a turn where a stream feeds one in, and its attention mask is made on the device by a stage the decoder runs before attention (`causal_mask_f16`, in `nums/matvec-source.ck`), from the positions bound where their leaf lies, so the worker's ledger is empty after turns with lanes at different positions, the device mask is the CPU's (`metal.kv-causal-mask`) cell for cell, and a planted partial input is named in the ledger by its view and length. The resident text turn makes its mask with the same stage, first in its batch, and its frames give no mask (`make resident-manifest` links the kernel into the manifest's library; `make resident-states` holds the device mask to the CPU's cell by cell on turns whose lanes stand at different positions, and asks the worker through its region, while its turns run, which inputs it holds bound: the mask is not one). So a GPU turn grows the process through this same account, and the pressure level is not asked again for it. No kept check makes a host report less, so these cases are seen only through a build that interposes `sysctlbyname` and `host_statistics64`. A caller can set `CK_MEMORY_BYTES` for a process or `CK_SHARE_BYTES` when creating a substrate. The 64 MiB case in `make check-native` exercises reclamation with a constrained caller. The store test checks its answers, retained values and node growth. The framebuffer shows what the process actually used. The machine stack is charged whole and is sized by the allowance, so under a small allowance most of it goes to the tables; compiled recursion deeper than that stack is handed to the walker. [Memory accounting](spec/framebuffer.md) · [Store comparison](ground/store-bounded.ck) · [The GPU in the region](spec/nums.md)

An id names a node while something holds that node, and asking for the id holds nothing: a run that asks a new id at every round runs in the room of what it holds, walked and compiled, and a read through the id of a node given back answers nothing (`unknown`, `spec/node-encoding.md` section 3; `ground/store-bounded.ck`, `ground/compiles-a-recipe.ck`). A cell held under each new key keeps each key, since a cell is the program's own hold; the `ids` and `nodes` areas of `make -s fb DO='show NAME'` show what a run keeps.

Processes share the machine's lanes, memory and GPU turns through one account. A claim says whether it is admitted or still asking; an asking claim is decided without waiting for a peer, by refusing by compare-and-swap whichever later asker no longer fits, so the last place goes to exactly one however late a peer is scheduled. A claim names its resource from the moment it is published and says in its amount that it is still asking, so a process built before this reads it as held and hands out nothing beside it. A later claim of a smaller amount is placed where first fit in slot order places it. Every scan reads to a mark that only rises. Opening a Metal device and making a compute pipeline are each waited for under a bound of their own (`metal.opening`, else the wait limit): the first ask runs where it can be given up on, the answer is taken after it has come, and past the bound the map declines. [Admission](share/account.ck) · [Every order of the steps](ground/account-claims.ck) · [Bounded opening](ground/metal-holds.ck)

On Darwin, Form queries CPU and process counters, disk I/O, Metal device allocations and completed command-buffer timestamps through the existing host ABI. The caller chooses when to sample. Process measurements identify the PID and its start time. The duration of a GPU command and caller-visible wall time measure different intervals. [Measurement API](spec/core-operations.md#measuring-the-darwin-host-from-form)

A running program can be offered a new implementation of one of its entries, by an ask from outside or from
inside the run: load `form/ab.ck` and call `(ab.offer (quote e) recipe n)`; e may be a recipe value, tried
where it is called as a value (`(call (self))` among them) through a binding of the value itself; a call through a name bound to it is not tried. Each later call of e runs
the candidate with its own name bound to itself, its notes held and taken back, and then the implementation in place,
on the same arguments, both where the caller stands; the implementation's own calls of e run as itself, not as
further trials. Every answer the implementation in place gives is compared with the candidate’s answer at that place,
up to 256, and the caller sees only the implementation's answers until a verdict: a call that opened no choice
commits its own trial, and one that may answer again holds the trial open until its caller asks no more. Both sides
must give the same number of answers, and at each answer the cells the candidate had noted by then must hold
what the implementation has noted, counted from the end of the trial's own work for the answer before. Private trial keys have their own blueprint.
The sampler follows the entry’s binding chain and checks live outside bindings. The cell `"ab"` holds
a row for each entry with both implementations, calls compared, the first call that answered otherwise
with its arguments and why (the answer at its place, how many each gave, the cell, or the steps or clock that
decided), and each side's steps and clock nanoseconds to its first answer. Each side counts steps in
its binding and transitively named callees once per binding, summed over calls where both sides walked.
Darwin uses the raw monotonic clock. A candidate that differs is dropped at that call. After n calls
that answered the same, it is bound in place of the one before when it walked fewer steps; where the steps are
equal it is kept only when it was the faster of the two in at least three of every four calls, each timed
beside the other, and dropped otherwise. Each verdict is a `field.event` of topic `ab.verdict` that gives the row; in a
member of a named substrate it rings the lane of every interest of a `field.lane` cell that welcomes it.
`make ask Q='region("/ck.name") saved("ab")'` reads the rows while the run goes. `fb.cell-whole` looks up
the key in the content index and checks the key and value against their lanes' settled counts. It retries
once if a collection has moved the nodes. A value still settling or a collection in progress gives no answer.
`ground/ab-trial.ck` holds its outcomes in one run: among them a candidate that differs only through its
own recursion, generators kept for fewer steps, refused at the answer that differed after a choice, for their
cost or for one answer more, a recursive recipe value kept with its recursion run as the incumbent, and a cell
that heard each verdict once; `make check-live` offers three from a second process to a running program that is
a member of a substrate, and a watcher in another lane sleeps until each verdict rings it. What is open is the group `ab` of `floor/records.ck`.
An ask sent through `region/lend.ck` is lent what it loads: the run takes back every binding and note the ask
made when it ends, and writes back the counts of each of its own bindings the ask walked through, in Form. So an ask can load `region/all.ck` and the lens, some thousand bindings, into a run that has neither and
read its own recipes in words without changing them; `make check-live` does so twice and finds the run's own
counts, notes, outside bindings and what it prints as before (`spec/framebuffer.md`).

### Starts and compiled units

`region/rest.ck` checks a start against the files it read. A checkout records its witness
in a `.seen` file. When a checkout changes, `region/save.ck` protects an image that
another checkout still uses. The reader verifies the source witness and the content stamp of each open image before entry.
A start that finds an image or its base not intact says so on stderr, naming the image, and goes without it, so a
member of a shared start that walks without its code fails `ground-isolated`, `ground-files` and `ice-starts` by name.
`ice-starts` covers a change of maker and a return to an earlier checkout.

The cold walker, restore and digest leaves come from `ice/start.ck` on arm64 and
`ice/start-x86.ck` on x86_64. Keys include the target and sources. The loader checks
content IDs and compiles on a miss. Where both targets run on Darwin, `make header`
regenerates both archives. `check-native` compares the cold answers with a fresh
compile and tests recovery from a damaged leaf on the host's processor and, on a
Mac, at the same time on the other one, which Rosetta translates. The two digest
messages of 0 to 320 bytes alike in the same walked steps.

A run also asks the chooser while it runs. Once the start is over, every 4,096 steps the walker evaluates
what the cell `walked.during` holds (`form/walked.ck`). Printing the answer and trimming the cache
run outside that callback's scope. The active callback frame prevents a nested
invocation until it returns or unwinds. The callback runs inside an outcome and under whatever choices are
open. Form decides when to compile. The look is a binding (`walked.look`) and sees what its file bound; the choice runs in the
program's view, where the compiler it loads finds its own names, and is left out where the program has bound a word of the
operations again. Its first look records each binding's steps in one list. It asks first
once the program has walked what `walked.during-at` is worth (by default what compiling the compiler is
taken to cost), then each time it has walked as much again, and not while the program's own compile is
open. Compiling leaves pages charged to the region. The chooser requires its charged areas to
be below `walked.during-working-set` and room for that much again within the allowance. It reads
the live binding table at each look. A package installed since the first look contributes all
its steps. When a recipe's walking since that look has cost `walked.during-at`,
the recipes that pay get their code in that run, and their code stands past every fail. The ask puts back
the steps its compile charged to bindings, and its last answer is the cell `walked.during-last`. A recipe
that began without code hands on its walked steps even if the run later gave it code. Before claiming a
rebuild the chooser checks that the start can be saved. It uses only verified leaves while choosing,
so attaching new code does not itself prevent saving the start.
A look with nothing to do makes no node: its answer is held in the cell `walked.nothing-to-do` from the start on.
What a look makes stays in the process: its nodes, their children, the area's peak and the code it gives. So a
program that counts what its own steps make holds the ask while it counts, with the cell `walked.during-busy`
set to yes and put back after; `ground/region-describes-itself.ck` and `ground/compiles-a-recipe.ck` do. Beside
an ask that makes an 11-child node every 4,096 steps, main's region ground counts 13 children where its join
made 1, and the held one answers its expectation.
The collector gives back between two reads too, and in a substrate it runs when the members' charge says
(`next_collection` reads what the substrate has charged), so a count that spans steps which make and drop nodes
moves with the neighbours. The region ground reads the children right after each make, before the outcome that
makes and drops 12 of its own: with `CK_LIVE=1000` (a collection every thousandth of the nodes) a ground that read
them after it counted 1 where the other make counted 13, and this one answers its expectation.
Once the program has walked what compiling the compiler is taken to cost, the ask lowers the rule's
threshold to its smaller one (`walked.rule`), so the rows that run hands on admit smaller callees. Shorter
runs hand over only the more expensive bindings. `make -s bench-starts` compares three starts per flow in a fresh
folder. On Darwin, select the runner with `START_CPU=arm64` or `START_CPU=x86_64`.
It checks direct answers and reports CPU and elapsed time, retained disk,
and framebuffer counters. Delivery aggregates child counters and omits the parent
process's memory and instruction totals. `form/keep.ck` reads visible callers from the framebuffer and
caches outgoing calls for one traversal. It includes method bodies, recipe values and
recipes held under literal keys. `flow-walker` checks unlisted callers, rebinding,
quoted calls and shadowed entries. `ground/code-or-walker.ck` compares a held
generator with its walk before and after replacing the target. For units with several
code blocks the cache keeps each block's entry offset and length. The same ground
program verifies calls through a restored recipe value and rejects a damaged entry.

On both processors the compiler can compile itself in tiers and reuse a complete compiler. Its
key covers compiler inputs and the running executable. Before keeping it, a writer asks the code it made to compile
the compiler again and keeps it only where that answers the same code, so a wrong compile
is seen against the walker that made it. A lens beside another writer's code, which two
processes writing one entry can leave, is not taken, and nothing is printed into a
program's output. A program that has bound over a name the compiler calls (`form/wsub.ck`
is one) cannot compile the compiler, which ground-together showed as one stderr line when
the repaying process chanced to be such a program; it declines with a note and says
nothing. The family analysis (`base.settled`) is kept for the unit being made, so the key, the first tier and the check
before the ladder walk it once; where no root settles alone the compile does not climb the ladder of tiers and halves
that cannot gain, and the decline costs that one walk and the explaining of it. The other kept units are held to their own bytes, not to what their
code computes. `flow-walker` plants short files in both cache locations, a compiler that
answers other code and a torn pair, runs three writers into one shared place at once,
two of them with such a name bound, and checks what each leaves. `region/trim.ck` removes the lens
before its code. At exit it checks the oldest file first, then selects up to 16 per scan,
preferring larger files at equal age. Writers mark the folder after a write so a later
visitor can resume interrupted cleanup. A stable pass with no removals clears the mark.
`check-live` exercises recovery and concurrent trimming. On x86_64 `form/cross.ck` writes each
unit of the compiler again for that processor.
A query's search below a node (`until`, as `lines open until(:quote) :child ...`) tests each node it meets. When the
test is a kind (`:quote`) or a filter on one (`[:quote]`), `q.skip` checks the blueprint directly.
A pair of kinds shares the same descent. The shortcuts require the dispatcher and all three
methods installed by the query loader to remain current. Otherwise `q.walk` dispatches at each
visit, as it does for general tests. `flow-walker` compares ordered answers across stored files,
replacements and restoration. What a fresh folder's first query walks, where it goes and what it costs is asked with
`make ask Q='region("/ck.name") saved("walked")'` (run it with `CK_FB=/ck.name`); `saved("start-steps")` names the
share of a second run that decides what to compile. A query that opens a stored package declares what the package
declares (`q.stored`), but for a class or function the running query holds with another body (`q.as-data`, `q.running`):
reading a package, an older `nums/query.ck` among them, retires no running method, so a class of it can change.
`flow-walker` opens a package whose `q.is`, `q.count` and `q.stored` differ and holds that the
query still answers, the running shapes stay and the package's other declarations are made known.
`saved("start-steps")` names the share of a second run that decides what to compile.

### Calls and storage

The walker passes the first six native arguments in registers and further arguments
on the stack. The entry mask covers 31 value positions. `ground/threads.ck` exercises
both ABIs, nested calls, short calls and the owning walker. Completion events return worker stacks
to the pool even when the caller postpones collecting the result. Shared effects keep their
node arguments and answers through reclamation. A failed path can skip reclamation
when it leaves no new nodes or trail entries.

For a direct `count (all ...)`, the walker on both processors and the arm64 baseline
compiler count answers as they arrive. The walker adds the length of a remaining range
when only the counter can see its values. A replacement for `count` still receives the list.

The seed uses `store.table-op` on both processors. A commit settles oldest first.
`ground/node-door.ck` compares the arm64 maker with the bootstrap, checks lookup
and removal, and detects a planted table error. `ground/store-bounded.ck` checks
what stays reachable through a collection. A handle pins its prefix and a requested
content ID continues to name its node. A run keeping such names can still fill its
allowance.

The arm64 register compiler lowers operations to rows, assigns registers and spill
slots, and checks live intervals and branch targets. Both arm64 tiers fold constant
integer operations in nested expressions, leaving quoted data and failed operations intact. It can omit the bodies of inlined
helpers when the entry no longer calls them. `ground/rooms.ck` compares accesses
with the walker across span, offset and alignment boundaries. `ground/vector-regs.ck`
checks scalar float arithmetic, comparison and widening on both backends. A replacement
of an arithmetic binding prevents substitution of the old instruction.
`ground/region-describes-itself.ck` uses the host compiler for the store. On Darwin,
`ground-isolated` checks that the shared region's maker on each available CPU target
agrees with the standalone result. A failed native join uses the ordinary join.

The chooser can compile a protected body and retry it on the walker with its
`recover` handler on a fault. A standalone native call lacks that continuation.
`form/compiler-asked.ck` counts standalone results and retries control operations
with the chooser enabled. For register lowering, run `make -s compiler-falls`.
It reports compiler entries followed by other entries, first in normal mode and then
in slow mode. Each row gives entries, outcomes, rows lowered, rows using the baseline,
entries fully lowered, entries declined, faults and entries with fallback. Use
`saved("declines")` and `saved("walked")` on a kept framebuffer to inspect a run.

`flow-walker` compares the seed's `walk.ret` (frame) and `walk.restore` (choice point)
with the leaves installed at startup on both Darwin targets. `region/leaves.ck`
reports the calls compared and the samples skipped per program, and the check wants
each of the seven programs to have compared at least one return and one restore. It samples at
addition and failure, copies live areas in sequence with the sampler's frames,
then follows returns and restores in the copies. The stack and transitions between
samples are outside that comparison. The compiler census above measures whether
code was produced. The planted writer in `flow-walker` tests detection of a wrong
result even when both writers produced code.
At its first eight states per program it also keeps a copy before and after the start's restore
leaf; when the program is done it restores the first by the recipe `walk.restore` itself, walked,
with `load` and `store` sent to that copy, and holds the leaf's copy to it byte for byte. A
program of its own fails under a choice that a hold, notes, a room's byte, an act held back and a
binding were made under; it stands where `ground/held-back.ck` stood, whose first host call the
comparison's `outcome` refuses (irreversible), so it had compared only the start of what it steps. Its plant compiles `walk.restore` with `walk.uncell`
doing nothing and puts it on both compiled sides: they agree with each other, and the walked
recipe names it. The start's return leaf (`walk.go`) and its digest leaf are held only against
the seed's leaves, not the walker, and only in the full run: `make check` and the fence do not
run a start's leaves against anything.

A generator keeps the choices remaining at each answer. `ground/running-path.ck`
compares resume, cut, hold, note, take, bind and host calls with the walker.
The fence (`form/fence.ck`) holds every answer of a fenced call to the code's answer in the same
place, and the walk's end to the code's, and names the place that differs; a call whose code kept
a choice is handed to it with the code, which it runs again as it enters, in the state the call met,
for up to 256 answers or until the code declines. The walk's later answers have nothing to be held to and pass on
as they come.
A run that notes `"fence heals"` yes heals there instead of faulting: the fence takes the binding's faster form
away (`(fast e no)`), so the binding's own recipe answers this call and every later one, and with it the faster
form of every binding whose code holds that code: when the compiler gathers a family it notes each callee's
callers (`emit.note-callers`, the cell `(emit.callers e)`), and the fence follows them up. It adds a row
(`fence.healed`: entry, code, call, what the code answered, what the walk answered, the answer's place, the
callers whose code it took) to the cell `"healed"`; `make ask Q='region("/ck.NAME") saved("healed")'` lists the
rows while the run goes. The walk runs no code, its callees' neither, so a caller's first call already meets a
callee's wrong code. The first answer can take 4096 steps plus the smaller of
8192 and the preceding steps divided by `"fence share"` (four by default). The limit is checked between steps. An inner outcome or recovery can defer it until that scope returns, so it cannot interrupt a non-returning inner handler. A walk past that limit, one that
would act on the host inside the fence's choice, or one the lens refuses to show (`unshown`), is stopped,
answers by the code and leaves a row (`fence.skipped`: entry, call, why, the answer's place) in the cell
named `fence.skipped`. A call is stopped for its length only where neither the code nor the walk
wrote a cell or a room or took one, and, where the code kept a choice, no operation of the recipe can: otherwise the walk goes on to its end and is the call's one run. Nor is a walk stopped while it stands in an `outcome` or `recover` of its own,
which would take the stop for a fault of its own work: the next look, 4096 steps later, asks again. A call whose code was refused for acting on the host is walked outside that choice, and a
call whose code kept no choice leaves none open. The seed's start (`form/walk.ck`) holds the fence over
the first call through each binding's code and notes `"fence heals"`, so every run heals; a program holds `hands` to fence more. `hands` holds the comparison as a binding, `(bound fence.compare)`,
so it sees what its file bound: a program that names something `eq` or `lt` shapes no comparison. The walk it asks for sees what the
program sees. `ground/code-or-walker.ck` binds sixteen words of the operations again, each beside code given to the wrong recipe.
`FENCE_PLANT` holds it: a planted code answers wrong unfenced, faults fenced, and with the heal answers right,
takes the code of a compiled caller with it and leaves its row, and a walk past its share is skipped with its row.
`FENCE_PLANT` and the generator plant of `ground/code-or-walker.ck` show it: their first answers agree.
A row that observes the machine says so (`observes`); code calls code without the walker applying the callee, so
when the compiler gathers a family (`emit.gather`) it notes as observing every row whose code reaches one that
observes, and the fence neither hands such a call nor names a walk through its code as differing. `host.guard`, which asks whether a
choice is open, is such a row: the fence walks beneath a choice of its own.
A recipe asks it through `host.search-open`, which is one too. The walk gives its choice back when it ends, also
where the comparison healed: a system call may follow.
Code that changes something beside its answer is known the same way: `emit.note-effects` takes the operations
whose row in `form/operations.ck` notes or marks, with `step` and host calls, and every row whose body reaches one
or whose code reaches such a row; it notes it observes, so its calls are not handed (the code's notes would be
put back and walked again), and keeps in the cell `(emit.effects e)` its row, `fence.skipped` with why
`emit.effects`. The cells are named, not spelled: the compiler is packed into an image that holds no text
(`ground/nums-resolved.ck`).
`ground/code-hands-answers.ck` checks an observer reached through two compiled calls, and that a heal leaves no choice open.
A running program can answer what it meets as events (`form/events.ck`). An event is a row of its blueprint
(`ev.fault`, `ev.full`, `ev.hot`) in the cell `"events"`. The event and its response share an `ev.row`.
A refused `account.take` claim uses the same queue. The walker rings a room word when the lane is free.
When another listener holds the lane, Form schedules the handler with `after` and leaves the listener in place.
The handler is the recipe bound to the event’s blueprint, looked up from the run’s top.
`ev.heals` hands an unhandled fault to `walked.fault` at the call that met it. A handler may take away
the entry’s code or bind the implementation beneath it. If that succeeds the walker retries the call
with its original arguments. Otherwise the fault stands and the row remains in the region.
`(ev.try (e a..))` evaluates the arguments once for both attempts. `(ev.within plan body)` retries a full
allocation with a smaller plan in the caller’s view.

`(ev.watch share least)` loads the trial and rewrite recipes on demand. It samples the active binding
or recipe value every 4,096 steps outside dispatch and trial bookkeeping. An entry with at least
`least` samples and `share` percent of the current window of up to 64 samples can try a memo, inline,
loop invariant hoist, fold or compiled recipe. The watcher reads frames, activations and bindings directly from the region.
An offer’s row receives its verdict at the deciding call. Trials of different entries run side by
side; a call of one inside another's run takes its incumbent. When other work waits and a trial makes
no progress for a window, it releases its turn as `unseen` between calls. The next waiting entry
can then run. The bell takes a handler's first answer and leaves no choice open; a handler that
fails is answered `declined`. With the cell `ab.kept-file` naming a path, a trial that keeps its
candidate stores an `ab.kept` row there as records: the entry, the recipe it replaced, the winner, the
verdict and each side's steps. `(ab.resume path n)` at a later start tries each kept winner whose entry
still holds the recipe it replaced for its first n calls; a winner that answers otherwise is dropped and
its row says so. `make ask Q='saved("kept-rewrites")'` reads `.ck-kept.ck`. On answer, fault or no answer the watcher restores the hooks and marks unfinished trials `unseen`.
`make ask Q='region("/ck.NAME") saved("events")'` reads the rows. `make check-live` compares the
answers and the recorded reasons before and after shutdown.
`ev.compiled` records the live chooser’s attachments and declines. A minimum above the sample window leaves only the chooser active.
A fenced replay sees its own notes until backtracking restores the cells for the reference walk.
The AArch64 compiler matches local recipe values by node identity and calls their entries in
the same unit. A recursive recipe can pass its own value on. Externally attached recipes use
the unit tag, and the walker confirms failure across that lookup.
A generator that writes notes keeps a journal, even when it makes no other marks.
The notes stand at each answer. If a later answer declines, the journal restores the cells
so the walker can replay the original search. `ground/code-hands-answers.ck` compares both paths.
The compiler handles cuts in a sequence, a let body and a choice arm, including after a
need with multiple answers, as an operand of arithmetic or comparison after operands that answer once, and with no part. A cut after an operand that answers more than once still declines.
A straight integer chain is one counted loop. The body is an if whose condition is
the stepped argument against zero, the stepped parameter is an integer, the then-arm
does not call the recipe or mark, and the else is a choice with one self-call that
subtracts a fixed positive integer of at most 4095. Every other argument is
passed through, or adds or subtracts a fixed positive integer of at most 4095, and
the loop keeps that change on the way down and on the way back. That call may be
any one arm of the choice, and every other arm is plain.
The loop yields the arms before the call while counting down, the then-arm at zero,
and the arms after the call while counting back up, moving by that same integer.
Each answer suspends once from that frame. A negative argument declines to the walker.
A when of (0 < n) whose body is that choice counts in the same loop and yields nothing when n is not positive.
A when of (0 < n) whose body takes sixteen bytes, stores a leaf, an argument or a sum or difference of those, and yields that word on both sides of one self-call, counts in the same loop. The word is yielded on the way down and again on the way up. The loop does not call take. When n is not positive it yields nothing. Another size, the buffer as the stored word, a word that calls or loads, and a call by name stay on the caller chain.
A chain that notes and does not mark uses that loop when the then-arm is a leaf.
The suspend copies the journal out with that frame and copies it back when the
answer left the journal empty. The cell holds the last note. The copy is the whole
journal, so the work an answer adds still rises as the chain lengthens.
A then-arm that is not a leaf stays on the caller chain.
When the integer does not land on zero, the chain keeps a frame for each caller.
A chain that marks, or calls itself more than once, can still pass an answer back
through all its callers and take quadratic time. Code declines to the walker when
the stack runs low.

## What a process writes beside its region

The release harness uses `CK_READS` to record file dependencies and `CK_WALKED` to collect execution counters from processes that have ended. A running or completed check exposes its outcomes through the region named in `.ck-run`. Run `make -s ask Q="region(\"$(cat .ck-run)\") saved(\"run-processes\")"` to see each finished process as the check proceeds. The normal release check can reuse a verdict while its recorded inputs still match. [Framebuffer](spec/framebuffer.md) · [Check commands](AGENTS.md#before-a-commit)

The flows that use `fixture_worker` keep a Form process for successive lens and digest requests. They share the startup image of `ground/fixture-start.ck` within a suite run. It loads the reader and printer and asks the JIT for the digit operations once. Each worker has private files for its input and reply. For a stored node request it writes the binary node and its names directly to the destination before acknowledging the request. It reads the named file again for every display or digest request. `make flow-signed-controls` compares alternating requests with standalone commands. The worker ends when its flow closes the request pipe.

Circle checks keep one exchange worker for each sequential flow. An argument or result named with an initial `@` stays in the worker’s region as a node. A file input is read again on each request. The worker writes a file only for a consumer that needs one, then acknowledges the request. `make flow-exchange` compares the identity of a retained proposal with the identity after a file round trip.

The circle worker loads the compiler, the local inbox and the exchange bindings in order. The suite shares the saved start. The reader comparison runs separately so the start can be saved before any calls to the compiled predicates. It checks decimal and lowercase hexadecimal digits over every byte and the end marker. The reference takes the low byte of a difference using subtraction and masking as defined by [Rattle’s x86 scalar model](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/x86-model/x86/lean/X86/Arith/Scalar.lean).

With `CK_IMAGES` set, route replay and the ground receipt writer can restore their JSON predicates from a saved start. Each request still reads its own inputs. The JSON start asks the JIT for the space and digit predicates. The route comparison checks the installed predicates for every byte and the end marker. Its reference uses byte subtraction modulo 256 for the digits and a 64-bit mask with bits 9, 10, 13 and 32 set for spaces. The arithmetic follows Rattle’s x86 scalar operations in [Lean](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/x86-model/x86/lean/X86/Arith/Scalar.lean) and [AnTT](https://github.com/anthropics/rattle/blob/3237c1496bb7566637d2bacf51c67d8c984d4e56/x86-model/x86/antt/X86/Arith/Scalar.antt). The comparison runs in Form.

## Not there

For a particular feature, consult its implementation, its reference comparison and the applicable ground expectations. The current gap records are in `floor/records.ck`. Run `make ask Q='saved("open-gaps")'` for open work, or use `ready-gaps` and `open-parts` to narrow the result. [Ground catalogue](ground/expect.ck) · [Release comparisons](Makefile)

Native performance on Intel hardware requires an Intel run. The macOS x86_64 executable can also run on Apple Silicon under Rosetta, which exercises its ABI against the same OS and GPU. Timing on that host includes translation. Model replay requires the specified weights and manifest. Speech quality and model behavior are evaluated on the inputs each comparison supplies. [Resident replay prerequisites](spec/resident-inference.md) · [Behavior comparisons](spec/model-behavior.md)
