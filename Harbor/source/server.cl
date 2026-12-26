/**
    Harbor server: pre-forked HTTP API server lifecycle.

    author: Xavier Pechoultres <x.pechoultres@expert-solutions.fr>
*/

MAX_CHILDREN:integer := 10       // max simultaneous children (0 = no fork, debug mode)
TIMEOUT:integer := 30000         // child timeout in milliseconds (0 = disabled)
SERVER_PORT:integer := 9090      // default listen port
SERVER_SOCKET:string := ""       // optional UNIX socket path
SERVER_SSL?:boolean := false     // wrap accepted connections in TLS
SSL_CERT_FILE:string := ""       // server certificate/chain PEM file
SSL_KEY_FILE:string := ""        // server private key PEM file
SERVER_SSL_CONTEXT:(Openssl/ssl_context U {unknown}) := unknown
SERVE?:boolean := false          // active server mode
PID_FILE:string := ""            // optional PID file path
HAVE_PID_FILE?:boolean := false
LOG_FILE:string := ""            // optional log file path
NCHILD:integer := 0              // number of running children
GC_INTERVAL:integer := 100       // run gc() every N accepted connections (0 = disabled)
CONNECTION_COUNT:integer := 0
GC_RUNS:integer := 0

Child :: tuple(integer, float)
CHILDREN_STARTED:integer := 0    // total worker children forked since server start
CHILDREN_SNAPSHOT:list[Child] := list<Child>() // parent children as seen by the current worker
IS_WORKER_CHILD?:boolean := false
SERVER_PID:integer := 0
SERVER_START_TIME:float := 0.0

SIGINT?:boolean := false
SIGHUP?:boolean := false
SIGTERM?:boolean := false

[sigint_handler() : void ->
	signal(SIGINT, SIG_IGN),
	SIGINT? := true]

[sighup_handler() : void ->
	signal(SIGHUP, SIG_IGN),
	SIGHUP? := true]

[sigterm_handler() : void ->
	signal(SIGTERM, SIG_IGN),
	SIGTERM? := true]

// --------------------------------------------------------------------
// Command line options
// --------------------------------------------------------------------

option_usage(self:{"-serve"}) : tuple(string,string,string) ->
	tuple("Start Harbor", "-serve",
			"Runs the Harbor HTTP API server loop.")

option_usage(self:{"-listen", "-listen-port"}) : tuple(string,string,string) ->
	tuple("Listen port", "-listen <port:integer>",
			"Sets the listening TCP port (default 9090).")

option_usage(self:{"-listen-socket", "-unix-socket"}) : tuple(string,string,string) ->
	tuple("UNIX socket", "-listen-socket <file:path>",
			"Listens on a UNIX domain socket instead of a TCP port.")

option_usage(self:{"-listen-ssl"}) : tuple(string,string,string) ->
	tuple("HTTPS port", "-listen-ssl <port:integer>",
			"Listens on a TLS TCP port (requires -ssl-cert and -ssl-key).")

option_usage(self:{"-ssl-cert"}) : tuple(string,string,string) ->
	tuple("TLS certificate", "-ssl-cert <file:path>",
			"PEM certificate chain file used for TLS listening.")

option_usage(self:{"-ssl-key"}) : tuple(string,string,string) ->
	tuple("TLS key", "-ssl-key <file:path>",
			"PEM private key file used for TLS listening.")

option_usage(self:{"-maxchild"}) : tuple(string,string,string) ->
	tuple("Children", "-maxchild <n:integer>",
			"Number of simultaneous worker processes (default 10, 0 disables forking).")

option_usage(self:{"-timeout"}) : tuple(string,string,string) ->
	tuple("Timeout", "-timeout <ms:integer>",
			"Maximum duration of a request in milliseconds before its worker is killed (default 30000, 0 disables).")

option_usage(self:{"-pid-file"}) : tuple(string,string,string) ->
	tuple("PID file", "-pid-file <file:path>",
			"Writes the server process PID to <file> and removes it on shutdown.")

option_usage(self:{"-log-file"}) : tuple(string,string,string) ->
	tuple("Log file", "-log-file <file:path>",
			"Appends server log lines to <file> instead of standard error.")

[private/parse_port(s:string) : integer ->
	let port := integer!(s)
	in (if (port < 1 | port > 65535)
			error("Harbor: invalid listen port ~S", s),
		port)]

