# Hearing

`make hear` turns a sound file into text on this Mac's GPU. The sound stays on the machine.

```bash
make -s hear SOUND=talk.m4a LANGUAGE=de
```

The answer is JSON: `text`, `language`, `audio_ms`, `wall_ms` for the listening alone, and `words`, each with
`start_ms` and `end_ms`. Any file macOS can play is taken. A copy at 16000 samples a second stays in `.ck-hearing`
until the next sound takes its place.

## The model

The weights are the language packs of [TinyASR](https://github.com/dkaraush/tinyasr), under Apache-2.0. A pack is fetched
once from [its model page](https://huggingface.co/TelegramMessenger/TinyASR) when a language first needs it. It takes its
name in the cache after its SHA-256 is the one in `hearing/packs.ck`, whose rows also say which languages each pack speaks.
The rows are the packs with a Zipformer encoder. The packs with a Zapformer encoder are another network, and the plan
refuses one by saying so.

## How it runs

| File | What it holds |
| --- | --- |
| `hearing/pack.ck` | the reader of a TZF pack and of a WAV file |
| `hearing/plan.ck` | from a pack's own settings to buffers and the ordered stages of one batch |
| `hearing/metal.ck` | the kernels |
| `hearing/listen.ck` | windows of sound to tokens, tokens to words |
| `hearing/run.ck` | one sound to JSON |

A pack is mapped as it lies in its file, and the kernels read its int4 and int8 codes in place. One batch goes from samples
to tokens: 80 mel bands every 10 ms, a convolutional front, six encoder stacks at their own rates, and a greedy search. The
search runs on the GPU too, so nothing returns to the processor between a sound and its tokens. A pack with durations says
how far each token moves in time. An older pack stays on a frame until it answers blank. The same kernel serves both.

A batch takes 20 seconds. A longer sound is heard in windows. A window is left after its last whole sentence, or at its
longest pause when it has none, and the next begins there. When a window has neither, the next begins where it ended.
The model writes a word about 320 ms after its sound, and the times given have that taken off.

## How it is known

`make hearing-check` has the Mac speak a text longer than one window. The words heard are the words spoken, and their times go
forward and stay inside the sound. The same program makes a small pack and small sound files by hand and holds the edges: each
packing, what a language may write, refusals, words, and where a window is left. It needs a Mac with Apple silicon and the
English voice Samantha, and fetches the English pack the first time.

The kernels were also held against the original program, over the tensors of its encoder. The mel features agree to a few parts
in a million. Every encoder stack compared is within two parts in a hundred, because the original rounds its activations to int8
and these kernels do not. Where two characters score almost alike, that rounding can choose the other one.

The original searches four paths by default, and this search follows one. Voice detection, paragraphs, spoken language detection and
live partial text are parts of TinyASR that are not in this flow.
