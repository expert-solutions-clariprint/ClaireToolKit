// Harbor module tests
// Build the test executable from the module directory:
//   CLAIRE_LIBS=/path/to/ClaireToolKit claire -s 7 7 -os 3 -cm
// Run:
//   ./Darwin-arm-g++21.0.0/Harbor -f tests/test.cl -q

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

[throws(f:property, args:list) : boolean ->
	let failed? := false
	in (try (apply(f, args), none)
		catch any (failed? := true),
		failed?)]

// --------------------------------------------------------------------
// Test routes
// --------------------------------------------------------------------

TEST_TMP:string := ""

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"ping"}) : void ->
	Harbor/send_json(req, 200, "pong")]

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"only-get"}) : void ->
	Harbor/send_json(req, 200, "ok")]

[Harbor/api(req:Http/http_handler, m:{"post"}, p:{"only-post"}) : void ->
	Harbor/send_json(req, 201, "created")]

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"item"}, id:string) : void ->
	let t := Json/table!()
	in (t["id"] := id,
		t["x"] := Harbor/query_param(req, "x"),
		t["name"] := Harbor/query_param(req, "name"),
		Harbor/send_json(req, 200, t))]

[Harbor/api(req:Http/http_handler, m:{"post"}, p:{"echo"}) : void ->
	let body := Harbor/json_body(req),
		t := Json/table!()
	in (t["got"] := body,
		Harbor/send_json(req, 201, t))]

[Harbor/api(req:Http/http_handler, m:{"post"}, p:{"raw"}) : void ->
	Harbor/send_json(req, 200, Harbor/request_body(req))]

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"header"}) : void ->
	(Http/header(req, "Content-Type: text/plain"),
	echo("plain"))]

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"boom"}) : void ->
	error("boom")]

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"slow"}) : void ->
	let f := fopen(TEST_TMP /+ "/slow.marker", "w")
	in (printf(f, "started"),
		fclose(f)),
	sleep(350),
	Harbor/send_json(req, 200, "slow-ok")]

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"brief"}) : void ->
	let f := fopen(TEST_TMP /+ "/brief.marker", "w")
	in (printf(f, "started"),
		fclose(f)),
	sleep(150),
	Harbor/send_json(req, 200, "brief-ok")]

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"hang"}) : void ->
	sleep(3000),
	Harbor/send_json(req, 200, "late")]

[Harbor/token_is_valid?(token:string) : boolean ->
	(token = "good-token")]

// --------------------------------------------------------------------
// Helpers
// --------------------------------------------------------------------

[make_handler(url:string, headers:list[string]) : Http/http_handler ->
	let h := Http/http_handler!(port!())
	in (h.Http/http_url := url,
		for header in headers h.Http/headers_in :add header,
		h)]

[read_file(path:string) : string ->
	if not(isfile?(path)) ""
	else let f := fopen(path, "r")
		in (let content := fread(f, 100000)
			in (fclose(f), content))]

[wait_file(path:string, timeout_ms:integer) : boolean ->
	let start := timer!(),
		ok? := false
	in (while (not(ok?) & elapsed(start) < timeout_ms)
			(if isfile?(path) ok? := true else sleep(10)),
		ok?)]

[connect_wait(srv_port:integer, timeout_ms:integer) : boolean ->
	let start := timer!(),
		ok? := false
	in (while (not(ok?) & elapsed(start) < timeout_ms)
			(try
				(let c := client!("127.0.0.1", srv_port)
				in (ok? := true, fclose(c)))
			catch any sleep(20)),
		ok?)]

[read_socket_until_close(c:port, timeout_ms:integer) : string ->
	let res := "",
		done? := false,
		start := timer!()
	in (while not(done?)
			(read!(c),
			if select?(20)
				(if readable?(c)
					(let chunk := fread(c, 8192)
					in (if (length(chunk) = 0) done? := true else res :/+ chunk))
				else if (elapsed(start) > timeout_ms) done? := true)
			else if (elapsed(start) > timeout_ms) done? := true),
		res)]

