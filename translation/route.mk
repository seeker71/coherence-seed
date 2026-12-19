# The student proposes. The default 27B observes meaning; NUMS grounds the
# observations and selects the provider. A fallback receives the original alone.
export ROUTE_READING ROUTE_STUDENT_PORT ROUTE_RECEIPT ROUTE_REVIEW_BANK ROUTE_QUALIFIER_MODE ROUTE_REPAIR_MODE
ROUTE_TEACHER_SHA256 ?= 14dd37b54fb4ac3240dde91549a6ac20ed00cf2716d6c542553f40662ead55b3

# A policy that translation/route.ck takes is written by one Form process, translation/route-live.ck: route.write with the provider of translation/live.ck, which
# posts each request through translation/http.ck to the student's socket or, unless the answers hold it, to the shared model
# provider's. The cache key includes the supplied weight and runtime identities and the request.
# It answers the receipt's length and the provider on a line, the receipt and the output, as ground/route-receipt.ck
# does; for another policy it answers nothing, and the recipe says so and exits 2.
define ROUTE_LIVE_FORM
printf %s "$$version" >"$$work/version"; printf '%s\n%s' "$$sock" $(LOCAL_MODEL_TIMEOUT) >"$$work/model"; printf '%s\n180' "$${ROUTE_STUDENT_SOCKET:-}" >"$$work/student"; printf %s "$$shared/answers" >"$$work/answers"; \
	    printf '%s %s %s' "$$reading_mode" "$$repair_mode" "$$qualifier_mode" >"$$work/modes"; printf '%s\n%s' "$$MEANING_GGUF" "$$runtime" >"$$work/digests"; \
	    if ./ck text translation/route-live.ck 3<"$$work/version" 4<"$$work/model" 5<"$$work/target" 6<"$$work/modes" 7<"$$work/student" 8<"$$work/answers" 9<"$$work/digests" 10<"$${ROUTE_REVIEW_BANK:-/dev/null}" <"$$work/utterance" >"$$work/answer"; then \
	      bound "$$shared/answers" $(MEANING_ANSWERS_BYTES); $(LOCAL_MODEL_CHECK); \
	      IFS=" " read -r size choice <"$$work/answer"; IFS= read -r header <"$$work/answer"; tail -c +$$(( $${#header} + 2 )) "$$work/answer" >"$$work/written"; \
	      if test "$$choice" = none && test -z "$${ROUTE_RECEIPT:-}"; then dest=$$(mktemp -d "$${TMPDIR:-/tmp}/translation-review.XXXXXXXX"); ROUTE_RECEIPT="$$dest/receipt.json"; fi; \
	      if test -n "$${ROUTE_RECEIPT:-}"; then stage=$$(mktemp "$$(dirname "$$ROUTE_RECEIPT")/.route.XXXXXXXX"); head -c "$$size" "$$work/written" >"$$stage"; $(ROUTE_KEEP); fi; \
	      tail -c +$$(( size + 1 )) "$$work/written" >"$$work/output"; $(ROUTE_OUTPUT); exit 0; fi; \
	    said=; IFS= read -r said <"$$work/answer" || :; case "$$said" in "nothing "*) echo "The route takes no such request." >&2; exit 2;; *) sed 's/^fault //' "$$work/answer" | ./ck text lens/show-canonical.ck lens/all.ck >&2; echo >&2; exit 1;; esac
endef

define ROUTE_RESOLVED
if test "$$choice" = none; then echo "Translation unresolved: no wording cleared the final review. Receipt: $$ROUTE_RECEIPT" >&2; exit 3; fi
endef
define ROUTE_OUTPUT
$(ROUTE_RESOLVED); cat "$$work/output" || exit 1
endef



.PHONY: translate-route-local translate-route-replay translate-route-verify
translate-route-local: LOCAL_MODEL_TIMEOUT = 900
translate-route-local: ck
	@$(ASSIST_SETUP); replay=no; version=$${ROUTE_POLICY_VERSION:-13}; if test -n "$${ROUTE_REVIEW_BANK:-}"; then version=$${ROUTE_POLICY_VERSION:-13}; case "$$version" in 8|9|10|11|12|13) :;; *) echo 'A review bank requires policy eight or later.' >&2; exit 2;; esac; fi; case "$$version" in 3|4|6|7|8|9|10|11|12|13) :;; *) echo 'ROUTE_POLICY_VERSION must be 3, 4, 6, 7, 8, 9, 10, 11, 12 or 13.' >&2; exit 2;; esac; \
	  reading_mode=$${ROUTE_READING:-ordinary}; case "$$reading_mode" in ordinary) :;; scene|linked) test "$$version" -ge 7 || { echo 'Scene readings require reviewed delivery.' >&2; exit 2; };; *) echo 'ROUTE_READING must be ordinary, scene or linked.' >&2; exit 2;; esac; \
	  repair_mode=$${ROUTE_REPAIR_MODE:-whole}; case "$$repair_mode" in whole) :;; anchored) test "$$version" -ge 8 || exit 2;; grounded) test "$$version" -ge 8 && test "$$reading_mode" != ordinary || { echo 'Grounded repairs require scene or linked review under policy eight or later.' >&2; exit 2; };; *) echo 'ROUTE_REPAIR_MODE must be whole, anchored or grounded.' >&2; exit 2;; esac; qualifier_mode=$${ROUTE_QUALIFIER_MODE:-conversation}; case "$$qualifier_mode" in conversation) :;; turn) test "$$version" -ge 7 || exit 2;; *) echo 'ROUTE_QUALIFIER_MODE must be conversation or turn.' >&2; exit 2;; esac; \
  entry=student; case "$${ROUTE_STUDENT_SOCKET:-}" in '') test "$$version" -ge 7 || { echo 'This policy requires the unix socket of a local student server in ROUTE_STUDENT_SOCKET.' >&2; exit 2; }; entry=teacher;; \
	    *) test -S "$$ROUTE_STUDENT_SOCKET" || { echo 'ROUTE_STUDENT_SOCKET names no unix socket.' >&2; exit 2; };; esac; \
	  if test -z "$${MEANING_GGUF:-}"; then MEANING_GGUF="$$HOME/models/qwen38-27b/Qwen3.8-27B-Q4_K_M.gguf"; fi; $(LOCAL_MODEL_ATTACH); \
	  test "$$(./ck text translation/hex-stdin.ck <"$$work/weights")" = "$(ROUTE_TEACHER_SHA256)" || { echo 'The reviewer weights differ from the configured 27B identity.' >&2; exit 1; }; \
	  $(ROUTE_LIVE_FORM)
