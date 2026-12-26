// Redis module tests
// Start a disposable server first:
//   redis-server --port 16379 --save "" --appendonly no --daemonize yes
// Run from the Redis module directory:
//   claire -os 3 -f tests/test.cl
// Then:
//   redis-cli -p 16379 shutdown nosave
// Variables optionnelles : REDIS_TEST_HOST (défaut 127.0.0.1), REDIS_TEST_PORT (défaut 16379)

(load("init.cl"))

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

REDIS_TEST_HOST:string := (if isenv?("REDIS_TEST_HOST") getenv("REDIS_TEST_HOST") else "127.0.0.1")
REDIS_TEST_PORT:integer := (if isenv?("REDIS_TEST_PORT") integer!(getenv("REDIS_TEST_PORT")) else 16379)
(let c := Redis/redis_client(tcp_host = REDIS_TEST_HOST, tcp_port = REDIS_TEST_PORT) in
	(Redis/connect(c),
	 check_eq("simple query", Redis/query(c, "PING") as string, "PONG"),
	 check("retain string", Redis/retain(c, "test:key", "hello") = "OK"),
	 check_eq("get string", Redis/get(c, "test:key") as string, "hello"),
	 check("retain spaces/quotes key value", Redis/retain(c, "key with space", "value with \"quotes\"\nline") = "OK"),
	 check_eq("get escaped value", Redis/get(c, "key with space") as string, "value with \"quotes\"\nline"),
	 check("retain integer", Redis/retain(c, "test:int", 42) = "OK"),
	 check_eq("get integer as string", Redis/get(c, "test:int") as string, "42"),
	 check("retain boolean", Redis/retain(c, "test:bool", true) = "OK"),
	 check_eq("get boolean as string", Redis/get(c, "test:bool") as string, "true"),
	 check("missing key is unknown", unknown?(Redis/get(c, "test:missing"))),
	 check("forgot existing key", Redis/forgot(c, "test:key") = 1),
	 check("forgot multiple keys", Redis/forgot(c, list("test:int", "test:bool")) = 2),
	 check("lock acquires", Redis/lock(c, "test:lock")),
	 check("unlock with token succeeds", Redis/unlock(c, "test:lock")),
	 check("lock reacquire", Redis/lock(c, "test:lock")),
	 check("second lock fails while held", not(Redis/lock(c, "test:lock"))),
	 check("unlock releases", Redis/unlock(c, "test:lock")),
	 check("disconnect", Redis/disconnect(c)),
	 check("disconnect idempotent", Redis/disconnect(c))))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
