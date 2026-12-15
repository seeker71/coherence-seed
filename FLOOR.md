# Floor

Form stores programs and data as numeric nodes. The bootstrap runs them, and the same nodes can be read through the lens, walked, compiled or inspected while a process is running. The repository's ground programs compare those paths. [North star](NORTH_STAR.md) · [Ground expectations](ground/expect.ck)

## What runs

| Area | Present capability | Where to check |
| --- | --- | --- |
| Encoding and identity | A stored node is a blueprint with ordered children or a leaf of bytes. Its canonical encoding gives it a content ID. A process uses handles to reach nodes in memory. | [Encoding and vectors](spec/node-encoding.md) · [Store and handle visibility](spec/framebuffer.md) |
| Execution | The walker evaluates recipes, closes over bindings, backtracks to an open choice and resumes continuations. The compiler can install machine code for supported recipes. A declined operation retains its evaluator path. | [Core operations](spec/core-operations.md) · [Compiled evaluation](ground/compiled-eval.ck) |
| Components and languages | NUMS resolves named packages, applies inferred kinds and writes supported packages through language-specific views. Blueprints and recipes expose their structure to reflection and queries. A loaded package and run code agree on signed 64-bit wrapping, shifts and floor division. Both CPU compilers compare their answers with frames. The independent operator comparison runs the same integer boundaries in Python, TypeScript, Go, Rust, Java and C# and reads the BML back into nodes. Python and C# have operator runtimes only. | [NUMS](spec/nums.md) · [Kinds](spec/kinds.md) · [Reflection](spec/reflect.md) · [Objects](spec/objects.md) |
| Source and queries | The lens reads words into nodes and prints stored records. Queries can inspect stored files and the contents of a named execution region. The claim graph records design decisions and open work. | [Lens](spec/lens.md) · [Queries](spec/query.md) · `make -s kg DO=brief` |
| Images and the shared region | An image can preserve a start across processes. Members of a named substrate use lanes and a shared content index. A member gives back what it has not settled, so a long walked loop runs in a bounded substrate. A handle keeps what the run holds and not what was made before it, so a loop that takes numbers runs in bounded room too: alone, and in a member past an eighth of the allowance. The region exposes the owning lane, settled marks, choices and process state. A second process, the observer `tools/fb.ck` in Form, lists the processes and shows, costs, records and replays a region. | [Framebuffer](spec/framebuffer.md) · `make check-image` · `make ground-isolated` · `make check-replay` · `make -s fb DO='show NAME'` |
| Host calls and resource choice | Form calls typed host functions. On macOS, synchronous and asynchronous waiters share the event-driven CPU/GPU admission path. It handles preference, an absolute deadline, cancellation and ordering among waiting requests. | [Host operations and waits](spec/core-operations.md) · [Event comparisons](ground/wait-events.ck) |
| Knowledge and participation | Form can follow references from a permitted root, preserve the evidence for a claim, replay a scoped invitation and recover a key. Retrieval and delivery depend on the caller's scope. | [Witness and teaching](spec/witness-and-teaching.md) · [Semantic discovery](spec/semantic-discovery.md) · [Delivery](spec/cell-mesh.md) · [Recovery](spec/key-recovery.md) |
| Learning and inference | A local learner fits parameters that a separate process can load. A resident Metal worker generates greedy completions in reusable lanes and mean-pools token states for the provisioned 3B model. A tool result changes the next prediction in the replay. | [Local learning](spec/local-learning.md) · [Adapter evaluation](spec/rank-adapter.md) · [Resident inference](spec/resident-inference.md) |
| Translation and voice | Translation has reference and delivery flows. Voice programs exercise utterance and pause boundaries. Tone judgments are checked against the declared corpus. | [Translation](spec/translation.md) · [Voice](spec/voice.md) · [Tone](spec/tone.md) |

## The bootstrap's size

The C bootstrap supplies the cold start, the evaluator and host facilities used by Form. Run `make` for its current line count. The generated layout and machine-code leaves can be regenerated from the nodes with `make header`. The compiler, store operations and native emitters have different coverage on different targets. [Native comparisons](Makefile) · [Runtime operations](spec/core-operations.md)

