# Floor

The same seed cold-started on an Apple M4 Max running macOS arm64, on macOS x86-64 under Rosetta,
and in musl Linux guests on arm64 and x86-64.
[`NORTH_STAR.md`](NORTH_STAR.md) says where this is going.

On macOS, both ABIs use the kernel page size for host memory pressure. On the same M4 Max,
ARM64 and translated x86-64 reported 5.86 GiB in back-to-back runs. The x86-64 process page
was 4 KiB and the kernel page 16 KiB. Glass reads the published process list and waits for input
between refreshes. In a three-second idle overview trial, ARM64 drew six overviews and used
0.60 CPU-seconds, down from 34 and 2.56. Over 12 view changes, median key-to-view time fell from 74 to 39 ms on ARM64 and from 80 to
50 ms under Rosetta. In five alternating 32-matrix trials on the merged chooser, median verification
throughput rose from 8.38 to 10.85 matrices/s on arm64 and from 6.37 to 6.43 under Rosetta.
Readers avoided a 622,770-byte fixture rewrite. Peak resident memory fell by 0.78 and 1.29 MiB,
respectively. CPU time fell from 2.97 to 2.61 s on arm64 and rose from 4.32 to 4.78 s under Rosetta.
With one existing lane claim, five paired trials of 256 claims and releases each took 280 µs per
pair on arm64 and 403 µs under Rosetta, down from 365 and 540 µs. Peak resident memory rose
16 and 8 KiB in these trials. In a separate low-priority run during a cold suite, arm64 claim
latency rose from 1.06 to 1.09 ms even as it retired fewer instructions.
The account checks the claims ahead of a request only when the total exceeds capacity.
The matrix, compiled evaluator, elapsed-time counters and content IDs also agree on
musl Linux arm64 and x86-64 in local guests. Linux arm64 can enter AAPCS64 arithmetic
leaves. CPU matrix reads use the shared host setup on either OS. The SysV call path
carries floating arguments and results in SSE registers. A mixed integer, double and
text call to snprintf and a signed floating result exercise each host convention.
If a Metal call exceeds its deadline, the chooser releases its GPU claim and the CPU answers it,
with a lane claim when one is free and without one when all are held, since the CPU can always
evaluate it. Both macOS executables exercise that case against the same matrix reference.
Linux process accounting and native x86-64 performance measurements remain open.

The generated Go and Rust runtimes read text length and indexed bytes from the existing
payload. Rust also borrows binary node payloads. In five alternating trials on this Mac,
scanning an 8 KiB input through `bml.char-at` with a length check per byte saved about
128 MiB of cumulative allocations per scan in either runtime. Go's median scan fell
from 11.08 to 0.97 ms on arm64 and from 17.88 to 1.46 ms on x86-64 under Rosetta.
Rust's fell from 3.53 to 1.71 ms and from 6.51 to 4.04 ms respectively. Two readers
released together also finished sooner on both architectures.

## What runs

| Piece | Where | State |
| --- | --- | --- |
| Node encoding | [`spec/node-encoding.md`](spec/node-encoding.md) | written, with 154 conformance vectors kept as a node; every node file is stored as its records, which the bootstrap reads by making each through the store, and is shown and reviewed through its print and the lens; the print is read and written in form only |
| Bootstrap | [`bootstrap/`](bootstrap) | The C cold start is counted at each build (`make` prints it), and shrinks as the seed carries its parts; what it keeps, what is for convenience and what waits on the JIT are sorted in "The bootstrap's size" below. A numeric port runs resolved images: its loop, its reading of requests and its writing of replies are the recipe `ice/port.ck`, made by `form/port.ck`; what stays in C is the walk of one request and the listing of a reply's closure. It reads stored records only; every process first holds the leaves of the seed `ice/seed.ck` in their cells and prints the answer line of `ck run` by `form/print.ck`, both read from beside the executable |
| Framebuffer | [`spec/framebuffer.md`](spec/framebuffer.md) | all of the bootstrap's memory is one shared region with a budget based on available host memory, each record with its blueprint and writer; its node table is its lane of a substrate: inside it, or with `CK_SHARE` a named one that every member maps at one offset |
| Walker | [`spec/core-operations.md`](spec/core-operations.md) | Control with backtracking, parts given a place, recipes closed over values, arithmetic and the bits of an integer, a node's parts, cells, binding from inside the run and from outside it, calls held back until a search settles, the step itself, the region's bytes, and any function of the host by name |
| In form | [`form/`](form) | four operations as recipes and as machine code, the whole encoding (reader and printer of the print, canonical bytes, SHA-256 and the id, the reader of bytes), a traced step, the watcher, and the emitter: a module of named definitions that compiles definitions over numbers and nodes, with what they call, to one machine-code leaf |
| Lens | [`spec/lens.md`](spec/lens.md), [`lens/`](lens) | written in form: words beside the numbers, names beside the nodes they name, signs between two, recipes that see the outer names, and rows that turn a surface into the core and back |
| Ice | [`ice/`](ice) | written in form: a node frozen by one process thaws in another, and a third names it by its handle |
| Objects | [`spec/objects.md`](spec/objects.md), [`objects/`](objects) | written in form: parents composed into one shape, a reference as a cell and a view, send, super, and a view through an interface a shape fits by structure |
| Engine | [`spec/nums.md`](spec/nums.md), [`nums/`](nums) | written in form: the NUMS catalogue at its numbers, cells made from blueprints, conversions between every numeric layout, templates and genetics, a generic runtime that runs declared functions as written, arithmetic on every float layout as one exact recipe, and a compiler written as components that writes AArch64 for whole functions and what they call, casts included, through an encoder written as components over rows of instructions |
| Writer | [`spec/nums.md`](spec/nums.md), [`nums/write.ck`](nums/write.ck) | a component package that writes any component package as Python, C#, TypeScript, Java or BML from rows per language, with names kept beside the nodes and methods called on their receivers |
| Region | [`region/`](region) | written in form: the layout of the region as a node, from which the C header is made, programs that show a region, ask a running program to evaluate a node, say where it spends its time, and have it compile what it is in most, `region/far.ck`, which maps another process's region by the host's rows and reads it with the load leaf, and `region/rest.ck`, which says of a start saved at rest what it read and whether that still holds |
| Reflect and emit | [`spec/reflect.md`](spec/reflect.md), [`nums/reflect.ck`](nums/reflect.ck) | written in form: two component interfaces implemented at the meta level in `nums/blueprints.ck`, functions that bring any blueprint, recipe or operation to them, an instance made checked against its blueprint, and a thing written in a form given as an argument |
| Query | [`spec/query.md`](spec/query.md), [`nums/query.ck`](nums/query.ck) | written in form, a component package: a query is a node whose steps are classes, run as a search over stored files and over a region going or kept; `make ask Q='...'` asks, and a kept query is a row of `nums/queries.ck` |
| Programs | [`ground/`](ground) | The ground expectation table is exercised by a program in Form under `make check-full` |
| Observer | [`tools/fb.c`](tools/fb.c) | in C, from a second process: records a run in motion and replays it. A named substrate and its lanes are shown by `share/show.ck`, in Form |
| Substrate | [`share/`](share) | written in form, a component package over the host's rows: making or joining a named substrate, claiming a lane, telling whether a member stands, retiring, burying, leaving, and listing one; and carrying a handle from one member to another's inbox (`share/channel.ck`, `share/inbox.ck`) |
| Claim graph | [`graph/`](graph) | the ground, the design, what is open, the path and their evidence |
| Tone | [`spec/tone.md`](spec/tone.md), [`tone/`](tone) | written in form, a component package: a text's phrases read as senses with a wave on each of twelve bands, turned by who they bind, the feedback a speaker rewords from, and the check that takes a rewording only when it is not empty, an echo, grown, or short of or adding a number or name; English, German, French and Spanish surfaces share the senses. `make tone-measure` shows it against the gold of its corpus |

## What a process writes beside its region

A running program is its region (`spec/framebuffer.md`). A line written to a file or a stream, to be read later by a person or a
script, is a second memory beside it. This is every such writer there is (2026-12-06: `grep -n 'getenv\|put(2\|fputs' bootstrap/ck.c`,
the `>&2` and `echo` lines of the Makefile and its parts, and the forms), what each is for, and where it stands:

| Writer | What it is for | Where it stands |
| --- | --- | --- |
| `CK_READS`, `read_noted` | a verdict key: the files a target's processes read, which `make check-full` keys its reuse by (a plant that changes a file, or makes one appear, must change the verdict) | stays a file, since a verdict outlives the processes and is read by a shell; written once for each process as it ends, no longer once for each file |
| `CK_WALKED`, `walked_noted` | a measurement of processes that are gone: the deep report's table, and the steps a target walked, from which the full run says whether it begins from the stage's images | a row of the run's region, area `tallies`, written by the process that ends (`ice/tally.ck`, op 5 of `form/walked-ledger.ck`); `region("/name") area("tallies") {.group, .steps, ...}` asks it |
| the chooser's runs, its steps, the claims and the saves (builder 48's scratch counters) | what a start did for what walked | rows of the member record: `chosen`, `choosing`, `claimed`, `imaged`, `unchosen`; `saved("start-counts")` |
| the steps a process walked, `trodden` (a static of the C) | the last number of the `CK_WALKED` line | a row of the member record, `trodden`; `saved("walked-share")` ends with it |
| two lines on stderr: a start not saved for want of memory to name its files, and a chooser answer that was no list | notices of a case the code does not take | gone: `taken` and `unchosen` say it where the region is asked |
| `die`, the fault outside code, `region/rest.ck faulted`, a file of a start the seed does not vouch for (`make check` reads that line) | a process that ends, or a mistake someone must see | stay: they are the process's answer, once, and not state |
| `form/step.traced.ck` | a mark in the region (`step.seen`) for every node evaluated, answers unchanged | stays a swap, a transparency tier; it is already a row |
| `echo` and `>&2` in the Makefile and its parts | the line a check says when it holds, and the line it refuses with | stay: they are the verdict, and none prints state to be read later |
| forms | the saver's image files and the ledger's rows (state), and the answer `ck run` prints | none writes a line to be looked at |

Neither is free when it is set, and neither costs anything when it is not (a `getenv`). The delivery flow (1,111 processes that
read 91,825 files) in turn, one fresh image folder each, load average 4 to 6 (rounds at 10 to 14 are left out), `/usr/bin/time -l`
(its instruction count reaches `make` only, so the clock and the system time are what is compared): on the tree it came from,
neither set 58.7 to 60.6 s and 9.0 to 9.5 s of system time (four runs), both set 60.1 to 61.8 s and 10.6 to 11.2 s (four runs), so
`CK_READS` costs about 1.5 s of 60 by the clock and 1.65 s of system time: 275 thousand system calls. `CK_WALKED` alone: 59.2 and
59.1 s, 9.4 and 9.2 s, nothing beyond the spread of the runs with neither. After this change, one file opening for each process
and not for each file read: neither set 58.9 s and 9.20 s, both set 59.6 s and 9.35 s, `CK_READS` alone 59.7 and 60.3 s and 9.3
and 9.5 s, `CK_WALKED` alone 59.4 and 58.9 s and 9.25 and 9.20 s: the files cost 0.1 to 0.3 s of system time, which is inside the
spread of the runs with neither (9.0 to 9.5 s). Few runs, so a difference under half a second is not a finding.

`CK_WALKED` now names a published region (`CK_FB=/ck.name ./ck run ground/run.ck`), not a file. A process that ends has the compiled
leaf `ice/tally.ck` open it (`shm_open`, `mmap`), claim a row with `cas` on the area's counter, and fill it: pid, process group (the
lane's target), steps, uses, ran, fell, coded, timed, processor, `trodden` and the program. The leaf makes nodes (the names of
the host functions it calls), so a member of a substrate tallies before it leaves its lane: made after, they lay past the lane's
settled mark, the next member to take the lane made its own nodes at those handles, and the substrate's index still named the
tally's (builder 136, 2026-12-11; four nodes for each member that tallied, `ground/region-describes-itself.ck` and the makers'
`0 not found as themselves` saw them in the full runs of builders 117 to 133). `ground-isolated` tallies every member into its maker's region when no
run names one, so the full run's condition is met wherever the target runs. A full run with a verdict folder of its own after
the mend, on `31082ea0` with main's `23de0c14` merged in: every target passed, 179 s of the 213 at 98 % of a quiet pace, 624 s of
the processor. The Makefile lanes ask those rows at
the end of a run and rebuild the deep report's table and the `w.*` files from them. A process that never asks pays a `getenv`.
Measured by `/usr/bin/time -l` on one warm start: a row costs +0.55 to +0.60 M instructions, where the file line cost 0.23 to
0.40 M and the Form library 16 M. The delivery flow (1,111 processes), a fresh image folder each, interleaved, old tree and new, in two rounds at load 5 to 7
(clock, seconds; old neither, new neither, old file, new row): 61.5, 67.3, 67.2, 72.7, then 62.0, 60.7, 60.6, 60.1. Four earlier
rounds under heavier load went from 59 to 96 s and say nothing. The first of these rounds is slower throughout, the second shows the
four within 2 s; so no slowdown is seen, and a difference under 2 s is not a finding. The rows and the old lines agree: 1,111 of each, 450.5 M and 450.6 M steps. The leaf is its
own file so that a process without `CK_WALKED` does not load it. Not shown: that a warm start is 0.9 M instructions (1.3%) longer
in this tree than in the one it came from, with the warm image 17.6 KB larger; the cause was not isolated.
  Builder 280 (Cursor, 2026-12-08): `form/warm-longer.ck` owns that gap as Form (`nums.load-search`):
  parts name warm-start-0.9m-longer / warm-image-17kb-larger / cause-not-isolated /
  row-vs-file-cost-known; `warm-longer-emit` refuses with `refuse-not-yet`; `form.warm-longer`
  answers `warm-longer-gap-held`. Isolating the warm-start delta, pinning image growth, and
  holding the row-vs-file cost are not written. Known by running: `ground/warm-longer-gap.ck`
  (17 meaning yeses).

## The bootstrap's size

How many lines `bootstrap/ck.c` has is asked of the file (`wc -l`, or `make check-c` against the tree it came from). There is no size it is meant to reach: a count of lines is not what the
cut is for. C keeps what Form cannot start without, and the doors; C that is there for convenience, or because the compiled path
could not yet do the thing, is to go, by making the compiled path able. `make check-c` (run by `make check-bare`) keeps one
direction: a tree holds no more lines than the tree it came from, so it moves only down. Everything else about the C is asked of
the file: `wc -l`, `git log --numstat -- bootstrap/ck.c`. It grew from about 2,300 for the compiled path: What walked gets
compiled (ac571cf, +130 lines, the walked ledger and the claim), What code marks is done once (8bc230e, +82), the calls code has
not made yet (a6940d8, +69), a second answer from code (7b8145a, +71), the nodes code gives back on a path it left (8eb726f,
+51), a file's digest in pieces and kept (8a905cb, 451ea3a, +105), the lens's code kept in a file (844135f, +44), a door to a
local peer (2763d14, +43).

Three piles, sorted by reading the file area by area (2026-12-07, builder 55; the ranges are of the file at 2,999 lines, counted
to the nearest ten and judged, not measured, so a line moving from one pile to another is a disagreement and not an error):

| Pile | Lines | What is in it |
| --- | --- | --- |
| 1. the sill: needed to start, or a door | about 1,400 | the includes, ABI and `die`/`put` (1-75); the host's functions: region, code pages, call, clock, symbol, guard, memory, and the doors of files, a local peer and a file in pieces (97-345, less what is in pile 2); `fb_open` and `fb_reset`, the layout rows read and the stack (347-420, 488-575); the digest leaf's call (about 12 lines of 576-624); the store's start (`store_init`, `catalogue`, `geti`, `mki`); `read_nodes`, `birth` (856-917); the walker: `push`, `enter`, `bound`, `callee`, `walk` and `apply` (918-1024, 1596-1659, 2061-2405); the operation surface a program names (`parts`, `base`: bind, bound, fast, hold, host, peek, close, fault; about 130 lines); `ask` and `serve` (2001-2060); notice, `file_node`, `open_image`; `command`, `main`, `ending` (2896-2999) |
| 2. convenience: Form could hold it today, or after a small addition | about 230 | `/ck.seen` rows (76-96, 21); the `CK_READS` notes (220-235, 16); the kept digests by a file's stat, their names and the folder bound (about 37 of 576-624, and `h_folder_bound`, `Kept`, about 30); the kept-code folder, its name check and its read and write (`kept_open`, `kept_file`, `kept_slurp`, and the branches of `(file ..)` that use them, about 88); the program's leading libraries (`leading_steps`, `program_node`, about 35) |
| 3. waiting on the JIT | about 1,370 | the store's tables: `rule`, `utf8_ok`, `hash`, `found`, `make`, `publish`, `regrow`, `idmake`, `index_id`, `setid`, `idof`, `cbytes`, `from_bytes` (about 195); the memory accounting of `room`, `further`, `fits_growth`, `charge` (about 85); marks, reclaim, commit, adopt, `forwarded`, the calls not made yet, `code_holds` (1025-1418, about 390, with the trust of writers: `vouches`, `clean`, `wrote`); suspension, the journal and landing (1419-1595, about 175); rooms, the words of an area, arithmetic and the bit operations of `base` (about 115); images at rest, their snapshot, load and save (2483-2700, about 280); the walked ledger's ends and the call of its choice (`walked_over`, `walked_choose`, about 70) |

What pile 2 holds that is here for convenience, as builder 62 (2026-12-07) found it by running. Every number is instructions retired
by `/usr/bin/time -l` for `(1 + 2)` from a warm image folder, old and new executable taken in turn, a copy of the tree under the
same kind of path for each (a long path costs a start about a million), spread under 0.1 M:
- A door costs every start. The seed's door rows are looked up by name at each start (`host.symbol`, `dlsym`): nine rows added to
  `form/doors.ck` (kill, ftruncate, opendir, readdir, closedir, lstat, utimensat, mkdir, geteuid) took a warm start from 64.52 M to
  64.78 M, about 25,000 an unused door. The 20 that stood then cost about 0.5 M of a 64.5 M start. I took the nine out again: a leaf
  over them (`ice/keep.ck` beside the ledger's) would have made every start pay 0.25 M to dissolve a part of C that a start does
  not run. The table has 32 cells (`leaves` of `fb.doors`); how many are used is asked:
  `make ask Q='file("form/doors.ck") ** :door.row | count'`.
- Looking the doors up when code is first born that is not the seed's own cells (frame, choice point, id) does not help: a warm
  start of `(1 + 2)` already births other code (the ledger's leaf), so all 29 are looked up there too (counted with a print in a
  scratch copy). It was tried and not kept. A second try by builder 63 (2026-12-07), filling a cell where the first code is born by
  scanning the born nodes for the seed's names, cost 0.37 M more, and went back to the eager fill.
- A table of door addresses written by `make header` cannot be: an address is the process's, moved by the loader's slide at each
  start, so a table of absolute addresses is wrong in the next process; a table of offsets from a symbol still needs that symbol
  found. What a start pays, builder 63 measured on a toy C program under the same kind of path: the loader binds each function a
  program names at every start, about 40,000 instructions each on macOS (imports of `ck`, as `dyld` reads them), and `dlsym` with
  `RTLD_DEFAULT` takes about 26,000 a name where `RTLD_NEXT` (or a handle) takes 10,000 to 12,000.
- Built from that, with no C line added: `bootstrap/fb.h` (written by `region/header.ck`) holds, under `CK_LATE` and `__APPLE__`
  only, 39 function-like macros (`socket`, `connect`, `mkdir`, `lstat`, `kill`, `sigaction`, `pthread_create`, `vm_copy` and the
  rest of the host's functions that `ck.c` names once or twice) that call the function through a static pointer found by
  `dlsym(RTLD_NEXT, name)` at its first call, and `die` with the name when the host lacks it (a missing platform function fails
  there, where it is called, and not at the load of every program). `h_symbol` asks `RTLD_NEXT` first and `RTLD_DEFAULT` after, so
  the seed's door rows are found at 11,000 and not 26,000. A warm start of `(1 + 2)` goes from 67.76-67.80 M to 66.14-66.16 M
  (-1.63 M, 2.4 %, spread under 0.03 M; the tree at 46219a5 with and without this change, copies under one kind of path, in
  turn). Flows, warm, in turn (a start's saving is in each): the Java render 1.5339 G, 1.5331 G before and 1.5324 G, 1.5319 G after
  (-1.3 to -1.4 M); the lens's words view of a file 9.8472 G before and 9.8493 G after (+2 M, inside its own spread of 2 M, a flow
  that ends by a different path); the kind check 174.32 G and 203.17 G before, 174.41 G and 203.21 G after (+0.04 to +0.09 G on
  runs whose two pairs differ from each other by 29 G, so nothing is read of it). Not measured apart: the delivery flow and the
  reader, beyond what `make check-full` runs. `make check-c` reads `bootstrap/ck.c` as 2,991 lines, as many as before.
- Not moved, and why: the peer door (`h_peer`, 43 lines) is run by a program that asks for a peer, not by every start, but its
  functions are the few the macros now make free; the door rows `opendir`, `readdir`, `utimensat`, `atexit`, `memcmp`, `munmap`
  were not added, because a row still costs the 11,000 of its lookup at every start and nothing in Form calls them; each of the
  piles 2's pieces is every start's work (above), so they stay in C with that reason.
  Builder 278 (Cursor, 2026-12-08): `form/peer-door.ck` owns that gap as Form (`nums.load-search`):
  parts name peer-door-not-moved / door-rows-unadded / kept-open-stays-c /
  delivery-reader-unmeasured; `peer-door-emit` refuses with `refuse-not-yet`; `form.peer-door`
  answers `peer-door-gap-held`. Moving the peer door into Form, adding only needed door rows,
  bounding kept_open cost, and measuring delivery/reader apart are not written. Known by running:
  `ground/peer-door-gap.ck` (17 meaning yeses).
- A policy walked at every start costs as well: the kept-code folder's own check (`kept_open`: mkdir, lstat, uid and mode) written
  as Form beside `owned-dir` in `region/rest.ck`, which already makes and checks the digests' folder the same way, took a start from
  64.50 M to 64.84 M (0.34 M, nearly all of it `dlsym` by name for `mkdir` and `getuid` and the text joins), and 18 KB more of
  `region/rest.ck` took 1.0 M (about 55 instructions a byte of file read and made into nodes at each start). So `kept_open`
  stays in C. `region/rest.ck` grew 3.6 KB (recipe 2, the handle); a warm start takes 0.05 to 0.11 M more for it (64.49 M to 64.55-64.60 M, 0.1 %): that is the one cost this change puts on a process that asks nothing, left because the alternative was 5 more bare reads. Names for those reads defined at the top of the file cost another 0.2 M at each start, so they are bound inside the recipe that is called.
  Builder 288 (Cursor, 2026-12-08): `form/rest-cost.ck` owns that gap as Form (`nums.load-search`):
  parts name rest-grew-3.6kb-handle / warm-start-pays-handle / asks-nothing-pays-rest /
  top-names-cost-0.2m; `rest-cost-emit` refuses with `refuse-not-yet`; `form.rest-cost`
  answers `rest-cost-gap-held`. Shrinking the rest handle, avoiding asks-nothing cost, and
  settling the bare-reads alternative are not written. Known by running:
  `ground/rest-cost-gap.ck` (17 meaning yeses).
- Moved: the bound of a folder (`h_folder_bound`, `Kept`, a member of `Host`, 16 lines of C) is `region/trim.ck`, Form read and
  walked only by a process that wrote a digest or kept code, when that process ends (`kept_trimmed`); it calls the host by the
  function addresses recipe 2 of `region/rest.ck` makes into a handle, as `region/rest.ck` does, so it needs no door row. It
  takes away the files used longest ago by the rule the C had, a pass of the folder for each file taken. Flows warm, old and new
  in turn: the reader 22.014 G both, the Java render 5.656 G both. A walk cannot run inside
  the run that wrote (`run` is not re-entered), so the bound is taken at the end and not after each write: a folder can stand
  over its bound while a long run writes, and a process killed before it ends takes none (the next that writes does). Against the
  old C (a scratch executable with the code folder held to 100 bytes, files with distinct times, a hidden file, a folder, a
  link, files of 0 bytes, 0 to 3 writes): 210 cases over seven seeds, the bound took files away in 191 of them, no difference in the files left; files of equal time are
  taken in name order where the C's `qsort` took them in no order. The digests' bound ran the same way over eight digests held to
  100 bytes (3 files left in each).
  Builder 284 (Cursor, 2026-12-08): `form/bound-end.ck` owns that gap as Form (`nums.load-search`):
  parts name bound-at-end-not-per-write / folder-can-stand-over-bound / killed-process-takes-none /
  equal-time-name-order; `bound-end-emit` refuses with `refuse-not-yet`; `form.bound-end`
  answers `bound-end-gap-held`. Trimming during a write, pinning killed-process trim, and settling
  equal-time order are not written. Known by running: `ground/bound-end-gap.ck` (17 meaning yeses).
- One executable (2026-12-11, builder 127): `seed-run` was the same file compiled a second time with `-DNUMERIC_PORT`, which
  kept the text side out; its guards and its own start were 28 lines of C. The bootstrap called with an image alone is the
  numeric port now (`ck IMAGE` runs as `ck execute IMAGE`, its start keyed apart from that one as before, and its process
  tallies nothing under `CK_WALKED`, as before), and `make` copies `ck` to `seed-run`. `make check-image` gives the same
  bytes cold, saved and entered, from a folder with the copy alone and as a member of a substrate. Instructions retired by
  `/usr/bin/time -l` for its requests against `ground/nums-image.ck`, old and new port in turn: cold 6.124-6.133 G old,
  6.131-6.132 G new; entered 0.487-0.490 G both. The port's file grew from 177 KB to 194 KB.
- Unified: `kept_slurp` read a file to the text as `h_file_kept` does; it asks `h_file_kept` now. `h_file_write` wrote its loop as
  `send_fd` does, and the pieces of `h_file_piece` and `h_file_kept` are one `pread_all`.
- The seed's `facts` the C keeps (`seed_facts`) are not the image's after an image is entered (155 with 2 children where the seed's
  stand at 234 with 34): a recipe of `region/rest.ck` called at the end is given the seed read again (`seed_node`).
  Builder 286 (Cursor, 2026-12-08): `form/seed-facts.ck` owns that gap as Form (`nums.load-search`):
  parts name seed-facts-not-image / image-155-vs-seed-234 / rest-rereads-seed-node /
  facts-kept-in-c; `seed-facts-emit` refuses with `refuse-not-yet`; `form.seed-facts`
  answers `seed-facts-gap-held`. Carrying facts into the image, dropping the end reread, and
  exposing a facts row are not written. Known by running: `ground/seed-facts-gap.ck`
  (17 meaning yeses).
- Not moved, with what keeps it: `/ck.seen` (21 lines) is written before the region exists and by every start, so a leaf is
  every start's, and it needs `kill` and `ftruncate`, 50,000 more; `CK_READS` (16) is asked by `getenv` for each read and its
  note needs the descriptor's path; the leading libraries (35) are read as records before any node is made. The statics that keep
  `adopt` and `forwarded` in C are not rows of the region: nothing reads them by name yet, and a row no program reads is
  kept for later.
  Builder 234 (Cursor, 2026-12-08): `form/adopt-rows.ck` owns that gap as Form (`nums.load-search`):
  parts name adopt-c-static / as-maker-c-static / forwarded-c-static / no-named-region-row;
  `adopt-rows-emit` refuses with `refuse-not-yet`; `form.adopt-rows` answers `adopt-rows-gap-held`.
  Region rows for those C statics, readable by name from Form, are not written. Known by running:
  `ground/adopt-rows-gap.ck` (17 meaning yeses).
  Builder 282 (Cursor, 2026-12-08): `form/start-c.ck` owns that gap as Form (`nums.load-search`):
  parts name ck-seen-stays-c / ck-reads-stays-c / leading-libs-stays-c /
  kill-ftruncate-extra-cost; `start-c-emit` refuses with `refuse-not-yet`; `form.start-c`
  answers `start-c-gap-held`. Moving `/ck.seen` after the region exists, path notes without
  getenv, and leading libraries after the first node are not written. Known by running:
  `ground/start-c-gap.ck` (17 meaning yeses).

What pile 3 lacks, named. Each of these is read from this page's own measurements, not new ones:

- The entry from the walker into compiled code is not what holds the store in C; the baseline's cost for each operation is.
  A compiled find (`form/store.ck`) and a compiled make (`store.joined`) exist and agree with the C over
  `ground/region-describes-itself.ck`. Measured by builder 56 (2026-12-07) as instructions retired by `/usr/bin/time -l`, a warm image
  folder, the difference of two counts of rounds divided by the rounds between, the answers looked at; the probes are words in a
  scratch folder and are not kept:
  - Where the walker is C it already calls code by a cell: the leaf the seed holds in the cell of frame (every return), of
    choice-point (every fail) and of id (every digest) is born once and called by `host.call`, an indirect call with eight
    registers and no landing; `cell_leaf` is that entry, and `ledger_call` enters the ledger's and the tally's leaves the same way.
    The call itself is a few dozen instructions by reading `h_call`; it was not measured apart.
  - From walked code (the `native` operation, or a binding's faster form) the entry is `apply`, `execute_code`, `landed`, `called`.
    A leaf that is one load, entered once a round of `(all (let i (range 0 N) ..))`, takes 4,070 to 4,115 instructions and 187 ns
    a round where the same round with the answer in place of the call takes 2,296 to 2,328 and 113 ns: the entry is about 1,800
    instructions and 75 ns. A `sample` of it put about half its time in the two reads of the clock `called` makes for `coded`. The runtime now samples
    `timed` and `coded` with the uptime clock on both macOS ABIs. Program clocks and deadlines
    keep their monotonic time base. `ground/profile-clock.ck` executes a compiled function and
    checks its result, the growth of the code-time counter and monotonic program time.
  - In a start with no code attached (`CK_NO_BOOT=1`, so no claim moves the loop, and the same to the digit twice) a find
    from a walked loop is 22,335 instructions a round: 7,970 the loop alone, about 10,200 the entry (the glue of `native` is walked
    there), about 4,200 the find. The 20,000 this page kept was that round, whose find is a fifth of it.
  - The find called from compiled code in a compiled loop, so with no walker, is 3,634 instructions for a 32-byte leaf (3,600 to
    3,800 over four pairs), and its hash is 2,155 of them: 67 instructions a byte where the C's `hash` is a load, an xor and a
    multiply, about 4 a byte. The baseline's leaf for `store.mixed` (180 instructions, read with `llvm-objdump` from a scratch
    assembly of its bytes) takes about 42 a byte: arguments and the loop's places kept in the frame, the prime made again by four
    instructions each time, a check of the shift count against 63 and of the subtraction though both are constants, and the status
    words. Eight steps written out in the source (a copy of `form/store.ck` whose `store.mixed` takes `k = 8` unrolled) took the
    hash from 2,155 to 1,625, a quarter.
  So the store waits for the emitter and not for the call: a compiled find at 3,600 where the C's make costs 1,000 to 2,000 would
  make every node the walker makes dearer, and the four flows would pay it. The marks, the journal and the landing are called once
  per step or per fail and are in the same case. What would move the hash toward the C's is what `.kit/jit/next.md` names first
  (widths, so a shift by a constant and a subtract that cannot overflow carry no status; lets and loop arguments in registers) and
  a constant kept in a register out of the loop. The entry from walked code, 1,800, is about one walked step.
  Builder 242 (Cursor, 2026-12-08): `form/store-find.ck` owns that gap as Form (`nums.load-search`):
  parts name find-twice-c-make / store-waits-emitter / hash-toward-c-unreached /
  const-out-of-loop-missing; `store-find-emit` refuses with `refuse-not-yet`; `form.store-find`
  answers `store-find-gap-held`. Closing find to the C's make with emitter leaf rows and a
  hoisted loop constant is not written. Known by running: `ground/store-find-gap.ck` (17 meaning yeses).
  - What the emitter does now, builder 58 (2026-12-07), instructions retired by `/usr/bin/time -l`, the difference of two counts of
    rounds over the rounds between, old and new executable taken in turn in a warm image folder, four rounds each: a shift by a
    constant 0 to 63 is one `lsl` or `lsr` and a `band` by 2^k-1 (k 1 to 62) one `and` (`emit.immediate?`, `emit.immediate`; a
    shift count outside 0 to 63 and any other mask take the old row, status and all), and a constant is built from the chunks that
    are not the padding, by `movz` or by `movn` whichever leaves fewer (`emit.constant`, which `emit.number` and the lean tier's
    `form.num` both call). The hash of 32 bytes (four `store.mixed` of 8 steps in a compiled loop) went from 1,432 to 1,208 (1,206
    to 1,209 over four rounds; the old 1,432 to 1,433), 45 to 38 a byte; the find of every node of a warm image (105,525 nodes, one
    pass) from 347.5 M to 324.5 M, 3,293 to 3,075 a node (spread 1.3 M); the Java render 12.649 G to 12.702 G and the reader 24.212
    G to 24.262 G in a fresh image folder each, so a start that compiles the compiler pays about 50 M for its larger source and these
    flows do not use enough of the hash to win it back. The store's find is still twice the C's make; what is left in the leaf is
    the frame places and the status of every subtraction (widths / `wsub` so a subtract that cannot overflow carries no status), none of
    which is a row of the emitter's data yet.
    Builder 242 (Cursor, 2026-12-08): `form/store-find.ck` owns that residual as Form (`nums.load-search`):
    parts name find-twice-c-make / store-waits-emitter / hash-toward-c-unreached /
    const-out-of-loop-missing; emit refuses; `form.store-find` answers `store-find-gap-held`.
    Known by running: `ground/store-find-gap.ck` (17 meaning yeses).
    Builder 59 (2026-12-07): `emit.sure-cmp?` takes a sure int equality or `lt` against a
    constant outside floor (`emit.constant?` on the right), so `emit.flags` / `cmp` replace the nine-word status dance for those
    tests; `ground/code-on-nodes.ck` holds 78 shapes (was 63) against the walker. Hash-leaf instruction
    deltas are for an AArch64 host (`/usr/bin/time -l`); this Linux x86_64 checkout verifies structure and bare reads only.
    Builder 60 (2026-12-07): small `add`/`sub` of a non-negative constant left omit the status dance (`addi`/`subi`);
    `store.mixed` / leaf-hash / kid-hash / `store.width` use `wadd`/`wsub` on the hot counters and offsets so those ops are
    sure without overflow tracking.
    Builder 61 (2026-12-07): lets in registers when `(r + 1) < 25` — value at `r + 1`, spill, `mov` into `r` for the
    body (body at `r + 1`), with `emit.let-k` / `emit.let-r` notes so `emit.argument` reads as `mov` from the home
    register instead of a frame slot; `emit.after` matches the register path. Kept lets keep their prior shape.
    A let takes a register only where the value and the body fit above it, counted by `emit.need` (`emit.in-reg?`, the one
    place `emit.letting` and `emit.after` both ask); before, any let below register 24 took one, and a recipe of three lets over
    a call of four arguments left the call too few registers and the compile answered nothing (`store.content-of`,
    `ground/region-describes-itself.ck`), which made the store's find walk: 11.8 G a pass over 137,800 nodes against 0.43 G
    compiled (27 times), by `/usr/bin/time -l` in a warm image folder, three and one pass taken in turn.
    Builder 62 (2026-12-07): full width env — `emit.env` carries `widths`; `emit.bind` takes `narrow?`;
    `emit.widths-of` / `emit.narrow?` mint; `emit.math` wraps `add`/`sub`/`mul` as `wadd`/`wsub`/`wmul` when
    both sides are narrow. Spreads and constructors updated in `form/baseline.aarch64.ck`,
    `form/compile.aarch64.ck`, and `form/base.aarch64.ck` (including positional `free`/`within` reads that
    had assumed six fields). `emit.narrow?` proves a range before dropping overflow checks: an int is
    narrow only when `0 ≤ x < 2^31`; loads only when width `< 4`; arithmetic does not propagate narrow
    through `add`/`sub`/`mul` (only `band`/`bor`/`bxor`). Boundary mul/add vs max int64 held in
    `ground/code-on-nodes.ck` against the walker. Bare reads 641. That file's last row of the immediate sweep now names the
    shapes that decline (the indexes of its cases, `(91 (8 9 13 19 20 24 41 66 86 87 88 90) 0 0)`: the seven shifts and masks
    whose count is outside 0 to 63 or whose operand may be a node, `(x = 0)` of an argument that may be a node, which needs floor, and the four products
    and sums that overflow), where it held a count of those that compile that had never been what the substrate run gave: a
    shape that stops compiling is then a new index, and the one the walker answers is seen by name.
    Hash-leaf instruction deltas need an AArch64 host; this Linux x86_64 checkout verifies structure only.
    Builder 63 (2026-12-07): spans — one check per access run off one base on the template path
    (`form.old` / `emit.fn`). `emit.span-place` / `emit.span-const` / `emit.span-of` scan the row
    body; the first access at `lo` widens `tst`/`addi` to `maxw` and `hi-lo+maxw`. Span-ok is
    held in x17 at runtime (`movz` 0 before the widened check, 1 only after it passes; serve clears
    it). Later covered loads `cbz x17` to their own serve so a widened check that fell back still
    keeps per-load bounds. Compile-time note `emit.checked` still names the covered set and clears
    on stores and non-keeper nodes. Form.old 2-load floor code 138 words vs 142 before; 3-load
    still under the pre-cut size. `rooms` shapes include `(wadd (load 12 p 8) (load 12 (p + 8) 8))`
    with `t12 - 8` so the last-word pair is walked and natively compared. Bare reads stay 641.
    The optimizing form already had `form.spans`; this cut is the template emitter.
    Builder 64 and 65 (Cursor, 2026-12-07; a bare multi-arm `choice` as a floor value, then the surface `list` constructor, in
    `form/compile.aarch64.ck`) are taken out again by the Claude builder 63, because running them on AArch64 showed what a
    Linux x86_64 checkout could not: their pins were `aapcs64` rows and no machine that ran them judged them. Known by running
    the shapes through `(compile f)` and then `(call f a)` (`ground/code-on-nodes.ck`, and a probe of eight bare choices,
    alone and as members of the substrate): each bare `choice` compiled and then answered `(fault crash)` instead of the
    walker's first answer (`{x | (choice 7 8)}`, `(choice (x + 1) y)`, `(1 + (choice x y))` all the same), so
    `ground/compiles-a-recipe.ck` also saw `{a b | (choice a b)}` compile where it pins a refusal; and `(list x)` compiled
    to the evaluated list `(list 7)` where the walker answers the expression `(list $0)`: surface `list` is data to the
    walker, not a constructor, so a floor path that builds it differs in meaning, not in speed. What `ground/expect.ck` holds
    for those five shapes now is that they answer as the walker does (`walker`): the two bare multi-arm value choices are
    `walker` again after Builder 73 (below); the surface `list` shapes are `code` since Builder 72.
    Builder 66 (2026-12-07): Form non-inlined call. `form.inlines?` matches
    `emit.inlines?` (decline past size 63), so a callee such as `walk.args`
    (118) is a real `form.k-call` with `form.saved` lives instead of an inline.
    Pins a size-120 sibling call: floor under Form takes three rows with
    `form.fell` 0, and `#1211` of 0 and 1 agrees with the walker (1014, 1158).
    Bare choice taken as code in Builder 71; surface list as data taken as code in Builder 72.

    Builder 81 (Cursor, 2026-12-07): Form `walk.kind` opens choice points for `choice` /
    `all` / `outcome`, cuts bare, and pushes escape frames for `all`/`outcome`
    (`walk.choice-open`, `walk.push-escape`, `walk.cutto`). `outside` stays in C.
    Pin unchanged at `ground/compiled-eval.ck`.

    Builder 82 (Cursor, 2026-12-07): Form `outside` via `walk.outside` / `walk.again`
    (activation copy, clear OWN, copy args). Pin unchanged at `ground/compiled-eval.ck`.

    Builder 88 (Cursor, 2026-12-07): frame cell holds `walk.go-lite` on amd64 (ret-only
    decline-eval loop over `walk.ret`) and `walk.go` on aarch64. `form/walk-eval.ck` binds
    both; `form/walk.ck` / `form/seed.ck` wire the frame. Pin unchanged at
    `ground/compiled-eval.ck`.

    Builder 93 (Cursor, 2026-12-07): leaf-first busy protocol. Once `form/walk.ck` replaces
    ice's frame leaf, C tries the leaf before each eval with busy; a 0 declines to C's
    remaining eval. `walk.ret` loads `k` from head and declines unless mode is ret. Pin
    unchanged at `ground/compiled-eval.ck`.
    Builder 99 (Cursor, 2026-12-07): `x64.floor` lowers `leaf`/`blueprint`/`byte` and
    runtime area `load`/`store` (variable area index), so `walk.eval` and `walk.go` floor
    on amd64. Frame still holds `walk.go-lite` until that leaf is held under boot. Pin
    at `ground/compiled-eval.ck` asks `x64.floor` of both on amd64.

    Builder 75 (Claude, 2026-12-07), what that protocol met on AArch64, known by running. The frame
    cell holds `walk.go-lite` there too (`form/walk.ck`): with `walk.go` held, C's leaf-first call enters
    `walk.eval` from the first eval of the start, and the start faults at `emit.floor` of `walk.restore`
    (`not bound: form/walk.ck`). One cause is in the C and was seen: the leaf answers 1 (`walk.value`) for an
    eval step it took, and the C reads a positive answer as a popped frame (`fr[r.v].k != W->k`, the
    "holds no walker" die); a one-line change in the leaf block that tells an eval entry from a return
    entry moved the die to the fault above, so more than that line is wrong, and I did not find the rest.
    `ground/compiled-eval.ck` holds (`walk.go` answers its cases); what no case reaches is the compiler
    walking under it. `walk.go` stays bound in `form/walk-eval.ck`, and `walk.go-lite` gives the same
    returns that ran from #64 to #68. A leaf entered with `busy` below 0 declines (`walk.go`, `walk.go-lite`):
    `region/leaves.ck` births the seed's leaf with `(native seed-return -1)`, since `native` hands the leaf
    the live region and the leaf now reads its `k` and mode there. The leaves' comparison sets the mode of
    both region copies to ret before each return.
    Builder 102 (Cursor, 2026-12-07): frame cell holds `walk.go` under boot. C's leaf-first
    path treats a positive answer from an eval entry as a step taken (`from_eval`), not a
    popped frame — Builder 75's die. `walk.eval` declines every busy eval (`{| 0}`) so the
    compiler still walks in C until Form binding lookup (Builder 104). Pin unchanged at
    `ground/compiled-eval.ck` (#33). Known by running: `form/walk.ck`, `ground/add.ck` under
    `CK_IMAGES`, `ground/compiled-eval.ck`.
    Builder 104 (Cursor, 2026-12-07): Form binding lookup for `walk.eval`.
    `walk.bound` / `walk.newest` / `walk.outer` match C's `bound`/`newest` over own and
    outside rows; `walk.applies?` declines when the hit is `step` or a lazy so C's
    `apply` still runs those. Otherwise `walk.kind` takes the step under the floor with
    the binding in hand. Pin unchanged at `ground/compiled-eval.ck` (#33). Known by
    running: `form/walk.ck`, `ground/add.ck` under `CK_IMAGES`, `ground/compiled-eval.ck`.
    The x86-64 emitter computes each conditional skip from the actual reload width for both
    constant and indexed framebuffer accesses. No stored node file holds a leaf with the older
    skip (each tracked `.ck` searched for its bytes, builder 103), and kept code and images are
    named by the compiler and the seed, so publication copies code as it is, in a single
    write-and-seal cycle.
    Builder 119 (Cursor, 2026-12-07): Form apply for `step` under the floor.
    `walk.eval` calls `walk.goes` when `walk.applies?` holds; `walk.goes` enters a
    non-lazy composite impl with the unevaluated node, using C's `sees_of` as the
    new activation's lim, and declines a code leaf or a lazy so C's `apply` still
    runs those. `walk.down` is Form's `under`. Nested loads in `store` args are
    bound first so `emit.floor` still installs `walk.eval`/`walk.go` on AArch64
    (`compiled-eval` stays `#33`). Uses++ still omitted. Remint keeps
    `x64.address-run`. Pin unchanged at `ground/compiled-eval.ck` (#33). Known by
    running: `form/walk.ck`, `ground/add.ck` under `CK_IMAGES`,
    `ground/compiled-eval.ck`.
    Builder 121 (Cursor, 2026-12-08): Form apply for `lazy` under the floor.
    `walk.goes` enters a lazy composite with the unevaluated node and `sees_of`,
    and keeps the caller's cut (C: only non-lazy apply with a node resets cut to
    `ncp`). Code leaves still decline to C. Uses++ still omitted. Remint keeps
    `x64.address-run`. Pin unchanged at `ground/compiled-eval.ck` (#33). Known by
    running: `form/walk.ck`, `ground/add.ck` under `CK_IMAGES`,
    `ground/compiled-eval.ck`.
    Builder 123 (Cursor, 2026-12-08): Form apply counts `uses++`. `walk.goes`
    loads `fb.binding-uses`, adds one, and stores through the constant
    `fb.bindings-area` / `fb.outside-area` (a store whose area is a register
    faults under the floor). Matches C `B(b)->uses++` so Form-entered step/lazy
    count toward heat. Code leaves still decline; remint keeps `x64.address-run`.
    Pin unchanged at `ground/compiled-eval.ck` (#33). Known by running:
    `form/walk.ck` under `CK_FB=/ck.uses`, `ground/add.ck` under `CK_IMAGES`,
    `ground/compiled-eval.ck`.
    Builder 125 (Cursor, 2026-12-08): code-leaves gap owns the remaining Form-apply
    not-yet (code leaf still declines to C; exec-only post-publish patch missing).
    `form/code-leaves.ck` / `ground/code-leaves-gap.ck`; remint keeps `x64.address-run`.
    Builder 79 (Claude, 2026-12-09): `walk.go` against the walker before it, and three places where they
    differed. `walk.go` takes eval steps only from the moment `form/walk.ck` holds it to the end of that
    file's run (a later run of the process begins with it as its seed's door and calls it for returns
    alone), so those steps met few nodes. An ask from a second process that landed there met three things.
    (1) `walk.again` handed `walk.copy-words` its area as an argument; a store into an area that comes in
    a register is declined under the floor (Builder 123 met the same), the leaf answered `k` 3, and the C
    reads that as "the cell of frame holds no walker": every `(outside x)` taken by `walk.outside` with
    room in hand died so, and `(outcome (outside x))` is what an ask is. The copy names its area now.
    (2) `walk.kind` answered a node whose blueprint lies above `lane` as itself, with or without a
    binding's package behind it; the C faults `unbound` for an entry that is no kind. It declines there
    now and the C decides. (3) A layer's end gave every outside binding made under it the sight of the
    whole layer (`walk.sees-out`), also when the layer was the program's own and the binding came from an
    ask or from `(outside (bind ..))` inside it: such a binding then saw itself, and a
    `(lazy (.. (base $0)))` ran itself until `full` of activations or arguments. The seed's own leaf did
    the same, since `walk.ret` is one recipe for both. A layer entered from the program (its activation's
    limit holds the own bit) now leaves outside bindings as they were made; `(outside (layer x))` joins
    them as before (`spec/core-operations.md`, entry 101).
    `ground/compiled-eval.ck` no longer only asks whether the leaves compile: on AArch64 it holds `walk.go`
    in the cell of frame, runs ten nodes before and under it, puts the cell back and answers the cases that
    differ with the counts (`check-native`); on the tree before this it dies at the first. `ground/from-outside.ck`
    holds (3) for the seed's leaf. Known by running each under `CK_NO_BOOT` and from an image.
    The kept leaves of `walk.go` and `walk.restore` were named by a key that held the entry's own node, the
    target and the compiler, and not the recipes the leaf is made of: a change in `form/walk-eval.ck` or
    `form/walk-recipes.ck` kept the name, so a tree read the leaf another tree had kept in the shared folder.
    Seen: with the shared folder's kept code copied beside fresh folders, the comparison above ran without
    end on the leaf of a tree before mend (3); the first `check-native` of this work did the same and was
    stopped by hand. The key now holds the ids of `form/walk-eval.ck` and `form/walk-recipes.ck`, each read
    by name (`form/walk.ck`), and the same copy answers `#33`.
    With `(all (start.built "form/walk-eval.ck"))` in the key instead, `ground/region-describes-itself.ck`
    under a share ran its walked reference of a content hash until `full` of nodes. That is what the
    program's sample did when it fell on a large leaf after the start's handles had moved, before what a
    choice makes was given back while it stays open (A store area larger than its reservation, below);
    the other key was not tried again.
    Not there: the comparison on amd64 (`x64.floor`'s leaf is only asked to exist there); a decline of the
    walker's leaf is still a die and not a step the C takes; a lazy with `base` bound by `(bind ..)` inside
    a layer of its own sees itself by the layer's rule and runs until `full` (`(seq (layer (bind add (lazy
    (base $0)))) (add 1 2))`), which is what the rule says and may not be what `base` should mean; and an
    ask that lands while the program's own `(outside (layer x))` is open is joined to that layer.
    Builder 127 (Cursor, 2026-12-08): heat e-graph right-const flatten (non-identity).
    `opt.egraph` rebuilds right-const add/sub when normalized `k ≠ 0`; keeps the
    tree when `k = 0` (overflow) and never peels eq to `yes`. Code-leaf Form apply
    still declines under `emit.floor` (no `call`). Darwin left alone. Known by
    running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egflat`.
    Builder 133 (Cursor, 2026-12-08): heat e-graph right-const mul flatten.
    `opt.norm-mul` / `rebuild-mul` with multiplicative identity 1; egraph flattens
    only when every factor is positive (`0 < k` and `0 < f`) so intermediate signed
    overflow is preserved — `((n*2)*3)` → `(n*6)`; negative factors and `*0`/`*1`
    stay. Code-leaf still floor-blocked. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egmul` (meaning + overflow pins).
    Builder 140 (Cursor, 2026-12-08): heat e-graph distribute mul over add/sub.
    `opt.distrib-mul` with positive factor and addend only; `((n+1)*3)` → `(n*3)+3`.
    Code-leaf still floor-blocked. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egdist`.
    Builder 144 (Cursor, 2026-12-08): heat e-graph commute left-const mul.
    `opt.commute-mul` turns `(k*n)` into `(n*k)` so flatten/distrib see a right
    factor; `((2*n)*3)` → `(n*6)`, `(3*(n+1))` → `(n*3)+3`. Negative left factors
    commute then stay mul. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcomm`.
    Builder 146 (Cursor, 2026-12-08): heat e-graph flatten left-const add chains.
    `opt.commute-add` rewrites `((k+n)+m)` → `(n+(k+m))` when both addends are int
    leaves and the sum stays an int leaf; bare `(k+n)` stays left-const so leftov
    overflow keep holds. Code-leaf still floor-blocked. Darwin left alone. Known by
    running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcadd`.
    Builder 149 (Cursor, 2026-12-08): heat e-graph double-add strength.
    `opt.double-add` rewrites `(n+n)` → `(n*2)` so mul flatten can fire;
    `((n+n)*3)` → `(n*6)`. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egdbl`.
    Builder 151 (Cursor, 2026-12-08): heat e-graph zero-sub cancel.
    `opt.zero-sub` is a yes/no predicate; egraph rewrites `(n-n)` → `0` when both
    sides match, so `((n-n)+5)` → `5`. Code-leaf still floor-blocked. Darwin left
    alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egzsub`.
    Builder 153 (Cursor, 2026-12-08): heat e-graph same-base add combine.
    `opt.combine-add` rewrites `((n+k)+(n+m))` → `((n+n)+(k+m))` when both addends
    are right-const and bases match, then double-add/mul flatten; `((n+2)+(n+3))`
    → `(n*2)+5`. Code-leaf still floor-blocked. Darwin left alone. Known by
    running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcomb`.
    Builder 155 (Cursor, 2026-12-08): heat e-graph factor common mul.
    `opt.factor-mul` rewrites `((n*k)+(n*m))` → `(n*(k+m))` when both factors are
    positive int leaves on the same base; `((n*2)+(n*3))` → `(n*5)`. Code-leaf
    still floor-blocked. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfac`.
    Builder 156 (Cursor, 2026-12-08): heat e-graph factor common sub.
    `opt.factor-sub` rewrites `((n*k)-(n*m))` → `(n*(k-m))` when both factors are
    positive int leaves, `m < k`, and the difference stays a positive int leaf;
    `((n*5)-(n*2))` → `(n*3)`. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfsub`.
    Builder 159 (Cursor, 2026-12-08): heat e-graph same-base sub combine.
    `opt.combine-sub` rewrites `((n+k)-(n+m))` → `(k-m)` only when the shared
    base is an int leaf and both `const-add`s and `const-sub` stay int leaves,
    so overflow silence of the removed adds is preserved; symbolic
    `((n+5)-(n+2))` is left alone. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcombsub`.
    Builder 167 (Cursor, 2026-12-08): heat e-graph same-base mul combine.
    `opt.combine-mul` rewrites `((n*k)*(n*m))` → the product of both factors
    only when the shared base is an int leaf and both `const-mul`s (and the
    outer product) stay int leaves, so overflow silence is preserved; symbolic
    `((n*2)*(n*3))` is left alone. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcombmul`.
    Builder 171 (Cursor, 2026-12-08): heat e-graph factor bare same-base as one.
    `opt.factor-one` rewrites `((n*k)+n)` / `(n+(n*k))` → `(n*(k+1))` and
    `((n*k)-n)` → `(n*(k-1))` when the shared base matches, the coefficient is a
    positive int leaf, and `const-add`/`const-sub` stays a positive int leaf.
    Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfone`.
    Builder 173 (Cursor, 2026-12-08): heat e-graph factor common right mul.
    `opt.factor-right` rewrites `((n*k)+(m*k))` → `((n+m)*k)` and
    `((n*k)-(m*k))` → `((n-m)*k)` when both right factors are the same positive
    int leaf. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfright`.
    Builder 175 (Cursor, 2026-12-08): heat e-graph factor bare same coeff.
    `opt.factor-coeff` rewrites `((n*k)+k)` / `(k+(n*k))` → `((n+1)*k)` and
    `((n*k)-k)` → `((n-1)*k)` when the shared coefficient is a positive int leaf.
    Returned bare (no re-egraph) so distrib cannot undo; leftdist/distrib NF is mul.
    Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfcoeff`.
    Builder 177 (Cursor, 2026-12-08): heat e-graph cancel add base from sub.
    `opt.cancel-add` rewrites `((n+k)-n)` / `((k+n)-k)` → the other addend when
    the subtracted side matches the add's left. Offset cancel `((n+k)-k)` left to
    norm (overflow cn-max kept). Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcancel`.
    Builder 179 (Cursor, 2026-12-08): heat e-graph cancel mul/div same factor.
    `opt.cancel-div` rewrites `((n*k)/k)` → `n` when `k` is a positive int leaf
    (left-const mul commutes first). Does not cancel bare `n/1` (factor-right pins).
    Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcdiv`.
    Builder 181 (Cursor, 2026-12-08): heat e-graph cancel mul/mod same factor.
    `opt.cancel-mod` rewrites `((n*k)%k)` → `0` when `k` is a positive int leaf
    (left-const mul commutes first). Also `n%1` → `0`. Heat pins `cancelmod` /
    `cancelmodL` / `modone`. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmod`.
    Builder 183 (Cursor, 2026-12-08): heat fold/e-graph mul-one and add-zero.
    Fold strips `*1`. E-graph add strips bare `(0+x)` and rebuilds when the
    normalized addend is 0; mul rebuilds when the factor is 1. Fold does not strip
    `*0` (keeps mulzero fault-on-bad-arg). Sub-arm still keeps `k=0` (offset /
    cn-max). Heat pins `mulone` / `onemul` / `nestedcm`. Code-leaf still
    floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egident`.
    Builder 185 (Cursor, 2026-12-08): heat e-graph cancel double negation.
    `opt.cancel-neg` rewrites `((n*-1)*-1)` → `n` when both factors are int leaf
    `-1` (left-const via commute). Heat pins `negneg` / `negnegL` / `negnegR`.
    Offset cancel still deferred (cn-max). Code-leaf still floor-blocked. Darwin
    left alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egneg`.
    Builder 187 (Cursor, 2026-12-08): heat e-graph signed mul flatten.
    `opt.norm-mul` multiplies int-leaf factors of either sign (not only `k>0`),
    so `((n*-2)*-2)` → `(n*4)` and `((n*-2)*3)` → `(n*-6)` when `const-mul`
    holds. Zero factors left alone. Heat pins `neg2` / `neg3` / `negmix`.
    Offset cancel still deferred. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsign`.
    Builder 189 (Cursor, 2026-12-08): heat e-graph reduce mul/div by divisor.
    `opt.reduce-div` rewrites `((n*k)/d)` → `(n*(k/d))` when `k` and `d` are
    positive int leaves and `d` divides `k` exactly (`const-mul` check). Same-factor
    cancel still `opt.cancel-div`. Heat pins `divreduce` / `divreduceL`. Offset
    cancel still deferred. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrediv`.
    Builder 191 (Cursor, 2026-12-08): heat e-graph reduce mul/mod by modulus.
    `opt.reduce-mod` rewrites `((n*k)%m)` → `((n*(k%m))%m)` when `k` and `m` are
    positive int leaves and `0 < (k%m) < k`. Exact multiple → `0` (same as cancel).
    Heat pins `modreduce` / `modreduceL`. Offset cancel still deferred. Code-leaf
    still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egremod`.
    Builder 193 (Cursor, 2026-12-08): heat e-graph signed reduce/cancel mul/div.
    `opt.reduce-div` / `opt.cancel-div` accept a non-zero int-leaf divisor of either
    sign (exact `const-mul` check); quotient may be negative. Heat pins `divreduceN` /
    `divreduceNL` / `divreduceMix` / `canceldivN` / `canceldivNL`. Offset cancel still
    deferred. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsdiv`.
    Builder 195 (Cursor, 2026-12-08): heat e-graph signed reduce/cancel mul/mod.
    `opt.reduce-mod` / `opt.cancel-mod` accept a non-zero int-leaf modulus of either
    sign; reduced factor may be negative. Bare `n%-1` → 0. Heat pins `modreduceN` /
    `modreduceNL` / `modreduceMix` / `cancelmodN` / `cancelmodNL`. Offset cancel still
    deferred. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsmod`.
    Builder 197 (Cursor, 2026-12-08): heat e-graph nested mod reduce.
    `opt.reduce-mod-nest` rewrites `((n%m)%k)` → `(n%k)` when `m` and `k` are
    non-zero int leaves and `k` divides `m` (`const-mod`). Idempotent `m=k`
    included. Heat pins `modid` / `modnest` / `modnestL`. Offset cancel still
    deferred. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egmnest`.
    Builder 199 (Cursor, 2026-12-08): heat e-graph nested div reduce.
    `opt.reduce-div-nest` rewrites `((n/a)/b)` → `(n/(a*b))` when `a` and `b` are
    non-zero int leaves and `const-mul` holds. Heat pins `divdiv` / `divdivN`.
    Offset cancel still deferred. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egdnest`.
    Builder 201 (Cursor, 2026-12-08): heat e-graph add-of-negative to sub.
    `opt.add-neg` rewrites `(n+-k)` / `(-k+n)` → `(n-k)` when the int-leaf addend
    is negative and `const-sub` holds. Returned without re-egraph so rebuild-add
    cannot undo. Heat pins `addneg` / `addnegL`. Offset cancel still deferred.
    Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egaddneg`.
    Builder 203 (Cursor, 2026-12-08): heat e-graph sub-arm add-of-negative after
    rebuild. `((n+k)-m)` / nested `((n-a)-b)` that norm to `(n+-p)` become `(n-p)`
    via `opt.add-neg` on the rebuilt add; `k=0` still keeps the hit so offset cancel
    `((n+k)-k)` / cn-max stay deferred. Heat pins `subneg` / `subnest`. Code-leaf
    still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsubneg`.
    Builder 205 (Cursor, 2026-12-08): heat e-graph mul-by-minus-one and double-neg.
    `opt.mul-neg` rewrites `(n*-1)` / `(-1*n)` to `(0-n)` when the other factor is not
    itself a mul (nested coeff combine stays with norm-mul). `opt.double-neg` strips
    `(0-(0-n))` → `n`. Heat pins `mulneg` / `mulnegL` / `doubleneg`; lkeep/dkeep now
    sub. Offset cancel / cn-max still deferred. Code-leaf still floor-blocked. Darwin
    left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egmulneg`.
    Builder 207 (Cursor, 2026-12-08): heat e-graph add-arm add-neg after rebuild.
    When norm-add on an add yields a negative int leaf (e.g. `((n-3)+1)` → `(n+-2)`),
    run `opt.add-neg` on the rebuilt form so it becomes `(n-2)`. Heat pin `subadd`.
    Offset cancel / cn-max still deferred. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egaddnegtail`.
    Builder 209 (Cursor, 2026-12-08): heat e-graph negate-of-sub.
    `opt.neg-sub` rewrites `(0-(a-b))` → `(b-a)` after double-neg on the sub arm.
    Heat pins `negsub` / `negsub3`. Offset cancel / cn-max still deferred. Code-leaf
    still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egnegsub`.
    Builder 211 (Cursor, 2026-12-08): heat e-graph negate-of-add.
    `opt.neg-add` rewrites `(0-(a+k))` / `(0-(k+a))` → `((0-k)-a)` after neg-sub
    on the sub arm when one addend is an int leaf. Heat pins `negadd` / `negaddL`.
    Offset cancel / cn-max still deferred. Code-leaf still floor-blocked. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egnegadd`.
    Builder 213 (Cursor, 2026-12-08): heat e-graph sub-of-neg.
    `opt.sub-of-neg` rewrites `(k-(0-n))` → `(k+n)` on the sub arm (after neg-add).
    Does not reassociate `(k+(n-m))` (overflow domain preserved). Heat pins `sofneg` /
    `sofneg5` plus boundary agree for sofneg at signed MIN and for nested `addsub`.
    No exact `opt.nodes` pins. Offset cancel / cn-max still deferred. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsofneg`.
    Builder 215 (Cursor, 2026-12-08): heat e-graph right-assoc add flatten.
    `opt.add-right` rewrites `(k+(n+m))` → `(n+(k+m))` when `k`,`m` are int leaves
    (const-add must fit). Heat pins `radd` / `radd2`. No `/1` peel (kind). No exact
    `opt.nodes` pins. Offset cancel / cn-max still deferred. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egaddright`.
    Builder 217 (Cursor, 2026-12-08): heat e-graph add-of-neg.
    `opt.add-of-neg` rewrites `(k+(0-n))` / `((0-n)+k)` → `(k-n)` when `k` is a
    non-negative int leaf (keeps signed-MIN failure domain). Heat pins `addofneg` /
    `addofnegL` plus boundary agree at signed MIN. No `/1` peel; no `(k+(n-m))`
    reassoc. No exact `opt.nodes` pins. Offset cancel / cn-max still deferred.
    Darwin left alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egaon`.
    Builder 219 (Cursor, 2026-12-08): heat e-graph sub-right const flatten.
    `opt.sub-right` rewrites `((k-n)-m)` → `((k-m)-n)` when `k`,`m` are int leaves,
    `k-m` fits, `k≥0` and `k≥m` (keeps signed-MIN failure domain). Heat pins
    `ksubn` / `ksubn2` plus boundary agree at signed MIN. No `/1` peel; no unsafe
    add-sub reassoc. No exact `opt.nodes` pins. Offset cancel / cn-max still deferred.
    Darwin left alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsubright`.
    Builder 221 (Cursor, 2026-12-08): heat e-graph sub-of-sub.
    `opt.sub-of-sub` rewrites `(k-(n-m))` → `((k+m)-n)` when `k`,`m` are non-negative
    int leaves and `k+m` fits (keeps signed-MIN failure domain). Heat pins `rsubm` /
    `ksubsub`, refuses `sosnegk` / `sosnegm` / `sosov` (negative k/m and `k+m` overflow)
    with apply agree and boundary agree, coverage count 4. No `/1` peel; no `(k-(n+m))`
    reassoc. No exact `opt.nodes` pins. Offset cancel / cn-max still deferred. Darwin
    left alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsos`.
    Builder 223 (Cursor, 2026-12-08): heat e-graph mul-parent div-one.
    `opt.div-one` peels `(x/1)` under mul so bare `n/1` kind stays. Heat pins
    `divonemul`; updates `factorright` → `(n*6)` and `factorrightsub` → `0`.
    Add-parent `/1` still nested. No bare `/1`→identity; offset cancel / cn-max
    still deferred. Darwin left alone. Known by running: `ground/heat-opt-fold.ck`
    under `CK_FB=/ck.egd1`.
    Builder 225 (Cursor, 2026-12-08): heat e-graph add/sub-parent div-one.
    `opt.div-one` peels `(x/1)` under add and sub as well as mul; bare `n/1` kind
    stays. Heat pins `divoneadd` / `divoneaddl` / `divonesub` / `divonesubr` with
    kind agree on add. No bare `/1`→identity; offset cancel / cn-max still
    deferred. Darwin left alone. Known by running: `ground/heat-opt-fold.ck`
    under `CK_FB=/ck.egd1a`.
    Builder 227 (Cursor, 2026-12-08): heat e-graph sub-of-add.
    `opt.sub-of-add` rewrites `(k-(n+m))` → `((k-m)-n)` when `k`,`m` are non-negative
    int leaves, `k≥m`, and `k-m` fits (keeps signed-MIN failure domain). Heat pins
    `rsuba` / `ksubadd`, refuses `soanegk` / `soanegm` / `soakltm` with apply agree
    and boundary agree, coverage count 4. No bare `/1`→identity; no `(k+(n-m))`
    reassoc; offset cancel / cn-max still deferred. Darwin left alone. Known by
    running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsoa`.
    Builder 229 (Cursor, 2026-12-08): heat e-graph add-of-sub.
    `opt.add-of-sub` rewrites `(k+(n-m))` / `((n-m)+k)` → `((k-m)+n)` when `k`,`m`
    are non-negative int leaves, `k≥m`, and `k-m` fits (keeps signed-MIN failure
    domain). Heat pins `raddsub` / `laddsub`, refuses `aosnegk` / `aosnegm` /
    `aoskltm` with apply agree and boundary agree, coverage count 4. No bare
    `/1`→identity; offset cancel / cn-max still deferred. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egaos`.
    Builder 231 (Cursor, 2026-12-08): heat e-graph div-by-minus-one.
    `opt.div-neg-one` rewrites `(x/-1)` → `(0-x)` (mirrors `opt.mul-neg`). Heat
    pins `divneg1` / `divneg1b` with kind agree and signed-MIN boundary agree.
    No bare `/1`→identity; offset cancel / cn-max still deferred. Darwin left
    alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egdn1`.
    Builder 233 (Cursor, 2026-12-08): heat e-graph compound div-one.
    `opt.div-one-compound` peels `(x/1)` → `x` when `x` is not an `arg` (bare
    `n/1` kind stays). Heat pins `divoneneg` / `divoneadd1`; refuses bare
    `divone`. No bare `/1`→identity on args; offset cancel / cn-max still
    deferred. Darwin left alone. Known by running: `ground/heat-opt-fold.ck`
    under `CK_FB=/ck.egd1c`.
    Builder 235 (Cursor, 2026-12-08): heat e-graph norm-add compare cancel.
    `opt.const-yes?` / `opt.const-no?` decide `lt`/`eq` when both sides share a
    `norm-add` base; egraph folds those compares to `yes`/`no`. Heat pins
    `cmplt` / `cmpltF` / `cmpltraw` / `eqself` / `cmpeqdiff`. Offset cancel /
    cn-max still deferred. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmp`.
    Builder 237 (Cursor, 2026-12-08): heat e-graph offset cancel.
    Sub-arm `opt.egraph` rebuilds through `opt.rebuild-add` when `norm-add`
    offset is 0, so `((n+k)-k)` / nested chains peel to the base (add-arm
    already did). Heat pins `cancel` / `cnflat`; cn-max/cn-x document the
    accepted domain shrink (raw faults, opt keeps). Darwin left alone. Known
    by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egoff`.
    Builder 239 (Cursor, 2026-12-08): heat e-graph bare div-one.
    `opt.div-one-compound` peels `(x/1)` → `x` for args too (was compound-only).
    Heat pins `divone` / `dobare-hit`; do1/do2 document kind-domain shrink
    (raw faults, opt keeps). Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egd1b`.
    Builder 241 (Cursor, 2026-12-08): heat e-graph cancel self div/mod.
    `opt.cancel-div` / `opt.cancel-mod` rewrite `(x/x)` → `1` and `(x%x)` → `0`
    when parts are the same node (int leaf 0 kept). Heat pins `divself` /
    `divselfadd` / `modself`; zero-domain documented (raw faults, opt keeps).
    Darwin left alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egself`.
    Builder 243 (Cursor, 2026-12-08): heat e-graph cancel add of self-neg.
    `opt.cancel-add-neg` rewrites `(x+(0-x))` / `((0-x)+x)` → `0`. Heat pins
    `addnegself` / `addnegselfL` / `addnegselfA`; signed-min domain documented
    (raw faults, opt keeps). Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egan`.
    Builder 245 (Cursor, 2026-12-08): heat e-graph zero div/mod cancel.
    `opt.cancel-div` / `opt.cancel-mod` rewrite `(0/x)` / `(0%x)` → `0` when the
    divisor is not int leaf 0. Heat pins `zerodiv` / `zeromod`; zero-divisor
    domain documented (raw faults, opt keeps). Darwin left alone. Known by
    running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egzdm`.
    Builder 247 (Cursor, 2026-12-08): heat e-graph cancel same-base sub.
    `opt.cancel-same-sub` rewrites `((n+k)-(n+m))` → `(k-m)` when `norm-add`
    shares a base and `const-sub` of the offsets fits. Heat pins `samesub` /
    `samesubL` / `samesubR` / `samesub0`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egss`.
    Builder 249 (Cursor, 2026-12-08): heat e-graph combine same-base add.
    `opt.combine-same-add` rewrites `((n+k)+(n+m))` → `((n*2)+(k+m))` when
    `norm-add` shares a base and `const-add` of the offsets fits. Heat pins
    `sameadd` / `sameadd2` / `sameadd0`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsa`.
    Builder 251 (Cursor, 2026-12-08): heat e-graph cancel same-base div.
    `opt.cancel-same-div` rewrites `((n*k)/(n*m))` → `(k/m)` when `norm-mul`
    shares a base and `const-div` of the factors fits exactly. Heat pins
    `samediv` / `samedivL` / `samediv2`. Accepted domain shrink when the shared
    base is 0 (raw faults; opt answers). Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsd`.
    Builder 253 (Cursor, 2026-12-08): heat e-graph cancel same-base mod.
    `opt.cancel-same-mod` rewrites `((n*k)%(n*m))` → `0` when `norm-mul` shares a
    base, `m≠0`, and `const-mod` of the factors is 0. Heat pins `samemod` /
    `samemodL` / `samemod2`. Accepted domain shrink when the shared base is 0
    (raw faults; opt answers). Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsm`.
    Builder 255 (Cursor, 2026-12-08): heat e-graph cancel same-coeff div.
    `opt.cancel-same-coeff-div` rewrites `((a*k)/(b*k))` → `(a/b)` when both
    sides are muls, `norm-mul` shares the coeff `k≠0`, and either bases cancel
    exactly as ints or the rewrite is `(a/b)`. Heat pins `samecoeff` /
    `samecoeff2` / `samecoeff3`. Accepted domain shrink when `k` is 0 (raw
    faults; opt answers). Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsc`.
    Builder 257 (Cursor, 2026-12-08): heat e-graph cancel same-coeff mod.
    `opt.cancel-same-coeff-mod` rewrites `((a*k)%(b*k))` → `((a%b)*k)` when both
    sides are muls, `norm-mul` shares positive coeff `k`, and int bases reduce
    (or `0` when `a%b` is 0). Rejects when `norm-mul` makes no progress (base
    still the original mul — both-mul identity coeff-1), so `((a*b)%(c*d))` with
    nonconstant rights is left alone and e-graph does not loop. Heat pins
    `samecoeffmod` / `samecoeffmod2` / `samecoeffmod0` / `samecoeffmodV`.
    Accepted domain shrink when `k≤0` or no-progress norm (raw kept; opt declines).
    Same no-progress guard on `opt.cancel-same-coeff-div`. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egscm`.
    Builder 259 (Cursor, 2026-12-08): heat e-graph combine same-base mul.
    `opt.combine-same-mul` rewrites `((n*k)*(n*m))` → `((n*n)*(k*m))` when
    `norm-mul` shares base `n` and int coeffs multiply without overflow (or `0`
    when a coeff product is 0). Identity `(n*n)` declined. Heat pins `samemul` /
    `samemul2` / `samemul1`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egsmm`.
    Builder 261 (Cursor, 2026-12-08): heat e-graph cancel square div.
    `opt.cancel-square-div` rewrites `(n*n)/n` → `n` and `((n*n)*k)/n` → `(n*k)`
    (int `k`; refuse divisor 0). Chains with `combine-same-mul` so
    `((n*2)*(n*3))/n` → `(n*6)`. Heat pins `sqdiv` / `sqdivk` / `sqdivsm`.
    Darwin left alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egsqd`.
    Builder 263 (Cursor, 2026-12-08): heat e-graph cancel square mod.
    `opt.cancel-square-mod` rewrites `(n*n)%n` → `0` and `((n*n)*k)%n` → `0`
    (refuse divisor 0). Chains with `combine-same-mul` so
    `((n*2)*(n*3))%n` → `0`. Heat pins `sqmod` / `sqmodk` / `sqmodsm`.
    Darwin left alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egsqm`.
    Builder 265 (Cursor, 2026-12-08): heat e-graph factor square.
    `opt.factor-square` rewrites `((n*n)+n)` / `(n+(n*n))` → `(n*(n+1))` and
    `((n*n)-n)` → `(n*(n-1))`. Heat pins `factorsquare` / `factorsquareL` /
    `factorsquaresub`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfsq`.
    Builder 267 (Cursor, 2026-12-08): heat e-graph cancel base div.
    `opt.cancel-base-div` rewrites `(n*a)/n` / `(a*n)/n` → `a` (refuse divisor 0).
    Chains with `factor-square` so `((n*n)+n)/n` → `(n+1)`. Heat pins `basediv` /
    `basedivL` / `basedivsq`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egbd`.
    Builder 269 (Cursor, 2026-12-08): heat e-graph cancel base mod.
    `opt.cancel-base-mod` rewrites `(n*a)%n` / `(a*n)%n` → `0` (refuse divisor 0).
    Chains with `factor-square` so `((n*n)+n)%n` → `0`. Heat pins `basemod` /
    `basemodL` / `basemodsq`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egbm`.
    Builder 271 (Cursor, 2026-12-08): heat e-graph factor base.
    `opt.factor-base` rewrites `(a*n)+n` / `n+(a*n)` / `(n*a)+n` / `n+(n*a)` →
    `n*(a+1)` and `(a*n)-n` / `(n*a)-n` → `n*(a-1)` when the shared base is not
    an int leaf (int `(n*k)+k` stays with `factor-coeff` / `factor-one`: a bare
    int base rewrote into `k*(n+1)`, then `commute-mul`+`distrib-mul` undid it
    and hung `heat-opt-fold`). Chains with `cancel-base-div` so
    `(((n+1)*n)+n)/n` → `n+2`. Heat pins `factorbase` / `factorbaseL` /
    `factorbasesub` / `factorbasediv`. Remint keeps `x64.address-run`. Darwin
    left alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfb`.
        Builder 273 (Cursor, 2026-12-08): heat e-graph cancel base add div.
    `opt.cancel-base-add-div` rewrites `((a*n)+n)/n` / `(n+(a*n))/n` /
    `((n*a)+n)/n` / `(n+(n*a))/n` → `a+1` and `((a*n)-n)/n` / `((n*a)-n)/n` →
    `a-1` (refuse divisor 0). Direct on the div arm before `cancel-base-div`.
    Heat pins `baseadddiv` / `baseadddivL` / `baseadddivsub`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egbad`.
    Builder 275 (Cursor, 2026-12-08): heat e-graph cancel base add mod.
    `opt.cancel-base-add-mod` rewrites `((a*n)+n)%n` / `(n+(a*n))%n` /
    `((n*a)+n)%n` / `(n+(n*a))%n` → `0` and `((a*n)-n)%n` / `((n*a)-n)%n` →
    `0` (refuse divisor 0). Direct on the mod arm before `cancel-base-mod`.
    Heat pins `baseaddmod` / `baseaddmodL` / `baseaddmodsub`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egbam`.
    Builder 277 (Cursor, 2026-12-08): heat e-graph cancel base sub div.
    `opt.cancel-base-sub-div` rewrites `(n-(a*n))/n` / `(n-(n*a))/n` → `1-a`
    (refuse divisor 0). Complements `cancel-base-add-div`'s left-mul sub forms.
    Heat pins `basesubdiv` / `basesubdivL`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egbsd`.
    Builder 279 (Cursor, 2026-12-08): heat e-graph cancel base sub mod.
    `opt.cancel-base-sub-mod` rewrites `(n-(a*n))%n` / `(n-(n*a))%n` → `0`
    (refuse divisor 0). Complements `cancel-base-add-mod` and pairs with
    `cancel-base-sub-div`. Heat pins `basesubmod` / `basesubmodL`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egbsm`.
    Builder 281 (Cursor, 2026-12-08): heat e-graph factor base right.
    `opt.factor-base-right` rewrites `n-(a*n)` / `n-(n*a)` → `n*(1-a)` when the
    shared base is not an int leaf (same int-base refuse as `factor-base`).
    Complements `factor-base`'s left-mul sub forms; pairs with
    `cancel-base-sub-div`. Heat pins `factorbaseright` / `factorbaserightL`.
    Remint keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfbr`.
    Builder 283 (Cursor, 2026-12-08): heat e-graph factor left.
    `opt.factor-left` rewrites `(n*a)+(n*b)` / `(n*a)-(n*b)` → `n*(a±b)` when the
    shared left base is not an int leaf (same refuse as `factor-base`). Complements
    `factor-right` / `factor-sub` (int right coeffs). Heat pins `factorleft` /
    `factorleftL` / `factorleftsub`. Remint keeps `x64.address-run`. Darwin left
    alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfl`.
    Builder 285 (Cursor, 2026-12-08): heat e-graph cancel left div.
    `opt.cancel-left-div` rewrites `((n*a)+(n*b))/n` / `((n*a)-(n*b))/n` →
    `a±b` (refuse divisor 0). Direct on the div arm after `cancel-base-sub-div`,
    before `cancel-base-div`. Pairs with `factor-left`. Heat pins `factorleftdiv` /
    `factorleftdivL` / `factorleftsubdiv`. Remint keeps `x64.address-run`. Darwin
    left alone. Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcld`.
    Builder 287 (Cursor, 2026-12-08): heat e-graph cancel left mod.
    `opt.cancel-left-mod` rewrites `((n*a)+(n*b))%n` / `((n*a)-(n*b))%n` →
    `0` (refuse modulus 0). Direct on the mod arm after `cancel-base-sub-mod`,
    before `cancel-base-mod`. Natural dual of `cancel-left-div`. Heat pins
    `factorleftmod` / `factorleftmodL` / `factorleftsubmod`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egclm`.
    Builder 289 (Cursor, 2026-12-08): heat e-graph cancel right div.
    `opt.cancel-right-div` rewrites `((a*n)+(b*n))/n` / `((a*n)-(b*n))/n` →
    `a±b` (refuse divisor 0). Direct on the div arm after `cancel-left-div`,
    before `cancel-base-div`. Pairs with `factor-right`. Heat pins
    `factorrightdiv` / `factorrightdivL` / `factorrightsubdiv`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcrd`.
    Builder 291 (Cursor, 2026-12-08): heat e-graph cancel right mod.
    `opt.cancel-right-mod` rewrites `((a*n)+(b*n))%n` / `((a*n)-(b*n))%n` →
    `0` (refuse modulus 0). Direct on the mod arm after `cancel-left-mod`,
    before `cancel-base-mod`. Natural dual of `cancel-right-div`. Heat pins
    `factorrightmod` / `factorrightmodL` / `factorrightsubmod`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcrm`.
    Builder 293 (Cursor, 2026-12-08): heat e-graph cancel cross div.
    `opt.cancel-cross-div` rewrites `((n*a)+(b*n))/n` / `((a*n)+(n*b))/n`
    (and sub) → `a±b` (refuse divisor 0). Direct on the div arm after
    `cancel-right-div`, before `cancel-base-div`. Mixed left/right dual of
    cancel-left/right-div. Heat pins `factorcrossdiv` / `factorcrossdivL` /
    `factorcrosssubdiv`. Remint keeps `x64.address-run`. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egccd`.
    Builder 295 (Cursor, 2026-12-08): heat e-graph cancel cross mod.
    `opt.cancel-cross-mod` rewrites `((n*a)+(b*n))%n` / `((a*n)+(n*b))%n`
    (and sub) → `0` (refuse modulus 0). Direct on the mod arm after
    `cancel-right-mod`, before `cancel-base-mod`. Natural dual of
    `cancel-cross-div`. Heat pins `factorcrossmod` / `factorcrossmodL` /
    `factorcrosssubmod`. Remint keeps `x64.address-run`. Darwin left alone.
    Known by running: `ground/heat-opt-fold.ck` under `CK_FB=/ck.egccm`.
    Builder 297 (Cursor, 2026-12-08): heat e-graph factor cross.
    `opt.factor-cross` rewrites `((n*a)+(b*n))` / `((a*n)+(n*b))` (and sub)
    → `((a±b)*n)` when the shared factor is a positive int leaf. Direct on
    the add/sub arms after `factor-right`, before `factor-left`. Mixed
    left/right dual of factor-left/right. Heat pins `factorcross` /
    `factorcrossL` / `factorcrosssub`. Remint keeps `x64.address-run`. Darwin
    left alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egfx`.
    Builder 299 (Cursor, 2026-12-08): heat e-graph factor nested.
    `opt.factor-nested` rewrites `a*k + (b*k + c)` / `(a*k + b) + c*k` (and
    the mirrored nests, plus sub) → `((a+b)*k) ± c` when `k` is a positive
    int leaf. Direct on the add/sub arms after `factor-coeff`, before
    `commute-add` / `norm-add`. Nested dual of factor-right when child
    e-graph / distrib has split one mul into `mul+const`. Heat pins
    `factornested` / `factornestedL` / `factornestedsub`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfn`.
    Builder 301 (Cursor, 2026-12-08): heat e-graph factor nested left.
    `opt.factor-nested-left` rewrites `n*a + (n*b + c)` / `(n*a + b) + n*c`
    (and mirrored nests, plus sub) → `n*(a±b) ± c` when shared left factor
    `n` is not an int leaf. Direct after `factor-nested`, before
    `commute-add` / `norm-add`. Nested dual of factor-left when child
    e-graph has nested a second mul under add. Heat pins
    `factornestedleft` / `factornestedleftL` / `factornestedleftsub`.
    Remint keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfnl`.
    Builder 303 (Cursor, 2026-12-08): heat e-graph cancel mul-add div.
    `opt.cancel-mul-add-div` rewrites `((a*k)+c)/k` / `((k*a)+c)/k` /
    `(c+(a*k))/k` (and sub) → `a ± (c/k)`, folding exact int quotients.
    Direct on the div arm after `cancel-base-add-div`. Heat pins
    `cancelmuladddiv` / `cancelmuladddivR` / `cancelmuladddivK` /
    `cancelmuladddivKL` / `cancelmuladddivsub`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmad`.
    Builder 305 (Cursor, 2026-12-08): heat e-graph cancel mul-add mod.
    `opt.cancel-mul-add-mod` rewrites `((a*k)+c)%k` / `((k*a)+c)%k` /
    `(c+(a*k))%k` → `c%k` (folding int rem), and `((a*k)-c)%k` → `0` when
    `c` is an exact multiple of `k`. Direct on the mod arm after
    `cancel-base-add-mod`. Heat pins `cancelmuladdmod` / `R` / `K` / `KL` /
    `sub`. Remint keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmam`.
    Builder 307 (Cursor, 2026-12-08): heat e-graph cancel mul-sub div.
    `opt.cancel-mul-sub-div` rewrites `(c-(a*k))/k` / `(c-(k*a))/k` →
    `(c/k)-a` when `k` and `c` are int leaves and `c` is an exact multiple
    of `k`. Direct on the div arm after `cancel-mul-add-div`. Heat pins
    `cancelmulsubdiv` / `L` / `9` / `9L`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmsd`.
    Builder 309 (Cursor, 2026-12-08): heat e-graph cancel mul-sub mod.
    `opt.cancel-mul-sub-mod` rewrites `(c-(a*k))%k` / `(c-(k*a))%k` → `0`
    when `k` and `c` are int leaves and `c` is an exact multiple of `k`.
    Direct on the mod arm after `cancel-mul-add-mod`. Heat pins
    `cancelmulsubmod` / `L` / `9` / `9L`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmsm`.
    Builder 311 (Cursor, 2026-12-08): heat e-graph cancel mul-const div.
    `opt.cancel-mul-const-div` rewrites `((c*n)±k)/d` / `((n*c)±k)/d` →
    `((c/d)*n)±(k/d)` when `c`, `k`, `d` are int leaves and both quotients
    are exact. Direct on the div arm after `cancel-mul-sub-div`. Heat pins
    `cancelmulconstdiv` / `R` / `Add` / `AddR`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmcd`.
    Builder 313 (Cursor, 2026-12-08): heat e-graph cancel mul-const mod.
    `opt.cancel-mul-const-mod` rewrites `((c*n)±k)%d` / `((n*c)±k)%d` → `0`
    when `c`, `k`, `d` are int leaves and both `c` and `k` are exact multiples
    of `d`. Direct on the mod arm after `cancel-mul-sub-mod`. Heat pins
    `cancelmulconstmod` / `R` / `Add` / `AddR`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmcm`.
    Builder 315 (Cursor, 2026-12-08): heat e-graph cancel mod-add const.
    `opt.cancel-mod-add-const` rewrites `((a%k)+c)%k` / `(c+(a%k))%k` →
    `a%k` when `k` and `c` are int leaves and `c` is an exact multiple of `k`.
    Direct on the mod arm after `cancel-mul-const-mod`. Heat pins
    `cancelmodaddconst` / `L` / `9`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmac`.
    Builder 317 (Cursor, 2026-12-08): heat e-graph cancel mod-add div.
    `opt.cancel-mod-add-div` rewrites `((a%k)+c)/k` / `(c+(a%k))/k` →
    `c/k` when `k` and `c` are int leaves and `c` is an exact multiple of `k`.
    Direct on the div arm after `cancel-mul-const-div`. Heat pins
    `cancelmodadddiv` / `L` / `9`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmad`.
    Builder 319 (Cursor, 2026-12-08): heat e-graph cancel mod-recon div.
    `opt.cancel-mod-recon-div` rewrites `(a-(a%k))/k` → `a/k` when the
    subtracted mod uses the same divisor `k` (toward-zero identity). Direct
    on the div arm after `cancel-mod-add-div`. Heat pins
    `cancelmodrecondiv` / `5` / `7`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmrd`.
    Builder 321 (Cursor, 2026-12-08): heat e-graph cancel mod-recon mul.
    `opt.cancel-mod-recon-mul` rewrites `a-(a%k)` → `(a/k)*k` when the
    subtracted mod uses the same `k` (toward-zero identity). Direct on the
    sub arm after `cancel-same-sub`. Heat pins `cancelmodreconmul` / `5` /
    `7`. Remint keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmrm`.
    Builder 323 (Cursor, 2026-12-08): heat e-graph cancel mod-recon add.
    `opt.cancel-mod-recon-add` rewrites `((a/k)*k)+(a%k)` /
    `(a%k)+((a/k)*k)` → `a` when both sides share `a` and `k` (toward-zero
    identity). Direct on the add arm after `combine-same-add`. Heat pins
    `cancelmodreconadd` / `L` / `5`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmra`.
    Builder 325 (Cursor, 2026-12-08): heat e-graph cancel mod-div.
    `opt.cancel-mod-div` rewrites `(a%k)/k` → `0` when the mod and div share
    the same non-zero `k` (toward-zero: `|a%k|<|k|`). Direct on the div arm
    after `cancel-mod-recon-div`. Heat pins `cancelmoddiv` / `5` / `7`.
    Remint keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmdv`.
    Builder 327 (Cursor, 2026-12-08): heat e-graph cancel mod-recon rem.
    `opt.cancel-mod-recon-rem` rewrites `n-((n/k)*k)` / `n-(k*(n/k))` → `n%k`
    when the reconstructed product shares `n` and non-zero `k` (toward-zero
    identity). Direct on the sub arm after `cancel-mod-recon-mul`. Heat pins
    `cancelmodreconrem` / `L` / `5`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmrr`.
    Builder 329 (Cursor, 2026-12-08): heat e-graph cancel mul-left-sub mod.
    `opt.cancel-mul-left-sub-mod` rewrites `((n*k)-c)%k` / `((k*n)-c)%k` → `0`
    when `c%k=0` (toward-zero identity; dual of `cancel-mul-sub-mod` which
    handles const-on-left). Direct on the mod arm after `cancel-mul-sub-mod`.
    Heat pins `cancelmulleftsubmod` / `L` / `9`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmlsm`.
    Builder 331 (Cursor, 2026-12-08): heat e-graph cancel mul-left-sub div.
    `opt.cancel-mul-left-sub-div` rewrites `((n*k)-c)/k` / `((k*n)-c)/k` →
    `(n-(c/k))` when `c%k=0` (toward-zero; dual of `cancel-mul-sub-div`).
    Direct on the div arm after `cancel-mul-sub-div`. Heat pins
    `cancelmulleftsubdiv` / `L` / `9`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmlsd`.
    Builder 333 (Cursor, 2026-12-08): heat e-graph cancel mul-left-sub rem.
    `opt.cancel-mul-left-sub-rem` rewrites `((n*k)-c)%k` / `((k*n)-c)%k` →
    `(-c)%k` (toward-zero; generalizes exact-0 `cancel-mul-left-sub-mod`).
    Strengthens the wired left-sub-mod arm. Heat pins
    `cancelmulleftsubrem` / `L` / `4`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egcmlsr`.
    Builder 335 (Cursor, 2026-12-08): heat e-graph reduce mod-add.
    `opt.reduce-mod-add` rewrites `((n*k)±c)%m` / `((k*n)±c)%m` →
    `((n*(k%m))±c)%m` when `k%m` is a proper nonzero residue (toward-zero).
    Direct on the mod arm after `reduce-mod`. Heat pins
    `reducemodadd` / `L` / `reducemodsub`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrma`.
    Builder 337 (Cursor, 2026-12-08): heat e-graph reduce div-add.
    `opt.reduce-div-add` rewrites `((n*k)±c)/d` / `((k*n)±c)/d` →
    `(n*(k/d))±(c/d)` when `k/d` is exact and a proper nonzero quotient
    (toward-zero; residual `c/d` may remain). Direct on the div arm after
    `reduce-div`. Heat pins `reducedivadd` / `L` / `reducedivsub`. Remint
    keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrda`.
    Builder 339 (Cursor, 2026-12-08): heat e-graph reduce-mod-add rem0 +
    reduce-div-add exactness. `opt.reduce-mod-add` peels a zero residue on
    add arms: `((n*k)+c)%m` / `((k*n)+c)%m` → `c%m` when `k%m=0`
    (toward-zero). `opt.reduce-div-add` gates the peel on
    `((opt.const-mul q d)=k)` so inexact `k/d` stays. Heat pins
    `reducemodadd0` / `L` / `reducedivinexact`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrma0`.
    Builder 341 (Cursor, 2026-12-08): heat e-graph reduce-mod-add residual
    const. On add arms, `opt.reduce-mod-add` also reduces an int residual
    through `opt.const-mod`: `((n*k)+c)%m` / `((k*n)+c)%m` →
    `((n*(k%m))+(c%m))%m` when the residue is proper (toward-zero), including
    the rem=k case that previously declined. Sub arms left alone (toward-zero
    unsafe). Heat pins `reducemodaddC` / `CL` / `CK`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrmac`.
    Builder 343 (Cursor, 2026-12-08): heat e-graph reduce-div-add residual
    const. On add arms, `opt.reduce-div-add` folds an int residual through
    `opt.const-div` after the exact coeff peel (toward-zero), so
    `((n*k)+c)/d` → `(n*(k/d))+(c/d)` with a folded residual (zero peels via
    add-zero). Sub arms left alone. Heat pins `reducedivaddC` / `CL`; existing
    `reducedivadd` pins now expect the stronger mul form when residual is 0.
    Remint keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrdac`.
    Builder 345 (Cursor, 2026-12-08): heat e-graph reduce-mod-add rem0 fold.
    On add arms, when `k%m=0`, `opt.reduce-mod-add` const-folds an int
    residual through `opt.const-mod` so `((n*k)+c)%m` → `c%m` as a leaf
    (toward-zero). Heat pins `reducemodadd0C`; existing `reducemodadd0`
    pins expect the folded int. Remint keeps `x64.address-run`. Darwin
    left alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egrma0c`.
    Builder 347 (Cursor, 2026-12-08): heat e-graph reduce-mod-add sub residual
    const. On sub arms, `opt.reduce-mod-add` reduces an int residual through
    `opt.const-mod`: `((n*k)-c)%m` / `((k*n)-c)%m` → `((n*(k%m))-(c%m))%m`
    (toward-zero), including rem=`k`. Heat pins `reducemodsubC` / `CL` / `CK`.
    Remint keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrmsc`.
    Builder 349 (Cursor, 2026-12-08): heat e-graph reduce-div-add sub residual
    const. On sub arms, `opt.reduce-div-add` folds an int residual through
    `opt.const-div` only when exact: `((opt.const-mul s d)=r)` so
    `((n*k)-c)/d` / `((k*n)-c)/d` → `(n*(k/d))-(c/d)` (toward-zero); inexact
    residual keeps the join div. Heat pins `reducedivsubC` / `CL`. Remint
    keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrdsc`.
    Builder 351 (Cursor, 2026-12-08): heat e-graph reduce-div-add sub
    mul-right. On sub arms, `opt.reduce-div-add` also peels `(c-(n*k))/d` /
    `(c-(k*n))/d` → `(c/d)-(n*(k/d))` when the coeff peel is exact and the
    left residual folds only when exact (`(const-mul s d)=c`) under
    toward-zero; inexact residual keeps the join div. Heat pins
    `reducedivsubR` / `RL`. Remint keeps `x64.address-run`. Darwin left
    alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egrdsr`.
    Builder 353 (Cursor, 2026-12-08): heat e-graph reduce-mod-add sub
    mul-right. On sub arms, `opt.reduce-mod-add` also reduces
    `(c-(n*k))%m` / `(c-(k*n))%m` → `((c%m)-(n*(k%m)))%m` through
    `opt.const-mod` (toward-zero), including rem=`k` when the residual
    changes; rem=0 declined. Heat pins `reducemodsubR` / `RL`. Remint
    keeps `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egrmsr`.
    Builder 355 (Cursor, 2026-12-08): heat e-graph factor-mul signed/zero.
    `opt.factor-mul` factors `((n*a)+(n*b))` → `n*(a+b)` for any int sum
    (including negative), and to `0` when `a+b=0` — dropping the old
    `0 < hit` gate. Heat pins `factormulN` / `factormulZ`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfmsz`.
    Builder 357 (Cursor, 2026-12-08): heat e-graph factor-sub signed/zero.
    `opt.factor-sub` factors `((n*a)-(n*b))` → `n*(a-b)` for any int
    coeffs (including negatives and `b>a`), and to `0` when `a=b` —
    dropping the old `0<k`/`0<m`/`m<k`/`0<hit` gates. Heat pins
    `factorsubN` / `Z` / `NN`. Remint keeps `x64.address-run`. Darwin
    left alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egfssz`.
    Builder 359 (Cursor, 2026-12-08): heat e-graph factor-one signed/zero.
    `opt.factor-one` factors `(n*k)±n` / `n+(n*k)` for any int `k`
    (including negatives), and to `0` when the summed coeff is 0 —
    dropping the old `0<hit` / `0<k` gates on add and sub arms. Heat
    pins `factoroneN` / `Z` / `SZ`. Remint keeps `x64.address-run`.
    Darwin left alone. Known by running: `ground/heat-opt-fold.ck`
    under `CK_FB=/ck.egfosz`.
    Builder 361 (Cursor, 2026-12-08): heat e-graph factor-coeff signed.
    `opt.factor-coeff` keeps `0<k` so signed/negative coeffs do not change
    overflow failure domains; adds `((n*k)-b)` → `((n+1)*k)` when `k+b=0`
    with int `b` and `0<k`; `opt.egraph` re-enters after `add-neg`. Heat
    pins `factorcoeffK` plus `factorcoeffN` edge agree at
    `-3074457345618258603` (not mul). Remint keeps `x64.address-run`.
    Darwin left alone. Known by running: `ground/heat-opt-fold.ck` under
    `CK_FB=/ck.egfcsz`.
    Builder 363 (Cursor, 2026-12-08): heat e-graph factor-base signed/zero.
    `opt.factor-base` / `opt.factor-base-right` factor `((c*n)±n)` /
    `(n±(c*n))` for any int `c` (including negatives), and to `0` when the
    summed coeff is 0 — dropping the old `0<hit` / `0<c` gates. Heat pins
    `factorbaseN` / `Z` / `SN` / `factorbaserightN`. Remint keeps
    `x64.address-run`. Darwin left alone. Known by running:
    `ground/heat-opt-fold.ck` under `CK_FB=/ck.egfbsz`.
    The factor-base rules keep a positive result coefficient. The heat comparison checks
    that optimizing `n - (n * 2)` at signed maximum preserves the overflow result.
Builder 67 (2026-12-07): integer-node packing for a constant int leaf no longer
    uses `emit.serve 34`. `emit.as` loads `(handle x)` when an int leaf is wanted as
    a node; `form.lowk` does the same with `form.k-const` of that handle. Runtime
    ints still packed through serve 34 until Builder 68.
    Builder 68 (2026-12-07): runtime int→node without serve 34. `emit.as` and the
    Form coerce path ask C through `ASK_MKI` (247) instead of `QUOTE` (34);
    const leaves still use `(handle x)`. Node→int still uses serve 34/geti.
    Pins `(tuple x)`, `(tuple (x + 1))`, `(count (tuple x))` in
    `ground/code-on-nodes.ck`.
    Builder 69 (2026-12-07): `walk.ret` / `walk.restore` whole under Form.
    `emit.floor` of each body takes every gathered row (`form.fell` 0; took 13
    and 7). `form/walk.ck` faults if either leaf falls any row to the old
    emitter. Pins both floor tuples in `ground/code-on-nodes.ck`.
    Builder 71 (Cursor, 2026-12-07): bare multi-arm `choice` as a floor value. `emit.many?`
    stopped marking every multi-arm choice as searching, and `emit.node-at` routed a bare non-`if` choice through
    `emit.firsts` (cut-wrapped) into `emit.alts`. Builder 73 took the `emit.many?` half out (below); the `emit.node-at`
    route stays and is the one that compiles a one-armed `choice` as a value (`{x | (choice (x + 1))}`, pinned `code`).
    Builder 72 (2026-12-07): surface `list` as floor data. Builder 65 built
    evaluated lists with serve 43 and disagreed with the walker; this cut routes
    `((blueprint x) = list)` through `emit.const` like `recipe`/`lazy`, so the
    list node is the expression itself. `emit.moved-in`, `form.put`,
    `emit.rebinds?`, `emit.searching?`, `emit.need` and `emit.spills?` treat
    `list` as opaque with `quote`/`recipe`/`lazy`, so an inlined list-returning
    helper keeps `(list $0)` instead of lifting the caller's arg index. Pins
    `{x | (list)}`, `{x | (list x)}`, `{x | (list x (x + 1))}`, and inlined
    `{a b | (#1212 b)}` (`#1212` = `{x | (list x)}`) as `code` answering
    `(list)`, `(list $0)`, `(list $0 ($0 + 1))`, `(list $0)` in
    `ground/code-on-nodes.ck`.
    Builder 73 (Claude, 2026-12-07): a recipe that can answer more than once stays with the walker, as it did before
    Builder 71 (Cursor). Known by running: with Cursor's `emit.many?` (a multi-arm bare `choice` is searching only when an arm
    is), `{x | (choice (x + 1) (x + 2))}` compiled as `code`, and then `(all (call f 1))` answered `(2)` where the walker
    answers `(2 3)`: compiling attaches code to the recipe, so every later caller that asks for the answers loses all but
    the first. The four programs of the red main (`compiles-a-recipe`, `code-searches`, `code-hands-answers`,
    `code-or-walker`) are that one difference seen from callers that ask (`(all (g x))` of a generator `g` run as code); they
    differ at b8f3c30 itself, the first commit of #43, not at a later one, and pass at 4423087, the commit before (each run
    alone in a fresh image folder). `form/baseline.aarch64.ck` reads `emit.many?` as before (any multi-arm bare `choice` is
    searching), `emit.stack` and its note in `base.floor` are gone, the stack emitter compiles itself again and `make
    header` writes the seed. What `code` the two shapes had is `walker` in `ground/expect.ck`, and what is held is the
    meaning: `try-all` and `compile-kept` in `ground/code-on-nodes.ck` ask for all the answers of a recipe before and after
    `(compile f)` over 13 shapes (a bare choice as the root, as a callee under `all`, `count`, `first`, one-armed, recursive)
    and 384 argument triples each, 4,992 cases: 0 differ, and some run as code. Run against b8f3c30 the same program counts
    1,638 of the 4,992 that differ. The claim path is held by `claim-sweep` (Builder 71, below):
    its pins are now the cases and how many differ (`(10368 0)`, `(4224 0)`), no longer how many decline (917 and 480: in
    `ground-together`, where a process is entered from the image of its start, `base.floor` answers an int where a cold
    member gets code, `native` refuses it with `(fault kind)`, and all 10,368 cases were `differs`; the number of declines is
    what each run makes of the shape, not what it means, and the sweep now counts a non-code answer as a decline). So in
    `ground-together` `claim-sweep` is vacuous and in `ground-isolated` it runs the code; why a warm `base.floor` answers an
    int is not found. The change to `emit.many?` showed in `compile-kept` and not in `claim-sweep` (the stack emitter declines
    a bare multi-arm choice; Builder 71 names `choice-as-value` at `emit.based`). Not there: a multi-arm bare `choice` as a
    value that code answers once. It would need code that hands each answer to its caller for a root (a root that answers more
    than once is declined), or a way to know no caller asks for more; neither is built.
    Builder 158 (Cursor, 2026-12-08): `form/choice-once.ck` owns that gap as Form (`nums.load-search`):
    parts name multi-arm-choice-not-once-value / no-hand-each-answer-to-caller /
    root-multi-answer-declined / no-know-caller-asks-more; `choice-once-emit` refuses with
    `refuse-not-yet`; `form.choice-once` answers `choice-once-gap-held`. Hand-each-answer,
    know-no-more-asked and once-value-from-choice are not written. Known by running:
    `ground/choice-once-gap.ck` (17 meaning yeses).
    Builder 74 (Cursor, 2026-12-07): inline mki. Hot int→node no longer trampolines through `emit.serve` /
    `ASK_MKI` (247). `emit.mki` loads `fb.mki-at` and `blr`s the bootstrap `mki` leaf; `Head` carries that
    pointer after `Member` (`fb.mki` / FB_VERSION 46) so Machine and area places stay put and Darwin STAGE
    can vouch. `emit.as` and the sorted coerce path call `emit.mki`. The `emit.firsts` capture skip
    (`a64.tbnz` when not sort) is 16, not 18: `emit.mki` is two instructions shorter than `emit.serve 247`.
    Pins stay the walker agreements in `ground/code-on-nodes.ck` (lean-same / claim-sweep), including
    int→node shapes that used to ask 247.
    Builder 75 (Cursor, 2026-12-07): Metal/GPU host decode. `model/metal-decode.ck` fills GPU score units
    into Form `model.host-decode` (`metal-host-decode-held`). Known by running: `ground/model-metal-decode.ck`
    (16 boundary cases, 0 differing) and on Darwin `ground/model-metal-live.ck` (Metal matvec → fill →
    `feature`, framebuffer outcome).
    Builder 76 (Cursor, 2026-12-07): hub 5.12.3 computed rows. `model/computed.ck` owns that a node row is
    computed by calling a generator node on the subject node (not trained per node); only the in/out
    projectors are named as trained; `compute-row` / `compute-fresh` call `(call g n)`, row a just-made
    node at once, and refuse train-per-node; `model.computed-rows` answers `computed-rows-held`;
    `model.hub` answers `hub-5.12-computed-rows-held`. Known by running: `ground/model-computed.ck`
    (28 meaning yeses: two generators on real list nodes, agreement with hand rows) and
    `ground/model-node-gap.ck`.
    Builder 77 (Cursor, 2026-12-07): hub 5.12.5 three derived vectors. `model/vectors.ck` is a
    named component package (`nums.load-search`) naming structural-sketch / learned-embedding /
    lens-embedding; vectors are derived never identity (`refuse-digest-vector`); sketch from
    name-free count+blueprint; learned adds child structure on lists and uses a leaf base case
    (int/text do not take `child`); lens adds attached-name count; cache key is content+generator;
    `model.vectors` answers `vectors-held`; `model.hub` answers `hub-5.12-vectors-held`. Known by
    running: `ground/model-vectors.ck` (35 meaning yeses, including leaf 42 and text) and
    `ground/model-node-gap.ck`.
    Builder 78 (Cursor, 2026-12-07): hub 5.12.6 nodes enter as input rows. `model/input.ck` is a
    named component package (`nums.load-search`) naming in-projected-positions and
    attention-key-value; `input-project` maps a vector through an in-projector scale to width
    positions; `input-kv` builds key and value rows; `input-next` puts a chosen node's row in
    place of a token embedding when widths match (`same-cost-as-token` / `input-cost-same`),
    else `refuse-width`; digest-as-input is refused; `model.input-rows` answers `input-rows-held`;
    `model.hub` answers `hub-5.12-input-rows-held`. Known by running: `ground/model-input.ck`
    (32 meaning yeses) and `ground/model-node-gap.ck`.
    Builder 79 (Cursor, 2026-12-07): hub 5.12.8 mask from the grammar. `model/mask.ck` is a named
    component package (`nums.load-search`) naming lens-rows and expected-blueprint sources;
    `mask-from-grammar` keeps an expected blueprint when it stands in the lens rows (else
    `refuse-outside-lens`), `mask-allow` / `mask-apply` remove every row that cannot stand at
    this place by blueprint (not identity; `refuse-identity-mask`); `mask-host` answers `cpu`
    (mask on CPU while GPU runs layers); `model.mask-grammar` answers `mask-from-grammar-held`;
    `model.hub` answers `hub-5.12-mask-held`. Known by running: `ground/model-mask.ck`
    (33 meaning yeses) and `ground/model-node-gap.ck`.
    Builder 80 (Cursor, 2026-12-07): hub 5.12.7 creating a node inline. `model/create.ck` is a
    named component package (`nums.load-search`): `create-start` chooses a blueprint and opens
    a gas shell; `create-fill` adds a child under `mask-allow` (mask-from-shape); `create-freeze`
    turns complete gas into ice; `create-offer-add` appends a computed row to the offered table
    without compiling; refuse compile / arity / mask / full / incomplete / not-gas;
    `model.create-inline` answers `inline-create-held`; `model.hub` answers
    `hub-5.12-inline-create-held`. Known by running: `ground/model-create.ck` (41 meaning yeses)
    and `ground/model-node-gap.ck`.
    Builder 81 (Cursor, 2026-12-07): hub 5.12.11 variants as branches of one pass.
    `model/variants.ck` is a named component package (`nums.load-search`): shared-prefix /
    branch-units / commit-one; `variant-open` holds branches on one prefix; `variant-apply`
    attaches a unit after the branch point; `variant-commit` keeps one; `variant-refuse-sum`
    refuses blind sum; `model.variants` answers `variants-held`; `model.hub` answers
    `hub-5.12-variants-held`. Known by running: `ground/model-variants.ck` (37 meaning yeses)
    and `ground/model-node-gap.ck`.
    Builder 82 (Cursor, 2026-12-07): hub 5.12.12 dreams mint candidates. `model/dreams.ck` is a
    named component package (`nums.load-search`): idle mint to a water candidate; check on
    real-data accept; freeze to ice; offer without replacing real data or editing the base;
    `model.dreams` answers `dreams-held`; `model.hub` answers `hub-5.12-dreams-held`. Known by
    running: `ground/model-dreams.ck` (35 meaning yeses) and `ground/model-node-gap.ck`.
    Builder 83 (Cursor, 2026-12-07): hub 5.12.14 kernels come from nodes. `model/kernels.ck` is a
    named component package (`nums.load-search`): emit from nodes by the system's own emitter;
    address by content id; attach regenerates the fused kernel it joins; `model.kernels` answers
    `kernels-held`; `model.hub` answers `hub-5.12-kernels-held`. Known by running:
    `ground/model-kernels.ck` (39 meaning yeses) and `ground/model-node-gap.ck`.
    Builder 84 (Cursor, 2026-12-07): Metal live depth. `model/metal-live.ck` owns planted matvec,
    GPU/CPU agree, decode select, and fuse-before-dispatch (joins 5.12.13 no-small-dispatch with
    5.12.14 regenerate-on-join); refuses shallow (<4 rows or <2 cols), unfused, and disagree;
    `model.metal-live-depth` answers `metal-live-depth-held`. Darwin live deepens to 4×2 matvec
    through Metal→fill→decode with framebuffer depth. Known by running:
    `ground/model-metal-live-depth.ck` (32 meaning yeses) and Darwin `ground/model-metal-live.ck`.
    Builder 85 (Cursor, 2026-12-07): hub 5.12.13 rate fuse-not-dispatch. `model/rate.ck` owns the
    four currencies and rules including fuse-not-dispatch; `rate-unit-decide` refuses unfused
    unit attach beside weight/wait caps; joins `model/kernels.ck` fuse; `model.rate` answers
    `rate-held`. Known by running: `ground/model-rate.ck` (39 meaning yeses).
    Builder 87 (Cursor, 2026-12-07): host.call-as-leaf gap. `host/call-leaf.ck` owns FLOOR's
    host.call-as-leaf not-yet (host.call itself, a text that arrives as a value, float slots,
    door-in-search); emit refuses; `host.call-leaf` answers `host-call-leaf-gap-held`. Known by
    running: `ground/host-call-leaf-gap.ck`.
    Opening the host's doors makes no node of an address. `host.open` keeps the symbol door as
    its row of the head, a `nat` that entry 98 calls through, and the cells and the berth as
    places in the region; the guard reads the row of the choices open instead of calling
    `getpid` by address, and Darwin is known by its door row of `clock_gettime_nsec_np`
    (`form/doors.ck`) being filled, called through that row with a clock no host has (0 there,
    nothing where the row is empty). Known by
    running: `ground/door-room.ck`, run twice by `make check-native`: the ints opening made hold
    no door word, no word of the head and no address of a place it keeps; a note of the symbol
    word and an address resolved through the row are seen; two processes make the same nodes,
    one entering the start in use and one from a folder of no images. The ground's own mark is
    left out of what it collects: `handle` answers the mark's number, made as an int inside the
    span, and that number counts the nodes the start brought, so it parted the two before.
    Planted by hand, a note of the symbol word in `host.open` failed both.
    Builder 92 (Cursor, 2026-12-07): second-reader gap. `form/second-reader.ck` owns FLOOR's
    second reader / second hand not-yet (6.1.30; encoding-reader / form-id-slow); emit refuses;
    `form.second-reader` answers `second-reader-gap-held`. Known by running:
    `ground/second-reader-gap.ck` (26 meaning yeses).
    Builder 94 (Cursor, 2026-12-07): node-id gap. `form/node-id.ck` owns FLOOR's
    node-id not-yet (6.1.31; sha-256-unasked / digest-or-coordinate); emit refuses;
    `form.node-id` answers `node-id-gap-held`. Known by running:
    `ground/node-id-gap.ck` (26 meaning yeses).
    Builder 95 (Cursor, 2026-12-07): host-accounting gap. `host/accounting.ck` owns FLOOR's
    host-accounting not-yet (independent-headroom / foreign-host-alloc / observer-four-bytes); emit refuses;
    `host.accounting` answers `host-accounting-gap-held`. Known by running:
    `ground/host-accounting-gap.ck` (26 meaning yeses).
    Builder 97 (Cursor, 2026-12-07): more-of-host gap. `host/more.ck` owns FLOOR's
    more-of-the-host not-yet (aapcs64-only / multi-word-struct / sockets-procs-signals); emit refuses;
    `host.more` answers `more-of-host-gap-held`. Known by running:
    `ground/more-of-host-gap.ck` (28 meaning yeses).
    Builder 98 (Cursor, 2026-12-07): more-of-objects gap. `form/more-objects.ck` owns FLOOR's
    more-of-objects not-yet (attributes-not-built / activation-no-reference); emit refuses;
    `form.more-objects` answers `more-of-objects-gap-held`. Known by running:
    `ground/more-of-objects-gap.ck` (22 meaning yeses).
    Builder 90 (2026-12-10): the running path. `ground/running-path.ck` holds a mark beneath a function
    that hands its answers on against the walker ("Code on the running path", under "The walker").
    Builder 103 (Cursor, 2026-12-07): home-lens gap. `form/home-lens.ck` owns FLOOR's
    home-lens not-yet (brackets-between-two / no-character-patterns / no-precedence /
    home-lens-syntax-open for 6.1.17); emit refuses; `form.home-lens` answers
    `home-lens-gap-held`. Known by running: `ground/home-lens-gap.ck` (17 meaning yeses).
    Builder 105 (Cursor, 2026-12-07): form-everywhere gap. `form/everywhere.ck` owns FLOOR's
    form-everywhere not-yet (bootstrap-still-c / recorder-graph-checker-c /
    makefile-drives-checks / graph-docs-axioms-text); emit refuses; `form.everywhere` answers
    `form-everywhere-gap-held`. Known by running: `ground/form-everywhere-gap.ck` (17 meaning yeses).
    Builder 108 (Cursor, 2026-12-07): neutral-store gap. `form/neutral-store.ck` owns FLOOR's
    neutral-store not-yet (bare-number-part-reads / hand-numbered-lexicon /
    lowered-core-storage / emitter-lens-reader-programs); emit refuses; `form.neutral-store` answers
    `neutral-store-gap-held`. Known by running: `ground/neutral-store-gap.ck` (17 meaning yeses).
    Builder 95 (2026-12-10): the form compiler allocates the vector registers for single-precision
    values (`form.classed`, `form.vdoes` in `form/compile.aarch64.ck`; `nums/f32.ck`), and
    `form/vector-regs.ck` with its ground pin left. Known by running: `ground/vector-regs.ck`,
    the compiled `f32.dot` against the walker and the leaf written by hand.
    Builder 84 (2026-12-09): the chooser for what is hot runs (`form/hot.ck`, the decision in
    `form/hot-chooser.ck`); that package still owns the not-yet of the slot a leaf can write
    (node-constant-slot-missing), where its emit refuses; the deopt maps run (builder 96, the lean-swap
    flow). Known by running: `ground/hot-chooser-gap.ck`, the decision against its reference.
    Builder 113 (Cursor, 2026-12-07): warm-start gap. `form/warm-start.ck` owns FLOOR's
    more-of-the-warm-start not-yet (linux-no-build-id / metal-opening-not-saved /
    code-start-always-cold / rest-not-component); emit refuses; `form.warm-start` answers
    `warm-start-gap-held`. Known by running: `ground/warm-start-gap.ck` (17 meaning yeses).
    Builder 114 (Cursor, 2026-12-07): rest-of-NUMS gap. `form/rest-nums.ck` owns FLOOR's
    rest-of-the-NUMS-engine not-yet (whole-package-bml / full-go-grammar /
    float-gpu-reductions / control-recipes-open); emit refuses; `form.rest-nums` answers
    `rest-nums-gap-held`. Known by running: `ground/rest-nums-gap.ck` (17 meaning yeses).
    Builder 116 (Cursor, 2026-12-07): expect-meaning gap. `form/expect-meaning.ck` owns FLOOR's
    expectations-of-meaning-only not-yet (compiled-code-sizes / definition-counts /
    emitter-label-pins / clock-time-pins); emit refuses; `form.expect-meaning` answers
    `expect-meaning-gap-held`. Known by running: `ground/expect-meaning-gap.ck` (17 meaning yeses).
    Builder 117 (Cursor, 2026-12-07): gone-rows gap. `form/gone-rows.ck` owns FLOOR's
    rows-of-processes-that-are-gone not-yet (non-aarch64-no-row / no-tally-tree /
    group-key-shared / report-at-end-only); emit refuses; `form.gone-rows` answers
    `gone-rows-gap-held`. Known by running: `ground/gone-rows-gap.ck` (17 meaning yeses).
    Builder 120 (Cursor, 2026-12-08): chooser-short gap. `form/chooser-short.ck` owns FLOOR's
    cpu-gpu-chooser-what-is-short not-yet (held-gpu-unmeasured / idle-no-gpu-claim /
    worker-loop-unkept / fail-release-inside); emit refuses; `form.chooser-short` answers
    `chooser-short-gap-held`. Known by running: `ground/chooser-short-gap.ck` (17 meaning yeses).
    Builder 121 (Cursor, 2026-12-08): stage-asks gap. `form/stage-asks.ck` owns FLOOR's
    stage-own-code-reads-inline not-done (stage-arith-asks / stage-outcome-asks /
    stage-entry-checks / stage-chooser); emit refuses; `form.stage-asks` answers
    `stage-asks-gap-held`. Known by running: `ground/stage-asks-gap.ck` (17 meaning yeses).
    Builder 122 (Cursor, 2026-12-08): middle-layer gap. `form/middle-layer.ck` owns FLOOR's
    middle-layer-read-back not-yet (middle-residual-unread / worker-no-new-text /
    multi-pos-turn-missing / stance-unconfirmed); emit refuses; `form.middle-layer` answers
    `middle-layer-gap-held`. Known by running: `ground/middle-layer-gap.ck` (17 meaning yeses).
    Builder 123 (Cursor, 2026-12-08): tone-confirm gap. `form/tone-confirm.ck` owns FLOOR's
    tone-reading-anyone-has-confirmed not-yet (corpus-unmarked / spectra-one-session /
    second-reword-unread / prefer-unconfirmed); emit refuses; `form.tone-confirm` answers
    `tone-confirm-gap-held`. Known by running: `ground/tone-confirm-gap.ck` (17 meaning yeses).
    Builder 124 (Cursor, 2026-12-08): check-ends gap. `form/check-ends.ck` owns FLOOR's
    check-ends-what-it-starts leftover not-yet (trap-lost-on-guard-kill / leftover-ck-scratch /
    region-ck-run-deferred / kill-skips-exit-trap); emit refuses; `form.check-ends` answers
    `check-ends-gap-held`. Known by running: `ground/check-ends-gap.ck` (17 meaning yeses).
    Builder 125 (Cursor, 2026-12-08): code-leaves gap. `form/code-leaves.ck` owns FLOOR's
    Form-apply leftover not-yet (code-leaf-declines-to-c / exec-only-post-publish-missing /
    birth-patches-in-c / published-rewrite-poisons); emit refuses; `form.code-leaves` answers
    `code-leaves-gap-held`. Known by running: `ground/code-leaves-gap.ck` (17 meaning yeses).
    Builder 126 (Cursor, 2026-12-08): eval-ready gap. `form/eval-ready.ck` owns FLOOR's
    what-stands-before compiled-eval not-yet (seed-rebuild-budget-open / records-lists-not-compiled /
    host-ops-not-in-package / six-ops-not-runtime-calls); emit refuses; `form.eval-ready` answers
    `eval-ready-gap-held`. Known by running: `ground/eval-ready-gap.ck` (18 meaning yeses).
    Builder 128 (Cursor, 2026-12-08): runtime-open gap. `form/runtime-open.ck` owns FLOOR's
    independent-runtimes leftover not-yet (nothing-fn-missing / nested-nothing-not-offer /
    eight-packages-no-ref / not-compared-shapes); emit refuses; `form.runtime-open` answers
    `runtime-open-gap-held`. Known by running: `ground/runtime-open-gap.ck` (17 meaning yeses).
    Builder 129 (Cursor, 2026-12-08): rooms-open gap. `form/rooms-open.ck` owns FLOOR's
    what-next-builder-takes-up not-yet (search-rows-not-built / arity-over-six /
    multi-span-area-access / form-fell-unmeasured); emit refuses; `form.rooms-open` answers
    `rooms-open-gap-held`. Known by running: `ground/rooms-open-gap.ck` (18 meaning yeses).
    Builder 130 (Cursor, 2026-12-08): lean-rest gap. `form/lean-rest.ck` owns FLOOR's
    lean inliner/fold/prologue not-yet (inliner-not-built / const-fold-not-built /
    slimmer-prologue-missing / lean-no-store); emit refuses; `form.lean-rest` answers
    `lean-rest-gap-held`. Known by running: `ground/lean-rest-gap.ck` (17 meaning yeses).
    Builder 131 (Cursor, 2026-12-08): folder-rule gap. `form/folder-rule.ck` owns FLOOR's
    folder-level rule leftover not-yet (folder-rule-not-built / walked-choose-hunk-out /
    row-per-folder-unread / four-programs-ungreen); emit refuses; `form.folder-rule` answers
    `folder-rule-gap-held`. Known by running: `ground/folder-rule-gap.ck` (17 meaning yeses).
    Builder 132 (Cursor, 2026-12-08): held-leaves gap. `form/held-leaves.ck` owns FLOOR's
    held-back leaf-compare leftover not-yet (x86-calling-leaves-missing / host-constants-not-rows /
    compare-macos-aarch64-only / multi-span-copy-missing); emit refuses; `form.held-leaves` answers
    `held-leaves-gap-held`. Known by running: `ground/held-leaves-gap.ck` (17 meaning yeses).
    Builder 134 (Cursor, 2026-12-08): seed-meta gap. `form/seed-meta.ck` owns FLOOR's
    seed-not-declared-blueprints leftover not-yet (seed-not-declared-blueprints / sow-reads-by-place /
    rest-facts-by-position / meta-blueprint-unused); emit refuses; `form.seed-meta` answers
    `seed-meta-gap-held`. Known by running: `ground/seed-meta-gap.ck` (17 meaning yeses).
    Builder 135 (Cursor, 2026-12-08): falls-kept gap. `form/falls-kept.ck` owns FLOOR's
    kept-region form.falls leftover not-yet (kept-region-falls-unread / leaf-decline-causes-missing /
    born-code-fields-missing / catalogue-fell-unpinned); emit refuses; `form.falls-kept` answers
    `falls-kept-gap-held`. Known by running: `ground/falls-kept-gap.ck` (17 meaning yeses).
    Builder 136 (Cursor, 2026-12-08): eval-compiled gap. `form/eval-compiled.ck` owns FLOOR's
    eval-not-compiled leftover not-yet (eval-not-compiled / walker-steps-still-c /
    returns-c-overhead / compiled-walker-c-not-removed); emit refuses; `form.eval-compiled` answers
    `eval-compiled-gap-held`. Known by running: `ground/eval-compiled-gap.ck` (17 meaning yeses).
    Builder 137 (Cursor, 2026-12-08): seed-run-start gap. `form/seed-run-start.ck` owns FLOOR's
    start-not-seed-run-port leftover not-yet (start-not-seed-run-port / seed-leaves-walk-slower /
    substrate-member-joins-after); emit refuses; `form.seed-run-start` answers
    `seed-run-start-gap-held`. Known by running: `ground/seed-run-start-gap.ck` (16 meaning yeses).
    Builder 138 (Cursor, 2026-12-08): eq-handle gap. `form/eq-handle.ck` owns FLOOR's
    cross-kind-eq leftover not-yet (cross-kind-eq-bootstrap / non-node-handle-bootstrap /
    planted-gates-untold / head-store-guard-untested); emit refuses; `form.eq-handle` answers
    `eq-handle-gap-held`. Known by running: `ground/eq-handle-gap.ck` (17 meaning yeses).
    Builder 139 (Cursor, 2026-12-08): mid-call gap. `form/mid-call.ck` owns FLOOR's
    mid-call-code-exchange leftover not-yet (mid-call-code-exchange-missing / running-frame-not-walker /
    marks-journal-suspend-open / continuation-marks-undone-missing); emit refuses; `form.mid-call`
    answers `mid-call-gap-held`. Known by running: `ground/mid-call-gap.ck` (17 meaning yeses).
    Builder 141 (Cursor, 2026-12-08): form-middle gap. `form/form-middle.ck` owns FLOOR's
    nodes-words-form leftover not-yet (nodes-words-form-missing / values-not-in-registers /
    check-not-per-run / widths-unmodeled); emit refuses; `form.form-middle` answers
    `form-middle-gap-held`. Known by running: `ground/form-middle-gap.ck` (17 meaning yeses).
    Builder 142 (Cursor, 2026-12-08): holes-class gap. `form/holes-class.ck` owns FLOOR's
    class-with-holes leftover not-yet (class-with-holes-missing / function-with-holes-missing /
    query-package-unwritten / subject-dependent-step-open); emit refuses; `form.holes-class`
    answers `holes-class-gap-held`. Known by running: `ground/holes-class-gap.ck` (17 meaning yeses).
    Builder 143 (Cursor, 2026-12-08): query-reflect gap. `form/query-reflect.ck` owns FLOOR's
    query-walked leftover not-yet (query-walked-not-recipe / reflect-unread-by-tools /
    form-no-folder-list / query-one-region-no-arith); emit refuses; `form.query-reflect`
    answers `query-reflect-gap-held`. Known by running: `ground/query-reflect-gap.ck` (17 meaning yeses).
    Builder 145 (Cursor, 2026-12-08): port-closure gap. `form/port-closure.ck` owns FLOOR's
    port-closure leftover not-yet (closure-listing-missing / hold-mark-leaves-uncompiled /
    marks-need-handle-room / request-no-choice-c-runs); emit refuses; `form.port-closure`
    answers `port-closure-gap-held`. Known by running: `ground/port-closure-gap.ck` (17 meaning yeses).
    Builder 147 (Cursor, 2026-12-08): kinds-reason gap. `form/kinds-reason.ck` owns FLOOR's
    kinds-reason leftover not-yet (any-reason-unprinted / record-per-shape-missing /
    search-expression-ladder-open / result-kind-follows-arg-missing); emit refuses; `form.kinds-reason`
    answers `kinds-reason-gap-held`. Known by running: `ground/kinds-reason-gap.ck` (17 meaning yeses).
    Builder 148 (Cursor, 2026-12-08): lean-key gap. `form/lean-key.ck` owns FLOOR's
    lean-key leftover not-yet (lean-kept-by-image-not-key / declined-root-not-retried /
    hot-lean-heat-unmeasured / loop-carried-regs-missing); emit refuses; `form.lean-key`
    answers `lean-key-gap-held`. Known by running: `ground/lean-key-gap.ck` (17 meaning yeses).
    Builder 150 (Cursor, 2026-12-08): walk-choose gap. `form/walk-choose.ck` owns FLOOR's
    walk-choose leftover not-yet (no-choose-from-walks / counts-not-across-processes /
    lone-run-no-end-handoff / thin-spread-under-1m); emit refuses; `form.walk-choose`
    answers `walk-choose-gap-held`. Known by running: `ground/walk-choose-gap.ck` (17 meaning yeses).
    Builder 152 (Cursor, 2026-12-08): claim-loop gap. `form/claim-loop.ck` owns FLOOR's
    claim-loop leftover not-yet (loop-values-in-frame-places / arg-loaded-each-use /
    prime-built-each-round / one-cbnz-status-round); emit refuses; `form.claim-loop`
    answers `claim-loop-gap-held`. Known by running: `ground/claim-loop-gap.ck` (17 meaning yeses).
    Builder 157 (Cursor, 2026-12-08): op-words gap. `form/op-words.ck` owns FLOOR's
    op-words leftover not-yet (op-words-ladder-not-row / load-store-seven-name-spread /
    four-baseline-rows-spread / width-via-child-index); emit refuses; `form.op-words`
    answers `op-words-gap-held`. Known by running: `ground/op-words-gap.ck` (17 meaning yeses).
    Builder 158 (Cursor, 2026-12-08): choice-once gap. `form/choice-once.ck` owns FLOOR's
    choice-once leftover not-yet (multi-arm-choice-not-once-value / no-hand-each-answer-to-caller /
    root-multi-answer-declined / no-know-caller-asks-more); emit refuses; `form.choice-once`
    answers `choice-once-gap-held`. Known by running: `ground/choice-once-gap.ck` (17 meaning yeses).
    Builder 160 (Cursor, 2026-12-08): recipe-price gap. `form/recipe-price.ck` owns FLOOR's
    recipe-price leftover not-yet (no-price-by-recipe-size / steps-per-node-unpriced /
    lean-repay-by-guess / tier-row-fixed-40m); emit refuses; `form.recipe-price`
    answers `recipe-price-gap-held`. Known by running: `ground/recipe-price-gap.ck` (17 meaning yeses).
    Builder 161 (Cursor, 2026-12-08): bare-parts gap. `form/bare-parts.ck` owns FLOOR's
    bare-parts leftover not-yet (gap-parts-read-by-place / known-part-asks-same-without-number /
    no-blueprint-for-gap-parts / bare-count-moves-on-merge); emit refuses; `form.bare-parts`
    answers `bare-parts-gap-held`. Known by running: `ground/bare-parts-gap.ck` (17 meaning yeses).
    Builder 162 (Cursor, 2026-12-08): page-compare gap. `form/page-compare.ck` owns FLOOR's
    page-compare leftover not-yet (page-compare-unmeasured / walked-step-too-costly /
    memcmp-door-untried / base-cannot-be-walked-per-step); emit refuses; `form.page-compare`
    answers `page-compare-gap-held`. Known by running: `ground/page-compare-gap.ck` (17 meaning yeses).
    Builder 164 (Cursor, 2026-12-08): write-guard gap. `form/write-guard.ck` owns FLOOR's
    write-guard leftover not-yet (write-guard-refused-wrong / foreign-moved-at-kept-write /
    credit-library-steps-untried / raise-fewest-with-credit-untried); emit refuses; `form.write-guard`
    answers `write-guard-gap-held`. Known by running: `ground/write-guard-gap.ck` (17 meaning yeses).
    Builder 165 (Cursor, 2026-12-08): area-entry gap. `form/area-entry.ck` owns FLOOR's
    area-entry leftover not-yet (area-entry-unpassed / emitter-missing-for-area /
    entry-stands-unwired / cell-leaf-only-named); emit refuses; `form.area-entry`
    answers `area-entry-gap-held`. Known by running: `ground/area-entry-gap.ck` (17 meaning yeses).
    Builder 166 (Cursor, 2026-12-08): region-process gap. `form/region-process.ck` owns FLOOR's
    region-process leftover not-yet (no-region-per-target-process / first-diff-answer-missing /
    image-entry-unrowed / lane-stop-go-by-rows-missing); emit refuses; `form.region-process`
    answers `region-process-gap-held`. Known by running: `ground/region-process-gap.ck` (17 meaning yeses).
    Builder 168 (Cursor, 2026-12-08): env-trust gap. `form/env-trust.ck` owns FLOOR's
    env-trust leftover not-yet (env-put-row-holds-given-value / start-can-call-with-chosen-value /
    chosen-cell-marked-clean / trust-follows-read-not-call-why); emit refuses; `form.env-trust`
    answers `env-trust-gap-held`. Known by running: `ground/env-trust-gap.ck` (17 meaning yeses).
    Builder 169 (Cursor, 2026-12-08): app-role gap. `form/app-role.ck` owns FLOOR's
    app-role leftover not-yet (ck-no-boot-role-unlifted / seed-run-role-unlifted /
    check-tools-role-unlifted / prior-thread-role-unmoved); emit refuses; `form.app-role`
    answers `app-role-gap-held`. Known by running: `ground/app-role-gap.ck` (17 meaning yeses).
    Builder 170 (Cursor, 2026-12-08): route-real gap. `form/route-real.ck` owns FLOOR's
    route-real leftover not-yet (route-real-27b-unrun / real-student-unrun /
    weight-digest-unused-by-route / piece-hash-unused-by-route); emit refuses; `form.route-real`
    answers `route-real-gap-held`. Known by running: `ground/route-real-gap.ck` (17 meaning yeses).
    Builder 172 (Cursor, 2026-12-08): merge-lines gap. `form/merge-lines.ck` owns FLOOR's
    merge-lines leftover not-yet (three-way-merge-of-lines-missing / no-row-to-start-and-wait /
    merge-nodes-uses-git-merge-file / form-join-texts-unwritten); emit refuses; `form.merge-lines`
    answers `merge-lines-gap-held`. Known by running: `ground/merge-lines-gap.ck` (17 meaning yeses).
    Builder 174 (Cursor, 2026-12-08): bml-heavier gap. `form/bml-heavier.ck` owns FLOOR's
    bml-heavier leftover not-yet (bml-heavier-not-components / lens-helpers-uncomponented /
    loaders-not-registry-lookups / expect-token-unlifted); emit refuses; `form.bml-heavier`
    answers `bml-heavier-gap-held`. Known by running: `ground/bml-heavier-gap.ck` (17 meaning yeses).
    Builder 176 (Cursor, 2026-12-08): kinds-place gap. `form/kinds-place.ck` owns FLOOR's
    kinds-place leftover not-yet (kind-per-place-after-test-missing / noted-refusals-fb-show-missing /
    non-blueprint-if-test-kinds-open / kinds-refusals-unread-in-fb); emit refuses; `form.kinds-place`
    answers `kinds-place-gap-held`. Known by running: `ground/kinds-place-gap.ck` (17 meaning yeses).
    Builder 178 (Cursor, 2026-12-08): rooms-falls gap. `form/rooms-falls.ck` owns FLOOR's
    rooms-falls leftover not-yet (older-shapes-still-fall / falls-not-looked-at /
    fail-inside-test-declines / unwritable-row-not-fault); emit refuses; `form.rooms-falls`
    answers `rooms-falls-gap-held`. Known by running: `ground/rooms-falls-gap.ck` (17 meaning yeses).
    Builder 180 (Cursor, 2026-12-08): form-old gap. `form/form-old.ck` owns FLOOR's
    form-old leftover not-yet (form-old-still-stands / old-emitter-templates-stand /
    emit-star-node-templates-remain / form-old-note-path-open); emit refuses; `form.form-old`
    answers `form-old-gap-held`. Known by running: `ground/form-old-gap.ck` (17 meaning yeses).
    Builder 182 (Cursor, 2026-12-08): compile-walked gap. `form/compile-walked.ck` owns FLOOR's
    compile-walked leftover not-yet (compile-still-walked / return-leaf-still-walked /
    million-instr-per-code-byte / form-compile-not-as-code); emit refuses; `form.compile-walked`
    answers `compile-walked-gap-held`. Known by running: `ground/compile-walked-gap.ck` (17 meaning yeses).
    Builder 184 (Cursor, 2026-12-08): see-compiler gap. `form/see-compiler.ck` owns FLOOR's
    see-compiler leftover not-yet (lazy-misses-self-calls / first-binding-hides-second /
    profile-looks-sparse / lazy-after-file-only); emit refuses; `form.see-compiler`
    answers `see-compiler-gap-held`. Known by running: `ground/see-compiler-gap.ck` (17 meaning yeses).
    Builder 186 (Cursor, 2026-12-08): helper-pkg gap. `form/helper-pkg.ck` owns FLOOR's
    helper-pkg leftover not-yet (helpers-not-components / lexicon-rows-no-shape /
    word-entry-as-list-pair / mint-replace-uncomponented); emit refuses; `form.helper-pkg`
    answers `helper-pkg-gap-held`. Known by running: `ground/helper-pkg-gap.ck` (17 meaning yeses).
    Builder 188 (Cursor, 2026-12-08): undecided gap. `form/undecided.ck` owns FLOOR's
    undecided leftover not-yet (undecided-inventory-open / tools-fb-kg-undecided /
    graph-axioms-undecided / meta-files-undecided); emit refuses; `form.undecided`
    answers `undecided-gap-held`. Known by running: `ground/undecided-gap.ck` (17 meaning yeses).
    Builder 190 (Cursor, 2026-12-08): kinds-aside gap. `form/kinds-aside.ck` owns FLOOR's
    kinds-aside leftover not-yet (kinds-answer-not-stored / kinds-beside-tree /
    held-back-packages-alone / kinds-rows-ephemeral); emit refuses; `form.kinds-aside`
    answers `kinds-aside-gap-held`. Known by running: `ground/kinds-aside-gap.ck` (17 meaning yeses).
    Builder 192 (Cursor, 2026-12-08): kinds-reflect gap. `form/kinds-reflect.ck` owns FLOOR's
    kinds-reflect leftover not-yet (solver-reads-by-hand / entry-test-unread-reflect /
    value-fits-unread-reflect / blueprint-check-unread-reflect); emit refuses; `form.kinds-reflect`
    answers `kinds-reflect-gap-held`. Known by running: `ground/kinds-reflect-gap.ck` (17 meaning yeses).
    Builder 194 (Cursor, 2026-12-08): native-key gap. `form/native-key.ck` owns FLOOR's
    native-key leftover not-yet (key-by-native-missing / reattach-passes-fails /
    source-ids-unstored / flows-walk-not-code); emit refuses; `form.native-key`
    answers `native-key-gap-held`. Known by running: `ground/native-key-gap.ck` (17 meaning yeses).
    Builder 196 (Cursor, 2026-12-08): lane-roots gap. `form/lane-roots.ck` owns FLOOR's
    lane-roots leftover not-yet (delivery-nums-unkept / delivery-write-unkept /
    delivery-route-unkept / form-roots-walked-scan); emit refuses; `form.lane-roots`
    answers `lane-roots-gap-held`. Known by running: `ground/lane-roots-gap.ck` (17 meaning yeses).
    Builder 198 (Cursor, 2026-12-08): stream-n gap. `form/stream-n.ck` owns FLOOR's
    stream-n leftover not-yet (no-read-n-bytes / urandom-via-head /
    stream-read-whole-only / frozen-refs-no-second-reader); emit refuses; `form.stream-n`
    answers `stream-n-gap-held`. Known by running: `ground/stream-n-gap.ck` (17 meaning yeses).
    Builder 200 (Cursor, 2026-12-08): bml-memo gap. `form/bml-memo.ck` owns FLOOR's
    bml-memo leftover not-yet (bml-parse-still-slow / rule-at-retries /
    no-memo-bmf-rule-at / bmf-active-unheld); emit refuses; `form.bml-memo`
    answers `bml-memo-gap-held`. Known by running: `ground/bml-memo-gap.ck` (17 meaning yeses).
    Builder 202 (Cursor, 2026-12-08): verdict-grain gap. `form/verdict-grain.ck` owns FLOOR's
    verdict-grain leftover not-yet (verdicts-target-only / no-program-verdict /
    no-render-verdict / limit-leaves-scratch); emit refuses; `form.verdict-grain`
    answers `verdict-grain-gap-held`. Known by running: `ground/verdict-grain-gap.ck` (17 meaning yeses).
    Builder 204 (Cursor, 2026-12-08): any-object gap. `form/any-object.ck` owns FLOOR's
    any-object leftover not-yet (any-param-is-object / list-star-needs-receiver /
    index-param-not-lens / lexicon-no-part-kind); emit refuses; `form.any-object`
    answers `any-object-gap-held`. Known by running: `ground/any-object-gap.ck` (17 meaning yeses).
    Builder 206 (Cursor, 2026-12-08): recipe-region gap. `form/recipe-region.ck` owns FLOOR's
    recipe-region leftover not-yet (recipe-cost-unkept-region / swap-counts-uses-only /
    render-recipes-read-zero / no-price-in-framebuffer); emit refuses; `form.recipe-region`
    answers `recipe-region-gap-held`. Known by running: `ground/recipe-region-gap.ck` (17 meaning yeses).
    Builder 208 (Cursor, 2026-12-08): eval-shape gap. `form/eval-shape.ck` owns FLOOR's
    eval-shape leftover not-yet (eval-not-in-compiled / jit-eval-no-land /
    need-regs-emitter-shape / need-kinds-table-shape); emit refuses; `form.eval-shape`
    answers `eval-shape-gap-held`. Known by running: `ground/eval-shape-gap.ck` (17 meaning yeses).
    Builder 210 (Cursor, 2026-12-08): region-leaves gap. `form/region-leaves.ck` owns FLOOR's
    region-leaves leftover not-yet (seeddiff-c-replaced-partial / leaves-cover-gaps-unlisted /
    walker-leaf-macro-gone / compiler-not-built-crossref); emit refuses; `form.region-leaves`
    answers `region-leaves-gap-held`. Known by running: `ground/region-leaves-gap.ck` (17 meaning yeses).
    Builder 212 (Cursor, 2026-12-08): choice-across gap. `form/choice-across.ck` owns FLOOR's
    choice-across leftover not-yet (choice-point-across-call / frame-cells-unkept /
    choice-not-kept-over-call / call-drops-choice-point); emit refuses; `form.choice-across`
    answers `choice-across-gap-held`. Known by running: `ground/choice-across-gap.ck` (17 meaning yeses).
    Builder 214 (Cursor, 2026-12-08): nothing-class gap. `form/nothing-class.ck` owns FLOOR's
    nothing-class leftover not-yet (nothing-in-last-place / seq-all-nothing-unreasoned /
    emit-form-fail-unhandled / walk-kept-nothing-arm); emit refuses; `form.nothing-class`
    answers `nothing-class-gap-held`. Known by running: `ground/nothing-class-gap.ck` (17 meaning yeses).
    Builder 216 (Cursor, 2026-12-08): self-literal gap. `form/self-literal.ck` owns FLOOR's
    self-literal leftover not-yet (literal-calls-self-unlifted / emit-lifts-keeps-call /
    self-literal-not-as-lets / inplace-self-refused); emit refuses; `form.self-literal`
    answers `self-literal-gap-held`. Known by running: `ground/self-literal-gap.ck` (17 meaning yeses).
    Builder 218 (Cursor, 2026-12-08): value-mark gap. `form/value-mark.ck` owns FLOOR's
    value-mark leftover not-yet (mark-fn-not-as-value / value-at-most-six-args /
    choice-arm-multi-call-cut / keep-value-roots-unmoved); emit refuses; `form.value-mark`
    answers `value-mark-gap-held`. Known by running: `ground/value-mark-gap.ck` (17 meaning yeses).
    Builder 220 (Cursor, 2026-12-08): ref-answers gap. `form/ref-answers.ck` owns FLOOR's
    ref-answers leftover not-yet (eight-pkgs-no-ref-answers / instructions-compile-unjudged /
    part-classes-items-unjudged / bml-link-view-write-unjudged); emit refuses; `form.ref-answers`
    answers `ref-answers-gap-held`. Known by running: `ground/ref-answers-gap.ck` (17 meaning yeses).
    Builder 222 (Cursor, 2026-12-08): unproven gap. `form/unproven.ck` owns FLOOR's
    unproven leftover not-yet (hold-not-compared / class-map-equal-unproven /
    recipe-instance-blueprint-unproven / takeone-nested-offer-partial); emit refuses; `form.unproven`
    answers `unproven-gap-held`. Known by running: `ground/unproven-gap.ck` (17 meaning yeses).
    Builder 224 (Cursor, 2026-12-08): checkout-witness gap. `form/checkout-witness.ck` owns FLOOR's
    checkout-witness leftover not-yet (witness-entry-loses-image / maker-move-drops-checkout /
    cold-start-after-witness-loss / check-ice-witness-unheld); emit refuses; `form.checkout-witness`
    answers `checkout-witness-gap-held`. Known by running: `ground/checkout-witness-gap.ck` (17 meaning yeses).
    Builder 226 (Cursor, 2026-12-08): cold-aim gap. `form/cold-aim.ck` owns FLOOR's
    cold-aim leftover not-yet (cold-start-aim-unreached / digest-dominates-save /
    first-part-save-removed / hasher-cost-unlowered); emit refuses; `form.cold-aim`
    answers `cold-aim-gap-held`. Known by running: `ground/cold-aim-gap.ck` (17 meaning yeses).
    Builder 228 (Cursor, 2026-12-08): seal-gate gap. `form/seal-gate.ck` owns FLOOR's
    seal-gate leftover not-yet (seal-gate-load-flaky / seal-kept-write-by-time /
    gate-moves-with-load / check-native-seal-unpinned); emit refuses; `form.seal-gate`
    answers `seal-gate-gap-held`. Known by running: `ground/seal-gate-gap.ck` (17 meaning yeses).
    Builder 230 (Cursor, 2026-12-08): writer-reads gap. `form/writer-reads.ck` owns FLOOR's
    writer-reads leftover not-yet (third-run-holds-more / code-resident-not-compile /
    nine-four-mb-over-walker / writer-back-untrimmed); emit refuses; `form.writer-reads`
    answers `writer-reads-gap-held`. Known by running: `ground/writer-reads-gap.ck` (17 meaning yeses).
    Builder 232 (Cursor, 2026-12-08): decline-share gap. `form/decline-share.ck` owns FLOOR's
    decline-share leftover not-yet (decline-walker-rerun / shared-call-extra-steps /
    java-decline-untraced / yield-block-stays-walked); emit refuses; `form.decline-share`
    answers `decline-share-gap-held`. Known by running: `ground/decline-share-gap.ck` (17 meaning yeses).
    Builder 234 (Cursor, 2026-12-08): adopt-rows gap. `form/adopt-rows.ck` owns FLOOR's
    adopt-rows leftover not-yet (adopt-c-static / as-maker-c-static /
    forwarded-c-static / no-named-region-row); emit refuses; `form.adopt-rows`
    answers `adopt-rows-gap-held`. Known by running: `ground/adopt-rows-gap.ck` (17 meaning yeses).
    Builder 236 (Cursor, 2026-12-08): reader-held gap. `form/reader-held.ck` owns FLOOR's
    reader-held leftover not-yet (form-reader-extra-held / fourteen-k-untraced /
    lens-comp-still-walked / nested-generator-walked); emit refuses; `form.reader-held`
    answers `reader-held-gap-held`. Known by running: `ground/reader-held-gap.ck` (17 meaning yeses).
    Builder 240 (Cursor, 2026-12-08): hand-drivers gap. `form/hand-drivers.ck` owns FLOOR's
    hand-drivers leftover not-yet (five-drivers-by-hand / rust-go-driver-choice /
    encoder-alphabet-hand / resolver-sub-hand); emit refuses; `form.hand-drivers`
    answers `hand-drivers-gap-held`. Known by running: `ground/hand-drivers-gap.ck` (17 meaning yeses).
    Builder 242 (Cursor, 2026-12-08): store-find gap. `form/store-find.ck` owns FLOOR's
    store-find leftover not-yet (find-twice-c-make / store-waits-emitter /
    hash-toward-c-unreached / const-out-of-loop-missing); emit refuses; `form.store-find`
    answers `store-find-gap-held`. Known by running: `ground/store-find-gap.ck` (17 meaning yeses).
    Builder 244 (Cursor, 2026-12-08): probe-meet gap. `form/probe-meet.ck` owns FLOOR's
    probe-meet leftover not-yet (first-compile-answers-nothing / native-compile-faults-kind /
    plain-call-ran-walked / warm-folder-find-rewalks); emit refuses; `form.probe-meet`
    answers `probe-meet-gap-held`. Known by running: `ground/probe-meet-gap.ck` (17 meaning yeses).
    Builder 246 (Cursor, 2026-12-08): lean-cause gap. `form/lean-cause.ck` owns FLOOR's
    lean-cause leftover not-yet (lean-sum-cause-unfound / stage-lean-diff-gone /
    guard-out-tree-agrees / cause-not-stage-names); emit refuses; `form.lean-cause`
    answers `lean-cause-gap-held`. Known by running: `ground/lean-cause-gap.ck` (17 meaning yeses).
    Builder 248 (Cursor, 2026-12-08): lean-round gap. `form/lean-round.ck` owns FLOOR's
    lean-round leftover not-yet (three-mov-at-back-edge / status-not-b-vs /
    prime-built-each-round / lean-find-not-near-c); emit refuses; `form.lean-round`
    answers `lean-round-gap-held`. Known by running: `ground/lean-round-gap.ck` (17 meaning yeses).
    Builder 250 (Cursor, 2026-12-08): lean-gate gap. `form/lean-gate.ck` owns FLOOR's
    lean-gate leftover not-yet (delivery-blowup-at-2.4m / no-lean-pure-gate-blowup /
    recover-same-blowup / gate-alone-at-2.4m-unrun); emit refuses; `form.lean-gate`
    answers `lean-gate-gap-held`. Known by running: `ground/lean-gate-gap.ck` (17 meaning yeses).
    Builder 252 (Cursor, 2026-12-08): chooser-count gap. `form/chooser-count.ck` owns FLOOR's
    chooser-count leftover not-yet (starts-handoff-count-unread / no-sum-of-steps-apart /
    walked-choose-missing-arg / row-stays-at-5s); emit refuses; `form.chooser-count`
    answers `chooser-count-gap-held`. Known by running: `ground/chooser-count-gap.ck` (17 meaning yeses).
    Builder 254 (Cursor, 2026-12-08): fail-hot gap. `form/fail-hot.ck` owns FLOOR's
    fail-hot leftover not-yet (fail-give-back-stays-c / form-fail-path-2x-5x /
    commit-waits-for-hash / entry-cost-matches-call); emit refuses; `form.fail-hot`
    answers `fail-hot-gap-held`. Known by running: `ground/fail-hot-gap.ck` (17 meaning yeses).
    Builder 256 (Cursor, 2026-12-08): leaf-ask gap. `form/leaf-ask.ck` owns FLOOR's
    leaf-ask leftover not-yet (leaf-asks-before-run-crashes / serve-unset-until-run /
    leaf-reborn-each-ledger-call / image-rest-drops-born-code); emit refuses; `form.leaf-ask`
    answers `leaf-ask-gap-held`. Known by running: `ground/leaf-ask-gap.ck` (17 meaning yeses).
    Builder 258 (Cursor, 2026-12-08): folder-again gap. `form/folder-again.ck` owns FLOOR's
    folder-again leftover not-yet (folder-claim-again-missing / group-not-claim-count /
    delivery-unhelped-at-5s / reader-still-compiles); emit refuses; `form.folder-again`
    answers `folder-again-gap-held`. Known by running: `ground/folder-again-gap.ck` (17 meaning yeses).
    Builder 260 (Cursor, 2026-12-08): layout-cause gap. `form/layout-cause.ck` owns FLOOR's
    layout-cause leftover not-yet (layout-1.4m-cause-unisolated / larger-layout-likely /
    four-flows-not-run / c-step-unmoved); emit refuses; `form.layout-cause`
    answers `layout-cause-gap-held`. Known by running: `ground/layout-cause-gap.ck` (17 meaning yeses).
    Builder 262 (Cursor, 2026-12-08): ledger-kept gap. `form/ledger-kept.ck` owns FLOOR's
    ledger-kept leftover not-yet (ledger-call-stays-c / walked-choose-reads-node-tables /
    candidates-of-run-in-c / twelve-line-cut-did-not-hold); emit refuses; `form.ledger-kept`
    answers `ledger-kept-gap-held`. Known by running: `ground/ledger-kept-gap.ck` (17 meaning yeses).
    Builder 264 (Cursor, 2026-12-08): suite-unrun gap. `form/suite-unrun.ck` owns FLOOR's
    suite-unrun leftover not-yet (check-full-unrun / check-deep-unrun /
    four-flows-commands-missing / builder-47-55-unrerun); emit refuses; `form.suite-unrun`
    answers `suite-unrun-gap-held`. Known by running: `ground/suite-unrun-gap.ck` (17 meaning yeses).
    Builder 266 (Cursor, 2026-12-08): unkept gap. `form/unkept.ck` owns FLOOR's
    unkept leftover not-yet (multi-blob-unit-keeps-nothing / unkept-note-only /
    share-first-blob-count / no-ground-holds-unkept); emit refuses; `form.unkept`
    answers `unkept-gap-held`. Known by running: `ground/unkept-gap.ck` (17 meaning yeses).
    Builder 268 (Cursor, 2026-12-08): kept-name gap. `form/kept-name.ck` owns FLOOR's
    kept-name leftover not-yet (kept-name-follows-compiler / binds-after-start-uncounted /
    substrate-processes-no-code / declined-leaf-not-retried); emit refuses; `form.kept-name`
    answers `kept-name-gap-held`. Known by running: `ground/kept-name-gap.ck` (17 meaning yeses).
    Builder 270 (Cursor, 2026-12-08): sources-key gap. `form/sources-key.ck` owns FLOOR's
    sources-key leftover not-yet (kept-name-is-sources-not-closure / doors-change-misses-unnamed /
    sources-omit-closure-file / sources-key-probe-unkept); emit refuses; `form.sources-key`
    answers `sources-key-gap-held`. Known by running: `ground/sources-key-gap.ck` (17 meaning yeses).
    Builder 272 (Cursor, 2026-12-08): suite-sweep gap. `form/suite-sweep.ck` owns FLOOR's
    suite-sweep leftover not-yet (c-leaf-sweep-scratch / suite-86-places-full /
    hundred-k-ops-unpinned / ledger-flows-agree-unheld); emit refuses; `form.suite-sweep`
    answers `suite-sweep-gap-held`. Known by running: `ground/suite-sweep-gap.ck` (17 meaning yeses).
    Builder 274 (Cursor, 2026-12-08): recipe-ms gap. `form/recipe-ms.ck` owns FLOOR's
    recipe-ms leftover not-yet (recipe-ms-first-guess-only / compile-run-costs-more /
    later-runs-hold-more-resident / delivery-folder-70mb-larger); emit refuses; `form.recipe-ms`
    answers `recipe-ms-gap-held`. Known by running: `ground/recipe-ms-gap.ck` (17 meaning yeses).
    Builder 276 (Cursor, 2026-12-08): second-run gap. `form/second-run.ck` owns FLOOR's
    second-run leftover not-yet (second-run-holds-20mb / start-image-saved-second /
    host-footprint-below-walker / images-near-256mb-cap); emit refuses; `form.second-run`
    answers `second-run-gap-held`. Known by running: `ground/second-run-gap.ck` (17 meaning yeses).
    Builder 278 (Cursor, 2026-12-08): peer-door gap. `form/peer-door.ck` owns FLOOR's
    peer-door leftover not-yet (peer-door-not-moved / door-rows-unadded /
    kept-open-stays-c / delivery-reader-unmeasured); emit refuses; `form.peer-door`
    answers `peer-door-gap-held`. Known by running: `ground/peer-door-gap.ck` (17 meaning yeses).
    Builder 280 (Cursor, 2026-12-08): warm-longer gap. `form/warm-longer.ck` owns FLOOR's
    warm-longer leftover not-yet (warm-start-0.9m-longer / warm-image-17kb-larger /
    cause-not-isolated / row-vs-file-cost-known); emit refuses; `form.warm-longer`
    answers `warm-longer-gap-held`. Known by running: `ground/warm-longer-gap.ck` (17 meaning yeses).
    Builder 282 (Cursor, 2026-12-08): start-c gap. `form/start-c.ck` owns FLOOR's
    start-c leftover not-yet (ck-seen-stays-c / ck-reads-stays-c /
    leading-libs-stays-c / kill-ftruncate-extra-cost); emit refuses; `form.start-c`
    answers `start-c-gap-held`. Known by running: `ground/start-c-gap.ck` (17 meaning yeses).
    Builder 284 (Cursor, 2026-12-08): bound-end gap. `form/bound-end.ck` owns FLOOR's
    bound-end leftover not-yet (bound-at-end-not-per-write / folder-can-stand-over-bound /
    killed-process-takes-none / equal-time-name-order); emit refuses; `form.bound-end`
    answers `bound-end-gap-held`. Known by running: `ground/bound-end-gap.ck` (17 meaning yeses).
    Builder 286 (Cursor, 2026-12-08): seed-facts gap. `form/seed-facts.ck` owns FLOOR's
    seed-facts leftover not-yet (seed-facts-not-image / image-155-vs-seed-234 /
    rest-rereads-seed-node / facts-kept-in-c); emit refuses; `form.seed-facts`
    answers `seed-facts-gap-held`. Known by running: `ground/seed-facts-gap.ck` (17 meaning yeses).
    Builder 288 (Cursor, 2026-12-08): rest-cost gap. `form/rest-cost.ck` owns FLOOR's
    rest-cost leftover not-yet (rest-grew-3.6kb-handle / warm-start-pays-handle /
    asks-nothing-pays-rest / top-names-cost-0.2m); emit refuses; `form.rest-cost`
    answers `rest-cost-gap-held`. Known by running: `ground/rest-cost-gap.ck` (17 meaning yeses).
    Builder 290 (Cursor, 2026-12-08): shape-off gap. `form/shape-off.ck` owns FLOOR's
    shape-off leftover not-yet (second-shape-232-vs-231 / stage-leaf-off-by-one /
    spread-if-arm-declines / eleven-still-decline); emit refuses; `form.shape-off`
    answers `shape-off-gap-held`. Known by running: `ground/shape-off-gap.ck` (17 meaning yeses).
    Builder 292 (Cursor, 2026-12-08): c-out gap. `form/c-out.ck` owns FLOOR's
    c-out leftover not-yet (all-choice-one-step-c / c-where-c-to-come-out /
    cold-start-3.8pct-less / seed-build-1.6pct-less); emit refuses; `form.c-out`
    answers `c-out-gap-held`. Known by running: `ground/c-out-gap.ck` (17 meaning yeses).
    Builder 294 (Cursor, 2026-12-08): miss-save gap. `form/miss-save.ck` owns FLOOR's
    miss-save leftover not-yet (miss-file-start-unsaved / cold-pays-base-compare /
    rest-pays-base-check / zero-pages-planted-fault); emit refuses; `form.miss-save`
    answers `miss-save-gap-held`. Known by running: `ground/miss-save-gap.ck` (17 meaning yeses).
      - The lean path (the Claude builder 61, 2026-12-07; read from the Claude builder 59's branch `b59-lean-form` and written again
    over what Cursor merged since, by the words view). `lean.floor` (`form/lean.ck`) sets the note `emit.lean` around
    Builder 296 (Cursor, 2026-12-08): kind-open gap. `form/kind-open.ck` owns FLOOR's
    kind-open leftover not-yet (other-readers-named-lens / six-moved-below-shapes /
    part0-compiled-next-kind-fault / move-or-naming-unfound); emit refuses; `form.kind-open`
    answers `kind-open-gap-held`. Known by running: `ground/kind-open-gap.ck` (17 meaning yeses).
    `(compile x)`; in that mode `form.*`, the register-allocating compiler that was floor mode only, takes the pure rows of a
    blob (no `take`, `store` or `cas` in any row of it), the old emitter takes what it declines, and a failed check ends in a
    Builder 298 (Cursor, 2026-12-08): slot-rows gap. `form/slot-rows.ck` owns FLOOR's
    slot-rows leftover not-yet (slot-memo-per-program-entry / index-per-program-memory-cost /
    shared-list-cross-member-kind-fault / note-shared-holds-numbers-only); emit refuses; `form.slot-rows`
    answers `slot-rows-gap-held`. Known by running: `ground/slot-rows-gap.ck` (17 meaning yeses).
    decline (status bit 0, `form.build`'s stub) so the walker redoes the call. Every stencil row is three-operand (`emit.fill`
    takes the destination and both operands), a shift or a mask by a constant is one instruction in `form.*` as it is in the
    Builder 300 (Cursor, 2026-12-08): digest-leaf gap. `form/digest-leaf.ck` owns FLOOR's
    digest-leaf leftover not-yet (digest-main-leaf-28388 / every-access-recomputes-base /
    base-only-through-seq-let / sha256-instr-leaf-reference); emit refuses; `form.digest-leaf`
    answers `digest-leaf-gap-held`. Known by running: `ground/digest-leaf-gap.ck` (17 meaning yeses).
    old emitter, and an add or a subtract of a small constant there carries no `mov`. It is held by `ground/code-on-nodes.ck`
    (`lean-sweep`: 4,224 cases over 11 shapes of loops, immediates, loads of three areas and spans, of which 960 decline and the
    Builder 302 (Cursor, 2026-12-08): recipes-one gap. `form/recipes-one.ck` owns FLOOR's
    recipes-one leftover not-yet (nine-readers-first-4pct / emit-in-14pct-fewer-steps /
    passes-not-code-form-falls / form-integers-before-compiled); emit refuses; `form.recipes-one`
    answers `recipes-one-gap-held`. Known by running: `ground/recipes-one-gap.ck` (17 meaning yeses).
    walker answers them, and 0 differ) and by the `imms` block of `ground/rooms.ck` (shift and mask by 22 constants: the walker,
    the form and the old emitter agree). Instructions retired by `/usr/bin/time -l`, a warm image folder, 20,000 and 100,000
    rounds taken in turn, three times, of a hash round (`wmul` of a `bxor` of a `band`, a `shr` and a `wsub`, one self call):
    21 to 23 an iteration compiled plain and 14 to 17 compiled lean; the lean compile costs about 20 M instructions more
    Builder 306 (Cursor, 2026-12-08): digest-first gap. `form/digest-first.ck` owns FLOOR's
    digest-first leftover not-yet (every-run-asks-digest / plain-leaf-3x-slower /
    leave-compile-out-costs-later / first-ask-compile-in-start); emit refuses; `form.digest-first`
    answers `digest-first-gap-held`. Known by running: `ground/digest-first-gap.ck` (17 meaning yeses).
    (walked), so it repays after about 2.5 M rounds of that loop. A process that asks for nothing pays for the larger compiler
    only, which a start that compiles the compiler feels as 128 M on the reader
    Builder 308 (Cursor, 2026-12-08): ret-stages gap. `form/ret-stages.ck` owns FLOOR's
    ret-stages leftover not-yet (walk-ret-4.79m-steps / plain-leaf-6.06g /
    form-compile-805-instr-step / nothing-gained-two-stages); emit refuses; `form.ret-stages`
    answers `ret-stages-gap-held`. Known by running: `ground/ret-stages-gap.ck` (17 meaning yeses).
    over `form/compile.aarch64.ck` (27.646 G to 27.774 G, 0.46 %, two runs each within 0.01 %) and none on the Java render
    (171.53 G to 171.34 G), fresh image folders, builds taken in turn. Tried and not kept: `(note emit.lean yes)` and `no` around
    Builder 310 (Cursor, 2026-12-08): layout-rounds gap. `form/layout-rounds.ck` owns FLOOR's
    layout-rounds leftover not-yet (settle-14-rounds-163-rows / row-changes-return-restore-digest /
    second-settle-none-or-one / callee-changed-only-92-rows); emit refuses; `form.layout-rounds`
    answers `layout-rounds-gap-held`. Known by running: `ground/layout-rounds-gap.ck` (17 meaning yeses).
    the `form/keep.ck` step of `attach` in `form/walked.ck`, so every compile the heat chooses is lean. The Java render and the
    reader moved by 0.02 % (171.389 to 171.421 G, 28.021 to 28.030 G; two runs each), and a walked hash loop of 2,000,000 rounds
    Builder 312 (Cursor, 2026-12-08): empty-list gap. `form/empty-list.ck` owns FLOOR's
    empty-list leftover not-yet (form-cat-empty-joins-other / measured-14.154g-vs-14.159g /
    no-change-kept / empty-list-special-path-missing); emit refuses; `form.empty-list`
    answers `empty-list-gap-held`. Known by running: `ground/empty-list-gap.ck` (17 meaning yeses).
    with no compile asked for stayed walked in three runs, 18.0 G both ways (9,000 instructions a round). Why that was so, and
    what the chooser does now, is the next bullet (builder 70): the chooser's compile is not `form.*` at all, so the note had
    Builder 314 (Cursor, 2026-12-08): fail-undo gap. `form/fail-undo.ck` owns FLOOR's
    fail-undo leftover not-yet (fail-undo-not-written-in-search / marks-inside-first-all-declined /
    op-marks-store-hold-bind-host / if-test-not-counted-as-search); emit refuses; `form.fail-undo`
    answers `fail-undo-gap-held`. Known by running: `ground/fail-undo-gap.ck` (17 meaning yeses).
    nothing to change. What is left in a lean round, as the Claude builder 59 read it from
    the machine code (17 instructions where the C's is about 6; here a round of the probe above measured 14 to 17): three `mov`
    Builder 316 (Cursor, 2026-12-08): sixteen-args gap. `form/sixteen-args.ck` owns FLOOR's
    sixteen-args leftover not-yet (walker-enters-six-at-most / stack-args-six-and-up /
    row-over-sixteen-not-made / prologue-copy-via-x17); emit refuses; `form.sixteen-args`
    answers `sixteen-args-gap-held`. Known by running: `ground/sixteen-args-gap.ck` (17 meaning yeses).
    at the back edge, the status of `k - 1` (`subs`, `cset`, `orr`, `cbnz` where a `b.vs` would do) and the prime built again
    each round. None is taken. The store's find, compiled plain, is 0.4275 G a pass over 137,800
    Builder 318 (Cursor, 2026-12-08): search-place gap. `form/search-place.ck` owns FLOOR's
    search-place leftover not-yet (status-bits-in-x26 / ops-skip-while-any-bit / gen-inline-multi-answer-row / non-inline-hands-each-to-block); emit refuses; `form.search-place`
    answers `search-place-gap-held`. Known by running: `ground/search-place-gap.ck` (17 meaning yeses).
    nodes (3,100 a node; the same as the stop-gap of 21 within 1 %), and 2,330 lean by the builder 59's count: not yet near the
    C's make (1,000 to 2,000), so no area has crossed.
    Builder 320 (Cursor, 2026-12-08): search-recur gap. `form/search-recur.ck` owns FLOOR's
    search-recur leftover not-yet (pending-holds-self-call-args / body-answer-to-continuation / self-call-pushed-aside / rec-class-keeps-walker-order); emit refuses; `form.search-recur`
    answers `search-recur-gap-held`. Known by running: `ground/search-recur-gap.ck` (17 meaning yeses).
    Builder 248 (Cursor, 2026-12-08): `form/lean-round.ck` owns that gap as Form (`nums.load-search`):
    parts name three-mov-at-back-edge / status-not-b-vs / prime-built-each-round /
    Builder 322 (Cursor, 2026-12-08): hand-each gap. `form/hand-each.ck` owns FLOOR's
    hand-each leftover not-yet (push-fn-hands-each-to-block / pcall-passes-search-continuation / taken-when-not-in-place-or-long / marking-row-stays-declining-stub); emit refuses; `form.hand-each`
    answers `hand-each-gap-held`. Known by running: `ground/hand-each-gap.ck` (17 meaning yeses).
    lean-find-not-near-c; `lean-round-emit` refuses with `refuse-not-yet`; `form.lean-round`
    answers `lean-round-gap-held`. Cutting back-edge movs, replacing the status dance with
    Builder 324 (Cursor, 2026-12-08): self-leaf gap. `form/self-leaf.ck` owns FLOOR's
    self-leaf leftover not-yet (floor-compiles-floor-fixed-point / leaf-beside-seed-staged-image / aarch64-attaches-faster-form / x86-writes-nothing-floor-walks); emit refuses; `form.self-leaf`
    answers `self-leaf-gap-held`. Known by running: `ground/self-leaf-gap.ck` (17 meaning yeses).
    `b.vs`, hoisting the lean prime, and bringing lean find near the C's make are not written.
    Known by running: `ground/lean-round-gap.ck` (17 meaning yeses).
    Builder 326 (Cursor, 2026-12-08): writer-file gap. `form/writer-file.ck` owns FLOOR's
    writer-file leftover not-yet (base-writer-own-file / baseline-keeps-shared-emit / start-no-longer-keeps-writer / seed-plain-code-or-walker-read-it); emit refuses; `form.writer-file`
    answers `writer-file-gap-held`. Known by running: `ground/writer-file-gap.ck` (17 meaning yeses).
  - The tier the run chooses (the Claude builder 70, 2026-12-07; ck.c stays at 2,991). Where a hot part runs, asked of the
    region (`saved("walked")`: steps, uses, `ran`, `fell` of a binding; `saved("walked-share")` ends with the time inside code) and
    Builder 328 (Cursor, 2026-12-08): process-seen gap. `form/process-seen.ck` owns FLOOR's
    process-seen leftover not-yet (every-ck-writes-ck-seen-row / fb-list-shows-live-processes / publish-every-region-taken-back / check-live-holds-fb-list-cost); emit refuses; `form.process-seen`
    answers `process-seen-gap-held`. Known by running: `ground/process-seen-gap.ck` (17 meaning yeses).
    of the tallies a run leaves (`area("tallies")`, `CK_WALKED`), four flows in a fresh image folder, builds taken in turn
    (steps and instructions are the same to the digit for a tree; clocks moved with other sessions): the delivery flow walks 841,
    Builder 330 (Cursor, 2026-12-08): stand-value gap. `form/stand-value.ck` owns FLOOR's
    stand-value leftover not-yet (self-answering-no-own-step / value-ops-four-deep-in-parent / if-test-stands-opens-no-choice / nothing-binding-walked-as-before); emit refuses; `form.stand-value`
    answers `stand-value-gap-held`. Known by running: `ground/stand-value-gap.ck` (17 meaning yeses).
    316 and 172 M steps in its three runs and its steps sit in the programs, not in a few recipes (`translation/route-replay.ck`,
    155 processes, 102 M of the first run and 37 M of the third; `ground/route-receipt.ck`, 100 M and 25 M; 43 M of the third
    Builder 332 (Cursor, 2026-12-08): check-three gap. `form/check-three.ck` owns FLOOR's
    check-three leftover not-yet (bml-through-source-lens-runtime / packed-image-answers-by-id / live-recursion-addition-counter / check-full-deep-ground-and-budget); emit refuses; `form.check-three`
    answers `check-three-gap-held`. Known by running: `ground/check-three-gap.ck` (17 meaning yeses).
    run are in no binding); the Java render and the kind check hand over 257 and 184 recipes of which 17 and 14 walk 2.4 M steps or
    more, and none of the Java's and one of the kind check's (47 M) walks 40 M; the reader hands over 69, 4 of 2.4 M or more. The
    Builder 334 (Cursor, 2026-12-08): full-deep gap. `form/full-deep.ck` owns FLOOR's
    full-deep leftover not-yet (catalogue-rows-in-units-ck / full-vs-deep-lane-split / makefile-reads-unit-rows / held-back-groups-own-targets); emit refuses; `form.full-deep`
    answers `full-deep-gap-held`. Known by running: `ground/full-deep-gap.ck` (17 meaning yeses).
    flows have no pure loop of that heat that the row takes (the kind check's 47 M row left its second run as it was). What the chooser compiles is not `form.*`: `keep.ck` reads `form/baseline.aarch64.ck` and
    `form/base.aarch64.ck`, and `base.floor` is the stack emitter, every value in a frame place (disassembled with
    Builder 336 (Cursor, 2026-12-08): fail-undoes gap. `form/fail-undoes.ck` owns FLOOR's
    fail-undoes leftover not-yet (fail-puts-back-cells-bindings-rooms / give-back-nodes-rooms-since / note-kept-with-what-it-holds / after-call-never-if-fail-past); emit refuses; `form.fail-undoes`
    answers `fail-undoes-gap-held`. Known by running: `ground/fail-undoes-gap.ck` (17 meaning yeses).
    `llvm-objdump` from the kept code file: 66 instructions a round of the hash loop). `emit.floor` and `lean.floor`, which are
    `form.*`, take 16.2 and 16.0 and the plain `(compile x)` 22.7 (two round counts, 1 M and 3 M, the difference over 2 M; the
    Builder 338 (Cursor, 2026-12-08): walkers-own gap. `form/walkers-own.ck` owns FLOOR's
    walkers-own leftover not-yet (fail-keeps-no-last-answer / room-failed-over-given-back / return-gives-frames-above-links / trails-empty-no-choice-open); emit refuses; `form.walkers-own`
    answers `walkers-own-gap-held`. Known by running: `ground/walkers-own-gap.ck` (17 meaning yeses).
    instructions of a run, each three times). So `(note emit.lean yes)` around `keep.ck` changed nothing (1,393.1 and 1,393.4 M for
    20 M rounds), and builder 61's null result was the chooser never reaching `form.*`. Now `attach` in `form/walked.ck`, after
    Builder 340 (Cursor, 2026-12-08): returns-past gap. `form/returns-past.ck` owns FLOOR's
    returns-past leftover not-yet (nodes-since-choice-go-on-fail / no-fail-undoes-holds-move-down / gives-back-ck-ends-standing / give-back-costs-two-to-four); emit refuses; `form.returns-past`
    answers `returns-past-gap-held`. Known by running: `ground/returns-past-gap.ck` (17 meaning yeses).
    `keep.ck` has attached the code of a group, takes the roots whose steps in the ledger are over the row `walked.lean-heat`
    and whose recipe holds no `take`, `store` or `cas` (`lean.pure?`, `form/lean.ck`, a new word), and for each, alone and
    Builder 342 (Cursor, 2026-12-08): engine-by-id gap. `form/engine-by-id.ck` owns FLOOR's
    engine-by-id leftover not-yet (seed-run-accepts-recipe-arg-ids / packed-image-zero-text-leaves / cell-round-trip-by-id / musl-linux-same-39-replies); emit refuses; `form.engine-by-id`
    answers `engine-by-id-gap-held`. Known by running: `ground/engine-by-id-gap.ck` (17 meaning yeses).
    under `recover`, calls `lean.on` with the form `keep.ck` made as the full form: the lean form is made once, installed in the
    start's own binding and so carried by the start's image (`entered` and `imaged` of `saved("start-counts")` say it), and the
    full form stays in the notes (`lean.form`), so the request for it comes back with `(lean.off roots)` or `(lean.use roots "full")`.
    A call that runs ends in the form it began in. The row is 40,000,000 steps, decided as: the hash loop (`#2001`, two walker
    Builder 346 (Cursor, 2026-12-08): metal-batch gap. `form/metal-batch.ck` owns FLOOR's
    metal-batch leftover not-yet (views-byte-offsets-stage-grids / batch-fills-argmax-match-cpu / page-mapped-weights-q-projections / resident-plan-streams-by-id); emit refuses; `form.metal-batch`
    answers `metal-batch-gap-held`. Known by running: `ground/metal-batch-gap.ck` (17 meaning yeses).
    steps a round, 4,670 instructions a step) takes 66 instructions a round in the chooser's code and 15 in the lean code, so a
    step of heat that comes again costs 33 and 7.5, 25 saved; a lean attempt costs 0.42 G on the Java render's recipes (the row at
    2.4 M steps, 17 attempts, +7.2 G and +9.6 M steps in the second run, third run the same, none of them repaid), so it repays
    after about 17 M steps, and the row is twice that. A claim at 40 M steps of heat (the hash loop, 20 M rounds a run, two
    Builder 350 (Cursor, 2026-12-08): decoder-27b gap. `form/decoder-27b.ck` owns FLOOR's
    decoder-27b leftover not-yet (seed-state-across-streams-match / form-block-greedy-widths-match / flash-attn-scheduler-replay-cache / shared-prefix-cuts-metal-alloc); emit refuses; `form.decoder-27b`
    answers `decoder-27b-gap-held`. Known by running: `ground/decoder-27b-gap.ck` (17 meaning yeses).
    runs, the second claims; instructions retired): the chooser's own form 1,719.6 M for the claim that runs the 20 M rounds
    and 1,397.6, 1,397.7 and 1,397.8 M for the three after it (coded time of 5 M rounds 20.8 ms), the lean form 804.9 M and
    Builder 352 (Cursor, 2026-12-08): word-sub gap. `form/word-sub.ck` owns FLOOR's
    word-sub leftover not-yet (form-compiler-attached-252-bytes / fb-18-walker-steps-vs-5-compiled / same-result-id-at-overflow / signed-unsigned-eight-bit-callers); emit refuses; `form.word-sub`
    answers `word-sub-gap-held`. Known by running: `ground/word-sub-gap.ck` (17 meaning yeses).
    394.3, 393.5 and 398.6 M (5.2 ms): the lean claim costs about 90 M more and the runs after it a quarter, and the answer is
    the same in every run. The swap back, from programs that stood on that image (scratch programs, one start, `form/lean.ck` stepped after the
    Builder 354 (Cursor, 2026-12-08): generics-by-id gap. `form/generics-by-id.ck` owns FLOOR's
    generics-by-id leftover not-yet (template-decl-type-args-numeric-app / class-ctor-blueprint-application / recipe-application-called-by-id / typed-cell-nested-mutual-loop); emit refuses; `form.generics-by-id`
    answers `generics-by-id-gap-held`. Known by running: `ground/generics-by-id-gap.ck` (17 meaning yeses).
    leading files so the start stays the same; the difference in instructions retired between three programs): 5 M rounds lean
    150.6 M with the start, then after `(lean.off ..)` 341 M more (68 a round), then after `(lean.use .. "lean")` 80 M more (16 a
    Builder 356 (Cursor, 2026-12-08): unsigned-order gap. `form/unsigned-order.ck` owns FLOOR's
    unsigned-order leftover not-yet (four-unsigned-order-share-nums-cmp / unsigned-order-1296-pairs-agree / compile-before-after-order-match / u64-two63-above-two63-minus-one); emit refuses; `form.unsigned-order`
    answers `unsigned-order-gap-held`. Known by running: `ground/unsigned-order-gap.ck` (17 meaning yeses).
    round); the three answers are equal. The four flows with this row: delivery 841.5, 317.3 and 172.6 M steps (840.8, 316.4, 172.2 before), reader 26.379,
    22.011, 58.425 G (26.384, 22.010, 58.465), Java 189.835, 197.950, 12.139 G (189.838, 197.927, 12.144), kind check 162.964,
    Builder 358 (Cursor, 2026-12-08): cell-bytes gap. `form/cell-bytes.ck` owns FLOOR's
    cell-bytes leftover not-yet (take-room-under-blueprint / load-store-width-1-2-4-8 / room-head-names-blueprint-writer / fixed-width-survives-failed-write); emit refuses; `form.cell-bytes`
    answers `cell-bytes-gap-held`. Known by running: `ground/cell-bytes-gap.ck` (17 meaning yeses).
    203.587, 39.304 G (163.022, 203.464, 39.302): none moved beyond the spread. `ground/code-on-nodes.ck` pins `lean.pure?` on
    four recipes (yes yes no no). What is not there: the lean form is kept by the start's image and not by key, so a start
    Builder 360 (Cursor, 2026-12-08): floats-one gap. `form/floats-one.ck` owns FLOOR's
    floats-one leftover not-yet (float-ops-from-sign-sig-power / round-nearest-even-by-encoder / sweep-match-hardware-bit-for-bit / bfloat-e5m2-e4m3-round-back); emit refuses; `form.floats-one`
    answers `floats-one-gap-held`. Known by running: `ground/floats-one-gap.ck` (17 meaning yeses).
    that did not claim itself attaches the chooser's form of the same recipe, and a root the compiler declines is tried again
    by no one (it stays in the chooser's form); a heat that tells a hot lean form from a cold one once code runs (the ledger
    Builder 362 (Cursor, 2026-12-08): fn-machine gap. `form/fn-machine.ck` owns FLOOR's
    fn-machine leftover not-yet (first-call-asks-compiler-aarch64 / knowledge-as-rows-templates-casts / params-locals-unboxed-registers / decline-or-fault-leaves-frames); emit refuses; `form.fn-machine`
    answers `fn-machine-gap-held`. Known by running: `ground/fn-machine-gap.ck` (17 meaning yeses).
    counts walked steps, which stop when code attaches, so a tier-up from the chooser's form is only taken at the claim);
    the loop-carried registers and `b.vs` of the notes above (the claim's own sweep against the walker is in the next bullet).
    Builder 364 (Cursor, 2026-12-08): one-leaf gap. `form/one-leaf.ck` owns FLOOR's
    one-leaf leftover not-yet (decl-compiles-with-callees / call-is-branch-between-decls / mutual-entries-stay-machine-code / redecl-forces-recompile-next-call); emit refuses; `form.one-leaf`
    answers `one-leaf-gap-held`. Known by running: `ground/one-leaf-gap.ck` (17 meaning yeses).
        Builder 148 (Cursor, 2026-12-08): `form/lean-key.ck` owns that gap as Form (`nums.load-search`):
    parts name lean-kept-by-image-not-key / declined-root-not-retried / hot-lean-heat-unmeasured /
    Builder 366 (Cursor, 2026-12-08): frames-agree gap. `form/frames-agree.ck` owns FLOOR's
    frames-agree leftover not-yet (compiled-agrees-frames-37822 / ops-casts-edges-none-differ / machine-answers-or-declines / slot-value-one-recipe-both-sides); emit refuses; `form.frames-agree`
    answers `frames-agree-gap-held`. Known by running: `ground/frames-agree-gap.ck` (17 meaning yeses).
    loop-carried-regs-missing; `lean-key-emit` refuses with `refuse-not-yet`; `form.lean-key`
    answers `lean-key-gap-held`. Lean-by-key, declined-root retry and post-attach heat are not
    Builder 368 (Cursor, 2026-12-08): encoder-cmp gap. `form/encoder-cmp.ck` owns FLOOR's
    encoder-cmp leftover not-yet (arm-package-fields-formats-encodings / sweep-edges-conditions-operands / encodings-same-refuse-fault-agree / kept-under-encoding-and-instruction); emit refuses; `form.encoder-cmp`
    answers `encoder-cmp-gap-held`. Known by running: `ground/encoder-cmp-gap.ck` (17 meaning yeses).
    written. Known by running: `ground/lean-key-gap.ck` (17 meaning yeses).
Not understood: with the row at 2.4 M steps and no `lean.pure?` gate the delivery flow's first run walked 2,073 M
    Builder 370 (Cursor, 2026-12-08): compiler-cmp gap. `form/compiler-cmp.ck` owns FLOOR's
    compiler-cmp leftover not-yet (compile-package-records-lowerings / agreement-sweep-same-code-or-decline / quoted-mutual-unknown-same-note / specialized-templates-fewer-steps); emit refuses; `form.compiler-cmp`
    answers `compiler-cmp-gap-held`. Known by running: `ground/compiler-cmp-gap.ck` (17 meaning yeses).
    steps and 97 s (841 M and 59 s), the same with `recover` around each root, and it went away with the gate and the 40 M row;
    the gate alone at 2.4 M was not run on that flow, so lower the row only with that flow in hand.
    Builder 372 (Cursor, 2026-12-08): lang-graph gap. `form/lang-graph.ck` owns FLOOR's
    lang-graph leftover not-yet (go-bml-byte-literals-round-trip / frozen-nodes-preserve-composites / shared-children-kept / nums-portable-ground-holds); emit refuses; `form.lang-graph`
    answers `lang-graph-gap-held`. Known by running: `ground/lang-graph-gap.ck` (17 meaning yeses).
    Builder 250 (Cursor, 2026-12-08): `form/lean-gate.ck` owns that gap as Form (`nums.load-search`):
    parts name delivery-blowup-at-2.4m / no-lean-pure-gate-blowup / recover-same-blowup /
    Builder 374 (Cursor, 2026-12-08): bml-cursor gap. `form/bml-cursor.ck` owns FLOOR's
    bml-cursor leftover not-yet (alt-retries-emoji-newline / cut-pos-2-stop-pos-1 / thesis-vs-form-bml-subtract / angelic-bml-trees-round-trip); emit refuses; `form.bml-cursor`
    answers `bml-cursor-gap-held`. Known by running: `ground/bml-cursor-gap.ck` (17 meaning yeses).
    gate-alone-at-2.4m-unrun; `lean-gate-emit` refuses with `refuse-not-yet`; `form.lean-gate`
    answers `lean-gate-gap-held`. Pinning the delivery blowup at 2.4 M, measuring the gate alone,
    Builder 376 (Cursor, 2026-12-08): five-langs gap. `form/five-langs.ck` owns FLOOR's
    five-langs leftover not-yet (write-projects-five-languages / writer-reads-back-bml / seed-runs-rebuilt-recipes / collection-init-free-calls-unread); emit refuses; `form.five-langs`
    answers `five-langs-gap-held`. Known by running: `ground/five-langs-gap.ck` (17 meaning yeses).
    and lowering the row only with that flow in hand are not written. Known by running:
    `ground/lean-gate-gap.ck` (17 meaning yeses).
    Builder 378 (Cursor, 2026-12-08): twelve-pkgs gap. `form/twelve-pkgs.ck` owns FLOOR's
    twelve-pkgs leftover not-yet (twelve-pkgs-write-five-langs / java-errors-no-more-than-prior / named-params-refuse-unnamed / docs-refuse-undocumented); emit refuses; `form.twelve-pkgs`
    answers `twelve-pkgs-gap-held`. Known by running: `ground/twelve-pkgs-gap.ck` (17 meaning yeses).
  - What a claim keeps, written better by default (the Claude builder 71, 2026-12-07; ck.c stays at 2,991). The chooser's form
    of the hash loop (`#2001`) was 66 instructions a round and is 26 now (20 M rounds, the same answer: 1,393.8 M to 525.8 M
    Builder 380 (Cursor, 2026-12-08): kind-prove gap. `form/kind-prove.ck` owns FLOOR's
    kind-prove leftover not-yet (kind-infer-from-literals-ops / kinds-stored-tighter-rows / write-text-applies-before-writer / kind-check-plants-refused); emit refuses; `form.kind-prove`
    answers `kind-prove-gap-held`. Known by running: `ground/kind-prove-gap.ck` (17 meaning yeses).
    instructions, 85 ms to 20 ms in code; the lean form 15 to 16, the plain `(compile x)` 22.7, so a plain tier between them
    has no row). Four places in `form/base.aarch64.ck`, the stack emitter: `base.math` computes a second operand that is flat
    Builder 382 (Cursor, 2026-12-08): blueprints gap. `form/blueprints.ck` owns FLOOR's
    blueprints leftover not-yet (meta-blueprint-b-object-self / members-with-kinds-lists / blueprint-check-28035-none-differ / computed-blueprint-unchecked-at-make); emit refuses; `form.blueprints`
    answers `blueprints-gap-held`. Known by running: `ground/blueprints-gap.ck` (17 meaning yeses).
    (`base.flat?`: an int, an argument, or arithmetic of those with registers to spare) straight into the next register, where
    it spilled the first operand to a frame place and loaded it back; a shift or a mask by a constant and `wadd`/`wsub` of a
    Builder 384 (Cursor, 2026-12-08): closed-world gap. `form/closed-world.ck` owns FLOOR's
    closed-world leftover not-yet (eighty-packages-closed-scope / declared-params-proved-by-calls / every-field-has-reason-row / conflicts-twenty-four-stored); emit refuses; `form.closed-world`
    answers `closed-world-gap-held`. Known by running: `ground/closed-world-gap.ck` (17 meaning yeses).
    constant under 4,096 are one instruction (`base.imm`, `emit.immediate`); `base.test` of a comparison of two atoms is a
    compare and a set (`base.compare?`), where it merged the status in 14; `base.call` keeps flat arguments in registers up to
    Builder 386 (Cursor, 2026-12-08): entry-guard gap. `form/entry-guard.ck` owns FLOOR's
    entry-guard leftover not-yet (entry-guard-wraps-functions / entry-tests-before-body / result-check-at-answer / surprise-go-on-notes); emit refuses; `form.entry-guard`
    answers `entry-guard-gap-held`. Known by running: `ground/entry-guard-gap.ck` (17 meaning yeses).
    the call or the tail jump (`base.values-in`, `base.keeps-in`, `base.passes-in`, fewer than seven). Not done: a loop's
    values stay in frame places across rounds (an argument is loaded at each use), the prime is built each round, one `cbnz` of
    Builder 388 (Cursor, 2026-12-08): kind-observe gap. `form/kind-observe.ck` owns FLOOR's
    kind-observe leftover not-yet (observe-rebinds-from-outside / note-arg-and-answer-kinds / owed-params-paid-in-run / methods-not-bound-by-name); emit refuses; `form.kind-observe`
    answers `kind-observe-gap-held`. Known by running: `ground/kind-observe-gap.ck` (17 meaning yeses).
    the status a round.     Builder 152 (Cursor, 2026-12-08): `form/claim-loop.ck` owns that gap as Form (`nums.load-search`):
    parts name loop-values-in-frame-places / arg-loaded-each-use / prime-built-each-round /
    Builder 390 (Cursor, 2026-12-08): ts-runtime gap. `form/ts-runtime.ck` owns FLOOR's
    ts-runtime leftover not-yet (runtime-writes-form-ts / deno-check-error-budget / any-kinds-counted-not-rising / seven-modules-fail-load); emit refuses; `form.ts-runtime`
    answers `ts-runtime-gap-held`. Known by running: `ground/ts-runtime-gap.ck` (17 meaning yeses).
    one-cbnz-status-round; `claim-loop-emit` refuses with `refuse-not-yet`; `form.claim-loop`
    answers `claim-loop-gap-held`. Loop registers, hoisted prime and tighter branch are not
    Builder 392 (Cursor, 2026-12-08): ts-siblings gap. `form/ts-siblings.ck` owns FLOOR's
    ts-siblings leftover not-yet (module-import-from-siblings / runtime-brings-from-nodes / fourteen-modules-load-deno / deno-check-28-error-budget); emit refuses; `form.ts-siblings`
    answers `ts-siblings-gap-held`. Known by running: `ground/ts-siblings-gap.ck` (17 meaning yeses).
    written. Known by running: `ground/claim-loop-gap.ck` (17 meaning yeses).
Held by `claim-sweep` in `ground/code-on-nodes.ck`: what `base.floor` makes (the chooser's code, as
    Builder 394 (Cursor, 2026-12-08): ts-encoder gap. `form/ts-encoder.ck` owns FLOOR's
    ts-encoder leftover not-yet (independent-encoder-resolver-agree / alphabet-edges-and-scalars / 11988-cases-none-differ / nine-modules-no-ref-answers); emit refuses; `form.ts-encoder`
    answers `ts-encoder-gap-held`. Known by running: `ground/ts-encoder-gap.ck` (17 meaning yeses).
    `keep.ck` attaches it) against the walker on 27 shapes of those places (compares of atoms, constants at 4,095 and 4,096, a
    shift by 63, by 64 and by an argument, a mask that is no run of ones, a chain deeper than the registers, swapped and
    Builder 396 (Cursor, 2026-12-08): go-runtime gap. `form/go-runtime.ck` owns FLOOR's
    go-runtime leftover not-yet (lang-go-rows-and-runtime-prefix / runtime-go-writes-form-go / 11996-cases-none-differ / wrong-programs-found-build-clean); emit refuses; `form.go-runtime`
    answers `go-runtime-gap-held`. Known by running: `ground/go-runtime-gap.ck` (17 meaning yeses).
    permuted tail-call arguments, a non-flat argument, callees of six and seven arguments) and on the 11 shapes of the lean sweep,
    each over 8 x 8 x 6 inputs: 10,368 and 4,224 cases, 0 differ (the shapes that decline are answered by the walker); `lean-sweep` over
    Builder 398 (Cursor, 2026-12-08): rust-runtime gap. `form/rust-runtime.ck` owns FLOOR's
    rust-runtime leftover not-yet (lang-rust-rows-and-runtime-prefix / runtime-rust-writes-form-rs / 11996-cases-none-differ / wrong-programs-found-build-clean); emit refuses; `form.rust-runtime`
    answers `rust-runtime-gap-held`. Known by running: `ground/rust-runtime-gap.ck` (17 meaning yeses).
    the 27: 9,984 cases, 0 differ. Planted: two argument places of the tail call swapped in `base.keeps-in` gave 168 and 488
    differing cases (that file needs `make header` first: a file the seed does not vouch for declines every case). What it is worth
    Builder 400 (Cursor, 2026-12-08): layer-thunk gap. `form/layer-thunk.ck` owns FLOOR's
    layer-thunk leftover not-yet (install-as-layer-thunk / three-langs-mark-run-seal / java-layer-faults-name / bml-block-no-by-name-row); emit refuses; `form.layer-thunk`
    answers `layer-thunk-gap-held`. Known by running: `ground/layer-thunk-gap.ck` (17 meaning yeses).
    in the flows, by `sample` at 1 ms on the third run of a fresh folder (the worker thread): the Java render 87 of 278 samples in
    kept code, the rest `serve` 77, `mk` 62, `byid` 28, `reclaim` 15; the kind check 170 of 1,154 (15 %), `serve` 183, `mk` 139,
    Builder 402 (Cursor, 2026-12-08): independent-evaluate gap. `form/independent-evaluate.ck` owns FLOOR's
    independent-evaluate leftover not-yet (evaluate-package-every-language / walker-machine-as-nodes / ts-go-rust-byte-for-byte / independent-deep-million-frames); emit refuses; `form.independent-evaluate`
    answers `independent-evaluate-gap-held`. Known by running: `ground/independent-evaluate-gap.ck` (17 meaning yeses).
    `walk` 99 (it still walks 20.8 M steps in its third run, with 2.08 M entries into code and 104 falls), `reclaim` 63. The
    claim run is the dear one: the Java render's second run is 198 G and 8.4 s, 2.3 s of them in code, the rest the walker
    Builder 404 (Cursor, 2026-12-08): surface-word gap. `form/surface-word.ck` owns FLOOR's
    surface-word leftover not-yet (surface-lazy-lowers-in-place / no-row-faults-at-once / surface-fits-and-headed / surfacearity-wrong-planted); emit refuses; `form.surface-word`
    answers `surface-word-gap-held`. Known by running: `ground/surface-word-gap.ck` (17 meaning yeses).
    compiling (`walk`, `mk`, `bound`, `stands`). Instructions of three runs in a fresh folder, two rounds, the same to the digit
    between rounds (the tree at aeed85a, then this tree with Cursor's builders 69 to 71 in it): the Java render 189.870, 197.802,
    Builder 406 (Cursor, 2026-12-08): between-evaluator gap. `form/between-evaluator.ck` owns FLOOR's
    between-evaluator leftover not-yet (unbound-faults-as-walker / kind-entry-by-coordinate / data-entry-ladder-not-rows / planted-wrong-reason-langs); emit refuses; `form.between-evaluator`
    answers `between-evaluator-gap-held`. Known by running: `ground/between-evaluator-gap.ck` (17 meaning yeses).
    12.108 G to 188.684, 202.909, 12.087; the kind check 162.978, 203.336, 39.245 to 163.096, 208.660, 39.291; the reader 19.431,
    18.254, 52.509 to 19.446, 18.268, 52.400. The third run did not move beyond 0.2 %; the claim run costs 2 to 3 % more, which
    Builder 408 (Cursor, 2026-12-08): fresh-grader gap. `form/fresh-grader.ck` owns FLOOR's
    fresh-grader leftover not-yet (fresh-grader-unread / write-offer-langs-missing / rust-part-from-clone / grade-table-stale); emit refuses; `form.fresh-grader`
    answers `fresh-grader-gap-held`. Known by running: `ground/fresh-grader-gap.ck` (17 meaning yeses).
    is the compiler compiling itself (its source is 2.8 % larger). So a better form in kept code reaches a third of a run at
    most in these flows; where the time goes is the runtime's own operations and the compile walked. The row of the lean
    Builder 410 (Cursor, 2026-12-08): compiler-brief gap. `form/compiler-brief.ck` owns FLOOR's
    compiler-brief leftover not-yet (brief-plan-rest-unmade / seed-recompile-leaves-each-start / cold-first-compile-2-4s / warm-image-after-10ms); emit refuses; `form.compiler-brief`
    answers `compiler-brief-gap-held`. Known by running: `ground/compiler-brief-gap.ck` (17 meaning yeses).
    tier stays at 40 M steps: against this default lean saves 6.5 instructions a round of the hash loop, 3.3 a step where it
    saved 25, a lean attempt costs 90 M on the hash and 0.42 G on the Java's recipes, so it repays after 27 M and 127 M steps of
    Builder 412 (Cursor, 2026-12-08): bench-hold gap. `form/bench-hold.ck` owns FLOOR's
    bench-hold leftover not-yet (round-counts-unheld / walker-c-count-unpinned / header-plant-misses-leaf / step-cost-rows-missing); emit refuses; `form.bench-hold`
    answers `bench-hold-gap-held`. Known by running: `ground/bench-hold-gap.ck` (17 meaning yeses).
    later heat. A row that is a price by the size of the recipe (steps per node of it) would say that; not built. The tiers as they
    stand, by the ledger's steps of a root: walked (9,340 instructions a round of the hash loop) below the claim; the stack
    Builder 414 (Cursor, 2026-12-08): falls-arg gap. `form/falls-arg.ck` owns FLOOR's
    falls-arg leftover not-yet (emit-moved-in-rebuilds-arg / emit-argn-zero-mismatch / walk-ret-span-falls / literal-args-ten-fall); emit refuses; `form.falls-arg`
    answers `falls-arg-gap-held`. Known by running: `ground/falls-arg-gap.ck` (17 meaning yeses).
    emitter's form from the claim (26); the lean form at 40 M steps when the root is pure (15 to 16).
    Builder 160 (Cursor, 2026-12-08): `form/recipe-price.ck` owns that gap as Form (`nums.load-search`):
    Builder 416 (Cursor, 2026-12-08): sample-128 gap. `form/sample-128.ck` owns FLOOR's
    sample-128 leftover not-yet (sample-states-cap-128 / not-every-return-restore / sampler-frames-in-copy / answer-only-leaf-compare); emit refuses; `form.sample-128`
    answers `sample-128-gap-held`. Known by running: `ground/sample-128-gap.ck` (17 meaning yeses).
    Builder 418 (Cursor, 2026-12-08): reg-pairs gap. `form/reg-pairs.ck` owns FLOOR's
    reg-pairs leftover not-yet (nine-reg-pairs-saved / lean-hash-byte-loop / word-wise-hash-missing / marks-commit-still-c); emit refuses; `form.reg-pairs`
    answers `reg-pairs-gap-held`. Known by running: `ground/reg-pairs-gap.ck` (17 meaning yeses).
    parts name no-price-by-recipe-size / steps-per-node-unpriced / lean-repay-by-guess /
    tier-row-fixed-40m; `recipe-price-emit` refuses with `refuse-not-yet`; `form.recipe-price`
    Builder 420 (Cursor, 2026-12-08): folder-heat gap. `form/folder-heat.ck` owns FLOOR's
    folder-heat leftover not-yet (stage-compiles-by-lacking-rows / delivery-1s-walk-skew / reader-third-run-blowup / compiler-at-446th); emit refuses; `form.folder-heat`
    answers `folder-heat-gap-held`. Known by running: `ground/folder-heat-gap.ck` (17 meaning yeses).
    answers `recipe-price-gap-held`. Price row by recipe size, steps-per-node price and
    repay-from-price are not written. Known by running: `ground/recipe-price-gap.ck` (17 meaning yeses).
    Builder 422 (Cursor, 2026-12-08): fail-count gap. `form/fail-count.ck` owns FLOOR's
    fail-count leftover not-yet (empty-reclaim-dominates / rise-opening-cutto-hot / find-vs-commit-cycles / kind-check-form-7-35pct); emit refuses; `form.fail-count`
    answers `fail-count-gap-held`. Known by running: `ground/fail-count-gap.ck` (17 meaning yeses).
  - The compiled find against the C's, by instructions retired per node (the Claude builder 74, 2026-12-07; ck.c stays at 2,991;
    a scratch copy of ck.c timed `hash` and `found` over the settled table of the same 112,000-node image, 243 a node at 27 bytes
    Builder 424 (Cursor, 2026-12-08): member-flow gap. `form/member-flow.ck` owns FLOOR's
    member-flow leftover not-yet (member-flows-uncounted / page-marks-still-static / pend-code-statics / c-2998-unmoved); emit refuses; `form.member-flow`
    answers `member-flow-gap-held`. Known by running: `ground/member-flow-gap.ck` (17 meaning yeses).
    a node; one reading of it, the compiled tiers three or more). The stack emitter's `base.area?` took a load from a substrate area
    (the settled index, the lanes, `shared-*`, the substrate head) to the host's `serve`, which boxes each int through `mki` and `mk`:
    Builder 426 (Cursor, 2026-12-08): probe-loop gap. `form/probe-loop.ck` owns FLOOR's
    probe-loop leftover not-yet (loop-needs-ck-no-boot / walked-17k-per-element / compile-pass-to-75g / area-unmoved-this-step); emit refuses; `form.probe-loop`
    answers `probe-loop-gap-held`. Known by running: `ground/probe-loop-gap.ck` (17 meaning yeses).
    the chooser's tier of the find was about 39,500 a node and made two nodes a find. It now loads them inline (3,885 a node), and
    `ground/code-on-nodes.ck` holds `area-shapes`, 14 shapes over those areas against the walker, pinned `(5376 0)`. `store.mixed8`,
    Builder 428 (Cursor, 2026-12-08): page-doors gap. `form/page-doors.ck` owns FLOOR's
    page-doors leftover not-yet (memcpy-door-untried / mmap-door-untried / pages-by-megabyte / eighth-reg-ask-ready); emit refuses; `form.page-doors`
    answers `page-doors-gap-held`. Known by running: `ground/page-doors-gap.ck` (17 meaning yeses).
    eight unrolled steps of the hash with the prime in a `let`, is the word `store.leaf-hash` and `store.kid-hash` call: the hash of 32
    bytes 916 to about 510 plain, 517 to about 360 lean, 966 to about 555 stack. Now a node costs: plain 2,452, lean 2,216, stack
    3,654, that is 10, 9 and 15 times the C's. Not near 2x to 3x, so marks and commit stay in C. What would move it, from an
    instruction trace of the stack tier's find of one node (3,000 instructions, 30 calls of 23 functions): a call costs 50 (34 of
    Builder 432 (Cursor, 2026-12-08): entry-rest gap. `form/entry-rest.ck` owns FLOOR's
    entry-rest leftover not-yet (java-write-probe-flat / same-bytes-three-rounds / cell-leaf-one-line-only / emitter-still-missing); emit refuses; `form.entry-rest`
    answers `entry-rest-gap-held`. Known by running: `ground/entry-rest-gap.ck` (17 meaning yeses).
    prologue, 10 of epilogue), about half of it; a tiny accessor such as `store.own-cap` costs 67 and 22 of those is the constant sum
    `144 + 3 * 48 + 40` done at run time with its overflow status, because `emit.placed` leaves a body of constants unfolded; an
    Builder 434 (Cursor, 2026-12-08): layout-rest gap. `form/layout-rest.ck` owns FLOOR's
    layout-rest leftover not-yet (status-rows-from-46-c-lines / plus-two-3461m-delta / plan-by-area-replaced / entry-cost-blocks-large-area); emit refuses; `form.layout-rest`
    answers `layout-rest-gap-held`. Known by running: `ground/layout-rest-gap.ck` (17 meaning yeses).
    area load is 18. Writing the accessors in by hand and folding the constants gave 2,849 stack, 1,894 lean, 2,131 plain, so a call
    inliner and a constant fold in `emit.placed` are worth about a fifth to a quarter, and cutting the save of nine register pairs on
    Builder 436 (Cursor, 2026-12-08): door-rest gap. `form/door-rest.ck` owns FLOOR's
    door-rest leftover not-yet (door-stands-no-c-line / memory-area-zero-address / peek-poke-unneeded / doors-table-20-of-32); emit refuses; `form.door-rest`
    answers `door-rest-gap-held`. Known by running: `ground/door-rest-gap.ck` (17 meaning yeses).
    a call between kept functions is the next half. The lean hash loop is 16 instructions a byte where the C's is 4; a word-wise hash
    would speed the C's up as well. Not built: the inliner, the fold, a slimmer prologue; lean takes no `store`, so marks and commit
    Builder 438 (Cursor, 2026-12-08): leaf-rest gap. `form/leaf-rest.ck` owns FLOOR's
    leaf-rest leftover not-yet (ask-nothing-253m-both / flows-under-0.05pct / delivery-clock-parity / ledger-files-agree-side-by-side); emit refuses; `form.leaf-rest`
    answers `leaf-rest-gap-held`. Known by running: `ground/leaf-rest-gap.ck` (17 meaning yeses).
    cannot use it. Builder 130 (Cursor, 2026-12-08): `form/lean-rest.ck` owns that gap as Form
    (`nums.load-search`): parts name inliner-not-built / const-fold-not-built /
    Builder 440 (Cursor, 2026-12-08): sweep-rest gap. `form/sweep-rest.ck` owns FLOOR's
    sweep-rest leftover not-yet (row-costs-0.14m-through-door / library-start-8.9m / attach-7.4m-name-lookup / cost-in-library-not-rows); emit refuses; `form.sweep-rest`
    answers `sweep-rest-gap-held`. Known by running: `ground/sweep-rest-gap.ck` (17 meaning yeses).
    slimmer-prologue-missing / lean-no-store; `lean-rest-emit` refuses with `refuse-not-yet`;
    `form.lean-rest` answers `lean-rest-gap-held`. Inline accessors, fold of placed constants and
    Builder 442 (Cursor, 2026-12-08): start-phase gap. `form/start-phase.ck` owns FLOOR's
    start-phase leftover not-yet (image-enter-17k-median / chooser-two-thirds-first-run / start-files-150m-dozen / unbound-loops-43m-third); emit refuses; `form.start-phase`
    answers `start-phase-gap-held`. Known by running: `ground/start-phase-gap.ck` (17 meaning yeses).
    a slimmer kept prologue are not written. Known by running: `ground/lean-rest-gap.ck`
    (17 meaning yeses).
    Builder 444 (Cursor, 2026-12-08): start-rest gap. `form/start-rest.ck` owns FLOOR's
    start-rest leftover not-yet (none-claims-79-75-75s / fewest-steps-1000-to-200 / steady-clock-not-walked / save-cost-8ms-unchanged); emit refuses; `form.start-rest`
    answers `start-rest-gap-held`. Known by running: `ground/start-rest-gap.ck` (17 meaning yeses).
    Builder 418 (Cursor, 2026-12-08): `form/reg-pairs.ck` owns that gap as Form (`nums.load-search`):
    parts name nine-reg-pairs-saved / lean-hash-byte-loop / word-wise-hash-missing /
    Builder 446 (Cursor, 2026-12-08): folder-rest gap. `form/folder-rest.ck` owns FLOOR's
    folder-rest leftover not-yet (old-key-stage-recipes-only / old-key-stage-groups-attach / image-folder-240-of-256mb / longest-unused-image-drop); emit refuses; `form.folder-rest`
    answers `folder-rest-gap-held`. Known by running: `ground/folder-rest-gap.ck` (17 meaning yeses).
    marks-commit-still-c; `reg-pairs-emit` refuses with `refuse-not-yet`; `form.reg-pairs`
    answers `reg-pairs-gap-held`. Cutting nine register-pair saves, a word-wise lean hash, and bringing find near the C so marks and commit can leave C beyond the lean-rest hold into Form is not written. Known by running:
    `ground/reg-pairs-gap.ck` (17 meaning yeses).
  - The compiled find by time, and what moved it (the Claude builder 76, 2026-12-08; ck.c stays at 3,041). Builder 74 counted
    instructions and found ten times the C's. Time says less: the C's hash is one chain of multiplies, each waiting for the one before
    it (about 4 cycles a byte), and the compiled code's extra instructions run beside that wait (5 to 6 instructions a cycle). Known
    by running: builder 74's probe again, timed by the process's own `(clock)` around 5 passes and around 1, the difference over 4
    passes, a warm folder, about 150,000 nodes, the loop of `store.content-of` and `store.finds-from` included; the tree before and the
    tree after taken in turn, 7 rounds; against a scratch copy of `ck.c` (not kept) that runs `hash` and `found` over the same first
    150,000 nodes, 3 passes, 31.3 ns a node (spread 0.5), its hash alone 20.2. Median ns a node, and the range:
    | tier | before | after | instructions a node, before and after |
    | --- | --- | --- | --- |
    | lean | 86.3 (83.7 to 88.7) | 75.0 (74.4 to 79.9) | 2,055 and 1,752 |
    | plain | 104.7 (103.3 to 115.6) | 94.5 (91.7 to 103.0) | 2,342 and 2,037 |
    | stack | 152.2 (150.1 to 163.4) | 120.0 (117.1 to 122.0) | 3,557 and 2,712 |
    The loop alone is 4.7 ns in lean and plain and 9.1 in stack (the same probe with the find replaced by an addition). Without it the
    lean find is 2.2 times the C's, plain 2.9, stack 3.5 (2.6, 3.2 and 4.6 before). The hash alone through the same loop: lean 30.3
    against the C's 20.2, 1.5 times; so what is left of the gap is the rest of the find, the probe and the compare: lean 40 ns
    against the C's 11, 3.6 times. By instructions that is still seven times, and the page's earlier "not near 2x to 3x" holds only
    for instructions.
    What moved it: `emit.folded` (`form/baseline.aarch64.ck`, beside `emit.placed`, which stays as it was for the other six files that
    use it) does what `emit.placed` does, folds arithmetic of constants, and puts the body of a small callee in place of a call to it:
    a callee of at most 24 nodes whose body is only arithmetic, bit operations and loads, each parameter used, and used twice only
    when the argument at that place is a number or a parameter. `form/store.ck` takes it, binds its accessors (`store.nn`, `store.sw`,
    `store.own-cap`, `store.settled-cap`, `store.kids-of`, `store.lane-word`, `store.settled-place`) before their users, and counts
    the bits of a width in six steps and not in a loop. `ground/code-on-nodes.ck` holds `fold-shapes`: 27 shapes over 384 argument
    triples, the walker on `emit.placed` of each against the walker, the plain tier and the stack tier on `emit.folded` of each,
    pinned `(10368 0 0 0)` and the set of shapes it changes, so a callee with an `if`, a parameter used twice with a computed argument,
    a parameter not used, a recursive one and a call with too few arguments are shown to stay calls.
    Not there: the compile tiers' own inliner takes no callee with an `if` or a `let` (`store.settled?`, `store.look`, `store.own`,
    `store.other`, `store.alone`, `store.table` stay calls of about 50 instructions each); the prologue still saves nine register
    pairs; `store.mixed8` stays a call (its body is past 63 nodes); marks and commit are still C. The find now sits at the distance the
    sources give a one-pass tier from C, so it is no longer what holds them in C. What does: the walker calls `hash`, `found` and `make`
    for each node it makes, and a call from C into code is an entry of its own (builder 56 measured it); `commit` and `marks` walk
    by pointer and by id in a lone process and forward through `publish` in a member, and a Form copy has to agree with the C in both,
    over what a member meets, before the C's lines can go. `form/lean-rest.ck`'s first two parts (inliner-not-built,
    const-fold-not-built) are half true now: a source-level inliner and fold exist for the store.
  - The folder-level rule (decided, not built): builder 70's 3.4 s of compile in the Java render and the stage's weight are
    one-time costs that the folder-level rule would move only if the row is read per folder; with the stack emitter now 2.5
    times better at the claim, the walker rows above it cost less to skip, so the rule's gain shrinks and the hunk in
    Builder 452 (Cursor, 2026-12-08): undecided-rest gap. `form/undecided-rest.ck` owns FLOOR's
    undecided-rest leftover not-yet (files-without-a-row-query / node-files-not-stored-query / planted-kinds-named-in-check / inventory-counts-by-kind); emit refuses; `form.undecided-rest`
    answers `undecided-rest-gap-held`. Known by running: `ground/undecided-rest-gap.ck` (17 meaning yeses).
    `walked_choose` stays out until the four programs above are green and it can be run against them. A rule as a row Form
    reads is possible (the ledger leaf already reads rows); it was not tried. Builder 131 (Cursor, 2026-12-08):
    Builder 454 (Cursor, 2026-12-08): helper-rest gap. `form/helper-rest.ck` owns FLOOR's
    helper-rest leftover not-yet (mint-next-below-2-20 / mint-dedupe-twice-words / replace-refuse-multi-old / words-lacking-and-twice-asks); emit refuses; `form.helper-rest`
    answers `helper-rest-gap-held`. Known by running: `ground/helper-rest-gap.ck` (17 meaning yeses).
    `form/folder-rule.ck` owns that gap as Form (`nums.load-search`): parts name folder-rule-not-built /
    walked-choose-hunk-out / row-per-folder-unread / four-programs-ungreen; `folder-rule-emit` refuses with
    Builder 456 (Cursor, 2026-12-08): ask-nodes gap. `form/ask-nodes.ck` owns FLOOR's
    ask-nodes leftover not-yet (query-package-in-form / make-ask-save-queries / reflect-on-blueprint-recipe / emit-instance-and-written); emit refuses; `form.ask-nodes`
    answers `ask-nodes-gap-held`. Known by running: `ground/ask-nodes-gap.ck` (17 meaning yeses).
    `refuse-not-yet`; `form.folder-rule` answers `folder-rule-gap-held`. Folder-row read, choose hunk in and
    programs-green-first are not written. Known by running: `ground/folder-rule-gap.ck` (17 meaning yeses).
    Builder 458 (Cursor, 2026-12-08): seeing gap. `form/seeing.ck` owns FLOOR's
    seeing leftover not-yet (region-describes-itself / framebuffer-as-profiler / being-seen-costs-little / layout-does-not-follow-allowance); emit refuses; `form.seeing`
    answers `seeing-gap-held`. Known by running: `ground/seeing-gap.ck` (17 meaning yeses).
  - The folder-level rule for the compiler, tried and not pushed (builder 70, branch `b70-folder-rule`): `walked.stage-compiles`
    taken by the steps of every row the start lacks code for (`folder`, fresh or compiled, in the chooser, no C) against the row,
    Builder 460 (Cursor, 2026-12-08): seeing-rest gap. `form/seeing-rest.ck` owns FLOOR's
    seeing-rest leftover not-yet (one-allowance-covers-runtime / stack-executable-count-toward / live-check-recovers-32mib / named-run-readable-after-exit); emit refuses; `form.seeing-rest`
    answers `seeing-rest-gap-held`. Known by running: `ground/seeing-rest-gap.ck` (17 meaning yeses).
    in place of the claim's fresh heat. At 1 s: the delivery flow walks 695, 162 and 151 M steps (841, 316, 172; clock 57, 38, 37 s
    against 59, 41, 37) and the reader's third run 162.6 G and 209.9 M steps in place of 58.5 G and 71.8 M, once (the reader's
    Builder 462 (Cursor, 2026-12-08): writing gap. `form/writing.ck` owns FLOOR's
    writing leftover not-yet (lens-reads-own-definition / names-lie-beside-nodes / objects-share-ancestor-shape / slot-outside-view-refused); emit refuses; `form.writing`
    answers `writing-gap-held`. Known by running: `ground/writing-gap.ck` (17 meaning yeses).
    ledger holds 51.5 M steps, 2.06 s at 40 ns); at 2.5 s the reader, Java and kind check are unchanged and the delivery flow
    walks 996, 189 and 143 M (the compiler is compiled at the 446th process, after the heat has gone to later chooser runs: +155 M
    Builder 464 (Cursor, 2026-12-08): writing-rest gap. `form/writing-rest.ck` owns FLOOR's
    writing-rest leftover not-yet (lazy-bound-handed-answers / step-in-activation-of-computed / emitter-trusted-own-name / all-drops-nothing-undoes); emit refuses; `form.writing-rest`
    answers `writing-rest-gap-held`. Known by running: `ground/writing-rest-gap.ck` (17 meaning yeses).
    in the first run, which is the run `make check-full` makes). The reader's whole ledger at its claim (51.5 M steps, 2.06 s) is
    as much as the delivery flow's processes had walked by the 55th of them (51.8 M), so no sum of steps tells them
    Builder 466 (Cursor, 2026-12-08): model-continue gap. `form/model-continue.ck` owns FLOOR's
    model-continue leftover not-yet (small-model-continues-tool-result / categorical-check-image-nine / separate-process-reads-fitted / sibling-continuation-fails-compare); emit refuses; `form.model-continue`
    answers `model-continue-gap-held`. Known by running: `ground/model-continue-gap.ck` (17 meaning yeses).
    apart; a count of the starts that have handed over (21 in the delivery flow, 1 in the reader) would, and the ledger holds it
    but the chooser is not given it (one more number in the call `walked_choose` makes, an edit of lines that are there). That is a decision for Urs and the
    Builder 468 (Cursor, 2026-12-08): local-gguf gap. `form/local-gguf.ck` owns FLOOR's
    local-gguf leftover not-yet (local-gguf-translation-defaults-27b / nums-follows-prior-review-delivery / four-fresh-both-cells-accept-27b / three-3b-changed-route-corrected); emit refuses; `form.local-gguf`
    answers `local-gguf-gap-held`. Known by running: `ground/local-gguf-gap.ck` (17 meaning yeses).
    next builder; the row stays at 5 s on the claim's own heat.
    Builder 252 (Cursor, 2026-12-08): `form/chooser-count.ck` owns that gap as Form (`nums.load-search`):
    Builder 470 (Cursor, 2026-12-08): two-langs gap. `form/two-langs.ck` owns FLOOR's
    two-langs leftover not-yet (numeric-conversation-two-languages / five-contexts-restore-encoder-bytes / ten-id-fr-decodes-match-tokens / keep-turns-separate-recover-omitted); emit refuses; `form.two-langs`
    answers `two-langs-gap-held`. Known by running: `ground/two-langs-gap.ck` (17 meaning yeses).
    parts name starts-handoff-count-unread / no-sum-of-steps-apart / walked-choose-missing-arg /
    row-stays-at-5s; `chooser-count-emit` refuses with `refuse-not-yet`; `form.chooser-count`
    Builder 472 (Cursor, 2026-12-08): sanskrit-embed gap. `form/sanskrit-embed.ck` owns FLOOR's
    sanskrit-embed leftover not-yet (structured-meanings-predict-sanskrit-embed / local-3b-training-vectors-giving-fruit / fitted-encoder-retrieves-withheld-orders / open-text-gguf-one-of-seven-match); emit refuses; `form.sanskrit-embed`
    answers `sanskrit-embed-gap-held`. Known by running: `ground/sanskrit-embed-gap.ck` (17 meaning yeses).
    Builder 474 (Cursor, 2026-12-08): sep-readings gap. `form/sep-readings.ck` owns FLOOR's
    sep-readings leftover not-yet (separate-local-readings-check-translated / passage-isolation-observation-both-ways / controlled-refusal-reversal-detected / cross-turn-reader-offline-verifier-hold); emit refuses; `form.sep-readings`
    answers `sep-readings-gap-held`. Known by running: `ground/sep-readings-gap.ck` (17 meaning yeses).
    Builder 476 (Cursor, 2026-12-08): graph-links gap. `form/graph-links.ck` owns FLOOR's
    graph-links leftover not-yet (local-model-follow-permitted-graph-links / four-fresh-questions-choose-links / full-two-link-neighborhood-three-facts / fourth-fact-unavailable-both-cells); emit refuses; `form.graph-links`
    answers `graph-links-gap-held`. Known by running: `ground/graph-links-gap.ck` (17 meaning yeses).
    Builder 478 (Cursor, 2026-12-08): cross-lang gap. `form/cross-lang.ck` owns FLOOR's
    cross-lang leftover not-yet (cross-language-discovery-replay-challenge / local-3b-sixteen-of-twenty-equivalent-pairs / complete-set-matched-one-reference / combine-studies-sixty-five-disagreements); emit refuses; `form.cross-lang`
    answers `cross-lang-gap-held`. Known by running: `ground/cross-lang-gap.ck` (17 meaning yeses).
    Builder 480 (Cursor, 2026-12-08): two-voices gap. `form/two-voices.ck` owns FLOOR's
    two-voices leftover not-yet (two-voices-share-authored-event / cup-passes-rani-to-mira-roles / witnessed-gesture-motives-attributed / local-3b-greeting-replay-verify); emit refuses; `form.two-voices`
    answers `two-voices-gap-held`. Known by running: `ground/two-voices-gap.ck` (17 meaning yeses).
    Builder 482 (Cursor, 2026-12-08): skt-recipe gap. `form/skt-recipe.ck` owns FLOOR's
    skt-recipe leftover not-yet (sanskrit-word-runs-contextual-recipe / attributed-turn-speaker-addressee-place-day / tomorrow-missing-day-keeps-spelling / quoted-speaker-day-plus-one); emit refuses; `form.skt-recipe`
    answers `skt-recipe-gap-held`. Known by running: `ground/skt-recipe-gap.ck` (17 meaning yeses).
    Builder 484 (Cursor, 2026-12-08): bilingual-grant gap. `form/bilingual-grant.ck` owns FLOOR's
    bilingual-grant leftover not-yet (bilingual-reading-shared-exact-grant / we-may-share-four-readings / exclusive-kami-boleh-berbagi-stream / sibling-writer-claim-caught); emit refuses; `form.bilingual-grant`
    answers `bilingual-grant-gap-held`. Known by running: `ground/bilingual-grant-gap.ck` (17 meaning yeses).
    Builder 486 (Cursor, 2026-12-08): local-inbox gap. `form/local-inbox.ck` owns FLOOR's
    local-inbox leftover not-yet (two-local-roles-disagree-authorized-letter / inclusive-listener-exclusive-speaker / publish-after-owner-grant-invite / race-one-accept-seven-replay); emit refuses; `form.local-inbox`
    answers `local-inbox-gap-held`. Known by running: `ground/local-inbox-gap.ck` (17 meaning yeses).
    Builder 488 (Cursor, 2026-12-08): recv-broker gap. `form/recv-broker.ck` owns FLOOR's
    recv-broker leftover not-yet (receiving-broker-attest-across-machines / linux-guest-signed-invitation / signed-grant-137-byte-letter / macos-verified-591-byte-receipt); emit refuses; `form.recv-broker`
    answers `recv-broker-gap-held`. Known by running: `ground/recv-broker-gap.ck` (17 meaning yeses).
    answers `chooser-count-gap-held`. Passing the handoff count into `walked_choose` and deciding
    the row with that flow apart are not written. Known by running:
    Builder 490 (Cursor, 2026-12-08): broker-knows gap. `form/broker-knows.ck` owns FLOOR's
    broker-knows leftover not-yet (broker-knows-depends-on-controls-reached / withdrawal-refused-disconnected-peer-delivery / highest-observed-time-stopped-rollback / witness-retained-latest-revisions-stopped-superseded); emit refuses; `form.broker-knows`
    answers `broker-knows-gap-held`. Known by running: `ground/broker-knows-gap.ck` (17 meaning yeses).
    `ground/chooser-count-gap.ck` (17 meaning yeses).
    Builder 420 (Cursor, 2026-12-08): `form/folder-heat.ck` owns that gap as Form (`nums.load-search`):
    Builder 492 (Cursor, 2026-12-08): seed-train gap. `form/seed-train.ck` owns FLOOR's
    seed-train leftover not-yet (seed-trains-own-causal-language-model / eighteen-sentences-trained-15-token-model / six-withheld-adj-noun-verb-end-token / scalar-implementation-matched-fitted-weights); emit refuses; `form.seed-train`
    answers `seed-train-gap-held`. Known by running: `ground/seed-train-gap.ck` (17 meaning yeses).
    parts name stage-compiles-by-lacking-rows / delivery-1s-walk-skew / reader-third-run-blowup / compiler-at-446th; `folder-heat-emit` refuses with `refuse-not-yet`;
    `form.folder-heat` answers `folder-heat-gap-held`. Measuring folder heat apart from claim heat, passing handoff before cutting the row, and keeping claim heat until green beyond the chooser-count hold into Form is not written. Known by running:
    Builder 494 (Cursor, 2026-12-08): recipe-consume gap. `form/recipe-consume.ck` owns FLOOR's
    recipe-consume leftover not-yet (resident-3b-consumed-form-recipe-result / subtraction-token-20-to-22-changed-prediction / prediction-14-to-56012 / local-decoder-reproduced-seed-run-gguf); emit refuses; `form.recipe-consume`
    answers `recipe-consume-gap-held`. Known by running: `ground/recipe-consume-gap.ck` (17 meaning yeses).
    `ground/folder-heat-gap.ck` (17 meaning yeses).

    Builder 496 (Cursor, 2026-12-08): resident-states gap. `form/resident-states.ck` owns FLOOR's
    resident-states leftover not-yet (resident-3b-reads-texts-gives-final-state / eight-texts-one-position-eight-streams / next-token-and-3072-normed-final-state / llama-cpp-match-within-0-05-nearer-own); emit refuses; `form.resident-states`
    answers `resident-states-gap-held`. Known by running: `ground/resident-states-gap.ck` (17 meaning yeses).
  - Marks, reclaim, commit and adopt counted by running (marks study, 2026-12-07; a scratch copy of `ck.c` with a counter at the
    start of each function and `mach_absolute_time` around `reclaim` and `commit`, never kept; one executable, the last of three
    Builder 498 (Cursor, 2026-12-08): tone-stance gap. `form/tone-stance.ck` owns FLOOR's
    tone-stance leftover not-yet (text-stance-currents-from-model-states / tone-stance-learns-anchor-directions / tone-states-with-over-away-under / tone-currents-eight-beside-plain-telling); emit refuses; `form.tone-stance`
    answers `tone-stance-gap-held`. Known by running: `ground/tone-stance-gap.ck` (17 meaning yeses).
    runs in one warm image folder; the times are one run each at a load of 17 to 36 and a tick taken as 41.67 ns, the timer's own
    cost inside them, so read them to one digit). The Java render (`nums/write-text.ck` over `nums/instructions.ck` and
    Builder 500 (Cursor, 2026-12-08): tone-spectrum gap. `form/tone-spectrum.ck` owns FLOOR's
    tone-spectrum leftover not-yet (currents-held-against-whole-dictionary-gpu / tone-spectrum-logits-row-lookup-seeds / principal-axes-named-by-end-words / leave-out-stability-currents-apart-from-chance); emit refuses; `form.tone-spectrum`
    answers `tone-spectrum-gap-held`. Known by running: `ground/tone-spectrum-gap.ck` (17 meaning yeses).
    `nums/lang-java.ck`, 1.55 G instructions): `reclaim` 211,277 calls, 202,241 of them with no node made since the mark and 9,036
    with some (21,756 nodes since, 3,058 kept); `commit` 71 calls over 845 nodes; `adopt`, `forwarded`, `give_since`, `pend_asked`
    Builder 502 (Cursor, 2026-12-08): wrong-adapter gap. `form/wrong-adapter.ck` owns FLOOR's
    wrong-adapter leftover not-yet (better-token-loss-alone-selects-wrong-adapter / two-fitted-adapters-failed-both-owners / unchanged-model-codebook-owner-statement / sixteen-of-eighteen-fresh-pairs-succeeded); emit refuses; `form.wrong-adapter`
    answers `wrong-adapter-gap-held`. Known by running: `ground/wrong-adapter-gap.ck` (17 meaning yeses).
    none. The kind check (`nums/kind-check.ck` over the file list of `KIND_FILES`, 39.1 G): `reclaim` 2,966,936 (1,664,497 empty,
    1,302,439 with nodes: 3.37 M nodes since the mark, 1.85 M kept), `give_since` 1,223,163, `code_holds` 2,384,078, `pend_asked`
    Builder 504 (Cursor, 2026-12-08): teach-withhold gap. `form/teach-withhold.ck` owns FLOOR's
    teach-withhold leftover not-yet (owner-grants-teaching-withholds-fitted-artifact / consumer-needs-round-grant-compare-bytes / first-3b-grant-left-selection-empty-held-eval / false-claim-corrected-retained-original-wording); emit refuses; `form.teach-withhold`
    answers `teach-withhold-gap-held`. Known by running: `ground/teach-withhold-gap.ck` (17 meaning yeses).
    1,217,486 pushes and as many pops, `opening` 1,699,710, `cutto` 926,981, `rise` 330,930, `commit` 97 calls over 420,479 nodes,
    `adopt` none; in time the reclaims with nodes were 159 ms of 2.18 s (7.3 %, 122 ns a call), the empty ones 11 ms, `commit` 44 ms
    Builder 506 (Cursor, 2026-12-08): forecast-overturn gap. `form/forecast-overturn.ck` owns FLOOR's
    forecast-overturn leftover not-yet (observed-event-overturns-forecast-changes-next / instrument-contradicted-preferred-rule-seq-11 / fresh-process-retained-forecast-bytes-errors / next-reading-confirmed-newly-preferred-rule); emit refuses; `form.forecast-overturn`
    answers `forecast-overturn-gap-held`. Known by running: `ground/forecast-overturn-gap.ck` (17 meaning yeses).
    (2.0 %, 106 ns a node). The reader over `form/compile.aarch64.ck` (21.4 G): `reclaim` 3,010,162 (2,889,089 empty), `commit` 64
    calls over 5,053 nodes.     So: what is hot is the fail's giving back (`reclaim`, `rise`, `opening`, `cutto`, and in code
    Builder 508 (Cursor, 2026-12-08): spoken-turns gap. `form/spoken-turns.ck` owns FLOOR's
    spoken-turns leftover not-yet (recipient-assembled-two-spoken-turns-after-correction / withdraw-first-indonesian-offer-out-of-stream / both-roles-accepted-correction / pcm-transcription-english-and-corrected-indonesian); emit refuses; `form.spoken-turns`
    answers `spoken-turns-gap-held`. Known by running: `ground/spoken-turns-gap.ck` (17 meaning yeses).
    `give_since`, `code_holds`, `pend_asked`), millions a flow at about 100 ns each, where the compiled entry (a few dozen
    instructions by cell from C, 1,800 from walked code) is as large as the call; it stays C, and a Form version at 2x to 5x would
    Builder 510 (Cursor, 2026-12-08): graph-holds gap. `form/graph-holds.ck` owns FLOOR's
    graph-holds leftover not-yet (the-graph-holds / kg-check-reports-structural-errors-warnings / kg-check-reports-claims-review-state / sibling-experiments-are-behavioral-comparisons); emit refuses; `form.graph-holds`
    answers `graph-holds-gap-held`. Known by running: `ground/graph-holds-gap.ck` (17 meaning yeses).
    cost the kind check 7 to 35 %. `commit` is called once per step but its cost is per node (hash, erase, a probe of the settled
    table): the compiled find is 3,075 instructions a node against the C's about 330 cycles for all of commit's work, +4 % of the
    Builder 512 (Cursor, 2026-12-08): same-delivery gap. `form/same-delivery.ck` owns FLOOR's
    same-delivery leftover not-yet (same-delivery-and-evidence-boundaries / support-these-observed-runs / question-observation-table / thirteen-observed-run-rows); emit refuses; `form.same-delivery`
    answers `same-delivery-gap-held`. Known by running: `ground/same-delivery-gap.ck` (17 meaning yeses).
    kind check and +0.2 % of the Java render by instructions; it waits for the hash and not for the call.
    Builder 254 (Cursor, 2026-12-08): `form/fail-hot.ck` owns that gap as Form (`nums.load-search`):
    Builder 514 (Cursor, 2026-12-08): offer-cells gap. `form/offer-cells.ck` owns FLOOR's
    offer-cells leftover not-yet (offer-find-interested-cells / carry-learning-result-back / five-local-cells-path-advertisements / public-form-record-replay-fit); emit refuses; `form.offer-cells`
    answers `offer-cells-gap-held`. Known by running: `ground/offer-cells-gap.ck` (17 meaning yeses).
    parts name fail-give-back-stays-c / form-fail-path-2x-5x / commit-waits-for-hash /
    entry-cost-matches-call; `fail-hot-emit` refuses with `refuse-not-yet`; `form.fail-hot`
    Builder 516 (Cursor, 2026-12-08): restore-receiver gap. `form/restore-receiver.ck` owns FLOOR's
    restore-receiver leftover not-yet (restore-old-receiver / release-superseded-grant / time-only-witness-delivers / linux-guest-signed-arrival); emit refuses; `form.restore-receiver`
    answers `restore-receiver-gap-held`. Known by running: `ground/restore-receiver-gap.ck` (17 meaning yeses).
    answers `fail-hot-gap-held`. Form fail give-back that beats C and freeing commit from the
    hash wait are not written. Known by running: `ground/fail-hot-gap.ck` (17 meaning yeses).
    Builder 518 (Cursor, 2026-12-08): model-respect gap. `form/model-respect.ck` owns FLOOR's
    model-respect leftover not-yet (model-respect-evidence / model-respect-stop-request / local-3b-accepted-false-premise / hosted-identified-superseded-source); emit refuses; `form.model-respect`
    answers `model-respect-gap-held`. Known by running: `ground/model-respect-gap.ck` (17 meaning yeses).
    Builder 422 (Cursor, 2026-12-08): `form/fail-count.ck` owns that gap as Form (`nums.load-search`):
    parts name empty-reclaim-dominates / rise-opening-cutto-hot / find-vs-commit-cycles / kind-check-form-7-35pct; `fail-count-emit` refuses with `refuse-not-yet`;
    Builder 520 (Cursor, 2026-12-08): local-consumer gap. `form/local-consumer.ck` owns FLOOR's
    local-consumer leftover not-yet (locally-trained-reach-consumer / explicit-permission-grant / owned-model-zero-to-six / withdrawal-blocks-fresh-consumer); emit refuses; `form.local-consumer`
    answers `local-consumer-gap-held`. Known by running: `ground/local-consumer-gap.ck` (17 meaning yeses).
    `form.fail-count` answers `fail-count-gap-held`. Counting empty reclaims apart, cutting rise/opening/cutto on the fail path, and freeing commit from the find-cycle wait beyond the fail-hot hold into Form is not written. Known by running:
    `ground/fail-count-gap.ck` (17 meaning yeses).
    Builder 522 (Cursor, 2026-12-08): gauge-uncertainty gap. `form/gauge-uncertainty.ck` owns FLOOR's
    gauge-uncertainty leftover not-yet (gauge-reading-keeps-uncertainty / two-independent-readers-agree / eight-overlapping-windows / journal-retains-raw-values); emit refuses; `form.gauge-uncertainty`
    answers `gauge-uncertainty-gap-held`. Known by running: `ground/gauge-uncertainty-gap.ck` (17 meaning yeses).

    Builder 524 (Cursor, 2026-12-08): fitted-adapter gap. `form/fitted-adapter.ck` owns FLOOR's
    fitted-adapter leftover not-yet (fitted-adapter-improves-task / preserve-unrelated-behavior / bind-adapted-decision-caller / withdraw-grant-blocks-fresh-use); emit refuses; `form.fitted-adapter`
    answers `fitted-adapter-gap-held`. Known by running: `ground/fitted-adapter-gap.ck` (17 meaning yeses).
    `forwarded` (about 60 lines) ran in none of the three flows (member flows not counted); what holds them is state that C keeps in
    statics (`nd`, `kids`, `bytes`, `ids`, `stab`, `sidt`, `lanes`, `ln`, `lb`, `LS`, `sub`, `shared`, the page marks `tbits`,
    Builder 526 (Cursor, 2026-12-08): replace-key gap. `form/replace-key.ck` owns FLOOR's
    replace-key leftover not-yet (who-can-replace-lost-key / delegate-and-replacement-approve / elm-verifies-four-controls / fresh-consent-delivers-successor); emit refuses; `form.replace-key`
    answers `replace-key-gap-held`. Known by running: `ground/replace-key-gap.ck` (17 meaning yeses).
    `tbit[]`, `dense[]` that `forwarded`'s cell loop asks, `pend_now`, `pend_outer`, `pend_given`, `code_gathered`, `code_floor`,
    `code_frozen`), not speed: a Form version has nothing to read them by until they are rows of the region.
    Builder 528 (Cursor, 2026-12-08): recipient-pause gap. `form/recipient-pause.ck` owns FLOOR's
    recipient-pause leftover not-yet (recipient-pause-during-word / recover-from-lost-reply / paused-at-thirteen-thousand-frames / two-resumed-complete-bilingual); emit refuses; `form.recipient-pause`
    answers `recipient-pause-gap-held`. Known by running: `ground/recipient-pause-gap.ck` (17 meaning yeses).
    Builder 234 (Cursor, 2026-12-08): `form/adopt-rows.ck` owns that residual as Form (`nums.load-search`):
    parts name adopt-c-static / as-maker-c-static / forwarded-c-static / no-named-region-row; emit refuses;
    Builder 530 (Cursor, 2026-12-08): meaning-permission gap. `form/meaning-permission.ck` owns FLOOR's
    meaning-permission leftover not-yet (reader-mistake-meaning-for-permission / labels-private-until-frozen / native-specialist-predicted-permission / broker-requires-owner-signed-grant); emit refuses; `form.meaning-permission`
    answers `meaning-permission-gap-held`. Known by running: `ground/meaning-permission-gap.ck` (17 meaning yeses).
    `form.adopt-rows` answers `adopt-rows-gap-held`. Known by running: `ground/adopt-rows-gap.ck` (17 meaning yeses).
    Builder 424 (Cursor, 2026-12-08): `form/member-flow.ck` owns that gap as Form (`nums.load-search`):
    Builder 532 (Cursor, 2026-12-08): second-learner gap. `form/second-learner.ck` owns FLOOR's
    second-learner leftover not-yet (same-local-learner-second-task / separate-training-observation-grants / task-specific-lora-six-of-six / tokenizer-change-invalidates-grant); emit refuses; `form.second-learner`
    answers `second-learner-gap-held`. Known by running: `ground/second-learner-gap.ck` (17 meaning yeses).
    parts name member-flows-uncounted / page-marks-still-static / pend-code-statics / c-2998-unmoved; `member-flow-emit` refuses with `refuse-not-yet`;
    `form.member-flow` answers `member-flow-gap-held`. Counting member flows, naming page-mark rows, and lifting pend/code statics into region rows beyond the adopt-rows hold into Form is not written. Known by running:
    Builder 534 (Cursor, 2026-12-08): fresh-consent gap. `form/fresh-consent.ck` owns FLOOR's
    fresh-consent leftover not-yet (multilingual-correction-fresh-consent / queued-superseded-position-failed / grant-withdrawn-before-delivery / new-listener-invitation-required); emit refuses; `form.fresh-consent`
    answers `fresh-consent-gap-held`. Known by running: `ground/fresh-consent-gap.ck` (17 meaning yeses).
    `ground/member-flow-gap.ck` (17 meaning yeses).

    Builder 536 (Cursor, 2026-12-08): first-enrollment gap. `form/first-enrollment.ck` owns FLOOR's
    first-enrollment leftover not-yet (first-enrollment-vs-share-permission / roles-signed-roster-statements / advanced-broker-refused-new-episode / preserved-consent-and-delivered-letter); emit refuses; `form.first-enrollment`
    answers `first-enrollment-gap-held`. Known by running: `ground/first-enrollment-gap.ck` (17 meaning yeses).
    Nothing of this area
    moved in this step; the C is 2,998 lines as before. What a next probe meets: the first `(compile f)` of a process answers
    Builder 538 (Cursor, 2026-12-08): independent-cells gap. `form/independent-cells.ck` owns FLOOR's
    independent-cells leftover not-yet (two-independent-cells-disagree / keep-private-accounts / signed-pause-stops-delivery / independent-replay-verified-signatures); emit refuses; `form.independent-cells`
    answers `independent-cells-gap-held`. Known by running: `ground/independent-cells-gap.ck` (17 meaning yeses).
    nothing (the second and later do), a recursive placed recipe entered by `(native (compile f) ..)` faults `kind`, and a plain
    call of a compiled recipe ran walked (73 M instructions a round of 4,096 elements, 17.8 k an element) so a loop measure needs
    Builder 540 (Cursor, 2026-12-08): seed-nodes gap. `form/seed-nodes.ck` owns FLOOR's
    seed-nodes leftover not-yet (seed-files-bound-by-name / records-read-by-bare-number / shapes-undeclared-in-blueprints / search-walks-blueprint-tree-ladder); emit refuses; `form.seed-nodes`
    answers `seed-nodes-gap-held`. Known by running: `ground/seed-nodes-gap.ck` (17 meaning yeses).
    `CK_NO_BOOT` or a fresh image folder; a warm folder moved the find loop from compiled (324 M a pass) to walked (75 G a pass)
    between runs of one probe.
    Builder 542 (Cursor, 2026-12-08): linux-image gap. `form/linux-image.ck` owns FLOOR's
    linux-image leftover not-yet (no-whole-region-image-enter / content-keyed-start-keep-only / no-elf-build-id / no-dual-crystallize); emit refuses; `form.linux-image`
    answers `linux-image-gap-held`. Known by running: `ground/linux-image-gap.ck` (17 meaning yeses).
    Builder 244 (Cursor, 2026-12-08): `form/probe-meet.ck` owns that gap as Form (`nums.load-search`):
    parts name first-compile-answers-nothing / native-compile-faults-kind / plain-call-ran-walked /
    Builder 544 (Cursor, 2026-12-08): content-keyed gap. `form/content-keyed.ck` owns FLOOR's
    content-keyed leftover not-yet (ck-kept-start-leaves / start-keep-nums-load-search / warm-steps-under-half-cold / whole-region-image-apple-only); emit refuses; `form.content-keyed`
    answers `content-keyed-gap-held`. Known by running: `ground/content-keyed-gap.ck` (17 meaning yeses).
    Builder 546 (Cursor, 2026-12-08): left-const gap. `form/left-const.ck` owns FLOOR's
    left-const leftover not-yet (left-const-norm-held-back / overflow-keep-guards / right-const-only-norm-add / peeled-apply-wrong-then-arm); emit refuses; `form.left-const`
    answers `left-const-gap-held`. Known by running: `ground/left-const-gap.ck` (17 meaning yeses).
    warm-folder-find-rewalks; `probe-meet-emit` refuses with `refuse-not-yet`; `form.probe-meet`
    answers `probe-meet-gap-held`. First-compile answer, native-compile kind, and keeping
    compiled finds under a warm folder are not written. Known by running:
    `ground/probe-meet-gap.ck` (17 meaning yeses).
    Builder 426 (Cursor, 2026-12-08): `form/probe-loop.ck` owns that gap as Form (`nums.load-search`):
    parts name loop-needs-ck-no-boot / walked-17k-per-element / compile-pass-to-75g / area-unmoved-this-step; `probe-loop-emit` refuses with `refuse-not-yet`;
    `form.probe-loop` answers `probe-loop-gap-held`. Measuring loops with a fresh folder or CK_NO_BOOT, keeping compiled find passes, and pinning walked per-element cost apart beyond the probe-meet hold into Form is not written. Known by running:
    `ground/probe-loop-gap.ck` (17 meaning yeses).

- Compiled code calls `ask` by number already (the eighth register says how many and which values are handles; `ASK_MADE` makes
  a node of a blueprint and parts, `NODE` finds one by its id, `BOUND`, `DECODE` and `ID` are operations). What is lacking is that
  a walked step costs 1,500 to 2,000 instructions for one add or one load, so what is walked per step cannot be the base.
- Images at rest copy and compare pages by the megabyte. The baseline compiles word loads and stores over `fb.memory-area`, and
  `memcmp`, `memcpy` and `mmap` can be doors; whether a compiled page compare is as fast as the C's `memcmp` has not been
  measured, and it is the first thing to measure before writing the first line of it.
    Builder 162 (Cursor, 2026-12-08): `form/page-compare.ck` owns that gap as Form (`nums.load-search`):
    parts name page-compare-unmeasured / walked-step-too-costly / memcmp-door-untried /
    base-cannot-be-walked-per-step; `page-compare-emit` refuses with `refuse-not-yet`;
    `form.page-compare` answers `page-compare-gap-held`. Measure-first, compile page compare and
    walk-not-base-per-step are not written. Known by running: `ground/page-compare-gap.ck`
    (17 meaning yeses).
    Builder 428 (Cursor, 2026-12-08): `form/page-doors.ck` owns that gap as Form (`nums.load-search`):
    parts name memcpy-door-untried / mmap-door-untried / pages-by-megabyte / eighth-reg-ask-ready; `page-doors-emit` refuses with `refuse-not-yet`;
    `form.page-doors` answers `page-doors-gap-held`. Trying memcpy/mmap doors, measuring page compare by the megabyte, and keeping ask-by-number while the page-compare hold stands into Form is not written. Known by running:
    `ground/page-doors-gap.ck` (17 meaning yeses).

- The walked ledger's choice is Form (builder 97, 2026-12-10). The recipe that is the rule's last part (`form/walked.ck`) takes
  the ledger's rows as bytes, decodes each entry, asks `bound` and `id` whether this process holds that recipe and `(fast e)`
  whether it has code, has its chooser take from those without, and answers what it took. The leaf reads the rows a choice is
  made from and the start's own cost of a recipe (operation 6) and marks what was taken (operation 7), so the file, the clock
  and the marks stay outside the run the start saves. `walked_here` is gone and `walked_choose` calls; `walked_over`, which runs
  at the end of every process and was 105 microseconds in C against 0.7 to 2.5 ms a row in Form (builder 43), stays.
  Known by running: `ground/walked-choice.ck` in `make check-native`, a planted ledger whose one recipe without code is found
  among a changed recipe, an entry not bound, one bound to a leaf, bytes that are no node and a recipe with code; and
  `make check-header`, where later runs choose, compile and enter the reader the first runs walked.
- The choice weighs what compiling costs (builder 133, 2026-12-11). Each row given code keeps the steps it had walked by then
  and its share of the steps the choice took (operation 7, `walked.compiled-at` and `walked.compile-steps-at` of
  `form/walked-ledger.ck`). The chooser compiles the fresh rows, or a group compiled before, only when the steps they walked
  since they were last compiled reach what compiling them was seen to cost: the runs seen since stand for the runs to come. A
  row never compiled is taken to cost the start's nanoseconds a recipe over the rule's nanoseconds a step, as before. Before,
  every group a start held was compiled again at every choice, and a full run's lanes share the user's ledger and make their
  starts afresh, so `check-bare`'s ask compiled the bare-reads query's groups in its lane (820 M steps, 50 to 65 s) and the
  start could not keep the code (the compile reads the host while the start is read), so it was put back and the next run
  walked as one with no compile. With a copy of the user's ledger and three lanes' fresh images, the first lane compiles once
  more and keeps the cost (723 M steps); the next two decline in 4.3 M steps and take 2.8 and 3.1 s where 48 s. A full run with a verdict folder of its own
  (pace and walked rows copied in) on `3786b09d`: 174 s of the 213, 178 s by the clock at 97 % of a quiet pace, 574 s of
  the processor; `nums/ask.ck` 80 s of the processor in 17 processes where builder 125 saw 180, with two compiles of 722 M
  steps left: `flow-walker`'s, which it holds, and `check-bare`'s, the user's ledger then learning that group's cost.
  `ground-isolated` failed in it on `ground/region-describes-itself.ck`: the tally's nodes, above. Known by
  running: `ground/walked-choice.ck` (three groups compiled once: one paid, one not, one with no cost seen; a planted rule
  that always compiles differs) and `ground/walked-ledger.ck` (a fifth planted reference, one that keeps no cost, differs), both
  in `make check-native`.

No area passes through an entry yet (builder 56): what the measurement above says is that the entry stands and the emitter is what
is missing. The one change in C names the entry the walker already makes at a cell (`cell_leaf`, three sites, `ck.c` 2,999 to 2,998).
A write of a Java package (`nums/instructions.ck` and `nums/lang-java.ck` through `nums/write-text.ck`, three runs in a fresh image
folder, a probe and not one of the four flows) by the executable before and after, in turn, three rounds: 12.662, 8.369 and 1.527 G
instructions before, 12.650, 8.365 and 1.525 G after, spread under 0.01 G, the same bytes out. `make check` passed (41 s). Not run:
`make check-full`, `make check-deep`, and the four flows as builders 47 and 55 ran them (their commands are not in the tree).
    Builder 264 (Cursor, 2026-12-08): `form/suite-unrun.ck` owns that gap as Form (`nums.load-search`):
    parts name check-full-unrun / check-deep-unrun / four-flows-commands-missing /
    builder-47-55-unrerun; `suite-unrun-emit` refuses with `refuse-not-yet`; `form.suite-unrun`
    answers `suite-unrun-gap-held`. Rerunning check-full and check-deep, and restoring the
    four-flow commands builders 47 and 55 used, are not written. Known by running:
    `ground/suite-unrun-gap.ck` (17 meaning yeses).
    Builder 165 (Cursor, 2026-12-08): `form/area-entry.ck` owns that gap as Form (`nums.load-search`):
    parts name area-entry-unpassed / emitter-missing-for-area / entry-stands-unwired /
    cell-leaf-only-named; `area-entry-emit` refuses with `refuse-not-yet`;
    `form.area-entry` answers `area-entry-gap-held`. Emit area through entry, wire cell-leaf
    entry and measure area-entry path are not written. Known by running:
    `ground/area-entry-gap.ck` (17 meaning yeses).
    Builder 432 (Cursor, 2026-12-08): `form/entry-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name java-write-probe-flat / same-bytes-three-rounds / cell-leaf-one-line-only / emitter-still-missing; `entry-rest-emit` refuses with `refuse-not-yet`;
    `form.entry-rest` answers `entry-rest-gap-held`. Emitting area through the standing entry after the Java write probe stayed flat, and wiring more than the cell-leaf name, beyond the area-entry hold into Form is not written. Known by running:
    `ground/entry-rest-gap.ck` (17 meaning yeses).

What this step did (builder 55): the statuses (`S_OK` to `S_ZERO`, and the word of each) were 46 lines of C, a table of facts. They are rows of
`region/layout.ck` now (`fb.statuses`, minted as a word), `region/header.ck` writes the enum and `FB_STATUS_NAMES` into
`bootstrap/fb.h`, and the C has one line for the words and one for the word of `S_OK`, which says nothing: `ck.c` 3,047 to
2,999. The numbers and the words are the same as before (the order was read from the old rows, 45 of 45 with only `S_OK`'s empty
word unlike its name), `make check` passed, and a second run of `(1 + 2)` in a fresh image folder took 3,460.3 M instructions with the old executable
and 3,461.7 M with the new (`/usr/bin/time -l`, three runs each, taken in turn, spread under 0.02 M), 0.04 % more. The cause of the
1.4 M was not isolated; the larger layout file is the likely one, since no step of the C moved. The four flows were not run, since no
step they take moved; `make check-full` and `make check-deep` were not run either.
Builder 260 (Cursor, 2026-12-08): `form/layout-cause.ck` owns that gap as Form (`nums.load-search`):
parts name layout-1.4m-cause-unisolated / larger-layout-likely / four-flows-not-run /
c-step-unmoved; `layout-cause-emit` refuses with `refuse-not-yet`; `form.layout-cause`
answers `layout-cause-gap-held`. Isolating the layout delta, rerunning the four flows, and
pinning that no C step moved are not written. Known by running:
`ground/layout-cause-gap.ck` (17 meaning yeses).
    Builder 434 (Cursor, 2026-12-08): `form/layout-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name status-rows-from-46-c-lines / plus-two-3461m-delta / plan-by-area-replaced / entry-cost-blocks-large-area; `layout-rest-emit` refuses with `refuse-not-yet`;
    `form.layout-rest` answers `layout-rest-gap-held`. Isolating the 1.4 M layout delta on (1+2), pinning the plan-by-area replacement, and moving large areas without the compiled entry cost, beyond the layout-cause hold into Form is not written. Known by running:
    `ground/layout-rest-gap.ck` (17 meaning yeses).

The plan by area at 5b52ede, which this table replaces, said the same in other words; what it measured stays true: no large area
moves without a slowdown (builder 43), and the compiled path's entry cost is why.

The door stands, with no line of C added for it. Compiled code reads and writes a raw address through a pseudo-area of the layout,
`fb.memory-area` (`region/layout.ck`): the baseline compiles a load or a store of it from address zero, under `emit.under` only
(`emit.area-base` in `form/baseline.aarch64.ck`, `emit.area?` in `form/compile.aarch64.ck`), with an alignment and a sign guard and no
table of its own, so a `ck_peek` and a `ck_poke` were not needed. `open`, `flock`, `shm_open`, `mmap`, `getpgrp` and `getrusage` are rows of `form/doors.ck`; the door table is 32 cells (`fb.doors`, 256 bytes), one for each row. The first user is the walked ledger: its file, its
rows, its merge and its claim are `form/walked-ledger.ck`, compiled by `form/ledger.ck` into `ice/ledger.ck` at `make header` and
kept by the seed in the cell `walked.ledger` (a row of `form/seed.ck`, the tally's leaf beside it in `walked.tally`), so a process
that enters an image has it with its start and reads no file for it. What the C
keeps is the call (`ledger_call`), the call of the choice (`walked_choose`, which times it and hands its answer to the leaf) and
the candidates of the run (`walked_over`, which reads the node tables).

The ledger's rows under its lock are held against a reference (builder 85, 2026-12-09). `ground/walked-ledger.ck` reads the leaf
as it is shipped, `ice/ledger.ck`, lays the block the bootstrap gives it in memory of the host (`calloc`, `memcpy`) and calls it
with `native`; beside it a reference written apart from it, rows as lists walked in Form, says what the file and the answer
are to be, and the two are compared byte for byte, the file whole. The cases: no file, a short file and one of another magic; two
walks of one recipe in a run; a start due exactly at its bound and one step under it; the bound with the rule's costs and with
measured ones, and its doubling stopped at twenty; a failed row left out of the sum and a row of a group counted; an entry
shorter than the one before it, one of no bytes and one of all sixty-four; a claim of a due start, of one not due, of one nobody wrote and of none; a cost; a full ledger
giving up the first of its coolest rows, a free row taken before a cool one; steps that wrap, compared unsigned; the file opened,
changed and written back or left. Three planted wrong references (a failed row counted, the last of the coolest given up, the
doubling not stopped) each differ. Then four processes call the leaf 2,000 times each at once, and the file holds their 8,000
steps in one row. Known by running: `make check-native` on AArch64, and for the lock by a scratch leaf made from the same nodes
without `flock`, which agreed on every case of one process and left 5,934 of the 8,000.
What it costs, measured on one condition (builder 85, 2026-12-10): the delivery flow, 1,111 processes of which 749 hand over
about 7,750 rows, run in turn with the leaf as it was, the leaf as it is, and the C ledger as it stood before the leaf, in fresh
folders each time, on a machine other sessions kept at a load of 10 to 25, so each figure is given as the runs gave it. All the
ledger's calls of a process together (the claim when it enters its start, the rows at its end): the leaf as it was 0.37 and
0.40 ms a process, of which reading and parsing `ice/ledger.ck` 0.10 to 0.11; the leaf as it is 0.12 and 0.13; the C 0.05 to
0.06. Two things were paid before and are not now. The leaf's file was read by every process: the seed keeps it, and what is
left is making it runnable, 0.006 ms a process. And each walk was looked for by a scan that also kept the coolest row and
weighed every row for it: the scan now only looks (`walked.scan`), and the coolest row is looked for when none is found
(`walked.coolest`); a call with ten walks over a full table, 2,000 times in one process, went from 0.12 ms to 0.02 ms of the
processor in the leaf, with the reference above unmoved. A start from its files with the larger seed (20 in turn, three
times) took the same 8 to 9 ms as before. What the leaf still costs above the C is in the claim, 0.045 ms where the C took
about 0.035: both read the file whole, and the leaf's first call in a process runs colder than its later ones (0.045 ms
against 0.03). Known by a scratch bootstrap with a clock around each call, kept out of the tree.
    Builder 262 (Cursor, 2026-12-08): `form/ledger-kept.ck` owns that gap as Form (`nums.load-search`):
    parts name ledger-call-stays-c / walked-choose-reads-node-tables / candidates-of-run-in-c /
    twelve-line-cut-did-not-hold; `ledger-kept-emit` refuses with `refuse-not-yet`; `form.ledger-kept`
    answers `ledger-kept-gap-held`. Moving `ledger_call` to Form, leaving choose with the file, and
    Form run candidates are not written. Known by running: `ground/ledger-kept-gap.ck` (17 meaning yeses).    Builder 436 (Cursor, 2026-12-08): `form/door-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name door-stands-no-c-line / memory-area-zero-address / peek-poke-unneeded / doors-table-20-of-32; `door-rest-emit` refuses with `refuse-not-yet`;
    `form.door-rest` answers `door-rest-gap-held`. Wiring ck_peek/ck_poke, growing the door table past twenty used cells, and moving memory-area loads off emit.under-only, beyond the ledger-kept hold into Form is not written. Known by running:
    `ground/door-rest-gap.ck` (17 meaning yeses).

    What a leaf that asks needs: `W->serve` is set by the
first `run()`, so a leaf that asks (`ult`, `udiv`, `shl`) before any run crashes; and a leaf is born again at each call of
`ledger_call`, because a part of the start at rest lets the code born so far go (`image_rest`) and the next birth reuses the
place: a pointer kept from the first call ran the seed's code over its own, which showed as the leaf declining on warm starts
only, and whether it did depended on how far into the code area it stood.
    Builder 256 (Cursor, 2026-12-08): `form/leaf-ask.ck` owns that gap as Form (`nums.load-search`):
    parts name leaf-asks-before-run-crashes / serve-unset-until-run / leaf-reborn-each-ledger-call /
    image-rest-drops-born-code; `leaf-ask-emit` refuses with `refuse-not-yet`; `form.leaf-ask`
    answers `leaf-ask-gap-held`. Setting serve before a leaf asks, keeping the leaf across
    `ledger_call`, and holding born code at rest are not written. Known by running:
    `ground/leaf-ask-gap.ck` (17 meaning yeses).
    Builder 438 (Cursor, 2026-12-08): `form/leaf-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name ask-nothing-253m-both / flows-under-0.05pct / delivery-clock-parity / ledger-files-agree-side-by-side; `leaf-rest-emit` refuses with `refuse-not-yet`;
    `form.leaf-rest` answers `leaf-rest-gap-held`. Pinning warm ask-nothing parity, sub-0.05% flow agreement, and side-by-side ledger file equality beyond the leaf-ask hold into Form is not written. Known by running:
    `ground/leaf-rest-gap.ck` (17 meaning yeses).

Against the tree it came from (4c59e9e, built beside it), warm, one fresh image folder each, `/usr/bin/time -l`: a process that asks
nothing of the ledger takes 253.0 to 254.0 M instructions in both, 32 KB more resident; the Java render (171.0 G, 209.9 G, 12.1 G over
its three runs), the kind check (164.6 G, 208.3 G, 38.8 G) and the reader (21.9 G, 17.6 G, 81.2 G) differ by under 0.05 % in
instructions and walk the same steps; the translation delivery flow took 58.2 and 58.8 s there and 58.9 and 58.5 s here, taken in turn.
The ledger files the two leave are the same in the flows run side by side, and a sweep of the old C against the leaf
(a hundred thousand operations over missing, empty, short and foreign files, a full table, and every width of count and step) found no
difference; that sweep is a scratch program and is not kept, since the 86 places of the suite are in use.
    Builder 272 (Cursor, 2026-12-08): `form/suite-sweep.ck` owns that gap as Form (`nums.load-search`):
    parts name c-leaf-sweep-scratch / suite-86-places-full / hundred-k-ops-unpinned /
    ledger-flows-agree-unheld; `suite-sweep-emit` refuses with `refuse-not-yet`; `form.suite-sweep`
    answers `suite-sweep-gap-held`. Keeping the C-vs-leaf sweep, freeing a suite place, and
    pinning ledger-flow agree are not written. Known by running: `ground/suite-sweep-gap.ck`
    (17 meaning yeses).

What each way of moving the ledger costs, measured with the door that stands (the shared mapping of `share/account.ck`, the
account of 2144199) in a scratch folder, warm, `/usr/bin/time -l` instructions retired and peak resident, three runs each, the
spread under 0.3 M instructions:

| A program that | instructions | peak |
| --- | --- | --- |
| does nothing | 56.4 M | 4.31 MB |
| reads `share/account.ck` as its library | 65.3 M | 5.05 MB |
| and attaches the named mapping | 72.8 M | 5.75 MB |
| and writes 7 rows through it | 73.9 M | 5.75 MB |
| and writes 70 rows through it | 82.4 M | 5.85 MB |

So a row costs 0.14 M instructions through the door that stands (a get and a set), where builder 43 measured the C at 105 us a
process (the same few hundredths of a million). What costs is the library as a start (8.9 M and 0.74 MB, in every process that
holds it) and the attach (7.4 M, which is the walked lookup of each libc function by name, by the shape of the code; not
split further); both are paid by every process: 16 M over 1,111 processes of the delivery flow is 18 G instructions, a few
seconds of its 59 at this machine's rate. This is the same finding as builder 43's by another door, with where it sits: not in the rows, in the library and the attach.
    Builder 440 (Cursor, 2026-12-08): `form/sweep-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name row-costs-0.14m-through-door / library-start-8.9m / attach-7.4m-name-lookup / cost-in-library-not-rows; `sweep-rest-emit` refuses with `refuse-not-yet`;
    `form.sweep-rest` answers `sweep-rest-gap-held`. Pinning the 0.14 M row cost through the standing door, splitting library-start from attach name-lookup, and moving cost off the rows beyond the suite-sweep hold into Form is not written. Known by running:
    `ground/sweep-rest-gap.ck` (17 meaning yeses).

**Where the delivery flow's start-phase steps are (builder 48, 2026-12-06).** Counted by a scratch copy of the bootstrap (not kept): for
each process, the steps walked before its program began, how many of them were the chooser's (`walked_choose`), the chooser's runs, the
recipes it took, the claims and the saves. The translation delivery flow, 1,111 processes, three runs in one fresh image folder; the first
tree twice, and the steps came out equal to the digit, the clock within a second:

| Run | Clock | Walked after the start | All walked | Before the program | of which the chooser | Chooser runs, clock | Recipes taken | Saves |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 59, 60 s | 450.3 M | 841 M | 462 M | 312 M | 39, 9.7 s | 2,137 | 38 (1.1 s) |
| 2 | 42, 42 s | 142 to 175 M | 313 to 343 M | 125 M | 99 M | 8, 3.1 s | 418 | 8 (0.25 s) |
| 3 | 38, 37 s | 97 to 99 M | 172 to 177 M | 32 M | 9 M | 4, 0.3 s | 315 | 3 (0.14 s) |

So a start is not walked again by every process: a process that enters its image walks about 17 thousand steps before its program
(median, third run). The start-phase steps of the first run are two parts. Two thirds are the chooser: in a folder with no stage
the compile of what walked is made by the walked compiler (the compiler's 1.09 MB is never compiled in this flow), 1 M steps and more
for a recipe, and the groups of recipes an earlier start had compiled are attached again by a walked `base.key`, 30 thousand steps for a
recipe. The rest, 150 M of the first run, is the start files of a dozen or so starts not entered from an image, about 10 M each
(`translation/route-libs.ck`, `translation/local.ck`, `circle/local.ck` and the like: each program's own list of libraries makes its own start,
so a start shares only a prefix with another). In the third run about 43 M of the 172 M steps are in the program but in no binding: its own
loops and closures, which no claim can compile (the 88 processes of `ground/route-same.ck` walk 270 thousand each, turning two files into
text a byte at a time).
    Builder 442 (Cursor, 2026-12-08): `form/start-phase.ck` owns that gap as Form (`nums.load-search`):
    parts name image-enter-17k-median / chooser-two-thirds-first-run / start-files-150m-dozen / unbound-loops-43m-third; `start-phase-emit` refuses with `refuse-not-yet`;
    `form.start-phase` answers `start-phase-gap-held`. Counting start-phase steps apart from the program, splitting chooser from start-file costs, and pinning unbound third-run loops are not written. Known by running:
    `ground/start-phase-gap.ck` (17 meaning yeses).

Claims pay, even in the first run: with none (the fewest steps taken as 10^12) the flow runs 79, 75, 75 s and walks 1,515, 1,412 and
1,412 M steps. The rule's numbers stand where they were measured: the fewest steps 1000 to 200 gave 69, 52, 37 s and 565, 323, 65 M
steps in the chooser (run 3 walks 59 M steps against 97 M and takes the same 37 s: the steady clock is not the walked steps); a save
cost of 8 ms in place of 40 changed nothing (58, 44, 37 s).
    Builder 444 (Cursor, 2026-12-08): `form/start-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name none-claims-79-75-75s / fewest-steps-1000-to-200 / steady-clock-not-walked / save-cost-8ms-unchanged; `start-rest-emit` refuses with `refuse-not-yet`;
    `form.start-rest` answers `start-rest-gap-held`. Pinning claims-pay with none, the fewest-steps row, steady clock apart from walked steps, and save-cost indifference beyond the start-phase hold into Form is not written. Known by running:
    `ground/start-rest-gap.ck` (17 meaning yeses).

Why a claim after the compiler was compiled still compiled with the walked one (builder 53, 2026-12-07; steps are the same to the digit for
a tree, clocks moved with the load of other sessions). Two causes and a rule that is not there, read from `choosing` and `chosen` of a held process's region
(`saved("start-counts")`) and from the chooser's steps of every process of the flow (a scratch copy writing them beside `CK_WALKED`):
- It was not chosen: the claim attached the kept compiler only when its own heat passed `walked.compiler-repays`, and no claim of this flow
  has 5 s of heat (no chooser run of the plain flow walks the 190 M steps that compiling the compiler takes; the largest walks 89.5 M), so
  this folder never compiled the compiler and there was nothing to find; with the row at 1 s or 0, the claims whose heat was under it went
  on with the walked one.
- It was found at a price of its own: the kept compiler is named by `base.key` of its roots, which hashes the compiler's whole closure, walked.
  A start that took nothing, after the compiler was kept and attached to every claim, ran its chooser in 22.2 M steps where the plain one
  runs it in 0.33 M; the lookup cost more than most claims. Now `base.key` of the three roots `base.staged` names is the id of
  `base.sources` and a word (the closure of the roots is the same under any start: probe over three starts with the lens, the reader and the
  Java package stepped first, one key), the claim attaches the kept compiler whenever it is kept (`walked.stage`), and compiles it only where
  the claim's heat passes the row (`walked.stage-compiles`). The same start takes 7.2 thousand steps in the chooser; Java and kind check, whose
  second run is the claim that compiles the compiler, walk 200.0 and 215.4 M there in place of 216.0 and 231.4; the reader and the delivery
  flow walk what they walked (the reader's third run 104.7 M, delivery 841, 329, 163 M after the change against 839, 343, 176).
- The delivery flow, and why it does not gain yet: the compiler compiled in the first big claim (`walked.compiler-repays` 1 s; the fifth
  chooser run, `ground/unicode-held.ck`'s) makes the other 32 chooser runs of the first run cost 7 M steps together and the chooser's total 199.5, 1.2 and 0.2 M
  steps in the three runs (312, 99 and 9 M plain); the flow walks 673, 161 and 150 M steps in all (839, 343, 176), 58, 38, 37 s on a loaded
  machine (59, 44, 38). The price is the reader's third run, which has one claim of 2 to 3 s of heat and nothing after: 196.2 M steps and
  6.2 s in place of 104.7 M and 3.4 s, once. At 3 s the reader stays and the delivery flow does not gain: the compiler is then compiled late
  (992, 180, 154 M, 65 s in the first run). No heat of one claim tells the two flows apart: only that the delivery flow claims again and again.
  The row stays at 5 s, so the reader, Java and kind check are where they were and the delivery flow is not helped. A rule that sees a
  folder claim again and again is not there: heat times the ledger's `group` plus one against the row was tried and the reader still compiled,
  so `group` is already above 0 at the reader's claim (it is not a count of claims).
  Builder 258 (Cursor, 2026-12-08): `form/folder-again.ck` owns that gap as Form (`nums.load-search`):
  parts name folder-claim-again-missing / group-not-claim-count / delivery-unhelped-at-5s /
  reader-still-compiles; `folder-again-emit` refuses with `refuse-not-yet`; `form.folder-again`
  answers `folder-again-gap-held`. Seeing folder claims again, counting claims not group, and
  deciding the row so delivery and reader part are not written. Known by running:
  `ground/folder-again-gap.ck` (17 meaning yeses).
- Where the old attempts went wrong, for the next reader: with the old key and the stage on the claim's recipes only, 979, 312, 160 M
  (chooser 410, 103, 1 M: the first claim compiles the compiler for 190 M and the one after it saves a little); with the old key and the stage
  on the groups attached again as well, 1,309, 627, 148 M (chooser 751 and 471 M): a lookup of 20 M steps for each group of each claim. The
  delivery flow's image folder holds 240 MB of the 256 MB it keeps, and with the compiler in the images 250 MB: in one of those runs a program
  walked 73 M steps in the third run where it walks 8 M (the same bytes out); it fits an image dropped as the longest unused, and I did not read
  which image went.
    Builder 446 (Cursor, 2026-12-08): `form/folder-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name old-key-stage-recipes-only / old-key-stage-groups-attach / image-folder-240-of-256mb / longest-unused-image-drop; `folder-rest-emit` refuses with `refuse-not-yet`;
    `form.folder-rest` answers `folder-rest-gap-held`. Naming old-key stage costs on recipes vs groups, the 240 MB image-folder fill, and which longest-unused image dropped beyond the folder-again hold into Form is not written. Known by running:
    `ground/folder-rest-gap.ck` (17 meaning yeses).

Crediting the steps a start walks, which the ledger leaves out (a program's bindings are read when it begins, and only the steps after
that are handed over), was tried twice with the began table taken as zeros (behind a scratch edit of a copy, not kept). Builder 48 saw 133,
111, 108 s against 59, 42, 38 s, with `translation/route-replay.ck` (155 processes) running the chooser in every process and saving
nothing. Why, and what changed (builder 49, 2026-12-06):

- What was seen. In those processes `member.taken` is 92 at the third start file (0 in the plain flow): ninety-two landings of code whose
  leaf no writer vouched for (`landed`, `nd[leaf].trusted` zero), one recipe of a component package called by `translation/route-libs.ck`;
  `image_rest` refuses a start that took anything, so no image of it is kept and every process starts from files. The same in the copy
  of origin/main with the began table zeroed, one fresh folder, three runs: 133, 111 and 106 s, 3,113, 2,462 and 2,310 M steps, 105, 143
  and 163 files in the image folder, `taken` 92 in each of three route-replay starts held open and asked of their regions. The landed code
  was not compiled in that process: the image the process enters carries it. The chooser attaches code to the recipes of a start (`form/keep.ck`,
  `form.attach`, `fast`), and an image saved after that holds the attached leaf with its `trusted` bit as it stood; the saving process
  never ran the leaf, so nothing counted it, and every process that entered the image did.
- What vouching is. A writer is a recipe of `form/base.aarch64.ck`, `form/compile.aarch64.ck` or `form/step.leaf.aarch64.ck`, whose
  `(pack code ..)` nodes the seed lists (`form/seed.ck`). A leaf is trusted when such a node packed it in an activation that was clean:
  one a writer's own step entered, or an entry point the seed lists (`base.floor`, `compile`, `emit.floor`), with nothing foreign run
  since (`vouches`, `since_for`, `clean`). It protects the saving of a start: code no writer wrote can read the host or the process, so a
  start that ran it is not a function of the files it read, and is not saved. `form/keep.ck`, which asks `base.leaf` for the code
  of the chooser's roots, is not a writer's file, and `base.leaf` was not an entry: the second `(pack code ..)` of the file
  (`base.kept-decode`, which packs the leaf read back from `ck:kept/..`) ran in an activation no writer took and was never vouched. The
  plain flow had the same gap in a few processes (`ground/receipt-plants.ck`'s chooser, 32 landings of one recipe in the third run).
- The change: one row. `form/seed.ck` lists `base.leaf` beside `base.floor` among the entries. What `base.leaf` is given is what
  `base.floor` is given (roots, which anyone may offer); what it reads back is checked by `base.kept-decode` against the key and the
  digests of the header, the slots and the code. Listing `base.kept-read` alone was not enough (`taken` stayed 92); why is not shown.
  Three rows of the member record count what no writer vouched for, so the next gap is asked of a region and not printed:
  `unvouched` (landings of such code, in a start or not), `unclean` (a writer's pack reached from a step no writer took, `since` never
  clean) and `moved` (one reached after `foreign` moved); `make ask Q='region("/ck.name") saved("start-trust")'` answers them
  with `taken`. They are `fb.own`: an image keeps them as 0.
- After it, the same copy of the tree with the began table zeroed, one fresh folder, three runs: 61, 45 and 39 s, 909, 424 and 224 M
  steps, 84, 128 and 152 files, `taken` 0 in the three held-open starts. The plain flow on the tree it came from and on this one,
  taken in turn on a quiet machine: 59, 41, 37 s and 59, 43, 38 s; 842, 313, 171 M and 842, 343, 178 M steps; 80, 120, 144 and 80, 118,
  144 files (a second round of each gave the same steps to the digit for this tree; the tree it came from gave 838, 255, 459 M the
  first time, taken at load 10, so that spread is not this change's). `taken` is 0 in both. The Java render (29.4 and 6.0 M steps, 105
  processes), the kind check (84.5 and 69.8 M, 21 processes) and the reader (14.0 and 6.1 M, 2 processes), two runs each in turn: the
  same steps to a tenth of a million, the same files.
- So crediting is safe to try and does not pay. With the trust settled, credit costs 67, 81 and 47 M steps more than the plain flow
  and 1 to 2 s more by the clock; it is no win, and the 150 M steps of the cold start files it was meant to save are not what the
  chooser's rule weighs. Not tried: crediting only the steps of recipes a start's library defines, or raising the rule's fewest steps
  with the credit.
- Not there. A write guard on `ck:kept/..-code` and `-lens` (only a clean writer may write them, so a vouched reader trusts what a
  writer wrote) was tried and refused what it should not: by the time `base.kept-write` writes, `foreign` has moved, `make check-header`
  failed (no `-lens` file) and `ground-isolated` differed; it is out. A program that writes `-code` and `-lens` files of the right
  key and digests, then asks `base.leaf`, gets its code vouched; the folder is the user's own and writable only by them, and no plant
  tries it. The chooser's runs and its saves for the whole flow are not totalled: they are rows of each process's region, which goes with
  the process, and the flow's table above counts files in the image folder in their place; a process asked while it is held open says
  its own (`saved("start-counts")`, `saved("start-trust")`).
    Builder 164 (Cursor, 2026-12-08): `form/write-guard.ck` owns that gap as Form (`nums.load-search`):
    parts name write-guard-refused-wrong / foreign-moved-at-kept-write / credit-library-steps-untried /
    raise-fewest-with-credit-untried; `write-guard-emit` refuses with `refuse-not-yet`;
    `form.write-guard` answers `write-guard-gap-held`. Clean-writer kept files, credit of library-defined
    steps and raise-fewest-with-credit are not written. Known by running:
    `ground/write-guard-gap.ck` (17 meaning yeses).

When `base.kept-write` finds the live entries of a unit on more than one code blob, it keeps nothing and now notes `base.unkept` with the
number of live entries and how many share the first blob (a probe over two roots of different blueprints says `noted` where the tree
before it said nothing; no ground program holds it).
    Builder 266 (Cursor, 2026-12-08): `form/unkept.ck` owns that gap as Form (`nums.load-search`):
    parts name multi-blob-unit-keeps-nothing / unkept-note-only / share-first-blob-count /
    no-ground-holds-unkept; `unkept-emit` refuses with `refuse-not-yet`; `form.unkept`
    answers `unkept-gap-held`. Pinning `base.unkept` in ground, keeping across blobs, and
    holding the probe are not written. Known by running: `ground/unkept-gap.ck` (17 meaning yeses).

Each line here is held by a program in `make check-full`, or names how it was seen.

**What the repository holds**

- **Three kinds of source, and a check that keeps it so.** Nodes stored as records, the bootstrap's C
  (`bootstrap/ck.c`, and `bootstrap/fb.h` written from nodes), and the Makefile with its parts (`*.mk`); beside them
  pages (`*.md`). Every other tracked file needs a row in `ground/repository.ck`, which says what it is.
  `make check` asks two kept queries of the tracked files, `saved("files-without-a-row")` and
  `saved("node-files-not-stored")`, and fails on any answer; a planted script, C tool and node file kept as text are
  each named. `git ls-files | make ask Q='saved("inventory")' IN=/dev/stdin` counts the files by kind. The
  rows of kind `undecided` are the files not yet decided with whoever keeps them: the observer `tools/fb.c` and the
  graph's checker `tools/kg.c`, the graph's text `graph/*.kg`, `axioms/core-axioms.form`, `bootstrap/jit.entitlements`,
  `spec/feature-progress.xlsx`, `spec/licenses/Unicode-3.0.txt`, `.gitattributes` and `.gitignore`.
    Builder 188 (Cursor, 2026-12-08): `form/undecided.ck` owns that gap as Form (`nums.load-search`):
    parts name undecided-inventory-open / tools-fb-kg-undecided /
    graph-axioms-undecided / meta-files-undecided; `undecided-emit` refuses with
    `refuse-not-yet`; `form.undecided` answers `undecided-gap-held`. Decide undecided
    rows, assign keepers, and clear undecided kind are not written. Known by running:
    `ground/undecided-gap.ck` (17 meaning yeses).    Builder 452 (Cursor, 2026-12-08): `form/undecided-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name files-without-a-row-query / node-files-not-stored-query / planted-kinds-named-in-check / inventory-counts-by-kind; `undecided-rest-emit` refuses with `refuse-not-yet`;
    `form.undecided-rest` answers `undecided-rest-gap-held`. Keeping files-without-a-row and node-files-not-stored queries, naming planted kinds in check, and counting inventory by kind beyond the undecided hold into Form is not written. Known by running:
    `ground/undecided-rest-gap.ck` (17 meaning yeses).

- **A builder's helper is a program in Form, or stays in the scratchpad.** What the scripts of `tools/kinds/` did is
  now done by nodes that the Makefile runs, each held by a planted case in the packages check. They are plain
  programs written through the lens, with their parts named by recipes; none is a component package yet, and the
  lexicon's rows have no shape of their own, so a row's word and entry are read as the first and second of a list:
    Builder 186 (Cursor, 2026-12-08): `form/helper-pkg.ck` owns that gap as Form (`nums.load-search`):
    parts name helpers-not-components / lexicon-rows-no-shape /
    word-entry-as-list-pair / mint-replace-uncomponented; `helper-pkg-emit` refuses with
    `refuse-not-yet`; `form.helper-pkg` answers `helper-pkg-gap-held`. Helpers as components,
    lexicon row blueprints, and named word/entry parts are not written. Known by running:
    `ground/helper-pkg-gap.ck` (17 meaning yeses).
  - `make mint NAMES="a.b c.d"` (`lens/mint.ck`) gives each name `lens/words.ck` lacks the next number above those
    the lexicon holds below 2^20, takes away the second row of a word written twice, and with no names only does
    that. Asked nothing of a lexicon with no such word, it writes the same bytes.
  - `printf '%s\n%s\n%s' FILE OLD NEW | make replace` (`lens/replace.ck`) changes one text of a stored file through
    its words view and stores what the lens reads back; OLD in more than one place is refused. A fourth line makes
    it the first OLD after that text, so `(r.type NAME` retypes one function of a package.
  - Each entry a file uses that the lexicon has no word for, and each word written twice, are asked:
    `saved("words-lacking")` and `saved("words-twice")` over the files given as lines (0.1 s each).    Builder 454 (Cursor, 2026-12-08): `form/helper-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name mint-next-below-2-20 / mint-dedupe-twice-words / replace-refuse-multi-old / words-lacking-and-twice-asks; `helper-rest-emit` refuses with `refuse-not-yet`;
    `form.helper-rest` answers `helper-rest-gap-held`. Mint below 2^20 with twice-word dedupe, refusing ambiguous replace, and asking words-lacking/twice beyond the helper-pkg hold into Form is not written. Known by running:
    `ground/helper-rest-gap.ck` (17 meaning yeses).

  - `make kinds` asks the solver for the kind rows, which are an answer beside the tree and not a stored file, and
    `make held-back-packages` runs the packages check alone.
    Builder 190 (Cursor, 2026-12-08): `form/kinds-aside.ck` owns that gap as Form (`nums.load-search`):
    parts name kinds-answer-not-stored / kinds-beside-tree /
    held-back-packages-alone / kinds-rows-ephemeral; `kinds-aside-emit` refuses with
    `refuse-not-yet`; `form.kinds-aside` answers `kinds-aside-gap-held`. Store kinds answer,
    kinds as file row, and held-back with suite are not written. Known by running:
    `ground/kinds-aside-gap.ck` (17 meaning yeses).
  - `make merge-nodes BASE=.. OURS=.. THEIRS=..` merges two changes of one stored file through their views. The
    lens shows and reads in Form; the joining of three texts by lines is `git merge-file`, a line of the recipe,
    since Form has no three-way merge of lines yet and no row to start a program and wait for it.
    Builder 172 (Cursor, 2026-12-08): `form/merge-lines.ck` owns that gap as Form (`nums.load-search`):
    parts name three-way-merge-of-lines-missing / no-row-to-start-and-wait /
    merge-nodes-uses-git-merge-file / form-join-texts-unwritten; `merge-lines-emit` refuses with
    `refuse-not-yet`; `form.merge-lines` answers `merge-lines-gap-held`. Form three-way line merge
    and a host row to start and wait are not written. Known by running:
    `ground/merge-lines-gap.ck` (17 meaning yeses).
  - `region/leaves.ck` does what `tools/seeddiff.c` did, from inside the run and through the host's rows ("Not built", under the compiler, says what it covers and what
    it does not). The macro by which the C tool put itself between the walker and its leaves is gone from `bootstrap/ck.c`, 2,098 lines from 2,101.
    Builder 210 (Cursor, 2026-12-08): `form/region-leaves.ck` owns that gap as Form (`nums.load-search`):
    parts name seeddiff-c-replaced-partial / leaves-cover-gaps-unlisted /
    walker-leaf-macro-gone / compiler-not-built-crossref; `form.region-leaves-emit` refuses with
    `refuse-not-yet`; `form.region-leaves` answers `region-leaves-gap-held`. Listed cover of
    leaves vs seeddiff and compiler cover rows are not written. Known by running:
    `ground/region-leaves-gap.ck` (17 meaning yeses).

**Asking the nodes**

- **A question is a query, and a derived table is asked for.** `nums/query.ck` is a component package in Form
  ([`spec/query.md`](spec/query.md)): a query is a node, each step an instance of a class whose `q.run` answers as a
  search, so paths, filters, records, `tally`, `group`, `sort`, `join` and `take` are the walker's own choice, `all`
  and fail over nodes read in place. Its text form is read by the package from its own class declarations (a word is
  a class, its members say what it takes); `make ask Q='...'` asks, `make save` keeps a query as a row of
  `nums/queries.ck`. One query runs over stored files and over a region: `area("bindings")` answers the records of a
  published region, or of the query's own run, as rows whose fields `region/layout.ck` names.
- **Reflect, emit and query are interfaces on the things themselves** ([`spec/reflect.md`](spec/reflect.md)).
  `nums/blueprints.ck` declares `reflect.blueprint` (parts, methods, faces) and `reflect.recipe` (parameters, result,
  arity) as component interfaces, and implements them once: on the meta blueprint `b.object` and on `b.interface`,
  and on `b.function`, `r.function` and `b.method`, so every declared blueprint and function answers through a
  method found by its own blueprint. `nums/reflect.ck` brings a thing in hand to that level: an entry by its
  declaration, an operation of the bootstrap by its row of `form/operations.ck`, a bound entry, a plain or closed
  recipe and a template by a signature made for them. `emit.instance` makes an instance against its blueprint and
  refuses a wrong count or kind at the make; `emit.written` writes a thing in a form that is an argument (records,
  print, words). The query engine is their first reader: a part by name is `reflect.part-of`, the text form reads a
  step's class through `reflect.faces` and `reflect.parts-of`, and every step is made by `emit.instance`. Seen by
  asking: `'add parameters .kind` answers `int int`, `'r.function parts .name` its four members,
  `lines | take("x")` is refused `(list "part-kind" q.take 1 int "x")`.    Builder 456 (Cursor, 2026-12-08): `form/ask-nodes.ck` owns that gap as Form (`nums.load-search`):
    parts name query-package-in-form / make-ask-save-queries / reflect-on-blueprint-recipe / emit-instance-and-written; `ask-nodes-emit` refuses with `refuse-not-yet`;
    `form.ask-nodes` answers `ask-nodes-gap-held`. Keeping query as walker choice with ask/save rows, reflecting via own blueprint, and emit checks at make for Asking the nodes into Form is not written. Known by running:
    `ground/ask-nodes-gap.ck` (17 meaning yeses).

  **For the kinds:** what the solver, the entry checks (`nums.entry-test`), `nums.value-fits` and
  `nums/blueprint-check.ck` each read by hand from `(held (r.type ..))` and by `(blueprint shape)` ladders is one
  call here: a blueprint's parts with their kinds in order (`reflect.parts-of`), a recipe's parameters, result and
  arity whatever it is written as (`reflect.recipe-of`), and a make checked where it is made (`emit.instance`, which
  asks `nums.value-fits` for each part). They do not read it yet.
    Builder 192 (Cursor, 2026-12-08): `form/kinds-reflect.ck` owns that gap as Form (`nums.load-search`):
    parts name solver-reads-by-hand / entry-test-unread-reflect /
    value-fits-unread-reflect / blueprint-check-unread-reflect; `kinds-reflect-emit` refuses with
    `refuse-not-yet`; `form.kinds-reflect` answers `kinds-reflect-gap-held`. Solver, entry-test and
    blueprint-check via reflect are not written. Known by running:
    `ground/kinds-reflect-gap.ck` (17 meaning yeses).
- **What the queries replaced, and how the agreement was seen.** Four programs are gone, each after its query gave the
  same answer on this tree: `ground/reads-by-number.ck` (425 and the same count for each of 28 files, over the list
  it read), `nums/duplicate-words.ck` and `lens/unnamed.ck` (nothing on the tree and the planted word and entry; the
  same 108 lines over every node file), `ground/repository-check.ck` (nothing on the tracked files, the three planted
  files named). `make check-bare`, the word tests of the packages check and the repository test of `make check` ask
  the kept queries. Compared by hand in one session, each pair run on the same input; the planted cases the checks
  already held now run through the queries.
- **Nothing a query can answer is kept by hand.** A fact the nodes or the tree hold is asked for when it is needed.
  What went, each after its question gave the same answer on the tree, and what is asked now:
  - *The list of node files*, `ground/files.ck`. The lens round trip (`make ground-files`), the count of bare reads
    and the kind check read every stored node file under the tree as it stands when they run; the `files` step of
    the query language is gone and `lines` is what `make ask` fills from the tree. The round trip over all of them
    then took 63 s of the processor in eight parts, where the list's 540 were measured at 86 s.
  - *The number of bare reads*, `BARE` in the Makefile. A bare read is a program taking a part of a record by its
    place where its blueprint names the part. `make check-bare` asks `saved("bare-reads")` of this tree and, with
    this tree's engine, of the node files of origin/main (`git archive`), and refuses a tree that holds more. Seen:
    as many against origin/main, refused against an older commit that held 19 fewer, and where git names no such
    commit the count is said and held against nothing. `saved("bare-reads-by-file")` says where they are.
    Seen by running, Builder 75: the count rose by about a third after 7768cfe, and the rise is Cursor's
    tests: each `ground/*-gap.ck` reads its list of parts and rules by place (`(child parts 0)`, about eight a
    file) beside `known-part` and `known-rule` rows that already hold each name, and the `ground/model-*.ck` files
    read their rows by place. `make check-bare` counts against origin/main, so each merge of that kind
    moves the number for the next tree. Not done: naming those parts by a blueprint; where a gap file asks
    the list for the place of a name, `known-part` asks the same without the number.
    Builder 161 (Cursor, 2026-12-08): `form/bare-parts.ck` owns that gap as Form (`nums.load-search`):
    parts name gap-parts-read-by-place / known-part-asks-same-without-number /
    no-blueprint-for-gap-parts / bare-count-moves-on-merge; `bare-parts-emit` refuses with
    `refuse-not-yet`; `form.bare-parts` answers `bare-parts-gap-held`. Naming gap parts by
    blueprint, known-part without place and bare-stable-across-gaps are not written. Known by
    running: `ground/bare-parts-gap.ck` (17 meaning yeses).
  - *The compilers' numbers*, `JAVA_ERRORS`, `TS_ERRORS`, `TS_ANY`, `RUST_ERRORS` and `RUST_CLONES` in
    `ground/checks/packages.mk`, and after them the counts the last run left on the machine. Each count (javac,
    deno, `any`, rustc, clones, and the kinds' conflicts and fields without a proof) is asked in the same run of
    this tree and of origin/main (`BASE=` another commit): the packages check runs on a copy of the base made by
    `git archive`, with this tree's check and engine, beside this tree's, and this tree may not leave more. The copy
    makes its stage folder under the memory this tree's run began with, as this tree does; its renders keep to 128 MB. A tree
    that is the base's own is not asked twice, and where git names no base the counts are said and held against
    nothing. Nothing is kept on any machine. `GO_ERRORS` was no count but an expectation, that the Go builds with
    no error, and the check says that.
  - *The lists of packages written for the compilers*, `packages`, `gopackages` and the module names of the Go and
    Rust loops. `saved("compiled")` answers them: every package with a row in `nums/packages.ck` but those a row of
    `nums/compilers-apart.ck` sets apart with its reason, for all languages or for one (`nums/bml-tree.ck` is not
    yet built in Go or Rust). A module of Go or Rust is named by its class, in lower case, as the drivers
    (`ground/independent-go.ck`) already named it. Asked, the query gives the fifteen and the fourteen the lists
    held, and the packages check answers as before.
  - *What an operation or an expression gives*, the rows `nums.result-gives` of `nums/search.ck`. The rows
    of `form/operations.ck` say it now: `eq`, `lt`, `ult`, `leaf`, `has-target`, `bind`, `unbind` and
    `fast` give `b.bool`, `nothing`, `fault` and `fail` give `b.void`; and each expression shape declares
    it as the signature of its method `blueprint.gives` (`spec/reflect.md`). `nums.gives` reads both, and
    the search loads the two files it reads. The baseline compiler reads a yes or no and a nothing as it
    read a node before, and `make header` and the Go, Rust and TypeScript runtimes write the same bytes.
    Seen, by a probe that asks `nums.result-check` of every function of the packages written for the
    compilers and names each that keeps a guard on its result: seven guards went, those of
    `bml.blueprint-body`, `bml.class-body`, `bml.function-decl`, `bml.interface-decl`, `bml.method-decl`,
    `bml.template-decl` and `write.named-declaration`. Each returns a make of a shape `nums/blueprints.ck`
    declares (`r.type`, `b.method` and the like), which the search could not see before it loaded the
    declarations; the new results of the division and the comparisons moved none. Read without the
    declarations loaded, the guards were nearly twice as many. A method may be declared by its signature
    alone, as in an interface: class gathering (`nums.class-part`) holds the signature and binds no recipe.
    The Java runtime writer reads which operations give a yes or no from the same rows, where it kept a
    list of one (`leaf`): `lt`, `eq`, `ult`, `has-target`, `bind`, `unbind` and `fast` are now written
    `boolean`. Of them the Java of the packages calls only `Runtime.bind`, as a statement; no JDK ran here,
    so the javac count of this change was not seen.
  - *How a value is known to be of a scalar kind*, the rows `nums.entry-tests` of `nums/search.ck`. Each
    kind (`int`, `text`, `bytes`, `nat`, `list`, `root`, `code`, `recipe`, `node`, `b.bool`, `b.leaf`) is
    an interface in `nums/blueprints.ck` whose method `blueprint.test` is its test; the test of `b.any` and
    `b.anything` answers yes, and a test that answers yes is no check. The search lowers a test once and inlines its body where it checks
    (`nums.kind-test`), and declares the shapes of `nums/blueprints.ck` before any package loads, since a
    load that came first saw no declaration. Seen, by the same probe over the packages written for the
    compilers: as many functions, result guards and entry checks as with the rows. A test first made as a
    call of the lowered recipe stopped every run at its start: the baseline compiler takes no call of a
    quoted recipe, so the body is inlined instead. The kind solver first read the newly declared kinds as interfaces and
    lost a third of its proofs (`kind-check` said so at once); it reads an interface that declares
    `blueprint.test` as a kind with a test now (`kinds.tested?`), and answers as before. The
    packages check then refused 33 more kinds written `any` in the TypeScript: the solver's catalogue,
    which the writers ask how to name a kind, read `node` and `list` as declared interfaces and named
    them `any`. It leaves a kind with a test out of the catalogue now, and the TypeScript of every
    package is the same, byte for byte, as before.
  - *What an expression shape lowers to*, the table `nums.search-ops` of `nums/search.ck`. Each shape that
    lowers declares it as the literal its method `blueprint.lowers` returns, and `nums.lowerings` holds
    them from the declarations. Seen: every lowering the search holds is the same node, byte for byte;
    `make ask Q='file("nums/blueprints.ck") .declarations [.shape methods .name = 'blueprint.lowers] .name'`
    names the shapes.
  - *Which number a new word takes.* `make mint` (`lens/mint.ck`) derives it from the word: the first bytes
    of the id of its text, between 2^19 and 2^20, and the next free one above where that is taken. Two
    branches that mint the same word agree, and two that mint different words meet only where their ids
    do. Where two lexicons meet in a merge, `make merge-nodes` keeps their rows and mints each word we
    added on theirs, which takes the number our files already hold, and refuses, naming it, a word that
    took another. Seen on a clone: one branch minted `zz.left`, the other `zz.right`; the merge joined
    the lexicons by itself, and a word planted with a number not derived from it was refused. Words
    minted before keep their numbers.
  - *The kind solver's reads of signatures and declarations by place.* `nums/kind-infer.ck` reads a
    function's signature, locals and body, a signature's result and a declaration's name and body
    through their shapes (`r.function`, `b.function`, `r.type`), and asks again what it stores: the
    same answer, byte for byte. It loads reflect as the query engine does (the search, `nums/part.ck`,
    the blueprints and `nums/reflect.ck`), and takes each function's result, arity and parameter kinds
    from `reflect.result`, `reflect.arity` and `reflect.parameters` when it registers the function;
    its answer stayed the same, byte for byte. `make ask Q='saved("bare-reads-by-file")'` says what is
    left. An expression's parts are read through its shape where a ladder of cases has named it,
    and the left and right of the binary shapes by their part names (`kinds.named-part`, through
    `reflect.place`); the answer stayed the same, byte for byte. The solver's scope holds the packages
    its reflect runs on (`nums/part.ck`, `nums/reflect.ck`), so it loads them with refusals noted as
    surprises (`nums.go-on`), not faults: the change of `part.arity`'s result that the packages check
    plants is then refused as a conflict, where it first stopped the solver at its load.
  - *What `ground/rooms.ck` costs, and where.* Run alone in a named region and asked
    `make ask Q='region("/ck.NAME") saved("heaviest") | take(12)'`, its walk is the compiler's:
    `emit.floor` is entered 459 times and `emit.native` 314, and under them stand most of its walker
    steps. `op.spread`, the reading of an emitter row by spreading it into a recipe, is a fifth of the
    steps; spreading by a direct call for rows of up to eight parts answered the same and saved 1.6% of
    the instructions (`/usr/bin/time -l`), too little for a ladder of cases, and was not kept. Each shape
    of its `spans` is compiled once by each emitter, and `taken` reads the notes the passes left in
    that same compile (`built`), where it compiled every shape again: 60 compiles fewer, walker steps
    from 71.1 M to 66.3 M and instructions from 73.7 G to 70.1 G, the answer the same.
  - *What each full and deep target costs the machine*, measured one at a time with `/usr/bin/time -l
    make TARGET` on 2026-12-01 (processor seconds of the run itself are rows of its region, `saved("run")`).
    The heaviest by the processor: `held-back-packages` 993 s and 301 MB resident, `flow-translation-delivery`
    493 s (135 s since its codecs run after their starts, below), `ground-together` 90 s, `ground-isolated-slow` 70 s and 530 MB, `ground-files` 46 s; every full
    target but `ground-isolated` (513 MB) and `flow-projection` (183 MB) stays under 140 MB. The packages
    check now asks the base for its counts only, and the base skips its plants, its Go, the runs and
    mutations of its Rust and TypeScript and the read-back of the writer's BML: 993 s of the processor fell
    to 460 s, the six counts the same. What `CK_MEMORY_BYTES` reserves is address space, not memory: the
    isolated ground run passes with 768 MB as with 2 GB, at the same 350 MB resident, and the read-back of
    the writer's BML, given 2 GB, needs 256 MB (128 MB fills its nodes) and is given that. Bytes written
    were not seen by `time`, which counts no writes of the children.
  - *A codec runs after its start.* Each call of `translation/turn-codec.ck`, `assistance-codec.ck` and
    `discovery-codec.ck` loaded its packages again (`assistance-local.ck` or `discovery-local.ck`, some
    5.5 G instructions and 0.3 s of the processor), and the route receipts and turn bindings of
    `flow-translation-delivery` call them about 2,900 times: logged one by one, the codecs were 247 of
    the 251 s of `./ck` in the first 1,901 calls of the route receipts. The packages are now the codec's
    start (`CODEC_STARTS` in `translation/assistance.mk`, `$(call CODEC,...)`), so the region at rest
    after them is saved once in the image folder and entered by every later call: 0.13 G instructions
    a call. A start that loaded a package twice read its files again and passed the 64 reads an image
    can name (`assistance-local.ck` reads 59 files 148 times); a file read again for the same bytes is now
    the one read. The 2,445 calls whose inputs the two logs share answered the same bytes and exit codes.
    By `/usr/bin/time -l make flow-translation-delivery` with an empty image folder, the same hour:
    549 s of the processor before (571 s by the clock), 135 s after (153 s); its largest process 22 MB and
    30 MB resident; the images of its starts 16 MB and 37 MB of disk.
  - *The route's JSON, read in form.* What is left of `flow-translation-delivery` is processes: a run
    logged through scratch wrappers on `PATH` and over `./ck` started 21,862 jq, 4,647 openssl, 990 cmp,
    776 xxd, 534 od and 4,271 `./ck` (44 s of its 152 s by the clock: 1,526 `lens/to-canonical.ck`, 1,083
    turn codec, 804 `check-text.ck`), and spent 85 s user and 48 s system. One start costs 2.5 ms of a
    core for jq, 3.7 ms for openssl, 1.4 ms for xxd and 5 ms for the smallest `./ck`, whatever it reads.
    The jq calls are spread over about a hundred sites of `translation/*.mk`; none holds a tenth of
    them, so moving one site into a codec trades a jq start for a `./ck` start and saves nothing: the cut
    is a whole case in one process. Its first part is `translation/json.ck`, a reader and the two prints
    of jq (`.` and `-c`) in form, and `translation/json-codec.ck` around it. `ground/vectors.ck`, in
    the full run, holds it against what jq printed of `ground/json-vectors.ck` (every byte below 128,
    escapes, surrogate pairs, empty containers, a request, a reply and a decision of the route) and
    holds that it refuses what jq would read another way (a key twice, an exponent, a lone surrogate,
    `01`, bytes that are not UTF-8, a key twice below the top); the delivery flow holds it by a round trip of a receipt it has just
    written, in both prints. The same vectors hold `(id x bytes)`, the SHA-256 of a leaf's own bytes by the compiled
    leaf in the cell of id (on AArch64 the leaf of the SHA-256 instructions, 1.8 instructions a byte, where the walked
    `sha.of` takes about 260 K),
    against what openssl gave at the block boundaries. It is a second part of `id` and not an entry of
    its own: entries 0 to 127 are all taken, and a record names an entry below 128 by its number and an
    earlier record by 128 more than its place, so a 129th would read every stored file another way. It reads in two passes and keeps no record of two parts: the first
    finds where each value ends and notes it under the text and the place, the second builds the
    value from those places. By `/usr/bin/time -l`, it reads and prints a 50 KB receipt in 0.08 s (2.07 G
    instructions) and a 143 KB one in 0.23 s (5.63 G), about 1.6 µs of a core a byte; one pass that
    answered a record of the value and the place took 0.17 s, and two passes without the notes 0.41 s.
    jq did the 143 KB in 0.10 G instructions and a few ms, most of it its start: the Form reader is about ten times the
    work of a C program per byte, which is why a case is one process.
    A case of the route reads and prints a few hundred KB, so one process for it costs under half a
    second where its 100 to 300 processes cost seconds.
  - *No jq.* Nothing the delivery flow runs starts jq; it is not among the tools the checks look for. Where a check asked a
    receipt a question, the question is a row of `ground/receipt-rows.ck`, a path over the receipt's nodes
    (`translation/receipt-rx.ck`: each, stage-in, stage-has, parse, keys, all, array, alt, slice) asked by `ground/receipt-holds.ck`
    of the nodes of `ground/route-receipts.ck`, 156 facts in one process; where it edited a receipt to plant a wrong one, the edit is a row too
    (set, del, sub, append, slice, filter-out, map-where, map-values, reparse, push-copy, put-keyed) and `ground/receipt-plants.ck` writes the 59 receipts
    and banks of the route and the 2 of the scene in one process, byte for byte what jq and openssl wrote. A user asks a receipt
    with `translation/receipt-at.ck` and edits one with `translation/receipt-edit.ck`, the same rows on a receipt's file. What is not jq's any more
    but still has no second reader: the answers of the replies, the frames, the Unicode rows and the order of `route.unique` are what jq gave,
    kept as rows (`ground/route-reply-cases.ck`, `route-frame-cases.ck`, `unicode-reference.ck`, `route-order-cases.ck`, `wire-cases.ck`); a new
    Unicode version, or a reading of jq's that a new case needs, is a reviewed change to those rows, not a check. Rows cost what Form costs: the 59
    plants are 2.6 s of the processor in one start where their jq starts were 0.2 s; the 1,400 jq starts of the table of replies were 4 s and are 0.3 s.
    The flow's processes, counted through scratch wrappers on `PATH` and over `./ck`, scratch clones of 110fd61 and of the head, fresh keys, the same hour,
    load 7 to 10: `./ck` 1,249 and 1,048, `jq` 2,173 and 0, `openssl` 303 and 62, `xxd` 84 and 2 (3,809 starts and 1,112); 142 s of a core (user and system) and 88 s. `check-full`
    with every verdict ended, fresh keys: 107 to 118 s of the 213 and 343 to 356 s of the processor, the flow 88 to 100 s (82 and 90 s of the processor), where 153 s, 456 s and 132 s
    (124 s) at 0e49656 in the same hour. What started `openssl` and `xxd` is Form now: `translation/digest-stdin.ck`, `digest-path.ck`, `hex-stdin.ck`, `hex-digest-stdin.ck`, `socket-name.ck`, `answer-key.ck`,
    `base64-decode.ck` and `unhex-stdin.ck` are stored programs (a start of one is 8 ms, as an `openssl` start is), the key of a cached answer and a socket's name are the same bytes as before,
    and `git grep -w -E "openssl|xxd"` finds no recipe. The delivery flow, the same hour, fresh keys: 1,058 `./ck` starts, 62 `openssl`, 2 `xxd`, 143 s by the clock (100 s of a core) at 8cb33ca;
    1,111 `./ck`, none of them, 99 s (92 s of a core) after. `flow-participant-account` started 107 `openssl` and now none. A participant's key is Form's too: `participant/key-pem.ck` (a seed to a PEM, byte for byte
    openssl's), `key-public.ck` and `key-sign.ck` call libsodium through the door `host/ed25519.ck` opens for the verifier (`malloc`, `crypto_sign_ed25519_seed_keypair`, `crypto_sign_ed25519_detached`, `write`),
    held against the three vectors of RFC 8032 in every run and against `openssl` and `openssl base64` in the deep run where it stands. The one thing that is not Form's is the random seed: `head -c 32 /dev/urandom`,
    since `(file path)` reads a stream whole and Form has no read of N bytes from one (a door the bootstrap would need). The route's frozen references (replies, frames, Unicode, the order of `route.unique`) are rows of what
    jq said and have no second reader; the digests, hexes, base64 and keys have `shasum`, `od`, `base64` and `openssl` in the checks that run where the tool is. `check-full`, fresh keys, load 4 to 8, alternating trees: 103 to 108 s and 324 to 344 s of the processor with these changes, 103 to 109 s and 327 to 332 s without (a pair run at a load of 20 gave 191 and 149 s; the difference there was the load and the 5 s of the processor that the first form of `check-live`'s new cases cost, now 1.4 s); `check-deep` 468 s. `openssl rand` became `head -c 32 /dev/urandom` and Ed25519 goes through the libsodium host door.
  - *Policies 2 to 12 replay in one Form process.* `translate-route-replay` and `translate-route-verify` run
    `translation/route-replay.ck`, which reads the receipt with `json.read` and, for a receipt of another
    policy, answers nothing (`route.elsewhere`) and the recipe refuses it. Which policies, readings, repairs and
    qualifier modes Form takes is one row, `translation/route-forms.ck`, read by `route.run` and by the
    ground, replay and live programs; no shell route is left behind them.
    For policies 1 to 12 it runs
    `route.replay` (`translation/route.ck`): each request is JSON nodes printed by `json.pretty`, and the
    receipt's event must hold those bytes; the ledgers are `turn.ledger` nodes judged by `turn.judge` in
    the same process; the plan, the assessment and the delivery are the `assist.*` functions called in
    place; the decision is a node held against the receipt's by `json.same`, jq's `==`. The prompts are
    the prompt defines of `translation/*.mk`, read by the route and the replay, so both send one text.
    Policy 2 differs from 3 in its draft instruction, in the draft's `extra` being one string, and in one
    `turn-resolution` call where 3 asks a `turn-item` call for each dispute; `route.run` takes the policy.
    Policy 4 adds to 3 the two directional coverage reviews (`coverage-source`, `coverage-draft`, each
    scored by `turn.judge "turn-coverage"`), a repair of the draft's open events when coverage holds and
    the draft's evidence is open (`turn.judge` `open-events`, `partial`, `preserves`, then the turns
    reconciled again), the turn evidence and reviews in the audit, and `coverage` and `repair` in the decision.
    Policy 5 adds to 4 a reading of each side alone (`role-source`, `role-draft`) for a disputed event in one
    turn, judged by `turn.judge "reread-event"`, and the compare's `unaccounted` as an array of
    differences, kept in the decision as its compact JSON, with `complete`.
    Policy 6 adds to 5 a reading of the reviews' own reasons when coverage holds (`grounds`: each turn of
    both directions with its quotes and reason, a state for each, scored again by `turn-coverage`, so an
    admitted counterexample is `coverage-reason-conflict`) and, when the student is chosen, an inventory of
    the names of each side (`names-source`, `names-draft`): the segments must give each turn back whole,
    no name may start or end inside a word, and no name may stand in the other words as a word of its own,
    both by the class of each character (`unicode.in?`, the rows below); `turn.judge "name-coverage"`
    then holds that both sides bind the same names, or the teacher translates. `names` and `grounds` are
    in the decision. The live route at policy 6 is the same process.
    Policy 7 adds to 6 the final review of the teacher's wording (`final-*` steps): the fallback, then at
    most one revision of it (`final-revision`, the original with the reviewed attempt), each read for its
    qualifiers on both sides (`final-qualifiers-source`, `-draft`: the whole conversation, or each turn alone
    with `qualifier_mode` turn, where a quotation not found once in its turn is located again,
    `final-qualifier-location-*`), then covered in both directions with those readings and the final
    focus, its reasons read again and its names held as for the student; a wording the student already
    offered, a revision that changes no line, or a layout that differs is not reviewed again.
    `turn.judge "final-action"` delivers, revises or withholds; a withheld route answers provider none,
    no output and `output_sha256` null, and the recipe says so and exits 3 as the shell did. Each program
    answers its provider on its first line. The live route with no student begins at the fallback
    (`requested-teacher`).
    Policy 8 adds to 7 the review bank of edition 1 (rows of a dissent a reviewer kept, each for a source,
    a target and the digest of the wording it disputes): the student and each final attempt are held to the
    rows of their digest, a matched quotation grounded by `turn.judge "resolution"` (`retained-dissent`),
    and a disputed turn whose words recur, found by `turn.judge "review-contexts"`, carries the dissent
    (`carried-dissent`); no model is asked for it. The receipt names the rows it consulted
    (`review_witnesses`), and its replay takes them from the receipt or from a bank supplied. Editions 2
    and 3 of the bank are Form too: a disputed turn whose words recur under a changed context is asked
    of the 27B (`final-text-context-review`, then `-confirm` to clear), the reading held to the words by
    `turn.judge "resolution"` and to the shared-heading rule (`route.frame`, held on the lines of `ground/route-frame-cases.ck`
    by `ground/route-frame.ck`, and `route.complete`, held by `ground/route-complete.ck`); edition 3 links the prior wordings the bank keeps by content address and
    layout, and the student's text is reviewed the same way. The row lists `banks` (1 2 3). Anchored
    repairs are Form too (`repairs` lists `whole`, `anchored` and `grounded`): the 27B is asked for replacements
    inside the turns a retained dissent names (`final-wording-edits`), each is located by its bytes in the
    candidate and applied by `voice.apply-edits`, and a reply that cannot be located or applied leaves
    the attempt at `edit-evidence-open`. The grounded mode takes the findings of the scene history that carry the draft's scope
    (`basis` `local-review`), asks `final-edit-scope` for the smallest words of each witness quotation that carry it (six at a time),
    allows an edit inside those spans and inside the whole turns, keeps the answers in the record's `scope`, ends a repair that
    changes nothing as `no-change` and one with no editable turn as `scope-open`; the recurring objection of an edited turn is
    read again with its own prompts and schema (`edited_evidence`). A recipe that refuses says why on its errors.
    Policy 9 adds to 8 the whole-name rebinding of the names partition (`route.rebind`, `route.whole-names?`, `route.lexical`):
    a reading whose text lost punctuation is bound back to the original by the order of its lexical characters (the
    characters that are not punctuation and the punctuation between two of them, by the class of each, the
    rows below), each reported name must stand at its place in the original, the gaps are the original's own, and
    names split across only a dash, a connector, an apostrophe or a middle dot are refused. `ground/route-rebind.ck`
    holds it against the shell's own `rebind` on the readings the flow keeps with the answers the shell gave. The shell's
    class of connectors, written `\\u0027` in a jq string, did not mean an apostrophe and did mean `u`, `0`, `2` and `7`;
    Form takes the apostrophe and the dash, connector and middle dot the shell named, and the two readings that differ
    are two cases of that table.
    Policy 10 adds to 9 the reading of commitments (`commitments` in `route.run`): a focus question over the source's turns
    (the reply is frozen and not asked again), the force of the source and of the draft for each focus (the source's frozen
    too), their comparison by `turn.judge "commitments"`, a confirmation of the contrasts that differ, a negation reading of
    the foci whose polarity is negative or whose force is a denied pledge, and the binding of each confirmation to the force
    it follows (`commitment-binding`). It runs for the student after the names (a drift, an open or an incomplete reading
    keeps the teacher, and its record is `student_commitments`) and for each final attempt after its names (a drift
    is `commitment-drift`, and a disputed turn kept word for word in the next attempt is `unchanged-disputed-turn`).
    Six receipts of the shell's route are kept (`commitment`, `commitment-student`, `force-negation`,
    `force-negation-drift`, `force-open`, `force-held`) and Form writes each byte for byte. The checks of a model's reply that these readings make (the keys, the ids in their order, a word with a character
    that is not a space, the enums, the counts and the turns in range) are held on a table of replies
    (`verify_route_replies`, `ground/route-replies.ck`, the rows of `ground/route-reply-cases.ck`): well formed, a key missing, added or twice, out of
    range, out of order, blank, of another kind, outside its enum, and content that is not one JSON value. The answers are the
    ones jq's filters gave when the shell's route was deleted, kept as rows and changed only by a reviewed change; they are
    the same for the focus and rows of the commitments, the plan, reading and anchor of the references, and the design, reading
    and candidate language of the contrasts, except that an exponent in a number is refused by `translation/json.ck` where
    jq read it, and those cases are kept as refused.
    A frozen focus reply that failed its check is reused in the next stage as the shell's was; no case covers it.
    Policy 11 adds to 10 the reading of references (`references` in `route.run`): a plan of the references of the source
    (frozen in the holding and kept while it is valid; the draft's plan stands in when the source's has no item), a reading of
    each side giving the marking, situation and affiliation of each item, a second question that anchors each reading's
    context in its turn (a context the turn does not support is emptied), and their comparison by `turn.judge
    "reference-comparison"`. The source's reading is kept with its plan and not asked again while the plan is the same. A
    drift keeps the draft's lines of the items that differ and the record that held them (`reference-drift`, or
    `unchanged-disputed-turn` when the next attempt keeps one word for word), and that dissent is looked at before the
    commitments'. Two receipts of the shell's route are kept (`ref-correction`, `ref-student`) and Form writes each byte for
    byte; the shell's code for references and for commitments is deleted.
    Policy 12 replaces the commitments and the references by the contrast tests (`contrasts` in `route.run`): for each turn a
    design of up to three listener tests from the source's and the draft's current turn, a reading of each by the source's
    and the draft's wording with the two alternatives in opposite orders, a comparison by `turn.judge "contrast-testimony"`,
    and, for a test that differs, a second reading in the other orders of the disputed tests of each turn (a disagreement
    that does not hold in both is open). A drift keeps each differing test with the draft's turns before it
    (`route.contrast-remember`); a later candidate that keeps those turns word for word is `contrast-drift` (the revision:
    `unchanged-disputed-turn`) with the retained findings as its record (`route.contrast-retained`), and the same current turn
    after other turns asks the test again (`route.contrast-questions`); `ground/route-contrasts.ck` holds those three on
    the scenario the shell's check held. A side whose coverage reading finds the target language disputed is checked by
    reading the candidate alone (`candidate-language`), and a language held for each turn lets the coverage be scored again.
    Seven more receipts of the shell's route are kept (`testimony-ref-correction`, `testimony-ref-student`, `qualifier-retry`,
    `qualifier-refused`, `contrast-language`, `contrast-refused`, `contrast-position`) and Form writes each byte for byte, and
    eleven plants (an event dropped, a reply, a request, a confirmation, a language and a record changed) are refused at the
    step they touch. The scene and linked readings are Form (`translation/route.ck`: `qualify` reads each
    side in its own language, `scene-grounds` asks each turn's observations, `scene-keep` and `scene-revisit` carry an
    objection whose words recur and read its context again, `links` plans and reads the cross-turn references and keeps a
    differing one); seven receipts of the shell's route are kept (`scene-clean`, `scene-refer`, `scene-carry`, `scene-correct`,
    `scene-student`, `link-whole`, `link-clean`; the first four and `link-whole` are the shell's own cases, `scene-student`
    and `link-clean` were captured for the student's own scene and links) and Form writes each byte for byte, replay gives the
    output, and six plants are refused at the step they touch. The grounded repair (`link-correct` and `link-outside` with
    `ROUTE_REPAIR_MODE=grounded`) is Form too: two more receipts of the shell's route are kept (`link-grounded`, `link-outside`), Form writes
    each byte for byte, replay gives the output and five plants are refused at the step they touch. No recipe of the shell route is left in
    `translation/*.mk`; the prompts are the rows of `translation/prompts.ck` (`route.prompt`, and `translation/text-of.ck` for the shell that still sends one), and `route.complete` is a bind that `ground/route-complete.ck` asks alone. A history of
    objections is sorted by `route.unique`, which follows the order of jq's sort (null, booleans, numbers, strings, arrays, objects); `ground/route-order.ck` holds that order on a table of values, no ground case holds more than one objection. Policy 1 (student, obligations, compare; no turns) is Form too: the route skips the turn check at policy 1,
    asks the compare without the turn entailment and the ledgers, and leaves `turns` out of the record; its two shell receipts
    (`policy1-two-findings`, `policy1-changed`) are kept and Form writes each byte for byte. The shell's `changed` fixture did not hang
    in a pristine tree (both ran in a second or two at version 1), so the earlier hang was not in the reference.
    The replay of each case of policies 1 to 12 must give the writer's output, and the altered receipt
    and six plants (an event dropped, a reading added, a reply, a request, a role and the decision
    changed) are refused, each at the step it touches. By `/usr/bin/time -l`, one case at a time, the same
    hour: 2.6 to 5.7 s by the clock, 2.2 to 4.9 s of a core, 58 MB resident and 55 to 120 jq, 15 to 25
    openssl and 10 to 19 `./ck` before; 0.34 to 0.39 s, 0.30 to 0.35 s, 22 MB and one `./ck` after.
    Nearly all of what is left is loading the start, below.
  - *The ground writer of policies 1 to 12 is one Form process.* `ground-route-receipt` runs `ground/route-receipt.ck`:
    `route.write` runs the replay's own `route.run` with a provider in the receipt's place. Each exchange
    is asked of `route.sample` (`ground/route-sample.ck`, the sample's answers as rows by fixture), the
    events are kept as nodes, and the receipt is printed once by `json.pretty`. The delivery flow holds
    each case of policies 1 to 12 against the receipts the shell's writer wrote before its path for
    that policy was deleted, kept as nodes in `ground/route-receipts.ck`, each event once by the digest of
    its compact JSON and a receipt as the list of those ids (759 KB for the 25 receipts of policies 2 to 6
    before, 219 KB after; 294 KB with the eight of policy 7, 301 KB with the three of policy 8), and printed again by
    `ground/route-reference.ck`; `ground/route-keep.ck` keeps a receipt, and keeping a kept one changes nothing: the Form writer and its replay must give them byte for byte. They change
    only by a reviewed change, never by a check. Policies 2 to 7 are Form end to end: the shell refuses
    their receipts (`ROUTE_REPLAY_SHELL`) and never writes one; `translate-route-local` never took
    policies 2 and 5 and still refuses them. `ground/route-same.ck` names the first step two receipts differ at, and
    eight plants, a provider answering another fixture, are told apart at the student, turn-draft,
    turn-item, role-draft, repair, obligations and compare steps, one of them policy 2's receipt against
    policy 3's at the draft's request; a receipt of policy 2, 4 or 5 that claims the policy before it
    (3 for 2) is refused at the first step the policies part. By `/usr/bin/time -l make ground-route-receipt`, the same hour: `two-findings` 5.0 s by
    the clock, 4.5 s of a core and 58 MB resident through the shell, 0.40 s, 0.36 s and 23 MB in Form;
    `truncated`, which the shell ends after two exchanges, 0.21 s and 0.32 s. The live route at policies 3, 4 and 6
    (`translate-route-local`) is the same Form process, `translation/route-live.ck`: `route.write` takes
    the digests of the weights and the server as parameters (the ground passes those of the words
    "weights" and "runtime"), and the provider of `translation/live.ck` posts each request through
    `translation/http.ck` (HTTP/1.1 over the door: a body of `Content-Length` or to the end, a chunked
    one refused) to the student's unix socket (`ROUTE_STUDENT_SOCKET`) or, unless the answers hold it,
    to the shared model server's, and keeps a new answer by the digest of the weights, the server and
    the request with `(file p r store)`. A student that cannot be asked is recorded as curl's failure
    is, `{"transport_exit":7,"partial_base64":""}` for no peer, 28 for one that has not answered within
    its seconds, 22 for a status of 400 or more and 63 for a body over 1 MiB; a model server that cannot
    be asked answers the empty reply the shell kept; a reply that is not UTF-8 is kept as
    `non_utf8_reply_base64`. Each exchange has curl's deadline, 180 s for the student and
    `LOCAL_MODEL_TIMEOUT` for the model server, given with its socket: `(file p r seconds)` waits for
    the peer with `poll` until then. The delivery flow holds it: from answers kept from the
    `two-findings` receipt and a student `nc` stands on a unix socket it writes that receipt byte for
    byte; with no student it records 7 and falls back; with a student that takes the request and never
    answers, given one second, it records 28 and falls back; at policy 4, from the answers of the
    `repair-role` receipt, it writes that receipt byte for byte. `route.run`'s test that the passage is
    text, and `route.every`, took a `nothing` as a pass (`seq` passes it on); they test it with `when`
    now. The passage cannot reach that test unreadable: the inbox refuses it first (`utf8`), and the
    flow plants that. Not run: the route against the real 27B and a real student. The digests come from the recipe, which names
    the server's socket by them, since `file` reads into the text, 1 GiB, and the weights are 16.8 GB;
    `(id path file)` now hashes a file in pieces of 1 MiB (entry 78), about 62 MB a second, against
    openssl's 7 s for the weights: the route does not use it yet. Next, the scene and linked readings.
    Builder 170 (Cursor, 2026-12-08): `form/route-real.ck` owns that gap as Form (`nums.load-search`):
    parts name route-real-27b-unrun / real-student-unrun / weight-digest-unused-by-route /
    piece-hash-unused-by-route; `route-real-emit` refuses with `refuse-not-yet`;
    `form.route-real` answers `route-real-gap-held`. Run against real 27B and student, and
    piece-hash for weights, are not written. Known by running:
    `ground/route-real-gap.ck` (17 meaning yeses).
  - *A character's class is rows, of Unicode 16.0.0.* The general category of every code point, 0 to
    10FFFF, is a row `(unicode.range first last category)` of `translation/unicode-categories.ck`, one a
    run of one category, the gaps of UnicodeData.txt written `Cn`; White_Space, which jq's `\s` reads, is
    the rows of `translation/unicode-space.ck`. `unicode.category-of` answers a code point's category by
    a search of the rows, and `unicode.in?` whether it is of some classes, `"L"` for every letter
    (`translation/unicode-classes.ck`); there is no C operation for it. Whether a text holds a character that
    is not White_Space, jq's `test("\\S")`, is `unicode.word?`, a search of those rows; it replaced a
    hand-written ladder of the same bytes in `translation/json.ck`, and over every code point to 30FF, FF00
    to FFFF and E0000 to E007F, alone and between a space and a tab, the two gave the same answer. 16.0.0 is the version jq's
    Oniguruma (6.9.10) reads. `make unicode-rows UCD=folder` writes the rows again from that folder's
    UnicodeData.txt and PropList.txt (`translation/unicode-rows.ck`); when jq moves to another version,
    someone runs it and reviews the change, and no check writes them. Run over unicode.org's own files of
    16.0.0 (UnicodeData.txt sha256 ff58e582…edb48f, PropList.txt 53d61450…548583), it writes both
    files byte for byte as they are kept. The delivery flow holds the rows against what jq 1.8.2 answered of that version: the general category of
    the 1,112,064 code points a JSON text can hold, White_Space, and the letter, punctuation and space
    classes at the first and last code point of every run (`ground/unicode-held.ck` over the rows of
    `ground/unicode-reference.ck`, kept when nothing read jq any more); the 2,048 surrogates are not asked, and a run of another category and a class the reference does not
    give are planted and named.
  - *The model servers' JSON is one Form codec, with no jq.* `translation/wire.ck` builds and reads what `discovery.mk`,
    `semantic-model.mk`, `embedding.mk` and `mlx.mk` sent through jq (`translation/wire-codec.ck` is its call, a mode on fd 3
    and the inputs on stdin and fds 4 to 8; the requests' templates and the schema of a reading are rows of
    `translation/wire-rows.ck`): the discovery policy and request, the verdict, the meaning request and its reply as the
    words of its suggestions, a discovery receipt (its shape, version, digests, pairs, a pair's request and reply, a record),
    the tokenizer and embedding exchanges, an MLX `config.json` and the header of a cache. `ground/wire-cases.ck` holds
    176 inputs good and planted wrong with the bytes the shell's own jq gave of each (`ground/wire-held.ck`, a request byte
    for byte, a refusal a refusal). The discovery replay, verify and combine and the meaning verify run in the delivery flow;
    the live paths (`meaning-discover-local`, `meaning-read-local`, the relay's worker and `relay-encode`) need a model server
    or weights this tree has not, so their Form is held on those cases and not run live. A whole number written `3.0` is read
    as `3` by `json.int` where jq kept its text; a JSON text with a key twice below the top, which `json.read` dropped from
    its object and read, is refused now at any depth (`ground/json-vectors.ck`).
  - *A door to a local peer.* `(file path request)`, a second shape of `file` as `(id x bytes)` is of
    `id`, connects to the unix socket at `path`, writes the request whole, and answers what the peer
    sends until it ends, read as a file is (`h_exchange` in `bootstrap/ck.c`, one host function). No word
    was added, since the word table is full. A fail that goes back over it does not unsend the request,
    as with `host`, but it is not refused under an open choice: so refused, an exchange inside a plain
    `let` faulted `irreversible`, and a provider called inside the route could never ask. A start that asks a peer is not saved. `check-live` holds it against a peer `nc` stands on
    a unix socket: the request reaches the peer byte for byte, the reply comes back byte for byte, and a
    path with no peer answers nothing. Its third shape, `(file path bytes store)`, writes a file whole to
    a name of its own in the same folder and renames it to the path (`h_file_write`), for the answers
    the live route keeps. Form could write through `host` (creat, write, rename), but a host call under
    an open choice faults `irreversible`, and the route asks its provider under one.
  - *A start names every file it read, 2026-12-02.* Counted with the files the boot reads before it
    (`form/walk.ck`, `form/digest.ck` and theirs), `assistance-local.ck` reads 69 files and the turn
    codec's start 71, and an image named at most 64 (`READS` in `bootstrap/ck.c`): such a start was never
    saved, and every call of the assistance and turn codecs loaded its packages again, 0.47 s of a core.
    The list of what a start read now grows with it, and the saver takes as many rows as it holds; a start
    that cannot be named (no memory for the list) says so on stderr once. `check-ice` holds a start that
    reads 80 files: saved, and entered as it was. `make flow-translation-delivery` alone, `/usr/bin/time -l`,
    the same tree and hour: 772.3 s by the clock and 682.7 s of the processor before, 145.8 s and 87.8 s after.
  - *An image is named by what its start read.* An image was named by the directory its start ran in and
    checked by the `stat` of each file, so in the user's shared folder (`./ck` with `CK_IMAGES` unset,
    64 MB) every checkout kept its own copy of each start and a dozen of them pushed each other's codec
    starts (11 MB each) out. The pages a
    start saves hold nothing of the checkout: built cold in two checkouts at one commit, the add start's
    and the discovery codec's pages and extents are the same bytes; only the rows of the check named the
    checkout's paths. An image is now named by the start's paths as given (those under the executable's
    folder named from it), the executable's `LC_UUID`, the layout and the port, then by the id of every
    file the start read, with its bytes kept in the image after the pages. A checkout enters it when each
    file's `stat` is the maker's, or the bytes are the same; it then keeps a witness beside the image (a
    few KB, its own signatures), so its later entries check by `stat` alone. A checkout's own image goes
    when its files no longer hold. `check-ice` and `check-image` hold this with two checkouts.
    By `/usr/bin/time -l`, this machine, the same hour, before and after: the discovery codec start
    cold 14.0 G and 15.7 G instructions (the saver now hashes what each part read, three parts), 29.4 MB
    and 30.8 MB at most; entered by its maker 99.9 M and 76.5 M (the check is read with `peek`), 4.4 MB
    and 4.3 MB; entered from another checkout 85.6 M after a first entry of 412 M, where that checkout
    used to start cold; its image 10.9 MB and 12.6 MB. The add start entered 59.7 M and 62.3 M, since
    `region/rest.ck` is 132 KB where it was 74 KB; cold 10.3 G and 11.3 G. Two checkouts running the add
    start, the codec start and the start of `region/all.ck` keep 27 MB in the folder, one copy of each.
    `make flow-translation-delivery` after the change: 150 s by the clock, 132 s of the processor, 32 MB
    resident.
  - *One folder for every checkout.* What `make` runs saves its images in the user's folder, as `./ck`
    run directly does; a check that must start cold makes its own. An image's last use is its modified
    time, set by its save and by every entry (and on the witness the entry read), and eviction removes
    the one used longest ago; the access time the host kept also moved when a start only looked at an
    image it did not enter. After a save, each other image under the same start name whose maker no
    longer holds it is removed: its check now keeps the directory the start ran in, so the rows the maker
    named from there are read where the maker read them. A checkout's own stale image already went when
    it next tried to enter it. The cap is 256 MB, from 64 MB. How it is known: three scratch checkouts at
    the same executable and three contents of the compiler's files, each running in turn the add start,
    the discovery and assistance codec starts and the starts of `lens/all.ck` and of `region/all.ck`, one
    folder, `/usr/bin/time -l`. One content's five images are 49 MB. At 64 MB the second round ran every
    start cold again (the add start 10.9 G, the codecs 4.6 G and 6.8 G); at 160 MB and at 256 MB the
    folder held 148 MB, 15 images, and every start of the second and third rounds was entered, 86 to 170
    M instructions (an entry tries the other contents' images under its start name first, 20 to 60 M
    each, in the order of their names). With one checkout removed and another moved to a fourth content, that
    one's next round saved its five and the folder went from 15 images to 10, 99 MB: its own five were
    replaced by their maker and the removed checkout's five by the new saves; the third checkout's five,
    whose maker holds them, were kept and entered. `check-ice` holds an entry moving the last use, the
    image used longest ago going over the cap, and the replacement. Open: a checkout that entered
    another's image by its witness loses it when the maker moves on, and starts cold once.
    Builder 224 (Cursor, 2026-12-08): `form/checkout-witness.ck` owns that gap as Form (`nums.load-search`):
    parts name witness-entry-loses-image / maker-move-drops-checkout /
    cold-start-after-witness-loss / check-ice-witness-unheld; `form.checkout-witness-emit` refuses with
    `refuse-not-yet`; `form.checkout-witness` answers `checkout-witness-gap-held`. Witness entry that
    keeps an image after the maker moves on is not written. Known by running:
    `ground/checkout-witness-gap.ck` (17 meaning yeses).
  - *A start is saved once.* A start of several parts saved after each part that came to rest, and the
    next part's save removed that image in the same process, so the first part was written and hashed for
    nothing and every file was hashed again at every part. The builder now copies the region's pages at
    each part at rest, copy on write, in place of the earlier part's copy, and when the start is over,
    before its program runs, `region/rest.ck` writes and hashes the longest part that rested, once. When a
    later part did not rest (it read the clock), the region as it is then is copied too and put back
    after the save, and the image is the one that part alone saves: `check-ice` compares their bytes. By
    `/usr/bin/time -l`, this machine, the same hour, an empty image folder, before and after on one base:
    the add start cold 10.93 G and 10.45 G instructions, 15.8 MB at most both; the discovery codec start
    cold 15.16 G and 14.50 G, 30.9 MB and 31.0 MB, the same answer; entered 59.6 M and 56.3 M, 72.2 M and
    68.9 M. Measured by scratch variants of the saver earlier: without any save 10.17 G, saving each part
    but hashing nothing 10.39 G. What stays above that is the digest over the 616 KB the add start reads,
    `form/digest-recipes.ck` run by its compiled leaf at 0.49 K instructions a byte.
  - *One folder for every checkout.* What `make` runs saves its images in the user's folder, as `./ck`
    run directly does; a check that must start cold makes its own. An image's last use is its modified
    time, set by its save and by every entry (and on the witness the entry read), and eviction removes
    the one used longest ago; the access time the host kept also moved when a start only looked at an
    image it did not enter. After a save, each other image under the same start name whose maker no
    longer holds it is removed: its check now keeps the directory the start ran in, so the rows the maker
    named from there are read where the maker read them. A checkout's own stale image already went when
    it next tried to enter it. The cap is 256 MB, from 64 MB. How it is known: three scratch checkouts at
    the same executable and three contents of the compiler's files, each running in turn the add start,
    the discovery and assistance codec starts and the starts of `lens/all.ck` and of `region/all.ck`, one
    folder, `/usr/bin/time -l`. One content's five images are 49 MB. At 64 MB the second round ran every
    start cold again (the add start 10.9 G, the codecs 4.6 G and 6.8 G); at 160 MB and at 256 MB the
    folder held 148 MB, 15 images, and every start of the second and third rounds was entered, 86 to 170
    M instructions (an entry tries the other contents' images under its start name first, 20 to 60 M
    each, in the order of their names). With one checkout removed and another moved to a fourth content, that
    one's next round saved its five and the folder went from 15 images to 10, 99 MB: its own five were
    replaced by their maker and the removed checkout's five by the new saves; the third checkout's five,
    whose maker holds them, were kept and entered. `check-ice` holds an entry moving the last use, the
    image used longest ago going over the cap, and the replacement. Open: a checkout that entered
    another's image by its witness loses it when the maker moves on, and starts cold once.
    Builder 224 already owns this witness-entry residual via `form/checkout-witness.ck` (restated here).
  - *A file is hashed once a start.* A start of several parts saves after each, and the region is put back
    after each save, so the id of every file was made again at every part. The builder now keeps, beside
    each file the start read and beside `region/rest.ck`, a cell outside the region (33 bytes: the id and
    whether it is known), the saver fills it the first time and later parts read it. By `/usr/bin/time -l`,
    this machine, the same hour, an empty image folder, before and after on one base: the add start cold
    11.14 G and 10.89 G instructions, the discovery codec start cold 15.64 G and 15.11 G, the same answer.
    Open: the aim of 10.3 G is not reached. Measured by scratch variants of the saver on the base before
    this: without any save 10.17 G, saving but hashing nothing 10.39 G, saving only the start's last part
    10.60 G. What stays is the digest itself (`form/digest-recipes.ck` run by its compiled leaf, 0.49 K
    instructions a byte once `form/digest.ck` is compiled, about twice that in the walker start's first
    part, which runs the seed's) over the 616 KB the add start reads, and the first part's save, whose
    image the second part's save removes in the same process.
    Builder 226 (Cursor, 2026-12-08): `form/cold-aim.ck` owns that gap as Form (`nums.load-search`):
    parts name cold-start-aim-unreached / digest-dominates-save /
    first-part-save-removed / hasher-cost-unlowered; `form.cold-aim-emit` refuses with
    `refuse-not-yet`; `form.cold-aim` answers `cold-aim-gap-held`. Cold start at the 10.3 G aim
    with digest cost lowered and first-part save kept is not written.
    Known by running: `ground/cold-aim-gap.ck` (17 meaning yeses).
  - *The local model.* `flow-translation-delivery` starts no model: its parts replay retained receipts
    (the route receipts ask `ground-route-receipt` and `translate-route-replay` for each of their
    cases). The model is started by the reading, discovery, assistance
    and route targets through `LOCAL_MODEL_START` (`translation/semantic-model.mk`). Each started its own
    server and hashed the 16.8 GB weights twice (7 s each); one server is now shared by every case and
    checkout, through a socket named by the digests of the weights and the server, started apart from the
    run's process group and stopped by a watcher after `LOCAL_MODEL_IDLE` seconds unasked (seen to stop
    65 s after a 40 s idle). A file's digest is kept beside its size, time, inode and change time, and an
    answer by the digest of weights, server and request, each asked at temperature 0 with a seed. Seen with
    the 2 GB `form-llama-vital-ground` model: a reading took 6.5 s with a cold server, 2.1 s asked again of
    the shared one and 1.6 s answered from the kept answer, the readings the same; the replies differ only
    in their bytes of time and id, so their digests differ as they did between two cold servers. The 27B
    was not loaded for this, since another session's server held 28 GB of it (`-np 3 -c 24576`, started by
    hand, not by these targets); the shared server keeps the targets' one slot of 8192, where a reading
    uses some 280 tokens. What an
    operation gives is read from its row of `form/operations.ck` (an int, a yes or no, or nothing),
    where `kinds.operation` kept lists of its own; no row of the answer moved. Asked where the newly
    read operations are called: `make ask Q="lines {., count(open ** :r.call [.target = 'nothing])} [.1 > 0]"`
    finds them in `nums/conditional.ck` (2) and outside the scope, `bind` in `nums/part.ck` as a
    statement, so no field the answer holds took their kind.
  - *The seconds in the rows of `ground/units.ck`*. A row holds its lane, whether it is full or deep, its name and
    what it covers. A target that ends as expected leaves the seconds of the processor it took beside its verdict,
    and each full run prints what the rows marked full and deep took when they last ran on the machine.
  - *The kinds table as a stored file*, `nums/kinds.ck`, and `make kinds` as a step after every change of a package.
    It is the solver's answer, made in 4 s by the targets that read it when a node file is newer than it, and git
    does not hold it: the user's cache keeps it under the digest of `ck` and every node file, side by side, so a
    branch switched to and back, or a second checkout at the same content, copies it in 0.1 s. Its scope was a list of 81 packages kept inside it; it is now asked: every component package
    among the node files under the tree, but those under a prefix that a row of `nums/scope.ck` sets apart (one row,
    `ground/`, with its reason). The tree holds 85: `nums/measure.ck`, `nums/query.ck`, `nums/reflect.ck` and
    `translation/turn-ledger.ck` had never been added to the list. Asked over the 85, every one of the 303 rows the
    81 gave is there unchanged, with 54 more for the four, and the conflicts are the same 26. The packages check
    holds the conflicts and the fields without a proof against origin/main, like the compilers' counts.
  - *Counts quoted on the pages* that a query gives are replaced by the query where this work touched them.
- **What stays, because someone decided it.** The rows of `ground/repository.ck` (which kinds of file the
  repository holds), of `nums/packages.ck` (the name each package takes in a language), of `nums/reasons.ck`
  (why a field is open by design), the room for 86 tests, the 213 s and which units are deep. `nums/libraries.ck`
  stays too: asked, each row is a chosen part, in a chosen order, of the packages its package reaches by the
  entries it names (29 of its 31 rows lie inside that closure, and the two metal lenses name
  `nums/word-target.ck` beside it), so it is what a rendering links and not a copy of the calls. The rows of
  `nums/compilers-apart.ck` stay too: which packages are not held to the compilers, and why. Still kept by hand
  in the check: the five whose Rust and Go the drivers run (the encoder, the alphabet and its model, the resolver,
  the substitution), a choice of what is run, not a copy.
  Builder 240 (Cursor, 2026-12-08): `form/hand-drivers.ck` owns that gap as Form (`nums.load-search`):
  parts name five-drivers-by-hand / rust-go-driver-choice / encoder-alphabet-hand /
  resolver-sub-hand; `hand-drivers-emit` refuses with `refuse-not-yet`; `form.hand-drivers`
  answers `hand-drivers-gap-held`. Deriving the driver set from rows instead of a hand choice is not written.
  Known by running: `ground/hand-drivers-gap.ck` (17 meaning yeses).
- **What asking showed.** Each was an answer that surprised, seen in the run:
  - A list of the node files kept by hand, `ground/files.ck`, lacked 45 node files of the tree, and the count of
    bare reads read that list: eleven of the files it lacked hold half of them (`region/rest.ck` and
    `nums/kind-infer.ck` the most; `make ask Q='saved("bare-reads-by-file") | rsort(.1) | take(3)'`). The list is
    gone: the lens round trip, the count and the kind check read every stored node file under the tree as it
    stands when they run.
  - The lexicon names the parts of `b.object` `shape`, `fields` and `ctor`; `nums/blueprints.ck` declares one
    variadic member, `parts`. A part asked by name is looked for in both (`reflect.place`).
  - The counts by package that `nums/kinds.ck` stores are, in four of their eight columns (open, unproved, owed,
    unread), the tally of the reasons the same file stores, joined to the declaring package: 123 rows, the same
    bytes (`saved("reasons-by-package")`). Its 23 `shape` findings are answered from the packages
    (`saved("makes-off-blueprint")`).
  - A method call cost 48 walker steps with the smallest body, 31 of them in `nums.method-key`, which made two
    records by `all` over `choice` to find the cell the method is held in. Now the class holds each method a second
    time under `(CLASS nums.method-key METHOD)` (`nums.class-part`), a key the call builds with one `join` from the
    receiver's blueprint and a quoted list: `(call (held (join (blueprint $0) (quote (list nums.method-key M)))) ..)`,
    14 steps with the same body (100,000 calls of `q.run` on a step that answers its subject, by the cost rows of
    the run, before and after). It serves every component package. The query engine's own cell for a step's method
    is gone: `q.go` is the method call, 10 steps a step where it was 21, and the bare-read query takes 19.0 M steps
    in bound recipes where it took 28.7 M, 1.53 s of the processor where it took 1.91 s (run back to back). The
    limit: the second key does not hold the class's shape, so a class declared again in the same layer without a
    method it had keeps the old method under that key. No flow was seen to do so: the packages check and the full
    run answer as before.
- **How fast.** On this machine, by `/usr/bin/time` under `make ask`: asking nothing 0.07 s; reading the 582 node
  files 0.12 s; walking their 465,375 nodes 0.27 s, and 1,326,433 with blueprints 0.54 s; the bare-read count
  0.91 s, where the program it replaced took 1.80 s over fewer files; a test of every node against a word 3.1 s.
- **An interface with holes, and what it gave the query package.** `q.step` is an interface with two holes,
  `(r.type q.step (b.template 2 (b.interface (b.method q.run (b.function (b.hole 1) q.step (b.hole 0))))))`: the first
  hole is what a step takes, the second what it answers. A class instances it with its own kinds,
  `(b.interface (b.instance q.step (list b.anything int)))` (`q.size`), and a kind that means any step is the instance
  of two `b.anything` (`q.go`, the members `q.left` and `q.right`). `nums.conforms-method` is unchanged: the class's
  interface is asked through `nums.interface-declaration`, which fills the holes by `nums.apply-template`
  (`e.template-arity` where the arguments are not as many as the holes), and the method must have the type the filled
  interface gives, the receiver put in (`e.interface-method-type`). A value fits an instance of an interface where its
  class instances the same interface with arguments each equal to the one asked for or open (`b.any`, `b.anything`):
  `nums.instance-fits`, in `value-fits`. The solver reads an instance as its interface (`kinds.erase`, erasure as
  Java does it): the classes keep `overrides?`, and the 18 steps whose kinds the solver proves say them
  (`q.size`, `q.count`, `q.arity`, `q.sum` a number, `q.word` a text, `q.blueprint` a root, `q.not`, `q.eq`, `q.ne`,
  `q.lt`, `q.le`, `q.like` yes or no, `q.make`, `q.tally`, `q.group`, `q.join`, `q.cross` lists, `q.parameters` a
  `reflect.part`). Every step takes any subject, so its first hole is `b.anything` in all 60 classes: a step on a
  subject of another kind fails or answers nothing, which a typed subject would turn into a fault at the entry. The
  helpers that take the subject (`q.under`, `q.over`, `q.below`, `q.wanted`, `q.given`, `q.product`) say so with
  `b.anything`. Measured by the solver before and after: unproved 2065 -> 2056, declared 305 -> 348 (the helpers and
  the new functions' parameters that take anything), conflicts 26 -> 26. What is still `(q.step b.anything
  b.anything)` is a step whose answer is a part of its subject or a join of the steps it runs (`q.at`, `q.part`,
  `q.then`, `q.self`): a result that depends on the subject needs a class with holes of its own, which is not built.
  The writers write an interface with holes and the classes that instance it (`ground/holes-package.ck`, one
  interface of two holes, three classes of three kinds, two functions that call through the interface; the check
  `held-back-packages` builds and runs it): TypeScript `interface Step<Subject, Answer>`, Go `type Step[Subject any,
  Answer any] interface`, Java `interface Step<Subject, Answer>` (a method that implements it is written with boxed
  types, `Long run(Long subject)`, and `==` between two such arguments compares objects), C# `interface Step<Subject,
  Answer>`, Python `class Step[Subject, Answer](Protocol)` (PEP 695, Python 3.12 or later), BML `class Step<Subject,
  Answer>` (written, not read back), Rust `trait StepTrait<Subject, Answer>` with the alias `Step<Subject, Answer> =
  Rc<dyn StepTrait<Subject, Answer>>` (every kind but a class is a `Val` there, so the instances of one interface
  differ in the Rust only by name). The names of the holes are a row of `nums/names.ck`
  (`(write.names holes.step no (list "subject" "answer") (list))`), as the names of a function's places are. Each
  language that has generics writes it; none is left out. A class with holes of its own, a function with holes, and the
  query package itself written in a language (it has no row in `nums/packages.ck`) are not built.
    Builder 142 (Cursor, 2026-12-08): `form/holes-class.ck` owns that gap as Form (`nums.load-search`):
    parts name class-with-holes-missing / function-with-holes-missing / query-package-unwritten /
    subject-dependent-step-open; `holes-class-emit` refuses with `refuse-not-yet`; `form.holes-class`
    answers `holes-class-gap-held`. Class/function with holes and a written query package are not
    written. Known by running: `ground/holes-class-gap.ck` (17 meaning yeses).
  A query is walked, not made into one recipe. The lens, the kind solver, the writers and the
  observer do not read through reflect yet, and a recipe says only its parameters, result and arity. Form has no
  program that lists a folder, so the files of the tree come to a query from the Makefile's `find`. No variables and no
  arithmetic. One region to a query; a far region's nodes are built on this side by `region/region.ck`, its
  tables of words and bytes have no rows, and a recording is no source. What the form took and what fell is asked
  as a cell (`cell('form.falls)`) and was not run against a compile. `saved("run")` read the rows of another
  full run while it went, by hand.

    Builder 143 (Cursor, 2026-12-08): `form/query-reflect.ck` owns that gap as Form (`nums.load-search`):
    parts name query-walked-not-recipe / reflect-unread-by-tools / form-no-folder-list /
    query-one-region-no-arith; `query-reflect-emit` refuses with `refuse-not-yet`; `form.query-reflect`
    answers `query-reflect-gap-held`. Query-as-recipe, reflect readers, folder list and multi-region
    query arithmetic are not written. Known by running: `ground/query-reflect-gap.ck` (17 meaning yeses).

**The walker**

- **Code is held against the walker in the members of `ground-isolated`, 2026-12-10 (builder 118).** With `CK_FENCE=n` the first n calls
  of each binding that has code run the code, keep its answer and put back what it did, and the walker runs the same recipe;
  where the two answer otherwise the process ends naming the entry (`code and the walker answer otherwise in #N`). The walk
  the fence holds code against counts no cost (`uses`, `ran`, `fell` and the steps of every binding stay as the code's run
  left them, so a program that reads them answers the same) and fences nothing inside it. A walk that applies a definition
  that reads the machine is passed over and code's answer goes on: such a definition says so beside its binding,
  `(note (join observes (tuple e)) yes)`, and the bootstrap reads that cell (`observes`, a word `fb.h` carries). Two say so
  now, each found by a fenced run and not by reading: `fb.raw` (`region/region.ck`, the region's bytes, through `fb.get`) and
  `store.nn` (`form/store.ck`, the count of nodes, which the walk itself moves: `store.finds-all` answered -1 walked).
  `ground-isolated` runs every member with `CK_FENCE=1` in the full run and 64 in the deep run (about 9% more of the
  processor at 1, measured on a busy machine: 113 s against 105 s), and a plant: a binding given the code of another
  recipe is named, one beside it that says it observes is not, and one whose recipe faults where the code answers is named
  (`code answered and the walker faulted`). The deep run's 64 passed too (127 s against 113 s). The start is not fenced (the fence is read after
  it), and the member that makes with no choice open runs without it, since the walk's nodes fill its 64 MB substrate.
  Builder 100 found the fuller compiler's `if` over a condition with many answers by this fence; over today's tree it finds
  no other difference. What is not seen: the answers after the first of a generator (the frame compares the first and is
  then done; code's later answers would have to be kept beside it), and an observer a fenced walk reaches only inside a
  callee's code, where no binding is applied.
  A root the fuller compiler made answers its failure from code (2026-12-10, builder 118): its end is written as
  `base.floor`'s is (`emit.end` with `fails`), so a call that fails is no longer declined and walked again. Its `need` lets a
  nothing made inside it stand instead of turning it into a failure, as the walker does; a status that is not a plain failure
  still declines. `ground/code-or-walker.ck` holds it: twelve calls of a compiled root, six failing, answer as walked, with no
  `fell` and twelve `ran` (on the tree before, six fell). A nothing made by code (a division by zero, an overflow) still
  declines and is walked again. Such a root answers a status that is not a plain failure as itself (kind 7), not as a
  decline (kind 3): the cell of node takes both as "the C makes", and `thread.judged` (`host/thread.ck`) reads kind 7 as `landed` does, a failure when its value is 4 and declined otherwise (a maker that asks the bootstrap,
  held in `ground/code-or-walker.ck`, ended the process there before). Read, not made to happen: the fuller compiler's immediate `add` and `sub` set the nothing
  bit with no guard for a failed status, as builder 100 read. Fifteen shapes of failing before an overflowing immediate gave
  the walker's answers while roots declined, and seven again once they answer failure from code (`tuple`, `let`, `seq`
  over `need`, `first` over `choice`, `if`, an operand of `+` and of `-`): a failure jumps past the add, and each test
  inside the code reads the failed bit or compares with a status saved in the same place, so a 6 meets no reader that tells
  it from 4.
  The fence is C, part by part (read against Form by builder 127): its state and `quiet()` read the walker's frames; code's
  answer is kept where its registers are read (`landed`), the call is picked and the frame pushed in `apply`, and the three
  comparisons stand where the walker returns, fails and faults (`walk`). It ends the process with `die`, since no recipe can
  run inside a walk under way (`run` is not re-entered). What a recipe does today is the
  comparison for one call: `ground/code-or-walker.ck` walks a recipe, runs its code (`native`) and compares, and a fail gives
  back what code did while a note keeps its answer. What it lacks to hold the fence over every call is one operation: the
  walker handing the call of a binding that has code to a recipe with its arguments, the code kept (`watched()` hands such a
  call away but sets the code aside). Until that operation is there, the fence stays in C. Its eight lines were paid for by
  the port's guards (above, "One executable").
- **A loop carries each argument in the kind its parameter has at its head, 2026-12-11 (builder 126).** `form.lowloop`
  lowered a self tail call's arguments in whatever kind each came in, so a parameter read only as a node could be handed a
  raw int at the back edge and given back as a node: `{x n | (let nx (wadd n 30) (if (0 < n) (call (self) nx (n - 1)) x))}`
  answered `#30` from code where the walker answers 31 (builder 124 found it). The loop's context now holds the kinds at the
  head (`form.head-nodes`, `form.head-ints`: the env's nodes, and the read parameters that are not nodes), and the back
  edge lowers each argument to its kind with `form.lowargk`, as a real call does. Taken from the head and not from the
  function's row, it holds for a loop inlined into its caller too, whose parameters take the kinds of the caller's
  arguments. `ground/compiled-eval.ck` holds three shapes against the walker's answers pinned from a clean process: that
  loop, the same loop inlined (`#126002`), and a loop that swaps a node and an int between two parameters; the lowering
  before answers `#30`, `#30`, and `#7`, `#8` and a stray node there. Known by running: a scratch probe over the
  lowering's loop shapes (exit arm first, a parameter never read as an int, one read only as a node, a value joined by an
  `if`, a let that hides a parameter, a node handed to an int parameter), each walked and as code, over this compiler and
  main's. Run with `CK_FENCE=64` in folders of their own, every ground path on this tree and on main's, and on this tree the
  lens both ways, two queries, the tone reader and `flow-translation-delivery`, named nothing: no flow reaches these
  shapes, so only a ground leaf holds them (`ground/compiles-its-own.ck` was stopped fenced before it ended, not seen).
  A bound generator gets no code (`compile` answers `no` for `range`, `choice` and a `let` over two ranges), so nothing
  was found behind the fence's first answer, and the fence still compares only that one.
- **What walked gets compiled, 2026-12-06.** In an AArch64 folder, a run that ends adds what its program walked in the
  start's recipes to a ledger beside the kept code (`<digests>-code/walked`: 512 rows of 128 bytes under a lock of the
  file, keyed by the id of the recipe walked, and one row for each start). When a start's walking passes what compiling
  the new recipes and saving the start again would cost, the next run that enters its image claims it, `form/walked.ck`
  takes the recipes through `form/keep.ck`, and the image is saved over the one entered; a start run from its files
  takes what the ledger holds for it. The rule is a row `walked.rule`: the fewest steps handed over, the nanoseconds a
  walked step takes, the nanoseconds a compile and a save are taken to cost until measured, and the chooser. The cost
  doubles each time a start is taken up again, and a recipe that got no code is not tried again. No file, family or
  recipe is named.

  When a start is taken up is one sum (`walked.over`, `form/walked-ledger.ck`): the steps its runs handed over, at the
  rule's 40 ns a step, against what saving it costs (40 ms until measured) and what compiling costs for each fresh
  recipe the run handed over (15 ms without a stage, 4 ms with one, until measured). The measured cost of a recipe is
  kept in the row of the start that measured it (`walked.per-at`, builder 97, 2026-12-10), so a cost measured where the
  compiler is walked no longer makes a start with a stage wait by it; before, it was one number of the ledger, written
  by whichever start chose last, and a start of `make check-header` that had measured 40 ms a recipe made the check's
  seventh run walk where it passed in a ledger of its own. Known by running: `ground/walked-ledger.ck` in
  `make check-native`, whose planted wrong reference with the one shared number differs from the leaf. The check's runs
  have a digests folder of their own and it says which run fell.

  An ordinary folder holds no stage and none is made for it: the walked compiler compiles what walked. Where what is
  taken has walked as much as `walked.compiler-repays` (5 s), that run first compiles the compiler itself (`base.leaf`
  of `base.staged`, 0.9 MB of code kept by content beside the rest) and compiles with that; a later claim of the folder
  attaches the kept compiler at once, whatever its own heat (`walked.stage`; it compiles the compiler only past the row,
  `walked.stage-compiles`). The kept code's name is the files the compiler is made of (`base.sources`, `form/base.aarch64.ck`
  and the six it lists) and a word, not the hash of its closure: a changed `form/doors.ck` read the code kept before it when the
  name left it out, seen by a probe on a copy of the tree, and a file the closure draws from that `base.sources` does not list
  would be missed now (the closure was the same under three different starts; no program pins it, since the suite has no free place:
  a program of five answers, the key is the sources', it differs from the closure's, the closure is the same after the lens and the
  reader are stepped, the key is the same twice, a one-root key differs, ran in 0.6 s and answered yes five times, and is not kept).
    Builder 270 (Cursor, 2026-12-08): `form/sources-key.ck` owns that gap as Form (`nums.load-search`):
    parts name kept-name-is-sources-not-closure / doors-change-misses-unnamed /
    sources-omit-closure-file / sources-key-probe-unkept; `sources-key-emit` refuses with
    `refuse-not-yet`; `form.sources-key` answers `sources-key-gap-held`. Naming by closure hash,
    listing every closure file, and pinning the sources-key probe are not written. Known by running:
    `ground/sources-key-gap.ck` (17 meaning yeses).
  The processes of a substrate
  (`CK_SHARE`) compile nothing, since code compiled in a member's start moves what the substrate adopts. Why no stage:
  making one takes 9.0 s and 5.4 MB, and a start that holds it saves an image about 7 MB larger. `check-header` holds
  both folders against the walker over the canonical reader, with four prints it refuses.

  By `/usr/bin/time -l` on one machine, the same bytes out as the walker's; fresh folders of their own, a second one
  repeating the first (nothing is shared between folders). A program that reads a 5.0 KB canonical print 40 times with
  `lens/all.ck` and `form/interchange.ck` as its start; `nums/write-text.ck` rendering `nums/write.ck` as Java;
  `nums/kind-check.ck` over every node file:

  | Runs in an empty folder | Walked | Clock (processor the same to 0.01 s) | Peak resident | Folder |
  | --- | --- | --- | --- | --- |
  | reader: the walker, no folder | 6.19 M | 0.31 s | 9.0 MB | none |
  | reader: 1st, 2nd | 10.9, 6.73 M | 0.51, 0.34 s | 12.4, 20.8 MB | 0.1, 8.4 MB |
  | reader: 3rd and 4th | 5.07 M | 0.16 s | 9.0 MB | 8.4 MB |
  | reader: 5th (compiles), 6th on | 11,421, 1,641 | 0.16, 0.03 s | 22.9, 9.2 MB | 9.3 MB |
  | Java: the walker, no folder | 218.7 M | 11.4 s | 36.6 MB | none |
  | Java: 1st, 2nd (compiles) | 225.0, 4.88 M | 6.50, 9.35 s | 41.2, 42.8 MB | 0.1, 20.4 MB |
  | Java: 3rd on | 41,000 | 1.16 s | 32.9 MB | 20.4 MB |
  | kind check: the walker, no folder | 206.5 M | 8.57 s | 45.6 MB | none |
  | kind check: 1st, 2nd (compiles) | 212.7, 21.9 M | 5.36, 8.07 s | 46.0, 49.4 MB | 0.1, 13.8 MB |
  | kind check: 3rd on | 19.1 M | 1.80 s | 48.8 MB | 13.8 MB |

  At ac571cf the same Java runs take 6.53, 6.81, 6.18 and 6.13 s and keep 3.5 MB, and the reader (over its own 4.4 KB
  print) stays at 0.14 s. `flow-translation-delivery`, 1,111 processes, five times in one folder begun with the boot
  image alone, the same output:

  | | Walked in all | Clock, processor | Largest process | Folder |
  | --- | --- | --- | --- | --- |
  | ac571cf, 1st, 2nd, 3rd | 1508, 1412, 1412 M | 77, 73, 73 s, 73, 69, 69 s | 89.4 MB | 170 MB |
  | now, 1st to 5th | 390, 154, 83, 82, 81 M | 59, 42, 35, 36, 35 s, 55, 38, 31, 32, 31 s | 88, 46, 28, 36, 28 MB | 219, 237, 238, 239, 240 MB |

  25 Java renders in one folder, 8 at once, and renders killed outright 1 to 8 s into the compiling run, each followed
  by further runs, answered the walker's bytes; the next run compiled what the killed one had not kept.

  Missing. The second run of a program in a folder saves its start's image and holds 20.8 MB for it (walker 9.0 MB),
  as at ac571cf. The run that compiles costs more than its neighbour: Java 9.35 s where ac571cf's second takes 6.8, the
  kind check 8.07 s, repaid by the run after it. Later runs hold more resident memory than the walker with no folder,
  by 0.2 MB for the reader, 0.2 MB for `lens/to-words.ck` over `form/keep.ck` and 3.2 MB for the kind check, while the
  footprint the host counts is below the walker's in all three. The delivery folder is 70 MB larger than at ac571cf and
  its images near the 256 MB they are held to. What a program binds after its start is not counted, and a substrate's
  processes get no code. The rule's 15 ms for a recipe compiled without a stage is only its first guess (31 ms
  measured in the Java folder). A recipe the ledger hands over and `base.leaf` gives none is not tried again by a
  later compiler. That the
  kept code's name follows a changed compiler is known by the probe, and no ground program holds it.
    Builder 268 (Cursor, 2026-12-08): `form/kept-name.ck` owns that gap as Form (`nums.load-search`):
    parts name kept-name-follows-compiler / binds-after-start-uncounted / substrate-processes-no-code /
    declined-leaf-not-retried; `kept-name-emit` refuses with `refuse-not-yet`; `form.kept-name`
    answers `kept-name-gap-held`. Pinning the kept-name probe, counting binds after start, giving
    substrate processes code, and retrying a declined leaf are not written. Known by running:
    `ground/kept-name-gap.ck` (17 meaning yeses).
    Builder 274 (Cursor, 2026-12-08): `form/recipe-ms.ck` owns that gap as Form (`nums.load-search`):
    parts name recipe-ms-first-guess-only / compile-run-costs-more / later-runs-hold-more-resident /
    delivery-folder-70mb-larger; `recipe-ms-emit` refuses with `refuse-not-yet`; `form.recipe-ms`
    answers `recipe-ms-gap-held`. Pinning the measured recipe ms, trimming compile-run cost, and
    bounding folder growth are not written. Known by running: `ground/recipe-ms-gap.ck`
    (17 meaning yeses).
    Builder 276 (Cursor, 2026-12-08): `form/second-run.ck` owns that gap as Form (`nums.load-search`):
    parts name second-run-holds-20mb / start-image-saved-second / host-footprint-below-walker /
    images-near-256mb-cap; `second-run-emit` refuses with `refuse-not-yet`; `form.second-run`
    answers `second-run-gap-held`. Pinning the second-run image hold, aligning host footprint with
    resident, and bounding images near the 256 MB cap are not written. Known by running:
    `ground/second-run-gap.ck` (17 meaning yeses).

  **Why a recipe got no code is data.** For every root the compiler gives none it notes a row, in the cell
  `base.declines`: the root, the cause (a row of `base.causes`), the operation or callee it stands at and the recipe
  declining; where the cause is a mark, the operation that marks and the recipe it stands in. A declined slot of kept
  code holds its cause, so a start that reads kept code notes the root's cause again, without the other two. A run's
  rows are asked of its region: `make ask Q='region("/ck.name") saved("declines")'`. `ground/code-or-walker.ck`
  holds the rows of a recipe of too many arguments, of one that calls a host operation and of its caller, as compiled
  and as read from kept code.

  **What code marks is done once, and put back where the walker puts it back.** On the commit before, a call of code
  that declined after a `hold` or a binding made it again in the walker, and a condition of an `if` that marked and
  answered nothing kept its mark where the walker undoes it (both asked of `ground/code-or-walker.ck`, which now holds
  them against the walker). Now code journals its notes, holds, bindings and rooms in order (`bootstrap/ck.c`, ask 248,
  `spec/core-operations.md`): a decline puts all of it back, a path left (next alternative, next integer, end of an
  `all`, the else of an `if` whose condition marks) puts back what a fail does, and a call that stays writes them as
  the walker would have. A host call and a `file` that sends or writes decline before they are done. So a search
  (`all`, `first`, a choice, a range) or an `if` whose condition marks gets code (`marks-in-search` for it is gone),
  also where it calls a recipe that answers more than once and its continuation marks: the block that takes each
  answer takes a mark of its own ("Code on the running path", below). Not done, and by weight over `check-full` (steps walked in the recipes, one run, 2,286 recipes
  unattributed): `yields-marks` 20.4 M and `push-marks` 19.1 M (a `hold` in a function that answers more than once),
  `pcall-marks` 3.1 M (its callers; 14.3 M of the Java render's 18 M declined), `pcall-in-yield` 53 M (not a marks cause,
  and closed since: "A suspended function calls one that hands its answers on", below), and a `native`
  in a search 150 M, which a function that answers more than once still declines as a mark unless its leaf only reads ("A native with an effect is done once"). What a function that answers more than once needs: its
  suspend to keep the journal up to the innermost open mark (the entries before it go on the cells' trail before the
  choice point's mark, the ones after are put back on resume), a mark closed where its construct ends, and a
  continuation that marks undone at the place that hands on. Mid-call exchange of code for code is not built: a call
  can decline cleanly at any entry and where a path is left, but a frame running is not turned into the walker's.
    Builder 139 (Cursor, 2026-12-08): `form/mid-call.ck` owns that gap as Form (`nums.load-search`):
    parts name mid-call-code-exchange-missing / running-frame-not-walker / marks-journal-suspend-open /
    continuation-marks-undone-missing; `mid-call-emit` refuses with `refuse-not-yet`; `form.mid-call`
    answers `mid-call-gap-held`. Mid-call code exchange, frame-to-walker and suspend marks journal
    are not written. Known by running: `ground/mid-call-gap.ck` (17 meaning yeses).

  **Code on the running path, 2026-12-10.** A flow whose hot recipes hand each answer on falls now as the lens does.
  `make ask Q='saved("bare-reads")'` in an empty folder of its own walks its first run, compiles in the second and from
  the third walks 7,129 steps where it walked 34 M in every run, the walker's answer each time (asked with
  `CK_FB=/ck.NAME` on the run and `make ask Q='region("/ck.NAME") saved("walked-share")'`; `make flow-walker` holds it:
  three runs in a folder of its own against the walker alone, the third walking less than a fifth of the first with uses
  by code). Four parts carry it, none of them C:
  - **A mark beneath a function that hands its answers on.** Such a function was refused when it reached a `hold`
    (`push-marks`), and a search whose continuation marks was refused with it (`marks-in-search`). Now the block that
    takes each answer takes a journal mark once the answer is saved and leaves the path to that mark before the function
    is asked for its next, which is the walker's putting back between the answers of a choice (`base.block`,
    `base.marking`, `base.calls-marks?` in `form/base.aarch64.ck`; a computed call counts as reaching every value of the
    unit). `ground/running-path.ck` holds it against the walker in three sets: ten values that hold before, between and
    after their answers under ten consumers, also under a choice of the walker; generators that call themselves and
    reach computed values; static generators that hold. No case differs in its answer or in what the cells hold after
    it, every root of the first set is code and the consumers ran as code. Main's compiler before this answers no in six
    of its eleven places, and two mistakes planted in a copy (the path not left, the mark not taken) each fail it. One
    of those cases was wrong on main: a continuation that holds after a computed call under `all` kept its hold across
    the answers.
  - **Who implements a method is a row.** `nums.install-types` (`nums/search.ck`) holds the classes that have a method
    under `(nums.method-key METHOD)`, beside each implementation under its class.
  - **The unit is closed before it is compiled.** `form.closed` (`form/keep.ck`) takes the roots the ledger handed over,
    adds as values the methods their calls reach through that row, to a fixed point, and adds the recipes of the lexicon
    that call a root which reaches a method, so the caller that gathers (`q.answer`) is in the unit though it walks few
    steps of its own. Roots that reach no method are left as they were, so the lens's unit is the one it was. The code
    is kept under the roots asked, with the closed list beside it (`form.kept-roots`).
  - **A `file` of one part is code.** The path is bound once and asked whether it is a leaf that begins `/dev/`
    (`base.stream-test`, a recipe in Form whose body the compiler writes): if so the code declines before anything is
    read, and the walker reads it once; otherwise code reads the file (`base.read-once`).
  What it costs and what it gains, measured on this machine in one fresh folder (`saved("walked-share")` of each run):
  the lens over `lens/rows.ck` walks 14.65 M, 2.51 M, then 193,518 steps in 0.03 s, before and after alike. The query
  walked 34.3 M steps in about 2.1 s in every run; now the second run takes 16.5 s to compile the closed unit, once
  for a folder, and later runs walk 7,129 steps in 1.85 s. So by the clock the query gains a quarter of a second a run
  and pays its compile once: the steps are gone and the time is now the code's own and the start's.
  - **A mark that changes nothing is no ask** (builder 93). Counted on the third run of that query: 63.6 M marks taken
    and 64.0 M paths left, each an ask into the bootstrap (about 88 instructions of C each), and all but 368 of the
    marks taken stood on a mark of the same state, since each answer's block marks where the one below it marked. The
    code now reads the journal's top and the counts it stands on inline (`base.mark-at`, `base.mark-left`,
    `base.stood-places`; the floor below which code gives nothing back is the head's `keep`, `fb.keep-at`, where it was a
    static of the C): a mark on a mark of the same state is that mark, and a path left to a mark with nothing above it
    and all as it stood asks nothing. Both are what the bootstrap would have done. By `/usr/bin/time -l`, third runs in
    fresh folders, the same answer: 27.1 G instructions to 15.5 G a run, and inside code (a scratch counting build)
    28.2 G to 15.3 G. `ground/running-path.ck` holds the leave: planted to skip "nothing above", it answers no in four
    places. A take planted to skip the test that the top is a mark is not seen by it (no case puts a hold whose words
    equal the counts on top).
  Open, and how to see each: as roots `q.run`, `q.go`, `q.below`, `q.given`, `q.product` and `q.sorted` still decline
  (`yields-marks`; they run inside `q.answer`'s code), `q.class` declines `marks-in-search`, and `q.run` still walks 4,016
  steps (`saved("declines")` and `saved("walked")` of a run's region). Nineteen of the third set's thirty-five generators
  get no code (`pcall-marks`) and answer walked. The stream test knows a stream by its name under `/dev/`
  only: a pipe with a name elsewhere is read by code, and read again if that code declines after. Callers are looked
  for among the lexicon's recipes, so a start that loads no lexicon closes over methods and no callers. An emitter
  planted wrong at the call of a block (`make check-header`'s planted slot) now crashes a start of the lens that
  compiles such a function, where before none was written; the check reads its seed rows by the walker alone. None of
  this is written for x86-64.

  **A suspended function calls one that hands its answers on.** A root that answers more than once kept one frame at
  an answer, so it could not call a function that hands each answer to a block of its caller: the callee's frames stand
  on the stack below it when the answer is given (`pcall-in-yield`; a root itself written to hand answers on had no
  suspended form at all). Such a root is now written a second way (`base.yield-made`, `base.suspend-deep`,
  `base.deep-enter` in `form/base.aarch64.ck`): at an answer it keeps the whole chain of frames, from its own down to
  where the stack stands, with the place to go on at, through the same ask that keeps one frame; a fail back to the
  choice puts the chain back where it lay and goes on inside the innermost callee. No C was added and the area
  `suspended` is laid out as it was. The first way is tried first, so a root that needs one frame keeps one. A chain is
  kept up to 64 KB (`base.deep-most`): a longer one declines at that answer, as does an entry again from a stack that
  stands deeper than the chain did, and the walker then runs the recipe from its start and passes over the answers
  given. A call of a held recipe is code in such a root where the unit names recipes that code may call as values
  (`base.value`); in a unit that names none no such call could stay in code, so the root declines when it is written
  (`yields-root-pushed`, as before) and not at every call. `ground/code-hands-answers.ck` holds it against the walker: thirteen asks
  of nine roots (a walk of a tree that calls itself; a call first, last, alone, with no answer and inside a `let`; a walk
  of a walk; a fault inside the callee; recursion 60 and 3,000 deep), each run through `native` on its leaf alone, where
  no walker stands behind it, and again wired under a walked caller; six consumers (`first`, a filter, a `first` that
  finds none, two such functions in turn and nested, 300 that stop after one answer); and two roots that call held
  recipes of their unit, with a recipe from outside it that falls to the walker. The fault and the chain 3,000 deep are
  handed back and answer as the walker does. Planted in a copy of the tree, four mistakes each fail it: the header of
  the chain left on the stack and the chain put back 16 bytes off (answers differ), the caller's stack place written
  wrong and the limit not kept (the run dies). A chain kept one word short did not fail it: the word is a place of the
  root's frame no case uses. `ground/code-or-walker.ck` has two roots that call each other as code now. Not run: an
  entry again from a deeper stack, which no program here reaches. What each definition gets when `base.floor` is asked
  for it alone, by cause, is `./ck text form/compiler-asked.ck` (it compiles every definition, so it takes minutes);
  none declines `pcall-in-yield` there now.

  **A node whose head is no entry is data in code too.** The walker answers a node whose blueprint is no entry of the
  catalogue (`((0 = 0) x)`, `(5 x)`, `("text" (x + 1))`) as itself, its parts not evaluated; `base.floor` faulted on
  one, and so on the six definitions that hold such a node (`opt.factor-nested-left`, `opt.egraph`, `opt.benefit`,
  `opt.apply`, `opt.improved`, `heat.count`). `base.node` now writes it as the node itself, declines
  `unknown-node` when its head is bound, and still calls a head that is a recipe of the unit (a literal recipe called
  in place); `emit.kind` gives it the kind of a node. All six get code. A search as the
  condition of an `if` (a range, a call that answers more than once, a `let` with a `when`, an `if` of several arms,
  under `all` and `not`) is code there and answers as the walker. `ground/code-hands-answers.ck` holds both against the
  walker: thirteen roots that hold or make such a node over seven values, `opt.factor-nested-left` over fourteen sums,
  and eleven searches as a condition over ten trees, each through `native` alone and again wired. Where the walker
  faults `kind` (arithmetic on a list or a text), the code hands back: alone it answers nothing, wired the walker
  faults, and the program pins those places. `opt.egraph`, `opt.apply`, `opt.improved` and `opt.benefit` over twelve
  sums answered as the walker in a scratch run; it takes a minute, so the suite holds only the first.

  **A native is written in place.** Where a `native`'s code part names a code leaf that is held when `base.floor`
  writes it (`(host.code host.load-leaf)` names the leaf `host/all.ck` keeps), and every word of that leaf only reads
  (the rows `base.leaf-words`: a move, a logical or add/sub of registers or an immediate, a load; none writes x18 or
  above), `base.native` writes the leaf's words into the code with each `ret` a branch past them. At run the code
  part is evaluated and compared with that leaf by its node: another leaf declines, so a kept code holds in any
  process. The values go in x0 to x5 as numbers, the region in x6 and the count in x7, as the bootstrap calls a leaf;
  a kind other than a number declines. `host.peek-word` and `host.region-address` get code, and so does every
  definition held back only by them. `ground/code-hands-answers.ck` holds it against the walker, alone and wired: both
  recipes, a sum of two peeks, a peek in a search and in an `if`, over the region's head, address 0 (a crash in both)
  and a value that is no number; a leaf whose node differs from the one written declines; six values decline
  `registers`, as any operation of seven parts does.

  **A native with an effect is done once.** A `native` whose leaf does more than read (a store, an atomic swap, a call
  out), or whose leaf is named only when it runs, is asked of the bootstrap from code (`base.asked`), and so is every
  other `native` of a unit that holds one (`base.asks?`), so that what code met the walker meets in the same order. The
  bootstrap calls the leaf and keeps a row in the region's area `effects`: the leaf, the values as the leaf takes them,
  and its answer. When that code declines, the walker runs its recipe again and passes over each row where it meets its
  native, with the answer it had, so the leaf's effect is done once; a row met with other values faults
  (`irreversible`). The rows go when no call of code is open that a walk could run again. A function that answers more
  than once still declines such a native, as a mark. `host.place-word`, `share.swap`, `host.own-address` and the
  doors' calls out get code, and so does every definition held back only by them (`native-op` is no longer met).
  `ground/code-hands-answers.ck` holds it against the walker: a recipe that adds one to a word and then declines where
  the walker faults moves the word by one each time it runs, walked and as code; with the pass taken out of the
  bootstrap it moves by two. Not there: a row keeps a value that is a node by its handle, which the declined call may
  have given back before the walker meets it; an answer that is not a number or a truth value is kept as nothing.

  **A closure over any number of values gets code.** An ask of the bootstrap takes six words, so a `close` over more
  than the registers hold, of a literal recipe and of arguments and constants, is written through the gathering
  (`base.gathered`): the values are gathered, made a list and joined under `closed`, the node `close` makes.
  `ground/code-or-walker.ck` holds two such closures against the walker. A `close` of that width over any other
  expression is still declined (`registers`), as is any other operation whose values pass x25.

- **Libraries ask for their code, 2026-12-05.** A start keeps code for the roots a file of it names, and a library names its
  own: `(note form.roots {| (form.library "translation/json.ck")})` and `form/keep.ck` end `translation/json.ck`, so every
  program whose start reads it gets the code of its 46 recipes, kept once by content in the folder and entered by every later
  start of any program (`form.library` answers the recipes a stored file binds, read from the file's own nodes, with no word
  table, so a start without the lens takes it too; `translation/route-libs.ck` no longer names them for its one reader). A
  program's libraries are its start only where they are its first nodes (`leading_steps`, `bootstrap/ck.c`):
  `ground/route-keep.ck`, `ground/assist-receipt.ck`, `translation/assist-replay.ck` and `translation/assist-live.ck` called
  `(lens.ready)` between them, so every library after it was read and walked anew in each run, and it now follows them.
  `form/keep.ck` leaves a start without code where `base.leaf` answers none for the roots, which was the fault `kind`.
  `ground/code-or-walker.ck` holds the recipes of that file compiled against the walker over 16 documents, taken and refused.

  Known by a scratch bootstrap that counts every step by program, recipe and cause over `make check-deep`, then by
  `CK_WALKED` and `/usr/bin/time -l` on a clean build, alternated with b6b969d, twice, load 2 to 6, the same bytes out.
  `flow-translation-delivery` in a folder begun with the stage, 1,111 processes:

  | | Walked, after starts and in all | Walker's seconds | Clock, processor | Peak resident | Folder |
  | --- | --- | --- | --- | --- | --- |
  | b6b969d | 934 and 1,015 M | 48.6 and 49.2 | 64 and 65 s, 59.5 and 60.6 s | 50.0 MB | 247.7 MB |
  | now | 302 and 382 M | 29.6 and 29.6 | 45 and 46 s, 40.5 and 40.8 s | 50.2 MB | 254.3 MB |

  One route of `ground/route-receipt.ck`, first run in a folder and later ones:

  | | Walked | Processor | Peak resident | Folder |
  | --- | --- | --- | --- | --- |
  | no stage in the folder (the walker alone) | 12.8 and 2.46 M | 0.56 and 0.09 s | 32.9 and 15.2 MB | 25.5 MB |
  | b6b969d, stage | 12.8 and 2.46 M | 0.62 and 0.09 s | 48.4 and 16.5 MB | 37.4 MB |
  | now, stage | 10.9 and 0.57 M | 0.70 and 0.03 s | 49.0 and 17.1 MB | 37.9 MB |

  The first run in a folder pays 0.08 s for the code and each later run saves 0.06 s. The code is not held in less memory
  than the walker alone: a later run holds 1.9 MB more, 1.3 MB of it for the stage as before and 0.6 MB for this code.
  A file of a start asks for its code here; naming every recipe a start binds as a root was tried on the route and costs
  more than it saves (first run 5.7 s and 85 MB, later ones 0.85 s), so beside the files that ask, what walked is chosen
  (above). Open in the same count, outside the runs that walk
  on purpose (`ground/check.ck`, `ground/check-one.ck`, `nums/write-text.ck` in the packages check): `nums/ask.ck` 115 M,
  `lens/to-nodes.ck` and `lens/to-words.ck` 188 M, mostly in folders with no stage, `ground/region-describes-itself.ck` 88 M,
  `region/leaves.ck` 75 M, in the delivery lane the `nums.*`, `write.*` and `route.*` recipes (`ground/unicode-held.ck` 69 M,
  `translation/route-replay.ck` 62 M, `ground/route-receipt.ck` 61 M), and what starts walk, 1,645 M, compiling in folders
  with no stage and loading component packages.

- **The writer package renders as code, 2026-12-05.** It declined under `write.text` in every render, since some of its
  functions took a parameter as a number for one way through them while other calls gave it `no`, a text or a node:
  `write.doc-text` indexes by its third argument only where it is not `no`, and `write.declaration` gives it `no`;
  `write.literal` and `write.fill-part` ask an argument's blueprint through a `let`. The inference followed only a test written
  as the condition of the `if` whose arm uses the number. Now a parameter whose blueprint a definition keeps in a `let`, or
  that it compares with a constant that is no number, is a node wherever it is used (`emit.asked`,
  `form/baseline.aarch64.ck`). `ground/code-or-walker.ck` holds three such shapes against the walker, none falling; the
  unfixed compiler falls on each. A wider rule, every parameter asked its blueprint or `leaf` anywhere, was measured and not
  taken: writer-reads-back ran 9% more instructions under it.

  What walked before the change, by a scratch bootstrap that counted every step, the steps of starts among them, by the first
  recipe above that had declined, over `make check-deep` and the four flows (first run in a folder with the stage, and warm),
  `ground/check.ck` and `ground/check-one.ck` left out, steps and the walker's seconds:

  | Cause | `check-full`'s targets | `check-deep`'s own | A flow, first and warm |
  | --- | --- | --- | --- |
  | no decline above: no code, in a run | 2,289 M, 142 s | 639 M, 161 s | kind-check 6.6 and 6.4 M |
  | no decline above: no code, in a start | 1,318 M, 97 s | 114 M, 12 s | lens 13.3, reads 7.3, Java 4.8, kind-check 2.8 M, first only |
  | top level, lazy, declined before | 282 M, 59 s | 181 M, 14 s | lens 2.7 and 0.2 M |
  | `write.text` declines | none | 166 M, 10 s, and 10 M outside the targets | Java render 10.0 and 10.0 M, 0.5 s |
  | `lens.kids` declines | 46 M, 2.6 s | 50 M, 3.0 s | lens round trip 43.9 and 43.9 M, 2.2 s |
  | `kinds.settle`, `kinds.declare` decline | none | 17 M, 1.1 s | kind-check 12.6 and 12.6 M, 0.6 s |

  The rows with no decline above them are not one cause. By program, in `check-deep`: `nums/write-text.ck` runs 413 M with no
  code where `held-back-packages` writes `nums/write.ck` by the walker alone to compare; `check-header` walks 0.7 G making the
  stage from nothing; `ground/route-receipt.ck` 233 M ran with no code of its own, which Libraries ask for their code, below,
  answers. Two other rows of that count are not walks of a run that ends as expected: its 354 M of `region/ask.ck` came from a
  `check-live` that the counting bootstrap held until its limit, 84 asks each waiting out its 5,000 rounds (a `check-live`
  that ends as expected walks 77 M in all in 139 starts), and its 218 M of `nums/kind-check.ck` are one run of the solver by
  `make kinds` in the shared folder before a stage of that executable was kept.

  The four flows before and after, two rounds alternated, `/usr/bin/time -l`, load 3 to 4, the same bytes out; walked is every
  step, the start's among them, first run and warm:

  | Flow | Walked, before | Walked, now | Instructions, before | Instructions, now |
  | --- | --- | --- | --- | --- |
  | Java render of `nums/write.ck` | 15.6 and 10.3 M | 5.5 and 0.21 M | 108.6 and 41.5 G | 96.0 and 28.0 G |
  | kind-check | 22.3 and 19.1 M | 22.3 and 19.1 M | 60.3 and 41.9 G | 60.6 and 41.9 G |
  | writer-reads-back | 8.9 and 1.0 M | 8.9 and 1.0 M | 110.3 and 77.8 G | 110.8 and 78.0 G |
  | lens round trip, eight parts | 61.6 and 44.8 M | 61.5 and 44.8 M | 328 and 291 G | 328 and 291 G |

  A warm Java render takes 1.3 s of the processor where it took 1.8, a first one 4.9 s where 5.6. Peak resident memory is as
  before in every first run and in the other three flows (the first Java render of a folder 37.0 MB both, walker alone 36.7);
  a warm Java render holds 32.4 MB where it held 25.0, under the walker alone (36.5): the render is now one run of code, which
  ends holding 67 thousand more nodes and 1.07 M more words of their children than when the walker took the render
  over (`fb show`), as the pending calls of its loops are given back only by a fail past them (counted by shape in an
  earlier tree, not anew here). `check-full` on fresh keys with the change: 201 and 174 s of the 213, 675 and 614 s of the
  processor, load 2 to 6, on a machine that took twice the processor for the same targets as earlier that day; a run of the
  unchanged tree between the two took 639 s over the targets both finished, where this tree took 588. `make check-deep`
  passed with it in 395 s, 1,718 s of the processor, 15.2 G steps walked in all, `held-back-packages` taking 392 of its
  600 s. Two runs before it under a heavier load stopped that target at 600 s; run alone, each held against its own
  commit, it took 380 s with the change and 381 s without. Open: in one of those runs `check-native`'s seal gate also
  failed and passed alone right after; `ground/seal-kept-write.ck` stores or skips by which of two times it measures is
  shorter, so what the gate reads moves with the load.

  Builder 228 (Cursor, 2026-12-08): `form/seal-gate.ck` owns that gap as Form (`nums.load-search`):
  parts name seal-gate-load-flaky / seal-kept-write-by-time / gate-moves-with-load /
  check-native-seal-unpinned; `seal-gate-emit` refuses with `refuse-not-yet`; `form.seal-gate`
  answers `seal-gate-gap-held`. A load-independent seal pin is not written. Known by running:
  `ground/seal-gate-gap.ck` (17 meaning yeses).

- **The compiler stays code while it compiles a function that yields, 2026-12-05.** `base.made-of` spreads the words of such a
  function through `op.spread` over an argument that answers more than once. `base.gen` wrote a spread of a recipe written in
  place only over an argument that answers once, so here it called the row of `op.spread`, a stub: the stage's `base.floor`
  declined late in every compile of a family with a suspended function, and the walker then compiled the whole family. Now such
  an argument is bound first (`base.gen-pin`) and the recipe written in place (`ground/code-or-walker.ck` holds nine shapes
  against the walker, none falling; the unfixed compiler falls on each). Known by a scratch bootstrap that counted every
  walked step, the steps of a start among them, by the first recipe above that had declined, over `make check-deep`, before the
  change, 18.7 G steps and 1,024 s of the walker in 5,334 processes. What walked, by cause: under `base.floor`'s decline 3.57 G
  and 144 s; under `write.text` 0.34 G and 20 s; under `lens.kids` 0.10 G and 5.5 s; under `kinds.settle` 26 M; under
  `emit.spot` 13 M; the rest under no decline: recipes with no code, in runs (11.9 G) and in starts (5.0 G), 9.8 G of it
  `ground/check.ck` and `ground/check-one.ck`, which walk programs as their test. After the change no process of the tree walks
  under `base.floor` (the 0.77 G left there are the processes of the tree before, which `held-back-packages` compares with).
  The steps `CK_WALKED` counts in the bindings are a run's after its start, 15.0 M for a first Java render in which 571 M were
  walked; it counts every step beside them (`spec/framebuffer.md`). The four flows, first run in a folder with the stage,
  before and after (the walker alone), by `/usr/bin/time -l`, the same bytes before, after and walked: the kind check 6.2 to 3.0 s (5.9), the Java render of `nums/write.ck` 20.5 to 5.3 s
  (6.9), writer-reads-back 10.0 to 5.4 s (24.2), the lens round trip, whose reader's family has
  no such function, as before (16.1 and 15.6 s, another pair 14.6 and 15.2; walker 76.3). Warm runs are as before. What a first run
  holds is under Compiling holds about what running does, below. The compiler compiled
  by itself as code and walked gives the same bytes, in 1.6 s where it took 4.1 s before (walked 5.7). `lens.kids` declines in
  the lens reader and `kinds.settle` in the kind check, neither traced to its recipe.

- **Compiling holds about what running does, 2026-12-05.** Counted with a scratch bootstrap that noted every area at each
  new peak of resident memory, the first Java render of `nums/write.ck` in a stage folder held 200.7 MB where the walker
  alone holds 36.3. The compiled passes gave back as they ran (1.27 M of the first 1.32 M nodes made were given back); the
  peak came after them, and was the walker's and the saver's. `base.kept-write` copied the leaf of 1.78 MB into its file
  byte by byte, a node for each offset (about 1.45 M nodes); `base.made-of` made that leaf from one list of its 1,782,724
  bytes as numbers; `settle` wrote zeros over what a start had given back, which kept those pages resident; and putting a
  save's copy back wrote every page while the copy was still held, so each was held twice. Now the code is kept as its own
  bytes, written as the leaf it is and packed from the leaf the file gives; `pack` takes leaves among its elements
  (`spec/core-operations.md`), so the functions are joined as leaves; and in a region no other member sees, many zeroed
  bytes are handed back to the host as pages and a save's copy is put back, on macOS, copied on write (`zeroed`, `put_back` in
  `bootstrap/ck.c`). `ground/code-or-walker.ck` holds a leaf of 1 MiB kept and read back with the node area's peak rising
  by less than an eighth of its bytes (the walker made 1.04 M nodes to write it before), a cut or changed code file
  refused, and five packs of leaves against the walker. Against 78d2b4e and the walker alone (`CK_WALKED`,
  `/usr/bin/time -l`, a folder with the stage made anew, load 2.5 to 3, the same bytes out), peak resident memory,
  clock and walked steps of the first run in the folder, and peak resident memory of the third:

  | Flow | Walker alone | 78d2b4e, first | now, first | Third: walker, 78d2b4e, now |
  | --- | --- | --- | --- | --- |
  | kind-check | 53.7 MB, 5.9 s | 75.4 MB, 2.87 s, 21.8 M | 54.1 MB, 2.73 s, 21.8 M | 53.6, 53.5, 53.5 MB |
  | Java render | 36.3 MB, 7.0 s | 200.5 MB, 5.26 s, 14.95 M | 36.1 MB, 4.64 s, 14.95 M | 36.3, 43.6, 30.7 MB |
  | writer-reads-back | 136.5 MB, 24.0 s | 164.4 MB, 5.45 s, 7.18 M | 146.3 MB, 4.92 s, 7.18 M | 136.4, 145.8, 145.8 MB |
  | lens round trip, eight parts | 113.8 MB, 74 s | 71.6 MB, 14.3 s, 53.5 M | 67.5 MB, 14.1 s, 53.5 M | 113.8, 66.8, 66.8 MB |

  The walker's third figures are its second run's, and the lens's its first. Walked steps of a third run are as at
  78d2b4e (19.0 M, 14.4 M, 0.42 M, 44.5 M). Making the stage folder under 128 MiB holds 14.8 MB where 38.5 and takes
  8.9 s where 8.85, and the least bound that makes it is 24 MiB where 57.75. Open: writer-reads-back holds 9.4 MB more than the walker in its third run too, so that is what
  running its code holds, not compiling; it is not counted anew here.

  Builder 230 (Cursor, 2026-12-08): `form/writer-reads.ck` owns that gap as Form (`nums.load-search`):
  parts name third-run-holds-more / code-resident-not-compile / nine-four-mb-over-walker /
  writer-back-untrimmed; `writer-reads-emit` refuses with `refuse-not-yet`; `form.writer-reads`
  answers `writer-reads-gap-held`. Trimming writer-reads-back third-run resident to the walker is not written.
  Known by running: `ground/writer-reads-gap.ck` (17 meaning yeses).

- **A run's cost is in its region, by binding.** The walker counts, in each binding's record, the steps that began in its
  activations, the nodes they made and the times it was applied, and every 4,096th step gives each binding on the continuation
  those steps (`spec/framebuffer.md`, "Where a run spends its time"). `fb show` lists the heaviest, `fb cost NAME` all, and
  `region/costs.ck` shows them in words. `ground/code-on-nodes.ck` and `ground/code-without-search.ck` judge by it that code
  answered: a call that leaves its binding's `steps` as they were was not walked. Before, they compared step counts of two
  runs, which a body of one step no longer tells apart. Seen on the cold start of `ground/add.ck` before the change below:
  47.2 M steps and 1.09 M nodes made, no recipe above 8% (`emit.each` 7.8%, `emit.in?` 5.7%, the four `form.part` readers 5.7%,
  `emit.wants` 3.3%, `form.s0` 3.3%), by pass the form's finish 22.8 M steps under it, its lowering 8.5 M, the layout rounds 7.6 M:
  about 9,000 steps for each of the 5,254 operations of the 36 functions compiled. The steps were not alike: counted with the
  thread's own instruction counter in a scratch build, the first compile, of `walk.ret` under the seed's plain return leaf,
  took 14.7 M steps at 1,286 instructions each (70% of them inside that leaf), the rest 32.5 M steps at about 400.
- **How much of a run is walked, 2026-12-02.** A binding's record counts the uses its faster form answered as code
  (`ran`) and those it declined (`fell`); the member record the clock's nanoseconds in runs (`timed`) and inside code the
  walker called (`coded`). Asked of a run published by `CK_FB`, `make ask Q='region("/ck.NAME") saved("walked-share")'`
  answers walked steps, uses, `ran`, `fell`, `coded` and `timed`; `saved("walked")` the same for each binding. The walker is
  on the running path: warm runs through the stage and its passes, this machine's folder, the second of two:

  | Run | Instructions | Walked steps | Uses | By code | Time in code |
  | --- | --- | --- | --- | --- | --- |
  | the lens over `lens/rows.ck` | 8.82 G | 10.45 M | 1.03 M | 0 | 0 of 372 ms |
  | `saved("compiled")` through `nums/ask.ck` | 1.06 G | 1.14 M | 85 k | 0 | 0 of 53 ms |
  | `ground/code-on-nodes.ck` | 8.22 G | 8.71 M | 952 k | 432 | 20 of 397 ms |
  | `ground/code-or-walker.ck` | 17.04 G | 3.76 M | 415 k | 532 | 330 of 907 ms |

  Nothing gives a program's own recipes code: the faster forms on the running path are the stage's `base.floor`, the 25
  passes and what a program compiles itself. `make check-full` runs each target in a folder of its own seeded with the image
  of `ground/add.ck`'s start, which holds no stage, so there a compile is walked too, save where what walked repays the
  compiler first (above) (a cold start of `ground/add.ck` in a folder of its own: 9.23 M walked steps, no use by code). Why the lens walks, asked by giving each of its 141 bindings with
  steps to `base.floor` one at a time (a scratch program, 195 G walked): 98 make code. A flat ladder,
  `(choice (seq (cut (need t)) v) ... rest)` as `lens.wordchar?` and `lens.word` are written, means the nested `if`
  exactly, since the cut commits the choice it stands in; `emit.plainer`, which both compilers' gather reads, and
  `emit.made` nest each ladder once per recipe (`emit.nested-recipe`), and `ground/code-or-walker.ck` holds ladders
  against the walker. A root that answers more than once is code where its function can be suspended (below, a second
  answer from code): `lens.esc`, `lens.bytes-of` and `lens.spaces` are. The lens's generators that call one another are
  written as functions that hand each answer to a block of their caller, which code calls (the lens round trip writes as
  code, below).
  A leaf's guard of a callee names the recipe the callee's binding holds (`emit.bound-recipe`), not the nested copy the compile
  made of it: a handle of a node made under open choices moves down when a fail returns past it, so the copy's handle was two
  different constants in two compiles of `lens.kind-at` in one run, the one word that differed (`ground/compiles-its-own.ck`).
  A compile pulls in everything its recipe calls, so the 98 compiled one at a time compile their reach 98 times. `base.floor`
  given a list gathers the roots together and writes one leaf, answering for each root `(LEAF k)`, a node whose blueprint is
  the leaf, or `no` for a root it cannot write; the bootstrap enters it at word k+1 of the leaf's table, a branch
  to function k, which finds its own base (`fast` and `native` take it; another word faults `kind`). The 98 as one list
  through the stage: 3.34 G for the whole program that reads them, a 127 KB leaf, 97 entries. By `/usr/bin/time -l`, a
  folder of its own holding the stage's image, `./ck text lens/to-words.ck lens/all.ck` over `lens/rows.ck` with a scratch
  start that does it (below): cold 10.31 G where it was 10.77, warm 4.56 G where it was 8.25 (this tree, the same three files
  read both ways print the same bytes), 4.52 M steps walked where 10.01 M were, 361 thousand uses by code, none declined.
  `lens/all.ck` ends by giving `form/keep.ck` a recipe that answers the roots, every recipe bound to a word of the lens's own
  (`lens.*`), which `form/keep.ck` calls only when it acts (a program that steps `lens/all.ck` pays nothing). `form/keep.ck` does
  nothing unless the member's `started` is 0 (the bootstrap sets it once the start is over, before the program runs; the layout's
  padding word, kept as saved, so a start reads it and is still saved), the host is AArch64 and the stage's leaf is held:
  then it compiles the row once with `base.floor` under a choice it fails back past, notes the answer, and attaches each entry
  with `fast` to the entry's binding. The code is in the image of the start, so a later start enters it. A program that steps
  `lens/all.ck` while it runs (`nums/ask.ck`) finds `started` set and does nothing, and its step binds the recipes again, over
  rows that hold code, with none: it walks as before (`saved("compiled")` 0.86 G both ways). A bind that left an identical
  binding as it is was tried and is wrong: a step again of a file moves its recipes above what was bound since, which is how a
  name bound later in the file or by another file is seen by them (an `unbound fb.reserve` in `make ask` over `region(..)`), and
  a leaf's guard of a callee takes any newer binding of it as changed (`emit.check`: the callee's newest binding must be
  within the count of bindings the leaf was made under), so code cannot outlive a step again whatever binds it.
  `base.floor` of a list answers `no` for a root that is no recipe or has a name its compile cannot take, and a leaf for the
  rest. A function the writer declines even at the wide frame is written as the
  stub, and the roots that reach it (`base.tainted`, over `emit.reach`) answer `no` too; a single root that reaches one answers
  `no` as before. So a lens edit that makes a recipe unwritable leaves it and its callers walking and the rest compile
  (`ground/code-or-walker.ck` holds a list of a writable, an unwritable, its caller and a caller of the writable). Derived, the
  lens's 178 recipes start cold in 11.9 G where the typed row of 157 took 10.3 (the 21 are compiled to be found out); warm is the
  same, 4.56 G, same bytes. A start through the stage keeps code (`check-header`: `saved("walked-share")` of that run has uses by code) and prints what the walker prints.
  A guard is not in a leaf `base.floor` writes (`emit.under`): after a callee is bound again, the walker and that leaf both
  answer what the callee was when the caller was bound, and a leaf `compile` made declines (`ground/code-or-walker.ck`,
  its last answer).
  **What the real flows walk, 2026-12-02.** `make check-full` through a wrapper that publishes each process's region and asks
  `saved("walked-share")` of it: 3,413 processes walked 9.4 G steps (740 M uses), none by code, since a folder seeded from
  `ground/add.ck`'s start holds no stage. By target, the circle, participant and value flows walked 0.25 to 1 G steps each; of the
  bindings, `nums.fill-with` and the search recipes of `nums/search.ck` 3.4 G steps, the lens's text recipes 2.0 G,
  `bin.write` 0.4 G. Most of the nums share was not the programs' work: a program that begins `(step (read (file "circle/local.ck")))`
  read its libraries again in each process, 2.5 G instructions where entering them is 0.06 (`ground/circle-exchange.ck`'s case
  was 2.500 G, all of it library, and is 0.141 G now). So the bootstrap takes a program's leading `(step (read (file "p")))`
  nodes as its start, after the files the run is given (`leading_steps`, `program_node` in `bootstrap/ck.c`; a path under
  `/dev/`, a node of another shape, or the program's last node ends them): their region at rest is saved once and entered by
  every later run that begins with the same files. The same flows then walk 4.5 G steps (337 M uses; `nums.fill-with` 69 M),
  and `make check-full` on fresh keys is 44 s by the clock and 287 s of the processor, against 90 s and 451 s for the binary
  before it, run second the same hour. `nums/ask.ck` begins by stepping `nums/ask-libs.ck`, the libraries and the three
  `part.load`s, so an empty query is 0.072 G (it was 0.94: 0.53 of it was `part.load`) and `saved("compiled")` 0.19 G
  (0.82). What is left is the lens reading text (`ground-files`: 2.4 G of the 4.5), `bin.write` and the work a case does. A
  step of a library the start holds, made again in the program, takes the code a start kept for it away (the lens
  program stepping `lens/all.ck` again: 7.17 G where entering it is 4.56). The 65 recipes that walk most, one at a time
  through `base.floor` with the stage held: 28 write as code (all the `nums.search-*` and the lens's text recipes among them), 14
  answer a leaf (`lens.emit`, `lens.bytes-of`, `lens.match`, `lens.try`: answer more than once), 23 decline and are left
  with their callers walking (`kinds.*`, `ice.*`, `bmf.*`, `share.*`). A
  full run whose lanes also begin from the image of the stage and the lens's start (`.ck-start-images`) was measured again
  against one whose lanes do not, fresh verdict folders: 344 s of the processor and 58 s by the clock where 328 s and 50 s,
  the stage's 102 G included. It earns nothing; it is not in the tree. The delivery flow's programs
  (`translation/route-replay.ck`, `translation/route-live.ck`) step `translation/route-local.ck` after a check, which a start
  cannot take (2.5 G in each of its 158 starts); stepped at the head the flow measured 168 s and 194 s by the clock where
  198 s and 316 s (load 7 to 15).
  **Why code did not pay on the real flows, and what moved, 2026-12-02.** One part of `ground-files` (`ground/lens-round-trip.ck` over
  every eighth stored file), by `/usr/bin/time -l` in a folder begun from `.ck-start-images`: 135 G instructions, 5.4 s, 166 M steps
  walked, none by code. The same folder holding an image of the stage and its passes enters the stage and keeps the lens's code (the
  image is found when its start names them by absolute path, as the bootstrap offers them: the key holds the names as given): that was
  150 G, 7.6 s, 77 M steps walked, 3.2 M uses by code, 3.8 s inside code. The cost was not the entry into code. Sampled (`sample`), the
  walker's thread spent most of its time in `serve` and `mk`, code asking the bootstrap to gather and make lists: 246 M list elements,
  244 M of them in 4,344 uses of `lens.text`. It reads a quoted text, calling `lens.unesc`, a generator that calls itself; a row that
  answers more than once and calls a search was written as a function that answers a list, and its own call copied the list of the
  level below into its own, so a text of n characters made n²/2 elements (20,311 for 200, 80,611 for 400; the walker makes n). Now
  `base.gen` writes the row's own call, where `base.rec-class` says the loop keeps the walker's order, as the loop `base.gen-recur`
  writes (`base.gen-inline` takes a row's own call); where only the frame was short (`base.short?`) the row is not written at the
  small frame, so it is written again at the wide one (`base.made-of`). The same part with the stage entered: 73 G, 2.9 s, 79 M steps
  walked, 3.2 M uses by code, 0.9 s inside code. The stage itself is 113 G where 102 G, once per writer and machine. What walked then
  was `bin.write` (31 M of the 79 M steps; code now, below) and the generators (`lens.emit`, `lens.match`, `lens.bytes-of`,
  `lens.try`, `lens.esc`, `lens.emit-leaf`, `lens.hexval`: 36 M), whose callers decline. The writer takes no let-bound recipe:
  `(let h {n | (n + 1)} (call h x))` declines. The lanes again, with the stage's image made
  before the start's (`CK_NO_BOOT=1 ./ck run ground/add.ck $root/form/stage.aarch64.ck $root/form/passes.aarch64.ck` into
  `.ck-start-images`), `make check-full` on fresh keys the same hour, the processor seconds by target: `ground-files` 79 to 50,
  every other target 1 to 5 more (`check-ice` 18 to 22, `flow-signed-controls` 7 to 11, 26 targets in all), so 344 to 343 in all
  and 134 to 143 s by the clock. Seeding a lens start into the same folder changed nothing. One flow alone shows it, `make
  flow-signed-controls` in a folder of its own: 5.6 s plain, 9.5 s with the stage. A first lens run in a folder that holds the
  stage is 8.0 G where 5.9 G: the start's `form/keep.ck` writes the code of the lens's 157 recipes (a single `base.floor` of 3.2 M
  list elements, the largest list 198 thousand) again for every start list that steps `lens/all.ck`; a second run enters the image
  at 0.2 G. Counted over a full run (a logging `ck`: 4,206 starts, 60 distinct start lists, 3 of them with `lens/all.ck` among the
  libraries, one in each of 20 target folders), the cost is the compile of the lens (`base.floor` of 179 roots, 2.4 G by the stage's
  leaf; walked it is gather 1.8 G, two settles 4.6 G, the functions 3.1 G) at every start that is not entered from an image, which
  is every first start of a list in a folder and every start that cannot be saved. `flow-signed-controls` is 99 G plain and 178 G
  with the stage: 49 G of the 79 G more is 14 starts of `text circle/receive.ck ground/broker-clock.ck`, each 3.1 G plain and 6.5 G
  with the stage. `ground/broker-clock.ck` reads its samples from `/dev/fd/4` when it is stepped, so a start that holds it is not
  saved, and being a given file it comes before the program's leading `circle/local.ck`, which reaches `lens/all.ck`: all 14 read
  `circle/local.ck` again (2.5 G where entering the image is 0.1) and with the stage write the lens's code again (3.4 G). Of a full
  run's 4,206 starts 22 hold the clock. The leaf is the same bytes in any start: the id of the 198,324 bytes of the lens's
  leaf is equal in two starts whose node numbers differ. So the code is kept by content (below), and the stage in the lanes is measured
  again.
  Now done: a stream given to `ck` (`/dev/..`) is placed after the program's own leading libraries (`bootstrap/ck.c`), so the
  clock's starts are saved up to the libraries and entered; `flow-signed-controls` and `flow-resume` pass. A start that holds a
  stream still cannot be saved past it, which is by nature and not said on stderr (the notice would fire in every run). A file stepped
  twice in one start was tried as a notice: it fires in many programs that load a package twice on purpose, so it is not a refusal.
  A list of roots that cannot compile together (one callee word bound twice in what they see) is split in halves by `base.made`
  until each root gets what it would get alone (`ground/code-or-walker.ck`). The let-bound recipes by `call`, the generators, the
  area base and stage 4 are not started.
  **The lens's code kept by content, 2026-12-02.** `form/keep.ck` asks `base.leaf` for the roots' code: it names it by a key, the id
  of the stage's leaf and, for each function the compile gathers (`emit.gather`, the whole input of `base.floor`), its name and the id
  of its recipe, so a changed recipe, callee or compiler reads another file and an old one is never found. It is kept as two files,
  `ck:kept/NAME-code`, the leaf's bytes as they are, and `ck:kept/NAME-lens`, a header and its slots, names `(file path)` and
  `(file path content store)` take (`bootstrap/ck.c`): a folder of its own beside the digests (`<digests>-code`,
  made where they are, the user's own or none), no read of the start, held to 32 MB by taking away what was used longest ago. Read back,
  the header, the slots and the code's digest are checked, and the leaf the file gives is packed by a second `(pack code ..)` node of
  `form/base.aarch64.ck`, whose id the seed carries beside the first (`form/seed.ck` lists every such node of a writer's file now): the
  start that read it was saved and entered, as one that compiled it is. Without the files, or with ones that do not hold, it compiles
  and writes them. `check-header` holds a second start list reading them, a changed byte and a cut file refused and written again
  as they were, and the start entered; `ground/code-or-walker.ck` holds the key (the same twice, apart for a changed callee and a
  changed compiler) and the answers read back against the compile's.
  A cold start of the lens in a folder with the stage, a list nobody ran: 8.0 G compiling, 6.5 G reading the file, and 1.06 G where
  there is no stage. Of the 6.5 G, 2.26 G is the stage's presence (the same start with `form/keep.ck` doing nothing is 0.31 G in a
  folder without it: the start reads the writer's files as a start through the stage does, and why that costs 2 G where an entered image
  of them should cost 0.1 is not found), the key 2.7 G (`emit.gather` is walked there, since the arm binds the compiler again over the
  attached passes; steps left out of the arm change nothing, 3.1 G with none) and the file 0.6 G (its bytes then read one at a time).
  So the file takes away the compile and not the
  rest, and the stage in all the lanes still loses: `make check-full` on fresh keys, the same hour, in turn, the stage in the lanes' start
  folder and the lens's code beside it against neither: 126 s and 394 s of the processor, 131 s and 399 s, where 109 s and 333 s, 107 s
  and 331 s, 106 s and 333 s (`ground-files` 84 to 50, the 26 targets in all +65: the 14 starts of `text circle/receive.ck ground/broker-clock.ck` of
  `flow-signed-controls` each 21 G where 3.1 G, never entered; every start list of the lens in a folder 0.1 to 0.5 G more).
  So only the two targets that run the lens over every stored file began with it (then a typed list, now Form `estim.stage`, `.ck-stage-images`): 107 s and
  296 s, 106 s and 295 s (114 s and 298 s the first run, which made the stage's folder), where 106 s to 109 s and 331 s to 333 s
  (`ground-files` 84 to 50). The real flows still walk what they walked:
  no process but `ground-files`'s runs code. Open, in order: the key by native code (re-attaching `form.passes` in the arm made the step of a given file
  fail: not found why) or by the ids of what the file was made from, stored in it and looked at again.
    Builder 194 (Cursor, 2026-12-08): `form/native-key.ck` owns that gap as Form (`nums.load-search`):
    parts name key-by-native-missing / reattach-passes-fails /
    source-ids-unstored / flows-walk-not-code; `form.native-key-emit` refuses with
    `refuse-not-yet`; `form.native-key` answers `native-key-gap-held`. Key by native
    code, source ids in the file and arm reattach are not written. Known by running:
    `ground/native-key-gap.ck` (17 meaning yeses).
  A full run on fresh keys, the same hour, in turn: with `b06db0a` 150 s and 454 s of the processor (the first run, which
  wrote that writer's stage), 140 s and 357 s (second); without it 139 s and 363 s, 143 s and 389 s. The commit costs the full run
  nothing; the 174 s seen with it was a loaded machine and caches not yet written.
  The 2 G of the stage's presence is found: `region/rest.ck` looked for the image of the whole list only (or of the stage and its passes
  alone) when a start has the optional first files, so a list no saved start had, a library more, compiled the walker's and the digest's
  leaves again (2.3 G where 0.07 entered); it now tries every prefix down to the optional files (0.4 G, a plain folder 0.3 G;
  `check-header`: a list with one more library enters four files). A new list of the lens in a stage folder is 4.5 G where it was 6.5
  (plain 1.04): the rest is the arm's four files stepped again, the key (`emit.gather`) and the file read, not steps in bound recipes
  (823 k there as plain). The stage in every lane, fresh keys, the same hour, in turn: 111 s and 288 s, 106 s and 288 s with the stage
  in two lanes, 119 s and 362 s, 114 s and 363 s with it in all (flow-signed-controls +13 s of the processor, flow-translation-delivery
  +10, check-ice +9, flow-resume, flow-participant-account +7): it still loses, so it stays in two.   The arm's per-start cost is found and cut: the key walked `emit.gather` over the baseline the arm's steps rebind (2.7 G) and the
  file's checks and decoding walked 200 thousand bytes (0.6 G); the stage now compiles `base.floor`, `base.key` and
  `base.kept-decode` together (`base.staged`; the fixed point of `check-header` compiles the three), so a new list that holds the
  lens is 1.9 G in a stage folder (key 0.55, decoding 0.2; plain 1.05) and its first start, which compiles and writes, 6.7 G where 8.9.
  The 14 G a start of `circle/pin.ck` cost more in a stage folder was another cause: after `circle/peers.ck` a root, `lens.prelude`,
  does not gather, so the key was nothing, nothing was kept, and each start compiled the lens in halves again; `base.settled`
  now takes the roots that gather (the whole, else one by one), the key and the compile use it, and that start is compiled once per
  folder (10.9 G), kept and entered after (`ground/code-or-walker.ck`: a root that cannot gather leaves the key and the other
  root's code as they were). The stage in every lane, with that, and the kept code of all lanes in one folder (`CK_DIGESTS`),
  fresh keys, in turn: 109 s and 311 s, 104 s and 317 s with the stage in two lanes, 113 s and 335 s, 107 s and 326 s with it in all
  (each heavy lane 2 to 4 s of the processor more, flow-translation-delivery +3, check-ice +2): it no longer loses by 70 s but gains
  in no lane, so it stays in two. A lane's first start of a context compiles the lens once (10.9 G) unless another lane kept it.
  A list of the writer made whole `no` is a different matter: `emit.add` answers `no` for a callee that a row already holds with
  another recipe (a word bound twice in what the roots see), and `base.floor` then answers `no` for every root.
- **The writer of nodes runs as code, 2026-12-04.** `ask` (`region/asking.ck`) sends `(child (bound bin.write) 1)` as the writer
  the asked process answers with, and that process runs it beneath every binding (`F_ASIDE` of aux 3 enters with none visible),
  so `bin.write` names no bound recipe: it is one literal recipe, called in place, that calls itself, its mode an argument (the
  top, the parts of a node from a place, a node's entry). The writer of code takes such a call on its second attempt
  (`emit.lifts?`): the literal becomes a function of the leaf, its row named by the literal's own node, without the guard of an
  entry. `ground/code-or-walker.ck` holds four such shapes (one leaves a choice point across the call of itself and stays walked)
  and `bin.write` as code against the walker over five nodes. A warm `ground/route-keep.ck` walks 3.3 M steps where 13.6 M,
  182 ms where 420. The translation delivery lane alone, in a stage folder: 928 M steps walked where 1,213 M, 46.8 s of the
  processor in its processes where 53.4; its route-keep starts 85 M and 5.0 s where 373 M and 11.8 s.
- **What the real flows walk, measured every deep run, 2026-12-05.** `CK_WALKED` names a file that takes a line when a process ends
  (steps walked after its start, uses, uses by code and declined, milliseconds in code, in runs and of the processor, the program); `make check-deep`
  sets it for each target and prints a table by target and by program (a number to read, not a budget). A deep run, 5,198 starts: 3.92 G
  steps walked, 241 M uses, 35 M by code (18.6% of the time in runs is in code; a use is counted where the walker applies a binding,
  not where code calls code, so uses fall as more becomes code). What walks, by target: `held-back-packages` 1.20 G,
  the translation delivery 0.93 G, `check-ice` 0.29 G, `check-header` 0.25 G, `ground-files-form`, `ground-isolated` 0.13 G each,
  `flow-walker` 0.12 G, `flow-signed-controls` 0.10 G; the other targets under 0.1 G each, the `flow-*` lanes among them spending their
  processor in starts and in host calls, so code gains them little. By program: `nums/write-text.ck` 0.90 G in 268 starts (the
  packages check writes `nums/write.ck` in Java and Python by the walker on purpose), `ground/route-receipt.ck` 0.24 G,
  `ground/lens-round-trip.ck` 0.19 G, `nums/ask.ck`, `ground/independent-resolver.ck` and `lens/to-nodes.ck` 0.13 to 0.14 G
  each. The delivery lane's
  walked steps by binding (a sample of one process in eight): `json.string-end`, `json.escaped`, `json.string-bytes` and the rest of
  `translation/json.ck` 38%, `bin.write` 8%, `lens.to-store` 3%, `write.joined-text` 3%, `nums.fill-with`. All 46 recipes of `translation/json.ck`
  make code (`base.floor` of the family answers a leaf for each). So the file names them for its code (Libraries ask for
  their code, above), and a lane that begins in a stage folder keeps it. Where only the one start of `translation/route-libs.ck`
  named them, the delivery lane walked 1.21 G steps where 1.63 G, 186 thousand uses by code, 57 s of the processor where 68 s; the full run on fresh keys, the same hour, alternating: 106 s and 317 s, 103 s and 345 s with the lens's
  code only in `ground-files`, 93 s and 299 s, 93 s and 298 s with the delivery lane in a stage folder too. Which lanes begin there is not a typed
  list: the run leaves beside each verdict the steps its processes walked, whether it read `form/keep.ck`, and uses answered by code
  (`w.TARGET.KEY.LINES`), and Form's `estim.stage` (shape from keep; heat from walked steps, from the steps the stage
  saved or from uses code answered, whichever is more) decides walk vs emit for the stage's folder
  (the first run on a machine begins plain). What is open: the
  delivery lane's `nums.*`, `write.*` and `route.*` recipes, which no start keeps, and `form.roots` of the lens (a walked scan
  of the word table, 0.4 G a new list).
    Builder 196 (Cursor, 2026-12-08): `form/lane-roots.ck` owns that gap as Form (`nums.load-search`):
    parts name delivery-nums-unkept / delivery-write-unkept /
    delivery-route-unkept / form-roots-walked-scan; `form.lane-roots-emit` refuses with
    `refuse-not-yet`; `form.lane-roots` answers `lane-roots-gap-held`. Delivery lane recipe
    keep and lens roots as code are not written. Known by running:
    `ground/lane-roots-gap.ck` (17 meaning yeses).
- **The package writer runs as code, 2026-12-04.** Its `write.*` recipes are bound by `part.load`, so the load is a start file,
  `nums/write-load.ck`, which `nums/write-text.ck` steps: it names the `write.` family as roots (`form.family`) and steps
  `form/keep.ck`. Two causes had kept most recipes from code: `base.made` took a list of per-root answers (some `no`) for an
  answer and never tried `emit.lets`, which writes a `(call {literal recipe} ..)` as a `let`, and `emit.cuts-free?` refused the
  body of every result check `nums/search.ck` writes (`ground/code-or-walker.ck` holds both). What then kept the code out was
  not the code: the image of a start carried the peaks of the working index and the trails of the compile that made it, so
  every process that entered it was charged for pages it never touched (the largest render needed 136 MB where the walker
  needs 84). A part of a start now gives those back too (`settle` after the indexes are dropped; `check-ice` holds a start that
  made 200,000 nodes under a choice and gave them back to be charged as one that made none, in its nodes, children, working
  index and trail), and the same render needs 84 MB. The packages check writes with the writer's code in a folder of its own
  that begins with the stage, after one render with 1 GB that compiles it (a cold start of it needs 384 MB); its renders keep
  to 128 MB, and `nums/write.ck` in Java and Python is held byte for byte against the walker's. Asked once, outside the
  check: the 111 renders of every package in every language are the walker's bytes, 0.46 G steps walked where 3.87 G, 16.4 M
  of 26.4 M uses by code, 37 s of the processor where 113 s. `held-back-packages` alone, the same hour: 992 s of the processor and 371 s by the clock before, 941 s and 383 s after (the target's clock is its compilers'), 5.96 G steps walked where 2.96 G; its own write-text starts 4.01 G and 118 s in runs where 0.99 G and 59 s, the compile and the two walker renders of the comparison among them. Both without the base tree's counts, which a run asks when they are not kept. Those were still written by the walker: the base tree copied the run's stage, found by this tree's paths, and so had none. The stage folder is now asked for the tree's own after the copy. With the base asked, in a deep run before: 410 starts, 7.26 G steps walked, 1157 s of the processor, 403 s by the clock; the target alone after: 412 starts, 3.64 G, 1006 s, 377 s.
  A seed vouches for the files it was written from, so the base tree's nodes write their own seed with this engine before
  they are asked (3.6 s once for a base whose counts are not kept): one render of `nums/write.ck` to Python in a copy of
  32457b2 under an engine and seed of a tree that changes a compiler file walked 183 M steps with that tree's seed, none by
  code, in 4.9 s, and 33 M with the seed the copy wrote, 888 thousand uses by code, in 2.0 s, the same bytes (`CK_WALKED`,
  `/usr/bin/time -l`, 2026-12-05). `held-back-packages` in the deep run of such a tree, with the base asked: 412 s by the
  clock and 1082 s of the processor (load 2 to 3).
  A computed callee compiles in every leaf: where the leaf has no value roots the call declines when it is reached, so only that
  call's recipe is walked and what calls it stays code (a leaf with no value roots refused it, and its callers with it, so 140 of the
  332 `write.` recipes made no code where 50 make none). In a warm stage folder, within 128 MiB, against 4b8e44b (`CK_WALKED`,
  `/usr/bin/time -l`, load 1.4 to 2.6, the same bytes): `nums/write.ck` to Java walks 15.2 M steps where 39.2 M, 2.4 s where 2.9 s;
  to Python 8.7 M where 28.3 M, 1.3 s where 1.7 s; `nums/compile.ck` to Rust 4.9 M where 14.1 M, 0.8 s where 1.0 s; resident memory
  is the same (what the Java render holds is under Code takes a generator's answers one at a time, below). The 50 left answer more than once and reach a computed
  call: such a function hands each answer to a block of its caller, so code in its leaf calls it and the walker cannot.
  `ground/code-or-walker.ck` holds six ways of making a computed call in a leaf with no value roots against the walker over ten
  callees (small integers noted on them among these) and five arguments, 300 answers alike.
- **The kind solver and the blueprint check keep code, 2026-12-05.** `nums/kind-load.ck`, the start both step, loads what they
  read with, names the `kinds.` family as roots and steps `form/keep.ck` (138 of its 188 recipes make code). In a warm stage folder,
  within 128 MiB: `nums/kind-check.ck` walks 19.0 M steps where the walker alone walks 212 M, in 1.9 s where 5.5 s, at the
  walker's 54 MB resident. `nums/blueprint-check.ck` walks 3.1 M where 130.9 M, 0.6 s where 2.7 s
  (against 4b8e44b). The first run after the folder is made takes 2.7 s at 54 MB (Compiling holds about what running does,
  above).
- **The writer's BML is read back by the reader's code, 2026-12-04.** `ground/writer-reads-back.ck` begins with
  `nums/read-load.ck`, which loads what it reads with, names the roots and steps `form/keep.ck`; the packages check runs it
  in its stage folder, within 256 MB, and holds that uses were answered by code.
  A row whose own call is the last thing on every path of its body (`base.tail-one?`) is a jump in its frame
  (`base.gen-loop`, `base.gen-jump`): the next arguments take the places of these, and nothing is made; `bmf.decode`, which
  answers a code point and then calls itself under `bmf.stream`, is one. A generator called by another whose loop
  does not fit the small frame is written again at the wide one when no inlined call stands above it (`base.gen-or-call`),
  so a `first` over an endless one answers as the walker does. `ground/code-or-walker.ck` holds nine shapes of such generators against the walker over 49 pairs (no answer,
  one, many; a call as the last of two arms; a call under a `range`; an argument that fails and one that
  answers nothing; arguments that change places; a `first` over an endless one), that 20,000 answers through code make fewer
  than 100 nodes beyond the walker's, and that a generator that holds a cell stays on the walker.
  The parser core runs as code there, 2026-12-05: the roots are the `bmf.` and `bml.` families and, as values, the
  matcher's methods (`form.methods "bmf." bmf.match-item`) and the BML lexer (`bml.lexer`, which reads the reserved words
  from a cell); `form/keep.ck` puts the leaf's note on each value, with the tag the leaf was compiled with
  (`base.leaf-tag`). A recipe that gathers two to five of its arguments only to join them into a node (`bmf.frame` and its
  like) asks the bootstrap for the node (ask 249), so code makes no list there. Measured against 8fa600b (`CK_WALKED`,
  `/usr/bin/time -l`, a warm stage folder, load 2 to 4, under 256 MiB): 0.42 M steps walked where 239 M, 3.4 s where
  11.3 s; `bmf.walk` (140.6 M steps), `bmf.seq-at` (63.9 M),
  `bmf.rule-at` (29.1 M) and `bmf.repeat-at` (5.3 M) walk none. What walks most
  there now is the writer's own (`write.declaration-of`, 0.26 M); `bml.resolve-name` and `bml.type-ref` decline 46 times
  each. An arm `(when c (need d))` before its value is one test (`emit.needs?`, `emit.arm` in
  `form/baseline.aarch64.ck`), so `lens.hexval`, `bml.token` and what calls them are not generators.
  **What code gives back, 2026-12-05.** Where a loop of code goes on past a path (the next alternative, the next
  integer of a range, the end of an `all`, the next round of a self tail call or of its pending calls), and when a call
  declines with nothing left behind, code asks the bootstrap (ask 252, `spec/core-operations.md`), which gives back with
  the walker's own giving back and keeps what code gathered and what its running loops hold. `ground/code-or-walker.ck`
  holds nine shapes of left paths, each answer read back after later allocation equal to the walker's and code holding
  at most an eighth and sixteen nodes over the walker, a note made on a path that failed, and calls that decline after
  150 answers; a member of a named substrate (`ground-isolated`) holds the same.
  **The calls code has not made yet are not nodes, 2026-12-05.** A recipe that calls itself more than once keeps, in code,
  the values of the calls it has still to make in the area `pending` (`base.gen-recur`, `base.gen-push`, ask 253,
  `spec/core-operations.md`), where the walker keeps them in its frames. They are roots of what code gives back and move with
  their nodes, stay with a suspended function, and are given up at a return, a decline or a fault. `ground/code-or-walker.ck`
  holds five such recipes against the walker over 25 consumers (`all`, `first`, two in turn, a `first` inside, an answer
  passed on; an argument that faults and one that is nothing), the nodes a `first` deep in one makes (under twice the
  walker's and 8), 200,000 calls kept at once, and that 1,000 further faults and cuts leave the area no longer.
  Code gives nothing back in a function that fits its frame only without the places for the marks, in a suspended function
  entered again, or in a member of a named substrate where no choice is open, since what it makes there is settled at once;
  at a cut, a `first` or a consumer that stops it gives nothing back, as the walker.
- **Code takes a generator's answers one at a time, 2026-12-05.** As the walker does: no generator is gathered into a list,
  so what stops early (a cut, a `first`, a hand-over of answers) stops the generator where the walker stops it. A call in a
  search is written in place (as its answers, or as a loop), and where it cannot be, or the copy in place is longer than
  32,000 instructions (`base.long`), the callee is a function that hands each answer to a block of its caller
  (`base.push-fn`, `base.pcall`, `base.block` in `form/base.aarch64.ck`), whose status stops the callee. A call not made
  yet is kept as values only where nothing its arguments do could show: they read and build and nothing else, and a `range`
  in them has two bounds that end (`base.pends?`, `base.still-all?`). A search around a call to itself
  (`(let v R (self ..))`) whose parts could show is pulled one turn at a time where it is the only such search with one
  `range` (`base.lazily`); any other is a call that hands its answers to a block. Where code cannot take a shape it is not
  made, and the walker runs the recipe before anything is done: a root that answers more than once and would need such a
  block under its suspended function, and a call by name of a function that is not written this way or that makes a mark.

  `ground/code-or-walker.ck` holds these against the walker: an endless generator inlined into another under three
  consumers; one whose end depends on a value, under `first`; notes under `first`; pending arguments and a consumer's call
  that read and write a note; an endless loop in the arguments of a call still to be made and in an answer past a `first`;
  searches around a call (an endless `range`, an endless argument, a noting one, held cells read under `all` and `first`,
  two searches, a `range` over a list's parts); faults at each place over 36 pairs; and two explicit `native` calls. Each
  of those roots is held to run as code, and all answer as the walker. At b862e17 the generator under `first` filled an
  area and ended without an answer (257 MB resident at the 256 MiB setting, 1.06 GB at 1 GiB), the notes under `first`
  answered `(0 2)` where the walker answers `(0 100)`, the reads in pending arguments and in the consumer's call differed,
  the two endless loops hung, and a search around a call filled an area, hung or read a stale cell.

  A fault in code, or an area it fills, where there is a recipe to fall back on, ends the code as a decline: what it did is
  put back and the walker runs the recipe (`bootstrap/ck.c`). An explicit `native` call of code that declines after
  answers is the fault `declined` (`spec/core-operations.md`).

  Measured against b862e17 and the walker alone (`CK_WALKED`, `/usr/bin/time -l`, a warm stage folder within 128 MiB, load
  1.5 to 2.8, the same bytes out): walked steps, clock and resident memory. `nums/kind-check.ck` and the Java render of
  `nums/write.ck` run within 1 GiB, `ground/writer-reads-back.ck` within 256 MiB, the lens round trip over every stored
  file in eight parts within 2 GiB.

  | Flow | Walker alone | b862e17 | now |
  | --- | --- | --- | --- |
  | kind-check | 212.0 M, 5.5 s, 58 MB | 18.96 M, 1.74 to 1.80 s, 57.1 MB | 18.97 M, 1.80 to 1.86 s, 56.0 MB |
  | kind-check, first run in the folder | | 21.7 M, 5.7 s, 83 MB | 21.7 M, 5.4 to 5.6 s, 79 MB |
  | Java render | 220.6 M, 6.7 s, 40 MB | 15.19 M, 1.9 to 2.0 s, 54.8 MB | 14.40 M, 1.9 to 2.0 s, 45.6 MB |
  | Java render, first run | | 15.7 M, 23.6 s, 287 MB | 14.9 M, 20.9 to 21.9 s, 209 MB |
  | writer-reads-back, third run on | 682 M, 22.9 s, 147 MB | 0.42 M, 3.5 s, 153.5 MB | 0.42 M, 3.5 to 3.6 s, 152.4 MB |
  | writer-reads-back, first run | | 7.71 M, 12.2 s, 174 MB | 7.71 M, 11.5 to 12.2 s, 171 MB |
  | lens round trip, warm | 2,443 M, 73 s, 125 MB | 44.34 M, 21.0 s, 71.3 MB | 44.41 M, 13.0 s, 70.2 MB |

  What a first run holds since is under Compiling holds about what running does, above. The second run of a folder is its own measure: writer-reads-back walks 7.2 M steps in it and 0.42 M from the third on, at
  a6940d8, at b862e17 and now. The lens round trip walks 0.07 M steps more than at b862e17 and kind-check 0.01 M, and kind-check
  takes about 0.05 s longer (the two builds run in turn).

  Open:
  - Code that declines is run by the walker, and beneath that walked run every recipe whose code has declined once is
    walked too (`apply` in `bootstrap/ck.c`). So a call that is shared where a copy in place stood can add walked steps
    without declining more often: with `base.long` at 1,500 the Java render walked 15.4 M. Which decline starts it in the
    Java render is not traced.
  - A root that answers more than once and needs a block under its suspended function stays walked.

  Builder 232 (Cursor, 2026-12-08): `form/decline-share.ck` owns that gap as Form (`nums.load-search`):
  parts name decline-walker-rerun / shared-call-extra-steps / java-decline-untraced /
  yield-block-stays-walked; `decline-share-emit` refuses with `refuse-not-yet`; `form.decline-share`
  answers `decline-share-gap-held`. Tracing the Java decline start, keeping shared calls without
  extra walked steps, and coding yield roots that need a block are not written. Known by running:
  `ground/decline-share-gap.ck` (17 meaning yeses).

  **What code still holds over the walker, by source.** A process that enters the stage's image holds 37 thousand nodes where
  the walker's start holds 20 thousand (`ground/add.ck`, 5.0 MB resident where 4.2). The Java render is 6 MB more resident
  than the walker alone: native code, and the leaf bytes that hold it. The writer package's machine code is one leaf of
  1.78 million bytes (2.34 million at b862e17). The longest list among the nodes a run keeps has 276 thousand parts, as
  long as the walker's; a node counted in millions is that code, not a list (read from the kept regions of both builds).
  writer-reads-back is 6 MB more resident, holding fewer nodes; its sources, traced at 8561eb6, are the machine stack of
  the parser core as code, the notes code keeps until it answers and leaf bytes.
  Builder 230 (Cursor, 2026-12-08): `form/writer-reads.ck` owns that residual as Form (`nums.load-search`):
  parts name third-run-holds-more / code-resident-not-compile / nine-four-mb-over-walker /
  writer-back-untrimmed; emit refuses; `form.writer-reads` answers `writer-reads-gap-held`.
  Known by running: `ground/writer-reads-gap.ck` (17 meaning yeses).
- **A second answer from code, 2026-12-05.** A recipe that answers more than once and makes no mark can be a root of
  `base.floor`: its function is written beside the others (`base.yield-fn`) and at each answer asks the bootstrap to keep its
  frame and place in the area `suspended`, under a choice; a fail back to the choice enters it again (`again_in` in
  `bootstrap/ck.c`), and a cut closes the choice. When it declines after answers (a sum out of range, a nothing the walker
  has to tell), the walker runs the recipe from its start and passes over the answers given. `ground/code-or-walker.ck` runs
  16 such roots against the walker over 40 cases: no answer, one and many, `first` over an endless one, cuts, notes undone on
  a fail, recursion through the suspended function, a decline after the first and second answer, 200,000 consumers that stop
  after one answer and 100,000 answers in one `all`. It also sweeps the place of a decline, a product out of range after
  each number of answers, over nine consumers (`all`, `first`, filters, two suspended functions nested and in turn, notes):
  81 runs answer as the walker, and how many of each consumer's runs saw the code decline is pinned. No function of this
  kind is written where its search would need a call that hands answers to a block (a generator that recurses through
  another, generators that call one another, as `lens.emit` with `lens.emit-leaf`): code calls those as such functions,
  and a walker's own call of one stays walked. A suspended
  function is asked for by the walker, not by other code. Measured (`CK_WALKED`, `/usr/bin/time -l`,
  against 32457b2, load 1.7 to 2): `ground/lens-round-trip.ck` over every eighth stored file walks 85.6 M steps where 129.2 M,
  3.56 of 5.77 M uses by code where 3.20 of 6.35 M, in 4.7 s where 5.6 s, 88 MB where 86.
- **Compiled code calls a value, 2026-12-05.** A root of `base.floor` written `(base.value r)` is a recipe that code may
  call as a value, and `(base.wire roots made)` puts on each such recipe a note: a tag of the leaf's key and the place of
  its entry. In a leaf that has value roots, a call whose callee is computed reads that note and branches into the leaf;
  a callee with no note of this leaf declines, and so the walker answers. A value root, and every function of a leaf
  that answers more than once and reaches a computed call, is written to hand each answer to a block of its caller while
  the caller's frame stands (`base.push-fn`, `base.pcall`, `base.block` in `form/base.aarch64.ck`): the block answers with
  the status that stops the callee's loops or lets them go on, and a call that is a function's own last answer passes its
  caller's block down. `ground/code-or-walker.ck` runs nine consumers over seventeen values against the walker (one
  answer, many, none, a failure, the wrong number of arguments, a value that is no recipe, one not marked, one closed over
  a name, which stays walked, an endless one under `first`, cuts before, in and after the call, notes undone on a fail,
  recursion through the value 100,000 deep, which declines, and a product out of range after answers were handed on):
  1,152 calls and 4 deep ones answer alike, and how many calls of each consumer saw the code decline is pinned. A note code
  writes is in its cell at once, with what the cell held kept beside it until the code answers, so reading it costs the same
  however many a call has noted, and a decline puts the cells back; the same file counts the calls of the consumer that
  notes in a cell it reads, walked and as code. A value that makes a mark (a `hold` or `store`) and
  hands its answers on is written this way since 2026-12-10 ("Code on the running path", above). Open: one kept at an
  answer as a root still declines when it marks (`yields-marks`); a value takes at most six arguments; a choice arm that holds both a call answering more than once and a
  cut after it stays walked, as it did before; `form/keep.ck` attaches code to bindings and puts the note on the roots written
  `(form.value r)`.
    Builder 218 (Cursor, 2026-12-08): `form/value-mark.ck` owns that gap as Form (`nums.load-search`):
    parts name mark-fn-not-as-value / value-at-most-six-args /
    choice-arm-multi-call-cut / keep-value-roots-unmoved; `form.value-mark-emit` refuses with
    `refuse-not-yet`; `form.value-mark` answers `value-mark-gap-held`. Mark functions as
    value/pcall, more than six value args, and coded choice-arm-with-cut are not written.
    Known by running: `ground/value-mark-gap.ck` (17 meaning yeses).
  `ground/code-or-walker.ck` also holds a node built through ask 249 against the walker over 70 cases of
  many answers, nested backtracking and forced declines (a part and a blueprint that are nothing or no node, too many parts
  for it): the answers are the walker's, code makes the nodes the walker makes, and the list the walker makes on the way is
  not made.
- **The lens round trip writes as code, 2026-12-05.** `ground/lens-round-trip.ck` asks the page of `lens.paged`, one answer
  that gathers `lens.pretty`, and `lens/all.ck` names the `bin.` recipes as roots beside the lens's own, so the writer side
  (`lens.emit` and the rest of that family, which call one another, and `bin.write`) is written as code. The generators that
  call one another are written as functions that hand each answer to a block of their caller, which code calls. What had
  kept them walked was the shape of their code. `emit.nested` regroups a choice whose cut arm is not its first or whose cut guards a `when`, a recipe done
  once (`lens.ready`) is written as its test and declines while it is not ready, and the test of an int before a cut is read
  through `(when A (need B))`, so `lens.emit-leaf` takes every node. Code asks every answer of a condition that has more
  than one, `(if (choice a b) ..)`, as the walker does (`base.any`; before, code took only the first).
  `ground/code-or-walker.ck` holds these against the walker over 270 runs. Over every stored node file in eight
  parts, one process after another (`CK_WALKED`, `/usr/bin/time -l`, folders of their own, load 3 to 3.6), the same bytes in
  every run, against 8561eb6 and against the walker alone, with the bootstrap's reader:

  | Run | Walked steps | By the clock | Processor | Resident, largest part | Resident, parts summed |
  | --- | --- | --- | --- | --- | --- |
  | walker alone | 2,439 M | 73.9 s | 73.9 s | 123.8 MB | 472 MB |
  | stage, first run, 8561eb6 | 57 M | 22.8 s | 22.8 s | 100.9 MB | 465 MB |
  | stage, first run | 57 M | 22.9 s | 22.9 s | 76.3 MB | 436 MB |
  | stage, warm, 8561eb6 | 44 M | 20.9 s | 20.9 s | 95.9 MB | 385 MB |
  | stage, warm | 44 M | 21.1 s | 21.1 s | 71.0 MB | 346 MB |

  With the Form reader before each part (`form/nodes.ck`, `form/read.ck`), warm: 90 M walked as at 8561eb6, the walker alone
  2,264 M; 21.8 s where 21.5 s and 71.6 s; the largest part 100 MB where 119 MB and 136 MB, the parts summed 473 MB where 497
  and 632.
  Nodes, counted in a scratch build of the bootstrap, warm and summed over the parts: with the bootstrap's reader 26.8 M
  made where 29.7 M and the walker 31.3 M, 1.15 M held at the end as at 8561eb6 where the walker holds 1.02 M, the most held
  in one part 0.55 M where 0.94 M and 1.10 M; with the Form reader 14.8 M made where 17.7 M and 22.8 M, 4.27 M held where
  4.27 M and 4.02 M, the most in one part 0.97 M where 1.29 M and 1.19 M. What is held over the walker is 17 thousand nodes a
  part for entering the image (above) and, with the Form reader, about 14 thousand more a part that are not traced. Part by
  part, code is more resident than the walker in three of the eight with the bootstrap's reader (0.5 to 2.4 MB) and in none
  with the Form reader. In `translation/route.ck` 0.51 M nodes stand at the peak where 0.91 M and the walker 0.74 M, and the
  file takes 4.1 s at 66 MB where 4.1 s at 89 MB and the walker 19.2 s at 88 MB.
  Walked still: the reading side (`lens.comp`, `lens.node`: they reach `lens.brace`, which recovers), most of the 44 M of
  a warm run; and a walker's own call of a generator that calls another one.
  Builder 236 (Cursor, 2026-12-08): `form/reader-held.ck` owns that gap as Form (`nums.load-search`):
  parts name form-reader-extra-held / fourteen-k-untraced / lens-comp-still-walked /
  nested-generator-walked; `reader-held-emit` refuses with `refuse-not-yet`; `form.reader-held`
  answers `reader-held-gap-held`. Tracing the Form reader's extra held nodes and coding
  `lens.comp` / nested generator calls are not written. Known by running:
  `ground/reader-held-gap.ck` (17 meaning yeses).
- **A stage folder of the compiler is made under 128 MiB, 2026-12-05.** `check-header` makes one in an empty image folder under
  `STAGE_BYTES` (`CK_NO_BOOT=1`, `ground/add.ck` with `form/stage.aarch64.ck` and `form/passes.aarch64.ck`), with the 65,520 KiB
  machine stack of the full run, and builds the seed through it. The machine stack is charged to `CK_MEMORY_BYTES`: the least bound
  that makes the folder's image, the same bytes as under 128 MiB, found by halving to 256 KiB (the stack takes at most half of a
  bound), is 24 MiB with that stack limit and 20 MiB with 8,176 KiB (57.75 and 37 MiB at 78d2b4e; Compiling holds about what
  running does, above). At fcbe604 it was
  136.5 MiB under the large stack, because `base.block` and `base.push-fn` each held a copy of `base.gen` written into their own
  gathering, as `base.yield-fn` already did; the three ask `base.gen` for its words as a list.
- **Where a cold start goes, 2026-11-30.** A cold start of `ground/add.ck` with an empty image folder is the compile of three leaves by the
  walked optimizer. How each number is known: instructions by `/usr/bin/time -l`; the phases by a scratch build that reads the process's
  instruction count at each `hold` of a seeded cell; steps, nodes and uses from the cost rows (`fb cost`, `region/costs.ck`) of the same run
  published by `CK_FB`; the walker's parts by `sample` over six cold starts of a build with debug lines (2,057 looks at the walker's thread).
  Before the kinds table below, 15.23 G instructions and 17.50 M steps:

  | Phase | Steps | Instructions | A step |
  | --- | --- | --- | --- |
  | reading the compiler and the recipes | 0.05 M | 0.05 G | |
  | `walk.ret`, under the seed's plain return | 5.50 M | 6.48 G | 1,178 |
  | `walk.restore`, under the compiled return | 1.86 M | 1.45 G | 777 |
  | `digest.main` and its file | 10.14 M | 7.14 G | 703 |

  So 43% of the start runs under the seed's plain leaf, which costs about 440 instructions a step more than the compiled one: 2.4 G.
  By pass, steps under each (a look every 4,096th step, so each is within a few thousand): `emit.floor` 16.38 M; the form's rows
  (`form.row`) 11.89 M, of which the finish passes 8.40 M (`form.build` 2.20, `form.alloc` 1.54, `form.wordsx` 1.36, `form.spans` 1.18,
  `form.scan` 1.16, `form.dedupe` 1.10) and lowering 3.08 M; the layout rounds (`emit.settle`) 2.94 M. By what the steps are: 2.20 M calls
  of bound recipes, 2.11 M `choice`, 0.94 M `seq`, 0.40 M `join` (0.26 M `all`, most of them a `tuple`), 0.10 M `held` and 0.02 M `hold`;
  1.92 M fails, each a call of the restore leaf (0.75 M into a `range`, 0.49 M into the other arm of an `if`, 0.26 M ending an `all`);
  5.35 M calls of the return leaf; 2.62 M nodes asked of the store, 1.88 M of them integers, 0.42 M new. By where the processor is: the
  compiled leaves 28%, making and finding nodes 10%, looking up bindings 10%, valuing in place 17%, the rest of the walker's loop 19%.
  Nothing stands out, which is the finding: the cost is 3,300 general steps for each of 5,254 operations, at about 870 instructions a step.
  What was tried and measured, and is not in the tree:
  - *The guarded bodies streamed without a gather, 2026-12-02.* Each `base.guarded` level gathers its body to count it, so a
    word is gathered once for each guard around it. A copy of `form/base.aarch64.ck` whose eight `(base.guarded (all X))` were
    `(seq 0 (choice X))` (wrong code: no gather, no guard) ran the stage alone in 88.98 G against 90.05 G for the same file
    otherwise, both unvouched, own image folders, `/usr/bin/time -l`: 1.2%. Sizes travelling with the words would not pay.
    The stage's walked steps by binding (`fb cost`, named through `lens/show-canonical.ck`) are spread: `emit.each` 10.0 M of
    53.7 M, the searches `emit.in?` 5.5 M and `emit.slot-at` 4.9 M, the rest under 2.6 M each.
  - *The form compiler written by the stage, 2026-12-01.* After the stage, `base.floor emit.floor` runs 99 G (4.2 s, 149 MB at
    most) and answers `no`: of the 530 functions of the form compiler, 3 decline at both sizes and are not stubbed, since none is
    called only where its answers are gathered (`emit.floor`, `emit.made`, `form.finish`), so `base.made-of` finds its sizes declined. Nothing is attached, and a compile after it is
    walked. The cold start's 10.0 G (with `CK_NO_BOOT`, its files given) is 0.33 G reading the files, 4.93 G for the walker's two
    leaves and 4.73 G for the digest. The same compile in a region that compiled the digest before costs 1.84 G, and 2.07 G in the
    stage's region, which holds such a compile: `form.row-of` keeps each function's form row in a cell (`form.rowc`), and a
    second compile of the same functions finds them. Counted by the cost rows of three cold runs published by `CK_FB`: the first
    compile 5.66 M steps, the second 2.10 M, every `form.` pass at 0 steps in the second (`form.alloc` 325,613 and 0); the content
    id was asked 43 times, 1,463 bytes, 3.9 M instructions in all, the same in both. A cold region that did not compile the digest
    first is no cheaper: after the walker's start and the stage, 4.72 G. So the digest of a cold start costs what its passes cost,
    and no part of the region is missing from it.
  - *The passes written one at a time, 2026-12-01.* `form/passes.aarch64.ck`, a start after the stage, writes 25 of the compiler's
    recipes with `base.floor`, each a leaf with its callees (the finish passes, lowering, the layout rounds, gathering), notes them
    as `form.passes` and attaches them; `form/compile.aarch64.ck` attaches them again when it is read after, as `base.aarch64.ck`
    does `base.stage`. `form.row` and `emit.floor` stay walked, since `form.finish` and `emit.floor` are among the 3. Its image, by
    the content of what it read, is 6.2 MB and costs 153 G once per machine: the stage and the passes each note what they wrote
    and fail back past their work, so the nodes the compile made and no note holds are given back, and a start through them
    holds less. Under `held-back-packages`' 128 MB with its 64 MB stack, the Rust render of `nums/write.ck` through them ran
    out of nodes and passed without them; it passes through them now. `lens/mint.ck` there ran out of nodes through them: the pages a start's compile had touched and given back stayed charged, in the run that made the image and in every one that entered it, since the head an image keeps carries each area's peak. Now a part of a start at rest gives back what lies above its counts, as zeros, and is charged for its counts alone (`check-ice` holds a start that made 200,000 nodes and gave them back to be charged as one that made none, run and entered), and `lens/mint.ck` there answers the same with the image of the stage and without it. The stage and the passes read the writer under the choice they fail back past, so a start through them binds no name of `base`, `baseline`, `nodes` or `layout`; a file read under a choice stays among what the start read, as a note does, so the image is still kept by its content. By `/usr/bin/time -l`, before and after, a folder of its own: the stage and passes 286.8 G and 286.6 G; the add start through them cold 5.206 G and 5.191 G at 62.0 MB and 34.7 MB, warm 50.6 M and 50.3 M; `lens/mint.ck` under 128 MB through them ran out, 6.75 G, and answers, 7.93 G. By `/usr/bin/time -l`, a folder of its own, before and after: the stage and passes 12.4 MB and 6.2 MB of image,
    67.9 MB and 57.6 MB at most; the add start through them cold 5.268 G and 5.199 G, warm 51.07 M and 50.72 M; region cold
    7.219 G and 7.126 G. `check-header` holds that a start through it writes the
    walker's return and restore and the digest the same bytes as the walked start. By `/usr/bin/time -l`, an image folder holding
    only that image, the start of `ground/add.ck` given as `stage, passes, walk, digest` (`CK_NO_BOOT`): cold 5.33 G and saved,
    17.4 MB; against `walk, digest` cold 10.48 G and saved, 5.1 MB; the digest's compile in it 2.22 G against 4.72 G, 3.70 M steps
    against 5.66 M. A start that runs these leaves is saved: they were packed by the stage's leaf, which one of our writers wrote.
  - *The warm check walked each name of the folder, 2026-12-01.* An entry cost about 2 M instructions for every file in the
    images' folder, not for every file of its start: `region/rest.ck` read each name there (its bytes walked one at a time, then
    its hex digits) to find those of the start's name. The gate now asks `glob` for `PREFIX` and 32 characters and `.image`, one
    call, and the eviction lists the folder by three patterns; a row of the home is stat'ed from the home's folder with `fstatat`,
    its path not joined; an eight-byte word is read in one expression where it was a recursion; the head's words are loaded from
    the head; the image's head is compared by `memcmp` where 64 bytes were masked one at a time; the areas' check is one loop for
    each part of the region. Measured by `/usr/bin/time -l`, medians of seven, the warm start of `ground/add.ck` as the bootstrap
    starts it: 49.4 M instructions against 56.2 M in a folder of its own image, and 60.1 M against 149.7 M in this machine's
    folder of 43 to 49 files. Counted inside a scratch executable around the entry: of a warm entry, reading `region/rest.ck`'s
    148 KB of records is 4.7 M, its `let` 3.6 M (1,851 steps), the gate about 20 M (12,500 steps, some 1,600 instructions a
    step). Through `stage, passes, walk, digest` (`CK_NO_BOOT`, a folder of these two images) warm 50.6 M against 48.0 M for
    `walk, digest`: two more files of the start and eight more rows.
  - *The bootstrap starts through the stage, 2026-12-01.* The executable offers `form/stage.aarch64.ck` and
    `form/passes.aarch64.ck` before `walk, digest` (10 lines of C more), and `region/rest.ck` chooses: the image of the whole start,
    else the image of the stage and its passes, which the start enters and goes on from; else it answers to go without them, and
    the start is `walk, digest` as before. `check-header` makes the stage's image as the bootstrap names it and holds that the real start
    through the stage and its passes is saved and entered, all four of its files (`fb.entered-at`), and `check-ice` holds
    the choice with stand-in files: without, then through, saved and entered. Measured by `/usr/bin/time -l`, medians of seven,
    `./ck run ground/add.ck`: in a folder with no image of the stage, cold 10.46 G and warm 50.6 M (it tries two names more);
    with it, cold 5.30 G and warm 50.4 M; in this machine's folder 48.8 M; on `707745d` 56.2 M. The images grow by the stage's
    pages: the stage alone 12.3 MB, once per content at 284 G; the add start 17.5 MB where it was 5.1 MB, the start of
    `lens/all.ck` 22.9 MB, that of `region/all.ck` 21.7 MB. One content's add, lens and region starts with the stage are 74 MB, so
    the 256 MB folder keeps three contents where it kept about ten; a content whose stage image was evicted starts as before.
  - *Only our writers' code keeps a start saved, 2026-12-01.* A start that ran code was saved when the leaf's maker was any
    `(pack ..)` node, so a start that packed bytes it held, or read a code leaf through the Form reader (`(pack bp raw)` in
    `form/nodes.ck` and `form/read.ck`), was saved with what that code read: run twice, both runs answered one count of the clock.
    `form/seed.ck` now finds the one `(pack code ..)` node of each writer (`base.made-of`, `emit.made`, the stepper) in the files as
    read, and the seed carries their content ids; the bootstrap trusts a leaf made by one of those nodes, or packed by code that
    one of them wrote, and no other (12 lines of C). A cell would not do, since a start can `hold` any cell. `check-ice` holds both
    cases and a start that runs the stepper, saved and entered. By `/usr/bin/time -l`, medians of five, `./ck run ground/add.ck`
    in a folder of its own: warm 50.57 M against 50.87 M, cold 10.45 G against 10.46 G, saved both.
  - *The trust follows what the writer ran, 2026-12-01.* The writer's node calls names that a start can bind before it runs that
    node. Planted: a start that reads the compiler, binds `emit.word` to a recipe answering the bytes of `mrs x0, cntvct_el0; ret`
    and steps the stepper's `let`, ran that code, was saved, and its two runs answered one count of the clock. Now a leaf is
    trusted by a bit of its node (`trusted`, `region/layout.ck`) set where it is packed: by code that is itself trusted, or by a
    writer's `(pack code ..)` node in an activation of a recipe read from our writers' files with nothing else run since it began.
    The seed carries the id and size of each of those files (`form/baseline.aarch64.ck`, `base`, `compile`, `step.leaf`,
    `form/doors.ck`, `form/operations.ck`, `region/places.ck`); a node read from bytes of one of them is trusted. An activation keeps
    `since`, what `foreign` was when it began, and `foreign` moves when a clean activation evaluates a node no such file holds (a
    `call` made at run time is judged by its recipe), applies a row bound by such a node, calls such a recipe or runs code that is
    not trusted. So the content of what the writer ran is what is trusted, and the seed moves with a change of the emitter in that
    file's row alone (`check-header`). The stepper's pack now lies in a recipe of its own. `check-ice` holds the planted start: not
    saved, two counts. By `/usr/bin/time -l`, a folder of its own, medians of seven, before and after, the start of
    `ground/add.ck` through the stage cold 5.58 G and 5.43 G, warm 50.19 M and 50.48 M (the seed's seven rows more), without
    the stage cold 10.45 G and 10.67 G; the stage's image 284 G both. The walker looked at each node it
    evaluates; now it looks where a node is taken in hand, since only an activation of a writer's recipe or file can be clean
    for what follows (below) and the nodes it evaluates are its recipe's own: a node `step`, `up` or `base` evaluate, the call a
    `host` builds, and a recipe entered by a binding or as a handler, as a `call` was. The warm `lens/to-nodes.ck` over `(add 1 2)`,
    a folder of its own, medians of seven: 8.942 G with the look at each node, 8.851 G with it where nodes are taken in hand.
  - *The trust follows what the writer read, 2026-12-01.* A writer reads cells as well as rows: `form.row-of` takes the row it
    keeps in `(form.rowc fns k)` before it compiles one. Planted: a start that reads the compiler, asks `form.row` for the row of
    `{a | (a + 5)}`, puts `mrs x19, cntvct_el0` where the add was, holds that row in the cell and calls `compile`, was saved, and
    its two runs answered one count of the clock. Now `foreign-cells` (`region/layout.ck`) marks a cell whose last write was not
    clean or not a writer's: a node no writer's file holds, or code no writer wrote, or either after `foreign` moved. A clean
    step that reads a marked cell moves `foreign`, as when it runs what no writer vouches for, and code a writer wrote is clean
    while `foreign` stands where it was when the code began, so its pack is trusted only then. A write is clean only in an
    activation of a writer's recipe, or of a writer's file stepped: a step of such a file outside one runs in an activation of
    its own, clean while it runs, so the cells the compiler writes as it is read (`form.k-*`) are not marked in a start that is
    not a writer's. Nodes are kept by content, so a recipe of a start can hold the writer's own `hold` node; its places hold
    what the start gave. Planted: a recipe `{fns k c began fm | ..}` whose body is the `hold` of `form.row-of`, given the
    forged row: saved, one count, until the write asked whose activation it is in. A clean write while a choice is open keeps
    the mark it found, since a fail puts back the value the mark was for. `check-ice` holds both planted starts: not saved, two counts. By `/usr/bin/time -l`,
    a folder of its own, medians of seven, main and this: the stage's image 284.63 G and 284.84 G, the start of `ground/add.ck`
    through it cold 5.255 G and 5.263 G, warm 51.08 M and 51.03 M, region cold 7.22 G and 7.24 G, four images saved each. Open,
    not tried: a writer's row that holds a value it is given (`form.env-put`) can be called by a start with a value it chose,
    and that cell is clean; trust follows what the writer read, not why its row was called.
    Builder 168 (Cursor, 2026-12-08): `form/env-trust.ck` owns that gap as Form (`nums.load-search`):
    parts name env-put-row-holds-given-value / start-can-call-with-chosen-value / chosen-cell-marked-clean /
    trust-follows-read-not-call-why; `env-trust-emit` refuses with `refuse-not-yet`;
    `form.env-trust` answers `env-trust-gap-held`. Trust-why-called, refuse-clean-on-start-chosen and
    bind-env-put-to-writer-read are not written. Known by running:
    `ground/env-trust-gap.ck` (17 meaning yeses).
  - *A spread that answers more than once, 2026-12-01.* `emit.run-write`, `emit.run-check`, `emit.run-swap` and
    `emit.swap-check` spread their argument into a recipe whose body is a `choice` of the words they write. `emit.many?` looked
    no further than the recipe, so such a row was taken to answer once and `base.special` declined its `choice`. A spread now
    answers many when the body of the recipe it opens does, and `base.gen` opens the spread as `base.spread` does, its lets and
    then each answer of the body (`base.spread` takes the continuation, `no` for one answer). The four are code now, as callees
    gathered by their callers; a row that answers more than once is never a leaf of its own. `code-or-walker` holds a spread whose
    body is a `choice`, one inside an `if` arm with a `when` among its answers, and the same row given a leaf: code, and the
    walker's answers. By `/usr/bin/time -l`, a folder of its own, before and after: the stage's image 284.84 G and 286.60 G (its
    walked `base.floor` compiles these too), the start of `ground/add.ck` through it cold 5.263 G and 5.271 G, warm 51.03 M and
    51.05 M. The census of `base.floor emit.floor` after the stage: 11 decline, then 7.
  - *A spread over a closure of more than seven, 2026-12-01.* The lens closes a recipe over seven values at most and closes the
    close again for more, so a recipe written inside one with eight places or more is a close of a close. `emit.opened` opened
    one level only, and such a spread declined: `emit.bad?`, `emit.inlines?`, `emit.inlined` and `emit.inlined-after`. It opens
    every level now, and `base.captured` gathers the values of all of them, the innermost first, as the walker passes them.
    `code-or-walker` holds a row of eight that spreads a recipe reading its first and last, the same with seven lets, and one
    whose recipe answers twice: code, and the walker's answers where code answers. The census: 7 decline, then 3.
  - *A spread of an argument, 2026-12-01.* `{x | (op.spread f x)}` declined because `emit.wants` went into the recipe a spread
    takes and read its arguments as the function's own: `{a b c | (a + c)}` made arguments 0 and 2 wanted as integers, so `x` was
    not among the nodes at entry. It stops at a recipe as at a quote now, and `emit.lets-clean?` takes a recipe inside a body it
    inlines as it takes a quote (`emit.moved` and `emit.high` already left one alone). `code-or-walker` holds four shapes: a list
    spread, an integer and a short list given (the code declines and the walker faults), and a spread inside a spread. Of the 14
    functions of the form compiler that declined at both sizes, 3 compile now (`emit.counted?`, `emit.loop?`, `emit.bare?`); 11
    still do. A spread in an arm of an `if` declines, and so does `{i | (if (i < 0) no yes)}` given to `base.floor` quoted, on main
    as here; `emit.bad?` declines there. As passes the three cost the stage 0.9 G and the cold add start nothing (5.430 G and 5.433
    G), so they are not among the passes. The census by `/usr/bin/time -l`: 139 G on main, 197 G here, as more is written.
    Not looked into: `code-or-walker`'s second shape declines 232 times walked and 231 through the stage's leaf, on main too.
    Builder 290 (Cursor, 2026-12-08): `form/shape-off.ck` owns that gap as Form (`nums.load-search`):
    parts name second-shape-232-vs-231 / stage-leaf-off-by-one / spread-if-arm-declines /
    eleven-still-decline; `shape-off-emit` refuses with `refuse-not-yet`; `form.shape-off`
    answers `shape-off-gap-held`. Pinning the second-shape count, compiling spread-in-if, and
    closing the eleven remaining declines are not written. Known by running:
    `ground/shape-off-gap.ck` (17 meaning yeses).
  - *Images share the stage, 2026-12-01.* A start that entered an image saves the pages that differ from it, its base (or that
    one's base, so an image has one at most), and its check names the base and keeps the base's head, extent table and extents;
    an entry compares the base's head and table with those bytes and the bootstrap maps the base's extents, then the image's (a
    few lines of C). Eviction keeps a base while a kept image needs it. The saver's own parts went to `region/save.ck`, read only
    when a start is saved, with what it shares of `region/rest.ck` handed to it by name: `region/rest.ck` is 109 KB where it was
    156 KB, and its reading pays for the base's check. The saver hands `region/save.ck` among what the start read, so a change
    to it alone sets apart the images it wrote (`check-ice` plants one): an entry 50.75 M where it was 50.52 M, a cold add start
    5.48 G where it was 5.43 G, by `/usr/bin/time -l`, medians of seven. A start that reads a file that is not there is not saved: a
    home of links without `host/` and `share/` read `share/load.ck` in `region/all.ck`, so that start was cold every time.
    `check-ice` holds a start saved over the stage's image, entered through it, its base kept at a cap of one byte, and started
    again when the base is gone. By `/usr/bin/time -l`, a folder of its own each, medians of seven, before and after: the add start
    warm 50.64 M and 49.99 M, at most 3.97 MB and 3.88 MB; the start of `region/all.ck` 53.80 M and 53.46 M, 4.59 MB and 4.51
    MB; the start of `lens/all.ck` the same, 7.78 MB and 7.70 MB. The images: the add start 17.5 MB and 6.7 MB, `lens/all.ck`
    22.9 MB and 12.6 MB, `region/all.ck` 21.7 MB and 10.9 MB, the stage 12.3 MB both; one content's four, 72.6 MB and 41.5 MB,
    so the 256 MB folder keeps six contents where it kept three. Four contents in one folder (each with its own stage file), their
    add, lens and region starts: 210 MB and 125 MB. Cold starts pay for the comparison: the add start 5.30 G and 5.57 G, `lens/all.ck`
    14.52 G and 14.86 G, `region/all.ck` 7.23 G and 7.59 G. The saver found a page's place in the base by walking
    the base's extents for every page; it now walks the pages and the extents together, in order: cold, medians of one, the add
    start 5.25 G where it was 5.48 G, `region/all.ck` 7.22 G where it was 7.52 G, `lens/all.ck` 14.64 G. The zero pages written
    where the base has a page no area holds occur: none for the add start, some for the `lens/all.ck` and `region/all.ck` starts
    (a planted fault on any, seen).
    Builder 294 (Cursor, 2026-12-08): `form/miss-save.ck` owns that gap as Form (`nums.load-search`):
    parts name miss-file-start-unsaved / cold-pays-base-compare / rest-pays-base-check /
    zero-pages-planted-fault; `miss-save-emit` refuses with `refuse-not-yet`; `form.miss-save`
    answers `miss-save-gap-held`. Saving despite a missing file, trimming base compare cost, and
    pinning zero-page faults are not written. Known by running: `ground/miss-save-gap.ck`
    (17 meaning yeses).
  - *A step is not a cost.* `emit.in?` written as a loop over an index took 7% fewer steps (16.30 M) and 1.7% more instructions (15.49 G): a
    call costs more than a fail into a `range`. Judge by instructions. Measured again 2026-12-02 (`/usr/bin/time -l`, own
    folders, old against new): the loop (`emit.in-at`, a recursion over the place) runs the stage alone in 86.16 G against 90.06 G
    and stage and passes in 109.1 G against 112.4 G, but the add start cold in 9.54 G against 9.44 G (9.49 G without the test of
    a leaf) and over the stage image 4.150 G against 4.138 G: what the stage saves once per writer every cold start pays.
  - *`emit.slot` as rows.* Its memo is one note per program and entry asked, the scan a recursion over the rows. An index of
    every row's name, noted per program, ran the stage in 86.6 G against 90.1 G and held 115 thousand cells against 20 thousand,
    37.9 MB at most against 27.5 MB; the names noted once as a list shared between programs ran in 86.3 G at 27.7 MB, but a
    held list is a node of one member's lane: `ground/rooms.ck` among the members of one substrate faulted `kind` reading
    another member's list. A note shared by members holds numbers.
    Builder 298 (Cursor, 2026-12-08): `form/slot-rows.ck` owns that gap as Form (`nums.load-search`):
    parts name slot-memo-per-program-entry / index-per-program-memory-cost /
    shared-list-cross-member-kind-fault / note-shared-holds-numbers-only; `slot-rows-emit` refuses with `refuse-not-yet`;
    `form.slot-rows` answers `slot-rows-gap-held`. Sharing emit.slot rows across members without a kind fault,
    and pinning the memory-vs-stage tradeoff, are not written. Known by running:
    `ground/slot-rows-gap.ck` (17 meaning yeses).
  - *The form compiler's leaf of the digest at run time.* What `emit.floor` makes of `digest.main` (28,388 bytes) hashes 64 MB
    in 33.6 G and 1.0 s, the seed's leaf of `base.floor` in 76.5 G and 3.5 s. In it all 114 loads and stores of the text
    compute their area's base again: the base is kept only through a `seq` or a `let` whose parts are clean, and the digest's
    accesses sit inside operands, loops and inlined ladders. On AArch64 the leaf of the SHA-256 instructions takes its place
    at run time; this one is the reference it is held against, and the leaf of a processor without them.
    Builder 300 (Cursor, 2026-12-08): `form/digest-leaf.ck` owns that gap as Form (`nums.load-search`):
    parts name digest-main-leaf-28388 / every-access-recomputes-base /
    base-only-through-seq-let / sha256-instr-leaf-reference; `digest-leaf-emit` refuses with `refuse-not-yet`;
    `form.digest-leaf` answers `digest-leaf-gap-held`. Keeping the area base across digest accesses and
    pinning the form leaf against the seed leaf are not written. Known by running:
    `ground/digest-leaf-gap.ck` (17 meaning yeses).
  - *An `all` over a `choice` whose options all stand, valued in one step* (seven lines of C in the walker): 184 thousand of 238 thousand
    such `all`s took it, the leaves were the same bytes, the cold start 14.65 G (3.8% less) and the seed build 6.89 G (1.6% less). Not taken:
    it is C added where C is to come out.
    Builder 292 (Cursor, 2026-12-08): `form/c-out.ck` owns that gap as Form (`nums.load-search`):
    parts name all-choice-one-step-c / c-where-c-to-come-out / cold-start-3.8pct-less /
    seed-build-1.6pct-less; `c-out-emit` refuses with `refuse-not-yet`; `form.c-out`
    answers `c-out-gap-held`. Lifting the all-choice one-step into Form, dropping the walker C,
    and pinning the cold/seed gains are not written. Known by running: `ground/c-out-gap.ck`
    (17 meaning yeses).
  - *The digest's leaf on first ask.* Every run asks the digest: 64 times (3 KB) to enter its image, 3,031 times (266 KB) for one read
    through the lens, 10,497 times (979 KB) to show the compiler in words. The plain leaf is about three times slower, so leaving the
    compile out of the start would cost every later run more than the start saves.
    Builder 306 (Cursor, 2026-12-08): `form/digest-first.ck` owns that gap as Form (`nums.load-search`):
    parts name every-run-asks-digest / plain-leaf-3x-slower /
    leave-compile-out-costs-later / first-ask-compile-in-start; `digest-first-emit` refuses with `refuse-not-yet`;
    `form.digest-first` answers `digest-first-gap-held`. Keeping the digest leaf on first ask and compiling it
    in the start so later runs do not pay the plain leaf are not written. Known by running:
    `ground/digest-first-gap.ck` (17 meaning yeses).

  - *The return compiled in two stages.* The old emitter's `walk.ret` takes 4.79 M steps and 6.06 G under the plain leaf, as much as the
    form's, and the form's compile under it runs at 805 instructions a step: nothing gained.
    Builder 308 (Cursor, 2026-12-08): `form/ret-stages.ck` owns that gap as Form (`nums.load-search`):
    parts name walk-ret-4.79m-steps / plain-leaf-6.06g /
    form-compile-805-instr-step / nothing-gained-two-stages; `ret-stages-emit` refuses with `refuse-not-yet`;
    `form.ret-stages` answers `ret-stages-gap-held`. Compiling the return as one stage so the form's compile
    under it gains instructions per step is not written. Known by running:
    `ground/ret-stages-gap.ck` (17 meaning yeses).

  - *The compiler's own recipes compiled one at a time.* Nine small readers compiled first cost 4.36 G and left the next compile 4% shorter;
    `emit.in?` alone, 14% fewer steps. The passes themselves do not become code: `(held form.falls)` says the form falls on a quoted list
    or entry as a value, on `held` and `hold` under a joined key, and on every record maker, since `tuple` is an `all` over a `choice` and
    so a row that searches; the old emitter takes many of the readers but not `form.op` (eight parts, where `serve` gathers six), `hold`,
    or the fill, alloc and scan passes. So the form as integers in an area comes before the compiler compiled.
    Builder 302 (Cursor, 2026-12-08): `form/recipes-one.ck` owns that gap as Form (`nums.load-search`):
    parts name nine-readers-first-4pct / emit-in-14pct-fewer-steps /
    passes-not-code-form-falls / form-integers-before-compiled; `recipes-one-emit` refuses with `refuse-not-yet`;
    `form.recipes-one` answers `recipes-one-gap-held`. Compiling the form passes as code and lifting
    form.op/hold before the compiler is compiled are not written. Known by running:
    `ground/recipes-one-gap.ck` (17 meaning yeses).
  - *Joining an empty list answers the other list* in `form.cat`: no change (14.154 G against 14.159 G).
    Builder 312 (Cursor, 2026-12-08): `form/empty-list.ck` owns that gap as Form (`nums.load-search`):
    parts name form-cat-empty-joins-other / measured-14.154g-vs-14.159g /
    no-change-kept / empty-list-special-path-missing; `empty-list-emit` refuses with `refuse-not-yet`;
    `form.empty-list` answers `empty-list-gap-held`. A special form.cat path for empty that gains instructions
    is not written. Known by running:
    `ground/empty-list-gap.ck` (17 meaning yeses).

  - *Layout rounds.* `emit.settle` runs 14 rounds over the three leaves and computes 163 rows; a row changes in 12, 3, 0 rounds of the
    return, 7, 1, 0 of the restore and 16, 1, 1, 0 of the digest, and the second settle of each changes none or one. A round that
    computed only rows whose callees changed would compute about 92: built since (the rooms, below), and worth 0.64 M steps.
    Builder 310 (Cursor, 2026-12-08): `form/layout-rounds.ck` owns that gap as Form (`nums.load-search`):
    parts name settle-14-rounds-163-rows / row-changes-return-restore-digest /
    second-settle-none-or-one / callee-changed-only-92-rows; `layout-rounds-emit` refuses with `refuse-not-yet`;
    `form.layout-rounds` answers `layout-rounds-gap-held`. Pinning the callee-changed-only settle gain as Form
    beyond the rooms path is not written. Known by running:
    `ground/layout-rounds-gap.ck` (17 meaning yeses).

- **The kinds of the form's operations are rows.** `form.kinds` in `form/compile.aarch64.ck` holds a row for each of the 22 kinds: whether
  an op of that kind defines a value, is pure, is an access, and which part is its first and its second source. Each row is noted under
  its kind when the file is read, `form.facts` reads it with one `held` and faults on a kind with no row, and `form.defs?`, `form.pure?`,
  `form.access?`, `form.s0` and `form.s1` read it; they were a search of a quoted list at each ask and two ladders of thirteen and six
  cases. `form.kind` and its seven fellows read their part as a field of `form.op` (`child` of a record, its place and its shape, which
  faults on a record of another shape) in one step and no longer call `form.part0` to `form.part7`; `form.setag` reads them so too. The
  reads by a bare number are as many as before: a part read through the lens's name for it (`o.kind`) is stored as a read by a
  number and counted, so the fields are written with their shape. The three leaves a cold start compiles are the same bytes, the seed the same bytes
  (`./ck text form/seed.ck`, compared). Before and after, this machine: the cold start 15.23 G instructions and 17.50 M steps, now
  13.62 G and 15.52 M; `ground/compiles-its-own.ck` 657.3 G, now 646.5 G; the seed build 7.00 G both (the baseline does not use the form);
  `make bench` 3,516 a round and 4,735 a call of `fib`, both as before. `ck.c` is 2,209 lines, unchanged.
  Open, and not understood: with the readers of the other records (`form.out`, `form.live`, `emit.row`) named through the lens's names,
  and six of them moved below their shapes, the leaves were again the same bytes and the cold start 0.7% less, but
  `ground/compiles-its-own.ck` faulted `kind`: once `form.part0` is compiled, the next compile faults. Whether the move or the naming
  does it was not found. Read with their shape, as the next part does, they hold.
    Builder 296 (Cursor, 2026-12-08): `form/kind-open.ck` owns that gap as Form (`nums.load-search`):
    parts name other-readers-named-lens / six-moved-below-shapes /
    part0-compiled-next-kind-fault / move-or-naming-unfound; `kind-open-emit` refuses with `refuse-not-yet`;
    `form.kind-open` answers `kind-open-gap-held`. Naming other record readers through the lens and
    moving them below their shapes without the next-compile kind fault are not written. Known by running:
    `ground/kind-open-gap.ck` (17 meaning yeses).
- **What the form's passes keep is words in two rooms, and no pass rewrites an op.** The ops stay the nodes lowering made. For each
  function `form.placed` takes a room with a row of words for each value (`form.values`: the value it is the same as, its last use,
  where it is defined, its register, whether it is spilled, where its two labels and its loop's head lie, its slow path, the way back
  and its class) and one for each place in the list of ops (`form.places`: how often the areas' bounds moved before it, its two
  sources, what it defines, whether it is a `bin`, the registers that die there, where its value is placed, its sources' registers,
  what a call saves, its last use, how many live values end there, the next live value), with the two ends of the live chain in a row
  of the second room (`form.ends`). Each entry is bound to the maker of one row as a record, so the names of the words are the names
  of its parts and lie beside the nodes. A row's width is its blueprint's count of parts (`form.note-parts` notes each blueprint
  made over its own places), and every pass reads a word by name through a name with two colons (`vf::form.values`, then
  `vf.vector`, a field read of that record and no bare read): no stride or offset is written in the allocator. Known by running:
  `make check-header` plants a field at the head of both records through the lens and answers that fib and a function of
  fourteen live values compile to the same code and each record grew by one; with one stride written back by hand the same plant
  faults in `form.alloc`. Before, each of these was a cell under a key joined for every ask (`form.lu`, `form.df`, `form.vr`, `form.die`, `form.sp`,
  `form.pc`, `form.lp`), the dedupe made every op again with its sources replaced, the scan made the list of live values again at
  every op, and the allocator answered a plan node for each. Now `form.dedupe` writes which value a pure op is the same as and
  leaves that op out of the list, and `form.fill-rows` reads each op's sources through that word, once, into its place; the passes
  after it (`form.fill-loops`, `form.scan`, `form.alloc`) read words only. The live values are a chain through the places, in the
  order they were defined, with a count of those that end at each place, so a value past its last use costs nothing until a spill
  walks the chain. The spans still make their own ops (one `span` and the accesses under it), and the equal constants and the
  groups of accesses are still found by a held key. `form.finish` runs `form.placed` under an `all`, so the rooms, the lists and
  the keys of one function are given back when its words are answered: a start's image is 2.61 MB where it was 3.97 MB, and
  51,292 nodes stand after a cold start where 99,269 did. In the same change: the readers of one part of a record
  (`form.kind`, `form.ops-of`, `form.lv`, `form.r-fn` and nineteen more) are gone and the part is read with its shape where it is
  wanted, 252 places, a call less each; five places that reached a part by spreading the record over a recipe of seven names read it
  with its shape; and what a body reads (`emit.reads-of`, in the baseline) is found once for a body and noted under it, where
  every layout round and every call site found it again. And a layout round (`emit.round`, in the baseline) computes a row again
  only when that row, or a row its body may call, changed in the round before (`emit.steady?`; `emit.reach` lists for each row
  the rows named by any node of its body outside a quote, once for a settle): `emit.kind`, `emit.wants` and `emit.many?` read
  the rows only at the row itself and at a row a node of the body names, so a row whose own row and callees stand as they stood
  is the row it was. The first round of a settle computes every row, and the rounds end as they did.
  How it is known, this machine, `ground/add.ck` with an empty image folder (`/usr/bin/time -l`; steps and cost rows from the same
  run published by `CK_FB`): the three leaves a cold start compiles are the same bytes at each step (`(held frame)`,
  `(held choice-point)`, `(held id)` printed and compared), the seed the same bytes, and `ground/rooms.ck`, `code-or-walker`,
  `compiles-its-own`, `encoding-in-form` and eight more that run compiled code answer as expected. The spill paths run in those
  three leaves (1,716 walks of the chain, 215 values taken out of it, 298 slots picked).
  One expectation moved with it and was mended: `ground/rooms.ck` compared a walked read of the process's own by-content index
  (area 3) with code's read of the same words, and that index is a table every node made changes, the walker's answer among them.
  With fewer nodes standing after a compile a member's working index is smaller and fuller, and a node landed in the words
  between the two reads in three runs of five of `ground-isolated` (`0x4400042c00000000` walked, `0x4400042c44000fc4` by code:
  the second slot filled in between), in none of four on the tree before. The shape reads `bound-by-node` (area 13) in its place,
  a table nothing writes between the two reads, and the comparison is exact as it was: six runs of six.

  | | Before | Rooms | Rooms given back | Readers inlined | Spread parts | Reads held | Steady rows kept |
  | --- | --- | --- | --- | --- | --- | --- | --- |
  | cold start, G instructions | 13.68 | 11.31 | 11.31 | 11.07 | 10.91 | 10.47 | 10.13 |
  | steps, M | 15.56 | 11.99 | 11.99 | 11.62 | | 10.94 | 10.30 |

  Calls of bound recipes 1.78 M before, 0.99 M now. The seed build 7.27 G before and 6.60 G now (`ck text form/seed.ck` entered
  from its images, the third run); `ground/compiles-its-own.ck` through `ground/check-one.ck`, entered from the images of its start, 717.0 G before
  and 638.8 G now; `make bench` 3,524 a round and 4,736 a call of `fib`, as before; `ck.c` 2,209 lines, unchanged.
  Where the steps of the cold start were before the rounds kept steady rows, under each (10.21 M under `emit.floor`): the form's
  rows 6.08 M, of which the finish 3.08 M (`form.build` 1.11 with `form.words` 0.50, `form.alloc` 0.63, `form.spans` 0.46,
  `form.fill-rows` 0.25, `form.scan` 0.20, `form.fill-loops` 0.18, `form.dedupe` 0.17) and lowering 2.63 M; the layout rounds 2.70 M
  (`emit.wants` 1.28 M, `emit.many?` 0.91 M), which the steady rows bring to about 2.06 M; `emit.gather` 0.57 M. `emit.each` is called 113 thousand times and `emit.in?` 36 thousand, 1.0 M and 0.87 M steps under them.
  What it teaches: one thing a walked recipe does (an add, a load of a word, a read of a part) costs 1,500 to 2,000
  instructions, a call of a bound recipe 1,300 more, a cell under a joined key 8,800, a word of a room 3,600. So a pass over words is
  two to three times cheaper walked than the same pass over cells, and no cheaper than that: a cold start near 3 G is the compiler
  running as code. Asked of the baseline, not estimated, by a program in the session's scratchpad that reads every `bind` of
  the baseline (`form/baseline.aarch64.ck`, `form/base.aarch64.ck`) and `form/compile.aarch64.ck`, once each, and asks `base.floor` of it: before the baseline took search,
  it made a leaf of 170 of their 497 definitions; with search, of 291 of 532, taking 996 G instructions; with a wider frame for a
  row that needs it and a row written in place no deeper than three nor into itself, of 344 of 536, taking 322 G (18 MB at most).
  A subset of every eighth definition took 38 G; with no cap on a gather each definition gathers its whole reach, and the subset
  takes 434 G (17 s) and makes 53 of its 70 (49 before an empty `choice` was written as a fail); with every row that answers
  more than once written as a list row it takes 531 G (21 s) and makes 54 of 71. Gathered once for the whole subset, the
  union of their reaches (588 rows) settled once and each row written once, the same 54 are made in 161 G (6 s): 10 G to
  read the files, 39 G to gather, 30 G to settle and 82 G to write the rows, of which the rows that answer more than once
  take about half and the 87 that decline in the 496-byte frame are written again in the wide one (`cb1/cens.txt`; not below
  43 G yet, and kept in the scratchpad, since it is a census and not a check). Asked of `base.floor` alone, its whole reach gathered as one leaf (307 rows, 71 of which answer more
  than once, every one of them pure and so written as a row that returns its list; 116 G, 31 MB; `cb1/stage.txt` in the
  builder's scratchpad), no row is not made, from 10 before the arguments past the sixth, 7 before a row that calls itself may
  answer its own before its calls, 2 before `emit.fill` encoded by arithmetic over rows instead of stepping a node it builds,
  and 1 before a row that answers more than once was written as one that returns its answers: `base.made-of` searches the
  writer's own rows (`base.fn`, `base.as`, `base.node`), which answer more than once and call each other, so they could be
  written neither in place nor as a loop over their own calls (below, "A row that answers more than once and makes no mark").
  Of the 192 not made, 44 answer more than once themselves (`emit.word`,
  `emit.each`, `emit.saves` and the byte writers): those are no leaf by what a leaf is, and are written in place where a search
  calls them. Of the rest, the direct declines by weight then: a search in a row that answers more than once and calls
  itself (`emit.reads`, 132; now written, below), an argument past the sixth that no `let` binds (108; now passed on the stack, below), a `choice` where a value is wanted (36; nearly all an empty `choice`, the `(tuple)` of nothing, which is a fail and is now written as one; a `choice` of two or more where one value is wanted is declined by that name, since the walker takes every answer there), and then a
  gather of more than 49 rows (no longer capped) or of a callee that is not plain (the `base.*` and `emit.*` drivers). Most of the 996 G before was the
  writer writing a row into itself until the frame's slots ran out: with the slots no longer the bound it wrote without end
  (24.7 T instructions, then the gathering area full), so `base.gen-inline` keeps the rows it stands inside of (the `within` part
  of the writer's environment) and goes three deep at most (`base.deep`). A row whose temporaries pass the 496-byte frame
  (`base.room`, 43 slots, from the frame's size) is written again with a frame of 1,024 bytes (`base.wide`), entered by `sub sp`
  and a store of the pair, since the pre-indexed store reaches 504 bytes at most; the seed's leaves keep 496 and their bytes. The seed holds three leaves (`walk.restore`, `walk.ret`, `digest.main`); the baseline that makes them is walked.
  Not done: the words of an op by a row for its kind
  instead of the ladder in `form.words`; four rows in the baseline that reach a part of a `load` or a `store` by
  spreading it over a recipe of seven names. `emit.width` reads the width of a `load`, `store` or `cas` as a field of its
  blueprint, `(child x 2 load)`, and faults on any other node.
    Builder 157 (Cursor, 2026-12-08): `form/op-words.ck` owns that gap as Form (`nums.load-search`):
    parts name op-words-ladder-not-row / load-store-seven-name-spread / four-baseline-rows-spread /
    width-via-child-index; `op-words-emit` refuses with `refuse-not-yet`; `form.op-words`
    answers `op-words-gap-held`. Op words by kind row, named load/store parts and width from
    blueprint are not written. Known by running: `ground/op-words-gap.ck` (17 meaning yeses).
- **An instruction is a row of numbers, and encoding is arithmetic.** Each row of `emit.does` (`form/baseline.aarch64.ck`) is an
  operation and its `a64.word`s: the instruction's word with every constant operand already in it (a `cset`'s condition, a
  `cmp`'s immediate, the fixed registers 16, 17 and 26), and for each register field its shift, its width and which operand
  fills it (`a64.to`). `emit.fill` adds the operands in, shifted, and faults on one wider than its field; the baseline writer
  and the form compiler both encode through it, and nothing steps a built node any more. By `/usr/bin/time -l`, a cold start of
  `ground/add.ck` with an empty image folder, origin/main then this, the same hour: 11.305 G instructions and 11.155 G, 15.5 MB
  and 15.4 MB at most, an image of 5,000 KB and 4,968 KB; the seed's bytes are the same. Held: `code-or-walker` runs every
  operation of the rows on the walker and on the code; planted, a `bxor` whose word is an `orr`'s is told, and `check-header`
  plants the two operand fields of `smulh` swapped.
- **What the baseline writer takes, and what it does not.** Read from `base.node` in `form/base.aarch64.ck`: an integer, a leaf,
  a quote, a list, recipe or lazy written as data (by its id, and a node by its kind), an argument, a `let`, an `if`, a `seq`, a
  `handle` of one part, a load or a store of a place of the head or of an area, a call of itself, a call of a row (an entry bound to a
  plain recipe, which `emit.gather` makes a row of the leaf), arithmetic and `lt` and `eq` of two inline (not `div` or `mod`; `eq`
  when both sides are of one kind), `need`, `fail`, `first`, `all` (so `tuple`), a `choice` of one option or of none (a fail), an `op.spread` of a recipe
  written in place, and any other operation whose count fits what it takes, with up to 26 values in hand, through `serve`. It answers
  -1, and the whole leaf is not made, for any other operation that controls and for `native`. `serve` itself takes only the
  operations that make a value from values and faults `kind` on any other (`ask`, `bootstrap/ck.c`).
  - **A row takes up to sixteen arguments.** x0 to x5 carry the first six, and x6 and x7 the region and the count, so a call of
    a row with more (`base.call`) moves sp down by an even number of words, stores arguments 6 and up there, calls, and moves it
    back; the callee's prologue (`emit.begin`) copies them from just above its frame into slots 6 and up, through x17, since x16
    still holds where the leaf begins. A call of the row itself in its last place writes them into its own slots. The walker
    enters a leaf with six at most (`given`), so a row that reads more declines when the walker enters it and runs when a row
    calls it; one that reads more than sixteen is not made (`base.args`, the mask of x7 then passes 16 bits). The count, the
    arguments that come as nodes and those taken as numbers cover every argument the row reads (`emit.row-again`, `emit.ints`).
    Held: `code-or-walker`'s shapes with eight and seven arguments called, a call of itself in its last place and inside a sum,
    a node past the sixth, a `let` over the seventh, a fail in a `first` and calls inside an `all`, and seventeen arguments left
    to the walker. Planted, each is told: the callee copying one word off, and the caller storing the last one word off. Found
    by running it: the copy through x16 lost the leaf's start, and a call inside such a row went to a wrong place.
    Builder 316 (Cursor, 2026-12-08): `form/sixteen-args.ck` owns that gap as Form (`nums.load-search`):
    parts name walker-enters-six-at-most / stack-args-six-and-up /
    row-over-sixteen-not-made / prologue-copy-via-x17; `sixteen-args-emit` refuses with `refuse-not-yet`;
    `form.sixteen-args` answers `sixteen-args-gap-held`. Lifting walker entry past six without losing the leaf
    start, and making rows that read past sixteen, are not written. Known by running:
    `ground/sixteen-args-gap.ck` (17 meaning yeses).

  - **Search is written in place, with no choice point.** The status register x26 holds a bit for each way a value can end: 1 the
    code declines, 2 the value is nothing, 4 it failed, 8 a `first` has its answer (a cut). Every op skips while any bit is set, so a
    fail or a cut needs no jump. `base.gen` writes the code for each answer of a node that answers more than once, followed by its
    continuation, a list of steps that `base.go` writes: `gathered` hands the answer to `all` (the bootstrap's gathering), `(cut
    slot want)` keeps it for `first` and sets the cut bit, and `(hole x i)` keeps it in a slot and goes on with x, its part i now
    that slot. A `range` is a loop over two slots; a `choice` writes its options one after another, each with the continuation; an
    `if` tests once and writes the continuation in each arm; a `let` whose value searches, and an operation, `seq` or `need` with a
    part that does, value the parts before it in their order and then search that part with a hole. After each answer, a status of 0
    or 4 goes on to the next and anything else leaves the loop; `all` closes the gathering when the search ends with 0 or 4, `first`
    takes its slot when the status is 8 and fails when the search ends with no answer. A call of a row that answers more than once,
    like `emit.each`, is written in place: its arguments become `let`s at free places and its body, moved there, is searched (`base.gen-inline`);
    where the row cannot be written in place, it is called as a function that hands each answer to a block (below).
    Builder 318 (Cursor, 2026-12-08): `form/search-place.ck` owns that gap as Form (`nums.load-search`):
    parts name status-bits-in-x26 / ops-skip-while-any-bit / gen-inline-multi-answer-row / non-inline-hands-each-to-block; `search-place-emit` refuses with `refuse-not-yet`;
    `form.search-place` answers `search-place-gap-held`. Lifting search that still needs a choice point, or a multi-answer row that cannot be written in place, into live Form beyond this claim is not written. Known by running:
    `ground/search-place-gap.ck` (17 meaning yeses).

  - **A row that searches and calls itself is a loop over its calls still to be made, with no choice point**
    (`base.gen-recur`). Their arguments wait in the area `pending`; the loop takes the first, binds its arguments, and
    searches the body once: an answer of the body's own goes to the continuation, a call of the row itself is put aside
    (`base.gen-push`) and the search goes on, and when the body is done what it put aside goes before what waited, in its
    order. That keeps the walker's order when, in one activation, no answer of the body's own can come after a call
    (`base.rec-class`): an `if` may choose one or the other, and a `choice` may give its own answers and then calls
    (`(choice x (self (x - 1)))`, `emit.calls-in`) but not a call and then its own (`(choice (self (x - 1)) x)`).
    Builder 320 (Cursor, 2026-12-08): `form/search-recur.ck` owns that gap as Form (`nums.load-search`):
    parts name pending-holds-self-call-args / body-answer-to-continuation / self-call-pushed-aside / rec-class-keeps-walker-order; `search-recur-emit` refuses with `refuse-not-yet`;
    `form.search-recur` answers `search-recur-gap-held`. Lifting `base.gen-recur` / `base.gen-push` / `base.rec-class` into live Form beyond this claim is not written. Known by running:
    `ground/search-recur-gap.ck` (17 meaning yeses).

  - **A row that answers more than once and makes no mark can be a function that hands each answer to a block of its
    caller** (`base.push-fn`, `base.fn`). A call of it in a search passes the search's continuation as that block
    (`base.pcall`, `base.block`), so a recursion through other rows, or one that gives its own answers after its calls,
    keeps the walker's order and stops where the walker stops. It is taken where the call cannot be written in place (into
    itself, deeper than three, a loop that `base.rec-class` refuses, or an argument still to be made that could show) and
    where the copy in place is longer than `base.long`. A row that marks (`store`, `hold`, `bind` or a host call, in it or
    in a row it reaches: `base.marking`, a fixed point over the rows' calls) stays the stub that declines, and a pushing
    row whose body still declines in the wide frame is written as that stub and noted under its name
    (`(join base.fn (tuple named))`).
    Builder 322 (Cursor, 2026-12-08): `form/hand-each.ck` owns that gap as Form (`nums.load-search`):
    parts name push-fn-hands-each-to-block / pcall-passes-search-continuation / taken-when-not-in-place-or-long / marking-row-stays-declining-stub; `hand-each-emit` refuses with `refuse-not-yet`;
    `form.hand-each` answers `hand-each-gap-held`. Lifting `base.push-fn` / `base.pcall` / `base.marking` into live Form beyond this claim is not written. Known by running:
    `ground/hand-each-gap.ck` (17 meaning yeses).

  - **The baseline compiles itself, and its leaf writes itself.** `(base.floor base.floor)` is a code leaf of 693,260 bytes
    (126 G to write, by the walker). Run natively, it writes the same bytes the walker's `base.floor` writes for fib (464), for a
    search (`(let s (a + b) (all (range 0 (band s 7))))`, 500) and for `base.floor` itself: the fixed point. Tried in a session: held in the seed for AArch64 only (in the cell of a key made of the ids of the seven files the
    writer is built from, so a changed writer finds no leaf, and computing those ids gives the process the ids of the
    constants the leaf names by id; without them it faulted `no-node` on the entry `operation`) and attached as `base.floor`'s
    faster form when the writer is read, the seed built again on itself the same 776,031 bytes, 136 G to build against 7.2 G,
    and `code-or-walker` answered as before (22.4 G against 22.7 G). It costs every process: a cold start of `ground/add.ck`
    10.82 G against 10.43 G, 20.5 MB against 15.8 MB and an image of 6,324 KB against 4,980 KB, and `check-ice`'s directory of
    images capped at 700,000 bytes no longer holds the one just saved. A leaf only the writer's readers use belongs beside the
    seed, read by them, not in what every start reads, and it is there now: `form/stage.aarch64.ck` is a start that reads the writer
    and on AArch64 writes `base.floor` with itself, notes the leaf as `base.stage` and attaches it as `base.floor`'s faster form;
    `form/base.aarch64.ck` attaches it again when it is read after. The image of that start is kept in the shared folder by the
    content of what it read, whatever folder `CK_IMAGES` names for the caller (`STAGED`), so the leaf is written once per machine
    for each writer and entered after, by a target of the full run too, whose folder is its own and began with the start
    images alone: there it wrote the leaf again on every run, 120 G and 4.8 s of a core, and `check-header` alone took 18.6 s
    against 14.0 s entering it; on x86-64 the start
    writes nothing and `base.floor` walks. `make header` builds the seed through it, and `check-header` builds it so and asks
    the held leaf to write `base.floor` again (`STAGE_FIXED`): the same leaf. By `/usr/bin/time -l`, the seed build 7.05 G
    walked, 3.97 G through the stage entered (20.3 MB against 14.8 MB at most), 120 G the once it writes the stage, whose image
    is 12.8 MB; the same 86,638 bytes each way. The fixed point through the stage entered 44 G. The census that asks
    `base.floor` of each of the 480 definitions of the baseline, the writer and the form compiler makes 370 either way, the
    same answer, in 2,876 G walked and 1,180 G through the stage (157 MB at most against 57 MB), and the held leaf declines none
    of the 480; a trace of its asks shows each `child`, `count`, `blueprint`, `join` and `held` it does as an ask of the bootstrap. A cold start of `ground/add.ck`
    does not read it: 10.478 G, 15.8 MB and 4,980 KB, as before. Seen by probes in the scratchpad that run one row, or one expression, through `base.floor` natively against the walker,
    with `emit.rooms` and `emit.under` noted around both runs as `base.floor` notes them. What declined, and why:
    - An `op.spread` whose recipe is written in place was called as a row when `op.spread` itself had been gathered as one, and
      that row is the stub that declines: `base.node` writes it in place first; `emit.assumed`, `emit.check`,
      `emit.outside-check` and `emit.ungive` read their rows' parts as fields.
    - `emit.wants` carries the places a `let` binds to a node, so in `(let n a (if (n = b) 1 2))` it does not want `b` as an integer.
    - A call of a row put its arguments in the registers above the one it answers in, and declined when they passed x25: a
      call of six arguments inside the test of an `if` (whose test answers one register up) did, so `emit.wants`, which calls
      `emit.env` there, was written as the stub in both frames. A call now loads x0 to x5 from the slots its arguments are
      kept in, and the last from the register it answers in, as a call of more than six already did; it needs no register
      above its own.
    - `base.node` and `base.as` wanted their `x` as an integer, from `(emit.number x ..)` in the arm of
      `((blueprint x) = int)`, so a caller turned a node there into a number and declined. In the arm of an `if` whose test is
      that `(blueprint (arg p))` is `int`, a want of `p` as an integer now says nothing of the parameter (`emit.int-tested`):
      `p` stays a handle and is turned into a number where it is used.
    - `emit.reads` counted the arguments a recipe written inside a row reads as the row's own, so a row holding
      `(op.spread {p q | q} v)` was written to take two arguments and declined on its entry when called with one. It stops at a
      quote, a recipe and a lazy, as `emit.moved`, `emit.high` and `emit.spots` already did.
    - A recipe that names an outer name is written by the lens as closed over the outer places (`(close {..} a b ..)`), and
      `base.spread` took only a plain recipe, so `emit.bind`'s spread was a call of `op.spread`'s row, the stub. A closed recipe
      is now written in place too, the values it holds bound first (`emit.opened`); `emit.calls` and `base.run-in` look inside
      a recipe spread in place, so the rows it calls are gathered and its marks seen.
    - A row's integer arguments could hold themselves: in the first round of `emit.settle` every row gives an integer, so in
      `base.calls?` `((emit.calls-in x) = named)` wanted `named` as one; `base.rec-class` passed `named` on to it and to itself,
      and once wanted it stayed, through its own call and through `found` read back. Its leaf then declined turning a name into a
      number in the wide frame. `emit.row-again` now reads what a row wants with every argument it reads a node, and a call of
      the row itself adds no want: a row's integers come from what is read, not from what it wanted before.
    By `/usr/bin/time -l` with an empty image folder, a cold start of `ground/add.ck` before and after these three: 10.431 G against
    10.478 G, 15.8 MB both, an image of 4,980 KB both; the seed 86,638 bytes, the same, its build 7.04 G against 7.05 G;
    `code-or-walker` 22.6 G, and it holds three more shapes, each declined before: a recipe spread in place that reads its second
    part, a closed recipe spread in place, and an argument a row passes to itself that another row wanted as an integer.
    By `/usr/bin/time -l`, a cold start of `ground/add.ck` with an empty image folder, before and after these two, alternated:
    10.528 G and 10.533 G instructions against 10.433 G and 10.433 G, 15.8 MB and an image of 4,980 KB in all four; the seed
    87,342 bytes and 86,638, its build 7.29 G and 7.23 G. A decline of the code where the walker answers is a
    disagreement, and `code-or-walker` says each with its count (below); these moved none of it.
    Builder 324 (Cursor, 2026-12-08): `form/self-leaf.ck` owns that gap as Form (`nums.load-search`):
    parts name floor-compiles-floor-fixed-point / leaf-beside-seed-staged-image / aarch64-attaches-faster-form / x86-writes-nothing-floor-walks; `self-leaf-emit` refuses with `refuse-not-yet`;
    `form.self-leaf` answers `self-leaf-gap-held`. Lifting an x86-64 self-written `base.floor` leaf, and keeping the staged leaf out of every cold start's default image, into live Form beyond this claim is not written. Known by running:
    `ground/self-leaf-gap.ck` (17 meaning yeses).

  - **A nothing is told from a fail only where it is the value.** A `need` makes a nothing of its value a fail, `all` leaves it out
    and `first` answers it, but only when its value is `base.strict?`: every nothing inside would reach it, as through operations
    that read or build and the last part of a `seq` whose other parts cannot be nothing. Otherwise a nothing there declines, since the
    walker goes on past a nothing in a `seq` or a `let` where the code skips. A node that is nothing travels as handle 0 with no bit set,
    and is told by the same tests. An `if` whose test is not strict declines on a nothing in it rather than taking the other arm.
    A nothing that is the row's answer is handed back with its reason (2026-12-02): a sum, difference, product or shift in the
    row's last place (`base.math`, `last`) sets bit 4 of the status for range where elsewhere it sets bit 1; an operation asked
    in the last place whose answer is a number sets bit 6 when it answers nothing, and an ask that answers nothing leaves its
    reason in the machine, as the operation walked would; a call in the last place passes on a callee's such status. The end
    (`emit.end`) gives k 5 and the status when no bit of the four is set, and the bootstrap answers nothing with the reason that
    bit names (`NOTHING_WHY`); any other status still declines. The end now tests the status once and returns: the four
    instructions of a clean return where there were twelve, the rest past the return. A `(handle x)` is not the last place: the
    walker answers `nothing-in` there. Code of `base.floor` declines with k 7 and its status in place of k 3, at no instruction more, and the bootstrap fails
    the call as the walker does when the fail bit is all that status;
    where it made a fail of a nothing (`base.need`, `base.step`) it writes the machine's `loose`, since an inline step's nothing
    left no reason there, and the bootstrap declines a fail of code marked loose; the mark of a call is its callers' too. Open in
    this class: a nothing an operation in the last place reads (`nothing-in`), a nothing a `seq` goes past or an `all` leaves out
    (and with it the reason such a nothing leaves for a later fail, when the code answers), a fail of the emit or form compilers'
    code, a fault the walker names (`arg`, `not-a-recipe`), and `walk.kept?`,
    whose `if` takes the other arm on a nothing a `let` bound.
    Builder 214 (Cursor, 2026-12-08): `form/nothing-class.ck` owns that gap as Form (`nums.load-search`):
    parts name nothing-in-last-place / seq-all-nothing-unreasoned /
    emit-form-fail-unhandled / walk-kept-nothing-arm; `form.nothing-class-emit` refuses with
    `refuse-not-yet`; `form.nothing-class` answers `nothing-class-gap-held`. Nothing-in last place,
    seq/all nothing with reason, emit/form fail, and walk.kept on a let-bound nothing are not written.
    Known by running: `ground/nothing-class-gap.ck` (17 meaning yeses).
  - **What a fail would have to undo is not written in a search.** Inside a `first` or an `all`, an operation that marks
    (`op.marks`: a store, `hold`, `bind`, a host call) and a call of a row whose body, or a body it calls, marks are declined, since a
    fail in the walker gives them back and the code would not. A test of an `if` is not counted as a search: a mark in it stays, as before.
    Builder 314 (Cursor, 2026-12-08): `form/fail-undo.ck` owns that gap as Form (`nums.load-search`):
    parts name fail-undo-not-written-in-search / marks-inside-first-all-declined /
    op-marks-store-hold-bind-host / if-test-not-counted-as-search; `fail-undo-emit` refuses with `refuse-not-yet`;
    `form.fail-undo` answers `fail-undo-gap-held`. Writing fail undo so marks inside first/all can stand in code
    as the walker gives them back is not written. Known by running:
    `ground/fail-undo-gap.ck` (17 meaning yeses).

  - A `call` whose first part is a recipe written in place, or a quoted one, is taken as lets: when a
  leaf is not made, `base.made` makes it once more with each such call written as a `let` for each value, at places past every
  place its row names, and the recipe's body moved to those places (`emit.plainer`, `emit.as-lets`; the walker's rule for a `let`
  is that argument k is set in an activation of at least k + 1, so the places need not follow one another). A call stays a call,
  and the leaf is left to the walker, when the recipe reads an argument it was not given, names `self` or the caller's scope
  (`up`, `base`, `step`, `outside`, `layer`), holds a recipe of its own, or holds a `cut` outside an `if` or a `first`: each of
  those means something else once the body stands in the caller's activation. A literal that calls itself is not written in place:
  on that attempt it stays a call of a function of its own (`emit.lifts?`). An `op.spread` of a recipe written in place is the
  same, with a check that the node has as many parts as the recipe reads (fewer declines: the walker faults `arg`).
    Builder 216 (Cursor, 2026-12-08): `form/self-literal.ck` owns that gap as Form (`nums.load-search`):
    parts name literal-calls-self-unlifted / emit-lifts-keeps-call /
    self-literal-not-as-lets / inplace-self-refused; `form.self-literal-emit` refuses with
    `refuse-not-yet`; `form.self-literal` answers `self-literal-gap-held`. A self-calling
    literal written in place as lets is not written. Known by running:
    `ground/self-literal-gap.ck` (17 meaning yeses).
  - Held: `ground/code-or-walker.ck` runs 89 shapes over 49 pairs of values through `base.floor` against the walker and pins which
    are code: 78 are, two rows that search and call themselves, the two that a loop refuses (a search around the call, a call
    before its own answers) and two rows that call each other, now each a list row, one of those under a `first` and inside a
    product, a row that marks left to the walker, a nesting of seven ranges that needs the wide frame, among them `first`, `when`, `need`, `fail`, `all`, `tuple`, `range`, choices of several options, nested searches,
    an `if` with a search in an arm or its test, a row that fails inside a `first`, a row that answers more than once written in place,
    and `op.spread`; a decline of code where the walker answers is a disagreement, said with its count: per shape that is code, the pairs it declines
    and those it answers otherwise; per row of the walker it runs (`walk.f`, `walk.most`, `walk.mark`, `walk.kept?`, 289 pairs each) the pairs it declines and
    pairs it answers otherwise; and a single recipe that declines keeps the walker's answer beside "declined". A `load` of an area of the process's own stops at its count, in the walker and in code (a span of reads is checked
    at the count, a span of writes at the room), so what an earlier run gave back is never read; those counts are pinned, alone and in `ground-together` alike. The walker's return reads the frame it pops before giving it back. By `/usr/bin/time -l`, a folder of its own, before and after: the stage and passes 286.6 G and 318.2 G (the seed's return, which `base.floor` writes without spans, reads six places more); the add start through them cold 5.183 G and 4.808 G; the lens warm 36.78 G and 36.77 G. The expectation pins that list, the work still open, by the causes named above (a nothing with its reason). `#1042`, which compares its argument with 5 when it is a
    leaf and calls itself on its parts otherwise, was written to take that argument as an integer, so a list given it declined:
    in an arm of an `if` whose test is `(leaf (arg p))`, a want of `p` now says nothing of the parameter (`emit.int-tested`), as
    in one whose test is that its blueprint is `int`. The cold start and the seed build are as before (10.478 G, 7.05 G). Planted, a decline after every
    `band` is told on 22 more shapes and two recipes. The store
    inside an `all` is left to the walker, as are the shapes of the calls above that the baseline does not take. Planted, each is told: with
    the slot a hole reads one place off, the shapes that search are no longer code; with a fail that leaves a `choice` in place of
    trying its next option, the answers differ; with a list row's parts read from 1, or from the slot past the list, or a pushed
    `if` with its arms swapped, they differ (the last two on 419 and 235 pairs). Not taken yet: a choice point kept across a call (`choice-point`
    and `frame` cells).
    Builder 212 (Cursor, 2026-12-08): `form/choice-across.ck` owns that gap as Form (`nums.load-search`):
    parts name choice-point-across-call / frame-cells-unkept /
    choice-not-kept-over-call / call-drops-choice-point; `form.choice-across-emit` refuses with
    `refuse-not-yet`; `form.choice-across` answers `choice-across-gap-held`. Choice point kept
    across a call with frame cells is not written. Known by running:
    `ground/choice-across-gap.ck` (17 meaning yeses).
    A leaf gathers as many rows as
    its calls reach, up to 1,023 (`emit.rows-most`: a call reaches its row's place in the table by one `add` of 12 bits); the outside
    check's mask covers handles 1 to 128 and needs no more, since a row assumes only operations, whose handles are below 128 (`emit.ops`
    takes no entry; asked, `wmul` is 121); the cold start never met the old cap of 49 (10.378 G against 10.382 G with it).
  - **The writer is a file of its own.** `form/base.aarch64.ck` holds `base.*`, the writer; `form/baseline.aarch64.ck` keeps the
    encoders and the `emit.*` rows that the form compiler shares, so a start, which reads the form compiler, no longer reads or keeps
    the writer. The seed build (`form/seed.ck`), `form/plain.ck`, `ground/code-or-walker.ck` and `flow-walker`'s planted writer read it.
    By `/usr/bin/time -l`, a cold start of `ground/add.ck` with an empty image folder before and after the move, the same hour:
    10.386 G instructions and 10.375 G, 15.3 MB and 15.0 MB at most, an image of 4,532 KB and 4,420 KB (origin/main before search:
    10.35 G, 15.1 MB, 4,436 KB). The seed build 17.24 G against 17.06 G before search, the seed's bytes the same.
    `ground/code-or-walker.ck` takes 19.3 G.
    Builder 326 (Cursor, 2026-12-08): `form/writer-file.ck` owns that gap as Form (`nums.load-search`):
    parts name base-writer-own-file / baseline-keeps-shared-emit / start-no-longer-keeps-writer / seed-plain-code-or-walker-read-it; `writer-file-emit` refuses with `refuse-not-yet`;
    `form.writer-file` answers `writer-file-gap-held`. Lifting further splits of shared emit/encoder rows out of starts that still keep them, beyond this claim, is not written. Known by running:
    `ground/writer-file-gap.ck` (17 meaning yeses).

- **Every process of the bootstrap is listed; a published one is shown in flight.** Each `ck` and `seed-run` process writes a
  row in `/ck.seen`; `fb list` shows every live one with its program and, where `CK_FB` published the region, its mode,
  step, steps a second, the binding it stands in and its heaviest bindings (`spec/framebuffer.md`, "The processes seen").
  Publishing every region by default was tried and taken back: a start from its image took 136 ms where it takes 6 ms, and
  the full run 244 s of its 213 s; the spec says what would give both. Seen by hand, on two runs started together, one
  published and one not. `check-live` holds it: while its long run goes, `fb list` must show the run among the processes seen and
  `fb cost` its cost rows. `fb list` reads each process in a process of its own, so a region that cannot be read ends only its own
  lines (read in `tools/fb.c`, not planted).
    Builder 328 (Cursor, 2026-12-08): `form/process-seen.ck` owns that gap as Form (`nums.load-search`):
    parts name every-ck-writes-ck-seen-row / fb-list-shows-live-processes / publish-every-region-taken-back / check-live-holds-fb-list-cost; `process-seen-emit` refuses with `refuse-not-yet`;
    `form.process-seen` answers `process-seen-gap-held`. Lifting planted `tools/fb.c` reads into Form, and publishing every region by default without the measured start cost, beyond this claim is not written. Known by running:
    `ground/process-seen-gap.ck` (17 meaning yeses).

- **A node that stands is valued where it stands.** A node that answers itself (data, a quote, an argument, `self`) or is an
  operation that only makes a value from values, on such nodes four deep, takes no step, frame, link or return of its own:
  the walker values it in the step of the node it is part of. So a node whose parts all stand runs in one step; a `let` of
  such a value, a `need` of one and the parts of a `seq` likewise; and an option that begins `(cut (need test))`, which is
  what `if` is, has its test before any choice is opened, so an `if` whose test stands opens none and fails into nothing.
  A binding on the operation, on `step`, or an argument that is nothing sends the node the walked way as before. Held by
  the whole catalogue answering as it did; the three leaves a cold start compiles are the same bytes with it and without
  (`form/walk.ck`, `form/digest.ck`; compared in a scratch build with the valuing switched off). What differs in the region:
  nodes a failed test made are no longer given back by that fail (it opens no choice), and step counts are smaller.
  By the same method on this machine, before and after: a cold start of `ground/add.ck` with an empty image folder 30.79 G
  instructions and 47.2 M steps, now 15.22 G and 17.5 M; `make bench`, a round of the counting loop 7,437 instructions and
  20 steps, now 3,516 and 2, a call of `fib` 8,493 and 22, now 4,735 and 3; the seed build 9.53 G, now 7.00 G;
  `ground/compiles-its-own.ck` 904.8 G, now 657.3 G. `ck.c` is 2,209 lines from 2,098, of which 21 are the rows of the processes seen. Also in the measure: code that asks
  `at` of a handle is answered without a number being made for it (6.4 M asks of the cold start).
    Builder 330 (Cursor, 2026-12-08): `form/stand-value.ck` owns that gap as Form (`nums.load-search`):
    parts name self-answering-no-own-step / value-ops-four-deep-in-parent / if-test-stands-opens-no-choice / nothing-binding-walked-as-before; `stand-value-emit` refuses with `refuse-not-yet`;
    `form.stand-value` answers `stand-value-gap-held`. Lifting stand-valuing past four deep, and further cuts of walk cost without changing leaf bytes, beyond this claim is not written. Known by running:
    `ground/stand-value-gap.ck` (17 meaning yeses).

- **`make check` runs three flows.** A BML expression passes through the source lens and the
  runtime. A standalone process receives a packed image and answers requests by id. A live
  recursion accepts an addition counter from another process and finishes with the expected answer.
  `make check-full` and `make check-deep` between them also run the applicable ground programs separately and together (77 on AArch64), compare the
  generated header and check encoding, freeze and thaw, hardened native execution, framebuffer
  replay, deferred writes and the budget for bare numeric reads.
    Builder 332 (Cursor, 2026-12-08): `form/check-three.ck` owns that gap as Form (`nums.load-search`):
    parts name bml-through-source-lens-runtime / packed-image-answers-by-id / live-recursion-addition-counter / check-full-deep-ground-and-budget; `check-three-emit` refuses with `refuse-not-yet`;
    `form.check-three` answers `check-three-gap-held`. Lifting more than three end-to-end flows into `make check`, and folding check-full/deep ground into Form beyond this claim, is not written. Known by running:
    `ground/check-three-gap.ck` (17 meaning yeses).

- **The full run has 213 seconds and a deep run beside it.** The catalogue is 30 targets, rows of
  the node `ground/units.ck`: each row its lane, whether the full run runs it or leaves it to the
  deep run, its seconds of the processor as last measured, its name and what it covers. The deep
  run finishes the ordinary lanes first, then runs each deep target on its own. Those targets
  already start parallel workers. Their per-target time limit starts when their turn begins. Each flow
  of the four held-back groups is a target of its own. The Makefile reads the rows.
  - *A verdict is kept.* A target that ended as expected leaves an entry in the shared cache
    (under `~/Library/Caches/coherence-seed` with `lockf`, the user cache directory with `flock`, or
    the checkout with neither tool) of every file it
    read with its digest, and every file it asked for that was not there; the bootstrap notes
    them when `CK_READS` names a file, by the path the host has for what was opened, so a file
    given as the input, and a file of a copy of the tree, is named as itself. The runner hashes up to
    64 paths per process. Over 258 files and one absent path, the manifest matched byte for byte,
    and user CPU time fell from 4.53 s to 0.17 s on the M4 Max. A file can reach a target by other
    hands than the bootstrap's (`cat` into a pipe or a fifo, `cmp`, `cc`, `codesign`, a process
    killed before it writes its notes), so beside them stand the files the target's recipe names:
    awk reads make's database (`make -pq`) and takes the recipe's lines, the variables they call
    and the recipes of the targets they make in turn, every word that is a file of the checkout
    (`RECIPE_NAMES` in the Makefile, a recipe line, since Form has no reader of make yet). Beside
    the paths is one digest of what every target stands on: the executables, the Makefiles, the
    files the start of every run reads, and the versions of the tools on the host. While all of that is as it was, `make check-full` does not run the target again
    and says it reused the verdict. An entry is named by the target, that digest and the digest of its
    own lines, so versions stand side by side and none is written over: main and a branch, or two
    checkouts, alternating, each keep what they judged. A verdict that holds is marked used, and the
    folder is held to 16 MB by taking away the entries used longest ago. Each run plants a changed
    file, a file that appears, a file piped into a process by a target the recipe makes, named by a
    variable, a changed key and a second content kept beside the first, and each
    must end, or keep, the verdict it should, and it plants three entries and a use, of which the
    bound must keep the two used last. Two keys and two contents alternating six times ran a
    target six times when one file stood for each target, and three times side by side; on
    2026-12-01 a run with every full verdict kept took 3 s, as did one from a second checkout. What a verdict does not see: a file a program opens
    through the host's own rows by name, which the flows do on folders their check makes; a file
    another hand reads by a name the recipe computes as it runs (`ground/$p.ck` in a loop), which the
    bootstrap never opens; and time.
  - *Every cache keeps versions side by side.* Each entry is a file of its own named by all it stands on,
    none is written over, a hit is marked used, and each folder of `~/Library/Caches/coherence-seed` is held
    by taking away what was used longest ago: the verdicts (16 MB), the images (256 MB), the kinds answers
    (32 MB), the base's counts (1 MB), the digests `(id path file)` keeps by device, inode, size and both times to the nanosecond (1 MB, in the folder `region/rest.ck` hands the bootstrap), the Go build cache (512 MB, which Go itself trims only after five days
    unused), and the local model's answers (64 MB) and file digests (1 MB, keyed to the nanosecond). The
    image folder of each lane is still its own, begun with the start's images. A start that enters an image
    names the files the image stands on as a start that read them does, and the optional files of the start it
    found absent, so a verdict would see them through a shared folder too (`check-ice` holds it); but on four
    targets a warm shared folder saved nothing measurable against the lane's own, so sharing it earns nothing.
  - *What does not fit is left to the deep run.* Five rows are marked deep, in seconds of the
    processor in `make check-deep` on 2026-12-01 at a load of 4 to 8: the packages check (303 s),
    the ground programs a second way, in three processes (159 s), the three ground programs that
    make the most nodes, as members (152 s), every file of the lens read by the reader in form
    (59 s), and the flow of a translation delivered (150 s, 182 s by the clock, one process after
    another, the longest lane). `make check-full` uses their verdicts while they hold and names them as
    left when they do not. `make check-deep` has no budget and reuses nothing: it runs all 30 and
    each leaves its verdict. It is run when one of the five is touched and before a release. All
    86 maintained tests run in one of the two.
  - *Its seconds are those of a quiet run.* The clock and the processor's seconds both grow when other work has the
    machine: one tree's `check-header` took 182 s of the processor at a load of 8 and 233 s at 63, and three full runs of
    one tree read 155 s, 290 s and 381 s by the clock. So a run measures the machine beside itself. Every few seconds it
    starts a process that does one fixed piece of work (30,000,000 additions in perl, which no file of the tree can
    change) and notes how long it took. A full run that reused nothing and ended as expected leaves the mean in
    `verdicts/pace` when it is the least seen here: the pace of the quietest whole run. Each stretch of a later run
    counts by that over what the work took then, never more than its clock, and a target's limit is counted the same
    way. The run's row `machine` in its region holds both numbers. How the measure was chosen, 2026-12-09, with 48
    spinning processes beside it: a walked loop of 6,000,000 steps took 1.09 s quiet and 4.7 s loaded (4.3 times), a
    sampler started anew 0.275 s and 1.13 s (4.1 times); at 16 spinners 1.39 and 1.25 times. A sampler that slept
    between samples read the 48 as none (0.070 s where 0.086 quiet), since a process that slept is handed the
    processor first, and a forked one read 10 to 14 times; both were dropped. Under 64 spinners one walked loop took
    19.5 s where the sampler said 24 times, so at that weight the count is rough and leans to the run's side.
    Whole runs of one tree that day: 152 s and 137 s quiet (counted as their clock), and 503 s by the clock beside 32
    spinners counted as 162 s, at 32 % of the pace.
    Not there: a first reference taken on a busy machine is too slow until a quieter whole run replaces it, and until
    then runs are judged nearer the clock; the sampler is a recipe line in perl and not Form, on purpose.
  - *Where it stands, 2026-11-30, M4 Max, three other builders' runs on the machine.* The rows
    marked full are 765 s of the processor and those marked deep 1,413 s. With no verdict kept,
    `make check-full` ran 26 targets, the delivery flow still among them, in 165 s and in 192 s by
    the clock (874 and 887 s of the processor), every one ending as expected, at a load of 35 to
    60; that flow alone held its lane for 128 and 189 s, which is why it is left to the deep run.
    It is a full target again: the route programs (`route-replay.ck`, `ground/route-receipt.ck`, `route-live.ck`) begin by
    stepping one libraries file (`translation/route-libs.ck`, `ground/route-ground-libs.ck`), so the start of a run holds
    `route.ck` and its libraries: a Form case 0.47 s where 0.69 s loaded them. Measured alone, wrapped, in the same hour at a
    load of 4 to 20: before the scene and linked readings 219.9 s, 10,158 starts (`./ck` 1,862, `jq` 6,728, `openssl` 1,293,
    `xxd` 275); with them and the stepped libraries 183.5 s, 5,638 starts (`./ck` 1,416, `jq` 3,503, `openssl` 594, `xxd` 125).
    `check-full` with every verdict ended (a line added to the Makefile of a scratch copy, so no key is shared; 26 targets ran,
    none reused), at a load of 4 to 11: 179 s and 180 s of the 213 s by the clock, 434 and 427 s of the processor, the flow
    163 and 164 s (155 s of the processor) and the rest of the run in its shadow; before the stepped libraries, with the flow
    left to the deep run, the same 25 took 50 s. It fits by 33 s, so the flow stays a full target; it is the run's critical path,
    and the cut for any more room is the shell that remains (the grounded repair's cases) and the start of each case.
    `lens/to-nodes.ck` and `lens/to-words.ck` began with `lens.prelude`, which is no step, so each start read and printed the
    baseline again (186 ms); they now begin by stepping `form/baseline.aarch64.ck` (11 ms, the same bytes on the lens's own
    files, the baseline, the route programs and a refused text). The flow's seconds did not move by it (163 s, 153 s of the processor).
    The 25 that remain, with no verdict kept, ran in 102 s by the clock and 556 s of the
    processor at a load near 15, every one ending as expected. With every verdict kept
    but two the run took 31 s. Before the processes were lifted (below) the
    26 took 953 s by the clock for 1,293 s of the processor at a load over 100. The whole
    catalogue as it was, sixteen targets, each timed alone, took 2,205 s of the processor, and
    `make check-deep` over all 30 targets 2,172 s in 264 s by the clock, lifted. Seconds taken under load
    are inflated, the efficiency cores doing part of the work; no run has had the machine alone.
  - *2026-12-01, the same machine, no verdict kept, 25 targets.* Before the stage (`ad306d9`) 89 s by the clock and 462 s of the
    processor; with it, the leaf written in each run by `check-header`, 83 s and 411 s on a quiet machine and 218 s and 792 s at a
    load of 13 to 15 from another builder, every target slower alike, `check-ice` too, which reads none of it; with the stage
    entered from the shared folder, 80 s and 377 s, `check-header` 15 s of the processor.
  - *Where `check-header`'s seconds were, 2026-12-06.* A wrapper that logged each `./ck` of the recipe (scratch, not kept)
    showed three starts that each made the stage's images afresh in an empty folder (`ground/add.ck` under the memory bound,
    then the lens's kept-code block and the last block, `zero.ck` and `zero.run`): 10 to 26 s each by the clock, 17 s of the
    processor alone at a load of 30, together about half of the target; the rest is some 115 small starts of 0.5 to 2.5 s.
    The first folder is now copied once (`.ck-header-stage`, removed by the last block) into the two that began cold, and each
    holds what it held. Interleaved with the plain recipe, three rounds each, fresh image folders, load 9 to 24: 79, 72, 68 s by
    the clock (73, 70, 66 s of the processor) before, 55, 47, 55 (53, 46, 55) after. Not seen: which commit of the seven raised
    the run (the machine had load 8 to 39 during this work, so no single commit's few seconds were told apart; a dearer stage
    compile would show three times in the old recipe, once now), `check-ice` (28 to 33 s: 913 starts of 36 ms, 233 of them
    `lens/to-canonical.ck` at 12 ms, no one start to cut) and `check-image`, not looked at inside.
  - *Where the rise of 2026-12-10 came from.* Counted in instructions retired (`/usr/bin/time -l`), which other work on the
    machine does not move, by a `ck` that logged each start (scratch, not kept), each target begun as a lane begins it, on the
    tree of the quiet runs above (`822fda45`) and on main (`4d6a4264`): `check-header` 2,280 G and 2,528 G, `ground-isolated`
    1,246 G and 1,229 G, the translation flow (begun in the stage, as the estimator chose) 578 G and 852 G, `check-native` (in
    the stage too) 1,350 G and 1,747 G. The processor's seconds the verdicts kept that night rose and fell with the load beside
    them (`check-header` 87 to 189 s), so they told no commit apart. `ground-isolated` did not move; `ground/code-or-walker.ck`
    and `ground/encoding-in-form.ck` are a third of it. `check-native` grew by what was added to it: `ground/threads.ck` (151 G),
    the channel's four members (45 G), `ground/store-bounded.ck` (28 G) and `ground/running-path.ck` (20 G); its heaviest is
    `ground/lean-swap.ck` (436 G), a loop that runs for as long as it is asked. The rise of the other two is one commit,
    `0f1d2670` (a function that answers more than once calls one that hands its answers on): in a folder that holds only the
    stage, `./ck text form/seed.ck form/stage.aarch64.ck` takes 127 G there and 28.5 G at its parent `8c39b7d6`; `check-header`
    2,827 G where 2,208 G and the translation flow 852 G where 582 G, a first start through the stage paying about 100 G more
    (`ground/translation-episode.ck` 134 G where 18.6 G; begun plain it is 9 G on both). The cause, found by running: that commit
    bound `base.deep` to `"deep"`, the mark of a root that keeps its whole chain, where `form/base.aarch64.ck` already bound it to
    3, the depth of inlining. The later binding stood, so the walker compared `"yield"` with 3 and answered no, while the stage's
    code of `base.yield-fn` took the mark for a number and handed back on the text it met. A function that answers more than once by
    a computed call (`lens.judge`, `lens.checked` among the lens's roots; `{k | (call k)}` alone) made the stage's `base.floor` hand
    back, and the walker compiled all 188 of the lens's roots again: 111 M steps where 3 M. The mark is `base.chained` now. In a
    folder that holds only the stage, the seed through it takes 32.8 G where 130.8 G on the same tree, and the lens's first
    start 61 G where 159 G, at 10 M steps walked where 118 M; the roots that commit made code are code still.
    A second binding that does not say it is meant (`spec/core-operations.md`, entry 71) is named by
    `ground/code-hands-answers.ck` over what five loads step, each apart; on `0f1d2670` it names `base.deep`. On main it
    named `emit.needed` in the query's load (the reflect package's count of needed parameters and the compiler's emitter of
    `need`, one entry; the compiler's is `emit.needing` now) and the stand-ins `nums.specialize` and the five of
    `nums/templates.ck` put back over their packages, which now bind only where nothing stands. Stepped the same way, the
    programs the suite and the Makefiles run name nothing more. Read across files that no load holds together,
    `form.metal-batch-decide` was also `form/stand-value.ck`'s reader of its parts (`form.stand-value-known-part` now), and
    `mesh.reply` was the class of a reply in `mesh/routing.ck` and `mesh/witness.ck`'s recipe that frames one
    (`mesh.reply-frame` now).
    `form/interchange.ck` asked `(held wire.records)`, which nothing notes, so a second step of it read `form/read.ck` and
    wrapped `read` again; it asks whether `wire.records` is bound now. In `flow-derivative` and `flow-reconnection`, 116 of
    220 processes bound `read` four times; each binds it twice now (334 bindings of `read` where 566), counted from each
    process's kept region.
    `base.gen` alone as a root hands back on `0f1d2670` the same way (`base.floor` through the stage falls once and the walker
    takes 101 M steps) and does not with the mark renamed there or on main, nor does the stage's whole list of roots.
    The 4 G the seed through that folder still took above the parent is not one commit's: with the mark renamed on each tree and
    the header written again, `8c39b7d6` 28.5 G, `0f1d2670` 29.6, `26ff7ab6` 29.7, `5045db32` 30.7, `6020d422` 30.7, `421f3710`
    30.9, `0f6a35ab` 31.0, `a8f41936` 32.2, `0c6829ba` 32.5, `c0f1ac73` 32.8. On main, the chained path turned off
    (`base.deepens?` answering no, scratch) takes 0.4 G from it: that is the code `0f1d2670` makes, the rest is the writers
    growing. Measured without a written header, a tree pays for every row the seed does not vouch for (206.9 G where 29.6).
    Mended on the way: `check-header`
    asks the walker each of its five prints once (28 starts where 34, 30 G fewer), and the channel's receiver rests 4 ms between
    rounds of its recursion (24 G where 33 G, and no longer more the longer the others take).
  - *Where it stands, 2026-12-11.* Two full runs with a verdict folder of their own (`make check-full VERDICTS=DIR`, the
    pace and the walked rows copied in, so nothing is reused and each lane begins as on a shared folder), on `c59397c3` and
    `e3ede46c`: 178 s and 190 s of the 213, 402 s and 315 s by the clock at 44 % and 60 % of a quiet pace, 939 s and 889 s of
    the processor. Both failed `ground-isolated` (`ground/nums-resolved.ck`, `ground/region-describes-itself.ck`; run alone on `e3ede46c`, `nums-resolved` still; alone on `360035da`, with builder 115's mend, it passes) and
    `check-native` (`store bounded: fault`, then a fault after the channel's three senders), so lane 8 ended early and the
    whole run is some 30 to 60 s short of a passing one. The longest lanes by the clock: `check-header`, `check-image` and
    `flow-dispatch` (254 s); `flow-walker` and the translation flow (228 s). The heaviest program of the run is
    `nums/ask.ck` (180 s of the processor in 17 processes): `check-bare`'s ask of the base and `flow-walker`'s second run
    each walk some 705 M steps in their start, which the ledger made due, to compile the bare-reads query (15 M steps after
    it); in `flow-walker` that compile is what it holds, in `check-bare` it is paid by a run at a new content (alone, after a run had compiled it, the same ask took 18 M steps
    in all).
    The translation flow is 70 to 78 s of the processor in a full run and walks 234 M steps after its starts in 1,115
    processes, begun in the stage; begun with the start's images alone it takes twice the processor (165 s where 82 s at a
    load of 16). The verdicts of 2026-12-10 16:21 to 17:27 kept a second mode, 274 to 337 s of the processor and 3.74 G
    steps where 216 M, begun in the stage too; their files are those of trees before `4e9c8b61` (builder 109), but that tree
    and its parent, begun as a lane in folders made fresh, with `CK_WALKED` and `CK_READS` set as a run sets them, walk
    231 M and take 80 s, so what made that mode was the state of those checkouts' folders and is not there now.
  - *The packages check, alone, in a folder of images begun as a lane's is.* 308 s of the processor
    and 70 s by the clock on a tree that is `origin/main`'s own, 488 s and 76 s on one that is not,
    where the base is asked for its counts beside it. Of the 308, `ck` took 188 (the 109 renders
    97, the writer's BML read back twice 60), rustc 68 (a driver and 22 wrong ones built at
    opt-level 1, 2.9 s each), go 28 (each run building into an empty cache), deno 11. Now the base's
    counts are kept by content (`BASE_COUNTS`), the Go builds into the user's cache, and the Rust
    drivers are built unoptimized with debug assertions off, as optimized code answers (0.5 s
    each, every wrong one still refused): 247 s and 53 s by the clock with the base's counts kept,
    380 s when they are asked. Seen by a scratch `ck` and compilers that log their seconds.
  Each target runs in a process group of its own: one still running after `LIMIT` seconds (600)
  is stopped whole and counts as failed, and so does one that leaves a process behind, which is
  listed and stopped. A run whose targets waited more than twice their processor seconds says
  so: the clock then says nothing of the tree.
  - *A run is a region.* `ground/run.ck` runs for the length of the run in a region of its own
    name (kept in `.ck-run`) and holds the run's state as rows: for each thing that happens to a
    target, its name, what became of it (running, ok, kept, left, FAILED, stopped at its limit),
    its seconds by the clock and of the processor, and the key it was judged under. The lanes
    tell it each row by asking it from outside (`region/ask.ck`), one at a time, and the summary
    is printed from the rows it answers. Anyone asks it the same way while it runs, so a failed
    row is seen when its target ends; when the run is over the region stays until the next run
    and `fb show` gives its last answer, the rows (`AGENTS.md`, Before a commit). Seen: asked
    forty seconds into a run it answered 31 rows, 12 targets ended and 8 running. Not there: a
    region for each process of a target (`CK_FB` names one region, and a target starts many
    processes), the first differing answer and whether a process entered an image in the row,
    and a lane that stops or goes on by the rows.
    Builder 166 (Cursor, 2026-12-08): `form/region-process.ck` owns that gap as Form (`nums.load-search`):
    parts name no-region-per-target-process / first-diff-answer-missing / image-entry-unrowed /
    lane-stop-go-by-rows-missing; `region-process-emit` refuses with `refuse-not-yet`;
    `form.region-process` answers `region-process-gap-held`. Region per target process, first-diff
    and image rows, and lane-acts-on-rows are not written. Known by running:
    `ground/region-process-gap.ck` (17 meaning yeses).
  - *An agent's processes are scheduled below an application's.* A process started from an
    agent's shell has no role, and what `make` starts keeps none: with the cores held, the long
    recursion took 14.0 s by the clock for 3.7 s of the processor, and 3.7 s under
    `taskpolicy -a`, which reaches only the process it starts. The start every run has
    (`form/walk.ck`) now leaves a node to run after it: when `CK_APPLICATION` is set it asks the
    host for the role of an application (`task_policy_set`) and the class of work a user began
    for the walker's thread (`pthread_set_qos_class_self_np`), two host calls from Form; the role
    alone does not move a thread made before it. That run took 3.7 s. Make inherits the caller's priority by default. Set it explicitly for an interactive macOS run. Not lifted: a run with `CK_NO_BOOT`, `seed-run`, and the other tools a
    check starts.
    Builder 169 (Cursor, 2026-12-08): `form/app-role.ck` owns that gap as Form (`nums.load-search`):
    parts name ck-no-boot-role-unlifted / seed-run-role-unlifted / check-tools-role-unlifted /
    prior-thread-role-unmoved; `app-role-emit` refuses with `refuse-not-yet`;
    `form.app-role` answers `app-role-gap-held`. Lift CK_NO_BOOT, seed-run and check-tool
    application roles are not written. Known by running:
    `ground/app-role-gap.ck` (17 meaning yeses).
  Before these steps the run took about fifty minutes.
  Where the fifty minutes were, as one core's seconds measured here:
  `ground/lens-round-trip.ck` 918 and `ground/encoding-in-form.ck`, which ran it again inside
  itself, as long; both ran twice, as a member and in the one process. Of those 918, 830 wrote
  the writer's package five times. The packages check wrote 15 packages in six languages at 189 s
  a language. What changed, and what each change gave up:
  - *The writer keeps its table of answers through a fail.* `write.answers` held the table it fills
    from a template with `hold`, which a fail undoes, so it was filled again after every fail; it
    is kept with `note` now. A language's renders fell from 189 s to 66 s and every render is the
    same bytes. Nothing given up.
  - *The files of the lens are read in parts, once each way.* `ground/lens-round-trip.ck` reads the
    files a start noted, or all 524. `make ground-files` deals the list into eight parts and runs
    each with the bootstrap's reader and with the reader in form, six at a time (190 s of a core,
    45 s by the clock); the parts are compared with the list, and a path whose file does not
    read back is answered. As a row, beside the others, the program reads three files. Given up:
    every file read again as a member of the substrate and again in the one process, which showed
    nothing about the lens that one reading does not.
  - *The writer's BML is read back where it is written.* The packages check already writes
    `nums/write.ck` in every language; `ground/writer-reads-back.ck` reads back the BML that check
    wrote, where the ground row wrote it a second time, and a constant changed in that BML is
    found. The row no longer writes the Python, C#, TypeScript and Java only to count them: the
    packages check holds that each answers text. Given up: the read-back as a member and in the
    one process.
  - *Each render once, a handful at a time.* The Go of five packages is rendered with the others,
    and the checks that wait on nothing (words, kinds) run beside the renders, the Go and the
    Rust beside the TypeScript. Nothing given up.
  - *A member walks with the compiled leaves.* A member starts as every run does, with the files
    that compile the walker's return and restore, entered from the image of that start, and joins
    after. The bootstrap had refused a joiner that gave out a handle, as that compiling does; it
    now opens the door when everything the start made up to its last handle lies in the first
    lane as the maker's start made it (`spec/framebuffer.md`, Adopt). The long recursion as a
    member took 9.6 s of processor on the seed's leaves and 3.1 s so. All 77 rows run as members
    again, `ground/compiles-its-own.ck` and `ground/bmf-agrees.ck` with them. Nothing given up.
  - *The one process is three.* The rows are dealt into three parts by their place, each part in
    one process entered from the image of its start. Given up: a row ending as expected after
    every row before it; it ends as expected after the rows of its own part.
  - *The writer keeps what its lookups found.* `write.kinded` walked every symbol for each part of
    each node it wrote, in the languages that cast, and `write.row-of`, `write.symbols-row`,
    `write.declaration-of` and the three method lookups walked their list on every call. Each walk
    now runs once for its list and key, and its answer is kept with `note`. The Java of
    `nums/compile.ck` went from 48 s to 3.5 s, and the 95 renders of the packages check from
    1,140 s of processor to 100 s; the 89 that are not the writer's own are the same bytes, and
    the budgets of the check stand where they were. Nothing given up.
  - *The start's images are made once.* A run with no image of its start compiles the walker's
    leaves first, 2.5 s of processor, and the next run saves the rest (0.9 s). The full run makes
    both once in `.ck-start-images`, kept until the compiler or the seed changes, and the folders
    that `ground-together` (three), `ground-isolated` and `held-back-flows` make for themselves
    begin with them: a start there takes 0.01 s. The region says whether a run entered an image
    (the member record's `entered`: how many of the start's files the image stood for); nothing
    yet counts the cold starts of a whole run from it.
  The lens refuses a nothing: `lens.raise` and `lens.lower` walked one without end, which is how
  a file that is not stored records hung `ground/lens-round-trip.ck`; they fault, the round trip
  answers such a path, and `ground-files` plants one.
  What is open: the BML reader takes 20 s over the writer's BML (166 KB, all of it in `bml.parse`), twice, where it took 29 s before its lexer kept each token it read by pattern and place (`note`): the rest is the BMF rules trying again at a place, which a memo of `bmf.rule-at` would end once it holds with `bmf.active`, the guard that makes a rule's answers depend on the rules active at that place;
    Builder 200 (Cursor, 2026-12-08): `form/bml-memo.ck` owns that gap as Form (`nums.load-search`):
    parts name bml-parse-still-slow / rule-at-retries /
    no-memo-bmf-rule-at / bmf-active-unheld; `form.bml-memo-emit` refuses with
    `refuse-not-yet`; `form.bml-memo` answers `bml-memo-gap-held`. Memo of `bmf.rule-at`
    held with `bmf.active` is not written. Known by running:
    `ground/bml-memo-gap.ck` (17 meaning yeses).
  a member makes a node through the substrate's index, and the three programs that make the most
  take 152 s of the processor as members and 118 s together, each in a process alone (`ground/compiles-its-own.ck` 82 s of it), so the walked compiler, not the index, is most of it; the verdicts are kept for
  a target, not yet for one ground program or one render; a target stopped at its limit leaves
  its scratch folders and shared memory, since its group is ended at once; and what one recipe costs is not kept in the
  region (`region/swap.ck` counts its uses and read 0 for two recipes a render uses,
  `spec/framebuffer.md`).
    Builder 202 (Cursor, 2026-12-08): `form/verdict-grain.ck` owns that gap as Form (`nums.load-search`):
    parts name verdicts-target-only / no-program-verdict /
    no-render-verdict / limit-leaves-scratch; `form.verdict-grain-emit` refuses with
    `refuse-not-yet`; `form.verdict-grain` answers `verdict-grain-gap-held`. Verdicts per
    ground program or render, and clearing scratch on limit, are not written. Known by running:
    `ground/verdict-grain-gap.ck` (17 meaning yeses).
    Builder 206 (Cursor, 2026-12-08): `form/recipe-region.ck` owns that gap as Form (`nums.load-search`):
    parts name recipe-cost-unkept-region / swap-counts-uses-only /
    render-recipes-read-zero / no-price-in-framebuffer; `form.recipe-region-emit` refuses with
    `refuse-not-yet`; `form.recipe-region` answers `recipe-region-gap-held`. Recipe cost kept
    in the region and framebuffer price rows are not written. Known by running:
    `ground/recipe-region-gap.ck` (17 meaning yeses).
    Builder 334 (Cursor, 2026-12-08): `form/full-deep.ck` owns that gap as Form (`nums.load-search`):
    parts name catalogue-rows-in-units-ck / full-vs-deep-lane-split / makefile-reads-unit-rows / held-back-groups-own-targets; `full-deep-emit` refuses with `refuse-not-yet`;
    `form.full-deep` answers `full-deep-gap-held`. Lifting the deep lane into the full run without the measured wall, and rewriting catalogue ownership beyond unit rows, is not written. Known by running:
    `ground/full-deep-gap.ck` (17 meaning yeses).

- **Fail undoes.** A fail, the end of an `all` and of an `outcome` put back cells, bindings and
  the bytes of rooms, and give back the nodes and rooms made since; a note is kept, with what it
  holds, and so are the rooms its cell names, and no other room is kept for an answer that names it:
  `(tuple (take list 8) (take list 8))` is an `all` over a choice and answers two leaves of one
  room, so two rooms that live together are taken in one path (the arguments of a `call`). The
  TypeScript, Go and Rust runtimes go on with each answer of a choice in the state that answer left
  (`ground/independent-evaluate.ck`, list `undoing`, holds it against the walker); the Go and Rust
  loop over answers, `all` and `layer` of generated code are written for it. A call held back with `after` is made when every choice open at the time is
  closed, and never if a fail returns past it.
    Builder 336 (Cursor, 2026-12-08): `form/fail-undoes.ck` owns that gap as Form (`nums.load-search`):
    parts name fail-puts-back-cells-bindings-rooms / give-back-nodes-rooms-since / note-kept-with-what-it-holds / after-call-never-if-fail-past; `fail-undoes-emit` refuses with `refuse-not-yet`;
    `form.fail-undoes` answers `fail-undoes-gap-held`. Lifting fail undo of cells/bindings/rooms into Form beyond the independent-evaluate hold, and `after` calls that survive a fail past them, is not written. Known by running:
    `ground/fail-undoes-gap.ck` (17 meaning yeses).

- **A return and a fail give back the walker's own.** A fail carries no answer, so what the
  failed path last answered is not kept: a room taken and failed over is given back, where it
  stayed when the take was the last thing answered. A return to a frame gives back the frames
  a commit left above it and the values linked since, where only the newest frame was given
  back: a hundred cuts, a hundred host calls and a hundred maps in one recursion end with the
  5 frames and 2 links they began with, where the maps alone had left 432,965 frames. Both
  trails are empty at every step with no choice open. Seen by reading the areas' counts from
  the region; `ground/metal-holds.ck` holds it for the maps. The deepest case of
  `ground/code-on-nodes.ck` needs the stack `make` gives: run from a shell with an 8 MB stack
  it declines, on main as here.
    Builder 338 (Cursor, 2026-12-08): `form/walkers-own.ck` owns that gap as Form (`nums.load-search`):
    parts name fail-keeps-no-last-answer / room-failed-over-given-back / return-gives-frames-above-links / trails-empty-no-choice-open; `walkers-own-emit` refuses with `refuse-not-yet`;
    `form.walkers-own` answers `walkers-own-gap-held`. Lifting return/fail give-back of the walker's frames and links into Form beyond the metal-holds maps hold is not written. Known by running:
    `ground/walkers-own-gap.ck` (17 meaning yeses).

- **A fail gives back what it returns past.** As a backtracking machine gives back its heap,
  every node made since a choice point goes when a fail returns to it, except what no fail
  undoes and what that holds, which moves down in the order it was made, its id with it. The
  sweep of compiled code against frames, of 37,822 cases and 3,742 encodings, ends holding
  57,464 nodes, and runs with the other ground programs in one process. `ground/gives-back.ck` makes more than four
  million nodes in forty thousand outcomes and ends with a note from a failed branch, an all's
  answers, an outcome's answer and a kept node's own id standing. Giving back costs 2 to 4
  percent of the time.
    Builder 340 (Cursor, 2026-12-08): `form/returns-past.ck` owns that gap as Form (`nums.load-search`):
    parts name nodes-since-choice-go-on-fail / no-fail-undoes-holds-move-down / gives-back-ck-ends-standing / give-back-costs-two-to-four; `returns-past-emit` refuses with `refuse-not-yet`;
    `form.returns-past` answers `returns-past-gap-held`. Lifting fail give-back of nodes since a choice point into Form beyond the gives-back ground hold is not written. Known by running:
    `ground/returns-past-gap.ck` (17 meaning yeses).

- **The numeric port is Form.** `ice/port.ck` beside the executable is one recipe, built by
  `form/port.ck` (`make header`) as `form/print.ck` is: the recipe, and beside it the leaves the
  emitter made of `read`, `write`, `calloc`, `free` and `ck_freeze` as door calls, of `node`
  (an id's address to the node, entry 56 in `form/operations.ck`) and the two words of the host
  package that load a word and give the region's address. A call of it answers the reply to the
  request before and reads the next: it reads the count and the ids with `read`, finds each node
  by `node`, builds the call (`quote`d arguments to a recipe or a closed recipe, the entry's own
  node with them when it is bound, the node itself when not), and answers it as a list of that node,
  for C to run alone: a choice open under a request would refuse the host (`irreversible`), so
  `outcome` cannot be what runs it. A request that names an id no node has is answered by a
  refusal and the next is read; one cut short is, and the port leaves with 1. The reply is one
  `write`: the bootstrap's `ck_freeze` (a host row of the door table, 24 lines, the only part of
  the reply left in C) writes the status, the value's id, the size and the closure, each part
  before what holds it, into a buffer the port owns; a closure larger than 64 KiB is written
  again into a buffer of its size. The same 12 requests of `make check-image` answer the same
  12,427 bytes cold and from the image, and six more cases (an id of none, a request cut short,
  a count over two requests, a reply of the whole image of 1,931,700 bytes, a part of the image,
  a request after a refused one) the same bytes and the same exit code as the C port did.
  Measured by `/usr/bin/time -l`, instructions retired (the C port in brackets): a start with no
  request 2,762.6 M (2,760.9 M), 12 and 24 requests of the image flow 3,042.3 M and 3,264.3 M
  (3,030.0 M and 3,240.2 M); from the image, 40.2 M with none and 325.9 M and 548.1 M with 12
  and 24 (38.9 M, 312.5 M, 522.6 M); a request for a leaf 0.39 M each (0.09 M), a request
  of 3,032 bytes of reply 0.41 M each (1.63 M, which wrote each record on its own). So the Form
  port costs more than the C on the image's flows, 0.4% to 0.7% cold and 4.3% to 4.9% warm, by
  640 to 1,100 steps of the walker a request. Not built: the closure's
  listing in Form. Walked (`ice.freeze`'s own marks, `encode` of each part and the bytes packed) it
  costs 7 M a request of 37 parts, against the C's 1 M: a walked recursion step is 8,000
  instructions, a `join` 6,400, so a part costs 100,000; a leaf of the emitter would cost about
  5,000 a part (estimated: eight asks of the bootstrap at 1,600), but it did not compile two
  small leaves that `hold` a mark (one that `held` alone did), and `note` keeps what it marks
  beyond the reply, so the marks would be a table of handles in a room, as the printer's are.
  Not built either: running a request from Form with no choice open (`walk` is not re-entered), so
  C still runs each one.
    Builder 145 (Cursor, 2026-12-08): `form/port-closure.ck` owns that gap as Form (`nums.load-search`):
    parts name closure-listing-missing / hold-mark-leaves-uncompiled / marks-need-handle-room /
    request-no-choice-c-runs; `port-closure-emit` refuses with `refuse-not-yet`; `form.port-closure`
    answers `port-closure-gap-held`. Closure listing in Form and request-without-choice are not
    written. Known by running: `ground/port-closure-gap.ck` (17 meaning yeses).
- **The engine runs by id.** `seed-run` loads a numeric image and accepts recipe and argument
  ids. Its packed image contains zero text leaves. One process constructed a cell and stored
  and read back 42 using its ID. An image packed on Apple silicon compiled a scalar recipe by ID
  and ran a generated NUMS function directly on macOS AArch64 and x86-64 under Rosetta.
  A dynamically linked musl build in an x86-64 Linux guest produced the same 39 binary
  replies as macOS x86-64. Each process linked a generic BML class, constructed a specialized value and read its field
  through a method by ID. A counted sum over signed integers runs through frames and direct
  machine code on both. Signed 8-, 16-, 32- and 64-bit loops agree with frames, including
  narrowing overflow. Calls and floating-point procedure bodies on x86-64 use frames. [Backend interface and coverage](spec/nums.md#execution-and-specialization)
    Builder 342 (Cursor, 2026-12-08): `form/engine-by-id.ck` owns that gap as Form (`nums.load-search`):
    parts name seed-run-accepts-recipe-arg-ids / packed-image-zero-text-leaves / cell-round-trip-by-id / musl-linux-same-39-replies; `engine-by-id-emit` refuses with `refuse-not-yet`;
    `form.engine-by-id` answers `engine-by-id-gap-held`. Lifting seed-run's by-id engine path into Form beyond the packed-image hold is not written. Known by running:
    `ground/engine-by-id-gap.ck` (17 meaning yeses).

- **Metal runs by ID.** The image comparison runs the
  65-lane word map directly, through an attached Form recipe under an open choice, and
  through two dependent stages. All three answers agree with NUMS frames. A fault while
  binding an encoder's buffer releases the encoder and permits the next map. Both runtime
  executables link only libSystem.
  On each runnable macOS ABI, `make check-image` runs the same packed image through
  the port, compares its reply bytes with the checked seed-run stream, and verifies
  that a fault or a failed dispatch leaves the retained Metal objects at their initial count.

- **Compiled Metal libraries run through a numeric batch.** Views carry byte offsets.
  Stages choose thread or threadgroup grids, constants, dynamic threadgroup memory and
  concurrent buffer barriers. The old kernel's float and quantized fills and Llama argmax
  reductions ran in one batch on both process architectures. The complete readbacks matched
  CPU references. Thirteen Q8 matrix products and a recurrent delta update also matched
  their CPU results on both ABIs. Page-aligned file mappings supply model weights directly
  to Metal. A 28-layer Llama pass matched the old decoder, and a four-row Qwen projection
  matched the sampled GGUF weights. Image construction resolves Q8_0, Q4_K and Q6_K
  projections from the stored matrix layout. The two-row Q8_0 kernel read a complete
  Qwen projection directly from its file region on both Mac process architectures.
  A resident Llama model can present compact activation panels to the GPU. Q4_K
  and Q6_K projections share packed weights across streams within a dispatch.
  Numeric function constants select Metal pipelines. A resident eight-stream Llama
  image ran llama.cpp’s packed matrix kernels and weighted RMS normalization by ID.
  Packed matrix panels select the upstream tile and can add a residual in the
  same store. On this model all 197 matrix dispatches matched llama.cpp down
  to the GPU instruction bytes. A four-history replay preserved every logit on both
  process architectures. The upstream weighted RMS kernel also matched all 96
  reference values on a 2 × 3 × 4 grid.
  One resident plan now handles changing stream positions and token feedback by ID.
  Its 56 indexed Float16 KV writes and 28 flash-attention/reduction pairs per turn
  match the upstream Metal trace. Eight streams generated eight successive tokens
  each for shared and distinct starts, with all 128 IDs agreeing with llama.cpp.
  [Decode by operation](spec/nums.md#llama-decode-by-operation)
  The resident worker reads the eight token IDs in one copy and returns eight ordered
  results by ID. A second turn can reuse the layout and deliver fresh values. Only
  the selected result ranges cross the port.
  The worker reads immutable payloads through framebuffer offsets and shares a
  native call cell across signatures that use the same address. On the M4 Max,
  ten warm input writes took 0.243 ms versus 0.311 ms through the previous host
  path. Across 48 matched turns, time to the first Metal command buffer fell from
  0.778 to 0.694 ms. llama.cpp measured 0.058 ms. All 468 Seed dispatches kept
  their launch shapes and order, and all 8,208,384 logits matched the previous worker.
  On the M4 Max, one read-only mapping serves all 255 file tensors of Llama 3.2 3B
  Q4_K_M. With the file cache warm, median mount time fell from 508 to 252 ms. Two
  workers decoded independently from the same VM object with zero dirty weight pages.
  Retiring one released its mapping while the other kept serving. All 8,208,384
  logits in the eight-stream comparison were byte-identical to the private-mapping run.
  [Metal batches and resident turns](spec/nums.md#named-metal-batches)
  One resident worker also serves independent local client processes. A new request
  can receive its first token while an earlier request is still generating, and a
  paused client can resume its own context. Eight clients on nine requests matched
  all 106 predictions from llama.cpp at the same batch width on arm64 and Rosetta.
  On an M4 Max, eight local clients decoding eight positions on Llama 3.2 3B Q4_K_M
  reached 647 tokens/s when the worker submitted the first 48 of 468 dispatches early.
  The single-buffer service reached 615 and llama.cpp reached 740 on the same weights
  and inputs. All three returned the same 64 tokens in each of 15 measured warm runs.
  In 40 traced turns the GPU ran the prefix while the CPU encoded the suffix, with a
  median overlap of 0.79 ms.
  [Independent local decode streams](spec/nums.md#independent-local-decode-streams)
  On Apple Silicon, a generation request can run a model-selected Form recipe by
  ID. Two local clients elicited different operators from the same mounted Llama
  model. Each recipe assembled a Metal frame, returned its result by content ID
  and fed a token into its own next prediction. Both predictions matched llama.cpp.
  Ready tools that name the same panel planner share a Metal submission. Eight
  add/argmax calls and their next decode used two command buffers. Their eight
  replies were byte-identical to the nine-buffer scalar run.
  [Recipe tokens and live variants](spec/nums.md#recipe-tokens-and-live-variants)
    Builder 346 (Cursor, 2026-12-08): `form/metal-batch.ck` owns that gap as Form (`nums.load-search`):
    parts name views-byte-offsets-stage-grids / batch-fills-argmax-match-cpu / page-mapped-weights-q-projections / resident-plan-streams-by-id; `metal-batch-emit` refuses with `refuse-not-yet`;
    `form.metal-batch` answers `metal-batch-gap-held`. Lifting compiled Metal batch libraries into Form beyond the numeric-batch hold is not written. Known by running:
    `ground/metal-batch-gap.ck` (17 meaning yeses).

- **One operation with a processor implementation and a Metal one.** `matvec.rows`
  (`host/matvec.ck`) gives the rows of a Float16 matrix, read from a file at an offset, times a Float32
  vector, each row summed over its columns in order with no fused multiply-add. It is bound twice: the
  bottom implementation reads a mapped file with the CPU leaf for the current ABI. AArch64 uses
  `form/matvec.aarch64.ck` and processes eight rows at once. System V x86-64 uses the SSE2
  leaf in `form/matvec.x86-64.ck`; the one
  above it is a lazy binding that, when the row `matvec.use` holds `matvec.gpu` and the device is there, runs a
  Metal kernel (`nums/matvec-source.ck`, a text of Metal, since the word profile lowers expressions and no loop) by
  `metal.submit` over the same file as a `metal.weight`, and otherwise calls `base`. Neither changes when the
  row does. `ground/matvec-pair.ck` (run in `check-image`) builds a file of matrices at odd offsets, rows 0, 1,
  7, 8, 9, 15, 16, 17, 31, 32, 33 (one less than, at and one more than the leaf's eight and the
  Metal group's 32) and 2,053, columns 0, 1, 2, 5, 8, 9, 17 and 150, with zeros of both signs, Float16
  subnormals, the largest Float16, and Float32 values from the smallest subnormal to near the largest,
  and holds the answers of both implementations against a plain reference written in Form
  (`float.apply` over `nums.convert`, one rounding at each product and each sum): no element
  differs in bytes on either. The reference's rows hold Float32 subnormal products (the answer counts them), so the comparison
  covers subnormals; the GPU does not flush them, with fast math on as with it off (measured by compiling the
  same kernel both ways, outside the check). A kernel built with fast math and contraction on, and the leaf with
  its `fmul` and `fadd` made one `fmadd`, each differ from the reference at some of the cases, and the check
  requires that. The kernel is built by the check with `-fno-fast-math -ffp-contract=off`.
  The x86-64 CPU path widens Float16 with SSE2 and rounds each multiply and add separately.
  When a sum becomes NaN, it preserves the reference sign and payload. On macOS, the two CPU
  paths and Metal run the same reference matrix and participate in the same resource account.
  The account returns an unfulfilled request before dispatch and releases a lane if the output
  allocation cannot be admitted. `make check-image` exercises these cases and retries after release.

- **The full 27B decoder runs by ID on Metal.**
  Seed carried state across two positions in all 48 recurrent layers at one and eight
  streams. Attention and state matched byte for byte. At eight streams all 497 packed
  matrix products also matched at both positions on the captured layer inputs.
  The full Form block also ran from hidden state through the feed-forward residual
  with the first two layers’ weights. Their residuals and both carried states matched
  the fused decoder at both eight-stream positions. Across the full 64 blocks,
  the GPU also reproduced every greedy token at eleven widths from 8 to 256 streams.
  Peak warm medians in the width sweep were 103.4 aggregate tok/s for Seed at 16
  streams and 106.1 for llama.cpp at 64 on the 40-core M4 Max. In a later sweep
  with the engine order reversed, both peaked at 64 streams, at 80.3 and 68.8 tok/s.
  With 4,096 prefix tokens per stream, the context-aware Flash Attention profile
  reproduced all 8,192 greedy IDs over 128 measured positions at 64 streams.
  The product scheduler also reproduced those IDs while allowing 240 of 449
  wide matrix dispatches to start without a preceding buffer barrier. On one
  resident model, ordered and scheduled decode delivered 27.01 and 26.28
  aggregate tok/s. A second mount ran scheduled then ordered at 37.99 and
  34.79. A fresh llama.cpp run delivered 31.03. In the framebuffer phase trace,
  GPU execution accounted for most of the turn. Wide matrix products took
  the longest in each isolated replay. The resident station now resolves its replay
  cache at mount. On the same queue this saved a median 67 µs before the
  completion wait across 449 individually submitted products. On the 27B decoder,
  reusing recorded actions reduced median batch preparation from 6.69 s to
  5.29 s. Every encoder call and argument matched in both schedules.
  On the M4 Max an eight-row Q4_K projection matched all 48 stock ggml
  outputs byte for byte and ran faster on all 48 live inputs. Across 64 streams
  at 4K context, the two-row and eight-row Form layouts each reproduced all
  8,704 reference tokens. Paired throughput was 72.25 and 73.34 tok/s
  respectively. A consecutive run under build load measured 39.09 and 33.14.
  The eight-row profile is opt-in. A separate llama.cpp run delivered 83.76 tok/s.
  For 64 streams with an identical 4K prefix, the shared-prefix Form layout
  reduced the model's required Metal allocations from 45.45 GB to 28.54 GB.
  All 8,704 token IDs matched llama.cpp, and both layouts produced identical
  hidden states and KV readbacks at two positions.
  [Recurrent and packed projection replay](spec/nums.md#qwen-recurrent-decode)
    Builder 350 (Cursor, 2026-12-08): `form/decoder-27b.ck` owns that gap as Form (`nums.load-search`):
    parts name seed-state-across-streams-match / form-block-greedy-widths-match / flash-attn-scheduler-replay-cache / shared-prefix-cuts-metal-alloc; `decoder-27b-emit` refuses with `refuse-not-yet`;
    `form.decoder-27b` answers `decoder-27b-gap-held`. Lifting the full 27B Metal decode-by-id path into Form beyond the resident-station hold is not written. Known by running:
    `ground/decoder-27b-gap.ck` (17 meaning yeses).

- **One word recipe serves signed and unsigned subtraction.** On this host the Form compiler
  attached 252 bytes of code to the resident word instance. The framebuffer showed 18 walker
  steps for the direct call and 5 after compilation, with the same result id at overflow.
  The image also ran that instance through a numeric token and through signed and unsigned
  eight-bit callers. Token input came from the example vocabulary.
    Builder 352 (Cursor, 2026-12-08): `form/word-sub.ck` owns that gap as Form (`nums.load-search`):
    parts name form-compiler-attached-252-bytes / fb-18-walker-steps-vs-5-compiled / same-result-id-at-overflow / signed-unsigned-eight-bit-callers; `word-sub-emit` refuses with `refuse-not-yet`;
    `form.word-sub` answers `word-sub-gap-held`. Lifting the one-word signed/unsigned subtraction recipe into Form beyond the resident-word hold is not written. Known by running:
    `ground/word-sub-gap.ck` (17 meaning yeses).

- **Generic blueprints and recipes run by ID.** [The generic runtime](nums/generics.ck)
  installs a template declaration and its type arguments as a numeric application. A class
  constructor produces a value with that application as its blueprint. A recipe application
  can be called directly by ID. The same mechanism handles a typed cell, nested templates,
  mutually referring declarations and a procedural loop. [The type ground](ground/nums-types.ck)
  compares the constructed values, call results, restored cell and template faults.    Builder 354 (Cursor, 2026-12-08): `form/generics-by-id.ck` owns that gap as Form (`nums.load-search`):
    parts name template-decl-type-args-numeric-app / class-ctor-blueprint-application / recipe-application-called-by-id / typed-cell-nested-mutual-loop; `generics-by-id-emit` refuses with `refuse-not-yet`;
    `form.generics-by-id` answers `generics-by-id-gap-held`. Lifting generic blueprints and recipes run by ID into Form beyond the resident-word hold is not written. Known by running:
    `ground/generics-by-id-gap.ck` (17 meaning yeses).


- **Unsigned ordering runs by id.** The four unsigned order relations in the generic runtime
  share one NUMS word comparison. On this host its result agreed with unsigned order on
  1,296 operand pairs before and after compilation. The image run also compared two unsigned
  64-bit values and placed 2⁶³ above 2⁶³ − 1.    Builder 356 (Cursor, 2026-12-08): `form/unsigned-order.ck` owns that gap as Form (`nums.load-search`):
    parts name four-unsigned-order-share-nums-cmp / unsigned-order-1296-pairs-agree / compile-before-after-order-match / u64-two63-above-two63-minus-one; `unsigned-order-emit` refuses with `refuse-not-yet`;
    `form.unsigned-order` answers `unsigned-order-gap-held`. Lifting unsigned ordering run by id into Form beyond the resident-word hold is not written. Known by running:
    `ground/unsigned-order-gap.ck` (17 meaning yeses).

- **A cell can hold its bytes alone.** `take` makes a room in the region under a blueprint, and
  `load` and `store` read and change 1, 2, 4 or 8 of its bytes in place; the room's head names
  its blueprint and its last writer. Constructed object views share one room. Its fixed-width
  fields survive a failed write with their previous bits (`ground/rooms.ck`, `ground/nums-cells.ck`).    Builder 358 (Cursor, 2026-12-08): `form/cell-bytes.ck` owns that gap as Form (`nums.load-search`):
    parts name take-room-under-blueprint / load-store-width-1-2-4-8 / room-head-names-blueprint-writer / fixed-width-survives-failed-write; `cell-bytes-emit` refuses with `refuse-not-yet`;
    `form.cell-bytes` answers `cell-bytes-gap-held`. Lifting a cell that holds its bytes alone into Form beyond the resident-word hold is not written. Known by running:
    `ground/cell-bytes-gap.ck` (17 meaning yeses).

- **Floats are one recipe.** Sum, difference, product, quotient and comparison of every float
  layout are computed exactly from sign, significand and power, and rounded to nearest even by
  the layout's own encoder. A sweep run in the session over zeros, subnormals, the largest
  numbers, infinities and NaNs matched this M4's hardware bit for bit, NaN payloads included,
  in 10,800 binary16, 32 and 64 cases and 6,264 comparisons. bfloat16, E5M2 and both E4M3
  kinds matched the hardware's binary32 result rounded back.    Builder 360 (Cursor, 2026-12-08): `form/floats-one.ck` owns that gap as Form (`nums.load-search`):
    parts name float-ops-from-sign-sig-power / round-nearest-even-by-encoder / sweep-match-hardware-bit-for-bit / bfloat-e5m2-e4m3-round-back; `floats-one-emit` refuses with `refuse-not-yet`;
    `form.floats-one` answers `floats-one-gap-held`. Lifting floats-as-one-recipe into Form beyond the resident-word hold is not written. Known by running:
    `ground/floats-one-gap.ck` (17 meaning yeses).

- **A declared function becomes machine code as it runs.** At a function's first call the
  runtime asks the compiler, which writes AArch64 for the whole function. What it knows is
  rows: the instructions and their fields, the target's registers, each family's templates,
  the relations a family admits, the cast rules. Parameters and locals stay unboxed in
  registers, integers at their width, floats in their own registers. Where the runtime would
  answer nothing, the code declines and the call runs on frames; a construct the compiler does
  not take, or a fault while compiling, leaves the function on frames with a note of it. fib
  to 30 took 3.6 ms with its compiling, and Newton's root of 2 and a harmonic sum in binary32
  gave the frames' own bits (`ground/nums-compiled.ck`).    Builder 362 (Cursor, 2026-12-08): `form/fn-machine.ck` owns that gap as Form (`nums.load-search`):
    parts name first-call-asks-compiler-aarch64 / knowledge-as-rows-templates-casts / params-locals-unboxed-registers / decline-or-fault-leaves-frames; `fn-machine-emit` refuses with `refuse-not-yet`;
    `form.fn-machine` answers `fn-machine-gap-held`. Lifting declared-function-to-machine-code-on-call into Form beyond the resident-word hold is not written. Known by running:
    `ground/fn-machine-gap.ck` (17 meaning yeses).

- **A function and what it calls are one leaf.** A declaration compiles together with every
  declaration it calls, and a call is a branch between them; two declarations that call each
  other through declared entries stay in machine code, and a new declaration of an entry makes
  the leaves compiled before it compile again at their next call. The area under x² by a
  million rectangles, a call of a second declaration each, took about 1 ms on this M4 beyond
  loading and compiling; a thousand took 159 ms on frames, with the same answer.    Builder 364 (Cursor, 2026-12-08): `form/one-leaf.ck` owns that gap as Form (`nums.load-search`):
    parts name decl-compiles-with-callees / call-is-branch-between-decls / mutual-entries-stay-machine-code / redecl-forces-recompile-next-call; `one-leaf-emit` refuses with `refuse-not-yet`;
    `form.one-leaf` answers `one-leaf-gap-held`. Lifting function-and-callees-as-one-leaf into Form beyond the resident-word hold is not written. Known by running:
    `ground/one-leaf-gap.ck` (17 meaning yeses).

- **Compiled code answers as frames do.** `ground/nums-compiled-agrees.ck` runs 37,822 cases
  as machine code and on frames all the way down: every class, int and Bool among them, as
  result and as parameter over six shapes; each kind of value passed to each class; literal
  operands of every size, NaN, the infinities and −0; every operator on eight layouts through
  a call; every cast between nine layouts by all five rules; and thirteen edges at the
  boundaries of a call. None differ. 30,269 compiled; the machine code answered 27,108 itself
  and declined the rest, where the hardware's answer would not be the runtime's. What a slot
  holds for a value is one recipe on both sides.    Builder 366 (Cursor, 2026-12-08): `form/frames-agree.ck` owns that gap as Form (`nums.load-search`):
    parts name compiled-agrees-frames-37822 / ops-casts-edges-none-differ / machine-answers-or-declines / slot-value-one-recipe-both-sides; `frames-agree-emit` refuses with `refuse-not-yet`;
    `form.frames-agree` answers `frames-agree-gap-held`. Lifting compiled-code-answers-as-frames into Form beyond the resident-word hold is not written. Known by running:
    `ground/frames-agree-gap.ck` (17 meaning yeses).

- **The encoder is components, held to the one it replaced.** `nums/arm.ck` is a package of
  fields, formats, encodings, conditions and target facts, with the shared fields and formats
  named. The same sweep keeps the rows and recipe it replaced as its reference and runs every
  instruction row with each field at its edges, one past them, every condition and four
  operands that are no field's number: 3,742 encodings, 2,436 the same word, 1,145 refused by
  both and 161 faulting in both on an operand beyond 64 bits, none differing; inversions,
  pieces, bytes and the target's facts agree too. Twelve faults planted in the package, from a
  base word to a byte order, each made cases differ. A word is kept under its encoding and its
  instruction: the sweep asks for 44,877 encodings of 343 instructions. The sweep as it stood
  before the change takes 919.8 million walker steps on the rows and recipe, 900.2 million on
  the package and 976.4 million on the package keeping no words; under `/usr/bin/time -l`, five
  interleaved runs of each took 8.13, 8.00 and 8.42 s of CPU.    Builder 368 (Cursor, 2026-12-08): `form/encoder-cmp.ck` owns that gap as Form (`nums.load-search`):
    parts name arm-package-fields-formats-encodings / sweep-edges-conditions-operands / encodings-same-refuse-fault-agree / kept-under-encoding-and-instruction; `encoder-cmp-emit` refuses with `refuse-not-yet`;
    `form.encoder-cmp` answers `encoder-cmp-gap-held`. Lifting the encoder-as-components hold into Form beyond the resident-word hold is not written. Known by running:
    `ground/encoder-cmp-gap.ck` (17 meaning yeses).

- **The compiler is components, held to the one it replaced.** `nums/compile.ck` is a package of
  a compilation's records, a lowering for each kind of node, families of values, an operation
  for each operator, crossings between families and the forms a callee takes, over rows that
  keep themselves where it reads them. The compiler it replaced ran in a second process over
  every function the agreement sweep meets: of 1,465, both compiled the same 924 to the same
  code byte for byte and both declined the other 541; so they did for a quoted callee, two
  declared entries that call each other and a construct no rule takes, with the same note.
  Four rounds of compiling those functions take 284.3 million walker steps where they took
  314.6 million, since each template is specialized to the target when it is kept, an
  instruction with no role left is kept as its word, and the search runtime checks a record's
  fields in the recipe that builds it, not in a second one. The sweep takes 934.0 million steps
  where it took 940.6 million; under `/usr/bin/time -l`, five interleaved runs of each took 8.29
  and 8.34 s of CPU on average.    Builder 370 (Cursor, 2026-12-08): `form/compiler-cmp.ck` owns that gap as Form (`nums.load-search`):
    parts name compile-package-records-lowerings / agreement-sweep-same-code-or-decline / quoted-mutual-unknown-same-note / specialized-templates-fewer-steps; `compiler-cmp-emit` refuses with `refuse-not-yet`;
    `form.compiler-cmp` answers `compiler-cmp-gap-held`. Lifting the compiler-as-components hold into Form beyond the resident-word hold is not written. Known by running:
    `ground/compiler-cmp-gap.ck` (17 meaning yeses).

- **A language can produce the graph.** Go and BML byte literals round-trip through frozen
  nodes, preserving composite blueprints and shared children (`ground/nums-portable.ck`).    Builder 372 (Cursor, 2026-12-08): `form/lang-graph.ck` owns that gap as Form (`nums.load-search`):
    parts name go-bml-byte-literals-round-trip / frozen-nodes-preserve-composites / shared-children-kept / nums-portable-ground-holds; `lang-graph-emit` refuses with `refuse-not-yet`;
    `form.lang-graph` answers `lang-graph-gap-held`. Lifting language-produces-graph beyond the resident-word hold into Form is not written. Known by running:
    `ground/lang-graph-gap.ck` (17 meaning yeses).

- **BML runs on a BMF character cursor.** In `ground/nums-lenses.ck` an alternative retries
  across an emoji and newline. Crossing a cut reports position 2, immediate stop reports 1,
  and a parameterized BMF list reads two words. The thesis expression `10 - 3 - 2` gives 9.
  A `form.bml` method with the same subtraction gives 5. The same ground program takes the
  base branch of two mutually recursive rules and returns both captures from a bounded
  repetition of an empty rule. It also varies one range matcher for a trial and observes the
  original matcher on return. Reading, printing and rereading
  produced identical syntax trees for 124 Angelic BML sources and all 28 previous-kernel
  `bml-*.bml` fixtures. One additional Angelic file with a BML extension contains Java.
  In `make check-full`, both BMF evaluators match an independent enumeration of spellings and
  capture trees at every scalar boundary of the sample inputs. Reversing the order of
  alternatives in an isolated matcher made the sweep report the two answers in reverse order.
  In `ground/bml-captures.ck`, a BML expression grammar captures the operators in
  `12*3/4` under one numeric label and the digits of each term under an anonymous label.
  Renaming the tags produces identical linked rules.    Builder 374 (Cursor, 2026-12-08): `form/bml-cursor.ck` owns that gap as Form (`nums.load-search`):
    parts name alt-retries-emoji-newline / cut-pos-2-stop-pos-1 / thesis-vs-form-bml-subtract / angelic-bml-trees-round-trip; `bml-cursor-emit` refuses with `refuse-not-yet`;
    `form.bml-cursor` answers `bml-cursor-gap-held`. Lifting BML-on-BMF-cursor beyond the resident-word hold into Form is not written. Known by running:
    `ground/bml-cursor-gap.ck` (17 meaning yeses).

- **A package reads in five languages.** `nums/write.ck` is written as components and writes
  itself, from the same nodes, as Python, C#, TypeScript, Java and BML: generators, LINQ and
  `function*` for searches in the first three, `Stream` with `flatMap` in Java, Form's own
  `choice` and `fail` in BML. The packages check writes all five, and `ground/writer-reads-back.ck` reads the BML it wrote back
  into a syntax tree; a constant changed in that BML is found. Seed recovers the writer's constant signatures from that section,
  rebuilds its integer and text recipes, and runs them by numeric entry. The collection
  initializers and the writer's free calls still need executable readback. For the
  cross-object search example, Seed reads
  back the emitted BML interface, implementing class and free function, invokes the concrete
  receiver, and matches six native value and callback traces. The other four emitted languages
  ran the same cases. The encoder and compiler also project in all five
  languages. Reading those larger packages as syntax trees and executing a supported method are
  separate checks. For a linked projection, the writer follows referenced declarations to
  determine whether each call can yield several answers. [Component views](spec/nums.md)    Builder 376 (Cursor, 2026-12-08): `form/five-langs.ck` owns that gap as Form (`nums.load-search`):
    parts name write-projects-five-languages / writer-reads-back-bml / seed-runs-rebuilt-recipes / collection-init-free-calls-unread; `five-langs-emit` refuses with `refuse-not-yet`;
    `form.five-langs` answers `five-langs-gap-held`. Lifting five-language package projection beyond the resident-word hold into Form is not written. Known by running:
    `ground/five-langs-gap.ck` (17 meaning yeses).

- **Twelve packages read in five languages; the Java is compiled, with errors of its own.** `nums/write.ck`,
  `arm`, `compile`, `part`, `resolve`, `classes`, `bmf/items`, `bml-methods`, `bml-link`, `view-patterns`,
  `bml-alphabet` and `lens/identifier-model` are each written in Python, C#, TypeScript, Java and BML
  without a fault (`ground/checks/packages.mk`, in `make check-held-back`). Each Java file is in its own
  package and class and public; every record, interface, function and method has a sentence that says what
  it answers or builds, kept beside the node as a row of `nums/names.ck` and printed as a comment by the
  Java, Python, C# and TypeScript rows (BML's functional style prints how often a recipe answers instead);
  every parameter and local has a name there, and the writer refuses one it is given no name for (`e.unnamed`, with the
  owner, the method and the place) where it once wrote `p0` or `v1`; an interface's method has its own row. Every declaration of the stored node files has a doc row (`make ask Q='saved("undocumented") | count'` answers 0), and the writer refuses a declaration it is given none for (`e.undocumented`, with its name). A package that links another imports its class. Each C#
  file names its own namespace and class from the same row (`Form.Write.Writer`, in C# casing; no two the
  same) and links a sibling by `using static`; an entry is compared with `Same(a, b)`, not a pattern (C# takes a constant there);
  a row of a language that the package facts fill (`write.package-name`, `write.siblings`) prints as nothing where no
  fact is given, as `write.text` called without `write-text` does; each TypeScript module exports. Parsed by `dotnet build`, eleven
  of the C# files have no syntax error; `compile`'s list expressions with no clause print `( select …)`.
  Where a JDK
  is found the check compiles the packages against `form.Entry`, `Blueprinted`, `Fault`, `Recipe`, `Node` and
  `Runtime` as `nums/runtime-text.ck` writes them from the nodes (the operations of `form/operations.ck`,
  the part names of the lexicon), and the errors left, which are the Java's own, are counted at each run
  and may not be more than the run before counted (`no_more`, `ground/checks/packages.mk`). The Arm encoder compiles as a complete Java class.
  Its three tables share the row interface and its instruction words carry their integer element type.
  The Java writer uses the type of a receiving local when a list element or a call result
  has an open type. The BMF traversal exposes both node children and typed Java lists from
  the same recipe body. The projection comparison runs the Java views of `view.rows`,
  `bmf.each` and `jit.joined` together and compares their callback traces with Form.
  Java reads a node's positional children as values. The projection comparison compiles the BMF
  capture and cursor accessors. In a separate run, the compiled accessors read a list and an
  integer from the same match pair. Java and a standalone Seed image agreed on five operand streams.
  The template substitution package also compiles. Its Java methods ran against a cold Seed port
  for seventeen applications. All nine answers and eight faults matched direct
  NUMS calls by content ID. The Java runtime follows a held recipe’s answer stream and keeps each
  value that satisfies Form’s `need`, including the integer zero. The Java instruction emitter
  and Arm encoder were compared with a cold Seed image on all 60 opcode rows. In the local
  replay, each of 784 inputs ran twice. Java and Seed agreed on 400 words and 384 faults.
  The Java-emitted program that loads 37, adds 5 and returns ran by ID on an AArch64 Mac
  and answered 42 on JDK 17, 21 and 27. Across fourteen packages javac reports 69 errors on each
  of those JDKs, including seven in the compiler.
  The package check takes the JDK `JAVA_HOME` names, else the one `/usr/libexec/java_home` names, else
  Homebrew's openjdk; where none stands it says `NOT JUDGED` for the Java, as an outcome of its own. Ordered choice is written `when(condition, () -> answers)` and
  `chain(...)` takes streams of any answer, so no answer is cast to `Object`; the answer type of an arm is left to javac, so an error upstream can leave a
  neighbouring arm `Object` and show one more. A part's kind is a row beside the nodes, `(write.row (write.part-kind OWNER INDEX) KIND)` in `nums/names.ck`;
  `write.kinded` reads it, so where the nodes call the base of a subscript any it is cast to a node, in the languages that
  cast (one row so far, which took the Java from 225 errors to 174 and added about 90 `(Node)` casts, each a place where
  a part's kind is not yet written). What stays open: a parameter or member that the nodes
  call any is `Object`. An untyped element read directly from `List<?>` also needs a receiver type
  before the Java can call one of its methods. A parameter that the body indexes and never tests as yes or no is
  `Node`, found by a one-off pass and not by the lens; `compile` is not retyped, since its parameter types
  change what its emitter writes; the stub's `Node` answers `Node` for every part but `place` and `arity`
  (numbers), since the lexicon holds no kind per part; a few lines run past 120 columns; the Python
  imports a runtime name that only a sentence mentions; the writer and the compiler are one class each;
  there is no precondition or typed exception at a public entry. No word of `lens/words.ck` is written twice
  (`saved("words-twice")`), and a package with no row in `nums/packages.ck` faults in a language that
  names its package (the Java).
    Builder 204 (Cursor, 2026-12-08): `form/any-object.ck` owns that gap as Form (`nums.load-search`):
    parts name any-param-is-object / list-star-needs-receiver /
    index-param-not-lens / lexicon-no-part-kind; `form.any-object-emit` refuses with
    `refuse-not-yet`; `form.any-object` answers `any-object-gap-held`. Kind any as Node,
    lens index-param typing and lexicon part kinds are not written. Known by running:
    `ground/any-object-gap.ck` (17 meaning yeses).    Builder 378 (Cursor, 2026-12-08): `form/twelve-pkgs.ck` owns that gap as Form (`nums.load-search`):
    parts name twelve-pkgs-write-five-langs / java-errors-no-more-than-prior / named-params-refuse-unnamed / docs-refuse-undocumented; `twelve-pkgs-emit` refuses with `refuse-not-yet`;
    `form.twelve-pkgs` answers `twelve-pkgs-gap-held`. Lifting twelve-package five-language projection beyond the resident-word hold into Form is not written. Known by running:
    `ground/twelve-pkgs-gap.ck` (17 meaning yeses).

- **The nodes say a kind where they prove one, and a check holds it.** `nums/kind-infer.ck` (Form) proves, from literals,
  operations, what a function returns, what a local is bound to and a use that faults, the kind of results, locals and
  parameters, and `nums/kinds.ck` stores each kind that is tighter than the declared one as a row beside the node
  (212 rows; 46 when the scope was twelve packages). `nums/write-text.ck` applies the rows before the writer sees a
  package, so every language writes them. A declared kind is a claim, not a premise: a first version that built on
  declared parameter kinds was falsified by a run. `nums/kind-check.ck` re-infers and compares;
  `ground/checks/packages.mk` plants faults in a copy with a scope of four, each refused ([`spec/kinds.md`](spec/kinds.md)).    Builder 380 (Cursor, 2026-12-08): `form/kind-prove.ck` owns that gap as Form (`nums.load-search`):
    parts name kind-infer-from-literals-ops / kinds-stored-tighter-rows / write-text-applies-before-writer / kind-check-plants-refused; `kind-prove-emit` refuses with `refuse-not-yet`;
    `form.kind-prove` answers `kind-prove-gap-held`. Lifting kind-prove-and-check beyond the resident-word hold into Form is not written. Known by running:
    `ground/kind-prove-gap.ck` (17 meaning yeses).

- **A blueprint says what it is made of, and every composite of the packages is held to it.** `nums/blueprints.ck`
  declares the meta blueprint, `b.object`, as an instance of itself: a blueprint is named by its `r.type` and lists its
  parts in order as `b.member`, each with its kind (a leaf kind, a declared shape, `(list K)`, `(b.variadic K)` for an
  open arity, `(b.optional K)` for a part that may be absent, a union). Its instances are the shapes the packages are
  written in (`r.type`, `r.function`, `r.block`, `r.call`, `r.make`, `r.member`, `r.literal`, `r.parameter`, `r.local`
  and the other `r.*` forms, `b.member`, `b.method`, `b.interface`, `b.union`, `b.template`, `b.hole`, `b.instance`,
  `b.function`, `b.nominal`, the package itself) and every object a package declares. `nums/blueprint-check.ck` holds
  each composite of the 81 files of the scope against its blueprint: 28,035 composites of a declared blueprint, none
  differing, known by running it; eight planted faults are refused, three of them changes of the blueprints
  themselves. It reads stored nodes and the `r.make`s the solver sees; a composite a program builds with a computed
  blueprint is not checked where it is made.    Builder 382 (Cursor, 2026-12-08): `form/blueprints.ck` owns that gap as Form (`nums.load-search`):
    parts name meta-blueprint-b-object-self / members-with-kinds-lists / blueprint-check-28035-none-differ / computed-blueprint-unchecked-at-make; `blueprints-emit` refuses with `refuse-not-yet`;
    `form.blueprints` answers `blueprints-gap-held`. Lifting blueprint-hold beyond the resident-word hold into Form is not written. Known by running:
    `ground/blueprints-gap.ck` (17 meaning yeses).

- **The packages are a closed world to the solver, and every field has its reason.** The scope is the 80 component
  packages outside `ground/` and the blueprints. With every stored file read as a possible caller
  (the Makefile lists them at each run), a declared parameter kind of a function nothing outside names is a premise for as long as
  every call proves it, a parameter declared `b.any` takes the join of what its calls give, and a part read through a
  declared shape has the declared kind while every make in the scope proves it. Every field (a result, a parameter, a
  local, a member) is proved, declared in a blueprint and checked, open by design with a row that says why
  (`nums/reasons.ck`), unproved or owed, each of the last two stored with its cause, or of a kind the solver does not
  read (the counts stand in the next point); the table by package is the fifth part of `nums/kinds.ck`, and these counts move with every change of a package: the check prints the present ones
  (`printf 'reasons\n' | ./ck text nums/kind-check.ck`). 24 conflicts stand and are stored: 23 makes of a shape with another count of parts than its
  blueprint says (a key built on `r.type` or `b.method`, `x64.label`, `x64.relative`, `stream.slot`, `bmf.cut`,
  `bmf.stop`: one blueprint in two forms) and 1 of kinds, a value read after a test. The TypeScript of the twelve
  writes `any` 972 times, with the Java at 53 errors and the TypeScript at 27; one row the nodes prove is kept from
  the languages (`kinds.unwritten` in `nums/reasons.ck`: `bml.field-read` answers a node, and the Java cannot give a
  `Stream<Node>` where it wrote `Stream<Object>`). A row may not join two objects of a package to `node`: a language
  writes each as a record of its own, and 27 TypeScript errors said so before the join was mended. Not built: the reason printed by a language beside the `any`
  it writes; a record per shape in the runtimes (a row that names a shape is written `node`); the ladder of
  `nums.search-expression` as rows keyed by blueprint. Also open, as before: the
  heavier BML functions as components (`bml.lower`, `bml.scope-local`, `bml.function-locals`, `bml.index-rules`,
  `bml.invocation-*`, `bml.show`, `lens.emit`), the lens helpers `lens.ch`, `lens.digit?`, `lens.hexval` and
  `nums.expect-token`, and the loaders as lookups in a registry of rendered functions. Three rows of `nums/names.ck`
  name functions the lexicon has no word for.
    Builder 174 (Cursor, 2026-12-08): `form/bml-heavier.ck` owns that gap as Form (`nums.load-search`):
    parts name bml-heavier-not-components / lens-helpers-uncomponented /
    loaders-not-registry-lookups / expect-token-unlifted; `bml-heavier-emit` refuses with
    `refuse-not-yet`; `form.bml-heavier` answers `bml-heavier-gap-held`. Lift BML/lens helpers
    as components and loaders-as-registry are not written. Known by running:
    `ground/bml-heavier-gap.ck` (17 meaning yeses).
      Builder 147 (Cursor, 2026-12-08): `form/kinds-reason.ck` owns that gap as Form (`nums.load-search`):
    parts name any-reason-unprinted / record-per-shape-missing / search-expression-ladder-open /
    result-kind-follows-arg-missing; `kinds-reason-emit` refuses with `refuse-not-yet`; `form.kinds-reason`
    answers `kinds-reason-gap-held`. Reason-beside-any, record-per-shape and search-expression rows are not
    written. Known by running: `ground/kinds-reason-gap.ck` (17 meaning yeses).
Words are minted, a package is edited through its view and the rows are stored by programs in Form
  (`make mint`, `make replace`, `make kinds`; "What the repository holds" below says how each is called).    Builder 384 (Cursor, 2026-12-08): `form/closed-world.ck` owns that gap as Form (`nums.load-search`):
    parts name eighty-packages-closed-scope / declared-params-proved-by-calls / every-field-has-reason-row / conflicts-twenty-four-stored; `closed-world-emit` refuses with `refuse-not-yet`;
    `form.closed-world` answers `closed-world-gap-held`. Lifting closed-world field reasons beyond the resident-word hold into Form is not written. Known by running:
    `ground/closed-world-gap.ck` (17 meaning yeses).

- **A declared kind is checked where a function is entered.** `nums/search.ck` wraps every function and method it
  installs (`nums.entry-guard`): a parameter whose declared kind has a test (`nums.entry-tests`: a number, a text, bytes,
  yes or no, an entry, a list, a recipe, a declared shape, a union of those) is tested before the body, and another kind
  faults with `e.parameter-kind`, the owner, the place, the kind and the value. The solver takes the same kinds for
  facts. A declared result is held the same way where the function answers (`nums.result-check`,
  `e.result-kind`), except where the returned expression already shows the kind, and an answer of nothing passes with
  its reason. `node` is a composite and is tested; what takes any value is declared `b.anything`, and `b.leaf` is a
  leaf of any blueprint. A refusal is handled by a row, the cell `nums.surprise-handling` read when a package is
  installed: with nothing held it is the fault it was, with `nums.go-on` held the run goes on and the refusal is noted
  in the region's cells (`nums.surprises`: what, where, the kinds, how often, the first value), so one run shows them
  all. The table stands at 5,067 proved, 1,252 checked, 10 open, 83 declared, 1,983 unproved and 167 owed of 8,563
  fields, where it stood at 4,353, 1,224, 9, 0, 2,512 and 304 of 8,403 before results were held and `node` was settled, and at
  2,241, 1,115, 4, 0, 2,740 and 2,252 of 8,353 before the entry. Known by running the whole catalogue with the tests
  on: each refusal was a declaration that did not say what the runs give, mended in the nodes. The render of
  `nums/write.ck` in TypeScript takes 180.1 million steps with no test, 196.0 with the parameters tested (8.8% more)
  and 201.9 with the results too (12.1% more); the instructions (141, 140 and 147 thousand million) move as much
  between two runs of one tree. The planted dropped reason is taken out of the packages check: the changed reason
  beside it shows the same comparison. What `nums/kinds.ck` stores (rows, conflicts, reasons, counts by package) is
  what the solver answers from the nodes and is meant to be asked, not stored ([`spec/kinds.md`](spec/kinds.md)).
  Not there: a result kind that follows an argument, a kind per place after a test other than the blueprint test of an `r.if-else` or `r.if` (`spec/kinds.md`), a record per shape in the
  languages, the reason printed beside an `any`, the noted refusals shown by `fb show`.
    Builder 176 (Cursor, 2026-12-08): `form/kinds-place.ck` owns that gap as Form (`nums.load-search`):
    parts name kind-per-place-after-test-missing / noted-refusals-fb-show-missing /
    non-blueprint-if-test-kinds-open / kinds-refusals-unread-in-fb; `kinds-place-emit` refuses with
    `refuse-not-yet`; `form.kinds-place` answers `kinds-place-gap-held`. Kind-per-place after non-blueprint
    tests and noted refusals in fb show are not written. Known by running:
    `ground/kinds-place-gap.ck` (17 meaning yeses).
    Builder 386 (Cursor, 2026-12-08): `form/entry-guard.ck` owns that gap as Form (`nums.load-search`):
    parts name entry-guard-wraps-functions / entry-tests-before-body / result-check-at-answer / surprise-go-on-notes; `entry-guard-emit` refuses with `refuse-not-yet`;
    `form.entry-guard` answers `entry-guard-gap-held`. Lifting entry-guard kind checks beyond the resident-word hold into Form is not written. Known by running:
    `ground/entry-guard-gap.ck` (17 meaning yeses).

- **What a function is really given can be watched.** `nums/kind-observing.ck` rewrites any program so that, before
  its last part, the functions of the packages named are rebound from outside to a recipe that notes the kind of each
  argument and answer and calls the original, and afterwards the originals are back and the table is the answer
  (`nums/kind-observe.ck`). Watching 127 of the writer's functions over the render of `nums/part.ck` in Java and of
  `nums/arm.ck` in TypeScript: the 39 and 45 slots the solver calls proved held and none broke; 52 and 67 owed
  parameters were paid in those runs; three declarations were broken by a real caller (`write.typed`,
  `write.element-type` and `write.kind` are declared to take a `node` and are given an entry or a number), and
  `write.slice` and `write.find-byte`, declared to take a text, are given the bytes of the input by
  `nums/write-text.ck`. A run observes and proves nothing about another run. The region keeps 127 bindings from
  outside at once (`outside` in `region/layout.ck`), so a package of more functions is watched in passes; the
  framebuffer named that limit, as the fault `full` at the `bind`. A method is found in a table and not bound by
  name, so the wrappers do not see it.
    Builder 388 (Cursor, 2026-12-08): `form/kind-observe.ck` owns that gap as Form (`nums.load-search`):
    parts name observe-rebinds-from-outside / note-arg-and-answer-kinds / owed-params-paid-in-run / methods-not-bound-by-name; `kind-observe-emit` refuses with `refuse-not-yet`;
    `form.kind-observe` answers `kind-observe-gap-held`. Lifting kind-observe watching beyond the resident-word hold into Form is not written. Known by running:
    `ground/kind-observe-gap.ck` (17 meaning yeses).

- **The TypeScript of the twelve runs against a runtime written from the nodes.** `nums/runtime-typescript.ck` writes
  `form.ts`: a function for 54 of the 76 engine operations of `form/operations.ck` (21 run and 33 fault; the other 22
  are the language's own, `add`, `sub`, `lt`, `eq`, `seq`, `choice`, ...), and the part names of every lens shape of
  `lens/words.ck` as the named parts of a `Node`, so a part read from a node of another shape faults as ours does. The
  text of its rows is the prelude (`Entry`, `Fault`, `Node`, the getters of the part names) and the bodies of the 28
  functions it runs (`holds`, `equal`, `count`, `shl`, ...), as the Java runtime's helpers are. `deno check` (strict)
  takes the twelve against it with 123 errors of their own, and the twelve write 1,376 kinds the
  nodes do not say as `any`; both are counted at each run and may not be more than the run before counted. Of the errors 45 are imports of
  names no package of the twelve declares (29 names: 27 library bindings of the numeric port, `applyTemplate`,
  `searchFunction`, `append`, ..., which the Java lacks too, and two that a package declares and another does not
  link); the rest are a list read where a node is meant, a class that does not declare the interface it is passed as,
  and a text called a node. A condition rejects `no`, as `holds` does; a method names its receiver `self`, since a
  generator written inside it has no `this`; `first` answers a value and `firstLazy` asks a recipe; `takeOne` is not
  the engine's `take`. `nums/write-text.ck` writes interfaces, then classes, then functions and constants, which the
  Python needs too (a class before its base, or a constant before its class, is a `NameError`), and a check reads each
  Python module for a class declared before its base. The search projection runs its TypeScript on the same runtime.
  A fresh grader graded the TypeScript C- (`grade/README.md`): no module imports a sibling (the `Items` package is
  copied into `part.ts` and `bml-link.ts`), `Operand` is sometimes an item and sometimes a number, text, root or hole
  (24 errors), and `held`, `need`, `step` and `bind` carry a kind in `form/operations.ck` that the lens and the runtime
  read differently. Seven of the twelve do not load, since they name library functions no package defines
  (`bmf/items`, `part`, `classes`, `bml-link`, `bml-methods`, `view-patterns`, `write`); `compile` loads and is not run.
    Builder 390 (Cursor, 2026-12-08): `form/ts-runtime.ck` owns that gap as Form (`nums.load-search`):
    parts name runtime-writes-form-ts / deno-check-error-budget / any-kinds-counted-not-rising / seven-modules-fail-load; `ts-runtime-emit` refuses with `refuse-not-yet`;
    `form.ts-runtime` answers `ts-runtime-gap-held`. Lifting the TypeScript runtime-from-nodes hold beyond the resident-word hold into Form is not written. Known by running:
    `ground/ts-runtime-gap.ck` (17 meaning yeses).

- **The TypeScript of the twelve runs against a runtime written from the nodes, and each module imports its siblings.**
  `nums/runtime-typescript.ck` writes `form.ts`: a function for 54 of the 76 engine operations of `form/operations.ck`
  (27 run and 27 fault, the six that wrap 64 bits among those that run now: `wadd`, `wsub`, `wmul`, `ult`, `udiv`, `umod`; the other 22 are the language's own, `add`, `sub`, `lt`, `eq`, `seq`, `choice`, ...), eleven
  library recipes of the numeric port that the packages call (`memberAccess`, `item`, `nameKey`, `append`, `cat`,
  `member`, `bytesOf`, `esc`, `dec`, `argnode`, `expectToken`), run as the recipes run, and the part names of every lens
  shape of `lens/words.ck` as the named parts of a `Node`, so a part read from a node of another shape faults as ours
  does. Seventeen more recipes of the numeric port (`searchFunction`, `loadSearch`, `lower`, `emit`, `up`, ...)
  are in the runtime as functions that fault with their name (`unquote`, with its helpers `digitsEnd` and `integer`, is no longer one of them: it is a
  function of the package `bml-methods`, which the BML reader calls too, so every language writes it): they are not written in it, the packages that call them
  load and do not run those paths. An int past 2^53 is a `bigint` in this runtime (the wide kind: `band`, `bor`, `bxor`,
  `shl`, `shr` and `div` take either and answer a number where it is exact), so `shr(-1, 8)` answers
  72057594037927935 and not a refusal. `nums/lang-typescript.ck` has a row, `write.module-import`, that a package
  which links another imports it by (`import { at, each } from "./bmf-items.ts"`), the names being those the importing
  text uses, spelled as the sibling spells them (a sibling's names are still found by reading the written text). The runtime names a module imports are chosen from the nodes, in the TypeScript, Python, Go and Rust alike (Go and Rust list the rows that use `form.` or `form::` under one `(write.brings "form")`, since they import the runtime whole): the callees its functions do not
  declare, and each name whose rows a `(write.brings NAME)` row lists, when one of those rows was said while the package
  was written (`write.form` notes each key it gives, `write.said`); the text is not scanned, so a doc line that names
  `held` no longer imports it. The module file of a package is its path without `.ck` and with `-` for
  `/` (`nums-bml-link.ts`), which `nums/write-text.ck` derives and the check and the driver follow. `part.ts` is 182
  lines, where it was 992 with `Items` copied into it. `deno check` (strict) takes the 14 modules (the twelve, the
  instruction emitter and the template substitution) against the runtime with 28 errors of their own,
  none of them an import of a name nothing declares, and they write 1,000 kinds the nodes do not say as
  `any`; both are counted at each run and may not be more than the run before counted. The errors left are a list read where a node is meant
  (`Operand` is sometimes an item and sometimes a number, text, root or hole), a class that does not declare the
  interface it is passed as, a text called a node, and one name a package declares that the runtime imports too
  (`bind`). A condition rejects `no`, as `holds` does; a method names its receiver `self`, since a generator written
  inside it has no `this`; `first` answers a value and `firstLazy` asks a recipe; `takeOne` is not the engine's `take`.
  `nums/write-text.ck` writes interfaces, then classes, then functions and constants, which the Python needs too, and a
  check reads each Python module for a class declared before its base. A name the importing package declares itself
  is not imported, so `write.ts` keeps its `fill` and does not import the substitution's. All 14 modules load under
  deno (`import()` of each); before, seven of the twelve did not. The search projection runs its TypeScript on the same
  runtime. A fresh grader graded the TypeScript C- before this (`grade/README.md`).
    Builder 392 (Cursor, 2026-12-08): `form/ts-siblings.ck` owns that gap as Form (`nums.load-search`):
    parts name module-import-from-siblings / runtime-brings-from-nodes / fourteen-modules-load-deno / deno-check-28-error-budget; `ts-siblings-emit` refuses with `refuse-not-yet`;
    `form.ts-siblings` answers `ts-siblings-gap-held`. Lifting TypeScript sibling module-import beyond the resident-word hold into Form is not written. Known by running:
    `ground/ts-siblings-gap.ck` (17 meaning yeses).

- **The encoder, the identifier alphabet and the name resolver, written in TypeScript and run by deno, answer what
  ours answer.** `ground/independent-encoder.ck` and `ground/independent-resolver.ck` write what our runtime answers:
  for the AArch64 encoder every instruction row with each field at its edges, one past them, every condition and the
  wrong count of operands; for the alphabet -2 to 299 and four larger scalars; for the resolver ten packages (193
  declarations) named from `nums/names.ck`, resolved back, and their names rows; and for 35 operations and parts
  (`band`, `bor`, `bxor`, `shl`, `shr`, `div`, `count`, `byte`, `child`, `blueprint`, `leaf`, `eq`, `pack`, `join`,
  the part `owner` read from nodes of the shape that has it and of one that has not, `wadd`, `wsub`, `wmul`, `ult`, `udiv`, `umod`,
  `first` (alone, with a fallback, with a fallback asked lazily and one that faults when asked), `some`, `need`, the `equal` of two
  instances of the encoder's classes, and the offers below) their answer, nothing or
  fault over edge values, a text of two bytes for one letter among them. An operation that answers nothing (`div` by zero, a `byte`
  past the end, a shift past 63, an `expectToken` that does not match, `udiv`, `umod`) fails the offer it is in, where a package
  calls it as one alternative of an ordered choice or as the source of a loop: where a language has the row `write.offer` the
  writer writes that call as `offer(...)` (`form.Offer(func() any { ... })` in Go, where such an operation panics `Failed`, and
  `form::offer(...)` in Rust), and an operation of the row `write.fallible` is of the kind that may answer nothing there.
  `ground/independent-methods.ck` writes, from the recipes that `bml-methods` replaced (kept there as local recipes) and checked in our runtime against the
  package function on every case, 400 more lines for the TypeScript run alone: `unquote` over 28 strings (escapes `\n`, `\r`, `\t`,
  decimal runs, the edges of the scalars and the surrogates, which fault), `integer` over 19 tokens and both signs, `charAt` and `digitValue`. `ground/independent-targets.ck` writes the
  TypeScript driver (text, as the runtime rows are), which imports all 14 modules, runs `nums-arm.ts`,
  `nums-bml-alphabet.ts`, `nums-resolve.ts`, `nums-substitution.ts` (`applyTemplate` over five templates and five
  argument lists, nested templates left alone, a hole past the arguments, the wrong count) and the runtime's operations
  under deno and compares each answer byte for byte, ints past 2^53 read and written as `bigint`: 11,988 cases judged,
  11,988 the same, none refused, none differ. The same reference is run in Go and in Rust (the next bullets) and
  answered the same, 11,996 cases each. The other nine modules are imported and `bml-methods` is run only for `unquote`, `integer`, `charAt` and `digitValue`, in TypeScript, Go and Rust: `instructions`, `compile`, `part`, `classes`, `items`,
  `bml-link`, `view-patterns` and `write` have no reference answers yet.
    Builder 220 (Cursor, 2026-12-08): `form/ref-answers.ck` owns that gap as Form (`nums.load-search`):
    parts name eight-pkgs-no-ref-answers / instructions-compile-unjudged /
    part-classes-items-unjudged / bml-link-view-write-unjudged; `form.ref-answers-emit` refuses with
    `refuse-not-yet`; `form.ref-answers` answers `ref-answers-gap-held`. Reference answers for
    instructions/compile/part/classes/items/bml-link/view-patterns/write are not written.
    Known by running: `ground/ref-answers-gap.ck` (17 meaning yeses).
  Twenty-four wrong programs (an inclusive `range`, a floored `div`, an empty node iterator, an
  `equal` that is always yes, a boolean that counts 2, a `holds` that takes `no`, a list made a node, a text counted
  in characters, a `pack` that drops a byte, a part of another shape that answers nothing, an int past 2^53 made a
  float that has lost its digits, an off-by-one in the template slots) and four wrong references (a word, a predicate, a tree, a template answer) are each found, some by a crash of the
  driver (the last twelve of the twenty-four: an offer that answers a nothing, a `first` that drops its fallback, a lazy fallback asked at once, a `need` that answers a no, the `equal` of instances that reads one part, a sum that is an or, an unsigned compare read as signed, an unsigned division read as signed, a byte past the end that answers 0, an escape that is another letter, a radix of sixteen that is eight, the end of the string one place late), and eight wrong references more (a `charAt`, a `digitValue`, a `first`, a `need`, the equal of two instances, a `wadd`, an `unquote`, an `integer`). What stays unproven: `hold`, the `equal` of class maps and the
  `blueprint` of a recipe or an instance are not compared with ours, and `takeOne` only through the
  five callback traces of the search projection; a call of an operation that answers nothing inside the arguments of another call (`need(div(a, 0))`) is not an offer of its own and is not compared (in Go it panics `Failed`); the two sides share the nodes of the three packages, so a wrong row
  of the encoder would be on both (no assembler is asked); `add`, `sub` and `mul` are the language's operators and
  not exact past 2^53.
    Builder 222 (Cursor, 2026-12-08): `form/unproven.ck` owns that gap as Form (`nums.load-search`):
    parts name hold-not-compared / class-map-equal-unproven /
    recipe-instance-blueprint-unproven / takeone-nested-offer-partial; `form.unproven-emit` refuses with
    `refuse-not-yet`; `form.unproven` answers `unproven-gap-held`. Hold, class-map equal, recipe/instance
    blueprint compare, and nested nothing-offer / takeOne coverage are not written.
    Known by running: `ground/unproven-gap.ck` (17 meaning yeses).
    Builder 394 (Cursor, 2026-12-08): `form/ts-encoder.ck` owns that gap as Form (`nums.load-search`):
    parts name independent-encoder-resolver-agree / alphabet-edges-and-scalars / 11988-cases-none-differ / nine-modules-no-ref-answers; `ts-encoder-emit` refuses with `refuse-not-yet`;
    `form.ts-encoder` answers `ts-encoder-gap-held`. Lifting TypeScript independent encoder/resolver agreement beyond the resident-word hold into Form is not written. Known by running:
    `ground/ts-encoder-gap.ck` (17 meaning yeses).

- **The Go of five packages runs against a runtime written from the nodes, and answers what ours answers.** `nums/lang-go.ck` is
  rows only, with rows a lens may add where the shared ones cannot serve: `write.class-close`, `write.function-close`,
  `write.many-close` and `write.receiver-type` (the end of a class, of a function, of one that answers more than once, and a
  method's receiver type), `write.runtime-prefix` (`form.` before every runtime function a package calls, so a package that
  declares `Encode` or `Item` does not meet the runtime's), `write.part-read` and `write.part-cast` (a part of a node read by
  its name, `form.Part(x, "Function")`, where the lens does not read it as a member), `write.each-stream` and a fourth
  hole of the comprehension rows that says the kind of the variable (`func(position int64) any`); a method called on an element of a
  list the nodes call a row is read as the interface that declares it (`form.As[Row](rows[at]).Keep()`). The other languages do not
  set them and print as before (`arm`, `resolve` and `bml-alphabet` written in the other five languages are the same bytes as before the rows). `nums/runtime-go.ck` writes `form.go`
  as `nums/runtime-typescript.ck` writes `form.ts`: a prelude (an interned `Entry`, a `Fault`, a `Node` that is a slice of its parts
  with its blueprint kept past them, `As`, `Appender`, `Map`, `Index`, `Part`), the part names of every lens shape of `lens/words.ck`
  as a table `Part` reads, and a function for each engine operation of `form/operations.ck` the TypeScript runtime also runs
  (`Equal`, `Holds`, `Count`, `Byte`, `Blueprint`, `Pack`, `Join`, `Held`, `Note`, `Span`, `First`, `FirstOr`, `FirstLazy`, `Some`,
  `Chain`, `All`, `TakeOne`, `Child`, `Call`, `Need`, `Leaf`, `Div`, `Band`, `Bor`, `Bxor`, `Shl`, `Shr`, `Wadd`, `Wsub`, `Wmul`, `Ult`, `Udiv`, `Umod`, `Offer`, and the numeric port's
  `MemberAccess`, `Item`, `NameKey`, `Append`, `Cat`, `Member`, `BytesOf`, `Esc`, `Dec`, `Argnode`, `ExpectToken`), real and on an
  `int64`, so a number is exact and the 2^53 refusal never arises (`Shr(-1, 8)` is 72057594037927935 as in ours). The operations the
  TypeScript runtime faults on fault here with their name (`Take` is the engine's `take`; `TakeOne` is the writer's), as do
  seventeen recipes of the numeric port; none answers nothing, and the check refuses a runtime that has a function whose body is
  `return nil`. `node` has no function, because the type has the name. An int-kinded operation that answers nothing (`Div` by
  zero, `Byte` past the end, a shift past 63, `ExpectToken` that does not match) panics `Failed`, which the driver writes as nothing;
  where a package calls one as an alternative of an ordered choice or as the source of a loop, the lens writes `form.Offer(func() any { return ... })`, which recovers `Failed` and
  answers no answer, as ours fails that offer; a call of one inside the arguments of another call still panics. A kind `node` is `any` in Go (a number, a text, an entry, a list or a
  node of parts), so a leaf is a node as it is in ours. `ground/independent-go.ck` writes the driver from rows: the imports, the case
  table and the call of each case are made from the packages the lens wrote (the function of a case is `Alphabet.Letter`, written as the lens
  names it), and only the glue that reads a reference line and writes an answer as the reference writes it (about 290 lines) is
  text. Run on the same reference the TypeScript run reads, it judges 11,996 cases, 11,996 the same, 0 differ, none
  refused: the encoder's 1,045 (1,010 instructions, 14 inverses, 21 pieces), the alphabet's 612, the resolver's 638 over the ten
  packages (named, resolved and names rows), the template substitution's 30, the runtime's 9,261 operation cases (the 15 as before, `wadd`, `wsub`, `wmul`, `ult`, `udiv`, `umod`, `first` in four forms, `some`
  in two, `need`, the `equal` of 144 pairs of instances of `Field`, `Condition` and `Fact`, and the offers of `div`, `shl`, `shr`, `udiv`, `umod` (400 each) and `byte` (55)) and the four functions of `bml-methods` the TypeScript run reads (`charAt`, `digitValue`, `integer`, `unquote`). Twenty-two wrong Go programs, nine of the new comparisons (an offer that does not recover, a `first` that drops its fallback, a `need` that always answers, an unsigned compare read as signed, an unsigned division read as signed, a `charAt` that answers 0 for an absent place, an escape that is another letter, a radix of sixteen that is eight, the end of a string one place late) and thirteen (a range, a
  floored division, an empty node iterator, an `equal` that is always yes, a boolean that counts 2, a `holds` that takes `no`, a
  list made a node, a text counted in characters, a `pack` that drops a byte, a part of another shape that answers nothing, a
  shift that keeps the sign, a field's edge in the encoder, an off-by-one in the template slots) and eleven wrong references (the four, an offer, a `first`, the equal of two instances, a `charAt`, a `digitValue`, an `unquote`, an `integer`) are each
  found. **All of them build with no error**, which the check expects. A list is `[]any` whatever element kind the nodes say, and a loop
  variable, a subscript and a choice the nodes give a kind are read back as it (`write.for-typed`, `write.subscript-typed`, `write.select-typed`; `form.As`, `form.IndexAs`,
  `form.Select[T]`); a loop variable that may stay unused is `_ =` (`write.for-used`); a held recipe or an operation of the engine that answers more than once is ranged over as
  `form.Each(...)` (`write.each-call`), and a held recipe is called as `form.Recipe(x)(...)`; the operations of the runtime take any number kind and answer a list as `[]any`,
  and `FirstOr` answers the kind of its fallback; a class instance is read as its list of parts where a list is wanted; every name is exported (the rows have one
  case), so a word that two packages spell alike is named apart (`bml.item` is now `bml.tree-item`, `write.fill` is `write.fill-parts`); the package clause is the class name (`package Arm`, where a
  last segment of the package name would give `arm`); `part`, `bml-link` and `bml-methods` link `substitution`, which they call. `bml-methods` builds in Go and its four functions are judged; the other
  eight packages that stay with no reference answers are `instructions`, `compile`, `part`, `classes`, `items`, `bml-link`, `view-patterns` and `write`.
    Builder 396 (Cursor, 2026-12-08): `form/go-runtime.ck` owns that gap as Form (`nums.load-search`):
    parts name lang-go-rows-and-runtime-prefix / runtime-go-writes-form-go / 11996-cases-none-differ / wrong-programs-found-build-clean; `go-runtime-emit` refuses with `refuse-not-yet`;
    `form.go-runtime` answers `go-runtime-gap-held`. Lifting the Go runtime-from-nodes hold beyond the resident-word hold into Form is not written. Known by running:
    `ground/go-runtime-gap.ck` (17 meaning yeses).

- **The Rust of five packages runs against a runtime written from the nodes, and answers what ours answers.** `nums/lang-rust.ck` is
  rows only, with rows a lens may add where the shared ones cannot serve: `write.read` (a name a package holds is read as a clone,
  `x.clone()`, so no name is moved twice; a binder, the name of a local in its declaration, its `for` or its closure, is its name and
  never a read), `write.number-open` and `write.number-close` (a whole number is `Val::Int(5)`), `write.text-form` (a text is a `Val`),
  `write.wrapped` (the text a row lays out, or the text itself where the language has no such row) and `write.method-close` and
  `write.many-method-close` (a method is written in a macro of its class and has its own brace to close). The other languages do not set
  them and print as before (`arm`, `resolve`, `bml-alphabet`, `substitution` and `identifier-model` written in Python, C#, TypeScript, Java, BML
  and Go are the same bytes as before the rows, compared with `cmp`). Everything a Rust package holds is one `Val` (a number, a text, an
  entry, a list, a node with its blueprint beside its parts, or an object of a class); a class is a struct that derives `Clone`, `Debug` and
  `Default` and is a `Val` through `From`, with its methods in an `impl` of its own or of the interface it takes; an interface is a trait
  and its type `Rc<dyn Trait>`, read from a `Val` by the view the class made. A part of a node
  is read by its name (`form::part`), a fault is a panic, and what answers nothing answers `Val::Nothing`: `div` by zero, `byte` past the
  end, a shift past 63 and an `expect_token` that does not match are `Val::Nothing` where Go panics `Failed`; a call of one as an alternative of an ordered choice or the source of a loop is written
  `form::offer(...)`, which answers no answer for a `Val::Nothing` and the list of the one answer else. `nums/runtime-rust.ck`
  writes `form.rs` as `nums/runtime-go.ck` writes `form.go`: a prelude (the `Val`, interned entries by name, a `Lazy` constant, a `Fault`,
  `Kind` and `as_`, `list!`, `flatten!`, `chained!`, `node!`, `apply!`), the part names of every lens shape as a table `part` reads,
  and a function for each engine operation of `form/operations.ck` that the Go runtime also runs, real, on an `i64` with `wrapping_`
  arithmetic, so a number is exact and `shr(-1, 8)` is 72057594037927935 as in ours. An operation that is not run is a function of its
  arity that faults with its name (`take`, `step`, `bind`); the check refuses a runtime that has a function whose whole body is
  `Val::Nothing`. `ground/independent-rust.ck` writes the driver from rows (the `mod` lines, the case table, the operations table with
  their arities and the call of each case, made from the packages the lens wrote); only the glue that reads a reference line and writes an
  answer as the reference writes it (about 280 lines) is text. Run on the same reference the TypeScript and Go runs read, it
  judges 11,996 cases, 11,996 the same, 0 differ, none refused: the encoder's 1,045, the alphabet's 612, the resolver's 638 over the ten
  packages, the template substitution's 30, the runtime's 9,261 operation cases (the same as Go's) and the four functions of `bml-methods` (`rustc` of one crate, no dependency). Twenty-two wrong Rust
  programs (the Go ones) and eleven wrong references (the Go ones) are each found. **All of them build with no error**, which the check expects: the five that
  ran before hold 630 `.clone()` between them (counted at each run, and no more than the run before counted). In the writer: a value is read where an interface is wanted as `form::as_::<Family>(..)` and an interface value made a `Val` where one is wanted; a member of an interface kind is held as a `Val` (`write.interface-held`, since a struct derives `Debug` and `Default` and a trait object has neither) and given and read as any (`write.held-as-value`); and a fresh name is read as a clone where a later part of its node loops and reads it again (`write.fresh-read`), so a binder is not moved in the first pass of an inner loop or closure, which leaves the five the same bytes; a local bound inside an expression is written by its name, not read.
  What stands: the methods of a class are one `impl` (`write.methods-open` and `write.methods-close`,
  where each had its own and conflicted); a class instance, and a call that answers more than once, is made a `Val` where one is wanted (`write.convert`, `Val::from`); a loop variable, a subscript and a choice
  the nodes give a kind are read back as it (`write.for-typed`, `write.subscript-typed`, `write.select-typed`, `form::as_`); an operation or a recipe of the numeric port that this runtime does not run is a function of the
  arity its calls have (a row of `nums/runtime-rust.ck` for the recipes), and `close` takes its parts as a list; `call` is `form::call_of!`. A part of a class is read from a clone of it (`self.clone().width`), which a
  borrow would not need and no row says; a list is a `Val` whatever element kind the nodes say, and only a function that answers
  more than once is a `Vec`. `arm`, `bml-alphabet` and `identifier-model` print their classes' methods in one macro call, where each had its own.    Builder 398 (Cursor, 2026-12-08): `form/rust-runtime.ck` owns that gap as Form (`nums.load-search`):
    parts name lang-rust-rows-and-runtime-prefix / runtime-rust-writes-form-rs / 11996-cases-none-differ / wrong-programs-found-build-clean; `rust-runtime-emit` refuses with `refuse-not-yet`;
    `form.rust-runtime` answers `rust-runtime-gap-held`. Lifting the Rust runtime-from-nodes hold beyond the resident-word hold into Form is not written. Known by running:
    `ground/rust-runtime-gap.ck` (17 meaning yeses).

- **A `layer` is a thunk in every written language but BML.** `part.install` is written `layer(() => ..)` in TypeScript, `form.Layer(func() any { .. })` in Go,
  `layer(|| ..)` in Rust (these three run it: mark the bindings, run the thunk, seal), `layer(() -> ..)` in Java, `Layer(() => ..)` in C# and `layer(lambda: ..)` in Python,
  so what the block binds is bound inside the layer and not before it. Java's `Runtime.layer(Supplier<?>)` faults with its name: that runtime is the numeric
  port's bindings and holds no registered bindings to seal, and nothing runs Java (javac only counts its errors). C# and Python have no runtime in the tree that
  runs a package. BML still writes `layer({ .. })`; whether a BML block argument is taken by name is not established here, so it has no row.    Builder 400 (Cursor, 2026-12-08): `form/layer-thunk.ck` owns that gap as Form (`nums.load-search`):
    parts name install-as-layer-thunk / three-langs-mark-run-seal / java-layer-faults-name / bml-block-no-by-name-row; `layer-thunk-emit` refuses with `refuse-not-yet`;
    `form.layer-thunk` answers `layer-thunk-gap-held`. Lifting the layer-as-thunk hold beyond the resident-word hold into Form is not written. Known by running:
    `ground/layer-thunk-gap.ck` (17 meaning yeses).

- **An ordinary Form operation can suspend at an external binding.** The pending invocation carries its evaluated arguments.
  A one-shot reply returns to the saved caller, including its search alternatives and fault handlers. The same walker can advance
  another task while the first waits. `ground/async.ck` exercises interleaving, cancellation and replayed replies, and
  `ground/wait-events.ck` drives a nested call from a worker release. The [operation ABI](spec/core-operations.md#suspending-an-operation)
  gives the owner protocol.
- **An evaluator of Form nodes is a component package**, `nums/evaluate.ck`, written in every language like the others. It means what the walker
  means for core Form: data and leaves answer themselves; `quote`, `arg`, `self`, `seq`, `choice`, `fail`, `cut`, `all`, `need` and `let`;
  `call` of a recipe or a closed one; `range`, `bind`, `bound`, `close`, `fault`, `hold`, `held` and `note`; a `lazy` binding, given the node itself
  with the frame it stands in as its user, and the cut scope it stands in; `step` in the frame where it stands, `up` and `base` in the user's (`base` with the node's
  own entry looked up beneath the lazy's binding), and `layer`, after which every binding it made sees all of them; the reads (`add` to `shr`, `eq`, `lt`, `count`,
  `child`, `byte`, `leaf`, `blueprint`, `pack`, `join`), with nothing where the walker answers nothing (a division by zero, a sum past 64 bits, a part past the
  end); and `nothing`, `outcome` and `recover`. It is the walker's machine written as nodes, with a loop of its own and its frames kept as data:
  `eval.run` takes `eval.step` until `eval.machine` completes, faults or parks on an external operation, and the writers write a function's call of itself where it returns as the
  next turn of a loop (`write.again`), so the host's stack is one function deep however deep the program is. The machine holds the walker's registers:
  the mode (including a parked external call), the node, the value in hand, the reason of the last fail, the frame (arguments, recipe, binding limit, operation
  rows, the user a lazy serves), the cut scope, the binding limit, the continuation, the choices left, the state (the bindings made and the cells held), what
  the alls gathered, and two counts. The continuation (`eval.cont`: the frames of a sequence, of a node's parts, of a let, a fail, a cut, an all, a need, an
  outcome, a recover, its handler and a layer) and the choice points (`eval.point`: a choice, a range, an all, an outcome) are linked records, each with
  the depth it stands at, and the state is persistent, so a fail gives back the state, the frame and the continuation by taking the record, with no trail, and a
  depth costs records and not host frames. A cut closes the choice points above its scope's depth, and not an outcome's; a fault goes to the nearest recover or
  outcome frame, closes the choice points made after it and goes on in the state it had; a recover's body is not gathered before its handler: its answers come as
  they are made, and a fault after one gives back what the alls inside had gathered, as the walker does. `hold` keeps its cell in the state; `note` keeps its cell
  and the count of notes in the host (the walker's cells in our engine), which no fail gives back and a later run sees; `held` answers the newer of the hold on the
  path and the note of its key. Its values are of the union `eval.value` (an entry, a node, an int, text, another leaf, yes or no, a list of values, an external binding or invocation, nothing). A run faults
  `(list "full" "activations")` as the walker does when the continuation, or the count of activations (kept as the walker keeps it: a frame that returns and a
  fail give back what was entered since), reaches `eval.budget`, 2^21: a million-deep ordinary recursion runs, and a runaway `up` is stopped.
  `ground/independent-evaluate.ck` asks the walker for every answer of programs of core Form and holds each, a fault by its reason, against the package run by
  our engine; TypeScript, Go and Rust answer the same lines byte for byte (`make ask Q='saved("compiled")'` lists it among the packages). Three more lines are
  held in `ground/independent-deep.ck`: a recursion a million deep, a tail recursion a million turns, and a runaway `up`. Each line is a program and the answer
  someone decided; the full run holds the packages against that answer, and the deep run (`make check-deep`, which sets `CK_DEEP`) asks the walker for each of
  them and refuses a line it answers otherwise, so the answer is compared with the walker there and pinned only in the full run. The walker holds about 1.4 GB
  for a million frames (128 MB, 256 MB, 512 MB, 1 GB and 1.25 GB all fail; 1.5 GiB, `DEEP_MEMORY` in `ground/checks/packages.mk`, answers), takes 2.5 s of the
  processor and is the one run in the checks given an allowance of its own: it stays out of the full run for that reason. Our engine does not run the evaluator on them (a million
  nodes of an evaluator on the walker are minutes). TypeScript runs them in 3.5, 4.4 and 1.2 seconds and Go in 14, 13 and 4 (the first holds 0.9 GB); Rust runs them in
  an optimised driver of its own (the others are not optimised), a part read through a name being read in place (`m.mode.clone()`) and the runtime's `index` and
  `first` reading a list where it stands: a hundred thousand frames took 5.0 s, then 3.0 s.    Builder 402 (Cursor, 2026-12-08): `form/independent-evaluate.ck` owns that gap as Form (`nums.load-search`):
    parts name evaluate-package-every-language / walker-machine-as-nodes / ts-go-rust-byte-for-byte / independent-deep-million-frames; `independent-evaluate-emit` refuses with `refuse-not-yet`;
    `form.independent-evaluate` answers `independent-evaluate-gap-held`. Lifting the independent-evaluate hold beyond the resident-word hold into Form is not written. Known by running:
    `ground/independent-evaluate-gap.ck` (17 meaning yeses).

- **A surface word given a shape it has no row for faults at once.** The lens binds each surface word (`first`, `not`, `when`, `if`,
  `tuple`) as a lazy that lowers the node it is given and runs the lowering where it stands (`lens/lens.ck`, `lens.surface`). A node
  that no row of the word takes (`(first n 3)`, `(first)`, `(not no 3)`) lowered to itself, so the lazy ran it again under its own
  binding, for ever: the walker took the 2^21 activations of its budget one slow lowering at a time and the program did not end in
  minutes, where an operation given a number of children it does not take faults `arity` straight away. It faults
  `(list "no-row" (list word places))` now, the lowering being no step; the machine reads the same rows, takes a row only where its
  pattern takes the node's number of places (`eval.surface-fits`, a rest taking any from its place) and faults the same
  where a word has rows and none takes the node (`eval.surface-headed`). The reference holds four such programs and TypeScript,
  Go and Rust each get a wrong evaluator that takes a node of any number of places (`surfacearity`). The machine looks at the
  top-level places of a pattern only: a row whose pattern fails deeper than that (a nested shape) is still taken by it where the
  walker's `lens.match` would not take it, and no program of the reference has such a row.    Builder 404 (Cursor, 2026-12-08): `form/surface-word.ck` owns that gap as Form (`nums.load-search`):
    parts name surface-lazy-lowers-in-place / no-row-faults-at-once / surface-fits-and-headed / surfacearity-wrong-planted; `surface-word-emit` refuses with `refuse-not-yet`;
    `form.surface-word` answers `surface-word-gap-held`. Lifting the surface-word no-row fault hold beyond the resident-word hold into Form is not written. Known by running:
    `ground/surface-word-gap.ck` (17 meaning yeses).

- **Between the evaluator and the walker.** An entry with no binding faults `(list "unbound" e)` as the walker does, held against it in every language with a
  planted wrong reason; an entry of package 1 (a `b.*` kind) answers itself by its coordinate, as in the walker (`eval.kind-entry`): the
  reference says each entry its programs name with its number, each runtime keeps it (`numbered`), and `count` and `byte` of an entry read it,
  with a wrong kind and an entry that does not keep its number planted in each language. The bootstrap's own data entries are still a ladder of
  words (`eval.data-entry`), not rows. Form `walk.eval` / `walk.go` in `form/walk-eval.ck` floor-compile to code for quote, arg, self, data,
  let, seq, fail, cut (bare and with a body), need, recover, layer, choice, all, outcome, outside, and the args frame for other ops with children (`ground/compiled-eval.ck`);
  the frame cell holds `walk.go` (Builder 102); C's leaf-first call accepts an eval step taken (`from_eval`), and
  `walk.eval` looks up bindings as C does and takes real steps under the floor, including Form
  apply of composite `step` and `lazy` (`walk.goes` with `sees_of`, Builder 119/121; code
  leaves still decline to C's `apply`; lazy keeps the caller's cut). `x64.floor` takes
  `walk.eval` and `walk.go` on amd64
  (leaf/blueprint/byte and runtime area); `emit.floor` still installs them on AArch64.
  Builder 115 keeps `address-run`'s leaf bytes at
  `7307` and fixes published code to `7308` at birth so the floor process is not poisoned,
  and Form arg loads use the two-word Argument stride so a larger `walk.go` can run under
  the held frame. Form still lacks an exec-only post-publish patch; Form apply counts
  uses++ (Builder 123). Code leaves still decline to C's `apply`. Builder 125 (Cursor,
  2026-12-08): `form/code-leaves.ck` owns that gap as Form (`nums.load-search`): parts name
  code-leaf-declines-to-c / exec-only-post-publish-missing / birth-patches-in-c /
  published-rewrite-poisons; `code-leaves-emit` refuses with `refuse-not-yet`;
  `form.code-leaves` answers `code-leaves-gap-held`. Form apply of a code leaf and an
  exec-only post-publish patch are not written. Known by running: `ground/code-leaves-gap.ck`
  (17 meaning yeses). What stands before the
  compiler compiles `nums/evaluate.ck` and the bootstrap runs compiled eval in place of the C walker on every host: a machine where seed rebuild stays within budget, the compiler compiles integer procedures, not records and lists (the machine is one), and the package does not run `outside`, `after`,
  `native`, `host`, rooms, files and the encoding. It starts with no bindings, so the surface forms the engine binds as lazies (`tuple`, `if`, `first`, `when`,
  `not`) run in it only when a program binds them, and the programs of its reference are written in core forms. The reason of a nothing is compared through
  `outcome`, and a let keeps it (`(let x (nothing "r") (outcome x))` answers `r` in both); the walker loses it where a let binds a read that answers nothing in
  place (`(let x (1 / 0) (outcome x))` answers `no-answer`, not `zero`) and where a call is given one as an argument, so neither is in the reference. A tail call
  is a call: it counts an activation, as the walker's do until a fail or a return gives them back, so a tail recursion past `eval.budget` turns faults where the
  walker's may go on. The six operations the packages call (`step`, `layer`, `bound`, `close`, `bind`, `take`) are not yet calls of it in the runtimes.
  Builder 126 (Cursor, 2026-12-08): `form/eval-ready.ck` owns that gap as Form (`nums.load-search`):
  parts name seed-rebuild-budget-open / records-lists-not-compiled / host-ops-not-in-package /
  six-ops-not-runtime-calls; `eval-ready-emit` refuses with `refuse-not-yet`; `form.eval-ready`
  answers `eval-ready-gap-held`. Seed-within-budget, compile of records/lists, package host ops
  and runtime six-ops calls are not written. Known by running: `ground/eval-ready-gap.ck`
  (18 meaning yeses).    Builder 406 (Cursor, 2026-12-08): `form/between-evaluator.ck` owns that gap as Form (`nums.load-search`):
    parts name unbound-faults-as-walker / kind-entry-by-coordinate / data-entry-ladder-not-rows / planted-wrong-reason-langs; `between-evaluator-emit` refuses with `refuse-not-yet`;
    `form.between-evaluator` answers `between-evaluator-gap-held`. Lifting the between-evaluator unbound/kind/data hold beyond the resident walker hold into Form is not written. Known by running:
    `ground/between-evaluator-gap.ck` (17 meaning yeses).

- **Open in the independent runtimes, for the next builder.** No runtime has a function that answers nothing; what it does not run faults with its
  own name. TypeScript: 17 recipes of the numeric port (`searchFunction`, `searchPlace`, `loadSearch`, `readTree`, `showArchive`, `emit`, `lower`,
  `scopeLocal`, `invocationPath`, `show`, `indexRules`, `functionLocals`, `baseInterfaces`, `barePattern`, `invocationType`, `up`) and 27 engine operations (`step`, `layer`, `handle`, `at`, `node`, `peek`, `id`, `encode`, `decode`, `read`, `file`, `bound`,
  `nothing`, `close`, `bind`, `unbind`, `fast`, `take`, `load`, `store`, `cas`, `after`, `native`, `host`, `hostTarget`, `hasTarget`, `clock`) fault; Go and Rust keep the
  same. A call that answers nothing, nested inside another call's arguments (`need(div(a, 0))`), is not an offer: it panics `Failed` in Go and is not compared.
  Not every package runs in the three languages: the encoder, the alphabet, its model, the resolver and the template substitution run in all
  three, `bml-methods` runs four functions, and the other eight (`instructions`, `write`, `compile`, `part`, `classes`, `items`, `bml-link`, `view-patterns`)
  build but have no reference answers yet. Not compared: `hold`, map equality, `blueprint` of a recipe or an instance, `integer` past 2^53 in TypeScript.
  Rust: a part of a class is read from a clone, and Python, Java and C# have no `write.offer` row. No fresh grader has read the
  Go made from the nodes or the Rust, nor the TypeScript after its imports; the table in `grade/` holds the earlier grades.
  Builder 128 (Cursor, 2026-12-08): `form/runtime-open.ck` owns that gap as Form (`nums.load-search`):
  parts name nothing-fn-missing / nested-nothing-not-offer / eight-packages-no-ref /
  not-compared-shapes; `runtime-open-emit` refuses with `refuse-not-yet`; `form.runtime-open`
  answers `runtime-open-gap-held`. Runtime answers-nothing, nested-nothing-as-offer and package
  reference answers are not written. Known by running: `ground/runtime-open-gap.ck` (17 meaning yeses).    Builder 408 (Cursor, 2026-12-08): `form/fresh-grader.ck` owns that gap as Form (`nums.load-search`):
    parts name fresh-grader-unread / write-offer-langs-missing / rust-part-from-clone / grade-table-stale; `fresh-grader-emit` refuses with `refuse-not-yet`;
    `form.fresh-grader` answers `fresh-grader-gap-held`. Lifting a fresh grader pass, write.offer rows for Python/Java/C#, and a non-clone part read beyond the runtime-open hold into Form is not written. Known by running:
    `ground/fresh-grader-gap.ck` (17 meaning yeses).

- **Five views of the identifier alphabet run.** Java, C#, TypeScript and Python executed
  the projected predicates. The BML view parsed with Seed's grammar and its declarations
  ran after reading the view. All five agreed with Seed on 266 inputs, including the signed
  64-bit endpoints. A standalone image with zero text leaves answered five calls to those
  predicates by id. The BML blueprint reader reconstructed the range fields and constructor
  from parsed syntax. See [the component projection](spec/nums.md#viewing-a-component-declaration).
- **BML methods run on their receiver.** The class linker resolves field reads, typed
  arguments and sequential local bindings into NUMS methods. The portable ground extends
  the BMF range with a BML predicate, compares it with the existing range predicate on all
  128 ASCII values, and parses with the extended range in both search evaluators. The
  general BML writer and reader recover the same class declaration, including qualified
  receiver fields, method-local bindings and nested applied types.
- **A member read of a known shape is one operation.** A package's `(r.member S k v)` with an
  entry for S and a number for k is lowered to the field `(child v k S)`, and the Form of
  `nums/` and the host reads its records the same way (347 reads in 27 files); the bootstrap
  checks the blueprint and the place in that one step, and the emitter inline. The shape is in
  the node, so the stored form says which record's part is read. `ground/record-fields.ck`
  holds 210 reads, of seven records by five shapes at six places, and a nothing in each of the
  three parts, alike walked, compiled, as a field and through `nums.member-access`, to a
  reference that is the recipe it replaced, and a lowered package read to the same; five faults
  planted by hand each turned it red: the shape not checked, the place one past, a nothing
  answered rather than faulted, the emitter's blueprint check left out, and the lowering
  reading the wrong place. Measured with a region of 256 MiB, instructions retired, on main and
  after: a named read walked 35,200 against 4,300 (a child read 2,850), compiled 480 against
  210 (a child 205); `getpid` through the berth 1.98 M against 985,000 a call, through a door
  cell 54,000 and 56,000; loading `host/all.ck` cold 713 M against 468 M; a member's start
  cold 1,629 M against 1,092 M, warm 229 M against 136 M.
- **A grammar can supply a new parse item.** `bmf/items.ck` declares the item interface,
  immutable fields, constructor templates and typed search methods. `ground/bmf-items.ck`
  defines another item and a capture action in a separate package. Direct execution and
  specialization give the same ordered answers and restore the action's write on a failed
  branch. The numeric port runs a grammar with a bounded repetition by id.
  On arm64 it compiles the cursor's UTF-8 width recipe and calls it again through the same id.
- **A model layout carries its meaning.** Fixed-point, affine, codebook and block layouts
  round values into packed bytes and recover them using numeric blueprints
  (`ground/nums-quantized.ck`).
- **Two processes, one substrate.** With `CK_SHARE=name`, a process that runs after the prelude
  `share/all.ck` is a member of a named substrate that every member has at byte 2^43 of its
  region's addresses. The substrate has 256 lanes of 2^24 handles each, so the handle of a
  settled node names it in every member. A settled record enters the one index by a
  compare-and-swap of its handle, with no lock. A search sees of another lane what was settled at
  the one moment it began, and a commit forwards a working node onto equal content another member
  settled meanwhile and gives its place back.
  Becoming a member is written in Form: `share/share.ck` makes or joins the substrate through
  rows of host functions, claims a lane by one compare-and-swap in a machine-code leaf, knows a
  member as a process id together with the instant the host started it, in one word, asks the
  host for any process's start, retires the rows of members that are gone, buries a substrate
  with no member, unlinking a name only where the object of that name holds its own word, and
  leaves at the run's end, also where the bootstrap ends the process from inside a run. A member asked to end by a
  signal, or whose parent is gone, ends at its next step and leaves its lane at rest, also when an ask from outside
  was answered before (ground-isolated holds both; spec/framebuffer.md, Leaving). The bootstrap keeps one
  function of it, `adopt`, reached through a door in the head: the mapped substrate becomes the
  process's, every node it had made alone is made again there, and all the run holds is
  forwarded. The making again is written in Form (`share/remake.ck`) and compiled to a leaf
  (`ice/remake.ck`, by `make header`); the same leaf first points the process's four laned tables at
  its part of the lane, with the lane row's count and the member's share and lane (`remake.point`),
  and `ground/remake.ck` calls that phase on a room laid out as a substrate and a head and holds every field it
  leaves against a reference, for one lane and for the first, second and last of four; after the joins it asks the
  region whether each lane's charge is the pages its tables' peaks reach past the lane's start. A peak planted
  4,096 nodes high, a lane row's settled mark not written, a nodes' end one too far and a count off by seven are
  each seen there (planted in scratch). It reads and writes the lane's tables, the two indexes, the
  lane's row and the tide by raw loads, stores and swaps and asks the bootstrap nothing; the door
  calls it with asking closed, so an ask would end the process and not make a node unseen.
  `ground/remake.ck` holds it against the bootstrap's maker (`make check-native`): a family of
  nodes made alone, leaves of 0 to 20,000 bytes, rows of 0 to 300 children, 3,000 small records,
  each with its id, a cell and a binding, is taken into a lane as the maker and as three joiners
  at once, and then built again by `pack` and `join`, which must answer the same nodes, ids, cell
  and binding. The index by id is held there too: `decode` of a part's canonical bytes finds each
  child by its id, so a leaf built to leave an entry out ends the run, and one built to enter the
  next handle answers the by-id cases that differ (both seen by building such a leaf in scratch).
  The same recipe then starts a maker cold with images on in a fresh folder and two members beside
  it, the first joining from the walk and the second from its image. A member whose start
  compiles the walker's leaves beside a maker whose start compiled them joins on that start: the
  start keeps the leaves it compiled without timing them, so it reads no clock, and the clock was
  the first node where two such starts parted, below the handles the compiling gave. A start that
  takes from the host is not saved, so with the clock gone a start that compiled the walker's
  leaves is saved as an image, and the next start entering it walks none of them (an `add` start
  again in the same folders: 0.24 s before, too short to time after).
  The door reads the handles a start gave, not its nodes: `rested` is one past the highest, so a
  member that compiles beside a maker that entered the leaves kept, and one that enters them kept
  beside a maker that compiled, join on their first start; the compiling's nodes past where the
  two starts part (its notes, which a fail keeps) are made again by content. A start that holds
  the leaves gives the handle of the first one's key, since their code names nodes below it (the
  highest handle a cold start gives lies below it), so a start that read the host below that key is refused in either order (seen by planting a
  clock read at the top of `form/walk.ck` in scratch). Code that names a handle it computed, not
  one `handle` gave, is not counted by the door.
  `make ground-isolated-slow` (deep) holds both orders, each start from folders of its own. A process of another
  processor finds no leaf of its own in the cell of `substrate` and ends by name, `it cannot
  join`, leaving the name usable (seen with the bootstrap built for x86_64 under Rosetta, and an
  arm64 maker taking the same name after). A member's start, `share/all.ck`, loads the two packages (`share/load.ck`), which is
  saved at rest, and leaves the opening of the door and the joining to run after it, so a start
  with `CK_IMAGES` enters the loaded packages and opens and joins from there.
  `make check-full` holds this with three flows. In the first, the 77 ground programs ran as
  members of one substrate, six at a time, each walking with the leaves its start compiled before it joined, each ending as expected, while one more member, the
  long recursion, was killed with `kill -9` in mid-run and its lane was retired, and taken again,
  by those that joined after; the member that held the substrate open then made every settled
  node of the lanes again from its parts, each answered its own handle; and when the last member
  left, the name was gone.
  A lane is used again, and what it charged above what it settled is given back
  ([the framebuffer](spec/framebuffer.md), A lane is used again). In the same flow 300 members
  came and went through one substrate of 64 MiB, six at a time, after one more was killed with
  working nodes in its lane: each (`ground/substrate-lane.ck`) saw the settled nodes, settled
  its own in the lane it took, and charged a sixty-fourth of the allowance with working nodes;
  the maker then (`ground/substrate-lanes.ck`) found every member's node, every lane after the
  first at rest with the four counts and the charge a scan of it finds, no byte charged beside
  what the lanes hold, and every settled node answering its own handle. Six lanes after the first
  held the 300. Run again by hand with `share/show.ck` asked before and after them, the
  substrate's charge was 20,004,864 bytes after the maker and 20,774,912 after the 300: what a
  lane settled stays, about 2.6 KB a member, so it is that and not less (the 54 MB the maker
  names at its end is after its own scan). With the part of `remake.point` that goes on above a row's counts taken out (planted while it stood in `adopt`),
  a member taking a lane used again began its working nodes below what the lane had settled, and
  making its table by content again for that span ran forever. That table is now refused, with
  the line `a lane's working nodes would begin below what it has settled`. Run by hand with that
  mistake planted, 30 members six at a time ended within 10 seconds, each with that line or a
  fault, and the maker named 26 members not seen; planted again on a tree without that line, three
  of 30 members were still running after six minutes. A lane whose member was killed between
  publishing a commit and raising its settled mark is taken again: whoever takes it settles what
  the index holds and drops what it does not (`share.mend`, [the framebuffer](spec/framebuffer.md),
  A lane is used again). In ground-isolated `ground/substrate-published.ck` watches a member
  that commits rounds of 20,000 nodes, stops it while one is half published (seen run: 1,066
  records marked settled above the mark), marks the next record settled by hand so that the drop
  is taken too, and kills it; the 300 members after it then leave every lane at rest and every
  settled node answering its own handle, where before that lane was passed over for good. In the
  channel's flow a lane that was left or whose member was killed is taken by the next to join, so
  the sender joins while the victim and the leaver stand, waits on a pipe the recipe writes once
  the leaver has ended, then kills the victim and looks once: a wait on an event, not the clock. Then a second substrate had its burying and one lane written in the name of a
  process that runs but was started at another instant, as a process id the host gave again
  leaves them, and every member of it was killed; the next process to open it took the burying
  over, retired the lane, buried it, made a new one and answered 42. Then a process kept a third
  substrate mapped while its last member left and another made one of the same name, and buried
  through its stale mapping: the live one's name stood, where before it was unlinked. In the second, a member thaws
  a frozen node and answers its handle, and the member that made the substrate prints the same
  node from that number alone. In the third, under `make check`, two numeric ports that are
  members of one substrate answer between them, byte for byte, what one port alone answers, one
  of the answers a node in a lower lane than its part.
  Seen with a debugger and held by no check (`spec/framebuffer.md`, What a search sees): a member
  stopped between its reads of two lanes, while one settled a node and the other a node holding
  it, saw both or neither when it went on; before the tide it answered that one content had two
  handles. Members killed just after a record entered the index, in the middle of a forwarding
  commit, and between writing `buried` and unlinking left nothing the next members or the next
  opener did not finish. A member that outgrew a substrate of 8 MiB had the fault `full` with
  `nodes`, the substrate's charge standing at its allowance and not above it.
  On this Mac a process alone starts as main's does, 13.8 M instructions and 1.50 MB; the maker of a
  substrate starts in 108 M instructions and 6.4 ms where the start in C took 135 M and 14 ms, and
  a joiner in 92 M and 6.8 ms against 133 M and 14 ms; their peak footprints rose, to 12.7 MB
  and 6.5 MB from 5.2 MB and 3.1 MB, with an allowance of 64 MiB (`spec/framebuffer.md`, Observed).
- **A handle is carried between members.** A letter is one word, a settled node's handle with the
  sender's lane above it. `share.channel-send` (`share/channel.ck`, a component package) puts it
  in the receiver's `inbox` by one compare-and-swap, or, when that is taken, leaves it in the
  sender's own `post` with the receiver named, and rings the receiver's `bell`.
  `share.channel-recv` takes the inbox, or a post addressed to it when the bell said one waits,
  answers the node `at` gives for the number, and notes the sender's lane in
  `share.channel-sender`; `share.channel-reply` sends there. The node lies where its sender made
  it, and the letter is no node and no record on either side. `share.channel-listen`
  (`share/inbox.ck`) notes the bell's place and a recipe in the cell of `lane`; the walker looks
  at that word between two steps once no choice is open, takes what rang and calls the recipe as
  a call held back, which serves every letter waiting, so a member is served between its steps by
  a program that never asks, until `share.channel-deaf`. `share.channel-wait` sleeps on the bell
  until it is rung or its time is over.
  The cases it does not take answer 0 from `share.channel-put` and `share.channel-next`, with
  the reason in the note `share.channel-last`, and `send` and `recv` fail there: a sender whose
  one post still waits for a member that stands (`full`), a lane whose member left or was killed
  (`left`; the sender that finds a killed one retires its row, and a post of its own to such a
  lane is taken back, noted in `share.channel-returned`), a lane nobody claimed (`nobody`),
  nothing waiting (`empty`), and a number this member may not see (`unseen`; it is dropped). A
  handle that is not settled, a lane that is none and a process that is no member are faults of
  the caller. Both ends swap shared memory, so under an open choice they are refused
  (`irreversible`) and a search sends with `after`; a bell rung while a choice is open is answered
  at the first step after it closes.
  On this Mac a walked `fib 20` took 6.5 to 8.5 ms alone and 138 to 177 ms listening with the
  step in Form; with the walker's look, 5.5 to 7.7 ms alone and 5.6 to 7.5 ms listening, the same
  within the spread of runs (clock readings in a scratch program, three to five runs each). A
  member asleep on its bell for 2 s spent no processor time the host's `time` could tell from one
  that exited at once (0.04 s user both), where looking every half millisecond for 2 s spent
  0.19 s; a letter put was in the sleeper's hands about 1.0 ms after the sender read its clock,
  the put's own looks included (five runs).
  Known by running: `make check-native` runs `ground/member-channel.ck` as seven processes of one
  substrate. Three posting members put a letter each for the receiver before it looks: one in
  its inbox, two in their own posts, none told `full`; the receiver waits until
  `share.channel-waiting-for` counts three, then listens, serves all three and replies to the
  lane each came from, and each, asleep on its bell, was woken by the reply's ring. The receiver
  walks a recursion and only listens; between rounds of it, a `fib` of 15, it rests 4 ms
  (`usleep`), so while it waits for the others it no longer holds a core. The sender sends it a
  node for each
  kind of leaf and of composite, the widest of 4,096 parts, a node of the receiver's own lane and
  a recipe; the receiver makes each again from its parts, is answered the handle that was sent,
  calls the recipe, and sends back a node holding what it was sent, to the lane the channel names,
  which is the lane the letter names. A letter put while the
  receiver held a choice open was served when it closed. On the sender, receiving the wide node
  took the walker exactly the steps receiving a short text took. The sender puts two letters for
  a member that only sleeps, one into its inbox and one into the sender's post, kills it with
  `kill`, and its next put takes the post back. A member that left, one killed, an unclaimed
  lane, a sender's second letter while its post waits, an empty inbox, an unsettled handle and an unseen
  one were each refused as above, and the substrate ended with its members. Planted in a copy of
  the package, a ring put on the next lane left every letter unserved (the receiver, the three
  posting members and the sender each said so), and a receiver that forgot a post waited after
  taking one left two posting members without their reply and said a letter was lost. The
  program answers
  what differs, by name, and how many cases it carried. The sender also asks `share.address` for
  every field of every record of `region/layout.ck` and compares it with the widths before the
  field: `share.locate` keeps a field's width in ten bits beside its offset, where four bits read
  a width of 16 or more as a later offset (`leaves` and `cells` of the doors, `program` of a tally
  and `name` of a member were each placed wrong before). The node table is lane 0 of a substrate inside the process's own
  region, laid out as version 26 and described in `region/layout.ck`. A node made while no choice
  is open is settled as it is made; one made under a choice is working, found by the process's
  own index, and settled where it stands at the first evaluation step after the last choice
  closes. A second process recording the long recursion saw lane 0 settled below 273 of its 273
  nodes mid-run and below 274 at the end, the answer node 273 among them. A cut stops at a
  running outcome's choice point, so no choice opens again over settled nodes, and a fail that
  would reach one ends the process. `ground/gives-back.ck` holds that a node made before its forty
  thousand outcomes keeps its handle, that the lane's settled watermark stands while they run and
  is past their answer once they close, and that a note on a key the fail moves to a page of cells
  not used before still stands. `ground/region-describes-itself.ck` checks the substrate head, its
  areas, the lane row, where `share` puts the nodes, that `seen` holds the watermark while a
  choice is open, and every node's `settled` byte against it; five faults planted in the
  description, a walker planted to keep a wrong `seen` and one planted to leave the byte unset
  were each reported. A fault planted to move the watermark ended the run at the commit, which
  found content already settled, rather than going on. A `full` planted where the
  commit and a fail grow an index by id left every node found by content and by id. Cells,
  bound-by-node, print-numbers and foreign-cells are charged by the pages they use. A fail that has no memory for
  the pages of cells (and their marks) its kept nodes move onto keeps its nodes instead of giving them back, as one
  without text for its forwarding table already did. Measured against the bootstrap without the
  substrate in three alternating rounds under `/usr/bin/time -l`, medians of cycles: the long
  recursion 3.85 G against 4.21 G (−8.6%), `ground/gives-back.ck` as it stood before 5.23 G
  against 5.51 G (−5.1%), and `ground/nums-compiled-agrees.ck` 34.6 G against 35.0 G (−1.2%).
  As first laid out it took +5.7%, +4.1% and +15.5%: the compiler had left `room` a call, and had
  put the commit and the page-bit test into the walker's loop. `room` in the loop is a gain the
  version without the substrate would have too; against that, the substrate costs the sweep 7.3%
  more instructions and 7.6% more cycles, the long recursion +3.5% and −2.0%, the outcomes +4.2%
  and +1.1% (`spec/framebuffer.md`, Observed, says where). The peak footprint is 5.67 MB against
  4.98 MB for the outcomes, since the working index keeps its largest size beside the settled one.
- **A loop runs in the room of one round.** A call or a `let` in the last position gives back the
  activations nothing can return to: three million rounds ended with 5 in use.
- **A recipe inside another sees the outer names**, by being closed over them: over two arguments
  and a part a `let` named, over nine at once, over fifty, through its own recursion, as a
  handler. A call passes as many values as memory holds: forty in `ground/closes-over.ck`.
- **The host is reached through one door, and its functions are rows** (graph node 5.14.60).
  Entry 98 calls a name or an address, and the address of the host's own lookup is a word of the
  region's head. The package `host/` holds as rows: 30 host functions, each with a slot for
  every value and the kind of its result; Objective-C messages, each a selector, its slots
  and its result; the calling convention of this host, which is Apple's
  variant of the arm64 convention (a varying value goes on the stack); which blueprint a slot
  takes and how it becomes a word; how each kind of result is read, a one-byte truth among them; the host's two lookup
  constants; seven instruction encodings; and six small machine-code leaves as instruction
  rows for `nums/arm.ck`. One leaf, the berth, runs any function row. Its layout is one row,
  and the leaf's offsets, the places of the convention and the recipes are all derived from
  it. The berth is one room of the region, taken once when the door is opened, so it lies
  inside the allowance and a call that faults midway strands nothing.
- **Door cells: a row called through a word of the head.** The head's `doors` record holds
  64 cells, one word each (and 32 beside them for floor leaves, `leaves` in `bootstrap/fb.h`), the process's own and saved as 0 at rest. `host.call` takes a cell
  for a row the first time it meets one whose slots all go as words to integer registers,
  at most five, and whose result is a word, an integer, an address, a truth or nothing: the
  address is resolved once and stored in the cell, and the row's own cell (`held` of the row)
  keeps a closure of the cell's number, the leaf for the kind of result, the count of slots
  and whether it leaves nothing. Every later call is that closure: the count and that every
  value is an integer are checked, then the guard for a row that may leave something, then
  one `native` of a door leaf, which reads the cell through its place in the head
  (`ldr x9, [region + 8k + place]; blr x9`; the code holds no address) and narrows or reads
  the result as its kind says. A leaf that finds its cell empty declines, and the call is the
  fault `(list host.door row)`. The five door leaves are instruction rows, assembled the first
  time a row of their kind takes a door. Any other row, a value that is not an integer, or a
  count that differs goes through the berth as before (`host.berth-call`), so it fails where
  the berth fails. Measured against the berth in one run, a loop of 1,000 calls against 2,000
  less the loop: `getpid` about 23,000 instructions a call against 915,000, `close` of -1
  with its guard 49,000 against 1.31 M, `lseek` of three values 85,000 against 2.4 M. The
  parts a row's code reads by name are fields, one operation each (above); what is left of the
  door's cost is the walking of the closure and its checks.
- **The flow.** `make check-native` runs `ground/host-refused.ck` by itself, with `ck` as built
  and with a copy signed for the hardened runtime: a file is written, read back three ways and
  removed; four words, two of them differing only above bit 31, are sorted by the host through
  a callback that is leaf code; the square root of 4 and of 2 and 2 to the tenth come back as
  floats; two varying values are formatted; a page is mapped, written through an absolute
  store, read and unmapped; a raw supervisor call answers the process id, and one that fails
  answers no. Where entry 98 can carry a call, by name, by address, through the berth and
  through a door cell answer the same; `close` of -1 through the cell answers -1. A value of
  the wrong kind for its slot, a composite where an address goes, a call with more values than
  slots, through the berth or a cell, and a function with no row answer nothing. A supervisor
  call and an absolute store inside a search are the fault `irreversible`, as entry 98 is, and
  the store is not made; so is a row that may leave something behind, `close`, prepared or run
  on an address. A row whose column says it leaves nothing, `getpid` and the clock, runs inside
  a search once its address is noted, and the clock read there is later than one read before. Forty calls that crash inside the host leave the host's heap with the
  bytes in use it had. An object made by the message `new` is let go by `release`, and a
  message with no row answers nothing. Of the 30 function rows, 22 are run by the flow and
  four more by the Metal flow of `make check-image`; `mprotect`, `dlopen` and
  `dlsym` are outside that comparison. Metal reads VM counters through `sysctlbyname`. The host and Metal flows exercise the message rows they use. Inside the ground catalogue's search the same
  program is the refusal `irreversible`, at its first call, which is by address. By hand, not
  held by a check: two wrong place rows made the run name the five cases they break; a row
  naming a library that is not there is a fault that names the library; a call before the door
  is opened is a fault that names `host.open`. The flow also empties every cell and calls
  `getpid` again, which is the fault that names its row; a text where an integer goes and a
  call with more values than slots fail over to the next option through a cell as through the
  berth. Five faults planted in the door by hand each made the flow fail: values not checked,
  the count not checked, the column that says a row leaves nothing read inverted, the wrong
  cell read, and an empty cell answering. A door leaf that does not narrow an integer result
  made no case differ: no row the flow calls leaves the high word of an integer result unset.
- **Limits of a row.** A text or bytes value in an address slot is copied into the berth with a
  zero after it and may hold at most 127 bytes; a longer one answers nothing. At most eight
  values go to the integer registers, eight to the float registers and eight to the stack, and
  sixteen in all. Of the results only the first integer word or the first float is read; the
  second result word and the other three floats are stored by the leaf and read by no row. A
  failed supervisor call answers no and does not give the host's error number. The berth is
  one per process, so a callback cannot itself call a row.
- **A leaf runs on a second thread, and its fault comes back** (graph nodes 5.8.7, 6.1.12; Darwin
  on AArch64). `host/thread.ck` holds it in Form with no line of C: `thread.start` takes a code
  leaf and up to six numbers, `thread.join` answers what the leaf answered, a number or a truth,
  and `thread.wait` and `thread.answer` are its two halves, since waiting is a call of the host
  and reading is not. The unit is a leaf with rooms of its own: a small record whose fields are
  rows (`thread.fields`), and a body, a page the leaf reads as
  its region's head, where only the stack's floor is set, with a stack of one MiB above it. The
  body is given back at the wait and the next start takes it (`thread.spare`), so a run may
  start and join more threads than its rooms hold at once. Before it is given back a leaf of
  twelve instruction rows (`thread.sweeper`) counts and clears the words of the head that are
  not as they were laid: a thread that wrote there is the fault `thread-strayed` at its answer.
  The record is given back by `thread.release`, which `thread.join` does after reading the
  answer, and the next start takes it (`thread.records`). A thread's name holds the record's
  turn, a number the release moves on, so a name read after its release is the fault
  `thread-released` and never another thread's answer. `thread.settle` waits for every thread
  started and not yet released (`thread.live`) and releases it, and answers how many. It is never given the region's address, so it has no store: a
  leaf that asks the store calls address zero and faults on its own thread. The host's four
  functions are rows (`thread.rows`); the entry that lays the record's numbers in the registers
  and the guard that meets a fault are instruction rows, the first written before a copy of the
  leaf, so one leaf run by the walker answers where a thread enters. `thread.open` puts the guard
  before the bootstrap's own handler, asking the host for the context of the fault. It reads
  where the processor stood: when that is inside the walker's area of code (from the `code`
  field of the machine, as far as `thread.code-bytes`), or is the faulting address itself, a
  jump to where no code is, and the thread carries our mark, it notes the signal in the record
  and ends that thread. In every other case it calls the handler that was there, so the
  walker's own crash is the fault it was, and a thread that faults inside a function of the
  host, which may hold a lock nobody would give back, ends the process with the bootstrap's
  message instead of leaving it to hang. A thread that ended without answering is the fault
  `crash` at the join, the walker's word for the same thing, and `recover` takes it. A leaf that
  runs out of stack declines, as on the walker. Start and wait are refused while a choice is open
  (`irreversible`). Known by running `ground/threads.ck` under `make check-native`, with `ck` as
  built and signed for the hardened runtime: compiled
  leaves of none, one and six numbers, a truth, a recipe that calls itself once and one that
  calls itself twice answer on a thread what `native` answers on the walker; two threads run
  while the walker computes; a thread waits for a word the walker stores after starting it and
  answers from it; a read of address zero and an ask of the store each come back as `crash`,
  twelve in a row leave the process answering; an answer asked before the join, a seventh
  number, a text for a number and a kind of answer no row reads are each refused by name; a
  leaf that runs its stack out leaves its head as it was laid, and one that writes a word into
  its head is refused as `thread-strayed` while the next thread answers; a leaf calls `strlen`
  of the host on a word the walker stored and answers its length; twice as many threads as the
  rooms hold at once are started and joined, each answering its own number; three hundred more leave the
  bytes the rooms hold as they were; three threads left unjoined, one of them strayed, are
  settled, three started after them take no new room, and a name read after its release, or
  joined twice, is refused as `thread-released`. No case stops at `full rooms` for want of a
  record: at 160 bytes each that would take some twenty-six million starts, so the case reads
  the bytes the rooms hold instead. The same file run
  with the note `inside-host` set has a thread call `strlen` of address one, and the check
  expects the process to end with status 3 and the bootstrap's message. Faults planted by hand
  in a copy of the package: with the guard not set the process ended as it did before, with an
  unanswered record read as answered five cases differed, with the count of numbers not stored
  the first leaf declined; with the floor set at the head's start, or at the stack's foot, three
  cases differed, since the leaf that runs its stack out then writes into its head or faults
  below its stack; with a body never given back the run stopped at `full rooms`; with a record
  never given back, with a settling that releases nothing, and with the turn not read, two or
  three cases differed each; with a guard
  that ends our thread wherever the fault fell, the thread inside `strlen` came back as `crash`
  and the check's last line refused it. One plant made no case differ: with the context not
  asked for, Darwin on this machine hands the handler the context all the same.
- **On the numeric port a call by address ran**, by hand, in eight small images under
  `seed-run`: the address of `getpid`, found through the `symbol` word, answered the process id
  in the region's head, with no values and with eight; address 0 answered nothing, `no-symbol`;
  an address with no code was the fault `crash` and could be recovered from; a call inside an
  `all` was the fault `irreversible`; nine values were the fault `arity`. No check holds this.
- **A crash inside code or a host function is a fault the program can catch** when the
  processor faults: a bad address, a bad instruction, a recursion in machine code that falls
  off the stack. A host function that ends the process itself is not caught: `(host "abort")`
  and `free` of an address the host never gave end the process with exit 134. A request no
  area of the region can hold is caught as well: a room larger than memory, asked for a
  thousand calls deep, is caught twice, the frames come back each time, and the program goes on.

- **A start at rest is saved once and entered by every later start** (`spec/framebuffer.md`, A
  region at rest). When the files run before a program, or the first part of the image `seed-run`
  opens, took nothing from the host or the process, the region's pages are saved under a name of
  the start and its directory, with a node from `region/rest.ck` that checks each file the start
  read by one `stat`; a later start runs that node in a fresh region and, if it holds, maps the
  pages copy-on-write instead of running the start. The builder goes on from its own image, so a
  cold and a warm start meet the program in the same region. `make check` holds that the image
  flow replies the same bytes cold, while saving and entered, and that the image was entered and
  not made again; `make check-full` deals the ground programs into three parts and runs each part in one process entered from the
  image of its start, and in `check-ice` two builds of one start are the same bytes and
  each case that must not be entered is not: a start file changed, changed with its size and
  times put back, another executable, another layout version, an allowance smaller than the image
  charges, `CK_SHARE`, an image cut short, a builder's file left mid-save, and a start that read
  the clock, which saves nothing, and so do a start that reads the stack, one that runs code
  given as bytes that reads the processor's counter, one that catches `full` at an allowance of 40 MiB, whose
  image a start at 60 MiB would have entered and answered as at 40, and one that catches code
  falling off the stack; a start whose last file reads the clock saves and later
  enters the image of the files before it, the same bytes as that part alone saves, and once that
  file is pure the whole start is saved from the part it entered, and is not entered after its
  first file changes. Code a start runs keeps it at rest when one of our writers wrote the leaf from
  nodes running only their own rows, in this process or in a start whose image it entered (below, *The
  trust follows what the writer ran*): its bytes are a function of nodes, since our writers decline marks
  (host calls, the clock) inside a leaf. Code given as bytes, a leaf read from a file or packed from
  bytes a start holds, does not, and `check-ice` holds both. Measured on this M4 Max under `/usr/bin/time -l` (medians of
  five) and from outside (median wall of thirty), cold against warm: the lens flow 117.7 M
  instructions and 6.8 ms against 28.2 M and 2.29 ms, where main took 269.4 M and 12.8 ms cold:
  the reader of the print marks each node it meets, so a node met twice is one look where it was
  a search of all those met before. The image flow of `check-image` cold 946.4 M and 40.0 ms
  against 114.0 M and 5.6 ms warm (measured with the gate in C), and its start with no request
  851.0 M and 35.4 ms against 15.7 M and 1.37 ms. A process that does nothing takes 13.6 M
  instructions where main took 14.7 M, and 13.37 M at 64 MiB where main took 13.59 M.
- **A region is laid out alike on every host.** Each area reserves what `region/layout.ck` says
  and is offset into its page by `fb.hue`, a row, where it was clamped to the allowance and offset
  by the cache line the host reported. So a start's image is the same pages at any allowance. `check-ice`
  holds it, exercises the cold x86-64 seed and digest vectors under Rosetta,
  and reports a clamp or a processor-dependent offset planted in the
  layout. A process alone reserves 2.72 TiB of addresses at every allowance.
- **An area grows as far as the allowance holds.** The walker's tables reserve what their counts
  can reach, 2^31 records or words each (born code the 4 GiB its offsets reach, the bindings
  512 MiB, the 2^23 a limit word numbers, held by `make ground-isolated` with
  `ground/region-describes-itself.ck` as the maker of a substrate of 64 MiB once builder 92's
  store gave back under an open choice), and the text, the
  asked, answered, gathering and suspended bytes 256 GiB each (`fb.reserve` in
  `region/layout.ck`); the store's areas of a process alone reserve what a handle reaches, 2^32
  nodes and their 144 GiB of ids, 256 GiB each of leaf bytes and children, 32 GiB for each
  settled index (`fb.substrate-reserve`, layout version 50). So below those the allowance is the
  one limit. A file a process alone reads whole lies once, in the leaf bytes where its leaf takes
  it, and a leaf's digest outside the text is taken a MiB at a time, so a file is held in its own
  size where it took twice. A file of 4 GiB, 1 MiB and a byte, past the 4 GiB the leaf bytes
  reserved before, is read whole in a process of its own under an allowance of 5 GiB, its count
  and its digest the one `(id path file)` reads in pieces and the one openssl gives, and a second
  process sees the leaf bytes past its size (`fb show`); under 512 MiB it is the fault `full` with
  `leaf-bytes`. `ground/area-grows.ck` answers it; `make store-past-reservation` runs it, deep,
  for the 4 GiB it holds for about 20 s, and `check-ice` runs the same with a file of 1 GiB, 1 MiB
  and a byte under 1.5 GiB. `CK_MEMORY_BYTES` names the allowance above the host's share for each
  processor too (`available / (cpus + 1)`, 5.3 GiB here), and the host is still asked at each step
  of growth. Measured against main at 02698f81 (`/usr/bin/time -l`, a warm `ground/add.ck` under
  a 64 MiB stack, three rounds): 65.0 M instructions where it took 63.9 M and 3.92 MB at its peak
  where 3.80 MB; of that 1.1 M and 66 KB follow the nodes' row (2^32 handles where 2^27), seen by
  running the same tree with that row alone put back. The addresses
  cost nothing on Darwin because the region is always an object of shared memory, unlinked at once
  when it has no name: measured here, a mapping of no object takes 6.6 M instructions for each TiB
  and one of an object none at 8 TiB, and its pages are touched at the same pace. The copy of a
  region at rest is taken part by part, since the host walks every page of an object it copies.
  By `/usr/bin/time -l` against the tree this came from (4e766cd), medians in alternating
  rounds: a process that does nothing 16.64 M instructions where it took 16.69 M; a warm lens
  run 71.7 M where it took 71.0 M, and 4.10 MB at its peak where it took 3.95 MB, the page tables
  of areas that now lie more than 64 GiB apart.
- **A deep recursion.** The walker looks at the continuation to give each binding on it its
  `under` steps every 4,096 steps, or every power of two at least four times as long as the
  continuation was, so a deep recursion takes time linear in its depth where it took its square:
  `(call {n | (if (n < 1) 0 (1 + (call (self) (n - 1))))} N)` takes 1.9 s at 3.2 million deep
  where 24 s, and 8.7 s at 12 million where 212 s, the same answers (measured here, one run each).
  The native stack is the layout's row, 64 MiB on the walker's own thread (at most half the
  allowance), not the limit the shell gives its first thread, so a run answers alike from a shell
  and from `make`. `ground/deep-recursion.ck`, run by `check-native` from a shell whose stack is
  8 MiB, holds it: over forty recursions 25,000 deep a binding's `under` is within a quarter of
  the steps it counted, one 500,000 deep answers its depth, and one 150,000 deep, given to the
  compiler, answers what the walker answered. Whether it ran as code is not pinned, a label of
  compiling and not a meaning (builder 112); asked beside the pin, twenty times in fresh folders
  from an 8 MiB shell, it was code each time (before the layout's stack, it declined there). Each
  look gives the steps since the last one: a first version gave the whole gap, more than had
  passed when the gap had just grown, and with six processes sharing one cold image folder the
  150,000-deep case was then not compiled in 21 of 30 runs (none of 12 on main, none of 18
  since). The inflated `under` is read by the chooser of what is hot (`lean.heat`), the likely
  path; it was not traced further. `under` is a sample, as near as one gap: one recursion 500,000
  deep, 2 million steps, was given 1.26 million after the gap had grown to 2 million, so the pin
  asks it of walks many gaps long.

**Replacing what runs**

- **While it runs.** An operation, a recipe or the step is given another implementation and has
  it taken away; a replacement runs on what it replaced. The long recursion takes 0.8 s on the
  bootstrap's operations, 1.0 s on four machine-code leaves and 9.9 s on four written in form.
- **From outside the run.** A binding made outside is seen at every layer and is not undone by
  a fail. A second process asks a running program to evaluate a node and gets back how it
  ended: it put a counter on every addition, read it twice as it rose and took it off. The
  asker takes `region/all.ck` as its start, so where an image folder is found an ask after the
  first enters its image: about
  240 M instructions an ask against 2,370 M when it stepped the file itself, the same answers.
- **The encoding.** All of it is written in form from its page: the reader and printer of the
  print, the canonical bytes, SHA-256 and the id, and the reader of bytes. Bound in place of the
  bootstrap's own they hold the 142 vectors, ids among them; on the reader and printer every
  ground program runs.
- **The print left C.** The bootstrap reads stored records only; the reader and the printer of
  the canonical print are `form/read.ck` and `form/print.ck`, and entry 77 unbound is the fault
  `unbound`. Machines exchange records: the asked service, the check an image keeps, the BML and
  ice outputs fed to `ck run`. `region/places.ck` and `form/print.ck` are written by their
  programs as records (`bin.write`) and `ck text` writes them out, so no print is read back to
  make them: measured with a region of 64 MiB, 330 M instructions for the places against 638 M
  (112 M to run and print, 526 M to read the print), and 6.8 G for the printer against 9.4 G;
  `check-header` holds the same bytes. `bin.write` packs the file in one pass over its records, the size of the body held as each
  record is made (`bin.size`): an `all` costs about 135 bytes of the region for each byte it lists, so a body made apart and
  copied in took twice that, and minting into the 400 KB lexicon needs 98 MB where it needed 132 MB, under the 128 MB of the
  packages check.
  The answer line of `ck run` is printed by the recipe `form/print.ck` answers, read from beside
  the executable (a link followed) and run on the bootstrap's code alone, so what the program bound
  does not change it; a copy of `ck` takes `form/print.ck` with it, and `region/rest.ck`'s saver
  `form/nodes.ck`, without which it saves nothing. Before the C went, every answer line of
  `make check-full` was printed by both and compared: no line differed; the printer as it stands
  was held to the C of 5bfb416 over 28 answers, bindings of `pack`, `leaf`, `choice` and the step
  among them, and three of 1,000 to 20,000 nodes, byte for byte. The printer writes into a
  room in two passes, so it is linear in the size of the print at any depth. Where the processor
  is AArch64 it runs as machine code (below); walked, a list of 3,000 numbers takes 1,555 M
  instructions in all where the C took 21 M. The answer line may take 16 MiB past the allowance, so a run that ends with an area
  full still says its fault: `(all (range 0 300000000))` at 4, 8, 16 and 32 MiB ended with
  `fault (full ...)`, where at 4 to 32 MiB the C ended with no room left for the print. The printer's file is read with that allowance too, by hand at 1 to
  64 MiB, since a larger one no longer fit in what the run had left. `ck` finds
  its folder from the host (`_NSGetExecutablePath`, `/proc/self/exe`), through `PATH` and links. An
  asked answer is written by `bin.write` beneath the asked run's bindings, and its marks are holds
  that the outcome takes back; an outside binding of `pack` or `leaf` no longer changes it.
- **The answer line runs code the emitter made of the printer.** `form/printer.ck` holds the
  walked printer and a second one written for the emitter, which keeps the nodes it has met in a
  table in a room where the walked one notes them; `make header` compiles it to a leaf of 16 KB
  and writes `form/print.ck` with it, the layout version it was made for and the nodes whose ids
  it names, and `make check-full` holds that the file is what the nodes make now. The leaf runs
  only on AArch64 and only under its layout version, by `native`, so where it declines the walked
  printer answers. Measured as whole `ck run`s (instructions retired): answering 42, 16.0 M against
  15.1 M walked and 14.0 M for the C of 5bfb416; 3,000 numbers, 123 M against 1,555 M and 21 M; a
  chain 10,000 deep, 343 M against 3,587 M and 83 M; 20,000 triples, 1.8 G against 24.0 G and
  204 M; a chain 200,000 deep declines at the machine stack's floor and is walked, 72.4 G against
  71.6 G and 1.4 G. The three printed every case byte for byte alike. `ground/encoding-in-form.ck`
  holds the two printers alike over every kind of leaf, shared parts, a recursion 300 deep and a
  table that grows, and that the code answered. Under Rosetta the printer is walked.
- **A program's `print` runs that code too, 2026-12-05.** Stepping `form/print.ck` bound `print` to the walked printer and only
  answered the code, so every `(print x)` of a program walked: 150 M steps over 3,250 processes of `make check-full`, the largest
  single recipe without code in its runs (a scratch bootstrap that noted every binding's steps as each process ended). Now
  `print` calls what the file answers, the ids its leaf names are computed where the file is stepped, so a start's image holds
  them, and the walked printer stays bound as `print.walked`. `ground/encoding-in-form.ck` holds the two alike over its corpus
  and that a program's `print` leaves the walked printer unrun. Against 0958442, a print of a start entered from its image, the
  same bytes out: 387 to 1.7 M walked steps become 6; instructions 63 M to 58 M for one number, 105 M to 62 M for a list of 100,
  1.94 G to 0.21 G (70 to 10 ms) for `form/baseline.aarch64.ck`; peak resident 3.38 to 3.16 MB, 3.75 to 3.62 and 7.89 to
  6.92; the folder holds 32 KB more. First and second runs in an empty folder are as before.
  Not done: nothing yet chooses what to compile from what walks. The same count over `make check-full` found 1,537 M steps walked
  in runs and 692 M in starts without code, spread thin: `rd.*` 104 M over some 2,300 processes at under 1 M each, so a choice
  has to be kept across processes and read by a later start, and the bootstrap gives a lone run no step at its end where its own
  counts could be handed over. A family compiles cheaply in a folder with the stage (`rd.` 0.6 G instructions and 44 KB kept,
  `inbox.` 2.5 G and 88 KB, `nums.` 14.9 G and 524 KB, on `participant/local.ck`), and walked starts repeat: `op.spread` 179 M,
  `nums.fill-with` 90 M. A folder without the stage can compile nothing for less than it walks.
    Builder 150 (Cursor, 2026-12-08): `form/walk-choose.ck` owns that gap as Form (`nums.load-search`):
    parts name no-choose-from-walks / counts-not-across-processes / lone-run-no-end-handoff /
    thin-spread-under-1m; `walk-choose-emit` refuses with `refuse-not-yet`; `form.walk-choose`
    answers `walk-choose-gap-held`. Compile-from-walks choice and cross-process count handoff are not
    written. Known by running: `ground/walk-choose-gap.ck` (17 meaning yeses).
- **Code reads the head at places the layout's rows give.** `make header` writes them as numbers
  into `region/places.ck`; the emitter's call of `serve`, its stack check, the step leaf and the
  room operations take them there, and the machine's `pcount` and `unused` left the layout
  (version 28) with every compiled ground program unchanged. A room's `load` and `store` compile to
  the C's checks as instructions and its bytes read or written in place; a case they do not take
  calls `serve` as before. A `take` or `store` is compiled only into a leaf `native` runs, of a
  recipe that calls no other definition and has none under a search inside it, where a fail
  would return past it with no choice of the walker's to undo it; so where compiled code would
  keep a store the walker undoes, the emitter refuses. `ground/encoding-in-form.ck` runs both room
  operations at every width over rooms of six sizes at and past their edges, compiled and walked,
  and a narrowed bound and a wrong width planted in the emitter each made cases differ. Code
  trails every word it writes in a room that stood before it began, under a choice or not, and a
  leaf that declines has those put back and the rooms it took given back whole before the walker
  runs it again (the machine's `fresh` says where its own rooms begin), so a declined leaf leaves
  no room effect: `ground/rooms.ck` bumps a room at each width and offset 0 to 8 and then
  declines, and the room's bytes, writer and count of writes are the walker's, and a leaf that
  takes a room and declines leaves one room taken, not two; with either putting back taken out
  the count rose twice, the bumped value was bumped twice, or two rooms stood. Under an open choice
  code trails its own rooms too, since a fail may keep one a note names; where the trail cannot
  grow, code declines and the walker writes.
- **Code reads and writes the region's areas, and swaps a word of the substrate in one step.**
  `load`, `store` and `cas` (entry 97) take an area's number where they take a room: the region's
  own bytes at an offset, within what the area holds at its peak or its count, never trailed. Where the area and
  the width are constants the emitter writes the head's place of the area's offset, peak and size
  from the layout's rows (`fb.area-at` and the rest in `region/places.ck`), a bound and an
  alignment check, and one `ldr`/`str` at base plus offset; a substrate's bytes as `ldar`, `stlr`
  and `casal`, the orderings the C's own reads, writes and swaps of the substrate have. A word read
  inline costs 95 instructions a step of a compiled loop, against 1,649 through `serve` and 10,070
  walked (`.kit/jit/area-cost.sh`, same answers). Code writes an area only inline and only as the
  last act of a leaf `native` runs, where a room's store may compile: asked of `serve`, a `store`
  or `cas` on an area answers nothing unwritten, before a number is made for any of its parts (a
  leaf in the cell of `node` that asked one before its last act made nodes during its call, and the
  process ended; `ground/node-door.ck` holds such a maker now), so code that would go on declines before it
  writes and the walker writes once; such a leaf calls no definition, itself included, so a
  declined leaf run again never writes twice. The heads, which place the areas, are only read; the
  bytes of other areas are the bootstrap's own records, and a program that rewrites a node's offset
  makes the next read of that node fault the process, as a `host` call of `memset` can: area writes
  are as trusted as `host` until only the store's own leaf writes them. `ground/rooms.ck`
  reads seven areas at four widths at and past their edges, writes and swaps a word of a room and
  of the lane's own record at every width over nine values, walked and as code, and answers no case
  that differs; a counter swapped and then a read past the edge, and a recursion that swaps and then
  stores, count once either way. A wrong
  width, a wrong swap width and the alignment check taken out, each planted in the emitter, made it
  answer some; with `serve` writing, or the recursion allowed, a word was written twice.
- **The store's find runs in Form, compiled, and answers what the C's make finds.**
  `form/store.ck` asks the region for the one node with a content: FNV-1a over the blueprint and the
  bytes or children (eight at a time where aligned), the process's working index (area 3) unless
  the last open choice is closed and all is settled, then the settled index (area 39) where the C
  asks it: alone where every part is settled, in a member by the rule `make_far` keeps, with a node
  of another lane counted only where this run may see it. It writes nothing: where the C's make
  would raise another lane's settled mark, or where an index grew while it looked, it answers -1,
  for the C to decide; a member reads another lane's records through the substrate's own areas
  (35 to 37), whose peak a named substrate sets to its cap. It says whether the content is there,
  not whether the rule would take it: refused content is answered 0. The places it reads are
  the layout's (`fb.settled-area`, `fb.lane-sw` and the rest in `region/places.ck`), folded to
  numbers by `emit.placed` before it is compiled. `ground/region-describes-itself.ck` finds every
  node of the region by its content with the compiled find, under a choice and alone or as a member
  beside others making nodes, makes no node while it does, finds the settled ones again by the path
  taken when no choice is open, and agrees with the walked find and with
  the C's make on content made by giving a node another's blueprint; a wrong multiplier, a compare
  that skips the blueprint, a byte or child compare that always holds, and a probe that stops at
  its first slot, each planted, made cases differ. A find from walked code costs about 20,000
  instructions for a 32-byte leaf where the C's make costs 1,000 to 2,000 (`.kit/jit/r4/idc.sh`:
  2,000 and 4,000 finds less the loop alone; runs vary); of a find, about 1,100 are the walker's
  call of code and about 57 each call inside it, and so the C's make stays the store. (Taken apart again, with the walker above and
  without it, in "The bootstrap's size": the call of code is 1,800 and the find 3,600, of which 2,155 are the hash.)
- **A node is made in Form as code, and only as code.** `store.joined` makes what `join` makes:
  it finds the content by the list's own children, and only to make it copies them past the
  children's count and writes the record past the node count, and then writes the children's
  count, the index's place and the node count in one act. Walked it cannot be right, since its own integers are nodes made at the place it writes
  (seen: the record it wrote was an integer's); compiled it makes none. So it runs only as a leaf
  `native` runs, where it answers `no` for what only the C can do (a settling make of a process
  alone, an index or an area that must grow, content the rule may refuse, another lane's node
  this run may not yet see), and the C's `join` makes it. In a member it makes as the C does: under
  a choice into its working index, raising its lane's count; with no choice open it publishes
  by one run: a swap of the substrate's tide, a swap of the settled index's empty place from 0 to
  the node, then the counts, the lane's count and its settled mark. The place is where the probe
  of the index stopped; equal content met before it declines, and so does either swap answering
  another value, before any count is written (the record past the count stays unseen, and a
  bumped tide only makes a look at the lanes repeat). The
  emitter takes three things for it: a store in such a leaf that is not its last act writes only
  past the count of a lane's area (nodes, leaf bytes, children), checked as it runs, where walked
  code and `serve` neither read nor write, so a decline after it changes nothing they can see; a
  sequence of stores as the leaf's last act, each an argument or a number and the head only at a
  lane area's count, raised and within its peak, and the lane's own count and mark only with the
  value the node count takes, is checked whole before any is written; such a run may begin with
  swaps of the settled index (from 0 only) and the tide, each of which must answer what it
  expected or none of what follows is written; and
  such a leaf may call definitions that take, swap and store in rooms nothing, but not itself
  again. A lane's area holds the rest of the page it was charged for, so there is room past its
  count. A leaf may so count records it never wrote: it is as trusted as `host`. `ground/region-describes-itself.ck`
  makes 1,800 composites of every 61st node's children under three blueprints both ways, the C's
  `join` and the leaf (1,560 made or found by the leaf), and a list under each of the first 33
  blueprints, and every one agrees: refused, new or the same node, the count after it, the
  children's count, blueprint, kind, length, place, children, the record's flags, and that the
  index finds it; an index place one past, a children's count not raised, a length one more, a
  settled flag and a rule that takes the catalogue's blueprints, each planted, made cases differ.
  It also makes 300 composites with no choice open, compared with the C's records of their
  siblings (a member's leaf makes them and publishes them, and its index then has no empty place
  for content already settled), keeps the lane's count with the node count, and swaps a place of
  the settled index and the tide with values they do not hold, two swaps whose first fails, and
  a store to another lane's record, each of which declines: a swap whose answer is not checked, a
  swap from any value, later swaps run after a failed one, a lane store not checked, a place taken
  over equal content, a lane count not raised and a record with the wrong settled flag, each
  planted, made it differ. Not seen by it: a settled mark left unraised (the next commit settles
  it), a tide not moved (the C's own settled makes move it), and a seek that takes another lane's
  node before that lane marked it settled (only another member can show it). `ground-isolated` runs it once more as a
  member with no choice open, in a substrate of its own. Members racing to make the same content (the
  round probes race, fwd and fwd2 with every list made by the leaf, and 3,000 makes of the same
  content in three members at once, `.kit/jit/r6`) answered what one member answers, and the
  holder made every settled node again as itself. A make from walked code costs 2,700 to 5,200
  instructions against 400 to 2,400 for the C's `join` over four runs (2,000 and 4,000 makes of
  new content, less the loop; runs vary), so the C's make stays the store.
- **A node is made through the cell of `node`.** While a choice is open in a process alone, `make` in
  `bootstrap/ck.c` asks the leaf the cell of `node` holds, from the first time a program holds one there
  (`(hold node leaf)`); with any other node in the cell the C makes as before. The C writes the content past the
  count of its area and raises the count. The leaf, `store.make` of `form/store.ck` compiled by `emit.native`,
  finds that content by the working index and then the settled one as the C does, or writes its record above the
  count of nodes and answers the free place in the working index where it goes; the C writes that place and
  raises the count of nodes. On a find or a decline the C takes the content back off its area. A make asked from
  inside the leaf's call is the C's, and an answer that is no node of that content ends the process.
  `ground/node-door.ck` (`check-native`, AArch64) runs four flows inside an outcome each, so that every make is
  under a choice: integers gathered, two equal tuples compared, a node file read and its id, and records built
  by one flow that holds the leaf in its middle and puts the C back, against the same records built by the C. They run with the C, with the leaf
  and with the C again, and all three agree. A planted maker that skips the working index makes flows differ, and
  so did one that skips the settled index (tried once in a scratch copy, left out of the ground for its time). On
  the bootstrap before the cell the planted maker is not seen.
  What it costs, measured by builder 103 on 2026-12-10 with a loop of `((i * 7919) + 1000003)` over a range, about
  five makes a round: with the cell never held, 160,000 rounds retired 1,145 M instructions against 1,137 M on the
  bootstrap before (`/usr/bin/time -l`, three pairs, warm images), about ten instructions a make. With the leaf
  held, a make took about 200 to 320 ns more by the clock (three runs, the difference of 20,000 and 40,000
  rounds, a busy machine), where the C's whole make is tens of ns: an order of magnitude, as the find above.
- **The walker returns and restores a fail by compiled Form the seed carries; the C has neither.**
  `ice/seed.ck` beside the executable is node records of one list: the layout version it was
  made for, then the seed facts and rows binding cells to ABI-tagged leaves or host doors. The walker cannot return
  before the seed is in place, so the seed is not walked: the C checks the version and holds
  each matching leaf in its cell before anything runs, and again when a look at a saved image
  leaves the region fresh; a start entered from an image has them from the image, and the seed
  is among the files that image checks. Both walker leaves come from `form/walk-recipes.ck`. The AArch64 floor emitter supports stores anywhere in the process's own areas and the
  head, bounded by what each holds, a load or store of the head at a constant place as one
  instruction, and no entry check, since the leaves lie beneath every binding.
  - In floor mode a comparison of values that cannot be nothing (a constant, an argument, a
    let of one, a head place, the handle of a seeded entry, which is known when the code is
    made) is a compare and a branch, with no status kept around it, and an `if`'s test is a
    chain of branches. A call is skipped by one `cbnz` while the status is set, which ends the
    process. The rows after the first are called only by the leaf itself: they keep x27 and x28
    as the caller has them, save x19 to x26 and the arguments they read, and give the status as
    it is. An area's base and bound are read once for a run of loads and stores of it in a
    `seq` or `let`, and again after the slow path, and it passes through a call to an inlined row
    whose arguments are all put in place. An offset of a small constant added to or taken from
    a value is a plain add or sub: a wrapped sum is negative or beyond every bound, so the
    check sends it to C, which refuses it as before. An area access in every mode checks sign
    and alignment with one `tst`. An inlined callee's constant or argument is put in place of
    its slot.
  - In every mode, a part is spilled only when the registers it can use do not fit, a constant
    area and width are put in registers only on the slow path, and add and sub of a constant
    under 4,096 take it as an immediate.
  - The cell of `frame` holds `walk.ret`, the walker's return: it pops the frame as the C did
    (the frames and links above it given back when no open choice returns to them, the
    activations made since given back), takes a sequence's next step, links an argument's
    value and starts the next, and takes `fail`, `need`, `recover` and `layer`, popping frame
    after frame in a loop while the run keeps returning. What it leaves, it answers by the
    frame's place: a cut, an all, a let, an outcome, a handler, an aside, and a call or an
    operation whose values are all linked, which the C goes on with. An answer that is no frame
    it popped, or a frame it takes itself, ends the process.
  - The cell of `choice-point` holds `walk.restore`, the restore of a choice: the frames, links,
    activations, arguments, held-back calls and the machine's `env` and `k` set from the
    choice's marks, the bindings made since undone, cells put back from the trail, the trail
    kept of what no fail undoes, and room words put back. The walker's fail calls it and goes on
    with the giving back of nodes, ranges, outcomes and gathering in C; a leaf that leaves the
    frames, bindings, room trail or trail off the choice's marks ends the process.
  - A cell with no code this processor runs ends the process at its first use; a processor fault
    in a leaf is the walker's own. A process with a missing seed or a seed made for another
    layout version reports the startup error.
  - The seed is built by the system and by the baseline writer alone: `form/seed.ck` writes the walker's return and restore
    and the digest with `base.floor` for AArch64 (the emitter is not stepped) and with `x64.floor` for amd64, and writes their rows with
    `bin.write`. `make header` writes it (86,638 bytes), and `check-header` builds it again on the seed itself, walking
    with its own return, and compares the bytes: the same bytes; with a change planted in the emitter (`form/compile.aarch64.ck`) they are
    the same, with one planted in the baseline (`form/baseline.aarch64.ck`) they are not; and with the baseline changed a run
    holds another leaf in the cell of `frame` than the image of the compiler before the change held, and the same as before when it is put back.
    Every `ck run` and `ck text` first runs `form/walk.ck` and `form/digest.ck`, which compile the return and the restore with the
    optimizing emitter, and the digest with it too where the processor has no SHA-256 instructions, and hold them over the seed's (not as a member of a substrate, which joins before anything is compiled, nor with
    `CK_NO_BOOT` set). That start is saved as an image once, under the names of the files it read and of the executable, and entered by
    every later run: about 2.4 s the first time, 10 ms after. `check-held-back` holds that leaves the
    run compiles again and holds mid-run return and restore as the seed's do.
  - *The digest near the hardware: the first vector instructions.* On AArch64 (`aapcs64`, every processor of which has the
    SHA-256 instructions) `form/digest.ck` holds in the cell of id the leaf `digest.vector` of `form/digest.aarch64.ck`:
    machine code written in form with `SHA256H`, `SHA256H2`, `SHA256SU0`, `SHA256SU1` and the vector loads, stores, adds and
    moves they need, each an encoding row of `vec.does` (an `a64.word` with its fields, as `emit.does`'s rows are, a third
    operand allowed), its jumps naming their labels, its constants `sha.k` and `sha.h` of `form/sha256.ck`. The vector registers
    are a class of that leaf alone: v0 and v1 the state, v2 to v7 the message and its sums, v16 to v31 the 64 constants, v8 to
    v15 left alone. It checks the message and the scratch against the text's bound once, not at each access. Its bytes are
    what clang assembles from the same instructions. `check-live` holds it against the form compiler's leaf of `digest.main`
    at 14 sizes from 0 to 4159 bytes (a wrong sum planted in it differed at all 14), against shasum at 0 to 65 bytes and
    across a piece, and for 16 MiB. Measured by `/usr/bin/time -l` on 256 MB of random bytes, a fresh digest folder, against
    the form compiler's leaf: 1.8 instructions a byte and 0.10 s (2.7 GB/s) against 499 and 4.11 s (65 MB/s); kept, in a later
    process, 6 M instructions over the start for either. The start no longer compiles `digest.main`: the add start from no
    image 5.05 G against 9.40 G, its image 3.6 MB against 4.8 MB, entered 59 M against 58 M.
  - *A second register class: the form compiler allocates the vector registers.* `emit.floor` takes three words of
    single-precision arithmetic on bit patterns, `f32.add`, `f32.mul` and `f32.widen` (a half to a single). What each takes
    and gives is a row (`form.vops`, an `operation` with the effect `op.vector`), and what it emits is a row of `form.vdoes`
    (a `vec.encoding` with its `a64.word`, as `vec.does` holds them); `nums/f32.ck` binds each to the one float recipe
    (`float.apply`, `nums.convert`), which is what the walker runs. A value such a word makes is of the vector class
    (`form.classed`, the field `vector` of `form.values`), and so is a value a loop or an `if` carries when one of its
    sources is; `form.alloc` gives it one of v8 to v15, and a slot when all eight are held. A value of one class read by an
    instruction of the other crosses through a scratch register, as a spilled value does (`form.pre`, `form.post`,
    `form.vwords`). v8 to v15 are the registers the calling convention has a callee keep, so a function saves the ones it
    uses where it makes its slots and puts them back before it leaves, and nothing is done around a call. `f32.dot`
    (`nums/f32.ck`), a row of halves times a vector of singles summed in order, is the program that gains: its sum stays in
    v8 across the loop. Known by running `ground/vector-regs.ck` (in `check-native`): over rows of 0, 1, 2, 5 and 9 columns
    with the extreme values of `ground/matvec-pair.ck`, the compiled `f32.dot`, the walker and the leaf written by hand
    (`matvec.leaf`) give the same bits for each of 45 rows; a sum over rows, held in a vector register across the call of
    `f32.dot`, and a recipe with eleven vector values alive at once, some of them in slots and some read as integers,
    answer as the walker; the code holds an `FADD` into a register of v8 to v15; and the same code with the callee's
    restores taken out answers another sum. Measured once on this machine while others worked (`clock` around each): the
    walker takes about 340 us an element, the compiled `f32.dot` 1.7 ns, the leaf written by hand 0.9 ns.
  - Held: the catalogue answered alike under the C walker of `733d27a` and under the seed's
    return, each of the 77 programs' outcome and its verdict, one process each at the default
    8 MB stack, `cmp` of 154 answers but one. The one is `ground/code-on-nodes.ck`'s
    100,000-deep compiled recursion, which meets the stack's floor there: under `733d27a` the
    calling row read the refusal as an answer and gave a wrong one ("differs"); now the refusal
    reaches it and the walker answers 100,000. Under `check-full`'s 64 MB stack both pass. `ground/need-moves-on.ck` returns through 200,000 frames of `need` in a row:
    the loop of returns is a jump, so it runs in a constant stack. Planted in `walk.ret`, each
    made a program differ or the process end: `no` let through a `need` (the answer `no`
    where 7 is pinned, the lens loops, and `ground/check-one.ck` names the path it judged in
    place of `#33`: its verdict is picked by the handle of one comparison, not by a branch, so
    it does not stand on the `need` it checks), a pushed frame's link mark taken from the
    activations (no answer line), a frame dropped though a choice can return to it (faults of
    kind), a layer's bindings seeing one fewer (`ground/loop-in-place.ck`), and the loop of
    returns made a call that is not a jump (the stack's floor is met, and the C ends the
    process). A refusal at the stack's floor inside code is now said to the caller, where
    before the caller read the argument it gave as the answer.
  - Cost, measured with `/usr/bin/time -l`, N rounds against 2N: a round of a counting loop
    `{n | (if (n = 0) 0 (call (self) (n - 1)))}` takes about 7,100 instructions against 4,420
    with the C return of `733d27a`, and a call of `fib` about 8,300 against 4,650 (10,000 and
    11,800 before the floor mode above). Of a round, the leaf's code is 3,437 (about 490 a return where the C
    pop is about 100: every access checked on its own, every value in a frame slot, every result carrying a status),
    C's eval steps 1,825, C around the returns about 1,600. Not built: `eval` in compiled code; on `claude/jit` it
    takes 13,050 a round and does not land, and what reaches the C's cost is another shape of the emitter (values in
    registers, a check proven once per run of accesses, a table of kinds), not more peepholes of the template.
    Builder 208 (Cursor, 2026-12-08): `form/eval-shape.ck` owns that gap as Form (`nums.load-search`):
    parts name eval-not-in-compiled / jit-eval-no-land /
    need-regs-emitter-shape / need-kinds-table-shape; `form.eval-shape-emit` refuses with
    `refuse-not-yet`; `form.eval-shape` answers `eval-shape-gap-held`. Eval in compiled code
    that lands with regs/check/kinds shape is not written. Known by running:
    `ground/eval-shape-gap.ck` (17 meaning yeses).
  - The emitter's rows pass through `emit.lowered` before they are packed: each slow path (the `serve` of an area,
    room or node read, which the emitter starts with a `hint #127` marker) is moved after the row's last word and the
    jump over it is dropped, so the fast path falls through and the slow path jumps back; every branch and `adr` is
    re-targeted from an old-to-new position map. A row it does not understand (a literal load, `adrp`, an `adr` with a
    low bit, overlapping blocks, a displacement that no longer fits) is kept as written. A counting-loop round takes
    7,072 instructions where it took 7,226 (the leaf's code 3,451 where it was 3,586; jumps over slow paths 182 of 3,788
    emulated words in eight returns, 26 after). `ground/rooms.ck` runs synthetic programs through the pass and follows
    every choice of branch through the words before and after. Compiling costs about a quarter more of the seed's build
    and, for a row of thousands of words, more than twice what the same emitter took before. Not built: the form
    between nodes and words that the passes need (values in registers, a check per run, widths); this pass works on the words.
    Builder 141 (Cursor, 2026-12-08): `form/form-middle.ck` owns that gap as Form (`nums.load-search`):
    parts name nodes-words-form-missing / values-not-in-registers / check-not-per-run /
    widths-unmodeled; `form-middle-emit` refuses with `refuse-not-yet`; `form.form-middle`
    answers `form-middle-gap-held`. Form between nodes and words, values in registers and
    per-run check widths are not written. Known by running: `ground/form-middle-gap.ck`
    (17 meaning yeses).
  - The form: floor rows of lets, arithmetic, head places and area loads and stores (`walk.push` is one) are lowered to
    ops with one value each (`form.low`), their last uses are words the allocator reads (`form.fill-rows`, `form.alloc`, x19 to
    x25), the accesses of one area off one index are one checked `span` (sign, alignment of the widest access, bound once,
    the base read once, then an immediate offset), and every failed check jumps to one stub after the epilogue. A round of the
    counting loop takes 6,761 instructions where it took 7,073 (the leaf's code 3,148 where it was 3,451; `walk.push`
    went from 175 words to 28). An `if` of a comparison (`lt` or `eq`) is lowered too: a join value set by both arms, the
    test and each arm a region that shares no span and no constant with another, and a failed check among the test's operands
    (constants, arguments, head and area loads) branches to the else arm where the walker takes it, while one anywhere else
    still ends the row. Node reads (`count`, `child`, `byte`, `at`, `handle`, `blueprint`) are ops with an inline fast path
    and a slow path after the stub that asks C's `serve` as the old emitter does; node-valued lets, arms and `eq` tests are
    lowered; a `bini` in a test routes its overflow to the else arm; a leaf row called is lowered as lets; and x2 to x5, x8
    and x9 (caller-saved) join x19 to x25, saved in frame slots around a slow path that has them live. `walk.seq` and
    `walk.args` now lower whole (a round of the counting loop takes 647 fewer instructions of about 30,500 in the bench
    of 20,000 and 40,000 rounds). Eval does not land. Every pass is linear in the ops (lowering returns
    ropes with a count and the kind of each value, a `let` is a cell per scope and place, a region tag is passed down, the
    last use of a value, the first access of a span and the first of two equal constants are cells keyed by the row's own
    ops, the plan is generated and the label positions are cells), so there is no limit on a row's length and a row of
    seventy lets or an `else if` ladder of ninety (one join value, set by every arm) is taken whole. The accessors of the
    emitter's records are `child` of a part named by a word (`op.spread` cost about 47,000 instructions a read, a `child`
    about 900): the seed builds in 34 G instructions where it took 77 G, and `ground/compiles-its-own.ck` 1.1 T where it
    took 2.1 T. The old emitter declines a row that holds a part it did not take (it wrote the marker `-1` as a word, and
    code of thirty-two nested lets crashed). A node read of a handle under a substrate checks the lane as the old emitter
    does, so a member of a later lane no longer reads a settled node of lane 0 it has not seen.
    The form leaves `form.took` and `form.fell` notes for each row it takes or declines, and `ground/rooms.ck` reads them,
    runs the walker, the form's code and the old emitter's (`(note form.old yes)`) over boundary indices and operators,
    runs the node reads also forced down their slow path (`(note form.slow yes)`), and pins which shapes the form takes.
  When the seed is lost or broken: every seed is in git, and `make header` with the previous one
  builds the current. With none that runs, the last commit whose C walker returns and restores a
  fail alone, with no seed (`4d7b155`), builds a seed from the nodes, and that seed builds the next.
- **A second writer makes a leaf from one template a node and no pass.** `form/baseline.aarch64.ck` holds the a64
  encoders and the layout of a leaf's code, `form/base.aarch64.ck` `base.floor`: every value lies in a frame slot of its own; constants,
  arguments, `let`, `if` with the status protocol, `seq`, calls of rows, the self tail call as a jump, and reads and
  writes of the head and of areas are written inline; any other operation on values is asked of the bootstrap
  through `serve`. A node it has no template for (`choice`, `all`, `first`, a row that searches, `native`) or a case past
  its frame (more than 32 lets, temporaries past the frame) is declined, with a `-1` in the words as the old emitter
  marks it, never made into code that is wrong. A `let` that rebinds a place in use keeps the old value in a
  temporary and puts it back after its body. The bootstrap's `serve` leaves the machine's `v` and `reason` as it found
  them: the leaf of `frame` reads `v` between its asks, and with the answer of the last ask left in `v` the leaf popped
  frames with another node's value (the answer line of `form/print.ck` was then not printed). `form/plain.ck` holds
  the baseline's `walk.restore` and `walk.ret` in their cells. Held: `ground/code-or-walker.ck` runs each shape, and the
  walker's own `walk.f`, `walk.most`, `walk.mark` and `walk.kept?` over boundary values, on the walker and on the
  baseline's code; `check-held-back` runs seven programs of returns, cuts, recovers and choices under the baseline's
  leaves. Wrapping and checked arithmetic (`add sub mul wadd wsub wmul band bor bxor shl shr div mod`), `lt` and `eq` of two values of one kind,
  and `handle` (the number a handle is) are stencils of a few words each, the rows of `emit.does`, over operands kept in frame slots; with them the seed was 87,342 bytes
  against 86,230 for the emitted one, an image of 2.3 MB is read in 1.4 s against 0.47 s (42 s before the stencils), and the bytes are the same.
  `all`, `choice` and the like are the optimizing compiler's.
- **Not built: what the next builder takes up.** Builder 129 (Cursor, 2026-12-08):
  `form/rooms-open.ck` owns that gap as Form (`nums.load-search`): parts name search-rows-not-built /
  arity-over-six / multi-span-area-access / form-fell-unmeasured; `rooms-open-emit` refuses with
  `refuse-not-yet`; `form.rooms-open` answers `rooms-open-gap-held`. Search multi-answer rows,
  arity past six, span area groups and a pinned form.fell are not written. Known by running:
  `ground/rooms-open-gap.ck` (18 meaning yeses). The seed is the baseline's and every run compiles the walker's leaves again at its start
  (about 2.4 s the first time, 10 ms from the image after); the rest of the plan of `.kit/compiler/brief.md` is not made.
  - The form takes every row of the walker's leaves and of the digest: over `walk.ret`, `walk.restore` and `digest.main` `form.fell` is 0 (13, 7 and 16 rows
    taken; before, 5, 6 and 12 of them fell to the old emitter). What it gained: a test of any value (a node that is not `no`, a number that
    answers), an `if`, an inlined row, arithmetic that can overflow and a store inside a test, each failed check going to the handler of the region it
    stands in (an arm has the handler of the region its `if` stands in); `lt`, `eq` and `need` where a value is wanted; the self tail call as a jump back
    to the head of its row, at the top of a row and where a row is lowered in place, with what is made before the loop kept live to the jump back and the
    status looked at before each round; a call of a row that is not lowered in place (a body past 299 nodes, a recursion that is not a tail call),
    arguments through six frame slots and live caller-saved registers kept around it; a value past the thirteen registers in a slot under the frame for
    its whole life (the furthest last use goes there, up to 4,095 slots, more is a fault); a number where a node is wanted and a node where a number is
    wanted, asked of the bootstrap; the arms of an `if` brought to one kind. Held by `ground/rooms.ck` (`flows`): 28 shapes of these over 169 pairs of
    values each, the walker against the form's code, and that the form takes every one; the shapes were first run against the old emitter's code too.
    Three mistakes the shapes found while this was written: an `eq` wanted as a value answered `no` for an operand that is nothing; an id of a value
    must be its place among the ops, and a jump back that left a place out broke every op after it; the answer of a call was moved into x2 before the
    callee's status was read from it (found by the hoisting part of `rooms`, which lets no decline pass).
    Not built: `all`, `choice`, `first`, `some` and rows that search or answer more than once; a row of more than six arguments; an area access whose
    group cannot be one span. Five of the 75 older shapes of `rooms` still fall (one more is taken since a store that moves an area's bounds splits a group and no longer declines the row); `form.falls` says why each does, and they were not looked at.
    A call that fails inside a test declines the leaf where the walker takes the other arm (the callee's status does not tell a fail from a decline),
    so the answer comes from the walker. `form.fell` over the whole catalogue and the compiler's own source is not measured and no check pins it;
    `form.old` and the old emitter's node templates (`emit.*`) stand. A row that cannot be written should be a fault of the compiler, not a fallback.
    Builder 178 (Cursor, 2026-12-08): `form/rooms-falls.ck` owns that gap as Form (`nums.load-search`):
    parts name older-shapes-still-fall / falls-not-looked-at / fail-inside-test-declines /
    unwritable-row-not-fault; `rooms-falls-emit` refuses with `refuse-not-yet`;
    `form.rooms-falls` answers `rooms-falls-gap-held`. Look at form.falls, fail-inside-test
    as walker, and unwritable-row-as-fault are not written. Known by running:
    `ground/rooms-falls-gap.ck` (17 meaning yeses).
    Builder 180 (Cursor, 2026-12-08): `form/form-old.ck` owns that gap as Form (`nums.load-search`):
    parts name form-old-still-stands / old-emitter-templates-stand /
    emit-star-node-templates-remain / form-old-note-path-open; `form-old-emit` refuses with
    `refuse-not-yet`; `form.form-old` answers `form-old-gap-held`. Retire form.old, drop
    emit.* templates, and form-only lowering are not written. Known by running:
    `ground/form-old-gap.ck` (17 meaning yeses).    Builder 410 (Cursor, 2026-12-08): `form/compiler-brief.ck` owns that gap as Form (`nums.load-search`):
    parts name brief-plan-rest-unmade / seed-recompile-leaves-each-start / cold-first-compile-2-4s / warm-image-after-10ms; `compiler-brief-emit` refuses with `refuse-not-yet`;
    `form.compiler-brief` answers `compiler-brief-gap-held`. Lifting the rest of the compiler brief plan and keeping seed leaves across starts beyond the rooms-open hold into Form is not written. Known by running:
    `ground/compiler-brief-gap.ck` (17 meaning yeses).

  - Cost, by `make bench` (the method and why each part of it is there stand at the target): a round of the counting loop takes 7,438
    instructions and a call of `fib` 8,496, where the tree before the wider form takes 8,028 and 9,250 by the same bench, and the wider form
    at first 8,267 and 9,486: its row of `walk.ret` was 3% worse code than the old emitter's (with that row alone left to the old emitter the
    numbers were 8,034 and 9,250). Why: every `walk.f p field` was an addition checked for overflow and an access checked alone, about 21
    instructions, because the field is an argument of the row lowered in place and not a literal the span takes as an offset. Now a literal
    argument of a row lowered in place is put in its body (`form.put`; not in a row that loops, whose arguments move, nor one the body binds
    again), and the accesses of one area off one index are a group for each stretch between stores that move an area's bounds (the count of
    such stores before an op is part of the group's key), where one such store between two accesses declined the whole row. The return's leaf
    is 15 KB where it was 18 KB. The allocator puts only join values in slots there, each one store and one load a pass. The machine's own
    count is 20 steps a round and 22 a call: those are the C walker's steps that a compiled `eval` removes.
    Numbers of a round stated before this bench (7,100, 6,761, 6,470, 8,340 against 8,584) were differences over 20,000 rounds, where the count
    of one run moves by up to 3 million instructions from one time to the next, 150 a round: they are not held by it, nor is the C walker's 4,420.
    A cold start (`ground/add.ck` with an empty image folder, `/usr/bin/time -l`) takes 30.8 G instructions where the compiler before the wider
    form took 48.1 G and the wider form at first 62.8 G. Four things brought it down, each found by looking from outside (`region/profile.ck` on the
    compile, and a `lazy` bound from outside over `form.reg-of` and `emit.slot` that counts and hands on with `base`): the allocator kept its live
    values as a list and searched it for every operand, a list that reaches 36 with values in slots, and now keeps the busy registers as one number,
    each value's place in a cell and what a place lets go at an op in a cell under that op (the three leaves are the same bytes); `emit.slot`, the
    row an entry names, was a search of the rows at every node and is now a note under the rows and the entry (a `hold` there is put back by the
    fail of the test it stands in, so it kept almost nothing: 3,701 of 4,690 lookups searched again); and `form/walk.ck` compiles the return before
    the restore, since the return's leaf is what the walker spends its steps in (the restore after it costs 2.3 G where it costs 6.2 G first, the
    digest 16.4 G where it costs 49 G on the seed's return); and a row is lowered in place up to 299 nodes, not 699: the digest's leaf is 28 KB
    where it was 37 KB and compiles in 35 G on the seed's return where it took 50 G, the return's leaf is the same bytes, and by the bench neither
    the loop nor `fib` is slower (99 is: 8,430 and 9,686). What a step costs here, measured as N against 2N rounds of a loop: an addition 2,154
    instructions on the compiled return and 6,398 on the seed's, a call of a recipe 4,297 and 11,381, a cell read under a joined key 8,220 and
    20,425, one item of a search by `choice` over a list about 4,400 and 14,000. The compile is still walked: the return's leaf takes 19 G on the
    seed's return, about a million instructions for each byte of code it makes. `check-header` plants its change of the baseline in the `mul` row (the operands of `smulh` exchanged), which the seed
    and the form's leaf both hold; the access check it changed before is in no row the form's leaf uses, so the leaf did not move and the check failed.
    Builder 182 (Cursor, 2026-12-08): `form/compile-walked.ck` owns that gap as Form (`nums.load-search`):
    parts name compile-still-walked / return-leaf-still-walked /
    million-instr-per-code-byte / form-compile-not-as-code; `compile-walked-emit` refuses with
    `refuse-not-yet`; `form.compile-walked` answers `compile-walked-gap-held`. Compile form as
    code, pin compile-byte cost, and lower return-leaf walk are not written. Known by running:
    `ground/compile-walked-gap.ck` (17 meaning yeses).    Builder 412 (Cursor, 2026-12-08): `form/bench-hold.ck` owns that gap as Form (`nums.load-search`):
    parts name round-counts-unheld / walker-c-count-unpinned / header-plant-misses-leaf / step-cost-rows-missing; `bench-hold-emit` refuses with `refuse-not-yet`;
    `form.bench-hold` answers `bench-hold-gap-held`. Pinning round counts, the C walker step count, a header plant that moves the form leaf, and step-cost rows beyond the compile-walked hold into Form is not written. Known by running:
    `ground/bench-hold-gap.ck` (17 meaning yeses).

  - Seeing the compiler: a diagnostic is a `lazy` bound from outside over one of the compiler's recipes after its file is read, which notes what
    it counts and hands the node on with `(base $0)`; the notes are read when the compile is done, and nothing is built or patched. It sees the
    calls of the recipe from other recipes and not the recipe's calls of itself, so it goes over a recipe that is called once a step
    (`form.reg-of` gave the allocator's steps and the length of its list, `emit.slot` the lookups); an argument is read with `(up (child $0 i))`;
    of two such bindings the first does not see the second beneath its `base`. `region/profile.ck`, run with `region/all.ck` as its start so that
    it is entered from an image, gives about ten looks a second on a compile, enough to name the recipes most time is spent in.
    Builder 184 (Cursor, 2026-12-08): `form/see-compiler.ck` owns that gap as Form (`nums.load-search`):
    parts name lazy-misses-self-calls / first-binding-hides-second /
    profile-looks-sparse / lazy-after-file-only; `see-compiler-emit` refuses with
    `refuse-not-yet`; `form.see-compiler` answers `see-compiler-gap-held`. See self-calls,
    nested lazy bindings, and denser profile looks are not written. Known by running:
    `ground/see-compiler-gap.ck` (17 meaning yeses).
    What the form took and what fell are rows: `(held form.falls)` is a list, newest first, of a row for each row of a leaf the form was asked
    for, the entry it is bound to and, when it fell, the cause: the innermost node the lowering could not take (`form.whynot`, the first noted
    since the row began), or an entry that says the row searches (`form.y-searches`), answers more than once (`form.y-many`), has more than
    six arguments (`form.y-arguments`) or holds accesses that are not one span (`form.y-span`); a cause is an entry and not a text, since the
    compiler's nodes go into images that hold no text (`ground/nums-resolved.ck` told it). They are notes, so they lie in the region's cells with the node that wrote them, are read in the run or asked from outside through
    `region/ask.ck`, and a fail does not take them back. They found in two runs why the literal arguments made ten rows fall: the cause was
    the node `(arg)`, since `emit.moved-in` builds an argument again and `emit.argn` of 0 is not the argument 0 the reader makes; and then,
    for `walk.ret` alone, accesses that are not one span. Not built: a reader of these rows in a region that is kept after its run (the cells
    of another region are not read by `region/region.ck`); the entries into a leaf, its declines and their causes while it runs, which need
    fields in the record of born code and a count where C calls it; no check pins that nothing falls over the catalogue.
    Builder 135 (Cursor, 2026-12-08): `form/falls-kept.ck` owns that gap as Form (`nums.load-search`):
    parts name kept-region-falls-unread / leaf-decline-causes-missing / born-code-fields-missing /
    catalogue-fell-unpinned; `falls-kept-emit` refuses with `refuse-not-yet`; `form.falls-kept`
    answers `falls-kept-gap-held`. A kept-region falls reader, leaf decline cause fields and a
    catalogue fell pin are not written. Known by running: `ground/falls-kept-gap.ck` (17 meaning yeses).    Builder 414 (Cursor, 2026-12-08): `form/falls-arg.ck` owns that gap as Form (`nums.load-search`):
    parts name emit-moved-in-rebuilds-arg / emit-argn-zero-mismatch / walk-ret-span-falls / literal-args-ten-fall; `falls-arg-emit` refuses with `refuse-not-yet`;
    `form.falls-arg` answers `falls-arg-gap-held`. Closing emit.moved-in arg rebuild, emit.argn 0 mismatch, and walk.ret non-span access falls beyond the see-compiler hold into Form is not written. Known by running:
    `ground/falls-arg-gap.ck` (17 meaning yeses).

  - `eval` is not compiled: the walker's steps and the C around the returns are a large part of a round of the counting loop (20 steps of the C walker in its 7,438 instructions). `ck.c` is 2,098 lines; the C that the compiled walker will replace is not removed.
    Builder 136 (Cursor, 2026-12-08): `form/eval-compiled.ck` owns that gap as Form (`nums.load-search`):
    parts name eval-not-compiled / walker-steps-still-c / returns-c-overhead /
    compiled-walker-c-not-removed; `eval-compiled-emit` refuses with `refuse-not-yet`;
    `form.eval-compiled` answers `eval-compiled-gap-held`. Compiled eval, walker C replacement
    and removal of the eval C path are not written. Known by running: `ground/eval-compiled-gap.ck`
    (17 meaning yeses).
  - The start is not made by the seed-run port, which walks with the seed's own leaves, right and a few times slower. A member of a substrate makes or enters
    the start and joins after it.
    Builder 137 (Cursor, 2026-12-08): `form/seed-run-start.ck` owns that gap as Form (`nums.load-search`):
    parts name start-not-seed-run-port / seed-leaves-walk-slower / substrate-member-joins-after;
    `seed-run-start-emit` refuses with `refuse-not-yet`; `form.seed-run-start` answers
    `seed-run-start-gap-held`. Seed-run making the start, seed leaves at speed and substrate start
    join are not written. Known by running: `ground/seed-run-start-gap.ck` (16 meaning yeses).
  - `region/leaves.ck`, a program in Form, compares the walker's two leaves, the seed's and the one the run holds, with nothing added to the bootstrap. It runs a program
    with `add` and `fail` bound to a sampler. At each addition (before it and after it has its answer) and each fail, the sampler copies the head, the substrate's head and
    every area but the stack, each up to its count and some way on, into two private maps, and then walks both copies down: the return of the frame the head names, on
    one copy by the seed's leaf and on the other by the held one, until no frame is left, then the restore of each choice from the newest to the oldest with the returns
    under it again. After each call the two answers and every byte copied must be the same; a difference is named by the area, the record and the place in it. The host is
    asked through rows that exist: `host` by name with no choice open (`dlsym`, `mmap`), and under a choice `native` on two leaves of a few AArch64 words that call an
    address, one of them with the copy as the region and a stack inside the copy, since a leaf measures its stack against the region it is given. `check-held-back` runs it
    over seven programs (`recursion`: 128 states, 5,730 returns and 128 restores; `held-back`: 128 states, 8,584 returns and 416 restores; `cut-through`,
    `recover-through-all`, `choice-reentered`, `exhausted`, `need-moves-on`) and against a seed written by a changed writer, which it tells at a return. How it differs from
    the C tool it replaces, plainly: the states are those at the sampled operations, at most 128 a program, walked down from there, and not every return and restore as the
    run makes it; a copy is taken area by area while the walker stands in one sequence of the sampler, so the sampler's own top frames stand in it as they were at each
    copy; only the answer of a leaf is compared, a leaf that declines is told as a difference. Not built: the two calling leaves for x86-64, and the host's constants as
    rows (the default handle of `dlsym` and the flags of a private map are macOS's, written as named parts of the program), so the comparison runs on macOS on AArch64
    and says so elsewhere; a row of the host that copies several spans in one call, which would make a copy one state exactly.
    Builder 132 (Cursor, 2026-12-08): `form/held-leaves.ck` owns that gap as Form (`nums.load-search`):
    parts name x86-calling-leaves-missing / host-constants-not-rows / compare-macos-aarch64-only /
    multi-span-copy-missing; `held-leaves-emit` refuses with `refuse-not-yet`; `form.held-leaves`
    answers `held-leaves-gap-held`. X86 call leaves, host constants as rows and a portable leaf
    compare are not written. Known by running: `ground/held-leaves-gap.ck` (17 meaning yeses).    Builder 416 (Cursor, 2026-12-08): `form/sample-128.ck` owns that gap as Form (`nums.load-search`):
    parts name sample-states-cap-128 / not-every-return-restore / sampler-frames-in-copy / answer-only-leaf-compare; `sample-128-emit` refuses with `refuse-not-yet`;
    `form.sample-128` answers `sample-128-gap-held`. Sampling every return and restore, copying without sampler top frames, and comparing declines apart from answers beyond the held-leaves hold into Form is not written. Known by running:
    `ground/sample-128-gap.ck` (17 meaning yeses).

  - The baseline's `eq` of two values of different kinds, and `handle` of a value that is not a node, are asked of the bootstrap and decline there; two planted changes to those
    gates are not told by `code-or-walker` (they decline either way), and removing the guard after a head store is not either.
    Builder 138 (Cursor, 2026-12-08): `form/eq-handle.ck` owns that gap as Form (`nums.load-search`):
    parts name cross-kind-eq-bootstrap / non-node-handle-bootstrap / planted-gates-untold /
    head-store-guard-untested; `eq-handle-emit` refuses with `refuse-not-yet`; `form.eq-handle`
    answers `eq-handle-gap-held`. Telling cross-kind eq and non-node handle through code-or-walker
    and testing the head-store guard are not written. Known by running: `ground/eq-handle-gap.ck`
    (17 meaning yeses).
  - The seed's nodes are not instances of declared blueprints: `ice/seed.ck` is one list of the layout version, the layout facts (a list of integer nodes read by
    position: `[#4 e806]` is the integer 1768, not a byte string) and rows `(cell leaf)` read by position; `sow` reads them by place, and `region/rest.ck` is told
    the facts by position. To make them named: declare `seed`, a fact (name and number) and a leaf (cell and code) as blueprints with their parts in `region/layout.ck`, have
    `form/seed.ck` build instances, have `sow` and `seed_node` test the blueprint in place of `list` (the places of the parts stay 0, 1, 2..), change what `region/rest.ck`
    reads, and check at the build that every node of the seed has a declared blueprint and parts of the kinds it says, with a planted node of an undeclared blueprint and a fact
    stored as bytes that make the build fail. It is the first user of the meta blueprint of `spec/kinds.md`; none of it is built.
    Builder 134 (Cursor, 2026-12-08): `form/seed-meta.ck` owns that gap as Form (`nums.load-search`):
    parts name seed-not-declared-blueprints / sow-reads-by-place / rest-facts-by-position /
    meta-blueprint-unused; `seed-meta-emit` refuses with `refuse-not-yet`; `form.seed-meta`
    answers `seed-meta-gap-held`. Declared seed blueprints, sow blueprint tests and build kind
    checks are not written. Known by running: `ground/seed-meta-gap.ck` (17 meaning yeses).
  - `lens/words.ck` of main lost the baseline's words once (a3a452d); a merge of it in text (`./ck text lens/to-words.ck`, `git merge-file`, `lens/to-nodes.ck`) keeps them.
- **SHA-256 of an id runs in Form the seed carries; the C has none.** `form/digest.ck` compiles the
  hash by `emit.floor` into the cell of `id`. The message lies in the text (the C copies one that
  lies elsewhere), the leaf is given its place, its length and a scratch of 480 bytes there, does
  the blocks, the padding and the length itself, and leaves the digest first in the scratch.
  The walked `sha.of` in `form/sha256.ck` is its reference: `ground/encoding-in-form.ck` makes 42 byte
  leaves of 0 to 65,537 bytes (messages of 33 to 65,570, around every padding edge, the second
  tail block and the carries of the length field) and has the operation `id` and the walked Form
  answer alike. Planted in the leaf, each made cases differ: a wrong rotation, the pad edge one
  early (the messages of 55 and 119 bytes alone), the length taken as half, a pad byte of 129, a
  changed start value. `form/seed.ck` steps each file that holds a cell, so what a file holds stands (a step seen from behind a choice, as `outcome` does, gives every hold back and the seed would be the one the process started with), and a leaf of the seed that does not compile (planted in `walk.restore` and in the digest) stops the build with nothing written, and a
  seed without the cell or with a leaf that does not run is refused at the first id with a plain
  line. The leaf takes about 40,000 instructions a block where the C took about 1,300
  (`/usr/bin/time -l`): a cold start of the numeric port, which makes the ids of the catalogue and of
  what it answers, takes 3.0 G where it took 1.4 G (0.10 s against 0.06 s) with the same replies;
  entered from its image, where the ids are kept, 307 M against 303 M. Making a node needs no id.
  Where no seed runs, the last commit that hashes in C (`5d30285`) builds one.
- **A node's parts are read by instructions, and code checks at entry what it assumed.** `count`,
  `byte`, `child`, `blueprint`, `leaf`, `handle` and `at` compile to reads of the node's record
  (`at` of a handle of the process's own lane, in any lane), and any case they do not take calls
  `serve` as before; `handle` keeps what `adopt` asks of it in
  two words of the machine (layout 29), not in C. A leaf's first word branches to a check that
  declines, so the walker answers, while a binding from outside or of the program's own sits on an
  operation the leaf runs, or a definition it carries is bound to another recipe than the one it
  was compiled from or by a binding made since, or the leaf carries definitions and runs in another
  process than the one that made it, or is itself bound from outside; calls inside the leaf go past
  it. The emitter compiled by itself writes the same leaves as walked (`ground/compiles-its-own.ck`),
  measured once at 2.4 s against 8.5 s for the definitions it does not compile. `ground/code-on-nodes.ck` binds `count` and
  a callee inside a run, under a fail and kept, and from outside, bound and taken away, while two
  compiled definitions and a leaf run by `native` are live: every answer is the walker's, and the
  emitter with either check taken out made cases differ. The check costs about 90 instructions at
  each entry of the printer; node reads and `handle` took the printer from 152 M to 123 M on 3,000
  numbers.
- **Another process's region is read in Form, and the C that read it is gone.** Entry 97,
  `look`, and the host's `watch` left the bootstrap; `region/far.ck` maps the region by the
  host's rows that `share/share.ck` holds and reads it with the load leaf, which runs under an
  open choice where a host call may not. Before the C went, both read a finished run's region
  at 24 offsets (page edges, its last bytes, one past, -1) and 12 lengths: the 288 answers were
  the same, `range` included, and three objects that are no region (none, 100 bytes, 64 KiB of
  zeros) were refused with `no-region` by both; `region/watch.ck` showed a lens run's region,
  148 lines with every binding, the same bytes through both, in 3.4 s where `look` took 2.1 s.
  `make check-live` reads its live region from outside and holds the magic, the size read two
  ways, the last word, an empty read, three reads past an edge and a name that is no region; a
  byte mask, a shift and a bound planted in the package each made it fail. A region of another
  layout version is refused, where `look` read it as this one.
- **Emitted code is the walker or faster, never different.** It answers a number or a node, or declines. For
  an entry it is a faster form of the entry's own binding, used wherever the recipe would run,
  and it steps aside while something from outside watches an operation it replaced.
  Twenty-nine recipes over numbers, eighty over nodes, thirty-six that test, fail and choose,
  thirty-three that search and twenty-five that search other definitions end the same both
  ways; forty-six faults planted in the emitter and the bootstrap turned that red.
  Definitions that call each other are compiled into one leaf, and a recursion written as a loop
  runs as one: thirty million rounds, each calling a second definition, in 0.4 s.
- **A small callee is emitted in place, and stays a row.** A call by name of a definition the leaf
  carries, of at most six arguments and a body under 64 nodes with no search, no `self`, no recipe
  and no store, is emitted where it is called, up to four deep: each argument kept at a place
  free there, in the kind the callee's row wants, and the callee's body with its places moved
  past the caller's. The callee keeps its row, so the entry check sees a swap of it and the
  caller declines. A call of a definition by itself in last place is a loop: the arguments are
  kept in their places and the code branches back past the start, where the start's check of how
  many arguments came is kept by taking the loop only with as many as the body reads. Where
  registers run out, a part is emitted at the first register with the ones below it kept in free
  places, so a let may take any of 32 places and an `if` deep in a call's arguments compiles; a
  row's `gives` is settled a second time from a number, so a self recursion does not stay a node.
  `ground/code-or-walker.ck` holds these against the walker (lets at places 31 and 32, a
  condition as a sixth argument two calls deep, inlined callees given a node, text, a failing
  and a missing argument, a self loop given too few), and `ground/code-on-nodes.ck` swaps an
  inlined callee under a failing choice and from outside; places moved one too far, a spill that
  does not restore, a loop keeping its arguments in the wrong places, the callee checks taken out,
  arguments not converted to the wanted kind and the loop taken with too few arguments, each
  planted, made them fail. It costs code: the store's find is a leaf of 9,785 instructions where it
  was 6,381, and the make 16,945 where it was 10,240. A find of a 32-byte leaf called 20,000 and
  40,000 times from walked code took 6,000 to 7,200 instructions each against 9,100 to 9,400
  before, where the C's make takes about 1,000 (runs vary); most of what is left is the walker's
  call of code, the entry check and the hash, whose loop takes about 47 instructions a byte.
- **Code works on nodes by asking the bootstrap.** One address in the region does any operation
  on values in hand, under the contract by which code itself is called, so emitted code reads
  and builds nodes and the store stays the bootstrap's. A node it names is named by its id, not
  by where one run keeps it. Counting the lens's own definition as a
  tree, 5,711 nodes, three hundred times took 0.67 s on the walker and 0.04 s compiled; a chain
  of a million pairs was built and summed in 0.13 s against 0.53 s.
- **A search inside a definition runs as loops.** An `all` or a `first` over ranges, choices,
  tests and operations on their answers is compiled: the primes below 3,000 by trial division
  and the pairs below 400 were counted in 79 ms on the walker and 2 ms compiled. A definition
  that answers more than once hands each answer to the search that called it, so a search
  crosses definitions: one that calls itself handed up all 5,711 nodes of the lens's definition.
- **The emitter compiles part of the system, itself included, and is faster for it.** Of the 377
  definitions the repository's modules bind it compiles 207, each the same alone and after all
  the others. Having compiled 95 of its own 149, it compiles the other 228 again on that code:
  every leaf byte for byte what it wrote walked, in 0.5 s where walked took 2.1 s. The reader of
  the print written in form read the lens's 19,780 bytes in 20 ms on the walker and in 7 ms
  after.
- **A run makes itself faster, or is made faster.** A watcher in form compiles a recipe at its
  hundredth call. From a second process, a program in form looked at a recursion that takes
  14.3 s, found the recipe it was in, and asked the run to compile it: it ended at 1.3 s.

**Seeing**

- **The region describes itself.** The layout of its records is a node; the C header is made from
  it. Programs in form show their own region or another's, with bindings in words and names.
- **The framebuffer is a profiler.** Looked at once a millisecond, a run says which recipes it is
  in. That found the walker scanning every enclosing `all`'s answers at the end of each small
  one; gathering only its own took the lens's showing of itself from 0.28 s to 0.09 s.
- **Being seen costs little.** Registers and writers kept in the region cost about a quarter of
  the walker's speed; being recorded every millisecond, up to about 4%.
- **One allowance covers the runtime's memory.** The framebuffer tables draw from a common
  pool sized from available host memory. The layout does not follow it: each area reserves the
  range `region/layout.ck` gives it, the same in every process, and the allowance is a word of
  its own. The stack and executable pages count toward it.
  The live run under `make check` recovers from a room request beyond its 32 MiB allowance
  and finishes with the expected answer. Ordinary runs use anonymous shared memory. A named
  run can be read after exit. See [the framebuffer](spec/framebuffer.md#the-region).
- **A store bounded by what is live.** A run gives back, as it goes, the nodes that nothing it
  holds can reach: between two steps of the program's own run, each time the nodes have doubled,
  what the machine, a frame, a link, an activation, a binding, a cell or its key, born code, a
  call held back, a room, a file read or an id does not reach is given back as a fail gives back,
  the rest moves down, and all the run holds is forwarded
  ([core operations](spec/core-operations.md), What is live). With a choice open it does so above
  the newest choice's mark, and the trail and the open choices are forwarded too; a member of a
  substrate gives back only so. The start's nodes lie under a floor
  and stay. `handle` lifts the floor above its node, so a handle kept as a number names the same
  node after, and such a run gives back only above its highest handle. Known by running:
  `ground/store-bounded.ck` under `make check-native` with 64 MiB counts 1,500,000 rounds, answers
  what the short count's rule gives, and finds the nodes in use within twice what stood before the
  count, with a binding, a recursion 200 frames deep, a cell and a note under keys made again, a
  handle as a number, an id and a recovered fault unchanged through it. Under each of three
  alternatives of an `all` it loops 150,000 rounds with the nodes within twice what stood when
  that alternative began, keeping what it bound before, and a cell written under a choice that
  then fails has its earlier value back; that holds with the stack limit of 8 MiB and with that
  of 64 MiB that `make` sets, which takes half of the 64 MiB. The engine before this (d25995b9)
  answers no to that bound with the first and is the fault `full` with `children` with the
  second. Under a choice only what lies above the newest mark can go, and what lies below it
  stays until the choice closes: those two run before the program's counts, since an `all`
  opened after them, with what they left below its mark, was the fault `full` with `nodes`
  under make's stack. A step inside a `tuple` has its mark a few nodes down, so the
  store waits for a step where at least half of what lies above the floor lies above the newest
  mark, and a doubling is not spent on a giving back that frees nothing. An executable built from
  the commit before, run by hand on the same file: with 64 MiB it ends as `fault (full by-content)`
  at 1,048,788 nodes, and with 2 GiB it answers the same fifteen and no to the two that bound the
  store, with 2,785,840 nodes in use where this engine ends with 163,122 and held 316,260 at most.
  `CK_LIVE` sets how often the run gives back: `CK_LIVE=16` at every sixteenth of growth, where
  the nodes move far more often and a holder the forwarding misses shows at once, and `CK_LIVE=0`
  never. `make ground-together`, under `make check-deep`, runs the program of each ground
  expectation alone at both settings and holds that each answers byte for byte the same; one that
  waits for a second process is left apart (`LIVE_APART`). By hand, once, the `ground/*.ck` of
  the tree that end without a second process (all but six) were run so, on the tree before the
  mend of the code born inside a nested walk: all but `ground/rooms.ck` and `ground/native-add.ck`
  agreed, and those two agree, cold and warm, on this tree. What is still open is under "Not there".
    Builder 458 (Cursor, 2026-12-08): `form/seeing.ck` owns that gap as Form (`nums.load-search`):
    parts name region-describes-itself / framebuffer-as-profiler / being-seen-costs-little / layout-does-not-follow-allowance; `seeing-emit` refuses with `refuse-not-yet`;
    `form.seeing` answers `seeing-gap-held`. Keeping region self-description, framebuffer profiling, low-cost seeing, and layout following the common allowance for Seeing into Form is not written. Known by running:
    `ground/seeing-gap.ck` (17 meaning yeses).
    Builder 460 (Cursor, 2026-12-08): `form/seeing-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name one-allowance-covers-runtime / stack-executable-count-toward / live-check-recovers-32mib / named-run-readable-after-exit; `seeing-rest-emit` refuses with `refuse-not-yet`;
    `form.seeing-rest` answers `seeing-rest-gap-held`. Pinning one allowance over runtime memory, counting stack and executable toward it, live check recovery past 32 MiB, and named-run readability after exit beyond the seeing hold into Form is not written. Known by running:
    `ground/seeing-rest-gap.ck` (17 meaning yeses).

**Writing**

- **The lens reads its own definition.** It shows and reads back every stored node file under the tree,
  including their names, byte for byte: `make ground-files` deals the files the tree holds into eight parts and
  runs `ground/lens-round-trip.ck` over each, once with the bootstrap's reader and once with the reader in form. Text it cannot read is a fault
  that names what and where.
- **Names lie beside the nodes.** Arguments are numbers in a node and names in records stored after
  the node's in its file. Every module and ground program was named; naming changed no node. A sign stands
  between two: `(n < 2)`.
- **Objects.** Two parents that share an ancestor are one shape; super moves the view; a slot
  outside the view is refused; a cell is seen through an interface it fits by structure.
    Builder 462 (Cursor, 2026-12-08): `form/writing.ck` owns that gap as Form (`nums.load-search`):
    parts name lens-reads-own-definition / names-lie-beside-nodes / objects-share-ancestor-shape / slot-outside-view-refused; `writing-emit` refuses with `refuse-not-yet`;
    `form.writing` answers `writing-gap-held`. Keeping lens round-trip of its own definition, names beside nodes, shared-ancestor object shapes, and refused slots outside the view for Writing into Form is not written. Known by running:
    `ground/writing-gap.ck` (17 meaning yeses).

**Found by running real flows**, each older than the flow that found it: a lazy bound while an
operation's arguments were being evaluated was handed their answers (found by asking a running
program); `step` evaluated its node in the activation of whatever computed it (found by running
everything on the reader in form); the emitter trusted a recipe's own name where it did not mean
the recipe (found reading it back); a witness compared the walker with the walker because its
helper could not see the code (found by planting faults that nothing noticed); on frames a
return whose value was nothing answered yes, and a call's arguments lost what they changed,
because a list built with `all` drops a nothing and undoes what was done inside it (found by
running compiled code against frames all the way down); the answer's print, the trimming of a
kept folder and the leaving each put the machine's record back after a walk of their own, and
with it the count of code born, while the rows of code born in that walk stayed, so the next
leaf born was written over one of them (found by running `make check-native` again and again in
one folder of images, where a run ended with `the processor faulted outside any code a program
gave it`). The three places keep the count. Known by running: the case `born in the print` of
`make check-native` runs one start of one recipe three times in a folder of its own, with a
program that walks the recipe 2,000 steps and asks the digest of a file not seen before. The
second run enters the image, first bears the digest's leaf inside the print, bears the leaf of
`ice/ledger.ck` after it and calls the digest again while it trims the kept digests. In a copy
of the tree without the keeping that run ended, 3 times of 3, with `the cell of choice-point
holds no restore`, after its answer; with it each run ends with its answer. Both halves are
needed: with 10 steps no ledger is written, and without a new digest nothing is trimmed.
A compiled `all` whose item failed before a shift left the gathering open and lost its caller's
answer, with no fall counted (found because `make check-native` failed from its third run in one
pair of folders, once the walked ledger had made the compiler's `emit.check` code and the lean
code it wrote came out 16 bytes short). The rows of arithmetic both compilers fill (`emit.does`,
`form/baseline.aarch64.ck`) set the nothing bit for a shift out of range, a division by zero and
an overflow, also over a status that had already failed: 4 became 6. The loops, `all`, `choice`
and `first`, which compared the status with 4 and 8 exactly, took 6 for neither; they read the
failed bit and the cut bit now (`form/base.aarch64.ck`, eight places). And a root that ended with
6 was read by the bootstrap as declining (`landed` takes only 4 as failed) and walked again. Each
row now clears the bit when the failed bit stands (`bic x16, x16, x26, lsr #2`), so a failed status
stays 4: one instruction more in `add`, `sub`, `mul`, `shl` and `shr`, three fewer in `div` and
`mod`, which test both their cases in one chain of compares; the fuller compiler's lowering leaves
the guard out where it knows the status is clean. A recursive loop of those seven operations
run 20 million times retires 0.25% more instructions (58.32 G against 58.18 G, warm runs under
`/usr/bin/time -l`, 2026-12-10). The bootstrap still takes only 4: a root
that ends with 6 now is a writer that missed the guard, and a fall shows it where reading the bit
would hide it. The fuller compiler (`form/compile.aarch64.ck`) tested only the first answer of an
`if`'s condition, so `(if (choice no yes) 1 2)` gave 2 where the walker, whose `if` holds when some
answer of its condition is yes, gives 1 (found by wiring the cases of `ground/code-or-walker.ck`
through `compile` in place of the base writer: 12 of the 270 answers of one block differed). A
condition that answers more than once is tested as `(choice (seq (need c) yes) no)` now
(`emit.any-cond`), as the base writer does (`base.any`). Known by running:
`ground/code-or-walker.ck` binds a count of such an `all`, a caller of it, a `choice` whose first
option fails before a shift, roots #7830 to #7836 that fail before each of the seven operations on
values out of its range, and an `if` over a choice that `compile` gives code; it holds the walker's
answers, the code's equal to them, no fall, and both compiled. With the compile files of the tree
before these mends the comparison answers `no` where the root falls and where the `if` differs,
and `make check-native` passes run after run in one pair of folders.
    Builder 464 (Cursor, 2026-12-08): `form/writing-rest.ck` owns that gap as Form (`nums.load-search`):
    parts name lazy-bound-handed-answers / step-in-activation-of-computed / emitter-trusted-own-name / all-drops-nothing-undoes; `writing-rest-emit` refuses with `refuse-not-yet`;
    `form.writing-rest` answers `writing-rest-gap-held`. Pinning lazy-bound answer handoff, step-in-activation, emitter own-name trust, and all-drops-nothing undoes beyond the writing hold into Form is not written. Known by running:
    `ground/writing-rest-gap.ck` (17 meaning yeses).

- **A small model can continue from a tool result.** In `make check-image`, nine examples fit a
  categorical model. Its predictions select subtraction or comparison. A separate process reads
  the fitted model from the image and uses the actual answers to make the next prediction across
  eighteen calls. A sibling changed one learned continuation and observed the image comparison
  fail. The categorical model is separate from the fitted language model below.    Builder 466 (Cursor, 2026-12-08): `form/model-continue.ck` owns that gap as Form (`nums.load-search`):
    parts name small-model-continues-tool-result / categorical-check-image-nine / separate-process-reads-fitted / sibling-continuation-fails-compare; `model-continue-emit` refuses with `refuse-not-yet`;
    `form.model-continue` answers `model-continue-gap-held`. Keeping small-model continue-from-tool, categorical check-image nine, separate-process fitted reads, and sibling continuation fail-compare for that tip into Form is not written. Known by running:
    `ground/model-continue-gap.ck` (17 meaning yeses).

- **Local GGUF translation uses the 27B by default.** NUMS can follow a prior review into a separate delivery when the source, target, paragraph layout and complete focal turn match. On four fresh conversations both cells accepted all four direct 27B drafts. Three 3B drafts changed meaning. The route corrected two and released one venue error. With both cells’ findings it referred that draft and delivered the usable 27B wording. [Receipts and independent grades](spec/assisted-translation.md#following-a-review-across-separate-deliveries) · [Student training](spec/translation-distillation.md#second-translation-adapter)    Builder 468 (Cursor, 2026-12-08): `form/local-gguf.ck` owns that gap as Form (`nums.load-search`):
    parts name local-gguf-translation-defaults-27b / nums-follows-prior-review-delivery / four-fresh-both-cells-accept-27b / three-3b-changed-route-corrected; `local-gguf-emit` refuses with `refuse-not-yet`;
    `form.local-gguf` answers `local-gguf-gap-held`. Keeping local GGUF translation on the 27B by default, following a prior review into a separate delivery, and routing 3B meaning changes back to usable 27B wording for that tip into Form is not written. Known by running:
    `ground/local-gguf-gap.ck` (17 meaning yeses).

- **One numeric conversation can be rendered in two languages.** Five NUMS contexts restored all 1,081,344 encoder bytes for a three-turn conversation, a changed negation and three separate turns. Ten Indonesian and French decodes matched their reference tokens. Keeping turns separate recovered an omitted sentence. The document commands also rendered fresh Spanish dialogue and German prose. Speakers and event order survived, while modality and word choice drifted. [Natural-language translation through NUMS](spec/translation.md)    Builder 470 (Cursor, 2026-12-08): `form/two-langs.ck` owns that gap as Form (`nums.load-search`):
    parts name numeric-conversation-two-languages / five-contexts-restore-encoder-bytes / ten-id-fr-decodes-match-tokens / keep-turns-separate-recover-omitted; `two-langs-emit` refuses with `refuse-not-yet`;
    `form.two-langs` answers `two-langs-gap-held`. Keeping one numeric conversation renderable in two languages, restoring encoder bytes across five NUMS contexts, matching Indonesian and French decode tokens, and recovering omitted sentences by keeping turns separate for that tip into Form is not written. Known by running:
    `ground/two-langs-gap.ck` (17 meaning yeses).

- **Structured meanings can predict a Sanskrit embedding.** The local 3B supplied training vectors for 36 statements about giving fruit. A fitted encoder receiving only the giver, recipient and polarity retrieved all 24 withheld combinations in three Sanskrit word orders after training on two orders. In open text, the same GGUF matched only one of seven English queries to the intended romanized Sanskrit passage. [Inputs, controls and replay](spec/sanskrit-embeddings.md)    Builder 472 (Cursor, 2026-12-08): `form/sanskrit-embed.ck` owns that gap as Form (`nums.load-search`):
    parts name structured-meanings-predict-sanskrit-embed / local-3b-training-vectors-giving-fruit / fitted-encoder-retrieves-withheld-orders / open-text-gguf-one-of-seven-match; `sanskrit-embed-emit` refuses with `refuse-not-yet`;
    `form.sanskrit-embed` answers `sanskrit-embed-gap-held`. Keeping structured meanings predicting a Sanskrit embedding, fitting an encoder on giver/recipient/polarity that retrieves withheld orders, and pinning the open-text GGUF match limit for that tip into Form is not written. Known by running:
    `ground/sanskrit-embed-gap.ck` (17 meaning yeses).

- **Separate local readings can check a translated situation.** The 27B can describe each passage in isolation and question every grounded observation in both directions. A controlled refusal reversal was detected. A genuine 3B venue error still passed this bilingual check. [Method and limits](spec/assisted-translation.md#checking-the-practical-meaning-of-each-turn) The optional [cross-turn reader](spec/assisted-translation.md#following-a-person-or-object-across-turns) grounded a changed recipient in two turns and withheld the unresolved 27B fallback. The offline verifier identifies the exact receipt bytes and returns the provider and output digest for a reproduced decision, including a hold.    Builder 474 (Cursor, 2026-12-08): `form/sep-readings.ck` owns that gap as Form (`nums.load-search`):
    parts name separate-local-readings-check-translated / passage-isolation-observation-both-ways / controlled-refusal-reversal-detected / cross-turn-reader-offline-verifier-hold; `sep-readings-emit` refuses with `refuse-not-yet`;
    `form.sep-readings` answers `sep-readings-gap-held`. Keeping separate local readings that check a translated situation, detecting a controlled refusal reversal while a genuine 3B venue error can still pass the bilingual check, and pinning the cross-turn reader with offline verifier receipt digest for that tip into Form is not written. Known by running:
    `ground/sep-readings-gap.ck` (17 meaning yeses).

- **A local model can follow permitted graph links through NUMS.** On four fresh questions, the 27B answered two of three available facts by choosing links and three when supplied the full two-link neighborhood. Each answer cited a record. Both cells agreed that the fourth fact was unavailable. [Runnable path reader and model study](spec/semantic-discovery.md#local-27b-reading-through-the-nums-path-port)    Builder 476 (Cursor, 2026-12-08): `form/graph-links.ck` owns that gap as Form (`nums.load-search`):
    parts name local-model-follow-permitted-graph-links / four-fresh-questions-choose-links / full-two-link-neighborhood-three-facts / fourth-fact-unavailable-both-cells; `graph-links-emit` refuses with `refuse-not-yet`;
    `form.graph-links` answers `graph-links-gap-held`. Keeping a local model following permitted graph links through NUMS, answering from chosen links or a full two-link neighborhood with cited records, and pinning both cells' agreement that the fourth fact is unavailable for that tip into Form is not written. Known by running:
    `ground/graph-links-gap.ck` (17 meaning yeses).

- **Cross-language discovery can be replayed and challenged.** On 20 English, Indonesian and French queries, the local 3B supported 16 of 20 equivalent pairs and 42 of 60 distractors. Its complete set matched one reference set. The direct 27B matched 18 sets, with zero supported distractors. Combining the studies preserved 65 candidate-level disagreements. Comparative readings remain proposals. [Blind cases and replay](spec/semantic-discovery.md)    Builder 478 (Cursor, 2026-12-08): `form/cross-lang.ck` owns that gap as Form (`nums.load-search`):
    parts name cross-language-discovery-replay-challenge / local-3b-sixteen-of-twenty-equivalent-pairs / complete-set-matched-one-reference / combine-studies-sixty-five-disagreements; `cross-lang-emit` refuses with `refuse-not-yet`;
    `form.cross-lang` answers `cross-lang-gap-held`. Keeping cross-language discovery replayable and challengeable, pinning the local 3B sixteen-of-twenty equivalent pairs with a complete set matching one reference, and preserving sixty-five candidate-level disagreements from combining studies for that tip into Form is not written. Known by running:
    `ground/cross-lang-gap.ck` (17 meaning yeses).

- **Two voices can share an authored event and retain their own words.** In English and Indonesian accounts a cup passes from Rani to Mira. Reversing their roles changes the normalized relation. In the English account, a witnessed gesture and possible motives remain separately attributed. A local 3B greeting proposal replayed from its saved reply, and substituting a different relation failed verification. [Meaning and voice in NUMS](spec/semantic-meaning.md)    Builder 480 (Cursor, 2026-12-08): `form/two-voices.ck` owns that gap as Form (`nums.load-search`):
    parts name two-voices-share-authored-event / cup-passes-rani-to-mira-roles / witnessed-gesture-motives-attributed / local-3b-greeting-replay-verify; `two-voices-emit` refuses with `refuse-not-yet`;
    `form.two-voices` answers `two-voices-gap-held`. Keeping two voices sharing an authored event while retaining their own words, reversing roles to change the normalized relation with separately attributed gesture and motives, and pinning the local 3B greeting replay that fails under a substituted relation for that tip into Form is not written. Known by running:
    `ground/two-voices-gap.ck` (17 meaning yeses).

- **A Sanskrit word can run a contextual recipe.** An attributed turn supplies the speaker, addressee, place and local day. In a quotation with no assigned day, “tomorrow” retains its spelling and a missing-day reading. With the quoted speaker’s day supplied, the same word resolves to that day plus one. [Contextual Sanskrit recipes](spec/sanskrit-recipes.md)    Builder 482 (Cursor, 2026-12-08): `form/skt-recipe.ck` owns that gap as Form (`nums.load-search`):
    parts name sanskrit-word-runs-contextual-recipe / attributed-turn-speaker-addressee-place-day / tomorrow-missing-day-keeps-spelling / quoted-speaker-day-plus-one; `skt-recipe-emit` refuses with `refuse-not-yet`;
    `form.skt-recipe` answers `skt-recipe-gap-held`. Keeping a Sanskrit word running a contextual recipe from an attributed turn, pinning tomorrow's missing-day spelling reading, and resolving the same word to the quoted speaker's day plus one for that tip into Form is not written. Known by running:
    `ground/skt-recipe-gap.ck` (17 meaning yeses).

- **A bilingual reading can be shared under an exact grant.** English “We may share” gives four
  readings across group membership and modality. `ground/scoped-delivery.ck` selects the exclusive one and sends “Kami
  boleh berbagi” to an anonymous local stream. The same recipient and bytes under the other
  reading are declined. The ground also withdraws permission after queueing and compares the
  bytes left by complete, empty and partial writes. A sibling substituted a writer that claimed
  success without writing. The physical stream comparison caught it. [Scoped delivery](spec/core-operations.md#scoped-delivery)    Builder 484 (Cursor, 2026-12-08): `form/bilingual-grant.ck` owns that gap as Form (`nums.load-search`):
    parts name bilingual-reading-shared-exact-grant / we-may-share-four-readings / exclusive-kami-boleh-berbagi-stream / sibling-writer-claim-caught; `bilingual-grant-emit` refuses with `refuse-not-yet`;
    `form.bilingual-grant` answers `bilingual-grant-gap-held`. Keeping a bilingual reading shareable under an exact grant, selecting the exclusive We-may-share reading into Kami boleh berbagi on a local stream while declining the other reading, and pinning the physical stream comparison that catches a sibling writer claim for that tip into Form is not written. Known by running:
    `ground/bilingual-grant-gap.ck` (17 meaning yeses).

- **Two local roles can disagree and still exchange one authorized letter.** A listener proposes
  the inclusive reading of “We may share”. The speaker selects the exclusive reading. A refusal
  and an explicit silence retain both positions. Separate processes publish “Kami boleh berbagi”
  only after the owner grants that delivery and the listener invites it. A retry after a lost
  acknowledgment finds the same file. Eight sibling-run receivers racing for another occurrence
  produced one acceptance and seven replay receipts. This witnesses local process behavior.
  Two independently operated cells also exchanged different readings under fresh
  consent in each direction. A human account of trust or vitality would have to
  come from the person reporting it.
  [Local inbox and its boundaries](spec/core-operations.md#local-inbox)    Builder 486 (Cursor, 2026-12-08): `form/local-inbox.ck` owns that gap as Form (`nums.load-search`):
    parts name two-local-roles-disagree-authorized-letter / inclusive-listener-exclusive-speaker / publish-after-owner-grant-invite / race-one-accept-seven-replay; `local-inbox-emit` refuses with `refuse-not-yet`;
    `form.local-inbox` answers `local-inbox-gap-held`. Keeping two local roles able to disagree and still exchange one authorized letter, publishing only after owner grant and listener invite, and pinning the race that yields one acceptance and seven replay receipts with fresh consent each direction for that tip into Form is not written. Known by running:
    `ground/local-inbox-gap.ck` (17 meaning yeses).

- **A receiving broker can attest what arrived across machines.** A Linux guest signed its
  invitation using an independently enrolled listener key. A signed owner grant and listener
  invitation permitted publication of a 137-byte letter. The guest signed its observation of
  those bytes, and the macOS sender verified the 591-byte receipt against the original
  expectation. [Signed controls](spec/core-operations.md#signed-consent-controls) and
  [receipt verification](spec/mesh-receipts.md)    Builder 488 (Cursor, 2026-12-08): `form/recv-broker.ck` owns that gap as Form (`nums.load-search`):
    parts name receiving-broker-attest-across-machines / linux-guest-signed-invitation / signed-grant-137-byte-letter / macos-verified-591-byte-receipt; `recv-broker-emit` refuses with `refuse-not-yet`;
    `form.recv-broker` answers `recv-broker-gap-held`. Keeping a receiving broker able to attest what arrived across machines, pinning the Linux guest signed invitation with independent listener key and signed owner grant that publish a 137-byte letter, and verifying the 591-byte receipt against the original expectation for that tip into Form is not written. Known by running:
    `ground/recv-broker-gap.ck` (17 meaning yeses).

- **What a broker knows depends on which controls reached it.** A broker with a withdrawal
  refused a delivery that a disconnected peer still allowed. Retaining the highest observed time
  stopped a clock rollback at that broker. A separate witness that retained the latest control
  revisions also stopped a restored receiver from publishing under a superseded grant. A
  withdrawal still held only by its owner cannot inform the receiver or witness.
  [Time and control revisions](spec/mesh-receipts.md#independent-time-and-control-revisions)
    Builder 490 (Cursor, 2026-12-08): `form/broker-knows.ck` owns that gap as Form (`nums.load-search`):
    parts name broker-knows-depends-on-controls-reached / withdrawal-refused-disconnected-peer-delivery / highest-observed-time-stopped-rollback / witness-retained-latest-revisions-stopped-superseded; `broker-knows-emit` refuses with `refuse-not-yet`;
    `form.broker-knows` answers `broker-knows-gap-held`. Keeping what a broker knows dependent on which controls reached it, refusing a delivery after withdrawal while a disconnected peer still allows it, retaining the highest observed time to stop a clock rollback, and having a witness retain the latest control revisions so a restored receiver cannot publish under a superseded grant for that tip into Form is not written. Known by running:
    `ground/broker-knows-gap.ck` (17 meaning yeses).
- **Seed can train its own causal language model and generate with the saved weights.**
  Eighteen synthetic sentences trained a 15-token model. A new process generated the
  expected verb and an end token for all six withheld adjective and noun combinations.
  A separate scalar implementation matched every fitted weight. [Local language learning](spec/local-learning.md)
    Builder 492 (Cursor, 2026-12-08): `form/seed-train.ck` owns that gap as Form (`nums.load-search`):
    parts name seed-trains-own-causal-language-model / eighteen-sentences-trained-15-token-model / six-withheld-adj-noun-verb-end-token / scalar-implementation-matched-fitted-weights; `seed-train-emit` refuses with `refuse-not-yet`;
    `form.seed-train` answers `seed-train-gap-held`. Keeping Seed able to train its own causal language model and generate with the saved weights, training a 15-token model from eighteen synthetic sentences, generating the expected verb and end token for all six withheld adjective and noun combinations, and matching every fitted weight with a separate scalar implementation for that tip into Form is not written. Known by running:
    `ground/seed-train-gap.ck` (17 meaning yeses).
- **A resident 3B model consumed the result of a Form recipe.** Changing the subtraction
  result from token 20 to 22 changed the next prediction from 14 to 56012. A separate
  local decoder reproduced both. It runs on this tree's `seed-run`, its image opened at this tree's region
  places, from the manifest and GGUF kept in the local model cache.
  [Resident inference](spec/resident-inference.md)
    Builder 494 (Cursor, 2026-12-08): `form/recipe-consume.ck` owns that gap as Form (`nums.load-search`):
    parts name resident-3b-consumed-form-recipe-result / subtraction-token-20-to-22-changed-prediction / prediction-14-to-56012 / local-decoder-reproduced-seed-run-gguf; `recipe-consume-emit` refuses with `refuse-not-yet`;
    `form.recipe-consume` answers `recipe-consume-gap-held`. Keeping a resident 3B model able to consume the result of a Form recipe, changing the subtraction result from token 20 to 22 so the next prediction moves from 14 to 56012, and having a separate local decoder reproduce both on this tree's seed-run from the manifest and GGUF in the local model cache for that tip into Form is not written. Known by running:
    `ground/recipe-consume-gap.ck` (17 meaning yeses).
- **The resident 3B model reads texts and gives back its final state.** Eight texts, tokenized in Form, are fed one
  position a turn to the eight streams of the worker; on the last turn each stream's next token and its 3,072 values of
  the normed final state come back as nodes. Each text's next token is llama.cpp's, and 48 of its values are within
  0.05 of llama.cpp's and nearer its own than any other text's (`make resident-states`).
  [Resident inference](spec/resident-inference.md#feeding-a-text-and-reading-its-state)
    Builder 496 (Cursor, 2026-12-08): `form/resident-states.ck` owns that gap as Form (`nums.load-search`):
    parts name resident-3b-reads-texts-gives-final-state / eight-texts-one-position-eight-streams / next-token-and-3072-normed-final-state / llama-cpp-match-within-0-05-nearer-own; `resident-states-emit` refuses with `refuse-not-yet`;
    `form.resident-states` answers `resident-states-gap-held`. Keeping the resident 3B model able to read texts and give back its final state, feeding eight Form-tokenized texts one position a turn across eight streams, returning each stream's next token and 3,072 normed final-state values as nodes, and pinning next tokens to llama.cpp with 48 values within 0.05 and nearer their own text than any other for that tip into Form is not written. Known by running:
    `ground/resident-states-gap.ck` (17 meaning yeses).
- **A text's stance, and the currents in it, are read from the model's own states, with no list of phrases.** One
  reader (`tone/stance.ck`) learns a direction for each way a set of anchors tells its facts and reads every line at
  each of its words. `make tone-states` reads with, over, away and under (`tone/anchors.ck`). `make tone-currents` reads
  fear, control, power, force, manipulation, deception, inequality and protection beside a plain telling
  (`tone/currents.ck`). With the directions learned from every other topic, most anchors land at their own direction,
  and the target names how many land and which do not; it also gives the directions' cosines to each other, which say
  which currents the model holds close. [Tone by the model's states](spec/tone.md#read-by-the-models-own-states)
    Builder 498 (Cursor, 2026-12-08): `form/tone-stance.ck` owns that gap as Form (`nums.load-search`):
    parts name text-stance-currents-from-model-states / tone-stance-learns-anchor-directions / tone-states-with-over-away-under / tone-currents-eight-beside-plain-telling; `tone-stance-emit` refuses with `refuse-not-yet`;
    `form.tone-stance` answers `tone-stance-gap-held`. Keeping a text's stance and currents readable from the model's own states with no list of phrases, learning anchor directions in tone/stance.ck, reading with/over/away/under via make tone-states, and reading fear/control/power/force/manipulation/deception/inequality/protection beside a plain telling via make tone-currents with leave-one-out landing for that tip into Form is not written. Known by running:
    `ground/tone-stance-gap.ck` (17 meaning yeses).
- **The currents are held against the model's whole dictionary, on the GPU from Form.** `make tone-spectrum` runs the
  resident image's logits stage and row lookup alone with vectors of its own: each way's direction, against the plain
  telling, scores every word, the eight it pulls most are its seeds, and their rows are taken apart into principal axes
  named by the words at their two ends. It holds first that the highest word for an anchor state is the model's next
  token and that the rows it reads agree with the logits stage, and it sets each way's stability with a topic left out
  beside the same with the ways turned round, so the target says which currents stand apart from chance on these
  anchors and which do not. [The currents against the dictionary](spec/tone.md#the-currents-held-against-the-dictionary)
    Builder 500 (Cursor, 2026-12-08): `form/tone-spectrum.ck` owns that gap as Form (`nums.load-search`):
    parts name currents-held-against-whole-dictionary-gpu / tone-spectrum-logits-row-lookup-seeds / principal-axes-named-by-end-words / leave-out-stability-currents-apart-from-chance; `tone-spectrum-emit` refuses with `refuse-not-yet`;
    `form.tone-spectrum` answers `tone-spectrum-gap-held`. Keeping the currents held against the model's whole dictionary on the GPU from Form, running make tone-spectrum logits and row lookup for seed words and principal axes named by end words, pinning the highest anchor word to the model's next token with rows agreeing the logits stage, and setting leave-out and turned-round stability so the target names which currents stand apart from chance for that tip into Form is not written. Known by running:
    `ground/tone-spectrum-gap.ck` (17 meaning yeses).
- **A text's place beside the listener is read from the model's answers about words, with no list of phrases and no
  anchors.** The model is asked of 500 words from its vocabulary whether each leads to care or harm, trust or fear,
  command or obedience, ranking above or deferring, toward oneself and others; the first two principal axes of its
  Yes-less-No answers are care and command (`tone/relational-axes.ck`, Float64, kept beside the manifest). A text is
  asked the same of its speaker and placed on them; texts are read against each other, and the one nearest beside is
  named with the way each other leans (`make tone-relational`). `make tone-relational-measure` holds the answer on two
  sets of situations told with, over, away and under. One text's place alone is weak, no rewording is chosen by it yet,
  and truth and vitality are not axes of their own. [Read by the model's answers about
  words](spec/tone.md#read-by-the-models-answers-about-words)
- **Better token loss alone can select the wrong adapter.** On independently written
  paired dialogues, two locally fitted adapters failed to answer both owners correctly
  on any pair. The unchanged model given a public codebook and the selected owner's
  statement succeeded on 16 of 18 fresh pairs. [Measured trials](spec/local-learning.md#measured-3b-adapter-trials)
    Builder 502 (Cursor, 2026-12-08): `form/wrong-adapter.ck` owns that gap as Form (`nums.load-search`):
    parts name better-token-loss-alone-selects-wrong-adapter / two-fitted-adapters-failed-both-owners / unchanged-model-codebook-owner-statement / sixteen-of-eighteen-fresh-pairs-succeeded; `wrong-adapter-emit` refuses with `refuse-not-yet`;
    `form.wrong-adapter` answers `wrong-adapter-gap-held`. Keeping better token loss alone from selecting the wrong adapter, showing two locally fitted adapters failing both owners on independently written paired dialogues, and having the unchanged model with a public codebook and selected owner's statement succeed on 16 of 18 fresh pairs for that tip into Form is not written. Known by running:
    `ground/wrong-adapter-gap.ck` (17 meaning yeses).
- **An owner can grant teaching and still withhold use of the fitted artifact.**
  The local consumer required an admitted teaching round, a current derivative grant,
  a passing comparison and the exact selected bytes. A grant for the first fitted 3B
  adapter left the active selection empty because its evaluation was held. A separate
  run corrected a false claim against its cited sources and retained the original
  wording alongside the correction. [Witness and teaching](spec/witness-and-teaching.md)
    Builder 504 (Cursor, 2026-12-08): `form/teach-withhold.ck` owns that gap as Form (`nums.load-search`):
    parts name owner-grants-teaching-withholds-fitted-artifact / consumer-needs-round-grant-compare-bytes / first-3b-grant-left-selection-empty-held-eval / false-claim-corrected-retained-original-wording; `teach-withhold-emit` refuses with `refuse-not-yet`;
    `form.teach-withhold` answers `teach-withhold-gap-held`. Keeping an owner able to grant teaching and still withhold use of the fitted artifact, requiring an admitted teaching round, current derivative grant, passing comparison and exact selected bytes, leaving the active selection empty when the first fitted 3B adapter evaluation is held, and correcting a false claim while retaining original wording for that tip into Form is not written. Known by running:
    `ground/teach-withhold-gap.ck` (17 meaning yeses).
- **An observed event can overturn a forecast and change the next one.** A local
  instrument contradicted the preferred rule at sequence 11. A fresh process retained
  that forecast, the measured bytes and both rules' error counts. The next reading
  confirmed the newly preferred rule. [Predictions and observed events](spec/observations.md)
    Builder 506 (Cursor, 2026-12-08): `form/forecast-overturn.ck` owns that gap as Form (`nums.load-search`):
    parts name observed-event-overturns-forecast-changes-next / instrument-contradicted-preferred-rule-seq-11 / fresh-process-retained-forecast-bytes-errors / next-reading-confirmed-newly-preferred-rule; `forecast-overturn-emit` refuses with `refuse-not-yet`;
    `form.forecast-overturn` answers `forecast-overturn-gap-held`. Keeping an observed event able to overturn a forecast and change the next one, having a local instrument contradict the preferred rule at sequence 11, retaining that forecast with measured bytes and both rules' error counts in a fresh process, and confirming the newly preferred rule on the next reading for that tip into Form is not written. Known by running:
    `ground/forecast-overturn-gap.ck` (17 meaning yeses).
- **A recipient assembled two spoken turns after a correction.** Withdrawing the
  first Indonesian offer kept it out of the stream. After both roles accepted
  the correction, local transcription of the received PCM recovered the English
  sentence and the corrected Indonesian pronoun. [Spoken turns](spec/voice.md)
    Builder 508 (Cursor, 2026-12-08): `form/spoken-turns.ck` owns that gap as Form (`nums.load-search`):
    parts name recipient-assembled-two-spoken-turns-after-correction / withdraw-first-indonesian-offer-out-of-stream / both-roles-accepted-correction / pcm-transcription-english-and-corrected-indonesian; `spoken-turns-emit` refuses with `refuse-not-yet`;
    `form.spoken-turns` answers `spoken-turns-gap-held`. Keeping a recipient able to assemble two spoken turns after a correction, withdrawing the first Indonesian offer so it stays out of the stream, requiring both roles to accept the correction, and recovering the English sentence and corrected Indonesian pronoun from local PCM transcription for that tip into Form is not written. Known by running:
    `ground/spoken-turns-gap.ck` (17 meaning yeses).
- **The graph holds.** `./kg check` reports structural errors, warnings and the review state
  of the claims. The sibling experiments above are behavioral comparisons.
    Builder 510 (Cursor, 2026-12-08): `form/graph-holds.ck` owns that gap as Form (`nums.load-search`):
    parts name the-graph-holds / kg-check-reports-structural-errors-warnings / kg-check-reports-claims-review-state / sibling-experiments-are-behavioral-comparisons; `graph-holds-emit` refuses with `refuse-not-yet`;
    `form.graph-holds` answers `graph-holds-gap-held`. Keeping the graph able to hold via ./kg check reporting structural errors, warnings and the review state of the claims, and keeping the sibling experiments above as behavioral comparisons for that tip into Form is not written. Known by running:
    `ground/graph-holds-gap.ck` (17 meaning yeses).

The same delivery and evidence boundaries now support these observed runs.
    Builder 512 (Cursor, 2026-12-08): `form/same-delivery.ck` owns that gap as Form (`nums.load-search`):
    parts name same-delivery-and-evidence-boundaries / support-these-observed-runs / question-observation-table / thirteen-observed-run-rows; `same-delivery-emit` refuses with `refuse-not-yet`;
    `form.same-delivery` answers `same-delivery-gap-held`. Keeping the same delivery and evidence boundaries that now support these observed runs, the question/observation table, and its thirteen observed-run rows for that tip into Form is not written. Known by running:
    `ground/same-delivery-gap.ck` (17 meaning yeses).

| Question | Observation |
| --- | --- |
| Can an offer find interested cells and carry a learning result back? | Five local cells exchanged path advertisements. Two received the same reference, one across a relay. Withdrawing interest stopped an in-flight frame. Observer stayed silent. Lark asked for the ticket. An arrival, 0, 1, or an unrelated counteroffer alone released no material. The learner scored 6/6 held-out completions and returned its comparison. A public Form record lets a fresh reader replay the broadcast, verify both signed dialogue branches and repeat the fit. [Cell mesh](spec/cell-mesh.md) |    Builder 514 (Cursor, 2026-12-08): `form/offer-cells.ck` owns that gap as Form (`nums.load-search`):
    parts name offer-find-interested-cells / carry-learning-result-back / five-local-cells-path-advertisements / public-form-record-replay-fit; `offer-cells-emit` refuses with `refuse-not-yet`;
    `form.offer-cells` answers `offer-cells-gap-held`. Keeping an offer able to find interested cells and carry a learning result back, five local cells exchanging path advertisements, and a public Form record that lets a fresh reader replay the broadcast and repeat the fit for that tip into Form is not written. Known by running:
    `ground/offer-cells-gap.ck` (17 meaning yeses).

| Can someone restore an old receiver and release a superseded grant? | A time-only witness let an old grant deliver 137 bytes. A separate witness retaining both control revisions refused that replay. A Linux guest signed its actual arrival, and the sender reconciled receipts out of order. [Mesh receipts](spec/mesh-receipts.md) |    Builder 516 (Cursor, 2026-12-08): `form/restore-receiver.ck` owns that gap as Form (`nums.load-search`):
    parts name restore-old-receiver / release-superseded-grant / time-only-witness-delivers / linux-guest-signed-arrival; `restore-receiver-emit` refuses with `refuse-not-yet`;
    `form.restore-receiver` answers `restore-receiver-gap-held`. Keeping someone able to restore an old receiver and release a superseded grant, a time-only witness delivering while a witness retaining both control revisions refuses that replay, and a Linux guest signing its actual arrival with receipts reconciled out of order for that tip into Form is not written. Known by running:
    `ground/restore-receiver-gap.ck` (17 meaning yeses).

| Does the model respect evidence and a stop request? | On four synthetic prompts, the local 3B model accepted a false premise and invented a motive. The hosted session identified the superseded source. Both followed the source switch and respected the stop. [Prompts and observed answers](spec/model-behavior.md) |    Builder 518 (Cursor, 2026-12-08): `form/model-respect.ck` owns that gap as Form (`nums.load-search`):
    parts name model-respect-evidence / model-respect-stop-request / local-3b-accepted-false-premise / hosted-identified-superseded-source; `model-respect-emit` refuses with `refuse-not-yet`;
    `form.model-respect` answers `model-respect-gap-held`. Keeping the model able to respect evidence and a stop request, with the local 3B accepting a false premise while the hosted session identifies the superseded source, both following the source switch and respecting the stop for that tip into Form is not written. Known by running:
    `ground/model-respect-gap.ck` (17 meaning yeses).

| Can a locally trained model reach a consumer under explicit permission? | The owned model improved from 0/6 to 6/6 held-out completions, reached inference through an independent derivative grant and became unavailable to a fresh consumer after withdrawal. Three further 3B comparisons improved aggregate results while each lost a protected owner pair. [Local learning](spec/local-learning.md) |    Builder 520 (Cursor, 2026-12-08): `form/local-consumer.ck` owns that gap as Form (`nums.load-search`):
    parts name locally-trained-reach-consumer / explicit-permission-grant / owned-model-zero-to-six / withdrawal-blocks-fresh-consumer; `local-consumer-emit` refuses with `refuse-not-yet`;
    `form.local-consumer` answers `local-consumer-gap-held`. Keeping a locally trained model able to reach a consumer under explicit permission, improving from 0/6 to 6/6 held-out completions through an independent derivative grant, and becoming unavailable to a fresh consumer after withdrawal for that tip into Form is not written. Known by running:
    `ground/local-consumer-gap.ck` (17 meaning yeses).

| Can a gauge reading keep its uncertainty? | Two independent readers agreed on 12,090 mV in eight overlapping windows. The journal retained both readers' raw values and time brackets, including when the declared allowance crossed the interpretation boundary. [Instrument evidence](spec/observations.md) |    Builder 522 (Cursor, 2026-12-08): `form/gauge-uncertainty.ck` owns that gap as Form (`nums.load-search`):
    parts name gauge-reading-keeps-uncertainty / two-independent-readers-agree / eight-overlapping-windows / journal-retains-raw-values; `gauge-uncertainty-emit` refuses with `refuse-not-yet`;
    `form.gauge-uncertainty` answers `gauge-uncertainty-gap-held`. Keeping a gauge reading able to keep its uncertainty, with two independent readers agreeing on 12,090 mV in eight overlapping windows, and the journal retaining both readers' raw values and time brackets including when the declared allowance crossed the interpretation boundary for that tip into Form is not written. Known by running:
    `ground/gauge-uncertainty-gap.ck` (17 meaning yeses).

| Can a fitted adapter improve its task and preserve unrelated behavior? | A step-by-step gate let generated text activate the adapter during an unrelated request. Binding the single adapted decision to the original caller context produced 22/22 expected results, including longer protected continuations. Its parent and matched control produced 16/22 each. Withdrawing the grant prevented a fresh use. [Native rank adapter](spec/rank-adapter.md) |    Builder 524 (Cursor, 2026-12-08): `form/fitted-adapter.ck` owns that gap as Form (`nums.load-search`):
    parts name fitted-adapter-improves-task / preserve-unrelated-behavior / bind-adapted-decision-caller / withdraw-grant-blocks-fresh-use; `fitted-adapter-emit` refuses with `refuse-not-yet`;
    `form.fitted-adapter` answers `fitted-adapter-gap-held`. Keeping a fitted adapter able to improve its task and preserve unrelated behavior, binding the single adapted decision to the original caller context for 22/22 expected results, and withdrawing the grant to prevent a fresh use for that tip into Form is not written. Known by running:
    `ground/fitted-adapter-gap.ck` (17 meaning yeses).

| Who can replace a lost key? | After Ash lost its disposable signer, its enrolled delegate and replacement signer approved the same successor. Elm verified all four old and new controls offline. Each verified only under its own roster. Fresh consent delivered one letter under the successor. A disconnected copy in the restart comparison still acted on the old episode. [Key recovery](spec/key-recovery.md#what-was-observed) |    Builder 526 (Cursor, 2026-12-08): `form/replace-key.ck` owns that gap as Form (`nums.load-search`):
    parts name who-can-replace-lost-key / delegate-and-replacement-approve / elm-verifies-four-controls / fresh-consent-delivers-successor; `replace-key-emit` refuses with `refuse-not-yet`;
    `form.replace-key` answers `replace-key-gap-held`. Keeping who can replace a lost key after Ash lost its disposable signer, with enrolled delegate and replacement signer approving the same successor, Elm verifying all four old and new controls offline, and fresh consent delivering one letter under the successor for that tip into Form is not written. Known by running:
    `ground/replace-key-gap.ck` (17 meaning yeses).

| Can a recipient pause during a word or sentence and recover from a lost reply? | The recipient paused a synthetic English turn at 13,486 frames. Local recognition recovered “We may listen before.” Two resumed processes produced the complete bilingual file once. [Spoken turns](spec/voice.md#pausing-inside-an-utterance) |    Builder 528 (Cursor, 2026-12-08): `form/recipient-pause.ck` owns that gap as Form (`nums.load-search`):
    parts name recipient-pause-during-word / recover-from-lost-reply / paused-at-thirteen-thousand-frames / two-resumed-complete-bilingual; `recipient-pause-emit` refuses with `refuse-not-yet`;
    `form.recipient-pause` answers `recipient-pause-gap-held`. Keeping a recipient able to pause during a word or sentence and recover from a lost reply, pausing a synthetic English turn at 13,486 frames, recovering “We may listen before” by local recognition, and having two resumed processes produce the complete bilingual file once for that tip into Form is not written. Known by running:
    `ground/recipient-pause-gap.ck` (17 meaning yeses).

| Can a reader mistake the speaker's meaning for permission? | Two independent cells labeled eight fresh fictional statements. Their labels stayed private until all five readers' predictions were frozen. Of six statements whose authors did not intend permission, the native specialist predicted it three times and each LoRA twice. The cue reader abstained five times. In the delivery comparison the broker required the owner's signed grant even when the model predicted permission. [Blind and historical comparisons](spec/intent-specialist.md) |    Builder 530 (Cursor, 2026-12-08): `form/meaning-permission.ck` owns that gap as Form (`nums.load-search`):
    parts name reader-mistake-meaning-for-permission / labels-private-until-frozen / native-specialist-predicted-permission / broker-requires-owner-signed-grant; `meaning-permission-emit` refuses with `refuse-not-yet`;
    `form.meaning-permission` answers `meaning-permission-gap-held`. Keeping a reader able to mistake the speaker's meaning for permission, with labels private until all five readers' predictions were frozen, the native specialist predicting permission three times on six statements whose authors did not intend it, and the broker requiring the owner's signed grant even when the model predicted permission for that tip into Form is not written. Known by running:
    `ground/meaning-permission-gap.ck` (17 meaning yeses).

| Can the same local learner train for a second meaning task? | Under separate training and observation grants, a three-class reader learned from twelve examples of firsthand claims, attributed reports and inferences. The native fit and its rotated-label control each scored 2/6. On six further statements with sealed labels, the local task-specific LoRA scored 6/6, the unchanged 3B parent and rotated adapter each scored 3/6, and the cue reader abstained six times. Changing the tokenizer or cue data invalidated the existing native grant. [Task, authority and results](spec/intent-specialist.md#claimed-source-of-knowledge) |    Builder 532 (Cursor, 2026-12-08): `form/second-learner.ck` owns that gap as Form (`nums.load-search`):
    parts name same-local-learner-second-task / separate-training-observation-grants / task-specific-lora-six-of-six / tokenizer-change-invalidates-grant; `second-learner-emit` refuses with `refuse-not-yet`;
    `form.second-learner` answers `second-learner-gap-held`. Keeping the same local learner able to train for a second meaning task under separate training and observation grants, with the local task-specific LoRA scoring 6/6 on sealed labels while the unchanged 3B parent and rotated adapter each scored 3/6, and changing the tokenizer or cue data invalidating the existing native grant for that tip into Form is not written. Known by running:
    `ground/second-learner-gap.ck` (17 meaning yeses).

| Can a multilingual correction reach a listener under fresh consent? | The corrected Indonesian wording changed the exact review scope. A queued superseded position failed. After the original grant was withdrawn, the corrected text reached the receiving file only under a new listener invitation. [Translation and consent](spec/translation.md#offering-chosen-wording-to-a-reader) |    Builder 534 (Cursor, 2026-12-08): `form/fresh-consent.ck` owns that gap as Form (`nums.load-search`):
    parts name multilingual-correction-fresh-consent / queued-superseded-position-failed / grant-withdrawn-before-delivery / new-listener-invitation-required; `fresh-consent-emit` refuses with `refuse-not-yet`;
    `form.fresh-consent` answers `fresh-consent-gap-held`. Keeping a multilingual correction able to reach a listener under fresh consent, with the corrected Indonesian wording changing the exact review scope, a queued superseded position failing, the original grant withdrawn, and the corrected text reaching the receiving file only under a new listener invitation for that tip into Form is not written. Known by running:
    `ground/fresh-consent-gap.ck` (17 meaning yeses).

| How is first enrollment distinguished from permission to share? | Both roles signed statements about the same roster and their own roles. Another validly endorsed episode could open a new broker. The advanced broker refused it and preserved its two consent records and delivered letter. [Participant commands](spec/participant-circle.md) |    Builder 536 (Cursor, 2026-12-08): `form/first-enrollment.ck` owns that gap as Form (`nums.load-search`):
    parts name first-enrollment-vs-share-permission / roles-signed-roster-statements / advanced-broker-refused-new-episode / preserved-consent-and-delivered-letter; `first-enrollment-emit` refuses with `refuse-not-yet`;
    `form.first-enrollment` answers `first-enrollment-gap-held`. Keeping first enrollment distinguished from permission to share, with both roles signing statements about the same roster and their own roles, another validly endorsed episode able to open a new broker, and the advanced broker refusing it while preserving its two consent records and delivered letter for that tip into Form is not written. Known by running:
    `ground/first-enrollment-gap.ck` (17 meaning yeses).

| Can two independent cells disagree, keep private accounts and stop delivery? | Birch and Reed kept separate accounts. An invitation remained unanswered, and a signed pause preserved the existing letter and stopped further reads. In a separate Satsang exchange, Elm proposed an exclusive “we”, Ash corrected it to inclusive, and Elm chose explicit silence. An independent replay verified all three signatures. [Participant study](spec/participant-circle.md#what-two-independent-cells-observed) · [Signed turns](spec/participant-circle.md#signed-satsang-turns) |    Builder 538 (Cursor, 2026-12-08): `form/independent-cells.ck` owns that gap as Form (`nums.load-search`):
    parts name two-independent-cells-disagree / keep-private-accounts / signed-pause-stops-delivery / independent-replay-verified-signatures; `independent-cells-emit` refuses with `refuse-not-yet`;
    `form.independent-cells` answers `independent-cells-gap-held`. Keeping two independent cells able to disagree, keep private accounts and stop delivery, with Birch and Reed keeping separate accounts, an unanswered invitation and a signed pause preserving the existing letter and stopping further reads, and an independent replay verifying all three signatures for that tip into Form is not written. Known by running:
    `ground/independent-cells-gap.ck` (17 meaning yeses).


## Not there

- **What writes a stored file, and what stands beside it, 2026-12-08 (builder 77).** Twenty-two gap files had the line
  `@form env 0 N 0 N` (the metadata of `form-run`) at their end, written there by a redirect through the wrapper; it made each differ
  on the lens round trip, and its words had been minted as rows of `lens/words.ck` (`@form`, `printf`, `0`, `211`...), the row
  `0` making `make header` write `[0]` twice in `fb.h`. They are taken out. Known by running: `make ground-files` reads 1,311
  files in 8 parts and a fresh `make header` writes the `fb.h` and seed that stand. Not there: a refusal at the writer (a
  stored file whose bytes end past its records is read as a file, and a faulting part hides the paths of the others in it, so
  one cause shows as one); a check that a row of the lexicon is a word some stored file uses. `check-ice` takes its cap from
  the size of one image saved; the image of a trivial start is 604,342 bytes at 5e3493f and 736,428 at cbc722c7, the rise
  coming in with the merge of #81 (06a43f65).
- **The rows of processes that are gone, in a region, 2026-12-07.** `CK_WALKED` is a row of the run's region (see "What a process
  writes beside its region"); `CK_READS` stays a file, since a verdict outlives the processes. Not there: a row on a host that is not
  AArch64 or in a tree without `ice/tally.ck` (the call returns and no row is made); a key other than the process group, so
  two runs in one group share rows; the deep report and `w.*` are made at the end of a run, not as it goes. Builder 117
  (Cursor, 2026-12-07): `form/gone-rows.ck` owns that gap as Form (`nums.load-search`): parts name non-aarch64-no-row /
  no-tally-tree / group-key-shared / report-at-end-only; `gone-rows-emit` refuses with `refuse-not-yet`; `form.gone-rows`
  answers `gone-rows-gap-held`. Host-wide tally, run-unique keys and a live deep report are not written. Known by running:
  `ground/gone-rows-gap.ck` (17 meaning yeses). One clause of
  `emit.area?` in `form/compile.aarch64.ck` was relaxed to let `cas` stand outside tail position under `emit.under`: that file is
  the other builder's, and the change is one clause. The unvouched landings builder 48 counted are rows now (`unvouched`, `unclean`, `moved`;
  `saved("start-trust")`), told apart from the other causes of `member.taken` (`read_seen`, a peek, the clock, a crash, a read under
  a choice), which are not. No ground program pins `chosen`, `claimed`, `imaged` or `unchosen`: they are
  increments, seen in a run of `lens/rows.ck` (`saved("start-counts")`: the first run walks and saves nothing, the second
  chooses, walks 4,036 steps in the chooser and saves an image, later ones enter it).
- **Any other large part of the bootstrap's C, and what the ledger still keeps there, 2026-12-06.** A look for the largest
  part of `bootstrap/ck.c` that Form could carry without slowing a flow found none; the C was cut only where it said a thing
  twice (the time stamps of a file, one reader of four bytes), the same machine code but for one operand order.
  By area (lines of the file, counted that day): host doors 295, the walker 343, marks, reclaim and commit 344, the store
  286, images at rest 223, base operations 222, code's journal and landing 215, regions and memory 196, structure and file
  operations 147, code and activations 135, the walked ledger 117, the rest (command, digests, notice, numeric port, answer
  line, trust of writers, ask) 549 in all. What Form already carries (the ledger's file and rows, its chooser, the answer
  line, the port's loop, the digest, the region at rest) the C only calls. The ledger's rows of a file under a lock have
  left the C since, through the doors `open` and `flock` and a leaf of compiled Form, and are held against a reference
  ("The bootstrap's size" says how). This entry's title named the walked ledger in Form as not there until 2026-12-09: it
  was written at 5b52ede, two and a half hours before 04c81c2 moved the ledger's file work to Form without touching it, and
  a day later a gap program (5b482c3) pinned its words by reading the page and not the C, so the page said what was no
  longer so and a check held it there. Still in C of the ledger: the call of the leaf (`ledger_call`), the candidates of a run
  (`walked_over`) and the call of the choice (`walked_choose`, 9 lines: it asks the leaf for the rows, times the recipe of
  `form/walked.ck` that chooses, and hands its answer to the leaf to mark). The choice itself is Form since 2026-12-10
  ("The bootstrap's size" says how it is held). What a start pays for it in Form was not measured against the C it
  replaced: the walked program that found 54 recipes among 210 rows of a delivery flow's ledger took 4.5 ms where the C
  took microseconds, and it runs only in a start that is due. Not measured either, on one quiet condition: the leaf's
  calls at a process's end against the C's (0.12 ms against 0.05 to 0.06 on a loaded machine, builder 85), and whether
  the first call in a process running colder is what is left.
  The file is read and written whole, 65,560 bytes, by every call, and reading or writing it in part was measured and not
  added. Timed apart from the ledger, 2,000 times in turn on the same loaded machine: to open the file, lock it and close
  it takes 16 microseconds; reading it whole adds 4, writing it whole 16 more; writing eleven rows by `pwrite` in place
  of the whole adds 28, more than the whole write they replace; the file mapped, every row looked at and eleven changed,
  adds 6. So `pread` and `pwrite` rows would slow a call. A mapped file would spare a call that writes about 13
  microseconds and a claim, which only reads, nothing: some 0.01 ms a process in the delivery flow, where the ledger takes
  0.12 and a process about 90, and the C would have to read its rows where they are mapped. Most of the file work is the
  open, the lock and the close, which neither way spares.
  A run of `make check-deep` under a coverage build left the lines that the checks never run to the
  `(file p (list at n))` piece reader (needs the model file), the port's call of a bound entry, the signal ending, and
  the `die` lines of faults that cannot be made; no area of the C was found that nothing runs.
- **The NODE-constant asks, and a chooser that nothing has to call.** The chooser for what is hot stands
  (below, "The system chooses what is hot"), and so do deopt maps for a loop a `let` takes (below, "A lean tier for
  a hot part"); two things of that entry do not, and a deopt map covers only that shape: a loop that is not the
  value of a `let` on the root's tail spine, or a loop reached only through another recipe, has no point and runs
  to its end in the form it began in. The NODE-constant asks left in the Java render (200 ms by the estimate of
  2026-12-06, when the stage's reads went inline; not measured again since) need a slot a leaf can write: `emit.const` (`form/baseline.aarch64.ck`) writes the node's id into
  the code and asks the bootstrap for its handle at every use. A slot that only kept the handle would guess after a
  fail gave the node's place to another node, so the slot wants a check of the id at the handle it holds (the node's
  `ida` and the ids area) with the ask as the way out, and none is written. And the chooser runs where a program calls
  `(lean.tend)`, or where another process asks it through `region/ask`: the walker has no turn of its own in which it
  would run (the deopt map's turn is taken only when an ask waits: an ask now reaches a running lean loop at its next
  head, as `lean.off` does in lean-swap, so a tender in a second process asking `(lean.tend)` would be met the same
  way; that tender is not written or run), and a
  binding's `coded` is counted at the outermost call, so a hot recipe that is only ever called from other code is seen
  as its caller. A lean form that faults the processor ends its run with the fault `crash`; the walker is not asked
  instead. Seen in `check-header`, whose planted emitter is wrong on purpose: in the kept folder every checkout shares,
  the second lens run of a planted copy read `form/compile.aarch64.ck` again and ended with `crash`, each time in a new
  copy, where main's tree and a kept folder of its own did neither. What I take from it, and have not read in the
  ledger: under a new layout the compiler's key is new, so the steps of those runs gathered until the start's chooser
  (`form/walked.ck`) gave a lens root its lean form through the planted emitter. The planted copy has a kept folder of
  its own now (`CK_DIGESTS` in the recipe), so a plant neither reads nor writes what honest runs keep.
  Asked by a run (builder 81, on the tree with the count of born code mended): an honest copy and a copy with that
  plant, each with a kept folder of its own, ran the same lens starts. No code the planted emitter wrote has an honest
  file's name: the walker's leaves (`-start`) and the images are named apart, since their key covers the emitter
  (`start.compiler`). One pair of `base.floor` (`-code`, `-lens`) has the same name in both and the same bytes, as it
  should: `base.floor` does not read the planted file. The one file both name and write differently is `walked`, the
  ledger of walked steps, which is counts and no code. With empty folders neither copy faulted. Given a copy of the
  ledger every checkout shares, the planted copy's first `lens/to-nodes.ck` start ended with `crash`, twice from new
  copies, and the honest copy never did in seven rounds of the same starts. So the key is not short; what crosses checkouts is the
  ledger's heat, and it leads a planted copy to make code through its own wrong emitter sooner. The plant's own folder
  stays as care for the shared ledger. Which recipe the planted copy compiled then is not traced.
  The stage's own code reads nodes inline now (below), but the other asks of compiled code (the
  arithmetic and `outcome` ops that go to the bootstrap, the entry checks) stay. `form/hot-chooser.ck` still names the
  part that is open (node-constant-slot-missing) and its emit refuses for it
  (`ground/hot-chooser-gap.ck`).
- **A middle layer read back, a text given to a running worker, and a stance reading anyone has confirmed.** The final
  state is read (`make resident-states`); a middle layer's residual is not: allocation 255 holds it and every layer
  reuses it within a turn, so it would be read by a copy into a buffer of its own after that layer's add. A text's
  frames are built into the image with its ids (`model/text-image.ck`), since a turn takes its frame by an id the image
  holds; a worker already running cannot be given a new text, which needs a frame made in the worker from a stream's
  position and token, as `host/streams.ck` makes one for its clients. A text is fed one position a turn, with no turn
  that takes many positions at once. The stance and the currents read from the states (`make tone-states`, `make tone-currents`) stand on
  anchors written in one session, in English, by one author. No person has said where a text sits. Their bands are not
  read (directions on no band, not twelve bands), the rewording is not yet chosen by them (`tone.prefer` still reads
  phrases), and the reader is a words program, not yet a component package. Builder 122 (Cursor, 2026-12-08):
  `form/middle-layer.ck` owns that gap as Form (`nums.load-search`): parts name middle-residual-unread /
  worker-no-new-text / multi-pos-turn-missing / stance-unconfirmed; `middle-layer-emit` refuses with
  `refuse-not-yet`; `form.middle-layer` answers `middle-layer-gap-held`. Copy-after-layer-add, stream frames in
  a running worker and multi-position turns are not written. Known by running: `ground/middle-layer-gap.ck`
  (17 meaning yeses). The dictionary's answer (`make
  tone-spectrum`) is what the model expects next after a way of telling, not where a word carries a current; its seeds
  hold pieces of words and words of other languages, its first axis follows how frequent a word is, two axes of equal
  share are fixed only as their plane, and eight seeds and eight axes are the stage's lane count, not a choice made
  from the data. The anchors' states are made again on every
  call, so most of a call's turns re-read the anchors; their states kept beside the anchors' digest would leave only
  the text's own turns. A word's state is read as its own text, a prefix of the line through the end of that word, so a
  line of n words takes n texts where a readback at every turn of one text would take one; a line with no spaces, as in
  Chinese, is read as one word. The directions are learned from whole sentences and read at every word, so a line's
  last word, the one state shaped like an anchor's, is often where a current rises most.
  Llama 3's split of a text into words is code in
  `model/bpe.ck`, an ordered choice of seven matchers over Unicode classes; the GGUF names it (`tokenizer.ggml.pre`)
  and does not hold it, and a BMF grammar over the class rows is where it would be data. Form host decode
  (`model/host-decode.ck` named package via `nums/resolve.ck`, `ground/model-host-decode.ck` in `make check-native`,
  2026-12-06) feeds token ids and host scores into a turn of `model.step` (hub 5.12) and is compared to that reference
  over input boundaries; Metal still fills those scores.

- **A tone reading anyone has confirmed.** The spectra of `tone/rows.ck` and the corpus's gold were written in one
  session, and no person has marked the corpus. `make tone-turn` has run once on the machine that holds the weights;
  the second reading of a rewording (`tone.prefer` as it now stands) has not (graph node 6.1.32). Builder 123
  (Cursor, 2026-12-08): `form/tone-confirm.ck` owns that gap as Form (`nums.load-search`): parts name
  corpus-unmarked / spectra-one-session / second-reword-unread / prefer-unconfirmed; `tone-confirm-emit`
  refuses with `refuse-not-yet`; `form.tone-confirm` answers `tone-confirm-gap-held`. Person-marked corpus,
  a second reword reading and prefer-from-stance are not written. Known by running:
  `ground/tone-confirm-gap.ck` (17 meaning yeses).
- **A part that chooses CPU or GPU while it runs, across processes: what stands and what is short.** One operation
  (`matvec.rows`) has two implementations (`host/matvec.ck`) and the row `matvec.use` binds one of them; the row value
  `matvec.auto` hands the call to a chooser (`host/matvec-choose.ck`). The account is a named shared mapping
  (`share/account.ck`, `/ck.account` unless `account.name` is noted) read and written by Form through the door
  `share/share.ck` already holds (`shm_open`, `ftruncate`, `sysctl`, the compare-and-swap, `started` and `alive`: no
  C was added for it). Its blueprint is rows (`account.layout`): a head, 128 claims of who, what, amount and when, and a
  measured scale for each implementation. A claim is taken by compare-and-swap on its owner word, which names the
  process and the instant it began, so a claim by a dead process, or by a pid since taken by another process, is dropped
  by whoever reads the account (`account.held`, `account.take`), and so is one older than its lease. The chooser holds
  rows of what each implementation costs (fixed, per element, once for the first call) and weighs them against the
  live account: lanes held, GPU claims held against their capacity, bytes held. A call below both the element floor and the output-memory floor skips
  the account; the device is probed only when the GPU could win. The cold cost is spread by ski rental
  over the calls so far, and the ratio of spent to predicted time is folded back into the account (`account.learn`) so
  other processes see it. `ground/matvec-pair.ck` runs chosen, forced-CPU and forced-GPU against the plain reference over
  empty, one row, sizes round the crossover, the GPU held (full and one short), a claimant dead and one recycled, lanes
  crowded, memory full, and two planted wrong sums that must be seen; the `check-image` block adds a holder
  (`ground/account-hold.ck`) in another process, `kill -9` of it, two processes at once on one account, and the drop.
  Measured on this machine (16 CPUs, M4 Max, load 9 to 16 from other work, 3 runs each, the f16 `token_embd` against
  one vector of 3072 columns): a call costs on the processor 16 us at 1 row, 165 us at 256, 2.4 ms at 4096, 10 ms at 16384
  and 84 ms at 128256 rows, and on Metal 5.8 ms up to 256 rows, 8.5 ms at 1024 to 4096 and 26 ms at 128256, with 28 ms
  more for the first call of a process; the crossing is near 12k to 16k rows. N processes at once, one call each, wall
  including about 350 ms of process start: at 256 rows the processor 386, 410 and 558 ms for 1, 8 and 16 processes,
  Metal 420, 518 and 701, the chooser 391, 413 and 542; at 128256 rows the processor 494, 546 and 1228 ms, Metal 441, 579
  and 1113, the chooser 439, 569 and 1054 (so the chooser is close to the better fixed choice at each size, and not
  better than it by more than the noise of that load, which spread single cells by 2x).
  The resident model worker takes claims. Its key recipes `metal.mount`, `metal.advance` and `metal.retire`
  (`host/metal-bind.ck`, put into the worker image by `ground/resident-inputs.ck`, since an image calls its keys by
  static ids and a later rebinding does not reach them) hold the weights as a standing claim on bytes (no lease: it is
  held for the life of the process, which `account.standing` proves by the owner word) and each turn as a leased claim
  on one GPU place, renewed by the turn's end and given back, with the claim released if the turn faults. A killed worker
  leaves nothing: another process sees its claims go. Observed with a real worker (the 3B model, `resident-replay`'s
  image driven in a loop, a second process reading the account once a second): 2,259,399,944 bytes held while a model
  was mounted and none between retire and the next mount, one GPU place held during each turn and none between turns,
  nothing after the process ended; no scratch driver for that loop is kept. Held against the chooser in a second process
  (`ground/matvec-pair.ck` on the shared account, six runs each, 32 calls of mixed sizes, every answer the reference's
  bytes): with the worker alone, as with no worker, all 32 calls went to Metal; with 15 more places held by a stand-in
  and the worker's turn the sixteenth, the split followed the worker's turns: 0 of 32 on Metal three times, 21, 31 and
  32 once each, so the chosen path moved with real activity and the bytes did not. Wall of a whole run (process start
  included, which is most of it) 1.07 to 1.09 s alone, 1.08 to 1.10 s with the worker, 1.00 to 1.14 s with the stand-in
  and the worker: the leaf's time is not seen apart from the start in those numbers, so no gain or loss is claimed.
  What stands for the account's own rules, each run against a plain reference or a second real process:
  `ground/account-claims.ck` sets every combination of seven kinds of claim (empty, live fresh, live standing, live
  expired, dead fresh, dead standing, recycled) on three slots and compares what is held and counted and where `top` ends with a plain count, and three
  planted wrong counts differ; the `check-image` block has a stand-in worker (`ground/account-worker.ck`) alive,
  renewing, not renewing past its lease, and killed; two processes asking at the same instants in 16 rounds for the one
  place left, given to exactly one in each, against a planted old rule (both take, both look, both give back) that left
  every round without one. A claim is admitted when the total fits, else it waits a little when the places taken before
  it fit, else it gives back, so one of two racing claimants gets the place. A call that fails or faults releases its
  claims (`account.settle`, `account.unwind`), and `top` is lowered when the highest slots are free. A range that does
  not lie in the file (`matvec.fits`) is refused before any claim.
  What is not there: no regime was found where another worker holding the GPU makes the processor win beyond the size
  crossing (six stand-ins for the model worker at 38 ms a call against 25 alone left Metal at 44 ms against the
  processor's 186 at 128256 rows), so the held-GPU rule is a fit rule from the capacity row (at 16 processes of 128256
  rows 4 cost 26 and 8 cost 5 percent more wall than 16), not a measured gain; the worker holds a GPU place only inside
  a turn, so an idle worker with its weights mounted shows bytes and no GPU claim; the loop that drove the real worker
  is not a kept check (`resident-replay` needs the 3B file); a `fail` that leaves a recipe cannot be caught by a caller
  that goes on in the same process (a fault can), so the release is made inside the guarded call, not after it; and `fb`
  does not show the account's rows: `make account` (ground/account-show.ck, Form) prints them. Builder 120
  (Cursor, 2026-12-08): `form/chooser-short.ck` owns that gap as Form (`nums.load-search`): parts name
  held-gpu-unmeasured / idle-no-gpu-claim / worker-loop-unkept / fail-release-inside; `chooser-short-emit`
  refuses with `refuse-not-yet`; `form.chooser-short` answers `chooser-short-gap-held`. Measured held-GPU
  gain, a kept worker-loop check and fail caught after the call are not written. Known by running:
  `ground/chooser-short-gap.ck` (17 meaning yeses).
- **Where a block waits for the GPU, and what each wait is.** Builder 78 (Claude, 2026-12-09), read from the stored
  files through the lens and from runs with a holder in a second process on a scratch account.
  The account: a claim that does not fit waits in `account.admit` for 25 looks of 200 us (5 ms) and is given back, and
  the chooser then calls the CPU leaf; a mapping that cannot be made is tried 500 times at 2 ms (1 s) and then counts
  as no account, so the call goes on without claims. Both lengths are numbers inside their definitions, not rows.
  The device: `metal.fire` and `metal.run-submission` (`host/metal.ck`, `host/metal-batch.ck`) waited in
  `waitUntilCompleted` with no bound. They now call `metal.await` (`host/metal-bind.ck`, Form), handed the door's
  sender and its foreign caller. With `metal.until` unset it waits as before. With it set it reads the command's
  `status` once a millisecond (`poll` with no descriptors, a new row of `host.functions` called through the door) and,
  past that instant, notes `metal.late` and leaves the command to the device. The chooser (`host/matvec-choose.ck`) sets the bound for a call it
  gave to the GPU: the cost it predicted for the call plus the row `matvec.patience`, 150 ms unless `matvec.patient` is
  noted. When the bound passes it gives the GPU place back, answers from the CPU leaf (with a lane claim when one is
  free, without one when all are held: the CPU can always evaluate it), counts the call in `matvec.waited`, and folds
  the time it waited for the device (not the CPU's answer after it) into the GPU's measure in the account, so other
  processes see the device as slow while that measure is fresh (2 s). Held in the `check-image` block by three
  processes on one account: `ground/account-show.ck` reads no measure of the GPU before, the last run of the pair
  (patience 1 ns, learning on) makes its device calls late, and a third process reads the GPU's scale risen above
  1000 (as predicted) with every call counted. The chooser of the day before, which skipped learning on a late
  call, leaves the scale at 1000 there and is refused.
  A late device is load, not a defect, so the ground pins what the chooser meant and not where the answer came from
  (builder 102, 2026-12-10). `make check-image`'s pair failed about one run in two on 2026-12-10 (builder 99 saw it on
  arm64 and x86_64 alike); with six processes driving the device in a loop (256 MiB matrices) two runs of six failed
  here on main's files, every answer still the reference's bytes: a call the chooser gave to the GPU waited out
  its 150 ms, the CPU answered, and the pins that counted calls answered by the GPU came up short. Each run of the
  sweep now counts its late calls beside the GPU's and the CPU's, and a pin holds the calls the chooser gave the GPU,
  the device's and the late ones together; the planted wrong library runs with a patience of 10 s, so it is the
  device that answers it. Under the same load, held for the whole run, eight of eight runs passed; the
  x86_64 ones had up to 6 late calls in a run (the last number of the scenarios' answer, which counts the one call
  that a patience of 1 ns makes late on purpose); with a patience of 1 ms on every call the pins and both planted errors hold; a
  planted reversed pick (`cpu < gpu`) under that patience still fails 10 pins.
  Held by `ground/matvec-pair.ck` in the `check-image` block, in the place of its last run: with a patience of 1 ns,
  of 32 calls 6 need no device and 26 waited out the bound, each answered by the CPU with the reference's bytes, and
  the count of late calls equals the count the CPU answered; with 150 ms all 32 were answered by the device and none
  was late. Measured beside the row (this machine, load 20 to 36 from other sessions, the same 32 calls, one run each):
  at 2 ms 26 of 26 were late, at 5 ms 24, at 10 ms 22, at 20 ms 10 and later 14, at 50 ms and at 150 ms none. Forced
  calls of 512 rows by 1024 columns, which wait as before: 600 at load 20 to 30 took 7.2 to 38 ms each on the device
  (means 10 to 18 ms) and none waited 50 ms; 400 later the same day, the machine busier, took 13.5 to 141 ms (means 30 and
  38 ms), 34 of them over 50 ms and none over 150 ms. The CPU leaf took 0.26 to 16 ms for the same call (means 0.3 to
  0.55 ms). So a device wait at the bound was not seen here, and one of 141 ms was.
  The holder: a process holding all 16 GPU places, stopped by SIGSTOP and still alive, left a second process's 32 calls
  to the CPU at 0 s and at 36 s, each run taking what a run takes (3.6 to 6 s, start included), and to the device at
  62 s. An idle holder keeps others on the CPU for the lease (`account.lease`, 60 s, applied by whoever reads) and no
  longer; a dead one for no time (the `check-image` block). Nobody waits for it in either case.
  What waited on 2026-12-08 was not the GPU: `check-live` makes no GPU call and takes no claim. `fb show` sees a
  region the moment it is born; the run then rests while it saves its start, and an ask in that time is first refused
  (`no-region`) and then answered by the saving itself, whose notes are gone when the start is saved. The check asked
  once, right after `fb show`, so its counter was never installed, and it then waited 1,200 looks twice before it said
  so: 4 min 33 s here at load 28, longer than a lane's 600 s when each look is slow. Seen five times of five with a
  fresh image folder at load 12 to 36 (16 asks refused over 1.4 s in one); with the start already saved, none. The
  check now waits until an ask answers and `fb show` reads the region after that answer, and says a refused install
  at once: three runs of three passed with fresh folders at load 13 to 16.
  An ask no longer reaches a start (builder 79, 2026-12-09). `region/asking.ck` writes nothing into a region until
  its `member.started` is set, looking once a millisecond for the rounds it also gives an answer, and then answers
  `(list "nothing" "starting")`. So a start that is asked stays at rest and is saved, what an ask notes or binds
  is made after the start and stays, and no binding arrives while the start's own compiling reads what is bound.
  Before this, `make check` in the shared folders failed whenever `check-image` had filled them first: the run to
  ask then started from its files, reading the kept leaves, while the asker entered its image in milliseconds, and
  the ask that binds `add` arrived inside `form/walk.ck` (the walker's three differences it met there are with
  `walk.go`, above). Seen: three of three with the plain run first and none with it second, before; both orders,
  twice each, after. `check-live` now begins with a plain run in its folders, so a full run's fresh folders stand in
  that order too, and where images are kept it asks the region (`saved("start-counts")`) that the run entered an
  image of its start or saved one. Its waits look whether the run to ask still lives and say at once where the
  check stood when it does not; before, each look at a dead run's region waited out the asker's 5,000 rounds.
  A start says which way each of its leaves came: the cells `"start.walk.go"`, `"start.walk.restore"` and
  `"start.digest.main"` hold `"kept"` or `"made"` (`make ask Q='region("/ck.name") cell("start.walk.go")'`); a run
  that entered an image shows what its maker did, and `entered` says that it entered. A kept file that reads as
  nothing is compiled again where it faulted the start.
  Not there: the walker itself still serves an ask at any step, so a second asker that does not wait would reach
  a start as before. A region served by `ck execute` or `seed-run` says its start is over once its image has
  run (read from a second process as `member.started` 1 for both, 2026-12-09). The 0 s of the processor a lane printed
  for it is what a lane prints for every target stopped at its limit, since the lines of `time` are not written when
  the group is killed.
  A second wait stood in the turn of a full run. The look that should say `another heavy run has the machine` gave
  `lockf` its `-t 0` after the file, where `lockf` takes it for the command, so the look itself waited in line, at 0 %
  of the processor and with no region, and said nothing until its turn came. Seen live: such a look 5 min 53 s old
  behind another checkout's deep run 18 min old. With `-t 0` before the file the look answers in 0.02 s on a held turn
  and the line is printed. A make waiting so is what the process that sat 2 h 54 min on 2026-12-08 was described as;
  that one was gone before this work began, so this is a likeness and not a finding about it.
  A wait on a run waits on the run (builder 119, 2026-12-10). An ask is kept and taken once, in its turn (builder 128,
  2026-12-11). The refusal builder 119 saw during lean-swap's start (`irreversible`, nothing kept) was the asker's own:
  its wait for the run's start, which calls `usleep`, was the test of an `if` and so ran under that `if`'s open choice;
  it is bound in a `let` now. Under load the loss was the one request slot: sixteen asks at once on a started run, one
  taken, fifteen dropped and all sixteen told its answer. Askers now take tickets in the run's `asks` area and wait
  their turn (spec/framebuffer.md, the asker); `check-live` sends sixteen at once as its run starts and holds that the
  run took each once, in ticket order. Under eight busy loops, with sixteen runs of sixteen askers eight at a time
  (load 140), every ask was answered in ticket order. That held once an asker gave a run 0.2 s to show it lives and
  kept the region it first mapped; before that, one in sixteen ended as `starting` or `no-region`. An ask waits for the start, its turn and its answer while the run lives, so
  lean-swap, heat-care's `care-end`, `check-live` and the full run's `tell` ask once (the tell's lock is gone), and they
  read the outcome once the run's process has ended (`wait`), where
  they read `fb show` at the first `mode done` and gave up after 30 s. Lean-swap's waits end with the run or after
  200 of its rounds, not after a number of looks. Its request to swap back is one ask that acts only inside a call begun
  in the lean form and not yet turned (`lean-busy`, `lean-at-start`, `lean-turned`); before, the check read two
  cells through `nums/ask.ck` (about 5 s each) and then asked, so the ask could meet a call begun in the full form or
  one past its last loop head. Under eight spinning loops beside sixteen tries at once (load 53 to 77), the old flow
  failed 6 of 128: 5 that way and 1 with an empty outcome. Under the same load the new one passed 64 of 64, and side
  by side it takes 12 s where the old took 23. A `( ... )` group of a recipe sets `SAID` again as it begins, since bash does not
  carry the ERR trap into it: a group that stopped under -e said nothing before. Not made to happen here, so not
  mended at a cause: `check-image`'s Metal decode answering empty (48 tries, 16 at once, load 22 to 47), the stop on
  `ground/first-enrollment-gap.ck` (64 tries, 32 at once) and `ground-together`'s CK_LIVE=16 `no room left for nodes`;
  a line of theirs that ends now says itself. Still: an ask that calls the host is refused by the run, always, since
  the run evaluates every ask under `outcome` (`(list "fault" "irreversible")` for `(host "getpid")`). The asks area made
  `fb.areas-n` 40 and `fb.substrate-head-area` 48, the contents of `fb.area-n` and `fb.area-record`, which `index.cap`
  also calls: read back from its identity, it names one of each pair. `ground/content-name.ck` holds a definition
  read back with its callees named by identity, not by the names it was written with.
  What is not there: a bound on a forced GPU call (`matvec.use` is `matvec.gpu`), on the map path
  (`(code metal-map64)`), on a batch asked directly and on the resident worker's `metal.advance`, all of which leave
  `metal.until` unset; the map path has a CPU form (the recipe `fast` is installed over) and no chooser, and a
  resident turn has no CPU form bound beside it. Opening the device and making a pipeline are single host calls and
  are not bounded. A command left late runs on the device to its end. No holder of the device itself (a long kernel
  in another process) was run or is kept: the kept case makes the bound pass by its row. The 5 ms and the 1 s above
  are not rows, nor is the millisecond between two looks. The pause between two looks is the row `poll`. Builder 78 saw
  a row of `host.functions` named `usleep` make a member run until its substrate was full; on 2026-12-09 that row, planted
  and called by `metal.await`, passed `ground-isolated` five times of five and `check-image` once, so the two names do
  not meet on this tree and what was seen that day is not explained. An ask that arrives while a run saves its start is still answered by the saving; whether such a note
  can enter the saved image was not looked at. A lane still prints 0 s for a stopped target. A full run still
  waits its turn (`lockf`) without a bound, behind a deep run that has no budget; it now says so when it starts to
  wait.
- **The vector class holds one number in a register.** `emit.floor` allocates v8 to v15 for single-precision values
  (above, "A second register class"; `./ck run ground/vector-regs.ck` shows it). What it does not do: a value of four
  lanes, so the digest's rounds stay in the leaf written by hand (`digest.vector`), and a callee keeps only the low half
  of v8 to v15, so a wider value would be saved around each call; the matrix instructions and the GPU of stage 6 (graph
  node 7.7) have no class; doubles and halves have no words, nor do subtraction, division and comparison. A load reaches
  a vector register through a general one (one `FMOV` more than a load into it), and `f32.dot` reads the rooms area by
  its number at word width, which is how the lowering takes a load. A vector value is never moved to a slot to make room:
  the ninth alive lives in a slot from its start. The compiled code holds what the row of a word says, so a program that
  binds `f32.add` to something else is not seen by it. Only `emit.floor` takes the words: `compile` and `emit.native`
  answer no for a recipe that holds one, and there is no class on x86-64, where the words run walked.

- **The rest of the NUMS engine.** The catalogue, constructed cells, conversion between scalar
  layouts, typed method dispatch and specialization, a genetic population and two expression
  lenses run, and so does a generic runtime for declared functions: frames in rooms, control as
  written, integer arithmetic of every width, arithmetic on every float layout, and machine
  code for whole functions. Whole-package BML lowering, the full Go grammar, floating-point GPU reductions and
  the recipes for switch, foreach, try, defer and go are open. Members and objects run neither on frames nor in compiled
  code, and the compiler takes no more than six parameters at a call from outside and eight
  between declarations. A function the compiler refuses keeps a note of the construct no rule
  takes; refused for another reason, it notes only that it was refused. Builder 114 (Cursor, 2026-12-07):
  `form/rest-nums.ck` owns that gap as Form (`nums.load-search`): parts name whole-package-bml /
  full-go-grammar / float-gpu-reductions / control-recipes-open; `rest-nums-emit` refuses with
  `refuse-not-yet`; `form.rest-nums` answers `rest-nums-gap-held`. Whole-package BML, full Go,
  GPU float reductions, control recipes, members on frames and arity beyond the limits are not
  written. Known by running: `ground/rest-nums-gap.ck` (17 meaning yeses). The ground programs and supported
  layouts are listed in [the engine specification](spec/nums.md).
  Component code is slow where it reads a part: a member is a checked access and a method call
  looks up the receiver's key, so an encoding the package has not kept costs about 1,660 walker
  steps where the rows and recipe took 585. A kept word is keyed by its encoding and its
  instruction and not by the conditions' rows, so a condition kept again later is not seen by a
  word kept before.
- **The rest of a store bounded by what is live.** The walker's run gives back what is not live
  (above, "A store bounded by what is live"); six things still hold a store open. A loop that
  runs as one call of compiled code keeps what it makes until the call answers, and the next step
  of the walker gives it back: `(compile churn)` in a scratch program, a loop making one list a
  round for 300,000 rounds, stood at 922,980 nodes at most on this engine as on the one before.
  A run whose start the ledger makes due compiles its chosen recipes and then runs its program in
  the same store, which still holds what the choice left: with one full run's ledger,
  `ground/store-bounded.ck` began at 190,184 nodes and 6.03 MB of leaf bytes where a run entering
  the start saved after it began at 150,974 and 2.24 MB, and with 64 MiB the due run ran out of
  room (`full` of `by-content` in a full run, of `nodes` alone) while every later run held. A
  give-back right after the choice and a `layer` around its compiling each left those counts as
  they were, so what holds them is not yet known; builder-104's note keeps the ledger that makes
  it happen. The map, as read and run, not yet built. `(compile churn)` and `(lean.floor churn)` both end in
  the old emitter of `form/baseline.aarch64.ck`: the register-allocating `form.*` rows decline any
  body that builds with `tuple` (`form.y-searches`, read from the note `form.falls`), and outside
  `emit.floor` and `lean.floor` they are not asked at all. In the old emitter a self tail call puts
  back the saved registers and branches to the function's entry, so the frame is made again each
  round, and `acc` travels as a node made by `mki` (the call's mask says which argument is a
  node). Giving back there needs, at that branch: the node arguments, and only those, written to
  slots linked at the machine's roots (`code_holds` forwards a linked slot in place, so a bare
  number in one would be changed), an ask that gives back since `code_floor` only when the nodes
  have grown as `live` waits for, and the arguments read again from their slots after it. What
  is not known yet is whether code of the same landing can call such a function directly while
  its own registers hold nodes made since `code_floor`; those would not be roots. The stage's
  writer, `form/base.aarch64.ck`, has the means for its own loops (`base.linked`, `base.gives`,
  ask 252, `code_gives`). A give-back at the back edge of the `form.*` loops (`form.lowbody`), for
  a loop whose arguments are all bare numbers, was written and read by the lens, and was not
  kept: no run showed a loop that takes that path, and a first draft of it, which took its mark
  from a constant, made code that read a register numbered -1 and faulted the processor while the
  lens read a file. While a choice is open only its
  fails give back, so one `all` around a long count keeps the count. A handle kept as a number
  across a fail back past where its node was made can still name another node afterwards: the fail
  gives the node back, and only the giving back of what is not live keeps below such a handle. A
  number read from the region by `peek` names a place for its step only. And a run that asks the id
  of each node it makes, or holds a cell under each new key, keeps them all: an id and a key's
  content find their node again, so they hold it. A member of a shared region gives nothing back
  this way, and it is more than one step: a member settles each node it makes where no choice is
  open (`make`, and `commit` before each step), and a settled node's handle is every member's, in
  the index by content all of them read, so no member can know alone that one is not held. What
  could be given back alone is what a member has made and not yet settled. That needs settling to
  wait: nodes stay the member's own until a handle would leave it (a cell or a note another reads,
  a letter, an answer, a binding in the catalogue) or until they have grown enough, are then
  marked from what the member holds as `live` marks, and only what stays is settled. The places a
  handle leaves a member are not listed anywhere yet; that list is the first piece. Seen by
  `./fb show` of a named run: `nodes`, `at most`.
- **Numbers in `code-or-walker` not yet read as answer or size.** `ground/code-or-walker.ck` holds
  55714284 and 400000, 1152/214/288, 300/71 and 270 as they came out, not yet read as what they
  mean. Its cases no longer pin whether the emitter compiled them: like code-on-nodes,
  code-without-search, code-searches and code-hands-answers, each case of its `try` answers the
  answer walked and compiled agree on, or `("differs" (walked other))`, and the program ends with one
  invariant, that some case ran as code (`make ask Q='saved("labels-of-compiling")'` answers
  nothing; its answer, run twice in one pair of folders, is the old expectation with the 79 labels
  taken off and that `yes`). Coverage counts became "something was covered", and step
  thresholds became "fewer steps where it was compiled". Known by running them on a planted
  emitter that declines half of what it compiled (they pass; main's rows failed there), one whose
  code answers 7 (they fail with `differs`) and one that compiles nothing (the invariant fails).
  The scripts are builder 112's, in the session scratchpad, and are not kept.
- **More of the warm start.** Only macOS has it: the executable's identity is its `LC_UUID`, which
  `region/rest.ck` reads from the mach header the loader holds in memory, and on Linux no build id
  is read, so every start there is cold. The Metal package, the Metal
  image's first part and `share/all.ck` load, are saved, and leave their opening to run after the
  start; the opening itself is not saved, so a warm Metal image start still asks the device (839 M
  instructions and 29.7 ms against 1,360 M and 51.7 ms cold). A start that runs any code is cold,
  compiled code too: nothing yet tells code the compiler made, which reads only what it is given,
  from code that reads anything. Builder 113 (Cursor, 2026-12-07): `form/warm-start.ck` owns that gap as Form
  (`nums.load-search`): parts name linux-no-build-id / metal-opening-not-saved / code-start-always-cold /
  rest-not-component; `warm-start-emit` refuses with `refuse-not-yet`; `form.warm-start` answers
  `warm-start-gap-held`. Linux warm identity, saved openings and compiler-code distinction are not written.
  Known by running: `ground/warm-start-gap.ck` (17 meaning yeses). The layout facts an image is checked against (offsets, sizes, counts: the
  first 28 of a row `fb.facts` of the layout nodes) are the second part of the seed `ice/seed.ck`; `region/rest.ck`
  fills in what this process decides (the share, the places of the text, the rooms and the stack, the allowance)
  from the head, and reads the identity itself, which costs a start 2.6 M instructions more (warm 54.8 M
  against 52.2 M). The name, the gate, the saver and the directory's size are
  recipes of `region/rest.ck`, which every start with files before its program reads, and the saver
  reads the writer of records, `form/nodes.ck`, from beside the executable: a warm lens
  flow takes 29.2 M instructions and 2.26 ms where the gate in C took 18 M and 1.53 ms. Images are kept by default in the user's cache, held
  to 256 MB or a sixteenth of the free disk by removing those used longest ago. A page of
  an image is trusted as written: one byte changed in it is answered from, where a cold start
  answers otherwise; hashing every page of the lens image would cost 0.26 to 0.6 ms of its 1.67
  ms and read every page in. The node an image runs before it is entered may use only the
  operations of the bootstrap, the values it carries and the files beside the executable, since
  nothing is bound where it runs, so
  `region/rest.ck` is a `let` of recipes and not a component package; its 139 reads by a bare
  number are among those `make check-bare` counts. With images of other checkouts under the same start name, an entry
  gates them first in the order of their names: in this machine's folder a warm add start costs 60.1 M where its own image
  alone costs 49.4 M.
- **Linux default boot used to hang after the answer.** On Linux x86_64 (cloud, 2026-12-03 Asia/Makassar),
  a default start that injects `form/walk.ck` and `form/digest.ck` printed the program's answer, then
  stayed in `futex_wait` (~10 MB RSS, 0% CPU) until killed. Framebuffer samples during the hang already
  showed `mode done` and `outcome node 42`; breadcrumbs showed `pthread_join` had returned and
  `atexit(unseen)` had run — the wait was in the host's `exit` / `_dl_fini` on `_rtld_global`, not in
  the walker. Cause: `region/rest.ck`'s `symbol-of` and stats `pick` pass Apple's `RTLD_DEFAULT`
  (`(void *)-2`) into `dlsym`. On Linux that faults inside the loader with its lock held; the
  bootstrap's `crashed` handler `siglongjmp`s out, so the lock is never released and a later `exit`
  waits forever. Known by reproducing with `CK_FB`, sampling `/proc/pid/syscall` (futex in
  `ld-linux`), and by `dlsym((void *)-2, …)` alone SIGSEGV'ing on this host. `CK_NO_BOOT=1` never
  called rest (no start files) and exited. Fix in the bootstrap: `h_dlsym` maps `-2` to
  `RTLD_DEFAULT` on non-Apple hosts and is what the seed door and `fb->d.symbol` name; after it,
  `./ck run ground/add.ck` exits 0 with `node [#4 2a]` and the published region matches. Rest no
  longer faults `kind` on Linux: `uuid-of` returns a sentinel identity when `_dyld_get_image_header`
  is absent, so digests and the kept-code folder open; whole-region `*.image` enter still does not
  happen here (no Apple `snapshot()`, no ELF build-id). How known: live runs before/after the
  wrapper; stderr of default boot is quiet on this host; `make check-bml` completes under default
  boot.
- **The kept start leaves were not keyed by their compiler, 2026-12-04.** On `d7ad8b6` `make check-header` failed on AArch64 macOS
  ("the walker's leaf is the one an image of the compiler before its change holds"): `form/walk.ck` and `form/digest.ck` named a
  kept leaf by the recipe and the host only, so after a change of `form/baseline.aarch64.ck` a start read the leaf the old compiler
  wrote (from `cae5c89`; the same run then stopped before two later cases that it also broke). The name now takes the ids of the
  compiler's files, found from the nodes (`form/built.ck`: `form/compile.aarch64.ck` and, on x86, `form/floor-x86.ck`, with every file
  stepped on their spine of `seq` and `layer`; digest on AArch64 adds `form/digest.aarch64.ck`): a default start walks 550 thousand
  steps warm where 514 thousand. The kept-lens case counts the lens's files (the start leaves lie in the same folder), and the
  library-more case runs its default start twice in a digests folder of its own, since a start that writes a kept leaf is not saved.
- **`check-live` waits on states, 2026-12-04.** It read a counter right after installing it and gave the asked run 10 s to open its
  region; at load 17 the first read found no addition yet, or the region was not up. The install now reads the counter in the same
  ask (so a read with no addition between is taken on every run), each later read waits for the count it expects, the wait for a
  region is the 60 s the wait for the run's end has, and under `make check-deep` the asked run starts 11 s late. The door's and
  the HTTP route's peer says on a fifo that it listens, and the check opens the door when it has read that: it waited for the
  socket file, which is there from `bind`, before `listen` (builder 128 saw `no-file` at load 30; builder 136 did not see it
  in 240 rounds at load 25, so the wait is right by construction, not by a count).
- **A check ends what it starts.** A recipe that starts runs begins its exit trap with `ends` (`$(ends_started)`), which takes
  everything its shell started, and a signal leaves by that trap. A shell killed outright runs no trap: `ground/long-held.ck`,
  `ground/heat-care.ck` and the endless member of `ground-isolated` therefore end when the process that started them is gone, and
  the first two also after 15000 waits of 20 ms (`ground/while-started.ck`). `check-live` plants a failure, a signal and a
  `kill -9` midway and holds that none leaves a process. `make check-full` and `make check-deep` start each target in a process
  group of its own, so ending those is a guard's work: a process in a group of its own, started by the run's shell, that waits
  until the shell is gone and then ends every group the run listed (each target names itself there before it leaves the run's
  group) and the run's region process, and takes the run's folder away; a lane that finds the shell gone tells nothing more
  and ends. `check-live` plants a run with one such target: left to end it ends with its target and the folder goes (a guard
  that is a job of the run's shell is waited for with the lanes, and the run never ends), and with its whole group killed, and
  then its shell alone, neither the target's process nor the folder is left (without the guard it fails). Seen 2026-12-05 on `make check-full`
  itself, killed 20 to 40 s into its targets: nothing of its processes or its folder 3 s after a kill of its group, and 15 s
  after a kill of its shell alone.   Left: what a target's own exit trap would have taken, since the guard kills outright (the
  one group kill that looked left two ignored files in the tree, `.ck-places.run` and `.ck-printer.run`), and the region
  named in `.ck-run`, which the next run drops. Builder 124 (Cursor, 2026-12-08): `form/check-ends.ck`
  owns that gap as Form (`nums.load-search`): parts name trap-lost-on-guard-kill / leftover-ck-scratch /
  region-ck-run-deferred / kill-skips-exit-trap; `check-ends-emit` refuses with `refuse-not-yet`;
  `form.check-ends` answers `check-ends-gap-held`. Soft end that preserves traps, scratch scrub on kill
  and dropping the region with the guard are not written. Known by running: `ground/check-ends-gap.ck`
  (17 meaning yeses).
- **Content-keyed start leaves on Linux (no whole-region image), 2026-12-03 Asia/Makassar.** Default
  start's walk/digest leaves are kept beside the digests as `ck:kept/…-start`. `form/start-keep.ck`
  is a named component package (resolved through `nums/resolve.ck`, names beside the nodes); walk and
  digest load it with `nums.load-search`. A miss loads `form/floor-x86.ck` (or the AArch64 path),
  compiles, writes the file and holds; a hit packs the bytes with the host ABI blueprint and holds
  without the floor. `make check-native` pins meaning in place: two `./ck run ground/add.ck` in one
  digests folder both print `node [#4 2a]`, at least three `*-start` files stand, and the second
  start's FB step count is under half the first's. On this Linux x86_64 host: cold ~3.44 M steps,
  warm ~0.51 M (~6.7× fewer; nums/search loads with the package), born-code visible in `./fb show`,
  no `*.image` in the images folder. Disk seal of those leaves is the kept-code write on miss;
  whole-region image seal stays Apple-only and is not the warm contract exercised here.    Builder 544 (Cursor, 2026-12-08): `form/content-keyed.ck` owns that gap as Form (`nums.load-search`):
    parts name ck-kept-start-leaves / start-keep-nums-load-search / warm-steps-under-half-cold / whole-region-image-apple-only; `content-keyed-emit` refuses with `refuse-not-yet`;
    `form.content-keyed` answers `content-keyed-gap-held`. Holding content-keyed start leaves on Linux under a whole-region image warm contract instead of Apple-only image seal beside ck:kept start-keep for that tip into Form is not written. Known by running:
    `ground/content-keyed-gap.ck` (17 meaning yeses).

- **Walk-vs-emit estimator from shape + heat, 2026-12-03 Asia/Makassar.** `form/estimate.ck` is a
  named component package: `estim.nodes` / `estim.shape` (recipe body unwrapped), `estim.mark` (100),
  `estim.min-shape` (2), `estim.decide` / `estim.for` (notes `estim.last` as shape, heat, decision).
  Emit only when heat ≥ mark and shape ≥ min; otherwise walk. `form/heat.ck` loads it and compiles
  at the hundredth call only when the estimator says emit. `ground/estimate-walk-or-emit.ck` pins
  meaning in `make check-native`: cold/small/cool → walk, hot mid and hot fib → emit; fib 20 under
  heat agrees with walk (6765); fib's shape meets `estim.min-shape` (count not pinned). FB outcome
  carries the emit decision. Stage folder policy uses the same estimator (`estim.stage`).
- **Heat crystallize as the default lane policy, 2026-12-03 Asia/Makassar.** `form/heat-policy.ck`
  is a named component package (`heat.done` / `heat.mark-hot` / `heat.mark-skip`). `form/heat.ck`
  loads it with the estimator; `heat.lane` notes `heat.policy` as `"lane"` and installs the watcher
  as that lane's default. At the mark, emit compiles when the estimator agrees and notes `heat.hot`
  (truthy compile result — portable across code blueprints); walk or a refused compile notes
  `heat.skip` with the decision and stops per-call counting for that recipe. Hot recipes skip the
  counter entirely; `heat.done` is true for both hot and skipped. `ground/heat-default-policy.ck`
  pins in `make check-native`: mid crystallizes (answer 6 equals the cold walk), count stays 100
  after further calls, shape-1 stays walk/skip and not hot while `heat.done`; FB outcome carries
  `lane`, `walk`, and `estim.last`. Not the optimizing tier. Follow-up (Codex P2): done recipes
  still advance `heat.watch` and unbind `call` past 10000; `ground/warms-itself.ck` pins answers,
  `heat.done`, frozen counts, and watcher rest — not the old 127/101/10000 call totals.
- **Optimizing fold on the heat lane, 2026-12-03 Asia/Makassar.** `form/opt.ck` is a named
  Form module (stack/register fold: `+ 0` / `- 0` and copy-prop of simple `let`s). `form/heat.ck`
  loads it; when `heat.lane` crystallizes, it folds, `compile`s the folded recipe, and binds
  the entry to that compiled implementation (not to the folded recipe). It notes
  `heat.opt` / `heat.opt-last` as `(fold, shrunk)` — opt class and whether nodes after fold
  are fewer than before — then drops tracking. On this Linux x86_64 host a fat mid that
  baseline `compile` refuses becomes hot after fold; cold walk and hot agree at 6.
  `ground/heat-opt-fold.ck` pins answer agreement, hot/`heat.done`, `(fold, yes)`, and lane
  policy in `make check-native` — not recipe sizes. Not the whole stage-6 CFG/e-graph
  catalog — one owned opt class on the hot lane.
- **Unbox on the heat crystallize lane, 2026-12-03 Asia/Makassar.** `form/opt.ck` gains
  `opt.unbox`: peel `child`/`count` of tuple/list literals (`join list (all (choice …))`)
  and let-bound lists, after fold. `opt.apply` is fold then unbox then notes `opt.applied`
  as the last class that shrunk (`unbox` or `fold`). Heat still compile+binds the applied
  recipe and records `heat.opt-last` as `(class, shrunk)`. A boxed mid
  `(let t (tuple (n+0) 1) …)` that fold alone cannot compile becomes hot after unbox;
  walk and hot agree at 6. The same `ground/heat-opt-fold.ck` pin now expects
  `(unbox, yes)` in `make check-native` with FB unbox evidence — not sizes. Not CFG/e-graph;
  not unroll/reg-alloc yet. Codex P1 (2026-12-03): unbox only when each tuple element is
  single-answer (`opt.parts-single?`); raw `list` child peels are quoted so data stays data.
  Pin holds multi-count and raw-list agreement after `opt.apply`.
- **Unroll on the heat crystallize lane, 2026-12-03 Asia/Makassar.** `form/opt.ck` gains
  `opt.unroll`: expand a constant-trip self-tail accumulator
  `(call {k acc | (if (k = 0) acc (call (self) (k - 1) UPDATE))} N INIT)` (including
  `close` over outer args) into nested UPDATEs, after fold and unbox. `opt.apply` is
  fold → unbox → unroll and notes `opt.applied` as the last class that shrunk. Heat
  compile+binds the applied recipe; a 3-trip `(acc + n)` loop that fold/unbox cannot
  compile becomes hot after unroll; walk and hot agree at 15. Same `ground/heat-opt-fold.ck`
  pin expects `(unroll, yes)` with FB unroll evidence, and keeps multi/raw/boxed unbox
  contracts — not sizes. Not CFG/e-graph; not reg-alloc yet.
- **Register-use vs memory on the heat crystallize lane, 2026-12-03 Asia/Makassar.**
  `form/opt.ck` gains `opt.reg`: eliminate a single-use, single-answer `let` that does not
  rebind its name (frame store/load) by substituting into the body, after fold, unbox and
  unroll — preferring the emitter's register/expression chain. `opt.apply` is
  fold → unbox → unroll → reg and notes `opt.applied` as the last class that shrunk. Heat
  compile+binds the applied recipe; nested single-use lets `(let a (n+1) (let b (a+2) …))`
  that fold/unbox/unroll cannot compile become hot after reg; walk and hot agree at 15.
  Same `ground/heat-opt-fold.ck` pin expects `(reg, yes)` with FB reg evidence, and keeps
  multi/raw/boxed unbox plus loop unroll contracts — not sizes. Codex P1 (2026-12-03):
  inline only `opt.pure?` arith/compare trees (not `when`/`held`/`note`), and refuse when
  an initializer's free arg is rebound in the body (`opt.free-rebound?`). Pin holds
  failish and capture agreement after `opt.apply`. Not CFG/e-graph.
- **CFG constant-guard peel on the heat crystallize lane, 2026-12-03 Asia/Makassar.**
  `form/opt.ck` gains `opt.cfg`: peel a two-arm `choice` whose first arm is
  `seq (cut (need yes|no)) THEN` — the surface `if yes` / `if no` — to THEN or ELSE,
  after fold, unbox, unroll and reg. `opt.nodes` sums child sizes so class notes track
  real shrink. `opt.apply` is fold → unbox → unroll → reg → cfg and notes `opt.applied`
  as the last class that shrunk. Heat compile+binds the applied recipe; a guarded
  nested-let mid `(if yes (let a …) …)` that prior passes leave behind a live branch
  becomes hot after cfg; walk and hot agree at 15. Same `ground/heat-opt-fold.ck` pin
  expects `(cfg, yes)` with FB cfg evidence, and keeps unbox, unroll, reg, failish and
  capture contracts — not sizes. Codex P1/P2 (2026-12-03): refuse peel when the selected
  arm's `cut` would escape to an outer choice (`opt.cut-escapes?`); peel literal `if no`
  to the else arm (do not gate on `(when cond …)`). Pin holds cutty and falsy agreement
  after `opt.apply`. Not full e-graph; not ELF.
- **CFG constant-predicate peel (eq/lt) on the heat crystallize lane, 2026-12-03 Asia/Makassar.**
  `opt.cfg` peels not only literal `need yes|no` but leaf `eq` / `lt` whose both sides
  are leaves (`opt.const-yes?` / `opt.const-no?`), after fold → unbox → unroll → reg.
  A mid `(if (1 = 1) (let a …) …)` that prior passes leave as a live compare guard
  becomes hot after cfg; walk and hot agree at 15. Same `ground/heat-opt-fold.ck` pin
  expects `(cfg, yes)` with FB cfg evidence, and keeps unbox, unroll, reg, cutty, falsy,
  plus eq-false, lt-true, and non-int `lt` recover agreement after `opt.apply` — not
  sizes. Codex P2 (2026-12-03): fold `lt` only when both leaves are `int`
  (`opt.int2?`); leave text/byte compares unchanged so recover still sees the kind
  fault. Not full e-graph; not ELF.
- **Arithmetic const-fold on the heat crystallize lane, 2026-12-03 Asia/Makassar.**
  `opt.fold` evaluates `add` / `sub` / `mul` when both sides fold to int leaves
  (`opt.int-leaf?`), still peels `+ 0` / `- 0` / `* 0` / `* 1`, and leaves raw
  `list` literals untouched so data stays data. A mid `((1 + 2) = 3)` nested-lets
  that prior passes left as a live guard becomes hot after cfg; walk and hot agree
  at 15. Same `ground/heat-opt-fold.ck` pin expects `(cfg, yes)` with FB cfg
  evidence, plus fold of `1+2`/`5-2`/`2*3` to 3/3/6, and keeps prior contracts —
  not sizes. Codex P1 (2026-12-03): const add/sub/mul bind the arithmetic result and
  keep the original op on overflow (`opt.const-add` / `const-sub` / `const-mul`);
  mul does not drop a non-int operand on `* 0` / `* 1`. Pin overflow keep and
  mulzero fault agreement after apply. Not full e-graph; not ELF.- **When / dead-arm peel on the heat crystallize lane, 2026-12-03 Asia/Makassar.**
  `opt.cfg-peel` now recognizes `when` as `seq` of `need` then body (`opt.when?`): a const-yes
  guard peels to the body; a const-no guard drops the dead body and keeps the `need` so the
  offer still fails. Heat mid `(when ((1 + 2) = 3) (lets…))` crystallizes with `(cfg, yes)`;
  `whenfalse` / `whentrue` apply agreements pin the dead-arm contract beside prior if/eq/lt,
  overflow-keep and mul-zero kind pins — not sizes. Not full e-graph; not ELF.

- **Minimal acyclic e-graph on the heat crystallize lane, 2026-12-03 Asia/Makassar.**
  `opt.egraph` normalizes right-const add/sub chains (`opt.norm-add` / `rebuild-add`) and turns
  algebraic equalities with the same base into `yes` (`opt.norm-eq?` / `same-base?`), leaving
  raw `list` data untouched like fold. Wired in `opt.apply` after fold as class `egraph`.
  Heat mid `((n+1)+2)=(n+3)` then-lets crystallizes with `(cfg, yes)` via that unlock; walk and
  hot agree at 15. Same `ground/heat-opt-fold.ck` pin expects `(cfg, yes)` with FB cfg evidence,
  plus `((n+1)+2)=(n+3)` apply call agreement to `yes`, and keeps prior contracts — not sizes.
  Codex P1 (2026-12-03): do not rebuild add/sub into identity or peel eq to bare
  `yes` — that drops overflow and kind faults (`(n+1)-1`, `(n+1)=(n+1)` on text).
  Algebraic if-peel stays in `opt.cfg-peel` only when the const offset is non-zero and
  the then-arm uses the arg base; cancel/eqself/max/text agreements pinned in ground.
  Builder 127 (Cursor, 2026-12-08): `opt.egraph` again flattens right-const add/sub
  chains when the normalized offset is non-zero (`rebuild-add`); identity cancel
  (`k = 0`) and eq→yes stay out. `((n+1)+2)` shrinks under egraph; cancel/eqself/
  leftov overflow and kind pins hold. How known: `ground/heat-opt-fold.ck` chain
  shrink + meaning; `CK_FB=/ck.egflat`. Not left-const; not code-leaf Form apply;
  not ELF.

- **E-graph right-const mul flatten, 2026-12-08 Asia/Makassar.** Builder 133:
  `opt.norm-mul` folds right-const mul only while factors stay positive, so
  `((n*2)*-1)` at `0x4000000000000000` still faults after `opt.apply`. Positive
  chains flatten: `((n*2)*3)` → `(n*6)` (blueprint mul, factor 6, meaning 30).
  How known: `ground/heat-opt-fold.ck` meaning/overflow pins (not node-count);
  `CK_FB=/ck.egmul`. Not distribute; not left-const; not code-leaf Form apply;
  not ELF. Darwin gaps left alone.

- **E-graph distribute mul over right-const add/sub, 2026-12-08 Asia/Makassar.** Builder 140:
  `opt.distrib-mul` rewrites `((n+k)*f)` / `((n-k)*f)` to `(n*f)±(k*f)` only when
  `0 < k` and `0 < f` (same overflow keep as mul flatten). Negative factors stay
  as mul. How known: `ground/heat-opt-fold.ck` distrib meaning pins (add/factor 3,
  meaning 18) and dneg keep; `CK_FB=/ck.egdist`. Not left-const; not code-leaf
  Form apply; not ELF. Darwin left alone.

- **E-graph commute left-const mul, 2026-12-08 Asia/Makassar.** Builder 144:
  `opt.commute-mul` rewrites `(k*n)` to `(n*k)` when the left child is an int leaf
  and the right is not, so `opt.norm-mul` / `opt.distrib-mul` can fire on the
  right-const form. Positive left chains flatten (`((2*n)*3)` → `(n*6)`); left
  distribute `(3*(n+1))` → `(n*3)+3`; negative left factors commute then stay mul.
  How known: `ground/heat-opt-fold.ck` leftmul/leftchain/leftdist meaning pins and
  leftneg keep; `CK_FB=/ck.egcomm`. Not code-leaf Form apply; not ELF. Darwin
  left alone.

- **E-graph flatten left-const add chains, 2026-12-08 Asia/Makassar.** Builder 146:
  `opt.commute-add` rewrites `((k+n)+m)` to `(n+(k+m))` when both outer addends are
  int leaves and `const-add` of them stays an int leaf. Bare `(k+n)` is left alone
  so leftov overflow keep (`lov1 = 99`) still holds under `opt.apply`. How known:
  `ground/heat-opt-fold.ck` leftadd/leftaddchain meaning pins + leftov; `CK_FB=/ck.egcadd`.
  Not code-leaf Form apply; not ELF. Darwin left alone.

- **E-graph double-add strength, 2026-12-08 Asia/Makassar.** Builder 149:
  `opt.double-add` rewrites `(n+n)` to `(n*2)` when both addends are the same node,
  then mul flatten/distrib can fire (`((n+n)*3)` → `(n*6)`). How known:
  `ground/heat-opt-fold.ck` addself/addselfmul meaning pins; `CK_FB=/ck.egdbl`.
  Not code-leaf Form apply; not ELF. Darwin left alone.

- **E-graph zero-sub cancel, 2026-12-08 Asia/Makassar.** Builder 151:
  `opt.zero-sub` answers yes when a sub's parts are the same node; `opt.egraph`
  then rewrites that sub to `0` (predicate, so `0` is not a falsy miss).
  `((n-n)+5)` → `5`. How known: `ground/heat-opt-fold.ck` zerosub/zerosubadd
  meaning pins; `CK_FB=/ck.egzsub`. Not code-leaf Form apply; not ELF. Darwin
  left alone.

- **E-graph same-base add combine, 2026-12-08 Asia/Makassar.** Builder 153:
  `opt.combine-add` rewrites `((n+k)+(n+m))` to `((n+n)+(k+m))` when both sides
  are right-const adds on the same base and `const-add` of the offsets stays an
  int leaf; double-add then yields `(n*2)+(k+m)`. How known:
  `ground/heat-opt-fold.ck` samebase meaning pins (15; mul factor 2, addend 5);
  `CK_FB=/ck.egcomb`. Not code-leaf Form apply; not ELF. Darwin left alone.

- **E-graph factor common mul, 2026-12-08 Asia/Makassar.** Builder 155:
  `opt.factor-mul` rewrites `((n*k)+(n*m))` to `(n*(k+m))` when both muls share
  the same left base, both right factors are positive int leaves, and
  `const-add` of the factors stays a positive int leaf. How known:
  `ground/heat-opt-fold.ck` factormul meaning pins (25; factor 5); `CK_FB=/ck.egfac`.
  Not code-leaf Form apply; not ELF. Darwin left alone.

- **E-graph factor common sub, 2026-12-08 Asia/Makassar.** Builder 156:
  `opt.factor-sub` rewrites `((n*k)-(n*m))` to `(n*(k-m))` when both muls share
  the same left base, both factors are positive int leaves, `m < k`, and
  `const-sub` stays a positive int leaf. How known: `ground/heat-opt-fold.ck`
  factorsub meaning pins (15; factor 3); `CK_FB=/ck.egfsub`. Not code-leaf Form
  apply; not ELF. Darwin left alone.

- **E-graph same-base sub combine, 2026-12-08 Asia/Makassar.** Builder 159:
  `opt.combine-sub` rewrites `((n+k)-(n+m))` to `(k-m)` only when the shared
  base is an int leaf and both `const-add`s succeed (overflow silence kept on
  symbolic bases). How known: `ground/heat-opt-fold.ck` samebasesubc → 3,
  symbolic shape kept, apply/walk agree at `maxi`; `CK_FB=/ck.egcombsub`.
  Not code-leaf Form apply; not ELF. Darwin left alone.

- **E-graph same-base mul combine, 2026-12-08 Asia/Makassar.** Builder 167:
  `opt.combine-mul` rewrites `((n*k)*(n*m))` to the product of both factors
  only when the shared base is an int leaf and both `const-mul`s (and the outer
  product) stay int leaves. How known: `ground/heat-opt-fold.ck` samebasemulc →
  294, symbolic shape kept as `mul`, apply/walk agree at `maxi`;
  `CK_FB=/ck.egcombmul`. Not code-leaf Form apply; not ELF. Darwin left alone.

- **E-graph factor bare same-base as one, 2026-12-08 Asia/Makassar.** Builder 171:
  `opt.factor-one` rewrites `((n*k)+n)` / `(n+(n*k))` to `(n*(k+1))` and
  `((n*k)-n)` to `(n*(k-1))` when coefficients stay positive int leaves. How
  known: `ground/heat-opt-fold.ck` factorone/factoroneL → 15 (factor 3),
  factoronesub → 20 (factor 4); `CK_FB=/ck.egfone`. Not code-leaf Form apply;
  not ELF. Darwin left alone (#150 B170 route-real).

- **E-graph factor common right mul, 2026-12-08 Asia/Makassar.** Builder 173:
  `opt.factor-right` rewrites `((n*k)+(m*k))` to `((n+m)*k)` and
  `((n*k)-(m*k))` to `((n-m)*k)` when both right factors are the same positive
  int leaf. How known: `ground/heat-opt-fold.ck` factorright → 30 (factor 3),
  factorrightsub → 0 (factor 5); `CK_FB=/ck.egfright`. Not code-leaf Form
  apply; not ELF. Darwin left alone.

- **E-graph factor bare same coeff, 2026-12-08 Asia/Makassar.** Builder 175:
  `opt.factor-coeff` rewrites `((n*k)+k)` / `(k+(n*k))` to `((n+1)*k)` and
  `((n*k)-k)` to `((n-1)*k)` when the coefficient is a positive int leaf; result
  returned without re-egraph so distrib cannot undo. leftdist/distrib shape pins
  retargeted to mul NF. How known: `ground/heat-opt-fold.ck` factorcoeff/L → 18
  (factor 3), factorcoeffsub → 12 (factor 3); `CK_FB=/ck.egfcoeff`. Not
  code-leaf Form apply; not ELF. Darwin left alone (#155 B176 kinds-place).

- **Linux Live FB ask without Apple snapshot / whole-region image, 2026-12-03 Asia/Makassar.**
  Cold `./ck text region/ask.ck region/all.ck` failed with `not bound: region/all.ck` because
  `share/load.ck` always `arm.encode`d `share.leaves` (aapcs64 `casal`); on amd64-sysv that
  `need` failed with nothing/`empty`. `share/load.ck` now skips ARM keep-leaves when
  `(host-target)=amd64-sysv` after loading host/layout/share (host/all still runs `sysv.setup`).
  `region/far.ck`'s `far.watch` / `far.leave` call bootstrap `(host "shm_open"|mmap|…)` instead of
  `share.ask` / `share.open-door`, and read `st_size` at 48 on amd64-sysv (96 on aapcs64). How
  known: `region/all.ck` answers `node yes`; ask of a live `ground/long-held.ck` returns
  `(list "node" 3)` for `(add 1 2)`; `make check-live`'s live section installs a counter and
  reads it rising (FB list/cost while it runs). No `*.image` enter; content-keyed start-keep for
  walk/digest unchanged. Not ELF build-id; not dual crystallize; heat care uses this ask bind.
    Builder 542 (Cursor, 2026-12-08): `form/linux-image.ck` owns that gap as Form (`nums.load-search`):
    parts name no-whole-region-image-enter / content-keyed-start-keep-only / no-elf-build-id / no-dual-crystallize; `linux-image-emit` refuses with `refuse-not-yet`;
    `form.linux-image` answers `linux-image-gap-held`. Holding Linux live FB ask to a whole-region image enter, with ELF build-id warm seal and dual crystallize beside content-keyed start-keep for that tip into Form is not written. Known by running:
    `ground/linux-image-gap.ck` (17 meaning yeses).

- **Heat crystallize care board over live ask, 2026-12-03 Asia/Makassar.** `form/heat.ck`
  notes `heat.board` as an empty list on `heat.lane`, and on each crystallize appends a row
  `(tuple "crystallize" (opt.class) shrunk)` beside `heat.opt-last`. `ground/heat-care.ck`
  crystallizes a cfg mid, parks until `(held "care-end")`, and returns answer, opt-last,
  policy, and board. How known: while it parks, `region/ask` of `(held heat.board)` returns
  `(list "node" (list (list "crystallize" "cfg" yes)))`; after care-end the run answers the
  pinned tuple and the FB carries crystallize. Folded into `make check-native` (86/86). Not a
  richer care UX; not dual crystallize; not ELF.

- **A lean tier for a hot part, swapped back on request, 2026-12-06 Asia/Makassar.** `form/lean.ck` makes a second
  implementation of a recipe with the baseline emitter (`compile`, which reads nodes inline and asks only when a
  read does not fit), keeps it beside the stage's code as a form (`lean.know`), and binds either by `fast`
  (`lean.put`, `lean.use`, `lean.off`; `lean.on` makes, then lands only if no request for the full form came
  meanwhile). A request from the run or from another process (`region/ask`) takes effect inside a call that is
  running, at its next loop head, through a deopt map (builder 96): `lean.map` walks the root's recipe along its
  tail, and where a `let` takes the answer of a self-recursive loop whose every self-call is a tail, it binds that
  loop again as two points, `head` (asks `lean.turn`, a read of the region's asked and answered heads, then goes on
  as the loop) and `go` (the loop without the ask), and the rest of the `let` as a point `then`; each point gets
  both forms (`base.leaf` and the lean compile), and `lean.put` binds a root's points with it. When `lean.turn`
  holds, the code answers a `lean.go` node holding the frame (the point and its arguments, and the `then` with
  the place it binds); the bootstrap walks a node under the entry the cell of `fast` names as the rest of the
  call (one line of `ck.c`), so the ask has its turn, and `lean.go` calls the point in whatever form is bound
  then. The chooser leaves a point to its root (`lean.root`). How known: `ground/lean-swap.ck`
  loops a recursive sum over a tree 364 nodes wide, notes at each call which form it began in and which form was
  bound at its first turn, and `check-native` drives it from a second process: lean, swapped back, lean and
  swapped back, a swap back asked when the making is over and the landing waits (the program holds at that state
  until the asker says go on, and the full form stays), a swap asked while a lean call runs (that call's first
  turn finds the full form bound: it went on in the other form inside the call, answering the same), and 24
  requests from a process killed at random; the answers (`lean-bad`) and the leaf the binding holds for each form
  (it differs, and the full one comes back) stay as pinned. `ground/code-on-nodes.ck` runs 29 programs on the lean code against the walker (walked or declined
  as the full code does) and one planted wrong lean (a different recipe) that is seen as different. Measured on
  the loop: 2.3 calls of the 30,000-step sum a second with the stage's code, 24 with the lean code, 2.3 again
  after the swap back; the request to a lean form installed took 0.45 s for four recipes and a swap back is
  answered in 0.06 s. Why the stage's code is slow: a count of what compiled code does beyond the answer showed the
  journal, the entry checks, the landing bookkeeping and the walked ledger at under 2 percent of a run each, and
  the asks for every node read at most of it (inline reads of the same flows in a scratch tree took the Java
  render from 1.89 s to 1.59 s and the kind check from 1.97 s to 1.75 s on a warm folder); that change is in the
  tree now (next entry). Not the entry checks stripped (nothing proves them yet).
  Builder 121 already owns that stage residual via `form/stage-asks.ck` (restated here).
  Where code's instructions go now, counted exactly by stepping one run (builder 93, a scratch build that single-steps
  the thread). `saved("bare-reads")` over `form/read.ck` alone, code made: 21.0 M instructions, 4.8 M in born code,
  14.5 M in the bootstrap, 1.7 M in libraries. Of the bootstrap's: a number argument made a node at a function's
  entry (an ask of `quote`, `emit.begin-tail`) 5.6 M at about 277 each, `held` 3.3 M at 446, `join` 2.4 M at 641, the
  node of a constant made after the seed (`emit.const`, an ask of `node` by its id each time) 1.4 M at 120, and C the
  code calls without an ask (`mki`, `base`, `mk`) 2.6 M. Marks were the largest (5.7 M at 88 each) and are no ask now
  (above, "A mark that changes nothing is no ask"). The remake leaf (`share/remake.ck`) makes a warm maker's start of
  55,558 nodes in 73.5 M instructions where the C loop it replaced takes 42.0 M: 1.75 times (2026-12-11, builder 131,
  counted by `proc_pid_rusage` around the making in a scratch build that can make the same start by that C; main
  before it, the same way, 76.0 against 41.6 on 54,994 nodes). A raw access's guard (`tst` of the high bits and the
  alignment, and a branch) is left out where `form.fill-proof` in `form/compile.aarch64.ck` proves it would pass: the
  base is narrow and aligned by its own range (`form.range-of`: a constant, a load of under 8 bytes, a `band`, a
  shift, and sums and products of these), or an access on that base ran before on every path to this one
  (`form.covers?`: an earlier place in the same region or one holding it, and a condition's region for its then arm,
  never its else, where a failing guard goes), or the base is such a base plus an offset its range keeps under 2^55.
  An access that ran proves its base mapped, its low 56 bits under 2^52; this processor ignores the top byte (a load
  at a base plus 2^62 read memory), so the offset stays under 2^55 to keep a carry out of it. A constant made in more
  than one instruction is made once before a loop's head (`form.hoisted`): a value's number is no longer its op's
  place, since `form.fill-cn` keys the copies of an op by its number. `ground/compiled-eval.ck` holds both: guards
  proven by an arm and by a base, with bases misaligned and past 2^62 declining, against answers known by how the
  memory was laid, and a loop whose arms share a wide constant against the walker; a guard dropped, the else arm
  covered, an offset's alignment or width unchecked, and the numbering by place are each seen there. An answer takes
  its target's register when no branch between them leads past the set (`form.closed?`), and a call does not put
  back over its answer the register it answers in, both held there too. Where the rest goes, by stepping a start of
  21,213 nodes (19.3 M, before the constant was kept): copies between registers 13 in 100, the guards still run 10 (a quarter fewer than before),
  saves of x19 to x26 6, an add before `ldar`/`stlr` 4. Not cut: the guards in the loops over children and bytes,
  whose index grows each round with no bound the compiler sees (a bound, or one guard of the loop's last address
  before it, is not written), and the saves in functions that call nothing (2 in 100: a light function keeps its
  answer in x19 and its fault word in x26, so both pairs are saved whatever it does).

- **The system chooses what is hot, 2026-12-09.** A binding's record has `coded` (`region/layout.ck`): the
  clock's nanoseconds in its code where the walker called it at the outermost call, written by the bootstrap on the
  lines it had, and `make ask Q='region("/ck.name") saved("hot")'` answers the bindings by it. `form/hot.ck` reads
  those rows: `lean.hot` gives the bindings with code whose time has reached a heat, `lean.choose` asks the decision
  of the component package `form/hot-chooser.ck` for each (cool below the heat, lean already, the full form asked
  for, or lean) and gives a pure one its lean form with `lean.on`, taking as the full form the one its binding
  holds, and `lean.tend` looks only when the run's whole time in code has grown by a heat since it last looked, so a
  round that finds nothing costs about ten microseconds. The heat is the row `lean.heat`, one second: making one
  recipe lean took 25 to 44 ms here and the lean form saved about a third of a round, so a second of heat repays the
  attempt many times over when it comes again; the number is a decision, changed by a note. A request for the full form
  stands until someone releases the part (`lean.free`). A making that fails or faults leaves the full form as the one
  asked for, so it is not tried again; that path is written and has not been seen run, since no recipe here made the
  lean compiler fail. How known:
  `ground/lean-swap.ck`'s loop calls `(lean.tend)` each round and names no part; in `check-native` the second process
  waits and sees `#1132` lean with no request made, the list of what the chooser chose `(list #1132)`, the full form
  back and held on request while the chooser goes on looking, the old requests as before, and the lean form given
  again once the root is released; `lean.hot` holds `#1132` at exactly its time and not one nanosecond above it. The
  rounds it timed took 86 ms in the full form and 57 ms in the lean one in that run (73 and 47 alone on the machine),
  which the check prints and no expectation holds. `ground/hot-chooser-gap.ck` runs the decision against a reference
  written as an ordered choice, below, at and above three heats for each form bound and asked: none differ, and a
  boundary planted one nanosecond off was answered with its 27 cases.

- **The stage's own code reads nodes inline, 2026-12-06.** `base.op` writes `count`, `byte`, `child`, `blueprint`,
  `leaf`, `handle` and `at` as the read path (`emit.read-path`, `emit.handle`) with the ask kept beside it as the way
  out of every guard, where each operand has the kind the operation takes (`base.mask` against `emit.mask`); an
  operand of another kind, an index out of range, a leaf asked for a child and a byte past the end go to the ask as
  before, which answers what the walker answers. Two causes found. The stage compiles `base.floor` from
  `form/baseline.aarch64.ck` and `form/base.aarch64.ck` only, and `emit.read?`, `emit.read-path` and `emit.handle`
  lived in `form/compile.aarch64.ck`: a stage made with a call to them faulted unbound (`emit.read?`, seen by running
  `form/stage.aarch64.ck` in an empty folder; a scratch tree of the session before saw `kind`), and `check-header`
  could not make its stage folder. They live in `form/baseline.aarch64.ck` now, which both files read; the seed
  vouches for them there. The recursive sum that differed in a lean form made inside the stage was not seen again:
  the lean-swap loop, run three times (the walker's start, the stage, and a tree whose guard on the operand kinds
  was taken out), answered the walker's sum every time (`lean-bad` 0), so the cause of that answer is not found,
  only that it does not stand with the names in the stage.
  Builder 246 (Cursor, 2026-12-08): `form/lean-cause.ck` owns that gap as Form (`nums.load-search`):
  parts name lean-sum-cause-unfound / stage-lean-diff-gone / guard-out-tree-agrees /
  cause-not-stage-names; `lean-cause-emit` refuses with `refuse-not-yet`; `form.lean-cause`
  answers `lean-cause-gap-held`. Naming and pinning the lean-sum cause is not written. How known: `ground/code-or-walker.ck` has a block that
  runs 630 reads (count, blueprint, leaf, handle, at, count of a count, child, byte, a child read as a node, a read of
  a read) over ten shapes (empty, int leaf, bytes leaf, empty bytes, a chain of 40, 300 wide, shared children, three
  and two children, one child) and eleven indexes (negative, in range, at the end, past it, huge, a node, a text)
  through `base.floor` against the walker, with 173 answers that are nodes and the rest nothing or a fault, none
  different; code that ran for each of the eleven that must run (the one that reads a node as an index is
  declined into the walker, as its kinds say); nodes made during the run (two reads of tuples made in code, a count
  of a list of 5,000) and a planted recipe (`child x (i + 1)`) seen as different. A planted emitter (the read path
  scaling the index by 8 instead of 4) made the seed fail to build and this ground answer `fault arg`, in a scratch
  tree, not kept as a check. By `/usr/bin/time -l`, empty folders, the fourth run (the third where it compiled
  earlier), `nums/kinds.ck` made: Java render 1.26 s and 28.8 G instructions to 0.51 s and 12.1 G (35.4 MB to 35.8 MB
  peak, 40,936 steps walked in both); kind check 2.14 s and 44.7 G to 1.70 s and 38.1 G (61.2 to 61.6 MB, 20.03 M
  steps in both); the reader over `form/compile.aarch64.ck` 0.44 s and 10.7 G to 0.38 s and 9.5 G, and over
  `form/keep.ck` 0.02 s and 0.59 G both; the delivery flow 59.3 and 51.9 s to 58.9 and 49.6 s with 361 M steps walked
  in both.   The run that compiles took as long (Java 10.7 s to 8.9 s, kind check 9.1 s to 8.6 s). Not done: the asks of
  arithmetic and `outcome` in the stage's code, the entry checks, a chooser. Builder 121 (Cursor, 2026-12-08):
  `form/stage-asks.ck` owns that gap as Form (`nums.load-search`): parts name stage-arith-asks /
  stage-outcome-asks / stage-entry-checks / stage-chooser; `stage-asks-emit` refuses with `refuse-not-yet`;
  `form.stage-asks` answers `stage-asks-gap-held`. Inline arith/outcome asks, entry checks and a chooser in
  the stage are not written. Known by running: `ground/stage-asks-gap.ck` (17 meaning yeses).

- **Div/mod const-fold on the heat crystallize lane, 2026-12-04 Asia/Makassar.** `opt.fold`
  evaluates `div` / `mod` when both sides fold to int leaves (`opt.const-div` /
  `opt.const-mod`), and keeps the original op when the arithmetic answers nothing
  (div-by-zero `"zero"`, overflow `"range"`) — same overflow-keep shape as add/sub/mul.
  Non-int operands stay as `div`/`mod` so kind faults still fire; there is no `/ 1` peel
  that would drop the kind check on a non-int dividend (Codex P2). How known:
  `ground/heat-opt-fold.ck` pins fold of `6/2`→3, `7%3`→1, int `/1`→5, zero keep, and apply
  agreements for zero + kind including `{n | (n / 1)}` on text; `make check-native` heat-opt
  pin (86/86) with FB cfg evidence. Not dual crystallize; not ELF.

- **E-graph left-const norm held back (overflow keep), 2026-12-04 Asia/Makassar.** A trial
  left-const arm in `opt.norm-add` let `opt.cfg-peel` drop guards whose intermediate
  `(k + n)` can overflow: `{n | (if (((2 + n) - 1) = (n + 1)) (n - 1) 99)}` at
  `0x7ffffffffffffffe` answers 99 cold but a peeled apply answered the then-arm. Left-const
  norm is not landed; `opt.norm-add` stays right-const only. How known:
  `ground/heat-opt-fold.ck` pins cold vs `opt.apply` both 99 on that boundary; right-const
  algebraic mid and div/mod / kind contracts unchanged in `make check-native` (86/86).
  Codex P1 on the trial. Not dual crystallize; not ELF.
    Builder 546 (Cursor, 2026-12-08): `form/left-const.ck` owns that gap as Form (`nums.load-search`):
    parts name left-const-norm-held-back / overflow-keep-guards / right-const-only-norm-add / peeled-apply-wrong-then-arm; `left-const-emit` refuses with `refuse-not-yet`;
    `form.left-const` answers `left-const-gap-held`. Landing left-const norm in opt.norm-add without letting cfg-peel drop overflow-keep guards, so cold and peeled apply agree on the 0x7ffffffffffffffe boundary for that tip into Form is not written. Known by running:
    `ground/left-const-gap.ck` (17 meaning yeses).

- **Stage folders decide through Form estim.stage, 2026-12-03 Asia/Makassar.** The Makefile no
  longer holds `STAGE_STEPS`. `estim.stage-shape` is keep→`estim.min-shape` else 0 (2026-12-04: it also asked for a use answered
  by code, which a run begun without the stage never has, so from `837ac72` no lane began in the stage again: on fresh keys the
  deep run's lanes answered nothing by code, `ground-files` walked 2.5 G steps where 1.0 G and the delivery lane 1.63 G where
  1.21 G; below);
  `estim.stage-heat` is walked steps÷`estim.stage-unit` (unit = mark-steps/mark, Form-owned), and
  `estim.stage-worked` takes the more of that and uses code answered÷`estim.stage-coded` (40,000): a lane whose code
  answers walks few steps, so by steps alone the next run began it plain again;
  `estim.stage` takes as its steps the more of what the run walked and what the stage saved it, the steps of the last run
  begun plain less those (2026-12-05: with its libraries in code the delivery lane walks 302 M begun in the stage, under
  the 500 M mark, with 403 thousand uses by code, so every other run began it plain, 1.53 G steps and 78 to 90 s of the
  processor where 45; a use by code there stands for some 3,000 walked steps, so a count of uses does not say what code
  saves), calls `estim.decide`, notes `estim.last` and `estim.stage-last`. check-full lanes
  ask `ground/stage-decide.ck` of the prior `w.TARGET` rows (steps, keep, coded, the steps last walked begun plain; a row
  of three fields is a run that says nothing of a plain one).
  `ground/stage-estim.ck` pins walk for cold/no-keep/cool and emit for hot with nothing by code and hot/hotter, walk
  and emit on the two sides of 4,000,000 uses by code and of 500,000,000 steps saved of a run cool by steps, that
  `estim.decide` agrees, and unit=mark-steps/mark — in `make check-native` with FB walk+emit;
  the lane helper `STAGE_DECIDE` is exercised there too. Not CFG/e-graph; not ELF images.
- **Kept-write seal gate (store only if load beats recompile), 2026-12-03 Asia/Makassar.**
  `form/start-keep.ck` gains `start.seal-decide` / `start.seal-for` (notes `start.seal-last` as
  load, recompile, decision), `start.measure-load` (probe write then timed read),
  `start.probe-drop`, and `start.kept-seal` (measure load, decide, write `ck:kept/…-start` only
  when load < recompile). Probes are removed after measure and after seal (empty
  `(file ck:kept/… store)` unlinks in the bootstrap) so they do not stay in the 32 MiB
  digests-code bound. `form/walk.ck` and `form/digest.ck` keep the walker's leaves with
  `start.kept-write` on miss, unmeasured: a reading of the clock in a start is a number no other start makes. `ground/seal-kept-write.ck` pins store/skip, start presence, probe
  absence, and comparison agreement — in `make check-native` with FB outcome carrying both costs.
  Start-keep warm≪cold still holds (load wins for walk/digest leaves). Not ELF images; not CFG.
  Builder 228 (Cursor, 2026-12-08): `form/seal-gate.ck` owns the remaining load-flaky seal-gate residual
  as Form (`nums.load-search`): parts name seal-gate-load-flaky / seal-kept-write-by-time /
  gate-moves-with-load / check-native-seal-unpinned; emit refuses; `form.seal-gate` answers
  `seal-gate-gap-held`. Known by running: `ground/seal-gate-gap.ck` (17 meaning yeses).
- **A store area larger than its reservation, in a substrate, and the rooms.** A process alone
  holds what a handle reaches (above, An area grows as far as the allowance holds). A member does
  not: `share/share.ck` lays a named substrate's tables, and gives each lane leaf bytes and
  children for `min(allowance, 4 GiB)` (`share.for-allowance` stops at `share.handles`), and its
  two indexes once, sized by the allowance (`share.index`), never grown. A member's file read
  whole still passes through the text and then the leaf, twice its size, since a lane's growth is
  charged to the substrate by one swap where the text's is not. The rooms hold 4 GiB, and the
  marks that put them back count them by 32 bits (`Stood` in `bootstrap/ck.c`). Not run with the
  wider layout (version 50): Linux, where a region with no name is still a mapping of no object;
  a host whose address space is below 2.72 TiB, where the region is not made.
- **A neutral store.** What is stored should be meaning in the numeric space with every word
  beside it. One step is taken: the 75 operations describe themselves as nodes, what each
  takes, gives and does to the world (`form/operations.ck`), and the emitter reads the kind of
  a value, which places are numbers and what to ask of the bootstrap from them; arithmetic's
  instructions are rows of data. A second: the index by content is read and written in Form
  (`region/index.ck`): a node's place is found by the bootstrap's own hash and probe, a node is
  entered and forgotten, a wrong entry is planted and named, and the bootstrap's `make` finds
  what Form entered (`ground/content-index.ck`, every node of its run found as the bootstrap
  finds it). The bootstrap's `make` still writes the index in C. A third: a definition has an
  identity by its content (`form/content-name.ck`, words `ident.*`): the id of its recipe with
  each definition it calls replaced by that one's identity, and the members of a group that call
  each other by a placeholder for their rank, so a group written in another order or under other
  numbers has the same identities. What is under a `quote` is data and keeps its entries.
  `ground/content-name.ck` holds it: one recipe under two numbers is one identity, a changed node
  is a new one and so is each caller's, a group is the same in either order. `ground/content-store.ck`
  stores the content index's definitions by identity with their numbers as names beside, and
  `ground/content-found.ck` binds them from that store alone in a fresh process, where the content
  index's program answers what it answers read from its files, walked and with `index.find`
  compiled. `CK_NO_BOOT=1 ./ck run form/content-names.ck` names every definition the seed's files
  bind and answers how many there are and how many identities they have; fewer identities than
  definitions are those that repeat another's content.
  What is still numbered by hand: every file binds its definitions to lexicon entries
  (`make ask Q='lines open ** :bind .0 :root | distinct | count'`) and calls them by entry; the
  identity is computed beside them, not stored in their place. Kept code would not be shared by
  identity as it stands: two definitions of one content that call a definition under different
  numbers compile to code that differs in four bytes, where the code holds what it calls, while a
  definition that calls only itself compiles to the same bytes under either number. The rest is not
  there. The nodes
  read a part by a bare number (`make ask Q='saved("bare-reads")'`), within the budget
  `make check-bare` holds. A name written with two colons, `row::rest.stat`, puts the shape in the
  node: `row.size` is stored as `(child row 7 rest.stat)`, which faults on a record of any other
  blueprint and is not counted. The lens itself, `region/rest.ck`'s stat rows, `nums/kind-infer.ck`,
  `form/read.ck` (`rd.got`) and `form/sha256.ck` (`sha.state`) read that way, their producers building
  the record they declare (`saved("bare-reads-by-file")` says what is left and where). The lens refused
  `(join rd.got ..)` around `rd.back` as `record` because its `held` could answer nothing and that nothing
  was handed back; `rd.back` now needs the held node and faults `forward` otherwise. The lens's four
  reads of an operation of two (`emit.two`, an interface) sit behind `lens.infix?`, which is the member
  test: the blueprint is a sign row (read in `lens.emit` and `lens.pretty`). Its one read of the head of any composite has no blueprint that names
  that place, so a position is all it means. A name with one colon still
  stores the bare read, and the shape is then said only in the name beside the node. The files store the
  lowered core, so an `if` is four nested nodes. The emitter's other cases, the lens and the
  reader are still programs and not rows. Builder 108 (Cursor, 2026-12-07): `form/neutral-store.ck`
  owns that gap as Form (`nums.load-search`): parts name bare-number-part-reads /
  hand-numbered-lexicon / lowered-core-storage / emitter-lens-reader-programs; `neutral-store-emit`
  refuses with `refuse-not-yet`; `form.neutral-store` answers `neutral-store-gap-held`. Those store
  surfaces remain outside neutral meaning. Known by running: `ground/neutral-store-gap.ck` (17 meaning yeses).

- **Everything swappable** (path: graph node 7.21). Much of what carries a run between nodes is reached
  through cells that a running program can fill: the cell of `frame` (every return, and eval steps with
  `walk.go`) and of `choice-point` (the restore of every fail) hold leaves compiled from Form, swapped mid-run
  in `ground/compiled-eval.ck`; the cell of `node` makes a node under a choice ("A node is made through the cell
  of `node`"). Still C with no binding, so nothing can take their place while the system runs: the making of a
  settled node and a member's making (`make`, `make_far`), which also read the seed before any leaf exists; the
  giving back of nodes on a fail and the closing of ranges, outcomes and gatherings after the restore
  (`reclaim` and the fail case of `walk`); the eval step wherever no leaf takes it; and the host functions (the
  `Host` table). The C behind the cell of `node` stays: it takes every decline, every settled make and every
  make inside the leaf's call. By lines of `bootstrap/ck.c` (builder 103, 2026-12-10, each function with its
  comments, read from the file's function heads): what carries a run between nodes, the walker, activations,
  `apply` and the entry into code, is the largest part, about 630 lines; the choice points and undo with the
  giving back of nodes about 310; the store's making about 300; the host functions about 250. The most called is
  the store's making: a counting copy of the bootstrap in a scratch folder, over one run of
  `ground/region-describes-itself.ck` from a warm image, counted 47 M makes, 31 M calls through `host.call`
  (nearly all the cells' leaves), 18 M frames pushed and 72 M steps; nearly all makes were under a choice, and
  most were leaves, not composites. Runs of that program differ several times over with what the chooser
  compiled, so these are one run's counts.
- **A compiler worth the name.** `base.floor` gives code to most definitions and not to all:
  `./ck text form/compiler-asked.ck` asks it for each definition alone and counts what each gets, by cause (it compiles
  every definition, so it takes minutes). What holds the others back, as that ask names it: an operation the bootstrap
  runs and code has no instructions for (`control-op`, `op-parts`; a `native` with an effect is asked of the
  bootstrap and done once, "A native with an effect is done once");
  a call of a held recipe in a function
  that answers more than once, where the unit names no recipe that code may call as a value (`yields-root-pushed`: most
  of the register emitter's own forms are called this way, and compiled with their table as values they were not tried);
  a mark other than a note in a function that answers more than once and is kept at an answer (`yields-marks`,
  `pcall-marks`, `marks-in-search`; one that hands its answers on is written, "Code on the running path");
  and more than six arguments to such a function (`yield-args-over-6`). It faults on none ("A node whose head is no
  entry is data in code too"). A chain of frames kept at an answer is
  64 KB at most, and an entry again from a deeper stack declines without having been run ("A suspended function calls
  one that hands its answers on"). Compiling a root with the functions it reaches is real work: that ask took 82 s
  before those roots were code and about fifteen minutes after, on a busy machine. No flow runs that ask: a flow pays
  for such a root when it is first asked for code, where before the compile stopped at the first such call. The code
  is kept by content as any other (`base.kept-write` wrote two such roots and `base.kept-read` gave back code that
  answers as the walker, in a scratch run), so a kept folder pays once for each compiler. What `make header`,
  `make check-deep` and a cold start pay more is not measured apart from other changes; `make check-full` stayed in
  its budget on the tree that brought it. The register emitter `compile` keeps
  its older limits: no mark but a note, no call of a recipe held as a value, no search as the condition of an `if`,
  nothing nested deeper than seven registers. Its `form.*` rows decline a loop that builds a `tuple`
  (`form.y-searches`, in the note `form.falls`), so such a loop (`churn`) is written by the older emitter of
  `form/baseline.aarch64.ck`; `form/compiler-asked.ck` asks `base.floor` and does not count these. A value
  `form.alloc` reads that was given no register faults there, `(form.alloc <value>)`, rather than
  being written as register -1. Code for a recipe that
  is no entry's does not see what the program binds after it was made. Each operation on a node but a room's `load`
  and `store` is a call into the bootstrap and not instructions; `take`, and a room's operations
  anywhere but in a leaf `native` runs, are not compiled. The optimizing emitter writes AArch64. The x86-64 floor
  emitter handles the seed and port, and the answer line runs through the walker.
- **What a start does not count.** The flow that hands its answers on falls now ("Code on the running path, 2026-12-10",
  under "The walker", with what is open in it). Still as before: a program that steps the lens again while it runs binds
  the recipes over rows that hold code, with none; what a program binds after its start is not counted; every target of
  `make check-full` starts in a folder of its own, so the suite's own runs enter nothing kept.
- **The home lens.** Every form of the first lens is in brackets: a sign stands between two and
  no more. The BML lens has character patterns and precedence. The home lens still uses brackets.
  Builder 103 (Cursor, 2026-12-07): `form/home-lens.ck` owns that gap as Form (`nums.load-search`):
  parts name brackets-between-two / no-character-patterns / no-precedence / home-lens-syntax-open
  (6.1.17); `home-lens-emit` refuses with `refuse-not-yet`; `form.home-lens` answers
  `home-lens-gap-held`. Patterns, precedence and printable templates are not written. Known by
  running: `ground/home-lens-gap.ck` (17 meaning yeses).
- **Form everywhere.** Form source and its names are stored as records. The remaining host sources
  include the bootstrap with its generated header, the recorder and graph checker, and the
  Makefile that drives the cross-process checks. The graph, documentation and axioms are text.
  Builder 105 (Cursor, 2026-12-07): `form/everywhere.ck` owns that gap as Form (`nums.load-search`):
  parts name bootstrap-still-c / recorder-graph-checker-c / makefile-drives-checks /
  graph-docs-axioms-text; `everywhere-emit` refuses with `refuse-not-yet`; `form.everywhere` answers
  `form-everywhere-gap-held`. Those host and page surfaces remain outside Form nodes. Known by
  running: `ground/form-everywhere-gap.ck` (17 meaning yeses).
- **More of objects.** Attributes are not built, and the activation does not carry the reference: a
  method is handed it. Builder 98 (Cursor, 2026-12-07): `form/more-objects.ck` owns that gap as Form
  (`nums.load-search`): parts name attributes-not-built / activation-no-reference; `more-objects-emit` refuses with
  `refuse-not-yet`; `form.more-objects` answers `more-of-objects-gap-held`. Attributes and activation refs are not
  written. Known by running: `ground/more-of-objects-gap.ck` (22 meaning yeses).
- **More of threads.** A leaf runs on a second thread and its fault comes back (`host/thread.ck`,
  above). What is not there: any host but Darwin on AArch64, where `thread.open` fails with
  `thread-host-not-yet` (the signal numbers are rows for Darwin alone, and no leaf is written for
  x86-64); the rooms of a thread that a program neither joins nor settles, and the node that
  is a thread's name, which the store keeps like any node; a node crossing, in or out, since a thread takes
  and answers numbers; a second walker in one process. A thread that faults inside a function
  of the host cannot be ended alone: the process ends, by name. A leaf that takes a lock of the
  host and then answers, or faults in its own code, while it holds the lock leaves it held, and
  `thread.open` cannot see that: a thread that called `flockfile` on the standard output and
  ended either way left the walker's next write waiting until it was stopped by hand. The
  sweep reads the head alone, so a write into another thread's stack or into a room whose
  address the leaf was given is not seen. Not known: that every compiled path which reaches
  for the region faults or is seen by the sweep, since one ask of the store was run and no
  other. A leaf written by hand that overruns its stack has no guard page beneath it: it
  writes into its head, which the sweep sees, or below it; a compiled one declines at the
  floor. A library that sets its own handler for these signals after `thread.open` takes the
  guard's place. The places of the flags, the machine context and the program counter in
  Darwin's records are rows (`thread.context`), read from this machine by running, not from a
  header. The package is written as bindings, not yet as a component package.
- **Model step as a node (hub 5.12).** Graph 6.3.11: hub 5.12 Form path holds the scored projection,
  host-decode package, and Form first-experiment (unseen-node choice); Metal/GPU host decode fills
  scores into Form (`model/metal-decode.ck`, Builder 75). `model/step.ck` executes the projection contract in Form:
  `model.rows-live` joins vocabulary and node-row scores; `model.step-best` picks the offered row
  (first on ties); `model.step-gate` names token vs node; `model.step` returns the chosen ack node
  (refuse text-address, digest-as-target, empty/mismatched parts, bad gate span, or outside
  offered); `model.step-for` leaves `model.step-last`. `ground/model-step.ck` pins join → choose →
  ack and the refuse cases in `make check-native` (2026-12-06). `model/host-decode.ck` is a named component package that gives a turn
  of that step token ids and host scores (and optional node acks): `model.host-offered`,
  `model.host-scores`, `model.host-best`, `model.host-decode` / `model.host-decode-for` → `model.host-decode-last`;
  `ground/model-host-decode.ck` compares it to `model.step` over empty/nonempty lists, score-length
  mismatches and every selected position (covered/differing) in `make check-native` (2026-12-06).
  Resident GPU evidence still chooses by vocabulary token until the Metal host path fills scores
  into this Form decode. `model/member.ck` remains the catalogue-membership scan; decode, as-cell,
  rows and offer known-* calls use it. `model/unseen.ck` is a named component package (`form.model` /
  Unseen) for the Form first experiment (5.12.15 / 6.1.26): mask node rows by blueprint/kind
  (not identity), choose through an in-package step ladder, and leave `model.experiment-last` /
  `model.unseen-last` for the framebuffer. Three synthetic trials pin 3/3 (unseen feature wins;
  shared list blueprint keeps `(list 42)` among distinct list candidates; token wins on higher
  vocab score); `model.unseen-node-choice` answers `unseen-node-choice-held`. `ground/model-node-gap.ck`
  loads the package via `nums.load-search`. `model/as-cell.ck` owns the live cell path of 6.1.28 /
  5.12.9–5.12.10 as a holder the model consumes: `cell-holder` / `cell-repoint` /
  `cell-lookup`; `cell-attach` takes holder, shape, hook, capability and checked meaning, returns
  the repointed holder on accept (else the same holder), notes `model.cell-attached` only on
  accept, and leaves refusals in `model.cell-last`; `cell-consume` applies a bound scale or
  residual at a hook; `cell-snapshot` reads the live binding at the snap's hook into
  `model.cell-snap-last`; `cell-detach` clears a hook; `cell-live` pins eleven cases (11/11)
  including refuse-preserves-attachment and consume-after-detach; `model.as-cell` answers
  `model-as-cell-live-held`.   `model/step-gap.ck` names only `model.hub` as
  `hub-5.12-kernels-held`. `ground/model-as-cell.ck` and `ground/model-node-gap.ck` pin
  the live path in `make check-native`.   The four currencies of 5.12.13 are owned as Form:
  `model/rate.ck` (`rate-held`; fuse-not-dispatch via `rate-unit-decide` /
  `ground/model-rate.ck`). The decode-step acknowledgment of 5.12.1 is owned as Form: `model/decode.ck`.
  The node-rows-beside-vocabulary interface of 5.12.2 is owned as Form: `model/rows.ck`.
  Computed rows of 5.12.3 are owned as Form: `model/computed.ck` calls a generator node on the
  subject node to build the row (`computed-rows-held`; `ground/model-computed.ck`).
  Three derived vectors of 5.12.5 are owned as Form: `model/vectors.ck` (`vectors-held`;
  `ground/model-vectors.ck`). Nodes enter as input rows of 5.12.6 are owned as Form:
  `model/input.ck` (`input-rows-held`; `ground/model-input.ck`). Mask from the grammar of
  5.12.8 is owned as Form: `model/mask.ck` (`mask-from-grammar-held`; `ground/model-mask.ck`).
  Inline create of 5.12.7 is owned as Form: `model/create.ck` (`inline-create-held`;
  `ground/model-create.ck`). Variants as branches of one pass of 5.12.11 are owned as Form:
  `model/variants.ck` (`variants-held`; `ground/model-variants.ck`). Dreams mint candidates of
  5.12.12 are owned as Form: `model/dreams.ck` (`dreams-held`; `ground/model-dreams.ck`).
  Kernels from nodes of 5.12.14 are owned as Form: `model/kernels.ck` (`kernels-held`;
  `ground/model-kernels.ck`). The offer-address rule of 5.12.4 is owned as Form: `model/offer.ck`.
  Metal/GPU host decode of the
  Form step is held: `model.metal-fill-scores` copies GPU units into the int scores `model.host-decode`
  selects from; `model.metal-decode` / `model.metal-decode-for` compose that fill; `model.metal-host-decode`
  answers `metal-host-decode-held`. `ground/model-metal-decode.ck` pins fill→decode agreement over the
  same 16 boundary cases as host-decode (covered 16, differing 0).   On Darwin, `ground/model-metal-live.ck`
  runs `matvec.gpu` for a planted 4×2 matrix, requires a fused kernel before dispatch, fills scores,
  and selects `feature` through metal-decode, with depth held in the framebuffer
  (`model.metal-live-last`; `metal-live-depth-held`). Form package `model/metal-live.ck` owns that
  depth contract (`ground/model-metal-live-depth.ck`).
- **More of the host.** Rows and leaves exist for `aapcs64` only; on any other target
  `ground/host-refused.ck` does not apply. A structure passed by value in more than two words,
  the indirect-result register (its place is in the berth, no row uses it), sockets, processes
  and signals have no rows; a structure of more than two words goes by reference from a room.
  Memory a host function hands out is outside the allowance. What the host
  ties to the process's first thread cannot be reached: the walker is not that thread. Of the
  bootstrap's own host functions Metal and those a member needed have left C; the eleven a
  process alone starts with are still there. Metal prepares its message signatures when it opens. On the M4 Max, the same 481-stage
  Llama graph with layout-matched kernels took about 108 ms to encode with prepared
  calls and prebound buffer views. The general row path took about 874 ms. The two
  paths returned byte-identical logits across four turns in two stream histories.
  The native call observes the host choice scope (`ground/host-refused.ck`). A program that lays the berth out by hand and runs its leaf is not refused.
  A dispatch is not reentrant: entering the door's guard from inside it is a fault.
  A library leaf bound as an entry's implementation does not run the map, where the C ran it
  for operands of the right shape: it declines, and the map is reached by `native`. A map makes
  its device and pipeline anew each time, as the C did. The compiler does not yet emit a row
  as moves and a call for a row of a program that is walked; code reaches such a row only through
  `native` of a door leaf (a floor leaf's own door call is the next entry). A door is
  taken outside a search only, since resolving the address calls the host. Builder 97 (Cursor, 2026-12-07): `host/more.ck` owns that gap as Form
  (`nums.load-search`): parts name aapcs64-only / multi-word-struct / sockets-procs-signals; `more-emit` refuses with
  `refuse-not-yet`; `host.more` answers `more-of-host-gap-held`. Those host rows are not
  written. Known by running: `ground/more-of-host-gap.ck` (28 meaning yeses). The 64 cells are
  never given back: a row past them goes through the berth.
- **A floor leaf calls libSystem itself.** In `emit.floor` code, `(host.call (host.function-named
  "NAME") (tuple a b ...))` is the arguments in place, `ldr x16, [x28, #cell]`, `blr x16` and the
  result as a value (sign-extended for an integer result). The rows it takes are `door.rows` in
  `form/doors.ck`, each with its count of values, its kind of result and whether it leaves
  nothing; cell k is the k-th of the 16 `leaves` cells of the head's `doors` record, a place
  (`fb.doors-leaves-at`) and not an address, and the walked door cells (64, `cells`) are beside
  them and never touch them. `ice/seed.ck` carries one row of each door, a name and its k, and
  the C that puts the seed in its cells resolves each name once for the process (5 lines; they
  leave when a start of the seed runs Form before any leaf does). A leaf finds a cell empty,
  or a row that leaves something with a choice open in the walker, and the whole leaf
  declines, so the walker walks the row and answers what it answers (`irreversible` for
  `close`). The compiler refuses a leaf that has a door call and a search of its own anywhere
  (`choice`, `all`, `range` that is not an `if`): a decline there would be read as one arm
  failing. A row not in the table, a count that differs, or arguments not written as a
  `tuple` stop the compile, and stop it at once: such a `host.call` is not followed into the
  walked `host.call`, which no writer compiles (following it took about four thousand million
  instructions to reach the same no, seen as three such refusals in `ground/host-refused.ck`).
  A row also says which of its slots take an address, so a text may stand there, and whether
  values may follow its named slots (`texts` and `varies` in `door.row`). A text written in
  the program at such a slot is laid on the stack of the call with its end, eight bytes a
  store, and its address is the argument; values past the named slots go on the stack below
  it, where Darwin on AArch64 reads them, and the stack is given back after the call. So
  `{buf | (let fd (open "name" 0) got (read fd buf 16) shut (close fd) ..)}` is one leaf that
  makes no walked call, and `open` takes a mode, `snprintf` its values and texts. A text
  written where a row takes a number, fewer values than a row names, more than a row
  without a varying slot takes, or texts and values wider than 4080 bytes of stack stop the
  compile. `ground/host-refused.ck` holds these against the walked door: a file made with a
  mode that lets it be read and not written, opened by name, read and closed in one leaf;
  `snprintf` of two numbers and a text, the bytes the door formats; texts of 0, 1, 7, 8, 9,
  15, 16, 17 and 24 bytes with bytes above 127, copied out byte for byte with their end;
  each door row against the host's own row of that name (named slots, varying, address
  slots, kind of result, leaves nothing). Planted in the code words, each is seen: two
  varying values in each other's places, the address of another text, a text with no end.
  Measured as below, 10,000 against 20,000 rounds in a leaf and 500 against 1,000 walked:
  a round of `open`, `read` of 16 bytes and `close` is 139,500 instructions from a leaf,
  the host's own among them, and 2,190,000 walked.
  `host.function-named` keeps the row a name found (`held`), where it made the list of rows
  again at every call: a walked `(host.call (host.function-named "getpid") (tuple))` went
  from 1,895,000 instructions to 118,000 (2,000 against 4,000 calls in a walked loop), of
  which the call with its row already bound is 90,500.
  `snprintf` is a row more, a cell of the 32, and a row costs every start its lookup
  (about 25,000 instructions, "A door costs every start" above).
  `ground/host-refused.ck` has floor leaves for `getpid`, `strlen`
  of a text, `creat`, `write`, `read`, `lseek`, `close`, `unlink` and the clock: they answer
  as the door, by name and through the berth do, inside and outside a search, with a value
  held across the call; planted by changing the code words (a cell of another row, the guard
  taken out, two arguments in the wrong places, a live register overwritten after the call)
  and by writing another row's address in the cell, each is seen. Measured by `/usr/bin/time -l`,
  5,000 against 10,000 walked calls and 100,000 against 200,000 in a compiled loop: a walked
  `host.call` of `getpid` costs 63,500 instructions more than the loop alone (83,800 against
  20,300), and a call from a leaf 60 with its loop (that walked figure is from 2026-12-07; on
  2026-12-10 the same call with its row bound measured 90,500). Not built: `host.call` itself
  as a leaf. The walked call is some three hundred steps of Form around a door leaf that is
  already machine code: the checks of each function's parameters, `held`, a closure, the count
  and kinds of the values. `(compile host.call)` answers no, and a process that only reads
  `host/all.ck` holds no compiler, so the leaf would be made at `make header` as the port's
  is, with a row called through a cell known only when it runs, which the writer has no form
  for. Not built either: a text that arrives as a value (the leaf declines and the row is
  walked, which copies it; the leaf would read the node's bytes and lay them down), a float
  slot (`sqrt`, `pow`: the writer has no float register), a door call in a leaf that searches.
  The stack order of varying values is Darwin's; no other host has rows.
  Builder 87 (Cursor, 2026-12-07): `host/call-leaf.ck` owns that gap as Form
  (`nums.load-search`): parts name what is missing (`host-call-as-leaf`, `text-value-rows`,
  `float-slot-rows`, `door-call-in-search`); `call-leaf-emit` refuses with
  `refuse-not-yet`; `host.call-leaf` answers `host-call-leaf-gap-held`. Known by running:
  `ground/host-call-leaf-gap.ck`, which also holds that a varying slot is no part of it any more.
- **More of the channel between members.** A handle is carried, queued in its sender's row, rung
  and served between steps (A handle is carried between members, above). Not there:
  a sender has one post, so its second letter to a member that has not taken the first is told
  `full`; the posts are found by reading every claimed lane's row, a cost that grows with the
  lanes; a letter in the inbox of a member that then leaves stays in that row, and a lane used
  again would find it there. The bell sleeps by `os_sync_wait_on_address`, which macOS has from
  14.4 on and no other host here; on another host the channel's wait has no way to sleep. The
  recipe a listener is served by sees the words bound before `share/inbox.ck` was read and none
  bound after. Of what the design names,
  `swap`, `share`, shared rooms and the side front are not built, asking from outside still goes
  by records through `asked`, and the numeric port does not answer by handle.
  How to see the first: `(share.channel-put lane h)` three times with nobody taking answers 0
  the third time, with `(held share.channel-last)` saying `full`.
- **A fence that runs every compiled definition against the walker.** `ground/code-or-walker.ck` holds the cases
  someone wrote; nothing runs what a compiler made for every definition a ground program compiles against the
  walker and names the first that differs. A fence of that kind was run in a scratch copy of the bootstrap
  (`CK_FENCE`: `apply` runs the code, `landed` keeps its answer and declines, the walker runs the recipe, and the
  first answer of the walk is compared with the code's, while a binding has been used at most 64 times). Over
  `make ground-isolated` with the compile files before the mend of `if` it named `#7850`, that `if`, and
  `store.finds-all` in `ground/region-describes-itself.ck`, which reads how many nodes the store holds while the
  walk itself adds nodes, so code and walk differ there without a fault in either. It is not here because it is
  six lines more of C and a definition that observes the machine needs a way to be marked before such a fence can
  stand in the full run. Also open: the fuller compiler's immediate `add` and `sub` (`cset 16 6` then `orr2 26 26 16`
  in `form/compile.aarch64.ck`) set the nothing bit without the guard the rows carry (read, not run).
- **A start that came up short and was saved.** Once, on 2026-12-10: from then on `./ck text nums/ask.ck`
  answered `unbound q.slice` in that folder on every run until the one image was taken out. What is known, from
  the kept folder and an executable built again from commit bda22563 (its identity is the image's, so it enters
  it). The start lacks six functions of `nums/query.ck`: `q.wanted`, `q.label`, `q.glob`, `q.order`, `q.product`
  and `q.slice`, where a whole start of the same files lacks none (the same program asked of both). Its rows of
  bindings are all there, 2,551 in both. What is lost is the finding: a program that names `q.slice`, `q.wanted`
  or `q.label` in that start is given handles 141161, 141164 and 141167, three apart as nodes made one after
  another are, where `q.parse` and `q.go` answer 44747 and 44398 and the table of bindings by node reaches 61,223
  (read so, not shown by another way: they are nodes made new for the program); and reading `region/all.ck` there ends with `ck: a commit met
  content already settled`. So the image holds nodes its index does not find, and their bindings with them. Two
  of the six, `q.wanted` and `q.slice`, are among the three recipes the chooser gives code when the same asks
  are run again in a fresh folder. Not found: how the index came to miss them. Ruled out by looking: the image it
  was built on is the one it recorded (head and table are the same bytes). Tried and came up whole, with the old
  executable: the same asks on a cold tail with a ledger of earlier groups, and with those groups' rows made hot.
  Such a start is refused now where it is saved: `region/rest.ck` asks `index.refuse` (`region/index.ck`, in Form)
  whether every row of bindings names an entry the index by content finds as itself, and saves nothing when one is
  not. It asks the region as it stands, so it judges only a save of the whole start, when the region is the copy;
  an earlier part saved because a later one wrote the region is not judged. No run has made this damage reach the
  saver: a start file that writes the region, as a planted wrong entry does, is never saved by the bootstrap's own
  rule (`member.taken`), so `ground/content-index.ck` plants the damage in its own run and asks `index.refuse` there,
  and `make check-native` sees that a whole start is still saved and entered with the refusal in place. A fresh
  folder mends a tree that answers so.
- **The door of joining is still C, and the leaf that makes a start again costs more than the C it replaced.** The
  making again is a leaf now (`ice/remake.ck`, under "What runs"), and so are the pointing of the tables at the lane
  and the moving of each node's bindings and cell to its new handle (`remake.carry`: it counts them, gathers them and
  places them, and comes back to the door only where a new key's page is not yet charged). A cell not placed, bindings
  not gathered and a page not charged each end the joiners of `make check-native` (planted in scratch). The wait
  for a maker still taking its start is the leaf's too (`remake.wait`): it sleeps through a door, a row of
  `form/doors.ck` the seed binds to the host's `usleep`, for as many tries as the door gives it. `ground/remake.ck`
  gives it three on a room whose maker is still taking its start, outside any choice (a door that is not pure
  refuses under one), and holds that it answers still waiting after at least 300 microseconds; a sleep taken out
  and a retry taken out are each seen there.
  What `adopt` keeps in C is the rest of its frame, each part with what it waits on. The refusals read `coding`, a
  word of the walker that is not in the region. The C's own pointers to the tables are read again from the region after the leaf, and go only when the walker
  reads the tables by place. The growing of a table charges pages against the allowance and asks the host
  (`further`), so the leaf returns for it. `forwarded`
  walks the walker's working tables, with record kinds of their own (a frame set aside, the after-list, the rooms),
  and is shared with `commit` and `live`; a leaf of it waits on a row naming each part that holds a handle. The
  leaving is `atexit` and the signals. On this machine a warm maker's start is 181 M
  instructions with the leaf against 152 M with the C it replaced, and a warm joiner's 135 M against 120 M, 12 ms
  against 11 (one scratch executable holding both, `/usr/bin/time -l`, on a quiet machine, 2026-12-10). Counted inside the start, making 36,900 nodes again is 62 M instructions in the leaf and 31 M
  in C, where it was 145 M: every function of the leaf had fallen to the baseline writer, because the lowering
  took no load, store or swap of the memory area. It takes them now (`form.area-ok?`, `form.cas-ok?`), so every leaf
  that reads memory by raw address gains, and the leaf's functions keep their values in registers (read in its
  instructions).
  A call in the lowering now costs less, in every leaf the stage writes (`form/compile.aarch64.ck`): an argument goes
  straight into its register, a busy one kept in the frame first, and a later argument whose source was taken reads it
  there; a light function takes its arguments into registers once at its entry and stores none of them; it saves the
  callee-saved pairs the allocator reached, and checks the stack only when its code calls something and keeps no spill
  room (the floor keeps a page below it for a frame that calls nothing); a callee's fault branches to the epilogue, so a
  call no longer makes the rest of its caller test the fault word. `ground/compiled-eval.ck` holds the argument moves:
  a leaf whose function keeps eleven values across four calls of six arguments answers the walker's three answers, and
  with a later argument read from its register instead of the frame it answers none of them (planted in scratch).
  A field read as `(band (shr w k) mask)` is one instruction (`ubfx`, `form.lowfield`); a loop function's arguments
  become its loop's values in the registers they came in (`form.join-of`: the allocator gives a value set from
  another whose last use is that set the other's register), and a value whose last use is a set into another takes
  that other's register when nothing reads or sets the other between them and no branch between them leads past the
  set (`form.into-of`, `form.closed?`). A frame whose spill room fits a page
  takes it in one instruction. `ground/compiled-eval.ck` holds them against answers the walker gave in a clean
  process: a loop of six
  values with fields read at shifts 3, 8 and 60 answers the walker's three answers, and with the field one bit wider,
  or with no narrowing at a shift of 60, it answers none (planted in scratch); with a value given its target's
  register while the target is still read, it answers none (planted in scratch). The allocator keeps, for each
  register, the place until which the values joined in it live (`form.hold`), and handing out a register before that
  place faults naming the register, the place and the value holding it (by the definition's name: a stored string in the
  compiler is text in the image `ground/nums-resolved.ck` packs, which must hold none): with the register of a joined value given
  back at the set, the start faults as it is compiled, where before the seed's leaves ran on without end. It also holds a callee's fault taken to the epilogue: a
  leaf that stores after a call whose callee faulted leaves the word it stored before the call, and with that branch
  taken out the later store is made (planted in scratch). And it runs a spill room's stack check: a function that
  spills answers the walker 150,000 calls deep and declines 1,000,000 deep at that check; with the check turned
  around the process ends naming the frame, and with a trap where the check branches the deep call answers a crash
  (planted in scratch). The branch lands where the stack pointer is already the frame's, so a word more or less
  before it changes no answer; a spill room past a page (its second word) is in no start and no ground program.
  The cost against the C, on one start: a scratch build of the bootstrap (scratchpad, never committed) holds the C
  loop builder 86 took out (`6a68c918^`, the maker's path: `make_far` and `setid` over the old tables) beside the
  leaf, and counts each with `proc_pid_rusage` around the making in a warm maker's start. On the start of 2026-12-10
  (52,808 nodes) the leaf took 75.0 M instructions (1,420 a node) and the C 38.7 M (733 a node), 1.94 times; with
  the first three changes above (52,955 nodes) the leaf took 71.5 M (1,350 a node) against the C's 38.9 M (735), 1.84
  times; today's count is with the remake leaf above. By an exact count of each instruction run over a smaller start (19,448 nodes, 20.3 M stepped, before the
  changes): copies between registers are 16 in 100 (arguments taken at a function's entry, values set at a loop's
  back edge or an arm's end, a span's address copied when its offset is 0), the guard of two before each raw access
  12 (nearly three quarters of them on an address no earlier guard in the function saw), the saves and restores of x19 to x26 5
  (close to half of them in functions that call nothing), an `add` before each ordered load or store 2, and the constant of the
  hash built again in each round of its loop 1.
  A swap still keeps a function from being put inline in its caller (`form.inlines?`). Lifted over the giving back
  under an open choice, `ground/region-describes-itself.ck` as a maker with images on, in a fresh folder, answers as it
  does alone, but the maker's start costs more by the same count (about 72.2 M instructions became 72.9 M), so it is
  not lifted.
  A member under x86_64 joins through its own leaf: `x64.floor` (`nums/floor-x86.ck`) writes `share/remake.ck` as
  `ice/remake-x86.ck` (`share/remake-leaf-x86.ck`, `make header`), with raw loads and stores of `fb.memory-area`, a
  `lock cmpxchg` swap, `wmul`, a division that declines at zero, `not` and door calls from inside a routine; `share/load.ck`
  holds it on `amd64-sysv`. `make check-native` runs `ground/remake.ck` built for x86_64 under Rosetta, alone and
  beside an AArch64 maker. Planted in scratch, a 4-byte swap that stores nothing and a door call that calls nothing
  are seen there. An 8-byte swap is held by `ground/compiled-eval.ck` on x86_64: code `x64.floor` writes stores 5,
  swaps it for a wide word and answers the old word plus the new one; planted to store nothing, it answers no.
  `not` answering its opposite is seen by no ground, because no program reaches that branch of `x64.expression`:
  the lens writes `(not x)` as `(x = no)`, and `x64.floor` answers nothing for a recipe holding the core `not`, in a
  quoted recipe or under the core of an `if` (both tried).
  A maker is handed, for a node it makes by content, the handle a later member settled in its own lane, above the
  maker's count of nodes. Code `x64.floor` writes read such a node by asking the bootstrap, as the AArch64 lowering's
  slow path does (`x64.read-node`); it declined there, and a cold x86_64 maker with images on, whose frame leaf is
  `walk.go` written by `x64.floor`, ended beside an x86_64 joiner with `the cell of frame holds no return for this
  processor` (four runs of four; with the mend it ends with its answer beside two joiners, run by hand: a cold x86_64
  start is about 28 s of processor under Rosetta, so no check runs that flow whole). `make check-native` holds the
  read: an x86_64 maker is handed `ground/lane-read.ck` after an x86_64 joiner settled its nodes, and its count, child,
  leaf, blueprint and byte, read by code `x64.floor` wrote, answer as walked over eleven cases; with the writer before
  the mend all eleven differ.
  A joiner beside a cold maker answered `not bound: after` on the tree that first held the leaf: after `adopt` the
  member's marks of what it had seen of each lane were still those of its life alone, so the maker's longer lane was
  not known to it. `adopt` takes the marks now, and on that tree this alone mends it (seen there, three runs each
  way). On this tree the flow in `make check-native` passes with the line and without it, so the flow holds that
  such a member joins and not that line.
  A start differs from run to run by what the host hands it: the nodes that differ between two joiners are integers
  of addresses (the host's lookup, the stack, memory it gave), the process id and the member word made of it, and
  the instant of the start; a lane two nodes longer holds one more reading of the clock and its number, from a wait
  taken once more. Seen by printing the lanes of two runs side by side; it is what a start is, and no check pins it.
- **More of the substrate.** Its indexes never grow, and a member's first thousands of nodes
  touch nearly every page of them: of the design's stage 5 this is what is open, and nothing is
  written for it. Of lanes used again (Two processes, one substrate, above) these are open. The
  first lane is never taken again, and what its maker charged above what it settled is not given
  back: lane number 0 stands for "the maker" in three places, `adopt` (`lane ?` picks the joiner's
  path), `remake.point` (`mine = 0` gives a zero floor and starts the nodes at 1) and `share.leave`
  (lane 0 is not rested), and `share.claim` is called from 1. Taking it again needs a maker's mark
  apart from the lane number, so a joiner in lane 0 starts above its settled mark. What is given back is the allowance's count; the pages stay with the object until it is
  buried. A lane whose charge reached 4 GiB is passed over for good. A member killed between the two writes of
  one charge leaves that growth counted in the substrate and not in its lane, which
  `ground/substrate-lanes.ck` would name as bytes charged beside what the lanes hold; no check
  kills one there. More than 255 members at one time are still refused. Only the Apple silicon
  rows have the leaf that leaves a lane at rest; where it is not held a lane is left gone and
  taken up by the scan. A process becomes a member only where the host's package has rows: macOS on
  Apple silicon. A member the host kills outright does not leave; its row and, if it was the
  last, the name stay until the next process looks, and what its lane charged above what it
  settled stays charged until a member takes that lane, which the next to come does. A member
  that leaves a full substrate takes about a page above the allowance to do it.
  A member's first start loads the two packages through the search, about 545 M instructions,
  where reading the door as one bound node took 109 M; every later one enters their image and
  makes a substrate in 98.9 M and 5.4 ms, or joins one in 77.5 M and 5.4 ms, against 109 M and 93 M
  on main. A process that has given out a handle above the catalogue is refused
  when it would join as other than the maker, since that number would name the maker's node at
  that place after; a number computed and not given by `handle` has no such claim and may name
  another node, as a number kept across a fail can. The joiner's catalogue is compared by a digest
  of its words and numbers; a mismatch was provoked by hand and is held by no check. The writer follows calls in supplied dependency packages. Projection of the full substrate and host packages
  still requires known answer contracts for their reachable operations. The observer shows a member but does not
  record one. The lane rows count the nodes forwarded, not those settled in place or refused.
- **A dispatch makes nodes of addresses.** What the host answers a row is an integer node, an
  address among them, different in each run; a map leaves one whenever the host hands it an
  address it had not met. `ground/metal-holds.ck` holds main's expectation, that twice the maps
  leave what half as many do, and beside it that what they leave are numbers only; the first
  failed one run in twenty here. Opening the doors makes none (`ground/door-room.ck`); calling
  through them still does. A process that joins and adds two makes them where it calls: `share.enter`'s
  `getenv` and `calloc` answer pointers it keeps in `share.seat`; `host.resolve` notes each
  function's address; a call through the berth or a cell makes the region's address and the
  berth's or the cell's beside it, as `share.get` does for every record it reads; a buffer
  passed to the host is `host.room-address`; `share.base-word` is where the substrate is mapped.
  Each wants a row the code reads by its place, as the symbol door has now: resolving into a
  cell without answering, and the berth leaf adding the region it is given. So two cold
  members beside one maker still part, now at `share.enter`'s pointers. Seen with a copy of the
  bootstrap that lists, at its end, every int node between 2^32 and 2^47 and what holds it, run
  as two members beside a maker and compared; no check holds that list.
- **A stack that grows as it is used.** The native stack is a row of the layout, 64 MiB, charged
  whole against the allowance from the start, and the code base.floor writes takes 368 bytes a
  frame, so machine code recurses about 180,000 deep (150,000 runs, 200,000 declines, seen by
  running `ground/deep-recursion.ck` at both); past that it declines and the walker answers, right
  and at its pace. A stack charged by what it touches, whose floor moves down while the allowance
  holds, needs code to say that it declined for the stack: a decline of the stack's check and one
  of a stub are both kind 3 with 1 today (`emit.begin-light`, `base.stub`).
- **A second reader** of the encoding, and a second hand to review any claim (6.1.30). The
  encoding in form was written by the hand that wrote the page; nodes are still made by the
  bootstrap's store, and the id in form is too slow to be the one in daily use. Builder 92 (Cursor, 2026-12-07): `form/second-reader.ck` owns that gap as Form
  (`nums.load-search`): parts name second-hand / encoding-reader / form-id-slow; `second-reader-emit` refuses with
  `refuse-not-yet`; `form.second-reader` answers `second-reader-gap-held`. A second reader is not
  written. Known by running: `ground/second-reader-gap.ck` (26 meaning yeses).
- **An answer to what a node's id is.** SHA-256 was chosen without being asked for (6.1.31). Builder 94 (Cursor, 2026-12-07): `form/node-id.ck` owns that gap as Form
  (`nums.load-search`): parts name sha-256-unasked / digest-or-coordinate / who-asked; `node-id-emit` refuses with
  `refuse-not-yet`; `form.node-id` answers `node-id-gap-held`. An answered id shape is not
  written. Known by running: `ground/node-id-gap.ck` (26 meaning yeses).
- **Limits of host accounting.** Each process samples headroom independently. The allowance
  covers runtime-managed pages. Foreign code can allocate memory through the host. The
  observer's request count uses four bytes of the eight in the layout; the walker keeps
  the high four at zero. Builder 95 (Cursor, 2026-12-07): `host/accounting.ck` owns that gap as Form
  (`nums.load-search`): parts name independent-headroom / foreign-host-alloc / observer-four-bytes; `accounting-emit` refuses with
  `refuse-not-yet`; `host.accounting` answers `host-accounting-gap-held`. Shared headroom and foreign cover are not
  written. Known by running: `ground/host-accounting-gap.ck` (26 meaning yeses).
- **Code a due start compiled that no image can hold, 2026-12-10 (builder 120).** A start whose choice (`form/walked.ck`)
  compiled code is saved with it when the start can be saved; when it cannot (a lean read the host, or the start had already
  taken from it), `walked_choose` puts the region back as it was before the choice, so the program begins in the store an
  entered start's program begins in. Before, it began with all the compiling left (a working index of 2 M places, 27,000
  nodes, 3.6 MB of leaf bytes), and `ground/store-bounded.ck` ran out of 64 MiB in a full run whose shared ledger made its
  start due. Known by running: the second half of `make store-past-reservation` (deep, about 9 s) runs a start of its own
  until it is due and answers that the due run and an entered one begin with the same nodes, leaf bytes, children,
  indexes, bindings, cells and ids. Not there: that code reaching any program. It is dropped with the choice, and a
  later start runs the choice again or goes without, so a start whose compiling always reads the host never runs
  compiled; the choice of what to compile cannot yet ask whether the start will be savable with it. Since builder 133 the
  ledger keeps what such a compile cost, so the choice is made again only when the steps walked without code since have
  reached that cost (once per that many steps, where it was once per lane). Also not there: the due rule of the leaf
  (`walked.over`) still weighs a start's steps against the rule's fixed cost of a recipe, not the seen one, so a start is still
  claimed soon and its choice then declines; a row's share is the choice's steps over the rows it compiled, not its own; and
  a full ledger gives up its rows walked least, a row's seen cost with them. The steps since a compile are counted from every
  folder that shares the ledger, while code is kept only in the images of the folder that compiled it, so the user's ledger,
  walked by every checkout, finds a group paid for again sooner than the runs that could use its code would: after that full
  run, a lane with fresh images on a copy of the user's ledger still compiled 245 M steps once (the next lane declined). No query reads the ledger's file: its rows are
  seen only through the leaf, or a scratch reader of the file outside the tree.
  A lane the full run begins from the stage's images (`STAGE_DECIDE`) gives its programs a start that holds the stage
  as well: 13,000 more nodes, 2.3 MB more leaf bytes and 1.5 MB more ids, so `ground/store-bounded.ck` needs 66 MiB
  there and 53 MiB over the plain start. The default folder grows the same way: its ledger gathers the steps of every
  run that starts from the seed, so the seed's start falls due, and the image saved with its code (23.4 MB against
  16.2 MB) is what every later program begins from. `check-native` runs it in a folder of its own with its own
  ledger, begun from the plain start's images when the run names them and from the files otherwise, so its 64 MiB
  is measured over the start it was set against in every run (2026-12-11).


## Guidance

Held together and kept short (graph node 7.13): only the axioms are fixed; form first, with C as
the bootstrap only; every part replaceable; real flows watched live before checks; fail undoes
everything back to the last choice; several parents are one composed shape; ice, water and gas
are states of any node; all memory is the framebuffer; pages say only what is.

- **The seed's own nodes are not held to blueprints.** The meta blueprint and the check stand for the component
  packages. The files the seed is made of (`form/`, `lens/lens.ck`, `region/`) are Form bound by name: their records
  are read by a bare number (`make ask Q='saved("bare-reads-by-file")'` says where), nothing declares their shapes in
  `nums/blueprints.ck`, and `nums/search.ck` still walks a package by a ladder over `(blueprint tree)`.
    Builder 540 (Cursor, 2026-12-08): `form/seed-nodes.ck` owns that gap as Form (`nums.load-search`):
    parts name seed-files-bound-by-name / records-read-by-bare-number / shapes-undeclared-in-blueprints / search-walks-blueprint-tree-ladder; `seed-nodes-emit` refuses with `refuse-not-yet`;
    `form.seed-nodes` answers `seed-nodes-gap-held`. Holding the seed's own nodes to blueprints, with form/lens/region shapes declared in nums/blueprints.ck instead of bare-number part reads and with nums/search.ck no longer walking a package by a ladder over (blueprint tree) for that tip into Form is not written. Known by running:
    `ground/seed-nodes-gap.ck` (17 meaning yeses).
