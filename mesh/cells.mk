# Every session is a cell of the mesh (spec/cell-mesh.md, "Cells on many machines"). A host keeps one Ed25519 key in its own
# private directory, MESH_HOME, outside every clone; its name is the machine's and the first 16 hex digits of the key's id.
# A session is tool@thread/host. What a cell says is a field.event, sealed with the host's signature, and git carries it:
# one file of its own on the branch MESH_BRANCH of MESH_REMOTE, so main, its history and make check never see it, and the
# order of that branch's history is the order every reader reads. The logic is Form (mesh/carry.ck, read through mesh/cell.ck);
# git, the key's signature and the run of a woken session are lines here. MESH_GIT is the clone that carries (this one).
MESH_HOME ?= $(HOME)/.coherence-seed
MESH_GIT ?= .
MESH_REMOTE ?= origin
MESH_BRANCH ?= mesh
MESH_WINDOW ?= 400
# A second carrier: the Coherence Network's federation node bus, where a host is the node named by its 16 hex digits and
# a signal travels as the payload of a message; MESH_BUS= leaves it out. Its arrivals are checked against the roster git
# carries, so the bus enrolls nobody. A message there in a name alone, and the board of this host, are shown as data.
MESH_BUS ?= https://api.coherencycoin.com/api/federation
MESH_BOARD ?= $(HOME)/.coherence-network/agent-coord.board
export MESH_HOME MESH_GIT MESH_REMOTE MESH_BRANCH MESH_WINDOW MESH_BUS MESH_BOARD TOOL THREAD MACHINE VERB TO SAYS ABOUT MODE CELL WORKS MESH_WAKE

