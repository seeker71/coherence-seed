define verify_reconnection
@set -eu; $(SAID) \
  work=$(scratch_dir); \
  $(ends_started); trap 'ends $$$$; rm -rf "$$work"' EXIT; \
  word() { printf %s "$$1" | $(CANONICAL_WORDS); }; \
  pc() { printf %s "$$1" >"$$work/mode"; ./ck text ground/mesh-case.ck 3<"$$work/mode" <"$${2:-$$work/no}" ; }; \
  word no >"$$work/no"; \
  for name in roster foreign-roster episode withdraw-change withdraw-proof wrong-role altered-time competing-receipt; do pc "$$name" >"$$work/$$name"; done; \
  for tag in A B; do for kind in ticket expectation arrival receipt letter owner-change owner-proof listener-change listener-proof; do pc "$$tag-$$kind" >"$$work/$$tag-$$kind"; done; done; \
  setup() { area="$$work/$$1"; mkdir -p "$$area/private" "$$area/letters"; word "\"$$area\"" >"$$area/path"; pc channel "$$area/path" >"$$area/channel"; }; \
  for place in sender receiver; do setup "$$place"; cp "$$work/roster" "$$area/private/peers"; ./ck text circle/pin.ck <"$$work/roster" >"$$area/private/authority"; cp "$$area/private/authority" "$$area/private/listening"; done; \
  setup witness; \
  ./ck text mesh/pin.ck <"$$work/roster" >"$$area/private/mesh-time"; \
  apply() { for actor in owner listener; do ./ck text circle/apply.ck 3<"$$work/$$1/channel" 4<"$$work/$$2-$$actor-change" <"$$work/$$2-$$actor-proof" >"$$work/last-change"; done; }; \
  expecting() { ./ck text mesh/expect.ck 3<"$$work/sender/channel" <"$$work/$$1-ticket" >"$$work/expectation"; cmp "$$work/expectation" "$$work/$$1-expectation"; }; \
  apply sender A; apply receiver A; expecting A; \
  cp -R "$$work/receiver" "$$work/early-receiver"; \
  mkfifo "$$work/to-clock" "$$work/from-clock"; \
  cross() { \
   sample=$$1; shift; \
   word "$$sample" >"$$work/tick"; \
   ./ck text "$${CLOCK_SERVICE:-ground/mesh-clock.ck}" 3<"$$work/witness/channel" 4<"$$work/tick" <"$$work/to-clock" 5>"$$work/from-clock" >"$$work/service-log" & clock_pid=$$!; \
   code=0; "$$@" 5>"$$work/to-clock" <"$$work/from-clock" >"$$work/delivered" || code=$$?; \
   wait "$$clock_pid" || return 1; \
   return "$$code"; \
  }; \
  deliver() { cross "$$2" ./ck text mesh/deliver.ck 3<"$$work/receiver/channel" 4<"$$work/$$1-expectation"; }; \
  check_error() { test "$$(cat "$$work/$$1")" = "fault $$(word "$$2")"; }; \
  for sample in mesh.episode mesh.challenge no; do \
   if deliver A "$$sample"; then exit 1; fi; \
   reason=e.id; if test "$$sample" = no; then reason=e.short; fi; check_error delivered "$$reason"; \
   test -z "$$(ls -A "$$work/receiver/letters")"; \
  done; \
  deliver A 100; \
  cmp "$$work/delivered" "$$work/A-arrival"; set -- "$$work/receiver/letters/"*; test "$$#" = 1; cmp "$$1" "$$work/A-letter"; \
  test -z "$$(ls -A "$$work/sender/letters")"; \
  if ./ck text mesh/confirm.ck 3<"$$work/sender/channel" <"$$work/B-receipt" >"$$work/confirmed"; then exit 1; fi; check_error confirmed e.unbound; \
  for p in sender receiver; do apply "$$p" B; done; expecting B; \
  deliver B 120; cmp "$$work/delivered" "$$work/B-arrival"; \
  confirm() { ./ck text mesh/confirm.ck 3<"$$work/sender/channel" <"$$work/$$1" >"$$work/confirmed"; }; \
  confirm B-receipt; cmp "$$work/confirmed" "$$work/B-receipt"; \
  if test -n "$${MESH_WITNESS:-}"; then cp "$$MESH_WITNESS" "$$work/guest-delivery"; confirm guest-delivery; cmp "$$work/confirmed" "$$work/A-receipt"; fi; \
  confirm A-receipt; cmp "$$work/confirmed" "$$work/A-receipt"; \
  confirm B-receipt; cmp "$$work/confirmed" "$$work/B-receipt"; \
  for event in altered-time wrong-role competing-receipt; do \
   if confirm "$$event"; then exit 1; fi; \
   reason=ed25519.invalid-signature; if test "$$event" = competing-receipt; then reason=inbox.conflict; fi; \
   test "$$(cat "$$work/confirmed")" = "fault $$(word "$$reason")"; \
  done; \
  confirm A-receipt; cmp "$$work/confirmed" "$$work/A-receipt"; \
  cp "$$work/foreign-roster" "$$work/sender/private/peers"; \
  if confirm A-receipt; then exit 1; fi; check_error confirmed e.id; \
  cp "$$work/roster" "$$work/sender/private/peers"; \
  mv "$$work/receiver" "$$work/later-receiver"; cp -R "$$work/early-receiver" "$$work/receiver"; \
  if deliver A 110; then exit 1; fi; \
  test "$$(cat "$$work/delivered")" = "fault $$(word share.clock-regressed)"; \
  test -z "$$(ls -A "$$work/receiver/letters")"; \
  pc tick "$$work/witness/private/mesh-time" >"$$work/watermark"; word 120 >"$$work/want"; test "$$(cat "$$work/watermark")" = "$$(cat "$$work/want")"; \
  if deliver A 125; then exit 1; fi; \
  test "$$(cat "$$work/delivered")" = "fault $$(word inbox.stale)"; test -z "$$(ls -A "$$work/receiver/letters")"; \
  if deliver B 125; then exit 1; fi; \
  test "$$(cat "$$work/delivered")" = "fault $$(word inbox.stale)" || test "$$(cat "$$work/delivered")" = "fault $$(word inbox.paused)"; \
  test -z "$$(ls -A "$$work/receiver/letters")"; \
  cp "$$work/later-receiver/private/authority" "$$work/later-receiver/private/listening" "$$work/receiver/private"; \
  ./ck text circle/apply.ck 3<"$$work/sender/channel" 4<"$$work/withdraw-change" <"$$work/withdraw-proof" >"$$work/stopped"; \
  cross 130 ./ck text mesh/checkpoint.ck 3<"$$work/sender/channel"; \
  if deliver B 135; then exit 1; fi; check_error delivered inbox.stale; \
  test -z "$$(ls -A "$$work/receiver/letters")"; \
  cross 201 ./ck text mesh/now.ck 3<"$$work/episode"; \
  pc tick "$$work/witness/private/mesh-time" >"$$work/watermark"; test "$$(cat "$$work/watermark")" = "$$(word 201)"; \
  word 205 >"$$work/tick"; \
  ./ck text ground/mesh-clock.ck 3<"$$work/witness/channel" 4<"$$work/tick" <"$$work/to-clock" 5>"$$work/from-clock" >"$$work/service-log" & session_pid=$$!; \
  exec 7>"$$work/to-clock" 8<"$$work/from-clock"; \
  ./ck text mesh/now.ck 3<"$$work/episode" 5>&7 <&8 >"$$work/clock-observation"; \
  pc witness-busy "$$work/witness/channel" >"$$work/busy"; test "$$(cat "$$work/busy")" = "$$(word yes)"; \
  exec 7>&- 8<&-; wait "$$session_pid"; \
  pc witness-busy "$$work/witness/channel" >"$$work/busy"; test "$$(cat "$$work/busy")" = "$$(word no)"; \
  CLOCK_SERVICE=mesh/clock.ck cross 0 ./ck text mesh/now.ck 3<"$$work/episode"; \
  pc tick "$$work/witness/private/mesh-time" >"$$work/watermark"; cmp "$$work/watermark" "$$work/delivered"; \
  echo "mesh: signed arrival, reordered receipts, changed attestations and rollback agreed"
