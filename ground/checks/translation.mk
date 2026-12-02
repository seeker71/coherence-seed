define verify_translation_delivery
@set -eu; \
  work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; mkdir "$$work/private" "$$work/letters"; \
  word() { printf %s "$$1" | $(CANONICAL_WORDS); }; \
  word no >"$$work/none"; cp "$$work/none" "$$work/private/authority"; cp "$$work/none" "$$work/private/listening"; \
  g() { printf %s "$$1" >"$$work/mode"; ./ck text ground/circle-exchange.ck 3<"$$work/mode" 4<"$$work/$${4:-none}" <"$$work/$$2" >"$$work/$$3"; }; \
  change() { g change "$$2" update "$$3"; ./ck text "circle/$$1.ck" 3<"$$work/channel" <"$$work/update" >"$$work/$$4"; }; \
  word '"public translation reviewer"' >"$$work/actor"; word '"translation turn"' >"$$work/nonce"; \
  word "(inbox.channel \"public translation reviewer\" \"local review\" \"invited reader\" \"$$work/private\" \"$$work/letters\")" >"$$work/channel"; \
  ./ck text ground/translation-episode.ck >"$$work/study"; \
  ./ck text ground/translation-history.ck 3<"$$work/channel" <"$$work/study" >"$$work/model-option"; \
  amend() { printf %s "$$1" >"$$work/action"; ./ck text translation/choice.ck 3<"$$work/$$2" 4<"$$work/action" <"$$work/$$4" >"$$work/choice"; ./ck text translation/amend.ck 3<"$$work/study" 4<"$$work/$$3" 5<"$$work/actor" <"$$work/choice" >"$$work/$$5"; }; \
  draft() { ./ck text translation/scope.ck 3<"$$work/channel" 4<"$$work/$$1" <"$$work/$$2"; }; \
  refused() { expected=$$1; shift; rc=0; "$$@" >"$$work/refusal" || rc=$$?; test "$$rc" = 1; test "$$(cat "$$work/refusal")" = "fault $$(word "$$expected")"; }; \
  receive() { ./ck text circle/receive.ck 3<"$$work/channel" <"$$work/$$1" >"$$work/receipt"; g status receipt status; test "$$(cat "$$work/status")" = "$$(word "$$2")"; }; \
  g identity none genesis; amend attest study none model-option accepted; draft accepted accepted >"$$work/model-scope"; \
  g permit model-scope old-permit nonce; g ticket model-scope old-ticket nonce; change authorize old-permit genesis issued; \
  printf '%s' 'Kami boleh mendengarkan.' >"$$work/wording"; amend correct accepted accepted wording correction; refused lingua.stale draft correction accepted; \
  change authorize none issued withdrawn; change listen old-ticket genesis invited; receive old-ticket share.ungranted; \
  draft correction correction >"$$work/new-scope"; g permit new-scope new-permit nonce; g ticket new-scope new-ticket nonce; \
  test "$$(cat "$$work/old-ticket")" != "$$(cat "$$work/new-ticket")"; change authorize new-permit withdrawn granted; receive new-ticket inbox.paused; \
  set -- "$$work/letters/"*; test ! -e "$$1"; change listen new-ticket invited agreed; receive new-ticket inbox.accepted; receive new-ticket inbox.replayed; \
  set -- "$$work/letters/"*; test "$$#" = 1; cp "$$1" "$$work/published"; g bytes published received; cmp "$$work/wording" "$$work/received"; \
  amend decline correction correction none declined; refused share.ungranted draft declined declined; change authorize none granted stopped; receive new-ticket share.ungranted; \
  echo "translation: stale queued reading refused, original grant withdrawn, exact corrected wording reached only the newly invited recipient"
$(verify_unicode_rows)
$(verify_meaning_receipt)
$(verify_discovery_receipt)
$(verify_assist_receipt)
$(verify_route_receipt)
$(verify_route_replies)
$(verify_scene_reading)
$(verify_turn_bindings)
endef

# The rows of translation/unicode-categories.ck and translation/unicode-space.ck, held against jq, whose \p{..} and \s the
# shell's names check reads: jq answers the runs of each general category over every code point a JSON text can hold, its
# runs of \s, and the letter, punctuation and space classes at every first and last code point of a run;
# ground/unicode-held.ck answers whether the rows say the same, with counts of what was asked. Two plants, a run of
# another category and a class jq does not give, must be named.
define verify_unicode_rows
@$(MEANING_WORK); \
  jq -nr 'def at: if . >= 55296 then .+2048 else . end; ([range(0;1114112)|select(.<55296 or .>57343)]|implode) as $$s | ("Lu","Ll","Lt","Lm","Lo","Mn","Mc","Me","Nd","Nl","No","Pc","Pd","Ps","Pe","Pi","Pf","Po","Sm","Sc","Sk","So","Zs","Zl","Zp","Cc","Cf","Co","Cn") as $$c | $$s | match("\\p{"+$$c+"}+";"g") | "\(.offset|at) \(.offset+.length-1|at) \($$c)"' | sort -n >"$$work/runs"; \
  jq -nr 'def at: if . >= 55296 then .+2048 else . end; [range(0;1114112)|select(.<55296 or .>57343)]|implode|match("\\s+";"g")|"\(.offset|at) \(.offset+.length-1|at)"' >"$$work/spaces"; \
  awk '{print $$1; print $$2}' "$$work/runs" | sort -un | jq -r '. as $$c|[$$c]|implode|"\($$c) \(if test("[\\p{L}\\p{M}\\p{N}]") then 1 else 0 end) \(if test("\\p{P}") then 1 else 0 end) \(if test("\\s") then 1 else 0 end)"' >"$$work/classes"; \
  held() { ./ck text ground/unicode-held.ck 3<"$$work/$$1" 4<"$$work/spaces" 5<"$$work/$$2"; }; \
  answer=$$(held runs classes); case "$$answer" in "held: "*) :;; *) echo "unicode: $$answer" >&2; exit 1;; esac; \
  sed '100s/ Ll$$/ Lu/' "$$work/runs" >"$$work/planted"; test "$$(held planted classes)" = 'general category differs at 295: Ll to 295 here, Lu from 295 to 295 in jq'; \
  awk '!d && $$2==1 {$$2=0; d=1} {print}' "$$work/classes" >"$$work/planted"; test "$$(held runs planted)" = "the classes of 48 differ from jq's"; \
  echo "unicode: $$answer"
endef

# Reparse a retained provider reply with the ordinary offline verifier. The
# altered proposal is itself a valid NUMS document anchored to the same words.
define verify_meaning_receipt
@set -eu; umask 077; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
  evidence="$$work/receipt"; mkdir "$$evidence"; \
  word() { printf '%s' "$$1" | $(CANONICAL_WORDS); }; \
  source='Rani brought tea.'; \
  word "(lingua.utterance \"Mira\" \"tea at noon\" \"en\" \"und\" \"$$source\" \"fixture\")" >"$$work/voice"; \
  ./ck text lens/to-print.ck form/interchange.ck <"$$work/voice" | openssl dgst -sha256 -binary >"$$evidence/source-id"; \
  printf '%s' 'fixture GGUF' | openssl dgst -sha256 -binary >"$$evidence/weights"; \
  printf '%s' 'fixture runtime' | openssl dgst -sha256 -binary >"$$evidence/runtime"; \
  request() { jq -nc --arg source "$$source" --arg instruction "$$1" '{messages:[{role:"system",content:$$instruction},{role:"user",content:$$source}]}'; }; \
  request 'Describe who brought what.' >"$$evidence/request"; openssl dgst -sha256 -binary "$$evidence/request" >"$$work/request-hash"; \
  jq -nc --arg source "$$source" '{choices:[{finish_reason:"stop",message:{content:({readings:[{excerpt:$$source,relation:"bringing",roles:[{role:"agent",wording:"Rani"}]}]}|tojson)}}]}' >"$$evidence/reply"; \
  openssl dgst -sha256 -binary "$$evidence/reply" >"$$evidence/reply-hash"; printf '%s' propose >"$$work/mode"; \
  propose() { word "(list (meaning.suggestion \"$$source\" \"$$1\" (list (meaning.argument \"agent\" \"Rani\"))))" >"$$work/rows"; \
    ./ck text translation/meaning-model-codec.ck 3<"$$work/mode" 4<"$$evidence/weights" 5<"$$evidence/runtime" \
      6<"$$evidence/reply-hash" 7<"$$work/rows" 8<"$$evidence/reply" 9<"$$work/request-hash" <"$$work/voice"; }; \
  verify() { $(MAKE) -s meaning-verify-local MEANING_EVIDENCE_DIR="$$evidence" MEANING_DOCUMENT="$$work/$$1" <"$$work/voice"; }; \
  propose bringing >"$$work/recorded"; propose requesting >"$$work/altered"; verify recorded; \
  refused() { if verify "$$1" >"$$work/refusal" 2>&1; then echo "The offline verifier accepted $$2." >&2; exit 1; fi; \
    grep -Fq 'The document differs from the retained model reply.' "$$work/refusal" || { cat "$$work/refusal" >&2; exit 1; }; }; \
  refused altered 'an altered relation'; request 'Describe who asked for what.' >"$$evidence/request"; refused recorded 'a substituted system prompt'; \
  echo "translation: the exact provider receipt reproduced the reading and refused a substituted relation or system prompt"
endef

# Rebuild a whole candidate search from its two independently scoped HTTP exchanges. Before it, the kept digests and
# answers of the local model are planted in a folder of the check's: a file written again with its size and time put back
# is hashed again, and of three answers and a use the bound keeps the two used last.
define verify_discovery_receipt
@$(LOCAL_MODEL_WORK); shared="$$work/shared"; mkdir -p "$$shared/answers"; \
  printf aaaa >"$$work/w"; digest "$$work/w" >"$$work/d1"; touch -r "$$work/w" "$$work/when"; printf bbbb >"$$work/w"; touch -r "$$work/when" "$$work/w"; \
  digest "$$work/w" >"$$work/d2"; hash "$$work/w" | cmp -s - "$$work/d2" || { echo 'discovery: a file written again with its size and time put back kept its old digest' >&2; exit 1; }; \
  for k in 1 2 3; do printf 1234 >"$$shared/answers/$$k"; touch -t 20260101000$$k "$$shared/answers/$$k"; done; touch "$$shared/answers/1"; bound "$$shared/answers" 8; \
  test "$$(ls "$$shared/answers" | tr '\n' ' ')" = '1 3 ' || { echo 'discovery: the bound of the answers did not keep the two used last' >&2; exit 1; }; \
  mkdir "$$work/pool"; MATCH_CANDIDATES="$$work/pool"; export MATCH_CANDIDATES; \
  word() { printf %s "$$1" | $(CANONICAL_WORDS); }; \
  word '(lingua.utterance "test" "A" "en" "und" "It is quiet." no)' >"$$work/source-input"; \
  word '(lingua.utterance "test" "B" "fr" "und" "Tout est calme." no)' >"$$work/pool/a.nums"; \
  exec <"$$work/source-input"; $(MATCH_INPUTS); edition=1; $(MATCH_POLICY); \
  sample() { request "$$1" "$$2"; jq -nc --rawfile req "$$work/request" \
    '{request:$$req,reply:({choices:[{finish_reason:"stop",message:{role:"assistant",content:({reason:"Both describe quiet.",verdict:"yes"}|tojson)}}]}|tojson)}'; }; \
  sample "$$work/premise" "$$work/candidates/0.json" >"$$work/f"; sample "$$work/candidates/0.json" "$$work/premise" >"$$work/r"; \
  jq -n --slurpfile f "$$work/f" --slurpfile r "$$work/r" '{version:1,weights:("aa"*32),runtime:("bb"*32),pairs:[{forward:$$f[0],reverse:$$r[0]}]}' >"$$work/receipt"; \
  replay() { $(MAKE) --no-print-directory -s "$$1" MATCH_RESULT="$$work/saved" MATCH_RECEIPT="$$2" <"$$work/query"; }; \
  replay meaning-replay-discovery "$$work/receipt" >"$$work/saved"; replay meaning-verify-discovery "$$work/receipt"; \
  jq '.pairs[0].reverse.reply |= (fromjson | .choices[0].message.content |= (fromjson | .reason="Another explanation." | tojson) | tojson)' "$$work/receipt" >"$$work/edited"; \
  if replay meaning-verify-discovery "$$work/edited" >"$$work/rejected" 2>&1; then exit 1; fi; grep -Fq 'differs from independently replayed evidence' "$$work/rejected"; \
  jq '.pairs[0].forward.request=.pairs[0].reverse.request' "$$work/receipt" >"$$work/edited"; \
  if replay meaning-replay-discovery "$$work/edited" >"$$work/rejected" 2>&1; then exit 1; fi; grep -Fq 'Different forward request' "$$work/rejected"; \
  mkdir "$$work/studies"; cp "$$work/receipt" "$$work/studies/a.json"; \
  jq '.weights=("cc"*32) | .pairs[0].reverse.reply |= (fromjson | .choices[0].message.content |= (fromjson | .verdict="no" | tojson) | tojson)' "$$work/receipt" >"$$work/studies/b.json"; \
  chmod 400 "$$work/studies/"*.json; \
  $(MAKE) --no-print-directory -s meaning-combine-discovery MATCH_RECEIPTS="$$work/studies" <"$$work/query" >"$$work/joint"; \
  ./ck text lens/show-canonical.ck lens/all.ck <"$$work/joint" >"$$work/view"; grep -Fq match.conflict "$$work/view"; \
  echo 'discovery: replay refused changed evidence and kept a disagreement from two read-only provider receipts; a file written again with its size and time put back was hashed again, and the bound kept the answers used last'
endef

# Exercise both branches with retained provider exchanges and no model installation.
# Only the ground target substitutes the local transport.
.PHONY: ground-assist-receipt
ground-assist-receipt: LOCAL_MODEL_CALL = sample "$$stage" >"$$work/reply"
ground-assist-receipt: ck
	@$(ASSIST_SETUP); replay=no; version=$(or $(ROUTE_GROUND_VERSION),3); printf weights | openssl dgst -sha256 -binary >"$$work/weights"; \
	  printf runtime | openssl dgst -sha256 -binary >"$$work/runtime"; \
	  sample() { case "$$1" in direct) answer='Elle a accepté.';; capture) answer='{"cues":[{"excerpt":"declined","aspect":"refusal"}]}';; \
	    review.0) case "$(ASSIST_GROUND_RESPONSE)" in transport) printf '\377'; return 28;; malformed) printf '\377'; return 0;; esac; \
	      answer='{"state":"changed","excerpt":"accepté"}';; repair) answer='Elle a refusé.';; \
	    recheck.0) answer='{"state":"preserved","excerpt":"refusé"}';; *) return 1;; esac; \
	    jq -nc --arg answer "$$answer" --arg test "$(ASSIST_GROUND_RESPONSE)-$$1" '(if $$test=="boundary-review.0" then {note:(("a"*1014)+"’")} else {} end) + {choices:[{finish_reason:"stop",message:{role:"assistant",content:$$answer}}]}'; }; \
	  $(ASSIST_PIPELINE); $(ASSIST_SAVE_RECEIPT); cat "$$work/trace"

define verify_assist_receipt
@$(MEANING_WORK); export ASSIST_TARGET=fr; \
  printf %s 'She declined.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=turn MEANING_LANGUAGE=en >"$$work/u"; \
  run() { $(MAKE) --no-print-directory -s "$$1" ASSIST_RECEIPT="$$work/$$2" ASSIST_TRACE="$$work/trace" <"$$work/u"; }; \
  run ground-assist-receipt proof >"$$work/trace"; run translate-assist-verify proof; \
  printf %s 'Elle a refusé.' >"$$work/correct"; run translate-assist-replay proof >"$$work/out"; cmp "$$work/correct" "$$work/out"; \
  jq '.runtime+="\n"' "$$work/proof" >"$$work/altered"; \
  if run translate-assist-replay altered >"$$work/refusal" 2>"$$work/error"; then exit 1; fi; test ! -s "$$work/refusal"; \
  jq '.events[-1].reply += " "' "$$work/proof" >"$$work/altered"; \
  if run translate-assist-verify altered >"$$work/refusal" 2>&1; then echo 'Changed review bytes verified against the earlier trace.' >&2; exit 1; fi; \
  jq '.events[1].request=.events[0].request' "$$work/proof" >"$$work/altered"; \
  if run translate-assist-replay altered >"$$work/refusal" 2>&1; then echo 'Replay accepted a substituted capture request.' >&2; exit 1; fi; \
  jq '.events[2].reply |= (fromjson | .choices[0].finish_reason="length" | tojson) | .events=.events[:3]' "$$work/proof" >"$$work/incomplete"; \
  printf %s 'Elle a accepté.' >"$$work/direct"; run translate-assist-replay incomplete >"$$work/out"; cmp "$$work/direct" "$$work/out"; \
  jq '.events[3].reply="{\"transport_exit\":28,\"partial_reply\":\"\"}" | .events=.events[:4]' "$$work/proof" >"$$work/incomplete"; \
  run translate-assist-replay incomplete >"$$work/out"; cmp "$$work/direct" "$$work/out"; \
  for response in transport malformed; do \
    $(MAKE) --no-print-directory -s ground-assist-receipt ASSIST_GROUND_RESPONSE="$$response" ASSIST_RECEIPT="$$work/$$response" <"$$work/u" >"$$work/trace"; \
    run translate-assist-verify "$$response"; run translate-assist-replay "$$response" >"$$work/out"; cmp "$$work/direct" "$$work/out"; done; \
  for width in 4093 4094 4095 4096; do \
    test "$$(printf '%*s🌱' "$$width" '' | ./ck text translation/check-text.ck)" = valid; \
    test "$$(printf '%*s\360\237\214' "$$width" '' | ./ck text translation/check-text.ck)" = invalid; done; \
  $(MAKE) --no-print-directory -s ground-assist-receipt ASSIST_GROUND_RESPONSE=boundary ASSIST_RECEIPT="$$work/boundary" <"$$work/u" >"$$work/trace"; \
  jq -e '.events[2].reply | startswith("{\"note\":\""+("a"*1014)+"’")' "$$work/boundary" >/dev/null; \
  run translate-assist-verify boundary; run translate-assist-replay boundary >"$$work/out"; cmp "$$work/correct" "$$work/out"; \
  jq -e '.events[2].reply|fromjson|.transport_exit==28 and .partial_base64=="/w=="' "$$work/transport" >/dev/null; \
  jq -e '.events[2].reply|fromjson|.non_utf8_reply_base64=="/w=="' "$$work/malformed" >/dev/null; \
  echo 'translation: grounded revision selected, incomplete review and failed repair kept the original, altered evidence refused'
