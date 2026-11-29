# Grades of the component packages in each language

A fresh grader that did not write the lens renders the twelve packages (`nums/write.ck`, `arm`, `compile`, `part`, `resolve`, `classes`, `bmf/items`, `bml-methods`, `bml-link`, `view-patterns`, `bml-alphabet`, `lens/identifier-model`), type-checks or compiles them against the runtime written from the nodes, runs what runs, and grades eight parts A to F in the language's idiom. `ground/checks/packages.mk` holds the counts that follow.

| Part | Java (java-7) | TypeScript (typescript-1) | Go | Rust |
|---|---|---|---|---|
| Structure | C | D+ | not graded | not written |
| Naming | B- | B- | | |
| Readability | D+ | D+ | | |
| Documentation | B | B | | |
| Correct, idiomatic code | D | D+ | | |
| Errors and contracts | D | D+ | | |
| Testability, duplication | D | D+ | | |
| Design | C- | C | | |
| **Overall** | **C-** | **C-** | | |

| | Java | TypeScript | Go |
|---|---|---|---|
| Errors of the twelve against the runtime made from the nodes | 172 | 130 (154 when graded; 24 since fixed in the runtime) | 5 of the encoder; the alphabet and its model build clean; nine not built |
| A kind the nodes do not say, written `Object` or `any` | | 1,224 | the 5 |
| Packages that compile clean | 1 | 4 | 2 of 3 tried |
| Packages that load and run | | 5 load, 3 run against ours | 1 runs against ours |
| What ours answers and the language's run answers, case by case | | 6,625 judged, 6,584 the same, 41 refused past 2^53, 0 differ | 612 judged, 612 the same |

What each grader's compiler said was vague in the nodes (a part that is sometimes an item and sometimes a number, text, root or hole; a list read where a node is meant; `held`, `need`, `step`, `bind` kinds; 27 library names no package defines) is in `FLOOR.md`, and is owned by the node, not by a lens: every language gains from fixing it there. The Go has not been graded by a fresh grader, and no Rust is written.
