export MEANING_OWNER MEANING_OCCURRENCE MEANING_LANGUAGE MEANING_EDITION MEANING_UTTERANCE MEANING_OFFERS MEANING_LABELS
.PHONY: meaning-utterance meaning-read meaning-extend meaning-voice

define MEANING_WORK
set -eu; umask 077; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; trap 'exit 1' HUP INT TERM
endef

meaning-utterance: ck
	@$(MEANING_WORK); \
	  printf %s "$${MEANING_OWNER:?set MEANING_OWNER to the attributed voice}" >"$$work/owner"; \
	  printf %s "$${MEANING_OCCURRENCE:?set MEANING_OCCURRENCE to the distinct turn}" >"$$work/turn"; \
	  printf %s "$${MEANING_LANGUAGE:-und}" >"$$work/language"; printf und >"$$work/target"; \
	  printf %s "$${MEANING_EDITION:-}" >"$$work/edition"; cat >"$$work/source"; \
	  iconv -f UTF-8 -t UTF-8 <"$$work/source" >/dev/null; \
	  ./ck text translation/utterance.ck 3<"$$work/language" 4<"$$work/target" 5<"$$work/owner" \
	    6<"$$work/turn" 7<"$$work/edition" <"$$work/source" >"$$work/result" || { cat "$$work/result" >&2; exit 1; }; \
	  cat "$$work/result"

meaning-read meaning-extend meaning-voice: ck
	@$(MEANING_WORK); mode=$(@:meaning-%=%); printf %s "$$mode" >"$$work/mode"; \
	  printf '(list)' | ./ck text lens/to-canonical.ck lens/all.ck >"$$work/empty"; \
	  printf no | ./ck text lens/to-canonical.ck lens/all.ck >"$$work/no"; \
	  case "$$mode" in extend|voice) : "$${MEANING_UTTERANCE:?name the independently retained utterance}";; esac; \
	  ./ck text translation/meaning-codec.ck 3<"$$work/mode" 4<"$${MEANING_UTTERANCE:-/dev/null}" \
	    5<"$${MEANING_OFFERS:-$$work/empty}" 6<"$${MEANING_LABELS:-$$work/empty}" \
	    7<"$${SANSKRIT_CONTEXT:-$$work/no}" >"$$work/result" || { cat "$$work/result" >&2; exit 1; }; \
	  cat "$$work/result"
