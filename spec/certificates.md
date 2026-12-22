# Certificates

[`crypto/certificate.ck`](../crypto/certificate.ck) reads X.509 certificates, judges a chain of them for a host, and
writes a certificate that signs itself. It is one component package. Digests, random octets and signatures come from
`crypto/cipher.ck` and `crypto/curve.ck`, base64 from `translation/base64.ck`.

| Call | Answer |
| --- | --- |
| `(x509.read der)` | an `x509.certificate`, or `no` |
| `(x509.trusted? chain roots host now)` | `yes`, or a text that says why not |
| `(x509.trusted-issuer? chain roots now)` | the same without looking at a name: who signed, and when |
| `(x509.verified? key words data signature)` | whether an `x509.key` signed the octets, by a way named in `x509.schemes`, such as `ecdsa-sha256` or `pss-sha256` |
| `(x509.pair-in der size)`, `(x509.pair-written pair)` | an ECDSA signature from DER to `r\|s` of that size each, or `no`; and back to DER |
| `(x509.in-pem text label)`, `(x509.pem label der)` | the DER of each block with that label, or `no` when one is damaged; and a block as text |
| `(x509.key-in der)`, `(x509.key-pem secret)` | the 32 octets of a P-256 secret from SEC1 or PKCS#8, or `no`; and the secret as PEM |
| `(x509.self-signed secret names from until)` | the DER of a new certificate, or `no` |

A chain is a list of DER with the leaf first. The rest may come in any order and may hold certificates that do not belong.
Roots are a list of DER. Times are seconds since 1970.

## The reader

A length is definite and as short as it can be. Each length is checked against the room left before anything is read, nothing
may follow the value, and values are nested 16 levels at most. Integers, bits, yes-or-no values and identifiers are
checked for the one form DER gives them, in the certificate and in the extensions that are understood. A certificate is 65,535
octets at most. An extension may stand once, and a certificate holds 64 of them at most, since each is held against
the others. Whatever breaks these rules answers `no`.

Three things are read more widely than DER asks: a value that says what its absence would say, such as an authority of
`FALSE`, is taken; a set is not checked for its order; and the letters of a text are not checked.

## Trust

A leaf is trusted when its time holds, one of its names covers the host, it is for servers, its key may sign, and signatures
lead from it to one of the roots. Every authority on the way has to be in its time, say that it is one, be allowed to sign
certificates, and allow as many authorities below it as there are. A certificate that is itself among the roots, by its
subject and its key, is trusted without another above it, when it is that very one or signed by that key.

- Two names are the same when their octets are.
- A host is looked for in the certificate's alternative names and never in its common name. A star stands for one whole label
  at the left, with two labels or more after it. An IPv4 address is met by an address only.
- A list of purposes has to name servers. One that says any purpose is not taken for that.
- A critical extension that is not understood refuses the certificate. So do limits on names, critical or not.
- A chain is 16 certificates at most, a path nine, and 32 links are tried.
- An RSA key has 2048 to 4096 bits.
- A leaf that states what its key may do has to allow signatures, as TLS 1.3 needs, and every authority has to say that it is one,
  a root as well.

Not covered: revocation, IPv6 addresses, names in letters beyond ASCII (they are looked for as `xn--`), certificate policies,
transparency logs, and keys other than P-256, P-384 and RSA.

## The certificate written here

It has a P-256 key, version 3, a random positive serial number of 16 octets, the names given, no authority, a key that may sign, and servers as its
purpose. A name is a DNS name, one with a star, or an IPv4 address; anything else answers `no`. A client accepts it once it is told to
trust it. Some limit how long such a certificate may last: Apple's systems take 825 days at most.

A key that is read has to match: when it holds a public point beside the secret, the point has to be that secret's, written in full.

This code has not been audited, and its time is not shown to be independent of a secret.

A serial number is drawn from the operating system, so `x509.self-signed` runs outside any choice, as `crypto.random` does.

## How it is held

`ground/certificate.ck` holds certificates made with OpenSSL: a root with an RSA key, one with a P-384 key, authorities and leaves
with P-256 keys. The chain is trusted at a fixed time, in order and mixed with others, and refused for each single
cause with its text. Every truncation of a certificate is refused. A certificate written there reads back and is trusted by itself. Its
random octets are fixed ones, so every run judges the same certificate. A 65th extension and a key with another secret's point are refused. The program answers the names of the parts that do
not hold, with what they answered. `make check-native` runs it on each processor the host has.
