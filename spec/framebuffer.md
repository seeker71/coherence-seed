# The framebuffer, floor version

The definition (graph nodes 5.7.6 and 5.7.7): all memory of every object, node and stack
is read and written in one shared memory space, which can be recorded like video with no cost to
the runtime and played back to see what happened, when and where. The blueprint is stored next to
each object, and a record can name who last wrote it.

This page fixes how the bootstrap does that. `bootstrap/fb.h` is the layout in C, `bootstrap/ck.c`
is the only writer, and `tools/fb.ck`, a program in Form, is the observer: `make -s fb DO='show NAME'`
runs it by hand and `$(call fb,show NAME)` in a recipe, and `fb show NAME` on this page stands for either.
Use `fb show NAME reason` to read the machine’s reason without formatting bindings or ranking costs.

The observer reads the layout version and area count before following any region offsets.
Live regions and recordings from another layout close with an incompatibility message.
The substrate header also identifies its version and extent within the region.

Linux identifies the executable by hashing its GNU build ID into the image identity.
The reader checks the ELF64 program headers and notes in the initial 8 KiB. When the
ID is absent or beyond that window it hashes the executable. A snapshot reserves a
private mapping and copies the occupied extents. The same image checks apply at
entry. `make check-native` changes the last byte of a build ID between two pairs of
starts and checks actual image entry.

## The region

- The bootstrap reserves a shared region with stable addresses. An ordinary run's region has no
  name, and the OS releases it even if the process is killed: on Linux a mapping of no object, on
  Darwin an object of shared memory unlinked as soon as it is mapped (`/ck.own.<pid>` for that
  moment), since Darwin takes 6.6 M instructions for each TiB mapped of no object and none for an
  object's. Where the host gives no object the region is a mapping of none there too: a process
  that does nothing then takes 27.9 M instructions where it takes 16.6 M. Set `CK_FB` to
  publish a run by name. A published run remains available after exit until `fb drop NAME`, or until
  it is let go (below, "The regions of ended runs").
- **On a phone.** A process there has 39 bits of addresses. On Linux the region lies at 128 GiB, and with `CK_MEMORY_BYTES` of 64 MiB
  it reserves under 8 GiB. Android names no shared memory and gives an app's programs a folder that holds nothing else; who builds the
  seed for an app supplies both (Coherence-Network, `mobile/sema-companion/nums/phone.h`).
- **The processes seen.** Every process of the bootstrap stands in one small shared object,
  `/ck.seen`: 1,024 rows of a process id and the name its region is published under, or none.
  A start takes away the rows of processes that are gone and writes its own, and its row goes
  when it ends by `exit`. `fb list` shows each row whose process lives, with its program; and
  for one that published its region the machine's mode and step, the steps a second over a
  fifth of a second, the nodes, the binding the running activation is charged to, the outcome
  when it is done, and the five bindings of most steps (below, "Where a run spends its time").
  It takes away the rows of the gone as a start does.
- **The regions of ended runs.** An ended run's row keeps its region's name, and a start takes only a row
  that names none, from the last one down. `fb list`, `fb drop` and `fb leave` go over the rows
  (`region/ended.ck`): each ended region is marked with the time it was first seen ended; the 16 that ended last
  stay, and so does any that ended within half an hour. The others go, and a row whose region is no
  longer there is free again. A name a living run or a later one has is judged by that run. `/ck.run.PID`,
  the rows of a run of targets, stays until the next run drops it. `fb leave PID` lets go every
  region whose name has PID as a part between dots, which is how a recipe names its own by its shell;
  `$(leaves)` in its EXIT trap does it on every way out, and what a shell killed outright leaves goes with the
  others. `ground/ended-regions.ck` runs this on real ended runs; `make check-live` runs it and the three ways out.
- **Asking a run with no name for one.** `fb show PID` (and `cost`, `record`), and a query's `region("PID")`
  (`region/far.ck`, `far.published`), name a process by its id. When its row has no name, the observer writes `?` there and waits up to two seconds; at
  its next step the walker copies every page its areas and heads have written, the text's too,
  into a new object `/ck.pid.<pid>` and maps it where the region lies, all but the stack and the
  page under it, then writes that name in its row. The run goes on in a region others see, as if
  `CK_FB` had named it, and the region stays after the process until `fb drop` takes it. Nothing is
  printed and no signal is sent; a `fb show` of the run reads the same as one of the run named
  from its start, all but its step, pid and allowance (`make check-live`, "asked"). GPU work bound over the old pages
  heals by one path, `metal.healed`, for a mounted station's turn, a one-shot batch and a one-shot
  map alike: before the run and after it, it asks whether every view still lies on the region's
  object; if one does not, it takes new views, empties the plan cache, records a `rebound` signal in
  `metal.events` and runs once more, and a region that moved again declines. A view over pages that
  moved is released only as the next GPU work opens its pool, so a run finishes on the old pages
  before its answer is read (`ground/matvec-pair.ck`, `ground/metal-operators.ck`). What this does
  not cover: a run that takes no step (in a host call, in code a program gave, or not yet walking)
  answers when it steps again, or not at all; the stack stays the process's own; a process of an
  older bootstrap leaves the `?` unanswered. What the rows do not cover: a process id
  the host gave again keeps a dead row until that process ends too; when all rows are taken a
  process is not listed; an object named `/ck.seen` that is not this table is not told apart.
- **Glass.** `./ck text region/glance.ck` opens the live terminal monitor. With an empty pipe
  it prints one frame. The process view reads the shared process list. Select a process with the
  arrows and press Return for its published region. The atlas, memory, flow and choice views read
  the local framebuffer. The monitor waits for a key or a half-second refresh. Darwin also supplies
  per-process resource counters. Press `q` to leave.
- **Why a region is not published by default.** It was tried: with every region named
  `/ck.<pid>`, a start that enters its image took 136 ms by the clock where an anonymous one
  takes 6 ms (20 starts each, this machine), since a region others see cannot map the image's
  pages and is filled by reading them into the shared object; the full run took 244 s of its
  213 s.
- Set `CK_SHARE` to a name and run after the prelude `share/all.ck`, and the process becomes a
  member of the substrate of that name (below). It starts alone, as any process does. The prelude
  maps the substrate at byte 2^43 of the region's addresses, as every member has it, by asking the
  host for that place and taking no other; nothing between is reserved. `CK_SHARE_BYTES` is that
  substrate's allowance, set by whoever makes it. With `CK_SHARE` set the bootstrap itself only
  gives the four tables keyed by handle room for every handle.
- The runtime gives all tables one allowance for touched memory. It charges their page-rounded
  high-water marks, the two heads, the thread's entire stack and the executable copy of code.
  Cells, bound-by-node, print-numbers and foreign-cells are keyed by handle, so they are charged by the pages
  they use instead: a page is charged when it is first used, one bit for it in `touched`, and a
  page not yet used is never read, since reading it would take it.
  Backtracking can reuse charged pages. A give-back ends each table where the nodes end, in a member past the last key it holds, and a page
  wholly past that end is no longer charged and goes back to the host. Each table retains space to grow into the common pool.
  `fb show NAME` reports both the virtual reservation and the shared memory allowance.
  The stack grows with no call that could be asked, so it is charged whole when the region is made
  and is sized by the allowance: a part in `fb.stack-share` of it, at least `fb.stack-least` or
  half of a smaller allowance, and no more than its row of `fb.reserve`.
- Each area has a ceiling from `region/layout.ck` (`fb.reserve`). The bootstrap caps
  each ordinary reservation at twice the memory allowance plus finishing space.
  This covers the program and its answer even when one table takes all available memory.
  The layout ceilings include 2^31 records or words for walker tables, 4 GiB for born code,
  the binding counts addressable by a limit word, and 256 GiB each for the
  text and the asked, answered, gathering and suspended bytes, for the store's areas of a process
  alone what a handle reaches (2^32 nodes and 144 GiB of their ids, 256 GiB each of leaf bytes and
  children, 32 GiB for each settled index), 4 GiB each for rooms, effects and declines, 1 GiB for the process's two
  working indexes, one word for each handle a lane has for the four tables keyed by handle, and
  the stack last, up to 64 MiB, under a page nothing may touch. These reservations use
  address space. Pages count against `member.allowance` as the process fills them.
- At startup, the machine's physical memory is divided by the number of online CPUs plus one,
  leaving room for other work: a share of the machine, not the free pages of one moment, which a
  neighbour's passing spike can empty. Past 64 MiB a process claims what it has touched as a row of
  bytes in the machine's account (`share/account.ck`, `/ck.account` or `CK_ACCOUNT`), and each
  megabyte of growth waits if the claims together would exceed physical memory or macOS reports
  critical pressure. The retry allowance covers ten seconds of sleep. `fb show NAME waited` reports
  elapsed wait in nanoseconds, including scheduler delays beyond each sleep. Those delays do not
  consume the retry allowance. If growth is still refused, it faults `full`. The next reader releases
  claims left by dead processes. On Linux the default allowance is half of `/dev/shm` (`f_blocks`), and a growth is admitted only while that backing still has room (`f_bavail`), named or unnamed. A finite address-space
  limit lowers the allowance. Named framebuffers use the same reservation rule as private
  ones. Shared members retain the full handle range in their keyed tables so they can
  address other lanes. Only touched pages are charged. `CK_MEMORY_BYTES` names the allowance in
  decimal bytes, below that share or above it; the host is still asked at each step of growth.
- A request past the allowance follows Form's existing `full` fault for the growing area.
  As an area's high-water mark crosses a MiB boundary, the runtime samples the host again
  before admitting growth. File input is read in bounded chunks and reports a full area if the
  complete input will not fit. A file a process alone reads whole lies once, in the leaf bytes
  where its leaf takes it (full with `leaf-bytes`); a peer's answer, and a member's file, pass
  through the text. A leaf's digest outside the text is taken a piece of 1 MiB at a time.
- Each area but the stack begins `fb.hue` bytes (128, the longest line of a data cache among the
  hosts here) into its first page for each area before it, so the first records of no two areas
  fall on one set of a cache whose line is at most that. It is a row of the layout and not asked
  of the host, so a region is laid out alike on every host. A reader finds each area by its offset
  in the head.

## A region at rest

A start is what runs before the program: the files given after it (`ck run F B..`), or the image
`seed-run` opens with its first part. When the start has run and the region is at rest, it is a
function of what was read, and is saved once; every later start with the same name maps it.

