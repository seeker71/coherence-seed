# Kinds: the effect on the languages

Measured by `ground/checks/packages.mk` on the exact tree: the twelve packages rendered by `nums/write-text.ck` and compiled where a compiler stands. The budgets there may be lowered and never raised.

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
| javac errors, the Java of the twelve (JDK 17) | 55 | 55 |
| `deno check` errors, the TypeScript of the twelve (strict) | 28 | 28 |
| `any` the TypeScript writes for a kind the nodes do not say | 1,001 | 980 |
| Go errors of the encoder | 0 | 0 |
| rustc errors of the nine that do not build, and clones in the five | 194, 630 | 194, 630 |
| independent TypeScript, Go and Rust runs against ours (cases the same, differing) | held by main's check, not run again here | 12,003, 11,601 and 11,601 the same, 0 differ |
| kind rows stored (`nums/kinds.ck`) | 46, over twelve packages | 212, over 81 files |
| composites held against a declared blueprint | none | 27,849 of 28,915, none differing |
| fields with a stated kind or a stated reason | not counted | 8,314: 2,235 proved, 1,115 checked, 4 open by design, 2,731 unproved, 2,228 owed, 1 unread |
| conflicts stored | 0 found, none looked for in the makes | 34: 26 makes of another count than the blueprint, 8 of kinds |

What moved the `any`: a parameter declared `b.any` takes the kind every call in the tree gives it (`assumed: boolean`,
`key: Entry`, `action: Entry` in the writer). What did not move: the Java and the TypeScript errors, which are of
kinds the runtime gives every part (`Node`) and of generators the nodes call any. A first version of the join took two
objects of one package for a `node` and added 27 TypeScript errors (`Type 'Arithmetic' is missing the following
properties from type 'Node'`); the join now answers `b.any` there. No fresh agent re-graded.
