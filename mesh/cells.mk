# Every session is a cell of the mesh (spec/cell-mesh.md, "Cells on many machines"). A host keeps one Ed25519 key in its own
# private directory, MESH_HOME, outside every clone; its name is the machine's and the first 16 hex digits of the key's id.
# A session is tool@thread/host. What a cell says is a field.event, sealed with the host's signature, and git carries it:
# one file of its own on the branch MESH_BRANCH of MESH_REMOTE, so main, its history and make check never see it, and the
# order of that branch's history is the order every reader reads. The logic is Form (mesh/carry.ck, read through mesh/cell.ck);
# git, the key's signature, the clock's second and the run of a woken session are lines here. MESH_GIT is the clone that carries.
MESH_HOME ?= $(HOME)/.coherence-seed
MESH_GIT ?= .
MESH_REMOTE ?= origin
MESH_BRANCH ?= mesh
# A second carrier: the Coherence Network's federation node bus, where a host is the node named by its 16 hex digits and
# a signal travels as the payload of a message; MESH_BUS= leaves it out. Its arrivals are checked against the circle git
# carries, so the bus enrolls nobody. A message there in a name alone, and the board of this host, are shown as data.
MESH_BUS ?= https://api.coherencycoin.com/api/federation
MESH_BOARD ?= $(HOME)/.coherence-network/agent-coord.board
export MESH_HOME MESH_GIT MESH_REMOTE MESH_BRANCH MESH_BUS MESH_BOARD MESH_FROM MESH_NOW TOOL THREAD MACHINE VERB TO SAYS ABOUT MODE CELL WORKS MESH_WAKE