[make_request(http_method:string, path:string, headers:string, body:string) : string ->
	let req := http_method /+ " " /+ path /+ " HTTP/1.1\r\nHost: 127.0.0.1\r\nConnection: close\r\n"
	in (if (length(headers) > 0) req :/+ headers,
		if (length(body) > 0)
			req :/+ "Content-Length: " /+ string!(length(body)) /+ "\r\n\r\n" /+ body
		else req :/+ "\r\n",
		req)]

[raw_http_timeout(srv_port:integer, request:string, timeout_ms:integer) : string ->
	let c := client!("127.0.0.1", srv_port),
		res := ""
	in (try
			(fwrite(request, c),
			flush(c),
			res := read_socket_until_close(c, timeout_ms))
		catch any (res := ""),
		try fclose(c) catch any none,
		res)]

[raw_http(srv_port:integer, request:string) : string ->
	raw_http_timeout(srv_port, request, 5000)]

[get_request(srv_port:integer, path:string) : string ->
	raw_http(srv_port, make_request("GET", path, "", ""))]

[post_request(srv_port:integer, path:string, content_type:string, body:string) : string ->
	raw_http(srv_port, make_request("POST", path,
		(if (length(content_type) > 0) "Content-Type: " /+ content_type /+ "\r\n" else ""),
		body))]

[response_status(raw:string) : integer ->
	if (length(raw) = 0) 0
	else let eol := find(raw, "\r\n"),
		line := (if (eol > 0) substring(raw, 1, eol - 1) else raw),
		parts := explode(line, " ")
	in (if (length(parts) >= 2)
			(try integer!(parts[2]) catch any 0)
		else 0)]

[response_body(raw:string) : string ->
	let pos := find(raw, "\r\n\r\n")
	in (if (pos > 0) substring(raw, pos + 4, length(raw)) else "")]

[wait_child_code(pid:integer, timeout_ms:integer) : integer ->
	let start := timer!(),
		code := -1,
		done? := false
	in (while (not(done?) & elapsed(start) < timeout_ms)
			(let (st, c, x) := waitpid(pid, false)
			in (if (st != WRUNNING)
					(done? := true,
					code := (try (x as integer) catch any 1))
				else sleep(10))),
		if not(done?)
			(try kill(pid, SIGKILL) catch any none,
			try waitpid(pid, true) catch any none),
		code)]

[spawn_server() : integer ->
	flush(cout()),
	if (forker?())
		forked()
	else
		(try Harbor/start_server()
		catch any (printf(stderr, "server failure: ~S\n", exception!()), exit(1)),
		exit(0))]

[configure_server(srv_port:integer, maxchild:integer, timeout_ms:integer,
			auth_mode:string, log_path:string, pid_path:string, gc_interval:integer) : void ->
	(Harbor/SERVER_PORT := srv_port,
	Harbor/SERVER_SOCKET := "",
	Harbor/MAX_CHILDREN := maxchild,
	Harbor/TIMEOUT := timeout_ms,
	Harbor/LOG_FILE := log_path,
	Harbor/PID_FILE := pid_path,
	Harbor/HAVE_PID_FILE? := true,
	Harbor/SERVE? := false,
	Harbor/GC_INTERVAL := gc_interval,
	Harbor/ALLOWED_TOKENS := list<string>(),
	Harbor/setAuthMode(auth_mode))]

// --------------------------------------------------------------------
// Unit tests: auth, options, request helpers, PID helpers
// --------------------------------------------------------------------

