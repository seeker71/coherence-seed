# Token IDs belong to the GGUF's embedded vocabulary. Each invocation owns a
# private offline worker; no external service can select a different model.
RELAY_EMBED_CONTEXT ?= 4096
export RELAY_GGUF RELAY_EMBED_CONTEXT RELAY_TOKENS

define GGUF_EMBED_WORKER
set -eu; umask 077; export LC_ALL=C; \
  model=$${RELAY_GGUF:?set RELAY_GGUF to the local model}; test -f "$$model"; \
  server=$$(command -v llama-server); work=$$(mktemp -d /tmp/seed-embed.XXXXXXXX); \
  pid=; trap 'if test -n "$$pid"; then kill "$$pid" 2>/dev/null || :; wait "$$pid" 2>/dev/null || :; fi; rm -rf "$$work"' EXIT; \
  trap 'exit 1' HUP INT TERM; sock="$$work/worker.sock"; ctx=$$RELAY_EMBED_CONTEXT; \
  case "$$ctx" in ''|*[!0-9]*) echo "Expected a positive context size." >&2; exit 1;; esac; test "$$ctx" -gt 0; \
  get() { curl -qfsS --noproxy '*' --unix-socket "$$sock" "http://localhost/$$1"; }; \
  post() { curl -qfsS --noproxy '*' --unix-socket "$$sock" -H 'Content-Type: application/json' --data-binary @"$$2" "http://localhost/$$1"; }; \
  codec() { printf %s "$$1" >"$$work/mode"; \
    ./ck text translation/gguf-codec.ck 3<"$$work/mode" >"$$work/codec.result" || { cat "$$work/codec.result" >&2; return 1; }; cat "$$work/codec.result"; }; \
  hash() { openssl dgst -sha256 -binary "$$1"; }; \
  hash "$$model" >"$$work/weights"; \
  "$$server" --offline --no-webui --host "$$sock" --alias seed -m "$$model" --embedding --pooling mean --embd-normalize 2 \
    -np 1 -c "$$ctx" -b "$$ctx" -ub "$$ctx" >"$$work/server.log" 2>&1 & pid=$$!; \
  until get health >"$$work/health" 2>/dev/null; do \
    kill -0 "$$pid" 2>/dev/null || { cat "$$work/server.log" >&2; exit 1; }; sleep 0.1; \
  done; \
  get props >"$$work/props"; get v1/models >"$$work/models"; \
  jq -er '.data | select(length==1) | .[0].meta | [.n_vocab,.n_ctx,.n_embd] | select(all(.[];type=="number" and .>0 and .==floor)) | @tsv' \
    "$$work/models" >"$$work/geometry"; read -r vocab context width <"$$work/geometry"; \
  for pair in "vocab $$vocab" "context $$context" "width $$width"; do set -- $$pair; printf '%s' "$$2" | ./ck text lens/to-canonical.ck lens/all.ck >"$$work/$$1"; done; \
  if test -r "/proc/$$pid/maps"; then sed -n 's/^[^/]*\(\/.*\)/\1/p' "/proc/$$pid/maps" >"$$work/mapped"; \
  else lsof -n -p "$$pid" -Fn | sed -n 's/^n\(\/.*\)/\1/p' >"$$work/mapped"; fi; \
  awk 'tolower($$0) ~ /\.gguf$$/ {print}' "$$work/mapped" | sort -u >"$$work/models-mapped"; \
  test "$$(cat "$$work/models-mapped")" = "$$(realpath "$$model")" || { echo "The worker must map the one complete GGUF named by RELAY_GGUF." >&2; exit 1; }; \
  awk -F/ '$$NF ~ /^lib(llama|ggml|mtmd)/ {print}' "$$work/mapped" | sort -u >"$$work/libraries"; \
  engine() { hash "$$server"; jq -cer '[.build_info,.model_ftype] | select(all(.[];type=="string" and length>0))' "$$work/props"; \
    while IFS= read -r lib; do hash "$$lib"; done <"$$work/libraries"; }; \
  engine >"$$work/runtime"; hash "$$work/runtime" >"$$work/engine"; \
  codec policy 4<"$$work/weights" 5<"$$work/engine" 6<"$$work/vocab" 7<"$$work/context" <"$$work/width" >"$$work/profile"; \
  publish() { hash "$$model" >"$$work/end-weights"; cmp "$$work/weights" "$$work/end-weights"; \
    engine >"$$work/end-runtime"; cmp "$$work/runtime" "$$work/end-runtime"; cat "$$work/output"; }
endef

.PHONY: relay-tokenize relay-embed relay-embedding-vector
relay-tokenize: ck
	@$(GGUF_EMBED_WORKER); \
	  cat >"$$work/text"; iconv -f UTF-8 -t UTF-8 <"$$work/text" >/dev/null; \
	  jq -Rs '{content:.,add_special:true,parse_special:false}' <"$$work/text" >"$$work/request"; \
	  post tokenize "$$work/request" >"$$work/reply"; \
	  jq -er --argjson limit "$$context" --argjson size "$$vocab" \
	    '.tokens | select(type=="array" and length>0 and length<=$$limit and all(.[];type=="number" and .>=0 and .<$$size and .==floor)) | "(list " + (map(tostring)|join(" ")) + ")"' \
	    "$$work/reply" >"$$work/words" || { echo "Input exceeds the selected context or tokenizer returned invalid IDs." >&2; exit 1; }; \
	  ./ck text lens/to-canonical.ck lens/all.ck <"$$work/words" >"$$work/tokens"; \
	  codec tokens 4<"$$work/profile" <"$$work/tokens" >"$$work/output"; publish

relay-embed: ck
	@$(GGUF_EMBED_WORKER); \
	  cat >"$$work/sequence"; codec input 4<"$$work/profile" <"$$work/sequence" >"$$work/ids"; \
	  jq -c '{input:.,model:"seed",encoding_format:"base64"}' "$$work/ids" >"$$work/request"; \
	  post v1/embeddings "$$work/request" >"$$work/reply"; \
	  jq -jer --slurpfile input "$$work/ids" '.usage.prompt_tokens as $$n | select($$n==($$input[0]|length)) | .data | select(length==1 and .[0].index==0) | .[0].embedding | select(type=="string")' \
	    "$$work/reply" >"$$work/base64"; openssl base64 -d -A <"$$work/base64" >"$$work/vector"; \
	  codec embed 4<"$$work/profile" 5<"$$work/sequence" <"$$work/vector" >"$$work/output"; publish

relay-embedding-vector: ck
	@set -eu; umask 077; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	  printf %s unpack >"$$work/mode"; ./ck text translation/gguf-codec.ck 3<"$$work/mode" \
	    4<"$${RELAY_TOKENS:?set RELAY_TOKENS to the retained NUMS token sequence}" >"$$work/vector" || { cat "$$work/vector" >&2; exit 1; }; cat "$$work/vector"
