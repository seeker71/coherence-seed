#!/bin/sh
# usage: D=scratch R=tree mint.sh [names-file base]
# adds to lens/words.ck the names of the names file that the lexicon lacks; the name on line i takes the number base+i,
# so a name never moves once it is stored. Defaults: tools/kinds/names.txt from 51000 (the solver's words); the words of
# the blueprints are tools/kinds/blueprint-names.txt from 52000. Append to a names file, never reorder it.
: "${D:?set D to a scratch directory}" "${R:?set R to the tree}"
names=${1:-$R/tools/kinds/names.txt}; base=${2:-51000}
cd "$R" || exit 1
ulimit -s 65520
./ck text lens/to-words.ck lens/all.ck < lens/words.ck > "$D/lw.view" || exit 1
awk -v base="$base" 'FNR==1{fi++} fi==1{names[++c]=$0; next} fi==2{ if ($1=="(list") have[$2]=1; next } {print} /^        \(list "root" root\)$/ { for(i=1;i<=c;i++) if (names[i] != "" && !(("\"" names[i] "\"") in have)) { printf "        (list \"%s\" #%d)\n", names[i], base+i; n++ } } END { print "minted " n+0 > "/dev/stderr" }' "$names" "$D/lw.view" "$D/lw.view" > "$D/lw.new.view"
./ck text lens/to-nodes.ck lens/all.ck < "$D/lw.new.view" > "$D/lw.new.ck" || exit 1
cp "$D/lw.new.ck" lens/words.ck
test "${CHECKED:-yes}" = no || test -z "$(printf 'lens/words.ck' | ./ck text nums/duplicate-words.ck)" || { echo "a word is written twice"; exit 1; }
