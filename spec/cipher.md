# Digests, keys, sealed text and random octets

`crypto/cipher.ck` is a component package. It takes octets and answers octets, and calls no library beyond the
operating system's. The sign-in to PostgreSQL in [`network/wire.ck`](network.md) and TLS in
[`network/tls.ck`](network.md) use it.

| Function | What it answers |
| --- | --- |
| `crypto.sha256`, `crypto.sha384`, `crypto.sha512` `(bytes)` | the digest |
| `crypto.hmac (size key data)` | HMAC; the size 32 is SHA-256, 48 is SHA-384, 64 is SHA-512 |
| `crypto.extracted (size salt key)` | the first step of HKDF |
| `crypto.expanded (size key info length)` | the second step of HKDF |
| `crypto.stretched (secret salt rounds length)` | PBKDF2 with HMAC-SHA-256 |
| `crypto.sealed (key nonce extra plain)` | ChaCha20-Poly1305: the encrypted text, then its tag of 16 octets |
| `crypto.opened (key nonce extra sealed)` | the plain text, or `no` when anything differs from what was sealed |
| `crypto.gcm-sealed (key nonce extra plain)` | AES-GCM with a key of 16, 24 or 32 octets and a nonce of 12: the encrypted text, then its tag of 16 octets |
| `crypto.gcm-opened (key nonce extra sealed)` | the plain text, or `no` when anything differs from what was sealed |
| `crypto.swift? ()` | whether AES-GCM runs on this processor's own instructions |
| `crypto.random (length)` | octets from the operating system's `getentropy` |
| `crypto.cut (octets from upto)` | the octets from one place up to another; a place outside is a fault |
| `crypto.same? (a b)` | whether two runs of octets are the same; it looks at every one |
| `crypto.ready ()` | asks for all compiled code ahead of the first request |

A key or a nonce of the wrong length, no rounds, or a length HKDF cannot give is a fault. A tag that does not fit is an
answer, `no`, and nothing is decrypted before the tag has held.

## How it runs

SHA-256 of a whole text is the operation `id`, which every start holds as code. The other work is done by a few
recipes, which `crypto.entries` names. The cipher, curve and processor-specific routines first check the
local code cache, then the host's archive in `ice/cipher.ck` or `ice/cipher-x86.ck`. The archive uses the
same input keys and code digests as the local cache. An absent or mismatched entry falls through to
compilation and the result can be kept locally. Where no compiler is at hand, or the code gives no
answer, the walker runs the same recipe.

`make cipher-ice` rebuilds the archives for the processors available here. `ice/ciphers.ck` emits the
processor instructions without executing them. Runtime selection still checks them before use.
The native comparison rebuilds each archive in isolation and compares it with the stored nodes.

Code that stops midway leaves what it wrote in the rooms, so each of the recipes sets its own beginning.

A text joins the key stream and its tag in one room of the region, which is taken once for each size and used again.

### AES-GCM, two ways

AES is usually written with a table that the secret is looked up in, and what the lookup leaves in the processor's cache
can show the secret to others on the machine. There is no such table here.

- **As a recipe.** AES is bit-sliced: each word holds one bit of many octets, and the S-box is a circuit of `and` and
  `xor` over four blocks at once. The product behind the tag is made of ordinary multiplications of words with
  holes in them, so that no carry reaches a bit that is read. The walker and the compiled code run this.
- **By the processor's own instructions**, where it has them: AES and the product without carries on ARM64
  (`form/gcm.aarch64.ck`) and on x86-64 (`form/gcm.x86-64.ck`). They take the place of two recipes, the key
  stream and the tag. The key is spread by the recipe on every processor.

The first use in a process seals a published example with the instructions. Where the processor lacks them, that
trial faults and is caught; where the answer is not the published one, they are left aside too. The recipes then do the work.

On the Apple processor here, sealing a full record of TLS (16 KiB) with the instructions took about a quarter of the time of
ChaCha20-Poly1305. Without them AES took longer than ChaCha20, by a third with a key of 16 octets and more with 32.

`crypto.random` is a host call, so it runs outside any choice: inside `all`, `outcome` or a `choice` it faults
`irreversible`, since what the system did cannot be put back. Bind its answer in a `let` first.

## What to know before relying on it

- **No one outside this project has reviewed it.** The published examples and the comparisons below hold; that is all
  that is known.
- **Its timing is not proven constant.** The recipes branch on lengths and not on secrets as they are written, and none reads a place that a secret chose.
  Nobody has measured the compiled code for it, and the walker makes no promise.
- **Secrets are not wiped.** A key and a plain text stay in the rooms of the process and in its nodes until they are written
  over or the process ends. A process that lets its region be read shows them to whoever may read it.
- **A nonce is the caller's.** Sealing two texts with one key and one nonce gives both away; with AES-GCM
  it also lets others make tags that hold.
- **Windows has no `crypto.random`.** The random octets are asked of macOS and Linux only, and the Linux way has not run yet.

## How it is held

`ground/cipher.ck` compares the package with the published examples of FIPS 180-4, RFC 4231, RFC 5869, RFC 7677,
PBKDF2-HMAC-SHA-256 and RFC 8439, and with the published test cases of GCM (SP 800-38D) for keys of 16, 24 and 32 octets
with a nonce of 12. It runs message lengths on both sides of each block's edge as code and on the
walker and compares them, and SHA-256 with `form/sha256.ck` too. It seals texts chosen so that the total
behind the tag ends just below, at and just above Poly1305's modulus, where random texts never bring it. It alters every octet of a sealed text, a key, a nonce
and the extra data, and cuts the text at every length: each is refused. It disturbs a digest's desk as code that
stopped midway would, and the walker still gives the right answer. It seals with AES-GCM on the walker, with the
compiled recipes and with the processor's instructions, texts and extra data from none to several blocks, and the three agree. Instructions that do nothing, or that the processor does
not know, are left aside. It answers the names of the parts that do
not hold. `make check-native` runs it on each processor the host has, so on an Apple machine also as x86-64
through Rosetta.
