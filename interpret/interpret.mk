# Text into another language on this Mac's GPU, with Hy-MT3-1.8B (spec/interpreting.md).
# make interpret SAYS='Good morning.' LANGUAGE=en TO=de prints JSON; FILE=letter.txt takes the text from a file.
# make interpret-sound SOUND=talk.m4a LANGUAGE=de TO=en hears the sound first (spec/hearing.md).
INTERPRET_MODEL ?= $(HOME)/models/hy-mt3/Hy-MT3-1.8B-Q4_K_M.gguf
INTERPRET_FROM ?= https://huggingface.co/tencent/Hy-MT3-1.8B-GGUF/resolve/main
INTERPRET_CK = CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=4294967296 ./ck text
INTERPRETS = interpret interpret-turn interpret-sound interpret-sound-turn interpret-pack interpret-known interpret-check
$(INTERPRETS): export INTERPRET_MODEL := $(INTERPRET_MODEL)
$(INTERPRETS): export INTERPRET_FROM := $(INTERPRET_FROM)
interpret interpret-turn interpret-sound interpret-sound-turn: export LANGUAGE := $(LANGUAGE)
interpret interpret-turn interpret-sound interpret-sound-turn: export TO := $(TO)
interpret interpret-turn: export SAYS := $(SAYS)
interpret interpret-turn: export FILE := $(FILE)
interpret-sound interpret-sound-turn: export SOUND := $(SOUND)

.PHONY: $(INTERPRETS)
.ck-interpret/native.metallib: ck model/packed-metal.ck interpret/metal.ck interpret/interpret.mk
	@set -eu; umask 077; test "$$(uname -sm)" = "Darwin arm64" || { echo "interpreting runs on Metal, on a Mac with Apple silicon" >&2; exit 1; }; \
	  mkdir -p .ck-interpret; for part in $(filter %.ck,$^); do $(INTERPRET_CK) $$part; echo; done >.ck-interpret/native.metal; \
	  xcrun -sdk macosx metal -std=macos-metal2.4 -c .ck-interpret/native.metal -o .ck-interpret/native.air; \
	  xcrun -sdk macosx metallib .ck-interpret/native.air -o .ck-interpret/new.metallib; mv .ck-interpret/new.metallib $@

# The weights are asked for by name, since they are 1.35 GB. They take their place after their digest is the one in interpret/packs.ck.
interpret-pack: ck
	@set -eu; umask 077; if test -s "$$INTERPRET_MODEL"; then echo "$$INTERPRET_MODEL is here"; exit 0; fi; set -- $$($(INTERPRET_CK) interpret/choose.ck); \
	  mkdir -p "$$(dirname "$$INTERPRET_MODEL")"; echo "fetching $$1, 1.35 GB, from $$INTERPRET_FROM" >&2; \
	  curl -fL "$$INTERPRET_FROM/$$1.gguf" -o "$$INTERPRET_MODEL.new"; digest=$$($(call model_digest,$$INTERPRET_MODEL.new)); \
	  test "$$digest" = "$$2" || { echo "$$1 is not the file interpret/packs.ck names: $$digest" >&2; exit 1; }; \
	  mv "$$INTERPRET_MODEL.new" "$$INTERPRET_MODEL"

# A file is read whole for its digest once, and again when its size, its time or its row has moved.
interpret-known: ck
	@set -eu; umask 077; mkdir -p .ck-interpret; test -s "$$INTERPRET_MODEL" || { echo "no weights at $$INTERPRET_MODEL: make interpret-pack fetches them, 1.35 GB" >&2; exit 1; }; \
	  now="$$(stat -L -f '%z %m %i' "$$INTERPRET_MODEL") $$INTERPRET_MODEL $$($(INTERPRET_CK) interpret/choose.ck)"; \
	  if test "$$now" != "$$(cat .ck-interpret/known 2>/dev/null)"; then digest=$$($(call model_digest,$$INTERPRET_MODEL)); \
	    test "$$digest" = "$${now##* }" || { echo "$$INTERPRET_MODEL is not the file interpret/packs.ck names: $$digest" >&2; exit 1; }; \
	    printf %s "$$now" >.ck-interpret/known; fi

define interpret_said
printf %s "$$INTERPRET_MODEL" >$$d/model; printf %s "$$LANGUAGE" >$$d/from; printf %s "$$TO" >$$d/to; \
	  $(INTERPRET_CK) interpret/run.ck 3<$$d/said 4<$$d/model 5<$$d/native.metallib 6<$$d/from 7<$$d/to </dev/null >$$d/told || \
	    { sed 's/^[a-z]* //' $$d/told | ./ck text lens/show-canonical.ck lens/all.ck >&2; exit 1; }; \
	  cat $$d/told; echo
endef

# One text at a time in a clone: its work files are written over by the next.
interpret: ck .ck-interpret/native.metallib
	@test -n "$$SAYS$$FILE" && test -n "$$TO" || { echo "make interpret SAYS='Good morning.' LANGUAGE=en TO=de" >&2; exit 1; }; \
	  lockf -k .ck-interpret/turn $(MAKE) -s interpret-turn

interpret-turn: interpret-known
	@set -eu; umask 077; d=.ck-interpret; if test -n "$$FILE"; then cat "$$FILE" >$$d/said; else printf %s "$$SAYS" >$$d/said; fi; \
	  $(interpret_said)

interpret-sound: ck .ck-interpret/native.metallib
	@test -n "$$SOUND" && test -n "$$TO" || { echo "make interpret-sound SOUND=path LANGUAGE=en TO=de" >&2; exit 1; }; \
	  lockf -k .ck-interpret/turn $(MAKE) -s interpret-sound-turn

interpret-sound-turn: interpret-known
	@set -eu; umask 077; d=.ck-interpret; $(MAKE) -s hear >$$d/heard; $(INTERPRET_CK) interpret/said.ck <$$d/heard >$$d/said; \
	  $(interpret_said)

# The answers of another engine over the same weights, kept in ground/interpret.ck, are the answers here. The same program holds the
# places of the weights, the tokens, the cuts and the refusals. The Mac says one sentence, and it is told as its words are.
interpret-check: ck .ck-interpret/native.metallib interpret-known
	@set -eu; umask 077; d=.ck-interpret; say -v Anna -o $$d/spoken.aiff 'Guten Morgen. Wo ist der Bahnhof?'; $(MAKE) -s interpret-sound SOUND=$$d/spoken.aiff LANGUAGE=de TO=en >$$d/check; \
	  printf %s "$$INTERPRET_MODEL" >$$d/checked; $(INTERPRET_CK) ground/interpret.ck 3<$$d/check 4<$$d/checked 5<$$d/native.metallib </dev/null >$$d/found || \
	    { sed 's/^[a-z]* //' $$d/found | ./ck text lens/show-canonical.ck lens/all.ck >&2; exit 1; }; cat $$d/found; echo
