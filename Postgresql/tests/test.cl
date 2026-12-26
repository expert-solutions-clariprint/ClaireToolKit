// Postgresql module tests
// Requires a disposable PostgreSQL server on 127.0.0.1:55433 with a
// database "testdb" and user "postgres" (trust auth) :
//   initdb -D /tmp/claire_pg_test_data -A trust -U postgres --no-locale -E UTF8
//   pg_ctl -D /tmp/claire_pg_test_data -o "-p 55433 -k /tmp -h 127.0.0.1" start
//   createdb -h 127.0.0.1 -p 55433 -U postgres testdb
// Build: claire -s 7 7 -os 3 -cm
// Run:   ./Darwin-arm-g++21.0.0/Postgresql -f tests/test.cl -q

PG_TEST_HOST:string := (if isenv?("PG_TEST_HOST") getenv("PG_TEST_HOST") else "127.0.0.1")
PG_TEST_PORT:string := (if isenv?("PG_TEST_PORT") getenv("PG_TEST_PORT") else "55433")
PG_TEST_ADDR:string := PG_TEST_HOST /+ ":" /+ PG_TEST_PORT
(setenv("PGPORT=" /+ PG_TEST_PORT))

PASSED:integer := 0
FAILED:integer := 0

[check(name:string, cond:boolean) : void ->
	if cond
		(PASSED :+ 1, printf("ok - ~A\n", name))
	else
		(FAILED :+ 1, printf("FAIL - ~A\n", name))]

[check_eq(name:string, got:string, expected:string) : void ->
	if (got = expected)
		(PASSED :+ 1, printf("ok - ~A\n", name))
	else
		(FAILED :+ 1, printf("FAIL - ~A: expected ~S, got ~S\n", name, expected, got))]

[read_file(path:string) : string ->
	let f := fopen(path, "r") in
		(let s := fread(f, 100000) in (fclose(f), s))]

