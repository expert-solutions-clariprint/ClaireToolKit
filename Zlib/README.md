# Zlib

Deflate and gzip compression/decompression filters on top of `zlib`.

## Requirements

- `Core`, `zlib` (`-lz`).

## API

- `Zlib/deflater!(port, compression_level:(0 .. 9))`: deflate filter (default
  level 6).
- `Zlib/gziper!(port, compression_level:(0 .. 9))`: gzip filter (gzip header and
  trailer added).
- `Zlib/finish`, `full_flush`, `read_port`/`write_port`, `close_port`.
- Exception `zlib_error`.

## Examples

```claire
(let out := port!(), gz := Zlib/gziper!(out) in
  (fwrite("hello", gz),
   fclose(gz),
   printf("~A bytes\n", length(string!(out)))))
```

## Build and Tests

```sh
./scripts/run-tests.sh Zlib
```

The suite covers 3 checks: simple gzip round trip, large content, and compressed
size.

## Notes

- Historical HTML documentation: `archive/legacy-docs/Zlib/Zlib.html`.
