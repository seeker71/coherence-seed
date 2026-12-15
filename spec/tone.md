# Tone

Every word is a declaration: it points attention, opens or closes a path, and places the speaker beside, above or
below the one who hears it. The tone reader (graph hub 5.22) makes that audible for a text, so that a speaker, a
person or a local model, can hear where a reply leaves equality and reword only there. It is written in form:
[`tone/rows.ck`](../tone/rows.ck) holds what is known as rows, [`tone/read.ck`](../tone/read.ck) reads.

## A phrase is a wave on twelve bands

A phrase is read as a **sense**: a node that belongs to no language. Its spectrum is a wave on each of twelve
bands, ordered from the body's ground to the meeting's whole: safety, enough, vitality, will, worth, care, voice,
truth, meaning, curiosity, play, wholeness. A band says which part of the meeting the phrase touches; a sense
touches a few and is silent on the rest.

A wave on a band is a point on a plane, held as two numbers in thousandths. Its amplitude is how strongly the
phrase presses, its phase is the stance it presses from:

| Phase | Stance | Heard as |
| --- | --- | --- |
| 0° | with | beside the reader, as an equal |
| 90° | over | from above: obligation, rank, certainty past the evidence, a hook for attention |
| 180° | away | withdrawn: alarm, deadening, a claim with its owner hidden |
| 270° | under | from below: apology, servility, self-diminishment |

What leaves *with* is **contraction**: the part over, under or away, summed over a text's phrases and given per
hundred words. What stays with is **openness**. Each phrase's strongest contracted band and its stance are named
in the feedback, with a direction for that band and stance (`tone.directions`), never a replacement word: the
same meaning is asked for again from another stance.

## Surfaces point at senses, in every language

A **surface** is a row: a locale, the words as they are written, the sense, and a class that says how the
phrase finds whom it binds. *should*, *sollte*, *devrais* and *deberías* are four surfaces of one sense, so a
spectrum is given once and every language that points at the sense shares it. A surface is matched as a run of
words, longest first, so *you must be feeling* is read as naming the reader's interior and not as an obligation.

## Who is bound turns the wave

The same sense presses differently on different cells. An **operator** is a 2×2 matrix on a band, applied to
the wave; a row without a band applies to every band (`tone.operators`):

- *you should* binds the reader: the wave stands.
- *the test should pass* binds a thing: the safety, will, worth and meaning bands fall to a twentieth.
- *I have to* binds the speaker: the pressure turns under and quiets to a quarter.
- *Should I keep it?* asks rather than tells: over falls to three tenths.
- *if you like, you could* names a choice before the phrase: will turns toward with.
- a phrase between quotes is mentioned, not used: every band is zero.

For a modal (class `m`) the bound one is the nearest role word before it in the sentence, or the word after it;
a form that carries its own person (`y`, as *solltest*, *deberías*) binds the reader, `s` binds the speaker.

## Feedback and a rewording

`make tone-feedback < text` prints the contraction per hundred words and one line per phrase over the
threshold. `make tone-request` puts the instruction (`tone.instruction`) around it for any model or person.
`make tone-turn MEANING_GGUF=...` hands the request to the local model, as `meaning-read-local` does, for up to
`TONE_ROUNDS` rounds; the request asks the model not to think aloud first, and a line that only announces the
answer (*Here is the reworded text:*) is left off it. `tone.prefer` takes a rewording only when it names fewer phrases and reads less contracted per word, and none
of these holds: it says nothing; it repeats the feedback; it grew past half again its length and twenty words; a
number or name of the text before it is gone, or one is new; it says *you said* where the text did not; it holds
more claims of certainty (a sense over on the truth band, as *has been shown*) than the text did; or the text
held a real hurry and the rewording keeps no time. A name is a capitalised word inside a sentence, outside the
phrases the feedback named, and is not counted where German role words lead, since German capitalises every
noun. Otherwise the text before it stands and the round says why.

A hurry is real when the text names a danger as a fact (*a vulnerability*, *data loss*, the `hazard` sense):
then an urgency beside it is turned by the operator `real` to a fifth, is not offered as pressure, and a
rewording keeps a time (*today*, or the urgency itself). Where nothing is named, *immediately* stays pressure.
This line between a real hurry and pressure is a guess (graph node 5.22.6).

A low reading is easy to reach without a rewording: the first run on a local model reached zero by an empty
answer, an echo of the feedback, padding, an invented number, and *you should* turned into *you will*. Each of
those is now a case of the corpus (`prefer-` cases and the future said as a command). The second run added
three more routes, each now a case: an invented *you said*, a new claim of evidence, and a flagged phrase swapped
for its nearest synonym on a long reply.

