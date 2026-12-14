# Each turn has its own caller-supplied context. Only its trusted lexicon
# supplies executable meanings. Keep intermediate readings private to the caller.
export SANSKRIT_CONTEXT SANSKRIT_TURNS SANSKRIT_ENTRIES
.PHONY: sanskrit-turn sanskrit-read sanskrit-gloss

define SANSKRIT_COMMAND
set -eu; $(SAID) umask 077; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
  entries=$${SANSKRIT_ENTRIES:-"$$work/empty"}; \
  if test -z "$${SANSKRIT_ENTRIES:-}"; then printf '(list)' | ./ck text lens/to-canonical.ck lens/all.ck >"$$entries"; fi; \
  run() { printf '%s' "$$1" >"$$work/mode"; ./ck text translation/sanskrit-turn-codec.ck \
    3<"$$work/mode" >"$$work/result" || { cat "$$work/result" >&2; return 1; }; cat "$$work/result"; }
endef

sanskrit-turn: ck
	@$(SANSKRIT_COMMAND); cat >"$$work/source"; $(call REQUIRE_TRANSLATION_TEXT,$$work/source); \
	  run turn 4<"$${SANSKRIT_CONTEXT:?name the retained Sanskrit context}" <"$$work/source"

sanskrit-read: ck
	@$(SANSKRIT_COMMAND); run read 5<"$$entries"

sanskrit-gloss: ck
	@$(SANSKRIT_COMMAND); run gloss 4<"$${SANSKRIT_TURNS:?name the original list of attributed turns}" 5<"$$entries"
