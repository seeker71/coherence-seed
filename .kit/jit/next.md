# The compiler track: what round 12 left, and what the next step needs

Round 11 moved `eval`'s dispatch into the seed on `claude/jit`; it ran 2.4 times slower than main.
Round 12 worked on the emitter's floor mode. The emitter changes land on main; eval does not
yet, since it is still slower than main with the same emitter.

## What round 12 changed in the emitter

Floor mode only (`(held emit.under)`):
- `emit.sure?`: a value that cannot be nothing (int, seeded leaf, quote of one, readable
  argument, head place, `emit.named`, wrapping arithmetic and comparisons of these). A comparison
  of sure values (`emit.sure-cmp?`, `emit.flags`) is `cmp` (immediate under 4,096) and `cset`.
  Add, sub, mul, shl, shr, div and mod are not sure: an overflow is nothing to the walker, so a
  test of it takes the else branch, and only the status dance keeps that.
- `emit.jumps`: an `if`'s test is a chain of branches; `(c = no)` of a sure comparison is the
  inverted branch.
- `emit.guard` is one `cbnz x26`: any status in floor mode ends the process, the guard only
  keeps a dead row from recursing.
- `emit.named`: `(handle X)` of a seeded leaf is its number.
- `emit.light?`: rows after the first are called only by the leaf; they keep the caller's x27
  and x28, save x19 to x26 and the arguments they read, skip the count and kind checks (the
  caller marks fewer arguments than the callee reads as nothing), and give x26 as the status.
  Row 0 never tail-calls a light row.
- `emit.cached?`, `emit.after`, `emit.reuses?`: env's sixth part, `hoisted`, is the own area
  (above children-area) whose base, bound, unit and count are in x10, x11, x12 and x15. `seq` and
  `let` thread it; every other node resets it (`emit.node` calls `emit.node-at`); the slow path
  reads the base again after C.
- `emit.in-place?`: an inlined callee's constant, seeded leaf, folded handle or caller's
  argument is put in place of its slot, unless the body rebinds that place.

Every mode: `emit.need` bounds the registers a part uses above r, so it is spilled only when it
does not fit; a constant area and width go into registers only on the slow path; add and sub of a
constant under 4,096 are immediates.

A review found and we fixed: a node equality as a value inverted (the cset after `ccmpz`), x15
multiplied in place by a load of areas 0 and 1 (now not cached), overflow kept as a punt inside a
sure comparison (now not sure).

## Words

