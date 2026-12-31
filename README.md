# ClaireToolKit

**ClaireToolKit** is a collection of **CLAIRE / xlClaire** modules bundled in
one public repository. It contains both reusable modules and legacy application
modules; their CLAIRE 4 status is distinguished in the catalogs below. Each
top-level folder is a standalone Claire module you can build and publish
independently, or build together via the root build script.

Module-specific documentation lives in each module's `README.md`; sources and
inline `@doc` comments are the reference when a README and historical HTML doc
differ.

> **CLAIRE 4 status:** The main catalog lists reusable modules. Legacy
> application modules that will not be ported to CLAIRE 4 are listed separately
> under [Legacy application modules](#legacy-application-modules).

---

## Repository layout

- **One folder = one module** (`init.cl`, `source/`, optional `tests/`, `README.md`).
- Root helpers:
  - `build.sh` — build/publish the toolkit module list in one shot.
  - `scripts/run-tests.sh` — standardised build + test runner (unit tests by
    default, integration tests with `RUN_INTEGRATION=1`).
  - `.github/workflows/ci.yml` — minimal CI workflow running the test runner on
    a self-hosted runner labelled `claire`.
  - `archive/legacy-docs/` — archived 2006 HTML module documentation.
  - `AUDIT_QUALITE_MAINTENABILITE.md` — quality/maintainability audit report.
  - `LICENSE` — Apache-2.0.

---

## Requirements

- The Claire toolchain (`claire`) available in `PATH`.
- Optional native dependencies depending on the modules built:
  `libpq`/`pg_config` (Postgresql), `mysql_config` (Mysql), `libgd`/`pkg-config
  gdlib` (Gd), OpenSSL (Openssl), `zlib` (Zlib), `libiconv` (Iconv, macOS),
  `libresolv` (Dns).
- External servers only for integration tests: Redis on port `16379` and
  PostgreSQL on port `55433`.

Module `init.cl` files discover native libraries via standard tools
(`pg_config`, `mysql_config`, `pkg-config`) or environment variables
(`PG_CONFIG`, `PG_INCLUDE_DIR`, `PG_LIB_DIR`, `MYSQL_CONFIG`,
`MYSQL_INCLUDE_DIR`, `MYSQL_LIB_DIR`, `GD_INCLUDE_DIR`, `GD_LIB_DIR`,
`OPENSSL_INCLUDE_DIR`, `OPENSSL_LIB_DIR`, `OPENSSL_PREFIX`,
`ICONV_INCLUDE_DIR`, `ICONV_LIB_DIR`).

---

## Build

Build/publish every module in `build.sh`:

```bash
./build.sh
```

Build a single module (from its folder):

```bash
cd <ModuleName>
claire -os 3 -cm          # compile library + test executable
# or, to publish:
claire -os 3 -cls -publish
```

Generated C++ files (`csrc/`), platform directories (`Darwin-*`, `Linux-*`),
`.o`/`.so` libraries and most generated interface headers are local build
artifacts and are ignored by `.gitignore`. The headers tracked under
`<Module>/include/` are manually maintained support headers (for example
`Db/include/queryport.h`, `Md5/include/cmd5.h`, `Iconv/include/utf8_core.h`,
`LibLocale/include/locks.h`, `Gd/include/sink.h`, `Postgresql/include/pgdriver.h`,
`Postgresql/include/pgdriver.h`); `Pier/include/Pier.h` is a historical generated
interface kept in the `Pier` module. Do not edit generated `csrc/` files.

---

## Tests

Run all unit tests (builds each module and detects its executable):

```bash
./scripts/run-tests.sh
```

Run selected modules or include integration tests:

```bash
./scripts/run-tests.sh Json Md5 Openssl
RUN_INTEGRATION=1 ./scripts/run-tests.sh Postgresql Redis
```

Integration tests expect disposable servers:

```bash
# Redis (port 16379)
redis-server --port 16379 --save "" --appendonly no --daemonize yes

# PostgreSQL (port 55433, user postgres/trust, database testdb)
initdb -D /tmp/claire_pg_test_data -A trust -U postgres --no-locale -E UTF8
pg_ctl -D /tmp/claire_pg_test_data -o "-p 55433 -k /tmp -h 127.0.0.1" start
createdb -h 127.0.0.1 -p 55433 -U postgres testdb
```

Useful runner variables: `CLAIRE`, `CLAIRE_LIBS` (defaults to the repository
root), `BUILD_ARGS` (default `-s 7 7`), `SKIP_BUILD=1`, `TEST_TIMEOUT`.
The CI workflow uses a self-hosted runner with `claire` installed; integration
tests remain opt-in because they require external services.

### Docker validation

A self-contained Linux validation environment (Claire + toolkit + PostgreSQL +
Redis) is provided under `docker/`:

```bash
./scripts/docker-tests.sh
```

It builds the image, runs `./build.sh` and executes all unit and integration
tests through `docker/docker-compose.yml`. See [`docker/README.md`](docker/README.md).

---

## Encoding

Most historical sources and legacy CLAIRE 3 application data still use
**ISO-8859-1**. Their migration to UTF-8 is intentionally deferred (see P2 in
`AUDIT_QUALITE_MAINTENABILITE.md`). Before migrating an existing application,
all browser-visible output must be safely escaped/encoded (HTML entities or an
explicit UTF-8 pipeline); do not convert individual legacy modules to UTF-8 in
isolation.

---

## Documentation

- Prefer each module's `README.md` and source `@doc` comments.
- Old generated HTML docs are archived under `archive/legacy-docs/<Module>/`
  for historical reference only; they may describe removed or changed APIs.

---

## Reusable modules catalog

### Web / HTTP

- [`FastCgi`](FastCgi/README.md) — FastCGI server with a worker supervisor,
  Unix sockets and TCP. Try the [WCL demo](FastCgi/demo/README.md) or
  [deploy with Nginx or Apache and systemd](FastCgi/deploy/debian/README.md).
- [`Http`](Http/README.md) — low-level HTTP filters, headers, forms, uploads, and
  client helpers.
- [`Xmlrpc`](Xmlrpc/README.md) — minimal XML-RPC client.

### Databases

- [`Db`](Db/README.md) — abstract database/query layer, SQL types, transactions,
  and dump/copy helpers.
- [`Mysql`](Mysql/README.md) — MySQL/MariaDB driver for `Db`.
- [`Postgresql`](Postgresql/README.md) — native PostgreSQL driver (libpq) for
  `Db` (replaces the removed `Pgsql` module).
- [`Redis`](Redis/readme.md) — Redis RESP client with locks and TTL helpers.

### Data formats / XML / parsing

- [`Json`](Json/README.md) — RFC 8259 JSON decoder/encoder.
- [`Sax`](Sax/README.md) — event-driven XML parser in pure CLAIRE.
- [`Dom`](Dom/README.md) — compact XML DOM tree, escaping, and simple XPath.
- [`Dom3`](Dom3/README.md) — DOM Level 3-style API with XML read/write and XPath.
- [`Regex`](Regex/README.md) — POSIX regular expression wrapper.

### Documents / imaging / rendering

- [`Pdf`](Pdf/README.md) — PDF 1.4 generation/reading and HTML/CSS layout.
- [`Gd`](Gd/README.md) — libgd binding for images, fonts, and PNG/JPEG.
- [`Gantt`](Gantt/README.md) — Gantt chart rendering through `Gd`.

### System / encoding / utilities

- [`Sys`](Sys/README.md) — syslog port and trace integration.
- [`Dotenv`](Dotenv/README.md) — `.env` parser with validation and tests.
- [`Dns`](Dns/README.md) — DNS resolver wrapper.
- [`Iconv`](Iconv/README.md) — iconv conversions, UTF-8 validation, and streaming
  filters.
- [`Zlib`](Zlib/README.md) — deflate/gzip filter ports.
- [`Scache`](Scache/README.md) — incomplete cache-client sketch (not production
  ready).
- [`VaultRedis`](VaultRedis/README.md) — empty Vault/Redis adapter skeleton (no
  source).

### Security / crypto

- [`Openssl`](Openssl/README.md) — OpenSSL bridge: AES-GCM, digests, RSA/DSA,
  X509, PKCS, and TLS client.
- [`Md5`](Md5/README.md) — MD5 hashing helpers (legacy compatibility use).

### Messaging

- [`Mail`](Mail/README.md) — MIME message construction/parsing and SMTP sending.

### Optimization / constraint programming

- `choco` — Choco constraint programming solver module.
- `michoco` — auxiliary wrapper around `choco`.

---

## Legacy application modules

> **Deprecated — not planned for CLAIRE 4.** These application-specific modules
> are retained for existing CLAIRE 3 applications. They are excluded from the
> reusable modules catalog above and should not be selected for new CLAIRE 4
> development.

- [`Wcl`](Wcl/README.md) — WebClaire runtime: CGI/WCL handling, sessions, tracing,
  and debug error pages.
- [`WclSite`](WclSite/README.md) — web application framework on `Wcl`/`Dbo`:
  users, permissions, menus, sessions, forms, and i18n.
- [`LibLocale`](LibLocale/README.md) — localization engine (terms, contexts, and
  XML/serialized/JSON locales).
- [`WebLocale`](WebLocale/README.md) — `WclSite` translation administration tool
  backed by `LibLocale`.
- [`Dbo`](Dbo/README.md) — ORM over `Db`: class/property mapping, CRUD, relations,
  and migrations.
- [`Xmlo`](Xmlo/README.md) — bidirectional object/XML mapping, namespaces,
  schemas, and CSV.
- [`Postal`](Postal/README.md) — postal addresses, ISO 3166 data, and
  `WclSite`/`Dbo` forms.
- [`Casper`](Casper/README.md) — pre-forked HTTP/CGI server wrapping `Wcl`
  handlers.
- [`Harbor`](Harbor/README.md) — HTTP API server with authentication modes.
- [`Soap`](Soap/README.md) — SOAP/WSDL services and clients on
  `Wcl`/`Xmlo`/`Openssl`.
- [`Jdf`](Jdf/README.md) — JDF/JMF printing workflow helpers and JMF server.
- `Pier` — application module built on `Harbor`/`Dbo`/`Mysql`/`Json`.

---

## License

Licensed under **Apache License 2.0**. See `LICENSE`.