endef

# Exercise the live route with deterministic provider exchanges, then replay
# through the same public verifier. The ground source used here is "She declined."
# A policy ground/route-receipt.ck writes (translation/route.ck with the provider of ground/route-sample.ck) is written
# by one Form process; another policy runs the shell writer below. The reference of policies 2 to 7 is the receipts the shell wrote
# before its path was deleted, kept in ground/route-receipts.ck, each event once by its content id, and printed again by
# ground/route-reference.ck: they are changed only by a reviewed change, never by a check. A receipt is kept with
# ground/route-keep.ck (name on fd 3, receipt on fd 4, the new file on its output); keeping a kept one changes nothing.
.PHONY: ground-route-receipt
ground-route-receipt: ASSIST_PROVIDER_CALL = sample "$$stage" >"$$work/reply"
ground-route-receipt: ck
	@set -eu; umask 077; work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; cat >"$$work/utterance"; \
	  printf %s "$(or $(ROUTE_GROUND_VERSION),3)" >"$$work/version"; printf %s "$(ROUTE_GROUND)" >"$$work/fixture"; printf %s "$${ASSIST_TARGET:-}" >"$$work/target"; \
	  printf '%s %s %s' "$${ROUTE_READING:-ordinary}" "$${ROUTE_REPAIR_MODE:-whole}" "$${ROUTE_QUALIFIER_MODE:-conversation}" >"$$work/modes"; : >"$$work/answer"; \
	  if ./ck text ground/route-receipt.ck >"$$work/answer" 3<"$$work/version" 4<"$$work/fixture" 5<"$$work/target" 6<"$$work/modes" 7<"$${ROUTE_REVIEW_BANK:-/dev/null}" <"$$work/utterance"; then \
	    IFS=" " read -r size choice <"$$work/answer"; IFS= read -r header <"$$work/answer"; tail -c +$$(( $${#header} + 2 )) "$$work/answer" >"$$work/written"; \
	    if test -n "$${ROUTE_RECEIPT:-}"; then stage=$$(mktemp "$$(dirname "$$ROUTE_RECEIPT")/.route.XXXXXXXX"); head -c "$$size" "$$work/written" >"$$stage"; $(ROUTE_KEEP); fi; \
	    tail -c +$$(( size + 1 )) "$$work/written" >"$$work/output"; $(ROUTE_OUTPUT); exit 0; fi; \
	  said=; IFS= read -r said <"$$work/answer" || :; case "$$said" in "nothing "*) :;; *) sed 's/^fault //' "$$work/answer" | ./ck text lens/show-canonical.ck lens/all.ck >&2; echo >&2; exit 1;; esac; \
	  ( $(ROUTE_GROUND_SHELL) ) <"$$work/utterance"
define ROUTE_GROUND_SHELL
$(ASSIST_SETUP); replay=no; reading_mode=$${ROUTE_READING:-ordinary}; repair_mode=$${ROUTE_REPAIR_MODE:-whole}; qualifier_mode=$${ROUTE_QUALIFIER_MODE:-conversation}; version=$(ROUTE_GROUND_VERSION); printf weights | openssl dgst -sha256 -binary >"$$work/weights"; \
	  printf runtime | openssl dgst -sha256 -binary >"$$work/runtime"; \
	  sample() { finish=stop; case "$$1" in \
	    student) answer='Elle a refusé.'; case "$(ROUTE_GROUND)" in bank-context*) answer=$$(printf 'Nina a la clé.\nJe vais lui parler.\nIci.');; bank-carry) answer=$$(printf 'Elle a accepté.\nIci.');; name-change) answer='Nina: Elle a refusé.';; separate-additions) answer='Elle a refusé. La boîte est verte. Vous pouvez la copier.';; changed|failed-fallback) answer='Elle a accepté.';; link-correct|link-outside|scene-carry|scene-correct|truncated|final-correction|same-revision|name-punctuation|name-inside|split-compound) finish=length;; esac;; \
	    turn-source) answer='{"complete":true,"people":["narrator","she"],"turns":[{"speaker":1,"addressee":0}],"facts":[{"turn":1,"quote":"She declined.","voice":0,"hearer":0,"actor":2,"recipient":0,"force":"assertion","predicate":"decline"}]}';; \
	    turn-draft) actor=2; extra=''; case "$(ROUTE_GROUND)" in role-swap|corrected-extraction|false-witness) actor=-1;; two-findings|illegal-state|item-interrupted) actor=-1; extra='Possible additional refusal.';; unresolved-you|repair-role|wrong-repair) actor=-2;; invented|extra-interrupted) extra='Adds an instruction.';; esac; \
	      answer=$$(jq -nc --argjson a "$$actor" --arg extra "$$extra" --rawfile q "$$work/student-text" '{complete:true,extra:(if $$extra=="" then [] else [{turn:1,quote:$$q,claim:$$extra}] end),turns:[{speaker:1,addressee:0}],facts:[{id:1,turn:1,quote:$$q,voice:0,hearer:0,actor:$$a,recipient:0,force:"assertion"}]}'); \
	      if test "$(ROUTE_GROUND)" = separate-additions; then answer=$$(printf %s "$$answer" | jq -c '.facts[0].quote="Elle a refusé."|.extra=[{turn:1,quote:"La boîte est verte.",claim:"The box is green."},{turn:1,quote:"Vous pouvez la copier.",claim:"Permission to copy."}]'); fi;; \
	    role-source|role-draft) actor=2; quoted=$$(jq -r .anchor "$$work/role-input"); case "$$1/$(ROUTE_GROUND)" in role-draft/role-swap) actor=1;; role-source/false-witness) quoted='She promised.';; esac; \
	      answer=$$(jq -nc --argjson actor "$$actor" --arg q "$$quoted" '{sufficient:true,voice:1,hearer:0,actor:$$actor,recipient:0,force:"assertion",quote:$$q,reason:"Identified the person declining in this turn."}');; \
	    turn-item) kind=$$(jq -r .dispute.kind "$$work/turn-input"); verdict=drift; source_quote='She declined.'; case "$(ROUTE_GROUND)" in \
	      corrected-extraction) verdict=source-reading;; false-witness) verdict=source-reading; source_quote='She promised.';; \
	      separate-additions) verdict=shared-detail; if jq -e '.dispute.draft_quote=="Vous pouvez la copier."' "$$work/turn-input" >/dev/null; then verdict=drift; else source_quote='The box is green.'; fi;; \
	      extra-interrupted) finish=length;; illegal-state) verdict=shared-detail;; two-findings|item-interrupted) verdict=source-reading; if test "$$kind" = extra; then verdict=shared-detail; if test "$(ROUTE_GROUND)" = item-interrupted; then finish=length; fi; fi;; esac; \
	      answer=$$(jq -nc --arg kind "$$kind" --arg state "$$verdict" --arg sq "$$source_quote" --rawfile dq "$$work/student-text" '{state:$$state,source_quote:$$sq,reason:"Both turns identify the person refusing."} + (if $$kind=="extra" then {source_turn:1} else {draft_quote:$$dq} end)');; \
	    student-qualifiers-draft) if test "$(ROUTE_GROUND)" = scene-refer; then answer=$$(jq -c '{complete:true,turns:[.passage[]|{turn,observations:[]}]}' "$$work/qualifier-input"); else answer=$$(jq -c '{complete:true,turns:[.passage[]|{turn,observations:[{quote:.text,meaning:"The speaker reports refusal."}]}]}' "$$work/qualifier-input"); fi;; \
	    student-qualifiers-source|final-qualifiers-source|final-qualifiers-draft) answer=$$(jq -c --arg fixture "$(ROUTE_GROUND)" '{complete:true,turns:[.passage[]|{turn,observations:[{quote:(if ($$fixture|startswith("qualifier-")) then "omitted ... words" else .text end),meaning:"Check the act."}]}]}' "$$work/qualifier-input");; \
	    *links-plan-*) answer='{"complete":true,"links":[{"earlier_turn":1,"earlier_role":"the person who received the key","later_turn":2,"later_role":"the person being asked"}]}';; \
	    *links-read-*) answer=$$(jq -c --arg fixture "$(ROUTE_GROUND)" '{complete:true,links:[{id:1,earlier_quote:"Mara",later_quote:(.passage[1].text|if $$fixture=="link-outside" and contains("Nina") then . elif contains("Nina") then "Nina" elif contains("Mara") then "Mara" else "her" end),relationship:(if .passage[1].text=="Je vais demander à Nina." then "distinct" else "shared" end),reason:"The two turns identify the recipient and the addressee."}]}' "$$work/link-question");; \
	    scene-ground|final-scene-ground) answer=$$(jq -c '.premise.current.text as $$q|{checks:[.claim.observations[]|{id,state:"supported",premise_quote:$$q}]}' "$$work/scene-question");; \
	    grounds|final-grounds) answer=$$(jq -c --arg fixture "$(ROUTE_GROUND)" '{rows:map({id,state:(if $$fixture=="reason-conflict" and .side=="source" then "unsupported" else "supported" end)})}' "$$work/arguments");; \
	    names-source|names-draft|final-names-source|final-names-draft) answer=$$(jq -c '{complete:true,turns:[.passage[]|{turn,segments:(if (.text|contains(":")) then (.text|index(":")) as $$i|[{kind:"name",text:.text[0:$$i]},{kind:"other",text:.text[$$i:]}] else [{kind:"other",text:.text}] end)}]}' "$$work/identity-input"); if test "$(ROUTE_GROUND)/$$1" = split-compound/final-names-source; then answer='{"complete":true,"turns":[{"turn":1,"segments":[{"kind":"other","text":"Invitez "},{"kind":"name","text":"Anne"},{"kind":"name","text":"Marie"},{"kind":"other","text":"."}]}]}'; fi; if test "$$1" = final-names-draft; then case "$(ROUTE_GROUND)" in name-punctuation) answer=$$(printf %s "$$answer"|jq -c '(.turns[].segments[]|select(.kind=="other").text)|=gsub("«";"")');; name-inside) answer=$$(printf %s "$$answer"|jq -c '(.turns[].segments[]|select(.kind=="name").text)|=gsub("’";"")');; esac; fi;; \
	    coverage-source|coverage-draft|final-coverage-source|final-coverage-draft) state=supported; case "$$1" in final-coverage-*) if jq -e '(.premise+.claim)|any(.text=="Elle a accepté.")' "$$work/bilateral-input" >/dev/null; then state=unsupported; fi;; esac; if test "$(ROUTE_GROUND)/$$1" = asymmetric/coverage-draft; then state=unsupported; fi; \
	      answer=$$(jq -nc --arg stage "$$1" --arg fixture "$(ROUTE_GROUND)" --arg st "$$state" --slurpfile ctx "$$work/bilateral-input" '{complete:true,target_language_ok:true,turns:[$$ctx[0].premise[] as $$p|{turn:$$p.turn,state:$$st,premise_quote:$$p.text,claim_quote:$$ctx[0].claim[$$p.turn-1].text,reason:"Compared the stated action and its participants."}]}');; \
	    repair) id=1; test "$(ROUTE_GROUND)" != wrong-repair || id=2; \
	      answer=$$(jq -nc --argjson id "$$id" '{facts:[{id:$$id,turn:1,quote:"Elle a refusé.",voice:0,hearer:0,actor:2,recipient:0,force:"assertion"}]}');; \
	    obligations) answer=$$(jq -nc --slurpfile f "$$work/facets" '{complete:true,facets:(reduce $$f[0][] as $$k ({};.[$$k]=[{excerpt:"She declined.",aspect:"Keep her refusal."}]))}'); \
	      if test "$(ROUTE_GROUND)" = missing-facet; then answer=$$(printf %s "$$answer"|jq -c 'del(.facets.consent)'); fi;; \
	    compare) state=preserved; quote='refusé'; extra=''; case "$(ROUTE_GROUND)" in changed|failed-fallback) state=changed; quote='accepté';; unknown) state=uncertain; quote='';; ungrounded) quote='jamais';; addition) extra='Unattributed permission in another turn.';; esac; \
	      answer=$$(jq -nc --arg state "$$state" --arg quote "$$quote" --arg extra "$$extra" '{unaccounted:$$extra,marks:[range(5)|{index:.,state:$$state,excerpt:$$quote}]}'); if test "$$version" -ge 5; then answer=$$(printf %s "$$answer" | jq -c '.complete=true | .unaccounted=(if .unaccounted=="" then [] else [{source_understanding:"No permission.",draft_understanding:"Permission.",consequence:.unaccounted}] end)'); if test "$(ROUTE_GROUND)" = unresolved-audit; then answer=$$(printf %s "$$answer" | jq -c '.complete=false'); fi; fi;; \
	    scene-context-review|scene-context-confirm|student-text-context-review|student-text-context-confirm|final-text-context-review|final-text-context-confirm) answer=$$(jq -c --arg fixture "$(ROUTE_GROUND)" --arg stage "$$1" '{state:(if $$fixture=="scene-carry" then "persists" elif $$fixture=="bank-context-stale" and $$stage=="final-text-context-review" then "cleared" elif (.candidate[0].text|contains("Nina")) then "persists" else "cleared" end),reason:"The opening turn identifies who will be addressed.",citations:[. as $$q|.requested_turns[] as $$n|{turn:$$n,source_quote:$$q.source[$$n-1].text,draft_quote:(if $$fixture=="bank-context-open" then "Missing words." elif $$fixture=="bank-context-thin" and $$n==1 then "la clé." else $$q.candidate[$$n-1].text end)}]}' "$$work/context-question");; \
	    final-edit-scope) answer=$$(jq -c '{spans:[.witnesses[]|{id,quote:(if .quote|contains("Nina") then "Nina" else .quote end),use:"edit"}]}' "$$work/scope-question");; \
	    final-wording-edits) case "$(ROUTE_GROUND)" in link-correct) answer='{"edits":[{"turn":2,"before":"Nina","after":"Mara"}]}';; link-outside) answer='{"edits":[{"turn":2,"before":"demander","after":"parler"}]}';; bank-context-line-edit) answer='{"edits":[{"turn":1,"before":"Nina","after":"Mara\u2028Ici."}]}' ;; bank-context-foreign-edit) answer='{"edits":[{"turn":3,"before":"Ici.","after":"Là."}]}' ;; *) answer='{"edits":[{"turn":1,"before":"Oui, Nina","after":"Mara"}]}' ;; esac;; \
    final-revision) answer='Elle a dit non.'; case "$(ROUTE_GROUND)" in link-correct|link-outside) answer=$$(printf 'Mara a reçu la clé.\nJe vais demander à Mara.');; scene-carry) answer='Elle a accepté. Oui.';; bank-context-recurs) answer=$$(printf 'Oui, Nina a la clé.\nJe vais lui parler.\nJuste ici.');; bank-context*) answer=$$(printf 'Mara a la clé.\nJe vais lui parler.\nIci.');; esac; if test "$(ROUTE_GROUND)" = bank-carry; then answer=$$(printf 'Elle a accepté.\nIci encore.'); fi; if test "$(ROUTE_GROUND)" = same-revision; then answer=$$(printf '\nElle a accepté.'); fi;; \
	    fallback) answer='Elle a dit non.'; case "$(ROUTE_GROUND)" in link-correct|link-outside) answer=$$(printf 'Mara a la clé.\nJe vais demander à Nina.');; bank-context-stale|bank-context-recurs|bank-context-foreign-edit|bank-context-line-edit) answer=$$(printf 'Oui, Nina a la clé.\nJe vais lui parler.\nIci.');; bank-context*) answer=$$(printf 'Mara a la clé.\nJe vais lui parler.\nIci.');; split-compound) answer='Invite Anne, Marie.';; name-punctuation) answer='Mina: «Elle a dit non.»';; name-inside) answer='O’Brien: Elle a dit non.';; bank-carry) answer=$$(printf 'Elle a accepté.\nIci !');; scene-carry|scene-correct|final-correction|same-revision) answer='Elle a accepté.';; esac; if test "$(ROUTE_GROUND)" = failed-fallback; then finish=length; fi;; *) return 1;; esac; \
	    jq -nc --arg answer "$$answer" --arg finish "$$finish" '{choices:[{finish_reason:$$finish,message:{role:"assistant",content:$$answer}}]}'; }; \
	  $(ROUTE_PIPELINE); $(ROUTE_SAVE); $(ROUTE_OUTPUT)
