# The tone reader (spec/tone.md): a text's phrases read as waves on twelve bands, and the feedback a speaker,
# a person or a local model, can reword from. The reader, the feedback and the check of a rewording are nodes;
# these recipes only hand them a text.
.PHONY: tone-feedback tone-request tone-measure tone-turn
TONE_ROUNDS ?= 3

# A text on standard input; the phrases the reader hears meeting the reader from above, below or away.
tone-feedback: ck
	@./ck text tone/feedback.ck

# A text on standard input read by the resident model's own states, with no list of phrases. Each row of the anchors is a
# topic, a direction and a text, every topic saying one fact each way; the directions are learned from how the tellings
# of one topic differ (tone/stance.ck). First, how many anchors land at their own direction by what was learned from the
# other topics; then the directions' cosines to each other; then each line, the direction it is nearest and, for every
# direction, its cosine in thousandths and the word where it rose most, from the state at each word of the line.
# tone-states reads the stances with, over, away and under (tone/anchors.ck); tone-currents reads fear, control, power,
# force, manipulation, deception, inequality and protection beside a plain telling (tone/currents.ck). RESIDENT_MANIFEST
# and RESIDENT_GGUF as for resident-states.
.PHONY: tone-states tone-currents
TONE_READ = set -eu; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	  cat > "$$work/reply"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/7")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/store"; \
	  ./ck text "$$work/store" 7<tone/stance-texts.ck 3<$(1) < "$$work/reply" > "$$work/texts"; \
	  $(RESIDENT_TEXT_STATES); \
	  ./ck text tone/stance.ck < "$$work/states" 3<$(1) 5<"$$work/reply" | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck
tone-states: ck seed-run
	@$(call TONE_READ,tone/anchors.ck)
tone-currents: ck seed-run
	@$(call TONE_READ,tone/currents.ck)

# The anchors' directions held against the model's whole dictionary (tone/spectrum.ck), the names of the currents taken
# as hints only. Each way's direction, against the first way of the anchors, scores every word of the vocabulary through
# the logits stage of the resident image: what the model expects next after a sentence told that way. The words each
# pulls most are its seeds, and how many come back with each topic left out is set beside the same with the ways turned
# round in each topic. The seeds' rows of the word matrix are read on the GPU and taken apart into principal axes, each
# with its correlation with the word's place in the vocabulary and the words of the dictionary at its two ends. First,
# that the dictionary's highest word for the first anchor states is the model's own next token, and that the rows read
# agree with the logits stage. TONE_ANCHORS names the anchors; RESIDENT_MANIFEST and RESIDENT_GGUF as for resident-states.
.PHONY: tone-spectrum
TONE_ANCHORS ?= tone/currents.ck
tone-spectrum: ck seed-run
	@set -eu; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; : > "$$work/reply"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/7")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/store"; \
	  ./ck text "$$work/store" 7<tone/stance-texts.ck 3<$(TONE_ANCHORS) < "$$work/reply" > "$$work/texts"; \
	  $(RESIDENT_TEXT_STATES); \
	  ./ck text tone/spectrum.ck < "$$work/states" 3<$(TONE_ANCHORS) 4<"$$RESIDENT_MANIFEST" 6<"$$work/path" | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck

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
