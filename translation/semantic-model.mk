# The local model proposes descriptions. The Form codec binds literal wording
# to the original utterance and records the detached provider evidence.
export MEANING_GGUF MEANING_EVIDENCE_DIR MEANING_DOCUMENT
.PHONY: meaning-read-local meaning-verify-local



define LOCAL_MODEL_WORK
set -eu; $(SAID) umask 077; export LC_ALL=C; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
  trap 'exit 1' HUP INT TERM; \
  hash() { ./ck text translation/digest-stdin.ck <"$$1"; }; \
  wire() { printf %s "$$1" >"$$work/wire-mode"; ./ck text translation/wire-codec.ck 3<"$$work/wire-mode"; }; \
  shared="$${MEANING_SHARED:-$$HOME/Library/Caches/coherence-seed/meaning}"; mkdir -p "$$shared/answers"; \
  bound() { b=0; ls -t "$$1" | while IFS= read -r f; do b=$$((b + $$(wc -c <"$$1/$$f"))); test "$$b" -le "$$2" || rm -f "$$1/$$f"; done; }; \
  digest() { printf %s "$$1" >"$$work/digest-path"; ./ck text translation/digest-path.ck 3<"$$work/digest-path"; }; \
  canonical() { ./ck text lens/to-print.ck form/interchange.ck; }
endef

# The owner chooses the local provider and its weights. Receipt identities are
# digests of the supplied files. The client never controls the peer's lifetime.
export LOCAL_MODEL_SOCKET LOCAL_MODEL_RUNTIME
MEANING_ANSWERS_BYTES ?= 67108864
define LOCAL_MODEL_PEER
sock=$${LOCAL_MODEL_SOCKET:?set LOCAL_MODEL_SOCKET to the local provider socket}; \
  case "$$(uname -s)" in \
    MSYS*|MINGW*|CYGWIN*) client=/c/Windows/System32/curl.exe; sock=$$(cygpath -am "$$sock"); client_path() { cygpath -am "$$1"; };; \
    *) test -S "$$sock" || { echo "No local provider socket at $$sock" >&2; exit 1; }; \
      client=curl; client_path() { printf '%s' "$$1"; };; esac; \
  model_http() { "$$client" -qfsS --noproxy '*' --unix-socket "$$sock" --max-time $(LOCAL_MODEL_TIMEOUT) "$$@"; }
endef

# A local peer declares its mounted artifacts before it receives source text.
# The two hashes are checked against local files independently of its reply.
define LOCAL_MODEL_IDENTITY
model_http --max-filesize 65536 http://localhost/identity >"$$work/identity"; \
  field() { printf '["%s"]' "$$1" >"$$work/field"; ./ck text translation/receipt-at.ck 3<"$$work/field" <"$$work/identity"; }; \
  require_field() { test "$$(field "$$1")" = "$$2" || { echo "Local provider identity differs at $$1" >&2; return 1; }; }; \
  require_field weights_sha256 "$$(./ck text translation/hex-stdin.ck <"$$work/weights")"; \
  require_field runtime_sha256 "$$(./ck text translation/hex-stdin.ck <"$$work/runtime-file")"
endef