endef

# Hold the language and the text of each reading to its side of the actual delivery.
define verify_scene_reading
@$(MEANING_WORK); said() { grep -Fq "$$1" "$$work/error" || { printf "The route was to say \"%s\" on its errors; it said:\n" "$$1" >&2; cat "$$work/error" >&2; exit 1; }; }; export ASSIST_TARGET=fr; \
  printf 'She declined.' | $(MAKE) -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=scene MEANING_LANGUAGE=en >"$$work/u"; \
  export ROUTE_GROUND_VERSION=9; \
  for fixture in clean scene-refer scene-carry scene-correct scene-student; do \
    case "$$fixture" in clean) kept=scene-clean;; *) kept=$$fixture;; esac; name=$${kept#scene-}; \
    export ROUTE_RECEIPT="$$work/$$name"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" ROUTE_READING=scene <"$$work/u" >"$$work/out" 2>"$$work/error"; then \
        test "$$fixture" != scene-carry; \
        case "$$fixture" in clean) printf 'Elle a refus\303\251.' >"$$work/wanted";; scene-student) printf 'Elle a refus\303\251. Oui.' >"$$work/wanted";; *) printf 'Elle a dit non.' >"$$work/wanted";; esac; cmp "$$work/wanted" "$$work/out"; \
      elif test "$$fixture" = scene-carry; then test ! -s "$$work/out"; said 'Translation unresolved'; \
      else cat "$$work/error"; exit 1; fi; done; \
    printf %s "$$kept" >"$$work/kept-name"; ./ck text ground/route-reference.ck 3<"$$work/kept-name" >"$$work/$$name.shell"; cmp "$$work/$$name.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$name.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/kept-name" 4<"$$work/$$name.shell" | cmp - ground/route-receipts.ck; done; \
  plant() { if ROUTE_RECEIPT="$$work/plant" $(MAKE) --no-print-directory -s translate-route-replay <"$${3:-$$work/u}" >"$$work/out" 2>"$$work/error"; then echo "A planted route verified: $$1" >&2; exit 1; fi; test ! -s "$$work/out"; said "$$2"; }; \
  perl -pe 's/^  "reading": "scene",\n//' "$$work/clean" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/clean"; plant ordinary-reading 'route.refused "coverage-source"'; \
  perl -pe 's/(state[\\"]+:[\\"]+)cleared/$${1}persists/g' "$$work/student" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/student"; plant context-reply 'route.refused "final-revision"'; \
  perl -pe 's/"verdict": "persists"/"verdict": "cleared"/' "$$work/carry" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/carry"; plant carried-verdict 'route.refused "decision"'; \
  printf 'Mara has the key.\nI will ask her.' | $(MAKE) -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=links MEANING_LANGUAGE=en >"$$work/linked-source"; \
  for fixture in clean link-correct; do \
    case "$$fixture" in clean) kept=link-clean; utterance="$$work/u"; printf 'Elle a refus\303\251.' >"$$work/wanted";; *) kept=link-whole; utterance="$$work/linked-source"; printf 'Mara a re\303\247u la cl\303\251.\nJe vais demander \303\240 Mara.' >"$$work/wanted";; esac; \
    export ROUTE_RECEIPT="$$work/$$kept"; \
    for reader in ground-route-receipt translate-route-replay; do \
      $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" ROUTE_READING=linked <"$$utterance" >"$$work/out"; cmp "$$work/wanted" "$$work/out"; done; \
    printf %s "$$kept" >"$$work/kept-name"; ./ck text ground/route-reference.ck 3<"$$work/kept-name" >"$$work/$$kept.shell"; cmp "$$work/$$kept.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$kept.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/kept-name" 4<"$$work/$$kept.shell" | cmp - ground/route-receipts.ck; done; \
  perl -pe 's/(relationship[\\"]+:[\\"]+)distinct/$${1}shared/g' "$$work/link-whole" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-whole"; plant linked-reading 'route.refused "events"' "$$work/linked-source"; \
  perl -pe 's/"differs"/"agrees"/' "$$work/link-whole" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-whole"; plant linked-comparison 'route.refused "decision"' "$$work/linked-source"; \
  perl -pe 's/^  "reading": "linked",\n//' "$$work/link-whole" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-whole"; plant ordinary-linked 'route.refused "final-qualifiers-source"' "$$work/linked-source"; \
  for fixture in link-correct link-outside; do \
    case "$$fixture" in link-correct) kept=link-grounded;; *) kept=link-outside;; esac; \
    export ROUTE_RECEIPT="$$work/$$kept"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" ROUTE_GROUND_VERSION=9 ROUTE_READING=linked ROUTE_REPAIR_MODE=grounded <"$$work/linked-source" >"$$work/out" 2>"$$work/error"; then \
        test "$$fixture" = link-correct; printf 'Mara a la cl\303\251.\nJe vais demander \303\240 Mara.' >"$$work/wanted"; cmp "$$work/wanted" "$$work/out"; \
      elif test "$$fixture" = link-outside; then test ! -s "$$work/out"; said 'Translation unresolved'; \
      else cat "$$work/error"; exit 1; fi; done; \
    printf %s "$$kept" >"$$work/kept-name"; ./ck text ground/route-reference.ck 3<"$$work/kept-name" >"$$work/$$kept.shell"; cmp "$$work/$$kept.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$kept.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/kept-name" 4<"$$work/$$kept.shell" | cmp - ground/route-receipts.ck; done; \
  perl -pe 's/"use": "edit"/"use": "open"/' "$$work/link-grounded" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-grounded"; plant grounded-scope 'route.refused "decision"' "$$work/linked-source"; \
  perl -pe 's/"status": "applied"/"status": "no-change"/' "$$work/link-grounded" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-grounded"; plant grounded-edit-status 'route.refused "decision"' "$$work/linked-source"; \
  perl -pe 's/"repair_mode": "grounded"/"repair_mode": "anchored"/' "$$work/link-grounded" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-grounded"; plant grounded-mode 'route.refused "final-revision"' "$$work/linked-source"; \
  perl -pe 's/"status": "unresolved"/"status": "no-change"/' "$$work/link-outside" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-outside"; plant outside-status 'route.refused "decision"' "$$work/linked-source"; \
  perl -pe 's/"quote": "Nina"/"quote": "Je"/' "$$work/link-outside" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-outside"; plant outside-scope 'route.refused "decision"' "$$work/linked-source"; \
  for item in carry correct; do \
    ROUTE_RECEIPT="$$work/$$item" $(MAKE) -s translate-route-verify <"$$work/u" >"$$work/verdict"; \
    receipt_id=$$(openssl dgst -sha256 -binary "$$work/$$item"|xxd -p -c32); \
    jq -e --arg id "$$receipt_id" --slurpfile r "$$work/$$item" '.=={receipt_sha256:$$id,provider:$$r[0].decision.provider,output_sha256:$$r[0].decision.output_sha256}' "$$work/verdict" >/dev/null; \
  done; \
  export ROUTE_RECEIPT="$$work/correct"; \
  jq '.reviewer_weights+="\n"' "$$ROUTE_RECEIPT" >"$$work/bad-id"; \
  if $(MAKE) -s translate-route-verify ROUTE_RECEIPT="$$work/bad-id" <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; test ! -s "$$work/out"; \
  jq 'del(.reading)' "$$ROUTE_RECEIPT" >"$$work/altered"; \
  for operation in translate-route-replay translate-route-verify; do \
    if $(MAKE) -s "$$operation" ROUTE_RECEIPT="$$work/altered" <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; test ! -s "$$work/out"; done; \
  $(verify_json_codec)
endef

# A receipt the route has just written, read and printed in form against jq, its reference; the edge cases and the
# refusals are ground/vectors.ck's, run in the full run.
define verify_json_codec
for mode in pretty compact; do printf %s "$$mode" >"$$work/json-mode"; flag=; test "$$mode" = pretty || flag=-c; jq $$flag . "$$work/correct" >"$$work/by-jq"; \
  ./ck text translation/json-codec.ck 3<"$$work/json-mode" <"$$work/correct" >"$$work/by-form"; cmp "$$work/by-jq" "$$work/by-form"; done
endef