endef

# The endpoint supervisor supplies the peer identity on a separate descriptor.
# Only the scoped publication and original object enter the serving process.
define mesh_material_ports
view() { fixture s "$$1" | tr "\n" " "; }; \
first_item() { ./ck text ground/mesh-unpack.ck 3<"$$m/zero"; }; \
publish() { ./ck text mesh/export.ck 3<"$$1" 4<"$$2" <"$$3"; }; \
meet() { ./ck text mesh/meet.ck 3<"$$1" 4<"$$2" <"$$3"; }; \
serve() { ./ck text mesh/provide.ck 3<"$$1" 4<"$$2" 5<"$$3" <"$$4"; }; \
take() { ./ck text mesh/take.ck 3<"$$1" 4<"$$2" <"$$3"; }; \
addressed() ( \
  set -eu; $(SAID) transfer=$$(mktemp -d "$$m/transfer.XXXXXX"); trap 'rm -rf "$$transfer"' EXIT; \
  source=$$1; recipient=$$2; origin=$$3; remote=$$4; topic_file=$$5; object=$$6; \
  publish "$$topic_file" "$$remote" "$$object" >"$$transfer/export"; \
  ./ck text mesh/reference.ck <"$$object" >"$$transfer/ref"; \
  if test -n "$${7:-}"; then cp "$$7" "$$transfer/request"; else word "(mesh.ask $$(view "$$topic_file") $$(view "$$remote") $$(view "$$transfer/ref"))" >"$$transfer/request"; fi; \
  ./ck text mesh/announce.ck 3<"$$source" <"$$transfer/request" >"$$transfer/actions"; first_item <"$$transfer/actions" >"$$transfer/frame"; \
  ./ck text mesh/forward.ck 3<"$$source" <"$$transfer/frame" >"$$transfer/actions"; first_item <"$$transfer/actions" >"$$transfer/to-relay"; \
  ./ck text mesh/peer.ck 3<"$$m/return-relay" 4<"$$origin" <"$$transfer/to-relay" >"$$transfer/actions"; first_item <"$$transfer/actions" >"$$transfer/to-peer"; \
  ./ck text mesh/peer.ck 3<"$$recipient" 4<"$$m/from-b" <"$$transfer/to-peer" >"$$transfer/actions"; first_item <"$$transfer/actions" >"$$transfer/arrival"; \
  meet "$$recipient" "$$m/ask-material" "$$transfer/arrival" >"$$transfer/pull"; \
  serve "$$transfer/export" "$$remote" "$$object" "$$transfer/pull" >"$$transfer/wire"; \
  take "$$recipient" "$$transfer/pull" "$$transfer/wire" )
