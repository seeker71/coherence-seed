# Can a 3B translation LoRA match the local 27B?

Use the 27B for live passage translation. A local experiment with a 3B student is technically feasible. Matching fidelity across conversations and languages is the hard part. Even the teacher's evidence currently covers only four independently graded passages across English, French and Indonesian.

The proposed method is sequence-level distillation. The teacher generates a target passage. Two language-competent cells can accept, correct or withhold that label using the source. The 3B learns to generate the accepted text with its own tokenizer and a LoRA on its frozen weights. This works across different vocabularies. The teacher's internal activations and NUMS cue verdicts are unnecessary for this first experiment. [Sequence-level distillation in translation](https://aclanthology.org/D16-1139/) · [MLX-LM LoRA and QLoRA](https://github.com/ml-explore/mlx-lm/blob/main/mlx_lm/LORA.md)

## What ran locally

The teacher was the [default GGUF](assisted-translation.md#translate-and-inspect). The student was the cached 4-bit MLX Llama 3.2 3B Instruct, revision `7f0dc925e0d0afb0322d96f9255cfddf2ba5636e`, with weight SHA-256 `d75e1ee0ea653cc5b76191ec934c7c0d568e94d4e47846619f1f4bc715b7b265`. The historical Form-trained 3B GGUF is a separate artifact. Its server rendered ChatML delimiters. The MLX student used its Llama chat template. A useful baseline must identify the actual student weights, tokenizer, prompt tokens and serving runtime.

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

## Engineering difficulty

| Work | Difficulty | Evidence and remaining work |
| --- | --- | --- |
| Fit a small adapter locally | Low for a plumbing trial | Earlier 3B experiments ran rank-8 query/value adapters on the final four layers. A short classification run updated 327,680 parameters and reported 2.74 GB peak memory. Measure memory and throughput again with full paragraphs at realistic lengths. [Earlier 3B experiments](local-learning.md#assess-an-adapter-against-its-parent) |
| Produce reliable teaching pairs | Moderate | The offline teacher and replay work. The live passage command starts a new server and hashes the 16.81 GB teacher twice per passage. For 1,000 one-passage calls that entails roughly 33.6 TB of logical hashing. For a corpus, reuse a pinned local teacher session with model identity checked at both ends and preserve a replayable exchange per source. Record training permission, direction, source family, teacher version, original proposal, review and final label. |
| Deploy the trained student through the GGUF route | Moderate | Pin the MLX parent and tokenizer. The installed MLX GGUF exporter omits the chat template. Fuse the trained adapter into the matching parent, convert with template preservation, then compare prompt tokens, termination and actual translations between MLX and the final quantized GGUF. Hash that single artifact through the existing translation receipt. |
| Demonstrate fidelity approaching the teacher | High | Translation admits multiple good wordings. Ambiguity, omissions and invented permissions can survive fluent-looking output. Report each language direction, disagreements, truncations and severe errors. Declare parity only for the measured population and margin. |

## First training and promotion experiment

1. Choose the initial directions and kinds of conversation. Split by source conversation or document family before labeling, keeping translations and near-paraphrases together. Reserve all twelve pilot and transfer passages for regression. Use newly authored or appropriately licensed sources with explicit permission for the training use.
2. Generate proposals with the pinned 27B translation policy. Keep private material under its owner's custody. Store the artifact and data terms alongside the provenance. For distribution, review the terms for the exact student and any derived adapter. [Teacher model license](https://huggingface.co/Qwen/Qwen3.8-27B/blob/main/LICENSE) · [Student model license](https://huggingface.co/meta-llama/Llama-3.2-3B-Instruct/blob/main/LICENSE.txt)
3. Freeze one modest rank-8 configuration, the parent, the accepted teaching pairs and the completion mask. Measure a short fit on representative lengths, then expand the corpus only if validation improves. Keep the student switchable and the 27B available.
4. Compare the unchanged student, student plus adapter, and teacher on fresh conversation families with identical direct translation instructions. Test NUMS-assisted selection separately. Have two independent cells grade anonymous outputs against the full source for omissions, reversals, speaker, modality, voice and usability. Before opening results, agree on a tolerable paired material-error difference and protected errors such as newly invented consent. Estimate uncertainty by conversation family and direction. An interval wider than the agreed margin leaves parity open. [Contextual human evaluation of translation](https://aclanthology.org/2021.tacl-1.87/)

The feasibility study used inference and scoring only. Training time for translation, the required corpus size, and a deployable adapter meeting a fidelity threshold are still unmeasured.
