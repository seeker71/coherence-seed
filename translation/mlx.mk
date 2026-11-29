# Detached MLX state is private working data. Only the portable manifest goes to stdout.
export RELAY_MODEL RELAY_CACHE RELAY_TARGET
.PHONY: relay-encode relay-render

# MLX may deserialize a cache class according to its metadata. Admit only the
# concrete unquantized KV layout the provider can measure against the local model.
define RELAY_CACHE_SCHEMA
. as $$h | .__metadata__ as $$m | .["0.0"] as $$first | $$first.shape[2] as $$n | (2*$$heads*$$n*$$width) as $$stride |
select(length==1+2*$$layers and ($$m|length)==2+2*$$layers and $$m["1.model"]=="./model" and
       ($$m["1.tokenizer_config"]|fromjson)=={"trust_remote_code":null} and
       ($$first.dtype=="F16" or $$first.dtype=="BF16") and $$n>0 and $$n==($$n|floor) and $$n<$$ctx and $$body==2*$$layers*$$stride) |
select(all(range(0;$$layers); . as $$i | $$m["0.\($$i)"]=="" and $$m["2.\($$i)"]=="KVCache" and
       all(range(0;2); . as $$j | $$h["\($$i).\($$j)"] as $$t | ($$t|keys)==["data_offsets","dtype","shape"] and
       $$t.dtype==$$first.dtype and $$t.shape==[1,$$heads,$$n,$$width] and ($$t.data_offsets|length)==2 and
       $$t.data_offsets[1]-$$t.data_offsets[0]==$$stride))) |
select(([to_entries[] | select(.key!="__metadata__") | .value.data_offsets[0]]|sort)==[range(0;2*$$layers)|.*$$stride]) | $$n
endef