- **At rest** means: no choice open, nothing held back (`after`), nothing asked from outside, no
  binding made from outside, no note of code kept back, not a member of a named substrate, and
  nothing taken from the host or the process since the start began. What a start may do and stay at
  rest is what is known to keep the region a function of the files it read: the walker's work on
  nodes, cells, rooms and bindings, reading a file with no choice open, and a `peek` of bytes an
  image keeps as they were, which are the two heads and the areas `fb.kept` names in
  `region/layout.ck`, but the words of `fb.own`. Anything else counts in `member.taken` and the
  start is not saved: a call of the host, `clock`, any other `peek`, any code a program
  runs (code reads what it likes, and is given the region's address), a read of a file not there,
  a read under a choice, more than 64 files. So does any fault whose coming follows the process
  and not the program, caught or not: `full` of any area, which follows the allowance, the stack
  and the host's free memory, and `crash`, which follows how deep the native stack goes. A fault
  the program alone decides, as `irreversible`, `arity` or its own, leaves the start at rest.
- **The name** is `region/rest.ck`'s, in two halves of 32 hex digits. The first is known before the
  start runs: the id of a list of whether the port is numeric, the executable's `LC_UUID`, the layout
  version, the substrate offset and the start's paths as given, a path under the executable's folder named from that folder,
  so every checkout of one content gives the same. The second is the id of every file the start read,
  each path named the same way with its bytes. The file is `<name>.image` in a folder of the saver's own: `coherence-seed-images` in
  the folder `CK_IMAGES` names, otherwise `~/Library/Caches/coherence-seed/images` on macOS and
  `$XDG_CACHE_HOME` or `~/.cache`, then `coherence-seed/images`, elsewhere. `CK_IMAGES` set empty,
  or no `HOME` where it is not set, keeps no image, and so does a folder that is not this user's
  alone, or that lies in one another may write (made with mode 0700; the folder above it is
  checked too, before anything is made in it). A home that has no cache folder yet gets the folders
  that lead to it (`ice-image` starts in such a home). Only macOS keeps
  one: the executable's identity is its `LC_UUID`, the one fact the bootstrap gives.
- **The directory is held small.** After it saves an image, `region/rest.ck` first removes each other
  image under the same start name whose maker no longer holds it: the files its rows name, read
  from the folder it was made in and the directory it ran in (both kept in its check), are not
  there or not the bytes it keeps. It then lists its folder
  and removes the images used longest ago, never the one just saved nor one another kept image is
  saved over, and only what it wrote: a
  name of hex digits and `.image` or a witness's `.seen`, a regular file by `lstat`, this user's, beginning
  with an image signature (`CKREST3\n` or `CKREST1\n`) or a witness signature (`CKREST2\n`) matching the file name. A witness older than ten seconds whose image is missing is removed. A builder's temporary file of that name older than ten seconds goes too.
  The default leaves 256 MiB for other starts alongside the largest image, counting at most
  256 MiB of that image as extra space. This lets workers with different starts share a cache.
  A decimal `CK_IMAGES_BYTES` sets the total instead. Both limits are capped at a sixteenth of free
  disk. The writer never removes the image it just published, even if that alone exceeds the cap.
  An image's last use is its modified time: a save sets it, and an entry sets it again on the
  image and on the witness the entry read, so a look at an image that did not enter it is no use.
- **The image** is a head, its extents, the region's pages that hold anything, each at its place,
  the bytes of every file the start read, and the check as stored records: the executable's folder it was
  made in, a row for each file and the directory the start ran in; a row is its path, whether that is named from the executable's folder, its
  device, inode, size and both times, and where its bytes lie. The head holds the 16 bytes of content ID used in the
  filename, the first 16 bytes of the saved file's SHA-256 with the header and extent table zeroed, the layout version and the
  executable's `LC_UUID`. The words of `fb.own` are saved as 0; the born-code table, the working
  indexes and the text past the guard's stack are saved empty, so code is born again at its first
  call. An image of a start that entered another image is saved over that one, its base (or over the
  base of that one, so an image has at most one): its pages are those that differ from the base's,
  a base's page that no area holds now among them as zero, and its check names the base's file and
  keeps the base's head and extent table as bytes and its extents.
- **The builder** takes the snapshot (The saver, below) and hands `region/rest.ck`, found beside
  the executable, every file the start read with the bytes it gave; `region/rest.ck` hands them to
  `region/save.ck`, which a save alone reads, with the parts of its own that the saver shares, when
  `region/index.ck` beside them finds every row of bindings' entry as itself. It reads each
  file again, refuses one that is not a regular file or does not give the same bytes, and keeps those
  bytes and the file's signature; after an entered part, its files are read again and compared with
  the bytes that part's image keeps.
  That node is the image's last part; the file is made by `mkstemp`, so it is this process's own and new,
  written, synced to the disk and then renamed over the name, all by `region/rest.ck`. The builder then puts the snapshot's pages back
  over its own region, so that it goes on exactly as a later start. The text area is saved as it
  was before the start, its count and its high mark, since how far it reached follows the command
  line.
- **Entering.** A later start runs `region/rest.ck` in a fresh region, which has nothing but
  the catalogue, given the executable's identity, the port, the start's paths and the layout's
  facts. For the start's files, then for fewer, it makes the name, and of an image there checks:
  owned by this user and not writable by others, and once opened the same file again by its
  device and inode (`fstat`), its length, the key, the version, the
  executable, every extent inside the region below the stack and apart from the text, in order
  and inside the file, every area laid out as this process lays it out (compared by the host,
  record by record), no code saved, and room in the allowance for what it charges; then it reads
  the rows the image keeps and asks one `stat` for each file, which must be the maker's signature; else
  the signature a witness of this executable's folder holds (`<name>.<id of the folder>.seen`), else the
  file's bytes must be those the image keeps, and then the witness is written. An image made in this
  folder whose files no longer hold is removed. When several images match the name, the reader tries those made here or with a witness here first. These hints never replace verification. If they miss, it searches all candidates. The
  first that holds is entered. An image saved over a base is entered only when the base's head and
  extent table are the bytes its check keeps, including the digest of the base's saved contents.
  The saver hashes once before writing the header. Exact copies and identical rebuilds can share a layer.
  The reader verifies the digest of each open file, including the base, treating the header and extent
  table as zeros as the saver did. A mismatch or a missing stamp means a miss. It answers the open file and the
  extents, and the base's file and extents before them, and only then does the bootstrap make the region zero again and map the pages
  copy-on-write (`CK_FB`: read into the shared object instead), and the words of `fb.own` are
  this process's again. Any other answer makes the region what `fb_open` made, and the start
  runs cold and saves a new image. The member record's `entered` says which happened: how many
  of the start's files the image this run entered stood for, and 0 for a start that ran cold.
  It is one of the process's own words, so no image keeps it.
  Its neighbour `started` is 0 in every start and 1 from the moment the start is over, in the program: a file of a start
  can ask whether it runs as a start (`form/keep.ck` compiles only then). It is not one of the process's own words, so a start
  may read it and still be saved: the bootstrap sets it after the save.
- **What a run read.** When `CK_READS` names a file, the bootstrap adds a line to it for every
  file a process reads: the path the host has for what was opened, so a file given as the input
  is named as itself, or a question mark and the path asked for when none opened. A start that
  was entered read none of the files its image stands for, and notes none. A process keeps its
  lines and writes them in one piece when it ends (or when 64 KiB are kept, or a fault of the
  processor ends it), so a target of the full run opens the file once for each process and not
  once for each file it read. `make check-full` keys a target's verdict by these lines (the
  Makefile says how).
- **What runs after.** A node a start leaves in the cell under the entry `after` runs once the
  start is over (when two of its files leave one each, the first, then the second), in every process, whether the start ran or was entered: a package's opening, the
  door, the device, the join, follows its loading and is not saved with it. `share/all.ck`,
  `host/metal-all.ck`, `data/all.ck`, `sqlite/all.ck` and `network/server.ck` leave theirs there, and so does the first part of a Metal image. The last three open the door as they load where the program already runs (`fb.started-at`) and no choice is open (`host.search-open`).
- **The saver.** When a part of a start is judged at rest the bootstrap takes a copy-on-write snapshot of
  the region below the stack (`vm_copy`), with the words of `fb.own` as 0 and the text as before
  the start, in place of an earlier part's. When the start is over, before its program runs, it hands
  the last snapshot to `region/rest.ck` with the page ranges the areas used. Form scans
  those pages for the ones that differ from the base's, or from zero, writes them, the head and the check through the
  host's `creat`, `pwrite`, `fsync` and `rename`, and the bootstrap puts the snapshot's pages back
  over the region, so the builder goes on as a later start has it; when a later part did not rest,
  it copies the region as it is before the save and puts that back instead. Where no other member
  sees the region the pages are, on macOS, put back copied on write (`vm_copy`), so none is held twice.
- **What a part at rest gives back.** When a part of a start is at rest, what lies above each
  area's count is made zero again and is no longer charged; where no other member sees the region,
  whole pages among many such bytes go back to the host, so they are not resident either
  (`zeroed` in `bootstrap/ck.c`).
- **The part at rest.** A start saves the longest part of it that leaves the region at
  rest, also when an image stood for its first files, whose checks then go into the longer image, under
  the name of the files so far; so a start whose last file takes from the host keeps the image of the files before
  it. A later start tries the image of all its files, then of fewer, and runs the files after the
  part it entered. A start file is checked by the bytes its node was read from, as a file read with
  `file` and the image `seed-run` opens are.
- **Two builds of one start are the same bytes** in one executable's folder, so two builders at once
  each write a file of their own and the second rename leaves what the first did. Built in two
  folders, the pages are the same bytes and the check differs only in the folder and signatures.

## What is in it

The first page is the **head**: a magic word, the layout version (`fb.version`), the writer's
process id, the walker's registers (the **machine**), one **area** entry per table, the doors, and
the **member** part: where the substrate lies (`share`), how many pages the tables keyed by handle
have charged, the process's lane, the node a member runs last (`leave`), the name of the substrate
it is a member of, empty for a process alone, and the newest of the links that running loops of
code have made to the places of their frames that hold nodes (`roots`, `spec/core-operations.md`,
Native code). The region's size and process id stand from its birth on: a start that enters an image
or saves one makes the head aside, with the process's own words in it, and copies it over whole, so a
reader in that moment finds the region as large as it is (`ground/head-stands.ck`). An area entry says what its records are, how large one is, the most it has held,
where the table starts, how many fit and how many are in use; the last four are counted by 64 bits.

Machine code reads the region too, at places it takes from the layout's rows when it is made,
not at offsets written into it. `make header` writes them from the rows as numbers into
`region/places.ck`, which `make check-full` compares as it does the header, so code made from them
holds no words: the emitter (`form/compile.aarch64.ck`) reads the **floor**, the
lowest page the machine stack may reach, counted in pages of 16,384 bytes from the region's start,
and the machine's `serve`, the address code calls to have the bootstrap do an operation on values
in hand (`spec/core-operations.md`, Native code); the step leaf of `form/step.leaf.aarch64.ck` is
made from the rows of where the nodes area starts and of a node's record. A change of the layout
raises its version, and code made from it is made again. `fb.misplaced` names any field the rows
put where C would not, each at a multiple of its width and each record a multiple of its widest
field, so the rows and the C header lay a record out alike. After the last area entry lie the **doors**: addresses the host
gave this process, for code that has no walker to ask. The first is `symbol`,
the address of the host's lookup of a name (`dlsym`); the second is `adopt`, the address of the
bootstrap's own function by which a process becomes a member (below). They come after the area table; a reader finds them at the end of the area
table, by the layout's rows, and the member part after them.

