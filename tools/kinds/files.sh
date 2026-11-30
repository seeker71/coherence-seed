#!/bin/sh
# usage: files.sh out.ck  -> the list of every stored node file under the current directory, as a node.
# The kind check reads it as the closed world: a name of a package used in any of these files outside the scope
# has a caller the solver does not see.
{ printf '(list'; find . -name '*.ck' -not -path './.*' | sed 's|^\./||' | LC_ALL=C sort | sed 's/.*/ "&"/' | tr -d '\n'; printf ')\n'; } | ./ck text lens/to-nodes.ck lens/all.ck > "$1"
