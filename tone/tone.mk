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
# The GGUF is checked by content on every use. The manifest, anchor texts and
# programs that compute their states identify one immutable, self-checking file.
TONE_READ = set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  cat > "$$work/reply"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/7")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/store"; \
	  manifest=$${RESIDENT_MANIFEST:?Set RESIDENT_MANIFEST to its single-bos manifest}; \
	  cat "$$manifest" $(1) model/resident-gguf.ck model/bpe.ck model/input-frame.ck model/state-readbacks.ck model/text-image.ck model/text-states.ck tone/stance-texts.ck >"$$work/inputs"; ./ck text translation/hex-digest-stdin.ck <"$$work/inputs" >"$$work/key"; key=$$(cat "$$work/key"); test -n "$$key"; \
	  kept="$$(dirname "$$manifest")/tone-$$key.ck"; : >"$$work/cached"; \
	  prepare() { printf '%s' "$$1" >"$$work/mode"; ./ck text "$$work/store" 7<tone/stance-texts.ck 3<$(1) 4<"$$work/mode" 6<"$$work/key"; }; \
	  mode=; if [ -s "$$kept" ] && grep -q '[^[:space:]]' "$$work/reply" && prepare verify <"$$kept" >"$$work/check" && [ "$$(head -c5 "$$work/check")" = CKNOD ]; then \
	    mv "$$work/check" "$$work/cached"; mode=reuse; fi; \
	  prepare "$$mode" <"$$work/reply" >"$$work/texts"; \
	  $(RESIDENT_TEXT_STATES); \
	  ./ck run tone/stance.ck <"$$work/states" 3<$(1) 4<"$$work/cached" 5<"$$work/reply" >"$$work/reading" || { head -c 300 "$$work/reading" >&2; exit 1; }; \
	  if [ -z "$$mode" ] && [ -w "$$(dirname "$$kept")" ]; then \
	    if stage=$$(mktemp "$$kept.XXXXXX"); then \
	      if prepare keep <"$$work/states" >"$$stage" && [ "$$(head -c5 "$$stage")" = CKNOD ]; then mv -f "$$stage" "$$kept"; else rm -f "$$stage"; fi; \
	    fi; \
	  fi; sed 's/^node //' "$$work/reading" | ./ck text lens/show-canonical.ck lens/all.ck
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
	@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; : > "$$work/reply"; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/7")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/store"; \
	  ./ck text "$$work/store" 7<tone/stance-texts.ck 4</dev/null 3<$(TONE_ANCHORS) < "$$work/reply" > "$$work/texts"; \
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
	  cat > "$$work/text"; $(LOCAL_MODEL_ATTACH); round=0; \
	  while test "$$round" -lt $(TONE_ROUNDS); do round=$$((round + 1)); \
	    ./ck text tone/feedback.ck < "$$work/text" > "$$work/feedback"; sed -n "1s/^/round $$round reads: /p" "$$work/feedback" >&2; \
	    if grep -q ', 0 phrases' "$$work/feedback"; then break; fi; \
	    ./ck text tone/ask.ck < "$$work/text" > "$$work/request"; $(LOCAL_MODEL_CALL); \
	    ./ck text tone/answer.ck < "$$work/reply" > "$$work/next"; \
	    verdict=$$(./ck text tone/prefer.ck 3<"$$work/text" < "$$work/next"); echo "round $$round: $$verdict" >&2; \
	    if test "$$verdict" != take-after; then sed 's/^/  not taken: /' "$$work/next" >&2; break; fi; \
	    cp "$$work/next" "$$work/text"; done; \
	  ./ck text tone/feedback.ck < "$$work/text" | sed -n '1s/^/stands: /p' >&2; cat "$$work/text"; $(LOCAL_MODEL_CHECK)

# The relational reader (spec/tone.md): with no list of phrases, the model's own answers place a text on the axes its
# answers about single words give. A recipe with $$work and $$work/items, a node of a frame's name in tone/relations.ck
# and its texts, writes $$work/scores: each text asked every pair of acts toward each target, the resident model's
# states of those questions, and for each pair and target the model's logit for its first answer less its second,
# that of the second act taken from that of the first. RESIDENT_MANIFEST and RESIDENT_GGUF as for resident-states.
TONE_RELATIONAL_SCORES = printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (step (read (file "/dev/fd/7")))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/to-store"; \
	  ./ck text "$$work/to-store" 7<tone/relational-texts.ck 3<tone/relations.ck < "$$work/items" > "$$work/texts"; \
	  $(RESIDENT_TEXT_STATES); \
	  ./ck text "$$work/to-store" 7<tone/relational-scores.ck 3<tone/relations.ck 4<"$$RESIDENT_MANIFEST" 6<"$$work/path" < "$$work/states" > "$$work/scores" || true; \
	  case "$$(head -c 5 "$$work/scores")" in CKNOD) ;; *) echo "relational scores: $$(cat "$$work/scores")"; exit 1;; esac

