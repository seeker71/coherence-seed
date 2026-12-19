define verify_translation_delivery
@set -eu; $(SAID) \
  work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; mkdir "$$work/private" "$$work/letters"; \
  $(call fixture_worker,$$work); \
  word no >"$$work/none"; cp "$$work/none" "$$work/private/authority"; cp "$$work/none" "$$work/private/listening"; \
  $(call exchange_worker,g) \
  trap 'exec 7>&-; wait "$$worker" || :; exec 9>&-; wait "$$fixture_pid" || { rm -rf "$$work"; exit 1; }; rm -rf "$$work"' EXIT; \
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
$(verify_route_receipt)
endef

define verify_translation_reference
$(verify_unicode_rows)
$(verify_meaning_receipt)
$(verify_discovery_receipt)
$(verify_wire_rows)
$(verify_assist_receipt)
$(verify_route_replies)
$(verify_scene_reading)
$(verify_turn_bindings)
endef

# The rows of translation/unicode-categories.ck and translation/unicode-space.ck, held against what a regular-expression engine
# answered of Unicode 16: the runs of each general category over every code point a JSON text can hold, its runs of \s, and the
# letter, punctuation and space classes at every first and last code point of a run. They were asked of jq 1.8.2's \p{..} and
# \s when the shell's names check read them, and are kept as rows (ground/unicode-reference.ck) now that nothing reads jq; they
# change with the Unicode version, by a reviewed change, never by a check. ground/unicode-held.ck answers whether the rows say
# the same, with counts of what was asked. Two plants, a run of another category and a class the reference does not give, must
# be named.
define verify_unicode_rows
@$(MEANING_WORK); \
  printf ground/unicode-reference.ck >"$$work/path"; kept() { printf %s "$$1" >"$$work/key"; ./ck text translation/text-of.ck 3<"$$work/path" 4<"$$work/key" >"$$work/$$1"; }; \
  kept runs; kept spaces; kept classes; \
  held() { ./ck text ground/unicode-held.ck 3<"$$work/$$1" 4<"$$work/spaces" 5<"$$work/$$2"; }; \
  answer=$$(held runs classes); case "$$answer" in "held: "*) :;; *) echo "unicode: $$answer" >&2; exit 1;; esac; \
  sed '100s/ Ll$$/ Lu/' "$$work/runs" >"$$work/planted"; test "$$(held planted classes)" = 'general category differs at 295: Ll to 295 here, Lu from 295 to 295 in the reference'; \
  awk '!d && $$2==1 {$$2=0; d=1} {print}' "$$work/classes" >"$$work/planted"; test "$$(held runs planted)" = "the classes of 48 differ from the reference's"; \
  echo "unicode: $$answer"
endef

# Reparse a retained provider reply with the ordinary offline verifier. The
# altered proposal is itself a valid NUMS document anchored to the same words.
define verify_meaning_receipt
@set -eu; $(SAID) umask 077; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
  evidence="$$work/receipt"; mkdir "$$evidence"; \
  $(call fixture_worker,$$work); \
  source='Rani brought tea.'; \
  word "(lingua.utterance \"Mira\" \"tea at noon\" \"en\" \"und\" \"$$source\" \"fixture\")" >"$$work/voice"; \
  ./ck text lens/to-print.ck form/interchange.ck <"$$work/voice" | ./ck text translation/digest-stdin.ck >"$$evidence/source-id"; \
  printf '%s' 'fixture GGUF' | ./ck text translation/digest-stdin.ck >"$$evidence/weights"; \
  printf '%s' 'fixture runtime' | ./ck text translation/digest-stdin.ck >"$$evidence/runtime"; \
  mkdir "$$work/fx"; printf %s "$$work/fx" >"$$work/fx-folder"; ./ck text ground/meaning-fixtures.ck 3<"$$work/fx-folder" >/dev/null; \
  cp "$$work/fx/request-brought" "$$evidence/request"; ./ck text translation/digest-stdin.ck <"$$evidence/request" >"$$work/request-hash"; \
  cp "$$work/fx/reply" "$$evidence/reply"; \
  ./ck text translation/digest-stdin.ck <"$$evidence/reply" >"$$evidence/reply-hash"; printf '%s' propose >"$$work/mode"; \
  propose() { word "(list (meaning.suggestion \"$$source\" \"$$1\" (list (meaning.argument \"agent\" \"Rani\"))))" >"$$work/rows"; \
    ./ck text translation/meaning-model-codec.ck 3<"$$work/mode" 4<"$$evidence/weights" 5<"$$evidence/runtime" \
      6<"$$evidence/reply-hash" 7<"$$work/rows" 8<"$$evidence/reply" 9<"$$work/request-hash" <"$$work/voice"; }; \
  verify() { $(MAKE) -s meaning-verify-local MEANING_EVIDENCE_DIR="$$evidence" MEANING_DOCUMENT="$$work/$$1" <"$$work/voice"; }; \
  propose bringing >"$$work/recorded"; propose requesting >"$$work/altered"; verify recorded; \
  refused() { if verify "$$1" >"$$work/refusal" 2>&1; then echo "The offline verifier accepted $$2." >&2; exit 1; fi; \
    grep -Fq 'The document differs from the retained model reply.' "$$work/refusal" || { cat "$$work/refusal" >&2; exit 1; }; }; \
  refused altered 'an altered relation'; cp "$$work/fx/request-asked" "$$evidence/request"; refused recorded 'a substituted system prompt'; \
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
  request "$$work/premise" "$$work/candidates/0.json"; cp "$$work/request" "$$work/forward.request"; request "$$work/candidates/0.json" "$$work/premise"; cp "$$work/request" "$$work/reverse.request"; printf %s "$$work" >"$$work/folder"; ./ck text ground/discovery-fixtures.ck 3<"$$work/folder" >/dev/null; cp "$$work/fixture-receipt" "$$work/receipt"; \
  replay() { $(MAKE) --no-print-directory -s "$$1" MATCH_RESULT="$$work/saved" MATCH_RECEIPT="$$2" <"$$work/query"; }; \
  replay meaning-replay-discovery "$$work/receipt" >"$$work/saved"; replay meaning-verify-discovery "$$work/receipt"; \
  cp "$$work/fixture-edited-reply" "$$work/edited"; \
  if replay meaning-verify-discovery "$$work/edited" >"$$work/rejected" 2>&1; then exit 1; fi; grep -Fq 'differs from independently replayed evidence' "$$work/rejected"; \
  cp "$$work/fixture-edited-request" "$$work/edited"; \
  if replay meaning-replay-discovery "$$work/edited" >"$$work/rejected" 2>&1; then exit 1; fi; grep -Fq 'Different forward request' "$$work/rejected"; \
  mkdir "$$work/studies"; cp "$$work/receipt" "$$work/studies/a.json"; \
  cp "$$work/fixture-other" "$$work/studies/b.json"; \
  chmod 400 "$$work/studies/"*.json; \
  $(MAKE) --no-print-directory -s meaning-combine-discovery MATCH_RECEIPTS="$$work/studies" <"$$work/query" >"$$work/joint"; \
  ./ck text lens/show-canonical.ck lens/all.ck <"$$work/joint" >"$$work/view"; grep -Fq match.conflict "$$work/view"; \
  echo 'discovery: replay refused changed evidence and kept a disagreement from two read-only provider receipts; a file written again with its size and time put back was hashed again, and the bound kept the answers used last'
endef

# The requests and replies of the model servers, built and read by translation/wire.ck (the discovery and meaning requests, their
# replies, the receipts of a discovery, the tokenizer and embedding exchanges of a relay, the config and the cache header of an MLX
# checkpoint), on the rows of ground/wire-cases.ck: the answers the shell's own jq gave of each input, good and planted wrong, when
# its filters were taken out (a request byte for byte, a refusal as a refusal). ground/wire-held.ck says the first that differs; a
# planted answer must be named.
define verify_wire_rows
@$(MEANING_WORK); \
  answer=$$(./ck text ground/wire-held.ck 3</dev/null); case "$$answer" in "held: "*) :;; *) echo "wire: $$answer" >&2; exit 1;; esac; \
  printf 1 >"$$work/planted"; test "$$(./ck text ground/wire-held.ck 3<"$$work/planted")" = 'differs at case 1 of mode meaning-request'; \
  echo "wire: $$answer"
endef

