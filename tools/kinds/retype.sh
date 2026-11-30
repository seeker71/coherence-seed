#!/bin/sh
# usage: retype.sh package.ck function 'old (b.function ...)' 'new (b.function ...)'
# changes the declared signature of one function of a package, through its words view
D=/private/tmp/claude-501/-Users-ursmuff-source-coherence-seed--claude-worktrees-seed-next-stage-689ddc/01bbd7ff-6e6d-41b2-8277-3966cbf81166/scratchpad/kinds
R=/Users/ursmuff/source/coherence-seed/.claude/worktrees/agent-a0f3af0574c4cc780
cd "$R" || exit 1
pkg=$1; fn=$2; old=$3; new=$4
./ck text lens/to-words.ck lens/all.ck < "$pkg" > "$D/rt.view" || exit 1
awk -v fn="$fn" -v old="$old" -v new="$new" '
  { line=$0 }
  $0 == "  (r.type " fn { hit=1 }
  hit && !done && (i = index(line, old)) > 0 { line = substr(line, 1, i-1) new substr(line, i+length(old)); done=1; hit=0 }
  { print line }
  END { if (!done) { print "retype: not found " fn > "/dev/stderr"; exit 3 } }' "$D/rt.view" > "$D/rt.new" || exit 1
./ck text lens/to-nodes.ck lens/all.ck < "$D/rt.new" > "$D/rt.ck" || exit 1
cp "$D/rt.ck" "$pkg"
echo "retyped $fn"