[test_unit() : void ->
	let h_secret := make_handler("/ping", list<string>("Authorization: Bearer secret")),
		h_lower := make_handler("/ping", list<string>("authorization: bearer secret")),
		h_good := make_handler("/ping", list<string>("Authorization: Bearer good-token")),
		h_empty := make_handler("/ping", list<string>())
	in (check_eq("bearer header parsed", Harbor/bearer(h_secret), "secret"),
		check_eq("bearer scheme is case insensitive", Harbor/bearer(h_lower), "secret"),
		check_eq("bearer missing header", Harbor/bearer(h_empty), ""),
		Harbor/setAuthMode("none"),
		check("auth none denies", not(Harbor/check?(h_secret, "get"))),
		Harbor/setAuthMode("allow-all"),
		check("auth allow-all accepts", Harbor/check?(h_empty, "get")),
		Harbor/ALLOWED_TOKENS := list<string>("secret"),
		Harbor/setAuthMode("list"),
		check("auth list accepts token", Harbor/check?(h_secret, "get")),
		check("auth list rejects missing token", not(Harbor/check?(h_empty, "get"))),
		Harbor/setAuthMode("bearer"),
		check("auth bearer accepts valid token", Harbor/check?(h_good, "get")),
		check("auth bearer rejects invalid token", not(Harbor/check?(h_secret, "get"))),
		Harbor/setAuthMode(" ALLOW-ALL "),
		check_eq("auth mode normalized", Harbor/AUTH_MODE, "allow-all"),
		check("auth unknown mode rejected", throws(Harbor/setAuthMode, list<any>("bogus"))),
		Harbor/ALLOWED_TOKENS := list<string>()),

	let l := list<string>("18081")
	in (Harbor/option_respond("-listen", l),
		check("option -listen sets port", Harbor/SERVER_PORT = 18081),
		check("option -listen consumes argument", length(l) = 0)),
	let l := list<string>("18082")
	in (Harbor/option_respond("-listen-port", l),
		check("option -listen-port alias", Harbor/SERVER_PORT = 18082)),
	let l := list<string>("/tmp/harbor.sock")
	in (Harbor/option_respond("-listen-socket", l),
		check_eq("option -listen-socket", Harbor/SERVER_SOCKET, "/tmp/harbor.sock")),
	let l := list<string>("/tmp/harbor2.sock")
	in (Harbor/option_respond("-unix-socket", l),
		check_eq("option -unix-socket alias", Harbor/SERVER_SOCKET, "/tmp/harbor2.sock"),
		Harbor/SERVER_SOCKET := ""),
	let l := list<string>("4")
	in (Harbor/option_respond("-maxchild", l),
		check("option -maxchild", Harbor/MAX_CHILDREN = 4)),
	let l := list<string>("1500")
	in (Harbor/option_respond("-timeout", l),
		check("option -timeout", Harbor/TIMEOUT = 1500)),
	let l := list<string>("/tmp/harbor.pid")
	in (Harbor/option_respond("-pid-file", l),
		check("option -pid-file", Harbor/HAVE_PID_FILE? & Harbor/PID_FILE = "/tmp/harbor.pid")),
	let l := list<string>("/tmp/harbor.log")
	in (Harbor/option_respond("-log-file", l),
		check_eq("option -log-file", Harbor/LOG_FILE, "/tmp/harbor.log")),
	let l := list<string>("allow-all")
	in (Harbor/option_respond("-harbor-auth", l),
		check_eq("option -harbor-auth validates mode", Harbor/AUTH_MODE, "allow-all")),
	check("option -harbor-auth rejects invalid mode",
		throws(option_respond, list<any>("-harbor-auth", list<string>("bogus")))),
	(check("option invalid port rejected",
			throws(option_respond, list<any>("-listen", list<string>("70000")))),
		check("option negative maxchild rejected",
			throws(option_respond, list<any>("-maxchild", list<string>("-1"))))),

	let h := make_handler("/item/a%20b/?x=1&name=hello+world&empty=&flag",
				list<string>())
	in (Harbor/reset_request_context(),
		let segs := Harbor/request_path_segments(h)
		in (check("path split", length(segs) = 2),
			check_eq("path percent decoding", segs[2], "a b")),
		check_eq("query value", Harbor/query_param(h, "x") as string, "1"),
		check_eq("query plus decoding", Harbor/query_param(h, "name") as string, "hello world"),
		check_eq("query empty value", Harbor/query_param(h, "empty") as string, ""),
		check_eq("query flag without equals", Harbor/query_param(h, "flag") as string, ""),
		check("query missing param is unknown", unknown?(Harbor/query_param(h, "missing"))),
		check_eq("request path strips query", Harbor/request_path(h), "/item/a%20b/")),

	let p := port!(),
		h := Http/http_handler!(p)
	in (fwrite("{\"a\":1}", p),
		set_index(p, 0),
		h.Http/headers_in :add "Content-Length: 7",
		Harbor/reset_request_context(),
		let body := Harbor/json_body(h)
		in (check("json body decoded", body % table),
			check_eq("json body value", string!((body as table)["a"]), "1")),
		check_eq("request body raw and cached", Harbor/request_body(h), "{\"a\":1}"),
		check_eq("request body second read cached", Harbor/request_body(h), "{\"a\":1}")),

	let p := port!(),
		h := Http/http_handler!(p)
	in (fwrite("{bad", p),
		set_index(p, 0),
		h.Http/headers_in :add "Content-Length: 4",
		Harbor/reset_request_context(),
		check("malformed json body raises",
			throws(Harbor/json_body, list<any>(h))),
		check("malformed json body marks bad request", Harbor/BAD_REQUEST?)),

	let pidfile := TEST_TMP /+ "/unit.pid"
	in (Harbor/PID_FILE := pidfile,
		Harbor/HAVE_PID_FILE? := true,
		shell("rm -f " /+ pidfile),
		Harbor/create_pid_file(),
		check("pid file created", isfile?(pidfile)),
		check_eq("pid file contains process pid", trim(read_file(pidfile)), string!(getpid())),
		Harbor/remove_pid_file(),
		check("pid file removed", not(isfile?(pidfile))),
		Harbor/remove_pid_file(),
		check("pid file removal is idempotent", not(isfile?(pidfile))),
		Harbor/HAVE_PID_FILE? := false)]

