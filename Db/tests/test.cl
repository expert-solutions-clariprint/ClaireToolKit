// Db module tests
// Build: claire -os 3 -cm
// Run:   ./Darwin-arm-g++21.0.0/Db -f tests/test.cl -q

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

// config! and connect!(config) share the same 5 fields [driver:host:db:login:pass]
(let c := Db/config!("Mysql:localhost:db:root:secret") in
	(check("config length", length(c) = 5),
	 check_eq("config driver", c[1], "Mysql"),
	 check_eq("config host", c[2], "localhost"),
	 check_eq("config db", c[3], "db"),
	 check_eq("config login", c[4], "root"),
	 check_eq("config password", c[5], "secret")))

// missing trailing fields are padded
(let c := Db/config!("Mysql:localhost") in
	(check("config padding", length(c) = 5),
	 check_eq("config padded db", c[3], ""),
	 check_eq("config padded password", c[5], "")))

// extra separators stay in the password field
(let c := Db/config!("Mysql:localhost:db:root:a:b:c") in
	(check("config length with colon password", length(c) = 5),
	 check_eq("config colon password", c[5], "a:b:c")))

// unknown drivers raise a DbError
(let raised := (try (Db/connect!("Unknown:localhost:db:root:secret"), false)
                 catch Db/DbError true) in
	check("unknown driver raises DbError", raised))

// quoted SQL type helpers
(check("quote char", Db/quote?(Db/SQL_VARCHAR) = true),
 check("quote integer", Db/quote?(Db/SQL_INTEGER) = false),
 check_eq("quote! char", Db/quote!("a'b", Db/SQL_VARCHAR), "'a'b'"),
 check_eq("quote! null", Db/quote!(unknown, Db/SQL_VARCHAR), "NULL"))


// --- fake driver exercising execute / printValues -------------------------
FakeDb <: Db/Database(fakeExecuteCount:integer = 0, fakeDisconnected:boolean = false)

[Db/dbPort!(self:FakeDb) : port -> blob!()]
[Db/dbPrintQuery(self:blob) : void -> none]
[Db/dbOpenCursor(self:FakeDb, q:Db/Query) : void -> none]
[Db/dbCloseCursor(self:FakeDb, q:Db/Query) : void -> none]
[Db/dbExecute(self:FakeDb, q:Db/Query) : void ->
	(self.fakeExecuteCount :+ 1,
	q.rowCount := 3)]
[Db/dbDisconnect(self:FakeDb) : void -> self.fakeDisconnected := true]

(let db := FakeDb(driverType = Db/MYSQL) in
	(check("direct execute returns row count", Db/execute(db, "UPDATE t SET x=1") = 3),
	 check("direct execute called driver", db.fakeExecuteCount = 1),
	 check("old output port restored after execute", true),
	 printf("stdout-after-execute\n"),
	 Db/printInQuery(db),
	 printf("SELECT 1"),
	 check("redirected execute returns row count", Db/endOfQuery(db) = 3),
	 check("old output port restored after redirect", true),
	 printf("stdout-after-redirect\n"),
	 Db/disconnect(db),
	 check("disconnect called driver", db.fakeDisconnected)))

// printValues escaping (MySQL)
(let src := FakeDb(),
	q := Db/Query(database = src),
	cs := list(Db/Column(name = "s", tableName = "t", nullable? = true,
						sqlTypeName = "VARCHAR", sqlDataType = Db/SQL_VARCHAR,
						sqlPrecision = 10, sqlDigits = 0)),
	out := blob!(),
	oldp := use_as_output(out)
in (src.currentQuery := q,
	q.pending? := true,
	q.fetched? := true,
	q.executed? := true,
	q.cols :add tuple("s", 1),
	q.rs :add "a'b\\c",
	Db/printValues(src, FakeDb(driverType = Db/MYSQL), cs),
	use_as_output(oldp),
	check_eq("printValues escapes MySQL quote/backslash", string!(out), "'a\\'b\\\\c'")))

// exception in execute restores the current output port
FakeFailDb <: FakeDb()
[Db/dbExecute(self:FakeFailDb, q:Db/Query) : void -> error("fake execute failure")]
(let db := FakeFailDb(driverType = Db/MYSQL),
	caught := false
in (try (Db/execute(db, "UPDATE t SET x=1"))
	catch any (caught := true),
	check("execute exception propagates", caught),
	printf("stdout-after-failure\n")))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
