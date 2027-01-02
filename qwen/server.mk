# Resident Qwen and DeepSeek on the seed's Metal backend.
# Stream through Form's file id. A missing or changing file must never publish an empty pin.
model_digest = printf %s "$(1)" | CK_NO_BOOT=1 CK_IMAGES= CK_DIGESTS= ./ck text translation/hex-digest-path.ck 3<&0
QWEN_CACHE ?= $(HOME)/Library/Caches/coherence-seed/qwen
MODEL_LESSONS_DIR ?= $(QWEN_CACHE)
export MODEL_LESSONS_DIR
QWEN_MODELS ?= $(HOME)/models/qwen38-27b
QWEN_DIR ?= $(QWEN_CACHE)/spool
QWEN_CONFIG ?= {"go":1,"models":["qwen38-q4"]}
DEEPSEEK_GGUF ?= $(HOME)/models/ds4-engine/gguf/DeepSeek-V4-Flash-IQ2XXS-w2Q2K-AProjQ8-SExpQ8-OutQ8-chat-v2-imatrix.gguf
LORA_SCALE_MILLI ?= 1000
export LORA_SAMPLE LORA_TRIAL
export QWEN_LORA DEEPSEEK_LORA RESIDENT_LORA LORA_SCALE_MILLI DEEPSEEK_GGUF
export QWEN_MODELS QWEN_CACHE QWEN_DIR QWEN_CONFIG
# The native sampler stays runnable while a Metal submission blocks.
MODEL_GUARD = /bin/sh -c 'worker=$$$$; monitor() (unset CK_FB CK_MEMORY_BYTES; printf "%s" "$$1" | CK_NO_BOOT=1 CK_IMAGES= ./ck text model/watch.ck >&2); monitor 0 || exit 1; (monitor "$$worker" || { echo "memory guard stopped worker $$worker" >&2; kill -TERM "$$worker" 2>/dev/null || :; }) & exec "$$@"' model-guard
QWEN_CK = CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=4294967296 ./ck text

.PHONY: qwen-build qwen-serve qwen-ask qwen-stop qwen-status qwen-workers
.PHONY: deepseek-serve deepseek-ask deepseek-stop
deepseek-serve: QWEN_CONFIG = {"go":1,"models":["ds41flash"]}
deepseek-serve: qwen-serve
deepseek-ask: qwen-ask
deepseek-stop: qwen-stop
qwen-build: .ck-qwen/native.metallib .ck-qwen/deep.metallib
.ck-qwen/deep.metallib: deepseek/metal.ck
.ck-qwen/native.metallib: model/packed-metal.ck qwen/metal.ck

.ck-qwen/native.metallib .ck-qwen/deep.metallib: ck lora/metal.ck lora/backward.ck qwen/server.mk
	@set -eu; umask 077; test "$$(uname -sm)" = "Darwin arm64"; mkdir -p .ck-qwen; \
	  tmp=$$(mktemp -d .ck-qwen/build.XXXXXXXX); trap 'rm -rf "$$tmp"' EXIT; \
	  for part in $(filter-out lora/metal.ck lora/backward.ck,$(filter %.ck,$^)); do $(QWEN_CK) $$part; echo; done >"$$tmp/native.metal"; \
	  $(QWEN_CK) lora/metal.ck >>"$$tmp/native.metal"; \
	  $(QWEN_CK) lora/backward.ck >>"$$tmp/native.metal"; \
	  xcrun -sdk macosx metal -std=macos-metal2.4 -c "$$tmp/native.metal" -o "$$tmp/native.air"; \
	  xcrun -sdk macosx metallib "$$tmp/native.air" -o "$$tmp/native.metallib"; mv "$$tmp/native.metallib" $@

