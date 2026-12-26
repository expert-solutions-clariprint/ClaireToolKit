# Iconv

Character set conversion via `iconv`, with a streaming filter.

## Requirements

- `Core` and `libiconv` (macOS).
- Paths can be overridden with `ICONV_INCLUDE_DIR` and `ICONV_LIB_DIR`; on
  macOS, `init.cl` infers the prefix from the `iconv` binary in `PATH`.

## API

- `Iconv/iconv(s, to, from)` / `Iconv/iconv_ignore`.
- `Iconv/utf8?(s)` (full validation), `Iconv/utf8!(s, from)`,
  `Iconv/latin!(s)`.
- `Iconv/converter!(from, to)`: streaming filter usable with `filter!`,
  `write_port`/`read_port`.
- Typed exceptions (`iconv_open_error`, `iconv_error`).

## Examples

```claire
(let utf8 := Iconv/utf8!("caf\xe9", "ISO-8859-1") in
  printf("~S\n", utf8))
```

In practice, the Latin-1 literal must be constructed with `char!` or read from
a file; see `tests/test.cl`.

## Build and Tests

```sh
./scripts/run-tests.sh Iconv
```

The test suite covers 15 checks: round-trip conversions, UTF-8 validation,
empty input, streaming across buffer boundaries, incomplete sequences, and
errors.
