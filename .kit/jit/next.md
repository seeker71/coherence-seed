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
