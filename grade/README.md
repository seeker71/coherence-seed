# Grades of the component packages in each language

A fresh grader that did not write the lens renders the twelve packages (`nums/write.ck`, `arm`, `compile`, `part`, `resolve`, `classes`, `bmf/items`, `bml-methods`, `bml-link`, `view-patterns`, `bml-alphabet`, `lens/identifier-model`), type-checks or compiles them against the runtime written from the nodes, runs what runs, and grades eight parts A to F in the language's idiom. `ground/checks/packages.mk` holds the budgets of the counts that follow (Java 69, TypeScript 123 errors and 1,376 `any`, the Go encoder 0, the Rust 196 errors of nine packages and 630 clones in five), the Go and the Rust of the encoder, the alphabet, its model, the resolver and the template substitution at no error, and the run against ours.

| Part | Java | TypeScript | Go | Rust |
|---|---|---|---|---|
| Structure | C | D+ | D+ | not graded |
| Naming | B- | B- | C- | not graded |
| Readability | D+ | D+ | D | not graded |
| Documentation | B | B | C+ | not graded |
| Correct, idiomatic code | D | D+ | D | not graded |
| Errors and contracts | D | D+ | C- | not graded |
| Testability, duplication | D | D+ | D+ | not graded |
| Design | C- | C | C- | not graded |
| **Overall** | **C-** | **C-** | **D+** | not graded |

The Go grade is of what the grader tried before the Go runtime was made from the nodes (`nums/runtime-go.ck` writes it as the TypeScript's is written): three of the twelve in full, seven more to the compiler, `write` and `compile` not rendered. It has not been graded again; the counts below are of the runtime now.

| | Java | TypeScript | Go | Rust |
|---|---|---|---|---|
| Errors of the twelve against the runtime made from the nodes | 70 | 60 | 0 of the encoder, of the alphabet and its model, of the resolver and of the template substitution; 271 lines for nine more (`write` 119, `compile` 75, `bml-link` 20, `part` 15, `bml-methods` 14, `items` 12, `classes` 8, `view-patterns` 6, `instructions` 2) | 0 of the encoder, of the alphabet and its model, of the resolver and of the template substitution; 196 for nine more (`compile` 64, `write` 38, `bml-link` 21, `part` 19, `items` 11, `bml-methods` 9, `view-patterns` 5, `classes` 4, and 25 at the macros of the runtime) |
| A kind the nodes do not say, written `Object` or `any` | | 1,022 | not counted again | every part a `Val`; 630 clones in the five that build |
| Packages that compile clean | 1 | 4 | 5 of 14 | 5 of 14 |
| Packages that load and run | | 14 of 14 load (the twelve, the instruction emitter, the template substitution), 4 run against ours | 4 run against ours (the encoder, the alphabet, the resolver, the template substitution), and the runtime's operations | the same four, and the runtime's operations |
| What ours answers and the language's run answers, case by case | | 6,881 judged, 6,881 the same, none refused, 0 differ (ints past 2^53 as bigints) | 6,881 judged, 6,881 the same, none refused, 0 differ (the same reference lines, ints exact as int64) | 6,881 judged, 6,881 the same, none refused, 0 differ (the same reference lines, ints exact as i64) |

What each grader's compiler said was vague in the nodes (a part that is sometimes an item and sometimes a number, text, root or hole; a list read where a node is meant; `held`, `need`, `step`, `bind` kinds; 18 library names no package defines and the runtime only faults on) is in `FLOOR.md`, and is owned by the node, not by a lens: every language gains from fixing it there. The Rust column holds the counts of what is run and no grade: no fresh grader has read the Rust.