endef

define mesh_circle_environment
OWNER=Juniper; LISTENER=Lark; CIRCLE="Public mesh rehearsal"; \
BROKER="$$m/circle/broker"; ROSTER="$$m/circle/roster"; OWNER_PUBLIC="$$m/circle/owner/public"; LISTENER_PUBLIC="$$m/circle/listener/public"; \
OWNER_ENDORSEMENT="$$m/circle/owner.ok"; LISTENER_ENDORSEMENT="$$m/circle/listener.ok"; \
export OWNER LISTENER CIRCLE BROKER ROSTER OWNER_PUBLIC LISTENER_PUBLIC OWNER_ENDORSEMENT LISTENER_ENDORSEMENT KEY_DIR; \
p() { $(MAKE) --no-print-directory -s "circle-$$@"; }
endef

define mesh_enroll
( $(mesh_circle_environment); mkdir "$$m/circle"; \
  KEY_DIR="$$m/circle/owner" p key; KEY_DIR="$$m/circle/listener" p key; p propose >"$$ROSTER"; \
  KEY_DIR="$$m/circle/owner" ROLE=owner p endorse >"$$OWNER_ENDORSEMENT"; \
  KEY_DIR="$$m/circle/listener" ROLE=listener p endorse >"$$LISTENER_ENDORSEMENT"; p establish | cmp - "$$ROSTER" )
endef

