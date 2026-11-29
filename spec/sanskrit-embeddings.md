# Sanskrit and the local 3B embedding encoder

The experiment asks two questions. Can a saved NUMS input reproduce the established
local model’s embedding of a passage? Does that vector identify a translation among
nearby alternatives, including a reversal of who gives a fruit to whom?

## Inputs

The first four English and romanized Sanskrit wordings come directly from the
[old kernel’s locale baseline](https://github.com/seeker71/coherence-kernel/blob/281df0a1cf86b61c7e3b675d8f5fe2c301285286/learn/sanskrit-locale-baseline.fk).
The baseline pairs “peace for every world” with a wish for the happiness of all worlds.
It also supplies the closer neighbour “may all be happy.” These are the source’s proposed
alignments. The Devanagari renderings and three two-sentence paragraphs were prepared for
this experiment and await independent Sanskrit-language review.

| Input | English | Romanized Sanskrit | Devanagari |
| --- | --- | --- | --- |
| 301 | may all be happy | sarve bhavantu sukhinah | सर्वे भवन्तु सुखिनः |
| 302 | truth alone triumphs | satyam eva jayate | सत्यमेव जयते |
| 303 | i am | aham asmi | अहम् अस्मि |
| 304 | peace for every world | lokah samastah sukhino bhavantu | लोकाः समस्ताः सुखिनो भवन्तु |
| give | Rama gives Sita a fruit. Sita goes home. | rāmaḥ sītāyai phalaṃ dadāti. sītā gṛhaṃ gacchati. | रामः सीतायै फलं ददाति। सीता गृहं गच्छति। |
| refuse | Rama does not give Sita a fruit. Sita goes home. | rāmaḥ sītāyai phalaṃ na dadāti. sītā gṛhaṃ gacchati. | रामः सीतायै फलं न ददाति। सीता गृहं गच्छति। |
| swap | Sita gives Rama a fruit. Sita goes home. | sītā rāmāya phalaṃ dadāti. sītā gṛhaṃ gacchati. | सीता रामाय फलं ददाति। सीता गृहं गच्छति। |

The inputs, matching rule and treatment of ties were fixed before inference. Each model
request received only the wording or its token IDs. The row identifiers above were
reserved for scoring. All results use the local 28-layer Llama 3.2 3B
`form-llama-vital-ground-q4_k_m.gguf`, SHA-256
`dba8d50e3c63bde16cd918bb4de8e7cde6c5a2dae9a8360bd14480e71d8d7fa4`.
The reference ran llama.cpp build 11669 (`620d2225c`) with mean pooling, the
checkpoint’s default attention, one slot, and a 2,048-token context. Each request
contained one passage. Tokenization included the model’s beginning-of-sequence token.
The embedding endpoint returned 3,072 little-endian Float32 components per passage.

## Nearest translation among seven candidates

Each query competed against all seven wordings in the target language or script.
The score was cosine similarity. A tied maximum counted as undecided.

| Query → candidate set | Correct first choices |
| --- | ---: |
| English → Romanized | 1/7 |
| Romanized → English | 1/7 |
| English → Devanagari | 3/7 |
| Devanagari → English | 2/7 |
| Romanized → Devanagari | 6/7 |
| Devanagari → Romanized | 4/7 |

Every English query picked *aham asmi* when the candidates were romanized Sanskrit.
Across scripts the match was stronger. Still, the Devanagari affirmative giving passage
was closer to the English **negation** (0.34317) than to the faithful affirmative
(0.33662). The wordings, model, pooling and seven candidates define this observation.
A nearest neighbour by itself cannot authorize a meaning, an action or a translation.
