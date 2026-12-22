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

Every modulus uses the same arithmetic: Montgomery products of limbs of 28 bits in one room. The point formulas
are rows of data that one step follows, and the formulas for the NIST curves are the complete ones of Renes,
Costello and Batina, so no pair of points is a special case. The nonce of a signature is made from the secret and
the digest by RFC 6979 with HMAC-SHA-256.

The first call asks for the steps as code. Code compiled once is kept in the user's cache for later processes.
Where there is no compiler the walker runs the same steps and gives the same answer, only slowly.
Code that stops midway leaves what it wrote in the room. So the room is copied before a step that cannot
start again, and put back before the walker takes that step.

## What to know before relying on it

- **No one outside this project has reviewed it.** The published examples and the comparisons below hold; that is
  all that is known.
- **Its timing is not proven constant.** The ladder and the sum of points take the same steps for every secret,
  exchange and choose by arithmetic, and read every row of the table. Nobody has measured the compiled code for it,
  and the walker makes no promise.
- **Secrets are wiped only in part.** The working room and its copy are written over with zero after a shared secret, a
  public key and a signature, and after a secret that is refused. The secret itself, the nonce and other leaves stay in the nodes of the process until it ends.
- **Checking takes public values.** It branches on them freely.

## How it is held

`ground/curve.ck` compares the package with examples of RFC 7748 and RFC 6979 and with RSA signatures made by
another library, one for each kind. It alters signatures, digests and keys, and gives the refused values above.
It reads the working room after a refused secret and finds it empty.
Then it runs the steps as code, and on the walker after code that wrote into the room and stopped, and compares
both with known points. It answers the names of the parts
that do not hold. `make check-native` runs it on each processor the host has.