qwen-serve: qwen-build
	@set -eu; umask 077; for path in "$$QWEN_CACHE" "$$QWEN_DIR" "$$QWEN_MODELS"; do \
	    case "$$path" in /*) ;; *) echo 'Qwen paths must be absolute.' >&2; exit 1;; esac; done; \
	  mkdir -p "$$QWEN_CACHE" "$$QWEN_DIR"; \
	  models=$$(printf %s "$$QWEN_CONFIG" | $(QWEN_CK) qwen/config.ck) || { echo "$$models" >&2; exit 1; }; \
	  set -- $(MAKE) -s qwen-workers; \
	  case " $$models " in *" ds4flash "*|*" ds41flash "*) \
	    mkdir -p "$$HOME/Library/Caches/coherence-seed"; \
	    set -- lockf -k -t 0 "$$HOME/Library/Caches/coherence-seed/deepseek.lock" "$$@";; esac; \
	  exec lockf -k -t 0 "$$QWEN_CACHE/resident.lock" "$$@"

qwen-workers: ck
	@set -eu; umask 077; d="$$QWEN_DIR"; \
	  models=$$(printf %s "$$QWEN_CONFIG" | $(QWEN_CK) qwen/config.ck) || { echo "$$models" >&2; exit 1; }; \
	  banks=; pids=; cleanup() { for pid in $$pids; do kill "$$pid" 2>/dev/null || :; done; \
	    for m in $$models; do rm -f "$$d/$$m.ready" "$$d/$$m.in" "$$d/$$m.pid"; done; rm -f "$$d/default"; if test -n "$$banks"; then rm -rf "$$banks"; fi; }; \
	  trap cleanup EXIT; trap 'exit 1' HUP INT TERM; \
	  printf %s "$$d" >"$$d/root"; set -- $$models; printf %s "$$1" >"$$d/default"; \
	  for m in $$models; do \
	    rm -f "$$d/$$m.in" "$$d/$$m.ready"; mkfifo "$$d/$$m.in"; printf %s "$$m" >"$$d/$$m.name"; \
	    if test "$$m" = ds41flash; then \
	      test -z "$$DEEPSEEK_LORA$$LORA_SAMPLE$$LORA_TRIAL" || { echo "1214 supports base inference only" >&2; exit 1; }; \
	      $(MAKE) -s deepseek-1214-shards $(DS41_LIB); \
	      printf %s "$$DS41_DIR" >"$$d/$$m.dir"; printf %s "$$DS41_DIR"/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-00001-of-00005.gguf >"$$d/$$m.path"; \
	      printf %s '{"resident":1,"observe":$(if $(DS41_FB),1,0)}' >"$$d/$$m.mode"; \
	      banks=$$(mktemp -d); printf %s "$$DS41_STATE" >"$$banks/state"; mkfile -n 8g "$$banks/cache"; printf %s "$$banks/cache" >"$$banks/path"; \
	      $(if $(DS41_FB),CK_FB="$$DS41_FB") CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=6442450944 $(MODEL_GUARD) ./ck text deepseek/run41.ck \
	        3<"$$d/$$m.dir" 4<"$$d/$$m.path" 5<$(DS41_LIB) 6<>"$$d/$$m.in" 7<"$$d/root" 8<"$$banks/path" 9<"$$banks/state" <"$$d/$$m.mode" & pid=$$!; \
	    else \
	    family=native; adapter="$$QWEN_LORA"; case "$$m" in \
	    qwen38-q4) layout=qwen/layout4.ck; file=Qwen3.8-27B-Q4_K_M.gguf; hash=14dd37b54fb4ac3240dde91549a6ac20ed00cf2716d6c542553f40662ead55b3;; \
	    qwen38-q8) layout=qwen/layout8.ck; file=Qwen3.8-27B-Q8_0.gguf; hash=a680f44a06920e5d689774823782006aa3acc8db95750323373b24139b67e348;; \
	    ds4flash) layout=deepseek/layout.ck; family=deep; file="$$DEEPSEEK_GGUF"; hash=efc7ed607ff27076e3e501fc3fefefa33c0ed8cf1eff483a2b7fdc0c2e616668;; esac; \
	    if test "$$family" = deep; then weights="$$file"; adapter="$$DEEPSEEK_LORA"; else weights="$$QWEN_MODELS/$$file"; fi; \
	    printf %s "$$LORA_SAMPLE" >"$$d/$$m.sample"; \
	    printf %s "$$adapter" >"$$d/$$m.adapter"; printf %s "$$LORA_SCALE_MILLI" >"$$d/$$m.scale"; \
	    printf %s "$$weights" >"$$d/$$m.path"; \
	    key=$$(stat -f '%d-%i-%z-%m-%c' "$$weights"); pin="$$QWEN_CACHE/$$hash.pin"; \
	    if test ! -f "$$pin" || test "$$(cat "$$pin")" != "$$key"; then \
	      echo "Checking $$file against its tensor layout" >&2; digest=$$($(call model_digest,$$weights)); \
	      test "$$digest" = "$$hash" || { echo "Wrong GGUF for $$m" >&2; exit 1; }; printf %s "$$key" >"$$pin"; fi; \
	    if test "$$LORA_TRIAL" = backprop; then \
	      case "$$family" in native) printf qwen;; deep) printf deep;; esac >"$$d/family"; \
	      $(QWEN_CK) lora/reverse.ck 3<"$$d/config" 4<"$$d/$$m.path" 5<".ck-qwen/$$family.metallib" 6<"$$d/family" 7<"$$layout" 8<"$$d/dest"; continue; \
	    fi; \
	    if test "$$LORA_TRIAL" = yes; then \
	      $(MODEL_GUARD) env $(QWEN_CK) qwen/server.ck 3<"$$layout" 4<"$$d/$$m.path" 5<".ck-qwen/$$family.metallib" 6<"$$d/stream" 7<"$$d/root" 8<"$$d/$$m.name"; continue; \
	    fi; \
	    mkdir -p "$$MODEL_LESSONS_DIR"; printf %s "$$MODEL_LESSONS_DIR/$$m-lessons.json" >"$$d/$$m.state"; \
	    $(MODEL_GUARD) env $(QWEN_CK) qwen/server.ck 3<"$$layout" 4<"$$d/$$m.path" 5<".ck-qwen/$$family.metallib" \
	      6<>"$$d/$$m.in" 7<"$$d/root" 8<"$$d/$$m.name" 9<"$$d/$$m.state" & pid=$$!; \
	    fi; pids="$$pids $$pid"; echo "$$pid" >"$$d/$$m.pid"; \
	    if test -s "$$d/learning-bench"; then wait "$$pid"; pids=; echo; continue; fi; \
	    until test -s "$$d/$$m.ready"; do kill -0 "$$pid" || exit 1; sleep .1; done; echo "$$m ready ($$pid)" >&2; \
	  done; for pid in $$pids; do wait "$$pid"; done; pids=

qwen-ask: ck
	@set -eu; umask 077; d="$$QWEN_DIR"; \
	  fail() { printf '{"status":"%s","reason":"%s","text":""}\n' "$$1" "$$2"; exit 1; }; \
	  test -s "$$d/default" || fail unserved "no server"; \
	  dir=$$(mktemp -d "$$d/XXXXXXXXXXXX"); tag=$$(basename "$$dir"); trap 'rm -rf "$$dir"' EXIT; \
	  cat >"$$dir/request"; args=$$($(QWEN_CK) qwen/request.ck 3<"$$d/default" <"$$dir/request") || fail refused "invalid request"; \
	  set -- $$args; m=$$1; limit=$$2; test "$$m" != unknown || fail refused "unknown model"; \
	  test -s "$$d/$$m.ready" && test -p "$$d/$$m.in" || fail unserved "model unavailable"; \
	  pid=$$(cat "$$d/$$m.pid"); trap - EXIT; printf %s "$$tag" 9<>"$$d/$$m.in" >&9; \
	  elapsed=0; while ! test -s "$$dir/reply"; do kill -0 "$$pid" 2>/dev/null || { rm -rf "$$dir"; fail unserved "worker exited"; }; \
	    if test "$$limit" -gt 0 && test "$$elapsed" -ge "$$limit"; then fail unserved "wait expired"; fi; \
	    sleep .025; elapsed=$$((elapsed+25)); done; \
	  trap 'rm -rf "$$dir"' EXIT; cat "$$dir/reply"; echo; $(QWEN_CK) qwen/served.ck <"$$dir/reply" >/dev/null

qwen-status:
	@set -eu; d="$$QWEN_DIR"; test -s "$$d/default"; sep=; printf '{"models":['; \
	  for m in qwen38-q4 qwen38-q8 ds4flash ds41flash; do if test -s "$$d/$$m.ready" && kill -0 "$$(cat "$$d/$$m.pid")" 2>/dev/null; then \
	    printf '%s"%s"' "$$sep" "$$m"; sep=,; fi; done; echo ']}'

qwen-stop:
	@set -eu; d="$$QWEN_DIR"; test -s "$$d/default"; for m in qwen38-q4 qwen38-q8 ds4flash ds41flash; do \
	  if test -p "$$d/$$m.in"; then rm -f "$$d/$$m.ready"; printf 000000000000 9<>"$$d/$$m.in" >&9; fi; done

# The chat framing (qwen/framing.ck) is the one the weights' own template writes, and only greedy requests pass (qwen/greedy.ck).
# It reads the vocabulary and the template of the checkpoint and runs no inference, so it needs no server and no free GPU.
.PHONY: qwen-check
qwen-check: ck
	@set -eu; umask 077; d=.ck-qwen; mkdir -p $$d; printf %s "$$QWEN_MODELS/Qwen3.8-27B-Q4_K_M.gguf" >$$d/framing.path; \
	  $(QWEN_CK) ground/qwen-framing.ck 3<$$d/framing.path </dev/null >$$d/framing.found || \
	    { sed 's/^[a-z]* //' $$d/framing.found | ./ck text lens/show-canonical.ck lens/all.ck >&2; exit 1; }; cat $$d/framing.found; echo

.PHONY: lora-verify
lora-verify: qwen-build
	@set -eu; umask 077; tmp=$$(mktemp -d .ck-qwen/verify.XXXXXXXX); trap 'rm -rf "$$tmp"' EXIT; \
	  printf %s "$$tmp/example.safetensors" >"$$tmp/path"; \
	  printf %s "$$tmp" >"$$tmp/root"; $(QWEN_CK) lora/verify.ck 3<"$$tmp/path" 4<.ck-qwen/native.metallib 5<"$$tmp/root"; \
	  printf '{"target":"test","teacher":"%s/teacher"}' "$$tmp" >"$$tmp/fit"; \
	  printf '{"target":"test","base":"%s/base","adapter":"%s/ad"}' "$$tmp" "$$tmp" >"$$tmp/fold"; \
	  printf 0 >"$$tmp/tile"; printf %s "$$tmp/done" >"$$tmp/end"; \
	  trial() { printf %s "$$tmp/$$1" >"$$tmp/config"; printf %s "$$2" >"$$tmp/mode"; \
	    $(QWEN_CK) lora/train.ck 3<"$$tmp/config" 4<.ck-qwen/native.metallib 5<lora/example.ck 6<"$$tmp/mode" 7<"$$tmp/tile" 8<"$$tmp/end"; }; \
	  trial fit lora-train >"$$tmp/ad"; trial fold lora-merge >"$$tmp/merged"; cmp "$$tmp/expected" "$$tmp/merged"; \
	  printf '{"target":"test","teacher":"%s/teacher","anchor":"%s/anchor"}' "$$tmp" "$$tmp" >"$$tmp/fit"; \
	  trial fit lora-train >"$$tmp/ad"; trial fold lora-merge >"$$tmp/merged"; $(QWEN_CK) lora/check-fold.ck <"$$tmp/merged"

# The host owns sample paths, training labels and validation cases.
LORA_FAMILY ?= qwen
LORA_MODEL ?= qwen38-q4
export LORA_CONFIG LORA_OUTPUT LORA_CASES LORA_CANDIDATE LORA_MODEL LORA_FAMILY
.PHONY: lora-train lora-merge lora-review
lora-train lora-merge: qwen-build
	@set -eu; umask 077; : "$${LORA_CONFIG:?set LORA_CONFIG}" "$${LORA_OUTPUT:?set a new LORA_OUTPUT path}"; \
	  case "$$LORA_FAMILY" in deep|llama|qwen) ;; *) exit 1;; esac; \
	  tmp=$$(mktemp -d "$$LORA_OUTPUT.XXXXXXXX"); trap 'rm -rf "$$tmp"' EXIT; \
	  family=native; if test "$$LORA_FAMILY" = deep; then family=deep; fi; printf %s "$$LORA_FAMILY" >"$$tmp/family"; \
	  printf %s "$$LORA_CONFIG" >"$$tmp/config"; printf %s "$@" >"$$tmp/mode"; \
	  printf %s "$$tmp/done" >"$$tmp/end"; i=0; while :; do \
	    printf %s "$$i" >"$$tmp/tile"; \
	    $(QWEN_CK) lora/train.ck 3<"$$tmp/config" 4<.ck-qwen/$$family.metallib 5<"lora/$$LORA_FAMILY.ck" 6<"$$tmp/mode" 7<"$$tmp/tile" 8<"$$tmp/end" 9<"$$tmp/family" >"$$tmp/block" || { head -c 320 "$$tmp/block" >&2; exit 1; }; \
	    test -s "$$tmp/block"; cat "$$tmp/block" >>"$$tmp/result"; \
	    if test "$@" = lora-train || test -s "$$tmp/done"; then break; fi; i=$$((i+1)); \
	  done; \
	  test -s "$$tmp/result"; test ! -e "$$LORA_OUTPUT"; ln "$$tmp/result" "$$LORA_OUTPUT"

lora-review: qwen-build
	@set -eu; umask 077; : "$${LORA_CANDIDATE:?set LORA_CANDIDATE}" "$${LORA_CASES:?set LORA_CASES}"; \
	  case "$$LORA_MODEL" in qwen38-q4|qwen38-q8|ds4flash|llama) ;; *) exit 1;; esac; \
	  tmp=$$(mktemp -d "$$PWD/.ck-qwen/review.XXXXXXXX"); trap 'rm -rf "$$tmp"' EXIT; \
	  cp "$$LORA_CANDIDATE" "$$tmp/candidate"; cp "$$LORA_CASES" "$$tmp/cases"; printf %s "$$tmp" >"$$tmp/root"; \
	  for pass in before after; do \
	    dir="$$tmp/$$pass"; mkdir "$$dir"; printf %s "$$dir" >"$$dir/dir"; \
	    i=1; while test $$i -le 32; do mkdir "$$dir/$$(printf '%012d' $$i)"; i=$$((i+1)); done; \
	    $(QWEN_CK) lora/cases.ck 3<"$$dir/dir" <"$$tmp/cases" >"$$dir/groups" || { cat "$$dir/groups" >&2; exit 1; }; \
	    adapter=; if test "$$pass" = after; then adapter="$$tmp/candidate"; fi; \
	    if test "$$LORA_MODEL" = llama; then \
	      printf '%s\n' "$$dir" | $(MAKE) -s resident-infer LORA_SAMPLE= RESIDENT_LORA="$$adapter" CK_INFER_ORDER=fifo >&2; \
	    else \
	      $(MAKE) -s qwen-serve LORA_SAMPLE= QWEN_CONFIG="{\"go\":1,\"models\":[\"$$LORA_MODEL\"]}" QWEN_DIR="$$dir" QWEN_LORA="$$adapter" DEEPSEEK_LORA="$$adapter" LORA_TRIAL=yes >&2; \
	    fi; \
	  done; printf %s "$$LORA_MODEL" >"$$tmp/model"; \
	  printf %s "$$LORA_SCALE_MILLI" >"$$tmp/scale"; digest=$$($(call model_digest,$$tmp/candidate)); printf %s "$$digest" >"$$tmp/hash"; \
	  $(QWEN_CK) lora/review.ck 3<"$$tmp/root" 4<"$$tmp/model" 5<"$$tmp/scale" 6<"$$tmp/hash" <"$$tmp/cases" >"$$tmp/report" || { cat "$$tmp/report" >&2; exit 1; }; \
	  cat "$$tmp/report"; echo; $(QWEN_CK) lora/verdict.ck <"$$tmp/report"

.PHONY: lora-rewrite
export LORA_MATRIX
lora-rewrite: qwen-build
	@set -eu; umask 077; : "$${LORA_CONFIG:?set LORA_CONFIG}" "$${LORA_OUTPUT:?set LORA_OUTPUT}" "$${LORA_MATRIX:?set LORA_MATRIX}"; \
	  case "$$LORA_FAMILY" in deep) family=deep;; qwen|llama) family=native;; *) exit 1;; esac; \
	  test ! -e "$$LORA_OUTPUT"; tmp=$$(mktemp -d "$$LORA_OUTPUT.XXXXXXXX"); trap 'rm -rf "$$tmp"' EXIT; \
	  printf %s "$$LORA_CONFIG" >"$$tmp/config"; printf %s "$$tmp" >"$$tmp/work"; \
	  printf %s "$$LORA_MATRIX" >"$$tmp/matrix"; printf %s "$$LORA_FAMILY" >"$$tmp/family"; \
	  i=0; while test ! -s "$$tmp/done"; do printf %s "$$i" >"$$tmp/start"; \
	    $(QWEN_CK) lora/rewrite.ck 3<"$$tmp/config" 4<.ck-qwen/$$family.metallib 5<"lora/$$LORA_FAMILY.ck" \
	      6<"$$tmp/work" 7<"$$tmp/matrix" 8<"$$tmp/start" 9<"$$tmp/family"; i=$$((i+512)); done; \
	  test -s "$$tmp/changed" || { echo "No change survived quantization" >&2; exit 1; }; \
	  ln "$$tmp/checkpoint" "$$LORA_OUTPUT"

.PHONY: lora-backprop lora-adopt
lora-backprop: qwen-build
	@set -eu; umask 077; : "$${LORA_CONFIG:?set LORA_CONFIG}" "$${LORA_OUTPUT:?set LORA_OUTPUT}"; \
	  test ! -e "$$LORA_OUTPUT"; tmp=$$(mktemp -d "$$LORA_OUTPUT.XXXXXXXX"); trap 'rm -rf "$$tmp"' EXIT; \
	  tmp=$$(cd "$$tmp" && pwd); printf %s "$$LORA_CONFIG" >"$$tmp/config"; printf %s "$$tmp/adapter.safetensors" >"$$tmp/dest"; \
	  case "$$LORA_MODEL" in \
	    llama) printf %s "$${RESIDENT_GGUF:?set RESIDENT_GGUF}" >"$$tmp/path"; printf llama >"$$tmp/family"; \
	      $(QWEN_CK) lora/reverse.ck 3<"$$tmp/config" 4<"$$tmp/path" 5<.ck-qwen/native.metallib 6<"$$tmp/family" 7<"$${RESIDENT_MANIFEST:?set RESIDENT_MANIFEST}" 8<"$$tmp/dest";; \
	    qwen38-q4|qwen38-q8|ds4flash) $(MAKE) -s qwen-serve QWEN_CONFIG="{\"go\":1,\"models\":[\"$$LORA_MODEL\"]}" QWEN_DIR="$$tmp" LORA_TRIAL=backprop;; \
	    *) echo "no reverse graph for $$LORA_MODEL" >&2; exit 1;; esac; \
	  test -s "$$tmp/adapter.safetensors"; ln "$$tmp/adapter.safetensors" "$$LORA_OUTPUT"; echo

# Publish only the exact file that was reviewed, under a new, caller-chosen name.
lora-adopt: qwen-build
	@set -eu; umask 077; : "$${LORA_OUTPUT:?set a new LORA_OUTPUT profile directory}"; \
	  test ! -e "$$LORA_OUTPUT"; tmp=$$(mktemp -d "$$LORA_OUTPUT.XXXXXXXX"); trap 'rm -rf "$$tmp"' EXIT; \
	  cp "$${LORA_CANDIDATE:?set LORA_CANDIDATE}" "$$tmp/adapter.safetensors"; \
	  cp "$${LORA_CASES:?set independent LORA_CASES}" "$$tmp/cases.json"; \
	  $(MAKE) -s lora-review LORA_CANDIDATE="$$tmp/adapter.safetensors" LORA_CASES="$$tmp/cases.json" >"$$tmp/review.json" || { cat "$$tmp/review.json" >&2; exit 1; }; \
	  cat "$$tmp/review.json"; mv -n "$$tmp" "$$LORA_OUTPUT"; test ! -d "$$tmp"

# V4.1 is split across five GGUFs. Hold the user-wide lock during inference.
DS41_DIR ?= $(HOME)/models/ds41-1214
DS41_STATE ?= $(HOME)/Library/Caches/coherence-seed/ds41-1214-graph-v1.json
export DS41_DIR DS41_STATE
DS41_LIB = .ck-qwen/flash41.metallib
DS41_LOCK = $(HOME)/Library/Caches/coherence-seed/deepseek.lock
.PHONY: deepseek-1214 deepseek-1214-check deepseek-1214-bench deepseek-1214-shards
$(DS41_LIB): ck deepseek/metal.ck deepseek/flash41.ck qwen/server.mk
	@set -eu; umask 077; mkdir -p .ck-qwen; tmp=$$(mktemp -d .ck-qwen/build.XXXXXXXX); trap 'rm -rf "$$tmp"' EXIT; \
	  for src in $(filter %.ck,$^); do $(QWEN_CK) "$$src"; echo; done >"$$tmp/flash.metal"; \
	  xcrun -sdk macosx metal -std=macos-metal2.4 -fno-fast-math -c "$$tmp/flash.metal" -o "$$tmp/flash.air"; \
	  xcrun -sdk macosx metallib "$$tmp/flash.air" -o "$$tmp/flash.lib"; mv "$$tmp/flash.lib" $@

deepseek-1214-shards: ck
	@set -eu; umask 077; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	  cache="$$HOME/Library/Caches/coherence-seed"; mkdir -p "$$cache"; \
	  $(QWEN_CK) deepseek/files41.ck >"$$tmp/manifest"; n=0; \
	  while read -r name size hash; do \
	    file="$$DS41_DIR/$$name"; test -f "$$file" || { echo "Awaiting $$file" >&2; exit 1; }; \
	    test "$$(stat -f %z "$$file")" = "$$size" || { echo "Wrong size for $$name" >&2; exit 1; }; \
	    key=$$(stat -f '%d-%i-%z-%m-%c' "$$file"); pin="$$cache/$$hash.pin"; \
	    if test ! -f "$$pin" || test "$$(cat "$$pin")" != "$$key"; then \
	      digest=$$($(call model_digest,$$file)); \
	      test "$$digest" = "$$hash" || { echo "Wrong digest for $$name" >&2; exit 1; }; \
	      test "$$(stat -f '%d-%i-%z-%m-%c' "$$file")" = "$$key"; printf %s "$$key" >"$$pin"; \
	    fi; n=$$((n+1)); \
	  done <"$$tmp/manifest"; test $$n -eq 5

deepseek-1214: $(DS41_LIB) deepseek-1214-shards
	@set -eu; umask 077; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	  printf %s "$$DS41_DIR" >"$$tmp/root"; printf %s "$$DS41_DIR"/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-00001-of-00005.gguf >"$$tmp/meta"; \
	  printf %s "$$DS41_STATE" >"$$tmp/state"; mkfile -n 8g "$$tmp/cache"; printf %s "$$tmp/cache" >"$$tmp/path"; \
	  $(if $(DS41_FB),CK_FB="$$DS41_FB") CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=6442450944 lockf -k -t 0 "$(DS41_LOCK)" $(MODEL_GUARD) ./ck text deepseek/run41.ck \
	    3<"$$tmp/root" 4<"$$tmp/meta" 5<$(DS41_LIB) 8<"$$tmp/path" 9<"$$tmp/state"; echo

deepseek-1214-check: $(DS41_LIB) deepseek-1214-shards
	@set -eu; umask 077; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	  $(QWEN_CK) deepseek/verify-index41.ck 4<$(DS41_LIB); echo; \
	  for i in 1 2 3 4; do shard=$$((i+1)); \
	    printf %s "$$DS41_DIR"/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-0000$$shard-of-00005.gguf >"$$tmp/file"; \
	    echo "$$i" | $(QWEN_CK) deepseek/check41.ck 4<"$$tmp/file"; echo; done; \
	  echo 1 >"$$tmp/mode"; printf %s "$$tmp" >"$$tmp/root"; \
	  for t in 14 13 16 19 20 8 30 0; do \
	    case $$t in 13|16) shard=3;; 20) shard=5;; *) shard=2;; esac; \
	    printf %s "$$DS41_DIR"/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-0000$$shard-of-00005.gguf >"$$tmp/file"; \
	    echo "$$t" | $(QWEN_CK) deepseek/bench41.ck 3<"$$tmp/file" 4<$(DS41_LIB) 5<"$$tmp/mode" 6<"$$tmp/root"; echo; \
	    result=$$($(call model_digest,$$tmp/matrix)); \
	    test "$$result" = "$$(cat "$$tmp/expected")" || { echo "Decoder mismatch for $$t" >&2; exit 1; }; \
	  done

deepseek-1214-bench: deepseek-1214-check
	@CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=6442450944 ./ck text deepseek/bandwidth41.ck 4<$(DS41_LIB) && echo
	@printf '%s\n' '{"head_only":1}' | $(MAKE) -s deepseek-1214
	@printf '%s\n' '{"prompt":"The capital of France is","max_tokens":6}' | $(MAKE) -s deepseek-1214

.PHONY: deepseek-1214-prefix-bench
deepseek-1214-prefix-bench:
	@printf '%s\n' '{"verify_prefix":1}' | $(MAKE) -s deepseek-1214

.PHONY: deepseek-1214-action-bench
deepseek-1214-action-bench:
	@printf '%s\n' '{"verify_actions":1}' | $(MAKE) -s deepseek-1214

.PHONY: deepseek-1214-auto-bench
deepseek-1214-auto-bench:
	@printf '%s\n' '{"verify_auto":1}' | $(MAKE) -s deepseek-1214

.PHONY: deepseek-1214-chain-bench
deepseek-1214-chain-bench:
	@printf '%s\n' '{"verify_chain":1}' | $(MAKE) -s deepseek-1214

.PHONY: deepseek-1214-watch
deepseek-1214-watch: ck
	@set -eu; : "$${DS41_FB:?supply the worker framebuffer name}"; \
	  case "$${DS41_AXIS:-}" in \
	    attention|experts|retrieval|computed) case "$${DS41_POLICY:-}" in \
	      a|b|auto) query="(note (tuple \"ds41.override\" \"$$DS41_AXIS\") \"$$DS41_POLICY\")";; \
	      *) echo "expected a, b or auto" >&2; exit 1;; esac;; \
	    '') case "$${DS41_POLICY:-}" in \
	    '') query='(tuple (held "ds41.live") (held "ds41.last") (held "ds41.graph") (held "ds41.expert-ids") (held "ds41.context") (held "ds41.recommend"))';; \
	    auto|single|recent|longest) query="(note \"ds41.policy\" \"$$DS41_POLICY\")";; \
	    *) echo "expected auto, single, recent or longest" >&2; exit 1;; esac;; \
	    *) echo "unknown DS41_AXIS" >&2; exit 1;; \
	  esac; printf '%s\n%s\n' "$$DS41_FB" "$$query" | ./ck text region/ask.ck region/all.ck

.PHONY: deepseek-1214-draft-bench
deepseek-1214-draft-bench:
	@printf '%s\n' '{"verify_drafts":1}' | $(MAKE) -s deepseek-1214

.PHONY: deepseek-1214-graph-bench
deepseek-1214-graph-bench:
	@printf '%s\n' '{"verify_graph":1}' | $(MAKE) -s deepseek-1214

.PHONY: deepseek-1214-replay model-replay
LOCAL_REPLAY_MODEL ?= ds41flash
deepseek-1214-replay: LOCAL_REPLAY_MODEL = ds41flash
deepseek-1214-replay model-replay: ck
	@set -eu; umask 077; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	  state="$$MODEL_LESSONS_DIR/$(LOCAL_REPLAY_MODEL)-lessons.json"; \
	  case "$(LOCAL_REPLAY_MODEL)" in \
	    ds41flash) state="$$DS41_STATE"; meta="$$DS41_DIR"/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-00001-of-00005.gguf;; \
	    llama-q4) meta="$${RESIDENT_GGUF:?set RESIDENT_GGUF to the matching checkpoint}";; \
	    qwen38-q4) meta="$$QWEN_MODELS/Qwen3.8-27B-Q4_K_M.gguf";; \
	    qwen38-q8) meta="$$QWEN_MODELS/Qwen3.8-27B-Q8_0.gguf";; \
	    *) echo "Unknown replay model" >&2; exit 1;; esac; \
	  printf %s "$$state" >"$$tmp/state"; printf %s "$$meta" >"$$tmp/meta"; \
	  CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=268435456 ./ck text deepseek/replay41.ck 4<"$$tmp/meta" 9<"$$tmp/state" >"$$tmp/result"; \
	  cat "$$tmp/result"; echo; if grep -q '^{"error":' "$$tmp/result"; then exit 1; fi

.PHONY: deepseek-1214-learning-bench
deepseek-1214-learning-bench:
	@printf '%s\n' '{"verify_learning":1}' | $(MAKE) -s deepseek-1214

.PHONY: llama-learn llama-learning-bench
llama-learn: ck
	@set -eu; umask 077; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	  test -f "$${RESIDENT_MANIFEST:?set RESIDENT_MANIFEST to the Llama Q4 Metal image}"; \
	  test -f "$${RESIDENT_GGUF:?set RESIDENT_GGUF to its matching checkpoint}"; \
	  mkdir -p "$$MODEL_LESSONS_DIR"; printf %s "$$MODEL_LESSONS_DIR/llama-q4-lessons.json" >"$$tmp/state"; \
	  printf %s "$$RESIDENT_GGUF" >"$$tmp/model"; printf %s "$$tmp" >"$$tmp/source"; \
	  printf 1 >"$$tmp/slots"; : >"$$tmp/adapter"; : >"$$tmp/sample"; : >"$$tmp/result"; \
	  cat >"$$tmp/lesson"; test -s "$$tmp/lesson"; \
	  CK_MEMORY_BYTES=2147483648 $(MODEL_GUARD) ./ck text model/resident-infer.ck 3<"$$RESIDENT_MANIFEST" 4<"$$tmp/model" \
	    6<"$$tmp/source" 7<"$$tmp/result" 8<"$$tmp/slots" 9<"$$tmp/state"; echo

llama-learning-bench:
	@set -eu; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	  printf '%s\n' '{"verify_learning":1}' | $(MAKE) -s llama-learn MODEL_LESSONS_DIR="$$tmp"

QWEN_LEARN_MODEL ?= qwen38-q4
.PHONY: qwen-learning-bench
qwen-learning-bench:
	@set -eu; umask 077; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	  case "$(QWEN_LEARN_MODEL)" in qwen38-q4|qwen38-q8) ;; *) exit 1;; esac; \
	  printf %s '{"verify_learning":1}' >"$$tmp/learning-bench"; \
	  $(MAKE) -s qwen-serve $(if $(filter qwen38-q8,$(QWEN_LEARN_MODEL)),QWEN_CK='CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=1342177280 ./ck text') QWEN_DIR="$$tmp" MODEL_LESSONS_DIR="$$tmp" QWEN_CONFIG='{"go":1,"models":["$(QWEN_LEARN_MODEL)"]}'

# The local router learns per task, size and placement.
LOCAL_ROUTER_DIR ?= $(QWEN_CACHE)/routing
LOCAL_COLD ?= 1
LOCAL_REPLAY_ONLY ?= 0
export LOCAL_ROUTER_DIR LOCAL_COLD LOCAL_REPLAY_ONLY

# NUMS retains the original while the model authors an expression or chooses a held offer.
.PHONY: local-edit local-inputs local-tool
local-edit local-inputs local-tool: export EDIT_PACKAGE ?= ground/search-package.ck
local-edit local-tool: export TOOL_FILE ?= README.md
local-edit local-tool: export TOOL_GROUP ?= file
export EDIT_SAVE EDIT_PLAN EDIT_VERIFY EDIT_CLASS EDIT_TARGET EDIT_SCOPE EDIT_TESTS TOOL_ARG
local-edit local-inputs local-tool: ck nums/kinds.ck
	@set -eu; umask 077; mode=preview; path="$$EDIT_PACKAGE"; lock=; \
	  if test "$@" = local-tool; then mode=tool; path="$$TOOL_FILE"; \
	  elif test "$@" = local-inputs; then mode=inputs; test -n "$${EDIT_TARGET:-}" || { echo "Specify EDIT_TARGET" >&2; exit 1; }; \
	  elif test "$${EDIT_SAVE:-0}" = 1; then mode=save; \
	    test -n "$${EDIT_VERIFY:-}$${EDIT_TESTS:-}" || { echo "Saving needs EDIT_TESTS or EDIT_VERIFY" >&2; exit 1; }; \
	    test -f "$$path" && test ! -L "$$path" || { echo "Expected a regular package" >&2; exit 1; }; fi; \
	  case "$path" in -*) path="./$path";; esac; \
	  if test "$$mode" = save; then t=$$(mktemp -d "$$(dirname "$$path")/.ck-edit.XXXXXXXX"); else t=$$(mktemp -d); fi; \
	  trap 'if test -n "$$lock"; then rmdir "$$lock"; fi; rm -rf "$$t"' EXIT; \
	  printf %s "$$t" >"$$t/root"; printf %s "$$path" >"$$t/path"; printf %s "$$mode" >"$$t/mode"; \
	  if test "$$mode" = tool; then printf %s "$$TOOL_GROUP" >"$$t/group"; printf %s "$${TOOL_ARG:-}" >"$$t/arg"; \
	  else cat <"$$path" >"$$t/original"; cat <"$${EDIT_PLAN:-/dev/null}" >"$$t/plan"; \
	    if test -n "$${EDIT_TARGET:-}"; then \
	      test -z "$${EDIT_PLAN:-}" || { echo "Choose EDIT_TARGET or EDIT_PLAN" >&2; exit 1; }; \
	    elif test -n "$${EDIT_CLASS:-}$${EDIT_TESTS:-}$${EDIT_SCOPE:-}"; then echo "Specify EDIT_TARGET" >&2; exit 1; fi; \
	    printf %s "$${EDIT_TARGET:-}" >"$$t/target"; printf %s "$${EDIT_CLASS:-}" >"$$t/class"; \
	    printf %s "$${EDIT_SCOPE:-body}" >"$$t/scope"; printf %s "$${EDIT_TESTS:-}" >"$$t/tests"; \
	    if test "$$mode" = save; then cat <"$${EDIT_VERIFY:-/dev/null}" >"$$t/verify"; \
	      test -z "$${EDIT_VERIFY:-}" || test -s "$$t/verify" || { echo "Empty verifier" >&2; exit 1; }; \
	      cp -p "$$path" "$$t/candidate.tmp"; fi; fi; \
	  phase() { printf %s "$$1" >"$$t/phase"; $(QWEN_CK) model/edit-preview.ck 3<"$$t/root" || return 1; test ! -f "$$t/rejected"; }; \
	  if test "$$mode" = inputs; then phase inputs; echo; exit; fi; \
	  phase ask >"$$t/request" || { cat "$$t/request" >&2; exit 1; }; \
	  $(MAKE) -s local-ask <"$$t/request" >"$$t/reply"; test -s "$$t/reply"; \
	  phase answer </dev/null >"$$t/result" || { cat "$$t/result" >&2; exit 1; }; \
	  if test "$$mode" = save && test -s "$$t/candidate"; then \
	    cat "$$t/candidate" >"$$t/candidate.tmp"; mkdir "$$path.edit-lock"; lock="$$path.edit-lock"; \
	    test ! -L "$$path" && cmp -s "$$path" "$$t/original" || { echo "stale-root" >&2; exit 1; }; \
	    mv -f "$$t/candidate.tmp" "$$path"; printf 'saved %s ' "$$path"; fi; cat "$$t/result"; echo

.PHONY: local-route local-ask local-rate local-rate-locked
local-rate local-fit local-refit: ck
	@set -eu; umask 077; mkdir -p "$$LOCAL_ROUTER_DIR"; \
	  lockf -k -t 10 "$$LOCAL_ROUTER_DIR/write.lock" $(MAKE) -s local-rate-locked ACTION=$@

local-rate-locked: ck
	@set -eu; umask 077; d="$$LOCAL_ROUTER_DIR"; t=$$(mktemp -d "$$d/write.XXXXXXXX"); trap 'rm -rf "$$t"' EXIT; \
	  printf '{}' >"$$t/empty"; printf $(if $(filter local-refit,$(ACTION)),refit,grade) >"$$t/mode"; printf %s "$$t" >"$$t/root"; \
	  book="$$d/stats.json"; test -f "$$book" || book="$$t/empty"; \
	  $(QWEN_CK) $(if $(filter local-fit local-refit,$(ACTION)),model/score.ck,model/dispatch.ck) 3<"$$t/empty" 4<"$$book" 5<"$$t/mode" 6<"$$t/root" >"$$t/new" || { cat "$$t/new" >&2; exit 1; }; \
	  mv "$$t/new" "$$d/stats.json"

local-route local-ask: ck
	@set -eu; umask 077; d="$$QWEN_DIR"; t=$$(mktemp -d); trap 'rm -rf "$$t"' EXIT; \
	  export RESIDENT_GGUF="$(or $(RESIDENT_GGUF),$(HOME)/models/form-llama-vital-ground-q4_k_m.gguf)" \
	    RESIDENT_MANIFEST="$(or $(RESIDENT_MANIFEST),$(HOME)/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest-device-mask.ck)"; \
	  cat >"$$t/input"; printf %s "$$t" >"$$t/root"; printf '{}' >"$$t/empty"; \
	  book="$$LOCAL_ROUTER_DIR/stats.json"; test -f "$$book" || book="$$t/empty"; \
	  sep=; printf '{' >"$$t/roster"; \
	  for m in qwen38-q8 qwen38-q4 ds41flash llama-q4; do \
	    if test "$$m" != llama-q4 && test -s "$$d/default" && test -s "$$d/$$m.ready" && test -p "$$d/$$m.in" && test -s "$$d/$$m.pid" && kill -0 "$$(cat "$$d/$$m.pid")" 2>/dev/null; then place=warm; \
	    else test "$$LOCAL_COLD" = 1 || continue; place=cold; case "$$m" in \
	      qwen38-q4) test -s "$$QWEN_MODELS/Qwen3.8-27B-Q4_K_M.gguf" || continue;; \
	      qwen38-q8) test -s "$$QWEN_MODELS/Qwen3.8-27B-Q8_0.gguf" || continue;; \
	      ds41flash) complete=1; for i in 1 2 3 4 5; do test -s "$$DS41_DIR/DeepSeek-V4.1-Flash-1214-UD-IQ1_S-0000$$i-of-00005.gguf" || complete=0; done; test $$complete = 1 || continue;; \
	      llama-q4) test -s "$$RESIDENT_GGUF" && test -s "$$RESIDENT_MANIFEST" || continue;; esac; fi; \
	    printf '%s"%s":"%s"' "$$sep" "$$m" "$$place" >>"$$t/roster"; sep=,; \
	  done; printf '}' >>"$$t/roster"; \
	  route() { printf %s "$$1" >"$$t/mode"; $(QWEN_CK) model/dispatch.ck 3<"$$t/roster" 4<"$$book" 5<"$$t/mode" 6<"$$t/root" <"$$t/input"; }; \
	  if test "$@" = local-route; then route plan; echo; exit; fi; \
	  choose() { route "$$1" >"$$t/choice" || { cat "$$t/choice" >&2; exit 1; }; read -r model place others <"$$t/choice" || test -n "$$place"; }; \
	  choose select; \
	  if test "$$place" = computed; then cat "$$t/answer"; echo; exit; fi; \
	  if test "$$model" = unavailable; then cat "$$t/plan" >&2; echo " No eligible local model" >&2; exit 1; fi; \
	  if test "$$LOCAL_REPLAY_ONLY" != 1 && test -s "$$t/hint"; then \
	    $(MAKE) -s qwen-ask <"$$t/hint" >"$$t/vote" || { echo 'Router vote failed' >&2; cat "$$t/vote" >&2; printf '{"text":""}' >"$$t/vote"; }; \
	    choose vote; \
	  fi; \
	  if test -s "$$t/replay"; then \
	    for candidate in "$$model" $$others; do \
	      state="$$MODEL_LESSONS_DIR/$$candidate-lessons.json"; test "$$candidate" != ds41flash || state="$$DS41_STATE"; \
	      test -s "$$state" || continue; \
	      if $(MAKE) -s model-replay LOCAL_REPLAY_MODEL="$$candidate" <"$$t/replay" >"$$t/answer"; then \
	        printf %s "$$candidate" >"$$t/replayed"; route finish; echo; exit; fi; \
	      echo "Verified replay unavailable for $$candidate" >&2; cat "$$t/answer" >&2; \
	    done; \
	  fi; \
	  if test "$$LOCAL_REPLAY_ONLY" = 1; then echo "No verified replay for $$model" >&2; exit 1; fi; \
	  generate() { if test "$$place" = warm; then $(MAKE) -s qwen-ask; else \
	    for sample in 1 2 3; do printf 0 | CK_NO_BOOT=1 CK_IMAGES= ./ck text model/watch.ck >&2 || return 1; sleep .25; done; \
	    case "$$model" in \
	      llama-q4) $(MAKE) -s llama-learn;; \
	      ds41flash) $(MAKE) -s deepseek-1214;; \
	      qwen38-q4|qwen38-q8) mkdir "$$t/spool"; cp "$$t/payload" "$$t/spool/learning-bench"; \
	        runtime='$(QWEN_CK)'; test "$$model" != qwen38-q8 || runtime='CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=1342177280 ./ck text'; \
	        $(MAKE) -s qwen-serve QWEN_DIR="$$t/spool" QWEN_CONFIG="{\"go\":1,\"models\":[\"$$model\"]}" QWEN_CK="$$runtime";; \
	      *) return 1;; esac; fi; }; \
	  generate <"$$t/payload" >"$$t/answer" || { cat "$$t/plan" "$$t/answer" >&2; exit 1; }; \
	  $(QWEN_CK) qwen/served.ck <"$$t/answer" >/dev/null || { cat "$$t/answer" >&2; exit 1; }; \
	  route finish; echo; if test -s "$$t/grade"; then $(MAKE) -s local-rate <"$$t/grade"; fi

LOCAL_MODEL ?= qwen38-q4
LOCAL_RESUME ?=
export LOCAL_RESUME
.PHONY: local-exam
local-exam: ck
	@set -eu; umask 077; tmp=$$(mktemp -d); trap 'rm -rf "$$tmp"' EXIT; \
	  { printf %s '{"verify_skills":1,"resume":['; sep=; if test -n "$$LOCAL_RESUME"; then while IFS= read -r line; do case "$$line" in \{*\}) printf %s "$$sep$$line"; sep=,;; esac; done <"$$LOCAL_RESUME"; test -n "$$sep"; fi; printf %s ']}'; } >"$$tmp/learning-bench"; \
	  case "$(LOCAL_MODEL)" in \
	    llama-q4) $(MAKE) -s llama-learn MODEL_LESSONS_DIR="$$tmp" \
	      RESIDENT_GGUF="$(or $(RESIDENT_GGUF),$(HOME)/models/form-llama-vital-ground-q4_k_m.gguf)" \
	      RESIDENT_MANIFEST="$(or $(RESIDENT_MANIFEST),$(HOME)/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest-device-mask.ck)" <"$$tmp/learning-bench";; \
	    qwen38-q4|qwen38-q8) $(MAKE) -s qwen-serve $(if $(filter qwen38-q8,$(LOCAL_MODEL)),QWEN_CK='CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=1342177280 ./ck text') QWEN_DIR="$$tmp" MODEL_LESSONS_DIR="$$tmp" QWEN_CONFIG='{"go":1,"models":["$(LOCAL_MODEL)"]}';; \
	    ds41flash) $(MAKE) -s deepseek-1214 DS41_STATE="$$tmp/state" <"$$tmp/learning-bench";; \
	    *) echo 'Unknown local model' >&2; exit 1;; esac

.PHONY: local-score local-fit local-refit
local-score: ck
	@set -eu; empty=$$(mktemp); trap 'rm -f "$$empty"' EXIT; printf '{}' >"$$empty"; \
	  $(QWEN_CK) model/score.ck 4<"$$empty" 5</dev/null; echo

# A model chooses a probe order and a predicate. Only Form builds executable nodes.
LOCAL_WORK_TREE ?= .
LOCAL_WORK_RESUME ?=
LOCAL_WORK_REVIEW ?= verify
LOCAL_WORK_REPLAY ?= 0
export LOCAL_WORK_TREE LOCAL_WORK_RESUME LOCAL_WORK_REVIEW LOCAL_WORK_REPLAY
.PHONY: local-work local-work-offline
local-work: ck
	@sandbox-exec -p '(version 1)(allow default)(deny network*)' $(MAKE) -s local-work-offline

local-work-offline: ck
	@set -eu; umask 077; d=$$(mktemp -d); echo "Repository work receipts $$d"; \
	  printf %s "$$d" >"$$d/root"; cp "$$LOCAL_WORK_TREE/form/base.aarch64.ck" "$$d/original"; \
	  cp "$$LOCAL_WORK_TREE/floor/records.ck" "$$d/tracker"; \
	  phase() { printf %s "$$1" | $(QWEN_CK) model/work.ck 3<"$$d/root" >"$$d/$$2" || { cat "$$d/$$2" >&2; return 1; }; }; \
	  ask() { mode="$$1"; if test "$$1" = verify; then case "$$LOCAL_WORK_REVIEW" in compact|verify) mode="$$LOCAL_WORK_REVIEW";; *) exit 1;; esac; fi; phase "$$mode" "$$1.request"; \
	    old="$$LOCAL_WORK_RESUME"; if test -n "$$old" && test -s "$$old/$$1" && cmp -s "$$old/$$1.request" "$$d/$$1.request" && \
	      $(QWEN_CK) qwen/served.ck <"$$old/$$1" >/dev/null; then \
	      printf '%s\n' "$$old" >"$$d/$$1.reused"; cp "$$old/$$1" "$$d/$$1"; \
	    else test "$$LOCAL_WORK_REPLAY" = 0 || { echo "No matching $$1 receipt" >&2; exit 1; }; phase reserve "$$1.memory"; \
	    /usr/bin/time -l $(MAKE) -s local-ask QWEN_DIR="$$d/spool" <"$$d/$$1.request" >"$$d/$$1" 2>"$$d/$$1.log" || { cat "$$d/$$1.log" "$$d/$$1" >&2; exit 1; }; fi; cat "$$d/$$1"; }; \
	  probe() { $(QWEN_CK) model/work-check.ck 3<"$$d/$$1" >"$$d/$$2" || { cat "$$d/$$2" >&2; exit 1; }; cat "$$d/$$2"; echo; \
	    if test "$$LOCAL_WORK_REPLAY" = 1; then mv "$$d/$$2" "$$d/$$2.fresh"; cp "$$LOCAL_WORK_RESUME/$$2" "$$d/$$2"; phase "$$2" "$$2.match"; fi; }; \
	  ask plan; phase order order; for action in $$(cat "$$d/order"); do \
	    case "$$action" in probe) probe original before;; inspect) phase inspect inspect;; *) exit 1;; esac; done; \
	  ask diagnose; ask edit; if phase apply applied; then printf edit >"$$d/selected"; \
	  else mv "$$d/applied" "$$d/rejected"; ask retry; phase reapply applied; printf retry >"$$d/selected"; fi; \
	  probe candidate after; ask verify; phase gate verdict; \
	  cmp "$$LOCAL_WORK_TREE/form/base.aarch64.ck" "$$d/original"; cat "$$d/verdict"; echo " candidate in $$d"

.PHONY: local-work-check
local-work-check: ck
	@set -eu; d=$$(mktemp -d); trap 'rm -rf "$$d"' EXIT; printf %s "$$d" >"$$d/root"; \
	  $(QWEN_CK) model/work-check.ck 3<form/base.aarch64.ck >"$$d/after" || { cat "$$d/after" >&2; exit 1; }; \
	  cat "$$d/after"; echo; printf check | $(QWEN_CK) model/work.ck 3<"$$d/root"; echo; \
	  cp floor/records.ck "$$d/tracker"; printf coverage | $(QWEN_CK) model/work-open.ck 3<"$$d/root"; echo

.PHONY: local-work-next local-work-next-offline
LOCAL_WORK_COMPACT ?= 0
export LOCAL_WORK_COMPACT
# Inference has no network. The suite also needs local loopback fixtures.
LOCAL_WORK_APPLY ?= 0
LOCAL_WORK_SCOPE ?= open
export LOCAL_WORK_APPLY LOCAL_WORK_SCOPE LOCAL_WORK_DIR
local-work-next: ck
	@set -eu; umask 077; d=$$(mktemp -d); echo "Repository work receipts $$d"; \
	  mkdir "$$d/digests"; export CK_DIGESTS="$$d/digests"; \
	  printf %s "$$LOCAL_WORK_SCOPE" >"$$d/scope"; \
	  : >"$$d/previous"; if test -n "$$LOCAL_WORK_RESUME" && test -f "$$LOCAL_WORK_RESUME/previous"; then cp "$$LOCAL_WORK_RESUME/previous" "$$d/previous"; fi; \
	  if ! $(MAKE) -s local-work-next-offline LOCAL_WORK_DIR="$$d"; then \
	    test "$$LOCAL_WORK_REPLAY" = 0 && test -s "$$d/replan" || exit 1; \
	    mkdir "$$d/next"; cp "$$d/selected" "$$d/next/previous"; echo "Repository work receipts $$d/next"; \
	    prior="$$d"; d="$$d/next"; $(MAKE) -s local-work-next-offline LOCAL_WORK_DIR="$$d" LOCAL_WORK_RESUME="$$prior"; fi; \
	  if test "$$LOCAL_WORK_APPLY" = 1; then \
	    test "$$LOCAL_WORK_TREE" = . && test "$$LOCAL_WORK_SCOPE" = open && test "$$LOCAL_WORK_REPLAY" = 0 || exit 1; \
	    sandbox-exec -p '(version 1)(allow default)(deny network-outbound (remote ip "*:*"))(allow network-outbound (remote ip "localhost:*"))' \
	      $(MAKE) -s local-work-publish LOCAL_WORK_DIR="$$d"; fi

.PHONY: local-work-publish
local-work-publish: ck
	@set -eu; d="$$LOCAL_WORK_DIR"; test -n "$$d"; t="$$d/tree"; test "$$(cat "$$d/verdict")" = verified; \
	  source_file=$$(cat "$$d/target"); git ls-files 'form/*.ck' 'nums/*.ck' | grep -Fxq "$$source_file"; \
	  cmp "$$source_file" "$$d/original"; cmp floor/records.ck "$$d/tracker"; \
	  git ls-files >"$$d/files"; git hash-object --stdin-paths <"$$d/files" >"$$d/inputs"; \
	  git clone -q --local --shared --no-checkout . "$$t"; git -C "$$t" reset --quiet --mixed HEAD; \
	  tar -cf "$$d/snapshot.tar" -T "$$d/files"; tar -xf "$$d/snapshot.tar" -C "$$t"; rm "$$d/snapshot.tar"; \
	  git -C "$$t" add -N -- .; git -C "$$t" ls-files | cmp - "$$d/files"; \
	  (cd "$$t" && git hash-object --stdin-paths <"$$d/files") | cmp - "$$d/inputs"; \
	  cp "$$d/candidate" "$$t/$$source_file"; cp "$$d/resolved" "$$t/floor/records.ck"; \
	  echo "Checking staged compiler in $$t"; \
	  for goal in header local-work-check check-full kg; do \
	    $(MAKE) -s -C "$$t" COLD=1 "$$goal" >"$$d/$$goal.log" 2>&1 || { tail -n 35 "$$d/$$goal.log" >&2; exit 1; }; \
	    echo "$$goal passed"; done; \
	  cmp "$$d/candidate" "$$t/$$source_file"; cmp "$$d/resolved" "$$t/floor/records.ck"; \
	  git ls-files | cmp - "$$d/files"; git hash-object --stdin-paths <"$$d/files" | cmp - "$$d/inputs"; \
	  grep -vxF -e "$$source_file" -e ice/seed.ck -e floor/records.ck "$$d/files" >"$$d/unchanged"; \
	  (cd "$$t" && git hash-object --stdin-paths <"$$d/unchanged") >"$$d/tested"; \
	  git hash-object --stdin-paths <"$$d/unchanged" | cmp - "$$d/tested"; \
	  files="$$source_file ice/seed.ck floor/records.ck"; mkdir -p "$$d/prior/$$(dirname "$$source_file")" "$$d/prior/ice" "$$d/prior/floor"; \
	  rollback() { for f in $$files; do if cmp -s "$$f" "$$t/$$f"; then cp "$$d/prior/$$f" "$$f"; fi; rm -f "$$f.new.$$$$"; done; }; \
	  for f in $$files; do cp "$$f" "$$d/prior/$$f"; done; \
	  trap rollback EXIT; trap 'exit 1' HUP INT TERM; \
	  for f in $$files; do cp "$$t/$$f" "$$f.new.$$$$"; cmp "$$f" "$$d/prior/$$f"; mv "$$f.new.$$$$" "$$f"; done; \
	  for f in $$files; do cmp "$$f" "$$t/$$f"; done; trap - EXIT HUP INT TERM; \
	  printf '%s\n' $$files >"$$d/applied"; echo "Applied verified compiler, seed and tracker"

local-work-next-offline: ck
	@set -eu; umask 077; d="$$LOCAL_WORK_DIR"; test -n "$$d"; \
	  printf %s "$$d" >"$$d/root"; engine=work-next; source_file=form/base.aarch64.ck; \
	  if test "$$LOCAL_WORK_SCOPE" = open; then engine=work-open; else cp "$$LOCAL_WORK_TREE/$$source_file" "$$d/original"; fi; cp "$$LOCAL_WORK_TREE/floor/records.ck" "$$d/tracker"; \
	  phase() { printf %s "$$1" | sandbox-exec -p '(version 1)(allow default)(deny network*)' env $(QWEN_CK) "model/$$3.ck" 3<"$$d/root" >"$$d/$$2" || { cat "$$d/$$2" >&2; return 1; }; }; \
	  ask() { mode="$$1"; if test "$$LOCAL_WORK_COMPACT" = 1 && test "$$engine" = work-open && test "$$1" != review; then mode=small-$$1; elif test "$$LOCAL_WORK_COMPACT" = 1; then case "$$1" in edit|revise|clarify) mode=small-$$1;; esac; fi; \
	    if test -n "$$LOCAL_WORK_RESUME" && test -f "$$LOCAL_WORK_RESUME/$$1.compact" && test "$$1" != review; then mode=small-$$1; fi; \
	    phase "$$mode" "$$1.request" "$$engine" || exit 1; if test "$$LOCAL_WORK_REPLAY" = 1 || { test -n "$$LOCAL_WORK_RESUME" && test -s "$$LOCAL_WORK_RESUME/$$1.reply" && cmp -s "$$d/$$1.request" "$$LOCAL_WORK_RESUME/$$1.request"; }; then \
	    cmp "$$d/$$1.request" "$$LOCAL_WORK_RESUME/$$1.request"; \
	    $(QWEN_CK) qwen/served.ck <"$$LOCAL_WORK_RESUME/$$1.reply" >/dev/null; \
	    cp "$$LOCAL_WORK_RESUME/$$1.reply" "$$d/$$2"; echo "replayed $$1"; \
	    else if test "$$LOCAL_WORK_SCOPE" != proposal && test "$$1" != review && test "$$mode" = "$$1"; then \
	      phase choose-reserve "$$1.memory" work; if test "$$(cat "$$d/$$1.memory")" = compact; then \
	        mv "$$d/$$1.memory" "$$d/$$1.placement"; mode=small-$$1; phase "$$mode" "$$1.request" "$$engine"; fi; \
	    elif test "$$1" != review && test "$$mode" = "$$1"; then phase q4-reserve "$$1.memory" work; fi; \
	    if test "$$1" = review || test "$$mode" != "$$1"; then phase compact-reserve "$$1.memory" work; fi; \
	    /usr/bin/time -l sandbox-exec -p '(version 1)(allow default)(deny network*)' $(MAKE) -s local-ask QWEN_DIR="$$d/spool" <"$$d/$$1.request" >"$$d/$$2" 2>"$$d/$$1.log" || { cat "$$d/$$1.log" "$$d/$$2" >&2; exit 1; }; fi; if test "$$mode" != "$$1"; then printf compact >"$$d/$$1.compact"; fi; cp "$$d/$$2" "$$d/$$1.reply"; cat "$$d/$$2"; }; \
	  probe() { rc=0; (ulimit -t 15; export CK_NO_BOOT=1 CK_IMAGES= CK_DIGESTS= CK_MEMORY_BYTES=536870912; \
	      sandbox-exec -p '(version 1)(allow default)(deny network*)(deny file-write*)(deny process-fork)(deny process-exec)(allow process-exec (literal (param "CK")))' \
	        -D CK="$$(pwd -P)/ck" ./ck run "$$d/$$2.ck" "$$d/$$1") >"$$d/$$1.$$2" 2>&1 || rc=$$?; \
	    if test "$$3" = entered; then \
	      if test "$$rc" = 1 && test "$$(cat "$$d/$$1.$$2")" = "fault #33"; then return 0; fi; \
	      echo "$$2 did not reach the selected recipe" >&2; head -c200 "$$d/$$1.$$2" >&2; return 1; fi; \
	    test "$$rc" = 0 || { head -c200 "$$d/$$1.$$2" >&2; return 1; }; \
	    test "$$(cat "$$d/$$1.$$2")" = "node #$$3" || { echo "$$1 $$2 expected #$$3" >&2; head -c200 "$$d/$$1.$$2" >&2; return 1; }; }; \
	  exercise() { probe original "$$1" "$$2" && probe witness "$$1" entered; }; \
	  diagnostic() { cat "$$d/$$1-error" >&2; \
	    sed 's/^fault //' "$$d/$$1-error" | $(QWEN_CK) lens/show-canonical.ck lens/all.ck >"$$d/$$1-diagnostic" 2>/dev/null || cp "$$d/$$1-error" "$$d/$$1-diagnostic"; }; \
	  holdout() { phase holdout hidden work-open && exercise fresh 32; }; \
	  baseline() { phase tests spec work-open && exercise regression 32 && exercise control 33; }; \
	  prepare() { ask group group; ask pick pick; phase selected selected work-open; ask source source; phase target target work-open || { echo 'Unknown source' >"$$d/replan"; return 1; }; \
	    source_file=$$(cat "$$d/target"); grep -Fxq "$$source_file" "$$d/files" && cp "$$LOCAL_WORK_TREE/$$source_file" "$$d/original" || return 1; \
	  phase index names work-open; \
	    ask locate locate; phase inspect binding work-open && probe witness neutral 33 || { echo 'No matching binding' >"$$d/replan"; return 1; }; ask test test; printf test >"$$d/plan"; \
	    if ! baseline 2>"$$d/test-error"; then diagnostic test; mkdir "$$d/failed-test"; \
	      for f in spec regression.ck control.ck regression.expr control.expr original.regression original.control witness.regression witness.control; do if test -f "$$d/$$f"; then mv "$$d/$$f" "$$d/failed-test/"; fi; done; \
	      ask retest retest || return 1; printf retest >"$$d/plan"; baseline || { echo 'No reproducible test after revision' >"$$d/replan"; return 1; }; fi; \
	    ask fresh fresh; if ! holdout 2>"$$d/fresh-error"; then diagnostic fresh; mkdir "$$d/failed-fresh"; \
	      for f in hidden fresh.ck fresh.expr original.fresh witness.fresh; do if test -f "$$d/$$f"; then mv "$$d/$$f" "$$d/failed-fresh/"; fi; done; \
	      ask refocus fresh; holdout || { echo 'No fresh regression after revision' >"$$d/replan"; return 1; }; fi; }; \
	  trial() { $(QWEN_CK) model/work-trial.ck 3<"$$d/$$1" 4<"$$d/$$2.ck" 5<"$$d/$$3" >"$$d/$$4" || { cat "$$d/$$4" >&2; return 1; }; cat "$$d/$$4"; echo; }; \
	  family() { if test "$$LOCAL_WORK_SCOPE" = next; then phase matrix cases work-next || return 1; \
	    for m in $$(cat "$$d/cases"); do phase "$$m" matrix work-next && trial candidate matrix matrix observed && \
	      cp "$$d/matrix" "$$d/$$m.spec" && cp "$$d/observed" "$$d/$$m.result" && phase verify-family verified-family work-next || return 1; done; fi; }; \
	  attempt() { phase apply diagnosis "$$engine" || return 1; \
	    checkfile="$$d/candidate"; if test "$$engine" = work-open; then \
	      probe candidate regression 33 && probe candidate control 33 && probe candidate fresh 33 || return 1; \
	      if test "$$source_file" != form/base.aarch64.ck; then checkfile=form/base.aarch64.ck; fi; \
	    else phase holdout hidden work-next && \
	    trial candidate test spec result && trial candidate hidden hidden held && phase validate validation work-next && family || return 1; fi; \
	    sandbox-exec -p '(version 1)(allow default)(deny network*)(deny file-write*)(deny process-fork)' env $(QWEN_CK) model/work-check.ck 3<"$$checkfile" >"$$d/after" && phase check comparison work; }; \
	  phase inventory inventory.tsv "$$engine"; if test "$$engine" = work-open; then \
	    { echo; git ls-files 'form/*.ck' 'nums/*.ck'; } >"$$d/files"; \
	    sed -n 's@^form/\(.*\)\.ck$$@\1@p' "$$d/files" | tr '\n' ' ' >"$$d/stems"; prepare; \
	  else ask pick pick; printf pick >"$$d/plan"; if ! phase test spec work-next; then mv "$$d/spec" "$$d/invalid"; \
	    ask pick-again pick-again; printf pick-again >"$$d/plan"; phase test spec work-next; fi; \
	  trial original test spec before; phase control reference work-next; trial original control reference control; phase reproduce reproduced work-next; fi; ask edit edit; printf edit >"$$d/editor"; \
	  if ! attempt 2>"$$d/failure"; then cat "$$d/failure" >&2; mkdir "$$d/rejected"; \
	    for f in candidate diagnosis hidden hidden.ck result held validation after comparison; do if test -f "$$d/$$f"; then mv "$$d/$$f" "$$d/rejected/"; fi; done; \
	    test -s "$$d/reason" || echo 'Candidate failed validation.' >"$$d/reason"; ask revise revise; printf revise >"$$d/editor"; attempt || exit 1; fi; \
	  ask review verify; phase verdict decision work; if test "$$(cat "$$d/decision")" = unstructured; then \
	    mv "$$d/verify" "$$d/unstructured"; ask clarify verify; phase verdict clarified work; test "$$(cat "$$d/clarified")" = decided || { echo "Missing clean review verdict" >&2; exit 1; }; fi; phase gate verdict work; if test "$$LOCAL_WORK_SCOPE" != proposal; then phase resolve resolution "$$engine"; fi; cmp "$$LOCAL_WORK_TREE/$$source_file" "$$d/original"; \
	  cmp "$$LOCAL_WORK_TREE/floor/records.ck" "$$d/tracker"; cat "$$d/verdict"; echo " candidate in $$d"
