# Openssl

`Openssl` is a CLAIRE wrapper around the OpenSSL APIs (OpenSSL 1.1+/3.x). It is
primarily used with the `Http` module for HTTPS connectivity.

## API

### `sclient!(addr:string, p:integer) : ssl_socket`

Creates a TLS socket connected to `addr` on port `p`. Certificate chain and
hostname verification are enabled (`SSL_VERIFY_PEER`, `SSL_set1_host`), with TLS
1.2 minimum and HTTP/1.1 ALPN.

`sclient!(addr, p, ca_file)` uses `ca_file` as the trusted CA bundle instead of
the system authorities.

### `ssl_context!(cert_file:string, key_file:string) : ssl_context`

Creates the TLS 1.2+ server context from a PEM certificate chain and a PEM
private key. `ssl_accept(socket, ctx)` performs the server-side handshake on an
accepted connection and returns an `ssl_socket`.

### `hmac(algo:DIGEST_ALGORYTHMS, secret:string, data:string) : string`

Computes a raw HMAC (bytes) using the requested digest algorithm (`"sha256"`,
etc.).

### `aes_encrypt(input:port, out:port, key:string) : port`

Encrypts the contents of `input` using AES-256-GCM and writes to `out`:
`IV (16 bytes) || ciphertext || GCM tag (16 bytes)`. The key must be **exactly 32
bytes**.

### `aes_decrypt(input:port, out:port, key:string) : port`

Decrypts the format produced by `aes_encrypt`, verifies the GCM tag before
writing the plaintext to `out`, and fails if the key or data has been tampered
with.

## Examples

See `tests/aes.cl` for a complete encryption/decryption round-trip example.

## Build and Tests

From the repository root (recommended; the runner detects the platform and
recompiles the module):

```sh
./scripts/run-tests.sh Openssl
```

Or from the module directory:

```sh
claire -os 3 -cm
./Darwin-*/Openssl -f tests/aes.cl -q
./Darwin-*/Openssl -f tests/core.cl -q
```

The platform directory created by CLAIRE depends on the machine
(`Darwin-arm-g++…`, `Linux-x86_64-…`, etc.); adapt the `Darwin-*` pattern to the
current platform.

The tests cover:

- `tests/aes.cl`: AES-256-GCM (round trip, invalid key, IV/ciphertext/tag
  tampering, truncated data, large data);
- `tests/core.cl`: digests, HMAC-SHA256, RSA, PEM/DER, X509, PKCS#8, PKCS#12, and
  PKCS#7.

## Notes

- The sources are in `source/`.
- The generated C++ files are in `csrc/`.
- Historical HTML documentation is archived in
  `archive/legacy-docs/Openssl/Openssl.html`; this README and the `@doc` comments
  in the sources are the current reference.
- The `-lssl -lcrypto` libraries are added by `init.cl`. Paths can be overridden
  with `OPENSSL_INCLUDE_DIR` / `OPENSSL_LIB_DIR` (or `OPENSSL_PREFIX`); otherwise
  `pkg-config` is queried, followed by the compiler's default system paths.
