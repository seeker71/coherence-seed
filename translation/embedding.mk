# The selected local peer owns the checkpoint. Bind tokens and vectors to its
# observed file identities and declared pooling settings.
RELAY_EMBED_CONTEXT ?= 4096
export RELAY_GGUF RELAY_EMBED_CONTEXT RELAY_TOKENS

define GGUF_EMBED_WORKER
set -eu; $(SAID) umask 077; export LC_ALL=C; \
  model=$${RELAY_GGUF:?set RELAY_GGUF to the local model}; test -f "$$model"; \
  work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; trap 'exit 1' HUP INT TERM; \
  ctx=$$RELAY_EMBED_CONTEXT; \
  case "$$ctx" in ''|*[!0-9]*) echo "Expected a positive context size." >&2; exit 1;; esac; test "$$ctx" -gt 0; \
  get() { model_http "http://localhost/$$1"; }; \
  post() { model_http -H 'Content-Type: application/json' --data-binary @- "http://localhost/$$1" <"$$2"; }; \
  wire() { printf %s "$$1" >"$$work/wire-mode"; ./ck text translation/wire-codec.ck 3<"$$work/wire-mode"; }; \
  codec() { printf %s "$$1" >"$$work/mode"; \
    ./ck text translation/gguf-codec.ck 3<"$$work/mode" >"$$work/codec.result" || { cat "$$work/codec.result" >&2; return 1; }; cat "$$work/codec.result"; }; \
  hash() { printf %s "$$1" >"$$work/hash-path"; ./ck text translation/digest-path.ck 3<"$$work/hash-path"; }; \
  hash "$$model" >"$$work/weights"; \
  if test -z "$${LOCAL_MODEL_SOCKET:-}"; then \
    : "$${RESIDENT_MANIFEST:?set RESIDENT_MANIFEST to the resident Metal manifest}"; \
    printf %s "$$model" >"$$work/model"; ./ck run model/resident-gguf.ck <"$$work/model" >/dev/null; \
    inputs() { printf %s "$$1" >"$$work/query"; ./ck text model/relay-input.ck 3<"$$RESIDENT_MANIFEST" 4<"$$work/model" 5<"$$work/query"; }; \
    inputs geometry >"$$work/geometry"; \
    source_root=$$(dirname "$$(realpath Makefile)"); \
    engine() { hash ./ck; hash "$$RESIDENT_MANIFEST"; sw_vers -buildVersion; \
      (cd "$$source_root"; git ls-files -z -- 'bmf/*.ck' 'form/*.ck' 'host/*.ck' 'ice/*.ck' 'lens/*.ck' 'model/*.ck' 'nums/*.ck' 'region/*.ck' 'share/*.ck' 'translation/unicode*.ck' translation/json.ck translation/embedding.mk >"$$work/files" && test -s "$$work/files" && xargs -0 shasum -a 256 <"$$work/files"); }; \
    tokenize() { inputs tokens <"$$work/text" >"$$work/reply"; }; \
    embed() { CK_MEMORY_BYTES=$${CK_MEMORY_BYTES:-6442450944} ./ck text model/resident-embedding.ck 3<"$$RESIDENT_MANIFEST" 4<"$$work/model" <"$$work/ids" >"$$work/vector"; }; \
  else \
    $(LOCAL_MODEL_PEER); runtime=$${LOCAL_MODEL_RUNTIME:?set LOCAL_MODEL_RUNTIME to the provider executable}; \
    hash "$$runtime" >"$$work/runtime-file"; $(LOCAL_MODEL_IDENTITY); \
    digest() { hash "$$1"; }; case "$$(uname -s)" in Darwin|Linux) $(LOCAL_MODEL_MAPPINGS);; *) observe_peer() { cat "$$work/identity"; };; esac; \
    require_field pooling mean; require_field normalization 2; require_field context_size "$$ctx"; \
    get props >"$$work/props"; get v1/models >"$$work/models"; wire embed-geometry <"$$work/models" >"$$work/geometry"; \
    engine() { hash "$$runtime"; get identity >"$$work/observed"; cmp "$$work/identity" "$$work/observed" || return 1; \
      get props >"$$work/props"; hash "$$work/identity"; observe_peer || return 1; wire embed-engine <"$$work/props"; }; \
    tokenize() { wire tokenize-request <"$$work/text" >"$$work/request"; post tokenize "$$work/request" >"$$work/reply"; }; \
    embed() { wire embed-request <"$$work/ids" >"$$work/request"; post v1/embeddings "$$work/request" >"$$work/reply"; \
      wire embed-vector <"$$work/reply" 4<"$$work/ids" >"$$work/base64"; ./ck text translation/base64-decode.ck <"$$work/base64" >"$$work/vector"; }; \
  fi; \
  read -r vocab context width <"$$work/geometry"; test "$$context" -le "$$ctx" || context=$$ctx; \
  for pair in "vocab $$vocab" "context $$context" "width $$width"; do set -- $$pair; printf '%s' "$$2" | ./ck text lens/to-canonical.ck lens/all.ck >"$$work/$$1"; done; \
  engine >"$$work/runtime"; hash "$$work/runtime" >"$$work/engine"; \
  codec policy 4<"$$work/weights" 5<"$$work/engine" 6<"$$work/vocab" 7<"$$work/context" <"$$work/width" >"$$work/profile"; \
  publish() { hash "$$model" >"$$work/end-weights"; cmp "$$work/weights" "$$work/end-weights"; \
    engine >"$$work/end-runtime"; cmp "$$work/runtime" "$$work/end-runtime"; cat "$$work/output"; }
endef

.PHONY: relay-tokenize relay-embed relay-embedding-vector
relay-tokenize: ck
	@$(GGUF_EMBED_WORKER); \
	  cat >"$$work/text"; $(call REQUIRE_TRANSLATION_TEXT,$$work/text); \
	  tokenize; \
  printf %s "$$context" >"$$work/limit"; printf %s "$$vocab" >"$$work/size"; \
	  wire tokenize-words <"$$work/reply" 4<"$$work/limit" 5<"$$work/size" >"$$work/words" || { echo "Input exceeds the selected context or tokenizer returned invalid IDs." >&2; exit 1; }; \
	  ./ck text lens/to-canonical.ck lens/all.ck <"$$work/words" >"$$work/tokens"; \
	  codec tokens 4<"$$work/profile" <"$$work/tokens" >"$$work/output"; publish

relay-embed: ck
	@$(GGUF_EMBED_WORKER); \
	  cat >"$$work/sequence"; codec input 4<"$$work/profile" <"$$work/sequence" >"$$work/ids"; \
	  embed; \
	  codec embed 4<"$$work/profile" 5<"$$work/sequence" <"$$work/vector" >"$$work/output"; publish

relay-embedding-vector: ck
	@set -eu; $(SAID) umask 077; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  printf %s unpack >"$$work/mode"; ./ck text translation/gguf-codec.ck 3<"$$work/mode" \
	    4<"$${RELAY_TOKENS:?set RELAY_TOKENS to the retained NUMS token sequence}" >"$$work/vector" || { cat "$$work/vector" >&2; exit 1; }; cat "$$work/vector"