## Memory and measurement

The runtime asks the host how much memory it can give. A caller can set `CK_MEMORY_BYTES` for a process or `CK_SHARE_BYTES` when creating a substrate. The 64 MiB case in `make check-native` exercises reclamation with a constrained caller. The store test checks its answers, retained values and node growth. The framebuffer shows what the process actually used. The machine stack is charged whole and is sized by the allowance, so under a small allowance most of it goes to the tables; compiled recursion deeper than that stack is handed to the walker. [Memory accounting](spec/framebuffer.md) · [Store comparison](ground/store-bounded.ck)

Processes share the machine's lanes, memory and GPU turns through one account. A claim says whether it is admitted or still asking; an asking claim is decided without waiting for a peer, by refusing by compare-and-swap whichever later asker no longer fits, so the last place goes to exactly one however late a peer is scheduled. A claim names its resource from the moment it is published and says in its amount that it is still asking, so a process built before this reads it as held and hands out nothing beside it. A later claim of a smaller amount is placed where first fit in slot order places it. Every scan reads to a mark that only rises. Opening a Metal device and making a compute pipeline are each waited for under a bound of their own (`metal.opening`, else the wait limit): the first ask runs where it can be given up on, the answer is taken after it has come, and past the bound the map declines. [Admission](share/account.ck) · [Every order of the steps](ground/account-claims.ck) · [Bounded opening](ground/metal-holds.ck)

On Darwin, Form queries CPU and process counters, disk I/O, Metal device allocations and completed command-buffer timestamps through the existing host ABI. The caller chooses when to sample. Process measurements identify the PID and its start time. The duration of a GPU command and caller-visible wall time measure different intervals. [Measurement API](spec/core-operations.md#measuring-the-darwin-host-from-form)

Every start walks `region/rest.ck`: its recipes are bound by name in a layer and its constants are held in cells. A checkout's
witness (`.seen`) holds `CKREST2`, the key, and 7 numbers of 8 bytes for each file's stat. It does not step
`form/nodes.ck` (builder 153). A warm `(1 + 2)` took 59.5 M instructions with this form, where the one let it replaced
took 60.9 M. Entering the file as code is not there yet; what stands in its way is in the `starts` group of
`floor/records.ck`.

The settled table by content is first made large enough for what a start makes before it enters an image: the
catalogue and `region/rest.ck`. So a start hashes none of those nodes twice (builder 161: a warm `(1 + 2)` went
from 54.8 M to 52.2 M instructions).

Placing nodes in a table by content and taking them out of it are Form. The seed holds `store.table-op`
(`form/store.ck`) in the cell of word-table, written by `base.floor` for AArch64 and by `x64.floor` for x86-64, which now
reads the substrate's areas too. The C calls it where it once looped: when a table is made again, when a fail puts
the kept nodes back, and when a collection takes out what it moves or gives back (builder 180). The settled table is
filled in the order of node numbers (a commit settles oldest first), so the newest nodes leave it by their places
alone: a take hashes the node, finds it and empties its place, about 220 instructions where the take that moved later
nodes up took about 450 and the C's about 130 (builder 183, `ground/store-bounded.ck`, 4.3 million takes, counted
around the call). That ground, warm, goes from 36.1 G to 35.2 G; with the take in C it is 34.3 G. `ground/node-door.ck`
makes 9,000 nodes under choices; the C's make and `store.content-of` each find every one where the leaf put it, a
planted leaf that masks with half the table is seen, and the newest 4,000 taken out and put back leave the table as it
was, which a commit settling newest first does not.

