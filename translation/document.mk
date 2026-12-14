# A document directory contains ordered detached states and its checked assembly manifest.
export RELAY_DOCUMENT RELAY_SECTION_BYTES
.PHONY: relay-document-encode relay-document-render

define RELAY_DOCUMENT_PATH
set -eu; $(SAID) umask 077; export LC_ALL=C; \
path=$${RELAY_DOCUMENT:?set RELAY_DOCUMENT to a private document directory outside the checkout}; \
parent=$$(cd "$$(dirname "$$path")" && pwd -P); name=$$(basename "$$path"); \
case "$$name" in ''|.|..|/) echo 'Choose a document directory name.' >&2; exit 2;; esac; \
doc="$$parent/$$name"; case "$$doc" in "$$(pwd -P)"|"$$(pwd -P)"/*) echo 'Keep detached document state outside the checkout.' >&2; exit 2;; esac; \
plan() { printf '%s' "$$1" >"$$work/mode"; ./ck text translation/document-plan.ck 3<"$$work/mode"; }; \
number() { printf '%s' "$$1" | ./ck text lens/to-canonical.ck lens/all.ck; }; \
collect() { printf '%s' "$$1" >"$$work/directory"; number "$$2" >"$$work/n"; plan collect 4<"$$work/directory" <"$$work/n"; }
endef

relay-document-encode: ck
	@$(RELAY_DOCUMENT_PATH); \
	  work=$$(mktemp -d "$$parent/.seed-document.XXXXXXXX"); owned=0; installed=0; published=0; \
	  cleanup() { \
	    if test "$$owned" = 1 && test "$$published" = 0; then \
	      while test "$$installed" -gt 0; do installed=$$((installed-1)); rm -f "$$doc/$$installed.state.safetensors"; done; \
	      rmdir "$$doc" 2>/dev/null || :; \
	    fi; rm -rf "$$work"; \
	  }; trap cleanup EXIT; trap 'exit 1' HUP INT TERM; \
	  mkdir "$$doc" || { echo 'Document directory must be new.' >&2; exit 1; }; owned=1; \
	  limit=$${RELAY_SECTION_BYTES:-$$(plan default)}; \
	  case "$$limit" in ''|0*|*[!0-9]*) echo "Use a canonical positive decimal section size." >&2; exit 2;; esac; \
	  test "$${#limit}" -le 19 && number "$$limit" >"$$work/limit" && canon=$$(plan size <"$$work/limit") && test "$$canon" = "$$limit" || { echo "Section size must be a representable integer of at least four bytes." >&2; exit 2; }; \
	  cat >"$$work/source"; $(call REQUIRE_TRANSLATION_TEXT,$$work/source); \
	  plan plan 4<"$$work/limit" <"$$work/source" >"$$work/plan" || { echo "Could not plan document sections." >&2; cat "$$work/plan" >&2; exit 1; }; \
	  plan bounds <"$$work/plan" >"$$work/bounds"; \
	  plan gaps <"$$work/plan" >"$$work/gaps"; mkdir "$$work/records"; \
	  while read -r start length; do \
	    dd if="$$work/source" of="$$work/section" bs=1 skip="$$start" count="$$length" 2>/dev/null; \
	    $(MAKE) --no-print-directory -s "RELAY_CACHE=$$work/section.safetensors" relay-encode <"$$work/section" >"$$work/records/$$installed.ck"; \
	    link "$$work/section.safetensors" "$$doc/$$installed.state.safetensors"; installed=$$((installed+1)); rm "$$work/section.safetensors"; \
	  done <"$$work/bounds"; \
	  collect "$$work/records" "$$installed" >"$$work/frames"; \
	  ./ck text translation/document.ck 3<"$$work/gaps" <"$$work/frames" >"$$work/document"; \
	  link "$$work/document" "$$doc/document.ck"; published=1

relay-document-render: ck
	@$(RELAY_DOCUMENT_PATH); work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; trap 'exit 1' HUP INT TERM; \
	  target=$${RELAY_TARGET:?set RELAY_TARGET to a language tag}; case "$$target" in *[!A-Za-z0-9-]*) echo 'Invalid language tag.' >&2; exit 2;; esac; \
	  test "$${#target}" -le 63; printf '%s\n' "$$target" | grep -Eq '^[A-Za-z]{2,8}(-[A-Za-z0-9]{1,8})*$$'; \
	  printf '%s' "$$target" | plan target >"$$work/tag"; \
	  test -d "$$doc" && test ! -L "$$doc" && test -f "$$doc/document.ck" && test ! -L "$$doc/document.ck" || { echo "Invalid document directory or manifest." >&2; exit 1; }; cp "$$doc/document.ck" "$$work/document"; \
	  count=$$(plan count <"$$work/document"); mkdir "$$work/replies"; \
	  i=0; while test "$$i" -lt "$$count"; do \
	    number "$$i" >"$$work/index"; plan frame 4<"$$work/index" <"$$work/document" >"$$work/manifest"; \
	    state="$$doc/$$i.state.safetensors"; test -f "$$state" && test ! -L "$$state" || { echo 'Missing detached state.' >&2; exit 1; }; \
	    link "$$state" "$$work/state.safetensors" 2>/dev/null || cp "$$state" "$$work/state.safetensors"; \
	    $(MAKE) --no-print-directory -s "RELAY_CACHE=$$work/state.safetensors" relay-render <"$$work/manifest" >"$$work/wording"; \
	    ./ck text translation/rendered.ck 3<"$$work/document" 4<"$$work/tag" 5<"$$work/index" <"$$work/wording" >"$$work/replies/$$i.ck"; \
	    rm "$$work/state.safetensors"; i=$$((i+1)); \
	  done; collect "$$work/replies" "$$count" >"$$work/all"; \
	  ./ck text translation/assemble.ck 3<"$$work/document" 4<"$$work/tag" <"$$work/all" >"$$work/wording"; cat "$$work/wording"
