# The local model proposes descriptions. The Form codec binds literal wording
# to the original utterance and records the detached provider evidence.
export MEANING_GGUF MEANING_EVIDENCE_DIR MEANING_DOCUMENT
.PHONY: meaning-read-local meaning-verify-local



define LOCAL_MODEL_WORK
set -eu; $(SAID) umask 077; export LC_ALL=C; work=$$(mktemp -d); pid=; \
  trap 'if test -n "$$pid"; then kill "$$pid" 2>/dev/null || :; wait "$$pid" 2>/dev/null || :; fi; rm -rf "$$work"' EXIT; \
  trap 'exit 1' HUP INT TERM; \
  hash() { ./ck text translation/digest-stdin.ck <"$$1"; }; \
  wire() { printf %s "$$1" >"$$work/wire-mode"; ./ck text translation/wire-codec.ck 3<"$$work/wire-mode"; }; \
  shared="$${MEANING_SHARED:-$$HOME/Library/Caches/coherence-seed/meaning}"; mkdir -p "$$shared/answers"; \
  bound() { b=0; ls -t "$$1" | while IFS= read -r f; do b=$$((b + $$(wc -c <"$$1/$$f"))); test "$$b" -le "$$2" || rm -f "$$1/$$f"; done; }; \
  digest() { printf %s "$$1" >"$$work/digest-path"; ./ck text translation/digest-path.ck 3<"$$work/digest-path"; }; \
  canonical() { ./ck text lens/to-print.ck form/interchange.ck; }
endef

