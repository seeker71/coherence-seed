# Reviewing generated component packages

Use `make ask Q='saved("compiled")'` to see which packages the writer projects.
`make held-back-packages` builds the generated runtimes and packages together
and reports the available host checks, compiler errors and reference comparisons.
A missing host tool leaves its result unknown. A package can compile without
having an independent execution comparison.

For a fresh review, render the packages from the revision being reviewed.
For example, run
`printf '%s\n' nums/write.ck nums/lang-java.ck | ./ck text nums/write-text.ck`.
Read the evaluator, the writer and at least three other packages, then search
the remaining packages for each repeated issue. Check structure, naming,
readability, documentation, correctness, error handling, testability and design.
Distinguish a declaration in a package from a pattern emitted by a language row.
Record the revision, tool versions, packages read and supporting examples in
the review. Earlier reviews are in this file's Git history.