The store's make in Form, `store.make`, runs as the seed's compiler (`base.floor`) writes it: `ground/node-door.ck`
holds it in the cell of node and four flows answer as they do with the C's make. The compiler's loop path places
its helpers in line ten deep, keeps the bounds of at most two areas in registers (the substrate's base and the own
area it reads most), reads the head and the substrate's head at a fixed place in one instruction, decides a
comparison of two constants as it compiles, and calls a helper past its registers with a frame (builder 164: a found
one-byte int takes about 330 instructions, where the C's make takes about 190). A tail call computes a changed
variable in its own register where no later argument reads it, so a loop that changes three variables runs three
register moves a round fewer; `ground/code-or-walker.ck` holds such loops to the walker and sees a planted writer
that does not look at the later arguments (builder 174). A self call at the end of a `seq`, in a `let` or an arm of an
`if`, is a tail call: the parts before it run, and it loops. `ground/code-or-walker.ck` holds four such loops to the
walker on both sides of the stack's depth, up to 20,000 rounds; with the compiler before, none of them looped and those
at 9,000 rounds or more declined (builder 181). A `let` in tail position takes the register just above the ones its body
still reads, with one move when its value was computed higher, so a chain of values that each replace the last keeps a
few registers: chains of 24 loop, where the compiler before declined them, and a planted reuse that does not look at the
body gives a wrong answer and is seen. The loop path computes yes and no as values: in an arm, a `let`, a tail or a discarded part, and through the callees it places in line, so a loop whose value is yes is compiled and asks the walker for nothing; `ground/node-door.ck` holds such loops to the walker (builder 186). A computed truth handed to a callee that loops and hands it on unchanged is computed once, ahead of that loop (`ground/node-door.ck`, builder 187). A value taken from a call out of line comes from a function that answers a number. One that answers a node, such as a parameter it hands back and never computes with, is placed with its caller, or the recipe is compiled as `emit.floor` writes it (`ground/node-door.ck`, builder 188). A compiled
loop (`compile`, `lean.floor`) and a `base.floor` loop give back, at the edge of a self-tail loop, what the
round made and did not hand on, also where the body searches (an `all`, a `first`, a `tuple`; in
`compile` and `lean.floor`, builder 191): `ground/compiles-a-recipe.ck` holds 200,000 rounds to the walker. A recipe
that marks (`hold`, `note`, `take`, `handle`) or answers many recurses or keeps (builder 184). A recipe that calls itself
by number in a search keeps the calls it has not made outside the nodes, and `base.floor`'s code gives back at each one it
takes, as a choice does for a call by `(self)` (`ground/code-or-walker.ck`, builder 201). A search that notes or holds gives
back too: what the call's journal names is kept and moves with it, so notes read back and what a failed path made goes; a
call taken up begins where it was put aside, holds and bindings put back as at a fail and notes standing (builder 205). A
call by number cannot be given back what its own path held, bound or took before it was made, so such a call is passed
its answers through its callers instead, as a call by `(self)` is (builder 211; `ground/running-path.ck` holds compiled
to walked over takes, binds, notes and holds). A search that binds gives back too: a path is left, and what it bound put
back, before its nodes are given (builder 208). Each caller an answer passes through takes a frame, and code declines to
the walker where the stack runs low; with an answer at every level the cost grows as the square of the depth
(`floor/records.ck`, "compiler-coverage"). Walked, under an older choice a fail gives nothing back until the nodes in use
pass what the last give-back left by as many as it kept, plus the answers gathered above the choice, and a fail that waits
leaves the choice's marks where they were, so a later fail takes the same nodes; an `outcome`'s fail gives back at once,
because the program reads on from there. A fail also drops the note at its mark when a later note of the same cell stands
above it (builder 216). So a recursion that holds, answers, takes an `all` or notes one cell at every level grows with its
depth (`ground/running-path.ck` holds their answers to flat ones, walked and compiled). A note on a different cell at
every level still squares: each later fail reads every entry above its choice. That is what is open of the walked-fail part
of `floor/records.ck` "compiler-coverage", whose words also name the `all` shape and the cold-start fault mended here. `base.floor`'s code notes the handle it gives, as `compile`'s does, so a collection keeps the
node, and the compiler's own code, which reads a node's number and keeps none, notes nothing (builder 191). `x64.floor` (`nums/floor-x86.ck`) takes every number as true in an `if`, keeps truths apart from numbers, answers a recipe whose answers are some of each, and declines a shift past 63, the least number divided by -1 and arithmetic on a truth; `ground/lane-read.ck` holds it to the walker under `check-native`, and the x86-64 rebuild leaf is refused at `make header` if it asks the walker (builder 187). A `need` or a `when` that does not hold declines the call, so the walker answers it, and a recipe with an operation it has no code for fails and notes it (`(held "x64.untaken")`) where it faulted (builder 202). It writes no search, so x86-64 walks one. The compiler finds a function of its list by name in one
pass of a generator, so a walked compile of the stage takes about 343 G instructions. No start holds the make yet: a
start's makes come from C registers and the records a file read gives, and through store.make each would cost more.
What stands in its way is in the `c-leaving` group of `floor/records.ck`.

`recover` has code where the chooser compiles, so a chosen recipe that catches its faults runs as code: the lens
reading words into nodes is one. The code is the body alone; a fault in it ends the whole call of code, and the walker
runs the recipe again with the `recover` in place (builder 169: reading `form/base.aarch64.ck` went from 1.68 million
walked steps and 0.48 s to 4,206 steps and 0.12 s once chosen, the same bytes out). `base.floor` asked on its own
declines it (`control-op`), since such code called with `native` has no recipe to run again.
`ground/code-or-walker.ck` holds both ways to the walker. What has no code is in the `compiler-coverage` group.

The lens printing nodes as words runs as code too. A generator that writes a note is still walked after one try at
its code, and the reader now checks the names of a `let` and of a recipe as it learns them, so printing notes
nothing (builder 224: `form/base.aarch64.ck` printed warm walked about 5.8 million steps before and 3 after, the
same bytes out). `ground/running-path.ck` prints a stored file through the code and sees that none of it falls.
A cut runs as code in a choice arm, in a `seq` that is a body, in a `let` body, after a `need` that answers
more than once and between the parts of a choice arm; `ground/running-path.ck` holds those to the walker, with every
answer, their order and the holds. A cut that is an operand of arithmetic still declines `control-op`, and `(cut)` with
no part declines too; `saved("declines")` over a run names the recipe.

A recipe made where it is called that calls itself, the loop most of the tree's table walks are written as, is
lifted into a function of its unit: what it read around it becomes arguments, and each self call hands them on.
`ground/code-or-walker.ck` holds five such shapes to the walker. In a second run of `ground/account-claims.ck`,
`account.spot`, `where`, `set` and `count` run as code with no decline for `yields-root-pushed`.

`form/compiler-asked.ck` asks each definition alone, and some causes it counts come from that. A generator that calls a
held recipe declines `yields-root-pushed` where the unit holds no recipe as a value; asked with one, each of those
definitions gets code, which does not show that the code answers. In the kind check and the query, run three times each in new folders, the chooser declined
nothing for that cause and no code fell back after it was attached (`saved("declines")` and `saved("walked")` over a
kept run). Their walked steps lie mostly in the runs before the code is there.

The compiler runs as code wherever it has been kept, whatever files a start was given: `form/base.aarch64.ck` ends by
taking the compiler kept beside the digests, or in the folder every folder shares, as the faster form of `base.floor`.
Where none is kept, `form/keep.ck` compiles it in two tiers (`form.tiers`, `form/once.ck`): the parts its own compile
steps most are compiled first and each tier read back, so it runs as code while the next is compiled. In folders of new
images, digests and kept code (`/usr/bin/time -l`, instructions retired, Apple arm64, builder 213, with the compiler
kept already):

| | first run | second run | third run |
|---|---|---|---|
| `ground/add.ck` | 0.15 s, 3.5 G | 51 M | 51 M |
| query `saved("bare-reads-by-file")` | 1.9 s, 52 G | 3.2 s, 53 G | 1.2 s, 17 G |

The query's second run is the chooser compiling what the first run walked: 16 recipes, the callers of those that reach
a method, and 80 method bodies, as one unit of 3.9 MB. Who belongs to the unit is found by walking the recipes'
calls, and membership in its sets is one cell read (`form/keep.ck`); `flow-walker` holds the sets to a search of the
list.

A unit is written with calls taken as lets first. Where that leaves roots without code, those alone are asked of the plain
writer, and the whole unit is written plain only if it codes one of them and then codes at least as many
(`base.made`, `form/base.aarch64.ck`). A unit's key stands on the analysis of every recipe it reaches, and
`base.leaf-keyed` takes it once for the unit it makes or reads; `ground/code-or-walker.ck` holds the choice and the
kept unit to the walker.
On AArch64 the compiled compiler can find a join or gathered list by content in the working
and settled tables before asking the owner to make it. It also reads integer payloads and
gather counts directly and looks up small integers at a self call. A gather checks capacity
before boxing a number. A worker uses its own space, grown by the owner on demand.
`ground/code-or-walker.ck` compares hits, misses and integer boundaries with the walker.
`ground/threads.ck` exercises worker gathers. The x86-64 floor uses its own native leaves
and has no compiled compiler. With no code kept, the compiler is built on the next eligible run.

A compiler is kept and taken only with code for each of its three parts (`form/base.aarch64.ck`). A writer whose
compile gave a part none says so on stderr and keeps nothing; a reader that meets such an entry, or one that does not
match its code, says which file it is, leaves it, and a later compile writes it over whole. `flow-walker` plants a
short one in a folder and in the shared place and holds all of this. A short one was once taken as whole: builder 193
met 192 KB against the usual 2 MB, and a query took 49 G a run for good. Which run wrote it is not known; the key of a
kept compiler holds its compile sources and not `ck`. A folder of kept code over its bytes gives up an entry whole,
its lens first (`region/trim.ck`), so no lens is left without its code for a reader to report (`ice-starts`).
Each pass of the trimmer reads what the folder holds then, so processes trimming one folder at once stop at its bound;
`check-live` runs eight of them, and a sweep of memory budgets in which a fault of the saver names the full area and no
run ends in a fault of the processor. Each entry taken away costs one pass over the folder, so a folder of many small
digests far over its bound is slow to trim.

A host call with a choice open faults `irreversible`, and code leaves a choice open where the walker does: at each answer
a generator asks what is left (a later option, an index of a `range` under its bound, a call put aside, or the same from
the block that called it, carried as a bit of the frame it hands on) and returns as an ordinary call where nothing is, so
no function says it answers once to be safe. `ground/running-path.ck` holds which answers leave a choice open to the
walker and makes a host call after the last; `check-live` asks for a region that is not there after a long query has saved
its image.
Cold starts take the walker, restore and digest leaves from the processor's own archive,
`ice/start.ck` on arm64 and `ice/start-x86.ck` on x86_64. Each leaf is stored as packed
bytes under a key that includes the target and sources. The loader checks the content ID
and compiles again on a miss. On Darwin, `make header` regenerates both archives when
both targets can run. `make check-native` compares cold answers to freshly compiled ones
and tests recovery after damaging a cached leaf.

A first run compiles nothing of what the program calls: it walks, in the bootstrap's walker, finding the binding of an
entry from bound-by-node along the bindings' previous ones. `ground/compiled-eval.ck` holds the lookup on a rebinding, an
unbinding and a definition that sees only what was bound before it.

`flow-walker` holds that a program which only steps the compiler's files runs the shared compiler as code, and that the
code writes itself.

## What a process writes beside its region

The release harness uses `CK_READS` to record file dependencies and `CK_WALKED` to collect execution counters from processes that have ended. A running or completed check exposes its outcomes through the region named in `.ck-run`. The normal release check can reuse a verdict while its recorded inputs still match. [Framebuffer](spec/framebuffer.md) · [Check commands](AGENTS.md#before-a-commit)

## Not there

For a particular feature, consult its implementation, its reference comparison and the applicable ground expectations. Some Form packages describe an outstanding requirement and return `refuse-not-yet` when asked to emit it. A passing comparison for that refusal verifies the boundary. The current gap records are in `floor/records.ck`. Run `make ask Q='saved("open-gaps")'` for open work, or use `ready-gaps` and `open-parts` to narrow the result. [Ground catalogue](ground/expect.ck) · [Release comparisons](Makefile)

Native performance on Intel hardware requires an Intel run. The macOS x86_64 executable can also run on Apple Silicon under Rosetta, which exercises its ABI against the same OS and GPU. Timing on that host includes translation. Model replay requires the specified weights and manifest. Speech quality and model behavior are evaluated on the inputs each comparison supplies. [Resident replay prerequisites](spec/resident-inference.md) · [Behavior comparisons](spec/model-behavior.md)