[option_respond(self:{"-listen"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	SERVER_PORT := parse_port(l[1]),
	l << 1)]

[option_respond(self:{"-listen-port"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	SERVER_PORT := parse_port(l[1]),
	l << 1)]

[option_respond(self:{"-listen-socket"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	SERVER_SOCKET := l[1],
	l << 1)]

[option_respond(self:{"-unix-socket"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	SERVER_SOCKET := l[1],
	l << 1)]

[option_respond(self:{"-listen-ssl"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	SERVER_PORT := parse_port(l[1]),
	SERVER_SSL? := true,
	l << 1)]

[option_respond(self:{"-ssl-cert"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	SSL_CERT_FILE := l[1],
	SERVER_SSL? := true,
	l << 1)]

[option_respond(self:{"-ssl-key"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	SSL_KEY_FILE := l[1],
	SERVER_SSL? := true,
	l << 1)]

[option_respond(self:{"-serve"}, l:list) : void ->
	SERVE? := true]

[option_respond(self:{"-maxchild"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	let n := integer!(l[1])
	in (if (n < 0) error("Harbor: invalid maxchild value ~S", l[1]),
		MAX_CHILDREN := n,
		l << 1))]

[option_respond(self:{"-timeout"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	let n := integer!(l[1])
	in (if (n < 0) error("Harbor: invalid timeout value ~S", l[1]),
		TIMEOUT := n,
		l << 1))]

[option_respond(self:{"-pid-file"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	PID_FILE := l[1],
	HAVE_PID_FILE? := true,
	l << 1)]

[option_respond(self:{"-log-file"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	LOG_FILE := l[1],
	l << 1)]

// --------------------------------------------------------------------
// PID file and logging
// --------------------------------------------------------------------

[create_pid_file() : void ->
	if HAVE_PID_FILE?
		(if isfile?(PID_FILE)
			add_log("stale pid file ~A overwritten", list(PID_FILE)),
		let pidfile := fopen(PID_FILE, "w")
		in (printf(pidfile, "~S", getpid()),
			fclose(pidfile)))]

[remove_pid_file() : void ->
	if HAVE_PID_FILE?
		try
			(if isfile?(PID_FILE) unlink(PID_FILE))
		catch any none]

[add_log(self:string, l:list) : void ->
	let line := (print_in_string(), format(self, l), end_of_string()),
		stamp := strftime("%d/%b/%Y:%X", now())
	in (if (length(LOG_FILE) > 0)
			try
				let f := fopen(LOG_FILE, "a")
				in (printf(f, "[~S/~S] ~A [~A]\n", NCHILD, MAX_CHILDREN, line, stamp),
					fclose(f))
			catch any
				printf(stderr, "[~S/~S] ~A [~A]\n", NCHILD, MAX_CHILDREN, line, stamp)
		else printf(stderr, "[~S/~S] ~A [~A]\n", NCHILD, MAX_CHILDREN, line, stamp))]

// --------------------------------------------------------------------
// Server loop
// --------------------------------------------------------------------

[private/some_connection(s:listener) : (port U {unknown}) ->
	read!(s),
	if (select?(10) & readable?(s))
		accept(s)
	else unknown]

[private/check_children(children:list[Child]) : void ->
	// Reap terminated children.
	try while true
		let (exit_status, child, x) := waitpid(-1, false)
		in (if (exit_status != WRUNNING)
				(when c := some(c in children | c[1] = child)
				in (children :delete c,
					add_log("child ~S terminated [~S]", list(child, exit_status)))
				// Statuses for children already removed (timeout/SIGINT) are ignored.
				)
			else break())
	catch any none,
	// Kill children that exceeded TIMEOUT.
	let timed_out := list<Child>()
	in (if (TIMEOUT > 0)
			(for c in children
				(let age := elapsed(c[2])
				in (if (age > TIMEOUT)
						(timed_out :add c,
						add_log("child ~S reached timeout [~S > ~S]",
								list(c[1], age, TIMEOUT)))))),
		for c in timed_out
			(try kill(c[1]) catch any none,
			children :delete c,
			add_log("child ~S killed after timeout", list(c[1]))),
		NCHILD := length(children))]

[health_data() : table ->
	let active := list<any>()
	in (for c in CHILDREN_SNAPSHOT
			(let item := Json/table!()
			in (item["pid"] := c[1],
				item["age_ms"] := elapsed(c[2]),
				active :add item)),
		if IS_WORKER_CHILD?
			(let item := Json/table!()
			in (item["pid"] := getpid(),
				item["age_ms"] := 0,
				active :add item)),
		let body := Json/table!(),
			started := CHILDREN_STARTED + (if IS_WORKER_CHILD? 1 else 0)
		in (body["status"] := "ok",
			body["pid"] := SERVER_PID,
			body["worker_pid"] := getpid(),
			body["uptime_ms"] := elapsed(SERVER_START_TIME),
			body["max_children"] := MAX_CHILDREN,
			body["children_running"] := length(active),
			body["children_started"] := started,
			body["children"] := active,
			body))]

[private/dispatch_api(req:Http/http_handler) : void ->
	let paths := request_path_segments(req),
		method := lower(req.Http/http_method),
		params := list<any>(req, method)
	in (for p in paths params :add p,
		if (length(paths) = 1 & paths[1] = "health" & not(api_path_exists?(params)))
			(if (method = "get")
				send_json(req, 200, health_data())
			else send_error(req, 405, "method not allowed"))
		else if not(verify_request_signature?(req))
			(add_log("signature rejected: ~A", list(SIGNATURE_ERROR)),
			send_error(req, 401, "invalid signature"))
		else if not(apply(check?, params))
			send_error(req, 403, "forbidden")
		else if not(api_path_exists?(params))
			send_error(req, 404, "not found")
		else if not(api_route_exists?(params))
			send_error(req, 405, "method not allowed")
		else try
			apply(api, params)
		catch any
			(let err := exception!()
			in (add_log("API error: ~S", list(err)),
				if not(req.Http/headers_out_sent?)
					(if BAD_REQUEST?
						send_error(req, 400, "bad request")
					else send_error(req, 500, "internal server error")))))]

[private/process_request(c:port) : void ->
	reset_request_context(),
	let hdl := Http/http_handler!(c)
	in (try
			(hdl.Http/is_server? := true,
			Http/parse_input(hdl),
			let rid := http_header_value(hdl, "X-Harbor-Request-Id")
			in (if known?(rid) CURRENT_REQUEST_ID := trim(rid as string)),
			Http/force_content_length(hdl),
			let old_cout := use_as_output(hdl)
			in (try
					dispatch_api(hdl)
				catch any
					(add_log("request dispatch error: ~S", list(exception!())),
					if not(hdl.Http/headers_out_sent?)
						(if BAD_REQUEST?
							send_error(hdl, 400, "bad request")
						else send_error(hdl, 500, "internal server error"))),
				use_as_output(old_cout)),
			Http/terminate_http_response(hdl),
			fclose(hdl))
		catch any
			(add_log("connection error: ~S", list(exception!())),
			try
				(if not(hdl.Http/headers_out_sent?)
					(send_error(hdl, 400, "bad request"),
					Http/terminate_http_response(hdl)),
				fclose(hdl))
			catch any none))]

[private/accept_transport(c:port) : port ->
	if SERVER_SSL?
		Openssl/ssl_accept(c as socket, SERVER_SSL_CONTEXT as Openssl/ssl_context)
	else c]

[private/run_worker(c:port, s:listener) : void ->
	IS_WORKER_CHILD? := true,
	try
		(signal(SIGINT, SIG_IGN),
		signal(SIGHUP, SIG_IGN),
		signal(SIGTERM, SIG_DFL),
		signal(SIGPIPE, SIG_IGN),
		try fclose(s) catch any none,
		process_request(accept_transport(c)))
	catch any
		add_log("worker error: ~S", list(exception!())),
	exit(0)]

[private/handle_worker_connection(c:port, s:listener, children:list[Child]) : void ->
	CHILDREN_SNAPSHOT := copy(children),
	if (MAX_CHILDREN = 0)
		(IS_WORKER_CHILD? := false,
		try
			process_request(accept_transport(c))
		catch any
			(add_log("connection error: ~S", list(exception!())),
			try fclose(c) catch any none))
	else
		try
			(if (forker?())
				(fclose(c),
				let child_pid := forked()
				in (children :add tuple(child_pid, timer!()),
					CHILDREN_STARTED :+ 1,
					NCHILD := length(children),
					add_log("child ~S started", list(child_pid))))
			else
				// Child: the parent keeps the listener and reaps us.
				run_worker(c, s))
		catch any
			(add_log("failed to fork connection: ~S", list(exception!())),
			try fclose(c) catch any none)]

// @doc Server
// Start the Harbor pre-forked API server.
[start_server() : void ->
	let s := (if (length(SERVER_SOCKET) > 0)
					(if isfile?(SERVER_SOCKET)
						unlink(SERVER_SOCKET),
					server!(SERVER_SOCKET))
				else server!(SERVER_PORT)),
		children := list<Child>(),
		closed? := false
	in (NCHILD := 0,
		CONNECTION_COUNT := 0,
		GC_RUNS := 0,
		CHILDREN_STARTED := 0,
		CHILDREN_SNAPSHOT := list<Child>(),
		IS_WORKER_CHILD? := false,
		SERVER_PID := getpid(),
		SERVER_START_TIME := timer!(),
		if SERVER_SSL?
			(if (length(SSL_CERT_FILE) = 0 | length(SSL_KEY_FILE) = 0)
				error("Harbor: SSL listening requires -ssl-cert and -ssl-key"),
			SERVER_SSL_CONTEXT := Openssl/ssl_context!(SSL_CERT_FILE, SSL_KEY_FILE))
		else SERVER_SSL_CONTEXT := unknown,
		SIGINT? := false,
		SIGHUP? := false,
		SIGTERM? := false,
		signal(SIGPIPE, SIG_IGN),
		signal(SIGINT, sigint_handler),
		signal(SIGHUP, sighup_handler),
		signal(SIGTERM, sigterm_handler),
		if (SIGNATURE_MODE != "off" &
				length(REQUEST_SIGNING_KEY) = 0 & length(RESPONSE_SIGNING_KEY) = 0)
			error("Harbor: signature mode ~S requires REQUEST_SIGNING_KEY or RESPONSE_SIGNING_KEY", SIGNATURE_MODE),
		if HAVE_PID_FILE? create_pid_file(),
		add_log("server started on ~A",
				list((if (length(SERVER_SOCKET) > 0)
							"socket " /+ SERVER_SOCKET
						else "port " /+ string!(SERVER_PORT) /+
							(if SERVER_SSL? " (TLS)" else "")))),
		while (not(SIGINT?) &
				not((SIGHUP? | SIGTERM?) & closed? & not(children)))
			(if children check_children(children),
			if not(SIGHUP? | SIGTERM?)
				(if (MAX_CHILDREN = 0 | length(children) < MAX_CHILDREN)
					(when c := some_connection(s)
					in (handle_worker_connection(c, s, children),
						CONNECTION_COUNT :+ 1,
						if (GC_INTERVAL > 0 & (CONNECTION_COUNT mod GC_INTERVAL) = 0)
							(gc(),
							GC_RUNS :+ 1,
							add_log("gc after ~S connections", list(CONNECTION_COUNT)))))
				else sleep(10))
			else if not(closed?)
				(// Stop accepting and let active children finish.
				add_log("~A raised, waiting for ~S children",
						list((if SIGTERM? "SIGTERM" else "SIGHUP"), length(children))),
				try fclose(s) catch any none,
				closed? := true),
			if ((SIGHUP? | SIGTERM?) & children) sleep(10)),
		// Cleanup.
		remove_pid_file(),
		if SIGINT?
			(add_log("SIGINT raised, killing ~S children", list(length(children))),
			for c in children
				try kill(c[1]) catch any none,
			if not(closed?) (try fclose(s) catch any none),
			add_log("server stopped by SIGINT", list()),
			exit(3)),
		add_log("server stopped", list()),
		exit(0))]

/*
   Harbor server option callback
*/
[option_parsed() : void ->
	if SERVE?
		try start_server()
		catch any
			(let msg := (print_in_string(), format("HARBOR failure: ~S", list(exception!())), end_of_string())
			in (if (length(LOG_FILE) > 0)
					add_log("HARBOR failure: ~S", list(exception!()))
				else printf(stderr, "**** ~A\n", msg),
				exit(1)))]