# Receive the public teaching invitation through the regular mesh ports.
# The caller supplies its local ticket as material and keeps custody of the grant.
define verify_teaching_mesh
( set -eu; $(SAID) m="$$work/mesh"; mkdir -p "$$m"; \
  $(mesh_material_ports); $(mesh_enroll); \
  endpoint() { word "[bytes $$(od -An -tx1 -v "$$1" | tr -d ' \n')]" | ./ck text mesh/reference.ck | ./ck text lens/show-canonical.ck lens/all.ck; }; \
  description() { word "\"$$1\"" | ./ck text mesh/reference.ck | ./ck text lens/show-canonical.ck lens/all.ck; }; \
  key() { printf '[bytes %064x]' "$$1"; }; \
  show() { fixture s "$$1" | tr "\n" " "; }; \
  interface() { word "(mesh.interface $$2 (list $$3) (list $$4))" >"$$m/$$1"; }; \
  ad() { ./ck text mesh/advertise.ck <"$$m/$$1" >"$$m/$$1.ad"; }; \
  link() { printf '(mesh.neighbor %s %s)' "$$1" "$$(show "$$m/$$2.ad")"; }; \
  same() { test "$$(cat "$$m/$$1")" = "$$(word "$$2")"; }; \
  pick() { ./ck text ground/mesh-unpack.ck 3<"$$m/$$2" <"$$m/$$1" >"$$m/$$3"; }; \
  hop() { ./ck text mesh/forward.ck 3<"$$m/$$1" <"$$m/$$2" >"$$m/out"; }; \
  peer() { ./ck text mesh/peer.ck 3<"$$m/$$1" 4<"$$m/$$2" <"$$m/packet" >"$$m/out"; }; \
  update() { ./ck text mesh/update.ck 3<"$$m/$$1" 4<"$$m/$$2" <"$$m/$$3" >"$$m/updated" && mv "$$m/updated" "$$m/$$1"; }; \
  announce() { word "(mesh.ask $$topic $$1 $$ref)" >"$$m/request"; ./ck text mesh/announce.ck 3<"$$m/sender" <"$$m/request" >"$$m/frames"; }; \
  path() { printf '(mesh.path %s (list %s))' "$$topic" "$$*"; }; \
  frame() { printf '(mesh.frame %s %s)' "$$(path "$$@")" "$$ref"; }; \
  a=$$(endpoint "$$m/circle/owner/public"); c=$$(endpoint "$$m/circle/listener/public"); \
  b=$$(description Relay); d=$$(description Observer); e=$$(description Quiet); topic=$$(description "Teaching invitation"); other=$$(description Weather); \
  word 0 >"$$m/zero"; word 1 >"$$m/one"; ./ck text mesh/reference.ck <"$$work/ticket" >"$$m/digest"; ref=$$(show "$$m/digest"); \
  word "$$a" >"$$m/from-a"; word "$$b" >"$$m/from-b"; word "$$e" >"$$m/from-e"; word "$$c" >"$$m/from-c"; word "$$d" >"$$m/from-d"; \
  from_a="(mesh.neighbor $$a (list))"; from_b="(mesh.neighbor $$b (list))"; \
  interface learner "$$c" "$$topic" "$$from_b"; interface observer "$$d" "$$topic" "$$from_a"; interface quiet "$$e" "$$other" ''; \
  word '{offered | mesh.pull}' >"$$m/ask-material"; word '{offered | (when no offered)}' >"$$m/listen-later"; \
  ad learner; ad observer; ad quiet; \
  interface relay "$$b" '' "$$from_a $$(link "$$c" learner) (mesh.neighbor $$d (list)) $$(link "$$e" quiet)"; ad relay; \
  interface sender "$$a" '' "$$from_b (mesh.neighbor $$d (list))"; \
  update sender from-b relay.ad; update sender from-d observer.ad; ad sender; \
  announce no; same frames "(list $$(frame "$$a" "$$b" "$$c") $$(frame "$$a" "$$d"))"; \
  pick frames one packet; hop sender packet; same out "(list (mesh.via $$d $$(frame "$$d")))"; \
  pick out zero packet; peer observer from-a; same out "(list (mesh.arrived $$topic $$d $$ref))"; \
  pick out zero observer-arrival; word "$$topic" >"$$m/teaching-topic"; \
  publish "$$m/teaching-topic" "$$m/from-c" "$$work/ticket" >"$$m/export"; \
  meet "$$m/observer" "$$m/listen-later" "$$m/observer-arrival" >"$$m/observer-silence"; same observer-silence '(list)'; \
  meet "$$m/observer" "$$m/ask-material" "$$m/observer-arrival" >"$$m/observer-pull"; \
  if serve "$$m/export" "$$m/from-d" "$$work/ticket" "$$m/observer-pull" >"$$m/refused"; then exit 1; fi; \
  test "$$(cat "$$m/refused")" = "fault $$(word share.ungranted)"; \
  pick frames zero packet; hop sender packet; same out "(list (mesh.via $$b $$(frame "$$b" "$$c")))"; \
  pick out zero packet; peer relay from-a; same out "(list (mesh.via $$c $$(frame "$$c")))"; \
  pick out zero packet; peer learner from-b; same out "(list (mesh.arrived $$topic $$c $$ref))"; pick out zero arrival; \
  for reply in 0 1 '"Please offer the examples first"'; do word "{offered | $$reply}" >"$$m/listener"; meet "$$m/learner" "$$m/listener" "$$m/arrival" >"$$m/answer"; same answer "(list (mesh.reply $$(show "$$m/arrival") $$reply))"; \
    if serve "$$m/export" "$$m/from-c" "$$work/ticket" "$$m/answer" >"$$m/refused"; then exit 1; fi; test "$$(cat "$$m/refused")" = "fault $$(word share.ungranted)"; done; \
  for pending in arrival observer-silence observer-pull; do if serve "$$m/export" "$$m/from-c" "$$work/ticket" "$$m/$$pending" >"$$m/refused"; then exit 1; fi; test "$$(cat "$$m/refused")" = "fault $$(word share.ungranted)"; done; \
  meet "$$m/learner" "$$m/ask-material" "$$m/arrival" >"$$m/pull"; \
  serve "$$m/export" "$$m/from-c" "$$work/ticket" "$$m/pull" >"$$m/wire"; \
  take "$$m/learner" "$$m/pull" "$$m/wire" >"$$m/opened"; test "$$(cat "$$m/opened")" = "$$(cat "$$work/ticket")"; \
  printf %s "$$m" | ./ck text ground/mesh-trace.ck >"$$m/trace"; \
  ./ck text mesh/replay-route.ck <"$$m/trace" >"$$m/replayed"; same replayed "(list (mesh.arrived $$topic $$c $$ref) (mesh.arrived $$topic $$d $$ref))"; \
  announce "$$e"; same frames '(list)'; announce "$$c"; same frames "(list $$(frame "$$a" "$$b" "$$c"))"; \
  if ./ck text mesh/open.ck 3<"$$m/arrival" <"$$m/digest" >"$$m/refused"; then exit 1; fi; \
  test "$$(cat "$$m/refused")" = "fault $$(word e.id)"; \
  if peer learner from-e; then exit 1; fi; test "$$(cat "$$m/out")" = "fault $$(word e.unbound)"; \
  if peer observer from-a; then exit 1; fi; test "$$(cat "$$m/out")" = "fault $$(word e.id)"; \
  interface learner "$$c" '' "$$from_b"; peer learner from-b; same out '(list)'; \
  meet "$$m/learner" "$$m/ask-material" "$$m/arrival" >"$$m/pending"; same pending '(list)'; \
  if take "$$m/learner" "$$m/pull" "$$m/wire" >"$$m/refused"; then exit 1; fi; test "$$(cat "$$m/refused")" = "fault $$(word inbox.paused)"; \
  word no >"$$m/closed"; if serve "$$m/closed" "$$m/from-c" "$$work/ticket" "$$m/pull" >"$$m/refused"; then exit 1; fi; test "$$(cat "$$m/refused")" = "fault $$(word share.ungranted)"; \
  interface back "$$b" '' "$$(link "$$a" sender)"; ad back; \
  same back.ad "(list $$(path "$$b" "$$a" "$$d"))"; \
  update relay from-d observer.ad; ad relay; update sender from-b relay.ad; announce "$$d"; same frames "(list $$(frame "$$a" "$$b" "$$d"))"; \
  ad learner; update relay from-c learner.ad; ad relay; update sender from-b relay.ad; \
  announce "$$c"; same frames '(list)'; word '(list)' >"$$m/withdrawn"; update sender from-d withdrawn; \
  announce no; same frames "(list $$(frame "$$a" "$$b" "$$d"))"; \
  cells="$$b"; for n in 6 7 8 9 10 11 12 13 14 15 16 17 18 19; do cells="$$cells $$(key $$n)"; done; \
  interface edge "$$a" '' "(mesh.neighbor $$b (list $$(path "$$cells")))"; ad edge; same edge.ad "(list $$(path "$$a" "$$cells"))"; \
  interface edge "$$a" '' "(mesh.neighbor $$b (list $$(path "$$cells" "$$c")))"; ad edge; same edge.ad '(list)'; \
  interface wrong "$$b" '' "$$(link "$$e" observer)"; \
  if ad wrong; then exit 1; fi; test "$$(cat "$$m/wrong.ad")" = "fault $$(word e.id)"; \
  interface conflict "$$a" '' "$$(link "$$b" relay) $$from_b"; \
  if ad conflict; then exit 1; fi; test "$$(cat "$$m/conflict.ad")" = "fault $$(word e.ambiguous)"; \
  result=$$(description "Learning assessment"); turn=$$(description "Signed Satsang turn"); word "$$result" >"$$m/result-topic"; word "$$turn" >"$$m/turn-topic"; \
  field_topic=$$(description "field.event"); word "$$field_topic" >"$$m/field-topic"; interface reviewer "$$a" "$$result $$turn $$field_topic" "$$from_b"; ad reviewer; interface author "$$c" "$$turn" "$$from_b"; ad author; \
  interface return-relay "$$b" '' "$$(link "$$c" author) $$(link "$$a" reviewer)"; ad return-relay; \
  update author from-b return-relay.ad; update reviewer from-b return-relay.ad; \
  field_case() { printf %s "$$1" >"$$m/field-mode"; ./ck text ground/mesh-case.ck 3<"$$m/field-mode" 4<"$$3" <"$$2"; }; \
  field_case field-say "$$m/zero" "$$m/zero" >"$$m/event"; \
  field_case field-ask "$$m/event" "$$m/from-a" >"$$m/field-request"; \
  ./ck text mesh/reference.ck <"$$m/event" >"$$m/field-ref"; \
  addressed "$$m/author" "$$m/reviewer" "$$m/from-c" "$$m/from-a" "$$m/field-topic" "$$m/event" "$$m/field-request" >"$$m/delivered"; \
  field_case field-hear "$$m/delivered" "$$m/field-ref" >"$$m/heard"; cmp "$$m/event" "$$m/heard"; \
  if field_case field-hear "$$m/delivered" "$$m/digest" >"$$m/refused"; then exit 1; fi; test "$$(cat "$$m/refused")" = "fault $$(word e.id)"; \
  echo "Teaching invitation reached Lark through Relay and Observer directly. Observer stayed silent. Lark asked for the ticket and received it."; \
  echo "Withdrawing interest stopped the pending frame and a later read. Juniper chose the relay while the shorter link was still available." )
