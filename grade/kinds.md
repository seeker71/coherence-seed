# Kinds: the effect on the languages

Measured by `ground/checks/packages.mk` on the exact tree: the twelve packages rendered by `nums/write-text.ck` and compiled where a compiler stands. The counts there are held, at each run, against the run before on the same machine.

| measure | origin/main before | with kinds |
| --- | --- | --- |
| javac errors, the Java of the twelve (JDK 17) | 65 | 57 |
| `deno check` errors, the TypeScript of the twelve (strict) | 60 | 31 |
| `any` the TypeScript writes for a kind the nodes do not say | 1,022 | 1,000 |
| Go errors of the encoder | 5 | 5 |
| independent TypeScript run against ours (cases the same, differing) | all the same | all the same, 0 differ |
| kind rows stored (`nums/kinds.ck`) | 0 | 46 |
| conflicts between a declared kind and what the nodes show | not listed (10 found, one defect: `bmf.each`) | 0 |
| declared kinds the nodes do not prove | not counted | about 1,500 (every declared parameter is owed by its callers) |

What moved the numbers: the declarations the solver's conflicts named (a parameter declared `node` that is given an entry, a list or a number: `write.literal`, `write.type`, `write.type-argument`, `write.children`, `bml.capture-names`, and a local of `bmf.action`), and the 46 rows. The first version of the rows, built on declared parameter kinds, was falsified by a reviewer's run and added six Java errors; the rows now stand on what the nodes prove.

Go `any` is not counted by a check on this tree. No fresh agent re-graded: the numbers moved by about seven percent, not enough to ask.

## The meta blueprint and the closed world

Measured the same way on the exact tree, with the scope at the 80 component packages outside `ground/` and
`nums/blueprints.ck`. The budgets were lowered where a number fell.

| measure | origin/main before | with the blueprints and the closed world |
| --- | --- | --- |
| javac errors, the Java of the twelve (JDK 17) | 54 | 54 |
| `deno check` errors, the TypeScript of the twelve (strict) | 28 | 28 |
| `any` the TypeScript writes for a kind the nodes do not say | 1,000 | 979 |
| Go errors of the fourteen | 0 | 0 |
| rustc errors of the compiler, and clones in the five | 41, 630 | 41, 630 |
| independent TypeScript, Go and Rust runs against ours (cases the same, differing) | held by main's check, not run again here | 12,012 cases in each, all the same, 0 differ |
| kind rows stored (`nums/kinds.ck`) | 46, over twelve packages | 212, over 81 files |
| composites held against a declared blueprint | none | 28,035 of 29,103, none differing |
| fields with a stated kind or a stated reason | not counted | 8,353: 2,241 proved, 1,115 checked, 4 open by design, 2,740 unproved, 2,252 owed, 1 unread |
| conflicts stored | 0 found, none looked for in the makes | 34: 26 makes of another count than the blueprint, 8 of kinds |

What moved the `any`: a parameter declared `b.any` takes the kind every call in the tree gives it (`assumed: boolean`,
`key: Entry`, `action: Entry` in the writer). What did not move: the Java and the TypeScript errors, which are of
kinds the runtime gives every part (`Node`) and of generators the nodes call any. A first version of the join took two
objects of one package for a `node` and added 27 TypeScript errors (`Type 'Arithmetic' is missing the following
properties from type 'Node'`); the join now answers `b.any` there. No fresh agent re-graded.

## Checked where a function is entered

Measured the same way on the exact tree (`make held-back-packages` with JDK 17, deno, go and rustc). The budgets were
lowered where a number fell.

| measure | origin/main before | with the entry check and the mended declarations |
| --- | --- | --- |
| javac errors, the Java of the twelve (JDK 17) | 54 | 53 |
| `deno check` errors, the TypeScript of the twelve (strict) | 28 | 27 |
| `any` the TypeScript writes for a kind the nodes do not say | 979 | 978 |
| Go errors of the fourteen | 0 | 0 |
| rustc errors of the compiler, and clones in the five | 41, 630 | 41, 630 |
| independent TypeScript, Go and Rust runs against ours | 12,013 cases in each, 0 differ | 12,013 cases in each, 0 differ |
| kind rows stored (`nums/kinds.ck`) | 212 | 229 |
| fields: proved, checked, open, unproved, owed, unread | 2,241, 1,115, 4, 2,740, 2,252, 1 of 8,353 | 4,353, 1,224, 9, 2,512, 304, 1 of 8,403 (origin/main gained 49 fields meanwhile) |
| conflicts stored | 34: 23 makes of another count, 11 of kinds | 24: 23 makes of another count, 1 of kinds |
| parameters tested where a function is entered | none | every one whose kind has a test |

The languages moved by one each, and by the declarations, not by the proofs: `write.typed` is declared to take the
`write.raw` it is given, which was the Java's `Raw cannot be converted to Node` and the TypeScript's like error. On the
way a union written as the widest type added ten Java errors and ten TypeScript ones, until a value read out of a union
was read as `any` and cast at its use; and a row `(list (list int))` was written `readonly readonly number[][]`, so the
TypeScript writes a list as `ReadonlyArray<T>`. No fresh agent re-graded.
