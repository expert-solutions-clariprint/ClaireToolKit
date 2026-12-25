# Pdf

PDF 1.4 document generation and reading, HTML/CSS rendering with page breaks,
PNG/JPEG and font support, and signatures (optional `Openssl` dependency).

## Requirements

- `Core`, `Serialize`, `Language`, `Zlib` (compression and PNG).
- `Openssl` is optionally loaded for signing and verification.

## API

- `Pdf/document!(format, landscape?)`: creates a document.
- `Pdf/print_in_html(doc)`, `Pdf/end_of_html(doc)`: HTML/CSS rendering.
- `Pdf/print_in_file(doc, path)`, `Pdf/print_in_port(doc, port)`: export.
- `Pdf/print_in_html(doc)` + low-level API (pages, text, paths, images,
  attachments, headers/footers) in `source/api.cl`.
- PDF reader and signature verification in `source/reader.cl`.
- Images: PNG (grayscale, RGB, palette) and JPEG. PNGs with an alpha channel
  (`RGBA` and `gray+alpha`, 8-bit) are exported with a PDF `/SMask` mask.

## Examples

```claire
(let d := Pdf/document!("A4", false) in
  (Pdf/print_in_html(d),
   ?>Hello PDF<?,
   Pdf/end_of_html(d),
   Pdf/print_in_file(d, "/tmp/hello.pdf")))
```

## Build and Tests

```sh
./scripts/run-tests.sh Pdf
```

The suite covers 12 checks: deflate-compressed and uncompressed PDFs, output
port restoration, recovery after errors, file header and EOF handling, and the
absence of a mandatory `Openssl` dependency.

## Notes

- Historical HTML documentation: `archive/legacy-docs/Pdf/Pdf.html`.
