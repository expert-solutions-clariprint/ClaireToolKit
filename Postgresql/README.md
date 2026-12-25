# Postgresql

Native PostgreSQL driver for the `Db` interface, based on `libpq`.
It provides `Db/pg!`, `Db/connect!`, query execution, result iteration,
transactions, table/column inspection, SQL/`bytea` escaping, and `Db` dump
hooks.

## Requirements

- `libpq` (PostgreSQL client library) and `pg_config` in the `PATH`.
- The `init.cl` file queries `pg_config --includedir --libdir` for the `-I`,
  `-L`, `-Wl,-rpath`, and `-lpq` options (overrides are possible via CLAIRE's
  `compiler.options` / `compiler.libraries` options).

## Connection

```claire
// Address with optional port: "host" or "host:port"
(let db := Db/pg!("my_database", "127.0.0.1:5432", "my_user", "my_password") in
  (Db/execute(db, "SELECT 1"),
   while Db/fetch(db) printf("~A\n", Db/row(db)),
   Db/disconnect(db)))
```

Connection using a configuration string with `Db/connect!` is also available:

```claire
(Db/connect!("Postgresql:127.0.0.1:my_database:my_user:my_password"))
```

The port can be provided in the `Db/pg!` address (`host:port`) or via the
standard `libpq` environment variables (`PGHOST`, `PGPORT`, etc.).

## Build and Tests

Building requires `libpq`; the tests use a disposable PostgreSQL server on
`127.0.0.1:55433`:

```sh
claire -s 7 7 -os 3 -cm

initdb -D /tmp/claire_pg_test_data -A trust -U postgres --no-locale -E UTF8
pg_ctl -D /tmp/claire_pg_test_data -o "-p 55433 -k /tmp -h 127.0.0.1" start
createdb -h 127.0.0.1 -p 55433 -U postgres testdb

./Darwin-arm-g++21.0.0/Postgresql -f tests/test.cl -q

pg_ctl -D /tmp/claire_pg_test_data stop
```

The tests cover connections, DDL, the catalog (`Db/tables`, `Db/columns`),
types, primary keys and serial columns, NULL values, `bytea`, SQL escaping,
transactions, recovery after SQL errors, dumps, connection duplication,
database creation, and client encoding.