# Exercise both branches with retained provider exchanges and no model installation. ground/assist-receipt.ck is the whole
# route of translation/assist-form.ck with a provider that answers from the rows of ground/assist-rows.ck: the answers of
# each stage, and for a variant the bytes a failed curl left, a reply that is not UTF-8, or a note that ends the first 1,024
# bytes. It answers the receipt's length on a line, the receipt and the trace.
.PHONY: ground-assist-receipt
ground-assist-receipt: ck
	@set -eu; $(SAID) umask 077; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
	  printf %s "$$ASSIST_TARGET" >"$$work/target"; cat >"$$work/utterance"; printf %s "$${ASSIST_GROUND_RESPONSE:-default}" >"$$work/variant"; \
	  ./ck text ground/assist-receipt.ck 3<"$$work/variant" 5<"$$work/target" <"$$work/utterance" >"$$work/answer" \
	    || { sed 's/^fault //' "$$work/answer" | ./ck text lens/show-canonical.ck lens/all.ck >&2; echo >&2; exit 1; }; \
	  $(ASSIST_KEEP)

# The receipts of the route's own words: a plant is the receipt edited by a row (ground/assist-rows.ck, written by one Form
# process, ground/assist-plants.ck), and the facts of the receipts of the failures and the boundary are rows too, asked by
# ground/assist-holds.ck.
define verify_assist_receipt
@$(MEANING_WORK); export ASSIST_TARGET=fr; \
  printf %s 'She declined.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=turn MEANING_LANGUAGE=en >"$$work/u"; \
  run() { $(MAKE) --no-print-directory -s "$$1" ASSIST_RECEIPT="$$work/$$2" ASSIST_TRACE="$$work/trace" <"$$work/u"; }; \
  run ground-assist-receipt proof >"$$work/trace"; run translate-assist-verify proof; \
  printf %s 'Elle a refusé.' >"$$work/correct"; run translate-assist-replay proof >"$$work/out"; cmp "$$work/correct" "$$work/out"; \
  mkdir "$$work/plants"; printf %s "$$work" >"$$work/folder"; made=$$(./ck text ground/assist-plants.ck 3<"$$work/folder"); case "$$made" in "written: "*) :;; *) echo "translation assist: $$made" >&2; exit 1;; esac; \
  if run translate-assist-replay plants/runtime-newline >"$$work/refusal" 2>"$$work/error"; then exit 1; fi; test ! -s "$$work/refusal"; \
  if run translate-assist-verify plants/last-reply-space >"$$work/refusal" 2>&1; then echo 'Changed review bytes verified against the earlier trace.' >&2; exit 1; fi; \
  if run translate-assist-replay plants/substituted-request >"$$work/refusal" 2>&1; then echo 'Replay accepted a substituted capture request.' >&2; exit 1; fi; \
  printf %s 'Elle a accepté.' >"$$work/direct"; run translate-assist-replay plants/incomplete >"$$work/out"; cmp "$$work/direct" "$$work/out"; \
  run translate-assist-replay plants/failed-transport >"$$work/out"; cmp "$$work/direct" "$$work/out"; \
  for response in transport malformed; do \
    $(MAKE) --no-print-directory -s ground-assist-receipt ASSIST_GROUND_RESPONSE="$$response" ASSIST_RECEIPT="$$work/$$response" <"$$work/u" >"$$work/trace"; \
    run translate-assist-verify "$$response"; run translate-assist-replay "$$response" >"$$work/out"; cmp "$$work/direct" "$$work/out"; done; \
  for width in 4093 4094 4095 4096; do \
    test "$$(printf '%*s🌱' "$$width" '' | ./ck text translation/check-text.ck)" = valid; \
    test "$$(printf '%*s\360\237\214' "$$width" '' | ./ck text translation/check-text.ck)" = invalid; done; \
  $(MAKE) --no-print-directory -s ground-assist-receipt ASSIST_GROUND_RESPONSE=boundary ASSIST_RECEIPT="$$work/boundary" <"$$work/u" >"$$work/trace"; \
  held=$$(./ck text ground/assist-holds.ck 3<"$$work/folder"); case "$$held" in "held: "*) :;; *) echo "translation assist: $$held" >&2; exit 1;; esac; \
  run translate-assist-verify boundary; run translate-assist-replay boundary >"$$work/out"; cmp "$$work/correct" "$$work/out"; \
  echo 'translation: grounded revision selected, incomplete review and failed repair kept the original, altered evidence refused'
endef

# Exercise the live route with deterministic provider exchanges, then replay
# through the same public verifier. The ground source used here is "She declined."
# A policy ground/route-receipt.ck writes (translation/route.ck with the provider of ground/route-sample.ck) is written
# by one Form process; another policy runs the shell writer below. The reference of policies 2 to 7 is the receipts the shell wrote
# before its path was deleted, kept in ground/route-receipts.ck, each event once by its content id, and printed again by
# ground/route-reference.ck: they are changed only by a reviewed change, never by a check. A receipt is kept with
# ground/route-keep.ck (name on fd 3, receipt on fd 4, the new file on its output); keeping a kept one changes nothing.
# Each fixture uses the command recipes directly. Its parent has already built ck.
# The comparisons already have private files for their inputs. Run the same
# recipes in a subshell per request so settings stay with that request.
ROUTE_CHECK = route_check
define ROUTE_FIXTURES
mkdir "$$work/route"; route_check() ( \
  operation=$$1; shift; work=$$work/route; \
  for setting do export "$$setting" || exit 1; done; \
  case "$$operation" in \
    ground-route-receipt) $(ROUTE_SAMPLE);; \
    translate-route-replay|translate-route-verify) $(ROUTE_REPLAY);; \
    *) exit 2;; esac )
endef

