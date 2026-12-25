# Http

`Http` provides a low-level HTTP layer for CLAIRE: transfer filters (chunked,
content-length, boundary, gzip), header handling, `application/x-www-form-urlencoded`
and `multipart/form-data` forms, uploads, and an HTTP GET/POST client.

## Main Filters

- `chunker!`: `Transfer-Encoding: chunked` encoding/decoding (RFC 7230).
- `content_length_spy!`: limits reading to the announced `Content-Length`.
- `boundary_reader!`: reads `multipart/form-data` parts.
- `html_special_char_converter!`: HTML escaping.
- `html_watcher!`: logs inputs/outputs for debugging.

## Forms and Uploads

- `handle_form_data_from_env` handles `application/x-www-form-urlencoded` and
  `multipart/form-data`.
- Uploaded filenames are reduced to their basename and then sanitized
  (alphanumeric characters, `_`, `-`, and `.` only); session and field-name
  components are also sanitized, preventing directory traversal.
- `WCL_UPLOAD_FOLDER` must be set for uploads.
- The multipart boundary is extracted robustly (`boundary=...`, with or without
  quotes, and with additional parameters).

## Headers and Compression

- Compressed responses emit `Content-Encoding: gzip` (not `Accept-Encoding`)
  when `output_gizped?` is active.
- `Accept-Encoding: gzip` is no longer added to responses by default.
- `parse_content_length` accepts an empty value as `0` and rejects negative or
  non-numeric values.
- `status_message` covers the main HTTP status codes (2xx, 3xx, 4xx, 5xx).

## HTTP Client

- `http_get` and `initialize_http_post` build GET/POST requests.
- The `Host` header includes the port when it is not the default port for the
  scheme (`80` for HTTP, `443` for HTTPS).

## Build and Tests

From the module directory:

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Http -f tests/test.cl -q
```

The tests cover `Content-Length` parsing, status codes, `explode_url`,
`Content-Disposition` parsing, chunked encoding, gzip response headers,
multipart, and upload path sanitization.

## Notes

- Depends on `Zlib` and `Openssl`.
- Historical HTML documentation is archived in
  `archive/legacy-docs/Http/Http.html`; this README is the current reference.
