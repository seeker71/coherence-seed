# Sanskrit and the local 3B embedding encoder

Words such as *aham* can be resolved against an attributed turn and their
readings retained before embedding. [Contextual Sanskrit recipes](sanskrit-recipes.md)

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

## Replay a passage through NUMS

Select the resident 3B Metal manifest and its GGUF. Form tokenizes the input, reads the final normalized state at each position, mean-pools the states and L2-normalizes the vector. The input of
`relay-embed` is a saved NUMS token sequence bound to that model, including
its embedded vocabulary. Run each command from the Seed checkout.

```sh
export RELAY_GGUF="$HOME/models/form-llama-vital-ground-q4_k_m.gguf"
export RESIDENT_MANIFEST="$HOME/Library/Caches/coherence-seed/55b5b95-resident-metal/single-bos/manifest-device-mask.ck"
printf '%s' 'रामः सीतायै फलं ददाति। सीता गृहं गच्छति।' |
  make -s relay-tokenize > passage.nums
make -s relay-embed < passage.nums > embedding.nums
make -s relay-embedding-vector RELAY_TOKENS="$PWD/passage.nums" \
  < embedding.nums > embedding.f32
```

The embedding record binds the token sequence, local encoder profile and checked
vector bytes. In the reference experiment, all 21 NUMS sequences above reproduced every byte of the ordinary
GGUF text-path embeddings across fresh workers. Treat retained token IDs as source
material: the tokenizer can recover wording from them.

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

## From a structured meaning directly to an embedding

A second experiment started with a stored NUMS record for **giver, recipient and
polarity**. The local GGUF supplied Sanskrit target vectors during training.
At prediction time the fitted encoder received only those three fields. It
can therefore predict a vector for a new combination without first generating
Sanskrit or reopening the model.

The event was giving one fruit. Sita, Gita, Radha, Mala, Tara and Uma had IDs
0 through 5. For each of the 30 ordered pairs of distinct participants, the
corpus contained both affirmation and negation. The 24 records pairing adjacent
IDs on the six-person ring were withheld in both directions. An ordinary
least-squares fit on the other 36 records used an intercept, six giver and six
recipient indicators, and a signed polarity. This produces a 14 × 3,072 matrix.
At inference, sum the selected rows with the signed polarity row, normalize
the vector to unit length, and emit little-endian Float32.

| Predicted Sanskrit target among 24 held-out meanings | Fit to giver-first wording | Fit to both word orders |
| --- | ---: | ---: |
| Giver first, `सीता गीतायै फलं ददाति।` | 24/24 | 24/24 |
| Recipient first, `गीतायै सीता फलं ददाति।` | 10/24 | 24/24 |
| Fruit first, `फलं सीता गीतायै ददाति।` | 24/24 | 24/24 |

Ignoring the distinction between giver and recipient during fitting gave 12/24
on giver-first retrieval. Moving the recipient first exposed the initial fit’s
sensitivity to order, even though the grammatical cases and meaning were preserved.
The second fit used one target per training meaning: the normalized mean of its
two word-order vectors. It restored 24/24 on the same recipient-first gallery.
The fruit-first gallery was frozen and embedded after both fits; it tested a new
word order for those same 24 meanings. Both fits distinguished positive from
negative in every gallery. These results cover one verb and object and six
familiar people.

Each fit was exported and replayed in a fresh process with the checkpoint,
training data and network inaccessible. An example held-out NUMS record produced
the same 12,288 output bytes as the fitting implementation. For the two-order
fit the matrix SHA-256 was
`ff87752fbabb3f361ed94ff455607ce0a395eab15615d007dd959b03aaf744a8`.
