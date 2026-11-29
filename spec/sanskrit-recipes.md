# Contextual Sanskrit words as NUMS recipes

A Sanskrit word can carry a recipe for finding its referent in the current
utterance. Two people can say *aham* and refer to different people. Seed
retains the original wording, the byte span, and every matching reading.
Each reading records the content identities of the lexical entry, its recipe
and the effective context, and either a typed value or the missing context slot.

| Sanskrit | Romanized example | What the recipe reads |
| --- | --- | --- |
| अहम्, अहं | aham, ahaṃ | The speaker |
| त्वम्, त्वं | tvam, tvaṃ | The addressee |
| अत्र | atra | The place of the utterance |
| अद्य | adya | Its local day |
| श्वः | śvaḥ | Its local day plus one |
| ह्यः | hyaḥ | Its local day minus one |

Speaker, addressee and place take caller-supplied wording. The local day is a
signed 64-bit day number in the caller’s calendar convention. Use `sa.absent`
for any unavailable slot. Checked offsets preserve missing days and fault on
overflow. First- and second-person entries cover standalone nominative singular
forms. [Sanskrit personal pronouns](https://learnsanskrit.org/start/nouns/pronouns/)

## Read a passage

From the checkout, using a private working directory for the outputs:

```sh
dir=$(mktemp -d)
printf '%s' '(sa.context "Mira" "Ravi" "garden" 100)' |
  ./ck text lens/to-canonical.ck lens/all.ck > "$dir/context.nums"
printf '%s' 'अहम् अत्र। श्वः।' |
  make -s sanskrit-turn SANSKRIT_CONTEXT="$dir/context.nums" > "$dir/turns.nums"
make -s sanskrit-read < "$dir/turns.nums" > "$dir/reading.nums"
./ck text lens/show-canonical.ck lens/all.ck < "$dir/reading.nums"
make -s sanskrit-gloss SANSKRIT_TURNS="$dir/turns.nums" \
  < "$dir/reading.nums" > "$dir/gloss.txt"
```

The substitution gloss is `Mira garden। 101।`. It exposes the selected referents.
Sanskrit verb agreement and idiomatic translation require a language renderer.
Before releasing the gloss, Seed replays the reading against the original turn
list. A changed speaker, reordered turn or altered reading requires a fresh
annotation. Unrecognized words and punctuation retain their original bytes.
Multiple readings remain visible; substitution requires agreement on the value
and its type.

The gloss can enter the existing local GGUF encoder through `make relay-tokenize`.
On the established 3B, changing only the speaker from Mira to Ravi changed the
3,072-coordinate vector. Changing only the unused addressee produced the
same 12,288 bytes. An embedding records the wording handed to the model. The
NUMS annotation supplies the trace of how that wording was chosen.
[Local embedding commands](sanskrit-embeddings.md#replay-a-passage-through-nums)

## Attribute a quotation

On day 100, a narrator says `ह्यः सीता अवदत्, “श्वः ग्रामं गमिष्यामि।”`
(“Yesterday Sita said, ‘Tomorrow I will go to the village.’”). The outer
“yesterday” resolves to 99. Within an unattributed quotation the reader retains
“tomorrow” and records `sa.missing sa.day`. To supply Sita’s day, partition the
original passage into contiguous turns and attribute the quotation content:

```text
(list
  (sa.turn (sa.context "narrator" sa.absent sa.absent 100) "ह्यः सीता अवदत्, “")
  (sa.turn (sa.context "Sita" sa.absent sa.absent 99) "श्वः ग्रामं गमिष्यामि।")
  (sa.turn (sa.context "narrator" sa.absent sa.absent 100) "”"))
```

Convert this form with `lens/to-canonical.ck` and supply it to `sanskrit-read`
as the turn list. Sita’s “tomorrow” now resolves to 100. The caller supplies
the turn boundaries, quotation marks and spacing, which lets the projected
segments rejoin exactly. Within one turn, ASCII double quotes, curly double
quotes and guillemets open an unassigned quotation scope. A matching closer
restores the outer scope. An unclosed quotation stays unassigned to the end
of that turn. Unmarked reported speech requires explicit segmentation.

## Add a word or a reading

An `sa.entry` holds a list of exact spellings and a NUMS expression. The
registry is ordinary data, and `sa.annotate-with registry source context`
also accepts an explicitly supplied registry. For example, tomorrow’s row
embeds a checked offset around a context lookup:

```text
(sa.entry (list "श्वः" "śvaḥ" "shvah" "shvaḥ")
  (r.call sa.offset (r.call sa.slot-value (r.parameter 0) sa.day) 1))
```

Another row may offer a different reading of the same form. The evaluator
checks the recipe’s operators, operand types, parameter and bounded expression
depth before running it. This version supports context lookup and composition
with signed day offsets. Source text supplies word occurrences; changing what
a recipe can compute requires changing the trusted evaluator.
[Lexical rows](../translation/sanskrit-registry.ck) · [Semantic package](../translation/sanskrit-recipes.ck)

To try a local extension without modifying the checkout, supply extra entries
when reading and replaying. This example gives *iha* (“here”) the same place
lookup as *atra*:

```sh
printf '%s' '(list (sa.entry (list "इह" "iha")
  (r.call sa.slot-value (r.parameter 0) sa.place)))' |
  ./ck text lens/to-canonical.ck lens/all.ck > "$dir/entries.nums"
export SANSKRIT_ENTRIES="$dir/entries.nums"
printf '%s' 'अहम् इह।' |
  make -s sanskrit-turn SANSKRIT_CONTEXT="$dir/context.nums" > "$dir/extra-turns.nums"
make -s sanskrit-read < "$dir/extra-turns.nums" > "$dir/extra-reading.nums"
make -s sanskrit-gloss SANSKRIT_TURNS="$dir/extra-turns.nums" < "$dir/extra-reading.nums"
```

The example yields `Mira garden।`. The commands validate the supplied rows
and append them to the installed registry. An unsupported recipe faults even
if its spelling never appears. Replay checks the readings actually used in
the passage; removing a matched entry causes a mismatch. Unset
`SANSKRIT_ENTRIES` to return to the installed registry.

The same context and extra entries can be passed to `make meaning-read` on an attributed NUMS utterance. The resulting semantic document carries the local recipes, their readings and the exact source. [Meaning and voice in NUMS](semantic-meaning.md)

The scanner compares exact UTF-8 forms and keeps half-open byte offsets. An
internal apostrophe or hyphen and a combining mark can belong to the word,
so a registered spelling inside a larger word or compound stays untouched.
The current reader leaves inflectional analysis, sandhi expansion and spelling
normalization open. In seven independently prepared paragraphs it recognized
the quoted “tomorrow” in three and recorded its missing day. The other four
had no registered occurrence. All seven glosses preserved the source bytes.

The boundary table uses Unicode 17.0.0 general categories P, S, Z, Cc and Cf,
excluding Pc and the two join controls U+200C and U+200D. It stores 256-code-point
pages as 32-byte, least-significant-bit-first bitmaps, deduplicated in first-use
order. [Unicode Character Database](https://www.unicode.org/Public/17.0.0/ucd/) · [Unicode license](licenses/Unicode-3.0.txt)
