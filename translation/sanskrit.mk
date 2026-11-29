# Each turn has its own caller-supplied context. Only its trusted lexicon
# supplies executable meanings. Keep intermediate readings private to the caller.
export SANSKRIT_CONTEXT SANSKRIT_TURNS
.PHONY: sanskrit-turn sanskrit-read sanskrit-gloss

define SANSKRIT_COMMAND
set -eu; umask 077; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
  run() { printf '%s' "$$1" >"$$work/mode"; ./ck text translation/sanskrit-turn-codec.ck \
    3<"$$work/mode" >"$$work/result" || { cat "$$work/result" >&2; return 1; }; cat "$$work/result"; }
endef

sanskrit-turn: ck
	@$(SANSKRIT_COMMAND); cat >"$$work/source"; iconv -f UTF-8 -t UTF-8 <"$$work/source" >/dev/null; \
	  run turn 4<"$${SANSKRIT_CONTEXT:?name the retained Sanskrit context}" <"$$work/source"

sanskrit-read: ck
	@$(SANSKRIT_COMMAND); run read

sanskrit-gloss: ck
	@$(SANSKRIT_COMMAND); run gloss 4<"$${SANSKRIT_TURNS:?name the original list of attributed turns}"
