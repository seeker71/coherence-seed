# Core operations, floor version

What the bootstrap's walker runs. Each operation is a catalogue entry (`spec/node-encoding.md`,
section 4); a **composite** whose blueprint is one of these entries is executed. A node of a data
entry, of an entry of the blueprints' package (`spec/nums.md`, Coordinates) or whose blueprint is a
composite with no binding answers itself; one whose blueprint is any other entry runs that entry's
binding, and with none it faults `(list "unbound" e)`, naming the entry. `bootstrap/ck.c` is the walker and `ground/` holds the programs that witness
it.

This page names 83 entries. 32 to 52 are operations and data, and 53 to 63 with 72 the kinds of
the floor's own records. 64 to 70 take a node apart and build one; 71 to 75 let a program replace
what runs; 76 to 80 are what the bootstrap does for itself. 81 is the walker's step and 82
observes an outcome. 83 and 84 divide, 85 is a program's own fault and 86 makes bindings one
layer. 87 and 88 are the encoding itself; 89 to 93 are cells, their trail, notes and unbinding;
94 to 96 read its own region; 97 swaps a word in place; 98 calls the host, 99 counts, 100 gives a part a place, 101 binds from
outside the run, 102 says what runs an entry, 103 holds a call back until a search has settled
104 answers nothing with a reason, 105 with 106 close a recipe over values, 107 to 111 work on
the bits of an integer, and 112 gives a binding a faster form. 126 and 127 are the kinds of the
substrate's head and of a lane's row; 124 names the running process's calling convention and
125 has no meaning yet. 128 is the first operation that
exists only in form: entries below 128 are the bootstrap's to name, and from 128 up they are
named by modules written in form.

The bootstrap's C is one implementation of each operation, the one a cold start runs. Any
operation, and any recipe, can be given another while a program runs (entry 71): to add a
diagnostic, to try a faster or a gentler version, to run it elsewhere, and to go back.

## Outcomes

Evaluating a node is an offer. It ends in exactly one of:

- **a node**: the answer. `#33` is yes with nothing to carry and `#32` is an answer of no. Both
  are ordinary answers: neither moves a choice on.