# Establish which process owns the selected socket and which model it mapped.
# Record the executable libraries as part of the cached observation.
define LOCAL_MODEL_MAPPINGS
observe_peer() { \
    case "$$(uname -s)" in Linux) \
      inode=$$(awk -v path="$$sock" '$$4=="00010000" && substr($$0,index($$0,$$8))==path {print $$7}' /proc/net/unix); \
      case "$$inode" in ""|*[!0-9]*) return 1;; esac; \
      owner=$$(lsof -nP -U -Fpi 2>/dev/null | awk -v n="$$inode" '/^p/{p=substr($$0,2)} $$0=="i"n{print p}' | sort -u);; \
    *) owner=$$(lsof -nP -t "$$sock" | sort -u);; esac; \
    case "$$owner" in ""|*[!0-9]*) echo 'Expected one owner of the local provider socket' >&2; return 1;; esac; \
    if test -r "/proc/$$owner/maps"; then sed -n 's/^[^/]*\(\/.*\)/\1/p' "/proc/$$owner/maps" >"$$work/mapped"; \
    else lsof -nP -a -p "$$owner" -d txt -Fn | sed -n 's/^n\(\/.*\)/\1/p' >"$$work/mapped"; fi; \
    test "$$(awk 'tolower($$0) ~ /\.gguf$$/' "$$work/mapped" | sort -u)" = "$$(realpath "$$model")" || { echo 'Provider mapped a different GGUF' >&2; return 1; }; \
    if test -e "/proc/$$owner/exe"; then exe=$$(readlink "/proc/$$owner/exe"); else exe=$$(head -n 1 "$$work/mapped"); fi; \
    test "$$(realpath "$$exe")" = "$$(realpath "$$runtime")" || { echo 'Provider runtime is not mapped by the socket owner' >&2; return 1; }; \
    cat "$$work/weights" "$$work/runtime-file"; if test "$$(uname -s)" = Darwin; then sw_vers -buildVersion; fi; \
    awk '/\.bundle$$|\.dylib$$|\.so(\.[0-9]+)*$$/' "$$work/mapped" | sort -u >"$$work/libraries"; \
    while IFS= read -r lib; do if test -f "$$lib"; then digest "$$lib" || return 1; fi; done <"$$work/libraries"; \
  }
endef