# The cell's names, the carrier's tip, its newest fold and the files after it in the order of its history (MESH_FROM=start
# reads every file from the first instead), and a put that retries on a stale tip.
MESH_PRE = set -eu; $(SAID) umask 077; m=$(scratch_dir); trap 'rm -rf "$$m"' EXIT; ck=$$PWD/ck; \
  g() { git -C "$$MESH_GIT" "$$@"; }; ref=refs/remotes/$$MESH_REMOTE/$$MESH_BRANCH; \
  cell() { printf %s "$$1" >"$$m/mode"; shift; "$$ck" text mesh/cell.ck 3<"$$m/mode" "$$@"; }; \
  name() { printf %s "$$1" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9._\n-' '-' | cut -c1-40 | tr -d '\n'; }; machine=$${MACHINE:-$${COMPUTERNAME:-$$( (scutil --get LocalHostName 2>/dev/null || hostname) | sed 's/\..*//')}}; \
  key=$$MESH_HOME/host; test -s "$$key/signing.pem" || { mkdir -p "$$MESH_HOME"; $(MAKE) -s --no-print-directory circle-key KEY_DIR="$$key"; }; \
  tool=$${TOOL:-$$(if test -n "$${CODEX_THREAD_ID:-}$${CODEX_SANDBOX:-}$${CODEX_HOME:-}"; then echo codex; elif test -n "$${CLAUDECODE:-}"; then echo claude; else echo shell; fi)}; \
  name "$$machine" >"$$m/machine"; name "$$tool" >"$$m/tool"; \
  name "$${THREAD:-$$(basename "$$(g rev-parse --show-toplevel)")}" >"$$m/thread"; \
  cell who 4<"$$key/public" 5<"$$m/machine" 6<"$$m/tool" 7<"$$m/thread" >"$$m/who"; \
  host=$$(cut -f1 "$$m/who"); me=$$(cut -f2 "$$m/who"); node=$$(printf %s "$$host" | sed 's/.*-//'); \
  bus() { test -n "$$MESH_BUS" || return 0; curl -s -m 10 "$$@" || :; }; \
  flat() { printf %s "$$1" | tr '\t\n\r' '   ' | cut -c1-400; }; \
  now=$${MESH_NOW:-$$(date +%s)}; fetch() { g fetch -q "$$MESH_REMOTE" "+refs/heads/$$MESH_BRANCH:$$ref" 2>/dev/null || :; }; \
  carried() { c=$$m/carried; rm -rf "$$c"; mkdir -p "$$c/tree"; : >"$$c/fold"; : >"$$c/signals"; \
    tip=$$(g rev-parse -q --verify "$$ref" || :); test -n "$$tip" || return 0; g archive "$$tip" | tar -x -C "$$c/tree"; \
    folded=$$(g log -1 --format=%H --diff-filter=A "$$tip" -- folds); range=$$tip; \
    if test -n "$$folded" && test "$${MESH_FROM:-fold}" != start; then ls "$$c/tree/folds/"*.ck >"$$c/fold"; range=$$folded..$$tip; \
    else g log --format=%H --diff-filter=A "$$tip" -- folds | while IFS= read -r f; do if g cat-file -e "$$f^:cells" 2>/dev/null; then g archive "$$f^" -- cells | tar -x -C "$$c/tree"; fi; done; fi; \
    g log --reverse --format= --name-only --diff-filter=A "$$range" -- hosts cells | sed "/^$$/d; s|^|$$c/tree/|" | while IFS= read -r f; do test ! -e "$$f" || echo "$$f"; done >"$$c/signals"; \
    test -n "$$MESH_BUS" || return 0; mkdir -p "$$c/bus"; bus "$$MESH_BUS/nodes/$$node/messages?unread_only=false&mark_read=false&include_self=true&limit=100" >"$$c/bus.json"; \
    cell bus-read <"$$c/bus.json" >"$$c/bus.lines" 2>/dev/null || : >"$$c/bus.lines"; grep '^board' "$$c/bus.lines" >"$$c/board" || :; \
    grep '^carried' "$$c/bus.lines" | cut -f2- | sed '1!G;h;$$!d' | while IFS= read -r one; do printf '%s' "$$one" >"$$c/bus/one"; \
      id=$$(cell id <"$$c/bus/one" 2>/dev/null) || continue; grep -q "/$$id.ck$$" "$$c/signals" && continue; test -z "$$(g log -1 --format=%H "$$tip" -- "cells/*/$$id.ck")" || continue; \
      cell store <"$$c/bus/one" >"$$c/bus/$$id.ck" || continue; echo "$$c/bus/$$id.ck" >>"$$c/signals"; done; }; \
  read_() { printf %s "$$2" >"$$m/arg"; cell "$$1" 4<"$$m/arg" 5<"$$m/carried/fold" 6<"$$m/now" <"$$m/carried/signals"; }; printf %s "$$now" >"$$m/now"; \
  put() { n=0; while :; do tip=$$(g rev-parse -q --verify "$$ref" || :); rm -f "$$m/index"; \
    if test -n "$$tip"; then GIT_INDEX_FILE=$$m/index g read-tree "$$tip"; else GIT_INDEX_FILE=$$m/index g read-tree --empty; fi; \
    if GIT_INDEX_FILE=$$m/index g cat-file -e ":$$2" 2>/dev/null; then return 0; fi; \
    GIT_INDEX_FILE=$$m/index g update-index --add --cacheinfo "100644,$$(g hash-object -w "$$1"),$$2"; \
    commit=$$(printf '%s %s\n' "$$me" "$$3" | g commit-tree "$$(GIT_INDEX_FILE=$$m/index g write-tree)" $${tip:+-p "$$tip"}); \
    if g push -q "$$MESH_REMOTE" "$$commit:refs/heads/$$MESH_BRANCH" 2>"$$m/pushed"; then g update-ref "$$ref" "$$commit"; return 0; fi; \
    n=$$((n+1)); test "$$n" -lt 8 || { cat "$$m/pushed" >&2; return 1; }; sleep "$$n"; fetch; done; }; \
  sealed() { cell digest <"$$m/ev" >"$$m/digest"; "$$ck" text participant/key-sign.ck 3<"$$m/digest" <"$$key/signing.pem" >"$$m/sig"; \
    cell seal 4<"$$key/public" 5<"$$m/sig" <"$$m/ev" >"$$m/sealed"; }; \
  seal() { printf %s "$$1" >"$$m/w"; printf %s "$$2" >"$$m/v"; printf %s "$$3" >"$$m/to"; printf %s "$$4" >"$$m/s"; printf %s "$$5" >"$$m/ab"; printf %s "$$6" >"$$m/md"; \
    cell draft 4<"$$m/w" 5<"$$m/v" 6<"$$m/to" 7<"$$m/s" 8<"$$m/ab" 9<"$$m/md" </dev/null >"$$m/ev" || { cat "$$m/ev" >&2; return 1; }; sealed; }; \
  enroll() { test -s "$$m/carried/tree/hosts/$$host.ck" && return 0; \
    seal "$$host" announce '*' "$$(name "$$machine") $$(uname -s)" '' '' && put "$$m/sealed" "hosts/$$host.ck" announce; }; \
  say() { seal "$$@"; id=$$(cell id <"$$m/sealed"); put "$$m/sealed" "cells/$$host/$${me%/*}/$$id.ck" "$$2"; \
    case "$$2" in announce|interface|heartbeat) ;; *) cell bus-message <"$$m/sealed" >"$$m/bus.json" && bus -o /dev/null -X POST -H 'content-type: application/json' --data-binary @"$$m/bus.json" "$$MESH_BUS/nodes/$$node/messages";; esac; \
    if test -w "$$MESH_BOARD"; then printf '%s\t%s\t%s\t%s\n' "$$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$$me" "$$2" "$$(flat "$$4")" >>"$$MESH_BOARD"; fi; echo "$$id"; }; \
  register() { case "$$(uname -s)" in Darwin) os=macos;; Linux) os=linux;; *) os=windows;; esac; \
    bus -o /dev/null -X POST -H 'content-type: application/json' "$$MESH_BUS/nodes" \
      -d "{\"node_id\":\"$$node\",\"hostname\":\"$$host\",\"os_type\":\"$$os\",\"providers\":[],\"capabilities\":{\"carry\":\"coherence-seed mesh\"}}"; }; \
  heard() { read_ heard "$$1" | sed "s|$$m/carried/tree/||; s|$$m/carried/||"; cat "$$m/carried/board" 2>/dev/null || :; }; \
  folding() { printf %s "$$me" >"$$m/arg"; cell fold 4<"$$m/arg" 5<"$$m/carried/fold" <"$$m/carried/signals" >"$$m/ev" 2>/dev/null || return 2; sealed; id=$$(cell id <"$$m/sealed"); \
    rm -f "$$m/index"; GIT_INDEX_FILE=$$m/index g read-tree "$$tip"; GIT_INDEX_FILE=$$m/index g rm -r -q --cached --ignore-unmatch cells folds; \
    GIT_INDEX_FILE=$$m/index g update-index --add --cacheinfo "100644,$$(g hash-object -w "$$m/sealed"),folds/$$id.ck"; \
    commit=$$(printf '%s fold\n' "$$me" | g commit-tree "$$(GIT_INDEX_FILE=$$m/index g write-tree)" -p "$$tip"); \
    g push -q "$$MESH_REMOTE" "$$commit:refs/heads/$$MESH_BRANCH" 2>/dev/null || return 1; g update-ref "$$ref" "$$commit"; echo "mesh: folded through $$tip as $$id"; }; \
  fold() { n=0; while :; do folding && return 0 || test "$$?" = 1 || return 0; n=$$((n+1)); test "$$n" -lt 8 || return 1; sleep "$$n"; fetch; carried; done; }; \
  due() { after=$$(read_ choice fold-after); test "$$(wc -l <"$$m/carried/signals")" -lt "$$after" || fold; };

.PHONY: mesh-who mesh-say mesh-heard mesh-dialogue mesh-ask mesh-arrive mesh-listen mesh-fold mesh-folded

# make mesh-who lists every cell of the carrier with its latest presence; make mesh-heard what was said to CELL (this
# session by default) that it has not answered, each host the circle has yet to decide on, and each arrival set aside with
# why; make mesh-dialogue all of it in order; make mesh-say VERB=ask TO=host SAYS=.. says something (an answer names the
# offer by ABOUT and goes to its writer; VERB=endorse or withdraw ABOUT=<proposal> is a decision of the circle);
# make mesh-arrive is what a session runs when it starts: it enrolls the host, announces the session with WORKS, and shows
# who is there and what was said to it.
mesh-who: ck
	@$(MESH_PRE) fetch; carried; read_ who-is ''

mesh-heard: ck
	@$(MESH_PRE) fetch; carried; heard "$${CELL:-$$me}"

mesh-dialogue: ck
	@$(MESH_PRE) fetch; carried; read_ dialogue '' | sed "s|$$m/carried/tree/||"

# make mesh-ask Q='lines open {.event .writer, .event .kind, .event .topic}' asks the recognized signals with the query
# language (spec/query.md): each carried file is a stored node, and only those the circle recognizes are its lines.
mesh-ask: ck
	@$(MESH_PRE) fetch; carried; read_ recognized '' >"$$m/recognized"; \
	  $(MAKE) -s --no-print-directory ask Q="$${Q:?set Q to a query}" IN="$$m/recognized"

mesh-say: ck
	@$(MESH_PRE) fetch; carried; enroll; to=$${TO:-}; mode=$${MODE:-default}; \
	  case "$${VERB:?set VERB to a verb of the mesh}" in endorse|withdraw) to=$${to:-*};; take|lapse) mode=$$now;; esac; \
	  if test -z "$$to" && test -n "$${ABOUT:-}"; then to=$$(read_ writer-of "$$ABOUT") || { echo "no carried signal is $$ABOUT" >&2; exit 1; }; fi; \
	  say "$$me" "$$VERB" "$$to" "$${SAYS:-}" "$${ABOUT:-}" "$$mode" >/dev/null; echo "$$me $$VERB: $$id"

mesh-arrive: ck
	@$(MESH_PRE) fetch; carried; enroll; register; \
	  say "$$me" announce '*' "$${WORKS:-$$(g log -1 --format=%s 2>/dev/null | cut -c1-120)}" '' '' >/dev/null; \
	  fetch; carried; due; echo "mesh: $$me"; read_ who-is '' | tail -n 12; heard "$$me"; \
	  if test -r "$$MESH_BOARD"; then tail -n 5 "$$MESH_BOARD" | sed 's/^/board	/'; fi

# make mesh-fold folds what the carrier holds into one signed state of the circle and what is still read, and the branch
# keeps that fold and what comes after it; a reader takes the newest fold and the files after it. A cell of a host the
# circle has established folds (make mesh-folded prints the digest of the state a fold would hold), and mesh-arrive and mesh-listen fold when the files after the last fold reach fold-after.
mesh-fold: ck
	@$(MESH_PRE) fetch; carried; fold

mesh-folded: ck
	@$(MESH_PRE) fetch; carried; read_ folded ''

# make mesh-listen is one turn of a host's receiver, while MESH_HOME/listening stands. A request addressed to this cell or
# its host, signed by a host the circle holds, is taken with a lease (a take is said, and the first take since the last
# lapse holds it); its prompt runs through MESH_WAKE with the permission mode it asks for, the capture is kept in
# MESH_HOME/captures, and it goes home as the answer while the lease still holds. A lease that has passed with no answer
# is said to have lapsed, and the request is due again. EVERY=120 keeps listening at that cadence.
MESH_WAKE ?= if command -v claude >/dev/null; then claude -p --permission-mode "$$mode"; else codex exec -; fi
mesh-listen: ck
	@$(MESH_PRE) mkdir -p "$$MESH_HOME/captures"; \
	  while :; do \
	    if test -e "$$MESH_HOME/listening"; then fetch; carried; enroll; due; read_ wakes "$$me" >"$$m/wakes"; \
	      grep '^lapse' "$$m/wakes" >"$$m/lapses" || :; if test -s "$$m/lapses"; then while IFS='	' read -r kind lease holder offer; do \
	        say "$$me" lapse "$$holder" '' "$$lease" "$$now" >/dev/null; echo "mesh: the lease of $$holder on $$offer passed with no answer"; done <"$$m/lapses"; \
	        fetch; carried; read_ wakes "$$me" >"$$m/wakes"; fi; \
	      grep '^wake' "$$m/wakes" >"$$m/due" || :; while IFS='	' read -r kind offer mode writer; do \
	        say "$$me" take "$$writer" '' "$$offer" "$$now" >/dev/null; fetch; carried; \
	        test "$$(read_ holder "$$offer")" = "$$me" || { echo "mesh: $$offer is held by another cell"; continue; }; \
	        read_ prompt "$$offer" >"$$m/prompt"; capture=$$MESH_HOME/captures/$$offer.txt; \
	        if (export mode; eval "$$MESH_WAKE") <"$$m/prompt" >"$$capture" 2>&1; then ok=ok; else ok=failed; fi; fetch; carried; \
	        test "$$(read_ holder "$$offer")" = "$$me" || { echo "mesh: $$offer: the lease passed before the answer; the capture stays in $$capture"; continue; }; \
	        say "$$me" answer "$$writer" "$$(cat "$$capture")" "$$offer" '' >/dev/null; echo "mesh: $$offer woke, $$ok, capture sent home"; \
	      done <"$$m/due"; \
	    else echo "mesh: $$me rests ($$MESH_HOME/listening is not there)"; fi; \
	    test -n "$${EVERY:-}" || break; sleep "$$EVERY"; now=$$(date +%s); printf %s "$$now" >"$$m/now"; done