# One model server is shared by every case and every checkout, through a socket named by the digests of the weights
# and of the server: a start finds it answering and uses it, or starts it, apart from this recipe and from the run's
# process group, with a watcher that stops it after LOCAL_MODEL_IDLE seconds unasked. The weights are mapped by the
# server, not read into it. A digest of a file is kept under its path, device, inode, size and its times of change to the
# nanosecond, and taken again when one moves: a file written again in the same second, its size and time put back, is
# hashed again. An answer is kept by the digest of the weights, the server and the request (each asks at temperature 0 with
# a seed), so a request asked before is not asked again. Each is a file of its own beside the others, marked when used, and
# the answers are held to MEANING_ANSWERS_BYTES by taking away those used longest
# ago. The work of a call is a folder of the user's own temporary place, taken away when the call ends.
MEANING_ANSWERS_BYTES ?= 67108864
LOCAL_MODEL_IDLE ?= 600
define LOCAL_MODEL_START
test -f "$${MEANING_GGUF:?set MEANING_GGUF to a local GGUF checkpoint}" || { printf 'Local checkpoint unavailable at %s. Set MEANING_GGUF to its location.\n' "$$MEANING_GGUF" >&2; exit 1; }; \
	  server=$$(command -v llama-server); \
	  digest "$$MEANING_GGUF" >"$$work/weights"; digest "$$server" >"$$work/runtime"; \
	  sock="$$shared/$$(./ck text translation/socket-name.ck 3<"$$work/weights" 4<"$$work/runtime").sock"; \
	  answering() { curl -qfsS --max-time 2 --noproxy '*' --unix-socket "$$sock" http://localhost/health >"$$work/health" 2>/dev/null; }; \
	  if ! answering; then lockf "$$sock.lock" sh -c ' \
	    curl -qfsS --max-time 2 --noproxy "*" --unix-socket "$$1" http://localhost/health >/dev/null 2>&1 && exit 0; rm -f "$$1"; \
	    perl -e "use POSIX; setsid(); exec @ARGV" sh -c " \
	      \"\$$0\" --offline --no-webui --no-context-shift --host \"\$$1\" --alias local-meaning -m \"\$$2\" -np 1 -c 8192 >\"\$$1.log\" 2>&1 & s=\$$!; touch \"\$$1.used\"; \
	      while kill -0 \$$s 2>/dev/null; do sleep 30; test \$$((\$$(date +%s) - \$$(stat -f %m \"\$$1.used\"))) -lt $(LOCAL_MODEL_IDLE) || { kill \$$s; wait \$$s; rm -f \"\$$1\"; exit 0; }; done" \
	      "$$3" "$$1" "$$2" </dev/null >/dev/null 2>&1 &' sh "$$sock" "$$MEANING_GGUF" "$$server"; \
	    attempts=0; until answering; do \
	      if test "$$attempts" -ge 1800; then cat "$$sock.log" >&2; exit 1; fi; attempts=$$((attempts+1)); sleep 0.1; done; fi; \
	  touch "$$sock.used"
endef

LOCAL_MODEL_TIMEOUT ?= 180

# Read one request directory per line. EOF retires the private session.
.PHONY: resident-infer
export CK_INFER_ORDER CK_GPU_LAYERS CK_INFER_SLOTS
resident-infer: ck
	@set -eu; umask 077; export LC_ALL=C CK_NO_BOOT=1; \
	  slots=$${CK_INFER_SLOTS:-1}; case "$$slots" in 1|2|4|8) ;; *) echo "CK_INFER_SLOTS must be 1, 2, 4 or 8" >&2; exit 1;; esac; \
	  work=$$(mktemp -d); pid=; transfer=; planner=; \
	  trap 'for p in $$transfer $$planner $$pid; do kill "$$p" 2>/dev/null || :; wait "$$p" 2>/dev/null || :; done; rm -rf "$$work"' EXIT; \
	  trap 'exit 1' HUP INT TERM; \
	  sock="$$work/infer.sock"; model="$$MEANING_GGUF"; test -f "$$model"; \
	  start_planner() { $(GPU_QUEUE_BACKEND); mkfifo "$$work/requests" "$$work/orders"; \
	    serve_plans 3<"$$work/requests" >"$$work/orders" & planner=$$!; \
	    exec 5>"$$work/requests" 6<"$$work/orders"; }; \
	  case "$$(uname -s)" in \
	    Darwin) server=$$(command -v llama-server); client=curl; client_path() { printf '%s' "$$1"; };; \
	    MSYS*|MINGW*|CYGWIN*) server=$$(command -v llama-server.exe); client=/c/Windows/System32/curl.exe; \
	      client_path() { cygpath -am "$$1"; }; model=$$(cygpath -aw "$$model"); sock=$$(cygpath -aw "$$sock");; \
	    *) echo "resident-infer requires macOS Metal or Windows CUDA" >&2; exit 1;; esac; \
	  http() { "$$client" -qfsS --noproxy '*' --unix-socket "$$sock" "$$@"; }; \
	  case "$${CK_INFER_ORDER:-gpu}" in gpu|fifo) ;; *) exit 1;; esac; \
	  "$$server" --offline --no-webui --no-context-shift --host "$$sock" --alias local-meaning \
	    -m "$$model" -ngl "$${CK_GPU_LAYERS:-auto}" -np "$$slots" -c 8192 --cont-batching --cache-prompt --backend-sampling -lv 4 \
	    </dev/null >"$$work/log" 2>&1 & pid=$$!; \
	  attempts=0; until http --max-time 2 http://localhost/health >/dev/null 2>&1; do \
	    if ! kill -0 "$$pid" 2>/dev/null || test "$$attempts" -ge 1800; then tail -40 "$$work/log" >&2; exit 1; fi; \
	    attempts=$$((attempts+1)); sleep 0.1; done; \
	  grep -E 'offloaded [1-9][0-9]*/[0-9]+ layers to GPU' "$$work/log" || { echo "GPU offload unconfirmed" >&2; exit 1; }; \
	  output=$$(client_path "$$work"); echo ready; \
	  while IFS= read -r dir; do \
	    head -c 33 <"$$dir/groups" >"$$work/groups"; \
	    n=$$(wc -c <"$$work/groups"); test "$$n" -ge 1 && test "$$n" -le 32 || exit 1; \
	    expected=; i=1; while test "$$i" -le "$$n"; do \
	      id=$$(printf '%02d' "$$i"); test -s "$$dir/$$id.json"; expected="$$expected $$id"; i=$$((i+1)); done; \
	    if test "$${CK_INFER_ORDER:-gpu}" = fifo || test "$$n" -eq 1; then order=$$expected; \
	    elif test -f "$$work/keys" && cmp -s "$$work/groups" "$$work/keys"; then order=$$previous; \
	    else test -n "$$planner" || start_planner; mv "$$work/groups" "$$work/keys"; \
	      printf '%b' "\\0$$(printf '%03o' "$$n")" >&5; cat "$$work/keys" >&5; \
	      IFS= read -r order <&6 || { echo 'GPU planner closed before answering' >&2; exit 1; }; previous=$$order; fi; \
	    test "$$(printf '%s\n' $$order | sort)" = "$$(printf '%s\n' $$expected)" || { echo "invalid GPU permutation" >&2; exit 1; }; \
	    test ! -e "$$dir/replies"; echo "order $$order"; \
	    input=$$(client_path "$$dir"); set --; \
	    for id in $$order; do \
	      if test "$$#" -gt 0; then set -- "$$@" --next; fi; \
	      set -- "$$@" -fsS --noproxy '*' --unix-socket "$$sock" --max-time $(LOCAL_MODEL_TIMEOUT) --max-filesize 1048576 \
	        -H 'Content-Type: application/json' --data-binary "@$$input/$$id.json" --output "$$output/$$id.json" http://localhost/completion; \
	    done; \
	    "$$client" -q --fail-early --parallel --parallel-immediate --parallel-max "$$slots" "$$@" & transfer=$$!; \
	    wait "$$transfer"; transfer=; mkdir "$$dir/replies"; \
	    for id in $$order; do cp "$$work/$$id.json" "$$dir/replies/$$id.json"; done; echo "done $$dir"; \
	  done; if test -n "$$planner"; then exec 5>&-; wait "$$planner"; planner=; exec 6<&-; fi