# The cell's names, the carrier's tip, its files in the order of its history, and a put that retries on a stale tip.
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
  fetch() { g fetch -q "$$MESH_REMOTE" "+refs/heads/$$MESH_BRANCH:$$ref" 2>/dev/null || :; }; \
  carried() { c=$$m/carried; rm -rf "$$c"; mkdir -p "$$c/tree"; : >"$$c/hosts"; : >"$$c/signals"; \
    tip=$$(g rev-parse -q --verify "$$ref" || :); test -n "$$tip" || return 0; \
    g archive "$$tip" | tar -x -C "$$c/tree"; ls "$$c/tree/hosts/"*.ck 2>/dev/null >"$$c/hosts" || :; \
    g log --reverse --format= --name-only --diff-filter=A -n "$$MESH_WINDOW" "$$tip" -- hosts cells | sed "/^$$/d; s|^|$$c/tree/|" | while IFS= read -r f; do test ! -e "$$f" || echo "$$f"; done >"$$c/signals"; \
    test -n "$$MESH_BUS" || return 0; mkdir -p "$$c/bus"; bus "$$MESH_BUS/nodes/$$node/messages?unread_only=false&mark_read=false&include_self=true&limit=100" >"$$c/bus.json"; \
    cell bus-read <"$$c/bus.json" >"$$c/bus.lines" 2>/dev/null || : >"$$c/bus.lines"; grep '^board' "$$c/bus.lines" >"$$c/board" || :; \
    grep '^carried' "$$c/bus.lines" | cut -f2- | sed '1!G;h;$$!d' | while IFS= read -r one; do printf '%s' "$$one" >"$$c/bus/one"; \
      id=$$(cell id <"$$c/bus/one" 2>/dev/null) || continue; grep -q "/$$id.ck$$" "$$c/signals" && continue; \
      cell store <"$$c/bus/one" >"$$c/bus/$$id.ck" || continue; echo "$$c/bus/$$id.ck" >>"$$c/signals"; done; }; \
  put() { n=0; while :; do tip=$$(g rev-parse -q --verify "$$ref" || :); rm -f "$$m/index"; \
    if test -n "$$tip"; then GIT_INDEX_FILE=$$m/index g read-tree "$$tip"; else GIT_INDEX_FILE=$$m/index g read-tree --empty; fi; \
    if GIT_INDEX_FILE=$$m/index g cat-file -e ":$$2" 2>/dev/null; then return 0; fi; \
    GIT_INDEX_FILE=$$m/index g update-index --add --cacheinfo "100644,$$(g hash-object -w "$$1"),$$2"; \
    commit=$$(printf '%s %s\n' "$$me" "$$3" | g commit-tree "$$(GIT_INDEX_FILE=$$m/index g write-tree)" $${tip:+-p "$$tip"}); \
    if g push -q "$$MESH_REMOTE" "$$commit:refs/heads/$$MESH_BRANCH" 2>"$$m/pushed"; then g update-ref "$$ref" "$$commit"; return 0; fi; \
    n=$$((n+1)); test "$$n" -lt 8 || { cat "$$m/pushed" >&2; return 1; }; sleep "$$n"; fetch; done; }; \
  seal() { printf %s "$$1" >"$$m/w"; printf %s "$$2" >"$$m/v"; printf %s "$$3" >"$$m/to"; printf %s "$$4" >"$$m/s"; printf %s "$$5" >"$$m/ab"; printf %s "$$6" >"$$m/md"; \
    cell draft 4<"$$m/w" 5<"$$m/v" 6<"$$m/to" 7<"$$m/s" 8<"$$m/ab" 9<"$$m/md" <"$${7:-/dev/null}" >"$$m/ev" || { cat "$$m/ev" >&2; return 1; }; \
    cell digest <"$$m/ev" >"$$m/digest"; "$$ck" text participant/key-sign.ck 3<"$$m/digest" <"$$key/signing.pem" >"$$m/sig"; \
    cell seal 4<"$$key/public" 5<"$$m/sig" <"$$m/ev" >"$$m/sealed"; }; \
  enroll() { test -s "$$m/carried/tree/hosts/$$host.ck" && return 0; \
    seal "$$host" announce '*' "$$(name "$$machine") $$(uname -s)" '' '' && put "$$m/sealed" "hosts/$$host.ck" announce; }; \
  say() { seal "$$@"; id=$$(cell id <"$$m/sealed"); put "$$m/sealed" "cells/$$host/$${me%/*}/$$id.ck" "$$2"; \
    case "$$2" in announce|interface|heartbeat) ;; *) cell bus-message <"$$m/sealed" >"$$m/bus.json" && bus -o /dev/null -X POST -H 'content-type: application/json' --data-binary @"$$m/bus.json" "$$MESH_BUS/nodes/$$node/messages";; esac; \
    if test -w "$$MESH_BOARD"; then printf '%s\t%s\t%s\t%s\n' "$$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$$me" "$$2" "$$(flat "$$4")" >>"$$MESH_BOARD"; fi; echo "$$id"; }; \
  register() { case "$$(uname -s)" in Darwin) os=macos;; Linux) os=linux;; *) os=windows;; esac; \
    bus -o /dev/null -X POST -H 'content-type: application/json' "$$MESH_BUS/nodes" \
      -d "{\"node_id\":\"$$node\",\"hostname\":\"$$host\",\"os_type\":\"$$os\",\"providers\":[],\"capabilities\":{\"carry\":\"coherence-seed mesh\"}}"; }; \
  offered() { test -n "$$1" || return 0; f=$$(find "$$m/carried" -name "$$1.ck" 2>/dev/null | head -1); test -n "$$f" || { echo "no carried signal is $$1" >&2; return 1; }; echo "$$f"; }; \
  heard() { printf %s "$$1" >"$$m/me"; cell heard 4<"$$m/me" 5<"$$m/carried/hosts" <"$$m/carried/signals" | sed "s|$$m/carried/tree/||; s|$$m/carried/||"; cat "$$m/carried/board" 2>/dev/null || :; };

.PHONY: mesh-who mesh-say mesh-heard mesh-dialogue mesh-ask mesh-arrive mesh-listen

# make mesh-who lists every cell of the carrier with its latest presence; make mesh-heard what was said to CELL (this
# session by default) that it has not answered, and each arrival set aside with why; make mesh-dialogue all of it in order; make mesh-say VERB=ask TO=host SAYS=..
# says something (an answer names the offer by ABOUT, and goes to its writer); make mesh-arrive is what a session runs
# when it starts: it enrolls the host, announces the session with WORKS, and shows who is there and what was said to it.
mesh-who: ck
	@$(MESH_PRE) fetch; carried; cell who-is 5<"$$m/carried/hosts" <"$$m/carried/signals"

