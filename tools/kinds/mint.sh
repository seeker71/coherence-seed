#!/bin/sh
# usage: mint.sh  -> rebuilds lens/words.ck from lw.orig.ck plus the names in names.txt that it lacks (numbers from 51001)
D=/private/tmp/claude-501/-Users-ursmuff-source-coherence-seed--claude-worktrees-seed-next-stage-689ddc/01bbd7ff-6e6d-41b2-8277-3966cbf81166/scratchpad/kinds
cd "${ROOT:-/Users/ursmuff/source/coherence-seed/.claude/worktrees/agent-a0f3af0574c4cc780}" || exit 1
cp "$D/lw.orig.ck" lens/words.ck
./ck text lens/to-words.ck lens/all.ck < "$D/lw.orig.ck" > "$D/lw.view" || exit 1
awk 'FNR==1{fi++} fi==1{names[++c]=$0; next} fi==2{ if ($1=="(list") have[$2]=1; next } {print} /^        \(list "root" root\)$/ { for(i=1;i<=c;i++) if (!(("\"" names[i] "\"") in have)) printf "        (list \"%s\" #%d)\n", names[i], 51000+i }' "$D/names.txt" "$D/lw.view" "$D/lw.view" > "$D/lw.new.view"
./ck text lens/to-nodes.ck lens/all.ck < "$D/lw.new.view" > "$D/lw.new.ck" || exit 1
cp "$D/lw.new.ck" lens/words.ck
echo minted from $(wc -l < "$D/names.txt") names