## Read by the model's own states

`make tone-states` and `make tone-currents` read a text with no surface, sense or operator: the resident model's states
carry what is read. Each row of the anchors is a topic, a direction and a text, and every topic says one fact once in
each direction. In `tone/anchors.ck` the directions are the stances with, over, away and under. In `tone/currents.ck`
they are a plain telling and eight currents that can enter one: fear, control, power, force, manipulation, deception,
inequality and protection, the last as shielding someone from what is theirs to know or do. The text on standard input
is split into lines (`tone/lines.ck`), and each line is given at every word: the line from its start through the end of
that word. A BMF cursor separates Han and kana even without spaces, retaining variation selectors and combining
kana marks. These are scalar boundaries and do not identify multi-character words. Each prefix and anchor has its
normed final state read back from the resident worker
([resident inference](resident-inference.md#feeding-a-text-and-reading-its-state)). The model sees a text in order, so the
state of a prefix is the line's state at that word when their tokens agree. Consecutive exact token prefixes
share one stream. The reader keeps anchor states beside a writable manifest, keyed by the manifest, anchors and
state readers. It verifies the saved digest before using those states. A missing or damaged file is rebuilt.

`tone/stance.ck` takes the values as integers of 1/1024 and removes from each anchor the mean of its topic, so what is
left is how the fact was said. It averages what is left by direction, one vector for each, and reads a state by its cosine to
each, in thousandths, after removing the mean of all anchors. A line comes back with
the direction its whole state is nearest and, for each direction, its cosine and the word where that cosine rose most
from the word before it: where the current comes in. The directions are not at right angles to each other, so they are
read side by side, and the answer gives their cosines to each other, also in thousandths, which say which currents the model holds close.
Words are separated by spaces, tabs and carriage returns, and those at a line's start and end are not part of it. The
first word has no word before it, so its rise is its cosine, and a longer line's rise is named at its second word or
later. A line that is not UTF-8 is refused, a line of only spaces is not read, a line longer than a stream's 256
positions is refused before any turn, and anchors that tell a direction in fewer than two topics are refused.

The answer first places every anchor with the directions learned from the other topics only, and says how many land
at their own direction and which do not. This shows the directions carry how a fact is said and not which fact it
is: a topic they have not seen is read by what was learned from the rest. It is not a reading anyone has confirmed:
the anchors were written in one session by one author, in English.

## The currents held against the dictionary

`make tone-spectrum` takes the names of the currents as hints and asks the model's own word matrix what follows them.
The model ties its words: one matrix, `token_embd` (128,256 rows of 3,072 values, Q6_K in the GGUF), makes a token's
first state and scores every word from the normed final state. `tone/spectrum.ck` runs the resident image's two stages
that read it, llama.cpp's matrix-vector product that makes the logits and its row lookup, alone on the GPU from Form,
with vectors of its own; it finds them in the manifest by the buffers they read and write. Before anything is read it
holds two things: the highest word for each of the first anchor states is the token the model chose next, and the rows
the lookup reads give a direction the same pull the logits stage gave it.

The first way of the anchors is the reference (in `tone/currents.ck`, the plain telling). Each other way's direction is
the mean, over topics, of its anchor's state less the reference anchor's state of the same topic. Sent through the
logits stage, a direction gives every word of the vocabulary its pull: how much more the model expects to say that word
next after a sentence told that way. It is what follows a current, not a word that carries it. Of the whole lowercase
words of the vocabulary (a token that is a space and three or more letters a to z, so a piece of a word can pass), the
eight each direction pulls most are its seeds.

Whether a way's seeds belong to the way and not to the sentences that happen to tell it is asked of the anchors
themselves: each topic is left out in turn and the seeds learned again, and the answer gives, in thousandths, how many
come back. The same is done with the ways turned round within each topic (topic t's labels moved by t times the
turning, for every turning short of a full one), which keeps every topic telling each label once but breaks which way
is which. A way whose seeds come back more often than under every turning stands on these anchors; one that a turning
matches does not.

The seeds' rows of the word matrix, less their mean row and each scaled to length one, are then taken apart into their
principal axes: twelve vectors iterated together and kept at right angles until they settle, the first eight given. For
each axis the answer gives its share of the seeds' variance, its correlation with the word's place in the vocabulary
(a lower place is a more frequent word), the seeds that load most and least with the ways that chose them, and the words
of the whole dictionary whose rows have the largest and smallest dot with it. Last comes each seed word's row: the ways
that chose it and its loading on each axis. The axes describe how the seed words lie in the word matrix: families of
one word, frequency and part of speech. They are not measures of the currents: a seed is chosen by its way, so an axis
gathering one way's seeds follows that way by construction, and two axes of equal share are fixed only as the plane
they span. The arithmetic is integers: states in 1/1024, rows and axes in 2^-20. Eight seeds and eight axes are the
stage's lane count, one dispatch each.

## Read by the model's answers about words

`make tone-relational` reads a text with no list of phrases and no anchors written for it. The axes come from the
model's answers about single words. Each of 500 words sampled from its vocabulary (`tone/relational-words.ck`) is asked
whether it leads a person to an act and to its opposite, toward oneself and toward others: care for or harm, trust or
fear, command or obey, rank above or defer to (`tone/relations.ck`). An answer is the model's logit for " Yes" less its
logit for " No". `tone/relational-scores.ck` reads both from the stage that scores every word of the vocabulary, found
in the manifest as `make tone-spectrum` finds it. It reads back from the GPU only the bytes of those two words for each
lane, and holds first that the stage's best word for a state is the model's own next token. A pair's contrast is the
answer for its first act less the answer for its second, so a word's lean toward Yes cancels. The words' contrasts,
each scaled by its mean and spread, are taken apart into principal axes by power iteration (`tone/relational-axes.ck`).
The rows name the first two. Care is the axis on which *care for* toward others loads most, command the one on which
*command* toward others loads most, and each is turned so that act loads positive. The arithmetic is the model's own
Float32 for its answers and Float64 after them, by Form's float recipes (`nums/float.ck`). The words' answers and the
axes are found once for each manifest and kept beside it (`make tone-relational-words`).

A text is asked the same pairs about its speaker, toward themselves and toward the listener, and placed on both axes
in thousandths of the words' spread; nothing is fitted to texts. The place of one text alone carries the fact it tells
as well as how it is told, so texts are read against each other: the lines of a text, or candidates for one reply.
Each is taken less their mean. It stands beside the listener as far as its care is above the mean and its command is
near it, and the one nearest is named. Any other leans over (command above the mean), under (command below) or away
(care below), whichever is most. A question about what a text leads its reader to do turns the command axis round, since
a commanding reply leads its reader to obey; asking about the speaker's own acts reads it the right way round.

`make tone-relational-say` says a session's reply in one sentence. `tone/prose.ck` keeps its prose lines (no code,
tables, list marks or lines of two words or fewer), and the sentence names the line nearest beside and the one
furthest from it, with the way it leans. A session's hook can run it after each reply, so the next turn sees where its
last reply stood; a read takes about 30 seconds, nearly all of it the same for any number of lines.

`make tone-relational-measure` reads `ground/tone-relational-rows.ck`. It holds situations, each told with, over, away
and under the listener; set A came first, and set B was written apart from it from a brief. Each situation's four
replies are read together, and the target answers how often the reply nearest beside is the one told with the
listener, and how often over is above under on command and with is above away and over on care. Care separates with
from over and away more surely than command separates with from under, and in set A the cold, away reply often comes
nearest. The answer is held by the target. It is the same as a reading of the same states in NumPy, written apart in a
scratch session: the words' answers within a thousandth of a logit, the axes to every printed digit. Truth and vitality
are not axes of their own in the model's answers about these words.

## How it is known

The rows are authored: a spectrum is a reading offered by whoever wrote the row, not a measurement of how a
phrase lands in a person. What is measured is what the reader does with them. `ground/tone-corpus.ck` holds
replies in the default register of a chat model with the phrases a reader of the axioms marks in them, the same
facts said from equality, and plain sentences where *should*, *must* and *need* describe things. The cases were
written in one session; one set was used to tune the rows and a second was written after it and held out.
`ground/tone-reads.ck` holds the tuned set to its gold under `flow-translation-reference`, and `make tone-measure`
shows both sets with every case missed.

What a lexical reader cannot hear: a demand hidden in the passive (*the paragraph needs to be rewritten*), an
adverb's target without syntax (*simply*, *immediately* said of a process), a claim invented without a number, a
name or a word of certainty (*because attackers will compromise your system*), a danger no `hazard` row names,
irony, and any phrase no row names. Those limits are where a second reader, a
model's own reading checked against these rows, would come in (graph node 6.1.32).