// --------------------------------------------------------------------
// Network integration tests
// --------------------------------------------------------------------

[test_main_server() : void ->
	let srv_port := 22000 + (getpid() mod 10000),
		logf := TEST_TMP /+ "/main.log",
		pidf := TEST_TMP /+ "/main.pid",
		srv := (configure_server(srv_port, 4, 300, "allow-all", logf, pidf, 2),
				spawn_server())
	in (check("main server accepts connections", connect_wait(srv_port, 3000)),
		check("main pid file exists", wait_file(pidf, 1500)),
		check_eq("main pid file value", trim(read_file(pidf)), string!(srv)),
		let resp := get_request(srv_port, "/ping")
		in (check_eq("GET /ping status", string!(response_status(resp)), "200"),
			check("GET /ping content-type is json",
				find(lower(resp), "content-type: application/json") > 0),
			check_eq("GET /ping body", response_body(resp), "\"pong\"")),
		let resp := get_request(srv_port, "/health")
		in (check_eq("GET /health status", string!(response_status(resp)), "200"),
			check("GET /health content-type is json",
				find(lower(resp), "content-type: application/json") > 0),
			let health := Json/decode(response_body(resp)) as table,
				kids := health["children"] as list
			in (check_eq("health status is ok", health["status"] as string, "ok"),
				check("health reports parent pid", (health["pid"] as integer) = srv),
				check("health worker has its own pid",
					(health["worker_pid"] as integer) != srv),
				check("health counts running children",
					(health["children_running"] as integer) = length(kids)),
				check("health lists at least the health worker", length(kids) >= 1),
				check("health has started counter",
					(health["children_started"] as integer) >= 1),
				check("health exposes uptime", (health["uptime_ms"] as integer) >= 0),
				let first := kids[1] as table
				in (check("health child entry has pid", first["pid"] % integer),
					check("health child entry has age", first["age_ms"] % integer)))),
		let resp := post_request(srv_port, "/health", "", "")
		in check_eq("POST /health returns 405", string!(response_status(resp)), "405"),
		shell("rm -f " /+ TEST_TMP /+ "/brief.marker"),
		let c := client!("127.0.0.1", srv_port)
		in (fwrite(make_request("GET", "/brief", "", ""), c),
			flush(c),
			check("brief handler started", wait_file(TEST_TMP /+ "/brief.marker", 1500)),
			let hr := get_request(srv_port, "/health")
			in (check_eq("health while child running status",
					string!(response_status(hr)), "200"),
				let obj := Json/decode(response_body(hr)) as table,
					kids := obj["children"] as list
				in (check("health lists active children", length(kids) >= 2),
					check("health counts active children",
						(obj["children_running"] as integer) >= 2),
					check("health total started increases",
						(obj["children_started"] as integer) >= 2))),
			let br := read_socket_until_close(c, 3000)
			in check_eq("brief request completes", response_body(br), "\"brief-ok\""),
			try fclose(c) catch any none),
		let resp := get_request(srv_port, "/missing")
		in (check_eq("unknown route returns 404", string!(response_status(resp)), "404"),
			check_eq("404 body is json error", response_body(resp), "{\"error\":\"not found\"}")),
		let resp := post_request(srv_port, "/only-get", "", "")
		in (check_eq("wrong method returns 405", string!(response_status(resp)), "405"),
			check_eq("405 body is json error", response_body(resp), "{\"error\":\"method not allowed\"}")),
		let resp := get_request(srv_port, "/only-post")
		in check_eq("405 is symmetric", string!(response_status(resp)), "405"),
		let resp := get_request(srv_port, "/item/a%20b?x=1&name=hello%20world")
		in (check_eq("path parameter route status", string!(response_status(resp)), "200"),
			let obj := Json/decode(response_body(resp)) as table
			in (check_eq("path parameter decoded", obj["id"] as string, "a b"),
				check_eq("query parameter decoded", obj["x"] as string, "1"),
				check_eq("query parameter space", obj["name"] as string, "hello world"))),
		let resp := post_request(srv_port, "/echo", "application/json", "{\"a\":1}")
		in (check_eq("POST json body status", string!(response_status(resp)), "201"),
			let obj := Json/decode(response_body(resp)) as table,
				got := obj["got"] as table
			in check_eq("POST json body value", string!(got["a"]), "1")),
		let resp := post_request(srv_port, "/echo", "application/json", "{bad")
		in (check_eq("malformed json returns 400", string!(response_status(resp)), "400"),
			check_eq("400 body is json error", response_body(resp), "{\"error\":\"bad request\"}")),
		let resp := post_request(srv_port, "/raw", "text/plain", "hello")
		in (check_eq("raw body status", string!(response_status(resp)), "200"),
			check_eq("raw body returned as json", response_body(resp), "\"hello\"")),
		let resp := get_request(srv_port, "/header")
		in (check_eq("handler content-type override status", string!(response_status(resp)), "200"),
			check("handler content-type is preserved",
				find(lower(resp), "content-type: text/plain") > 0),
			check_eq("handler response body", response_body(resp), "plain")),
		let resp := get_request(srv_port, "/boom")
		in (check_eq("handler error returns 500", string!(response_status(resp)), "500"),
			check_eq("500 body is json error", response_body(resp), "{\"error\":\"internal server error\"}")),
		let start := timer!(),
			resp := raw_http_timeout(srv_port, make_request("GET", "/hang", "", ""), 1500),
			elapsed_ms := elapsed(start)
		in (check("timed out request has no response", length(resp) = 0),
			check("timed out request is killed promptly", elapsed_ms < 1000),
			check_eq("server alive after timeout",
				response_body(get_request(srv_port, "/ping")), "\"pong\"")),
		// A few more requests exercise the GC interval (set to 2).
		check_eq("extra request 1", string!(response_status(get_request(srv_port, "/ping"))), "200"),
		check_eq("extra request 2", string!(response_status(get_request(srv_port, "/ping"))), "200"),
		check_eq("extra request 3", string!(response_status(get_request(srv_port, "/ping"))), "200"),
		try kill(srv, SIGTERM) catch any none,
		check_eq("SIGTERM exit code", string!(wait_child_code(srv, 3000)), "0"),
		check("pid file removed on SIGTERM", not(isfile?(pidf))),
		let log := read_file(logf)
		in (check("log records startup", find(log, "server started") > 0),
			check("log records child lifecycle", find(log, "child") > 0),
			check("log records timeout", find(log, "timeout") > 0),
			check("log records gc", find(log, "gc after") > 0)))]

