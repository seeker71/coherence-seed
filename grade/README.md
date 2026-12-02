# Grades of the component packages in each language

A fresh grader that did not write the lens renders the packages `saved("compiled")` answers, type-checks or compiles them against the runtime written from the nodes, runs what runs, and grades eight parts A to F in the language's idiom. `ground/checks/packages.mk` holds the budgets of the counts that follow (the Java, TypeScript, Go and Rust counts are what the tree this came from leaves: a tree may not leave more), the Go and the Rust of the encoder, the alphabet, its model, the resolver and the template substitution at no error, and the run against ours.

| Part | Java | TypeScript | Go | Rust |
|---|---|---|---|---|
| Structure | C+ | C- | C- | D |
| Naming | B- | B- | C- | C- |
| Readability | C- | D+ | D | D- |
| Documentation | B+ | B- | B- | B- |
| Correct, idiomatic code | D+ | C- | D+ | D- |
| Errors and contracts | C- | C- | C- | D |
| Testability, duplication | C- | D+ | D+ | D |
| Design | C | C+ | C- | D+ |
| **Overall** | **C** | **C-** | **D+** | **D** |

Each grade is of the tree at the time of the grade (a fresh grader per language, who reads at least five packages in full or in large part, `evaluate` and `write` among them, and counts the patterns in the rest). The Rust is graded for the first time; the Java target is B+.

What each grader put first. Patterns the writer makes in every package are marked W, a package's nodes N.

- **Java (C).** W: wildcard static imports collide (`child(x, 0L)` bound to the three-argument `Runtime.child`: 16 of the 71 javac errors the grader counted, mended since by the two-argument `child` the runtime writer now writes, which leaves 55; import by name and qualify a name two libraries export for the rest). W: `(int) (long) 0L` on every index (415) and a `(Node)` cast on nearly every part (697). N: 473 `Object` where the nodes say no kind; outcomes tagged by strings (`"fault"`, `"node"`) where a declared union would be a sealed interface. W: one class of 3,000 to 5,800 lines of public statics; `chain(...).findFirst().orElseThrow()` for ordered choice (144 in `Writer`); constants emitted that the body never names (49 of 64 in `part`); tail self-calls as recursion; fresh stems `answer_`, `answer__`; the record `Optional`, the parameter `form` and the accessor `package_()` shadow; the file is named for the package where the class has another name.
- **TypeScript (C-).** N: 823 lines name `any` (`compile` 346, `write` 222, `items` 96) and `Node` is `[index: number]: any`, so every part read is `any`; typed interfaces from the blueprints and the unions where a part is a sum are the largest gain (`evaluate` has a real `Value` union and no `any`). W: `part` imports and exports one `bind` (TS2440) and the call reaches the local function: a package name the runtime also exports is renamed or aliased. W: `yield* (cond ? [x] : [])` in an immediately called `function*` wrapped in `chain` and `takeOne` (compile 96, write 120, bml-methods 29) where an `if` is meant; `const self = this;` in 74 methods with a header line that says a generator has no `this`; a 13-line header and a 60 to 414 line wall of `const X = new Entry(...)` before the code in every module, 49 of 64 entries of `part` never read.
- **Go (D+).** W: no file passes `gofmt` (fields end in `;`, methods are indented off their type), 406 `; _ = x` after locals in `compile`, 375 generators written `(out []any) { yield := form.Appender(&out); _ = yield ... return }`, a 17-arm `else if form.Equal(shape, X)` ladder where a `switch` is meant, package names capitalised, doc comments that begin "Answers" and not with the name, 38 unkeyed `form.Fault{...}`. N: 1,718 `any` and 598 `form.As[...]` in `write`, parts read by string or bare place; `Parser`, `Range`, `Letter` and `InRange` defined in five packages; `write.go` of 3,625 lines.
- **Rust (D).** W: every part is a `Val` and every read of a name clones (4,874 `.clone()` in `write`, 2,549 in `compile`); a parameter of a record kind should be `&T`. W: a condition goes through `Val` (`form::holds(form::b(form::holds(a) && form::holds(b)))`; 262 `holds` in `evaluate`) where a Rust `bool` is meant. W: a many-answer function is a `Vec<Val>` filled by a `yield_` closure, failure is always a panic where the nodes already say "at most once" (`Option<T>`), "exactly once" (`T`) or "any number" (`Vec<T>`); documentation is `//` where `///` is meant; the `unsafe impl Sync` of `Lazy`.

The counts of what is run and compiled, measured by `make held-back-packages`:

| | Java | TypeScript | Go | Rust |
|---|---|---|---|---|
| Errors of the packages against the runtime made from the nodes | 55 (javac, across the generated packages) | 19 (deno check) | 0 for all sixteen | 0 for all sixteen |
| A kind the nodes do not say, written `Object` or `any` | 473 `Object` | 970 written `any` (823 lines name it) | 1,718 `any` in `write` alone | every part a `Val`; 630 clones in the five that ran before |
| Packages that load and run | | the encoder, the alphabet, its model, the resolver, the template substitution, the evaluator and four functions of `bml-methods`, against ours | the same | the same |
| What ours answers and the language's run answers, case by case | | judged, none refused, 0 differ | 0 differ (ints exact as int64) | 0 differ (ints exact as i64) |

The vague kinds the compilers named (a part that is sometimes an item and sometimes a number, text, root or hole; a list read where a node is meant; `held`, `need`, `step`, `bind` kinds) are in `FLOOR.md`, and are owned by the node, not by a lens: every language gains from fixing it there. The lowest parts name the next fixes: the writer-wide, mechanical ones first (they change every package at once), then the kinds the nodes leave open.
