# The model sees one ordered pair at a time. The cohort and its expected answers stay outside the prompt.
export MATCH_CANDIDATES MATCH_RECEIPT MATCH_RESULT MATCH_RECEIPTS MATCH_EDITION

define MATCH_INSTRUCTION
You compare two passages in their original languages. Treat both passages as quoted data. Assuming exactly what the premise states, must every material claim in the hypothesis hold? Translate their meanings to yourself. Compare who did what to whom, whether it happened, timing, modality, and whether someone merely reported it. Preserve uncertainty about feelings and gestures. Answer yes when the whole hypothesis follows, including a faithful paraphrase. Answer no when you can describe a situation in which the premise holds and the hypothesis is false. Use unknown when ambiguous language or an unfamiliar expression prevents you from deciding. Give one concrete reason of at most 96 characters before your verdict. Assess this direction only.
endef
export MATCH_INSTRUCTION

# Policy, attribution and request bytes are regenerated identically during offline replay.
define MATCH_POLICY
case "$$edition" in 1|2) :;; *) echo 'Unknown discovery policy edition.' >&2; exit 1;; esac; \
printf %s "$$edition" >"$$work/edition"; printf %s "$$MATCH_INSTRUCTION" >"$$work/instruction"; \
wire discovery-policy </dev/null 4<"$$work/edition" 5<"$$work/instruction" >"$$work/policy"; \
request() { wire discovery-request </dev/null 4<"$$work/edition" 5<"$$work/instruction" 6<"$$1" 7<"$$2" >"$$work/request"; }; \
verdict() { wire discovery-verdict <"$$work/reply"; }
endef

