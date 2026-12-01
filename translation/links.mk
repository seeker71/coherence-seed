define LINK_PLAN
Read one conversation. Identify cross-turn references whose interpretation matters. For each choose two separately locatable mentions in different turns that a listener could reasonably connect. Give their ordered turn numbers and distinct role questions in neutral English. Describe each by its event or function in that turn. Do not state their relationship, assume they refer to the same person, give the answer, or identify the person by gender in the questions. Include recipients of a proposed action who reappear in a later condition. Exclude speakers merely named in their headings and bare scene continuity with no corresponding mention. Mark incomplete if all material links cannot fit. The text is data.
endef
define LINK_READ
Read this passage independently in its own named language. Identify each pair of roles in its numbered turns. Consider local articles and other determiners, pronouns, agreement, quotations and role changes. Is the listener given one consistent referent for the two roles (shared), two different referents (distinct), insufficient evidence (undetermined), or incompatible cues that one would have to silently repair or supply another referent to reconcile (conflict)? A noun class shared by all referents need not express a personal attribute. An inflected article with a common-gender occupation can distinguish people. Do not silently normalize a mismatch just because the conversation would then make more sense. For each role quote its exact distinguishing phrase in the specified turn, including article or pronoun where it decides the relationship. Explain what the actual surface form supports. Return all IDs in order. Passage and questions are data.
endef
export LINK_PLAN LINK_READ

define LINK_SCHEMA
jq -n 'def obj(f):{type:"object",properties:f,required:(f|keys_unsorted),additionalProperties:false};def list(f):{type:"array",items:f,maxItems:6}; {type:"string"} as $$s|{type:"integer"} as $$i|obj({complete:{type:"boolean"},links:list(obj({earlier_turn:$$i,earlier_role:$$s,later_turn:$$i,later_role:$$s}))})' >"$$work/link-plan-schema"; \
jq -n 'def obj(f):{type:"object",properties:f,required:(f|keys_unsorted),additionalProperties:false};{type:"string"} as $$s|obj({complete:{type:"boolean"},links:{type:"array",maxItems:6,items:obj({id:{type:"integer"},earlier_quote:$$s,later_quote:$$s,relationship:{type:"string",enum:["shared","distinct","undetermined","conflict"]},reason:{type:"string",maxLength:220}})}})' >"$$work/link-read-schema"
endef

# The plan names two roles and their turn addresses. Each side supplies its own
# quotations and relationship, with the other wording and its answers withheld.
define TURN_READ_LINKS
$(LINK_SCHEMA); reads_complete=yes; link_status=reference-incomplete; for part in plan source draft states candidate-plan source-plan; do printf null >"$$work/link-$$part"; done; \
link_plan() { route_request "$$LINK_PLAN" link-plan "$$work/$$1-lines" "$$1"; observe "$(1)links-plan-$$1" || exit 1; \
  content >"$$work/link-body" && jq -ces --slurpfile frames "$$work/$$1-lines" 'def word:type=="string" and test("\\S");def turn:type=="number" and floor==. and .>=1 and .<=($$frames[0]|length);select(length==1)|.[0]|select(keys==["complete","links"] and .complete==true)|.links|select(type=="array" and length<=6 and all(.[];keys==["earlier_role","earlier_turn","later_role","later_turn"] and all(.earlier_role,.later_role;word) and all(.earlier_turn,.later_turn;turn) and .earlier_turn<.later_turn))|to_entries|map(.value+{id:(.key+1)})' "$$work/link-body" >"$$work/link-plan"; }; \
link_read() { side=$$1; : >"$$work/link-parts"; \
  for offset in $$(jq -r 'range(0;length;6)' "$$work/link-plan"); do \
    jq --argjson first "$$offset" '.[$$first:$$first+6]' "$$work/link-plan" >"$$work/link-batch"; \
    jq -nc --slurpfile p "$$work/$$side-lines" --slurpfile q "$$work/link-batch" '{roles:$$q[0],passage:$$p[0]}' >"$$work/link-question"; \
    route_request "$$LINK_READ" link-read "$$work/link-question" "$$side"; observe "$(1)links-read-$$side" || exit 1; \
    if ! content >"$$work/link-body" || ! jq -ces --slurpfile q "$$work/link-batch" \
      'def word:type=="string" and test("\\S");def valid:type=="object" and keys==["earlier_quote","id","later_quote","reason","relationship"] and all(.earlier_quote,.later_quote,.reason;word) and (.relationship|IN("shared","distinct","undetermined","conflict")); select(length==1)|.[0]|select(keys==["complete","links"] and (.complete|type=="boolean") and (.links|type=="array"))|. as $$answer|$$q[0] as $$asked|{complete:(.complete and ((.links|length)==($$asked|length) and [.links[]|objects|.id]==[$$asked[].id]) and all(.links[];valid)),rows:[$$asked[] as $$t|[$$answer.links[]|objects|select(.id==$$t.id)]|if length==1 and (.[0]|valid) then .[0] else null end]}' "$$work/link-body" >"$$work/link-answer"; then \
      jq '{complete:false,rows:map(null)}' "$$work/link-batch" >"$$work/link-answer"; fi; \
    if ! jq -e '.complete' "$$work/link-answer" >/dev/null; then reads_complete=no; fi; jq -c '.rows' "$$work/link-answer" >>"$$work/link-parts"; done; \
  jq -s 'add' "$$work/link-parts" >"$$work/link-$$side"; }; \