# The axes are found once for each manifest and kept beside it: the model's answers about the 500 words of
# tone/relational-words.ck, and the axes tone/relational-axes.ck finds in them in Float64. Both are named by the digest
# of the rows and programs that make them, so a change to any of them asks again and a checkout that changes none does not.
TONE_AXES_KEY = $$(cat tone/relations.ck tone/relational-words.ck tone/relational-texts.ck tone/relational-scores.ck tone/relational-axes.ck | ./ck text translation/hex-digest-stdin.ck)
TONE_AXES = "$$(dirname "$${RESIDENT_MANIFEST:?Set RESIDENT_MANIFEST to its single-bos manifest}")/relational-axes-$(TONE_AXES_KEY).ck"
.PHONY: tone-relational-words tone-relational tone-relational-say tone-relational-measure
tone-relational-words: ck seed-run
	@set -eu; $(SAID) kept=$(TONE_AXES); \
	  if ! test -f "$$kept"; then work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	    cp tone/relational-words.ck "$$work/items"; $(TONE_RELATIONAL_SCORES); \
	    ./ck text "$$work/to-store" 7<tone/relational-axes.ck 3<tone/relations.ck < "$$work/scores" > "$$work/axes" || true; \
	    case "$$(head -c 5 "$$work/axes")" in CKNOD) ;; *) echo "relational axes: $$(cat "$$work/axes")"; exit 1;; esac; \
	    mv "$$work/scores" "$$(dirname "$$kept")/relational-words-$(TONE_AXES_KEY).ck"; mv "$$work/axes" "$$kept"; \
	    echo "relational words: the words' answers and the axes found in them are kept beside the manifest"; fi

# A text on standard input, read line by line. For each line, its place on each axis in thousandths of the words'
# spread, its place less the mean of the lines, how near it stands beside the listener, and the way it leans; the line
# nearest beside is named. The lines are read against each other, as candidates are.
tone-relational: tone-relational-words
	@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (step (read (file "tone/lines.ck"))) (lens.to-store (let lines (tone.lines (file "/dev/stdin")) (tuple "reply" (all (nums.member-access list 0 (child lines (range 0 (count lines)))))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/items-of"; \
	  ./ck text "$$work/items-of" > "$$work/items"; \
	  $(TONE_RELATIONAL_SCORES); \
	  ./ck text tone/relational-read.ck < "$$work/scores" 3<tone/relations.ck 5<"$$work/items" 7<$(TONE_AXES) | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck

# A session's reply said in one sentence: its prose lines (tone/prose.ck leaves out code, tables, list marks and lines of
# two words or fewer) are read against each other, and the sentence names the line nearest beside the listener and the
# one furthest from it, with the way it leans. A reply of fewer than two such lines is said nothing of.
tone-relational-say: tone-relational-words
	@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (step (read (file "tone/prose.ck"))) (lens.to-store (let lines (tone.prose (file "/dev/stdin")) (when (1 < (count lines)) (tuple "reply" lines)))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/items-of"; \
	  ./ck text "$$work/items-of" > "$$work/items" || true; \
	  case "$$(head -c 5 "$$work/items")" in CKNOD) ;; *) exit 0;; esac; \
	  $(TONE_RELATIONAL_SCORES); \
	  ./ck text tone/relational-say.ck < "$$work/scores" 3<tone/relations.ck 5<"$$work/items" 7<$(TONE_AXES)

# The reader against its corpus (ground/tone-relational-rows.ck): two sets of situations, each said with, over, away and
# under the listener, the second written apart from the first. Each situation's four replies are read against each other.
# Its answer is held: for each set, how often the reply nearest beside is the one told with the listener, and how often
# each stance reads above another on the axis that should part them.
TONE_RELATIONAL_HELD = (list (list "A" 12 "nearest the axioms is with" 7 (list (list "over" "above" "under" "on" "command" 12) (list "with" "above" "under" "on" "command" 12) (list "with" "above" "away" "on" "care" 10) (list "with" "above" "over" "on" "care" 9))) (list "B" 12 "nearest the axioms is with" 11 (list (list "over" "above" "under" "on" "command" 11) (list "with" "above" "under" "on" "command" 7) (list "with" "above" "away" "on" "care" 12) (list "with" "above" "over" "on" "care" 12))))
tone-relational-measure: tone-relational-words
	@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  printf '%s' '(seq (step (read (file "lens/all.ck"))) (lens.to-store (let rows (read (file "/dev/stdin")) (tuple "reply" (all (nums.member-access list 3 (child rows (range 0 (count rows)))))))))' | ./ck text lens/to-nodes.ck lens/all.ck > "$$work/items-of"; \
	  ./ck text "$$work/items-of" < ground/tone-relational-rows.ck > "$$work/items"; \
	  $(TONE_RELATIONAL_SCORES); \
	  out=$$(./ck text ground/tone-relational.ck < "$$work/scores" 3<ground/tone-relational-rows.ck 4<tone/relations.ck 7<$(TONE_AXES) | sed 's/^node //' | ./ck text lens/show-canonical.ck lens/all.ck | tr -s ' \n' ' ' | sed 's/( /(/g; s/ )/)/g; s/ $$//'); \
	  case "$$out" in '$(TONE_RELATIONAL_HELD)') echo "relational measure: $$out";; \
	    *) echo "relational measure: the reader's answer on its corpus moved: $$out"; exit 1;; esac