| Area | Records | Holds |
| --- | --- | --- |
| nodes | node | every node: blueprint, writer, where its content id lies once asked for, whether it is a composite, whether it is settled, whether our writers vouch for it (read from their files, the exact derived recipe in the seed, or code they wrote using those), its child or byte count and where its payload is; the table lies in the process's lane of the substrate |
| leaf-bytes, children | bytes, words | the payloads of leaves and composites, in the lane; each leaf starts at a 4-byte boundary, so a device binds it where it lies |
| by-content, by-id | words | the working index: the two indexes over the nodes not yet settled; they can be rebuilt from the nodes |
| frames | frame | the walker's continuations |
| links | link | values gathered for an operation that takes several |
| activations, arguments | activation, words | each running recipe and its arguments, each two words (`argument`): its value and, for a nothing a `let` bound, the reason it came with, so `(let x (nothing "r") (outcome x))` answers `r`; for an implementation, the limit it runs under, which counts the program's own bindings and those made from outside, and the activation and cut scope of whoever used it; and how often a clean activation had run what our writers do not vouch for when it began (`since`), so a writer's pack in it is trusted only while that count stands |
| choice-points | choice-point | each open choice and the marks it returns to, among them how many calls were held back |
| gathered | gathered | answers collected by `all` |
| born-code | code | which code leaves have a runnable copy, and where. The region ground follows each code handle and checks that the extents are ordered, disjoint and inside the emitted bytes |
| bindings | binding | which entries a program has given a new implementation, oldest first, each naming the one before it for the same entry, and the code that is its faster form when it has one |
| bound-by-node | words | for each node, its newest binding of the program in the low 18 bits and its newest from outside above them, each one's `prev` the one before; it can be rebuilt from the bindings |
| outside | binding | what was bound from outside the run: seen by every layer of the program, and not undone by a fail |
| cells | words | for each node used as a cell, the node it holds |
| trail | trail | while a choice is open, what a cell held before each change, so a fail puts it back; and, kept, the last note per cell on a restored path, so a fail leaves it and keeps what it holds |
| reader-opened, gathering-children, gathering-bytes, print-numbers, text | words, bytes | working lists of the reader of records and of the store, and every file read |
| stack | bytes | the machine stack of the C code and of code leaves |
| asked, answered | bytes | the records of a node another process asks the run to evaluate, and the records of its outcome |
| asks | ask | the askers' turns: a row for each ticket, written by the askers, and what each ask cost (below) |
| declines | decline | native calls that could not enter or finish, in execution order, including resumed calls. The records survive rollback. The newest 65,536 stay, each in the place of the oldest, so a run that hands calls back for weeks never fills the area and no row moves under a reader; past that a row's step says when, not its place. The head's `declined` counts every one, and `walked.heard` looks by it |
| after | words | calls held back until every open choice is closed: for each, how many words follow, the recipe and its values |
| noted | words | notes written by code that has not answered yet: a cell and what it will hold, in pairs |
| suspended | byte-table | the functions of code suspended at an answer: for each, its recipe and values, its leaf, the answers given, the place it goes on at and its frame; one lies under each choice that enters it again, and records of choices that are gone are taken away when the next is made |
| pending | words | the calls code has not made yet, one block for each: the block under it in its chain, its neighbours in the list of this call of code, how long the nodes stood when it was written, how many values, and the values; blocks taken are reused by their count; no nodes are made for them |
| rooms | bytes | rooms: each a head, its blueprint, the node that last stored into it, how many stores it has had and its size, then its bytes, changed in place (`spec/core-operations.md`, entries 113 to 117) |
| room-trail | room-trail | while a choice is open, and while code runs, the four bytes of a room as they were before each store, and its writer and count, so a fail, or code that declines, puts them back; code does not keep them for a room it took itself |
| gives | give | how many times nodes were given back, by a fail or as no longer live, and the choice or the node then running, the mark or the floor, and the top of the last time; the most the cells came to before a give-back lowered them (`crest`), and the give-back that last returned pages to the host (`returning`), and the cumulative number of nodes visited by choice reclamation (`visited`) |
| ids | bytes | each content id once asked for: the node's handle, then the id's 32 bytes; when a fail gives nodes back, the ids of those that stay move down with them; in the lane |
| values | words | the values in hand: those of a node's children while its operation runs, and what a call is given; all given back at the walker's next step |
| seen | words | for each lane, how far it was settled when the oldest open choice was made: what a search sees of it |
| touched | bytes | a bit for each page of cells, bound-by-node, print-numbers and foreign-cells, set when the page is first used |
| foreign-cells | words | for each node used as a cell, 1 when what wrote it last was not a writer's or not clean: a clean step that reads it is not clean after |

## The substrate

A node's handle is a place in a node table that lies in a **substrate**. A process alone makes its
own, a part of its region after its own areas, with one **lane**. A named substrate is an object
of that name which every **member** has mapped at the same offset `share`, 2^43, from its region's
first byte, so a place in it is the same offset in each member and rule 3 holds across members. A named substrate has 256 lanes that divide the handles between
them: lane k holds the handles from k·2^24 up to (k+1)·2^24, and a handle names the same node in
every member. Lane 0 belongs to whoever made the substrate and holds nothing at handle 0, the
seeded catalogue, and whatever else its maker had made before it became a member.

A member's nodes, their parts and their ids lie in its lane. Its own area entries for those four
tables point at the substrate's tables, with its lane's part as their count and their room, so the
nodes area's entry still says where node h lies: at its offset plus h records, in every member. The
substrate begins with its own head: a magic word, the layout version, how many areas and lanes it
has, its maker's process id, in `start` its maker's member word (below), the instant it was made,
`share`, its size, its allowance and how much of it is charged, `buried`, the `tide`, and `catalogue`,
a digest of the seeded entries' words and numbers that `region/header.ck` writes into `fb.h`; then one area entry
per table: lanes, nodes, leaf-bytes, children, ids, by-content and by-id.

- **A lane's row** holds `who`, one word that is the member: its process id from bit 42
  up, below that the low 40 bits of the instant the host started that process, in microseconds,
  and in its two lowest bits 2 live, 3 gone or 1 rested, 0 while the row is free; `start`, that
  instant in full, for a reader; `n`, how far the
  lane's records are made, stored with release as the member makes a node or a fail gives nodes
  back; `sw`; what the lane has charged; how many of its nodes a commit forwarded; `inbox`, a
  letter another member put for this one; `bell`, what rang this lane since its member last
  looked. The sender's `post` and `pending` hold waiting letters and `postFirst` names
  the older slot when both are occupied (The channel, below). The fields `nodes`,
  `leaves`, `children` and `ids`, how much of each of its four tables is settled, for a lane at
  rest (A lane is used again, below). These four counts are 64-bit. The allowance sets the
  leaf and child extents. `turn` counts claims and `refused` counts denied growth requests.
- **Settled and working.** Every node of a lane below its `sw` is settled, and its record's
  `settled` byte is 1. A node made while no choice is open, when no working node
  stands, is settled as it is made, but for what a member's walked program makes (The commit,
  below). Any other is working: it is found by the process's own
  by-content and by-id, no other member can hold it, and a fail gives it back. When the whole working set leaves,
  the working index can shrink before it is cleared. Its active size follows the discarded batch
  with room to grow. The reserved storage remains available. With a retained prefix, entries leave
  newest first so each probe still reaches the older entries. A
  settled node lies below every choice point's mark, so no fail reaches it, and the substrate's
  by-content and by-id find it. That holds because no choice opens again once closed: a cut stops
  at a running outcome's choice point, which the outcome's end fails into. A fail that would reach
  a settled node ends the process. A member keeps what the walked steps of its program make
  working, and gives back what is not live among it as a process alone does, before it settles the
  rest. In a process alone, between two steps of a program's run with no
  choice open, the settled nodes above the run's floor that nothing live reaches are given back and
  the rest move down, `sw` with them (`spec/core-operations.md`, What is live); a member never moves
  a node it has settled.
- **Reclaiming working nodes.** Before the first discarded node, every surviving handle and all
  its older parts keep their places in both indexes. Only the suffix leaves the indexes, newest
  first. Surviving nodes there enter again under their new handles, oldest first.
- **Entering the index.** In a named substrate the two indexes are made once, for twice the nodes
  the allowance can hold, and never grow. A settled record is written whole above the lane's
  count, its `settled` byte first, and then one compare-and-swap puts its handle in an empty place
  of by-content. There is no lock and no place marked as being filled. A swap that finds the place
  taken looks at what took it: equal content answers instead, and the record just written is
  not counted, since nobody saw it; other content sends the probe on. Then `n` and `sw` rise
  past the record, stored with release. An index place is loaded as a whole, in sequence with the
  swaps. A node's id is a record appended whole to the lane of whoever asked for it, given to the
  node by one swap of its `ida`, and then found by one swap into by-id; whoever asks later makes
  sure of that last step, so a member that died between the two leaves nothing unfound.
- **The commit.** When no choice is open and working nodes stand, they are settled where they
  stand. A process alone does this at the top of the next evaluation step, the newest first as the
  working index forgets them, and ends if it finds equal content already settled, which nothing in
  it can cause. A member does it when its working nodes are due to be collected, after giving back
  those not live; before `handle`, `at` or `native`, so that a number leaves or enters and a leaf
  publishes only over settled nodes (code that asks `handle` or `at` with nodes working declines);
  and at the end of its run. It settles oldest first, because
  another member may have settled equal content since the search began: such a node is forwarded
  to the settled one and gives its place back. The nodes made after it move down, as a fail's
  giving back moves what it keeps, with their parts, cells, bindings and ids, their blueprint,
  writer and children forwarded, and each is settled where it comes to lie; the forwarded node's
  cell, bindings and id go to the settled node; `gives` counts it, the lane's count drops before
  anything moves, and everything the run holds is forwarded: the machine's registers, frames, links, activations, arguments, what was gathered,
  bindings, born code, held-back calls, the heads of rooms and every cell. The lane's row counts
  the nodes forwarded.
- **What a search sees.** While a choice is open or working nodes stand, a member sees of another
  lane only what lay below that lane's `sw` when its oldest choice opened: `seen` keeps each lane's
  `sw` from that moment. It is one moment for all lanes: the substrate's `tide` is a count that is
  raised before any lane's `sw` is, by whoever raises it, and the opening reads the tide, every
  lane and the tide again, and reads again when it moved. A node's parts were below their lanes'
  `sw` before its own lane's tide moved for it, so a search never sees a node without its parts. A settled node of another lane beyond it is, for the maker of nodes and
  for finding by id, not there, so the search makes its own working node and the commit forwards
  it; `at` on its number is the fault `irreversible`. So going an option again meets the same
  nodes, and no run holds two handles for one content. A node in the index is settled together
  with everything below it in its lane, since a lane publishes in order. So whoever takes a node
  of another lane from the index outside a search first raises that lane's `sw` past it, by
  compare-and-swap, when the lane's member has not yet done so itself. A member killed between
  publishing a node and raising `sw` is finished that way by whoever next takes the node, and what
  a published node names is always below its lane's `sw`.