define ROUTE_SAMPLE
printf %s "$${ROUTE_GROUND_VERSION:-3}" >"$$work/version" || exit 1; printf %s "$${ROUTE_GROUND:-}" >"$$work/fixture" || exit 1; printf %s "$${ASSIST_TARGET:-}" >"$$work/target" || exit 1; \
	  printf '%s %s %s' "$${ROUTE_READING:-ordinary}" "$${ROUTE_REPAIR_MODE:-whole}" "$${ROUTE_QUALIFIER_MODE:-conversation}" >"$$work/modes" || exit 1; : >"$$work/answer" || exit 1; \
	  if ./ck text ground/route-receipt.ck >"$$work/answer" 3<"$$work/version" 4<"$$work/fixture" 5<"$$work/target" 6<"$$work/modes" 7<"$${ROUTE_REVIEW_BANK:-/dev/null}"; then \
	    IFS=" " read -r size choice <"$$work/answer" || exit 1; IFS= read -r header <"$$work/answer" || exit 1; tail -c +$$(( $${#header} + 2 )) "$$work/answer" >"$$work/written" || exit 1; \
	    if test -n "$${ROUTE_RECEIPT:-}"; then stage=$$(mktemp "$$(dirname "$$ROUTE_RECEIPT")/.route.XXXXXXXX") || exit 1; head -c "$$size" "$$work/written" >"$$stage" || exit 1; $(ROUTE_KEEP); fi; \
	    tail -c +$$(( size + 1 )) "$$work/written" >"$$work/output" || exit 1; $(ROUTE_OUTPUT); exit 0; fi; \
	  said=; IFS= read -r said <"$$work/answer" || :; case "$$said" in "nothing "*) echo "The route takes no such request." >&2; exit 2;; *) sed 's/^fault //' "$$work/answer" | ./ck text lens/show-canonical.ck lens/all.ck >&2; echo >&2; exit 1;; esac
endef

.PHONY: ground-route-receipt
ground-route-receipt: ck
	@set -eu; $(SAID) umask 077; work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; cat >"$$work/utterance"; { $(ROUTE_SAMPLE); } <"$$work/utterance"

# Hold the language and the text of each reading to its side of the actual delivery.
define verify_scene_reading
@$(MEANING_WORK); $(ROUTE_FIXTURES); said() { grep -Fq "$$1" "$$work/error" || { printf "The route was to say \"%s\" on its errors; it said:\n" "$$1" >&2; cat "$$work/error" >&2; exit 1; }; }; export ASSIST_TARGET=fr; \
  printf 'She declined.' | $(MAKE) -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=scene MEANING_LANGUAGE=en >"$$work/u"; \
  mkdir "$$work/plants"; printf %s "$$work" >"$$work/folder"; printf scene-plants >"$$work/which"; made=$$(./ck text ground/receipt-plants.ck 3<"$$work/folder" 4<"$$work/which"); case "$$made" in "written: "*) :;; *) echo "translation scene: $$made" >&2; exit 1;; esac; \
  export ROUTE_GROUND_VERSION=9; \
  for fixture in clean scene-refer scene-carry scene-correct scene-student; do \
    case "$$fixture" in clean) kept=scene-clean;; *) kept=$$fixture;; esac; name=$${kept#scene-}; \
    export ROUTE_RECEIPT="$$work/$$name"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" ROUTE_READING=scene <"$$work/u" >"$$work/out" 2>"$$work/error"; then \
        test "$$fixture" != scene-carry; \
        case "$$fixture" in clean) printf 'Elle a refus\303\251.' >"$$work/wanted";; scene-student) printf 'Elle a refus\303\251. Oui.' >"$$work/wanted";; *) printf 'Elle a dit non.' >"$$work/wanted";; esac; cmp "$$work/wanted" "$$work/out"; \
      elif test "$$fixture" = scene-carry; then test ! -s "$$work/out"; said 'Translation unresolved'; \
      else cat "$$work/error"; exit 1; fi; done; \
    printf %s "$$kept" >"$$work/kept-name"; ./ck text ground/route-reference.ck 3<"$$work/kept-name" >"$$work/$$name.shell"; cmp "$$work/$$name.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$name.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/kept-name" 4<"$$work/$$name.shell" | cmp - ground/route-receipts.ck; done; \
  plant() { if ROUTE_RECEIPT="$$work/plant" $(ROUTE_CHECK) translate-route-replay <"$${3:-$$work/u}" >"$$work/out" 2>"$$work/error"; then echo "A planted route verified: $$1" >&2; exit 1; fi; test ! -s "$$work/out"; said "$$2"; }; \
  perl -pe 's/^  "reading": "scene",\n//' "$$work/clean" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/clean"; plant ordinary-reading 'route.refused "coverage-source"'; \
  perl -pe 's/(state[\\"]+:[\\"]+)cleared/$${1}persists/g' "$$work/student" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/student"; plant context-reply 'route.refused "final-revision"'; \
  perl -pe 's/"verdict": "persists"/"verdict": "cleared"/' "$$work/carry" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/carry"; plant carried-verdict 'route.refused "decision"'; \
  printf 'Mara has the key.\nI will ask her.' | $(MAKE) -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=links MEANING_LANGUAGE=en >"$$work/linked-source"; \
  for fixture in clean link-correct; do \
    case "$$fixture" in clean) kept=link-clean; utterance="$$work/u"; printf 'Elle a refus\303\251.' >"$$work/wanted";; *) kept=link-whole; utterance="$$work/linked-source"; printf 'Mara a re\303\247u la cl\303\251.\nJe vais demander \303\240 Mara.' >"$$work/wanted";; esac; \
    export ROUTE_RECEIPT="$$work/$$kept"; \
    for reader in ground-route-receipt translate-route-replay; do \
      $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" ROUTE_READING=linked <"$$utterance" >"$$work/out"; cmp "$$work/wanted" "$$work/out"; done; \
    printf %s "$$kept" >"$$work/kept-name"; ./ck text ground/route-reference.ck 3<"$$work/kept-name" >"$$work/$$kept.shell"; cmp "$$work/$$kept.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$kept.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/kept-name" 4<"$$work/$$kept.shell" | cmp - ground/route-receipts.ck; done; \
  perl -pe 's/(relationship[\\"]+:[\\"]+)distinct/$${1}shared/g' "$$work/link-whole" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-whole"; plant linked-reading 'route.refused "events"' "$$work/linked-source"; \
  perl -pe 's/"differs"/"agrees"/' "$$work/link-whole" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-whole"; plant linked-comparison 'route.refused "decision"' "$$work/linked-source"; \
  perl -pe 's/^  "reading": "linked",\n//' "$$work/link-whole" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/link-whole"; plant ordinary-linked 'route.refused "final-qualifiers-source"' "$$work/linked-source"; \
  for fixture in link-correct link-outside; do \
    case "$$fixture" in link-correct) kept=link-grounded;; *) kept=link-outside;; esac; \
    export ROUTE_RECEIPT="$$work/$$kept"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" ROUTE_GROUND_VERSION=9 ROUTE_READING=linked ROUTE_REPAIR_MODE=grounded <"$$work/linked-source" >"$$work/out" 2>"$$work/error"; then \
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
    test "$$(./ck text ground/route-verdict.ck 3<"$$work/$$item" 4<"$$work/verdict")" = same; \
  done; \
  export ROUTE_RECEIPT="$$work/correct"; \
  if $(MAKE) -s translate-route-verify ROUTE_RECEIPT="$$work/plants/bad-id" <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; test ! -s "$$work/out"; \
  for operation in translate-route-replay translate-route-verify; do \
    if $(MAKE) -s "$$operation" ROUTE_RECEIPT="$$work/plants/no-reading" <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; test ! -s "$$work/out"; done; \
  $(verify_json_codec)
endef

# A receipt the route has just written, read and printed in form: the pretty print gives the file back, and the compact print
# read and printed pretty gives it back again. The edge cases, the refusals and what jq printed of the vectors are
# ground/vectors.ck's, run in the full run.
define verify_json_codec
test "$$(./ck run ground/json-check.ck translation/json-start.ck)" = 'node (#16 #33 #33 (#16))' || exit 1; \
printf pretty >"$$work/json-mode"; ./ck text translation/json-codec.ck 3<"$$work/json-mode" <"$$work/correct" >"$$work/by-form"; cmp "$$work/correct" "$$work/by-form"; \
  printf compact >"$$work/json-mode"; ./ck text translation/json-codec.ck 3<"$$work/json-mode" <"$$work/correct" >"$$work/compact"; \
  printf pretty >"$$work/json-mode"; ./ck text translation/json-codec.ck 3<"$$work/json-mode" <"$$work/compact" >"$$work/by-form"; cmp "$$work/correct" "$$work/by-form"
endef

# The checks of a model's reply that the readings make before they take it (translation/route.ck: route.reference-plan,
# route.reference-reading, route.reference-extension, route.commitment-focus, route.commitment-reading, route.contrast-design,
# route.contrast-reading, route.candidate-language) held on a table of replies: well formed, a key missing, added or twice, a
# count or a turn out of range, an id out of order, a blank word, a value of another kind, a choice outside its enum, an
# affiliation out of its roster, a quotation that is not found once, content that is not one JSON value. The table and the answers
# of the reference are rows (ground/route-reply-cases.ck); the answers are what the shell's checks, written in jq, gave on those
# replies, kept when the shell was deleted and changed only by a reviewed change. ground/route-replies.ck answers each case with
# the value it takes or no and says the first that differs from the reference; a planted answer must be named. An exponent is
# the one reading translation/json.ck refuses where jq read (ground/vectors.ck holds that); those cases are kept as refused.
define verify_route_replies
@$(MEANING_WORK); \
  answer=$$(./ck text ground/route-replies.ck 3</dev/null); case "$$answer" in "held: "*) :;; *) echo "translation replies: $$answer" >&2; exit 1;; esac; \
  printf 3 >"$$work/planted"; test "$$(./ck text ground/route-replies.ck 3<"$$work/planted")" = 'differs at reply 3: the reference answered no, the readers answered {"anchors":["Ann","Bea"],"items":[]}'; \
  order=$$(./ck text ground/route-order.ck); case "$$order" in "held: "*) :;; *) echo "translation order: $$order" >&2; exit 1;; esac; \
  echo "translation replies: the checks of the references, the commitments and the contrasts $$answer; route.unique, which sorts a history of objections: $$order"
endef

