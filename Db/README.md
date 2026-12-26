# Db

Abstract database access layer for CLAIRE: the `Database`, `Query`, and
`Column` classes, the `QueryPort` port, driver callbacks, multi-driver SQL
types, transaction management, and dump/copy helpers.

Concrete drivers are provided by `Mysql` and `Postgresql`.

## Requirements

- `Core`.
- Optional: `Mysql` or `Postgresql` for a real connection.

## API

- `Db/connect!`, `Db/pg!`: open a connection through a driver.
- `Db/execute`, `Db/fetch`, `Db/row`, `Db/endOfQuery`: query execution and
  result iteration.
- `Db/tables`, `Db/columns`, `Db/dbTableInfo`: schema introspection.
- `Db/beginTransaction`, `Db/commitTransaction`, `Db/rollbackTransaction`.
- `Db/dump`, `Db/copyDb`, `Db/copyTable`, `Db/duplicate`, `Db/disconnect`.
- `Db/printInQuery`, `Db/dbBeginEscape`, `Db/dbEndEscape`: building escaped
  queries.

## Examples

```claire
(let db := Db/pg!("my_database", "127.0.0.1:5432", "my_user", "my_password") in
  (Db/execute(db, "SELECT 1"),
   while Db/fetch(db) printf("~A\n", Db/row(db)),
   Db/disconnect(db)))
```

## Build and Tests

From the repository root:

```sh
./scripts/run-tests.sh Db
```

The `tests/test.cl` suite covers the module's 24 checks. Driver integration
tests are in their respective modules (`Mysql`, `Postgresql`, `Redis`).

## Notes

- Historical HTML documentation: `archive/legacy-docs/Db/Db.html`.