- **Members.** A member is a process id and the instant the host started that process, both in the
  one word a row is claimed by, so a row is never held in the name of an id alone; the word's
  fields are rows of the package (`share.member`). The host is asked through `sysctl` for the
  process of that id, which answers for any process: one that is not there, or is a zombie, or was
  started at another instant, is gone; only if the host cannot be asked does a process count as
  standing. Each process that joins, and each that leaves, looks at every row that was ever
  claimed and retires by compare-and-swap, once, a live row whose member is gone. When no row has
  a member the substrate ends: one process writes its own word in `buried` by compare-and-swap,
  in place of nothing or of the word of a process that is gone, and looks once more: at the rows,
  and at whether a maker that stands has begun the substrate and not finished. If neither, it
  opens the name anew, and unlinks it only when the object of that name holds its own word in
  `buried`; otherwise it takes `buried` back. So a process that still has an ended substrate mapped
  cannot unlink the name of the one made after it, and only one process at a time, the holder of
  `buried`, unlinks at all. An object left empty by a maker that died is given one page and buried
  the same way, by a joiner that has watched that same object stay empty, through its own
  descriptor of it, for twelve hundred looks half a millisecond apart: patience is counted of the
  object, not of the joiner. A maker writes its word in `start` first and, finding `buried` held,
  gives the object up and joins again; one that cannot size its object, or whose allowance is too
  small, or whom the bootstrap will not adopt, gives it up the same way, and never unlinks by
  the name alone. The words these decisions turn on are read and written by one
  compare-and-swap leaf, which orders them among all members. A process that claimed a row and
  then finds `buried` set gives the row up and joins again. So after every member was killed the
  object stays until the next process opens it, buries it and makes a new one. A process waits for
  nobody: it tries six thousand times, half a millisecond apart, and buries a substrate in whose
  head no maker's word appears while it looks twelve hundred times.
- **Becoming a member.** All of that is `share/share.ck`, a component package over the host's rows
  (`host/host.ck`): rows for the host functions it calls (`shm_open`, `ftruncate`, `fstat`,
  `proc_pidinfo`, `getenv` and the rest), rows for the host's constants and record offsets, a row
  for each table of a substrate and how its room is found, one machine-code leaf that compares and
  swaps a word, and functions that read a record's field by the name `region/layout.ck` gives it.
  `share.enter` reads `CK_SHARE` and makes or joins: the maker sizes and maps the object, writes
  its head, its area table and lane 0's row, adopts, and only then writes the magic word, so
  nobody takes a substrate half made; a joiner checks the magic word, then the version, then that the
  catalogue is its own, then whether it is being buried and whether any member lives, claims the first free row, asks whether
  the allowance has room for a lane's first pages, counts its lane among those ever claimed, looks
  at `buried` once more and adopts. Every one of these is a call of the host, which a search
  cannot undo, so it runs with no choice open.
- **Adopt** is the door of this in the bootstrap, reached with the
  substrate's address, a lane, the name and the node to run last: the process's entries for its four lane tables are
  pointed at that lane, and every node it had made while alone is made again there, oldest first,
  as the maker all a member's nodes come from makes one, so content the substrate already holds answers with
  the handle every member knows it by; then everything the run holds is forwarded onto those, as a
  commit forwards. What it made as the first lane's maker did, in the same order, is first
  compared with that lane and keeps its handle without the index being asked. The comparing and the
  making again are a leaf, `ice/remake.ck`, which `make header` compiles from `share/remake.ck` and a
  process holds in the cell of `substrate` once it has loaded `share/load.ck`: it reads and writes the
  lane's tables, both indexes, the lane's row and the tide at the places `region/layout.ck` gives, asks
  the bootstrap nothing, and returns to the door where a table needs room. The door keeps the refusals,
  the pointing of the tables, the room, the moving of cells and bindings, the forwarding and the leaving.
  `ground/remake.ck` runs it against the bootstrap's maker. When the forwarding is done the door takes the
  member's marks of how far each lane is settled, as a search that begins takes them, so what its start became
  in a longer lane is known to it. A process whose processor the leaf was not written for ends there by name:
  it cannot join. It is refused while
  a choice is open, from inside machine code, twice, in a process started without `CK_SHARE`, and,
  for any joiner, including one reusing lane zero, in a process that has given out a handle above the catalogue
  other than the one of its leaving, since that number would name another node after. A start
  may give handles, as the compiling of the walker's leaves does: when a file of the start has
  given one, the member record's `rested` holds one past the highest handle the start gave,
  counted when that file came to rest, the image of the start keeps it, and the door opens only
  when every node below it lies in the first lane as the maker's start made it, each at the
  handle it had; what the start made above is made again by content. A joiner that reaches
  the end of what the maker has settled before `rested` waits for the maker, which is still
  taking its own start into its lane. So a member walks with the leaves its start compiled,
  entered from the image of that start like any run, and a member whose start differs from the
  maker's before `rested` is refused. A start reads nothing of the host that differs from one run
  to the next: the walker's leaves it compiled are kept without timing them. A start that
  compiles them makes nodes one that enters them kept does not (a fail keeps notes, and the
  emitter keeps what it found in notes), but the handles the compiling gives name nodes below
  where the two starts part. The walker's leaves name nodes by handle, all of them made before
  the key of the first leaf (`walk.go`), so a start that holds them, compiled or entered kept,
  gives that key's handle before choosing between a kept leaf and compilation
  (`form/walk.ck`). This fixes the shared prefix before either path can collect its
  temporary nodes. A member joins on its first start beside a maker in
  either order, and one whose start read the host below that key is refused. Once begun, a fault or a full inside it ends the process. The lane-0 member's own nodes, the
  door's among them, are in the substrate like any other.
- **Leaving.** The head's member part holds the node adopt was given, where no program writes; the
  bootstrap runs it once on the walker's thread, after the run's own end or when it ends the
  process itself from inside a run (a program it cannot read, a refusal, an answer it cannot
  write), with the machine put back as the run left it. A member also leaves at a signal that
  would end it (`SIGTERM`, `SIGINT`, `SIGHUP`): the bootstrap's handler, set by adopt, ends the
  process there when no run is under way and otherwise marks that it was asked to end, so that the
  walker ends it between two steps; this is C, since a signal cannot be handed to the walker as a call.
  The mark is the bootstrap's own word, not the `asked` area, which an answer clears and beside which
  `answered` stays set: an ask from outside, answered or being answered, does not hide it. A member whose parent is gone ends the same way, as one hung up on: the
  walker looks at the parent at every look of the bindings' costs (every 4,096 steps or more). The
  package's leaving retires the member's row and buries the substrate if no member is left; while
  it runs, a lane's growth is not refused for the allowance, so a member of a full substrate
  leaves too, a page or so above it. A process alone runs nothing last and keeps the host's own
  way with signals. A member the host kills outright does not leave: the next that looks retires it.
- **The door a member reads.** `share/all.ck` loads the two packages through `share/load.ck`, a
  start that is saved at rest, and holds the opening of the door and the joining in the cell under
  the entry `after`, which runs once the start is over (A region at rest, above). A member started
  with `CK_IMAGES` enters the loaded packages from their image; there is no second copy of their
  bindings to keep in step with them. `share/door.ck` loads and opens in one, for a program that
  needs the door and is not a member.
- **The channel.** A member hands another a settled node by its handle. A member's address is
  its lane plus 256 times the lane's `turn`, so the one who takes a lane next has another
  address; a bare lane number names whoever holds the lane now. A letter is one word: the handle
  in its low 32 bits and the sender's address above them, so the channel and not the letter's
  content says who sent it, and a reply reaches that member or is refused as `left`. A sender
  looks whether the lane's member stands, asking the host when the row says live, and puts the
  letter in the receiver's `inbox` by a compare-and-swap from the empty word, which holds the
  lane's turn, so a swap meant for an earlier member fails. A member that takes a lane empties
  its inbox, both posts and its bell before its row says live. When the inbox is full or
  the sender already has a post for that address, the letter waits in one of two slots
  on the sender's lane, with the receiver's address above the handle. The receiver takes
  the older matching post first. When checking a slot for reuse or finding its own inbox
  and incoming posts empty, the sender can take back a post for a departed member.
  Each such check reports at most one lane and handle in `share.channel-returned`.
  On delivery the sender rings the receiver's `bell`. Bit 0 announces the inbox and bit 1 a post.
  Each of the next 32 bits identifies eight consecutive sender lanes. The receiver combines
  those sets until it has drained the announced groups. A post without a group bit asks it
  to check all lanes. The waiting count still reads the sender rows directly. Only
  when the bell was silent does it wake whoever sleeps on that word (`os_sync_wake_by_address_all`,
  shared between processes). The receiver takes the bell and the inbox each by one swap, and
  checks the announced lanes for posts addressed to this turn. It reads the node
  with `at`. So no node is made for a letter and no record written, and reading it costs the same
  for a leaf and for a node of thousands of parts. `share/channel.ck` is the component package
  (`share.channel-put` and `-send`, `-next` and `-recv`, `-reply`, `-wait`, `-serve`,
  `-waiting-for`), loaded by `share/inbox.ck`, which also binds `share.channel-listen`: it notes
  in the cell of `lane` the area and place of its bell and a recipe, and the walker looks at that
  word between two steps once every choice is closed; what rang is taken by one swap and handed
  to the recipe as a call held back. Each handler runs as a committed call through `after`,
  with the bindings of the running program, including words bound after the inbox loaded.
  A bell that rings while a serving runs is noted, and that serving looks once more before it is
  over. The announced lanes are put down before they are scanned, so a post that comes during the
  scan stays announced.
  A member that
  waits sleeps on its bell (`os_sync_wait_on_address_with_timeout`) until it is rung or its time
  is over. A handle is sent only when every member may see it, below its lane's `sw`; the
  receiver judges that again and drops a number it may not see. What each case answers is in
  `FLOOR.md` (A handle is carried between members).
- **The allowance.** `CK_SHARE_BYTES`, otherwise what the host could spare when the substrate was
  made, is in its head and never changes. Each index has a place for twice the nodes the allowance
  can hold beside it, a thirty-second of the allowance in places, so the two take a quarter of
  it; they and the head are charged in full when it is made; a lane is charged nothing for being claimed, though one is not claimed where its first
  pages would have no room. A lane's growth is charged by whole
  pages: the head's count is read, and the growth is added by one compare-and-swap only when it
  fits, so a growth with no room never counts against another member's; it is the fault `full` with the area's name, and the host is asked again at each
  MiB step as for any area. A member's own allowance (`CK_MEMORY_BYTES`) no longer counts those
  four tables.