define LOCAL_MODEL_ATTACH
$(LOCAL_MODEL_PEER); \
  test -f "$${MEANING_GGUF:?set MEANING_GGUF to the provider checkpoint}"; \
  runtime=$${LOCAL_MODEL_RUNTIME:?set LOCAL_MODEL_RUNTIME to the provider executable}; test -f "$$runtime"; \
  digest "$$MEANING_GGUF" >"$$work/weights"; digest "$$runtime" >"$$work/runtime-file"; cp "$$work/runtime-file" "$$work/runtime"; model=$$MEANING_GGUF; \
  case "$$(uname -s)" in Darwin|Linux) $(LOCAL_MODEL_MAPPINGS); observe_peer >"$$work/identity"; check_peer() { observe_peer >"$$work/after-peer" && cmp "$$work/identity" "$$work/after-peer"; };; \
    *) $(LOCAL_MODEL_IDENTITY); check_peer() { model_http --max-filesize 65536 http://localhost/identity | cmp - "$$work/identity"; };; esac; \
  identity=$$(./ck text translation/hex-digest-stdin.ck <"$$work/identity"); shared="$$shared/$$identity"; mkdir -p "$$shared/answers"
endef

LOCAL_MODEL_TIMEOUT ?= 180

# Read one request directory per line. EOF retires the private session.
.PHONY: resident-infer
export CK_INFER_ORDER CK_INFER_SLOTS RESIDENT_GGUF RESIDENT_MANIFEST
resident-infer: ck
	@set -eu; umask 077; export LC_ALL=C; \
	  slots=$${CK_INFER_SLOTS:-1}; case "$$slots" in 1|2|4|8) ;; *) echo "CK_INFER_SLOTS must be 1, 2, 4 or 8" >&2; exit 1;; esac; \
	  work=$(scratch_dir); transfer=; planner=; worker=; stage=; \
	  trap 'for p in $$transfer $$planner $$worker; do kill "$$p" 2>/dev/null || :; wait "$$p" 2>/dev/null || :; done; if test -n "$$stage"; then rm -rf "$$stage"; fi; rm -rf "$$work"' EXIT; \
	  trap 'exit 1' HUP INT TERM; \
	  if test -n "$${LOCAL_MODEL_SOCKET:-}"; then $(LOCAL_MODEL_PEER); \
	    test -f "$${MEANING_GGUF:?set MEANING_GGUF to the provider checkpoint}"; test -f "$${LOCAL_MODEL_RUNTIME:?set LOCAL_MODEL_RUNTIME to its executable}"; \
	    printf %s "$$MEANING_GGUF" >"$$work/path"; ./ck text translation/digest-path.ck 3<"$$work/path" >"$$work/weights"; \
	    printf %s "$$LOCAL_MODEL_RUNTIME" >"$$work/path"; ./ck text translation/digest-path.ck 3<"$$work/path" >"$$work/runtime-file"; \
	    $(LOCAL_MODEL_IDENTITY); layers=$$(field gpu_layers); case "$$layers" in ""|*[!0-9]*) exit 1;; esac; test "$$layers" -gt 0; \
	  else \
	    : "$${RESIDENT_MANIFEST:?set RESIDENT_MANIFEST to the resident Metal manifest}"; \
	    model=$${RESIDENT_GGUF:-$${MEANING_GGUF:?set RESIDENT_GGUF to the manifest checkpoint}}; \
	    printf %s "$$model" | ./ck run model/resident-gguf.ck >/dev/null; printf %s "$$model" >"$$work/model"; \
	    $(RESIDENT_DEVICE_MASK); \
	    printf %s "$$RESIDENT_LORA" >"$$work/adapter"; printf %s "$$LORA_SAMPLE" >"$$work/sample"; if test -n "$$RESIDENT_LORA$$LORA_SAMPLE"; then \
	      printf %s "$$LORA_SCALE_MILLI" >"$$work/scale"; \
	      ./ck text lora/library.ck <"$$RESIDENT_MANIFEST" >"$$work/given.metallib"; printf %s "$$work/given.metallib" >"$$work/path"; \
	      ./ck text model/library-modules.ck 3<"$$work/path" >"$$work/modules.a"; \
	      ./ck text lora/metal.ck >"$$work/lowrank.metal"; \
	      xcrun -sdk macosx metal -std=macos-metal2.4 -c "$$work/lowrank.metal" -o "$$work/lowrank.air"; \
	      xcrun -sdk macosx metallib "$$work/modules.a" "$$work/lowrank.air" -o "$$work/library.metallib"; \
	      fi; \
	    printf %s "$$work" >"$$work/source"; printf %s "$$work/rows" >"$$work/result"; printf %s "$$slots" >"$$work/slots"; \
	    mkfifo "$$work/go" "$$work/events"; \
	    (export CK_MEMORY_BYTES=$${CK_MEMORY_BYTES:-6442450944}; exec $(MODEL_GUARD) ./ck text model/resident-infer.ck) 5<"$$work/go" >"$$work/events" \
	      3<"$$RESIDENT_MANIFEST" 4<"$$work/model" 6<"$$work/source" 7<"$$work/result" 8<"$$work/slots" & worker=$$!; \
	    exec 7>"$$work/go" 8<"$$work/events"; \
	    event() { IFS= read -r seen <&8 && test "$$seen" = "$$1" || { echo "resident worker: $${seen:-closed} (expected $$1)" >&2; return 1; }; }; event ready; \
	  fi; \
	  start_planner() { $(GPU_QUEUE_BACKEND); mkfifo "$$work/requests" "$$work/orders"; \
	    CK_NO_BOOT=1 serve_plans 3<"$$work/requests" >"$$work/orders" & planner=$$!; \
	    exec 5>"$$work/requests" 6<"$$work/orders"; }; \
	  case "$${CK_INFER_ORDER:-gpu}" in gpu|fifo) ;; *) exit 1;; esac; \
	  echo ready; \
	  while IFS= read -r dir; do \
	    head -c 33 <"$$dir/groups" >"$$work/groups"; \
	    n=$$(wc -c <"$$work/groups"); test "$$n" -ge 1 && test "$$n" -le 32 || exit 1; \
	    expected=; i=1; while test "$$i" -le "$$n"; do \
	      id=$$(printf '%02d' "$$i"); test -s "$$dir/$$id.json"; expected="$$expected $$id"; i=$$((i+1)); done; \
	    if test "$${CK_INFER_ORDER:-gpu}" = fifo || test "$$n" -eq 1; then order=$$expected; \
	    elif test -f "$$work/keys" && cmp -s "$$work/groups" "$$work/keys"; then order=$$previous; \
	    else mv "$$work/groups" "$$work/keys"; \
	      if test -n "$$worker"; then \
	        if test ! -s "$$work/queue.metallib"; then $(GPU_QUEUE_BACKEND); fi; \
	        printf p >&7; IFS= read -r order <&8 || { echo 'resident planner closed before answering' >&2; exit 1; }; \
	      else test -n "$$planner" || start_planner; \
	        printf '%b' "\\0$$(printf '%03o' "$$n")" >&5; cat "$$work/keys" >&5; \
	        IFS= read -r order <&6 || { echo 'GPU planner closed before answering' >&2; exit 1; }; fi; previous=$$order; fi; \
	    test "$$(printf '%s\n' $$order | sort)" = "$$(printf '%s\n' $$expected)" || { echo "invalid GPU permutation" >&2; exit 1; }; \
	    test ! -e "$$dir/replies"; echo "order $$order"; \
	    stage=$$(mktemp -d "$$dir/.resident.XXXXXXXX"); \
	    if test -n "$$worker"; then \
	      printf %s "$$dir" >"$$work/directory"; printf %s $$order >"$$work/order"; \
	      printf x >&7; event done; \
	      { for id in $$order; do IFS= read -r reply; printf '%s\n' "$$reply" >"$$stage/$$id.json"; done; \
	        if IFS= read -r extra; then echo 'unexpected resident reply' >&2; exit 1; fi; } <"$$work/rows"; \
	    else input=$$(client_path "$$dir"); output=$$(client_path "$$stage"); set --; \
	    for id in $$order; do \
	      if test "$$#" -gt 0; then set -- "$$@" --next; fi; \
	      set -- "$$@" -fsS --noproxy '*' --unix-socket "$$sock" --max-time $(LOCAL_MODEL_TIMEOUT) --max-filesize 1048576 \
	        -H 'Content-Type: application/json' --data-binary "@$$input/$$id.json" --output "$$output/$$id.json" http://localhost/completion; \
	    done; \
	    "$$client" -q --fail-early --parallel --parallel-immediate --parallel-max "$$slots" "$$@" & transfer=$$!; \
	    wait "$$transfer"; transfer=; model_http --max-filesize 65536 http://localhost/identity | cmp - "$$work/identity"; fi; \
	    if test -n "$(TURN)"; then $(TURN) "$$dir" sh -c 'test ! -e "$$2" && mv "$$1" "$$2"' sh "$$stage" "$$dir/replies"; \
	    else test ! -e "$$dir/replies" && mv -T "$$stage" "$$dir/replies" || exit 1; fi; \
	    stage=; echo "done $$dir"; \
	  done; if test -n "$$planner"; then exec 5>&-; wait "$$planner"; planner=; exec 6<&-; fi; \
	  if test -n "$$worker"; then exec 7>&-; wait "$$worker"; worker=; exec 8<&-; fi

define LOCAL_MODEL_CALL
asked="$$shared/answers/$$(./ck text translation/answer-key.ck 3<"$$work/weights" 4<"$$work/runtime" 5<"$$work/request")"; \
	  if test -s "$$asked"; then cp "$$asked" "$$work/reply"; touch "$$asked"; else \
	    model_http --max-filesize 1048576 \
	      -H 'Content-Type: application/json' --data-binary @- http://localhost/v1/chat/completions <"$$work/request" >"$$work/reply"; \
	    check_peer; cp "$$work/reply" "$$asked.$$$$" && mv "$$asked.$$$$" "$$asked"; bound "$$shared/answers" $(MEANING_ANSWERS_BYTES); fi
endef

define LOCAL_MODEL_CHECK
digest "$$MEANING_GGUF" >"$$work/weights-after"; digest "$$runtime" >"$$work/runtime-after"; \
	  cmp "$$work/weights" "$$work/weights-after"; cmp "$$work/runtime" "$$work/runtime-after"; check_peer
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
	  $(LOCAL_MODEL_ATTACH); $(LOCAL_MODEL_CALL); $(LOCAL_MODEL_CHECK); \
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