# The checks of a model's reply that the readings make before they take it (translation/route.ck: route.reference-plan,
# route.reference-reading, route.reference-extension, route.commitment-focus, route.commitment-reading, route.contrast-design,
# route.contrast-reading, route.candidate-language) held against jq's reading of the same bytes, on a table of replies: well formed,
# a key missing, added or twice, a count or a turn out of range, an id out of order, a blank word, a value of another kind, a choice
# outside its enum, an affiliation out of its roster, a quotation that is not found once, content that is not one JSON value.
# ground/route-replies.ck answers each case with the value it takes or no; jq's filters below are the shell's own, and the answers must
# be the same byte for byte. An exponent is the one reading translation/json.ck refuses where jq reads (ground/vectors.ck holds that);
# those cases are expected refused.
define verify_route_replies
@$(MEANING_WORK); \
  jq -nc 'def at(k;n;c): {kind:k,size:n,content:c}; {complete:true,anchors:["Ann","Bea"],items:[{turn:1,focus:"the speaker"},{turn:2,focus:"the visitor"}]} as $$p | def plan(v): {kind:"plan",size:2,content:(v|tojson)}; def raw(s): {kind:"plan",size:2,content:s}; plan($$p), plan($$p|.anchors=[]|.items=[]), plan($$p|.items=[]), plan($$p|.complete=false), plan($$p|.complete="true"), plan($$p|del(.complete)), plan($$p|del(.anchors)), plan($$p|del(.items)), plan($$p|.extra=1), plan($$p|.anchors=["Ann","Ann"]), plan($$p|.anchors=["Ann",""]), plan($$p|.anchors=["Ann"," "]), plan($$p|.anchors=["Ann",5]), plan($$p|.anchors=[range(0;16)|tostring]), plan($$p|.anchors=[range(0;17)|tostring]), plan($$p|.anchors="Ann"), plan($$p|.items=[range(0;16)|{turn:1,focus:"f"}]), plan($$p|.items=[range(0;17)|{turn:1,focus:"f"}]), plan($$p|.items[0].turn=0), plan($$p|.items[0].turn=3), plan($$p|.items[1].turn=2), plan($$p|.items[0].turn="1"), plan($$p|.items[0].turn=1.5), plan($$p|.items[0].turn=-1), plan($$p|.items[0].turn=null), plan($$p|.items[0].turn=1.0), plan($$p|.items[0].focus=""), plan($$p|.items[0].focus="  "), plan($$p|.items[0].focus=5), plan($$p|.items[0].extra=true), plan($$p|del(.items[0].focus)), plan($$p|.items={}), plan([$$p]), plan("x"), plan(null), plan(3), raw(""), raw("   "), raw("{"), raw("[]"), raw("null"), raw("{} {}"), raw(($$p|tojson)+" x"), raw(($$p|tojson)+"\n"), raw("\n"+($$p|tojson)), raw(($$p|tojson)+($$p|tojson)), raw("{\"complete\":true,\"anchors\":[],\"items\":[],\"complete\":false}"), raw("{\"complete\":true,\"anchors\":[\" \"],\"items\":[]}"), raw("{\"complete\":true,\"anchors\":[\" \"],\"items\":[]}"), (raw("{\"complete\":true,\"anchors\":[],\"items\":[{\"turn\":1e0,\"focus\":\"x\"}]}")|.note="exponent"), raw("{\"complete\":true,\"anchors\":[],\"items\":[{\"turn\":2.0,\"focus\":\"x\"}]}")' >"$$work/cases"; \
  jq -nc '{anchors:["Ann","Bea"],items:[{id:1,turn:1,focus:"a"},{id:2,turn:2,focus:"b"}]} as $$q | {id:1,marking:"feminine",situation:"ordinary",affiliation:0,mention:"She",context:"She declined."} as $$r1 | {id:2,marking:"open",situation:"custody",affiliation:2,mention:"him",context:"told him"} as $$r2 | def reading(rows): {kind:"reading",plan:$$q,content:(rows|tojson)}; def rd(v): reading(null)|.content=(v|tojson); rd({rows:[$$r1,$$r2]}), rd({rows:[$$r1]}), rd({rows:[$$r1,$$r2,$$r2]}), rd({rows:[$$r2,$$r1]}), rd({rows:[$$r1,($$r2|.id=1)]}), rd({rows:[$$r1,($$r2|.id=2.0)]}), rd({rows:[$$r1,($$r2|.id="2")]}), rd({rows:[$$r1,($$r2|del(.mention))]}), rd({rows:[$$r1,($$r2|.extra=1)]}), rd({rows:[$$r1,($$r2|.mention="")]}), rd({rows:[$$r1,($$r2|.mention="  ")]}), rd({rows:[$$r1,($$r2|.context=" ")]}), rd({rows:[$$r1,($$r2|.mention=3)]}), rd({rows:[$$r1,($$r2|.marking="neuter")]}), rd({rows:[$$r1,($$r2|.marking="Feminine")]}), rd({rows:[$$r1,($$r2|.situation="proximity")]}), rd({rows:[$$r1,($$r2|.situation="feminine")]}), rd({rows:[$$r1,($$r2|.marking="custody")]}), rd({rows:[$$r1,($$r2|.affiliation=-1)]}), rd({rows:[$$r1,($$r2|.affiliation=-2)]}), rd({rows:[$$r1,($$r2|.affiliation=3)]}), rd({rows:[$$r1,($$r2|.affiliation=1.5)]}), rd({rows:[$$r1,($$r2|.affiliation="1")]}), rd({rows:[$$r1,($$r2|.affiliation=2.0)]}), rd({rows:[$$r1,($$r2|.affiliation=null)]}), rd({rows:{}}), rd({rows:null}), rd({}), rd({rows:[$$r1,$$r2],extra:1}), rd([$$r1,$$r2]), rd({rows:[$$r1,"x"]}), rd({rows:[$$r1,null]}), rd({rows:[]}), rd({rows:[($$r1|.marking="unspecified"),($$r2|.marking="collective")]}), rd({rows:[($$r1|.marking="nonpersonal"),($$r2|.situation="premises")]}), rd({rows:[($$r1|.situation="open"),($$r2|.situation="ordinary")]})' >>"$$work/cases"; \
  jq -nc '{anchors:[],items:[{id:1,turn:1,focus:"a"}]} as $$q | {id:1,marking:"masculine",situation:"ordinary",affiliation:0,mention:"Il",context:"Il a refusé."} as $$r | {kind:"reading",plan:$$q,content:({rows:[$$r|.affiliation=0]}|tojson)}, {kind:"reading",plan:$$q,content:({rows:[$$r|.affiliation=1]}|tojson)}, {kind:"reading",plan:$$q,content:({rows:[$$r|.affiliation=-1]}|tojson)}, {kind:"reading",plan:$$q,content:""}, {kind:"reading",plan:$$q,content:"{"}' >>"$$work/cases"; \
  jq -nc '[{id:1,marking:"feminine",situation:"ordinary",affiliation:0,mention:"She",context:"She declined."},{id:2,marking:"open",situation:"custody",affiliation:2,mention:"him",context:"told him"}] as $$rows | def ext(v): {kind:"extension",rows:$$rows,content:(v|tojson)}; ext({rows:[{id:1,supports:true,context:"She declined."},{id:2,supports:false,context:""}]}), ext({rows:[{id:1,supports:true,context:"a"}]}), ext({rows:[{id:2,supports:true,context:"a"},{id:1,supports:true,context:"b"}]}), ext({rows:[{id:1,supports:"true",context:"a"},{id:2,supports:true,context:"b"}]}), ext({rows:[{id:1,supports:true,context:5},{id:2,supports:true,context:"b"}]}), ext({rows:[{id:1,supports:true},{id:2,supports:true,context:"b"}]}), ext({rows:[{id:1,supports:true,context:"a",extra:1},{id:2,supports:true,context:"b"}]}), ext({rows:[{id:1,supports:null,context:"a"},{id:2,supports:true,context:"b"}]}), ext({rows:[{id:1,supports:false,context:""},{id:2,supports:false,context:""}]}), ext({rows:[{id:1.0,supports:true,context:"a"},{id:2,supports:true,context:"b"}]}), ext({rows:[{id:"1",supports:true,context:"a"},{id:2,supports:true,context:"b"}]}), ext({rows:{}}), ext({rows:null}), ext({}), ext({rows:[],extra:1}), ext([]), {kind:"extension",rows:$$rows,content:""}, {kind:"extension",rows:$$rows,content:"{\"rows\":[]} {\"rows\":[]}"}, {kind:"extension",rows:$$rows,content:"{\"rows\":[{\"id\":1,\"supports\":true,\"context\":\"aé\"},{\"id\":2,\"supports\":true,\"context\":\"\"}]}"}' >>"$$work/cases"; \
  jq -nc '{question:"Who declined?",first:"A woman declined.",second:"A man declined.",source_quote:"She",draft_quote:"Elle"} as $$t | {complete:true,tests:[$$t]} as $$d | def des(v): {kind:"design",turn:2,content:(v|tojson)}; def rawd(c): {kind:"design",turn:2,content:c}; des($$d), des($$d|.tests=[$$t,$$t]), des($$d|.tests=[$$t,$$t,$$t]), des($$d|.tests=[$$t,$$t,$$t,$$t]), des($$d|.tests=[]), des($$d|.complete=false), des($$d|del(.complete)), des($$d|.extra=1), des($$d|.tests[0].second=$$t.first), des($$d|.tests[0].question=""), des($$d|.tests[0].question=" "), des($$d|.tests[0].first=1), des($$d|del(.tests[0].draft_quote)), des($$d|.tests[0].extra=1), des($$d|.tests={}), des([$$d]), rawd(""), rawd("{"), rawd(($$d|tojson)+" "+($$d|tojson)), des($$d|.tests[0].source_quote="  "), des($$d|.tests[0].draft_quote=null)' >>"$$work/cases"; \
  jq -nc '[{id:1,question:"q",anchor:"a"},{id:2,question:"r",anchor:"b"}] as $$tests | {id:1,choice:"A",quote:"She"} as $$a | {id:2,choice:"neither",quote:""} as $$b | def con(v): {kind:"contrast",tests:$$tests,content:(v|tojson)}; con({rows:[$$a,$$b]}), con({rows:[$$a]}), con({rows:[$$a,$$b,$$b]}), con({rows:[$$b,$$a]}), con({rows:[$$a,($$b|.choice="B")]}), con({rows:[$$a,($$b|.choice="both")]}), con({rows:[$$a,($$b|.choice="open")]}), con({rows:[$$a,($$b|.choice="C")]}), con({rows:[$$a,($$b|.choice="a")]}), con({rows:[$$a,($$b|.choice="first")]}), con({rows:[$$a,($$b|.quote=1)]}), con({rows:[$$a,($$b|.quote=null)]}), con({rows:[$$a,($$b|.extra=1)]}), con({rows:[$$a,($$b|del(.quote))]}), con({rows:[$$a,($$b|.id=2.0)]}), con({rows:[$$a,($$b|.id="2")]}), con({rows:{}}), con({}), con({rows:[$$a,$$b],extra:1}), con([$$a,$$b]), {kind:"contrast",tests:$$tests,content:""}, {kind:"contrast",tests:$$tests,content:"{\"rows\":[]} {}"}' >>"$$work/cases"; \
  jq -nc '[{turn:1,text:"Elle a dit non."},{turn:2,text:"Il part, il part."}] as $$lines | {quote:"Elle a dit non.",state:"target",turn:1} as $$a | {quote:"Il part",state:"target",turn:2} as $$b | def lan(v): {kind:"language",lines:$$lines,content:(v|tojson)}; lan({turns:[$$a,$$b]}), lan({turns:[$$a]}), lan({turns:[$$b,$$a]}), lan({turns:[$$a,($$b|.quote="il")]}), lan({turns:[$$a,($$b|.quote="Il part, il part.")]}), lan({turns:[$$a,($$b|.quote="part")]}), lan({turns:[$$a,($$b|.quote="absent")]}), lan({turns:[$$a,($$b|.state="other")]}), lan({turns:[$$a,($$b|.state="uncertain")]}), lan({turns:[$$a,($$b|.quote=" ")]}), lan({turns:[$$a,($$b|.quote="")]}), lan({turns:[$$a,($$b|.quote=1)]}), lan({turns:[$$a,($$b|.turn=1)]}), lan({turns:[$$a,($$b|.turn=3)]}), lan({turns:[$$a,($$b|.extra=1)]}), lan({turns:[$$a,($$b|del(.state))]}), lan({turns:{}}), lan({}), lan({turns:[$$a,$$b],extra:1}), lan([$$a,$$b]), {kind:"language",lines:$$lines,content:""}, {kind:"language",lines:$$lines,content:"{\"turns\":[]}"}' >>"$$work/cases"; \
  jq -nc '(["stated","expected","tentative","missing","other","open"]) as $$names | def foc(v): {kind:"focus",size:2,content:(v|tojson)}; def rawf(c): {kind:"focus",size:2,content:c}; {complete:true,rows:[{turn:1,focus:"the speaker"},{turn:2,focus:"the visitor"}]} as $$f | foc($$f), foc($$f|.rows=[$$f.rows[0]]), foc($$f|.rows=[]), foc($$f|.complete=false), foc($$f|del(.complete)), foc($$f|.extra=1), foc($$f|.rows=[range(0;14)|{turn:1,focus:"f"}]), foc($$f|.rows=[range(0;15)|{turn:1,focus:"f"}]), foc($$f|.rows[0].turn=0), foc($$f|.rows[0].turn=3), foc($$f|.rows[1].turn=2.0), foc($$f|.rows[0].turn="1"), foc($$f|.rows[0].turn=1.5), foc($$f|.rows[0].focus=""), foc($$f|.rows[0].focus=" "), foc($$f|.rows[0].focus=1), foc($$f|.rows[0].extra=1), foc($$f|del(.rows[0].focus)), foc($$f|.rows={}), foc([$$f]), rawf(""), rawf("{"), rawf("null"), rawf(($$f|tojson)+" "+($$f|tojson))' >>"$$work/cases"; \
  jq -nc '["stated","expected","tentative","missing","other","open"] as $$names | [{id:1,turn:1,focus:"a"},{id:2,turn:2,focus:"b"}] as $$qs | {id:1,force:"stated",polarity:"positive",quote:"She declined."} as $$a | {id:2,force:"missing",polarity:"open",quote:"Ok."} as $$b | {id:1,choice:"one",quote:"She declined."} as $$c | {id:2,choice:"open",quote:"Ok."} as $$d | def f(v): {kind:"commitment",ckind:"force",questions:$$qs,names:$$names,content:(v|tojson)}; def g(k;v): {kind:"commitment",ckind:k,questions:$$qs,names:$$names,content:(v|tojson)}; f({rows:[$$a,$$b]}), f({rows:[$$a]}), f({rows:[$$a,$$b,$$b]}), f({rows:[$$b,$$a]}), f({rows:[$$a,($$b|.id=2.0)]}), f({rows:[$$a,($$b|.id="2")]}), f({rows:[$$a,($$b|del(.polarity))]}), f({rows:[$$a,($$b|.extra=1)]}), f({rows:[$$a,($$b|.quote="")]}), f({rows:[$$a,($$b|.quote=" ")]}), f({rows:[$$a,($$b|.quote=1)]}), f({rows:[$$a,($$b|.force="hoped")]}), f({rows:[$$a,($$b|.force="other")]}), f({rows:[$$a,($$b|.polarity="neutral")]}), f({rows:[$$a,($$b|.polarity="negative")]}), f({rows:[$$a,($$b|del(.force)|.choice="one")]}), f({rows:{}}), f({rows:null}), f({}), f({rows:[$$a,$$b],extra:1}), f([$$a,$$b]), f({rows:[$$a,"x"]}), f({rows:[]}), g("confirm";{rows:[$$c,$$d]}), g("confirm";{rows:[$$c,($$d|.choice="two")]}), g("confirm";{rows:[$$c,($$d|.choice="plain")]}), g("confirm";{rows:[$$c,($$d|.choice="outside")]}), g("confirm";{rows:[$$c,($$d|del(.choice))]}), g("confirm";{rows:[$$c,($$d|.force="stated")]}), g("confirm";{rows:[$$c,($$d|.quote="")]}), g("negation";{rows:[$$c,($$d|.choice="plain")]}), g("negation";{rows:[($$c|.choice="outside"),($$d|.choice="inside")]}), g("negation";{rows:[($$c|.choice="affirmative"),($$d|.choice="open")]}), g("negation";{rows:[$$c,($$d|.choice="two")]}), g("negation";{rows:[$$c,($$d|.choice="one")]}), {kind:"commitment",ckind:"force",questions:$$qs,names:$$names,content:""}, {kind:"commitment",ckind:"confirm",questions:$$qs,names:$$names,content:"{\"rows\":[]} {}"}' >>"$$work/cases"; \
  ./ck text ground/route-replies.ck 3<"$$work/cases" >"$$work/form"; \
  jq -c . "$$work/cases" | while IFS= read -r line; do \
    kind=$$(printf %s "$$line" | jq -r .kind); \
    if test "$$(printf %s "$$line" | jq -r '.note // empty')" = exponent; then echo no; continue; fi; \
    printf %s "$$line" | jq -j .content >"$$work/content"; \
    case "$$kind" in \
      plan) jq --argjson size "$$(printf %s "$$line" | jq .size)" -ces 'def word:type=="string" and test("\\S"); select(length==1)|.[0]|select(keys==["anchors","complete","items"] and .complete==true and (.anchors|type=="array" and length<=16 and all(.[];word) and length==(unique|length)) and (.items|type=="array" and length<=16 and all(.[];keys==["focus","turn"] and (.focus|word) and (.turn|type=="number" and floor==. and .>=1 and .<=$$size))))|{anchors,items:(.items|to_entries|map({id:(.key+1)}+.value))}' "$$work/content" 2>/dev/null || echo no;; \
      reading) printf %s "$$line" | jq -c .plan >"$$work/plan"; \
        jq --slurpfile plan "$$work/plan" -ces 'select(length==1)|.[0]|select(keys==["rows"])|.rows|select(type=="array" and map(.id)==($$plan[0].items|map(.id)) and all(.[]; . as $$r|keys==["affiliation","context","id","marking","mention","situation"] and all(.mention,.context;type=="string" and test("\\S")) and (.affiliation|type=="number" and floor==. and .>=(-1) and .<=($$plan[0].anchors|length)) and (["feminine","masculine","unspecified","collective","nonpersonal","open"]|index($$r.marking)!=null) and (["custody","premises","proximity","ordinary","open"]|index($$r.situation)!=null)))' "$$work/content" 2>/dev/null || echo no;; \
      focus) jq --argjson n "$$(printf %s "$$line" | jq .size)" -ces 'select(length==1)|.[0]|select(keys==["complete","rows"] and .complete==true)|.rows|select(type=="array" and length>=1 and length<=14 and all(.[];keys==["focus","turn"] and (.focus|type=="string" and test("\\S")) and (.turn|type=="number" and floor==. and .>=1 and .<=$$n)))|to_entries|map({id:(.key+1)}+.value)' "$$work/content" 2>/dev/null || echo no;; \
      commitment) printf %s "$$line" | jq -c .questions >"$$work/rows"; printf %s "$$line" | jq -c .names >"$$work/names"; \
        jq --slurpfile qs "$$work/rows" --slurpfile names "$$work/names" --arg kind "$$(printf %s "$$line" | jq -r .ckind)" -ces 'def req: if $$kind=="force" then ["force","id","polarity","quote"] else ["choice","id","quote"] end; def enums: if $$kind=="force" then {force:$$names[0],polarity:["positive","negative","open"]} elif $$kind=="negation" then {choice:["outside","inside","plain","affirmative","open"]} else {choice:["one","two","open"]} end; select(length==1)|.[0]|select(keys==["rows"])|.rows|select(type=="array" and map(.id)==($$qs[0]|map(.id)))|select(all(.[]; . as $$r|keys==req and (.quote|type=="string" and test("\\S")) and all(enums|to_entries[]; . as $$f|any($$f.value[];.==$$r[$$f.key]))))' "$$work/content" 2>/dev/null || echo no;; \
      design) jq --argjson n "$$(printf %s "$$line" | jq .turn)" -ces 'def word:type=="string" and test("\\S");select(length==1)|.[0]|select(keys==["complete","tests"] and .complete==true)|.tests|select(type=="array" and length>=1 and length<=3 and all(.[];keys==["draft_quote","first","question","second","source_quote"] and all(.[];word) and .first!=.second))|map(.+{turn:$$n})' "$$work/content" 2>/dev/null || echo no;; \
      contrast) printf %s "$$line" | jq -c .tests >"$$work/rows"; \
        jq --slurpfile q "$$work/rows" -ces 'select(length==1)|.[0]|select(keys==["rows"])|.rows|select(type=="array" and map(.id)==($$q[0]|map(.id)) and all(.[];keys==["choice","id","quote"] and (.quote|type=="string") and (.choice|IN("A","B","both","neither","open"))))' "$$work/content" 2>/dev/null || echo no;; \
      language) printf %s "$$line" | jq -c .lines >"$$work/rows"; \
        jq --slurpfile frames "$$work/rows" -ces 'select(length==1)|.[0]|select(keys==["turns"])|.turns|select(type=="array" and map(.turn)==($$frames[0]|map(.turn)) and all(.[];. as $$r|keys==["quote","state","turn"] and .state=="target" and (.quote|type=="string" and test("\\S")) and ($$frames[0][.turn-1].text|indices($$r.quote)|length)==1))' "$$work/content" 2>/dev/null || echo no;; \
      extension) printf %s "$$line" | jq -c .rows >"$$work/rows"; \
        jq --slurpfile q "$$work/rows" -ces 'select(length==1)|.[0]|select(keys==["rows"])|.rows|select(type=="array" and map(.id)==($$q[0]|map(.id)) and all(.[];keys==["context","id","supports"] and (.supports|type=="boolean") and (.context|type=="string")))' "$$work/content" 2>/dev/null || echo no;; \
    esac; done >"$$work/jq"; \
  cmp "$$work/form" "$$work/jq"; \
  test "$$(grep -c . "$$work/form")" -gt 200; test "$$(grep -vc '^no$$' "$$work/form")" -gt 40; \
  sed '3s/^.*$$/no/' "$$work/form" >"$$work/planted"; if cmp -s "$$work/planted" "$$work/jq"; then echo 'A planted answer was not seen.' >&2; exit 1; fi; \
  echo "translation replies: the checks of the references, the commitments and the contrasts answered $$(grep -c . "$$work/form") replies as jq did, $$(grep -vc '^no$$' "$$work/form") taken and $$(grep -c '^no$$' "$$work/form") refused"
endef