Stored ground programs number their own definitions from 1000 to 1200 (and 50000 up). The low
range of the catalogue is full to 999 on jit (954 to 988 are eval's, on jit only); new words take
1300 up. `addwords.sh` picks the highest plus one, which is now right again; a param or let name
must not be a word (`base`, `at`, `hoist` were refused with `name`).

## Measured (`/usr/bin/time -l`, N against 2N, 64 MiB)

| | C walker `733d27a` | main before | main after | jit before | jit after |
|---|---:|---:|---:|---:|---:|
| counting loop, a round | 4,420 | 10,020 | 7,829 | 24,708 | 14,205 |
| fib, a call | 4,650 | 11,836 | 9,118 | 27,902 | 16,015 |

Sampled (`sample` of a 30M-round loop, PCs mapped to rows by `scratchpad/prof.py`), jit after:
`walk.eval` 17%, `walk.push` 13%, C `walk` 12%, `walk.kind` 11%, `walk.args` 10%, `walk.pop`
9%, C `base` 4%.

## Why eval still does not land

Compiled eval at 14,205 a round against main's 7,829 with the same emitter. What is left per
step: lets in frame slots (a store and a load each), overflow tracking on every add, sub and mul
(two to four words), bound checks on every own-area access (seven words with the base hoisted),
about 25 words for a light row call, and the C walker's own share for the choice.

## Next

1. Widths: a value from a load of 4 bytes or less, a constant, or arithmetic of those within 63
   bits cannot overflow; carry a width for lets in env and emit wadd/wsub/wmul for them (and make
   their comparisons sure).
2. Lets in registers: keep a let's value in x(r) with the body at r+1 while it fits, the slot
   still written for spills; reads become `mov` or the register itself as an operand.
3. Then the leaf takes choice, eq and lt in the args frame, and call; making a node in code; the
   restore with `reclaim`.
4. Round 11's: why `byid` misses catalogue ids in a start file's run; a cell of frame with no
   code for this processor ends the process; fault statuses and OUT/OMOST/PM as layout rows.
5. On jit, `ground/step-in-code.ck` faults `arity` (it did on `eecf5da` too, before round 12).
6. Planted on main's tree, each turned `make header` red (the seed walks on itself): `lt` as
   `le` in `emit.holds`, the base reused with no run before it (the processor faults), sub as
   add for a small constant. A light row that does not save x23 and x24 passed `make check`:
   the walker's rows may never reach x23, so `emit.begin-light` can save fewer pairs, but only
   once a row's highest register is known; nothing tests it today.
7. Low weight, from the review: a punt raised inside a construct and followed by a skipped call
   is no longer also marked nothing (floor guard, light end); no case found that differs.

## Round 13: what landed and what the leaf's cost is made of

Landed on main (`5d30285`), emitter only: a base hoisted through a call to an inlined row whose
arguments are all put in place (`emit.bare-call?`, `emit.inlined-after`); one `tst` for the sign
and alignment of an area access in every mode (`a64.tst`); a small-constant offset added or
taken without overflow tracking in floor mode (`emit.offset?`, the wrap is caught by the sign or
bound check). `ground/rooms.ck` covers the offset shapes (plain, +4, -4, +4096, -4096) and wrap
probes in native and floor code, floor code with calls whose arguments load other areas, and a
light row beneath a caller that holds x19 to x23: planted, each of these made it differ or crash
(`tst` size off by one, sub as add, a constant of 4,096 taken as small, a bare call taken for a
stale state, a bare call that ignores its arguments, no save or no load of x23 and x24 in a light
row). Not caught, and benign by construction: dropping `emit.inlines?` from `emit.bare-call?`
(a callee that is not inlined has a body with a call or a load, and then `emit.after` is -1).

| (`/usr/bin/time -l`, N against 2N, 64 MiB) | C walker `733d27a` | main before | main now | jit before | jit now |
|---|---:|---:|---:|---:|---:|
| counting loop, a round | 4,420 | 7,829 | 7,121 | 14,109 | 13,050 |
| fib, a call | 4,650 | 9,118 | 8,275 | 16,013 | 14,782 |

eval does not land: jit is 1.8 times main's seed return. ck.c is 2,098 on main, 2,077 on jit.

Where the time is (a 2 s `sample` of a long counting loop on jit, 1,131 samples, PCs mapped to
rows by position in the leaf): the C `walk` 10%, `base` 4%, `mk` 3%, `last`, `enter`, `callee`,
`regrow` about 8%; the leaf's rows share the rest and are flat: the largest row (eval) 16%, the
kind ladder 12%, then 10%, 9% and 7% for the pop, the frames' places and the rest. No word is
above 3%. Counted by `serve` hooks, the leaf calls C's `serve` about 40 times in a run of 20,000
rounds, so node reads are in code; C's share is the declined evals (call, arithmetic, eq, lt,
choice) that C runs and the F_ARGS frames C finishes, with `mk` making an integer node for each
arithmetic result.

What a row costs, read from the code (`one.sh`-style listings of single rows): a frame access
`(load area (p + c) 4)` with the base hoisted is now `ldr p; add; cbnz x26; tst; b.ne; add; cmp;
b.hi; ldr; b` plus its slow path, 10 words where it was 14; the base read is 8 words when it is
not hoisted; a let is a `str` and an `ldr` of a slot (2 words) before its first use; a
multiplication by a constant keeps its overflow test (`smulh; mul; cmp; cset; orr`); a row's
prologue and epilogue are about 18 words and a call about 25; a constant compared with a
constant is not folded (`mov; cmp; b`).

## Next, in the order of what they save

1. One check per run of accesses off one base: a let or argument `p` whose body reads or writes
   one area at `(p + c)` for several `c`. Check `p` once (sign, alignment of the widest width,
   `p + span` under the bound) when the first access is reached, then each access is
   `ldr w, [x10, x20]` after one `add` (or one word with a cursor `x10 + p`), guarded by the
   status. The state is the hoisted base's: it lives while the nodes between are clean and is
   reset by anything else (`emit.node` already resets for every node that is not a keeper), so a
   third part beside `hoisted` (the place of `p`, the span, the width) threaded by `emit.after`
   is the shape; the span comes from scanning the body for accesses to that place, as
   `emit.spots` scans for arguments. An access that is not in the checked span keeps its own
   check. Estimated on main: pop, push, args and the restore hold about 45 accesses a round,
   10 words each now, 3 after.
