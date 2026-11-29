# Grades of the component packages in each language

A fresh grader that did not write the lens renders the twelve packages (`nums/write.ck`, `arm`, `compile`, `part`, `resolve`, `classes`, `bmf/items`, `bml-methods`, `bml-link`, `view-patterns`, `bml-alphabet`, `lens/identifier-model`), type-checks or compiles them against the runtime written from the nodes, runs what runs, and grades eight parts A to F in the language's idiom. `ground/checks/packages.mk` holds the budgets of the counts that follow (Java 69, TypeScript 123 errors and 1,376 `any`, the Go encoder 0), the Go of the alphabet, its model, the resolver and the template substitution at no error, and the run against ours.

| Part | Java | TypeScript | Go | Rust |
|---|---|---|---|---|
| Structure | C | D+ | D+ | not written |
| Naming | B- | B- | C- | |
| Readability | D+ | D+ | D | |
| Documentation | B | B | C+ | |
| Correct, idiomatic code | D | D+ | D | |
| Errors and contracts | D | D+ | C- | |
| Testability, duplication | D | D+ | D+ | |
| Design | C- | C | C- | |
| **Overall** | **C-** | **C-** | **D+** | |

The Go grade is of what the grader tried before the Go runtime was made from the nodes (`nums/runtime-go.ck` writes it as the TypeScript's is written): three of the twelve in full, seven more to the compiler, `write` and `compile` not rendered. It has not been graded again; the counts below are of the runtime now.

| | Java | TypeScript | Go |
|---|---|---|---|
| Errors of the twelve against the runtime made from the nodes | 70 | 60 | 0 of the encoder, of the alphabet and its model, of the resolver and of the template substitution; 271 lines for nine more (`write` 119, `compile` 75, `bml-link` 20, `part` 15, `bml-methods` 14, `items` 12, `classes` 8, `view-patterns` 6, `instructions` 2) |
| A kind the nodes do not say, written `Object` or `any` | | 1,022 | not counted again |
| Packages that compile clean | 1 | 4 | 5 of 14 |
| Packages that load and run | | 14 of 14 load (the twelve, the instruction emitter, the template substitution), 4 run against ours | 4 run against ours (the encoder, the alphabet, the resolver, the template substitution), and the runtime's operations |
| What ours answers and the language's run answers, case by case | | 6,880 judged, 6,880 the same, none refused, 0 differ (ints past 2^53 as bigints) | 6,880 judged, 6,880 the same, none refused, 0 differ (the same reference lines, ints exact as int64) |

What each grader's compiler said was vague in the nodes (a part that is sometimes an item and sometimes a number, text, root or hole; a list read where a node is meant; `held`, `need`, `step`, `bind` kinds; 18 library names no package defines and the runtime only faults on) is in `FLOOR.md`, and is owned by the node, not by a lens: every language gains from fixing it there. No Rust is written.
