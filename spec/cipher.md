# Digests, keys, sealed text and random octets

`crypto/cipher.ck` is a component package. It takes octets and answers octets, and calls no library beyond the
operating system's. The sign-in to PostgreSQL in [`network/wire.ck`](network.md) uses it.

| Function | What it answers |
| --- | --- |
| `crypto.sha256`, `crypto.sha384`, `crypto.sha512` `(bytes)` | the digest |
| `crypto.hmac (size key data)` | HMAC; the size 32 is SHA-256, 48 is SHA-384, 64 is SHA-512 |
| `crypto.extracted (size salt key)` | the first step of HKDF |
| `crypto.expanded (size key info length)` | the second step of HKDF |
| `crypto.stretched (secret salt rounds length)` | PBKDF2 with HMAC-SHA-256 |
| `crypto.sealed (key nonce extra plain)` | ChaCha20-Poly1305: the encrypted text, then its tag of 16 octets |
| `crypto.opened (key nonce extra sealed)` | the plain text, or `no` when anything differs from what was sealed |
| `crypto.random (length)` | octets from the operating system's `getentropy` |
| `crypto.cut (octets from upto)` | the octets from one place up to another; a place outside is a fault |
| `crypto.same? (a b)` | whether two runs of octets are the same; it looks at every one |
| `crypto.ready ()` | asks for all compiled code ahead of the first request |

A key of the wrong length, no rounds, or a length HKDF cannot give is a fault. A tag that does not fit is an
answer, `no`, and nothing is decrypted before the tag has held.

## How it runs

SHA-256 of a whole text is the operation `id`, which every start holds as code. The other work has six
recipes: a message taken into a digest, the rounds of PBKDF2, the key stream, the tag, a copy of octets, and the size
of a text without the zeros at its end. The first call compiles the recipe it needs, and the code is kept in the user's cache for later processes. Where no compiler
is at hand, or the code gives no answer, the walker runs the same recipe and answers the same, only slowly.
Code that stops midway leaves what it wrote in the rooms, so each of the recipes sets its own beginning.

A text joins the key stream and its tag in one room of the region, which is taken once for each size and used again.

`crypto.random` is a host call, so it runs outside any choice: inside `all`, `outcome` or a `choice` it faults
`irreversible`, since what the system did cannot be put back. Bind its answer in a `let` first.

## What to know before relying on it

- **No one outside this project has reviewed it.** The published examples and the comparisons below hold; that is all
  that is known.
- **Its timing is not proven constant.** The recipes branch on lengths and not on secrets as they are written.
  Nobody has measured the compiled code for it, and the walker makes no promise.
- **Secrets are not wiped.** A key and a plain text stay in the rooms of the process and in its nodes until they are written
  over or the process ends. A process that lets its region be read shows them to whoever may read it.
- **A nonce is the caller's.** Sealing two texts with one key and one nonce gives both away.
- **Windows has no `crypto.random`.** The random octets are asked of macOS and Linux only, and the Linux way has not run yet.

## How it is held

`ground/cipher.ck` compares the package with the published examples of FIPS 180-4, RFC 4231, RFC 5869, RFC 7677,
PBKDF2-HMAC-SHA-256 and RFC 8439. It runs message lengths on both sides of each block's edge as code and on the
walker and compares them, and SHA-256 with `form/sha256.ck` too. It seals texts chosen so that the total
behind the tag ends just below, at and just above Poly1305's modulus, where random texts never bring it. It alters every octet of a sealed text, a key, a nonce
and the extra data, and cuts the text at every length: each is refused. It disturbs a digest's desk as code that
stopped midway would, and the walker still gives the right answer. It answers the names of the parts that do
not hold. `make check-native` runs it on each processor the host has, so on an Apple machine also as x86-64
through Rosetta.