define LOCAL_MODEL_CALL
asked="$$shared/answers/$$(./ck text translation/answer-key.ck 3<"$$work/weights" 4<"$$work/runtime" 5<"$$work/request")"; \
	  if test -s "$$asked"; then cp "$$asked" "$$work/reply"; touch "$$asked"; else \
	    curl -qfsS --max-time $(LOCAL_MODEL_TIMEOUT) --max-filesize 1048576 --noproxy '*' --unix-socket "$$sock" \
	      -H 'Content-Type: application/json' --data-binary @"$$work/request" http://localhost/v1/chat/completions >"$$work/reply"; \
	    cp "$$work/reply" "$$asked.$$$$" && mv "$$asked.$$$$" "$$asked"; bound "$$shared/answers" $(MEANING_ANSWERS_BYTES); fi; touch "$$sock.used"
endef

ifneq (,$(filter MSYS%,$(shell uname -s)))
# Win32 AF_UNIX and MSYS sockets use different backing files. The recipe
# owns one native server and its socket for the lifetime of the call.
export CK_GPU_LAYERS
define LOCAL_MODEL_START
test -f "$${MEANING_GGUF:?set MEANING_GGUF to a local GGUF checkpoint}"; \
  digest() { openssl dgst -sha256 -binary "$$1"; }; \
  server=$$(command -v llama-server.exe); sock="$$work/model.sock"; \
  digest "$$MEANING_GGUF" >"$$work/weights"; digest "$$server" >"$$work/runtime"; \
  native=$$(cygpath -aw "$$sock"); sock=$$native; \
  "$$server" --offline --no-webui --no-context-shift --host "$$native" --alias local-meaning \
    -m "$$(cygpath -aw "$$MEANING_GGUF")" -ngl "$${CK_GPU_LAYERS:-auto}" -np 1 -c 8192 \
    </dev/null >"$$work/server.log" 2>&1 & pid=$$!; \
  model_http() { /c/Windows/System32/curl.exe -qfsS --noproxy '*' --unix-socket "$$native" "$$@"; }; \
  attempts=0; until model_http --max-time 2 http://localhost/health >"$$work/health" 2>/dev/null; do \
    if ! kill -0 "$$pid" 2>/dev/null || test "$$attempts" -ge 1800; then cat "$$work/server.log" >&2; exit 1; fi; \
    attempts=$$((attempts+1)); sleep 0.1; done
endef
define LOCAL_MODEL_CALL
model_http --max-time $(LOCAL_MODEL_TIMEOUT) --max-filesize 1048576 -H 'Content-Type: application/json' \
  --data-binary @- http://localhost/v1/chat/completions <"$$work/request" >"$$work/reply"
