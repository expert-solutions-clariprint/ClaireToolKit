# Wcl

`Wcl` is the WebClaire/CGI runtime: HTTP handler, sessions, tracing, HTML error
reports, and the interface with the Apache `mod_wcl` module.

## FastCGI

The [FastCgi module](../FastCgi/README.md) runs WCL behind Nginx or Apache
`mod_proxy_fcgi`. The [Debian deployment guide](../FastCgi/deploy/debian/README.md)
uses systemd to start WCL and a Unix socket to reach it. This setup does
not require the historical Apache module `mod_wcl`.

## Sessions

Cookie and URL sessions take an exclusive lock before loading writable
state. Use `session_read_only()` on first access to read a snapshot under
a shared lock. Disabling automatic saving alone does not release the lock.
See [concurrent sessions](../FastCgi/demo/sessions.md).


- `session_cookie()`, `session_cookie(path)`, `session_cookie(days)`, and related
  overloads start a session and emit a
  `Set-Cookie: WCL_SESSION=<id>; Path=...; Expires=...; HttpOnly; SameSite=Lax`
  header.
- URL sessions do not emit a cookie.
- Session identifiers are generated from `/dev/urandom` (26 random digits), with
  a non-blocking fallback if `/dev/urandom` is unavailable.
- `session_auto_save(bool)` controls only automatic saving at the end of the
  request, without changing the `session_started?` state.
- `session_destroy()` and `session_clean_but(...)` also work when `trace_file` is
  not defined.

## Debugging and Errors

- `WCL_DEBUG` enables HTML reports; the environment dump masks sensitive values
  (`*PASS*`, `*SECRET*`, `*TOKEN*`, `*COOKIE*`, `*SESSION*`, `*AUTH*`,
  `*API_KEY*`, `*PRIVATE*`, `*CREDENTIAL*`).
- WCL callbacks (`method`/`property` with 1 or 2 arguments) share a single
  implementation.
- The `-wcl` option returns `0` on success and `1` on failure.

## Apache Module `mod_wcl`

- Bounded UNIX socket path copy (`strlen < sizeof(sun_path)`); clean error return
  on Windows.
- Secure chunk-size formatting (`snprintf` 32 bytes, `%lx`).
- `%p` pointer formats instead of conditional `%lx`/`%x`.
- Corrected descriptions of `Wcl*` directives.

## Build and Tests

From the module directory:

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Wcl -f tests/test.cl -q
```

The tests cover session identifier generation, the `Set-Cookie` header
(path/expires/HttpOnly), `session_auto_save`, `session_destroy` without
`trace_file`, and redaction of secrets in the environment dump.

The Apache module `cgi/mod_wcl.c` is compiled with `apxs`:

```sh
cd cgi
apxs -c mod_wcl.c
```

(`apxs -c` only compiles; use `-a -i` to install and register the module with
Apache.)

## Notes

- Depends on `Sys`, `Http`, `FastCgi`, and `Reader`.
- Historical documentation: `archive/legacy-docs/Wcl/Wcl.html` and
  `cgi/README.txt`.
