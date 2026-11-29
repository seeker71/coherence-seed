# Kinds: the effect on the languages

Measured by `ground/checks/packages.mk` on the exact tree: the twelve packages rendered by `nums/write-text.ck` and compiled where a compiler stands. The budgets there may be lowered and never raised.

| measure | origin/main before | with kinds |
| --- | --- | --- |
| javac errors, the Java of the twelve (JDK 17) | 69 | 61 |
| `deno check` errors, the TypeScript of the twelve (strict) | 123 | 97 |
| `any` the TypeScript writes for a kind the nodes do not say | 1,376 | 1,349 |
| Go errors of the encoder | 5 | 5 |
| independent TypeScript run against ours (cases the same, differing) | all the same | all the same, 0 differ |
| kind rows stored (`nums/kinds.ck`) | 0 | 46 |
| conflicts between a declared kind and what the nodes show | not listed (10 found, one defect: `bmf.each`) | 0 |
| declared kinds the nodes do not prove | not counted | about 1,500 (every declared parameter is owed by its callers) |

What moved the numbers: the declarations the solver's conflicts named (a parameter declared `node` that is given an entry, a list or a number: `write.literal`, `write.type`, `write.type-argument`, `write.children`, `bml.capture-names`, and a local of `bmf.action`), and the 46 rows. The first version of the rows, built on declared parameter kinds, was falsified by a reviewer's run and added six Java errors; the rows now stand on what the nodes prove.

Go `any` is not counted by a check on this tree. No fresh agent re-graded: the numbers moved by about seven percent, not enough to ask.
