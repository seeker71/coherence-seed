# Interpreting

`make interpret` tells a text in another language, and `make interpret-sound` does it from a sound file. Both run on this
Mac's GPU, and the text and the sound stay on the machine.

```bash
make -s interpret SAYS='Good morning.' LANGUAGE=en TO=de
```

```bash
make -s interpret FILE=letter.txt LANGUAGE=id TO=de
```

```bash
make -s interpret-sound SOUND=talk.m4a LANGUAGE=de TO=en
```

The answer is JSON: `text` in the new language, `said` as it was given or heard, `from`, `to`, and `wall_ms` for the telling
alone. `LANGUAGE` is the language that is spoken or written, and English when it is not given. The codes and their names are
the rows of `interpret/languages.ck`. A code without a row is refused by name.

## The model

The weights are [Hy-MT3-1.8B](https://huggingface.co/tencent/Hy-MT3-1.8B) in its 4-bit GGUF, under Apache-2.0. They are 1.35 GB,
so they are fetched only when asked for, with `make interpret-pack`. `INTERPRET_MODEL` names another place for the file. A file
is used after its SHA-256 is the one in `interpret/packs.ck`.

## How it runs

| File | What it holds |
| --- | --- |
| `interpret/packs.ck` | the file, its digest and the places of its tensors |
| `interpret/plan.ck` | from those places to buffers and the ordered stages of one pass |
| `model/packed-metal.ck` | the readers of packed rows, shared with the [Qwen kernels](qwen.md) |
| `interpret/metal.ck` | the kernels |
| `interpret/tokens.ck` | text to tokens and back, over `model/bpe.ck` |
| `interpret/speak.ck` | a text to its passages, a passage to its answer |
| `interpret/run.ck` | one text to JSON |

The file is mapped as it lies, and the kernels read its 4, 6 and 8-bit codes in place. A pass takes up to eight tokens of the
prompt at once. After the prompt each pass writes its best token where the next pass reads it, so passes are chained on the GPU
and the processor reads their tokens together. The search takes the best token each time.

Each line is told on its own, and the space and line ends between lines stay as they are. A line longer than 1000 octets is
left after its last whole sentence, or between words when it has none, or between letters when it has neither. The parts do
not see each other, so a name or a pronoun that leans on an earlier line can be told differently.

When neither language is English the text goes through English. Told directly between two other languages, this model
changed who did something in several of the texts it was tried on. By way of English those came out right. What English does not
say is lost on that way: Indonesian *adik* is a younger brother or sister, and one of them is chosen.

## How it is known

`make interpret-check` runs the Mac's kernels against answers another engine, llama.cpp, gave over the same weights with the
same greedy search. They are kept in `ground/interpret.ck`: 42 texts as tokens, over many scripts, digits, marks and spaces,
and answers between English, German, Indonesian and Spanish. It compares every tensor place in the plan with the file's own table. It also holds
the edges: an empty text, only space, line ends of both kinds, long texts with and without sentences and spaces, a language
into itself, an unknown language, a passage longer than the model's memory, and a pair told by way of English. The Mac says a
German sentence, and the sound is told as its words are. The check needs a Mac with Apple silicon, the weights and the German
voice Anna.

The vocabulary has no carriage return, so the model never sees one. Between lines it is kept with the line end.

An answer can be fluent and still wrong. The check says that the kernels do what the model does, and the model makes
mistakes of its own, mostly in small words and rare compounds.

A phone does not run this yet. The kernels are written for Metal, and a phone with Android would need them for its own
GPU or processor, through Vulkan, OpenCL or ARM code. The tokens, the plan and the passages do not depend on Metal.
