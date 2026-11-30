#!/bin/sh
# usage: regen.sh  -> mints the words, installs the solver and the checker, stores the answer, and checks it
D=/private/tmp/claude-501/-Users-ursmuff-source-coherence-seed--claude-worktrees-seed-next-stage-689ddc/01bbd7ff-6e6d-41b2-8277-3966cbf81166/scratchpad/kinds
R=${ROOT:-/Users/ursmuff/source/coherence-seed/.claude/worktrees/agent-a0f3af0574c4cc780}
"$D/build.sh" t5 > /dev/null || exit 1
cd "$R" || exit 1
ulimit -s 65520
cp "$D/infer.ck" nums/kind-infer.ck
./ck text lens/to-nodes.ck lens/all.ck < "$D/kind-check.src" > nums/kind-check.ck || exit 1
printf write | ./ck text nums/kind-check.ck > .ck-kinds || exit 1
mv .ck-kinds nums/kinds.ck
printf check | ./ck text nums/kind-check.ck | head -3
printf conflicts | ./ck text nums/kind-check.ck
