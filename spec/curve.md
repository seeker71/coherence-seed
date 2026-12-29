# Shared secrets and signatures

`crypto/curve.ck` is a component package. It agrees on a secret with X25519, signs and checks with ECDSA on P-256,
checks ECDSA on P-384, and checks RSA signatures. It takes octets and answers octets, and takes its digests from
[`crypto/cipher.ck`](cipher.md), which is loaded before it.

| Function | What it answers |
| --- | --- |
| `crypto.x25519 (secret point)` | the shared secret of 32 octets, or `no` when it is all zero or a value is not 32 octets |
| `crypto.x25519-base ()` | the base point, 9; with it `crypto.x25519` gives the public key of a secret |
| `crypto.p256-public (secret)` | the public key: the octet 4, then x and y of 32 octets each; `no` for a secret out of range |
| `crypto.p256-shared (secret public)` | the shared secret of 32 octets, or `no` for a secret out of range or a key that is not on the curve |
| `crypto.p256-signed (secret digest)` | r and s, 32 octets each; `no` for a secret out of range or a digest under 32 octets |
| `crypto.p256-verified? (public digest signature)` | whether the signature holds |
| `crypto.p384-verified? (public digest signature)` | the same on P-384, with r and s of 48 octets each |
| `crypto.rsa-verified? (modulus exponent digest signature kind)` | whether the signature holds |
| `curve.ready ()` | asks for all compiled code ahead of the first request |

The values are leaves of octets, and `crypto.x25519` faults on a text. The kind of an RSA signature is
`pkcs1-sha256`, `pkcs1-sha384`, `pkcs1-sha512`, `pss-sha256`, `pss-sha384` or `pss-sha512`. The caller makes the
digest; a signature check never sees the message. Taking r and s out of their DER form is the caller's work too.

## What is refused

- **X25519:** a result of all zero, which is what a point of low order gives.
- **ECDSA:** r or s of zero or not below the order, a signature or key of another length, a compressed key, a
  coordinate not below the prime, a point off the curve, and a sum at infinity. A digest longer than the order
  counts with its leftmost octets. A digest shorter than 32 octets is refused.
- **RSA:** a modulus under 2048 or over 4096 bits or even, an exponent that is even, 1, or longer than four
  octets, a signature whose length is not the modulus's or whose number is not below it, and a digest whose length
  is not the kind's. For PKCS#1 v1.5 the whole padded text is built again and compared. For PSS the salt is as long
  as the digest and the mask is MGF1 with the same digest.

## How it runs

Numbers lie in one room as limbs of 28 bits, and every product is Montgomery's. The point formulas
are rows of data that one step follows, and the formulas for the NIST curves are the complete ones of Renes,
Costello and Batina, so no pair of points is a special case. The nonce of a signature is made from the secret and
the digest by RFC 6979 with HMAC-SHA-256.

Each step has up to three ways to run, and the first that takes it does the work:

| Way | What it is | Where it stands |
| --- | --- | --- |
| leaf | machine code written for the work, on words of 64 bits | `crypto/limbs.ck`, on arm64 and x86-64: the product, the power, a program of rows, the ladder and the sum of two multiples for numbers of 4 or 6 words (the ladder for 4), and clearing and copying whole words |
| code | the step's own recipe, compiled | any processor the compiler writes for |
| walked | the step's own recipe | everywhere |

RSA has moduli of 32 words and more, so its products run as code. A leaf is one list of steps for both processors;
the instructions that do each step are rows, one table for each processor. A leaf reads its numbers out of the room,
works in a room of its own behind it, writes the results back as limbs of 28 bits and clears its own room. All ways
leave the same numbers; only three registers that a step uses for itself may differ. A leaf hands the work back in
two cases. When an argument is not a number, a place does not lie before its own room as a whole, or a program is no
text of octets, it has written nothing at all. When a line of a program is not known, a limb has more than 28 bits,
a number is wider than the leaf's words, or the modulus has another size or two empty bits at its top, the numbers
are as they were and the leaf's own room is cleared.

Every number in the room lies below the modulus, but for one factor of a product, which may be any number that fits
into the words: a point or a digest is brought in that way. The caller has set the register `one` before a leaf
multiplies.

Code made once is kept in the user's cache for later processes. Code that stops midway leaves what it wrote in the
room. So the room is copied before a step that cannot start again, and put back before the walker takes that step.
The room as it stands after its modulus was set is kept for each curve, so that a call begins with a copy of it.

## What to know before relying on it

- **No one outside this project has reviewed it.** The published examples and the comparisons below hold; that is
  all that is known.
- **Its timing is not proven constant.** The ladder and the sum of points take the same steps for every secret,
  exchange and choose by arithmetic, and read every row of the table. In the leaves no place in memory depends on a
  number. A jump does in three cases: on the exponent of a power and on the top bits of the modulus, which are known
  to all, and on whether a number fits into the leaf's words, which every number here does. On one arm64 machine
  12,000 calls of X25519 for each of four secrets took the same number of instructions within 0.2%, as much as two
  runs with one secret differ, and 6,000 public keys on P-256 within 0.05%. That counts instructions on one
  processor and says nothing of the time each takes: the mode of arm64 that promises equal times is not set.
  Compiled code was not measured, and the walker makes no promise.
- **Secrets are wiped only in part.** The working room and its copy are written over with zero after a shared
  secret, a public key and a signature, and after a secret that is refused. The secret itself, the nonce and other
  leaves stay in the nodes of the process until it ends.
- **Checking takes public values.** It branches on them freely.

## How it is held

`ground/curve.ck` compares the package with examples of RFC 7748 and RFC 6979 and with RSA signatures made by
another library, one for each kind. It alters signatures, digests and keys, and gives the refused values above.
After each function that takes a secret, and after a secret or a point that is refused, it reads the working room
and its copy and finds only zeros. Then it runs the steps by leaves, as code, and on the walker after code that
wrote into the room and stopped, and compares all three with known points.

Each leaf runs beside the step it does on the moduli of its size: with drawn numbers, and with the modulus less one,
zero, one and all bits set placed on purpose, since a lost carry shows only there. Clearing and copying run beside
their steps too, with ranges that overlap. Each leaf first does what it takes, and is then given what it does not
take, one thing at a time; it has to hand that back with the numbers as they were and its own room empty. The program
also follows a mark from each number through the steps of each leaf, and answers every jump and every place in
memory that the mark reaches. It answers the names of the parts that do not hold. `make check-native` runs it on each
processor the host has.
