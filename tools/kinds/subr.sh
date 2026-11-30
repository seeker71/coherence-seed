#!/bin/sh
# usage: subr.sh ROOT package.ck 'old' 'new'  (old may span lines? no: one line) -> unique replacement through the words view
D=/private/tmp/claude-501/-Users-ursmuff-source-coherence-seed--claude-worktrees-seed-next-stage-689ddc/01bbd7ff-6e6d-41b2-8277-3966cbf81166/scratchpad/kinds
cd "$1" || exit 1
ulimit -s 65520
./ck text lens/to-words.ck lens/all.ck < "$2" > "$D/subr.view" || exit 1
n=$(grep -cF -- "$3" "$D/subr.view")
[ "$n" = 1 ] || { echo "subr: $n places for $3"; exit 1; }
awk -v old="$3" -v new="$4" '{ i = index($0, old); if (i > 0) $0 = substr($0, 1, i-1) new substr($0, i+length(old)); print }' "$D/subr.view" > "$D/subr.new"
./ck text lens/to-nodes.ck lens/all.ck < "$D/subr.new" > "$D/subr.ck" || { echo "subr: refused"; exit 1; }
cp "$D/subr.ck" "$2"
echo replaced