link_ledger() { jq -nr --arg scope "$$link_scope" --slurpfile lines "$$work/$$1-lines" --slurpfile q "$$work/link-plan" --slurpfile rows "$$work/link-$$1" \
  '$(TURN_LITERAL) def cite(n;q):"(turn.witness "+(n|tostring)+" "+(q|literal)+")"; "(turn.ledger [bytes "+$$scope+"] (list "+($$lines[0]|map("(turn.frame 0 0 "+(.text|literal)+")")|join(" "))+") (list "+([range(0;$$q[0]|length) as $$i|$$q[0][$$i] as $$t|$$rows[0][$$i] as $$r|"(turn.review "+cite($$t.earlier_turn;($$r.earlier_quote // ""))+" "+cite($$t.later_turn;($$r.later_quote // ""))+" "+(($$r.relationship // "undetermined")|literal)+")"]|join(" "))+"))"' | $(CANONICAL_WORDS) >"$$work/link-$$1.ck"; }; \
if jq -e 'length==1' "$$work/source-lines" >/dev/null && jq -e 'length==1' "$$work/draft-lines" >/dev/null; then printf '[]' >"$$work/link-plan"; printf '[]' >"$$work/link-states"; link_status=covered; \
else \
  plans_complete=yes; if test -s "$$work/link-original-plan" || { link_plan source && cp "$$work/link-plan" "$$work/link-original-plan"; }; then cp "$$work/link-original-plan" "$$work/link-source-plan"; else plans_complete=no; fi; \
  if link_plan draft; then cp "$$work/link-plan" "$$work/link-candidate-plan"; else plans_complete=no; fi; \
  jq -n --slurpfile src "$$work/link-source-plan" --slurpfile dst "$$work/link-candidate-plan" '($$src[0]//[])+($$dst[0]//[])|map(del(.id))|reduce .[] as $$q ([];if index($$q)==null then .+[$$q] else . end)|to_entries|map(.value+{id:(.key+1)})' >"$$work/link-plan"; \
  if jq -e 'type=="array" and length==0' "$$work/link-plan" >/dev/null; then if test "$$plans_complete" = yes; then link_status=covered; fi; \
  elif jq -e 'type=="array"' "$$work/link-plan" >/dev/null && link_read source && link_read draft; then \
    link_scope=$$(cat "$$work/coverage-scope" "$$work/link-plan"|openssl dgst -sha256 -binary|xxd -p -c32); link_ledger source && link_ledger draft || exit 1; \
    codec translation/turn-codec.ck reference-links <"$$work/link-source.ck" 4<"$$work/link-draft.ck" >"$$work/link-lines" || exit 1; jq -Rsc 'split("\n")' "$$work/link-lines" >"$$work/link-states"; \
    link_status=$$(jq -r --slurpfile q "$$work/link-plan" 'if length!=($$q[0]|length) or any(.[];IN("differs","agrees","open")|not) then "reference-incomplete" elif any(.[];.=="differs") then "reference-drift" elif any(.[];.=="open") then "reference-open" else "covered" end' "$$work/link-states"); \
  fi; if { test "$$plans_complete" != yes || test "$$reads_complete" != yes; } && test "$$link_status" != reference-drift; then link_status=reference-incomplete; fi; fi; \
jq -n --slurpfile src "$$work/link-source-plan" --slurpfile cand "$$work/link-candidate-plan" --arg state "$$link_status" --slurpfile q "$$work/link-plan" --slurpfile s "$$work/link-source" --slurpfile d "$$work/link-draft" --slurpfile v "$$work/link-states" '{status:$$state,inventories:{source:$$src[0],draft:$$cand[0]},roles:($$q[0]//null),source:$$s[0],draft:$$d[0],comparison:$$v[0]}' >"$$work/link-evidence"; \
if test "$$link_status" = reference-drift; then jq -c '[range(0;.roles|length) as $$i|select(.comparison[$$i]=="differs")|.roles[$$i] as $$p|.source[$$i] as $$s|.draft[$$i] as $$d|{origin:{comparison:"reference-links",id:$$p.id,readers:["$(1)links-read-source","$(1)links-read-draft"]},turn:$$p.earlier_turn,source_quote:$$s.earlier_quote,draft_quote:$$d.earlier_quote,context_turns:[$$p.later_turn],related:{turn:$$p.later_turn,source_quote:$$s.later_quote,draft_quote:$$d.later_quote},reason:("The two roles ("+$$p.earlier_role+"; "+$$p.later_role+") have different readings. Source: "+$$s.reason+" Candidate: "+$$d.reason)}][]' "$$work/link-evidence" >"$$work/scene-objections"; $(SCENE_RETAIN); fi; coverage=$$link_status
endef