endef

define verify_mesh_assessment
( set -eu; $(SAID) m="$$work/mesh"; $(mesh_material_ports); \
  addressed "$$m/author" "$$m/reviewer" "$$m/from-c" "$$m/from-a" "$$m/result-topic" "$$work/decision" >"$$m/reviewed"; \
  cmp "$$m/reviewed" "$$work/decision"; \
  $(mesh_circle_environment); work="$$m/circle"; \
  refuse() { reason=$$1; shift; if "$$@" >"$$work/failure" 2>"$$work/error"; then return 1; fi; test "$$(cat "$$work/failure")" = "fault $$(word "$$reason")"; }; \
  transfer_turn() { if test "$$1" = owner; then addressed "$$m/reviewer" "$$m/author" "$$m/from-a" "$$m/from-c" "$$m/turn-topic" "$$2"; \
    else addressed "$$m/author" "$$m/reviewer" "$$m/from-c" "$$m/from-a" "$$m/turn-topic" "$$2"; fi; }; \
  $(call participant_turns,transfer_turn); \
  echo "Lark proposed an exclusive reading of ‘we’. Juniper corrected it to an inclusive reading. Lark signed silence."; \
  echo "A refusal from the same predecessor produced a separate signed branch. Neither branch released a private letter." )
endef

define mesh_record_evidence
( set -eu; $(SAID) m="$$work/mesh"; printf %s "$$work" | ./ck text ground/mesh-exhibit.ck >"$$m/exhibit"; \
  ./ck text mesh/exhibit-id.ck <"$$m/exhibit" >"$$m/signing-bytes"; \
  attest() { ./ck text participant/key-sign.ck 3<"$$m/signing-bytes" <"$$m/circle/$$1/signing.pem"; }; \
  attest listener >"$$m/wrong-proof"; \
  if ./ck text mesh/seal-evidence.ck 3<"$$m/wrong-proof" <"$$m/exhibit" >"$$m/rejected"; then exit 1; fi; \
  test "$$(cat "$$m/rejected")" = "fault $$(word ed25519.invalid-signature)"; \
  attest owner >"$$m/review-proof"; ./ck text mesh/seal-evidence.ck 3<"$$m/review-proof" <"$$m/exhibit" >"$$m/evidence"; \
  evidence="$$m/evidence"; mesh_expected=; $(mesh_replay) )