endef
endif

define LOCAL_MODEL_CHECK
digest "$$MEANING_GGUF" >"$$work/weights-after"; digest "$$server" >"$$work/runtime-after"; \
	  cmp "$$work/weights" "$$work/weights-after"; cmp "$$work/runtime" "$$work/runtime-after"
endef

define MEANING_WORKSPACE
$(LOCAL_MODEL_WORK); \
  codec() { printf %s "$$1" >"$$work/mode"; \
	    ./ck text translation/meaning-model-codec.ck 3<"$$work/mode" <"$$work/utterance" >"$$work/result" \
	      || { code=$$?; cat "$$work/result" >&2; return "$$code"; }; cat "$$work/result"; }; \
	  cat >"$$work/utterance"; codec source >"$$work/source"; \
	  test "$$(wc -c <"$$work/source")" -le 4096 || { echo 'Input exceeds the 4096-byte local model limit.' >&2; exit 1; }; \
  canonical <"$$work/utterance" >"$$work/canonical-source"; hash "$$work/canonical-source" >"$$work/source-id"
endef

define MEANING_DECODE_REPLY
hash "$$work/request" >"$$work/request-hash"; \
	  wire meaning-words <"$$work/reply" >"$$work/words" || { echo 'Incomplete or invalid local model response.' >&2; exit 1; }; \
	  ./ck text lens/to-canonical.ck lens/all.ck <"$$work/words" >"$$work/suggestions"; \
	  codec propose 4<"$$work/weights" 5<"$$work/runtime" 6<"$$work/reply-hash" 7<"$$work/suggestions" 8<"$$work/reply" 9<"$$work/request-hash"
endef

meaning-read-local: ck
	@$(MEANING_WORKSPACE); \
	  printf translation/prompts.ck >"$$work/prompt-file"; printf %s "MEANING_MODEL_INSTRUCTION" >"$$work/prompt-name"; ./ck text translation/text-of.ck 3<"$$work/prompt-file" 4<"$$work/prompt-name" >"$$work/instruction"; wire meaning-request </dev/null 4<"$$work/instruction" 5<"$$work/source" >"$$work/request"; \
	  wire user-content <"$$work/request" >"$$work/check-source"; cmp "$$work/source" "$$work/check-source"; \
	  $(LOCAL_MODEL_START); $(LOCAL_MODEL_CALL); $(LOCAL_MODEL_CHECK); \
	  hash "$$work/reply" >"$$work/reply-hash"; \
	  if test -n "$${MEANING_EVIDENCE_DIR:-}"; then \
	    mkdir -m 700 "$$MEANING_EVIDENCE_DIR"; \
	    cp "$$work/request" "$$work/reply" "$$work/weights" "$$work/runtime" "$$work/reply-hash" "$$work/source-id" "$$MEANING_EVIDENCE_DIR/"; fi; \
	  $(MEANING_DECODE_REPLY)

# Regenerate the proposal from independently retained provider evidence. A
# selected local receipt is the source of the model and executable digests.
meaning-verify-local: ck
	@$(MEANING_WORKSPACE); \
	  evidence="$${MEANING_EVIDENCE_DIR:?set MEANING_EVIDENCE_DIR to a retained local receipt}"; \
	  test -f "$${MEANING_DOCUMENT:?set MEANING_DOCUMENT to the proposed document}"; \
	  cmp -s "$$work/source-id" "$$evidence/source-id" || { echo "The receipt belongs to a different utterance." >&2; exit 1; }; \
	  cp "$$evidence/request" "$$evidence/reply" "$$evidence/weights" "$$evidence/runtime" "$$evidence/reply-hash" "$$work/"; \
	  wire user-content <"$$work/request" >"$$work/request-source"; \
	  cmp -s "$$work/source" "$$work/request-source" || { echo "The recorded request contains different wording." >&2; exit 1; }; \
	  $(MEANING_DECODE_REPLY) >"$$work/regenerated"; \
	  canonical <"$$MEANING_DOCUMENT" >"$$work/canonical-document"; \
	  cmp -s "$$work/regenerated" "$$work/canonical-document" || { echo "The document differs from the retained model reply." >&2; exit 1; }
