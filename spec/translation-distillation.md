# Can a 3B translation LoRA match the local 27B?

The 27B remains the serving default. An explicit language direction fixed the observed source echoes on the 3B. A second adapter trained on 89 reviewed translations lowered validation loss, yet two independent cells still graded 14 and 15 of its 16 new conversations as materially wrong or unusable. They each found one material error in the 27B outputs.

The teacher was the [default GGUF](assisted-translation.md#translate-and-inspect). The student was the cached 4-bit MLX Llama 3.2 3B Instruct, revision `7f0dc925e0d0afb0322d96f9255cfddf2ba5636e`, with weight SHA-256 `d75e1ee0ea653cc5b76191ec934c7c0d568e94d4e47846619f1f4bc715b7b265`. The historical Form-trained 3B GGUF is a separate artifact.

The experiment used sequence-level distillation. The teacher generated natural-language targets and the student learned the reviewed translations with its own tokenizer. The comparison measured direct passage translation. NUMS-assisted selection and repair have a separate evaluation. [Sequence-level distillation in translation](https://aclanthology.org/D16-1139/) · [Assisted translation](assisted-translation.md)

## Second translation adapter

### Why the student copied the source or repeated itself

The first exam included six French or Indonesian conversations to translate into English. The frozen 3B answered all six predominantly in the source language. The 27B production instruction placed the target in a short metadata-like suffix, `Target language tag: "en".` We replayed those same conversations with the same parent, Llama template date, source bytes and greedy decoder. The local language recognizer identified English in all six responses after each of four prompt changes:

| Change to the parent request | English responses | Normal stops |
| --- | ---: | ---: |
| Original tag suffix | 0/6 | 6/6 |
| Spell out the target in the suffix, e.g. `Target language: English.` | 6/6 | 6/6 |
| Keep the suffix and add an explicit direction using codes, e.g. `Translate from fr into en.` | 6/6 | 6/6 |
| Keep the suffix and add the same instruction using language names | 6/6 | 6/6 |
| Put the named instruction immediately before the source in the user message | 6/6 | 6/6 |

These interventions isolate an actionable cause on these six inputs. The parent could follow a direction expressed using codes when it was phrased as an instruction. Naming the target alone also worked. Correct target language still allowed mistranslations such as *umbrella* for *raincoat*. The second study used the named direction in the system message so the entire user message remained the original text.

The first adapter also changed which continuation greedy decoding chose. On the workshop exchange F05, its first generated token switched from the first speaker’s name to the second’s. On raincoat case F12, parent and adapter shared the first 22 generated tokens before their choices diverged. Replaying the **same** 256-token looping prefix from F12 on both models, the next repeated token had probability 0.974 for the parent and 0.998 for the first adapter. The end-of-turn token fell from rank 5 to 55. On F05, it fell from rank 154 to 22,369 at the same position. The first adapter entered the loops under the tag-only prompt and exhausted the 1,024-token allowance. Both models completed both conversations under the named direction. The measurements identify how these loops started and persisted under greedy decoding on these two conversations.

The parent exhibited a different repetition on the Indonesian dumpling exchange F07. It gave the dialogue, added a “Translation” heading, printed the dialogue again and stopped normally. At the heading boundary the end token ranked 462nd. Replaying the named direction yielded one dialogue and a normal stop. A stop code on its own would have missed the duplicate.

All 12 first-exam conversations used speaker labels. None of the 37 first-fit sources had two labeled turns under the same line-based check. That is a measured coverage gap. Its individual contribution to repetition is unresolved. The broader fit includes labeled exchanges, quoted speech, paragraphs, reported claims, humor and conditional permission.

### Broader training set and independent comparison

A teaching cell authored 64 new synthetic passages and reviewed each first response from the pinned 27B against the source. The review retained the original proposal, final wording and reason. For example, the teacher translated the speaker named *June* into the Indonesian month *Juni*. The reviewer restored the name. Another review corrected an English rendering that assigned the act of combing a child’s hair to the child, although the Indonesian used the passive voice.

The exam author worked separately from the teaching cell. Source-family review replaced three exam candidates and excluded four new fit candidates before any student exam generation. The printing-block dialogue, for instance, could otherwise have taught nearly the same exchange as a test conversation. Earlier pilot and exam passages stayed reserved for regression. Sixteen new conversations covered English→French, French→English, English→Indonesian and Indonesian→English equally.

The 27B supplied 64 drafts. Review accepted 29 as written and corrected 35. The training set combined 52 new and 37 earlier reviewed translations. Thirty-four of the 89 training passages had two or more explicitly labeled turns. Validation used 16 other reviewed passages, four per direction.

The second adapter started from the original MLX parent. It used the same 655,360 rank-8 query/value parameters in the final eight layers as the first adapter, a fourfold lower Adam learning rate of 0.00005, batch size two and two passes over the reviewed data. The student saw the named direction and the unmodified source text. The native completion boundary scored the translated response including its end token. We selected a checkpoint using validation loss alone. On the fresh exam, all three student arms received identical prompt IDs. The 27B used the production prompt. Two independent agent cells graded shuffled wordings against the original, with exact duplicates shown once per conversation.

The 90 updates took 129 seconds, with a reported peak of 2.94 GB. Step 45 had the lowest validation loss, 0.860 nats per supervised token, compared with 0.962 before fitting and 0.910 at the final step. The selected adapter has SHA-256 `ea875d7e3596f342b5a44827b4a6545e92a9aefc7bad2565c8596bc3dcfff48d`. On the six historical English-target failures, it stopped six times with either prompt. Only the named-direction prompt produced English on all six; the tag-only prompt produced no predominantly English outputs.

### Fresh conversation results

Both cells graded the full conversations before model identities were revealed. Across four arms there were 64 outputs and 63 distinct wordings to grade. Each column shows counts out of 16. A pair lists cell A first, then cell B.

| Translator | Faithful · A / B | Minor · A / B | Material · A / B | Unusable · A / B |
| --- | ---: | ---: | ---: | ---: |
| Original MLX 3B | 1 / 0 | 1 / 1 | 13 / 13 | 1 / 2 |
| First translation LoRA | 0 / 0 | 3 / 3 | 11 / 11 | 2 / 2 |
| Second translation LoRA | 1 / 0 | 1 / 1 | 12 / 12 | 2 / 3 |
| Default 27B | 13 / 12 | 2 / 3 | 1 / 1 | 0 / 0 |

| Direction | Original 3B material or unusable · A / B | First LoRA | Second LoRA | Default 27B |
| --- | ---: | ---: | ---: | ---: |
| English → French | 4 / 4 | 2 / 2 | 4 / 4 | 0 / 0 |
| French → English | 3 / 4 | 4 / 4 | 3 / 4 | 0 / 0 |
| English → Indonesian | 4 / 4 | 4 / 4 | 4 / 4 | 0 / 0 |
| Indonesian → English | 3 / 3 | 3 / 3 | 3 / 3 | 1 / 1 |

Against the original 3B, each cell rated the second adapter worse once and tied it on the other 15. Against the first adapter, cell A found three improvements and three regressions. Cell B found one improvement and three regressions. Both could recover the water-level instruction in G13. In G15, however, the second adapter turned a parade passing through an alley into a gang walking and dropped the attribution to Raka. Both cells identified a teacher error in G14: a king **not in check** became a king **not checkmated**. Four conversations per direction are enough to expose these errors. They leave population error rates uncertain.

### Routing decision

Keep the 27B as the production default. The trial router inspected the second adapter’s wording first and selected the 27B on an abnormal stop, empty text, weak or wrong target-language identification, high source overlap, or a repeated eight-word sequence occurring at least four times. The versioned policy takes an eligible-directions list and numeric thresholds. Each decision preserves its input signals and alternative output. A different policy can be scored against both locked ballots without another model call.

On the first pilot's historical translations this policy sent six of twelve parent outputs and three of twelve first-adapter outputs back to the 27B, including both token-limit loops. A subsequent refinement measured repeated 12-word spans in the answer relative to those in the source. It caught the parent’s duplicated dumpling exchange, where 43% of answer words were in a second copy, and preserved a deliberately repeated source control. That refinement changed one historical choice and none on the fresh set.

On the fresh set **all 16 second-adapter outputs passed**. Every output stopped normally and the lowest target-language score was 0.960. Of the outputs the router would have served, the cells found material errors or unusable text on 14 and 15 respectively. Replaying the same evidence with no eligible student directions sent all 16 to the 27B and yielded one material error per cell. The format checks detect several observable failures, but the trial gives no direction evidence of adequate semantic fidelity for automatic student routing.

The local bundle `translation-lora-second.zip` contains the selected adapter, both reviewed datasets, exact prompts and token traces, locked assessments, versioned routing policy and replay instructions. Reconstructing all 83 native source/request pairs matched the archived teacher exchanges. Reloading the adapter reproduced the example translation exactly.

## First translation adapter

The local 27B generated direct translations for 48 newly authored synthetic sources. A teaching cell and the experiment owner read the source, proposal and final wording. They agreed on 33 drafts as written and 15 corrections. For example, the teacher read Indonesian *layar* as a screen where the preceding sentence described a paper boat. The agreed English label used *sail*. The source author authorized local fitting and evidence use.

Three proposed training conversations were set aside before fitting. A restricted quotation resembled exam case F03. A shift swap and a provisional pencilled roster entry resembled F09. The fit used 37 sources, with 9 English→French, 10 French→English, 8 English→Indonesian and 10 Indonesian→English. Eight other reviewed sources supplied validation, two per direction. A separate cell wrote the 12 fresh exam conversations. The previous 12 pilot and transfer passages were excluded. The four direction samples each contain three whole conversations.

The fit adjusted 655,360 query and value projection parameters on the last eight layers of the frozen MLX parent. It used rank 8, scale 16, zero dropout, Adam at 0.0002, batch size two and seed 391. Each row used the original direct request and a reviewed assistant completion. The tokenizer reproduced every prompt prefix and every translated answer. NUMS supplied the last supervised position, so the loss covered the answer and its end token. Every sequence fit within 512 tokens. The batch iterator rotated the extra source needed to pair an odd number of rows, giving every training source a place in each complete pass.

The fixed 60 updates took 36 seconds with a reported peak of 2.88 GB. Mean completion loss on all eight validation examples rose from 0.882 to 1.020 nats per token. The direct comparison used the preselected final adapter. Its 2,624,893 bytes have SHA-256 `5e45e706c1de1d76ea8c05fd3c52484b791b3899fa5b270054c03e0028bb9ad4`. The parent weights had the same digest before and after training.

Each arm received the same production direct-translation messages. The two MLX arms also received identical prompt token IDs, and the 27B used its native serving template. Decoding was greedy with a 1,024-token limit. The exam used the first response for each arm. The teacher and parent stopped on all 12. The adapter hit the limit on F05, a French exchange about a crooked shelf, and F12, an Indonesian negotiation about borrowing a raincoat. Both counted as unusable under the frozen rule. Two independent agent cells graded anonymous wordings in randomized order against each complete source. Both ballots were locked before their grades were joined to model identities.

### Results on fresh conversations

Each count below is out of 12 conversations. Cells graded each complete translation as faithful, minor, material or unusable. A minor grade preserves the material meaning with a noticeable loss of voice, nuance or naturalness. A material grade indicates a substantive change.

| Direct translator | Cell | Faithful | Minor | Material | Unusable |
| --- | --- | ---: | ---: | ---: | ---: |
| Original MLX 3B | A and B | 0 | 1 | 5 | 6 |
| MLX 3B + LoRA | A | 0 | 2 | 6 | 4 |
| MLX 3B + LoRA | B | 0 | 2 | 4 | 6 |
| Default 27B | A | 7 | 2 | 3 | 0 |
| Default 27B | B | 7 | 0 | 5 | 0 |

| Direction (three conversations each) | Parent material or unusable, A / B | Adapter, A / B | Teacher, A / B |
| --- | ---: | ---: | ---: |
| English → French | 2 / 2 | 2 / 2 | 1 / 1 |
| French → English | 3 / 3 | 2 / 2 | 0 / 1 |
| English → Indonesian | 3 / 3 | 3 / 3 | 1 / 2 |
| Indonesian → English | 3 / 3 | 3 / 3 | 1 / 1 |

On paired grades, both cells preferred the adapter to its parent on two French→English passages. In F04 the parent echoed the French. The adapter rendered the decision to collect the shelf tomorrow and the store’s promise to hold it until noon. In F06 it produced English but changed returning to collect the item into looking for it again. Cell A tied the other ten. Cell B tied eight and downgraded the adapter on F01 and F02, where an incomplete reply about bagging pears and a garbled admission about a missed beat made the exchanges unusable. Both cells graded the adapter below the teacher on ten conversations and tied them on two.

Protected details exposed errors in both sizes. On F08 the adapter changed a technician into a tailor and lost the act of unplugging a fan. On F10 the Indonesian *Ibu* left a relationship open. The adapter invented “my mother” and the teacher invented “my wife.” The two cells agreed on 32 of 36 grades. Their remaining disagreements were about how much the translation error affected use.

The predeclared margin allowed at most five percentage points more material-or-unusable translations than the teacher in each direction, with no new protected reversals. Both cells observed a higher rate for the adapter in every direction. With only three conversations per direction, one conversation changes a rate by 33 percentage points. The fit and the blind comparison are complete. This checkpoint remains experimental and the 27B remains the default.

The local evidence bundle `translation-lora-pilot.zip` includes the MLX adapter, its parent and tokenizer hashes, reviewed teaching pairs, protocol, recorded requests and replies, decoding traces, both locked ballots, paired scores and replay instructions. The study used seed commit `ac5998ff873898eec3c34c216e8eab84f0afac7d`. The adapter and conversations stay in the local bundle.

## Remaining engineering gaps

The second fit still lost attributions, roles and conditions in fluent translations. The opt-in source-linked route now checks five kinds of meaning and can ask the 27B for a fresh translation. Direction-specific qualification needs independent evidence on longer conversations and more language pairs. Serving this MLX adapter as a GGUF also needs template-preserving conversion and a paired comparison of prompt tokens, termination and translations. Model distribution depends on the applicable artifact terms. [Source-linked routing](assisted-translation.md#routing-a-student-translation) · [Teacher model license](https://huggingface.co/Qwen/Qwen3.8-27B/blob/main/LICENSE) · [Student model license](https://huggingface.co/meta-llama/Llama-3.2-3B-Instruct/blob/main/LICENSE.txt)

## Earlier feasibility evidence

The four previously disclosed transfer passages were reused as regressions. The same direct messages went to each model with greedy decoding and a 1,024-token cap. The 27B and original Form GGUF wordings came from their retained first responses. The Form GGUF with the student template and the frozen MLX student generated new wordings. Two cells independently graded the shuffled, anonymously labeled wordings against the original sources and froze their judgments before seeing assignments. Both returned the following counts.

| Direct translation on four known passages | Faithful | Minor | Material | Unusable |
| --- | ---: | ---: | ---: | ---: |
| 27B teacher | 4 | 0 | 0 | 0 |
| Historical Form 3B GGUF | 0 | 0 | 1 | 3 |
| Same GGUF with the student's Llama template | 0 | 0 | 3 | 1 |
| Proposed MLX Instruct 3B parent | 0 | 0 | 2 | 2 |

Framing mattered even at fixed GGUF weights. A template change alone left a material fidelity gap on all four cases. The MLX student changed Maya setting two plates into the narrator doing it, echoed a French passage when asked for English, and answered an ordinary Indonesian request with a refusal. These known cases are useful for regression and cannot establish population rates.

### One teacher example through the student

A new synthetic English passage said that bringing photographs on Saturday was tentative and asked the reader to seek permission before copying them. The default 27B returned “Je pourrais apporter les vieilles photographies samedi. Vous pouvez les regarder ici, mais veuillez me demander avant de les copier.” Offline replay verified the source, exchanges and selected draft.

The student's chat row contained the exact system and user messages from the direct request plus that selected French text as its final assistant message. MLX-LM 0.31.3 loaded the parent and evaluated the row with zero weight updates. The student tokenizer produced 103 prompt tokens and 34 completion targets including the end token. The installed trainer's prompt-masked test included one padded target and reported 1.249 nats of mean loss. On the same frozen logits the NUMS supervision boundary selected the intended 34 targets and gave 0.298 nats. This checks the data path. Fidelity is measured by generating translations for blinded review. [Completion boundaries and the native reference](local-learning.md#supervised-positions-and-protected-regressions)