- **A lane is used again.** A row's word ends in its state: free, rested, live or gone. A member
  that leaves while others stay leaves its lane at rest (`share.rest`), when no choice is open
  and the host has loaded `share.rest-leaf`. On arm64 and x86_64 that leaf
  sets a table's count and its peak back to what is settled, writes that count, from the lane's
  first place, into the row (`nodes`, `leaves`, `children`, `ids`) and answers the pages freed;
  it is run over the four tables until two passes free nothing, since a count made in Form is
  itself a node, and what was freed leaves the lane's charge and the substrate's. One swap of
  the row's word from gone to rested ends it. A row is taken (`share.claim`) when it is free, or
  rested or gone with its process gone, regardless of its charge.
  The first scanner to find a dead process in a live or departing lane takes its row under its own retired member word, so another process cannot claim it during repair. If recovery itself stops, the next claimant can repeat it. The repair settles what the member published and did not live to mark
  (`share.mend`): a member publishes oldest first, setting a record's `settled` and then swapping
  it into the index by content, and raises `sw` once a commit is through, so the records marked
  settled from `sw` up are published, all but perhaps the last. From the last of them down, one
  the index does not find as itself (`share.indexed`, the bootstrap's hash and probe written in
  Form) is marked not settled again and dropped; `sw` is raised over the rest, after the tide.
  Then it finds by a scan what the leaf would have written (`share.resume`): the
  end of the last settled leaf and of the last settled composite, the last id record whose node
  is settled in the lane, and sets the charge to the pages those hold. `adopt` then goes on above
  the row's counts; the first lane's row is written by `share.make` with handle 0 and a record
  of no id before it. A published substrate can reuse lane zero. Only the initial maker starts at handle one. On recovery the id scan skips the reserved record. What a lane settled is never given back, and the pages stay with the
  object. The allowance follows the counts. At rest `share.charge-balance` compares the head
  with the reservation for the index, head and lanes. It declines a changing snapshot.
  `ground/substrate-recycled.ck` interrupts a reservation between the header and lane writes
  and checks the exact excess. A discrepancy alone never authorizes subtracting a live
  member's reservation.
- `fb.check` reads the substrate's head, its areas and the member's own lane row through the
  description, and checks that `share` and the substrate's nodes area put the nodes where the head
  says. It runs inside a choice, so it also checks that `seen` holds the lane's `sw`, and that every
  node below `sw` has its `settled` byte at 1 and every other at 0.
  `fb.one-handle` walks every lane that was ever claimed, makes each settled node again from its
  blueprint and its parts, and answers how many it made and which were not answered their own
  handle: none, when each content has one handle.
  `region/index.ck` reads and writes a process's settled index by content in Form, by the
  bootstrap's hash and probe: `index.find` answers the handle at a node's place, `index.enter`,
  `index.forget` and `index.plant` write a place, and `index.lost` names the nodes of a list that
  are not found as themselves. `index.stands?` asks the runtime's own store the same of every bound
  name: it writes the names as the records of a stored file and reads them back, and each comes
  back as itself where the index finds it. `region/rest.ck` saves no start whose rows of bindings
  name an entry that is not found (`index.refuse`); it asks the store first, and `index.unfound`
  walks the names only when the store's answer is no.

## Rules

1. **Every record starts with two handles**: its blueprint, and the program node that last wrote it.
   A writer of nothing means the bootstrap's own reader wrote it, before any program ran.
2. **A record names its kind in the system's own numbers.** The kinds of the floor's records are
   catalogue entries 53 to 63, 72, 91, 113, 114, 126 and 127 (`spec/core-operations.md`), so a reader needs no table that
   is not itself in the catalogue.
3. **A reference is a handle or an offset from the region's first byte, never an address.** A copy
   of the region reads the same in another process and at a later time.
4. **A record is complete before the count that makes it reachable moves past it.** A reader that
   takes the counts first never sees a record half made. A count moves down before the records it
   leaves are changed: when a fail gives nodes back, the nodes count drops to the mark, what stays
   moves down, and the count rises past it. A place in the nodes can then hold another node, so a
   reader that keeps nodes by handle reads the count in `gives` and keeps them under it. Two
   working areas, `text` and `values`, take their room by moving the count first and are written
   after: what lies under their counts is whole only between two steps.
5. **The writer does nothing for a reader.** It makes no call, takes no lock and waits for no one.
   It cannot tell whether anyone is reading. What it does look at, once a step, is whether
   someone has asked it something (below).

The walker's registers are fields of the machine record: its mode, the node being evaluated, the
value in hand, the reason, the running activation, the continuation, and `at`, the program node now
running. `at` is the writer stamped on whatever is made next. `step` counts the walker's steps and
serves as the region's clock. The machine keeps two 32-bit flags in one word. `loose` tells the
walker that compiled code may need to run again to recover a missing reason. `in_native` marks
an inlined native call so a processor fault there reaches the fault handler directly.

## The region describes itself

What each record looks like is a node, `region/layout.ck`: for the head, the machine, an area
entry and each kind of record, its fields in order with their widths and whether each holds a
handle, a number or bytes; and the areas by name in the order of the table. `bootstrap/fb.h` is
made from it and from the lexicon (`lens/words.ck`) by a program in form, `region/header.ck`:
`make header` writes it, and `make check-full` compares the stored header with what the nodes generate. So
the catalogue's numbers and the records' layouts are said once, in nodes, and the C follows.

A program reads its own region with `peek` (`spec/core-operations.md`, entries 94 to 96), and
`region/region.ck`, written in form, reads it through the description: `(fb.get "area" "n"
base)` is a field of a record, `(fb.show)` the text of a view of the region with every binding
in words, and `(fb.check)` the list of places where the description and the running region
disagree: the size of each kind of record against the size its area states, the count of areas,
the three places code relies on, the substrate's head and areas, the lane row, and where `share`
puts the nodes. `ground/region-describes-itself.ck` runs that check; a description with a field
widened or two fields changed over is reported.

The same program reads another process's region. `fb.watch` maps it to be read only through
`region/far.ck`, a package over the host's rows, and `region/watch.ck` shows it: every handle
it meets is a place in the other process's node table, so the node is built again here from its
record, its blueprint first, and what is shown is the node and not the number. The name is held
in the cell `fb.where` and the address of the mapping in `fb.mapped`.

## Where a run spends its time

`nums/measure.ck` measures one resolved expression inside the worker. Load the package
with `part.load` and call `nums.measure-answer(slot, expression)` by ID. It identifies the
expression before reading the monotonic clock and records when each answer arrives.
It returns a `nums.timed-answer` and notes the same record in the caller's slot.
The record holds the expression's content ID, both times in nanoseconds and the
actual answer. Alternatives share the start time and retain their original order.
A call that fails or faults before answering leaves the previous record in the slot.
The Metal ground reads that record after a failed call and compares its answer with the
ordinary numeric call.

For a resident comparison, call `nums.compare-answers(slot, prepare, reference,
candidate)` with three resolved expressions. Form runs `prepare` before each
path and samples the first answer from each. Use the preparation to restore
shared inputs and any mutable state that can affect the answer. Each sample records the expression ID, both clock
readings and the content ID of the complete answer. The clock covers execution
through the answer, including any requested device readback. Hashing the answer
happens afterward. The worker notes the completed pair in the caller's slot.
`nums.same-content(pair)` compares the two answer IDs. A different answer
leaves both samples available for inspection. A failed preparation or execution
leaves the previous pair in the slot.

The walker's registers are in the region, so looking at them at intervals is a profile.
`region/profile.ck`, written in form, looks at another process's region once a millisecond until
it ends, at most two thousand times, and counts two things: the node the walker was at, and the
recipe of the activation that was running. It then shows the most frequent of each, in the lens's
words and with the names the recipes' arguments have:

```bash
printf /ck.demo | ./ck text region/profile.ck
```

The run that is looked at does nothing for it. A look is a sample: what is met often is seen,
what is met rarely is not.

**A binding's cost** is counted by the walker itself and lies in the binding's record, so the
profile of any run is in its region with nothing added:

- `steps`: the walker's steps that began in an activation charged to the binding. An activation is
  charged to the binding that entered it; a recipe called with no binding of its own is charged to
  its caller's, and a recipe whose code declined to its own. Steps charged to no binding are the
  machine's `step` less the sum.
- `made`: the nodes those steps made, counted when made, whether or not a fail gave them back.
- `uses`: the times the binding was applied, its code or its recipe.
- `ran` and `fell`: of those, the times its faster form answered as code, and the times that code
  declined and the walker ran the recipe instead. A use that is neither was walked: the binding has
  no faster form, it was given its node, or it ran beneath a faster form that declined.
  For a step bound directly to native code, `ran` counts completed calls and `fell`
  counts unsuccessful attempts that went to the next binding. The remaining uses
  (`uses - ran - fell`) requested `base` explicitly. The decline table keeps actual declines.
- `delay` and `skip` count eligible calls. After more than `walked.declines-past` declines since
  the last look, the chooser rests code that served none of the calls in between and offers it again
  later (`walked.refused`). The next decline review waits 24 times as long as the previous
  review took (`walked.heal-after`). If some calls completed in code but fewer than four in
  five did, each full group of `walked.declines-past` new declines adds 256 eligible calls to
  the retry delay, up to 4096. At four in five or better the delay returns to zero. A decline
  copies `delay` to `skip`. Each eligible call spends one
  remaining skip in the walker. A successful retry leaves the next call eligible. Installing or
  removing code and starting a warm image clear both fields.
- `over` and `laid`: the step at which a writer of code first asked for this binding, and the step at
  which this binding was last given code. Code laid since may hold what was asked for, so a binding
  that goes away takes that code with it.

- `coded`: the clock's nanoseconds inside the binding's code, counted where the walker called it at
  the outermost call, as the member's `coded` is: code called beneath other code adds to the binding
  the walker entered, not to its own. `make ask Q='region("/ck.name") saved("hot")'` answers the
  bindings by it; `lean.hot` (`form/hot.ck`) reads the same rows inside the run, and `lean.tend`
  gives a binding whose time has reached the row `lean.heat` its lean form (`form/lean.ck`).
  An external chooser can invoke `lean.tend` through a live ask. Read `(held heat.report)`
  for the decision, class, calls, node counts, retry threshold and installation result.
- `under`: every gap-th step each binding with an activation on the continuation is given the
  steps since the last look, once however often it stands there (`seen` holds the look that last counted it). The
  gap is 4,096, or the power of two at least four times as long as the continuation last looked
  at, so a recursion millions deep is looked at in time linear in its steps. It is a
  look, not a count: a recipe left by a call in its last place is no longer on the continuation.

A process alone answers its own events with the same bell (`form/events.ck`). It takes a room of one word,
finds the word's place in the area `rooms`, and notes that place and a recipe in the cell `lane`, so the walker
hands what rang to it at the next step with no choice open. An event is a row (`ev.row`: the event,
its state, what the handler did, what it changed) in the cell `"events"`; the event is a record of its own
blueprint, and the handler is what that blueprint is bound to. A fault nothing recovers is handed to the node the
cell `"walked.fault"` holds at the call it met: the walker follows the frames of the faulted activation and those above it
in the stack of activations down to the frame the call's answer goes to, so a recursion heals at the call that faulted, closes the choices opened above it and gives back the frames, and pushes
an aside frame there that holds the faulted node, the call's activation (`i`) and the reason (`vals`); what that node
answers is the call's answer, and a fault inside it ends the run as before.
The lane's `refused` counts every growth the allowance refused, in a process alone or shared. The walker's own look
(`walked.during`) samples the binding charged for the activation of its aside frame, which is how `ev.watch` finds a
recipe taking most of the steps. When the program ends with an answer, after what was held back for later, the
walker runs what the cell `walked.end` holds, while it holds a node with children, and keeps the answer it had;
`ev.watch` notes there a node that clears the cell, closes its trials and calls one recipe more, the step at which
the walker answers the bell those verdicts rang.
`make ask Q='region("/ck.name") saved("events")'` reads the rows, raised, answered
or unanswered.

