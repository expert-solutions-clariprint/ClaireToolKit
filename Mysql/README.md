# Mysql

`Mysql` is the MySQL/MariaDB driver for the `Db` module. It exposes the `Db`
API (`mySql!`, `connect!`, queries, transactions, tables, columns) on top of
`libmysqlclient`.

## Configuration

`init.cl` queries `mysql_config --include --libs` to obtain the include and
linker paths without writing any files to the repository:

- `-I` options are added to the module's compiler options;
- `-L` / `-l` options are added to the link libraries;
- a `-L.../lib/...` path also adds `-L.../lib` for dependencies
  (for example, `libzstd`).

If `mysql_config` is unavailable, a fallback uses `/usr/include/mysql` and
`-lmysqlclient -lz -lpthread -ldl`.

## API

```claire
(use_module("Db/v1.0.0"))
(use_module("Mysql"))

// Connection
let db := Db/mySql!("database", "host", "user", "password") in
  (Db/tables(db),
   Db/columns(db, "my_table"),
   Db/disconnect(db))
```

The module implements, among other things:

- `dbConnect` / `dbDisconnect` / `close` (properly closing the MySQL handle);
- `dbExecute` / `dbFetch` / `dbFree` / `dbCloseCursor`, including freeing MySQL
  results and resetting them to `NULL`;
- `dbTables` via `SHOW TABLES` (compatible with MySQL 8, without
  `mysql_list_tables`);
- `dbColumns` with extended mapping of MySQL types (`mysql_sql_type`);
- `dbTableInfo` (`SHOW TABLE STATUS LIKE ...`) and `dbIndexExists?`;
- transactions (`START TRANSACTION`, `COMMIT`, `ROLLBACK`), escaping, and blobs.

## Build and Tests

From the module directory:

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Mysql -f tests/test.cl -q
```

The tests verify the mapping of MySQL types to `Db` SQL types (a connection to
a real MySQL server is still required for integration tests).

## Notes

- Depends on `Db/v1.0.0` and `libmysqlclient`.
- The old C++ driver `source/mysqldriver.cpp` / `include/mysqldriver.h`,
  which was never compiled, has been removed.
