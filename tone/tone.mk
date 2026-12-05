# The tone reader (spec/tone.md): a text's phrases read as waves on twelve bands, and the feedback a speaker,
# a person or a local model, can reword from. The reader, the feedback and the check of a rewording are nodes;
# these recipes only hand them a text.
.PHONY: tone-feedback tone-request tone-measure tone-turn
TONE_ROUNDS ?= 3

# A text on standard input; the phrases the reader hears meeting the reader from above, below or away.
tone-feedback: ck
	@./ck text tone/feedback.ck

# The same feedback with the instruction around it and the text after it, ready for any model or person.
tone-request: ck
	@./ck text tone/request.ck

# The reader against the gold of its corpus (ground/tone-corpus.ck): the set it was tuned on and the held-out set.
tone-measure: ck
	@./ck text tone/measure.ck

# The local model rewords a text from the feedback, for up to TONE_ROUNDS rounds. A rewording is taken only when it
# reads lower and is not empty, an echo, grown, short of a number or name, or holding a new one (tone.prefer);
# otherwise the text before it stands. Each round's reading goes to standard error, the text that stands to standard output. MEANING_GGUF
# names the weights, as for meaning-read-local.
tone-turn: ck
	@$(LOCAL_MODEL_WORK); \
	  cat > "$$work/text"; $(LOCAL_MODEL_START); round=0; \
	  while test "$$round" -lt $(TONE_ROUNDS); do round=$$((round + 1)); \
	    ./ck text tone/feedback.ck < "$$work/text" > "$$work/feedback"; sed -n "1s/^/round $$round reads: /p" "$$work/feedback" >&2; \
	    if grep -q ', 0 phrases' "$$work/feedback"; then break; fi; \
	    ./ck text tone/ask.ck < "$$work/text" > "$$work/request"; $(LOCAL_MODEL_CALL); \
	    ./ck text tone/answer.ck < "$$work/reply" > "$$work/next"; \
	    verdict=$$(./ck text tone/prefer.ck 3<"$$work/text" < "$$work/next"); echo "round $$round: $$verdict" >&2; \
	    if test "$$verdict" != take-after; then sed 's/^/  not taken: /' "$$work/next" >&2; break; fi; \
	    cp "$$work/next" "$$work/text"; done; \
	  ./ck text tone/feedback.ck < "$$work/text" | sed -n '1s/^/stands: /p' >&2; cat "$$work/text"; $(LOCAL_MODEL_CHECK)