The member record also counts what the start did for what walked, each a word of the process's own (`fb.own`), so a run that
enters an image begins at 0: `chosen` and `choosing`, how many times the chooser (`form/walked.ck`) ran and the steps it walked;
`claimed`, whether the run entered a start that was due and took it on; `imaged`, whether it saved an image of its start;
`unchosen`, the times the chooser's answer was no list of entries; and `taken`, above, which says why a start was not saved.
`make ask Q='region("/ck.name") saved("start-counts")'` answers them with `entered`; nothing is printed to say them.
`saved("start-steps")` gives the steps before loading, loading startup files, deciding whether to
compile, saving the image and running `after`, then unbound startup steps, steps in surviving
bindings added after startup, steps handed to the ledger and total walked steps. Unbound steps
overlap the startup phases. Handed steps come from eligible startup bindings used by the program.
A start on either processor holds `walked.rule`. The ledger records the implementation ID, so a
replacement recipe starts with its own count. A run that enters an image claims a due rebuild
under the ledger lock only when the entire start matches. A longer start walks first and
earns its own handoffs. The chooser gets the steps recorded at the claim, or, where that is more, the
steps that fit in the time the start's runs have spent outside compiled code: the ledger keeps that time
in the start's row (`walked.spent-at`), so on a processor that walks slower a choice may take as much longer.
To them comes the cost of the compiler tiers, the compiler build and its readback check. The claim also covers
the compiler reproducing itself before the requested recipes run. The walker
checks that work at sampling points. While compiled code runs between samples, it checks
processor time as it returns temporary nodes.
The chooser checks that the start can be saved and restores its checkpoint if it runs out
of work or saving fails. A claim that finds no compiler kept for its tree compiles one inside
the start, writes it out, and reads it back held to its probe before it checks that the compiler
compiles itself to the same code. The check then runs code a writer vouches for, and the start
is saved. If a claim wrote shared compiler code but still could not keep the start, the ledger
makes it due once more. On x86_64 the seed holds a ledger leaf that `x64.floor` writes, and the chooser runs by the same rule:
`form/keep.ck` compiles there through `base.floor` in the same tiers, `form/cross.ck` writes each unit again for that
processor ([core operations](core-operations.md)), and there is no lean. Where no folder takes kept code,
nothing is compiled for a start.
Automatic discovery keeps a separate entry for a nested continuation when normalization
introduces a fallback to the walker. It checks both bodies for callees and marks each
name before compiling it, including recursive calls. A family has one row per callee.
`x64.floor` caches one hint per name. It checks a position against the current
row and reuses a miss only for the same family.
`x64.floor` indexes incoming argument kinds for each inference round. A scalar answer can
still require private generator slots. A search inside `first` visits the alternatives in order,
restoring the enclosing failure target before trying the remainder or returning the first answer.

On both processors the compiler is loaded inside a way that fails once the code is noted, so what it bound is put back
and the program sees the names it saw before: a package that asks whether the compiler is there (`crypto.compiler`)
is answered as in a start that was not chosen.
A chooser measures the processor time spent saving the start and compiling each recipe. A
claim made on a busy machine excludes time spent waiting for the CPU. The lean tier compares walked
work since compilation with compiling the recipe and saving the image, in walked steps. Lean code
holds the pid of the process that made it, so a start that leaned is not saved; a start's chooser
leans only where `walked.lean-heat` asks, and the chooser inside a run (`walked.during`), which
saves nothing, leans as the rows say. Since its work is not kept, it compiles only once the recipes it
would take have walked for longer than the compiler takes to begin and `walked.during-each` for each of
them, 200 ms as measured with what they call; until then the steps count toward the start's own choice. So a start whose recipes another tree compiled is saved with
their code, and the next process over the same cache enters it and answers by code.
Every tree on the machine shares its compilers in `CK_CODE`, otherwise `code` beside `images`, each under its whole
key as `compiler-<key>-code` and `-lens`, so no tree writes over another's. `region/rest.ck` states each kept folder's
budget (`rest.digests-bytes`, `rest.code-bytes`, `rest.once-bytes`). What is written there leaves the
mark `.ck-trim-due`; for digests only the first write and one in 4096 after it do, counted in `.ck-written`. At its end
a run takes the mark away, and the one that got it trims, so many runs at once look through a folder once. A trim that
is killed waits for the next mark; one that ran out of room puts it back. Past the budget by more than sixteen of its
oldest entry, `region/trim.ck` sums what the folder holds by age and takes the oldest out in a few passes, to between
three quarters of the budget and the budget. A small excess goes entry by entry, and so do code and its lens, which
leave together. It notes each folder in the cell `"kept.trimmed"` with its budget, what it held and what it took out: `make ask Q='region("/ck.name") cell("kept.trimmed")'`.

Which way the start's own leaves came is in three cells, `"start.walk.go"`, `"start.walk.restore"` and `"start.digest.main"`:
`"kept"` when the leaf was read from the kept code, `"made"` when this start compiled it (`form/walk.ck`, `form/digest.ck`).
An image keeps the cells, so a run that entered one shows its maker's: `make ask Q='region("/ck.name") cell("start.walk.go")'`.

The member record holds the run's time by the clock: `timed`, the nanoseconds in runs of the walker,
and `coded`, those spent inside code the walker called, counted at the outermost call. Both counters
measure elapsed uptime, including time scheduled out and excluding system sleep. Programs and
socket deadlines continue to use the host monotonic clock. So
`make ask Q='region("/ck.name") saved("walked-share")'` answers the walked steps, the uses, the uses
code answered and declined, the two times, and `trodden`, every step the process walked; `saved("walked")` the
same for each binding by its walked steps. What a start walks, the compiling done in it among it, is not in the sums
over the bindings, which a warm run resets after any compiler claim; `trodden` holds it, and what a fail put back,
and the printing of the answer. Trimming the cache releases its private bindings before reporting. It is the walker's own count, a word of the process's own like the times.
The walked ledger opens for reading and writing with creation and without truncation. Writers lock
the same file before reading and hold the lock through the update. The ledger leaf reports a failed
lock, read, seek, write or close to its caller.
When `CK_WALKED` names a published region, the seed's arm64 or x86_64 tally leaf claims one
row of `tallies` as the process ends. It writes those seven numbers, processor time in milliseconds,
the process and group IDs, the program name, start entry and reason for a miss. On Darwin it also records disk bytes read and written, peak footprint and retired instructions where the host provides them. The leaves share the Form recipe in
`form/walked-ledger.ck`. Declined compilations record their walked steps and become eligible
again when that work doubles. A decline without a count takes its baseline at the next
observation. The writer publishes the PID last by compare-and-swap.
For numeric fields, `make -s fb DO='tallies NAME pid steps missed'` reads published rows in batches.
It takes column offsets and widths from the tally layout and writes tab-separated values.
`region("/ck.run.N") saved("run-processes")` lists published rows while other processes
are still running. Each row holds the process group, PID, steps, uses, runs, falls,
coding time, timed work, CPU time, total steps, program, start entry, miss reason, the four resource readings, how often code was turned away because its writer was not vouched for, and how often the rule that chooses for a start ended in a fault. `make ground-isolated` and `make ground-files-form` stop at such a fault and name the member. The start itself says the word of the reason on the error output. The release report gives the number of processes with readings alongside the total. It sums traffic and instructions and takes the largest individual peak. Two processes in one
group retain separate rows. The release report uses this same query and groups
the finished processes by target. The region name is in `.ck-run`.
It is there for what a region cannot be asked of, the many processes of a target that are gone: `make check-deep`
sets it for each target and prints, by target and by program, how much the real flows walk, and the full run keeps
a target's steps from it to say whether the target begins from the stage's images. A run that is one process is
asked of its region (`CK_FB`), as `make check-header` does.

A fail does not undo a cost, and a binding a fail takes away takes its cost with it. A run that
enters the image of its start begins with every cost and both times at 0, so what it shows is its own; the cost of
a start is seen in the run that made the image. `fb show NAME` lists the 24
bindings of most steps, `fb cost NAME` all of them, and `region/costs.ck` the same with the lens's
words, a line each to sort:

```bash
printf /ck.demo | ./ck text region/costs.ck | sort -rn | head -30
```

The cost heading includes the member’s interpreted recipe entries. This counts named and anonymous
recipe activations, including fallback and comparison walks. It excludes the outer driver activation.
Subtract two readings on the same worker to measure a warm interval. A zero decline count alone
cannot tell whether every recipe ran compiled.

What the count does not see: the instructions inside a step (a step that makes a node, restores a
choice or runs the return leaf costs many times one that does not), and anything code does.

## Asking a running program

A second process can ask a running program to evaluate a node. It writes the node's records
(`spec/node-encoding.md`, section 8) in the area `asked` and then that area's count; between two
steps the walker sees the count, evaluates the node and, when it answers a leaf, writes that leaf's
bytes in the area `answered` with their count, and sets the count of `asked` back to nothing. The
asker sends `(list w x)`, where w is the writer of records, `bin.write` of `form/nodes.ck`, a recipe
that calls nothing bound. The walker evaluates x, then `(outcome (call w o))` on o, x's outcome,
beneath every binding, as the answer line is printed, and answers the leaf it gives: the outcome as
its records. The writer marks what it has written with `hold`, which the outcome takes back. The run goes on where it was: the node it was about to evaluate, its
activation, its cut scope and the reason in hand are kept in a frame and taken up again.

The node is evaluated as `(outcome (outside x))` (`spec/core-operations.md`, entries 82 and
101), with no arguments. So a request can read any cell and call anything the program has
bound; what it binds is bound from outside the run, seen at every layer and kept; and nothing
else it did stays but its notes, whether it answered, failed or faulted. The writer is given the
same 16 MiB past the allowance as the answer line and the final cache and tally writes.
A request that is not a writer and a node is
refused with `kind`. The answer is what `outcome` gives: `(list "node" v)`, `(list "nothing" reason)` or
`(list "fault" reason)`. A request that cannot be read, or one whose writing fails or does not fit
in `answered`, is answered with no bytes, and the asker answers `(list "nothing" "unanswered")`.
A numeric port (`seed-run IMAGE`) is asked the same way: the request and the answer are records there too, and
its outcome's word, which that run keeps as a number, is read back as the asker's (`ask.said`). Between two
requests the port waits for its input with `select` a hundredth of a second at a time (`form/port.ck`, `waits`),
each wait a step, so a resident worker waiting for its next turn is asked like any run.

`region/ask.ck`, written in form, is the asker, run with `region/all.ck` as its start. Its first
line of input is the region's name and
the rest a node in the lens's words:

```bash
printf '/ck.demo\n(bind add (lazy (seq (note #1002 (add 1 (if (held #1002) (held #1002) 0))) (base $0))))' | ./ck text region/ask.ck region/all.ck
```

puts a counter on every addition the program makes from then on, `(held #1002)` reads it while
the program runs, and `(unbind add)` takes it off. The asker maps the region through the host's
own `shm_open` and `mmap`, called by name, writes with `memcpy`, and waits by looking at the
count once a millisecond. It asks a program and not a start: until the region's `member.started`
is set it writes nothing, looking once a millisecond while the run's process lives, and answers
`(list "nothing" "starting")` when it ended first. A start that is asked would not be at rest, and what the ask bound
would stand under the start's own compiling. Askers take turns: each takes a ticket by a swap on the count of the
run's `asks` area, writes its row (ticket, pid, state: 1 waiting, 2 asking, 3 done, 4 passed) and asks once every ticket
before it is done or passed; row 0's ticket is the last one done. A waiting asker passes a row whose asker has ended, or
one left unwritten for 2,000 looks, whose asker takes a new ticket. So each ask is taken once, in the order of its
ticket, and a waiting one is a row: `make ask Q='region("/ck.demo") area("asks") {.ticket, .pid, .state}'`.
A run that takes no step (in a host call, or in code) does not take an ask. When `asked` is still unread after
`ask.take-patience` (ten seconds, or the held `"ask patience"` in nanoseconds), the asker takes its request back
by a swap on the count, and answers `(list "nothing" "untaken")`; a request the run has begun (`answered` set) is
waited for. A request an ended asker left behind is taken back by the next asker in the same way. `make check-image`
asks its resident worker between turns, and a run asleep in a host call, through `ground/asked-worker.ck`;
`make resident-states` asks the 3B worker's `(held metal.inputs-bound)` while its turns run, and between turns its
copied and bound inputs, held against its own cells read in place (`fb.cell-whole`).

`region/lend.ck` asks the same way, but lends: it sends the node wrapped by `ask.lent`, which keeps a copy of
each of the run's own binding records and binds `note` to `hold` while the node runs under an outcome, so the node's
notes are put back with it. Then it takes away every binding it made from outside, writes back, with `store`, each
record of the run's own whose counts moved (its uses, steps, nodes and time, and those of its faster form), and
answers the node's answer, or fails or faults as the node did. What the ask walked counts for no recipe of the run; it
counts for the ask. Every ask, lent or not, is sent wrapped by `ask.counted`, which writes in the asker's row the steps
the node walked and `raised`, the most the cells came to while it ran: the level at its end, or the give record's
`crest` if a give-back inside the ask lowered them from higher (the ask sets the crest to where it began). The asker,
once answered, writes the level the run is left at. So a running region shows what being asked cost:
`make ask Q='region("/ck.demo") area("asks") {.ticket, .steps, .raised, .left}'` (a plain `(1 + 2)` walks 31 steps, a
lent one some 4,100: it keeps the run's binding records as pieces of sixteen, and after the walk writes back only a piece
that moved; a lent load of `region/all.ck` 2.6 million). A give-back ends each of the four tables keyed by handle where the nodes now end, so that level falls once the ask's
nodes are gone; a member of a named substrate ends them past the last key it still holds, not below, and so keeps what it
holds at a sibling lane's handles. Alone, a cell keyed past the end can still hold a value, which the next nodes born there
would read. A page wholly past a table's end is no longer charged and goes back to the host
(`madvise`, also for a region others see), the machine's account is given back as it is taken, and `returning` in the
give record names the give-back that last did. `ground/lent-cost.ck`, in `make check-live`, lends a run that load three
times and a small ask between, asks plainly, and asks a node that holds 20,000 cells under a choice and then fails; it
holds the answers the same, each ask's steps and most cells in its own row, each level and the pages charged back within
a page of where they began, and pages returned; it asks the same of a member of a named substrate. An ask can so load `region/all.ck` and the lens into a run that has
neither, some thousand bindings, and leave the run with what it had. `make check-live` asks a run this way, twice,
to show the steps and words of its own recipe `#9003`, and reads the run's own bindings' counts the same after:

```bash
printf '%s\n%s' /ck.demo '(seq (step (read (file "region/all.ck"))) (let a (fb.area (fb.named (fb.areas) "bindings")) off (fb.get "area" "off" a) (all (let rec (off + ((range 0 (fb.get "area" "n" a)) * (fb.size "binding"))) (when (100000 < (fb.get "binding" "steps" rec)) (tuple (fb.get "binding" "steps" rec) (lens.show (lens.raise (fb.node (fb.get "binding" "entry" rec)))) (lens.show (lens.raise (fb.node (fb.get "binding" "impl" rec))))))))))' | ./ck text region/lend.ck region/all.ck
```

names each recipe of the run's own that has walked more than 100,000 steps, with its steps and its words.

`region/swap.ck` asks for one entry by name. It reads the program and outside bindings
without rebinding the recipe. `count` takes a baseline, `read` gives the uses since that
baseline and `release` clears it. `cost` gives uses, walked steps, nodes made and outer
compiled nanoseconds, relative to the baseline when one is set. Each read adds the rows
for the same entry, so callers of an earlier binding still count. A walked call of the
current named recipe through `self` counts as another use. A call inside compiled code
is charged to its outer binding.

```bash
printf '/ck.demo\ncount\nwrite.row-of' | ./ck text region/swap.ck region/all.ck
printf '/ck.demo\ncost\nwrite.row-of' | ./ck text region/swap.ck region/all.ck
printf '/ck.demo\nrelease\nwrite.row-of' | ./ck text region/swap.ck region/all.ck
```

For a kept region, `saved("recipe-cost")` shows each recipe binding separately,
including repeated definitions. [The query guide](query.md) describes its columns.

A request can load a module. Asked

```
(seq (step (read (file "form/compile.aarch64.ck"))) (step (read (file "form/heat.ck"))) (heat.watch))
```

a running program loads the emitter and the watcher from outside, and the watcher then compiles
what runs hot. A recursion that takes 14.3 s on the walker, asked this one second after it
began, ended at 1.3 s with the same answer.

The looking and the asking go together in `region/warm.ck`:

```bash
printf /ck.demo | ./ck text region/warm.ck
```

It reads `saved("heaviest")` of the run's region, the bound recipes by the walker's own steps
(`binding.steps`, so nothing is sampled), and asks the run to compile the three it spent the most
steps in, by entry, so the code becomes that binding's faster form and every later call of the
entry runs it, saying what became of each. A run that ends while it is asked is said so, not
faulted. Nothing is put on the run's calls: the run is only asked to do what its own counts found.
check-live grounds it: a run of `ground/warm-live.ck`, with its own chooser held off, has no code
until it is asked, and its later rounds answer by code what it walked.

## Frames, recording and replay

A **frame** is a copy of the head page and of the used part of every area, taken by a second
process that has mapped the region read-only.

- `fb show NAME` takes one frame of a running or kept region and prints it: the machine, and for
  each area how many records are in use, their bytes, and the most it has held. For a member of a
  named substrate it maps that object too and reads the nodes in place, the member's own and what
  any lane has settled.
- `fb show NAME refusals` reads the keys in `nums.surprises` and shows each refusal with its
  count and first value. Only this view searches the lanes for the list of keys.
- `./ck text share/show.ck`, given a substrate's name on its input, maps it alone through the
  same rows a member uses and prints its head and each lane that was ever claimed: its state, its
  process and whether that stands, its nodes, how far they are settled, how many a commit
  forwarded and what it charged. It fails when no substrate of that name stands.
- `fb record NAME FILE MS` takes a frame every MS milliseconds until the writer's process has ended:
  a start the run enters ends its walk with the machine done before the program's own walk begins,
  so done alone is not the end of the run. While the writer enters a saved start, the head of its
  substrate is filled again and says no extent for a moment: a frame is taken again until it says
  this region's, and the recorder stops if the writer ends there. The file
  keeps, for each frame, only the 16 KiB pages that differ from the frame before.
  For an attached member the recorder includes the shared header and lane rows, the member’s
  live nodes and each peer’s settled nodes with their children and leaf bytes. Replay keeps the
  original handles without storing the unused ranges between lanes.
- `fb play FILE` prints one line per frame; `fb play FILE N` prints frame N in full; with a handle
  added it prints that node and the program node that wrote it.

A frame taken while the writer runs is marked `moving`: the step counter changed during the copy,
so its parts may belong to slightly different moments. The counts were read first, so every record
in it was complete when its count was read.

## Observed on the first machine

- 2026-11-27, version 25 against origin/main at 0c9f8c6 (version 24), under `/usr/bin/time -l`,
  instructions and peak footprint the medians of five runs, wall time the median of thirty from
  outside; a warm start has its image in the cache. A process that does nothing: main 14.7 M,
  1.54 MB, 1.43 ms (13.7 M, 1.49 MB, 1.29 ms with an allowance of 64 MiB); here 14.1 M, 1.28 MB
  and 1.25 ms (13.8 M, 1.26 MB, 1.11 ms at 64 MiB): 49 GB of addresses where main reserved 195 GB,
  2 GB at 64 MiB as on main; in alternating runs at 64 MiB 13.76 M against main's 13.59 M, the
  17 KB the executable grew by. The lens flow (`ck text lens/to-nodes.ck lens/all.ck` on
  `(add 1 2)`): main 269.4 M, 3.92 MB, 12.8 ms; cold 269.6 M, 3.67 MB, 11.3 ms; warm 18.0 M,
  2.13 MB, 1.53 ms. The image flow of `check-image`: main 946.5 M, 5.77 MB, 42.6 ms; cold 946.4 M,
  5.60 MB, 40.0 ms; warm 114.0 M, 2.59 MB, 5.6 ms; its start with no request 851.1 M and 38.1 ms on
  main, 15.7 M, 1.84 MB and 1.37 ms warm. The long programs run cold as on main, in instructions:
  `ground/gives-back.ck` 31.359 G against 31.356 G, the long recursion 26.947 G against 26.948 G,
  `ground/nums-compiled-agrees.ck` 206.411 G against 206.410 G; a lookup by id had cost 2.5% while
  it asked first whether the catalogue's ids were made. The lens image is 1.9 MB: 117 pages in 16 extents and a check of 2.7 kB; what a warm
  process maps it shares with every other until it writes a page. Starts that take from the host
  are cold as before: the Metal image's start 1,284 M and 51 ms on both, the maker of a substrate 109.0 M
  and 6.3 ms, a joiner 93.3 M and 6.1 ms.
- 2026-11-27, version 24, after the review, merged with origin/main at b7c76e5: the maker 107.6 M
  instructions, 6.4 ms and 12.7 MB, a joiner 92.3 M, 6.8 ms and 6.5 MB, the door read and nothing
  joined 55.6 M and 2.30 MB, a process alone 13.9 M and 1.48 MB against main's 13.7 M and 1.48 MB; the indexes at half their size, the member word
  read through its rows and the host asked by `sysctl`. With an allowance of 4 MiB the maker's
  footprint is 4.0 MB.