[test_lifecycle_server() : void ->
	let srv_port := 22000 + ((getpid() + 1) mod 10000),
		logf := TEST_TMP /+ "/life.log",
		pidf := TEST_TMP /+ "/life.pid",
		marker := TEST_TMP /+ "/slow.marker",
		srv := (configure_server(srv_port, 1, 2000, "allow-all", logf, pidf, 0),
				spawn_server())
	in (check("lifecycle server accepts connections", connect_wait(srv_port, 3000)),
		shell("rm -f " /+ marker),
		let c := client!("127.0.0.1", srv_port)
		in (fwrite(make_request("GET", "/slow", "", ""), c),
			flush(c),
			check("slow handler started", wait_file(marker, 1500)),
			let ping := get_request(srv_port, "/ping")
			in (check_eq("request queued while maxchild reached",
					string!(response_status(ping)), "200"),
				let slow_resp := read_socket_until_close(c, 3000)
				in (check_eq("queued slow request completes",
						response_body(slow_resp), "\"slow-ok\""))),
			try fclose(c) catch any none),
		shell("rm -f " /+ marker),
		let c := client!("127.0.0.1", srv_port)
		in (fwrite(make_request("GET", "/slow", "", ""), c),
			flush(c),
			check("slow handler started for SIGTERM", wait_file(marker, 1500)),
			try kill(srv, SIGTERM) catch any none,
			let resp := read_socket_until_close(c, 3000)
			in check_eq("in-flight request completes during SIGTERM drain",
				response_body(resp), "\"slow-ok\""),
			try fclose(c) catch any none),
		check_eq("SIGTERM drain exit code", string!(wait_child_code(srv, 3000)), "0"),
		check("pid file removed after SIGTERM drain", not(isfile?(pidf))))]