- **nothing**, with a reason beside it: no answer stands. Either every path failed and was
  undone, or an operation had no answer to give (for example a sum outside the machine's range).
- **a fault**, with a reason: the program broke a promise of the system, such as a wrong number of
  children or arithmetic on something that is not a number. A fault unwinds to the nearest
  `recover`, or ends the run.

A reason is a node and is exempt from undo. On the numeric port the bootstrap's reasons and
the tags returned by `outcome` are catalogue entries in 16.2.3. The text-facing commands
supply the original text labels for their callers. The wire representation and image loader
are specified in [the NUMS specification](nums.md). `(fault r)`, entry 85, is a
program's own fault: it breaks off with the reason r exactly as the walker's faults do, through
every `all` and `choice` on the way to the nearest `recover` or `outcome`.

## Entries

| N | name | children | what it does |
| --- | --- | --- | --- |
| 32 | no | | data: the answer of no |
| 33 | yes | | data: yes with nothing to carry |
| 34 | quote | x | answers x itself, unevaluated |
| 35 | arg | k (a nat leaf) | answers argument k of the running recipe, counting from 0 |
| 36 | recipe | body | data: a recipe. Its body sees only its own arguments |
| 37 | call | f, arguments | evaluates f and the arguments once, left to right, then runs f's body |
| 38 | self | | answers the recipe now running |
| 39 | seq | steps | evaluates each in order and answers with the last; with no steps, yes |
| 40 | choice | options | runs the first option; a later fail returns here and runs the next |
| 41 | fail | optional reason | turns execution around (below) |
| 42 | cut | optional x | evaluates x, then commits (below), and answers with x's answer |
| 43 | all | x | answers a list of every answer x gives, in order |
| 44 | need | x | answers x's answer, but fails if it is no or nothing |
| 45 | recover | body, handler | answers with body's answer; on a fault inside it, calls handler with the reason |
| 46, 47, 48 | add, sub, mul | a, b | integer arithmetic on `int` leaves |
| 49 | eq | a, b | yes if a and b are the same node, otherwise no |
| 50 | lt | a, b | yes if integer a is less than integer b, otherwise no |
| 51 | native | code, arguments | runs a local code leaf on up to 31 values. For a foreign target the binding of its blueprint receives the leaf and values |
| 52 | code-aarch64 | | data: the blueprint of a leaf of AArch64 machine code |

## Fail, choice and cut

The definition (graph node 5.4.2): fail means backtrack, undo and reverse all changes
until a new choice is tried.

- `choice` remembers where it stands before running an option.
- `fail` returns to the most recent remembered choice that still has an option, drops everything
  made since, and runs that choice's next option from the state the choice was entered with.
- A choice stays open after it has answered. A fail later in the program re-enters it. This is
  what lets `all` collect every answer.
- `cut` closes the nearest enclosing `choice` in the same recipe body, together with every choice
  opened since it was entered. With no enclosing choice it closes the choices opened since the
  running recipe was called. `all` is a barrier: a cut inside it does not reach outside it.
- When no remembered choice is left, the run answers nothing.

Read with these: `if c then a else b` is `(choice (seq (cut (need c)) a) b)`, and "the first
answer only" is `(choice (cut x))`.


`(range a b)`, entry 99, is a choice whose options are the integers from a up to b: it answers
a, and each fail that returns to it gives the next, until the one before b. It keeps one choice
point and no activation however long it runs, so counting through a list or a leaf, the
commonest loop, is `(child x (range 0 (count x)))` and no recursion.
### Suspending an operation

Load `form/async.ck` to drive an ordinary Form program as an asynchronous task.
`async.binding` gives a named operation an external implementation. When the
program calls that operation, the Form evaluator evaluates its arguments and
returns control to the owner. Its existing machine holds the caller frames,
remaining argument positions, bindings, search alternatives and fault handlers.
Other tasks on the same walker can run before the owner supplies the answer.

```text
(let
  task (async.begin (quote (let size (read "input") (size + 2)))
         (tuple (async.binding (quote read) "read-size")))
  ticket (child task 1 async.pending)
  (async.reply ticket 40))
```

The first turn yields an `async.pending` record with the task ID, ticket and
`eval.invocation` containing `"read-size"` and its arguments. The reply produces
`async.done` with the same task ID and the list of answers `(42)`. An event loop
keeps the ticket with its provider request and calls `async.reply` from the
completion handler. An immediate reply uses the same entry point. A subsequent
suspension gets a fresh ticket. Bindings in the program follow the usual shadowing
and cut rules.

`async.reject` raises a fault at the suspended call. `async.decline` fails its
search alternative. `async.cancel` discards the continuation and returns the
invocation so its owner can withdraw the provider request or release its resources.
The first settlement releases the continuation cell before running the caller. A
ticket identifies both its cell and generation, so the owner can reuse that cell
immediately. Late and duplicate settlements return `async.stale`. Tickets belong
to one live owner.
The owner registers each host effect. The component entry points are
`async.bind-effect` to construct the binding and `async.start-task` to supply
the evaluator's operation rows and initial state.

The resumed filesystem operation, nested returns and backtracking are exercised
in `ground/async.ck`. In `ground/wait-events.ck` an external binding for
`wait.sync` submits a worker request and resumes the calling expression from
the kqueue completion. Both transports use the same evaluator boundary.

### Measuring the Darwin host from Form

Load `host/metrics.ck`. On both macOS ABIs the first measurement opens the host
door if needed. Sampling leaves the resource account and its shared memory
declarations out of the compiler's search. Callers that need the account load
`share/account.ck` directly. Each process takes one 512-byte scratch room on
its first counter read. No background sampler runs. These calls consume observations at the caller's
chosen boundary and are subject to the launching process's OS access.

| Call | Result in field order |
| --- | --- |
| `(metric.system)` | CPU brand text, logical CPU count, physical RAM in bytes, kernel accounting ticks per second |
| `(metric.load)` | System load averages over 1, 5 and 15 minutes as three f64 values |
| `(metric.usage 0)` | Monotonic sample time in ns, user and system CPU time in µs, peak resident bytes, filesystem input and output block operations. Use −1 for reaped children. |
| `(metric.pid)` | The current process ID for sampling with `metric.process`. |
| `(metric.process pid)` | PID, process-start Mach ticks, monotonic sample time in ns, current resident and physical footprint bytes, cumulative disk bytes read and written, lifetime peak physical footprint bytes, instructions, cycles, user CPU µs and system CPU µs. The counters come from Darwin RUSAGE_INFO_V4. CPU times use the physical kernel timebase from hw.tbfrequency, including under Rosetta. Availability of hardware counters depends on the host. |
| `(metric.gpu)` | Default Metal device name, bytes currently allocated by this process on the device, recommended working-set bytes, unified-memory flag. Answers `no` when there is no device. |
| `(metric.device device)` | The same snapshot for a caller-owned live MTLDevice. |
| `(metric.command buffer)` | GPU start and end in f64 seconds for a caller-owned MTLCommandBuffer. Answers `no` until timing is available. A failed command faults. The query never commits or waits for a buffer. |

Bind an observation before collecting it in a tuple. The named record fields are
in `host/metric-types.ck`. Compare process samples only when PID and start ticks
match. Divide known useful bytes by the elapsed interval to measure bandwidth.
Use `clock` around the entire operation for caller latency. The GPU interval
covers execution on the device. Load average counts runnable work, and the
Metal working-set recommendation is a device budget.

```text
(seq (step (read (file "host/metrics.ck")))
  (let machine-info (metric.system) cpu-use (metric.usage 0) gpu-info (metric.gpu)
    (tuple machine-info cpu-use gpu-info)))
```

### Waiting for a CPU or GPU slot

Load `share/wait-events.ck` on macOS. The queue owner calls `(wait.open cpu-fd gpu-fd)`
once and keeps the returned kqueue descriptor. Each worker publishes one byte on its pipe
for each free slot, including initially free slots. The owner has exclusive use of both
read ends. Pass −1 for a missing worker. Consuming a credit reserves that slot until its
worker publishes a replacement after finishing or releasing it.

```text
(wait.sync (wait.timeout ((clock) + 50000000) (wait.prefer 2)))
```

This waits up to 50 ms for admission. CPU is 1 and GPU is 2. `wait.prefer` puts the
preferred device first in a `wait.pchoice`. Both arms are eligible immediately. When
both have credits in the same delivery, the left arm wins. `wait.choice` tries its
right arm once its left arm expires or becomes unavailable. For example,
`(wait.choice (wait.timeout deadline 2) 1)` waits for the GPU until the deadline,
then accepts the CPU. An outer timeout can bound the entire expression. An absolute
monotonic deadline wins a tie with a release. A timeout returns −1 and an unavailable
worker returns −2.

For async use, register the returned kqueue descriptor for readable events in the
owner's event loop. `(wait.async plan)` returns a ticket. In the readable callback,
`(wait.dispatch)` returns and removes a batch of `wait.receipt` records. Each contains
the ticket and terminal answer. Resume the operation associated with each ticket.
A stale notification can produce an empty batch. A sync caller that settles another
ticket signals the loop before returning. `(wait.cancel ticket)` removes a pending
ticket and returns yes. A settled ticket returns zero and keeps its completion.
Close the drained queue with `(wait.close)`, then close the caller-owned descriptors.

Sync and async tickets share submission order within one owner. Each delivery serves
the oldest eligible ticket first. A GPU-only waiter leaves CPU credits available to
later tickets. The kernel watches eligible read ends and the earliest one-shot
deadline. A sync waiter blocks in `kevent`.

The owner keeps pending tickets in FIFO blocks. Each block records its pending device
interests, earliest deadline and completion count. A release visits a block when a
remaining credit matches its interests. A capability change, a clock reading earlier
than the snapshot, or a reached deadline also requires a fresh evaluation. Appending
or cancelling a pending request invalidates the affected block. The event loop uses
the same wake conditions when it rearms.

The wait plans and completion records are component types in `share/wait-plan.ck`.
The Form owner in `share/wait-events.ck` calls four backend operations. `wait.arm-state`
updates interest and the deadline, `wait.receive` returns available credits or
`no` for a stale wake, `wait.consume-grant` consumes the granted credits, and
`wait.wake-owner` signals completions settled during a sync call. The backend
maintains the live device mask, registered interest and timer in the owner's cells.
`host/wait-kqueue.ck` implements these operations through the existing host-call
ABI. When the queue opens, it prepares the six-argument `kevent` call once with
`host.prepare-call`. Filter changes and event delivery reuse that recipe. A Form
event loop embedding the queue can use `(held wait.kevent-call)` for its own
`kevent` calls during the open queue's lifetime.
`ground/wait-protocol.ck` substitutes a Form event source and runs the same owner.
`ground/wait-events.ck` embeds the macOS adapter in another kqueue.

`host/matvec-choose.ck` uses the same preference rule for immediate claims on
the cross-process resource account. The interpreter's ordinary `choice` retains
its backtracking semantics. Wait tickets and worker credits are local to their owner.
The durable broker uses the job and checkpoint identity described in [local
continuations](continuations.md).

### Reusing the FIFO blocks

Load `form/batches.ck` to group ordered items with a caller-defined summary.
`(batch.append blocks item width dirty)` extends the tail or starts a new block.
`(batch.visitor select transform)` builds a recipe that takes a block list and an event.
The selector receives each block and the event. A selected block is replaced by the
transform's answer, or removed if the transform yields no answer. Other blocks keep
their items and summaries in place. `(batch.flatten blocks)` returns the ordered items.

For example, the page-retention policy in `ground/wait-protocol.ck` uses the first
retained page number as the summary of a sorted block. To discard pages below a
cutoff, it selects dirty blocks and blocks whose first page falls below the cutoff.
The wait owner uses the same visitor with its own wake conditions. Callers own the
meaning and validity of their summaries. To generate a typed block package, apply the
`nums/batches.ck` template to the item type and summary type.

## Arithmetic

`add`, `sub`, `mul` and `lt` take `int` leaves. The floor computes in 64 bits. A result outside
that range answers nothing with the reason `range`: the bound is the machine's, not the
language's. An argument that is nothing answers nothing. An argument of another kind is a fault.

| N | name | children | what it does |
| --- | --- | --- | --- |
| 83 | div | a, b | the quotient of a by b, rounded toward zero |
| 84 | mod | a, b | what is left of a: a minus b times that quotient, so it has a's sign |

Dividing by zero answers nothing with the reason `zero`.

## Native code

`(host-target)` (entry 124) returns the numeric ABI identity of the running process, or
`no` on a host with the generic runtime alone. A leaf with blueprint `(code abi)` carries
an executable payload for that ABI. The original bare `code` blueprint identifies AArch64.
`native` answers nothing with reason `no-native` when the identities differ. A binding
declines that implementation and can continue with its recipe.

A native fault keeps its reason through direct and attached calls. Return kind 6 carries
the fault already raised by the runtime or a reason encoded as for kind 5. For a strict
numeric expression that reads its last parameter, both CPU compilers can report a missing
argument as `arg` before reading the stack. `ground/threads.ck` compares that short call
with the walker alongside the full calls.

`(has-target abi)` (entry 125) answers whether the process can use that target. The bootstrap
answers yes for the current CPU ABI and no for every other; a target that is not the
processor's binds the entry, as `host/metal-bind.ck` does for `metal-map64`. Its answer for
that target is found at the first asking, by one question to the device, and kept. The
count of values is checked as before: two are the fault `arity`.

A code leaf whose target is not this processor's is not run by the bootstrap. Where its
blueprint, `(code abi)`, is bound to a recipe, `native` calls that recipe with the leaf and
the list of the values. With no binding the answer is nothing, `no-native`. A leaf that is not
code is the fault `kind` under `native`, bound blueprint or not. As a binding's
implementation such a leaf declines, and the binding continues with the recipe beneath; a map
is reached by `native`. `native` runs the leaf it is given and binds nothing: `fast` is what
makes code the faster form of a binding. This is how a target is added without C: `metal-map64` is bound to
`metal.map` of the package `host/metal.ck`, which runs a compiled single-kernel Metal library
through the rows of the package `host/` ([Metal word maps](nums.md#metal-word-maps)). Its two
values are byte leaves of equal length containing little-endian 64-bit words, and it answers
a fresh byte leaf once the dispatch has completed. One value or three are the fault
`e.arity`; a value that is not a byte leaf is the fault `e.kind`; unequal lengths or partial
words answer nothing, `range`; a device or pipeline that cannot run the library, and a host
with no rows, answer `no-native`; an output the allowance cannot hold answers `declined`,
before any host object is made. These reasons are the catalogue's entries in both ports,
where the bootstrap's own reasons are words in the authoring tool.

A replaceable Form map has a component slot. `metal.adapt` registers its reference recipe
before callers link. Attaching a Metal library selects its specialized body for that slot,
so an already-linked caller can reach the GPU under an open choice. The generic bootstrap
`fast` operation continues to handle CPU code. [Metal word maps](nums.md#metal-word-maps)

A map may run while a choice is open, as code of the processor may, and a search can gather
maps: the door is opened ahead. Everything the host is asked by name, and so through entry
98, is asked when `metal.open` runs with no choice open: the address of each function row,
the registered name of each message and the pool's class. A dispatch then makes no call of
entry 98. It runs machine code through the berth on addresses it holds, reads its operands
where they lie in the region, and lets go of every object it made before it answers. What it
holds meanwhile is noted, and a note is what no fail undoes: a fault midway and a fail midway
both find the objects and let them go, the fail as the fault `metal.guard`. A dispatch cannot
be failed into from outside, since it answers once and holds no choice open when it does. So
a fail that returns past a map finds nothing of it to undo. Entry 98 is refused under a
choice as before, and so are the package's supervisor call and absolute store.

The CPU call starts with six value positions, followed by the framebuffer address and the argument-count
and handle-mask word. On AArch64 these are x0 through x7, with value and kind returned in
x0 and x1. On System V AMD64 the values occupy RDI, RSI, RDX, RCX, R8 and R9. The seventh
and eighth arguments are at entry RSP+8 and RSP+16. RAX and RDX return value and kind.
Additional values follow those two metadata words in argument order. On entry the seventh
value is at SP on AArch64 and RSP+24 on System V AMD64. The walker uses the same layout
for a direct invocation and for an attached recipe, and on AArch64 compiled code calls
compiled code with it too: past six values the caller lowers SP by the room the rest take,
writes them there in order and raises SP after the call, and a recipe that calls itself last
writes them where its own arrived. A suspended search retains the original
arguments in case it needs to resume in the walker. Bits 8 through 38 mark node handles in the 31
value positions. Bit 39 marks a resumed call. Calls beyond that width stay with the walker. Native effects recorded for
replay by compiled callers retain the six-value layout.

`x64.floor` accepts that count and handle mask as its second argument. A plain count
selects an integer entry. The generated entry checks the whole word before using any
argument. The compiler propagates the declared handle positions through its calls.
If an integer and a handle reach the same slot, the caller asks for the integer node
before passing it. A recursive entry does the same for its initial integer argument.
The same conversion lets equality compare a computed number with an existing node.
The store comparison passes two handles into `store.joined` and checks the returned
node, its index entry and publication marks on both CPUs.

Within an x86-64 floor leaf, loads of the same node share one copy of its canonical ID.
The caller loads the ID’s RIP-relative address into RDI and calls a common lookup
at the end of the leaf. A cached handle must still be visible and name that entire
ID after a move or a rollback. The stack arguments use short pushes when sign
extension preserves the word. One load restores the caller’s saved RSP.

The generated x86-64 word backend preserves the callee-saved registers and restores RSP on
each return. [AMD64 calling convention](https://gitlab.com/x86-psABIs/x86-64-ABI/-/blob/master/x86-64-ABI/low-level-sys-info.tex)
A fail frame is laid out as the entry's own (handler, RBP, R14, R15, with R14 at it), so every exit of the
leaf lands in the nearest handler, which takes a fail as its own and passes any other exit on. It writes
the first of a choice's alternatives in such a frame, an `all` of up to six alternatives as the list of
those that answered, and a larger `all` as a generator: each answer of its choices, ranges, lets and calls
goes to the rest of the expression once (the continuation AArch64's `emit.gen` takes) and is added through
the serve's gathered, which then makes the list. `held`, `join`, `tuple`, `pack`, `fault` and a quoted node
are asks of the walker's serve. A recipe whose own answers are more than one is suspended after each and
entered again for the next: a range, a tuple of alternatives and a walk of a tree that calls itself run so. `x64.takes?`
(`form/floor-x86.ck`) asks whether a recipe and everything it calls are of those kinds before it
is compiled, and `x64.told` gives the handle mask its arguments need.
Where a read goes past an end, a cell is empty, a division meets zero or a number grows too large,
and where a part of an operation came to nothing that way, the code answers nothing with the walker's
reason. A `need` of it fails, so the next way of a choice runs.
This holds for a `need` around a whole `if`, `let`, `seq` or `first` as for one around a single
read. A comparison comes to nothing only because a part did, so its reason is `nothing-in`; where
compiled code cannot tell which reason came last, it leaves the failing to the walker. A number
compared with a node that is none gives the call back too, and the walker faults with `kind`.
Where nothing needs the value, x86-64 code passes over one that came to nothing, as the walker
does: a step of a `seq` goes on, a condition takes the other side, a `tuple` and an `all` leave the
part out, a `need` around a `choice` asks for the next answer, and a `let` goes on when its name
holds a node or is not read again. What fails after it names its reason. A whole number that came
to nothing and is read again gives the call back. The path that passes over stands behind the
routine, so code that meets no such value runs as it did. Code that runs with no walker beside it
(`x64.alone?`) gives the call back in all of these.

An integer of up to eight bytes travels as its value. Every other argument travels as a
node handle. The low byte of the argument-count word gives the count, and the following bits
identify the positions containing handles. The return kind is 0 for an integer, 1 for a
Boolean, and 4 for a node handle. Kind 3 or a zero handle in kind 4 declines the call.
A malformed result answers nothing with reason `range`. An explicit `native` call that
the code declines answers nothing with reason `declined`. Where code that answers more than
once declines after it has given answers to an explicit `native` call, that is the fault
`declined`: with no recipe to go on with, a nothing there would end the answers as if they were
all. Where there is a recipe to go on with (a binding's implementation, code reached through a
name), code that declines, faults or fills an area ends as a decline: what it did is put back and
the recipe runs, which meets the fault or the full area itself where the walker would. The
runtime copies each local leaf into executable memory on its first use.

Before emitting AArch64 code, `emit.words-stand?` checks that each operation still
refers to the recipe its caller saw. A library that used `lt` or `f32.mul` keeps its
original binding when a later program redefines that name.

### One writer, two processors

`base.floor` writes AArch64. On x86-64 `form/cross.ck` takes the unit it wrote and writes it again, word by word.
What a word becomes is looked up by its kind (`cross.kinds`) and kept in a book, so each different word is worked out
once. A sheet holds a row for each place of the unit: which entry of the book it is, where it goes, which flags are
still read after it, how many octets it takes and where it stands. Thirteen AArch64 registers live in registers of x86-64 and
the others in the unit's frame. Flags are kept only over the words that lie between the one that sets them and the
last that reads them; a jump further down takes them along, and a jump is short where its target is near. A word of no
known kind faults and names itself, as do flags still needed over a jump back, a call, a branch that tests a register or a
place whose address is taken: the writer makes none of these, so one that appears is a mistake in it.
`ground/crossed.ck` draws programs for every kind of word, with the operands at which the two processors differ: on
arm64 the processor itself answers them, on x86-64 what `form/cross.ck` wrote does, and one expectation holds both.
One process runs them, so the order in which several see a store is not held there; an exclusive store is a locked
swap, and a store that publishes is followed by a full fence.
The float operations of `nums/f32.ck` are words of the lean writer, which writes for arm64: there `base.floor` gives the
call back for one, and on x86-64 `emit.gather` declines a unit that needs one before any of it is written.
On x86-64 `form/compile.aarch64.ck` loads `form/base.aarch64.ck` beneath itself where the program has none yet, so
`compile` binds what `base.build` writes, and a word the program binds over later does not reach the writer. A call in
which that code meets a `nothing` on the way may be handed to the recipe behind it, which answers.

### Code asks the bootstrap

The machine's `serve`, at the place of the region's head the layout's rows give it, is the address of one function of the
bootstrap that does an operation on values in hand. Code calls it as it is called itself: the
values in x0 to x5, numbers as they are and nodes as handles, x7 saying how many and which; x6
holds the operation's number.

- `quote` is the value itself, so a number comes back as its node.
- `all` is the list of those values that are something.
- `node` takes the address of thirty-two bytes and answers the node whose id they are, or
  faults `no-node`. So code names a node by what it is and not by where one run keeps it.
- `gathered` with no value says, as a number, where the gathering of answers stands; with one
  value it adds that value, if it is something. `list` with that number answers the list of
  what was added since. What code gathered and did not take is given back when it returns.
- `note` and `hold` write the cell at once, and what the cell held is kept beside it, in the order
  done, until the code answers, so code reads its own notes and holds. When the code declines the
  cells, the bindings made and the rooms taken are put back, since the walker then runs the call
  again and does them itself: what code did is done once. A call that answers writes the notes and
  the holds as the walker would have, a hold on the cells' trail where a choice is open or the
  function is suspended. A host call, a `file` that sends or writes, and an area written by `store`
  or `cas` cannot be put back: code with a recipe to fall back on declines before the host call and
  the file, and the walker does them. A recipe that reaches such a store and can decline behind it gets
  no code (`store-made-twice`, `emit.twice`), and those it is compiled beside keep theirs. A writer of code
  that no walker runs again, a leaf C or `native` calls by itself, notes the empty list for `emit.walker-behind`.
- 248 is a mark where a path code may leave begins (0: the answer is a number to give back), and
  the path left (that number): the cells, the bindings and the rooms made since are put back as a fail
  to the walker's choice point puts them back, and the notes stand. Code asks it at the next
  alternative of a choice, the next integer of a range, the end of an `all` and the else of an `if`
  whose condition marks, only where what is searched marks. Called by a leaf the walker runs for itself
  it does nothing.
- 249 answers the node of a blueprint and the parts after it, as `join` answers of their list, with
  no list made. A recipe that gathers two to five of its arguments only to join them (`(all (choice a b))`,
  its count needed, then joined) is compiled to this ask, where the walker makes the list.
- 252 gives back the nodes code made where it leaves a path, with the walker's own giving back
  (What a fail gives back, below). Its value is a mark, the nodes' count and above it where the
  gathering of answers stood, which the loop takes once, where it begins, and never moves. x0 answers what
  stands above the mark, as a weight (nodes, children and a quarter of the bytes of leaves), and x1 what
  the look walked beside nodes; neither lets the loop wait for more than half of the bytes left, or, where
  that is less, for a thirty-second of what stands above the mark: close to a limit the looks stay few. From both the loop
  makes the weight at which it asks again: what stands now, half of what stands above the mark, what
  was walked beside it, and one allowance (`emit.turn-more`). So a look is paid by what was made since the last one, and
  a loop leaves no more than one allowance and that half, however many turns it takes. Where a loop inside has just looked at
  most of what stands above the mark, the outer one does not look at it again: the last wide look keeps its range and
  is trusted for half of the weight it left standing, spent by whatever is made after it. A look inside that range
  neither stretches it nor renews that trust, and close to a limit nothing is let past. Beside what a fail keeps it
  keeps what was gathered, the values of the calls code has not made yet (ask 253) and the places
  of its frames that a running self tail call holds, which the loop links at the member part's
  `roots`, and they move with their nodes; nothing older than where this call of code began, or last noted, is given back.
  Code asks it at the next alternative of a choice, the next integer of a range, the end of an
  `all`, the next round of such a loop and before the next call taken (ask 253). x86_64 code asks it at the next
  round of a self tail call and the next integer of a range it gathers. Of what a path that goes on
  wrote again, each cell keeps its last note and its last hold after that. What the loops of the outermost call of code still
  leave is given back when it answers. Where
  the path is also marked it is left first (ask 248), so what it bound goes with its nodes. A function that fits even the
  widest frame only without the places for the marks gives nothing back, nor does a suspended function entered again, nor code a member
  of a named substrate runs where no choice is open and nothing it holds is working, since what
  code makes there is settled at once. A call
  that declines and leaves no note, binding or hold behind has its nodes given back before the
  walker runs it, where no code stands above it.
- 253 keeps the calls a recipe that calls itself more than once has still to make, outside the
  nodes, in the area `pending`. x0 and x1 name two places of the caller's frame, each the top of a
  chain of blocks (0 for none), x2 counts values and x3 says what: 0 writes the x2 values from x1
  on as a block on the chain at x0, and answers 1 where it cannot (more than 127 values, a value
  that is none or no handle); 1 takes the top block of the chain at x0 into the places from x1 on;
  2 puts the chain at x1 onto the chain at x0, the last written first; 3 gives both chains up. A
  walker's recipe that makes such calls makes no node for them either. The blocks of a call of code
  are given up when it returns, declines or faults; a suspended function keeps its own with it.
- Any operation that works on values alone is itself: the parts of a node, building one,
  arithmetic, cells, the encoding. Control and the calling of recipes are not, and asking for
  them is the fault `kind`.

With 256 added to the operation the answer is asked as a number: x1 is 0 with the number in x0,
2 when the answer is nothing, 3 when it is a node that is no number. Otherwise x1 is 4 and x0
the handle, none for nothing. When the operation faults, the fault is the program's and the call
does not return: the walker goes on from the fault. So code reads and builds nodes without
knowing how the store is laid out, and what it gets is what the walker would have got.

## Faults the walker names

`arity` (wrong number of children), `arg` (no such argument), `no-recipe` (`self` outside a
recipe), `not-a-recipe` (calling something else), `kind` (an operand of the wrong kind),
`irreversible` (a call of the host while a choice is open), and `crash`: the processor faulted
inside a code leaf or a host function a program called. A bad address, an instruction that is
none, a recursion in machine code that runs off its stack: each is a fault like the others,
caught by `recover` and seen by `outcome`, and the run goes on (`ground/crash-is-a-fault.ck`). A
fault of the processor anywhere else, in the bootstrap's own code, ends the process.
When a bound recipe has a faster implementation, a processor fault in that speculative
call follows the same rollback as a decline. The walker gets the original arguments.
An explicit native call still reports `crash`, even when inlined, so recovery cannot
replay that call.

`full` is the fault of an area of the region that has no room for what is asked of it; its reason
is `(list "full" name)`, the area's name beside it. The answer line of a run that ended so says how many the area held
as well, `(list "full" name n)`, printed in the allowance's spare. All areas draw on the run's host memory allowance (see `spec/framebuffer.md`). Where a `recover` catches a fault, the frames,
the gathered values, the activations and the choices of the body that faulted are given back, and
the handler takes the frame of the `recover` itself, so the program goes on in the room it had
(`ground/full-is-a-fault.ck` asks a thousand calls deep for a room larger than memory, twice, and
finds its frames given back; `ground/loop-in-place.ck` catches a thousand faults in a loop and
holds as many frames as after one). A recover gives back no nodes, since the cells, bindings and
rooms of the body that faulted still stand: a store that is full stays full until a fail returns
past where its nodes were made, and what catches that fault can do little.

## Entries 53 to 63: the floor's own records

Everything the floor keeps in memory is a record whose first word is one of these entries
(`spec/framebuffer.md`). They are data: a composite under one of them answers itself.

| N | name | a record of this kind is |
| --- | --- | --- |
| 53 | framebuffer | the head of the shared region |
| 54 | area | one table of the region: what its records are, how many, where |
| 55 | machine | the walker's registers |
| 56 | node | the kind of the node table; each record in it starts with that node's own blueprint |
| 57 | frame | a continuation: what to do with the answer now being computed |
| 58 | link | one gathered value and the link before it |
| 59 | activation | a running recipe and where its arguments are |
| 60 | choice-point | an open choice, its next option and the marks it returns to |
| 61 | gathered | one answer collected by `all` |
| 62 | word-table | a table of 32-bit words: handles or counts |
| 63 | byte-table | a table of bytes |
| 72 | binding | one entry and the implementation that runs it |
| 126 | substrate | the head of the substrate the node table lies in |
| 127 | lane | one lane of the substrate: whose it is, how far its nodes are made and settled, and what it charged |

The table of code leaves that have a runnable copy uses entry 52.

## Entries 64 to 70: a node's parts

With these a program reaches everything `spec/node-encoding.md` says a node is: its blueprint,
whether it is a leaf, and its bytes or its children. Each evaluates its children first, in order.
A number here is an `int` leaf; positions count from 0.

| N | name | children | what it does |
| --- | --- | --- | --- |
| 64 | blueprint | x | answers x's blueprint; for the root, nothing with the reason `root` |
| 65 | count | x | how many bytes a leaf has, or how many children a composite has |
| 66 | child | x, k, optional s | child k of the composite x; with s, a field: x must be a record whose blueprint is s |
| 67 | byte | x, k | byte k of the leaf x, as a number from 0 to 255 |
| 68 | leaf | x | yes if x is a leaf, no if it is a composite |
| 69 | pack | b, l | the leaf with blueprint b whose bytes are those the elements of the list l give, in order |
| 70 | join | b, l | the composite with blueprint b whose children are the children of the list l |

- `child` and `byte` answer nothing with the reason `range` when k is below 0 or not below the
  count. So does `pack` when a number in the list is outside 0 to 255.
- An element of the list `pack` takes is a number, which gives its one byte, or a leaf that is no number, which gives all of
  its bytes; so bytes already in leaves are joined without a node or a list for each (`ground/code-or-walker.ck`). A composite,
  or an `int` of more than eight bytes, is the fault `kind`.
- A field `(child x k s)` faults instead, as `nums.member-access` does: with
  `(list e.member-shape s b)` when x's blueprint b is not s, and with `(list e.member-index s k)`
  when x is a leaf or k is outside it; a part that is nothing is left out of the reason.
- `pack` and `join` make the one node with that content: building a node that exists answers that
  same node, and `pack` under the root answers the catalogue entry of that number.
- A build the encoding refuses answers nothing, and the reason is the refusal's word from section 7
  of `spec/node-encoding.md`: `(pack #3 l)` with l holding 1 and 0 answers nothing with `minimal`.
- A node a program builds is stamped with the `pack` or `join` node that built it, as every record
  is with its writer (`spec/framebuffer.md`).
- An argument that is nothing answers nothing with the reason `nothing-in`. `child` on a leaf,
  `byte` on a composite, a position that is not an `int`, and an l that is not a list are the
  fault `kind`.

A list is built with `all`. The recipe below answers byte i of x and, when the program fails back
into it, each byte after it; `(all (call it x 0))` is the list of x's bytes. It is shown with the
names the observer prints; on file it is the canonical print:

```
(recipe (seq (need (lt (arg 1) (count (arg 0))))
             (choice (byte (arg 0) (arg 1))
                     (call (self) (arg 0) (add (arg 1) 1)))))
```

`ground/rebuild.ck` takes a nested node apart to its bytes with two such recipes and builds it
again; the answer is the node it was given. `ground/nat-rule.ck` is the first rule of the encoding
kept as nodes: given candidate bytes it answers the `nat` leaf they are, or the word `minimal`.

## Entry 71: an operation's implementation

`(bind e i)` gives e the implementation i and answers yes. From then on i runs wherever e would
have.

- **e is any operation, an entry with no meaning yet, or a recipe.** Control operations included.
  A bound recipe is replaced wherever it is called, so one recipe can be swapped for a tracked or
  a compiled version and back. Only data entries keep their meaning.
- **i says how it wants to be used.** A `recipe` is called with the children's answers. A `lazy`
  (entry 75, shaped like a recipe) is given the node itself, unevaluated, and so can stand for a
  control operation. A code leaf is called with the answers, numbers as they are and any other
  value as its handle (Native code, above). It may decline; then what lies beneath it runs, so
  code takes the cases it is sure of and leaves the rest. A recipe's call that its code declined runs
  wholly on the bindings beneath that code. A
  leaf of any other blueprint is run by whatever that blueprint is bound to, which is how a new
  kind of implementation, another processor or a table, comes in without a change to the bootstrap.
  A `lazy` bound while a node's children are already being evaluated leaves that node to what
  lies beneath it: it takes nodes, and there are only answers (`ground/bound-in-flight.ck`).
- **`(step x)`** evaluates the node x where the step stands, with that place's arguments,
  whoever computed x (`ground/step-stands-here.ck`).
- **`(up x)` and `(base x)`** (entries 73, 74) evaluate the node x where the user of the
  implementation stands, with its arguments and in its cut scope, from however deep inside the
  implementation they are used. The user is whoever stands at the node a `lazy` or a step was
  given; a recipe called with answers has no user of its own and passes on its caller's
  (`ground/user-kept.ck`). For a tail `up`, including direct forwarding of its argument,
  the AArch64 leaf returns the expression with kind 11. The engine evaluates it with the
  user’s bindings and cut scope, retaining alternatives. Under `base` the node's own entry means what it meant
  beneath this binding, and everything inside it is as the user sees it: a `lazy` that records
  something and ends in `(base (arg 0))` adds a diagnostic to every use of an operation. A
  `lazy` that needs a child's answer runs the child once with `up`, binds it in a `let` that
  stands under no choice of the `lazy`'s own, and hands what lies beneath a node built from
  the answer, quoted: testing `(up child)` in a condition and then calling `(base (arg 0))`
  would run the child twice and keep only its first answer. The binding of `has-target` in
  `host/metal-bind.ck` is written so, and `ground/metal-holds.ck` holds it: a value that
  counts is counted once, and a choice of three targets gives three answers.
- **An implementation runs on the bindings beneath its own.** Inside i, and inside whatever i
  calls, e means what it meant before this binding. So a new `add` can use the `add` it replaces,
  and `add` and `sub` can each be written with the other.
- **Bindings made together are one layer.** `(layer x)`, entry 86, evaluates x, and every binding
  x made then runs on all of them: its implementation sees itself and the others by name, with
  what was bound before the layer beneath. This is how a set of definitions that call each other
  is written; a single `bind` outside a layer keeps meaning what it meant before.
- **A second binding says that it is meant.** In one load a binding over one that stands is one of
  three: the same line read again; an implementation that runs on the one beneath it (it names its
  own entry or `base`, outside a layer); or one over a stand-in, which binds only where nothing
  stands and notes `(list nums.stands-in e)` (a word, so an image that packs it stays free of text), as `nums/templates.ck` does for the package written after
  it. Any other, an entry given two meanings, is named by `ground/code-hands-answers.ck`, which steps
  what the seed's start, the stage, `form/walk.ck`, the lens and the query's libraries step.
- **A binding is undone like anything else.** A fail that returns to a choice entered before the
  binding takes the binding away.
- **A binding is a record in the region** (`spec/framebuffer.md`): the entry, the implementation,
  and the `bind` node that wrote it. The observer lists them, newest first: what runs, and for
  what.
- `./ck run F B..` evaluates each B first and leaves its bindings in place for F.

### The operations in form

Each file under `form/` is one `bind` node.

| entry | in form | as AArch64 code |
| --- | --- | --- |
| 46 add | `form/add.ck`: a minus (0 minus b) | `form/add.aarch64.ck` |
| 47 sub | `form/sub.ck`: a plus (b times -1) | `form/sub.aarch64.ck` |
| 48 mul | `form/mul.ck`: a added b times, by recursion | `form/mul.aarch64.ck` |
| 50 lt | `form/lt.ck`: when the signs differ, whether a is negative; otherwise whether a minus b is | `form/lt.aarch64.ck` |

`lt` in form reads the sign from the encoding: a byte from 128 up is an `int` leaf of two bytes, so
a number is negative when `(count (byte d last))` is 2. Each code version is one leaf bound
directly: it computes, and says in its second result whether the answer is a number, a yes or no,
or out of range.

The whole of `spec/node-encoding.md` is written in form as well. `form/read.ck` and
`form/print.ck` are entries 76 and 77, the reader and the printer of the canonical print, which
the bootstrap no longer holds: the
reader goes through the text once, numbers each node it opens, checks each leaf's bytes itself
and names the first rule broken; the printer numbers what it opens and writes `^k` for what it
has closed. `form/id.ck` is entries 78 and 87: SHA-256 written over the bits of integers, the
canonical bytes of a node, and the id as the one of the other, kept once computed.
On AArch64 the seed and the running compiler both take `digest.vector` of `form/digest.aarch64.ck`, which
hashes whole blocks with the SHA-256 instructions; `make check-native` holds that the seed's leaf is that one.
On x86-64 the seed and the running compiler both use `form/digest.x86-64.ck`.
It puts a guarded loop before the scalar `digest.blocks` routine. The loop
checks the text bounds and CPU support for SSSE3, SSE4.1 and SHA. It reads
whole blocks in big-endian word order, keeps the state in ABEF and CDGH
vectors, and uses the same round constants as `digest.k`. The scalar routine
handles unsupported processors. Both paths share initialization, padding
and output. `make check-live` compares their answers at block and padding
boundaries and checks file digests against shasum.
`form/decode.ck` is entry 88, the reader of bytes: it holds every node whose id it has computed
and names the first rule a node's bytes break. With all five bound, the 142 vectors hold, ids
among them; with the reader bound, the lens shows and reads every file here (`make ground-files`), and with the
reader and the printer bound every ground program ends as it does on the bootstrap's own (`ground/encoding-in-form.ck`).

Every operation can be replaced. `ground/` shows the
kinds of swap: a diagnostic on `choice` (`traced-choice.ck`), one recipe tracked on every call and
then released (`tracked-recipe.ck`), a control operation brought into being (`invented-control.ck`),
a `cut` handed through a helper recipe to the program that used it, which stops at a running
`outcome` (`cut-through.ck`), and a new
kind of implementation (`new-kind.ck`).

## Entries 76 to 80: what the bootstrap does for itself

What the commands of `ck` do is also an operation, so a program can do it, and it can be replaced
like any other.

| N | name | children | what it does |
| --- | --- | --- | --- |
| 76 | read | t | the node leaf t stores as records (`spec/node-encoding.md`, section 8); refused bytes answer nothing with the refusal's word, `syntax` for bytes that are not records |
| 77 | print | x | a text leaf holding x's canonical print: `form/print.ck`'s; unbound, the fault `unbound` |
| 78 | id | x, optionally `bytes` or `file` | a bytes leaf holding x's content id; given `bytes`, the SHA-256 of the leaf x's own bytes, hashed by the compiled leaf in the cell of id (on AArch64 the leaf of the SHA-256 instructions, `form/digest.aarch64.ck`); given `file`, the SHA-256 of the file whose path is the leaf x, read in pieces of 1 MiB through the same leaf (its state stays in the leaf's scratch, and the last piece pads with the length of the whole), so a file of any size is hashed in the room of one piece; nothing with `no-file` when it cannot be read, or when its device, inode, size or either time moved while it was read. With `host-target` as the subject it hashes the executable after matching the file signature from process startup. With a pair of an open descriptor and a prefix length in place of a path, it hashes the same file with that many leading bytes treated as zero, bypassing the path cache and preserving the file offset. The path answer is kept by those five, to the nanosecond: in the process, and as a file of its own named by them in the folder `region/rest.ck` chooses (`digests` in the user's cache, or `CK_DIGESTS`), marked when used and held to 1 MB by taking away those used longest ago, so a file is hashed once a machine while it stands as it was. A start that asks it is not saved |
| 79 | file | p, optional r | a bytes leaf holding the file whose path is the bytes of leaf p; nothing with `no-file` when it cannot be read. With a list of two whole numbers, `(file p (list at n))` answers the n bytes of the file from byte at, fewer past its end, read in place rather than whole (a model's header without its weights); the path is asked again for each piece, so a file put in its place is read anew. A descriptor the run was given, `/dev/stdin` or `/dev/fd/0` to `/dev/fd/9`, is asked of the descriptor itself: Darwin answers a stat of a pipe's name `EBADF` now and then while other processes read theirs. For a stream, use offset zero to take up to n bytes, as in `participant/random.ck`. With r, p names a stream socket of this host (a unix socket): the bytes of leaf r are written to it whole, and the answer is what the peer sends until it ends, read as a file is; nothing with `no-file` when no peer answers there. With a whole number of seconds after r, `(file p r seconds)`, a peer that has not taken the request and ended its answer by then has not answered: nothing with `no-answer`. A framed request can use `(file p r seconds yes)` to keep the write side open until the response ends. This lets a peer distinguish a complete HTTP request from a client disconnect. It is the door to a local peer, such as the shared model server, and nothing else of the network. On Windows a peer at a drive-letter path listens on a Win32 socket, which the bootstrap does not speak: `translation/http.ck` asks it through the Winsock client `host/winsock.ck`. With r and the word `store`, `(file p r store)`, the bytes of leaf r are written whole to a name of their own in the folder of p, which is then renamed to p, so no reader sees half of it; it answers `yes`, or nothing with `no-file` when it cannot be written. A start that asks a peer, reads a piece of a file or writes a file is not saved |
| 80 | clock | | nanoseconds on a clock that only moves forward |

Text comes in through `file`, which reads the standard input under its usual path, and goes out
at the end of a run: `./ck text F` runs F as `./ck run F` does and writes an answer that is a
leaf as its own bytes. Nothing is written while a program runs, so nothing written needs undoing.
After the program ends, `ck run` reads `form/print.ck` beside the executable and prints the answer
in the same region. The root activation sees no program bindings. In that scope the AArch64
printer enters its compiled recipe directly at table entry zero, and the x86-64 printer enters
the leaf `x64.floor` wrote. In a running program each keeps the binding checks. A copy of `ck`
takes the printer with it.

`ground/runs-a-file.ck` reads a program from a file, reads its records into a node and runs it: what
`ck run` does, written in form. `ground/ab-trial.ck` offers six entries a new recipe each
(`form/ab.ck`), runs both on the same calls and compares every answer, and keeps the candidate that answered
the same and walked fewer steps: a measure the clock and the machine's load do not move.

## Entry 81: the step

| N | name | children | what it does |
| --- | --- | --- | --- |
| 81 | step | x | evaluates x, then evaluates the node x answered, where this node stands |

Evaluating one node is the walker's step, and the step is an entry like the others. Used, it lets
a program run a node it holds. Bound, its implementation is given **every** node that is about to
be evaluated, leaves and data included, before the walker looks at it. An evaluator that traces,
that compiles, or that runs elsewhere is then one more implementation in the same table.

- **The newest binding that applies to a node runs it**: the one for its blueprint, or the step's.
  A step bound after an operation's binding is asked first for that operation's nodes.
- **A `lazy` or a `recipe` gets the node as its one argument.** `(base (arg 0))` hands it to what
  lies beneath: an earlier step, a binding of its blueprint, or the bootstrap's walker. The node's
  children are evaluated as the user sees them, so the step meets each of them in turn.
- **An AArch64 code leaf gets the node's handle in x0 and the number of the activation it stands in in
  x1**, and reads what it needs from the region, whose address every call of code carries in x6
  (`spec/framebuffer.md`). Returning kind 10 with that same handle asks for `(base $0)`.
  Its effects stand and evaluation continues in the user's activation beneath this step.
  Only a step given its node can do this. A different handle gives `range`. Kind 3 still
  records a decline and puts the attempted call back.
- **The implementation itself runs on the bindings beneath it**, so it is not given its own nodes.

In `ground/step-in-form.ck` a step reads every 2 as 3, inside the recipes the program calls too,
so the recursion answers 32; a fail takes the step away and it answers 55 again. In
`ground/step-in-code.ck` the native step reads each node's record and answers leaves.
It delegates composites to a Form step that supplies the recursion depth and would replace
any leaf it saw with the word "form". The ground program checks the answer and that the
decline table did not grow. It collects the generated code before installing the two steps
so the generator's own binding ends before the test begins.
`form/step.traced.ck`, which leaves a mark for every node evaluated and changes no answer, and
`form/step.leaf.aarch64.ck` are bindings for `ck run`.

## Entry 82: an outcome, observed

| N | name | children | what it does |
| --- | --- | --- | --- |
| 82 | outcome | x | evaluates x to its first outcome and answers it as a list of a word and a node |
| 82 | outcome | x, capacity | gathers deliveries up to a literal nonnegative integer capacity |
| 82 | outcome | x, capacity, repeats | returns one bounded result per invocation in order |

The bounded forms keep a completed search as the list of its answers. An
empty list means no deliveries. A fault or the first excess answer closes
the invocation with `(outcome tag reason prefix)` as data. The tag is
`fault` with the original reason or `full` with the capacity. The prefix
contains only accepted answers. A handler inside the search can resume it
without losing deliveries already seen. Unfinished inner collections stay
private. Each invocation rolls back like a separate outcome. The literal
repeat count fits an unsigned 32-bit word. Zero runs nothing.

The following describes the single-argument form.

The answer is `node` and x's answer, `nothing` and the reason, or `fault` and the reason: what
`ck run` prints, as a node a program can hold and compare. Everything x did is undone as by a
fail, a binding it made included, and the nodes it made are given back; only the outcome, the
nodes it names and what no fail undoes remain (What a fail gives back, below). A `cut` inside
x does not reach outside it, not even one run in the cut scope of the recipe that called x, and
a `recover` inside x still catches first.

So a program can run another and judge how it ended. `ground/check.ck` does that for every
program under `ground/`: it reads `ground/expect.ck`, a list of each program's path and expected
outcome, runs each one, and answers the list of those that ended otherwise, which is empty when
all is well. A row can name the ABIs that execute its witness and give an alternative
witness and expected outcome for another ABI. `ground/for-host.ck` picks the first applicable
row. This lets the native-code and substrate checks use the emitter for the running CPU.
The programs it runs meet in one process, so a name one binds stays for the next. Before any
answer it reads every program it will run and faults `(list "one name bound by two programs" e
a b)` when two of them bind an entry e that is neither bound nor an operation when they meet.
A ground's own names are words the lexicon numbers (`make mint NAMES=ground.square`), not
numbers chosen by hand; `saved("bare-names-by-file")` over `ground/*.ck` names a program that binds one,
and `make ground-together` holds that it names none.
A start noting `"grounds"`, a list of paths or rows, runs only those.
`ground/observe.ck` answers the same list filled with what the programs do now: the
node to store when an expected outcome is meant to change.

## Entries 87 and 88: the encoding as operations

| N | name | children | what it does |
| --- | --- | --- | --- |
| 87 | encode | x | a bytes leaf holding x's canonical bytes (`spec/node-encoding.md`, section 2) |
| 88 | decode | b | the node the bytes of leaf b are; refused bytes answer nothing with the refusal's word, and bytes that name a node the run no longer holds answer nothing with `unknown`: the ids that `encode` or `id` asked keep none of those nodes |

With `read`, `print` and `id` these are the whole of what the encoding's page fixes, so what the
bootstrap once did as commands is written in form:

- **The conformance check.** `ground/vectors.ck` reads the vectors, a list in
  `spec/node-vectors.ck`, and answers those the reader does not hold: for a good vector that its
  print reads to those bytes and that id, prints back unchanged and decodes to the same node; for
  a bad one that it is refused with the word the page names. It faults if it finds no vectors.
- **Ice.** `ice/ice.ck` binds `ice.freeze`, which answers a bytes leaf holding a node and
  everything under it, each node once and children before parents, every record four bytes of
  length and the canonical bytes; and `ice.thaw`, which decodes such bytes record by record and
  answers the last node, including `no`. A header without a record yields the `short` fault.
  `ice/freeze.ck` and `ice/thaw.ck` run them on standard input. A file
  frozen by one process thaws in another to the same node.

`ck` itself has two commands, `run` and `text`. Everything else is a program they run.

## Entries 89 to 91: cells and their trail

| N | name | children | what it does |
| --- | --- | --- | --- |
| 89 | hold | k, v | the cell k now holds the node v; answers v |
| 90 | held | k | the node the cell k holds; nothing with the reason `empty` when it holds none |
| 91 | trail | | data: the kind of a trail record |

A cell is where a program keeps something it will change. Any node is a cell. Its shape distinguishes
one use from another. The lens stores the lexicon row for `add` in the cell `(tuple lens.find "add")`.
Holding costs one write.

**A change to a cell is undone like everything else.** While a choice is open, what a cell held
before each change goes on the trail, and a fail that returns to that choice puts it back; so do
the end of an `all` and of an `outcome`. A program that wants to try something, look at the
result and leave no trace wraps it in `outcome`. With no choice open there is nothing to return
to and nothing is kept on the trail. A note, and a note written by code, go on the trail as kept
while a choice is open: a fail back past them leaves them standing, even where the same cell was
held since, and keeps what they hold.

What follows from that: a table built inside an option is gone when the option fails. A table
meant to last is built before the choices that will use it, as the lens indexes its words when
it loads. `ground/cells.ck` runs each kind of undo.

### What a fail gives back

Code that answers more than once leaves a choice too: a function `base.floor` writes for such a
recipe is kept, with its frame and the calls it has not made, in the area `suspended` at each
answer, and a fail back to that choice enters it again, to its next answer or its fail. When it declines after an answer, the
walker runs the recipe from its start and passes over the answers already given. That walk must meet what the first run met. Holds,
bindings, rooms and host calls are put back or passed over; a note stands. A generator that can write notes keeps a journal across answers.
If it declines, replay begins with the cell values from the start of the search.
The resume entry receives the original frame address, saved top and byte length. It checks the exact
span against the stack floor and restores the frames once before returning to generated code.

A replacement in the frame cell runs only on its target processor. If it targets another
processor or declines before taking a step, evaluation uses the bootstrap walker and returns
use the seeded return leaf. Invalid return frames still stop execution.

A choice point marks where the nodes, their parts, what was gathered and the rooms stood when it
was made. A fail that returns to it gives back every node made since, as a machine for a
backtracking language gives back its heap, except what no fail undoes and what that holds:

- what an `all` around it has gathered, the answer and the reason in hand, an outcome's answer
  and a range's numbers;
- what notes hold and the cells they hold it in, a binding with its faster form and the nodes its
  bytes name by id, and the blueprint of a room that stands;
- the blueprint, the parts and the room of anything kept.

What stands outside the nodes and names one, the bindings, the rooms and the code that was born, is
followed in one place (`outside` in `bootstrap/ck.c`), for a fail, for a loop of code and for the live
collection alike. A collection and a commit read all of these rows. A fail and a loop of code read
those that can name a node made since the mark: for each kind of row the process knows places before
which none names a node newer than one it keeps beside them, and a row written, or a writer the room
trail puts back, moves them before itself. Beside these stands the widest thing the last look can
say, that none before its place names a node made since its mark: a row that each turn writes and each
fail puts back leaves that one standing. The code that was born is read the same way. A leaf is not kept for having run: its runnable copy ends
with it, the next one takes the first place it fits, and the process claims the memory of born code
once, up to the farthest place it reached. An address kept beside a handle, as for the leaf in the
cell of node, is forgotten there, since the handle can come to name another leaf. So a program that gives
the address of its code to the host, for a signal, a callback or a thread, holds the leaf as long as
the address is in use (`thread.door` in `host/thread.ck`).

A nested range can gather several answers before walking the store again. It defers a walk
while the trail stays unchanged, the new nodes and child handles each number fewer than a
page of nodes, and the new leaf bytes occupy less than a page. A range that gathers older
nodes can give back temporary indices by the page. Every gathered value still participates
in marking and forwarding. Even when a walk is deferred, notes keep the rooms they name.
When a choice continues, its next alternative starts with the retained room extent even
if all the referenced nodes already existed. Writes since the checkpoint are still undone.

What stays moves down in the order it was made, so its handle can change: a handle kept as a
number across a fail back past where its node was made may name another node afterwards, while
its id stays the same. A node made while no choice was open, and every node that stood when the
last open choice closed, is settled (`spec/framebuffer.md`, The substrate): it lies below every
choice point's mark, so no fail gives it back or moves it; what does is said below (What is live). A kept node whose writer was given back is written by the choice that
kept it. A choice that stays open begins again from where things stand after the fail. While another
choice is open around it, a fail weighs its walk first. The outer choice starts the accounting
at its own mark. Each new node pays for walking two. A walk costs the span from the choice
mark to the top. Live collection does not spend a choice’s budget. When nested choices close one
after the other, what the inner ones kept is not walked once for each, and what a program throws
away pays for its own giving back. The area
`gives` counts the times nodes were given back and names the choice, the mark and the top of the
last time. Its `visited` counter sums the spans of choice walks, so live collection
cannot hide an intervening walk (`spec/framebuffer.md`). `ground/gives-back.ck` runs forty thousand outcomes of 64
lists each, more nodes than the area holds, and ends with a note made in a failed branch, the
answers gathered, an outcome's answer, a node made before the outcomes at its own handle and the
lane's settled watermark where it stood before them while they ran. Once they close, the watermark
is past their answer, which keeps its handle through the fails after it, and a note made after a
hold on a key that the fail moves onto a page of cells not used before still stands.

The store comparison counts nested choices on their own and inside a shared search.
The standalone run checks the walk against the nodes the choices keep. Under the shared
fence, the count includes work from the enclosing search. The deeper case must walk
fewer nodes than there are distinct pairs of levels.

### What is live

A run with no choice open has no fail to give its nodes back, and one under a choice may make far
more than the fail will find, so the store gives back what is not live. Between two steps of the
program's own run, with no code running, a node
can be reached only by what the run holds: the node being evaluated, the answer and the reason, the
frames, links, activations and arguments, every binding with its entry, its faster form and the
nodes that form's bytes name by id, every cell that holds a node and the cell's key, the calls
`after` holds back, the rooms' blueprints and the files read. A node whose id was asked for is not held for it:
an id names a node while something else holds it (`spec/node-encoding.md`, section 3). When this lane reaches its reclamation threshold, the
walker gives back unreachable nodes as it would on a fail: what stays moves
down in the order it was made, with its parts, its cell, its bindings and its id, everything the
run holds is forwarded onto where it lies, and the settled indexes are made again from the nodes
that stand: a process alone takes the given-back nodes out of them and puts the moved ones in. So a loop that counts, with no choice open, runs in the room of what it holds and
twice that, however far it counts. The first interval normally lets the node count double.
After that, private walkers collect at half growth and shared walkers keep the doubling
interval. When the fence checks native answers, growth thresholds are one eighth for a
private walker and one quarter for a shared walker from the start.
With a choice open, the private walker waits for that fraction of the collectible range above
the newest choice, up to half. Shared walkers wait for half and settle without moving nodes
when consuming a numeric handle through `at`.
An explicit `CK_LIVE` sets the interval for either case. Under memory pressure it shortens using
the remaining process allowance and the average bytes already charged per node. The area `gives` counts it with the fails, and names the node
that was running, the floor and the top. `CK_LIVE` sets how much the nodes grow between two
givings back: `CK_LIVE=16` gives back at every sixteenth, which moves the nodes far more often
and is how a holder the forwarding misses is found, and `CK_LIVE=0` never gives back this way,
which is the engine to compare against. A program's answer is the same at every setting.

Three things stay where they are. A private walker protects the completed part of the start
and collects temporary nodes while loading each new file, normally when the node
population grows by an eighth. The program keeps the completed start below its collection floor.
`handle` lifts the floor above the node it is asked of, so a handle kept as a number names the same
node afterwards: the head keeps the highest handle given, by the walker or by code, and each giving
back starts above it. A loop of code gives back from above that handle too, so one that
takes a handle of a node it made in each turn gives nothing back. So that the floor lifts over nothing but what the run holds, a lone process asked a
handle with no choice open gives back first what was made since the floor or the last giving back
when the requested node can still move. A node below the floor or at or below a handle already handed
out can be numbered immediately. Ordinary collection still runs as the working store grows. A handle asked under a choice lifts the floor past
what was made before the choice opened, which only a giving back made before then reaches, so from
the first such handle on, a step with no choice open gives back each 4096 nodes made, and past an
eighth of the allowance each 256. A file of the start that takes such a handle leaves no mark on
the program: with the program its own floor begins, above every handle given before it. An early collection without memory pressure can start at the
end of the last collection. Older nodes keep their places and their cells still supply roots.
The ordinary collection deadline stays in force, and pressure brings the full working set back
into scope. A run that keeps a handle of each node it makes gives nothing
back. A member
of a named substrate gives back what it has not settled: what a walked step of its program makes is
working, its own, until it is collected like this and what stands is settled, or until a number or a
leaf needs it settled (`handle`, `at`, `native`), or the run ends. It is collected first there with
256 or more nodes working, and with any once an eighth of the substrate's allowance is charged and
the lane holds 4096 nodes; a member that has made fewer settles them, since collecting before every
native call makes a short member slow enough that one watching another acts late. What a member has settled is every member's and stays, so `handle` lifts no
floor there. A number
read out of the region with `peek`, and not given by `handle`, names a place for the step it was
read in and no longer, as it always did across a fail. While a choice is open only what was made
since the newest choice's mark is given back, and the trail and the open choices are forwarded
with the rest, so a fail puts back what it would have. What lies below that mark stays until the
choice closes, so the store gives back at a step where at least half of what lies above the floor
lies above the newest mark, not inside a `tuple` whose mark is a few nodes down. A run that asks the
id of everything it makes keeps nothing for that: `ground/store-bounded.ck` counts 400,000 rounds of
`(count (id (tuple n acc m)))` under 64 MiB (a store that kept each id faults "full ids" between 100,000 and 200,000 rounds), and `ground/compiles-a-recipe.ck` the same, compiled.
`ground/store-bounded.ck` counts 1,500,000 rounds under an allowance of 64 MiB, takes a handle
every 2000 rounds through 400,000 more, outside and inside a `tuple`, which fill that allowance if
a handle keeps what was made before it, and finds the nodes
in use within twice what stood before the count, and finds a binding, the frames of a recursion 200
deep, a cell and a note by keys made again, a handle kept as a number, an id and a recovered fault
as they were. Under each alternative of an `all` it loops 150,000 rounds within twice what stood
when the alternative began, and a cell written under a choice that then fails has its earlier
value back.

## Entries 92 and 93: what is seen of a run, and a binding released

| N | name | children | what it does |
| --- | --- | --- | --- |
| 92 | note | k, v | the cell k now holds v, and no fail undoes it; answers v |
| 93 | unbind | e | takes away e's newest binding and answers yes, or answers no when it has none |

A note is for what is observed about a run and is no part of it: a count of calls is true
whether or not the path that made them was kept. `held` reads it like any cell. `unbind` uncovers
the binding beneath, or the bootstrap's own code, and a fail restores what it took away. Mind
that `all`, and so `(tuple ..)`, fails between its answers: a binding or an unbinding made inside
one of them is gone before the next.

Code follows the words it was written over. A writer asks for each of them in the two-part form
`(bound word owner)`; the seeded words count as asked for from the start. When such a word comes to
mean something else, by a binding, a release, a fail that takes either back or the end of a layer,
the code written since it was asked for is taken from every binding that sees the change, and the
recipe answers. A call that is inside code then, or suspended between two of its answers, goes on
in the walker. A fail that takes a release back does not bring the code back.
Code bound from outside that holds a word of the program, and code of the program that holds one from
outside, hold the newest. Where that word has an older meaning too, a caller that does not see the
newest is answered by the recipe. Code a program keeps and attaches itself, or binds as what a word
means, is vouched for by that program: nothing is taken from it.

With these a run can watch itself and change what runs it. In `form/heat.ck`, `heat.watch`
puts a `lazy` on `call`. It evaluates the target once and counts calls until the policy
chooses whether to compile the recipe. For compiled self-recursion the watcher lets the
caller evaluate each argument, including any nested calls. If the same code and watcher
are still in place, it steps off `call` for the native invocation and returns on an answer
or fault. Other bindings keep their usual checks. A fail restores the binding by undo.

`ground/warms-itself.ck` checks the answers, the observations, the absence of native
declines and the eventual release of the watcher while a third recursion waits for retry.

## Entries 94 to 96: the region, read by a program

| N | name | children | what it does |
| --- | --- | --- | --- |
| 94 | peek | o, n | a bytes leaf holding n bytes of the region from byte o; nothing with `range` outside it or on the page kept under the stack |
| 95 | handle | x | the number of x's place in the node table |
| 96 | at | h | the node at that place; nothing with `range` when there is none; the fault `irreversible` when another member settled it after this search began |

Diagnostics is reading the region, and these let a program do it for its own. What the bytes
mean is in `region/layout.ck`, a node (`spec/framebuffer.md`). A handle is a place in the node
table of a substrate. In a process alone that is lane 0 of a substrate inside its own region, and
the handle means nothing in another process. In a member of a named substrate (`CK_SHARE`, after
the prelude `share/all.ck`) the
handle of a settled node names that node in every member for as long as the substrate lives, so
`at` admits it: a node of the member's own lane, or one another lane has settled. While a choice
is open it admits of another lane only what was settled when the oldest open choice began; a
number that names what was settled since is the fault `irreversible`, as `host` is, and a node
found by id that was settled since is not found. `handle` of a node made under a choice gives a
number no other member can use, and one the commit may change: it forwards the node onto equal
content another member settled, or moves it down past one that was; take a handle to pass on
when no choice is open. Becoming a member makes every node the process had again in the
substrate, so a number taken as a handle before that names nothing after. A handle
means nothing in a stored node. `peek` reaches the member's region and, from the head's `share`
on, the substrate. A handle goes from one member to another through the lane's inbox:
`(share.channel-send to x)`, where `to` is a lane or a member's address, and
`(share.channel-recv)`, after `share/inbox.ck` (`spec/framebuffer.md`, The channel).

Another process's region is not read by an operation. `region/far.ck` maps it to be read only
through the host's rows (`shm_open`, `fstat`, `mmap`), refuses with `no-region` an object that
is not a framebuffer of this layout, whole, and reads its bytes with the load leaf, which may
run under an open choice where a host call may not. The region is being written while it is
read, and its writer neither knows nor waits. 97, where `look` stood, is `cas` now (entries 113 to
117 below).

## Entry 98: the host, called by name or by address

| N | name | children | what it does |
| --- | --- | --- | --- |
| 98 | host | a name, an address or a row, up to eight arguments | calls it: a name is looked up in the host, an `int` is the address itself, a `nat` is the place of a word of the region's head that holds the address; answers what it returns, as an integer |

One lookup and one raw call reach everything the host offers, the C library and a framework
alike (graph node 5.8.3). An `int` argument goes as it is; any other leaf goes as the address of
its bytes with a zero byte after them, good for the length of the call. A name the host does not
know answers nothing with the reason `no-symbol`, and so does the address 0. A call of an address
where no code lies is the fault `crash`, like a crash inside code.

The address of the host's own lookup, `dlsym`, is the word `symbol` of the region's head
(`spec/framebuffer.md`). With `symbol` bound to the place of that row as a `nat`, `(host symbol -2
name)` calls the lookup through its row, so the lookup's address is never a node, and answers
the address of the function the host knows by that name: -2 is what this host calls the default
handle, every library loaded so far, and the package `host/` holds it as a row
(`host.default-handle`) since another host has another number. So a program that holds no name
as text can still reach the host. `host.open` keeps the row so, and `ground/door-room.ck` asks
that opening the doors makes no node of an address. A place that is not a whole word inside the
head is the fault `range`. On the numeric port a first value that is an `int` or a `nat` is
called as here, and any other is, as before, a call of the entry bound to it; an `int` is run by
hand under `seed-run` (`FLOOR.md`). So `(host "memmove" …)` moves nothing in a worker's image and
answers nothing with `unbound`: a program that runs on both ports gives `(host.address-of "memmove")`
as the first value.

What the eight registers cannot carry is carried by the package `host/` (graph node 5.14.60): a
host function is a row with a slot for each value, and one machine-code leaf, the berth, lays
integers, floats, addresses and varying values where the host's calling convention wants them
and brings back the result the row names. `host/all.ck` loads it, and `host.open`, given
the `symbol` word and where the rooms lie, takes the first room for the berth. An address
slot takes an `int` as the address it is, or a text or bytes leaf of at most 127 bytes, copied
for the length of the call; each register class and the stack take eight values, a call sixteen
in all. An Objective-C message is a row too: its selector, a slot for each value after the
receiver and the selector, and the kind of its result; `host.send` lays them after the two
slots of the `objc_msgSend` row and reads a one-byte truth as yes or no.
For a structure passed by reference, the caller lays it in a room and
passes `host.room-address` of it. `host.room-bytes` answers bytes of a room as a leaf.

A result kind of `host.word-pair` or `host.float-pair` reads both result registers in
order as a list of two words or two doubles. For a structure the ABI returns in memory,
`(host.call-into row values room)` takes a `host.none` row and a room the caller has
sized and aligned for the result. AAPCS64 passes the address in x8. System V AMD64
places it before the declared arguments. The ordinary slot checks include that extra
argument. These rules apply to the result. Declare input slots according to their ABI.

The target word marks a berth busy through the call and its result reader. A nested
call uses the next idle berth. A new depth takes one room that later calls can reuse.
A fault clears the target before it reaches the caller. `ground/host-parameters.ck`
checks nested reads, cleanup on a reader fault, both register pairs and a six-double
structure with a guard word after the output.

Opening the host records the region-relative origin of room payloads. Both operations
use `host.room-offset` to locate the same bytes. `host.leaf-layout` locates immutable
payloads from the live node and byte tables. The native boundary adds the region's
current base address when it needs a pointer. Host fields and stream packets share
`host.little32`, which reads four little-endian bytes at an offset. `host.bits`
reads up to eight bytes, returns zero at the end, and gives the byte operation's
range outcome for an offset outside the leaf.
`host.run` runs a row on a resolved address. `host.prepare-call` binds the address and row
into a reusable recipe. On AArch64 and System V x86_64, named and prepared calls whose signatures fit
the direct leaf share one process-local door cell per native address. The cell carries the
address while the recipe carries its calling convention. Each bound recipe retains its own
argument count, effect declaration and result convention. Two rows for the same
address can therefore read different result types, and one row can bind two addresses.
When the cell pool is full or the ABI needs the berth, the prepared recipe uses
the berth. Boxed text and byte arguments use the original row and resolved address
for conversion. Each path observes the row's effect declaration. An open choice yields
`irreversible` outside a declared cleanup scope, but for a row whose last column,
`host.leaves-nothing`, says the call leaves nothing a fail would have to undo: `getpid`,
`getpagesize`, `getppid`, `sqrt`, `pow` and the clock run inside a search, and `getenv`, `strlen`
and `dlsym` do on an address already in hand. The fact is the row's; no caller picks it. For a pure entry already bound in the framebuffer, `host.resolve` reads the
address there on first use, even in a search. Resolving an unbound name still needs a raw
call of `dlsym`, which an open search refuses; a text value is copied by a raw `memcpy`, so a call with one is refused there too. Entry
98 carries no row and stays refused while a choice is open. Metal declares its scope in `host.guards`
and releases its temporary objects on completion, fault or failure. The door notes the guard it is in under
`host.within`; entering it again from inside is a fault, so a dispatch is not reentrant. A
program that lays the berth out by hand and runs its leaf passes no row and is not refused. The
berth's word for the function is cleared after each call, so running the berth leaf again
calls nothing and is the fault `crash`. A raw supervisor call and a store at an absolute address are refused while a choice is
open, as entry 98 is. A supervisor call records its error number under `host.supervisor`,
zero on success and −1 if no host error is available. The Darwin arm64 leaf returns errors
from the carry branch. The system call wrapper on other Unix hosts uses thread-local errno.

Bind `(host.search-open)` before testing it to observe the enclosing choice. On Darwin,
`host.spawn-wait` takes a nonempty list of text arguments starting with the executable path
and returns the raw wait status. It invokes no shell. `host.folder` returns directory entries
in host order, excluding `.` and `..`. These operations run outside a choice.


`(host.copy-spans room count)` reads ordered 24-byte descriptors from the room. Each holds
a destination address, a source address and a byte count in three 64-bit words. The caller
must supply valid native ranges. Each move uses `memmove`, so later moves see earlier
writes. The call returns the descriptor count. Zero moves do nothing and a nonempty
batch requires a closed search.

What the host does cannot be undone, so `host` is a fault, `irreversible`, while any choice is
open, inside an `all` or an `outcome` included: effects happen where nothing can fail back over
them. With no choice open a program wrote a file through `creat`, `write` and `close`, and found
the host's `getpid` equal to the pid in its own region's head. `ground/host-refused.ck` is the
refusal, by address as by name, when the ground catalogue runs it inside its search; run by
itself, by `make check-native`, it is the flow through the package `host/`. A search that must act on the world holds the act back with `after`, entry 103.

On Darwin, `host/thread.ck` runs a compiled leaf on a pthread on arm64 or x86_64.
Load it after `host/all.ck` and `host.open`. `(thread.start leaf values)` retains the
entire ordered argument list until the worker has finished. A leaf that takes the list
as one argument can be started with `(thread.start (thread.vector leaf) values)`.
Scalar leaves receive the first six positions in the native value ABI. Machine-word
integers travel directly and the argument mask identifies positions holding node handles.
The count byte is the arity through six and is seven for a longer frame. A worker can
ask its store door for `arg` with zero operands for the original list, or with one
integer for the value at that zero-based position. An absent position answers nothing.
Workers can return any node they find or construct by handle.

Each worker has a private stack and header. Its store door parks the requesting worker on a
semaphore and sends an event to the owning walker. While waiting for any thread, the walker
services arrivals from all workers in pipe order, using the ordinary native store door.
The receiver prepares the target's relay, memory access code and argument opcodes once
when it opens. For each event it reads the current worker record and argument frame.
It checks ordinary operations against the live admission cells and reads the store
through the owner. A fault belongs to the requesting worker and leaves the receiver
available for the next event. The worker checks and clears both its store and boxing entries
when it releases the private header.
A worker can follow children, read bytes, look up a visible node by handle or content ID,
read a held cell, and intern a value in the same store. The admitted operations are in
`thread.store-operations`. A request outside that interface faults with
`thread-store-operation` and its opcode.
Code that calls another binding first checks that the bindings it was compiled against still
stand, reading the region's binding tables through its header; `thread.start` writes their
places into the worker's header, moved by the distance from the header to the region, and
`thread.unseen` clears them before the header is swept, so such code runs on a worker as on
the walker. Compiled code makes a number through a box door in the thread's header, which asks the owner
for it, one ask for each number: a worker that answers many numbers writes them into memory
instead, as the CPU projections' lanes do (`metal.lane-store`). It gathers for `all` in an area of the thread's own, so threads gathering at once do not
mix. The initial buffer holds `thread.gather-room` items. When it fills, the waiting worker
hands the append to its owner. The owner grows the buffer in the framebuffer's rooms,
copies the occupied handles, then publishes the new offset and capacity before waking
the worker. A reused body can draw on its previous buffer. The region's allowance applies.
The walker owns code publication, effect journals
and search continuations. A resident event loop can watch the descriptor from `thread.events` and call `thread.receive` once for each readable event.

`thread.join` waits, releases the record, and returns the result. For separate waiting and
reading, `thread.receive` joins the native worker when its completion event arrives and
returns the stack to the pool. The ticket keeps the result record. `thread.wait` processes
events until that record is ready and marks the result readable. `thread.answer` reads it
and `thread.release` returns the record to the pool. Reading early faults with `thread-not-joined`.
Reading a released ticket faults with `thread-released`. A declined leaf answers nothing.
A processor fault in the leaf reaches the join as `crash` and `thread.signal` gives its
signal number. A fault inside host code ends the process. A changed private header faults
with `thread-strayed` and the number of changed words. `thread.settle` waits for and
releases all outstanding tickets. Each stack has a protected page below it until join.
The next start refuses a displaced signal handler. Release checks the saved gather
address and capacity before returning storage to the pool. Ground coverage is in `ground/threads.ck`.

## Entry 100: let, a part given a place

`(let $k v body)` evaluates v, then runs body on the same arguments with argument k being v. The
first child is the argument's own node and is not evaluated. Nothing else changes: `self` is still
the recipe the let stands in, a `cut` in body commits what it would have committed outside, and
the bindings that body runs on are the same. Arguments above the ones passed, up to k, are
nothing.

A let is how a part is named and used twice. Its number is a level and not a distance: a let
inside another let, or inside a choice, leaves every argument where it was, so `$2` means the
same thing through all of a recipe's body. Giving an argument that already has a value hides the
old one inside body only; outside the let it is what it was, since the let makes a new activation
and the old one is never changed. `(let $0 5 $0)` at the top of a program answers 5.

A wrong shape, three children of which the first is an argument, is a fault, `arity`.

## Entry 101: outside, a scope above the program

`(outside x)` evaluates x as if it were asked from outside the run. What x binds is not one of
the program's own bindings:

- **Every layer sees it.** A program's own binding is seen by what stands above it and not by
  the implementations bound before it. One made outside is seen everywhere, inside every
  implementation, so a diagnostic bound there sits on every use of an operation and not only on
  the uses at the top.
- **No fail undoes it.** It was not part of the run, as a note is not. `(outside (unbind e))`
  takes the newest one for e away, and nothing brings it back.
- **It runs on what lies beneath it**: the outside bindings made before it, and the program as
  the place that used it sees the program. So `base` inside it gives exactly what would have run
  without it, at that layer. Under `(outside (layer x))` the bindings x makes see each other, as
  a layer's do. A layer of the program's own that stands around it changes nothing for it: one
  made by `(layer (outside (bind e i)))`, or by an ask that arrived while a layer was open, still
  runs on what lay beneath it (`ground/from-outside.ck`).
- **It acts from outside.** What an implementation bound from outside binds or releases, however
  deep inside it, is bound and released outside too. So a whole module can be loaded from
  outside and manage its own bindings there, as the watcher and the emitter do when a running
  program is asked to load them (`spec/framebuffer.md`).

The limit an activation runs under is a word of 64 bits that holds both counts, the program's own bindings and
the ones from outside, and whether what is bound under it is the program's own; `region/layout.ck` names how many
bits each count takes (`fb.program-bits`, `fb.outside-bits`). The layout reserves the areas `bindings` and `outside`
below what those bits allow, so a run binds as many as its memory allowance holds, and one more is the fault
`full` with the area and how many it held. A binding is found without a scan: the word of its entry in
`bound-by-node`, also 64 bits, names the newest of each kind (`ground/bindings-found.ck` reads it beside `bound`,
past a quarter of a million of the program's own and thousands from outside, and checks that both areas fit their bits). `ground/from-outside.ck` holds a diagnostic
that sees one use of `add` when the program binds it and both when it is bound from outside, a
binding kept through a fail, a release, and two outside bindings of one entry with the newer
running on the older, a layer of two that call each other, and an implementation whose own
binding stays when the option that called it fails.

## Entry 102: bound, what runs an entry

`(bound e)` answers the binding that runs e, an entry or a recipe: the newest one, as the top of
the program sees it, wherever it is asked from. With none it answers nothing, `unbound`. The
answer is a node of entry 72, `(binding e i s)`: the entry, its implementation, and yes when the
implementation runs on its own binding, as one made in a layer does, so that its own name inside
it means itself. It is how a program reads what it or another has bound. The emitter takes an
entry's recipe from it, and compiles a call of the recipe by its own name only when s is yes:
outside a layer the name means what it meant before, and the code would not be the walker.
`(bound e f)` answers the binding of e as the implementation of f sees it, which is how the
emitter asks whether an operation it would replace by an instruction means, inside f, what the
bootstrap means by it.

Compiled code on both processors uses the ordinary `bound` operation for a binding value.
It reads the current binding at execution time, including the scope supplied by a second
argument. Emitted code can also ask for `bound` with bit 512 set. The lookup starts in the running
call's scope, optionally through the second entry. It gives the visible recipe body, a zero
handle for no binding, or `no` for another implementation. A compiled arithmetic expression
can then use a replacement read, argument or constant when its guards match. An unknown
replacement still leaves a decline.

## Entry 103: after, a call held back

`(after f a..)` is a call of the recipe f with the values a.., made later: when every choice
that is open now has been closed. It answers yes at once. If a fail returns past it first, the
call is never made; so is it when a fault leaves the `recover` it stands in. With no choice open
it is a call like any other. When the last open choice closes inside a `recover`'s body, what was
held back until then is made, and a fault in that body later drops only what it held since.

So a search can act on the world and only the path that held does: the values are taken when
`after` is evaluated, and the act waits for the commit. Calls held back are made in the order
they were asked, each with nothing but its values. When a run ends with an answer while a choice
is still open, its choices are closed by that, and what waited is done before it ends. Inside an
`all` or an `outcome` nothing held back is ever done, since both end by failing; a held call's
own answer is not seen by anyone.

`ground/held-back.ck` looks for a number among five, holding back a line to a file at each try:
the file holds the one line of the try that held. A line held back before a fault is not written,
a direct `host` inside the search is refused, and a line still held when the program ends is
written before its outcome. A hundred calls held back are made in the order they were held, and
a fault caught after a cut in its body closed every choice keeps the calls held outside it. It runs in the open under `make check-full`, since the checker's
own `outcome` would end by failing over it.

### Scoped delivery

`circle/export.ck` is a NUMS search package that composes `after` with a recipient's local
port. After loading `nums/search.ck` and the package, call `share.offer port scope`.
The scope holds the owner, circle, original source, recipient, fidelity, purpose and exact
bytes offered. An owner can distinguish two interpretations of the same utterance by putting
the selected reading in the source field.

The port binds one recipient to its writer, current-grant lookup, clock and receipt observer.
The caller that installs these callbacks is trusted. Each callback supplies one answer.
The lookup takes the owner and circle and returns the active grant or `no`. The grant carries
the entire scope and two integer times in the clock's units. The dispatch accepts equality at
the start and declines equality at expiry. It reads the grant and clock when the held call runs.
A missing clock reading declines the delivery with its own reason.
A failed branch therefore performs no delivery, and a later withdrawal can stop a queued one.

The observer receives the scope's content ID, a result and the measured byte count. A declined
scope writes zero bytes. For an admitted scope, the writer returns the number actually written.
A short write reports its count. An absent or out-of-range count leaves the count unknown.
A callback fault follows ordinary Form fault handling. A fault after a write can leave bytes at
the sink. No retry is implicit. The observed boundary is one walker and a trusted local sink.
Authentication, concurrent remote withdrawal and delivery acknowledgment require their own carrier.

`./ck run ground/scoped-delivery.ck` answers `node #33` when the grant decisions, receipts
and bytes in the receiving stream agree. The maintained deferred-write flow runs it under
`make check-held-back`. Its callback objects use `nums.callable`, which takes a one-body recipe
or a nested closure over one. The ground compares that judgment with the walker's own `close`.

### Local inbox

A cooperating pair of local roles can hand off a letter across process restarts. The channel
binds one owner, circle, recipient, private directory and receiving directory. Provision both
directories on the same local filesystem. The local broker controls writes to both directories,
and the reader can inspect published letters. The launcher is responsible for identifying
each participant and routing its control commands. The ground supplies two fixture roles.
Initialize `authority` and `listening` inside the private directory to the canonical node
`#32` (no). A trusted local caller supplies a canonical `inbox.channel` through file descriptor
3. Each command below reads one canonical node from standard input and prints a canonical reply.
The broker accepts an exact canonical print with an optional line ending, or one complete
CKNODES value. It checks the complete input against the decoded value. A second
record set appended to a roster is refused. Both encodings of the same roster
produce the same initial register. Published letters and signed control revisions
keep their original canonical bytes.

| Command | Input and effect |
|---|---|
| `./ck text circle/authorize.ck` | An `inbox.change` holds the expected revision ID and an `inbox.permit` pairing an occurrence nonce with an exact `share.grant`. Supply `no` to withdraw. Grant times are Unix seconds. |
| `./ck text circle/listen.ck` | The recipient changes its invitation using the expected revision ID and the exact `inbox.ticket`, or `no` to pause. |
| `./ck text circle/receive.ck` | An `inbox.ticket` holds the nonce and the scope's content ID. A reply binds the same ticket to the outcome. |

Both registers start at `id(no)`. Each successful change returns its new revision ID.
Reapplying a current change returns that revision. An intervening change makes the old update
stale, including after withdrawal. One private-directory lock serializes the two controls with
delivery. A grant includes its first Unix second and excludes its ending second. Under the
same lock the broker keeps the highest valid second it has observed in the private
`observed-time` file. A fresh process reads that checkpoint. For an otherwise matching
grant, a lower sample returns `share.clock-regressed` and a missing sample returns
`share.no-clock`. A withdrawal still returns `share.ungranted`.

After staging a letter, the broker samples again. If recording an advance takes it to a
later second, it records that second too. Expiry takes effect immediately. A still-eligible
delivery returns `share.clock-unsettled` and can be retried. These paths leave the receiving
directory untouched. The checkpoint protects an intact store across process restarts. Restoring
a snapshot taken before expiry can allow delivery again. An inaccurate or frozen host clock
can also keep a disconnected broker inside the grant window.

The receiver gets one immutable `inbox.letter` holding the ticket and the permitted bytes.
The original turn, alternative readings and grant stay in the private scope. The letter's
filename identifies an occurrence by owner, circle, recipient and nonce. A hard link publishes
the complete record without replacing a previous one. A retry with current consent reports a
replay for an identical record or a conflict for different content under that occurrence.
A new nonce permits a second intentional delivery of identical content. The maintained comparison
terminates a receiver immediately before the link and observes an empty receiving directory.
It terminates a second receiver immediately after the link. A fresh process then recovers the
same file and bytes, although the publishing process sent no acknowledgment.

Run `make check-held-back` to exercise the actual commands. This carrier assumes trusted
role provisioning and a local filesystem for the broker's state and receiving directory.

### Signed consent controls

An owner and a listener can sign decisions on separately administered endpoints. The broker
keeps the draft locally. The portable proof carries the roster ID, role, change ID and detached
signature. The change ID covers both the proposed permission and the expected prior revision,
including a withdrawal. The public roster binds a 32-byte episode identifier, owner, circle,
recipient and two distinct Ed25519 public keys. Two local roles can inspect a proposed
roster and each sign a typed first-enrollment statement with its own key. The broker verifies
both before publishing the initial protected registers. Identification of the people holding
those keys remains a participant decision. [Establishing a circle](participant-circle.md#establish-the-circle)

| Step | Interface |
|---|---|
| Enroll a fresh channel | Put the canonical `peer.roster` in the broker's private `peers` file. Run `./ck text circle/pin.ck < roster` and use its output as the initial contents of both registers. Each register retains the roster ID when it advances. |
| Prepare a decision | `./ck text circle/statement.ck 3<roster < intent` takes a `peer.intent` containing the role and the signer's reviewed `inbox.change`. Its output is a canonical `peer.control`. |
| Sign and package | `./ck text circle/signing-bytes.ck < control` produces the 32 raw bytes to sign: the content ID of the entire typed control. Sign those bytes with ordinary detached Ed25519. `./ck text circle/seal.ck 4<signature < control` produces the portable proof. |
| Verify independently | `./ck text circle/check-proof.ck 3<roster 4<draft < proof` checks the exact local draft against the roster and signature and returns the signing role. The caller supplies its trusted copy of the roster. |
| Apply at the broker | `./ck text circle/apply.ck 3<channel 4<draft < proof` reads the pinned roster from the broker's private directory, verifies the signature, then rechecks the pin and revision under the same lock used by local delivery. Success returns the new revision ID. |
| Read the owner's signed terms | `./ck text circle/validity.ck 3<roster 4<draft < proof` verifies the proof against the supplied roster and draft. A grant returns the signed control, exact ticket, first second and ending second. A withdrawal returns its signed control. A listener decision gives `peer.not-owner`. |

The current register keeps the verified proof alongside its private authority state and prior
revision ID. No private signing key is needed by the verifier. An unsigned command against a
pinned register is refused, and a signed command cannot silently enroll an existing local
register. Distinct episodes use separate occurrence namespaces even when the participants
and nonce coincide. In a separate run, two brokers held the same roster and signed grant.
The broker that had received the withdrawal declined delivery. Its disconnected counterpart
accepted the same ticket, then declined it once the signed withdrawal arrived.

The finite-grant comparison gives two brokers the same signed window from 100 through 109.
One receives the withdrawal before 100. The other accepts at 100, reports a replay at 109
and declines at 110. A separate schedule crosses 110 while staging a first delivery. After
restart at 109 that broker still has an empty receiving directory. The owner can inspect
the signed terms offline. Those control signatures identify what was authorized. An enrolled receiving broker can also
attest to a specific arrival, including the ticket, control revisions and observed time.
The sender can check that separate receipt on reconnection. [Mesh receipts](mesh-receipts.md)

Participant signing and verification use the same Form Ed25519 implementation.
`form/ed25519.ck` loads the SHA-512 and curve recipes and the NUMS verification interface.
The field operations emit arm64 or x86_64 instructions. Verification checks canonical
encodings, the public key subgroup and the signature equation. `ground/ed25519.ck`
checks deterministic signing, malformed inputs and [RFC 8032 vectors](https://www.rfc-editor.org/rfc/rfc8032#section-7.1).
Constant-time execution and erasure of temporary key material in the walker are unverified.

Run `make check-held-back` for fixture proofs. An offline Alpine guest generated and used its own listener key and exchanged the proof
and receipt with the macOS broker over a serial console. The signature authenticates the
enrolled key's control decision. The return receipt carries a ticket and status; its origin
is still a property of the return channel.

## Entry 104: nothing, with its reason

`(nothing r)` answers nothing, and r is the reason beside it: what an operation of the bootstrap
does when it has no answer, said by a program. It is not a fail and not a fault: the caller gets
nothing, and `outcome` shows `(list "nothing" r)`. The reader written in form refuses a print
this way, with the same word the bootstrap's reader gives.

## Entries 105 and 106: a recipe closed over values

`(close f a..)` answers the recipe f closed over the values a..: a node of entry 106,
`(closed f a..)`, which is data and can be called like a recipe. Called, it runs f with the values
it holds first among the arguments and the call's own after them. `(self)` inside it is the closed
node, so it can call itself; a closed node can be closed again, and the values of the outer one
come after those of the inner. `recover` takes one as its handler and `after` holds one back.
What is bound for f runs a closed f too, with the values as its first arguments.

This is how a recipe written inside another sees what the outer one holds: the lens writes
`{x | (x + sum)}` as the inner recipe closed over the outer arguments, when it uses one of them
(`spec/lens.md`). `ground/closes-over.ck` closes over two arguments and a part named by a let,
over nine at once, calls itself through a closed node, hands one to another definition and to
`recover`, and is refused a closing over what is no recipe.

## Entries 107 to 111: the bits of an integer

| N | name | children | what it does |
| --- | --- | --- | --- |
| 107, 108, 109 | band, bor, bxor | a, b | and, or and exclusive or of the 64 bits of two integers |
| 110, 111 | shl, shr | a, n | the bits of a moved n places up or down, zeros coming in; n from 0 to 63, otherwise nothing, `range` |

They work on the two's-complement bits and never overflow: what is moved out is lost.
SHA-256 in `form/sha256.ck` is written with them and shared by `form/id.ck` and the semantic reader.

## Entry 112: fast, a faster form of what is bound

`(fast e code)` gives the newest binding of e, an entry or a recipe bound to a recipe, a faster
form: a code leaf that is tried first wherever that binding runs, and when it declines the
recipe runs. The binding stays what it was, where it was: every definition that
could see the recipe sees the code, the others of its own layer among them, and what is bound
later lies above both. It is a form of what is there and not a change to the run, so no fail
undoes it.

`(fast e)`, the entry alone, answers yes when that binding has a faster form and no when it has
none; for an e that is not bound, nothing with `unbound`. The choice of what walked
(`form/walked.ck`) asks it of each recipe the ledger names.
The last word of the walked ledger header (offset 16) accumulates the steps of evicted rows modulo 2⁶⁴. A replacement starts at zero. This preserves the aggregate across evictions, without retaining individual keys.
A full ledger gives up the row with the least heat and age together. Each row has a stamp behind the rows: how many rows the
ledger had given up when the row was last written, and 32 more for each bit of its heat, so a row twice as hot stays for 32 rows more
and not for ever. The heat of a recipe is its walked steps, that of a start the steps of its whole life, so a claim, which sets a
start's steps back to zero, does not throw out the row that holds its claims and costs. What a run walks for the first time then
stays beside rows that were hot long ago. A file an earlier tree wrote ends before the stamps and is read as having none.
The row of a recipe also holds, in its last eight bytes, one bit for each start that walked it, a place taken from the
start's name, which is its image's: programs that load the same files are one start, whatever they are asked. A choice
gathers a recipe not compiled yet when its own start walked it, and a compiled group when its own start walked one of the
group. A row without a bit, and one whose entry has more than 56 bytes, is every start's.

`(fast e no)` takes that binding's faster form away and answers the code it took, or no when it had none: from then on
the recipe runs wherever the binding runs, and no fail gives the code back. The fence heals with
it (`form/fence.ck`, FLOOR.md).
The fence compares an answer by closing the recipe over its arguments. A missing argument
has no node to capture. That call keeps the native result directly. A native decline still
records its reason and returns the call to the walker.
A comparison selected by the list of recipe and limit takes the entry, the native result,
the closed walk and the image for a retry (or `no`). Tag that pair with `hands` to
receive `(hands image retry)` in the fourth place. The bootstrap captures the selected
image before entering it. Form can then name the image even on the final answer.
When the code or the walk wrote a cell or a room, the walk is the call's one run and goes on to
its end, as one answer or as a choice. Stopped at the step limit it would lose the writes the
code journaled before it had made the same ones itself.

A compiled unit checks for interception at entry. Installing an outside binding on a bootstrap
operation or a program entry immediately blocks compiled units, including callers that inlined
the replaced operation. Internal calls share the decision. After removal, rollback or relocation,
the next unit entry checks the remaining interceptors before resuming compiled execution.
This guard is conservative across units.

An explicitly prepared unit can return a cached value without compiling its initializer.
For a choice that returns a truthy argument unchanged and otherwise writes a cell with
`note`, the JIT emits an internal `emit.deopt` exit on the write branch. A miss declines
to the original recipe, so initialization still runs under its normal bindings and the
next call tests the current value again. The optimization applies to prepared units on
both processors. The compiler's own recipes are compiled without that exit, whichever program asks
for them: they fill such cells all the time they work, and one exit hands a whole unit to the walker.
What `emit.lets` and `emit.deopt` held before a unit is made stands again after it, so the roots a
program finds and the name its unit is kept under are the same whether the compiler was made or found.
The chooser can look while a program compiles something of its own. It then lays out the notes
of the compiler for its unit, `emit.deopt` among them, and puts back what that compile held.
It asks for exits only where a recipe has no code without one, as at an `outcome`: a recipe it found hot
fills its cells often, so there the write branch is compiled along.

A prepared unit can also exit at a call whose target a recipe produces, or at a recovery
whose handler a recipe produces. Only reaching that operation triggers the exit. The walker
resumes with the effect journal so completed effects are not repeated. Discovery keeps the
original callees available even when lowering replaces their call site with an exit. On
x86-64 a gathered choice preserves a nested first answer and its cut.

A native service call keeps the return kind and payload in that journal.
Initial delivery and replay decode the same range, decline, nothing and
fault reasons. The caller can therefore distinguish a zero divisor from
an empty conversion even when the enclosing recipe resumes in the walker.

On ARM64 a unit is written with its calls as `let`s. Where that gives code to any root it is the
answer, and the roots it leaves are walked, each with its cause in `saved("declines")`. The plain
writer, and then the unit in halves, are asked for a unit that got no code at all.

For an indirect call, the unit can include recipes given as roots, method implementations
from `form.ways-told` and recipes found in literal cells by `form.reach`. The unit key includes
each reached cell read and its observed recipe. Two units can contain the same recipes and
use different encoders. On ARM64 the generated call checks the live value before entering
the matching recipe. A different value returns control to the walker.
An argument that may give several answers is bound before the call, so each of them is carried on.
`ground/value-calls.ck` and `ground/method-calls.ck` run code and walker beside each other over
what is called, how the call stands in its body and what is given.

Form and NUMS share the argument spread recipe in `form/spread.ck`. Each loader binds
it in its own layer so the target can see the other definitions there. The stored
Form recipe includes calls for zero through eight arguments. Each call reads the
current target and parts from the invocation and retains no argument values. Wider
calls still build a quoted call from the supplied parts. The numeric entry
`nums.spread` forwards existing calls to `op.spread`. The ARM64 compiler checks
the recipe visible to the caller before specializing it. A replacement stays with
the walker. `ground/nums-compiled.ck` exercises a replacement and checks that native
input validation observes a change to a held value.

When a call supplies a literal recipe, the ARM64 compiler can use the recipe as
the call's blueprint and gather it with the other callees. The literal must pass
the checks for lowering arguments to local bindings without rewriting its body.
The call still depends on both the operation and the recipe in the caller's view.
A replacement visible there prevents specialization. An outside binding can
intercept either one after installation. The guard keeps recipe handles from
the lexical source. A closure produced by lifting has no stable source handle,
so its temporary address stays out of the generated code. The guard loads a handle into
a register when it exceeds the immediate field of the compare or indexed load.
`ground/nums-compiled.ck` compares splitting instruction operands and resolving
conditions before installation, in native code and after removal.

On ARM64, pushed calls and yielding recipes reserve space for the return PC and continuation
pointers. The compiler moves locals that overlap those slots above them and allocates temporary
values after the locals. The frame must fit both. The argument mask still describes arguments.

When ARM64 compiles a keyed recipe unit it collects the nodes named by literal IDs.
The cache stores those nodes with the slot table as a checked record. Reading it
recreates the nodes and verifies the record ID before attaching the code. This also
covers constants introduced during lowering that the source recipe never named.

After a let saves its value, the writer skips a reload only when the first
instruction reads that slot back into the same register. For consecutive
unboxed lets it passes the expected instruction to the next binding. Only
that binding's opening words need inspection. The body and any restoration
of a shadowed slot follow in order. A conversion or a specialized lowering
still checks the first word of the complete sequence it produces. The
compiled NUMS ground builds expected loads, saves and restores directly
from argument use, including slot zero, shadowing and lifted places.

For an AArch64 generator, a conditional needs both arm lengths before the
writer can place its jumps. The writer keeps a tree of instruction chunks
with their lengths in words. Each nested conditional contributes one subtree.
The jump over the second arm also crosses the instructions that undo the
condition's temporary writes. A sequence that already emitted a prefix
continues with ordinary words. The outer conditional emits the chunks in
order. The compiled NUMS ground compares that stream with independently
flattened arms, including temporary writes, multiple answers and declines.

A generator can read a cell or temporarily change it with `hold` while yielding into a
direct `all`. The saved frame carries the journal position. Leaving an alternative puts
back its holds before the next one runs. A consumer between answers could change the
cell before replay, so a guarded suspension returns to the walker in that case. A
generator that can publish permanent notes or native effects still needs the walker.

For automatic discovery, store a `form.roots` record of entry IDs in the cell of the
same name before loading `form/keep.ck`. Repeated IDs request one attachment. Both processors
build the reachable unit.
If a build fails, discovery follows both the original calls and the normalized calls.
For a successful unit it examines the normalized descendants once and requests standalone
entries for calls removed by normalization. When an argument comes from a callee whose
normalized body can hand execution back to the walker, the call consuming that argument
also needs an entry. Discovery follows results through normalized lets using free reads,
removes shadowed slots, skips inert syntax and keeps separate sets of IDs scanned
inside units and IDs tried for standalone entry.
A shared callee can still be inlined into more than one caller.
A plain list requests specific attachments. Both direct request forms include
reachable method implementations. A caller outside that forward path needs its own
request. The watcher supplies a recipe for its roots and can also include callers
of methods reached from those roots.

When a prepared recipe resolves a callable, a numeric ID can go straight to its
binding. A nested call to `nums.search-function` hands construction of a new recipe
back to the walker. This keeps the lowering machinery out of the lookup unit.
`x64.floor` reuses eligibility decisions within one preparation. A later
preparation checks the callees again, even if the caller itself is unchanged.

For each unit, `x64.floor` marks recipes with exposed yields and propagates
the marks to their callers until no row changes. The key includes the complete row
set, so changing a callee invalidates the result for its callers.
A generator passes node handles to its consumer. A continuation unboxes a scalar only
when every answer has the same scalar kind. Mixed answers keep their handles, including
booleans beside integers and records. In a first-answer choice, only calls before the
last alternative need a return frame for trying another alternative.

Both targets use the runtime service for raw host calls that fit its argument registers.
Before a call the runtime reserves space for its original arguments and result. During
fallback the walker consumes completed effects in order. A mismatch faults and drops the rest
of the journal, so no later call meets a row that is not its own. A call code has already made
passes under an open choice too: `irreversible` refuses what has not happened yet. The journal
also retains the clock's answers and the bytes read by `peek`.

What the host wrote into a room is kept as the bytes that changed, in its place among the
effects. A fallback finds each room as it was before the first call and sees every write arrive
again in its turn, so a `load` between two calls gives what code read there. A cell tells which
bytes a call may write, by the places of its arguments with the name at 0:

| `(note (join host (tuple name)) row)` | what the call writes |
|---|---|
| `(list 2 3)`, as for `recv` and `read` | at the address in 2 as many bytes as it answers, at most what 3 says |
| `(list 1 2 8)`, as for `poll` | at the address in 1, 8 bytes for each of the count in 2 |
| `(list)`, as for `send` | nothing |

With no such cell, or one that says something else, every room whose address the call is given is
compared whole. So a cell that is true changes what a call costs and never what it answers; one that
names too few bytes leaves the others out of a fallback. A program that calls by address keeps the
row under the address as well, as `network/worker.ck` does. In the first form the bytes land beside
the journal and are copied into the room, so the cost is what came and not what was asked for.

A leaf called with `native` may store into any room and call the host itself. What it changed is
read from the room trail after it and kept in the same way. An entry of the trail with the blueprint
`host` holds four bytes the host wrote; the others belong to a store.

The journal takes 16 MiB of such bytes, counting 88 octets more for each row; code that would go
past hands its call back before the next effect. A code function that read the clock and then
answers more than once hands back at that answer, since its later answers would need the same
reading. What code reads with `load` outside the rooms, as from the head of the region, is not kept,
nor is what `peek` read before a first answer.

A call that code began with no choice open, and that had asked the host for something before it was
handed back, keeps that view until it has answered. Inside it `(host.search-open)` goes on
answering no, and the walker may call the host within the choices the call itself opens, as code
does there, with up to five arguments. What such a call writes into rooms is put back when the choice
fails; what it did elsewhere stays done. The view belongs to that call: its caller, what runs
between two steps and a question from another process do not have it. A call that was handed back
before it asked the host for anything is walked by the walker's own rule.

`ground/host-refused.ck` runs these cases walked and compiled and compares them.

The network worker returns a continuation after polling and again after processing a readiness
event. Each return commits the effects of that turn.

Prepared units can gather the first success of `outcome`. A fault or absent result returns
to the original operation so it can preserve the reason.

### Checking a wrapping addition before installation

`form/verified-wadd.ck` offers a two-argument binding with an optional AArch64
implementation. A program can use it from its own scope.

```
(seq
  (step (read (file "form/verified-wadd.ck")))
  (let status (a64.wadd-start)
    (tuple status (verified.wadd 9223372036854775807 1))))
```

The answer is the low 64 bits of the sum, interpreted as a signed integer.
Load the package where `wadd` is the primitive. It checks this before loading
NUMS, whose own arithmetic depends on it. The recipe remains available on
every host. On AArch64 the start reads the
retained leaf or uses the ARM encoder. Both routes pass the same bytes to
`a64.wadd-review` before `fast`. An intact leaf that fails the check gives
`"refused"` and leaves the current binding alone.

The checker recognizes one straight-line addition with two exits. The first
compare and branch admit only the argument word 2 (two integers, no handles).
The other path returns kind 3 to decline. The success path writes an unshifted
64-bit register sum to x0, sets x1 to the integer tag and returns via x30.
It touches neither memory nor the stack. The checker reads the instruction
words independently of the encoder, extracts the two source registers and
asks whether the resulting expression equals the bound recipe's sum.

[`nums/antt.ck`](../nums/antt.ck) implements a small judgment inspired by
[AnTT](https://github.com/anthropics/rattle/tree/3237c1496bb7566637d2bacf51c67d8c984d4e56/antt).
`antt.equal` is a proposition about two sums over the input registers.
`antt.by-carry` names its claim and supplies a table indexed by the two input
bits and the incoming carry. `antt.check` checks the claim and every row
against both expressions, the bitwise full adder and the small integer sum.
Each row determines both the low bit and the next carry. Equal incoming
carries therefore give equal next carries and output bits. Starting at zero
and discarding the last carry gives equality modulo 2⁶⁴. `math.wrapping-add` runs that
recurrence as a reference.

The lifting of the bit rule to a word, the instruction meanings, the primitive
operations and the evaluator are trusted here. This is a specialized checker.
It does not check arbitrary AnTT terms, other emitters, or unrestricted calls
to `fast` and `native`. [The native comparison](../ground/verified-wadd.ck)
reads the binding's execution and decline counters across separate starts.
The retained candidate key includes the stable entry, interface, bound recipe
and host target. Proof changes leave those bytes available for checking.
Changing a carry-table value causes refusal before entry even with intact
correct code. Restoring the proof permits reuse. The comparison also replaces
the native implementation, rolls back through the checker and supplies a
retained leaf with a valid storage record for the wrong sum.

## Entries 113 to 117: rooms, bytes changed in place

| Entry | Name | Takes | Answers |
| --- | --- | --- | --- |
| 113 | room | | data: the kind of a room record, and the blueprint of the leaf that refers to one |
| 114 | room-trail | | data: the kind of a room-trail record |
| 115 | take | b, n | a new room of n bytes, all zero, under the blueprint b: a leaf of the room's place in the area `rooms`; nothing, `range`, for n below 0, and the fault `full` for more than the area can hold |
| 116 | load | r, o, w | the w bytes from byte o of the room r as an unsigned integer, little-endian; w is 1, 2, 4 or 8, and eight bytes give the integer's 64 bits; nothing, `range`, outside the room |
| 117 | store | r, o, w, v | writes the low w bytes of the integer v at byte o of the room r, and answers v |

A room is a record in the area `rooms`: its blueprint, the node that last stored into it, its
size and how many stores it has had, then its bytes. It is how a cell holds a value whose
blueprint the place fixes, as its bytes alone, with the blueprint once in the room's head
(`spec/nums.md`). While a choice is open a store first puts each four bytes it changes on the
room trail, with the room's writer and count, and a fail puts them back; with no choice open
nothing is kept. A room taken since a choice point is given back when a fail returns to it,
unless a node that stays names it. `ground/rooms.ck` stores, loads, has two
stores undone by a fail and is refused outside a room and for a width of three, and reads, writes
and swaps words of areas. Both CPU emitters read and write the same owned room at each word width
and the walker supplies the reference. The AArch64 lowering and register-allocation sweep also checks
its emitted code against the walker in `ground/rooms-aarch64.ck`.
When the AArch64 compiler moves a cold block, it keeps each embedded
constant with the address and skip instructions that introduce it. The
destination register can vary. A branch within a span that moves together
keeps its displacement. For a crossing the writer maps the target to its
new position and checks the new displacement. Overlapping spans, a split
constant or a missing output word leave the original layout in place.
The register path sets a constant that takes two instructions just before the outermost loop that
holds it, so every way to its use passes the place that set it; one outside a loop stays where it is.
The same sweep has loops in both arms of a choice, one after another and one inside another.
A let's value, an argument or an earlier part of a `seq` that gives nothing leaves the answer as it is
when nothing asks for it. Compiled code finds out before it is written whether the answer would miss such a
part. Where it would not and the part gives nothing, the code declines and the walker answers. It never takes the
other arm of an `if` for it. The sweep holds this too, and `ground/code-or-walker.ck` holds it for `base.floor`.
A node that is not there equals no node, itself included: `base.floor` and `x64.floor` take the else arm for it where the comparison
is the condition, and `x64.floor` declines elsewhere. `ground/x64-gather.ck` holds this on x86_64.

`load`, `store` and `cas` also take, in place of a room, an integer naming an area of the region:
its number in the layout's rows (`region/layout.ck`: the process's own areas, then the
substrate's), and past them the process's head and then the substrate's head, which are only read. o is then a byte
offset from the area's start, a multiple of w, and o + w at most what the area holds at its peak or
its count, whichever is more, of records times their size; the stack cannot be named. Outside that the answer is
nothing, `range`. These are the bootstrap's own bytes: written as they are, never put on the
trail, so a fail does not put them back; what made them gives them back by its counts, as the
store does its records. A substrate's bytes are read whole after what made them (acquire),
written after what they make reachable (release), and `cas` is one step of the processor.

| Entry | Name | Takes | Answers |
| --- | --- | --- | --- |
| 97 | cas | r, o, w, old, new | the w bytes at o of the room or area r as they were; when they were the low w bytes of old they are now those of new. On a room it is a store, put on the room trail while a choice is open |

## Entries 118 to 123: integers as their 64 bits

| Entry | Name | Takes | Answers |
| --- | --- | --- | --- |
| 118, 119, 120 | wadd, wsub, wmul | a, b | the sum, difference and product of two integers modulo 2^64, as the 64 bits of an integer |
| 121 | ult | a, b | yes if a is less than b when both are read as unsigned, otherwise no |
| 122, 123 | udiv, umod | a, b | the quotient and the remainder of a by b, both read as unsigned; nothing, `zero`, for b zero |

`add`, `sub` and `mul` answer nothing when the true result does not fit in 64 bits. A number of a
fixed width wraps instead, so the engine's arithmetic on such numbers (`spec/nums.md`) uses
these and keeps the low bits its layout has. A 64-bit unsigned number is held in an integer's
64 bits, and `ult`, `udiv` and `umod` read it as such.

In the NUMS image, entry 119 calls the resident instance `(b.instance wsub int)`.
The recipe computes the complement of the wrapping sum of the complemented left word
and the right word. Resolved integer subtraction calls that instance directly. The
compiler can attach machine code to its binding while callers keep the same id.
The C implementation supplies subtraction during cold execution.

Entry 121 uses the same binary binding. Its instance `(b.instance ult int)` flips the
high bit of each operand and compares the resulting signed words. This maps the unsigned
sequence from zero through 2⁶⁴ − 1 onto signed order from −2⁶³ through 2⁶³ − 1.
The recipe returns a Boolean node. The C implementation serves cold callers.

## The operations describe themselves

`form/operations.ck` binds `operations` to a list with one node for each operation: the entry,
the kinds of what it takes, the kind of what it gives, and what it does to the world. A kind is
`int` for a number, `node` for any value, `quote` for a part that is taken as it stands and not
evaluated; `rest` after a kind means any further number of it, and `no` for what it gives means
that depends on its parts. What it does is one of six: `op.reads` (it changes nothing and can
be done again), `op.builds` (it makes a node; doing it again makes the same node),
`op.notes`, `op.marks` (it changes a cell, a binding or something outside the store),
`op.faults` and `op.controls`. `(op.of e)` is an entry's description, and `op.takes`,
`op.gives` and `op.effect` its parts.

`ground/operations-as-described.ck` holds the descriptions to the bootstrap for the 37
operations that read or build with a fixed number of parts: each takes the number its
description says and refuses one more. Two wrong descriptions planted were both named. The kinds
are not checked, and neither the walker nor the bootstrap reads the descriptions.

The emitter reads these and holds no list of its own: the kind of a value, which places of an
operation are numbers, and whether an operation can be asked of the bootstrap, which is so for
one that reads, builds, notes or faults.

## Entry 128: compile, which exists only in form

| N | name | children | what it does |
| --- | --- | --- | --- |
| 128 | compile | x | writes machine code for the recipe x and binds x to it, or for the recipe an entry x is bound to and gives that binding the code as its faster form; answers the code leaf, or no, changing nothing, when it cannot |

The bootstrap has no code for this entry. `form/compile.aarch64.ck` binds it to an emitter written
in form: a layer of definitions, one for each instruction it uses, which answers the
instruction's word as a number, and a few for the shapes of node it knows. It makes one pass over
the recipe's body, each node's instructions gathered as bytes by `all` and packed into one leaf
under entry 52. What it knows:

- an `int` leaf of any size and an argument;
- any other node as a constant, a leaf standing for itself or a node under `quote`: an entry of
  the bootstrap's catalogue by its handle, which is the same in every run, and any other by its
  id, written into the leaf and looked up by the bootstrap where it is used;
- `let`: the part is kept in the frame at its argument's place. What was there is put back
  after the body only where something outside the let could read it, which costs a register.
  A place from thirty-two up that a search already holds a part in is moved past it, with the
  places of the lets inside it and nothing else (`base.places-in`);
- `add`, `sub`, `mul`, `div` and `mod`, with an overflow or a division by zero collected in one
  register, and the five operations on bits;
- the parts of a node and the building of one: `blueprint`, `count`, `leaf`, `child`, `byte`,
  `held`, `join` and `pack`, and `(all (choice a b ..))` of up to six parts, which is what
  `tuple` stands for. Each is asked of the bootstrap (Native code, above), so the code holds
  handles and the store stays the bootstrap's;
- `(if c a b)`, where c is an `lt` of numbers, an `eq` of numbers or of nodes, anything that
  answers a node, which holds unless the node is `no` or there is none, `yes`, `no`, or an `if`
  of such tests. A nothing inside a test makes that test fail, as on the walker;
- an `lt` or an `eq` as a value: `yes`, `no`, or nothing when a part of it is nothing;
- control that does not search: `seq`, `need`, `fail`, and `(first (choice a b ..))` over
  alternatives that each answer once or fail; any of these as the condition of an `if`; a part
  of a row that fails is left out of it; `fault` and `nothing`;
- a search inside one definition: `(all x)` and `(first x)` where x is built of `range`,
  `choice`, `let`, `seq`, `need`, `fail`, `if` and operations whose parts are searches
  themselves;
- a definition that answers more than once, called from such a search;
- `note`, and what reads without leaving a mark: `bound`, `handle`, `id`, `encode`,
  `decode`, `read`, `file`, `at`, `peek`; `close`, a recipe as a value, and `self`;
- a call of the recipe itself, by `(call (self) ..)` or by its own name when an entry was
  compiled, and a call of another definition by its name. Every definition reached that way is
  compiled into the same leaf, which begins with a table of branches, one for each, and calls
  go through the table: the leaf lies wherever it is put. A definition is taken in only as the
  caller's own implementation sees it, and only if it too can be compiled. A call in the last
  position is a jump when nothing has overflowed before it, so a recursion written as a loop
  runs as a loop, to any depth.

- the Float32 words `nums/f32.ck` marks `op.vector` (`f32.add`, `f32.sub`, `f32.mul`, `f32.div`, `f32.lt`,
  `f32.widen` and `f32.fma`, three operands rounded once, a NaN made canonical as the walker makes it) as
  the processor's own instructions on AArch64. A unit any of whose definitions uses one is compiled
  whole on the form tier.

For any other node the emitter emits a byte that `pack` refuses, so a recipe is compiled whole or
not at all, and what is not compiled stays on the walker.

**Every value has a kind, a number or a node**, and the emitter knows it as it writes. A
parameter that is used as a number, in arithmetic, in a comparison with a number or as an index,
is taken as a number, and the code declines a call that gives it anything else. A use in the arm
of an `if` whose test is that the parameter is a number or a leaf says nothing of it, and so does
one whose test is a call to a definition of the unit that tests its own parameter so, as
`(base.loop-int? x)` does (`emit.int-tested-in`). A parameter
the definition asks about in a way no arm follows, keeping its blueprint in a `let` or comparing
it with a constant that is no number, as `(p = no)`, is taken as a node wherever it is used, and
turned into a number there. Every other parameter is taken as a node and takes anything: a number
given for it is made a node on the way in. Where a number is wanted and a node is in hand, or the
other way round, the bootstrap is asked for the one from the other. A definition answers a node if
any of its ways out does. The kinds decide how fast the code is and never what it answers.

**Once it has declined, code asks for nothing more.** After an overflow, a nothing where a
number was wanted or a decline from a call, no call is made, of the bootstrap or of another
definition: the code is marked declined instead. So the bootstrap is never handed a value that
means nothing, and a fault the code did not reach is the walker's to find.

**A definition may fail.** Inside code a failure is a quiet mark: what follows it is passed
over without a call being made, until something that takes a failure is reached, the condition
of an `if`, the next alternative of a `first` or a part of a row. What was collected inside the
failed stretch, an overflow or a nothing, goes with it; a decline does not. Between definitions
compiled together a failure passes as a failure. Where the walker called the code, a failure is
a decline: the walker runs the call again and fails in its own way, with its own reason.

**A search is a loop.** Inside an `all` or a `first` a `range` is a loop, the alternatives of a
`choice` follow one another, a `need` that does not hold jumps past what depends on it, and an
operation with a search among its parts is done once for each answer of that part. What comes
after an answer is written out at each place an answer arises. `all` gathers its answers in the
bootstrap and takes them as a list; `first` keeps its first answer and sets a third quiet mark,
stopped, under which loops end and no call is made until the `first` is left. What a search
keeps from one answer to the next lies in the frame, which is 336 bytes for a definition that
searches. An answer that is nothing is an answer, as on the walker.

**A definition that answers more than once hands its answers on.** It is compiled as a search
of its own. Where it has an answer it calls the code of the search that called it, which it was
given together with the caller's frame; that code takes the answer, does what follows in the
caller, and says whether to go on. A `first` that has its answer says stop, and so does
anything that declined. So a search crosses from one definition into another, and a definition
may call itself while answering: every node under a node, each handed up through the calls
above it. What a search keeps between answers lies in its frame for this reason: the code that
takes an answer runs beneath the definition that gave it. For a recipe asked for on its own,
the emitter can use the baseline compiler's `base.build` when loaded. Its native code suspends
after giving an answer and resumes when the caller asks for the next one.

On AArch64, a named recipe can also reach a call through a literal cell such as
`(held jit.encoder)`. When the register pass cannot write it and the unit writer is
loaded, `compile` asks `form/reach.ck` for the same recipe values and method bodies
that a kept unit would use. Only the requested entry is installed, and only when
it starts at offset zero. The code checks the live target. A replacement outside the
unit can return execution to the walker before any label writes take effect.
`ground/nums-compiled.ck` compares both paths and interrupts the writer before retrying.

The AArch64 compiler keeps the distinct operations and total operation count
of a recipe body together in `emit.guard-info`. `emit.guard-ops` gives `step`
before scanning the body, then each other operation once in first-use order.
The ordinary `emit.ops` walk still includes repetitions. `base.has-dyn?`
remembers whether the body contains a dynamic call, including a negative
answer. These working cells describe syntax. Each guard still checks the
binding in its owner's scope and each dynamic call reads its live receiver.

For `leaf`, the AArch64 register pass checks the node handle before
reading the composite flag. It selects the seeded yes or no handle,
keeping the result usable as a node or a branch condition. The slow
path asks the operation through the same read fallback as `blueprint`.

The AArch64 writer indexes the operation rows in `emit.does` when it
loads them. Each lookup names the table, the kind of reader and the
operation. Before following calls or inferring arguments it indexes the
function rows by name, keeping the first match. A missing name means
the end of the table only once the index is complete. For an unindexed
table the reader scans it.

The effect analyses for marks and notes also index the exact function
table they traverse. A rewritten table can differ from the one used
during argument inference. The index belongs to the table. The two
analyses still classify and propagate their effects independently.

While gathering a growing function table, the writer remembers a slot
or a miss for that exact table and callee. It resolves the binding in
the caller's scope on every visit. A known slot still has to contain
the current body, and a larger table has its own positions.

This lets `emit.wants` yield argument positions without a permanent
write during lookup. A caller can compile it explicitly and gather
its answers in order. The suspension check still excludes generators
that can make permanent writes or call native effects.

The baseline writer shares the ordered callees of a complete body
through `emit.references`. To ask whether an unindexed expression
calls one name, `base.calls?` remembers only that answer. Quoted
calls stay hidden. These are syntax questions. The current binding
still needs to be resolved. For frame allocation, `base.high` keeps
the highest argument position plus one for the body and applies
the caller's lower bound on each request.

During a baseline build, `emit.serve` reuses the ordered words that
`emit.fast` generates for an operation, register, argument count, mask
and result mode. The branch distance inside that sequence follows from
the argument count and result mode. Guard selection and the final call
still happen at each use. A build takes a fresh serial and restores the
outer serial on return. Each shape keeps only its last sequence, and a
different build ignores it. Outside a build the emitter generates the
sequence directly.

The baseline writer keeps a function's word lists in `base.fragments`.
A relocation flag places the two address instructions after the first list.
Sizes include that pair. Decline checks see every list in order, and the
first list containing a refusal supplies the diagnostic. Placement packs
each list directly into the image. A branch table that cannot reach its
check routine faults before packing. The other writer keeps the flat
`base.code` representation used by its lowering pass.

Generator bindings share frame space with temporary values above the
argument slots. A binding that overlaps a live temporary moves to a free
slot, and generation of its body starts beyond the binding. This keeps
the blueprint of a pending `pack` and the accumulator of an enclosing
`all` live through each answer.

Reference discovery saves the ordered operation heads of a body, including
repeats and literal recipe heads. Only quotation hides a subtree here.
This walk serves syntax queries, separate from the reachability rules for
implicit steps and guards. A caller asking for the first reference or a
membership test can stop early. Once `emit.references` needs the full walk,
`emit.calls-in` and `emit.contains?` can read the saved heads. For several
sought operations the latter indexes the query once. Hot recursive passes
range directly over children of an already bound node.

Before inference, `emit.as-lets` selects the rewrite for the current
operation. Calls, choices and local bindings each have their own rules.
When no rule applies, `emit.let-parts` lowers the children in order.
The binding, nesting and cut passes share `emit.lower-atom?` to leave
data and single-leaf argument references intact. An argument with a
compound payload still takes the recursive path. Lowering consults live
bindings and the current fallback mode on each visit.

During argument inference, `emit.truth-inputs` keeps the ordered argument
tests of the lowered body, including repetitions and empty results. Each
round still asks which arguments the current callees want as integers and
excludes those used as tests. Changing the lowered body changes the key.

For arguments passed between functions, the compiler follows the chain of
recipients. Each round keeps edges whose recipients still pass an argument
on. The membership index lives only while filtering one round or removing
arguments from the inferred integer sets. The edges keep their order
and duplicates. On three vertices, a recipient can keep going indefinitely
exactly when it can take three more steps. The compiled ground checks this
independent rule over every directed graph on those vertices.

Frame selection already checks the small body for a decline. Only a wide
replacement needs that check again to decide which functions need stubs.
The final check still covers the complete instruction stream.

To decide whether a body can give several answers, `emit.body-many?` keeps
the last result for that lowered body. It checks the current function's
position, the ordered names and multiple-answer flags of the functions,
and whether dynamic calls can push answers. Changes to integer arguments
alone leave that decision intact. One round shares the ordered list with
its rows through a temporary hold. `emit.many?` still walks the body when
any of those inputs changes.

On a closed unit miss the writer can use the register compiler for its own
membership checks, decline scans and instruction packing. `form.pass-plan`
uses the recipe rows gathered for the unit key, including live dependencies.
It compares their total operation count with each budget in `form.pass-costs`.
Repeated operations contribute to the estimate. Data inside quotes and lists
does not. The writer leaves existing fast bindings in place and detaches its
temporary helpers on success, failure or fault. Image hits skip preparation.

For entry `x`, `(held (join form.pass-plan (tuple x)))` gives the last saved
image stamp and plan. Match the stamp with the third field of the corresponding
`form.closed-entry` row before attributing it to that image. A plan records
the estimated work and each helper's budget and decision. A decision to prepare
is a request. The framebuffer's `ran` and `fell` counters show native use and
fallback. Specialized emission modes can leave the plan empty.

Repeated requests on the same path can reuse the last complete image for a name.
After gathering the named calls, the compiler checks the saved stamp against the
current rows, first live receiver, writer, host, process, binding and outside counts,
and dispatch options. It then discovers the reachable values again and checks the
full unit key. A hit skips register inference and emission. A miss leaves compilation
to the ordinary register pass and its fallback. The image and its inputs share
a content stamp. This checks consistency within the running program. The cache
has the same trust boundary as the compiler's other cells. A changed target or
guard policy requires a new image. Backtracking restores the previous entry.
A partial unit, an interrupted writer and a request collecting constants or
diagnostics leave the previous entry alone.

**The leaf answers a number or a node, or declines.** It declines when an overflow or a division by zero is
left at its end, when it was given fewer arguments than the recipe reads, and when the machine
stack, whose floor it reads from the region's head, has no room for its frame
(`ground/deep-on-code.ck` goes 600,000 deep). A decline travels up through the calls above it,
and the walker then runs the whole call. What that call then calls does not try code again: a
called recipe runs beneath its declined code, and beneath a faster form that declined no faster
form is tried, since the reason to decline is still there. So wherever emitted code cannot be sure, the answer, the
reason and the fault are the walker's own: emitted code is faster or it is the walker, never
different. It keeps its arguments, fourteen places for them and for the parts a let names, and
the registers it uses in a frame of 208 bytes on the machine stack, and a node's result in a
register chosen by its depth, x19 to x25.

`base.floor` tries its loop path first. The path takes a recipe
that only does arithmetic and loads, reaches a loop, calls itself only in tail place and calls
others small enough to place in line. Its arguments and lets
stay in registers. Each area's start and limit are read once before the loop, and each load is
checked against them in three to five instructions. Constants are set before the loop, and a test
branches without making a value. What it cannot hold, it declines, as above. `store.hash` runs
there in about 46 instructions per 8 bytes. The stage's compiled `base.floor` runs the path as code
and writes what the walked one writes, so the stage stands at its fixed point with it.

`ground/code-or-walker.ck` runs twenty-nine recipes on the walker and again after asking for
their code, and holds the two outcomes equal: every shape above, the largest and the most
negative numbers, a division by zero, a shift too far, tests with a nothing inside, and two
the emitter must refuse. Its last lines show an entry's code used by another definition of its layer, stepping
aside while `add` is watched from outside and back after; an entry bound outside a layer left on
the walker; two definitions that call each other and a loop that calls a third, compiled
together; that loop run for thirty million rounds; and a recursion deeper than the machine stack
answered by the walker. Nine faults planted in the emitter each turned it red. Its loop-path
section runs `store.hash` at lengths 0, 5 and 13 and at several offsets, loads at the edge of an
area, past it and below it, and a nothing in range, each written once by the walked
`base.floor` and once by `base.loop-fn` compiled. It turns red when a load guard is planted one
byte too wide from outside, when a let's move past a search's parts moves the search's parts too,
and when a test through a definition is not read as a test of the parameter.
`ground/code-on-nodes.ck` does the same for eighty recipes over nodes: reading, comparing
and building them, texts, lists and entries as constants, comparisons as values, notes written and
read, a nothing and a fault at each place one
can arise, a number where a node is wanted and the other way round, definitions that hand nodes
to each other, and a chain of a hundred thousand pairs built by one and walked by another. For
each it says whether the code answered or handed the call back: fifteen hand back, each one
that ends in nothing or in a fault, and the rest the code answers. Twelve faults planted in the
emitter and three in the bootstrap's keeping of notes each turned it red. `ground/code-without-search.ck` holds thirty-six recipes that test,
fail and choose a first alternative to the walker's outcome, a failure crossing between
definitions and into a row among them; the ten that end with no path left are handed back, and
ten more planted faults each turned it red. `ground/code-searches.ck` does it for thirty-three
searches: ranges within ranges, a search as a part of an operation, a `first` inside an `all`,
tests and failures between the answers, a nothing and a fault among them. Two are handed back,
one that ends with no path and one that divides by zero on its way; seven planted faults each
turned it red. The primes below 3,000 by trial division and the pairs below 400 were counted in
79 ms on the walker and 2 ms compiled. `ground/code-hands-answers.ck` does it for twenty-five
recipes that search definitions which answer more than once: one handing on another's answers,
one walking a tree by calling itself, answers of both kinds, a first that stops an endless one,
a fault inside one. Three are handed back and one, such a definition asked for by itself, is
refused. Five planted faults each turned it red, and a sixth made it never end. All 5,711
nodes of the lens's definition were handed up by a definition calling itself, counted the same
as on the walker.

`ground/compiles-its-own.ck` compiles the other modules, then the emitter itself,
then the other modules again. It checks that both groups produce code, new code runs
and the two passes agree byte for byte. The emitter keeps the calls, references and
argument tests of a body by the body itself. A search for operations also includes the
set sought in its key. Binding resolution, effects through callees and argument kinds
still depend on the current rows. Inlining and register allocation read the fields of
the site, environment and row directly.
`ground/compiles-a-recipe.ck` loads the
emitter, runs a recursion on the walker, compiles it and runs a much longer one on the leaf.

Code for an entry is the faster form of the entry's own binding (entry 112), so it runs wherever
the recipe would have, for the other definitions of its layer too. The emitter refuses a definition while
any operation it uses, or the step, is bound otherwise where the definition runs: its code would
not be what the walker does there. What it assumed is checked again each time the leaf is entered
from outside it: while a binding made from outside, or one of the program's own, sits on an
operation the leaf runs, or a definition the leaf carries is bound to another recipe than the one
it was compiled from, the leaf declines and the walker runs the definition.

## Limits

- A cell holds a node and has a trail, and that is all: it has no blueprint it is declared with,
  no access or constructor recipe and no view.
- A call or a `let` in the last position keeps no frame, and gives back the activations made
  since the frame it answers to unless an open choice, or the user of an implementation, could
  return to them. So a loop written as a recursion runs in the room of one round
  (`ground/loop-in-place.ck`), and the nodes it makes and no longer holds are given back as it
  goes (What is live, above; `ground/store-bounded.ck`). What holds a store open is what holds
  nodes: a choice left open over a long count, a handle asked of each new node, an id asked of
  each, a cell held under each new key.
- A recipe cannot name another recipe that names it back (question 6.1.14); `self` covers direct
  recursion only.
- A recipe node holds no values: one that uses the arguments around it is closed over them when
  it is made (entries 105 and 106), and each closing is a node. A `let` is not a recipe: its
  body keeps the arguments it stands among.
- The 64-bit bound is the floor's.
- The root cannot be built: its blueprint is nothing, and `pack` needs a blueprint.
- An operation that evaluates its children first holds their values in hand, in the area
  `values`, so a call passes as many arguments as memory holds, and a recipe closes over as many.
  Native entry uses six register arguments and stack slots through position 31.
  The walker handles calls beyond the native mask.
- A replaced step decides what each node means. The bootstrap still owns the continuation,
  choice points and undo. The native search path can yield to the walker, resume a held
  recipe, and cut an alternative. `ground/running-path.ck` compares the choice left at
  each answer, including searches that bind, take, hold or note. Some recursive searches
  pass each answer up through every caller.
- A definition that fails where the walker called it is run again on the walker.
- Code for a recipe that is not an entry's is bound to the recipe as it read when the code was
  made. What the program binds afterwards, an operation or a definition the recipe calls, that
  code does not see, though the walker running the recipe where it is called would; and when
  such code declines, the recipe runs beneath it and misses those later bindings too. An entry's
  code has neither gap: an entry's recipe sees only what is older than its binding, with code
  or without. The watcher relies on the first: it binds `call` again after each compile.
- Each operation on a node is a call into the bootstrap; none is written out as instructions.
  A chain of a million pairs is built and summed in 0.13 s, against 0.53 s on the walker, and
  most of what is left is the store finding each node. A constant named by its id is looked up
  at each use: a loop of 300,000 rounds, each comparing a child with a text, took 2 ms against
  88 ms.
- The watcher that offers recipes by how often they run sees only `call`.
- Where emitted code declines, the work is done twice: once until it declines, then on the
  walker. It goes on computing while it unwinds, so a recursion that branches can spend long on
  answers it will discard.
- Finding a leaf's runnable copy reads the born code from the first place up, so it grows with how
  many leaves that ran still stand. What runs a node is found through an index and does not.
- What is not an operation has no binding: the store's own making of nodes and the host
  functions that reserve memory and make code runnable. A raw call passes eight arguments in
  the registers AArch64 has for them, so a host function that takes a varying number of them,
  `open` or `printf`, does not get the ones after its fixed ones through entry 98 alone; a row of
  `host/` run through the berth gives them. A host function that faults is caught, but what it
  changed before it faulted stays changed.
- `sub` in form answers nothing when b is the least integer, where the bootstrap's `sub` may have
  an answer. `mul` in form takes one call for each unit of b. A form operation that meets nothing
  inside may name another reason than the bootstrap's.
- A binding has no name of its own: `unbind` takes the newest of an entry, not one in the middle.
- A growing recursion shares the run's memory allowance with all other areas. Reaching it
  raises the area's existing `full` fault. A loop that reuses its pages can still run indefinitely.