- 2026-11-27, version 23, the member's start in Form against the start in C of version 22 (the
  build of 4ea5ec2), each the answer to `#33`, with an allowance of 64 MiB for the process and for
  the substrate, under `/usr/bin/time -l`: instructions and peak footprint the medians of five
  runs, time the mean of thirty. A process alone: 13.8 M instructions, 1.7 ms, 1.50 MB, the same
  as the build of origin/main (8f3e52b), where Metal has left C; at 4ea5ec2 24.1 M, 2.4 ms, 2.05 MB.
  The door read and nothing joined: 43.7 M, 3.1 ms, 2.25 MB.
  The maker of a substrate: 78.4 M, 5.3 ms and 20.3 MB, against 134.8 M, 14 ms and 5.24 MB. A
  joiner: 63.0 M, 5.5 ms and 6.3 MB, against 133.3 M, 14 ms and 3.14 MB. What the start in C spent
  was the reservation: this host takes about 6.6 M instructions for each TiB of addresses a
  process reserves, whatever kind, and 0.78 ms (a process that reserves and ends: 10.2 M and 1.4 ms
  for 2^34 bytes, 11.6 M and 1.6 ms for 2^38, 16.1 M and 2.2 ms for 2^40, 117.8 M and 14.1 ms for
  2^44), and 16 TiB were reserved to keep byte 2^43 free. A member now maps only the object, 352 GiB
  of addresses whatever the allowance, since a lane's tables span its 2^24 handles. What rose is the
  footprint: the door's 3,200 nodes settle into lane 0, and each falls on a page of the
  by-content index of its own, since that index is made once for the whole allowance and is asked
  by a hash; the maker touches nearly all of its 16 MiB at once, where it used to touch them as
  its program made nodes. With an allowance of 4 MiB the maker's footprint is 5.2 MB.
- 2026-11-27, version 22 with the named substrate against version 21 (the build of 01db529), a
  process alone, in alternating rounds under `/usr/bin/time -l`, one process at a time, medians
  of seven, seven and three rounds: the long recursion 27.427 G instructions against 27.423 G
  (+0.01%) and 3.865 G cycles against 3.848 G (+0.43%); forty thousand outcomes given back 31.544 G
  against 31.485 G (+0.19%) and 5.076 G against 4.971 G (+2.12%; least of the rounds +1.42%); the
  compiled sweep 209.69 G against 209.54 G (+0.07%) and 34.32 G against 34.82 G (−1.44%). Getting
  there took three findings, each by building one change at a time. A commit at the top of every
  answer step cost the long recursion 1.6% of its instructions, so only a member commits where its
  last choice closes. One maker of nodes that tests whether the substrate is named cost 0.8%: it is
  called so often that a few instructions in it show, and carrying the place of a refusal across
  its exit to the member's maker alone cost 0.5%. A process alone now runs a copy of the maker with
  the test folded away, which a member leaves at a miss in a settled index of one empty place.
  Where the compiler puts the walker's loop moves the cycles by two to four percent between builds
  with equal instruction counts.
- The same day, two members making the same content at once, `ground/region-describes-itself.ck`,
  medians of five rounds: each took 6.28 G instructions and 1.01 G cycles; a process alone 6.88 G
  and 1.04 G; one member with nobody beside it 7.26 G and 1.20 G. A member alone pays for the
  commit's forwarding table, the index made once and the charge; two together make each node once
  between them, and 21,675 of their nodes were forwarded in the last round.
- The same day, what this Mac allows a member (two probes written and run in the session, not
  kept in the repository): a sparse object of 16 TiB, and a second process with another base that
  saw the first's bytes at the same offset and won a compare-and-swap there.
- 2026-11-27, version 21 against the bootstrap without the substrate (version 20), in three
  alternating rounds under `/usr/bin/time -l`, one process at a time, medians of cycles: the long
  recursion 3.85 G against 4.21 G (−8.6%; instructions −6.5%), forty thousand outcomes given back
  5.23 G against 5.51 G (−5.1%; −4.7%), and the compiled sweep of 37,822 cases 34.6 G against
  35.0 G (−1.2%; −2.0%). As first laid out the substrate took 4.45 G, 5.73 G and 40.4 G (+5.7%,
  +4.1%, +15.5%). Where those cycles went was found by building one change at a time and by
  sampling both programs every millisecond, and it was three choices of the compiler:
  - `room`, asked at every growth of a table, was a call. It now lies in the walker's loop. This
    gain does not come from the substrate: the same change alone gives the version without it
    −6.7%, −6.1% and −8.2% cycles.
  - The commit lay inside the walker's loop. It is now a call, made only when nodes settle.
  - The page-bit test lay inside the lookup of a binding, and the lookup then no longer lay in
    the walker's loop. The test is now a call, made only for a key past the dense prefix.

  What the substrate itself still costs is seen against version 20 with the same `room`: the long
  recursion +3.5% instructions and −2.0% cycles, the outcomes +4.2% and +1.1%, the sweep +7.3%
  and +7.6%. Of the sweep's instructions, 4.7 points go with the page-bit test, since the lookup
  of a binding is still a call from the walker's most used place (putting it in the loop gives
  back 3.6 points of instructions and no cycles); 1.1 with the second index and the test of
  what is settled, since of 81.7 million nodes made under a choice 52.7 million ask the settled
  index too and 44.3 million are found there; and 1.2 with the commit's test at each of 517
  million evaluation steps. Of its cycles, 2.5 points go with the second index and the commit's
  test and 1.4 with the page bits. Where the lane's areas start moves the sweep's cycles by up to
  3 points either way with the same instructions, so a smaller difference is not told apart from
  placement. The working index keeps its largest size beside the settled one: the peak footprint
  is 5.67 MB against 4.98 MB for the outcomes, 7.55 MB against 7.18 MB for the sweep and 1.93 MB
  against 1.87 MB for the long recursion.
- 2026-11-27, version 18 against version 17, in seven alternating rounds under `/usr/bin/time -l`,
  medians: the long recursion took 0.99 s of CPU against 1.01 s (cycles −1.6%, instructions
  +0.8%), three million steps of a choice 0.78 s against 0.83 s (cycles −5.9%), a million calls of
  a closure 0.23 s against 0.24 s (cycles −3.2%), and a loop of seven arguments 0.23 s against
  0.24 s (cycles −4.4%). The values in hand cost those instructions; each area beginning on its own
  set of the data cache gives back more cycles than they take, where with every area on a page the
  same walker took up to 11% more cycles.
- 2026-11-27, version 17 against version 16, which had fixed capacities, in alternating runs under
  `/usr/bin/time -l`: the region of 2.28 TiB is reserved in 1 to 6 µs, as the one of 2.5 GiB was.
  The long recursion in `ground/long-recursion.ck` (158.6 million walker steps) took 0.99 s of CPU
  against 0.97 s, with 1.2% more instructions, most of them the 64-bit hash's; its largest resident
  set was the same, and its page tables grew from 433 KiB to 673 KiB (`footprint`).
- 2026-11-25: recorded by a second process every 5 ms the long recursion took 0.71 to 0.76 s in
  three runs, and every 1 ms 0.72 to 0.75 s in five. The 1 ms recording held 481 frames.
- 2026-11-25: a recording of 117 frames was replayed. Its last frame holds the answer 2178309 and
  names the `add` node of the recipe as its writer.
- 2026-11-25: a build of the same walker with its registers in C locals and its tables on a private
  heap ran the long recursion in 0.56 s in two of three runs, where the region's took 0.71 s.

## Limits

- **The layout has a cost of its own.** Keeping the walker's registers in memory and stamping a
  writer on each record costs this run about a quarter of its speed (0.71 s against 0.56 s with
  registers in C locals and private tables). Reading costs the writer no instruction, but a reader that copies a page pulls
  its cache lines away from the writer; at 1 ms that was measured as up to about 4%.
- **Machine registers are not memory.** A value held only in a register of compiled code is seen
  once it is stored. The walker keeps its registers in the region for this reason.
- **Executable pages are outside.** macOS refused a shared executable mapping (`EINVAL`, tested).
  A code leaf's bytes are a node in the region and its runnable copy is in a private mapping; the
  region records the leaf, the offset of its copy and the address of that mapping. On macOS
  a process uses one `MAP_JIT` reservation. Linux x86-64 publishes code by changing the touched
  pages from writable to executable. Linux reserves anonymous framebuffer addresses with
  `MAP_NORESERVE` and charges touched pages to the runtime's shared allowance.
- **The C library's own memory is outside**: what the dynamic loader and the thread library keep.
  The process's arguments and its first thread's stack are outside until the move onto the
  region's stack.
- **A frame is a sample.** What a cell held between two frames is not kept, apart from its last
  writer.
- **The stack is recorded as raw bytes**, its newest 256 KiB.
- **The allowance covers runtime-managed pages.** The live ground process runs with a 32 MiB
  allowance. It catches a room request that fits the room table's address range but exceeds the
  shared allowance, accepts the observer's binding, and completes its recursion. Multiple
  processes sample the same host independently. Raw host calls and other processes own their
  own allocations.

- **What is still counted by 32 bits or fewer**: a node's handle, so at most 2^32 − 1 nodes; the
  indexes of frames, links, activations, arguments, choice points, gathered values, born code,
  trails, room trails, held-back calls, notes, values in hand, and the nodes the reader opened and
  the children it gathers, so a composite has at most 2^32 − 1 children and a call as many values; the limit word, 2^18 − 1 of the program's
  own bindings and 4,095 from outside (the area `outside` reserves room for 3,185); the offset of born code, 4 GiB of it; and the floor, pages of
  16 KiB, so the stack lies within the region's first 64 TiB. The native stack is the layout's
  row, capped by the larger of the stack share and the stack minimum. The minimum itself
  is capped at half the allowance. The reservation is charged in full.
- The runtime, live reader and observer were exercised together on macOS arm64.
- **The channel carries a handle.** The id record of a forwarded node, and of a node given back under a
  search after a settled node's id was asked, keeps its 36 bytes. A
  process that dies while it buries a substrate is taken over by the next opener when its process
  id is gone; an id the host has given again meanwhile holds the name until `fb drop`.
- Each member records the page offset and dense prefix of each keyed table and the state
  of pending code and forwarding. Its `adopts`, `joins` and `forwarded` counters follow the member.
  A constant lookup checks the lane, live range and full identity before using a remembered handle.
  A miss goes through the identity tables. The slots keep no nodes alive. Compare `hits` with
  `resolves` and `recent` with `births` to see reuse for constants and code entries respectively.
- **One request at a time.** Askers take turns in the `asks` area, so the run holds one request
  at a time. The asker waits by looking, not by an event. A request is answered between two steps of the walker,
  so code that runs long without returning to it, emitted or the host's, delays the answer; a
  program that has ended answers nothing, and the asker ends once its process has. A request that
  calls the host is refused (`irreversible`), since the run evaluates it under `outcome`, a choice.
- **Asking is not gated.** Any process that can map the region can ask it anything a program can
  do. Only the user that made the region can map it: it is created with mode 0600.