[test_auth_server() : void ->
	let srv_port := 22000 + ((getpid() + 2) mod 10000),
		logf := TEST_TMP /+ "/auth.log",
		pidf := TEST_TMP /+ "/auth.pid",
		srv := (configure_server(srv_port, 1, 1000, "list", logf, pidf, 0),
				Harbor/ALLOWED_TOKENS :add "secret",
				spawn_server())
	in (check("auth server accepts connections", connect_wait(srv_port, 3000)),
		let resp := get_request(srv_port, "/health")
		in (check_eq("health bypasses application auth", string!(response_status(resp)), "200"),
			check_eq("health works without token",
				(Json/decode(response_body(resp)) as table)["status"] as string, "ok")),
		let resp := get_request(srv_port, "/ping")
		in check_eq("missing token returns 403", string!(response_status(resp)), "403"),
		let resp := raw_http(srv_port, make_request("GET", "/ping",
				"Authorization: Bearer wrong\r\n", ""))
		in check_eq("wrong token returns 403", string!(response_status(resp)), "403"),
		let resp := raw_http(srv_port, make_request("GET", "/ping",
				"Authorization: Bearer secret\r\n", ""))
		in (check_eq("valid token returns 200", string!(response_status(resp)), "200"),
			check_eq("valid token response", response_body(resp), "\"pong\"")),
		try kill(srv, SIGINT) catch any none,
		check_eq("SIGINT exit code", string!(wait_child_code(srv, 3000)), "3"),
		check("pid file removed after SIGINT", not(isfile?(pidf))))]

[test_debug_server() : void ->
	let srv_port := 22000 + ((getpid() + 3) mod 10000),
		logf := TEST_TMP /+ "/debug.log",
		pidf := TEST_TMP /+ "/debug.pid",
		srv := (configure_server(srv_port, 0, 0, "allow-all", logf, pidf, 0),
				spawn_server())
	in (check("debug server accepts connections", connect_wait(srv_port, 3000)),
		check_eq("maxchild 0 handles request inline",
			response_body(get_request(srv_port, "/ping")), "\"pong\""),
		let health := Json/decode(response_body(get_request(srv_port, "/health"))) as table
		in (check("debug health reports no running children",
				(health["children_running"] as integer) = 0),
			check("debug health reports no started children",
				(health["children_started"] as integer) = 0),
			check("debug health children list is empty",
				length(health["children"] as list) = 0)),
		try kill(srv, SIGHUP) catch any none,
		check_eq("SIGHUP exit code", string!(wait_child_code(srv, 3000)), "0"),
		check("pid file removed after SIGHUP", not(isfile?(pidf))))]

// --------------------------------------------------------------------
// Run
// --------------------------------------------------------------------

(TEST_TMP := "/tmp/claire_harbor_test_" /+ string!(getpid()),
 shell("rm -rf " /+ TEST_TMP /+ " && mkdir -p " /+ TEST_TMP))

(test_unit(),
 test_main_server(),
 test_lifecycle_server(),
 test_auth_server(),
 test_debug_server(),
 shell("rm -rf " /+ TEST_TMP))

(printf("\n~A passed, ~A failed\n", PASSED, FAILED))
(if (FAILED > 0) (exit(1)) else (exit(0)))