# A receipt is put in place whole and never written over: a route asked to keep one where one stands says so and refuses.
ROUTE_KEEP = link "$$stage" "$$ROUTE_RECEIPT" 2>/dev/null || { rm -f "$$stage"; echo "The receipt $$ROUTE_RECEIPT exists already: a route never writes over a receipt." >&2; exit 1; }; rm -f "$$stage"
# A receipt of a policy that translation/route.ck replays is replayed by one Form process, which reads the receipt, the utterance
# and the target and starts no other; it answers nothing for a receipt of another policy, and the recipe says so and exits 2.
define ROUTE_REPLAY
printf %s "$$operation" >"$$work/mode" || exit 1; \
	  printf %s "$${ASSIST_TARGET:-}" >"$$work/target" || exit 1; : >"$$work/answer" || exit 1; \
	  if ./ck text translation/route-replay.ck >"$$work/answer" 3<"$$work/mode" 4<"$$ROUTE_RECEIPT" 5<"$$work/target" 6<"$${ROUTE_REVIEW_BANK:-/dev/null}"; then \
    IFS= read -r choice <"$$work/answer" || exit 1; \
    if test "$$operation" != translate-route-verify; then $(ROUTE_RESOLVED); fi; \
    tail -c +$$(( $${#choice} + 2 )) "$$work/answer" || exit 1; exit 0; fi; \
	  said=; IFS= read -r said <"$$work/answer" || :; case "$$said" in "nothing "*) echo "The route takes no such request." >&2; exit 2;; *) sed 's/^fault //' "$$work/answer" | ./ck text lens/show-canonical.ck lens/all.ck >&2; echo >&2; exit 1;; esac
endef
translate-route-replay translate-route-verify: ck
	@set -eu; $(SAID) umask 077; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; cat >"$$work/utterance"; operation=$@; { $(ROUTE_REPLAY); } <"$$work/utterance"