define MLX_RELAY
set -eu; umask 077; export LC_ALL=C HF_HUB_OFFLINE=1 TRANSFORMERS_OFFLINE=1 PYTHONUTF8=1; \
repo=$$(pwd -P); model=$$(cd "$${RELAY_MODEL:?set RELAY_MODEL to the local MLX checkpoint}" && pwd -P); \
cache_dir=$$(cd "$$(dirname "$${RELAY_CACHE:?set RELAY_CACHE to a detached state file}")" && pwd -P); \
cache="$$cache_dir/$$(basename "$$RELAY_CACHE")"; case "$$cache" in "$$repo"/*) echo "Keep detached MLX state outside the checkout." >&2; exit 2;; esac; \
work=$$(mktemp -d "$$cache_dir/.seed-relay.XXXXXXXX"); trap 'rm -rf "$$work"' EXIT; \
encoder=$$(command -v mlx_lm.cache_prompt); decoder=$$(command -v mlx_lm.generate); ln -s "$$model" "$$work/model"; \
codec() { printf '%s' "$$1" >"$$work/mode"; ./ck text translation/mlx-codec.ck 3<"$$work/mode"; }; \
number() { printf '%s' "$$1" | ./ck text lens/to-canonical.ck lens/all.ck; }; \
digest() { openssl dgst -sha256 -binary "$$1"; }; \
fingerprint() { \
  out=$$1; mkdir "$$out"; \
  (cd "$$model"; set -- *.safetensors; test "$$#" -eq 1 && test "$$1" = model.safetensors || { echo "Expected one model.safetensors." >&2; exit 1; }; \
    test -s tokenizer.json; digest model.safetensors >"$$out/weights"; digest tokenizer.json >"$$out/vocabulary"; \
    for asset in *.json *.model *.tiktoken *.jinja; do if test -f "$$asset"; then shasum -a 256 "$$asset"; fi; done) >"$$out/assets.list"; \
  digest "$$out/assets.list" >"$$out/assets"; \
  (for exe in "$$encoder" "$$decoder"; do shasum -a 256 <"$$exe"; done; \
    interp=$$(sed -n '1s/^#!//p' "$$decoder"); prefix=$$(dirname "$$(dirname "$$interp")"); \
    for package in "$$prefix"/lib/python*/site-packages/mlx_lm "$$prefix"/lib/python*/site-packages/mlx; do \
      test -d "$$package"; (cd "$$package"; find . -type f \( -name '*.py' -o -name '*.so' -o -name '*.dylib' \) -exec shasum -a 256 {} + | LC_ALL=C sort -k 2); done) >"$$out/runtime.list"; \
  (cd "$$repo"; shasum -a 256 translation/mlx-wire.ck translation/mlx-local.ck translation/mlx-codec.ck translation/mlx-profile.ck translation/mlx.mk) >"$$out/policy.list"; \
  cat "$$out/runtime.list" "$$out/policy.list" >"$$out/engine.list"; \
  digest "$$out/engine.list" >"$$out/engine"; \
  jq -er 'select(.model_type=="llama" and (.num_hidden_layers>0 and .num_hidden_layers<=256) and (.num_key_value_heads>0 and .num_key_value_heads<=256)) | [.num_hidden_layers,.num_key_value_heads,(.head_dim // (.hidden_size/.num_attention_heads)),.max_position_embeddings] | select(all(.[]; type=="number" and .>0 and .==floor)) | @tsv' "$$model/config.json" >"$$out/config"; \
  read -r layers heads width context <"$$out/config"; number "$$context" >"$$out/context"; \
  codec profile <"$$out/context" 4<"$$out/weights" 5<"$$out/vocabulary" 6<"$$out/assets" 7<"$$out/engine" >"$$out/profile"; \
}; \
inspect_state() { \
  state=$$1; size=$$(wc -c <"$$state" | tr -d ' '); \
  header=$$(od -An -tu1 -N8 "$$state" | awk '{if(!NF) next; if(NF!=8 || $$4+$$5+$$6+$$7+$$8) exit 1; n=$$1+256*$$2+65536*$$3; if(n<2 || n>1048576) exit 1; print n}'); \
  test "$$size" -gt $$((8+header)); head -c $$((8+header)) "$$state" | tail -c "$$header" >"$$work/header.json"; \
  jq -cn --stream 'inputs | (if length==2 then .[0] else .[0][:-1] end) | @json' <"$$work/header.json" >"$$work/json-paths"; \
  sort "$$work/json-paths" | uniq -d >"$$work/duplicate-paths"; test ! -s "$$work/duplicate-paths" || { echo "Duplicate MLX cache metadata." >&2; return 1; }; \
  tokens=$$(jq -er --argjson layers "$$layers" --argjson heads "$$heads" --argjson width "$$width" --argjson ctx "$$context" --argjson body "$$((size-header-8))" '$(strip $(RELAY_CACHE_SCHEMA))' "$$work/header.json"); \
  digest "$$state" >"$$work/cache.digest"; number "$$size" >"$$work/size"; number "$$tokens" >"$$work/tokens"; \
}; \
receipt() { codec receipt 4<"$${1:-$$work/before/profile}" 5<"$$work/cache.digest" 6<"$$work/size" 7<"$$work/tokens" <"$$work/layout"; }; \
fingerprint "$$work/before"
endef

relay-encode: ck
	@$(MLX_RELAY); \
	  test ! -e "$$cache" && test ! -L "$$cache" || { echo "Detached cache already exists." >&2; exit 1; }; \
	  head -c $$((context+1)) >"$$work/source"; test "$$(wc -c <"$$work/source")" -le "$$context" || { echo "Source exceeds this provider context budget." >&2; exit 1; }; iconv -f UTF-8 -t UTF-8 <"$$work/source" >/dev/null; codec layout <"$$work/source" >"$$work/layout"; \
	  codec prefix <"$$work/source" >"$$work/prefix"; bytes=$$(wc -c <"$$work/prefix"); \
	  test $$((bytes+256+1024)) -le "$$context" || { echo "Input exceeds the verified context window." >&2; exit 1; }; \
	  (cd "$$work"; "$$encoder" --model ./model --prompt - --prompt-cache-file "$$work/state.safetensors" <prefix) >&2; \
	  inspect_state "$$work/state.safetensors"; receipt >"$$work/receipt"; \
	  ./ck text translation/context.ck 3<"$$work/receipt" <"$$work/state.safetensors" >"$$work/manifest"; \
	  fingerprint "$$work/after"; cmp "$$work/before/profile" "$$work/after/profile"; \
	  link "$$work/state.safetensors" "$$cache"; cat "$$work/manifest"

