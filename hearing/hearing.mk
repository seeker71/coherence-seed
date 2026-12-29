# Speech to text on this Mac's GPU, with the language packs of TinyASR (spec/hearing.md).
# make hear SOUND=talk.m4a LANGUAGE=de prints JSON: the text, and each word with its times.
HEARING_CACHE ?= $(HOME)/Library/Caches/coherence-seed/hearing
HEARING_FROM ?= https://huggingface.co/TelegramMessenger/TinyASR/resolve/main/models
LANGUAGE ?= en
hear hear-turn hear-pack: export HEARING_CACHE := $(HEARING_CACHE)
hear hear-turn hear-pack: export HEARING_FROM := $(HEARING_FROM)
hear hear-turn hear-pack: export LANGUAGE := $(LANGUAGE)
hear hear-turn: export SOUND := $(SOUND)
HEARING_CK = CK_NO_BOOT=1 CK_IMAGES= CK_MEMORY_BYTES=4294967296 ./ck text

.PHONY: hear hear-turn hear-pack hearing-check
.ck-hearing/native.metallib: ck hearing/metal.ck hearing/hearing.mk
	@set -eu; umask 077; test "$$(uname -sm)" = "Darwin arm64" || { echo "hearing runs on Metal, on a Mac with Apple silicon" >&2; exit 1; }; \
	  mkdir -p .ck-hearing; $(HEARING_CK) hearing/metal.ck >.ck-hearing/native.metal; \
	  xcrun -sdk macosx metal -std=macos-metal2.4 -c .ck-hearing/native.metal -o .ck-hearing/native.air; \
	  xcrun -sdk macosx metallib .ck-hearing/native.air -o .ck-hearing/new.metallib; mv .ck-hearing/new.metallib $@

# The pack that speaks LANGUAGE, fetched once. It takes its name in the cache after its digest is the one in hearing/packs.ck.
hear-pack: ck
	@set -eu; umask 077; row=$$(printf %s "$$LANGUAGE" | $(HEARING_CK) hearing/choose.ck) || { echo "no pack in hearing/packs.ck speaks $$LANGUAGE" >&2; exit 1; }; \
	  set -- $$row; pack="$$HEARING_CACHE/$$1.tzf"; new="$$HEARING_CACHE/$$1.new"; if test ! -s "$$pack"; then \
	    mkdir -p "$$HEARING_CACHE"; echo "fetching $$1, about 37 MB, from $$HEARING_FROM" >&2; curl -fsSL "$$HEARING_FROM/$$1.tzf.gz" -o "$$new.gz"; \
	    digest=$$($(call model_digest,$$new.gz)); test "$$digest" = "$$2" || { echo "$$1 is not the pack hearing/packs.ck names: $$digest" >&2; exit 1; }; \
	    gunzip -f "$$new.gz"; mv "$$new" "$$pack"; fi; printf %s "$$pack"

# One listener at a time in a clone: its work files are written over by the next.
hear: ck .ck-hearing/native.metallib
	@test -n "$$SOUND" || { echo "make hear SOUND=path LANGUAGE=en" >&2; exit 1; }; lockf -k .ck-hearing/turn $(MAKE) -s hear-turn

hear-turn:
	@set -eu; umask 077; d=.ck-hearing; $(MAKE) -s hear-pack >$$d/pack; \
	  afconvert -f WAVE -d LEI16@16000 -c 1 "$$SOUND" $$d/sound.wav; printf %s $$d/sound.wav >$$d/sound; printf %s "$$LANGUAGE" >$$d/language; \
	  $(HEARING_CK) hearing/run.ck 3<$$d/sound 4<$$d/pack 5<$$d/native.metallib 6<$$d/language </dev/null >$$d/heard || \
	    { sed 's/^[a-z]* //' $$d/heard | ./ck text lens/show-canonical.ck lens/all.ck >&2; exit 1; }; \
	  cat $$d/heard; echo

# The Mac says a text longer than one window, and the words heard are the words said. ground/hearing.ck also holds the edges of
# the pack, the words, the cuts and the sound file, over a small pack it makes.
HEARING_SAYS = This morning we walked along the river before the town was awake. The water was quiet, and the light came slowly over the hills. \
  A man was mending his boat near the old bridge. He told us that his father had built it many years ago, and that it had never let him down. \
  We asked him where he would go next. He laughed and said that he would follow the current until it stopped. Later we sat under a tree \
  and shared some bread and cheese. Two children ran past us with a small brown dog.
hearing-check: ck .ck-hearing/native.metallib
	@set -eu; umask 077; d=.ck-hearing; printf %s '$(HEARING_SAYS)' >$$d/said; say -v Samantha -o $$d/said.aiff -f $$d/said; \
	  $(MAKE) -s hear SOUND=$$d/said.aiff LANGUAGE=en >$$d/check; $(HEARING_CK) ground/hearing.ck 3<$$d/said 4<$$d/check >$$d/found || \
	    { sed 's/^[a-z]* //' $$d/found | ./ck text lens/show-canonical.ck lens/all.ck >&2; exit 1; }; cat $$d/found; echo