# The student finishes its response before the client closes its request.
# OpenBSD nc needs -N to send EOF at that point on MSYS.
route_listener = nc $(if $(filter MSYS% CYGWIN% MINGW%,$(shell uname -s)),-N) -U -l
define verify_route_receipt
@$(MEANING_WORK); root=$$work; work=$$root/input; mkdir "$$work"; trap 'rm -rf "$$root"' EXIT; $(ROUTE_FIXTURES); said() { grep -Fq "$$1" "$$work/error" || { printf "The route was to say \"%s\" on its errors; it said:\n" "$$1" >&2; cat "$$work/error" >&2; exit 1; }; }; export ASSIST_TARGET=fr; \
  printf 'She declined.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=turn MEANING_LANGUAGE=en >"$$work/u"; \
  printf 'She declined. The box is green.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=turn MEANING_LANGUAGE=en >"$$work/two-claims"; \
  printf 'She declined.\nHere.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=two-turns MEANING_LANGUAGE=en >"$$work/pair"; \
  printf 'Mara has the key.\nI will tell her.\nHere.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=keyholder MEANING_LANGUAGE=en >"$$work/keyholder"; \
  mkdir "$$work/plants"; printf %s "$$work" >"$$work/folder"; printf plants >"$$work/which"; made=$$(./ck text ground/receipt-plants.ck 3<"$$work/folder" 4<"$$work/which"); case "$$made" in "written: "*) :;; *) echo "translation route: $$made" >&2; exit 1;; esac; \
  for bank in bank other-bank pair-bank context-bank linked-bank substituted-bank; do mv "$$work/plants/$$bank" "$$work/$$bank"; done; \
  printf holds >"$$work/list"; held=$$(./ck text ground/receipt-holds.ck 3<"$$work/list" 4</dev/null); case "$$held" in "held: "*) :;; *) echo "translation route: $$held" >&2; exit 1;; esac; \
  printf "Mina: She declined." | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=name MEANING_LANGUAGE=en >"$$work/named"; \
  for group in early review later; do cp -R "$$work" "$$root/$$group"; done; \
  work=$$root; ( work=$$work/early; \
  for state in clean name-change reason-conflict legacy legacy-extra repair-role wrong-repair asymmetric corrected-extraction two-findings illegal-state item-interrupted extra-interrupted separate-additions false-witness role-swap unresolved-you invented changed unknown ungrounded addition missing-facet unresolved-audit truncated; do \
    occurrence=u; if test "$$state" = name-change; then occurrence=named; fi; if test "$$state" = separate-additions; then occurrence=two-claims; fi; \
    export ROUTE_RECEIPT="$$work/$$state"; export ROUTE_GROUND_VERSION=3; fixture=$$state; case "$$state" in addition|corrected-extraction|role-swap|false-witness|unresolved-audit) ROUTE_GROUND_VERSION=5;; clean|name-change|reason-conflict) ROUTE_GROUND_VERSION=6;; repair-role|wrong-repair|asymmetric|separate-additions) ROUTE_GROUND_VERSION=4;; esac; case "$$state" in legacy) ROUTE_GROUND_VERSION=2; fixture=corrected-extraction;; legacy-extra) ROUTE_GROUND_VERSION=2; fixture=two-findings;; esac; $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND="$$fixture" <"$$work/$$occurrence" >"$$work/output"; \
    if test "$$ROUTE_GROUND_VERSION" -le 6; then printf %s "$$state" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$state.shell"; \
      cmp "$$work/$$state.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$state.shell" 4<"$$ROUTE_RECEIPT")" = same; fi; \
    $(ROUTE_CHECK) translate-route-replay <"$$work/$$occurrence" >"$$work/replayed"; cmp "$$work/replayed" "$$work/output"; \
    case "$$state" in clean|legacy|repair-role|corrected-extraction|two-findings) expected='Elle a refusé.';; *) expected='Elle a dit non.';; esac; \
    printf %s "$$expected" >"$$work/expected"; cmp "$$work/output" "$$work/expected"; \
  done; \
  for plant in 'two-findings illegal-state event 3 turn-item' 'wrong-repair repair-role event 5 repair' 'role-swap corrected-extraction event 4 role-draft' 'legacy-extra two-findings event 2 turn-draft' 'unresolved-you invented event 2 turn-draft' 'missing-facet ungrounded event 3 obligations' 'unknown ungrounded event 4 compare' 'changed unknown event 0 student' 'reason-conflict clean event 5 grounds'; do \
    set -- $$plant; reference=$$1; written=$$2; shift 2; test "$$(./ck text ground/route-same.ck 3<"$$work/$$reference.shell" 4<"$$work/$$written")" = "differs at $$*"; done; \
  cp -R "$$work" "$$root/live"; ( work=$$root/live; \
  live="$$work/l"; mkdir -p "$$live/answers"; printf %s "$$live" >"$$live/folder"; printf 3 >"$$live/version"; printf '%s\n900' "$$live/model.sock" >"$$live/model"; printf '%s\n180' "$$live/student.sock" >"$$live/student"; \
  printf %s "$$live/answers" >"$$live/answers-path"; printf 'ordinary whole conversation' >"$$live/modes"; printf fr >"$$live/target"; \
  ask_live() { ./ck text translation/route-live.ck 3<"$$live/version" 4<"$$live/model" 5<"$$live/target" 6<"$$live/modes" 7<"$$live/student" 8<"$$live/answers-path" 9<"$$live/digests" 10</dev/null <"$$work/u" >"$$live/answer"; \
    IFS=" " read -r size provider <"$$live/answer"; IFS= read -r header <"$$live/answer"; tail -c +$$(( $${#header} + 2 )) "$$live/answer" >"$$live/written"; head -c "$$size" "$$live/written" >"$$live/receipt"; tail -c +$$(( size + 1 )) "$$live/written"; }; \
  ./ck text ground/route-live-seed.ck 3<"$$work/two-findings" 4<"$$live/folder" >/dev/null; \
  (perl -e 'alarm 30; exec @ARGV' $(route_listener) "$$live/student.sock" <"$$live/student.http" >"$$live/posted" &); n=0; until test -S "$$live/student.sock"; do n=$$((n+1)); [ $$n -gt 200 ] && exit 1; sleep 0.05; done; \
  ask_live >"$$live/out"; cmp "$$live/receipt" "$$work/two-findings"; printf 'Elle a refusé.' | cmp - "$$live/out"; test ! -e "$$live/model.sock.used"; grep -q '^POST /v1/chat/completions HTTP/1.1' "$$live/posted"; \
  rm -f "$$live/answers"/* "$$live/student.sock"; ./ck text ground/route-live-seed.ck 3<"$$work/changed" 4<"$$live/folder" >/dev/null; ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; \
  grep -Fq '"reply": "{\"transport_exit\":7,\"partial_base64\":\"\"}\n"' "$$live/receipt"; grep -Fq '"reason": "incomplete-student"' "$$live/receipt"; \
  perl -MIO::Socket::UNIX -e 'alarm 20; my $$s = IO::Socket::UNIX->new(Type => SOCK_STREAM(), Local => $$ARGV[0], Listen => 1) or die; my $$c = $$s->accept; sleep 19' "$$live/hung.sock" & hung=$$!; \
  n=0; until test -S "$$live/hung.sock"; do n=$$((n+1)); [ $$n -gt 200 ] && exit 1; sleep 0.05; done; printf '%s\n1' "$$live/hung.sock" >"$$live/student"; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; grep -Fq '"reply": "{\"transport_exit\":28,\"partial_base64\":\"\"}\n"' "$$live/receipt"; kill $$hung; wait $$hung 2>/dev/null || :; \
  rm -f "$$live/answers"/* "$$live/student.sock"; printf 4 >"$$live/version"; printf '%s\n180' "$$live/student.sock" >"$$live/student"; ./ck text ground/route-live-seed.ck 3<"$$work/repair-role" 4<"$$live/folder" >/dev/null; \
  (perl -e 'alarm 30; exec @ARGV' $(route_listener) "$$live/student.sock" <"$$live/student.http" >"$$live/posted" &); n=0; until test -S "$$live/student.sock"; do n=$$((n+1)); [ $$n -gt 200 ] && exit 1; sleep 0.05; done; \
  ask_live >"$$live/out"; cmp "$$live/receipt" "$$work/repair-role"; printf 'Elle a refusé.' | cmp - "$$live/out"; \
  rm -f "$$live/answers"/* "$$live/student.sock"; printf 6 >"$$live/version"; ./ck text ground/route-live-seed.ck 3<"$$work/clean" 4<"$$live/folder" >/dev/null; \
  (perl -e 'alarm 30; exec @ARGV' $(route_listener) "$$live/student.sock" <"$$live/student.http" >"$$live/posted" &); n=0; until test -S "$$live/student.sock"; do n=$$((n+1)); [ $$n -gt 200 ] && exit 1; sleep 0.05; done; \
  ask_live >"$$live/out"; cmp "$$live/receipt" "$$work/clean"; printf 'Elle a refusé.' | cmp - "$$live/out"; \
  rm -f "$$live/answers"/* "$$live/student.sock"; printf 7 >"$$live/version"; printf '\n180' >"$$live/student"; printf final-correction >"$$live/name"; \
  ./ck text ground/route-reference.ck 3<"$$live/name" >"$$live/final-correction"; ./ck text ground/route-live-seed.ck 3<"$$live/final-correction" 4<"$$live/folder" >/dev/null; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; test "$$provider" = teacher; grep -Fq '"reason": "requested-teacher"' "$$live/receipt"; \
  ROUTE_RECEIPT="$$live/receipt" $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$live/replayed"; cmp "$$live/out" "$$live/replayed"; \
  printf 8 >"$$live/version"; printf final-correction-v8 >"$$live/name"; ./ck text ground/route-reference.ck 3<"$$live/name" >"$$live/final-correction-v8"; ./ck text ground/route-live-seed.ck 3<"$$live/final-correction-v8" 4<"$$live/folder" >/dev/null; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; test "$$provider" = teacher; grep -Fq '"review_witnesses": []' "$$live/receipt"; \
  ROUTE_RECEIPT="$$live/receipt" $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$live/replayed"; cmp "$$live/out" "$$live/replayed"; \
  printf 11 >"$$live/version"; printf ref-correction >"$$live/name"; ./ck text ground/route-reference.ck 3<"$$live/name" >"$$live/ref-correction"; ./ck text ground/route-live-seed.ck 3<"$$live/ref-correction" 4<"$$live/folder" >/dev/null; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; test "$$provider" = teacher; printf live-holds >"$$work/list"; answer=$$(./ck text ground/receipt-holds.ck 3<"$$work/list" 4<"$$live/receipt"); case "$$answer" in "held: "*) :;; *) echo "translation route: $$answer" >&2; exit 1;; esac; \
  ROUTE_RECEIPT="$$live/receipt" $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$live/replayed"; cmp "$$live/out" "$$live/replayed"; \
  printf 10 >"$$live/version"; printf commitment >"$$live/name"; ./ck text ground/route-reference.ck 3<"$$live/name" >"$$live/commitment"; ./ck text ground/route-live-seed.ck 3<"$$live/commitment" 4<"$$live/folder" >/dev/null; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; test "$$provider" = teacher; printf live-holds-10 >"$$work/list"; answer=$$(./ck text ground/receipt-holds.ck 3<"$$work/list" 4<"$$live/receipt"); case "$$answer" in "held: "*) :;; *) echo "translation route: $$answer" >&2; exit 1;; esac; \
  ROUTE_RECEIPT="$$live/receipt" $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$live/replayed"; cmp "$$live/out" "$$live/replayed"; \
  printf 12 >"$$live/version"; printf testimony-ref-correction >"$$live/name"; ./ck text ground/route-reference.ck 3<"$$live/name" >"$$live/testimony-ref-correction"; ./ck text ground/route-live-seed.ck 3<"$$live/testimony-ref-correction" 4<"$$live/folder" >/dev/null; \
  ask_live >"$$live/out"; printf 'Elle a dit non.' | cmp - "$$live/out"; test "$$provider" = teacher; printf live-holds-12 >"$$work/list"; answer=$$(./ck text ground/receipt-holds.ck 3<"$$work/list" 4<"$$live/receipt"); case "$$answer" in "held: "*) :;; *) echo "translation route: $$answer" >&2; exit 1;; esac; \
  ROUTE_RECEIPT="$$live/receipt" $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$live/replayed"; cmp "$$live/out" "$$live/replayed"; \
  sed 's/\[#2 536865206465636c696e65642e\]/[#2 5368650a8164]/' "$$work/u" >"$$work/unreadable"; ! cmp -s "$$work/u" "$$work/unreadable"; \
  if ROUTE_RECEIPT="$$work/unreadable.json" $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=two-findings <"$$work/unreadable" >"$$work/out" 2>"$$work/error"; then echo 'A passage that is not UTF-8 was routed.' >&2; exit 1; fi; \
  test ! -s "$$work/out"; test ! -e "$$work/unreadable.json"; said utf8; \
  cp "$$live/receipt" "$$work/kept"; if ROUTE_RECEIPT="$$live/receipt" $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=two-findings <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo 'A route wrote over a receipt.' >&2; exit 1; fi; \
  test ! -s "$$work/out"; cmp "$$work/kept" "$$live/receipt"; said 'never writes over a receipt'; \
  echo 'translation: the live route at policies 3, 4 and 6 wrote the ground receipts byte for byte from kept answers and a student on a unix socket, and at policies 7, 8, 10, 11 and 12 with no student it reviewed the fallback and its revision; with no student there, or one that never answered within its seconds, it recorded the transport failure as curl does; a passage that is not UTF-8 was refused'; \
  ) & live_worker=$$!; ( \
  export ROUTE_RECEIPT="$$work/plants/provider-student"; \
  if $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out" 2>&1; then echo 'A substituted route verified.' >&2; exit 1; fi; \
  for plant in tf-0 tf-1 tf-2 tf-3 tf-4 tf-5; do export ROUTE_RECEIPT="$$work/plants/$$plant"; \
    if $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out" 2>&1; then echo "A planted route verified: $$plant" >&2; exit 1; fi; done; \
  for plant in nc-0 nc-1; do export ROUTE_RECEIPT="$$work/plants/$$plant"; \
    if $(ROUTE_CHECK) translate-route-replay <"$$work/named" >"$$work/out" 2>&1; then echo "A planted route verified: $$plant" >&2; exit 1; fi; done; \
  sed 's/^  "version": 2,$$/  "version": 3,/' "$$work/legacy-extra" >"$$ROUTE_RECEIPT"; ! cmp -s "$$work/legacy-extra" "$$ROUTE_RECEIPT"; \
  if $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo 'A policy-2 receipt replayed as policy 3.' >&2; exit 1; fi; said 'route.refused "turn-draft"'; \
  sed 's/^  "version": 4,$$/  "version": 3,/' "$$work/repair-role" >"$$ROUTE_RECEIPT"; ! cmp -s "$$work/repair-role" "$$ROUTE_RECEIPT"; \
  if $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo 'A policy-4 receipt replayed as policy 3.' >&2; exit 1; fi; said 'route.refused "fallback"'; \
  sed 's/^  "version": 5,$$/  "version": 4,/' "$$work/corrected-extraction" >"$$ROUTE_RECEIPT"; ! cmp -s "$$work/corrected-extraction" "$$ROUTE_RECEIPT"; \
  if $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo 'A policy-5 receipt replayed as policy 4.' >&2; exit 1; fi; said 'route.refused "turn-item"'; \
  export ROUTE_RECEIPT="$$work/failure"; if $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=failed-fallback <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; test ! -e "$$ROUTE_RECEIPT"; said 'fallback did not return a complete translation'; \
  ) & refusals=$$!; failed=0; wait "$$live_worker" || failed=1; wait "$$refusals" || failed=1; test "$$failed" = 0; \
  ) & early=$$!; \
  ( work=$$work/review; \
  export ROUTE_GROUND_VERSION=7; printf 'Elle a dit non.' >"$$work/expected"; \
  for case in 'final-correction final-correction conversation' 'final-delivered changed conversation' 'final-incomplete failed-fallback conversation' 'same-revision same-revision conversation' \
    'qualifier-refused qualifier-refused conversation' 'final-correction-turn final-correction turn' 'qualifier-refused-turn qualifier-refused turn' 'qualifier-retry-turn qualifier-retry turn'; do \
    set -- $$case; printf %s "$$1" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$1.shell"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if ROUTE_RECEIPT="$$work/v7-$$1" $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$2" ROUTE_QUALIFIER_MODE="$$3" <"$$work/u" >"$$work/out" 2>"$$work/error"; then cmp "$$work/expected" "$$work/out"; \
      else test ! -s "$$work/out"; said 'Translation unresolved'; fi; cmp "$$work/$$1.shell" "$$work/v7-$$1"; done; \
    test "$$(./ck text ground/route-same.ck 3<"$$work/$$1.shell" 4<"$$work/v7-$$1")" = same; done; \
  ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/$$1.shell" | cmp - ground/route-receipts.ck; \
  for plant in 'same-revision final-correction event 6 final-revision' 'qualifier-refused-turn qualifier-retry-turn event 3 final-qualifier-location-source' 'final-correction final-correction-turn event 2 final-qualifiers-source'; do \
    set -- $$plant; reference=$$1; written=$$2; shift 2; test "$$(./ck text ground/route-same.ck 3<"$$work/$$reference.shell" 4<"$$work/v7-$$written")" = "differs at $$*"; done; \
  export ROUTE_RECEIPT="$$work/altered"; for plant in 's/"Elle a dit non.\\"/"Elle a dit oui.\\"/' 's/"qualifier_mode": "turn"/"qualifier_kind": "turn"/'; do \
    case "$$plant" in *qualifier*) source="$$work/v7-final-correction-turn";; *) source="$$work/v7-final-correction";; esac; sed "$$plant" "$$source" >"$$ROUTE_RECEIPT"; ! cmp -s "$$source" "$$ROUTE_RECEIPT"; \
    if $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out" 2>&1; then echo "A planted route verified: $$plant" >&2; exit 1; fi; done; \
  ROUTE_RECEIPT="$$work/v8-final-correction" $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=final-correction ROUTE_GROUND_VERSION=8 <"$$work/u" >"$$work/output"; cmp "$$work/output" "$$work/expected"; \
  printf final-correction-v8 >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/final-correction-v8.shell"; cmp "$$work/final-correction-v8.shell" "$$work/v8-final-correction"; test "$$(./ck text ground/route-same.ck 3<"$$work/final-correction-v8.shell" 4<"$$work/v8-final-correction")" = same; \
  ROUTE_RECEIPT="$$work/v8-final-correction" $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/replayed"; cmp "$$work/expected" "$$work/replayed"; \
  test "$$(./ck text ground/route-same.ck 3<"$$work/v7-final-correction" 4<"$$work/v8-final-correction")" = "differs at the receipt's fields"; \
  export ROUTE_GROUND_VERSION=8 ROUTE_RECEIPT="$$work/retained" ROUTE_REVIEW_BANK="$$work/bank"; \
  $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=final-correction <"$$work/u" >"$$work/output"; \
  cmp "$$work/output" "$$work/expected"; printf retained >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/retained.shell"; cmp "$$work/retained.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/retained.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  test "$$(./ck text ground/route-same.ck 3<"$$work/final-correction-v8.shell" 4<"$$ROUTE_RECEIPT")" = "differs at event 2 final-qualifiers-source"; \
  $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/replayed"; cmp "$$work/output" "$$work/replayed"; \
  if $(ROUTE_CHECK) translate-route-replay ROUTE_REVIEW_BANK="$$work/other-bank" <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; said 'outside the source or candidate'; \
  if $(ROUTE_CHECK) translate-route-replay ROUTE_RECEIPT="$$work/v7-final-correction" <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; said 'did not consult a review bank'; \
  export ROUTE_REVIEW_BANK="$$work/pair-bank" ROUTE_RECEIPT="$$work/carry"; \
  for operation in ground-route-receipt translate-route-replay; do \
    if $(ROUTE_CHECK) "$$operation" ROUTE_GROUND=bank-carry <"$$work/pair" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
    test ! -s "$$work/out"; said 'Translation unresolved'; done; \
  printf carry >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/carry.shell"; cmp "$$work/carry.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/carry.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  answer=$$(./ck text ground/route-complete.ck); case "$$answer" in "held: "*) :;; *) echo "translation route: $$answer" >&2; exit 1;; esac; \
  answer=$$(./ck text ground/route-frame.ck 3</dev/null); case "$$answer" in "held: "*) :;; *) echo "translation frames: $$answer" >&2; exit 1;; esac; \
  export ROUTE_REVIEW_BANK="$$work/context-bank"; printf 'Mara a la clé.\nJe vais lui parler.\nIci.' >"$$work/keyholder-expected"; \
  for fixture in bank-context bank-context-stale bank-context-open bank-context-thin bank-context-recurs bank-context-foreign-edit bank-context-line-edit; do \
    repair=whole; case "$$fixture" in bank-context-stale|bank-context-foreign-edit|bank-context-line-edit) repair=anchored;; esac; mode=conversation; if test "$$fixture" = bank-context; then mode=turn; fi; \
    export ROUTE_RECEIPT="$$work/$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      bank="$$work/context-bank"; if test "$$reader" = translate-route-replay; then bank=''; fi; \
      if $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" ROUTE_REPAIR_MODE="$$repair" ROUTE_QUALIFIER_MODE="$$mode" ROUTE_REVIEW_BANK="$$bank" <"$$work/keyholder" >"$$work/out" 2>"$$work/error"; then \
        case "$$fixture" in bank-context-open|bank-context-thin|bank-context-recurs|bank-context-foreign-edit|bank-context-line-edit) exit 1;; esac; cmp "$$work/keyholder-expected" "$$work/out"; \
      else case "$$fixture" in bank-context-open|bank-context-thin|bank-context-recurs|bank-context-foreign-edit|bank-context-line-edit) :;; *) exit 1;; esac; test ! -s "$$work/out"; said 'Translation unresolved'; fi; done; \
    printf %s "$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$fixture.shell"; cmp "$$work/$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; done; \
  if $(ROUTE_CHECK) translate-route-replay ROUTE_REVIEW_BANK="$$work/pair-bank" <"$$work/keyholder" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; if grep -Fq 'Translation unresolved' "$$work/error"; then echo 'A replay with a bank of another source was taken as unresolved: the bank must be refused.' >&2; exit 1; fi; \
  export ROUTE_RECEIPT="$$work/linked" ROUTE_REVIEW_BANK="$$work/linked-bank"; \
  $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=bank-context ROUTE_QUALIFIER_MODE=turn <"$$work/keyholder" >"$$work/output"; cmp "$$work/output" "$$work/keyholder-expected"; \
  printf linked >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/linked.shell"; cmp "$$work/linked.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/linked.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  $(ROUTE_CHECK) translate-route-replay ROUTE_REVIEW_BANK= <"$$work/keyholder" >"$$work/replayed"; cmp "$$work/output" "$$work/replayed"; \
  if $(ROUTE_CHECK) translate-route-replay ROUTE_REVIEW_BANK="$$work/substituted-bank" <"$$work/keyholder" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; said 'differs from its content address'; \
  plant() { if $(ROUTE_CHECK) translate-route-replay ROUTE_RECEIPT="$$1" ROUTE_REVIEW_BANK="$$2" <"$$work/keyholder" >"$$work/out" 2>"$$work/error"; then exit 1; fi; test ! -s "$$work/out"; said "$$3"; }; \
  plant "$$work/plants/bank-decision" '' 'decision'; \
  plant "$$work/plants/bank-text-context" '' 'final-revision'; \
  plant "$$work/plants/bank-context-reading" '' 'receipt'; \
  plant "$$work/plants/bank-version3" '' 'receipt'; \
  plant "$$work/bank-context" "$$work/plants/bank-turns-outside" 'outside the source or candidate'; \
  plant "$$work/bank-context" "$$work/plants/bank-edition3" 'receipt'; \
  plant "$$work/plants/linked-candidates" '' 'differs from its content address'; \
  plant "$$work/linked" "$$work/plants/longer-bank" 'incompatible turn layout'; \
  plant "$$work/plants/stale-wording-reply" '' 'final-text-context-review'; \
  plant "$$work/plants/stale-wording-request" '' 'final-wording-edits'; \
  plant "$$work/plants/stale-no-mode" '' 'final-revision'; \
  plant "$$work/plants/stale-edit-end" '' 'decision'; \
  $(ROUTE_CHECK) translate-route-replay ROUTE_RECEIPT="$$work/plants/bank-no-reading" ROUTE_REVIEW_BANK= <"$$work/keyholder" >"$$work/replayed"; cmp "$$work/keyholder-expected" "$$work/replayed"; : >"$$work/out"; \
  test ! -s "$$work/out"; unset ROUTE_REVIEW_BANK; export ROUTE_GROUND_VERSION=7; \
  export ROUTE_RECEIPT="$$work/same-revision"; \
  for operation in ground-route-receipt translate-route-replay; do \
    if $(ROUTE_CHECK) "$$operation" ROUTE_GROUND=same-revision <"$$work/u" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
    test ! -s "$$work/out"; said 'Translation unresolved'; done; \
  printf same-revision >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/same-revision.shell"; test "$$(./ck text ground/route-same.ck 3<"$$work/same-revision.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  ) & review=$$!; \
  ( work=$$work/later; \
  export ROUTE_GROUND_VERSION=9 ROUTE_RECEIPT="$$work/punctuation"; \
  $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=name-punctuation <"$$work/named" >"$$work/out"; \
  printf 'Mina: «Elle a dit non.»' >"$$work/expected"; cmp "$$work/out" "$$work/expected"; \
  $(ROUTE_CHECK) translate-route-replay <"$$work/named" >"$$work/replayed"; cmp "$$work/out" "$$work/replayed"; \
  printf name-punctuation >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/punctuation.shell"; cmp "$$work/punctuation.shell" "$$work/punctuation"; test "$$(./ck text ground/route-same.ck 3<"$$work/punctuation.shell" 4<"$$work/punctuation")" = same; \
  for plant in punct-v8 punct-names; do \
    if ROUTE_RECEIPT="$$work/plants/$$plant" $(ROUTE_CHECK) translate-route-replay <"$$work/named" >"$$work/out" 2>"$$work/error"; then echo "A planted route verified: $$plant" >&2; exit 1; fi; test ! -s "$$work/out"; said 'route.refused "decision"'; done; \
  printf 'O’Brien: She declined.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=name MEANING_LANGUAGE=en >"$$work/internal"; \
  export ROUTE_RECEIPT="$$work/internal-name"; \
  if $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=name-inside <"$$work/internal" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; \
  printf internal-name >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/internal-name.shell"; cmp "$$work/internal-name.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/internal-name.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  printf 'Invitez Anne-Marie.' | $(MAKE) --no-print-directory -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=compound MEANING_LANGUAGE=fr >"$$work/compound"; \
  export ASSIST_TARGET=en ROUTE_RECEIPT="$$work/split-compound"; \
  if $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=split-compound <"$$work/compound" >"$$work/out" 2>"$$work/error"; then exit 1; fi; \
  test ! -s "$$work/out"; \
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
  $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=force-change <"$$work/u" >"$$work/out"; \
  printf 'Elle a dit non.' >"$$work/expected"; cmp "$$work/expected" "$$work/out"; \
  $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; \
  printf commitment >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/commitment.shell"; cmp "$$work/commitment.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/commitment.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/commitment.shell" | cmp - ground/route-receipts.ck; \
  plant10() { if ROUTE_RECEIPT="$${3:-$$work/plants/$$1}" $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out" 2>"$$work/error"; then echo "A planted route verified: $$1" >&2; exit 1; fi; test ! -s "$$work/out"; said "$$2"; }; \
  plant10 version9 'route.refused "events"'; \
  plant10 source-force 'route.refused "final-force-source"'; \
  plant10 comparison 'route.refused "decision"'; \
  export ROUTE_RECEIPT="$$work/commitment-student"; \
  $(ROUTE_CHECK) ground-route-receipt ROUTE_GROUND=force-student <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; \
  $(ROUTE_CHECK) translate-route-replay <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; \
  printf commitment-student >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/commitment-student.shell"; cmp "$$work/commitment-student.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/commitment-student.shell" 4<"$$ROUTE_RECEIPT")" = same; \
  ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/commitment-student.shell" | cmp - ground/route-receipts.ck; \
  plant10 dropped-student 'route.refused "decision"'; \
  plant10 focus-request 'route.refused "student-focus"'; \
  for fixture in force-negation force-negation-drift force-open force-held; do \
    export ROUTE_RECEIPT="$$work/$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out" 2>"$$work/error"; then \
        case "$$fixture" in force-open|force-held) exit 1;; force-negation) printf 'Elle a dit non.' >"$$work/wanted";; *) printf 'Elle a répondu non.' >"$$work/wanted";; esac; cmp "$$work/wanted" "$$work/out"; \
      else case "$$fixture" in force-open|force-held) test ! -s "$$work/out" && said 'Translation unresolved:';; *) cat "$$work/error"; exit 1;; esac; fi; done; \
    printf %s "$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$fixture.shell"; cmp "$$work/$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/$$fixture.shell" | cmp - ground/route-receipts.ck; done; \
  plant10 negation-reply 'route.refused "events"'; \
  plant10 revision-record 'route.refused "decision"'; \
  printf 'She declined at the hotel on Friday.' | $(MAKE) -s meaning-utterance MEANING_OWNER=reader MEANING_OCCURRENCE=turn MEANING_LANGUAGE=en >"$$work/omission"; \
  for sample in focus-invalid omission referral faithful; do \
    export ROUTE_RECEIPT="$$work/protection-$$sample"; input=u; policy=13; fixture=clean; \
    case "$$sample" in focus-invalid) policy=10; fixture=focus-invalid;; referral) fixture=force-student;; omission) input=omission;; esac; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(ROUTE_CHECK) "$$reader" ROUTE_GROUND_VERSION="$$policy" ROUTE_GROUND="$$fixture" <"$$work/$$input" >"$$work/out" 2>"$$work/error"; then \
        case "$$sample" in faithful) printf "Elle a refusé." | cmp - "$$work/out";; referral) printf "Elle a dit non." | cmp - "$$work/out";; *) exit 1;; esac; \
      else test "$$sample" != faithful && test "$$sample" != referral && test ! -s "$$work/out" && said 'Translation unresolved:' || exit 1; fi; done; \
    case "$$sample" in \
      focus-invalid) test "$$(grep -c '"stage": "student-focus"' "$$ROUTE_RECEIPT")" = 1 && ! grep -q '"stage": "final-focus"' "$$ROUTE_RECEIPT" && grep -q '"status": "commitment-incomplete"' "$$ROUTE_RECEIPT" || exit 1;; \
      referral) grep -q '"student_protection":' "$$ROUTE_RECEIPT" && grep -q '"provider": "teacher"' "$$ROUTE_RECEIPT" || exit 1;; \
      omission) grep -q '"reason": "protected-contrast"' "$$ROUTE_RECEIPT" || exit 1;; esac; done; \
  export ROUTE_GROUND_VERSION=1; \
  for fixture in two-findings changed; do \
    export ROUTE_RECEIPT="$$work/policy1-$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out"; case "$$fixture" in two-findings) printf 'Elle a refus\303\251.' >"$$work/wanted";; *) printf 'Elle a dit non.' >"$$work/wanted";; esac; cmp "$$work/wanted" "$$work/out"; done; \
    printf %s "policy1-$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/policy1-$$fixture.shell"; cmp "$$work/policy1-$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/policy1-$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/policy1-$$fixture.shell" | cmp - ground/route-receipts.ck; done; \
  perl -pe 's/^  "version": 1,$$/  "version": 3,/' "$$work/policy1-two-findings" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/policy1-two-findings"; plant10 policy-3 'route.refused "turn-source"' "$$work/plant"; \
  perl -pe 's/(index\\+":4,\\+"state\\+":\\+")preserved/$${1}changed/' "$$work/policy1-two-findings" >"$$work/plant"; ! cmp -s "$$work/plant" "$$work/policy1-two-findings"; plant10 compare-reply 'route.refused "fallback"' "$$work/plant"; \
  export ROUTE_GROUND_VERSION=11; \
  for fixture in ref-correction ref-student; do \
    export ROUTE_RECEIPT="$$work/$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; done; \
    printf %s "$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$fixture.shell"; cmp "$$work/$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/$$fixture.shell" | cmp - ground/route-receipts.ck; done; \
  plant10 ref-version9 'route.refused "events"'; \
  plant10 ref-plan 'route.refused "final-references-source"'; \
  plant10 ref-reading-dropped 'route.refused "final-reference-reading-draft"'; \
  plant10 ref-reading-request 'route.refused "final-reference-reading-draft"'; \
  plant10 ref-plan-reply 'route.refused "final-reference-reading-source"'; \
  plant10 ref-anchor-reply 'route.refused "events"'; \
  plant10 ref-comparison 'route.refused "decision"'; \
  plant10 ref-revision-record 'route.refused "decision"'; \
  plant10 ref-dropped-student 'route.refused "decision"'; \
  export ROUTE_GROUND_VERSION=12; \
  for fixture in ref-correction ref-student; do \
    export ROUTE_RECEIPT="$$work/testimony-$$fixture"; \
    for reader in ground-route-receipt translate-route-replay; do \
      $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out"; cmp "$$work/expected" "$$work/out"; done; \
    printf %s "testimony-$$fixture" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/testimony-$$fixture.shell"; cmp "$$work/testimony-$$fixture.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/testimony-$$fixture.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/testimony-$$fixture.shell" | cmp - ground/route-receipts.ck; done; \
  for fixture in qualifier-retry qualifier-refused contrast-language contrast-refused contrast-position; do \
    kept=$$fixture; case "$$fixture" in qualifier-*) kept=testimony-$$fixture;; esac; export ROUTE_RECEIPT="$$work/$$kept"; \
    for reader in ground-route-receipt translate-route-replay; do \
      if $(ROUTE_CHECK) "$$reader" ROUTE_GROUND="$$fixture" <"$$work/u" >"$$work/out" 2>"$$work/error"; then \
        case "$$fixture" in qualifier-retry|contrast-language) cmp "$$work/expected" "$$work/out";; *) exit 1;; esac; \
      else case "$$fixture" in qualifier-refused|contrast-refused|contrast-position) test ! -s "$$work/out" && said 'Translation unresolved:';; *) cat "$$work/error"; exit 1;; esac; fi; done; \
    printf %s "$$kept" >"$$work/name"; ./ck text ground/route-reference.ck 3<"$$work/name" >"$$work/$$kept.shell"; cmp "$$work/$$kept.shell" "$$ROUTE_RECEIPT"; test "$$(./ck text ground/route-same.ck 3<"$$work/$$kept.shell" 4<"$$ROUTE_RECEIPT")" = same; \
    ./ck text ground/route-keep.ck 3<"$$work/name" 4<"$$work/$$kept.shell" | cmp - ground/route-receipts.ck; done; \
  plant10 contrast-version9 'route.refused "events"'; \
  plant10 contrast-design 'route.refused "final-contrast-design"'; \
  plant10 contrast-design-reply 'route.refused "final-contrast-source"'; \
  plant10 contrast-read-request 'route.refused "final-contrast-draft"'; \
  plant10 contrast-confirmation 'route.refused "final-confirm-contrast-source"'; \
  plant10 contrast-comparison 'route.refused "decision"'; \
  plant10 contrast-confirmation-record 'route.refused "decision"'; \
  plant10 contrast-revision-record 'route.refused "decision"'; \
  plant10 contrast-dropped-student 'route.refused "decision"'; \
  plant10 candidate-language 'route.refused "final-candidate-language"'; \
  plant10 qualifier-location 'route.refused "final-qualifier-location-source"'; \
  ) & later=$$!; \
  failed=0; for worker in "$$early" "$$review" "$$later"; do wait "$$worker" || failed=1; done; test "$$failed" = 0; \
  echo 'translation route: grounded student preserved, drift and incomplete evidence selected the teacher, failed fallback withheld delivery'
endef

# A relative pronoun and an explicit identity should yield the same event.
# The same words in a second turn are anchored independently.
define verify_turn_bindings
@$(MEANING_WORK); \
  $(call fixture_worker,$$work); canonical() { fixture_text=$$(cat) || return 1; word "$$fixture_text"; }; \
  printf project >"$$work/project"; printf compare >"$$work/compare"; \
  compile() { word "$$1" >"$$work/input"; \
    ./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/project" <"$$work/input"; }; \
  scope=$$(printf original| ./ck text translation/hex-digest-stdin.ck); frames='(list (turn.frame 1 2 "I passed it.") (turn.frame 2 1 "I passed it. Then she told him."))'; \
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
  partial() { ledger 1 2 2 1 "$$@" | canonical >"$$work/input"; \
    ./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/partial" <"$$work/input"; }; \
  partial 'she told him' 0 3 -2 >"$$work/before"; \
  preserves() { expected=$$1; shift; partial "$$@" >"$$work/after"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/preserves" <"$$work/before" 4<"$$work/after")" = "$$expected"; }; \
  preserves covered 'she told him' 0 3 2; preserves repair-conflict 'she told him' 0 1 2; \
  preserves repair-conflict 'I passed it.' 0 3 2; \
  printf name-coverage >"$$work/name-mode"; \
  name_book() { printf '(turn.ledger [bytes %s] (list (turn.frame 1 0 "%s")) (list))' "$$scope" "$$1" | canonical; }; \
  name_list() { printf '(list (turn.witness 1 "%s") (turn.witness 1 "%s"))' "$$1" "$$2" | canonical; }; \
  name_book 'Ann saw Ann.' >"$$work/repeated-name"; name_book 'Ann saw Lee.' >"$$work/two-names"; \
  name_list Ann Ann >"$$work/ann-twice"; name_list Ann Lee >"$$work/ann-lee"; name_list Lee Ann >"$$work/lee-ann"; \
  names() { test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/name-mode" <"$$work/$$1" 4<"$$work/$$2" 5<"$$work/$$3" 6<"$$work/$$4")" = "$$5"; }; \
  names repeated-name repeated-name ann-twice ann-twice covered; names two-names two-names ann-lee lee-ann covered; \
  names repeated-name two-names ann-twice ann-lee name-binding-differs; names repeated-name two-names ann-twice ann-twice name-evidence-open; \
  printf reference-comparison >"$$work/ref-mode"; \
  ref_book() { printf '(turn.ledger [bytes %s] (list (turn.frame 0 0 "%s")) (list %s %s))' "$$scope" "$$1" "$$2" "$$3" | canonical; }; \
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
  uttered() { printf '(turn.ledger [bytes %s] (list (turn.frame 1 2 "Is it required?") (turn.frame 2 1 "It is allowed.")) (list (turn.testimony %s %s "%s" "%s" %s)))' "$$1" "$$2" "$$3" "$$4" "$$5" "$$6" | canonical; }; \
  uttered "$$scope" 1 1 'required' 'Is it required?' turn.alternative-one >"$$work/ask-source"; \
  testimony() { expected=$$1; shift; uttered "$$@" >"$$work/ask-draft"; test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/testimony-mode" <"$$work/ask-source" 4<"$$work/ask-draft")" = "$$expected"; }; \
  testimony agrees "$$scope" 1 1 'required' 'required' turn.alternative-one; testimony differs "$$scope" 1 1 'required' 'Is it required?' turn.alternative-two; \
  testimony open "$$scope" 1 1 'Is it' 'required' turn.alternative-one; testimony open "$$scope" 1 1 'allowed' 'It is allowed.' turn.alternative-one; \
  testimony open "$$scope" 1 1 'Is it required?' 'required' turn.alternative-one; \
  testimony open "$$scope" 1 2 'required' 'required' turn.alternative-one; testimony open "$$scope" 1 1 'required' 'required' assist.open; \
  testimony open "$$scope" 2 1 'allowed' 'It is allowed.' turn.alternative-one; testimony turn-scope-differs 02 1 1 'required' 'required' turn.alternative-one; \
  printf 'retained 0\nkept 1 authority first candidate\nretained 0\nasked 2 2 action 3 actor' >"$$work/dissent-expected"; ./ck text ground/route-contrasts.ck >"$$work/dissent-answer"; cmp "$$work/dissent-expected" "$$work/dissent-answer"; \
  printf reread-event >"$$work/event-mode"; \
  variant() { ledger "$$@" | canonical; }; \
  variant 1 2 2 1 'she told him' 2 3 2 >"$$work/baseline"; \
  variant 2 2 2 1 'she told him' 2 3 2 >"$$work/disagrees"; \
  reread() { expected=$$1; book=$$2; other=$$3; event=$$4; who=$$5; listener=$$6; first_actor=$$7; next_actor=$$8; src_quote=$${9:-I passed it.}; dst_quote=$${10:-I passed it.}; \
    printf '(turn.ledger [bytes %s] (list) (list (turn.fact %s "%s" %s %s %s %s "assertion" %s) (turn.fact %s "%s" %s %s %s %s "assertion" %s)))' \
      "$$scope" "$$event" "$$src_quote" "$$who" "$$listener" "$$first_actor" "$$listener" "$$event" "$$event" "$$dst_quote" "$$who" "$$listener" "$$next_actor" "$$listener" "$$event" | canonical >"$$work/fresh"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/event-mode" <"$$work/$$book" 4<"$$work/$$other" 5<"$$work/fresh")" = "$$expected"; }; \
  reread source-reading baseline disagrees 1 1 2 1 1; reread draft-reading baseline disagrees 1 1 2 2 2; \
  reread drift baseline disagrees 1 1 2 1 2; reread uncertain baseline disagrees 1 1 2 3 3; \
  variant 1 2 2 1 'I passed it.' 2 3 2 >"$$work/collision"; \
  variant 1 2 1 1 'she told him' 2 3 2 >"$$work/other-turn"; \
  reread uncertain collision other-turn 2 2 1 2 2; \
  ledger 1 2 2 1 'it. Then she' 2 3 2 | sed 's/(turn.fact 2 "I passed it\."/(turn.fact 2 "I passed it. Then"/' | canonical >"$$work/crossing"; \
  reread uncertain crossing other-turn 2 2 1 2 2 'I passed it. Then' 'I passed it.'; \
  reread uncertain baseline other-turn 2 2 1 2 2 'I passed it. Then she told him.' 'I passed it.'; \
  printf event-resolution >"$$work/event-mode"; ledger -1 -2 -1 -2 'she told him' 2 -1 -2 | canonical >"$$work/original"; \
  printf '(list 3)' | canonical >"$$work/event-index"; \
  check_citation() { printf '(list (turn.review (turn.witness 2 "%s") (turn.witness 2 "%s") "source-reading"))' "$$1" "$$2" | canonical >"$$work/review"; \
    test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/event-mode" <"$$work/original" 4<"$$work/original" 5<"$$work/review" 6<"$$work/event-index")" = "$$3"; }; \
  check_citation 'she told him' 'Then she told him.' covered; \
  check_citation 'I passed it.' 'she told him' resolution-evidence-open; \
  check_citation 'she told him' 'I passed it.' resolution-evidence-open; \
  printf turn-coverage >"$$work/coverage"; \
  verdict() { printf '(turn.review (turn.witness %s "I passed it.") (turn.witness %s "I passed it.") "%s")' "$$1" "$$2" "$$3"; }; \
  coverage() { expected=$$1; shift; printf '(list %s)' "$$*" | canonical >"$$work/reviews"; \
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
  relation() { printf '(turn.ledger [bytes %s] (list (turn.frame 0 0 "Mara has it.") (turn.frame 0 0 "I asked her.")) (list (turn.review (turn.witness %s "%s") (turn.witness %s "%s") "%s")))' "$$scope" "$$1" "$$2" "$$3" "$$4" "$$5" | canonical; }; \
  relation 1 Mara 2 her shared >"$$work/links-a"; \
  link_check() { expected=$$1; shift; relation "$$@" >"$$work/links-b"; test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/link-mode" <"$$work/links-a" 4<"$$work/links-b")" = "$$expected"; }; \
  link_check agrees 1 Mara 2 her shared; link_check differs 1 Mara 2 her conflict; link_check differs 1 Mara 2 her distinct; \
  link_check open 1 Mara 2 her undetermined; link_check open 1 her 2 Mara shared; link_check open 2 her 1 Mara shared; \
  printf commitments >"$$work/commit-mode"; \
  commitment() { printf '(turn.ledger [bytes %s] %s (list (turn.fact %s "%s" 0 0 0 0 "%s" %s)))' "$$scope" "$$frames" "$$1" "$$2" "$$3" "$$4" | canonical; }; \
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
  ledger 1 2 2 1 'I passed it.' 2 3 2 | canonical >"$$work/duplicate-witness"; \
  test "$$(./ck text $(call CODEC,translation/turn-codec.ck) 3<"$$work/commit-mode" <"$$work/duplicate-witness" 4<"$$work/duplicate-witness")" = "$$(printf 'agrees\nopen\nopen')"; \
  scope=$$(printf unrelated| ./ck text translation/hex-digest-stdin.ck); verify turn-scope-differs 1 2 2 1 'she told him' 2 3 2; \
  echo 'translation: repeated wording was grounded in its own turn, swapped roles and ungrounded quotation contexts were referred'
endef