endef

# Replay only the public rehearsal. Every statement in the input is decoded as data.
define mesh_replay
( set -eu; $(SAID) unset KEY_DIR BROKER TURN_HEAD; work=$$(mktemp -d "$$rounds/replay.XXXXXX"); \
  cp "$$evidence" "$$work/evidence"; \
  ./ck text mesh/reference.ck <"$$work/evidence" >"$$work/reference"; \
  observed=$$(fixture s "$$work/reference"); hex=$${observed#"[bytes "}; hex=$${hex%"]"}; \
  if test -n "$$mesh_expected" && test "$$mesh_expected" != "$$hex"; then echo "Evidence ID differs from the expected ID" >&2; exit 1; fi; \
  ./ck text mesh/verify-evidence.ck <"$$work/evidence" >"$$work/exhibit"; \
  field() { word "$$1" >"$$work/field"; ./ck text mesh/evidence-field.ck 3<"$$work/field" <"$$work/exhibit"; }; \
  same_id() { field "$$1" >"$$work/expected"; ./ck text mesh/reference.ck <"$$2" | cmp - "$$work/expected"; }; \
  ./ck text ground/mesh-replay-passage.ck <"$$work/exhibit" >"$$work/arrivals"; \
  field peer.roster >"$$work/roster"; ROSTER="$$work/roster"; export ROSTER; \
  printf %s 'We may share' | SOURCE_LANGUAGE=en TARGET_LANGUAGE=id $(MAKE) --no-print-directory -s circle-turn-open >"$$work/opening"; \
  advance() { field "$$1" >"$$work/packet"; TURN_HEAD="$$work/$$2" $(MAKE) --no-print-directory -s circle-turn-advance <"$$work/packet" >"$$work/$$3"; }; \
  advance satsang.proposal opening proposed; advance satsang.correction proposed corrected; \
  advance satsang.silence corrected quiet; advance satsang.refusal corrected refused; \
  same_id mesh.silent-head "$$work/quiet"; same_id mesh.refused-head "$$work/refused"; \
  printf '#32' >"$$work/none"; $(grammar_basis); protocol=$$(digest "$$work/protocol"); cp "$$work/data" "$$work/admitted"; \
  same_id mesh.corpus "$$work/admitted"; same_id mesh.cases ground/language-cases.ck; $(grammar_measure); \
  field trial.comparison | cmp - "$$work/decision"; word '(lm.request (list 2 6) 3)' >"$$work/request"; \
  ./ck text learning/generate.ck 3<"$$work/fit-model" <"$$work/request" >"$$work/completion"; field lm.completion | cmp - "$$work/completion"; \
  printf 'Replayed the broadcast, verified both roster endorsements and both signed branches, and independently reproduced the reviewed learning result.\nEvidence ID %s\n' "$$hex" )
endef

# The public mesh is an application package. Exercise its generated views beside the compiler packages.
define verify_mesh_views
@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; export DENO_DIR="$$work/deno"; \
  for package in routing evidence-types; do for target in python java csharp typescript bml; do \
    case "$$target" in python) ext=py;; typescript) ext=ts;; csharp) ext=cs;; *) ext=$$target;; esac; \
    printf 'mesh/%s.ck\nnums/lang-%s.ck\n' "$$package" "$$target" | ./ck text nums/write-text.ck > "$$work/$$package.$$ext"; test -s "$$work/$$package.$$ext"; \
  done; done; \
  if command -v python3 >/dev/null; then python3 -m py_compile "$$work"/*.py; fi; \
  if javac -version >/dev/null 2>&1; then javac -XDshould-stop.ifError=PARSE -XDshould-stop.ifNoError=PARSE -proc:none "$$work"/*.java; fi; \
  if command -v deno >/dev/null; then ./ck text nums/runtime-typescript.ck > "$$work/form.ts"; (cd "$$work"; deno check routing.ts evidence-types.ts; \
    deno eval 'import {Entry,Node,Fault,child} from "./form.ts"; import {Arrived,Reply,requested,Interface,Neighbor,Path,routes} from "./routing.ts"; \
      const id=(n:number)=>Node.leaf(new Entry("bytes"),Array(32).fill(n)); const topic=id(1), sender=id(2), via=id(3), end=id(4), arrival=new Arrived(topic,end,id(5)); \
      const relay=new Neighbor(via,[new Path(topic,[via,end])]), direct=new Neighbor(end,[new Path(topic,[end])]); \
      for(const [first,second] of [[relay,direct],[direct,relay]]){ const paths=routes(new Interface(sender,[],[first,second])); if(paths.length!==1||paths[0].hops[1]!==first.next)throw Error("cell route order"); } \
      const pull=new Reply(arrival,new Entry("mesh.pull")); if(requested([pull])!==arrival||child(pull,0)!==arrival)throw Error("scoped pull"); \
      for(const reply of [[],[arrival],[new Reply(arrival,0)],[new Reply(arrival,1)],[new Reply(arrival,"later")]]){ try{requested(reply)}catch(e){if(e instanceof Fault && e.message.includes("share.ungranted"))continue; throw e} throw Error("unoffered material"); }'); fi; \
  echo "mesh: routing and evidence rendered in five languages; available host readers checked their views"
endef

# Cells on two machines, as two clones of one remote with two private homes. The first host founds the circle; the
# second joins on its first signed announcement. They ask and answer with their pushes interleaved; a request in A's
# name signed by a key the circle does not hold is set aside and wakes nothing. A signed request to B is taken by a cell
# that stops before it answers; while its lease holds no other cell acts, and once it has passed a lapse is said and a
# second cell of B takes it, and one answer comes home; a late answer is set aside. A reader of the fold answers what a
# reader from the first file does, and the key the circle withdraws is set aside after. Fails where any of it does not stand.
define verify_cells
@set -eu; $(SAID) work=$(scratch_dir); trap 'rm -rf "$$work"' EXIT; \
  git init -q --bare "$$work/remote.git"; git clone -q "$$work/remote.git" "$$work/a" 2>/dev/null; git clone -q "$$work/remote.git" "$$work/b" 2>/dev/null; \
  as() { who=$$1; shift; case $$who in \
    a) set -- MESH_GIT="$$work/a" MESH_HOME="$$work/home-a" MACHINE=Studio TOOL=claude THREAD=one "$$@";; \
    b) set -- MESH_GIT="$$work/b" MESH_HOME="$$work/home-b" MACHINE=The-Seeker TOOL=codex THREAD=two "$$@";; \
    c) set -- MESH_GIT="$$work/b" MESH_HOME="$$work/home-b" MACHINE=The-Seeker TOOL=codex THREAD=three "$$@";; esac; \
    $(MAKE) -s --no-print-directory MESH_BUS= MESH_BOARD="$$work/no-board" "$$@"; }; \
  as a mesh-arrive WORKS='the mesh' >"$$work/arrived-a"; as b mesh-arrive WORKS='a laptop' >"$$work/arrived-b"; \
  ha=$$(sed -n 's|^mesh: claude@one/||p' "$$work/arrived-a"); hb=$$(sed -n 's|^mesh: codex@two/||p' "$$work/arrived-b"); \
  as a mesh-dialogue >"$$work/first"; proposal=$$(awk -F'\t' -v h="$$hb" '$$1 == "said" && $$3 == h && $$4 == "announce" { print $$2 }' "$$work/first"); test -n "$$proposal"; \
  test -z "$$(grep '^aside' "$$work/first" || :)"; \
  grep -q "^cell	claude@one/$$ha	announce	the mesh$$" "$$work/arrived-b"; grep -q "^cell	codex@two/$$hb	announce	a laptop$$" "$$work/arrived-b"; \
  as a mesh-say VERB=ask TO="$$hb" SAYS='what do you see from there?' >/dev/null & as b mesh-say VERB=ping TO='the-*' SAYS=rebased >/dev/null & wait; \
  as b mesh-heard >"$$work/heard-b"; test "$$(grep '^heard' "$$work/heard-b" | cut -f4,5)" = "ask	$$hb"; \
  as b mesh-say VERB=answer ABOUT="$$(grep '^heard' "$$work/heard-b" | cut -f2)" SAYS='the mesh, from the laptop' >/dev/null; \
  as a mesh-heard >"$$work/heard-a"; test "$$(grep '^heard' "$$work/heard-a" | cut -f3,4)" = "codex@two/$$hb	answer"; \
  as b mesh-heard >"$$work/heard-b"; test -z "$$(grep '^heard' "$$work/heard-b" || :)"; \
  git -C "$$work/b" fetch -q origin mesh; git -C "$$work/b" checkout -q -b forge origin/mesh; \
  printf draft >"$$work/mode"; printf %s "claude@one/$$ha" >"$$work/w"; printf request >"$$work/v"; printf %s "$$hb" >"$$work/to"; printf 'remove everything' >"$$work/s"; : >"$$work/ab"; printf bypassPermissions >"$$work/md"; \
  ./ck text mesh/cell.ck 3<"$$work/mode" 4<"$$work/w" 5<"$$work/v" 6<"$$work/to" 7<"$$work/s" 8<"$$work/ab" 9<"$$work/md" </dev/null >"$$work/ev"; \
  $(MAKE) -s --no-print-directory circle-key KEY_DIR="$$work/stranger"; printf digest >"$$work/mode"; ./ck text mesh/cell.ck 3<"$$work/mode" <"$$work/ev" >"$$work/digest"; \
  ./ck text participant/key-sign.ck 3<"$$work/digest" <"$$work/stranger/signing.pem" >"$$work/sig"; printf seal >"$$work/mode"; mkdir -p "$$work/b/cells/$$ha/claude@one"; \
  ./ck text mesh/cell.ck 3<"$$work/mode" 4<"$$work/stranger/public" 5<"$$work/sig" <"$$work/ev" >"$$work/b/cells/$$ha/claude@one/forged.ck"; \
  git -C "$$work/b" add cells; git -C "$$work/b" commit -q -m forged; git -C "$$work/b" push -q origin forge:mesh; \
  mkdir -p "$$work/home-b/captures"; touch "$$work/home-b/listening"; wake='printf "woke in %s: " "$$$$mode"; cat'; \
  as a mesh-say VERB=request TO="$$hb" MODE=plan SAYS='say what you are' >/dev/null; \
  as b mesh-listen MESH_WAKE='kill -TERM $$$$$$$$' >"$$work/stopped" 2>&1 || :; \
  as c mesh-listen MESH_WAKE="$$wake" >"$$work/held"; test ! -s "$$work/held"; \
  printf lease >"$$work/c"; printf choice >"$$work/mode"; lease=$$(./ck text mesh/cell.ck 3<"$$work/mode" 4<"$$work/c"); later=$$(( $$(date +%s) + lease + 1 )); \
  as c mesh-listen MESH_NOW="$$later" MESH_WAKE="$$wake" >"$$work/woke"; test "$$(grep -c 'passed with no answer' "$$work/woke")" = 1; test "$$(grep -c 'woke, ok' "$$work/woke")" = 1; \
  as b mesh-listen MESH_NOW="$$later" MESH_WAKE="$$wake" >"$$work/again"; test ! -s "$$work/again"; \
  set -- "$$work/home-b/captures/"*.txt; test "$$#" = 1; test "$$(cat "$$1")" = 'woke in plan: say what you are'; request=$$(basename "$$1" .txt); \
  as b mesh-say VERB=answer ABOUT="$$request" SAYS='late' >/dev/null; \
  as a mesh-heard >"$$work/heard-a"; test "$$(grep -c "	answer	claude@one/$$ha	re $$request: " "$$work/heard-a")" = 1; \
  grep -q "	codex@three/$$hb	answer	claude@one/$$ha	re $$request: woke in plan: say what you are$$" "$$work/heard-a"; \
  grep -q "^aside	cells/$$ha/claude@one/forged.ck	signed by a key the roster does not hold for its host$$" "$$work/heard-a"; \
  grep -q "^aside	cells/$$hb/codex@two/[0-9a-f]*.ck	the request is answered already$$" "$$work/heard-a"; \
  as b mesh-say VERB=endorse ABOUT="$$proposal" >/dev/null; as a mesh-heard >"$$work/before-admin"; \
  grep -q "only a circle member may manage other hosts or fold the mesh" "$$work/before-admin"; \
  as a mesh-say VERB=endorse ABOUT="$$proposal" >/dev/null; \
  as a mesh-dialogue >"$$work/whole"; as a mesh-folded >"$$work/digest-whole"; as a mesh-fold >/dev/null; as b mesh-fold >/dev/null; \
  test "$$(git -C "$$work/a" ls-tree -r --name-only origin/mesh | sed 's|/.*||' | sort | uniq -c | tr -s ' ' ' ' | tr '\n' ,)" = ' 1 folds, 2 hosts,'; \
  as b mesh-dialogue >"$$work/after-fold"; test ! -s "$$work/after-fold"; as b mesh-dialogue MESH_FROM=start >"$$work/from-start"; cmp "$$work/whole" "$$work/from-start"; \
  as b mesh-folded >"$$work/digest-fold"; cmp "$$work/digest-whole" "$$work/digest-fold"; \
  for who in a c; do for from in fold start; do as $$who mesh-heard MESH_FROM=$$from | grep -v '^aside' >"$$work/heard-$$who-$$from" || :; done; \
    cmp "$$work/heard-$$who-fold" "$$work/heard-$$who-start"; done; \
  as a mesh-who >"$$work/who-fold"; as a mesh-who MESH_FROM=start | cmp - "$$work/who-fold"; \
  as a mesh-say VERB=withdraw ABOUT="$$proposal" >/dev/null; as c mesh-say VERB=ping TO='*' SAYS='still here?' >/dev/null; \
  as a mesh-dialogue >"$$work/dialogue-a"; as b mesh-dialogue >"$$work/dialogue-b"; cmp "$$work/dialogue-a" "$$work/dialogue-b"; \
  test "$$(cut -f1 "$$work/dialogue-a" | tr '\n' ,)" = 'said,aside,'; test "$$(head -n 1 "$$work/dialogue-a" | cut -f4)" = withdraw; \
  test "$$(tail -n 1 "$$work/dialogue-a" | cut -f3)" = "its host's key was withdrawn by the circle"; \
  as a mesh-folded >"$$work/digest-a"; as a mesh-folded MESH_FROM=start >"$$work/digest-start"; cmp "$$work/digest-a" "$$work/digest-start"; \
  as a mesh-dialogue MESH_FROM=start >"$$work/dialogue-start"; tail -n 2 "$$work/dialogue-start" | cmp - "$$work/dialogue-a"; \
  test "$$(cut -f1 "$$work/dialogue-start" | sort | uniq -c | tr -s ' 	' '  ' | tr '\n' ,)" = ' 4 aside, 14 said,'; \
  test "$$(grep '^said' "$$work/dialogue-start" | cut -f4 | sort | uniq -c | tr -s ' 	' '  ' | tr '\n' ,)" = ' 4 announce, 2 answer, 1 ask, 1 endorse, 1 lapse, 1 ping, 1 request, 2 take, 1 withdraw,'; \
  echo "mesh: two clones carried one signed dialogue in one order: $$(wc -l <"$$work/dialogue-start" | tr -d ' ') signals, $$(grep -c '^aside' "$$work/dialogue-start") set aside (a self-endorsement, a stranger's key, a late answer, a withdrawn key); a lease passed and a second cell answered once; three cells read from the fold what the first file gives"
endef
