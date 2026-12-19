# Local model translation with NUMS assistance

A direct translation is the first candidate. The model sees the complete original, including its line breaks, and a requested target language tag. Assistance starts after that draft exists. Both paths use the same request builder, GGUF, local runtime and decoding settings. A paired comparison uses the actual first response stored in the receipt, since a second invocation can differ.

## Translate and inspect

The live GGUF commands use Qwen 27B Q4_K_M by default. Install the checkpoint at `~/models/qwen38-27b/Qwen3.8-27B-Q4_K_M.gguf`, or set `MEANING_GGUF` to an installed checkpoint. The evaluated default file has SHA-256 `14dd37b54fb4ac3240dde91549a6ac20ed00cf2716d6c542553f40662ead55b3`. Live translation connects to the selected [local chat provider](resident-inference.md#using-an-existing-local-provider). Replay uses the recorded identity.

The local text boundary uses the NUMS `text` blueprint to validate UTF-8. In a live 27B review an apostrophe (U+2019) began at byte offset 1,023 of a 2,533-byte JSON response. The platform converter classified the valid response as malformed. Form accepts those exact bytes. A maintained provider fixture places the same scalar across that boundary and follows the resulting correction through receipt and replay. The validator checks 4 KiB windows with cuts at UTF-8 sequence boundaries. An invalid response byte remains in the receipt’s base64 evidence envelope. A failure to read or validate the input stops the run with a diagnostic of its own.


Give a passage or conversation turn an attributed occurrence and keep the files in a private directory. The local adapter accepts 1–4,096 UTF-8 bytes and caps translation drafts at 1,024 generated tokens. The student route allows up to 1,536 tokens for each structured review. The [document workflow](translation.md#translate-locally) handles longer inputs in sections.

```sh
export ASSIST_TARGET=fr
make -s meaning-utterance MEANING_LANGUAGE=en MEANING_OWNER=reader \
  MEANING_OCCURRENCE=turn-1 < passage.txt > original.nums
make -s translate-direct-local < original.nums > direct.txt

# Record the independent trace at generation time. Use a fresh receipt filename.
export ASSIST_RECEIPT="$PWD/exchanges.json"
make -s translate-assist-record-local < original.nums > trace.nums
make -s translate-assist-verify ASSIST_TRACE=trace.nums < original.nums
make -s translate-assist-replay < original.nums > translated.txt
./ck text lens/show-canonical.ck lens/all.ck < trace.nums
```

For wording immediately, `make -s translate-assist-local < original.nums` writes the selected draft to stdout. Set `ASSIST_RECEIPT` to a fresh path to keep its exchanges. Replay and verification work offline without the weights. `translate-assist-trace` reconstructs the NUMS trace from the exchanges. The receipt contains the original, drafts and model responses. Comparing against a separately retained generation-time trace detects changed evidence, including changes to a reply that leave the selected wording identical.

## Routing a student translation

The direct, assisted and reviewed translation commands use the 27B by default. For a reviewed delivery, run `make -s translate-route-local` with an attributed occurrence on stdin and `ASSIST_TARGET` set. With a local student server, the router first checks the 3B draft. A referral starts a fresh 27B translation of the original. The same final review applies to a teacher-first answer and a fallback.

Set `ROUTE_STUDENT_SOCKET` to the private socket of the selected local student peer.

Use the attributed `original.nums` from the example above. Give each new receipt its own private filename:

```sh
export ROUTE_STUDENT_SOCKET="$HOME/Library/Caches/coherence-seed/meaning/student.sock" ASSIST_TARGET=fr
export ROUTE_RECEIPT="$PWD/route.json"
make -s translate-route-local < original.nums > selected.txt
printf '%s' '["decision",{"array":[["provider"],["reason"],["output_sha256"]]}]' >path.json
./ck text translation/receipt-at.ck 3<path.json <"$ROUTE_RECEIPT"
make -s translate-route-replay < original.nums > replayed.txt
cmp selected.txt replayed.txt
```

### What a reviewed 27B delivery returns

Version seven compares the actual proposed wording with the original before releasing it. Each passage gets its own reading of qualifiers such as timing, quantity, conditions, who is involved and how certain the speaker is. A reading must cite a phrase unique within its numbered turn. The two directional comparisons receive both original passages and their respective readings. NUMS checks that each directional verdict is supported by turn-local citations. A further reading checks the reasoning behind agreement. The name comparison uses the frames of the particular candidate under review.

A grounded difference can trigger one complete revision. Both directional checks, their grounds and the name comparison run against the revised wording. A candidate with the same numbered turns as a previously referred draft or rejected attempt cannot clear its earlier referral. This includes a revision that adds only blank lines. A changed line is new evidence to assess and may still fail.

A successful command writes only the selected wording to stdout. For an unresolved delivery, generation and replay return a nonzero status, print a diagnostic to stderr and write zero translation bytes. The receipt has `.decision.provider == "none"`, a null output digest and an explanation for each attempted wording under `.decision.final.attempts`. Setting `ROUTE_RECEIPT` chooses its location. An unresolved live run without that setting reports the path of a private temporary receipt. An unsigned receipt can be checked against a digest retained separately.

For a program that needs to distinguish a verified hold from a failed replay, supply the same source, target, receipt and optional review bank to this command.

```sh
ASSIST_TARGET=fr ROUTE_RECEIPT="$PWD/delivery.json" make -s translate-route-verify < original.nums
```

After replay checks the events, consulted evidence and decision, the command emits one JSON object with the SHA-256 of the exact receipt bytes, the selected provider and the SHA-256 of the selected wording. A verified hold returns success with `provider` equal to `none` and `output_sha256` equal to `null`. A failed verification exits unsuccessfully with no result on stdout. The digest identifies the retained receipt. Replay establishes which decision its evidence reproduces. Establishing who produced that evidence requires a trusted record of origin. Semantic fidelity still needs an independent reading.

Version nine binds the model’s reported names back to their literal positions in each original turn. When a reader drops punctuation in surrounding text, the bridge uses the order of all remaining characters, including spaces and combining marks, to locate the reported name. It checks the exact original spelling and restores the original gaps. Punctuation between lexical characters stays significant. A split across a potential compound-name connector leaves the reading open. This lets a Spanish opening question mark remain in the delivered sentence while keeping Anne-Marie distinct from Anne and Marie.

Version 13 applies the version nine review and checks English–French and English–Indonesian turns in either
direction before delivery. The BMF cursor reads the words and numbers. The tables in
`translation/route-forms.ck` give corresponding phrases a common value. For French, the ordered
values include times, quantities, permission, kinship, commitment, negation and names
from speaker headings. The Indonesian terms focus on offers, including the difference
between an unspecified sample quantity and an explicit number or plural. A mismatch sends a student draft to the teacher. If a final
candidate still differs, the receipt records the turn and both sequences, and replay
withholds the wording. Older receipts retain their own policy.

This check can miss paraphrases outside the tables and withhold faithful reordering.
Other language pairs keep the ordinary review. `ground/route-contrasts.ck` compares
faithful and altered examples. The receipt check follows delivery and refusal through
replay.

Set `ROUTE_QUALIFIER_MODE=turn` on `translate-route-local` to extract qualifiers from one numbered turn at a time. A reference can stay open at this stage. The subsequent bilingual review receives all turns and their grounded observations. An observation must cite a unique phrase from the current turn. A reader that cites discontinuous or altered words gets one attempt to locate the same observation in the actual turn. Each turn must complete before its observations enter the ordinary meaning review. The default conversation reading remains available under `ROUTE_QUALIFIER_MODE=conversation`. Replay reconstructs the reading mode from the receipt.

### Reusing a local review on a later delivery

Set `ROUTE_REVIEW_BANK` to a local JSON file to apply recorded dissent under routing policy eight or later. A bank contains a numeric `version` and an array of `records`. All bank editions use these fields.

| Field | Meaning |
| --- | --- |
| `source`, `target`, `candidate_sha256` | The receipt’s attributed source occurrence ID, target language and SHA-256 of the exact candidate’s UTF-8 bytes |
| `turn`, `source_quote`, `draft_quote` | The one-based nonblank turn and one literal phrase unique in that turn on each side |
| `cell`, `reason` | The reviewer’s recorded identity and the specific change the two phrases support |

The caller chooses a trusted bank and its local custody. A cell label alone cannot authenticate its author. The lookup retrieves records for the actual source, language and candidate. NUMS checks both quotations against their own turn frames. A malformed matching citation stops the run before any wording is delivered. An observation can withhold a candidate or inform one correction. It cannot approve a translation or grant consent.

Once a reviewed candidate appears, its disputed turn remains contested if another provider repeats that turn word for word, even when a different part of the conversation changes. A corrected turn receives a fresh assessment. A changed edition, target or previously unseen candidate begins without an exact match. The bank is for known findings. An unobserved mistake can still escape the model.

Bank version two adds `context_turns` to each record. Supply the one-based turns on which the objection depends. The disputed turn is always included. An empty array limits the objection to that turn. On the first exact candidate match, NUMS grounds the original citations and the route captures the complete named turns. When all those turns recur unchanged, the objection carries forward. An edit elsewhere cannot clear it.

When the disputed words recur but a named turn changes, the 27B rereads that particular objection against the current source and candidate. Each requested turn needs a unique citation on both sides. To clear an objection the reader must cite the original focal phrases and both complete current turns at each changed dependency. When the source, earlier candidate and current candidate share the same speaker heading, a complete spoken line on either side can stand for that turn. The confirming reader still receives the full labeled turns. Receipts with `.context_reading` set to `shared-heading` record that rule. Earlier receipts replay their original whole-turn check. A second request tests that argument against the current texts with its proposed verdict hidden. Both readings must establish clearance. A continuing difference can prompt a correction. Its newly witnessed context joins the retained contexts, so an unrelated edit cannot reopen the same decision. An inconclusive reading withholds the candidate. A clearance returns the candidate to the ordinary meaning checks. The receipt records the actual readings under `.decision.final.attempts[].context_reviews` and the bank edition under `.review_bank_version`.

The receipt retains the matched rows under `.review_witnesses`. Other records stay outside model requests and receipts. Editions one and two replay from the retained rows. Supplying an independently held bank to replay also checks whether it supports the same observation. A party who controls both an unsigned receipt and its recorded rows can rewrite history. Keep the original digest or trusted bank separately when that distinction matters.

#### Checking the practical meaning of each turn

Set `ROUTE_READING=scene` on `translate-route-local` to try a separate reading of the circumstances each turn describes. The 27B remains the default translator. Each reader receives one passage and its own language tag. It records a contextual meaning with a quotation unique in the numbered turn. Both directions of the bilingual review receive those readings. The next reader checks each recorded claim against the opposite passage. NUMS requires every turn to have evidence, every observation to return in order, and each pair of quotations to resolve within its own turn. An incomplete reading can refer a student or withhold a final candidate. The ordinary mode remains available. Offline replay uses the mode recorded in the receipt.

The route retains individual grounded objections for the life of that delivery. When the disputed quotation recurs uniquely in its numbered turn, the reader revisits that particular objection. Clearance after a change in the focal turn requires quotations of the complete changed turn. Clearance needs a second reading with the proposed verdict hidden. When the revised turn replaces the disputed words, the selected mode reviews the new wording. The private receipt can contain both conversations and each intermediate interpretation.

A sibling exercised a reversal of refusal into agreement. A general explanation approving the two passages passed the earlier review. A separate judgment of the disputed action found the reversal. Missing observations, swapped identifiers and quotations belonging to another turn left the decision open. On an actual 3B candidate from the earlier venue study, the separated readers described different settings. The bilingual per-observation reviewer still approved the wording in both directions. Correctly located evidence makes this error inspectable. Its semantic interpretation remains fallible.

#### Following a person or object across turns

Use `ROUTE_READING=linked` to include a check of cross-turn references after the scene and ordinary meaning checks. The source and candidate each contribute pairs of role questions with an earlier and a later turn address. For example, one role might ask who receives an item, and the other whose arrival conditions that handoff. The route combines both inventories, coalesces exact duplicate questions and preserves their origins in the receipt. Each reader sees its own numbered passage, its language and the shared role questions. Those questions are generated text and can themselves suggest an interpretation.

```sh
ASSIST_TARGET=fr ROUTE_READING=linked ROUTE_RECEIPT="$PWD/delivery.json" \
  make -s translate-route-local < original.nums
ASSIST_TARGET=fr ROUTE_RECEIPT="$PWD/delivery.json" \
  make -s translate-route-replay < original.nums
```

For each pair the reader proposes two quotations and a relationship. NUMS checks the shared scope, the ordered addresses and the unique occurrence of each quotation inside its own turn. The two roles may identify one referent, two referents, conflicting cues, or an undetermined relationship. A difference between grounded determinate readings can refer the student or request a teacher revision. An undetermined reading, or conflict reported on both sides, stays open. A single turn has no cross-turn pairs. An empty completed inventory only establishes what the model proposed.

The receipt carries the inventories, the two readings and the native comparison under `.decision.student_links` or `.decision.final.attempts[].reference_links`. A later incomplete batch cannot erase an already grounded disagreement. Its objection retains both addressed turns. If the original disputed phrases recur, clearing it requires evidence for the second role too. A changed second turn requires its current wording and a separate confirmation. Role assignment and the interpretation of an exact quotation still depend on the readers.

On four development conversations, two cells independently graded three direct 27B drafts usable. In the fourth, the recipient named in one turn changed identity in a later turn. Ordinary and scene review both released that wording. With linked review, teacher-first and student-to-teacher delivery each identified the discrepancy and withheld the retry. Both receipts replayed with an explicit unresolved result. In a separate trial with the cells’ two findings attached, both entry points delivered the same correction and both cells graded it usable. The recipient example informed the linked reader’s design. Across the four development conversations, linked review withheld all sixteen deliveries covering teacher-first, student-first, an authored faithful translation and an authored altered translation for each conversation. This included three usable direct 27B drafts and all four faithful controls. The holds arose at different review stages. In one faithful draft the two readers reported conflicting references on both sides. The route kept that comparison open. The ordinary 27B route remains the default.

#### Following a review across separate deliveries

A version-three bank also contains a `candidates` object. Each key is the lowercase SHA-256 of an earlier reviewed translation’s exact UTF-8 bytes. Its value is that complete wording. The records have the fields of edition two, including `context_turns`. The caller selects the private bank through the existing `ROUTE_REVIEW_BANK` setting. The 27B remains the default provider.

For a version-two bank whose findings all refer to a single prior wording, this creates the linked bank from the retained bytes. Use the same private file that was reviewed, including its original line endings.

```sh
cat > link.json <<'EOF'
[{"op":"set","path":["version"],"to":3},
 {"op":"set","path":["candidates"],"to":{}},
 {"op":"put-keyed","path":["candidates"],"of":{"text-of-file":"earlier.txt"}}]
EOF
./ck text translation/receipt-edit.ck 3<link.json <reviewed.json > linked-bank.json
ASSIST_TARGET=fr ROUTE_REVIEW_BANK="$PWD/linked-bank.json" ROUTE_RECEIPT="$PWD/delivery.json" \
  make -s translate-route-local < original.nums
```

For the same source occurrence and target, the route verifies each eligible earlier wording against its address. The historical and current renditions must have the same number of nonblank turns as the source. Changing the arrangement or contents of their blank lines leaves the earlier objection outside the lookup. This preserves paragraph boundaries that can affect a reading. The NUMS reader checks whether the complete focal turn recurs at its original position. It then checks the entire prior turn sequence. If another turn changes, the local reviewer receives the focal turn, the declared dependencies and every changed turn as evidence to revisit. An earlier finding can persist, remain open or clear on the current reading. Clearance requires a second grounded reading before ordinary review resumes. Changed or relocated focal wording returns to ordinary review. A repeated short quotation on its own cannot transfer an objection.

Only consulted findings and their original translations travel in the private receipt under `.review_witnesses` and `.review_candidates`. Keeping the full original allows offline replay to verify its digest and the position of its excerpts. The contextual question sent to the model includes earlier text only for the requested turns. The current source and current candidate are supplied in full. Student-side contextual readings appear under `.decision.student_context_reviews`; final attempts retain their own readings. Supplying the independently held bank to replay also checks for missing or altered consulted evidence.

Two independent cells wrote four fresh conversations and graded 22 distinct source–wording pairs. They agreed on every grade. The authored material included two new renditions in which an earlier objection still held and two where a change of antecedent made the identical focal turn faithful. The linked review revisited all four. It sustained one of the two persistent objections and incorrectly cleared the other. The ordinary bilingual review caught that error and requested a usable revision. The linked reader cleared both resolved objections. A later review still withheld one of those faithful renditions.

| Fresh selections, four per row | Usable wording delivered | Material change delivered | Withheld |
| --- | ---: | ---: | ---: |
| New rendition with a recurring focal turn, exact-candidate or linked bank | 2 | 0 | 2 |
| Faithful authored control, either bank | 3 | 0 | 1 |
| Direct 27B, either bank | 3 | 0 | 1 |
| Original 3B with referral to the 27B, linked bank | 2 | 1 | 1 |

All four direct 27B drafts were graded usable. Of four original 3B drafts, three were materially changed. The student route referred two of those three and delivered usable 27B fallbacks. It accepted the third, which changed the venue. Both cells then supplied separate, turn-grounded findings on that student wording. With those findings available in the same local bank, a fresh run referred the unchanged student response to the 27B and delivered the independently graded usable teacher wording. This additional run tested a known error after review.

The native UTF-8 check recovered one faithful control in both bank editions. The same valid provider response had previously been recorded as malformed in those two runs. The old text boundary delivered two of the four faithful controls and withheld two. All 57 decisions can be replayed from the frozen local study, `translation-linked-reviews.zip`. C-38 remains open. On these sources no naturally generated 27B fallback had a material change, and the model cleared one valid contextual objection.

### Revising the words named in an objection

With `ROUTE_REPAIR_MODE=anchored`, policy 8 and later can ask the 27B for replacements in the focal turn and any context turns cited by a retained objection. Each proposal names a turn, an exact unique substring in that turn, and replacement text. The caller computes byte offsets against the complete candidate, including intervening blank lines and original line endings. It orders the edits and binds each to the same attributed utterance. Overlaps, ambiguous matches, edits outside the named turns, and attempts to insert or remove a line break leave the retry unresolved. An empty edit list preserves the prior wording and its objection.

NUMS validates the entire plan before rendering any bytes. The revision returns to the ordinary source, role and meaning checks. The raw provider response is kept in the receipt. The revision attempt records the original digest, the attributed utterance identity and the exact applied spans in `repair_edits`. Offline replay rebuilds the plan, including its offsets. The default repair still asks for a complete new wording. The anchored mode applies when a retained objection prompts a revision.

#### Editing the words that a local review disputed

With scene or linked reading, `ROUTE_REPAIR_MODE=grounded` lets a local finding propose an edit to a reviewed 27B fallback. The decision to revise still comes from NUMS. Each finding names its originating reader or link comparison. The scope binds the original utterance, target language and SHA-256 of the exact candidate. An unresolved reading can hold delivery. An edit based on a local finding requires a grounded difference in that same scope.

```sh
ASSIST_TARGET=fr ROUTE_READING=linked ROUTE_REPAIR_MODE=grounded \
  ROUTE_RECEIPT="$PWD/delivery.json" make -s translate-route-local < original.nums
```

Before an editor proposes a replacement, a separate local request reads the grounded findings and identifies the precise candidate expressions that carry the disputed meaning. Each witnessed endpoint is editable, contextual or open. A proposed expression must lie within the original witness and occur uniquely in its own numbered turn. The receipt preserves each locator response. Duplicate grants at one turn appear once in the editor’s input. The locator sees the earlier readings and can be influenced by their explanations. The editor sees the disputed words at the focal turn and, for a linked finding, the related turn. Each proposed replacement must lie entirely inside a unique cited span, unless a separately consulted external finding allows editing the whole turn. The existing NUMS edit operation applies the complete proposal to the addressed utterance. A missing anchor, an overlapping replacement or one edit outside the permitted scope leaves the complete proposal unapplied. The receipt distinguishes findings generated during the local review from records supplied by an independent cell.

After an edit the reviewer revisits the original objection, including when its old quotation has disappeared. To clear it, a reading and a separate confirmation must cite the complete current source and candidate at each endpoint. The full meaning and reference review then runs on the new wording. A grounded objection to an earlier candidate can still prompt a hold across revisions. Permission to edit that candidate’s bytes is tied to its exact edition. In a controlled case, narrowing a whole-sentence witness to its recipient phrase refused a concurrent color change and accepted the recipient correction. When the locator granted the entire original sentence and subsequent readers approved, both changes passed. The enforced boundary is the granted text. The choice of a semantically appropriate grant remains fallible.

A second control gave the editor a narrow grant for an unrelated phrase. Favorable later readings allowed that change too. An independent cell exercised 27 controlled dispositions and replayed them offline. On the earlier real recipient error, both entry points using grounded repair kept the original objection open. The locator treated the relevant words as context and granted no replacement. The controlled tests establish the byte boundary. The live trial produced no delivered correction.

#### Permission to operate and permission to attend

On a newly sealed conversation, the direct 27B wording narrowed a scheduling choice and widened permission to operate equipment. The source separately invited a guest to attend. With linked review, both the 27B-first route and the real 3B-to-27B fallback corrected the timing and released a revision that still widened permission to operate. Both independent cells graded that revision materially wrong before inspecting its route. Correctly repairing one part of an invitation left a different change of meaning undetected. The 27B remains the default and C-38 remains open.

Two independent cells each supplied three fresh conversations, then graded the anonymous wordings. Each cell could recognize its own sources. They agreed on the six direct drafts for each model. The 27B produced three usable and three material translations. The 3B produced one usable, four material and one unusable translation. All six conversations entered linked review. The 27B-first and 3B-first routes each delivered one usable wording and one material wording, and withheld four. Each withheld two usable direct 27B drafts. In a separate two-conversation transfer set, ordinary 27B delivery released both usable direct drafts. Linked review withheld both direct drafts and both independently authored faithful controls.

After locking their grades, the cells separately read the evidence that first challenged the three material 27B translations. Both credited one localization of an added communication channel: the uncertain readings identified the two relevant phrases, without explaining the difference. One finding correctly identified the narrowed scheduling choice and missed the widened permission. The third raised a concern about individual and group reference while overlooking the kinship change. These are three distinct first-attempt findings across six route entries.

A local diagnostic examined whether a sentence could invite exactly one person or two people together. Describing grammatical markers in isolation gave the expected audience number on two of five lines. A second probe asked the 27B to copy the line exactly whenever it fit the specified audience, and otherwise make the smallest grammatical change. All ten conditions matched on those five lines. A sibling then sealed six new lines in English, Spanish, German and French. With the same instructions and byte-equality rule, eight of twelve conditions matched. The model retained a Spanish dual address for a single listener. It also mishandled a German instruction to one person with two other people mentioned as recipients. An exact copy establishes what the model rendered. Establishing who the conversation allows to perform each action remains open.

### Preserving the scope of an offer across languages

The offered interface is the cell's boundary. Access is implicit in what the cell offers. The receiving cell acknowledges an offer through that interface, as described by axioms 4 and 5. The translation route checks who offers what to whom and under which conditions. It can compare wording that expresses an offer, including a gesture described in the source, a later change to the offer, and a question that leaves its scope unresolved. The cell's offered interface governs access throughout. [Boundary and offer axioms](../axioms/core-axioms.form)

#### Four fresh conversations about the scope of an offer

Two cells each sealed two synthetic conversations, then graded wordings independently without route labels. The cases separate withdrawal for one listener from permission for another, listening from keeping a copy, and attendance from operating equipment before a condition is met. Each cell could recognize the two sources it authored.

Both routes released all four initial 27B drafts without changing a byte. Both cells independently verified all four distinct delivered wordings as usable. They recorded minor wording issues in two conversations that preserved permission and its conditions. Eight delivery receipts reproduced the provider and the exact wording digest.

| Review policy | Usable releases | Holds | Recorded model calls |
| --- | ---: | ---: | ---: |
| Ordinary 27B-first | 4 | 0 | 32 |
| Policy 12 with scoped contrasts | 4 | 0 | 74 |

Policy 12 recorded 30 agreements on the proposed contrasts. These four drafts test whether added review would alter or withhold usable translations. They provide no fresh material error on which to measure repair. Ordinary 27B-first remains the default. C-38 stays open. This comparison used the shipped contrast policy. The private bundle `translation-permission-routing.zip` contains exact receipts, proof outputs and both ballots.

#### Fresh trials of implicitly offered access

Two independent cells each sealed a short conversation, a faithful translation and a translation that widened one use. One offer made a single item available to inspect. The other separated an item the visitor could view from a sample they could take home and left a separate request open. Both cells independently identified the two widened controls and accepted the two faithful wordings. Each cell knew the source it authored.

The default 27B delivered both original drafts. Both cells accepted the first. On the second, they agreed which kind of item could leave and that photography remained undecided. They differed on whether the English plural made a quantity commitment beyond the Indonesian wording. The route released the exact wording they graded.

The same ordinary route reviewed each authored widening as a supplied first fallback, with the live 27B performing review and revision. Both first wordings produced bilateral drift findings. Both revisions cleared delivery and removed the deliberately added uses in the judgment of both cells. The first revision was usable in both ballots. On the second, the cells again differed on quantity. Across the original drafts, faithful controls, altered controls and revised deliveries, the cells agreed on six of eight distinct wordings. All four delivery receipts reproduced the provider and exact wording digest. C-38 remains open for preserving what a source leaves underspecified. The `offer-scope-translation-study.zip` evidence bundle retains the sources, receipts, replay outputs and independent ballots.

### A request whose recipient depends on an earlier turn

Two independent cells graded both versions of a fresh three-turn keyholder conversation. The wrong translation changed who had the key. The final request stayed word for word the same, but would go to the wrong person. Both cells accepted the correction. With the student and corrected teacher texts supplied as controls, the local 27B performed the readings. The original bank withheld the wording. The contextual bank withheld the wording with conversation-wide qualifier extraction and delivered the faithful correction with turn-local extraction. The 27B cleared each cell’s original recipient objection after the keyholder changed. In the ordinary route a later qualifier reading still withheld the correction because its citation belonged to another turn. A separate sibling fixture kept a sustained objection when only an unrelated statement changed. A genuine excerpt consisting of shared words failed to establish a change of recipient.

Across four other fresh conversations, two independent cells graded eight authored controls and the new wordings delivered by the routes. Ordinary reviewed delivery across twelve selections yielded 10 usable, 0 materially changed, 2 withheld. Those selections included the direct 27B draft and two authored controls per conversation. For the four direct drafts alone, the ordinary reader yielded 3 usable, 0 materially changed, 1 withheld. Extracting qualifiers from each turn in isolation yielded 4 usable, 0 materially changed, 0 withheld. Across six selections including two earlier material errors, turn-local extraction yielded 5 usable, 1 materially changed, 0 withheld. The badge revision restored the speaker’s expectation and identified the pedestrian gate. The historical wording that made a single Friday sound recurring still passed. The bilingual reader retained both complete conversations.

A private prototype generated a second 27B rendition from the source alone and judged both candidates in both presentation orders. Across seventeen selections on the four fresh and three historical conversations, it produced 10 usable, 4 materially changed, 3 withheld. A reader that then examined each candidate and the arguments for it separately withheld all seventeen. An exact supporting phrase can be attached to the wrong conclusion, and a weak explanation can cause a faithful translation to be withheld. These experiments leave the ordinary 27B route in place. All 21 route decisions and 34 experimental selections reproduced offline. The private evidence bundle is `translation-context-review.zip`.

### Timing, linked usage evidence and local corrections

Two independent cells authored eight fresh conversations and agreed on the grades of sixteen blinded translations, one faithful and one altered per conversation. The local 27B read each pair of passages in three conditions. The caller supplied either no usage examples, the closest lexical example record per language, or those records and their declared neighbors within two links. The same NUMS path port reproduced the examples in all 51 model requests, including three readings of an earlier failure. Each review had to anchor its claims in the conversation and any cited examples in the supplied record.

| Usage examples | Faithful translations cleared (of 8) | Alterations identified (of 8) | Other fresh outcomes |
| --- | ---: | ---: | --- |
| None | 7 | 8 | One faithful wording flagged |
| Lexically selected roots | 7 | 7 | One faithful and one altered wording left open |
| Roots and linked examples | 8 | 6 | Two altered wordings left open after invalid example citations |

Every setting still accepted a recurring Friday for a single date. A separate diagnostic asked the model to express two interpretations in the target language. Even after grounding the alternatives in explicit time phrases, it supported only two of eight faithful wordings and opposed one of nine altered wordings, including the earlier case. It left the other fourteen open. A resulting proposal corrected the historical date in the judgment of both cells, but the ordinary delivery review withheld that proposal. Across seventeen proposals the NUMS edit port matched the byte reference in every case. Correct application of an edit establishes which wording changed. The cells still found six materially changed translations among the seventeen resulting texts.

Four fresh direct 27B translations passed ordinary delivery. Both cells accepted three and divided on the interpretation of a pickup time in the fourth. With the dissent retained locally, a whole-text retry repeated the ambiguity and delivery withheld it. On the same draft and objection, the anchored retry replaced one span in the second turn. Both cells accepted the resulting conversation. A second test supplied a model-proposed wording that added a time of day the source left open. Unaided review released it. With both cells’ objections available, an anchored retry restored the exact faithful control. The faithful control also passed unchanged with the same bank. The receipt distinguishes a supplied teacher wording from a newly generated direct draft.

The default remains the 27B. Targeted retry can act on an identified discrepancy. The unsupported time of day and the recurring Friday show where the unaided reader still misses drift. The local study and original exchanges are in `translation-graph-and-edits.zip`. [Native graph traversal](semantic-discovery.md#local-27b-reading-through-the-nums-path-port)

### Independent readings of concrete alternatives

A local study compared two ways of checking which timing claims survive translation. Two cells authored four fresh conversations, agreed on the grades of eight anonymous controls and independently graded the four direct 27B drafts. Both cells found two usable and two materially changed drafts. Ordinary reviewed delivery returned one usable wording and one with a material change, and withheld two. The released error weakened the reference to a particular later occasion.

In the first diagnostic, each monolingual reader listed timed events. A separate request aligned their actions within each turn using descriptions that omitted timing. Three of four faithful controls showed a difference between profiles. Of the four altered controls, two showed a difference, one aligned and one remained open. Even when the profiles were filled in accurately, two counts per week and two per month could share the same count per period. Two distinct clock times could both be represented as afternoon. These separate boundary controls identify information lost by the representation.

In the second diagnostic, the caller supplied concrete alternative interpretations of a particular event. Each listener saw one passage and answered in both presentation orders. NUMS checked the question identity, selected alternatives, exact focal quotation and supporting quotations in the attributed utterance. The comparison distinguishes an unreadable question from a wording that allows all offered readings. A reader still has to establish that the time condition applies to the action and speaker named in the question. [Question and ballot contract](semantic-meaning.md#compare-what-two-passages-allow)

The whole-conversation questions produced a grounded objection on three of the four altered controls and none of the four faithful controls. Asking separately about each turn surfaced one of the two material direct drafts. Ordinary delivery had already withheld that one. In the historical Friday case the focused question offered the single-date and recurring interpretations explicitly. The 27B still chose a single date on both sides in both orders.

| Wordings presented for delivery | Ordinary review: usable / material / withheld | Review with model-generated findings: usable / material / withheld |
| --- | ---: | ---: |
| Four fresh direct 27B drafts | 1 / 1 / 2 | 1 / 1 / 2 |
| Eight authored controls | 3 / 1 / 4 | 5 / 1 / 2 |
| One historical Friday wording | 0 / 1 / 0 | 0 / 1 / 0 |

Three further deliveries used objections written separately by the two cells and bound to the disputed wording. The 27B restored the reference to a particular later occasion in the fresh direct translation. Both cells independently accepted the revised wording in a blind comparison. A faithful control passed unchanged with the same findings available. The historical Friday wording was withheld. All 29 delivery receipts are retained for replay. The model-generated findings were an experimental input to the existing route. The 27B remains the default. C-38 stays open because the route can release a material change before anyone supplies an objection.

The established local Llama 3.2 3B Instruct checkpoint also read all 24 grounded question pairs. Each passage was shown on its own, with four rotations of the four answer labels. Only one of 48 passage readings selected the same meaning in every order. No pair yielded a stable substantive comparison on both sides. This measured the original checkpoint. The local bundle is `translation-temporal-choices.zip`.

### Tracking roles across turns

The first 27B reading builds a participant list and event ledger from the source alone. Each turn names its speaker and addressee. Each event carries a turn, a literal excerpt, the voice and listener inside any quotation, an actor, a recipient, an event description and the force of the statement. A request to pass a blanket can therefore have a different recipient from the handoff that preceded it.

A second reading sees the draft, the participant names and the event descriptions. It reconstructs the roles and the force of each event from the draft. The source's turn assignments, role assignments and quotations are withheld. It can also identify a claim outside the event list, such as observing somebody put an object away when the speaker only described seeing it there. Each proposed addition carries its own draft turn, quotation and claim.

NUMS assigns the participant and event IDs a scope derived from the original occurrence, target language and both vocabularies. The same recipe projects each ledger. It resolves first-person and second-person references in their speaking context and locates each quotation within its own turn. Identical wording in different turns can support different actors. An unresolved pronoun, a missing or nonunique excerpt within its turn, different frame counts, or an incomplete ledger sends the original to the 27B.

For two grounded ledgers, NUMS compares the speaker and addressee of every turn and the resolved roles and speech act of every event. It identifies the exact rows that differ. Each role difference and each proposed addition receives a separate bilingual review. The reviewer sees both conversations. For a disputed event, NUMS fixes its ID and both turn numbers. Each citation must occur uniquely in that turn and contain the complete disputed excerpt. Two different turns can support a finding of drift or uncertainty. Clearing a disagreement requires a reading that both corresponding turns support. For an additional claim, NUMS keeps the draft quotation and turn supplied by its first reader. The reviewer must locate the wording in the original that supports that particular addition. Every dispute requires a complete finding. An interrupted review, an unrelated citation, uncertainty or confirmed drift refers the original to the 27B. The receipt preserves both initial readings and the resolution.

When the projections agree or the reviewer resolves every discrepancy with grounded evidence, the existing five-category review examines attribution, agency, negation, uncertainty and consent. It also rereads both ledgers against the entire passages for unsupported inferences that might have appeared in both readings. Semantic interpretation still comes from a model. NUMS verifies identity, grounding and agreement.

The wire format accepts up to 32 nonblank lines, 32 people and 24 events per passage within the existing byte limit. A nonblank line is one turn frame. Rewrapping a turn, changing an implicit listener or leaving a quote ambiguous can trigger a referral on a faithful translation. Direct 27B translation remains available for those passages.

To inspect the speaker and event IDs for a decision with turn ledgers, read its projections through the lens. The `turn-source` exchange holds the corresponding participant and event descriptions.

```sh
printf '%s' '["decision","turns","status"]' >path.json
./ck text translation/receipt-at.ck 3<path.json <"$ROUTE_RECEIPT"
printf '%s' '["decision","turns","source_projection"]' >path.json
./ck text translation/receipt-at.ck 3<path.json <"$ROUTE_RECEIPT" |
  ./ck text lens/show-canonical.ck lens/all.ck
```

The receipt retains the local student request and reply, the reviewer's observed weight and runtime digests, source-only obligations, exact comparisons, NUMS plan and candidate, provider choice and selected text hash. Version-two and version-three receipts include the two NUMS ledgers and their projections when available. Replay rebuilds the requests, assessment and selected wording offline. Replay applies the policy recorded at generation time. Version one uses the five-category review, version two reviews role disputes in a batch, and version three reviews each dispute against its own evidence. To detect replacement of an entire self-consistent receipt, retain its SHA-256 separately at generation time. For an experiment requiring a pinned student, also record the weights and adapter actually loaded by the student server. The local 27B is both semantic reviewer and fallback translator, so keeping a student draft still uses the 27B. A semantic finding about consent describes the conversation; authorization to share it remains with the separate participant consent flow.

### Experimental review in both directions

Set `ROUTE_POLICY_VERSION=4` on `translate-route-local` to try a more detailed review. Direct translation uses the 27B. Version 13 is the default for new route requests. Replay reads the version from the receipt.

The reviewer sees both complete conversations. It asks in each direction whether every claim in the corresponding turn follows from the premise. NUMS checks that each turn appears once in order and that both quoted excerpts occur uniquely in their respective turns. It retains the findings in `.decision.coverage`. An identical draft across different declared languages triggers referral, including for names or expressions legitimately shared by both languages.

If both directions pass and a draft event has an unresolved role, one rereading can fill its missing evidence. NUMS preserves previously grounded roles, quotation, turn and speech act, then compares the ledgers again and runs the five meaning checks. The receipt retains the original reading and the attempted repair. A positive whole-turn judgment alone cannot resolve a contrary event finding.

Two independent cells graded anonymous translations of seven synthetic conversations, including two conversations new to both readers. Both judged all seven direct 27B translations usable. Both later audited the decisions for the actual 3B draft and the two authored variants of each conversation. Versions three and four made the same 21 provider choices. Both kept two usable authored drafts and referred all eleven materially flawed drafts. Eight usable drafts were referred, including all three usable live student translations. Version four recorded 154 reviewer or fallback exchanges across the 21 decisions, compared with 112 in version three. Identical requests could reuse the same observed response within the pinned local session.

Both cells found seven of the eleven warranted referrals named the material issue. One identified an extra turn containing an unsolicited translator note. Three missed the issue. In two of those, the retained explanation described the error while the structured verdict said the claim was supported. One equated having received fewer than both permissions with having received neither. Better diagnosis and a faithful live student passing every check remain open. The local evidence bundle is `translation-bilateral-review.zip`.

### Rereading a disputed role and checking personal names

Use `ROUTE_POLICY_VERSION=6` with `translate-route-local` for this experiment. Direct translation uses the 27B, and version 13 is the default for new route requests. Version five is available for replaying the comparison receipts.

For a disputed event in corresponding turns, the 27B reads the two passages in separate requests. Each request contains one conversation, its local quotation and a shared table of participant IDs and names. The earlier role assignments and event description stay outside both requests. NUMS compares the two readings against the two earlier assignments. Agreement on a third interpretation remains uncertain. The cited byte interval must include the disputed event's original anchor and intersect only that event's anchor in its turn. This matters when one sentence describes two transfers. In a controlled example a French draft swapped the two recipients. Overlapping quotations made it possible to justify either transfer with the same words. Separate quotations let a faithful draft clear the same check.

The final five-category review records any additional material difference as the understanding each passage licenses and the consequence for a listener. Version six also checks the reasons given for a positive directional review. A fresh reader sees the quoted phrases and explanations with their verdicts withheld. NUMS grounds the reconstructed judgments in the same turns. A counterexample in an explanation can therefore reopen a turn marked supported. The receipt keeps both observations in `.decision.coverage` and `.decision.grounds`.

Before returning an otherwise eligible student draft, two further single-passage requests list the occurrences of personal names. Each reader segments its own turns into names and surrounding text. The pieces must join to reproduce every original turn exactly. A spelling recognized by either reader cannot also appear as a standalone word hidden in surrounding text. NUMS checks that the cited turn contains enough literal occurrences for every name and compares the spellings and counts in corresponding turns. Word order can change. A different spelling, an unresolved reading or a missing occurrence refers the original to the 27B. This conservative check can refer valid inflection, transliteration or substitution of a pronoun. If both readers classify a previously unrecognized name as ordinary text, this check can miss its replacement. The recorded inventories are in `.decision.names`. The semantic review, routing and fallback all remain local.

Two cells independently graded 40 anonymous wordings on ten new synthetic conversations and audited the final 30 candidate decisions. The comparison included a live adapter draft, a direct 27B draft, a faithful authored translation and a materially altered control for each source. Two conversations were fixed after the version-six request design. Both cells judged one live 3B draft, eight direct 27B drafts and all ten faithful controls usable. The earlier version-five comparison on eight sources accepted a live substitution of Noah for Noé. Version six referred that draft and kept the live French rendering of “I’ll wait outside.”

| Version-six outcome | Decisions |
| --- | ---: |
| Materially changed candidate referred | 19 |
| Materially changed candidate accepted | 0 |
| Usable candidate accepted | 5 |
| Usable candidate referred | 6 |

One cell judged 16 of the 19 warranted referrals specific, including all ten altered controls. The other credited 14 and marked two more contradictory. In those two, the receipt identified a real difference while its own directional explanations also suggested equivalence. In one live referral, the draft changed tablecloths to napkins. The route instead misidentified Paul’s speech as Sami’s. Final delivery was usable on eight of ten live conversations and 24 of 30 selections overall. Two teacher outputs each appeared in three arms. One changed a female building attendant into a male doorman. The other made one Friday sound habitual. Both replaced a faithful authored control as well as flawed drafts. Checking what the fallback actually delivers remains open in the worksheet as C-38.

The final study recorded 331 reviewer or fallback exchanges across the 30 cases, with identical requests eligible for reuse. The local evidence bundle `translation-role-continuity.zip` retains the two ballots, both decision audits, the exact model exchanges and the commands to reproduce the selections.

### Testing what a listener could understand in a turn

Version 12 is an opt-in local route. It uses the version-nine bilateral, reasoning and name checks. Its additional review compares concrete alternatives for the listener. For each numbered turn the 27B proposes one to three questions with competing answers and an exact anchor from each passage. Two separate requests then answer those questions. Each receives its own wording, its own preceding turns and the questions for the current turn. A later reply cannot supply the answer. The candidate reader sees the two options in reverse order. Either reader can select both, neither, or leave the question open.

The NUMS testimony records the turn and test IDs, the anchor, the reader's citation and its selected alternative. NUMS verifies that the entire anchor appears in the citation and that both occur uniquely in the numbered turn. The shared scope includes the source identity, target language, candidate digest and the actual questions and alternatives. Both readers must select the same definite answer on every test to admit the wording. For a proposed difference, each side rereads just the disputed tests with the options reversed and its earlier vote hidden. Both sides must retain their original choice with a grounded citation before the difference can request a 27B revision. The receipt retains the raw readings alongside the decision.

A dissent remains attached to its exact candidate and its discourse prefix. If a later attempt restores the disputed wording in the same preceding context, the old objection still applies. If the wording recurs under a different prefix, its original question joins the new review. A three-attempt comparison exercised a correction, a different error on another turn and a revision that reintroduced the original error. Both objections survived and the revision was withheld.

Two earlier review failures also have local recovery paths. A qualifier reader may quote discontinuous words with an ellipsis. One further request must locate a continuous passage that supports the original interpretation. A reverse entailment reader may assess the source language when asked about the candidate. A separate candidate-only reading must identify grounded target-language wording in every turn before the semantic judgments are reconsidered. A failed recovery stays unresolved. Set `ROUTE_POLICY_VERSION=12` on `translate-route-local`; the default translator remains the local 27B.

Two independent cells graded the exact candidate wordings on four fresh conversations. The twelve starting wordings comprised the direct 27B translations and eight authored controls. Version 12 delivered five usable translations and withheld seven. The default reviewed route delivered six usable translations and withheld six on those same inputs. Version 12 recovered a previously withheld question and revised two altered controls. One of the four faithful authored controls passed unchanged. Two plausible time descriptions for the same need could both apply, leaving a faithful translation unresolved.

Eighteen additional selections revisited seven earlier conversations. Across all 30 version-12 selections the cells agreed on ten usable deliveries, two materially changed deliveries and eighteen withheld. The route still passed an assurance where the speaker expressed expectation, and a recurring Friday where the question concerned one Friday. In the first case the test asked which gate the badge was intended to open. Both answers assumed intent and never tested the loss of qualification. The local 27B and reviewed policy 9 remain defaults. All 42 decisions reproduced their delivered bytes or explicit unresolved outcome through the ordinary offline replay. The local evidence bundle is `translation-scoped-contrasts.zip`.

### Checking which person a quotation describes

The local 27B remains the default translator. Set `ROUTE_POLICY_VERSION=11` on `translate-route-local` to check personal references after the commitment review. Each focus identifies a turn and a role, such as the person reporting a leak. Separate readings of the original and the translation record the exact mention, its containing clause, any personal marking, the relationship to a physical handoff and whose relative or representative is speaking. An unresolved affiliation has its own value. A second request on each side checks whether the mention actually identifies the participant in that role. It can decline the reading. An empty source inventory calls for a separate inventory of the draft.

NUMS locates each mention inside a unique clause in its own turn. Two foci claiming overlapping parts of one mention stay open. Different people can share a clause. NUMS compares the grounded categories under the same passage and focus identities. A definite discrepancy can request one 27B revision. Repeating a disputed turn keeps it withheld. A receipt retains the requests, candidate and decision for offline replay.

A sibling's controlled example showed why checking occurrence alone was insufficient. Two disjoint phrases described the same person performing the first action. The reader copied one of them accurately into an answer about the person performing a different action. Whether the quoted words establish that role remains a reading of the passage. A matching byte range establishes where the words came from.

Two cells independently graded the wordings delivered in an offline-replayable comparison. On five fresh conversations, policy 11 delivered two usable translations and withheld thirteen selections. On nine selections from four historical conversations it delivered two usable badge translations and withheld seven. Its role evidence withheld the earlier male caretaker wording. The faithful caretaker correction and the faithful breakfast question were also withheld. On twelve matching selections from the first four fresh conversations, policy 9 delivered seven usable translations, three with material drift and withheld two. Those three included changing custody to premises, even after a revision. Both cells also identified a supplied Spanish control that preserved who performed an action while dropping the explicit size of the group.

A follow-up supplied the role question first and asked for the participant and predicate in a single exact clause. This located the two people in the lamp conversation. Reading the selected mention separately recovered the altered collector and the faithful control. On the caretaker, using the role and noun alone still missed personal marking expressed by a pronoun later in the turn. The default remains policy 9. The local bundle `translation-references.zip` contains the 36 decisions, verified public replays, independent grades and follow-up readings.

### Testing what a speaker committed to

Policy 10 can be selected with `ROUTE_POLICY_VERSION=10` on `translate-route-local`. The 27B is the default translator. A source-only pass names each action and its turn. Two separate requests read how the source and candidate speakers present each action, including who is speaking inside a quotation. NUMS compares their readings. A difference in categories proposes a question. Each reader gets the same two possible meanings and its own passage. A separate question distinguishes denying an undertaking from making an undertaking with negative content. Both sides retain the exact wording that supports their answers.

The decision uses the turn number, focus number, source edition, candidate and ordered observations. A quotation must occur once in its turn. Two different focuses in the same turn cannot use the identical excerpt as their sole evidence. A later quotation must contain the earlier excerpt or be contained by it. Open evidence can refer an optional 3B draft to the teacher or leave a final 27B candidate unresolved. The route reuses its source questions and readings during revision. Repeating a disputed turn while changing another turn preserves the objection. The receipt can be replayed locally without the model.

Two cells independently agreed on all 26 control translations from 13 new synthetic conversations. A diagnostic that let the model invent both alternatives caught one of the first six material changes. It asked about the object instead of the strength of a statement. In a separate comparison, a fixed choice about commitment followed by a contrast or negation question identified ten of the 13 changed wordings and also challenged two of the 13 faithful wordings. These are judgments about supplied drafts. They do not measure what the route finally delivered.

On four held-out conversations and the historical badge, both versions reviewed the same direct 27B responses, four new faithful and four altered controls, and the badge controls. Of fifteen selections, policy nine released eleven usable wordings and the altered badge assurance, and withheld three. Policy ten corrected the badge wording. It delivered nine usable translations and withheld six. The additional abstentions included a faithful translation of reported speech. Both cells independently graded the nine distinct model wordings outside their authored controls, agreeing on all nine. Both identified the same direct badge translation as losing the distinction between the small and large gate. Neither route released it. Policy nine remains the default while the cost in lost usable translations and the remaining scope errors are investigated.

The complete policy-ten run added three fresh negation and quantifier conversations and the two historical teacher errors. Both cells graded the wordings independently before viewing the decisions. All 26 receipts reproduced the output bytes or explicit abstention through the public replay command.

| Original input to the delivery check | Usable delivered | Material change delivered | Withheld |
| --- | ---: | ---: | ---: |
| Seven fresh direct 27B translations | 3 | 0 | 4 |
| Seven fresh faithful controls | 4 | 0 | 3 |
| Seven fresh altered controls | 3 | 0 | 4 |
| Historical badge, direct and two controls | 2 | 0 | 1 |
| Two previously observed teacher errors | 0 | 1 | 1 |

In a separate replay of the two earlier teacher errors without a review bank, policy ten withheld the recurring-Friday reading and released the same male doorman for the female caretaker. A local reference-reading experiment found the personal distinction in both passages. Its English quotation “he” also occurs inside other words in that turn. The reader selected its intended occurrence, supplied a longer unique excerpt and kept the same interpretation. NUMS then distinguished the altered reference and retained the corrected one. That experiment used a separate reference reader.

The same experiment exposed a limit of checking people independently. In a fresh French translation, the aunt and uncle kept their respective roles, but leaving curtains *with* the uncle became leaving them *at his home*. Both cells judged the translation materially changed. In the next turn, one collective phrase referred to both people. NUMS kept those two individual readings open when they relied on the same words. A revised French control preserved the recipient and both cells accepted it.

On the faithful breakfast control, the two model readings both marked the content of the opening question as missing. A focused role check given the whole conversation copied a later reply on both the source and the faithful translation. It also missed a test question that exchanged the embedded speaker and addressee. Given just the asking turn with its speaker and listener identified, the same question recovered Luis speaking to Eva in both languages and Eva speaking to Luis in the changed control. All three quotations then belonged to the asking turn. This used a hand-specified focus and roster and does not yet run in the delivery policy.

### What reached the reader after referral

Two cells independently graded 30 distinct, anonymized wordings. The study used six new synthetic conversations and two historical cases. Each new conversation had an actual direct 27B draft, an authored faithful control and a minimally changed control. The controls were supplied as the fallback so the same delivery path had to handle both. Two conversations were held aside after the qualifier-reading design was fixed. On the historical sources, the original provider exchanges were reused only where the entire request matched. Controlled student truncation isolated the fallback on the six new sources. There was no new student training.

| Input to the 27B delivery review | Cases | Usable wording delivered, version 9 | Material drift delivered | Withheld |
| --- | ---: | ---: | ---: | ---: |
| Actual 27B drafts, six fresh and two historical | 8 | 5 | 2 | 1 |
| Faithful authored controls | 6 | 6 | 0 | 0 |
| Altered authored controls | 6 | 5 | 1 | 0 |
| Historical recurrences with prior dissent, separate run | 2 | 2 | 0 | 0 |

All five usable deliveries in the altered-control group were revisions. Both altered held-out controls were corrected. The 3B was outside these six fallback comparisons. The two cells agreed on all blind grades. Version seven withheld two additional usable Spanish wordings when the name reader omitted `¿` between otherwise correct segments. Version nine replayed the identical ordered model exchanges for all 22 decisions and recovered those two wordings. No translation or model verdict had to be regenerated to make that comparison.

In the two historical cases, the unaided review accepted a male doorman for a female building attendant and a recurring Friday for a particular Friday. With the two cells’ original quoted findings supplied as local data, the 27B revised both. The cells accepted both revised wordings, with a style reservation about “doormaid” in the English revision. The ordinary teacher-first command, run without a student server or test provider, retrieved the Friday findings and delivered the independently graded correction byte-for-byte. A separate, fresh alteration turned the expected function of a badge into an unqualified assertion that it opens the gate. Both cells judged that material, and the unaided route released it. C-38 remains open for unrecognized loss of qualification.

Four local comparisons examined that residual gap. Another pass over literal glosses still approved the two historical drafts. Free-text questions generated from the source failed to separate faithful and altered readings reliably. A distinction chosen after observing the badge error, between an expected and an unqualified function, separated the badge wordings; the same approach on the Friday case flagged a faithful rendering and missed the altered one. An independent local 3B reader supplied no decisive grounded verdict on the 24 original blind wordings. Each comparison remains a study finding. The private evidence bundle is `translation-final-delivery.zip`.

### Cross-turn routing study

Two independent cells each wrote four new conversations, a faithful translation and a minimally changed translation for each. The first implementation sometimes interpreted a detail absent from its event list as a new claim. The final policy checks the full passages when the two readings disagree. Four further conversations were held aside while that change was made. Each group covers English to French, French to English, English to Indonesian and Indonesian to English. None of the twelve source conversations matched the earlier local study or training inputs after normalization.

Both cells graded anonymous wordings independently and locked their judgments before examining route decisions. They could recognize cases they had authored. The development comparison reused the exact 3B reply so a change in wording could not influence the policy comparison. Each confirmation conversation used a fresh 3B call. A controlled run substitutes only the authored student reply. Review and fallback still use the local 27B. Identical 27B requests could share the exact observed reply within the pinned experiment.

| Material or unusable live translations | Development, 8 conversations (A / B) | Held-out confirmation, 4 conversations (A / B) |
|---|---:|---:|
| 3B with the second adapter | 5 / 4 | 2 / 2 |
| NUMS-routed output | 0 / 0 | 1 / 1 |
| Direct 27B | 0 / 0 | 1 / 1 |

All twelve live student drafts went to the 27B. On C1 both cells found that the fallback changed June's mistaken identification of the listener as the whistler into hearing “someone” whistle. The correction in the next turn then lost its point.

Both cells judged all twelve authored controls faithful or minor and all twelve deliberately altered translations materially wrong. The router referred all 24. Of the twelve faithful controls, nine had incomplete dispute resolutions, two had unresolved draft evidence and one had an incomplete source ledger. A recurring failure was a finding that called a detail shared without identifying which disputed role assignment both passages supported. After locking their blind grades, they independently inspected the actual reason for each challenge referral. Both found that four decisions established the intended defect. All four were in the eight development conversations. The other eight referrals, including all four confirmation cases, remained inconclusive. The reviewers gave credit only for a completed finding supported by the two passages.

In A1 the source gave Eli a blanket to pass to Max. The French challenge gave it to Max to pass to Eli. NUMS kept the two handoffs distinct, and both cells confirmed the finding. In A4 an accurate Indonesian quote accompanied an English inference that somebody wanted *the other person* to sit. The cited roles exposed the invented intention. In B4 the draft reader noticed an invented source of information, but the route did not complete a finding that established it.

Two historical cases were replayed separately with the exact student drafts the previous route had retained. In R05 the source ledger correctly assigned the intern's congratulations to the second speaker. The student translation was faithful, but the reviewer failed to select a supported role reading for every dispute. In R08 the new route withheld the draft that turned soap at a grandmother's house into soap she personally used. The bilingual finding reached its generation limit. The receipt records an abstention. It leaves the underlying inference unresolved.

The controlled fixtures also exercise the keep path through the public route: a faithful wording survives a mistaken role extraction when both citations support a specific reading. No live student or authored faithful control cleared all checks in this study. Direct 27B remains the default. The local bundle `translation-cross-turn.zip` contains the 36 fresh decision receipts, the two historical regressions, the locked blind grades, the independent audits and the offline replay and scoring tools.

### Reviewing disputed events separately

Two independent cells each supplied two fictional conversations, a faithful English translation and a version with one changed turn. Four source conversations were in Spanish or French. Two additional conversations were new to both cells. Each cell could accept, correct or withhold a reading. They assessed the anonymous wordings before seeing routing decisions. The authors could recognize their own examples.

| Observed comparison | Result |
| --- | --- |
| Eight authored controls | Both cells identified all four material changes. Both routing policies referred all eight controls to the 27B. The batch policy used 28 reviewer and fallback exchanges across these arms. Separate review used 46. Identical requests could share one observed response within this trial. |
| Six actual adapter drafts | All six referred to the direct 27B. The adapter was the second 3B LoRA identified in the distillation study. The model weights and the ordinary direct translator were unchanged during the comparison. |
| Four anonymous model outputs on the two conversations new to both cells | Both cells accepted both direct 27B wordings and corrected both adapter outputs. One question concerned whether a bicycle fit in a van. The adapter wording also invited a permission reading. In the other conversation it supplied an unstated addressee. |
| Ten final referral reasons audited independently | Both cells counted one that identified the material difference, five with incomplete evidence and four with mistaken explanations. The one accurate reason identified invented consent in an authored alteration. A component finding identified a reversed loan, but the final review lacked grounded evidence. Neither holdout referral identified the error recorded in blind review. |

A separate reader supplied an actor reversal and offered a sentence about a green box as evidence. The new event check rejected the unrelated citation. Another draft added permission to copy a key. Each addition retained its own quoted wording, and interrupted review referred the original to the teacher. A deliberately mistaken reviewer could still claim the green box sentence supported permission. When the final semantic reviewer agreed, the student draft was delivered. This controlled counterexample identifies a remaining boundary. The local bundle `translation-event-review.zip` retains the synthetic material, both cells’ judgments and the inputs for offline replay.

### Fresh conversations and independent review

In the version-one study, two independent cells scored 16 previously unseen synthetic conversations, four each from English to French, French to English, English to Indonesian and Indonesian to English. One cell wrote the sources before generation. Both saw the complete source and anonymous translations and locked their judgments independently. They graded 32 initial wordings and 15 additional wordings observed during live routing. Neither cell's grades nor its notes entered the model requests. The comparison uses the student reply the router actually received and the 27B wording it actually delivered on fallback. Each retained student has a separately generated direct 27B comparison.

The route kept 3 student translations and referred 13 originals. It made 16 student calls, 32 calls to the 27B for capture and comparison, and 13 direct 27B fallback calls. Across 124 obligations, the native assessment recorded 79 preserved, 42 changed and 3 uncertain. All 16 receipts reproduced the delivered text byte for byte offline.

| Independent judgment, out of 16 conversations | Cell A | Cell B |
|---|---:|---:|
| Material or unusable 3B translations | 13 | 11 |
| Material or unusable routed translations | 3 | 1 |
| Material or unusable direct 27B translations | 2 | 1 |
| Referred student translations with a material error in the five checked categories | 10 of 11 | 9 of 9 |
| Referred student translations graded faithful or minor | 1 | 2 |

All three retained drafts were French to English. Both cells spotted the same narrowing in one of them, R08. The original recalled soap at a grandmother's house. The student said the grandmother personally used it. Cell A graded the invented action material and Cell B graded it minor. Both judged one 27B fallback, R15, materially wrong because it turned a guide into a driver. Cell A also found a changed referent in R04 after fallback.

The route can select the right provider for the wrong reason. The table counts conversations where a cell found material drift in a category. “Matched finding” means that NUMS recorded a changed or missing finding in that same category somewhere in the conversation. Reasons can overlap.

| Category | Cell A referred / flagged | A matched finding | Cell B referred / flagged | B matched finding |
|---|---:|---:|---:|---:|
| Who said or reported it | 3 / 3 | 2 | 2 / 2 | 2 |
| Who acted on whom or what | 7 / 8 | 5 | 7 / 7 | 5 |
| Negation and scope | 2 / 2 | 0 | 1 / 1 | 0 |
| Uncertainty | No flagged case | — | 2 / 2 | 1 |
| Consent and its limits | 3 / 3 | 1 | 2 / 2 | 1 |

The receipts expose two different kinds of evidence. In R03, the patient asked the dentist for a warning before tilting the chair and declined a running commentary. The student's French changed that preference to sticking to facts and identified the dentist as an orator. The comparison flagged both changes. The fallback restored the speaker's profession and the limit on narration. In R05, the English student correctly retained “she congratulated me.” The capture attributed the congratulations to the wrong recipient in its explanation of the French. The source quote itself was exact, and the comparison accepted it. Exact anchoring makes a mistaken reading inspectable. Speaker and recipient identity across turns remain an open verification problem.

These four directions and short conversations support keeping direct 27B translation as the default. Review adds 27B calls, and substitution can still yield a material error. The local evidence bundle `translation-meaning-route.zip` includes the original passages and model exchanges, replayable receipts, both locked ballots, individual findings and the paired scores.

## What the recipe checks

1. **Capture.** The model proposes up to six source excerpts together with a free-form description of what matters. The blueprint holds the original utterance, target, capture evidence and every literal byte span for each excerpt. The source stays available when the capture is empty. Model-invented wording, repeated excerpts and unmatched cues remain unresolved.
2. **Review.** Each uniquely anchored cue gets its own observation against the full source and exact draft. The model can report preserved, changed, missing or uncertain. NUMS independently locates quoted target evidence. Preserved and changed need a unique literal target quotation. Missing is a model observation about a uniquely anchored source detail. An incomplete observation leaves that cue open.
3. **Choose and retry.** The native recipe requests one whole-passage revision when a grounded cue is marked changed or missing. It reviews the new draft by the same procedure. A revision can win only if the wording changes, a changed or missing cue becomes preserved, and every other cue keeps its effective verdict or becomes preserved. A failed attempt, a new regression or an inconclusive comparison keeps the first draft.
4. **Replay.** The trace binds the original occurrence, source and target, the model and runtime digests, and each stage's exact request and response evidence. The verifier reconstructs the requests, checks their order, reruns capture and assessment, and compares the recomputed choice against the retained trace. A malformed byte sequence or a transport failure can be retained as base64 evidence. A failed initial translation returns an error.

`assist.covered` means every captured cue has a grounded model report of preservation and at least one cue exists. The model can misread a passage, overlook an entire proposition or quote words that support a mistaken judgment. A person's acceptance, correction and permission to share continue through the [translation review and consent flow](translation.md#offering-chosen-wording-to-a-reader).

## Evaluation

Two independent cells froze source-only criteria before seeing anonymous wordings. They judged whether a recipient could use each whole translation and inspected roles, negation, uncertainty, pragmatic meaning and voice. The direct arm was the exact first draft. A separate generic retry received that same draft and original, with the same generation settings and budget. Only NUMS-guided retries received the captured cues and findings. Assignment labels were concealed. Some outputs mentioned drafting, so their wording could reveal clues.

In the initial eight-passage 3B pilot, a batch reviewer often returned no usable marks. All eight assisted outputs equaled their direct drafts byte for byte. Each cell graded four as materially flawed and four as unusable. Generic retries won zero comparisons. The cells preferred direct to generic on three and four passages respectively. That pilot led to per-cue review and a plain-text first translation request.

Four fresh passages then exercised English to Indonesian, Indonesian to English, English to French and French to English. Each local checkpoint translated the same four passages, with the direct, assisted and generic retry arms anonymized together. Both cells gave the following whole-passage grades to the selected wordings.

| Local checkpoint | Direct wording kept | Guided retries | Faithful | Material error | Unusable |
| --- | ---: | ---: | ---: | ---: | ---: |
| Established Llama 3B Q4_K_M | 4/4 | 0 | 0 | 1 | 3 |
| Qwen 27B Q4_K_M | 4/4 | 1 | 4 | 0 | 0 |

All four 3B traces stayed open. In one French passage the narrator wondered if Lou wanted them to leave. The 3B reversed that uncertainty and invented a reply and a departure. The 27B preserved the question. Its single guided retry on another passage returned the identical wording and kept the direct selection open. Its other three traces covered the proposed cues. For the 3B generic retry, the cells preferred it on two and one of the three completed comparisons respectively. The fourth generic retry reached its token limit. Both cells judged all four 27B generic retries faithful.

Across the four transfer passages, the 3B assisted path made nine model calls and generated 657 tokens, including the four direct drafts (189 tokens). Only one proposed source detail qualified for review. The 27B path made 33 calls and generated 1,387 tokens, including four direct drafts (139 tokens). Median direct-response generation rates reported by the local server were 164 tokens/s for the 3B and 16 tokens/s for the 27B. These figures cover decoding in this run. Loading, hashing, prompt evaluation and replay add separate costs.

The transfer sample showed no gain or regression from selecting with NUMS. It exposed a gap at capture. When the 3B produced an unusable translation, its own capture and review could give the selector too little evidence to intervene.

A separate controlled test supplied a French draft that reversed “Please don't send a copy to anyone.” The live local 27B model reviewed the source, and the NUMS recipe requested a repair and selected the restored prohibition. The selected wording was “Vous pouvez lire la lettre ici. Veuillez ne pas envoyer de copie à quiconque.” The synthetic initial error makes this an exercise of the repair mechanism.

A 3B student and two translation adapters were compared with the default 27B on 16 new conversations. Naming the language direction improved target-language delivery. A trial router still accepted substantive translation errors in fluent outputs. [Adapter training, independent grades and router replay](translation-distillation.md#second-translation-adapter)