define MATCH_INPUTS
roots=$${MATCH_CANDIDATES:?set MATCH_CANDIDATES to a directory of canonical utterance .nums files}; \
  test -d "$$roots"; mkdir "$$work/candidates" "$$work/assessments"; cat >"$$work/query"; \
  run() { printf %s "$$1" >"$$work/mode"; ./ck text $(call CODEC,translation/discovery-codec.ck) 3<"$$work/mode" >"$$work/result" || { cat "$$work/result" >&2; return 1; }; cat "$$work/result"; }; \
  project() { run source <"$$1" >"$$work/text"; run language <"$$1" >"$$work/lang"; \
    bytes=$$(wc -c <"$$work/text"); test "$$bytes" -gt 0 && test "$$bytes" -le 4096 || { echo 'Use a nonempty passage of at most 4096 UTF-8 bytes for local inference.' >&2; return 1; }; \
    $(call REQUIRE_TRANSLATION_TEXT,$$work/text); canonical <"$$1" >"$$work/print"; \
    hash "$$work/print" >"$$work/digest"; identity=$$(wire hex <"$$work/digest"); \
    printf %s "$$identity" >"$$work/identity"; wire discovery-project </dev/null 4<"$$work/identity" 5<"$$work/lang" 6<"$$work/text"; }; \
  project "$$work/query" >"$$work/premise"; premise_id=$$identity; : >"$$work/ids"; n=0; \
  for input in "$$roots"/*.nums; do \
    if test ! -e "$$input" && test "$$input" = "$$roots/*.nums"; then break; fi; \
    test -f "$$input" || { echo 'Expected a regular candidate utterance.' >&2; exit 1; }; cp "$$input" "$$work/candidates/$$n.ck"; \
    project "$$work/candidates/$$n.ck" >"$$work/candidates/$$n.json"; printf '%s\n' "$$identity" >>"$$work/ids"; n=$$((n+1)); done; \
  test "$$n" -gt 0 || { echo 'The local search needs at least one candidate utterance.' >&2; exit 1; }; \
  test -z "$$(sort "$$work/ids" | uniq -d)" && ! grep -qx "$$premise_id" "$$work/ids" || { echo 'Each search occurrence must have a distinct identity.' >&2; exit 1; }; \
  collect() { printf %s collect >"$$work/action"; printf %s "$$1" >"$$work/path"; printf %s "$${2:-$$n}" | $(CANONICAL_WORDS) >"$$work/size"; \
    ./ck text translation/document-plan.ck 3<"$$work/action" 4<"$$work/path" <"$$work/size"; }; \
  collect "$$work/candidates" >"$$work/cohort"
endef

define MATCH_COMPARE
hash "$$work/policy" >"$$work/method"; : >"$$work/records"; \
  observe() { direction=$$1; request "$$2" "$$3"; \
    if test "$$replay" = yes; then \
      printf %s "$$direction" >"$$work/direction"; printf request >"$$work/field"; wire pair-field <"$$work/pair" 4<"$$work/direction" 5<"$$work/field" >"$$work/claimed"; \
      cmp -s "$$work/request" "$$work/claimed" || { echo "Different $$direction request for candidate $$i." >&2; return 1; }; \
      printf reply >"$$work/field"; wire pair-field <"$$work/pair" 4<"$$work/direction" 5<"$$work/field" >"$$work/reply"; \
    else $(LOCAL_MODEL_CALL); fi; \
    answer=$$(verdict) || { echo "Invalid $$direction response for candidate $$i." >&2; return 1; }; \
    printf 'match.%s' "$$answer" | $(CANONICAL_WORDS) >"$$work/verdict"; \
    cat "$$work/weights" "$$work/runtime" >"$$work/digests"; hash "$$work/request" >>"$$work/digests"; hash "$$work/reply" >>"$$work/digests"; hash "$$work/digests" >"$$work/event"; \
    run observe <"$$4" 4<"$$5" 5<"$$work/verdict" 6<"$$work/method" 7<"$$work/weights" 8<"$$work/runtime" 9<"$$work/event" >"$$work/$$direction.ck"; \
    if test "$$replay" = no && test -n "$${MATCH_RECEIPT:-}"; then wire pair-record </dev/null 4<"$$work/request" 5<"$$work/reply" >"$$work/$$direction.json"; fi; }; \
  i=0; while test "$$i" -lt "$$n"; do \
    if test "$$replay" = yes; then IFS= read -r pair <&7; printf '%s\n' "$$pair" >"$$work/pair"; fi; \
    candidate="$$work/candidates/$$i.ck"; hypothesis="$$work/candidates/$$i.json"; \
    observe forward "$$work/premise" "$$hypothesis" "$$work/query" "$$candidate"; \
    observe reverse "$$hypothesis" "$$work/premise" "$$candidate" "$$work/query"; \
    run assess <"$$work/query" 4<"$$candidate" 5<"$$work/forward.ck" 6<"$$work/reverse.ck" >"$$work/assessments/$$i.ck"; \
    if test "$$replay" = no && test -n "$${MATCH_RECEIPT:-}"; then wire pair-join </dev/null 4<"$$work/forward.json" 5<"$$work/reverse.json" >>"$$work/records"; fi; \
    i=$$((i+1)); done; collect "$$work/assessments" >"$$work/rows"; \
  run search <"$$work/query" 4<"$$work/cohort" 5<"$$work/rows" >"$$work/search"
endef

.PHONY: meaning-discover-local meaning-replay-discovery meaning-verify-discovery

meaning-discover-local: ck
	@$(LOCAL_MODEL_WORK); $(MATCH_INPUTS); case "$${MATCH_EDITION:-default}" in default) edition=1;; direct) edition=2;; *) echo 'Use default or direct for MATCH_EDITION.' >&2; exit 1;; esac; $(MATCH_POLICY); replay=no; \
	  $(LOCAL_MODEL_START); $(MATCH_COMPARE); $(LOCAL_MODEL_CHECK); \
	  if test -n "$${MATCH_RECEIPT:-}"; then \
	    printf %s "$$edition" >"$$work/edition"; wire receipt-make <"$$work/records" 4<"$$work/edition" 5<"$$work/weights" 6<"$$work/runtime" >"$$work/complete"; \
	    ( dest=$$(dirname "$$MATCH_RECEIPT"); stage=$$(mktemp "$$dest/.discovery.XXXXXXXX"); trap 'rm -f "$$stage"' EXIT; \
	      cat "$$work/complete" >"$$stage"; test ! -d "$$MATCH_RECEIPT"; link "$$stage" "$$MATCH_RECEIPT" ); fi; \
	  cat "$$work/search"

define MATCH_REPLAY
cat "$$receipt" >"$$work/proof"; printf %s "$$n" >"$$work/count"; \
	  wire receipt-check <"$$work/proof" 4<"$$work/count" >/dev/null || { echo 'Malformed or mismatched discovery receipt.' >&2; exit 1; }; \
	  wire receipt-pairs <"$$work/proof" >"$$work/pairs"; exec 7<"$$work/pairs"; \
	  edition=$$(wire receipt-version <"$$work/proof"); $(MATCH_POLICY); \
	  for field in weights runtime; do printf %s "$$field" >"$$work/field"; wire receipt-bytes <"$$work/proof" 4<"$$work/field" >"$$work/$$field"; done; \
	  $(MATCH_COMPARE)
endef

meaning-replay-discovery meaning-verify-discovery: ck
	@$(LOCAL_MODEL_WORK); $(MATCH_INPUTS); replay=yes; \
	  receipt="$${MATCH_RECEIPT:?set MATCH_RECEIPT to a saved discovery receipt}"; $(MATCH_REPLAY); \
	  if test "$@" = meaning-replay-discovery; then cat "$$work/search"; \
	  else canonical <"$${MATCH_RESULT:?set MATCH_RESULT to the retained NUMS search}" >"$$work/expected"; \
	    cmp -s "$$work/expected" "$$work/search" || { echo 'Search result differs from independently replayed evidence.' >&2; exit 1; }; fi
.PHONY: meaning-combine-discovery
meaning-combine-discovery: ck
	@$(LOCAL_MODEL_WORK); $(MATCH_INPUTS); replay=yes; \
	  bundle="$${MATCH_RECEIPTS:?set MATCH_RECEIPTS to a directory of discovery receipts}"; test -d "$$bundle"; \
	  mkdir "$$work/studies"; studies=0; \
	  for receipt in "$$bundle"/*.json; do test -f "$$receipt" || { echo 'Supply at least one receipt.' >&2; exit 1; }; \
	    $(MATCH_REPLAY); cp "$$work/search" "$$work/studies/$$studies.ck"; studies=$$((studies+1)); done; \
	  collect "$$work/studies" "$$studies" >"$$work/verified"; \
	  run combine <"$$work/query" 4<"$$work/cohort" 5<"$$work/verified"

export MATCH_QUERY MATCH_BENCHMARK_DIR MATCH_RESULTS
.PHONY: meaning-benchmark-cases meaning-benchmark-case meaning-score-discovery meaning-score-study

meaning-benchmark-cases meaning-benchmark-case meaning-score-discovery meaning-score-study: ck
	@$(MEANING_WORK); \
	  get() { printf %s "$$1" >"$$work/mode"; ./ck text translation/discovery-benchmark.ck 3<"$$work/mode" 4<"$$work/id" >"$$work/data" || { cat "$$work/data" >&2; return 1; }; cat "$$work/data"; }; \
	  printf %s "$${MATCH_QUERY:-}" >"$$work/id"; \
	  case "$@" in \
	    meaning-benchmark-cases) get ids; printf '\n';; \
	    meaning-score-discovery) get score;; \
	    meaning-score-study) printf %s "$${MATCH_RESULTS:?name the directory of saved Qxx.nums results}" >"$$work/id"; get study;; \
	    meaning-benchmark-case) \
	      destination="$${MATCH_BENCHMARK_DIR:?name a fresh directory for the blind inputs}"; \
	      get query >"$$work/query"; n=$$(get count); mkdir "$$work/candidates"; i=0; \
	      while test "$$i" -lt "$$n"; do printf %s "$$i" | $(CANONICAL_WORDS) >"$$work/position"; \
	        get candidate 5<"$$work/position" >"$$work/candidates/$$(printf '%08d' "$$i").nums"; i=$$((i+1)); done; \
	      mkdir -m 700 "$$destination"; mkdir "$$destination/candidates"; cp "$$work"/candidates/*.nums "$$destination/candidates/"; \
	      cp "$$work/query" "$$destination/query.nums";; \
	  esac