relay-render: ck
	@$(MLX_RELAY); \
	  target=$${RELAY_TARGET:?set RELAY_TARGET to a language tag}; case "$$target" in *[!A-Za-z0-9-]*) echo "Invalid language tag." >&2; exit 2;; esac; \
	  test "$${#target}" -le 63; printf '%s\n' "$$target" | grep -Eq '^[A-Za-z]{2,8}(-[A-Za-z0-9]{1,8})*$$'; printf '%s' "$$target" >"$$work/tag"; \
	  cat >"$$work/manifest"; ./ck text translation/context-descriptor.ck <"$$work/manifest" >"$$work/expected"; \
	  codec geometry <"$$work/expected" >"$$work/layout"; cp "$$cache" "$$work/incoming"; inspect_state "$$work/incoming"; \
	  receipt >"$$work/receipt"; if ! cmp -s "$$work/receipt" "$$work/expected"; then \
	    ./ck text translation/mlx-policy-v1.ck >"$$work/policy.v1"; cat "$$work/before/runtime.list" "$$work/policy.v1" >"$$work/engine.v1.list"; digest "$$work/engine.v1.list" >"$$work/engine.v1"; \
	    codec profile <"$$work/before/context" 4<"$$work/before/weights" 5<"$$work/before/vocabulary" 6<"$$work/before/assets" 7<"$$work/engine.v1" >"$$work/profile.v1"; \
	    receipt "$$work/profile.v1" >"$$work/receipt"; cmp -s "$$work/receipt" "$$work/expected" || { echo "Detached state or local model differs from the sealed provider descriptor." >&2; exit 1; }; \
	  fi; ./ck text translation/materialize.ck 3<"$$work/manifest" 4<"$$work/receipt" <"$$work/incoming" >"$$work/state.safetensors" || { echo "Materializing the sealed numeric context failed." >&2; exit 1; }; \
	  codec target 4<"$$work/tag" <"$$work/layout" >"$$work/suffix"; bytes=$$(wc -c <"$$work/suffix"); budget=1024; \
	  test $$((tokens+bytes+256+budget)) -le "$$context" || { echo "Target exceeds the verified context window." >&2; exit 1; }; \
	  if test -s "$$work/suffix"; then (cd "$$work"; "$$decoder" --model ./model --prompt-cache-file "$$work/state.safetensors" --prompt - --temp 0 --seed 0 --max-tokens "$$budget" --verbose true <suffix) >"$$work/log"; \
	  count=$$(tail -3 "$$work/log" | sed -n '2s/^Generation: \([0-9][0-9]*\) tokens, .*/\1/p'); test -n "$$count" && test "$$count" -lt "$$budget" || { echo "Incomplete MLX generation." >&2; exit 1; }; \
	  awk 'NR==1{if($$0!="==========")exit 1;next} {a[NR%5]=$$0;if(NR>5)print a[(NR-4)%5]} END{if(NR<6 || a[(NR-3)%5]!="==========")exit 1}' "$$work/log" >"$$work/answer"; else printf "[END] END\n" >"$$work/answer"; fi; \
	  codec finish 4<"$$work/layout" <"$$work/answer" >"$$work/result" || { echo "Incomplete or inconsistent translation response." >&2; cat "$$work/result" >&2; exit 1; }; \
	  fingerprint "$$work/after"; cmp "$$work/before/profile" "$$work/after/profile"; cat "$$work/result"
