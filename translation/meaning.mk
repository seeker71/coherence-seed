# The text verdict is separate from a failure to read or validate the input.
define READ_TRANSLATION_TEXT
text_state=$$(./ck text translation/check-text.ck <"$(1)") || { echo 'NUMS could not validate the text input.' >&2; exit 1; }; \
case "$$text_state" in valid|invalid) :;; *) echo 'Unexpected NUMS text verdict.' >&2; exit 1;; esac
endef
REQUIRE_TRANSLATION_TEXT = $(call READ_TRANSLATION_TEXT,$(1)); test "$$text_state" = valid || { echo 'The input is not well-formed UTF-8.' >&2; exit 1; }

export MEANING_OWNER MEANING_OCCURRENCE MEANING_LANGUAGE MEANING_EDITION MEANING_UTTERANCE MEANING_OFFERS MEANING_LABELS
.PHONY: meaning-utterance meaning-read meaning-extend meaning-voice

define MEANING_WORK
set -eu; $(SAID) umask 077; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; trap 'exit 1' HUP INT TERM
endef

meaning-utterance: ck
	@$(MEANING_WORK); \
	  printf %s "$${MEANING_OWNER:?set MEANING_OWNER to the attributed voice}" >"$$work/owner"; \
	  printf %s "$${MEANING_OCCURRENCE:?set MEANING_OCCURRENCE to the distinct turn}" >"$$work/turn"; \
	  printf %s "$${MEANING_LANGUAGE:-und}" >"$$work/language"; printf und >"$$work/target"; \
	  printf %s "$${MEANING_EDITION:-}" >"$$work/edition"; cat >"$$work/source"; \
	  ./ck text translation/utterance.ck 3<"$$work/language" 4<"$$work/target" 5<"$$work/owner" \
	    6<"$$work/turn" 7<"$$work/edition" <"$$work/source" >"$$work/result" || { cat "$$work/result" >&2; exit 1; }; \
	  cat "$$work/result"

meaning-read meaning-extend meaning-voice: ck
	@$(MEANING_WORK); mode=$(@:meaning-%=%); printf %s "$$mode" >"$$work/mode"; \
	  run() { ./ck text translation/meaning-codec.ck 3<"$$work/mode" >"$$work/result" || { cat "$$work/result" >&2; return 1; }; }; \
	  if test "$$mode" != voice; then printf '(list)' | ./ck text lens/to-canonical.ck lens/all.ck >"$$work/empty"; fi; \
	  case "$$mode" in \
	    read) printf no | ./ck text lens/to-canonical.ck lens/all.ck >"$$work/no"; \
	      run 5<"$${MEANING_OFFERS:-$$work/empty}" 6<"$${MEANING_LABELS:-$$work/empty}" \
	          7<"$${SANSKRIT_CONTEXT:-$$work/no}" 8<"$${SANSKRIT_ENTRIES:-$$work/empty}";; \
	    extend) run 4<"$${MEANING_UTTERANCE:?name the independently retained utterance}" \
	      5<"$${MEANING_OFFERS:-$$work/empty}" 6<"$${MEANING_LABELS:-$$work/empty}";; \
	    voice) run 4<"$${MEANING_UTTERANCE:?name the independently retained utterance}";; \
	  esac; cat "$$work/result"
