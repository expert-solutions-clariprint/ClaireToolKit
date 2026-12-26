// Mysql module tests
// Build the test executable from the module directory:
//   claire -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Mysql -f tests/test.cl -q

PASSED:integer := 0
FAILED:integer := 0

[check(name:string, cond:boolean) : void ->
	if cond
		(PASSED :+ 1, printf("ok - ~A\n", name))
	else
		(FAILED :+ 1, printf("FAIL - ~A\n", name))]

[check_type(name:string, typeName:string, expected:integer) : void ->
	check(name, Mysql/mysql_sql_type(typeName) = expected)]

// SQL type codes from Db/sqldef.cl:
// CHAR=1 NUMERIC=2 DECIMAL=3 INTEGER=4 SMALLINT=5 FLOAT=6 REAL=7 DOUBLE=8
// TEXT=9 BLOB=11 VARCHAR=12 TIMESTAMP=20 DATE=22 TIME=24
(check_type("varchar", "varchar(255)", 12))
(check_type("char", "char(10)", 1))
(check_type("enum", "enum('a','b')", 1))
(check_type("tinyint", "tinyint(1)", 5))
(check_type("smallint", "smallint", 5))
(check_type("int", "int(11)", 4))
(check_type("bigint", "bigint unsigned", 4))
(check_type("decimal", "decimal(10,2)", 3))
(check_type("numeric", "numeric(8,2)", 2))
(check_type("float", "float", 6))
(check_type("double", "double", 8))
(check_type("real", "real", 7))
(check_type("blob", "longblob", 11))
(check_type("binary", "varbinary(64)", 11))
(check_type("text", "longtext", 9))
(check_type("json", "json", 9))
(check_type("datetime", "datetime", 20))
(check_type("timestamp", "timestamp", 20))
(check_type("date", "date", 22))
(check_type("time", "time", 24))
(check_type("unknown", "geometry", 0))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
