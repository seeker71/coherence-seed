#!/bin/sh
# takes the lexicon as it stands (the merged file) and removes only a word that appears twice, keeping its first row;
# a word this script did not mint is never removed. Then mints the names in names.txt that the lexicon lacks.
D=/private/tmp/claude-501/-Users-ursmuff-source-coherence-seed--claude-worktrees-seed-next-stage-689ddc/01bbd7ff-6e6d-41b2-8277-3966cbf81166/scratchpad/kinds
R=/Users/ursmuff/source/coherence-seed/.claude/worktrees/agent-a0f3af0574c4cc780
cd "$R" || exit 1
ulimit -s 65520
./ck text lens/to-words.ck lens/all.ck < lens/words.ck > "$D/cur-words.view" || exit 1
awk '/^        \(list "/ { name = $2; if (seen[name]++) { dropped++; next } } { print } END { print "dropped " dropped+0 > "/dev/stderr" }' "$D/cur-words.view" > "$D/head-words.view"
./ck text lens/to-nodes.ck lens/all.ck < "$D/head-words.view" > "$D/lw.orig.ck" || exit 1
"$D/mint.sh"
printf 'lens/words.ck' | ./ck text nums/duplicate-words.ck | head -3