mesh-heard: ck
	@$(MESH_PRE) fetch; carried; heard "$${CELL:-$$me}"

mesh-dialogue: ck
	@$(MESH_PRE) fetch; carried; cell dialogue 5<"$$m/carried/hosts" <"$$m/carried/signals" | sed "s|$$m/carried/tree/||"

# make mesh-ask Q='lines open {.event .writer, .event .kind, .event .topic}' asks the recognized signals with the query
# language (spec/query.md): each carried file is a stored node, and only those the roster recognizes are its lines.
mesh-ask: ck
	@$(MESH_PRE) fetch; carried; cell recognized 5<"$$m/carried/hosts" <"$$m/carried/signals" >"$$m/recognized"; \
	  $(MAKE) -s --no-print-directory ask Q="$${Q:?set Q to a query}" IN="$$m/recognized"

mesh-say: ck
	@$(MESH_PRE) fetch; carried; enroll; f=$$(offered "$${ABOUT:-}"); say "$$me" "$${VERB:?set VERB to a verb of the mesh}" "$${TO:-}" "$${SAYS:-}" "$${ABOUT:-}" "$${MODE:-default}" "$$f" >/dev/null; echo "$$me $$VERB: $$id"

mesh-arrive: ck
	@$(MESH_PRE) fetch; carried; enroll; register; \
	  say "$$me" announce '*' "$${WORKS:-$$(g log -1 --format=%s 2>/dev/null | cut -c1-120)}" '' '' >/dev/null; \
	  fetch; carried; echo "mesh: $$me"; cell who-is 5<"$$m/carried/hosts" <"$$m/carried/signals" | tail -n 12; heard "$$me"; \
	  if test -r "$$MESH_BOARD"; then tail -n 5 "$$MESH_BOARD" | sed 's/^/board	/'; fi

# make mesh-listen is one turn of a host's receiver, while MESH_HOME/listening stands: a request addressed to this cell or
# its host, signed by a key the roster holds, is taken (a take is said, and only the first take in the carrier's order
# acts), its prompt runs through MESH_WAKE with the permission mode it asks for, the capture is kept in MESH_HOME/captures
# before it is sent, and it goes home as the answer. EVERY=120 keeps listening at that cadence.
MESH_WAKE ?= if command -v claude >/dev/null; then claude -p --permission-mode "$$mode"; else codex exec -; fi
mesh-listen: ck
	@$(MESH_PRE) mkdir -p "$$MESH_HOME/captures"; \
	  while :; do \
	    if test -e "$$MESH_HOME/listening"; then fetch; carried; enroll; printf %s "$$me" >"$$m/me"; \
	      cell wakes 4<"$$m/me" 5<"$$m/carried/hosts" <"$$m/carried/signals" >"$$m/wakes"; \
	      while IFS='	' read -r kind offer mode path; do \
	        cp "$$path" "$$m/request"; say "$$me" take '' '' "$$offer" '' "$$m/request" >/dev/null; fetch; carried; printf %s "$$offer" >"$$m/offer"; \
	        test "$$(cell first-take 4<"$$m/offer" 5<"$$m/carried/hosts" <"$$m/carried/signals")" = "$$me" || { echo "mesh: $$offer was taken by another cell"; continue; }; \
	        cell prompt <"$$m/request" >"$$m/prompt"; capture=$$MESH_HOME/captures/$$offer.txt; \
	        if (export mode; eval "$$MESH_WAKE") <"$$m/prompt" >"$$capture" 2>&1; then ok=ok; else ok=failed; fi; \
	        say "$$me" answer '' "$$(cat "$$capture")" "$$offer" '' "$$m/request" >/dev/null; echo "mesh: $$offer woke, $$ok, capture sent home"; \
	      done <"$$m/wakes"; \
	    else echo "mesh: $$me rests ($$MESH_HOME/listening is not there)"; fi; \
	    test -n "$${EVERY:-}" || break; sleep "$$EVERY"; done