2. Widths: a let's value from a load of 4 bytes or less, a constant, or arithmetic of those
   within 63 bits cannot overflow: `wadd`/`wmul` for it and a plain compare; with an alignment
   fact (a multiple of 4) the access check is the bound alone.
3. Lets in registers (the let's value stays in x(r), the slot written only for a spill), and
   the constant-against-constant compare folded.
4. `reach` per row (a light row saves the pairs up to its highest register): about 2 to 4 words a
   call, under 2% a round.
5. The leaf takes choice, eq, lt, call and the making of an integer node, so C's 25% goes; this is
   the step that needs the leaf's own arithmetic to be cheap, and the reason 1 to 3 come first.
6. Loose ends of rounds 11 and 12 are as listed above.

What bounds the cost: the leaf is compiled Form with every access checked and every result
tracked, which is about twice C's instruction count for the same step (main's seed return 7,100
against C's 4,420 with the same C eval); jit adds eval's own rows (about 6,000 a round) and C's
declined steps (about 3,000). The shape that reaches C's cost is the leaf's checks proven once
(1 and 2) and a threaded dispatch for the kinds: after a pop the leaf jumps to the next eval's
kind row with the node's blueprint and count already in registers, instead of returning to
`walk.go` and loading the same head fields again.

## Round 18: the split, in instructions, of main's return and of jit's compiled eval

How it is known: `prof/prof-patch.py` makes a walker that reads `proc_pid_rusage` (instructions retired, exact, with the
cost of one reading taken off) around every step of `walk` and around each call of the leaf of the cell of frame, and
dumps the leaf's code, the head and the areas before eight consecutive calls; `prof/emu.py` runs a dump on the AArch64
forms the emitter writes (about 35 mnemonics, a check that none leaves the leaf: a call into C would stop it) and counts each
word executed; `prof/cats.py` sorts the words. The leaf's total from the counter and from the emulator agree within the
host call's own 38 instructions a call. One counting-loop round (`bench.sh`), 64 MiB.

| a round of the counting loop | main (compiled return) | claude/jit (compiled eval and return) |
|---|---:|---:|
| the round | 7,133 | 13,050 |
| the leaf's code | 3,437 in 7 calls (258 to 732 each) | 10,839 in 5 calls (364, 412, 488, 4,651, 4,924) |
| the host call of the leaf (trampoline) | about 270 | about 190 |
| C's eval steps | 1,825 in 12 steps (about 155 each) | 0 |
| C around the returns and declined steps | about 1,600 | about 2,000 |

The leaf's code by what the instruction is (shares of the words executed):

| | main return | jit eval and return |
|---|---:|---:|
| compare and branch (kind ladders, tests of an answer, the status dance) | 19.6% | 26.9% |
| moves, constants, plain arithmetic | 13.6% | 14.8% |
| frame slots of lets and arguments (str and ldr of x29) | 11.3% | 13.2% |
| head fields (the machine's own state, loads and stores) | 11.1% | 10.0% |
| sign, alignment and bound checks of an area access | 10.6% | 5.9% |
| row prologue and epilogue (nine pairs saved, the floor test) | 7.2% | 8.6% |
| an area's base and bound read (eight words, again after each change of area) | 6.8% | 3.6% |
| overflow and status tracking (smulh, cset vs, orr into x26) | 5.7% | 4.7% |
| a jump over the slow path after each fast access | 4.8% | 4.9% |
| cbnz x26 guards | 4.4% | 4.0% |
| the area data itself | 3.5% | 2.0% |

Read from a trace of a pop of a frame whose answer feeds the next argument (351 words): the row prologue and the epilogue
30; the five fields of the frame 5 x 16 with their checks; an area's base 8 words, read again at each of five changes of area; a
let kept (`str`) and read back at once (`ldr`) in the next word; `l * 16` as `smulh; mul; cmp; cset; orr` where the value comes from
the head; each store's value moved to a register nothing reads (`mov x19, x22`) and a `b` over its slow path; the answer of a
row call (`walk.args`) tested as `orr; cmp; ccmp; and; orr; orr; cset; cbz`. C does the same pop in about a hundred.

Ablations, planted and measured (not kept; the loop 7,133 and fib 8,275 before): no sign, alignment and bound test on a
frames-area access: 6,674 and 7,711; none on any area: 6,474 and 7,504 (9.2% of the round, 9.3% of a fib call). So the
checks are a tenth of the leaf. Only the sum of the categories reaches C's cost.

What the sum is: spans (one check per run of accesses, 366 words and a share of the 233 of the base) about 14% of the leaf;
lets in registers about 7%; slow paths out of line 4.8%; widths 3%; together about 29%, which takes main's round to about 6,100
and jit's to about 9,900, against 4,420 and the 7,121 that jit has to beat. Leaf code is 3.5 to 4.7 times C's for the same
step because the emitter writes one template per node: every access checked on its own, every value in a slot, every result
carrying a status, every small part a row call with nine pairs saved. What reaches C's cost is another shape of the compiler: an
intermediate form between the nodes and the words with values in registers, a check proven once for the run it covers (a span
from the record an index was made of, `k * record`), an inlined row that shares its caller's registers, and a jump table for the
kinds. That is the step; peepholes in the template give 5 to 10% each, as rounds 12 and 13 found.

## Found in round 18 and landed on main

`form/seed.ck` took `walk.ck` and `digest.ck` inside `outcome`. An outcome is seen from behind a choice and then failed into,
which gives every `hold` back, so the seed written was the seed the process had loaded: an emitter change never reached it, and
`check-header` compared a seed with itself. Planted: an emitter with no sign, alignment or bound test built the same seed.
`seed.ck` now steps both files, and `check-header` builds the seed in a copy of the tree with a changed emitter and needs it to
differ. The seed of the commit before differed from the rebuilt one in eight bytes (constants of the code).

## Next, with the numbers above

1. The shape: values in registers and a check per run in an intermediate form (spans first: each pop and push is a run off one
   `k * record`); a table of kinds in the leaf. Measure by the emulator's words, since one round of the loop is 3,437 words.
2. Round 17's items as they were: `ground/step-in-code.ck` faults `arity` on jit; a cell of frame with no code for this processor;
   OUT, OMOST and PM as layout rows; re-entering the walker from Form.

## Round 19: slow paths out of line (landed on main), and why the form between nodes and words is still the step

How it is known: `bench.sh` style runs (`/usr/bin/time -l`, 100,000 against 200,000 rounds of the counting loop, 64 MiB), the
round-18 counter patch (`prof-patch.py`, 30,000 rounds, `leafin` / rounds) and the word-by-word emulator and category tool on eight
dumped returns, each on the seed of `a1a6f45` and on the seed built from the change.

| | main before | main after |
|---|---:|---:|
| counting-loop round, instructions | 7,226 | 7,072 |
| leaf code per round (counter, trampoline included) | 3,586 | 3,451 |
| words executed in eight returns (emulator), mean | 473.5 | 454.0 |
| jumps over slow paths, of the eight returns' words | 182 (4.8%) | 26 (0.7%) |

The other categories keep their words (compare and branch 745, moves 514, frame slots 430, head fields 422, bound checks 399,
prologue and epilogue 280, area base 258, overflow tracking 214, guards 166, area data 133); only the jumps went.

What landed: `emit.lowered` (form/compile.aarch64.ck) runs over the words of each row before they are packed. The three
sites that skip a slow path with `(a64.go (serve + 1))` start it with `hint #127` (0xd5032fff, a no-op); the pass moves each
marked block after the row's last word, drops the jump over it, ends it with a jump back, and re-targets every b, bl, b.cond,
cbz, cbnz, tbz, tbnz and adr by the old-to-new position of its target (a bisection over the block starts). It keeps the row as
written when a word is not understood (literal load, adrp, adr with a low bit), blocks overlap, a target leaves the row or a
displacement no longer fits. The 32 bytes `emit.const` leaves after `adr x0,+8; b +9` are data and are not read as code.
`ground/rooms.ck` follows every choice of branch (256 patterns) through nine synthetic programs before and after and expects
the same words in the same order; the programs have a tbz and an adr that go backward from a cold block, a branch to the
dropped jump, constant data that looks like branches and like the marker, a block at the end, a block whose move leaves
a tbz out of range, and nested blocks. Planted: 21 changes to the pass each made it differ (a back jump one word off,
the interior position, the shift of a main word, the tbz and adr windows, overlap unchecked, a literal, adrp or low-bit adr
let through, a range never checked, a block reaching the row's end, the dropped jump's position, data read as code, the
segment bounds); the first version of the test let six of them pass (tbz mask, adr window, end block, dropped jump,
adrp, low-bit adr) and nine programs came of it.

Cost of compiling: `./ck text form/seed.ck` 0.89 s to 1.11 s; `ground/compiles-its-own.ck` (the emitter compiles its own
file) 40 s to 74 s; the check-bare count stays 453 (rows of the pass are read by `op.spread`, not by number).

Why the pass stops at 4%: it works on the words. What the profile still holds is not movable at that level:
- a base and bound read (8 words) before every access of an area: `ldr x10; add; ldr x11; ldr x15; cmp; csel; ldr w12; mul`
  repeats because the next area overwrites x10 to x15; sharing needs the accesses' areas and registers chosen together
  (an allocator over values), not a search over words;
- frame slots: `str x19,[x29,#104]` then, a few words later, `ldr x19,[x29,#104]` after x19 was reused; whether the slot is
  dead is known to the emitter's `let`, not to the word stream; dropping the store needs the form's liveness;
- the guards (`cbnz x26`, 166 words, 4.6%) after each access exist because the slow path may set x26. With the slow path
  out of line the check can sit in it (`cbnz x26` before its jump back) and the hot guard goes where x26 is known zero on the
  fast path (a dataflow over the row: `mov x26,#0` and `cbnz x26` fall-through are zero, `orr` and `blr` unknown). It is the
  next pass that fits the word level, worth at most the 4.6%; it needs a CFG over the decoded words, which
  `emit.lowered`'s decode (kinds, displacements, positions) gives.

So the order the profile supports, and what each needs:
1. The form (values, a register each, blocks, slow paths out of line as the pass now makes them): the lowering above becomes its
   last step; values in registers and spans are passes over it. A block of the form is a list of (op, destination, sources,
   width, may-decline) rows, so `emit.node-at`'s one template per node is replaced by one lowering per op.
2. The kinds' table in the walker's leaf: needs a computed jump in the emitter (a table of `b` words indexed by a register),
   which the emitter does not write yet (`emit.table` is the only table, entered by `blr` with a known index).
3. The C calls of the walker's leaf (`enter`, `callee`, `last`, `mk`): need the form first (each is a few dozen words with
   frame slots).

Open items of round 18 are as they were: `ground/step-in-code.ck` on `claude/jit`, a cell of frame with no code for this processor,
OUT/OMOST/PM as layout rows.

Process: while this ran, a run of mutations killed one `ground/check-one.ck` of another session (`pkill -f`); named runs only
from now on.

## Round 20: the form between nodes and words, first stage (straight-line floor rows)

How it is known: `form-run`-less runs of `/usr/bin/time -l` (N against 2N, 64 MiB) for the loop and fib, the round-18
counter patch and word emulator (`prof-patch.py`, `runemu.py`, `cats.py`) on eight dumped returns, the seed built from the
change, `make check`, `./kg check`, a full `make check-full` (it failed only `check-bare`, 469 against 453, which is why
the form's parts are read by accessor functions and not by typed lets), and a fresh reviewer's attacks (below).

What is built (`form/compile.aarch64.ck`, the `form.*` rows; `emit.made` asks `form.fn-for` for each row):
- **Ops, one value each:** `const arg headld headst bini bin ld st span lda sta ret` (kind d a b c e f; a value is its op's d).
  `form.low` lowers a row of lets, seqs, int arithmetic, head places and area loads and stores to them; anything else
  (a call, an if, a node read, a node-kind value, a self call) declines the row, which the old emitter then writes.
- **`lives`:** `form.last` gives the position of each value's last use; `form.alloc` is a linear scan over x19 to x25 that
  reads it (a destination may take a dying first operand's register, never the second's); more than seven live values
  declines the row.
- **Passes:** `form.dedupe` (equal const and arg ops are one value); `form.spans`: the accesses of one area off one
  index value are one `span` op (sign, alignment of the widest access, `p + hi` against the bound, the base read once, one
  address), each access is then `ldr`/`str` with an immediate; a group with an offset that is not a multiple of its width,
  a negative start, a span past 4,095 bytes or a head store into an area record between its first and last access
  declines the row.
- **Emission:** the old prologue and epilogue, `emit.does` rows for arithmetic, and one cold stub after the epilogue
  (`x26 |= 2`, branch to the epilogue) that every failed check jumps to: a failed check ends the row with the status
  the C `serve` would have given, which in floor mode ends the process.
- **Switch:** `(note form.old yes)` writes rows the old way; `ground/rooms.ck` (`forms`) runs 15 shapes over boundary
  indices (the top of areas 12 and 15, odd, negative, huge), 13 arithmetic operators in three shapes over boundary
  values, each three ways: the walker, the form's code and the old emitter's code, and pins which shapes the form takes.
  Planted and run, each made it differ: span one byte short, no alignment test, an exact fit refused, a constant span's
  start lost, the load width taken as 4, the second operand taken as destination, sub as add, the first operand not moved,
  all arguments one value, a misaligned constant offset accepted, a span's last offset left out, the result not moved to
  x19, the span start not aligned to the widest access, sign and alignment tested on the index and not on the start. The
  first version of the test let two of these pass (the span one byte short, which needs a one-byte access beside an odd
  index; a span start that is not a multiple of the widest width, which needs mixed widths) and the reviewer found both
  wrong-value cases before they landed.

Measured (`/usr/bin/time -l`; the leaf's words by counter and emulator on eight returns):

| | main before | with the form |
|---|---:|---:|
| counting-loop round, instructions | 7,073 | 6,761 |
| leaf code per round (counter) | 3,451 | 3,148 |
| words in eight returns (emulator, mean) | 454 | 415 |
| fib, a call | 8,099 | 7,734 |
| `ground/compiles-its-own.ck` | 71.5 s | 76.9 s |
| seed build (`./ck text form/seed.ck`) | 1.11 s | 1.29 s |

Only `walk.push` of the leaf's rows is in the form (its 175 words became 28 a return). The rest of a return is
`walk.ret` (193 words) and `walk.args` (175), both old-emitter rows, so the profile's other categories did not move
(compare and branch 745 to 682, area base 258, bounds 399 to 294, guards 166 to 133, frame slots 430 to 379).

What the next step needs, in order (each is a missing op or fact, not a pass):
1. **Status as values.** A value that can be nothing (an overflow, a node read, an access that may fail) must carry its
   flag as a value so that a test of it takes the else branch the way the walker does; the old emitter keeps that with
   `x26` and `emit.back-to`. The form declines every row whose test is not of values that cannot be nothing, because a
   cold exit that ends the row would end the process where the walker takes the else. With flags as values, `if` is a
   branch on `flag and compare`, the guards (`cbnz x26`) go to the places a flag is read, and widths drop flags of values
   known small (a field of 4 bytes or less, a constant, a multiple of a record).
2. **`if` and join values** (blocks, a join value written in both arms, slow paths as blocks), then **calls** of the rows
   the form made (the light-row convention, which the form's rows already keep) and **self tail calls as loops** (new
   arguments to the argument slots, a jump to the head): `walk.args`, `walk.seq` and `walk.ret` need these.
3. **Node reads** (`at`, `count`, `child`, `handle`) as ops with their C slow path, which `walk.args` and `walk.ret` read.
4. Then the passes the profile supports: the area base shared between spans of one area (x10 to x15 per area), spans
   across two areas, known-multiple facts (`n * 48` is a multiple of 16: the alignment test is the sign test alone),
   lighter prologues (save only the registers the allocation used).
5. Then the table of kinds and the leaf's remaining C calls, then compiled `eval`.

What bounds it today, measured: the form covers one of the three rows that hold the leaf's words, so the round moved
4.4%; the round's 7,073 instructions are 3,451 leaf, 1,825 C eval steps, about 1,800 C around the returns; the target (the
C walker's 4,420) needs the leaf near 1,400 and C's eval steps gone, so the leaf's three big rows must be in the form
before compiled `eval` can be faster than the C steps it replaces.

Loose ends: a reviewer could not exercise stores (`st`, `headst`) without writing into live areas; the stores are run by
every `make check` through `walk.push`. `lens/words.ck` has a block of names 1700 up for `form.*`; the lens refuses a
negative hex literal and a nine-byte one (`too-large`), and a field read of a typed let (`pr.k`) counts as a read by a
bare number: sixteen of them took the budget from 453 to 469.

## Round 21: `if` in the form (stage one of extending it to walk.ret and walk.args)

How it is known: `ground/rooms.ck` (`forms`: 41 shapes, each walked, as the form's code and as the old emitter's, over boundary
values; effects of stores in arms), planted faults run one by one, a fresh reviewer's attacks (about 7,000 generated shapes),
`make check`, `./kg check`, the seed rebuilt (`make header` leaves the tree as it was: the seed does not change, because no
row of the leaf has only comparisons of sure values yet), timings by `/usr/bin/time`.

Built (`form/compile.aarch64.ck`): `if` of `lt` or `eq` over const, arg, head load and area load operands (`form.lowif`,
`form.lowarms`, `form.testable?`), as the ops jdef (the join value, allocated at its start), tbeg, test, set, jmp and label;
each arm and the test's operands are regions (op field `t`, `form.retag`: n*4+1 then, n*4+2 else, n*4+3 test) that share
no span group and no deduped const or arg with each other; a failed access check in the test's region branches to the
else label (`form.handler`, `lhole`), anywhere else to the stub; `form.build` finds label positions from the words of each
op. The dirty guard is `fd`, the first op that can overflow, not a scan from each op. `form.lo` of a group with a negative
smallest offset is now negative and the group declines (a mixed-width group of `(p - 4)` width 2 and `p` width 8 was read
unchecked, with the old emitter's code too; found by the reviewer).

Planted and caught: the tag left out of the span key and of the dedupe; the retag overwriting nested tags; both arms one
region; the test's region not tagged; the handler mapping; the jump to the else label; set left out of `form.with0`; the
immediate test against `(0 < b)` for `(-1 < b)` (a let-bound const of id 0); `stale?` always no (a head store into the
area table in an arm between two accesses of one index); the old `form.lo`. The first version of the test let the span
key, the dedupe tag, `stale?`, the vid-0 operand, the dropped `set` clause and the negative-offset group pass; each has a
shape now.

Measured: the counting loop's round and fib per call do not move (30,525 and 7,734 on `4667e65`, 30,535 and 7,732 here)
because `walk.ret`, `walk.args` and `walk.seq` still decline at their first call or node read; seed build 1.27 s to 1.67 s
(a ladder of 64 comparisons, `digest.k`, went through the form at 21 s before the 160-op limit and the linear tagging),
`ground/compiles-its-own.ck` 76.8 s and 75.4 s.

What the next stage needs, in order of what it unlocks (each is an op or a fact):
1. Calls of rows the form can lower, as inlined lets (leaf rows first: `walk.f`, `walk.mark`, `walk.most`, `walk.give`,
   `walk.drop`; a call chain recorded in the env so a recursion declines): a call is the first thing `walk.ret`, `walk.args`,
   `walk.seq` and `walk.restore` decline at.
2. Node reads (`at`, `count`, `child`, `handle`): ops with the old emitter's fast path (`emit.read-path`) and its slow
   path a call to C's `serve`; x19 to x25 are callee-saved, so the slow path saves nothing.
3. Status as values for a test of arithmetic that may overflow (`(i + 1) < ...`): the flag read at the branch.
4. A test of a value that is a node (`(c = no)`, `yes`/`no` results, the `walk.kept?` shape).
5. Self tail call as a jump; more than seven live values (`walk.ret` holds p, there, t, ml, ma, n and more).
6. The passes are still quadratic in the ops (`form.canon`, `form.last`, `form.alloc`'s scans, `form.upto` per label):
   a prefix sum and a table of last uses would make them linear, and lift the 160-op limit.
Divergences found that are not the form's: a non-last element of a `seq` that answers nothing is ignored by the walker and
declines in both emitters; an unused `let` of arithmetic that overflows is not evaluated by the walker and declines in
both; floor code stores to the head where the walker refuses (`(store 41 108 4 1)`); a store in a test is a fault `kind` in
the old emitter and a decline in the form.


## Round 22: node reads, node tests, inlined calls and more registers in the form

How it is known: `ground/rooms.ck` (`taken` read from the notes the form leaves, 69 shapes; `reads` swept over 140 nodes and
eight indices, each run again with the slow path forced), planted faults run one by one with `.kit/jit/v/mut.py` (about twenty
each caught but `blueprint` without the zero check, which no node of the first 140 makes observable), a fresh
reviewer's attacks (it found reads running after a failed step: now guarded by x26 like the stores and spans), probes of
the walk rows (`walk.seq`, `walk.args`, `walk.push` lower whole; `walk.ret` and `walk.restore` decline in part), the seed
built and `make check`, the bench of 20,000 and 40,000 rounds under 64 MiB of stack, `time` of `./ck text form/seed.ck`.

Built (`form/compile.aarch64.ck`): `form.k-rd` (`form.rdwords` the fast path with the old emitter's checks, `form.tail` the slow
path placed after the stub, reached by branches to labels 1,000,000 + id and returning by one to 2,000,000 + id; `form.fixed`
now encodes a backward jump); `form.lowk` is `form.low` with the kind wanted (`emit.kind` of the node must equal it), so
node values are lets, arms, test operands (`eq` by `cmp` and `ccmp` of zero) and results; `form.lowcall` inlines a leaf row
(`form.inlines?`: not self, depth 3, not many, reads no more than it is given); registers x2 to x5, x8, x9 after x19 to
x25, with the plan keeping which of them are live across each op (`form.p2`), and a slow path saves and restores those.

What bounds it: a row that has more than thirteen live values still declines, after the passes have run (the seed builds in
about 1.4 times what main takes; the rows that now go further and fail are the cost), and `walk.ret` inlines `walk.seq`,
`walk.args` and `walk.restore` into more than 160 ops, so its call must be a real call (the old emitter's `emit.call` words
with the form's allocator saving live values) and not a let. A row of more than 160 ops falls to the old emitter, which
faults on thirty nested sums where the walker answers (not new: the same on 5fc3f5c).

Not understood: the `at` fast path checks `0 < h < nodes-n` as the old emitter's floor path does; `known` also asks `h >= lb` and
consults other lanes' ranges, so under a substrate a handle of a lower lane that this run has not seen may read as a node.

## Round 23: the passes are linear, the accessors cost a read, and the limit is gone

How it is known: seed built by `./ck text form/seed.ck` (instructions by `/usr/bin/time -l`: 77.6 G before, 30.7 G now; form
off 31.4 G), `ground/compiles-its-own.ck` (2.10 T, 79 s before; 1.11 T, 44 s now), `ground/rooms.ck` (six new shapes: seventy
lets, an `else if` ladder of forty-five, twelve inlined calls, two shadowings, fifty stores; the old emitter's code is compared
too), a fresh reviewer's attacks (about 1,000 generated shapes over the walker, the form's code and the old emitter's, ladders
of 40 to 500 arms, chains of 4 to 400 lets), `make check`, `make check-header`, `./kg check`.

What the time was: not the passes' shape first. A read of a part through `op.spread` (`form.kind`, `emit.left`, 44 accessors) builds
and steps a call node, about 47,000 instructions; `child` of the part is about 900. Every accessor is now `child` of one of
`form.part0` to `form.part7` (the reads by a bare number are 451, and the budget is lowered to that). Then the passes: `form.alloc`
asked for a value's last use by scanning all ops (a table in cells, the plan generated), `canon` and `spans` scanned the ops for
an equal constant or an access of the same key (cells keyed by the ops), lowering joined lists at every node (ropes with a count),
the environment was a list copied at each let (a cell per scope and place, restored after the body), regions were re-tagged
by each `if` (the tag is passed down), `emit.kind` was asked at every node of a let chain (the kind is synthesized from the lowered
parts), the labels were found by `form.find` in a list. The cap of 160 ops is gone: nothing is quadratic in the row.

Found and fixed on the way: under a substrate the node read of a handle in the form checked only `0 < h < nodes`, so a member of a
later lane read a settled node of lane 0 it had not seen; the old emitter wrote the marker `-1` as a word where it meant "decline",
so a row of thirty-two nested lets became code that crashed (the answer of `emit.made` is now no when any row holds a negative
part); an `else if` ladder held one join value per level and fell at the thirteenth live value (every arm sets the outermost).

Not done, in the order of what it unlocks: a call that is not inlined (`walk.ret`'s real call with the allocator saving live values),
a test of arithmetic with two variables that can overflow, the self tail call, spills past thirteen live values, `walk.ret` and
`walk.restore` whole, compiled `eval`. A let place of 256 or more is read as one byte by `emit.k`: the form declines at 255 and
the old emitter now declines too, but nothing checks the wrap itself.