define verify_route_receipt
@$(MEANING_WORK); said() { grep -Fq "$$1" "$$work/error" || { printf "The route was to say \"%s\" on its errors; it said:\n" "$$1" >&2; cat "$$work/error" >&2; exit 1; }; }; export ASSIST_TARGET=fr; \
  printf 'She declined.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=turn MEANING_LANGUAGE=en >"$$work/u"; \
  printf 'She declined. The box is green.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=turn MEANING_LANGUAGE=en >"$$work/two-claims"; \
  for state in clean name-change reason-conflict legacy legacy-extra repair-role wrong-repair asymmetric corrected-extraction two-findings illegal-state item-interrupted extra-interrupted separate-additions false-witness role-swap unresolved-you invented changed unknown ungrounded addition missing-facet unresolved-audit truncated; do \
    occurrence=u; if test "$$state" = name-change; then printf "Mina: She declined." | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=name MEANING_LANGUAGE=en >"$$work/named"; occurrence=named; fi; if test "$$state" = separate-additions; then occurrence=two-claims; fi; \
    export ROUTE_RECEIPT="$$work/$$state"; export ROUTE_GROUND_VERSION=3; fixture=$$state; case "$$state" in addition|corrected-extraction|role-swap|false-witness|unresolved-audit) ROUTE_GROUND_VERSION=5;; clean|name-change|reason-conflict) ROUTE_GROUND_VERSION=6;; repair-role|wrong-repair|asymmetric|separate-additions) ROUTE_GROUND_VERSION=4;; esac; case "$$state" in legacy) ROUTE_GROUND_VERSION=2; fixture=corrected-extraction;; legacy-extra) ROUTE_GROUND_VERSION=2; fixture=two-findings;; esac; $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND="$$fixture" <"$$work/$$occurrence" >"$$work/output"; \
    if test "$$ROUTE_GROUND_VERSION" -le 6; then printf %s "$$state" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$state.shell"; \
      cmp "$$work/$$state.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$state.shell" 4<"$$ROUTE_RECEIPT")" = same; fi; \
    $(MAKE) --no-print-directory -s translate-route-replay <"$$work/$$occurrence" >"$$work/replayed"; cmp "$$work/replayed" "$$work/output"; \
    case "$$state" in clean|legacy|repair-role|corrected-extraction|two-findings) expected='Elle a refusé.'; selected=student;; *) expected='Elle a dit non.'; selected=teacher;; esac; \
    printf %s "$$expected" >"$$work/expected"; cmp "$$work/output" "$$work/expected"; \
    case "$$state" in illegal-state|item-interrupted|extra-interrupted) detail=resolution-incomplete;; role-swap|invented|separate-additions|legacy-extra) detail=grounded-drift;; false-witness) detail=resolution-evidence-open;; unresolved-you) detail=draft-evidence-open;; *) detail=;; esac; \
    case "$$state" in corrected-extraction|role-swap|false-witness) jq -e '[.events[]|select(.stage=="role-source" or .stage=="role-draft")|(.request|fromjson|.messages[1].content|fromjson)] as $$calls | ($$calls|length)==2 and all($$calls[];keys==["anchor","passage","people","turn"]) and all($$calls[];.people==[{id:1,name:"narrator"},{id:2,name:"she"}]) and $$calls[0].passage[0].text=="She declined." and $$calls[1].passage[0].text=="Elle a refusé."' "$$ROUTE_RECEIPT" >/dev/null;; esac; \
    case "$$state" in name-change) jq -e '.decision.reason=="name-binding-differs"' "$$ROUTE_RECEIPT" >/dev/null;; reason-conflict) jq -e '.decision.reason=="coverage-reason-conflict"' "$$ROUTE_RECEIPT" >/dev/null;; repair-role) jq -e '.decision.turns.status=="draft-evidence-open" and .decision.repair.status=="covered" and .decision.coverage.status=="covered"' "$$ROUTE_RECEIPT" >/dev/null;; \
      wrong-repair) jq -e '.decision.reason=="repair-incomplete"' "$$ROUTE_RECEIPT" >/dev/null;; asymmetric) jq -e '.decision.reason=="bilateral-drift" and .decision.coverage.directions.source.status=="covered"' "$$ROUTE_RECEIPT" >/dev/null;; esac; \
    if test "$$state" = separate-additions; then jq -e '[.decision.turns.resolution[]|[.draft_quote,.state]]==[["La boîte est verte.","shared-detail"],["Vous pouvez la copier.","drift"]]' "$$ROUTE_RECEIPT" >/dev/null; fi; \
    if test -n "$$detail"; then jq -e --arg why "$$detail" '.decision.turns.status==$$why' "$$ROUTE_RECEIPT" >/dev/null; fi; \
    jq -e --arg p "$$selected" '.decision.provider==$$p and (if $$p=="student" then all(.events[];.stage!="fallback") else .events[-1].stage=="fallback" end)' "$$ROUTE_RECEIPT" >/dev/null; \
  done; \
  for plant in 'two-findings illegal-state event 3 turn-item' 'wrong-repair repair-role event 5 repair' 'role-swap corrected-extraction event 4 role-draft' 'legacy-extra two-findings event 2 turn-draft' 'unresolved-you invented event 2 turn-draft' 'missing-facet ungrounded event 3 obligations' 'unknown ungrounded event 4 compare' 'changed unknown event 0 student' 'reason-conflict clean event 5 grounds'; do \
    set -- $$plant; reference=$$1; written=$$2; shift 2; test "$$(./ck text ground/route-same.ck 3<"$$work/$$reference.shell" 4<"$$work/$$written")" = "differs at $$*"; done; \
  live="$$work/l"; mkdir -p "$$live/answers"; printf %s "$$live" >"$$live/folder"; printf 3 >"$$live/version"; printf '%s\n900' "$$live/model.sock" >"$$live/model"; printf '%s\n180' "$$live/student.sock" >"$$live/student"; \
  printf %s "$$live/answers" >"$$live/answers-path"; printf 'ordinary whole conversation' >"$$live/modes"; printf fr >"$$live/target"; \
  ask_live() { ./ck text translation/route-live.ck 3<"$$live/version" 4<"$$live/model" 5<"$$live/target" 6<"$$live/modes" 7<"$$live/student" 8<"$$live/answers-path" 9<"$$live/digests" 10</dev/null <"$$work/u" >"$$live/answer"; \
    IFS=" " read -r size provider <"$$live/answer"; IFS= read -r header <"$$live/answer"; tail -c +$$(( $${#header} + 2 )) "$$live/answer" >"$$live/written"; head -c "$$size" "$$live/written" >"$$live/receipt"; tail -c +$$(( size + 1 )) "$$live/written"; }; \
  ./ck text ground/route-live-seed.ck 3<"$$work/two-findings" 4<"$$live/folder" >/dev/null; \
  (perl -e 'alarm 30; exec @ARGV' nc -U -l "$$live/student.sock" <"$$live/student.http" >"$$live/posted" &); n=0; until test -S "$$live/student.sock"; do n=$$((n+1)); [ $$n -gt 200 ] && exit 1; sleep 0.05; done; \
  ask_live >"$$live/out"; cmp "$$live/receipt" "$$work/two-findings"; printf 'Elle a refusé.' | cmp - "$$live/out"; test -e "$$live/model.sock.used"; grep -q '^POST /v1/chat/completions HTTP/1.1' "$$live/posted"; \
  rm -f "$$live/answers"/* "$$live/student.sock"; ./ck text ground/route-live-seed.ck 3<"$$work/changed" 4<"$$live/folder" >/dev/null; ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; \
  grep -Fq '"reply": "{\"transport_exit\":7,\"partial_base64\":\"\"}\n"' "$$live/receipt"; grep -Fq '"reason": "incomplete-student"' "$$live/receipt"; \
  perl -MIO::Socket::UNIX -e 'alarm 20; my $$s = IO::Socket::UNIX->new(Type => SOCK_STREAM(), Local => $$ARGV[0], Listen => 1) or die; my $$c = $$s->accept; sleep 19' "$$live/hung.sock" & hung=$$!; \
  n=0; until test -S "$$live/hung.sock"; do n=$$((n+1)); [ $$n -gt 200 ] && exit 1; sleep 0.05; done; printf '%s\n1' "$$live/hung.sock" >"$$live/student"; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; grep -Fq '"reply": "{\"transport_exit\":28,\"partial_base64\":\"\"}\n"' "$$live/receipt"; kill $$hung; wait $$hung 2>/dev/null || :; \
  rm -f "$$live/answers"/* "$$live/student.sock"; printf 4 >"$$live/version"; printf '%s\n180' "$$live/student.sock" >"$$live/student"; ./ck text ground/route-live-seed.ck 3<"$$work/repair-role" 4<"$$live/folder" >/dev/null; \
  (perl -e 'alarm 30; exec @ARGV' nc -U -l "$$live/student.sock" <"$$live/student.http" >"$$live/posted" &); n=0; until test -S "$$live/student.sock"; do n=$$((n+1)); [ $$n -gt 200 ] && exit 1; sleep 0.05; done; \
  ask_live >"$$live/out"; cmp "$$live/receipt" "$$work/repair-role"; printf 'Elle a refusé.' | cmp - "$$live/out"; \
  rm -f "$$live/answers"/* "$$live/student.sock"; printf 6 >"$$live/version"; ./ck text ground/route-live-seed.ck 3<"$$work/clean" 4<"$$live/folder" >/dev/null; \
  (perl -e 'alarm 30; exec @ARGV' nc -U -l "$$live/student.sock" <"$$live/student.http" >"$$live/posted" &); n=0; until test -S "$$live/student.sock"; do n=$$((n+1)); [ $$n -gt 200 ] && exit 1; sleep 0.05; done; \
  ask_live >"$$live/out"; cmp "$$live/receipt" "$$work/clean"; printf 'Elle a refusé.' | cmp - "$$live/out"; \
  rm -f "$$live/answers"/* "$$live/student.sock"; printf 7 >"$$live/version"; printf '\n180' >"$$live/student"; printf final-correction >"$$live/name"; \
  ./ck text ground/route-reference.ck 3<"$$live/name" >"$$live/final-correction"; ./ck text ground/route-live-seed.ck 3<"$$live/final-correction" 4<"$$live/folder" >/dev/null; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; test "$$provider" = teacher; grep -Fq '"reason": "requested-teacher"' "$$live/receipt"; \
  ROUTE_RECEIPT="$$live/receipt" $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$live/replayed"; cmp "$$live/out" "$$live/replayed"; \
  printf 8 >"$$live/version"; printf final-correction-v8 >"$$live/name"; ./ck text ground/route-reference.ck 3<"$$live/name" >"$$live/final-correction-v8"; ./ck text ground/route-live-seed.ck 3<"$$live/final-correction-v8" 4<"$$live/folder" >/dev/null; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; test "$$provider" = teacher; grep -Fq '"review_witnesses": []' "$$live/receipt"; \
  ROUTE_RECEIPT="$$live/receipt" $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$live/replayed"; cmp "$$live/out" "$$live/replayed"; \
  printf 11 >"$$live/version"; printf ref-correction >"$$live/name"; ./ck text ground/route-reference.ck 3<"$$live/name" >"$$live/ref-correction"; ./ck text ground/route-live-seed.ck 3<"$$live/ref-correction" 4<"$$live/folder" >/dev/null; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; test "$$provider" = teacher; jq -e '.decision.final.attempts|map(.references.status)==["reference-drift","reference-agrees"]' "$$live/receipt" >/dev/null; \
  ROUTE_RECEIPT="$$live/receipt" $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$live/replayed"; cmp "$$live/out" "$$live/replayed"; \
  sed 's/\[#2 536865206465636c696e65642e\]/[#2 5368650a8164]/' "$$work/u" >"$$work/unreadable"; ! cmp -s "$$work/u" "$$work/unreadable"; \
  if ROUTE_RECEIPT="$$work/unreadable.json" $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=two-findings <"$$work/unreadable" >"$$work/out" 2>"$$work/error"; then echo 'A passage that is not UTF-8 was routed.' >&2; exit 1; fi; \
  test ! -s "$$work/out"; test ! -e "$$work/unreadable.json"; said utf8; \
  cp "$$live/receipt" "$$work/kept"; if ROUTE_RECEIPT="$$live/receipt" $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=two-findings <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo 'A route wrote over a receipt.' >&2; exit 1; fi; \
  test ! -s "$$work/out"; cmp "$$work/kept" "$$live/receipt"; said 'never writes over a receipt'; \
  echo 'translation: the live route at policies 3, 4 and 6 wrote the ground receipts byte for byte from kept answers and a student on a unix socket, and at policies 7 and 8 with no student it reviewed the fallback and its revision; with no student there, or one that never answered within its seconds, it recorded the transport failure as curl does; a passage that is not UTF-8 was refused'; \
  export ROUTE_RECEIPT="$$work/altered"; jq '.decision.provider="student"' "$$work/changed" >"$$ROUTE_RECEIPT"; \
  if $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out" 2>&1; then echo 'A substituted route verified.' >&2; exit 1; fi; \
  for plant in '.events|=.[0:-1]' '.reading="scene"' '.events[0].reply|=sub("refusé";"accepté")' '.events[3].request+=" "' '.events[2].reply|=sub("-1";"2")' '.decision.turns.resolution[0].reason="x"'; do jq "$$plant" "$$work/two-findings" >"$$ROUTE_RECEIPT"; \
    if $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out" 2>&1; then echo "A planted route verified: $$plant" >&2; exit 1; fi; done; \
  for plant in '.events[9].reply|=sub("Nina";"Mina")' '.events[5].reply|=sub("supported";"uncertain")'; do jq "$$plant" "$$work/name-change" >"$$ROUTE_RECEIPT"; \
    if $(MAKE) --no-print-directory -s translate-route-replay <"$$work/named" >"$$work/out" 2>&1; then echo "A planted route verified: $$plant" >&2; exit 1; fi; done; \
  sed 's/^  "version": 2,$$/  "version": 3,/' "$$work/legacy-extra" >"$$ROUTE_RECEIPT"; ! cmp -s "$$work/legacy-extra" "$$ROUTE_RECEIPT"; \
  if $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo 'A policy-2 receipt replayed as policy 3.' >&2; exit 1; fi; said 'route.refused "turn-draft"'; \
  sed 's/^  "version": 4,$$/  "version": 3,/' "$$work/repair-role" >"$$ROUTE_RECEIPT"; ! cmp -s "$$work/repair-role" "$$ROUTE_RECEIPT"; \
  if $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo 'A policy-4 receipt replayed as policy 3.' >&2; exit 1; fi; said 'route.refused "fallback"'; \
  sed 's/^  "version": 5,$$/  "version": 4,/' "$$work/corrected-extraction" >"$$ROUTE_RECEIPT"; ! cmp -s "$$work/corrected-extraction" "$$ROUTE_RECEIPT"; \
  if $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo 'A policy-5 receipt replayed as policy 4.' >&2; exit 1; fi; said 'route.refused "turn-item"'; \
  export ROUTE_RECEIPT="$$work/failure"; if $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=failed-fallback <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; test ! -e "$$ROUTE_RECEIPT"; said 'fallback did not return a complete translation'; \
  export ROUTE_GROUND_VERSION=7; printf 'Elle a dit non.' >"$$work/expected"; \
  for case in 'final-correction final-correction conversation' 'final-delivered changed conversation' 'final-incomplete failed-fallback conversation' 'same-revision same-revision conversation' \
    'qualifier-refused qualifier-refused conversation' 'final-correction-turn final-correction turn' 'qualifier-refused-turn qualifier-refused turn' 'qualifier-retry-turn qualifier-retry turn'; do \
    set -- $$case; printf %s "$$1" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$1.shell"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if ROUTE_RECEIPT="$$work/v7-$$1" $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$2" ROUTE_QUALIFIER_MODE="$$3" <"$$work/u" >"$$work/out" 2>"$$work/error"; then cmp "$$work/expected" "$$work/out"; \
      else test ! -s "$$work/out"; said 'Translation unresolved'; fi; cmp "$$work/$$1.shell" "$$work/v7-$$1"; done; \
    test "$$(./ck text ground/route-same.ck 3<"$$work/$$1.shell" 4<"$$work/v7-$$1")" = same; done; \
  ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/$$1.shell" | cmp - ground/route-receipts.ck; \
  for plant in 'same-revision final-correction event 6 final-revision' 'qualifier-refused-turn qualifier-retry-turn event 3 final-qualifier-location-source' 'final-correction final-correction-turn event 2 final-qualifiers-source'; do \
    set -- $$plant; reference=$$1; written=$$2; shift 2; test "$$(./ck text ground/route-same.ck 3<"$$work/$$reference.shell" 4<"$$work/v7-$$written")" = "differs at $$*"; done; \
  export ROUTE_RECEIPT="$$work/altered"; for plant in 's/"Elle a dit non.\\"/"Elle a dit oui.\\"/' 's/"qualifier_mode": "turn"/"qualifier_kind": "turn"/'; do \
    case "$$plant" in *qualifier*) source="$$work/v7-final-correction-turn";; *) source="$$work/v7-final-correction";; esac; sed "$$plant" "$$source" >"$$ROUTE_RECEIPT"; ! cmp -s "$$source" "$$ROUTE_RECEIPT"; \
    if $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out" 2>&1; then echo "A planted route verified: $$plant" >&2; exit 1; fi; done; \
  ROUTE_RECEIPT="$$work/v8-final-correction" $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=final-correction ROUTE_GROUND_VERSION=8 <"$$work/u" >"$$work/output"; cmp "$$work/output" "$$work/expected"; \
  printf final-correction-v8 >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/final-correction-v8.shell"; cmp "$$work/final-correction-v8.shell" "$$work/v8-final-correction"; test "$$(./ck text ground/route-same.ck 3<"$$work/final-correction-v8.shell" 4<"$$work/v8-final-correction")" = same; \
  ROUTE_RECEIPT="$$work/v8-final-correction" $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/replayed"; cmp "$$work/expected" "$$work/replayed"; \
  test "$$(./ck text ground/route-same.ck 3<"$$work/v7-final-correction" 4<"$$work/v8-final-correction")" = "differs at the receipt's fields"; \
  jq '{version:1,records:[{source:.decision.source,target:.decision.target,candidate_sha256:.decision.final.attempts[0].sha256,turn:1,source_quote:"She declined.",draft_quote:"Elle a accepté.",cell:"reader",reason:"Refusal became acceptance."}]}' "$$work/v7-final-correction" >"$$work/bank"; \
  export ROUTE_GROUND_VERSION=8 ROUTE_RECEIPT="$$work/retained" ROUTE_REVIEW_BANK="$$work/bank"; \
  $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=final-correction <"$$work/u" >"$$work/output"; \
  cmp "$$work/output" "$$work/expected"; printf retained >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/retained.shell"; cmp "$$work/retained.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/retained.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  test "$$(./ck text ground/route-same.ck 3<"$$work/final-correction-v8.shell" 4<"$$ROUTE_RECEIPT")" = "differs at event 2 final-qualifiers-source"; \
  $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/replayed"; cmp "$$work/output" "$$work/replayed"; \
  jq '.records[0].turn=2' "$$work/bank" >"$$work/other-bank"; \
  if $(MAKE) --no-print-directory -s translate-route-replay ROUTE_REVIEW_BANK="$$work/other-bank" <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; said 'outside the source or candidate'; \
  if $(MAKE) --no-print-directory -s translate-route-replay ROUTE_RECEIPT="$$work/v7-final-correction" <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; said 'did not consult a review bank'; \
  printf 'She declined.\nHere.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=two-turns MEANING_LANGUAGE=en >"$$work/pair"; \
  source=$$(./ck text lens/to-print.ck form/interchange.ck <"$$work/pair" | openssl dgst -sha256 -binary | xxd -p -c32); \
  candidate=$$(printf 'Elle a accepté.\nIci.' | openssl dgst -sha256 -binary | xxd -p -c32); \
  jq --arg s "$$source" --arg c "$$candidate" '.records[0] |= (.source=$$s | .candidate_sha256=$$c)' "$$work/bank" >"$$work/pair-bank"; \
  export ROUTE_REVIEW_BANK="$$work/pair-bank" ROUTE_RECEIPT="$$work/carry"; \
  for operation in ground-route-receipt translate-route-replay; do \
    if $(MAKE) --no-print-directory -s "$$operation" ROUTE_GROUND=bank-carry <"$$work/pair" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
    test ! -s "$$work/out"; said 'Translation unresolved'; done; \
  printf carry >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/carry.shell"; cmp "$$work/carry.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/carry.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  jq -en --arg edition shared-heading '$(strip $(CONTEXT_CLAUSES)) def cited(d):{source_quote:"Mara has it.",draft_quote:d}; complete("Jules: Mara has it.";"Jules ： Mara la tiene.";"Jules: Nina la tiene.";cited("Mara la tiene.")) and (complete("Jules: Mara has it.";"Alex: Mara la tiene.";"Jules: Nina la tiene.";cited("Mara la tiene."))|not) and (complete("Jules: Mara has it.";"Jules: Mara la tiene.";"Alex: Nina la tiene.";cited("Mara la tiene."))|not) and (complete("Jules: Mara has it.";"Jules: Mara la tiene.";"Jules: Nina la tiene.";cited("la tiene."))|not)' >/dev/null; \
  printf 'Jules: Mara has it.\nJules \357\274\232 Mara la tiene.\nJules:Mara\nA: B: C\n: nothing\n   : x\nNo colon here\nAlex:\302\240\343\200\200 body\nAlex\342\200\203: body\nAlex:\nAlex: \n\303\211lodie\357\274\232  Bonjour\nSpeaker  \t : two spaces\nA\302\240B:\302\240\302\240C\nx:\342\200\250y\n\357\274\232lead\na:b\357\274\232c\n:\n::' >"$$work/frames"; ./ck text ground/route-frame.ck 3<"$$work/frames" >"$$work/frames.form"; \
  jq -Rc 'def frame: (try capture("^(?<heading>[^:：\\n]+)[:：]\\s*(?<body>.*)$$") catch null) // null | if .==null then null else .heading|=sub("\\s+$$";"") end; frame|if .!=null and (.heading|length)==0 then null else . end' "$$work/frames" >"$$work/frames.jq"; cmp "$$work/frames.form" "$$work/frames.jq"; \
  printf 'Mara has the key.\nI will tell her.\nHere.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=keyholder MEANING_LANGUAGE=en >"$$work/keyholder"; \
  source=$$(./ck text lens/to-print.ck form/interchange.ck <"$$work/keyholder" | openssl dgst -sha256 -binary | xxd -p -c32); \
  candidate=$$(printf 'Nina a la clé.\nJe vais lui parler.\nIci.' | openssl dgst -sha256 -binary | xxd -p -c32); \
  jq --arg s "$$source" --arg c "$$candidate" '.version=2|.records[0] |= (.source=$$s|.candidate_sha256=$$c|.turn=2|.context_turns=[1]|.source_quote="tell her"|.draft_quote="lui parler"|.reason="The listener would speak to the wrong keyholder.")' "$$work/bank" >"$$work/context-bank"; \
  export ROUTE_REVIEW_BANK="$$work/context-bank"; printf 'Mara a la clé.\nJe vais lui parler.\nIci.' >"$$work/keyholder-expected"; \
  for fixture in bank-context bank-context-stale bank-context-open bank-context-thin bank-context-recurs bank-context-foreign-edit bank-context-line-edit; do \
    repair=whole; case "$$fixture" in bank-context-stale|bank-context-foreign-edit|bank-context-line-edit) repair=anchored;; esac; mode=conversation; if test "$$fixture" = bank-context; then mode=turn; fi; \
    export ROUTE_RECEIPT="$$work/$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      bank="$$work/context-bank"; if test "$$reader" = translate-route-replay; then bank=''; fi; \
      if $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" ROUTE_REPAIR_MODE="$$repair" ROUTE_QUALIFIER_MODE="$$mode" ROUTE_REVIEW_BANK="$$bank" <"$$work/keyholder" >"$$work/out" 2>"$$work/error"; then \
        case "$$fixture" in bank-context-open|bank-context-thin|bank-context-recurs|bank-context-foreign-edit|bank-context-line-edit) exit 1;; esac; cmp "$$work/keyholder-expected" "$$work/out"; \
      else case "$$fixture" in bank-context-open|bank-context-thin|bank-context-recurs|bank-context-foreign-edit|bank-context-line-edit) :;; *) exit 1;; esac; test ! -s "$$work/out"; said 'Translation unresolved'; fi; done; \
    if test "$$repair" = anchored; then jq -e --arg f "$$fixture" '.repair_mode=="anchored" and (.decision.final.attempts[1].repair_edits|if $$f=="bank-context-stale" then .status=="applied" and .edits==[{turn:1,before:"Oui, Nina",after:"Mara",start:0,end:9}] else .status=="unresolved" end)' "$$ROUTE_RECEIPT" >/dev/null; fi; \
    if test "$$fixture" = bank-context-stale; then jq -e '.decision.final.attempts[0].context_reviews[0] | .reading.state=="cleared" and .confirmation.state=="persists" and .verdict=="persists"' "$$ROUTE_RECEIPT" >/dev/null; fi; \
    if test "$$mode" = turn; then jq -e '.qualifier_mode=="turn" and ([.events[]|select(.stage=="final-qualifiers-source")|(.request|fromjson|.messages[1].content|fromjson)]|map([keys,(.passage|map(.turn))])==[[["passage"],[1]],[["passage"],[2]],[["passage"],[3]]])' "$$ROUTE_RECEIPT" >/dev/null; fi; \
    jq -e --arg f "$$fixture" '.review_bank_version==2 and .decision.reason=="retained-dissent" and (.decision.final.attempts|map([.status,.context_reviews[0].verdict]))==(if $$f=="bank-context" then [["covered","cleared"]] elif $$f=="bank-context-stale" then [["carried-dissent","persists"],["covered","cleared"]] elif ($$f|IN("bank-context-foreign-edit","bank-context-line-edit")) then [["carried-dissent","persists"],["edit-evidence-open",null]] elif $$f=="bank-context-recurs" then [["carried-dissent","persists"],["carried-dissent",null]] else [["context-review-open","open"]] end)' "$$ROUTE_RECEIPT" >/dev/null; \
    printf %s "$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$fixture.shell"; cmp "$$work/$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; done; \
  if $(MAKE) --no-print-directory -s translate-route-replay ROUTE_REVIEW_BANK="$$work/pair-bank" <"$$work/keyholder" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; if grep -Fq 'Translation unresolved' "$$work/error"; then echo 'A replay with a bank of another source was taken as unresolved: the bank must be refused.' >&2; exit 1; fi; \
  printf 'Nina a la clé.\nJe vais lui parler.\nAutre lieu.' >"$$work/prior"; \
  printf 'Nina a la clé.\n \nJe vais lui parler.\nAutre lieu.' >"$$work/other-layout"; \
  address=$$(openssl dgst -sha256 -binary "$$work/prior" | xxd -p -c32); other=$$(openssl dgst -sha256 -binary "$$work/other-layout" | xxd -p -c32); \
  jq --rawfile prior "$$work/prior" --rawfile spaced "$$work/other-layout" --arg id "$$address" --arg other "$$other" '.version=3|.records[0]|=(.candidate_sha256=$$id|.context_turns=[])|.records += [(.records[0]|.candidate_sha256=$$other)]|.candidates={($$id):$$prior,($$other):$$spaced}' "$$work/context-bank" >"$$work/linked-bank"; \
  export ROUTE_RECEIPT="$$work/linked" ROUTE_REVIEW_BANK="$$work/linked-bank"; \
  $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=bank-context ROUTE_QUALIFIER_MODE=turn <"$$work/keyholder" >"$$work/output"; cmp "$$work/output" "$$work/keyholder-expected"; \
  jq -e --arg id "$$address" '.review_bank_version==3 and (.review_candidates|keys)==[$$id] and .decision.reason=="carried-dissent" and .decision.student_context_reviews[0].verdict=="persists" and .decision.final.attempts[0].context_reviews[0].verdict=="cleared" and ([.events[]|select(.stage=="student-text-context-review" or .stage=="final-text-context-review")|(.request|fromjson|.messages[1].content|fromjson|.requested_turns)]==[[2,3],[1,2,3]])' "$$ROUTE_RECEIPT" >/dev/null; \
  printf linked >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/linked.shell"; cmp "$$work/linked.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/linked.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  $(MAKE) --no-print-directory -s translate-route-replay ROUTE_REVIEW_BANK= <"$$work/keyholder" >"$$work/replayed"; cmp "$$work/output" "$$work/replayed"; \
  jq '.candidates|=map_values(.+"!")' "$$work/linked-bank" >"$$work/substituted-bank"; \
  if $(MAKE) --no-print-directory -s translate-route-replay ROUTE_REVIEW_BANK="$$work/substituted-bank" <"$$work/keyholder" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; said 'differs from its content address'; \
  plant() { if $(MAKE) --no-print-directory -s translate-route-replay ROUTE_RECEIPT="$$1" ROUTE_REVIEW_BANK="$$2" <"$$work/keyholder" >"$$work/out" 2>"$$work/error"; then exit 1; fi; test ! -s "$$work/out"; said "$$3"; }; \
  jq '.decision.final.attempts[0].context_reviews[0].verdict="persists"' "$$work/bank-context" >"$$work/plant"; plant "$$work/plant" '' 'decision'; \
  jq '.events|=map(if .stage=="final-text-context-review" then .reply=(.reply|sub("cleared";"persists")) else . end)' "$$work/bank-context" >"$$work/plant"; plant "$$work/plant" '' 'final-revision'; \
  jq '.context_reading="whole-turn"' "$$work/bank-context" >"$$work/plant"; plant "$$work/plant" '' 'receipt'; \
  jq '.review_bank_version=3' "$$work/bank-context" >"$$work/plant"; plant "$$work/plant" '' 'receipt'; \
  jq '.records[0].context_turns=[4]' "$$work/context-bank" >"$$work/plant"; plant "$$work/bank-context" "$$work/plant" 'outside the source or candidate'; \
  jq '.version=3' "$$work/context-bank" >"$$work/plant"; plant "$$work/bank-context" "$$work/plant" 'receipt'; \
  jq '.review_candidates|=map_values(.+"!")' "$$work/linked" >"$$work/plant"; plant "$$work/plant" '' 'differs from its content address'; \
  printf 'Nina a la clé.\nJe vais lui parler.\nAutre lieu.\nQuatre.' >"$$work/longer"; longer=$$(openssl dgst -sha256 -binary "$$work/longer" | xxd -p -c32); \
  jq --rawfile text "$$work/longer" --arg id "$$longer" '.records[0].candidate_sha256=$$id|.candidates={($$id):$$text}|.records|=[.[0]]' "$$work/linked-bank" >"$$work/plant"; plant "$$work/linked" "$$work/plant" 'incompatible turn layout'; \
  jq '.events|=map(if .stage=="final-wording-edits" then .reply=(.reply|sub("Mara";"Anna")) else . end)' "$$work/bank-context-stale" >"$$work/plant"; plant "$$work/plant" '' 'final-text-context-review'; \
  jq '.events|=map(if .stage=="final-wording-edits" then .request=(.request|sub("editable_turns";"editable_turn")) else . end)' "$$work/bank-context-stale" >"$$work/plant"; plant "$$work/plant" '' 'final-wording-edits'; \
  jq 'del(.repair_mode)' "$$work/bank-context-stale" >"$$work/plant"; plant "$$work/plant" '' 'final-revision'; \
  jq '.decision.final.attempts[1].repair_edits.edits[0].end=8' "$$work/bank-context-stale" >"$$work/plant"; plant "$$work/plant" '' 'decision'; \
  jq 'del(.context_reading)' "$$work/bank-context" >"$$work/plant"; $(MAKE) --no-print-directory -s translate-route-replay ROUTE_RECEIPT="$$work/plant" ROUTE_REVIEW_BANK= <"$$work/keyholder" >"$$work/replayed"; cmp "$$work/keyholder-expected" "$$work/replayed"; : >"$$work/out"; \
  test ! -s "$$work/out"; unset ROUTE_REVIEW_BANK; export ROUTE_GROUND_VERSION=7; \
  export ROUTE_RECEIPT="$$work/same-revision"; \
  for operation in ground-route-receipt translate-route-replay; do \
    if $(MAKE) --no-print-directory -s "$$operation" ROUTE_GROUND=same-revision <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
    test ! -s "$$work/out"; said 'Translation unresolved'; done; \
  jq -e '.decision | .provider=="none" and .output_sha256==null and .final.attempts[-1].status=="unchanged-revision"' "$$ROUTE_RECEIPT" >/dev/null; \
  export ROUTE_GROUND_VERSION=9 ROUTE_RECEIPT="$$work/punctuation"; \
  $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=name-punctuation <"$$work/named" >"$$work/out"; \
  printf 'Mina: «Elle a dit non.»' >"$$work/expected"; cmp "$$work/out" "$$work/expected"; \
  $(MAKE) --no-print-directory -s translate-route-replay <"$$work/named" >"$$work/replayed"; cmp "$$work/out" "$$work/replayed"; \
  printf name-punctuation >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/punctuation.shell"; cmp "$$work/punctuation.shell" "$$work/punctuation"; test "$$(./ck text ground/route-same.ck 3<"$$work/punctuation.shell" 4<"$$work/punctuation")" = same; \
  for plant in '.version=8' '.events|=map(if .stage=="final-names-draft" then .reply=(.reply|sub("Mina";"Mino")) else . end)'; do jq "$$plant" "$$work/punctuation" >"$$work/plant"; \
    if ROUTE_RECEIPT="$$work/plant" $(MAKE) --no-print-directory -s translate-route-replay <"$$work/named" >"$$work/out" 2>"$$work/error"; then echo "A planted route verified: $$plant" >&2; exit 1; fi; test ! -s "$$work/out"; said 'route.refused "decision"'; done; \
  printf 'O’Brien: She declined.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=name MEANING_LANGUAGE=en >"$$work/internal"; \
  export ROUTE_RECEIPT="$$work/internal-name"; \
  if $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=name-inside <"$$work/internal" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; jq -e '.decision.final.attempts[0].status=="name-evidence-open"' "$$ROUTE_RECEIPT" >/dev/null; \
  printf internal-name >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/internal-name.shell"; cmp "$$work/internal-name.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/internal-name.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  printf 'Invitez Anne-Marie.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=compound MEANING_LANGUAGE=fr >"$$work/compound"; \
  export ASSIST_TARGET=en ROUTE_RECEIPT="$$work/split-compound"; \
  if $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=split-compound <"$$work/compound" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; jq -e '.decision.final.attempts[0].status=="name-evidence-open"' "$$ROUTE_RECEIPT" >/dev/null; \
  printf split-compound >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/split-compound.shell"; cmp "$$work/split-compound.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/split-compound.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/split-compound.shell" | cmp - ground/route-receipts.ck; \
  printf '%s\n' '{"original":"Mina: «Elle a dit non.»","segments":[{"kind":"name","text":"Mina"},{"kind":"other","text":": Elle a dit non.»"}]}' \
    '{"original":"Mina: Elle a dit non.","segments":[{"kind":"name","text":"Mina"},{"kind":"other","text":": Elle a dit non."}]}' \
    '{"original":"Invitez Anne-Marie.","segments":[{"kind":"other","text":"Invitez "},{"kind":"name","text":"Anne"},{"kind":"other","text":"-"},{"kind":"name","text":"Marie"},{"kind":"other","text":"."}]}' \
    '{"original":"Invitez Anne-Marie.","segments":[{"kind":"other","text":"Invitez "},{"kind":"name","text":"Anne-Marie"},{"kind":"other","text":"."}]}' \
    '{"original":"Invitez Anne-Marie.","segments":[{"kind":"other","text":"Invitez "},{"kind":"name","text":"Anne"},{"kind":"name","text":"Marie"},{"kind":"other","text":"."}]}' \
    '{"original":"Invitez AnneMarie.","segments":[{"kind":"other","text":"Invitez "},{"kind":"name","text":"Anne"},{"kind":"name","text":"Marie"},{"kind":"other","text":"."}]}' \
    '{"original":"Dis à D’Arcy: oui","segments":[{"kind":"other","text":"Dis à "},{"kind":"name","text":"D"},{"kind":"other","text":"’"},{"kind":"name","text":"Arcy"},{"kind":"other","text":": oui"}]}' \
    '{"original":"Dis à D’Arcy: oui","segments":[{"kind":"other","text":"Dis à "},{"kind":"name","text":"D’Arcy"},{"kind":"other","text":": oui"}]}' \
    '{"original":"O’Brien: She declined.","segments":[{"kind":"name","text":"OBrien"},{"kind":"other","text":": She declined."}]}' \
    '{"original":"« Mina »: oui","segments":[{"kind":"other","text":"« "},{"kind":"name","text":"Mina"},{"kind":"other","text":" »: oui"}]}' \
    '{"original":"« Mina »: oui","segments":[{"kind":"name","text":"« Mina"},{"kind":"other","text":" »: oui"}]}' \
    '{"original":"« Mina »: oui","segments":[{"kind":"name","text":"Mina"},{"kind":"other","text":": oui"}]}' \
    '{"original":"(Mina), Mara: oui","segments":[{"kind":"name","text":"Mina"},{"kind":"other","text":"), "},{"kind":"name","text":"Mara"},{"kind":"other","text":": oui"}]}' \
    '{"original":"山田：「はい」","segments":[{"kind":"name","text":"山田"},{"kind":"other","text":"：はい"}]}' \
    '{"original":"Jean-Luc: oui","segments":[{"kind":"name","text":"Jean-Luc"},{"kind":"other","text":": oui"}]}' \
    '{"original":"Jean-Luc: oui","segments":[{"kind":"name","text":"JeanLuc"},{"kind":"other","text":": oui"}]}' \
    '{"original":"Anna Anna","segments":[{"kind":"name","text":"Anna"},{"kind":"other","text":" "},{"kind":"name","text":"Anna"}]}' \
    '{"original":"Anna, Anna","segments":[{"kind":"name","text":"Anna"},{"kind":"other","text":" "},{"kind":"name","text":"Anna"}]}' \
    '{"original":"Anna Anna","segments":[{"kind":"name","text":"Anna"},{"kind":"name","text":"Anna"},{"kind":"other","text":" "}]}' \
    '{"original":"Mina Mara","segments":[{"kind":"name","text":"Mara"},{"kind":"other","text":" "},{"kind":"name","text":"Mina"}]}' \
    '{"original":"Mina  Mara","segments":[{"kind":"name","text":"Mina"},{"kind":"other","text":" "},{"kind":"name","text":"Mara"}]}' \
    '{"original":"Hello...","segments":[{"kind":"name","text":"..."},{"kind":"other","text":"Hello"}]}' \
    '{"original":"a--b","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"——"},{"kind":"name","text":"b"}]}' \
    '{"original":"a——b","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"——"},{"kind":"name","text":"b"}]}' \
    '{"original":"a_b","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"_"},{"kind":"name","text":"b"}]}' \
    '{"original":"a·b","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"·"},{"kind":"name","text":"b"}]}' \
    '{"original":"aʼb","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"ʼ"},{"kind":"name","text":"b"}]}' \
    '{"original":"a\u0027b","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"\u0027"},{"kind":"name","text":"b"}]}' \
    '{"original":"a’ b","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"’"},{"kind":"name","text":"b"}]}' \
    '{"original":"a ’b","segments":[{"kind":"name","text":"a"},{"kind":"other","text":" ’"},{"kind":"name","text":"b"}]}' \
    '{"original":"x.y","segments":[{"kind":"other","text":"x"},{"kind":"other","text":"y"}]}' \
    '{"original":"x.y z!","segments":[{"kind":"other","text":"xy z"}]}' \
    '{"original":"x, y","segments":[{"kind":"other","text":"x y"}]}' \
    '{"original":"naïve café: oui","segments":[{"kind":"name","text":"naïve"},{"kind":"other","text":" café: oui"}]}' \
    '{"original":"Mina: «non»","segments":[{"kind":"name","text":"Mina"},{"kind":"other","text":": non"}]}' \
    '{"original":"E=mc2 ¿qué?","segments":[{"kind":"other","text":"E=mc2 que"}]}' \
    '{"original":"José: hola","segments":[{"kind":"name","text":"Jose"},{"kind":"other","text":": hola"}]}' \
    '{"original":"aub","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"u"},{"kind":"name","text":"b"}]}' \
    '{"original":"a27b","segments":[{"kind":"name","text":"a"},{"kind":"other","text":"27"},{"kind":"name","text":"b"}]}' >"$$work/rebind-cases"; printf '%s\n' '[{"kind":"name","text":"Mina"},{"kind":"other","text":": «Elle a dit non.»"}]' \
    '[{"kind":"name","text":"Mina"},{"kind":"other","text":": Elle a dit non."}]' \
    'null' \
    '[{"kind":"other","text":"Invitez "},{"kind":"name","text":"Anne-Marie"},{"kind":"other","text":"."}]' \
    'null' \
    '[{"kind":"other","text":"Invitez "},{"kind":"name","text":"Anne"},{"kind":"name","text":"Marie"},{"kind":"other","text":"."}]' \
    'null' \
    '[{"kind":"other","text":"Dis à "},{"kind":"name","text":"D’Arcy"},{"kind":"other","text":": oui"}]' \
    'null' \
    '[{"kind":"other","text":"« "},{"kind":"name","text":"Mina"},{"kind":"other","text":" »: oui"}]' \
    '[{"kind":"name","text":"« Mina"},{"kind":"other","text":" »: oui"}]' \
    'null' \
    '[{"kind":"other","text":"("},{"kind":"name","text":"Mina"},{"kind":"other","text":"), "},{"kind":"name","text":"Mara"},{"kind":"other","text":": oui"}]' \
    'null' \
    '[{"kind":"name","text":"Jean-Luc"},{"kind":"other","text":": oui"}]' \
    'null' \
    '[{"kind":"name","text":"Anna"},{"kind":"other","text":" "},{"kind":"name","text":"Anna"}]' \
    '[{"kind":"name","text":"Anna"},{"kind":"other","text":", "},{"kind":"name","text":"Anna"}]' \
    'null' \
    'null' \
    'null' \
    'null' \
    'null' \
    'null' \
    'null' \
    'null' \
    'null' \
    'null' \
    'null' \
    '[{"kind":"name","text":"a"},{"kind":"other","text":" ’"},{"kind":"name","text":"b"}]' \
    'null' \
    'null' \
    '[{"kind":"other","text":"x, y"}]' \
    '[{"kind":"name","text":"naïve"},{"kind":"other","text":" café: oui"}]' \
    '[{"kind":"name","text":"Mina"},{"kind":"other","text":": «non»"}]' \
    'null' \
    'null' \
    '[{"kind":"name","text":"a"},{"kind":"other","text":"u"},{"kind":"name","text":"b"}]' \
    '[{"kind":"name","text":"a"},{"kind":"other","text":"27"},{"kind":"name","text":"b"}]' >"$$work/rebind-expected"; \
  ./ck text ground/route-rebind.ck 3<"$$work/rebind-cases" >"$$work/rebind-answers"; cmp "$$work/rebind-answers" "$$work/rebind-expected"; \
  export ASSIST_TARGET=fr ROUTE_GROUND_VERSION=10 ROUTE_RECEIPT="$$work/commitment"; \
  $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=force-change <"$$work/u" >"$$work/out"; \
  printf 'Elle a dit non.' >"$$work/expected"; cmp "$$work/expected" "$$work/out"; \
  jq -e '.decision.final|.status=="revision" and [.attempts[].status]==["commitment-drift","covered"] and .attempts[0].commitments.confirmation==["differs"]' "$$ROUTE_RECEIPT" >/dev/null; \
  $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; \
  jq -e '[.events[]|select(.stage=="final-focus" or .stage=="final-force-source")|.stage]==["final-focus","final-force-source"]' "$$ROUTE_RECEIPT" >/dev/null; \
  printf commitment >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/commitment.shell"; cmp "$$work/commitment.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/commitment.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/commitment.shell" | cmp - ground/route-receipts.ck; \
  plant10() { if ROUTE_RECEIPT="$$work/plant" $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo "A planted route verified: $$1" >&2; exit 1; fi; test ! -s "$$work/out"; said "$$2"; }; \
  jq '.version=9' "$$work/commitment" >"$$work/plant"; plant10 version9 'route.refused "events"'; \
  jq '.events|=map(select(.stage!="final-force-source"))' "$$work/commitment" >"$$work/plant"; plant10 source-force 'route.refused "final-force-source"'; \
  jq '.decision.final.attempts[0].commitments.comparison=["agrees"]' "$$work/commitment" >"$$work/plant"; plant10 comparison 'route.refused "decision"'; \
  export ROUTE_RECEIPT="$$work/commitment-student"; \
  $(MAKE) --no-print-directory -s ground-route-receipt ROUTE_GROUND=force-student <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; \
  jq -e '.decision|.reason=="commitment-drift" and .provider=="teacher" and .student_commitments.confirmation==["differs"]' "$$ROUTE_RECEIPT" >/dev/null; \
  $(MAKE) --no-print-directory -s translate-route-replay <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; \
  printf commitment-student >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/commitment-student.shell"; cmp "$$work/commitment-student.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/commitment-student.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/commitment-student.shell" | cmp - ground/route-receipts.ck; \
  jq -e '[.events[]|select(.stage|test("focus|force|confirm"))|.stage]==["student-focus","student-force-source","student-force-draft","student-confirm-source","student-confirm-draft","final-force-draft"]' "$$ROUTE_RECEIPT" >/dev/null; \
  jq 'del(.decision.student_commitments)' "$$work/commitment-student" >"$$work/plant"; plant10 dropped-student 'route.refused "decision"'; \
  jq '.events|=map(if .stage=="student-focus" then .request=(.request|sub("focus";"focuz")) else . end)' "$$work/commitment-student" >"$$work/plant"; plant10 focus-request 'route.refused "student-focus"'; \
  for fixture in force-negation force-negation-drift force-open force-held; do \
    export ROUTE_RECEIPT="$$work/$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out" 2>"$$work/error"; then \
        case "$$fixture" in force-open|force-held) exit 1;; force-negation) printf 'Elle a dit non.' >"$$work/wanted";; *) printf 'Elle a répondu non.' >"$$work/wanted";; esac; cmp "$$work/wanted" "$$work/out"; \
      else case "$$fixture" in force-open|force-held) test ! -s "$$work/out" && said 'Translation unresolved:';; *) cat "$$work/error"; exit 1;; esac; fi; done; \
    printf %s "$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$fixture.shell"; cmp "$$work/$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/$$fixture.shell" | cmp - ground/route-receipts.ck; done; \
  jq -e '[.decision.final.attempts[]|[.status,.commitments.status]]==[["commitment-drift","commitment-drift"],["covered","no-confirmed-drift"]] and .decision.final.attempts[0].commitments.negation.comparison==["differs"]' "$$work/force-negation-drift" >/dev/null; \
  jq -e '[.decision.final.attempts[]|[.status,.commitments.status]]==[["commitment-drift","commitment-drift"],["unchanged-disputed-turn","commitment-drift"]]' "$$work/force-held" >/dev/null; \
  jq -e '.decision.final.attempts[0]|.status=="commitment-unresolved" and .commitments.comparison==["open"] and .commitments.contrasts==[]' "$$work/force-open" >/dev/null; \
  jq '.events|=map(if .stage=="final-negation-draft" then .reply=(.reply|sub("inside";"outside")) else . end)' "$$work/force-negation-drift" >"$$work/plant"; plant10 negation-reply 'route.refused "events"'; \
  jq '.decision.final.attempts[1].commitments.status="commitment-drift"' "$$work/force-negation-drift" >"$$work/plant"; plant10 revision-record 'route.refused "decision"'; \
  export ROUTE_GROUND_VERSION=1; \
  for fixture in two-findings changed; do \
    export ROUTE_RECEIPT="$$work/policy1-$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out"; case "$$fixture" in two-findings) printf 'Elle a refus\303\251.' >"$$work/wanted";; *) printf 'Elle a dit non.' >"$$work/wanted";; esac; cmp "$$work/wanted" "$$work/out"; done; \
    printf %s "policy1-$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/policy1-$$fixture.shell"; cmp "$$work/policy1-$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/policy1-$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/policy1-$$fixture.shell" | cmp - ground/route-receipts.ck; done; \
  perl -pe 's/^  "version": 1,$$/  "version": 3,/' "$$work/policy1-two-findings" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/policy1-two-findings"; plant10 policy-3 'route.refused "turn-source"'; \
  perl -pe 's/(index\\+":4,\\+"state\\+":\\+")preserved/$${1}changed/' "$$work/policy1-two-findings" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/policy1-two-findings"; plant10 compare-reply 'route.refused "fallback"'; \
  export ROUTE_GROUND_VERSION=11; \
  for fixture in ref-correction ref-student; do \
    export ROUTE_RECEIPT="$$work/$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; done; \
    jq -e '.decision|.provider=="teacher" and (.final.attempts[-1].references.comparison==["agrees"]) and ((.student_references // .final.attempts[0].references).comparison==["differs"])' "$$ROUTE_RECEIPT" >/dev/null; \
    printf %s "$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$fixture.shell"; cmp "$$work/$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/$$fixture.shell" | cmp - ground/route-receipts.ck; done; \
  jq -e '[.events[]|select(.stage|test("reference"))|.stage]==["final-references-source","final-reference-reading-source","final-reference-anchor-source","final-reference-reading-draft","final-reference-anchor-draft","final-reference-reading-draft","final-reference-anchor-draft"]' "$$work/ref-correction" >/dev/null; \
  jq -e '[.events[]|select(.stage|test("reference"))|.stage]|.[0:6]==["student-references-source","student-reference-reading-source","student-reference-anchor-source","student-reference-reading-draft","student-reference-anchor-draft","final-reference-reading-draft"]' "$$work/ref-student" >/dev/null; \
  jq '.version=9' "$$work/ref-correction" >"$$work/plant"; plant10 ref-version9 'route.refused "events"'; \
  jq '.events|=map(select(.stage!="final-references-source"))' "$$work/ref-correction" >"$$work/plant"; plant10 ref-plan 'route.refused "final-references-source"'; \
  jq '.events|=map(select(.stage!="final-reference-reading-draft"))' "$$work/ref-correction" >"$$work/plant"; plant10 ref-reading-dropped 'route.refused "final-reference-reading-draft"'; \
  jq '.events|=map(if .stage=="final-reference-reading-draft" then .request=(.request|sub("focus";"focuz")) else . end)' "$$work/ref-correction" >"$$work/plant"; plant10 ref-reading-request 'route.refused "final-reference-reading-draft"'; \
  jq '.events|=map(if .stage=="final-references-source" then .reply=(.reply|sub("declining";"leaving")) else . end)' "$$work/ref-correction" >"$$work/plant"; plant10 ref-plan-reply 'route.refused "final-reference-reading-source"'; \
  jq '.events|=map(if .stage=="final-reference-anchor-source" then .reply=(.reply|sub("true";"false")) else . end)' "$$work/ref-correction" >"$$work/plant"; plant10 ref-anchor-reply 'route.refused "events"'; \
  jq '.decision.final.attempts[0].references.comparison=["agrees"]' "$$work/ref-correction" >"$$work/plant"; plant10 ref-comparison 'route.refused "decision"'; \
  jq '.decision.final.attempts[1].references.status="reference-drift"' "$$work/ref-correction" >"$$work/plant"; plant10 ref-revision-record 'route.refused "decision"'; \
  jq 'del(.decision.student_references)' "$$work/ref-student" >"$$work/plant"; plant10 ref-dropped-student 'route.refused "decision"'; \
  export ROUTE_GROUND_VERSION=12; \
  for fixture in ref-correction ref-student; do \
    export ROUTE_RECEIPT="$$work/testimony-$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; done; \
    jq -e '.decision|.provider=="teacher" and .final.attempts[-1].contrast_tests.comparison==["agrees"] and ((.student_contrasts // .final.attempts[0].contrast_tests).comparison==["differs"])' "$$ROUTE_RECEIPT" >/dev/null; \
    printf %s "testimony-$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/testimony-$$fixture.shell"; cmp "$$work/testimony-$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/testimony-$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/testimony-$$fixture.shell" | cmp - ground/route-receipts.ck; done; \
  for fixture in qualifier-retry qualifier-refused contrast-language contrast-refused contrast-position; do \
    kept=$$fixture; case "$$fixture" in qualifier-*) kept=testimony-$$fixture;; esac; export ROUTE_RECEIPT="$$work/$$kept"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(MAKE) --no-print-directory -s "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out" 2>"$$work/error"; then \
        case "$$fixture" in qualifier-retry|contrast-language) cmp "$$work/expected" "$$work/out";; *) exit 1;; esac; \
      else case "$$fixture" in qualifier-refused|contrast-refused|contrast-position) test ! -s "$$work/out" && said 'Translation unresolved:';; *) cat "$$work/error"; exit 1;; esac; fi; done; \
    printf %s "$$kept" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$kept.shell"; cmp "$$work/$$kept.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$kept.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/$$kept.shell" | cmp - ground/route-receipts.ck; done; \
  jq -e '.decision.final.attempts[0] | .status=="contrast-open" and .contrast_tests.confirmation.initial==["differs"] and .contrast_tests.comparison==["open"]' "$$work/contrast-position" >/dev/null; \
  jq -e '[.events[]|select(.stage|test("contrast|language"))|.stage]==["final-contrast-design","final-contrast-source","final-contrast-draft","final-confirm-contrast-source","final-confirm-contrast-draft"]' "$$work/contrast-position" >/dev/null; \
  jq -e '[.events[]|select(.stage|test("language"))|.stage]==["final-candidate-language"] and .decision.final.attempts[0].coverage.directions.draft.candidate_language[0].state=="target"' "$$work/contrast-language" >/dev/null; \
  jq '.version=9' "$$work/testimony-ref-correction" >"$$work/plant"; plant10 contrast-version9 'route.refused "events"'; \
  jq '.events|=map(select(.stage!="final-contrast-design"))' "$$work/testimony-ref-correction" >"$$work/plant"; plant10 contrast-design 'route.refused "final-contrast-design"'; \
  jq '.events|=map(if .stage=="final-contrast-design" then .reply=(.reply|sub("woman";"girl")) else . end)' "$$work/testimony-ref-correction" >"$$work/plant"; plant10 contrast-design-reply 'route.refused "final-contrast-source"'; \
  jq '.events|=map(if .stage=="final-contrast-draft" then .request=(.request|sub("anchor";"anchoz")) else . end)' "$$work/testimony-ref-correction" >"$$work/plant"; plant10 contrast-read-request 'route.refused "final-contrast-draft"'; \
  jq '.events|=map(select(.stage!="final-confirm-contrast-source"))' "$$work/contrast-position" >"$$work/plant"; plant10 contrast-confirmation 'route.refused "final-confirm-contrast-source"'; \
  jq '.decision.final.attempts[0].contrast_tests.comparison=["agrees"]' "$$work/testimony-ref-correction" >"$$work/plant"; plant10 contrast-comparison 'route.refused "decision"'; \
  jq '.decision.final.attempts[0].contrast_tests.confirmation.initial=["agrees"]' "$$work/contrast-position" >"$$work/plant"; plant10 contrast-confirmation-record 'route.refused "decision"'; \
  jq '.decision.final.attempts[1].contrast_tests.status="contrast-drift"' "$$work/testimony-ref-correction" >"$$work/plant"; plant10 contrast-revision-record 'route.refused "decision"'; \
  jq 'del(.decision.student_contrasts)' "$$work/testimony-ref-student" >"$$work/plant"; plant10 contrast-dropped-student 'route.refused "decision"'; \
  jq '.events|=map(select(.stage!="final-candidate-language"))' "$$work/contrast-language" >"$$work/plant"; plant10 candidate-language 'route.refused "final-candidate-language"'; \
  jq '.events|=map(select(.stage!="final-qualifier-location-source"))' "$$work/testimony-qualifier-retry" >"$$work/plant"; plant10 qualifier-location 'route.refused "final-qualifier-location-source"'; \
  echo 'translation route: grounded student preserved, drift and incomplete evidence selected the teacher, failed fallback withheld delivery'
endef

# A relative pronoun and an explicit identity should yield the same event.
# The same words in a second turn are anchored independently.
define verify_turn_bindings
@$(MEANING_WORK); \
  printf project >"$$work/project"; printf compare >"$$work/compare"; \
  compile() { printf %s "$$1"|$(CANONICAL_WORDS) >"$$work/input"; \
    ./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/project" <"$$work/input"; }; \
  scope=$$(printf original|openssl dgst -sha256 -binary|xxd -p -c32); frames='(list (turn.frame 1 2 "I passed it.") (turn.frame 2 1 "I passed it. Then she told him."))'; \
  ledger() { printf '(turn.ledger [bytes %s] %s (list %s %s %s))' "$$scope" "$$frames" \
    "(turn.fact 1 \"I passed it.\" 0 0 $$1 $$2 \"assertion\" 1)" \
    "(turn.fact 2 \"I passed it.\" 0 0 $$3 $$4 \"assertion\" 2)" \
    "(turn.fact 2 \"$$5\" 3 $$6 $$7 $$8 \"report\" 3)"; }; \
  compile "$$(ledger -1 -2 -1 -2 'she told him' 2 -1 -2)" >"$$work/source"; \
  verify() { result=$$1; shift; compile "$$(ledger "$$@")" >"$$work/draft"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/compare" <"$$work/source" 4<"$$work/draft")" = "$$result"; }; \
  verify covered 1 2 2 1 'she told him' 2 3 2; \
  verify turn-relations-differ 1 2 1 2 'she told him' 2 3 2; \
  verify draft-evidence-open 1 2 2 1 'she told him' 0 -1 -2; \
  verify draft-evidence-open 1 2 2 1 'words from another turn' 2 3 2; \
  printf partial >"$$work/partial"; printf preserves >"$$work/preserves"; \
  partial() { ledger 1 2 2 1 "$$@" | $(CANONICAL_WORDS) >"$$work/input"; \
    ./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/partial" <"$$work/input"; }; \
  partial 'she told him' 0 3 -2 >"$$work/before"; \
  preserves() { expected=$$1; shift; partial "$$@" >"$$work/after"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/preserves" <"$$work/before" 4<"$$work/after")" = "$$expected"; }; \
  preserves covered 'she told him' 0 3 2; preserves repair-conflict 'she told him' 0 1 2; \
  preserves repair-conflict 'I passed it.' 0 3 2; \
  printf name-coverage >"$$work/name-mode"; \
  name_book() { printf '(turn.ledger [bytes %s] (list (turn.frame 1 0 "%s")) (list))' "$$scope" "$$1" | $(CANONICAL_WORDS); }; \
  name_list() { printf '(list (turn.witness 1 "%s") (turn.witness 1 "%s"))' "$$1" "$$2" | $(CANONICAL_WORDS); }; \
  name_book 'Ann saw Ann.' >"$$work/repeated-name"; name_book 'Ann saw Lee.' >"$$work/two-names"; \
  name_list Ann Ann >"$$work/ann-twice"; name_list Ann Lee >"$$work/ann-lee"; name_list Lee Ann >"$$work/lee-ann"; \
  names() { test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/name-mode" <"$$work/$$1" 4<"$$work/$$2" 5<"$$work/$$3" 6<"$$work/$$4")" = "$$5"; }; \
  names repeated-name repeated-name ann-twice ann-twice covered; names two-names two-names ann-lee lee-ann covered; \
  names repeated-name two-names ann-twice ann-lee name-binding-differs; names repeated-name two-names ann-twice ann-twice name-evidence-open; \
  printf reference-comparison >"$$work/ref-mode"; \
  ref_book() { printf '(turn.ledger [bytes %s] (list (turn.frame 0 0 "%s")) (list %s %s))' "$$scope" "$$1" "$$2" "$$3" | $(CANONICAL_WORDS); }; \
  person() { printf '(turn.reference 1 %s "%s" "%s" %s referent.ordinary %s)' "$$1" "$$2" "$$3" "$$4" "$$5"; }; \
  subjects='The young woman arrived. A man stayed.'; first=$$(person 1 'young woman' 'young woman arrived' referent.feminine 0); \
  compare_people() { ref_book "$$subjects" "$$first" "$$1" >"$$work/ref-proposal"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/ref-mode" <"$$work/ref-baseline" 4<"$$work/ref-proposal")" = "$$(printf '%s\n%s' "$$2" "$$3")"; }; \
  distinct=$$(person 2 'A man' 'A man stayed' referent.masculine 0); ref_book "$$subjects" "$$first" "$$distinct" >"$$work/ref-baseline"; \
  compare_people "$$distinct" agrees agrees; \
  compare_people "$$(person 2 'woman' 'The young woman arrived.' referent.feminine 0)" open open; \
  compare_people "$$(person 2 'A man' 'A man stayed' referent.masculine 1)" agrees differs; \
  compare_people "$$(person 2 'A man' 'A man stayed' assist.open 0)" agrees open; \
  compare_people "$$(person 2 'A man' '' referent.masculine 0)" agrees open; \
  compare_people "$$(person 2 'A man' 'A man stayed' referent.premises 0)" agrees open; \
  printf contrast-testimony >"$$work/testimony-mode"; \
  uttered() { printf '(turn.ledger [bytes %s] (list (turn.frame 1 2 "Is it required?") (turn.frame 2 1 "It is allowed.")) (list (turn.testimony %s %s "%s" "%s" %s)))' "$$1" "$$2" "$$3" "$$4" "$$5" "$$6" | $(CANONICAL_WORDS); }; \
  uttered "$$scope" 1 1 'required' 'Is it required?' turn.alternative-one >"$$work/ask-source"; \
  testimony() { expected=$$1; shift; uttered "$$@" >"$$work/ask-draft"; test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/testimony-mode" <"$$work/ask-source" 4<"$$work/ask-draft")" = "$$expected"; }; \
  testimony agrees "$$scope" 1 1 'required' 'required' turn.alternative-one; testimony differs "$$scope" 1 1 'required' 'Is it required?' turn.alternative-two; \
  testimony open "$$scope" 1 1 'Is it' 'required' turn.alternative-one; testimony open "$$scope" 1 1 'allowed' 'It is allowed.' turn.alternative-one; \
  testimony open "$$scope" 1 1 'Is it required?' 'required' turn.alternative-one; \
  testimony open "$$scope" 1 2 'required' 'required' turn.alternative-one; testimony open "$$scope" 1 1 'required' 'required' assist.open; \
  testimony open "$$scope" 2 1 'allowed' 'It is allowed.' turn.alternative-one; testimony turn-scope-differs 02 1 1 'required' 'required' turn.alternative-one; \
  printf 'retained 0\nkept 1 authority first candidate\nretained 0\nasked 2 2 action 3 actor' >"$$work/dissent-expected"; ./ck text ground/route-contrasts.ck >"$$work/dissent-answer"; cmp "$$work/dissent-expected" "$$work/dissent-answer"; \
  printf reread-event >"$$work/event-mode"; \
  variant() { ledger "$$@" | $(CANONICAL_WORDS); }; \
  variant 1 2 2 1 'she told him' 2 3 2 >"$$work/baseline"; \
  variant 2 2 2 1 'she told him' 2 3 2 >"$$work/disagrees"; \
  reread() { expected=$$1; book=$$2; other=$$3; event=$$4; who=$$5; listener=$$6; first_actor=$$7; next_actor=$$8; src_quote=$${9:-I passed it.}; dst_quote=$${10:-I passed it.}; \
    printf '(turn.ledger [bytes %s] (list) (list (turn.fact %s "%s" %s %s %s %s "assertion" %s) (turn.fact %s "%s" %s %s %s %s "assertion" %s)))' \
      "$$scope" "$$event" "$$src_quote" "$$who" "$$listener" "$$first_actor" "$$listener" "$$event" "$$event" "$$dst_quote" "$$who" "$$listener" "$$next_actor" "$$listener" "$$event" | $(CANONICAL_WORDS) >"$$work/fresh"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/event-mode" <"$$work/$$book" 4<"$$work/$$other" 5<"$$work/fresh")" = "$$expected"; }; \
  reread source-reading baseline disagrees 1 1 2 1 1; reread draft-reading baseline disagrees 1 1 2 2 2; \
  reread drift baseline disagrees 1 1 2 1 2; reread uncertain baseline disagrees 1 1 2 3 3; \
  variant 1 2 2 1 'I passed it.' 2 3 2 >"$$work/collision"; \
  variant 1 2 1 1 'she told him' 2 3 2 >"$$work/other-turn"; \
  reread uncertain collision other-turn 2 2 1 2 2; \
  ledger 1 2 2 1 'it. Then she' 2 3 2 | sed 's/(turn.fact 2 "I passed it\."/(turn.fact 2 "I passed it. Then"/' | $(CANONICAL_WORDS) >"$$work/crossing"; \
  reread uncertain crossing other-turn 2 2 1 2 2 'I passed it. Then' 'I passed it.'; \
  reread uncertain baseline other-turn 2 2 1 2 2 'I passed it. Then she told him.' 'I passed it.'; \
  printf event-resolution >"$$work/event-mode"; ledger -1 -2 -1 -2 'she told him' 2 -1 -2 | $(CANONICAL_WORDS) >"$$work/original"; \
  printf '(list 3)' | $(CANONICAL_WORDS) >"$$work/event-index"; \
  check_citation() { printf '(list (turn.review (turn.witness 2 "%s") (turn.witness 2 "%s") "source-reading"))' "$$1" "$$2" | $(CANONICAL_WORDS) >"$$work/review"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/event-mode" <"$$work/original" 4<"$$work/original" 5<"$$work/review" 6<"$$work/event-index")" = "$$3"; }; \
  check_citation 'she told him' 'Then she told him.' covered; \
  check_citation 'I passed it.' 'she told him' resolution-evidence-open; \
  check_citation 'she told him' 'I passed it.' resolution-evidence-open; \
  printf turn-coverage >"$$work/coverage"; \
  verdict() { printf '(turn.review (turn.witness %s "I passed it.") (turn.witness %s "I passed it.") "%s")' "$$1" "$$2" "$$3"; }; \
  coverage() { expected=$$1; shift; printf '(list %s)' "$$*" | $(CANONICAL_WORDS) >"$$work/reviews"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/coverage" <"$$work/original" 4<"$$work/original" 5<"$$work/reviews")" = "$$expected"; }; \
  first=$$(verdict 1 1 supported); second=$$(verdict 2 2 supported); \
  coverage covered "$$first" "$$second"; coverage coverage-incomplete "$$first"; \
  coverage resolution-evidence-open "$$first" "$$first"; coverage resolution-evidence-open "$$second" "$$first"; \
  coverage resolution-evidence-open "$$first" "$$(verdict 2 1 supported)"; \
  coverage grounded-drift "$$first" "$$(verdict 2 2 unsupported)"; coverage resolution-uncertain "$$first" "$$(verdict 2 2 uncertain)"; \
  printf scene-coverage >"$$work/coverage"; \
  coverage covered "(list $$first $$first)" "(list $$second)"; coverage coverage-incomplete "(list $$first)" '(list)'; \
  coverage grounded-drift "(list $$first)" "(list $$second $$(verdict 2 2 unsupported))"; \
  coverage resolution-evidence-open "(list $$first $$second)" "(list $$second)"; \
  printf reference-links >"$$work/link-mode"; \
  relation() { printf '(turn.ledger [bytes %s] (list (turn.frame 0 0 "Mara has it.") (turn.frame 0 0 "I asked her.")) (list (turn.review (turn.witness %s "%s") (turn.witness %s "%s") "%s")))' "$$scope" "$$1" "$$2" "$$3" "$$4" "$$5" | $(CANONICAL_WORDS); }; \
  relation 1 Mara 2 her shared >"$$work/links-a"; \
  link_check() { expected=$$1; shift; relation "$$@" >"$$work/links-b"; test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/link-mode" <"$$work/links-a" 4<"$$work/links-b")" = "$$expected"; }; \
  link_check agrees 1 Mara 2 her shared; link_check differs 1 Mara 2 her conflict; link_check differs 1 Mara 2 her distinct; \
  link_check open 1 Mara 2 her undetermined; link_check open 1 her 2 Mara shared; link_check open 2 her 1 Mara shared; \
  printf commitments >"$$work/commit-mode"; \
  commitment() { printf '(turn.ledger [bytes %s] %s (list (turn.fact %s "%s" 0 0 0 0 "%s" %s)))' "$$scope" "$$frames" "$$1" "$$2" "$$3" "$$4" | $(CANONICAL_WORDS); }; \
  commitment 2 'she told him' expected 1 >"$$work/observed"; \
  distinction() { expected=$$1; shift; commitment "$$@" >"$$work/candidate"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/commit-mode" <"$$work/observed" 4<"$$work/candidate")" = "$$expected"; }; \
  distinction agrees 2 'she told him' expected 1; distinction differs 2 'she told him' stated 1; \
  distinction open 2 'she told him' open 1; distinction open 1 'I passed it.' stated 1; \
  distinction open 2 'another phrase' stated 1; distinction open 2 'she told him' stated 2; \
  printf commitment-binding >"$$work/commit-mode"; \
  distinction bound 2 'Then she told him.' expected 1; distinction open 2 'I passed it.' stated 1; \
  printf scene-coverage >"$$work/coverage"; \
  coverage covered "(list $$first $$first)" "(list $$second)"; coverage coverage-incomplete "(list $$first)" '(list)'; \
  coverage grounded-drift "(list $$first)" "(list $$second $$(verdict 2 2 unsupported))"; \
  coverage resolution-evidence-open "(list $$first $$second)" "(list $$second)"; \
  printf commitments >"$$work/commit-mode"; \
  ledger 1 2 2 1 'I passed it.' 2 3 2 | $(CANONICAL_WORDS) >"$$work/duplicate-witness"; \
  test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/commit-mode" <"$$work/duplicate-witness" 4<"$$work/duplicate-witness")" = "$$(printf 'agrees\nopen\nopen')"; \
  scope=$$(printf unrelated|openssl dgst -sha256 -binary|xxd -p -c32); verify turn-scope-differs 1 2 2 1 'she told him' 2 3 2; \
  echo 'translation: repeated wording was grounded in its own turn, swapped roles and ungrounded quotation contexts were referred'
endef