// --- connection, DDL, catalog ---------------------------------------------
(let db := Db/connect!("Postgresql:" /+ PG_TEST_HOST /+ ":testdb:postgres:") in
	(check("connect! returns PgDatabase", db % Postgresql/PgDatabase),
	 check("driverType is PGSQL", db.driverType = Db/PGSQL),
	 check("execute DDL", Db/execute(db,
		"DROP TABLE IF EXISTS claire_pg_items; CREATE TABLE claire_pg_items (id SERIAL PRIMARY KEY, name VARCHAR(80) NOT NULL, note TEXT, price NUMERIC(10,2) DEFAULT 0, data BYTEA)") = 0),
	 check("dbTables lists table", "claire_pg_items" % Db/tables(db)),
	 let cols := Db/columns(db, "claire_pg_items") in
	 (let idc := some(c in cols | c.name = "id"),
		namec := some(c in cols | c.name = "name"),
		notec := some(c in cols | c.name = "note"),
		pricec := some(c in cols | c.name = "price"),
		datac := some(c in cols | c.name = "data") in
	 (check("columns count", length(cols) = 5),
	  check("id primary key", idc.primary?),
	  check("id not nullable", not(idc.nullable?)),
	  check("id auto increment", idc.sqlAutoIncrement),
	  check("id integer type", idc.sqlDataType = SQL_INTEGER),
	  check("name not auto increment", not(namec.sqlAutoIncrement)),
	  check("name varchar type", namec.sqlDataType = SQL_VARCHAR),
	  check("name not nullable", not(namec.nullable?)),
	  check("note nullable", notec.nullable?),
	  check("note text type", notec.sqlDataType = SQL_TEXT),
	  check("price numeric type", pricec.sqlDataType = SQL_NUMERIC),
	  check("price has default", known?(sqlDefaultValue, pricec) & (pricec.sqlDefaultValue = "0")),
	  check("bytea blob type", datac.sqlDataType = SQL_BLOB))),

	 // escaped insert through Db escape hooks (pq_escape)
	 Db/printInQuery(db),
	 printf("INSERT INTO claire_pg_items (name, note, data) VALUES ('"),
	 Db/dbBeginEscape(db),
	 printf("O'Reilly\\path\nline2"),
	 Db/dbEndEscape(db),
	 printf("', NULL, decode('deadbeef','hex'));"),
	 let ir := Db/endOfQuery(db) in
	 check("escaped insert rowcount", ir = 1),

	 // fetch values, NULL and bytea
	 check("select returns resultset", Db/execute(db, "SELECT id, name, note, price, data FROM claire_pg_items") = -1),
	 check("fetch first row", Db/fetch(db)),
	 let row := Db/row(db) in
	 (check("id value", row[1] = "1"),
	  check_eq("escaped string roundtrip", row[2] as string, "O'Reilly\\path\nline2"),
	  check("NULL note", unknown?(row[3])),
	  check_eq("default numeric value", row[4] as string, "0.00"),
	  check("bytea value is a blob", row[5] % blob),
	  check("bytea length", length(string!(row[5])) = 4)),
	 check("no more rows", not(Db/fetch(db))),

	 // transaction rollback / commit
	 (Db/beginTransaction(db),
	  Db/execute(db, "INSERT INTO claire_pg_items (name) VALUES ('rolled-back')"),
	  Db/rollbackTransaction(db),
	  Db/execute(db, "SELECT count(*) FROM claire_pg_items"),
	  check("fetch count after rollback", Db/fetch(db)),
	  check_eq("rollback discards row", Db/row(db)[1] as string, "1"),
	  Db/fetch(db),
	  Db/beginTransaction(db),
	  Db/execute(db, "INSERT INTO claire_pg_items (name) VALUES ('committed')"),
	  Db/commitTransaction(db),
	  Db/execute(db, "SELECT count(*) FROM claire_pg_items"),
	  Db/fetch(db),
	  check_eq("commit keeps row", Db/row(db)[1] as string, "2"),
	  Db/fetch(db)),

	 // invalid query must raise and leave the connection usable (no dangling PGresult)
	 (let failed := (try (Db/execute(db, "SELECT * FROM claire_pg_no_such_table"), false) catch any true) in
	  check("invalid SQL raises", failed),
	  check("connection usable after error", Db/execute(db, "SELECT 1") = -1),
	  check("fetch after error", Db/fetch(db)),
	  check_eq("fetch after error value", Db/row(db)[1] as string, "1"),
	  Db/fetch(db)),

	 // dump includes quoted text, bytea decode and sequence update
	 (Db/dump(db, "/tmp/claire_pg_test_dump.sql", owner(db), false, false, false),
	  let dmp := read_file("/tmp/claire_pg_test_dump.sql") in
	  (check("dump header", find(dmp, "BEGIN;") > 0),
	   check("dump has insert", find(dmp, "INSERT INTO claire_pg_items") > 0),
	   check("dump quotes text", find(dmp, "O''Reilly") > 0),
	   check("dump encodes bytea", find(dmp, "decode('deadbeef','hex')") > 0),
	   check("dump updates sequences", find(dmp, "setval('claire_pg_items_id_seq'") > 0),
	   check("dump footer", find(dmp, "COMMIT;") > 0)),
	  shell("rm -f /tmp/claire_pg_test_dump.sql")),

	 // duplicate connection
	 (let d2 := Db/duplicate(db) as Postgresql/PgDatabase in
	  (check("duplicate connection", d2 != db),
	   check("duplicate can query", Db/execute(d2, "SELECT 1") = -1),
	   check("duplicate fetch", Db/fetch(d2)),
	   check_eq("duplicate value", Db/row(d2)[1] as string, "1"),
	   Db/fetch(d2),
	   (Db/disconnect(d2), check("duplicate disconnect", true)))),

	 // createDatabase wrapper and unsupported encoding validation
	 check("unsupported encoding raises",
		(try (Postgresql/dbCreateDatabase(PG_TEST_ADDR, "claire_pg_bad_enc", "postgres", "", "BADENC", ""), false) catch any true)),
	 check("createDatabase", Db/createDatabase("postgresql", PG_TEST_ADDR, "claire_pg_created_db", "postgres", "", "UTF8", "postgres")),
	 (let created := Db/pg!("claire_pg_created_db", PG_TEST_ADDR, "postgres", "") in
		(check("connected to created database", created != unknown),
		 Db/disconnect(created))),
	 check("drop created database", Db/execute(db, "DROP DATABASE IF EXISTS claire_pg_created_db") = 0),

	 // invalid connection raises a DbError and can be retried
	 check("invalid database raises",
		(try (Db/pg!("claire_pg_no_such_db", PG_TEST_ADDR, "postgres", ""), false) catch any true)),

	 // client encoding
	 (Postgresql/set_character_set_name(db, "UTF8"),
	  check("client encoding", Postgresql/get_character_set_name(db) > 0)),

	 // disconnect is idempotent
	 (Db/disconnect(db),
	  check("disconnect", true),
	  Db/disconnect(db),
	  check("disconnect twice", true))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
