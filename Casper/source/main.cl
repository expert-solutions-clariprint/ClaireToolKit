//*********************************************************************
//* CLAIRE                                            Sylvain Benilan *
//* main.cl                                                           *
//* Copyright (C) 2000 - 2004 xl. All Rights Reserved                 *
//*********************************************************************


/*********************************************************************/
/** global                                                           */
/*********************************************************************/

CASPER?:boolean := false
TRACE_PENDING?:boolean := false
MAX_PENDING:integer := 256
PENDING_TIMEOUT:integer := 5000
Pending :: tuple(socket, integer) // connection and monotonic enqueue time in ms

ALLOWED:string := "*"           //<sb> subset of acceptable connection address
LISTEN_PORT:integer := 10000    //<sb> the port on which the parent server listen
UNIX_SOCKET:string := ""		//<sb> the UNIX domain socket to use for the listener
TIMEOUT:integer := 30000        //<sb> parent kills a child that exceed this delay
MAX_CHILD:integer := 0          //<sb> max allowed children at a time
LOG_FILE:string := ""           //<sb> a file where to write logging info
PID_FILE:string := ""           //<sb> a file where to store parent pid - let admin know our pid
HAVE_PID_FILE?:boolean := false //<sb> a file where to store parent pid - let admin know our pid
NCHILD:integer := 0             //<sb> amount of running children
DEBUG_MODE?:boolean := false    //<sb> debug mode means no fork and single child
Child :: tuple(integer, float)  //<sb> child struct (pid, start time)
TIMEOUTED_CHILDREN:list[Child] := list<Child>() //<sb> a list filled with children that have reach timeout


/*********************************************************************/
/** login                                                            */
/*********************************************************************/

passwd <: import()
(c_interface(passwd, "struct passwd *"))
[getpwnam(username:string) : passwd -> function!(getpwnam)]

[init_user(username:string) : void ->
	//[-100] == Change privilege for user ~A // username,
	let pw := getpwnam(username)
	in (if externC("(pw == NULL ? CTRUE : CFALSE)", boolean)
			externC("Cerrorno(74,_string_(\"getpwnam\"),0)"),
		if externC("(setgid(pw->pw_gid) ? CTRUE : CFALSE)", boolean)
			externC("Cerrorno(74,_string_(\"setgid\"),0)"),
		if externC("(setuid(pw->pw_uid) ? CTRUE : CFALSE)", boolean)
			externC("Cerrorno(74,_string_(\"setuid\"),0)"))]
		

/*********************************************************************/
/** signals handlers                                                 */
/*********************************************************************/

SIGINT?:boolean := false
[sigint_handler() : void ->
	signal(SIGINT, SIG_IGN),
	SIGINT? := true]

SIGHUP?:boolean := false
[sighup_handler() : void ->
	signal(SIGHUP, SIG_IGN),
	SIGHUP? := true]

SIGTERM?:boolean := false
[sigterm_handler() : void ->
	signal(SIGTERM, SIG_IGN),
	SIGTERM? := true]


/*********************************************************************/
/** server initialization                                            */
/*********************************************************************/

option_usage(self:{"-max-pending"}) : tuple(string,string,string) ->
    tuple("Queue capacity", "-max-pending <n>", "Maximum accepted sockets waiting for a child (default 256).")

option_usage(self:{"-pending-timeout"}) : tuple(string,string,string) ->
    tuple("Queue timeout", "-pending-timeout <ms>", "Maximum wait before dispatch in milliseconds (default 5000).")

[queue_argument(l:list) : integer ->
    (if (not(l) | length(l[1]) > 9 | not(digit?(l[1])) | integer!(l[1]) < 1)
        invalid_option_argument(),
     let n := integer!(l[1]) in (l << 1, n))]

[option_respond(self:{"-max-pending"}, l:list) : void -> MAX_PENDING := queue_argument(l)]
[option_respond(self:{"-pending-timeout"}, l:list) : void -> PENDING_TIMEOUT := queue_argument(l)]

option_usage(self:{"-trace-pending"}) : tuple(string,string,string) ->
	tuple("Pending queue", "-trace-pending", "Trace queue transitions to stderr using monotonic time.")

[option_respond(self:{"-trace-pending"}, l:list) : void -> TRACE_PENDING? := true]

option_usage(self:{"-casper"}) : tuple(string,string,string) ->
	tuple("Start casper", "-casper", "Runs a casper server loop.")

option_usage(self:{"-su"}) : tuple(string,string,string) ->
	tuple("Set User", "-su <u:user>",
			"Run under specified user privilege.")

option_usage(self:{"-allow-ip"}) : tuple(string,string,string) ->
	tuple("Firewall", "-allow-ip <mask:wildcard>",
			"Filter connection based on an ip <mask>.")

option_usage(self:{"-listen"}) : tuple(string,string,string) ->
	tuple("Port", "-listen <port:integer>",
			"Sets the listening port (default 10000).")

option_usage(self:{"-unix-socket"}) : tuple(string,string,string) ->
	tuple("Port", "-unix-socket <file:path>",
			"Sets the file for the UNIX domain socket to use for the listener.")

option_usage(self:{"-maxchild"}) : tuple(string,string,string) ->
	tuple("Request", "-maxchild <n:integer>",
			"Number of simultaneous children. When 0 the " /+
			"request is handled by the parent (debug mode).")

option_usage(self:{"-timeout"}) : tuple(string,string,string) ->
	tuple("Timeout", "-timeout <ms:integer>",
			"Sets the maximum execution duration for a request to " /+
			"<ms> milliseconds (default 30000).")


option_usage(self:{"-log-file"}) : tuple(string,string,string) ->
	tuple("Log file", "-log-file <file:path>",
			"Redirect log lines to <file> (default is standard output).")

option_usage(self:{"-pid-file"}) : tuple(string,string,string) ->
	tuple("pid file", "-pid-file <file:path>",
			"Produce a pid file.")

[option_respond(self:{"-casper"},l: list) : void -> CASPER? := true]

option_respond(self:{"-su"},l: list) : void ->
	(if not(l) invalid_option_argument(),
	init_user(l[1]),
	l << 1)

option_respond(self:{"-allow-ip"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	ALLOWED := l[1],
	l << 1)

option_respond(self:{"-listen"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	LISTEN_PORT := integer!(l[1]),
	l << 1)

option_respond(self:{"-unix-socket"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	UNIX_SOCKET := l[1],
	l << 1)

option_respond(self:{"-timeout"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	TIMEOUT := integer!(l[1]),
	l << 1)

option_respond(self:{"-maxchild"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	MAX_CHILD := integer!(l[1]),
	l << 1)

option_respond(self:{"-log-file"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	LOG_FILE := l[1],
	l << 1)

option_respond(self:{"-pid-file"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	PID_FILE := l[1],
	HAVE_PID_FILE? := true,
	l << 1)


[create_pid_file() : void ->
	if HAVE_PID_FILE?
		(if isfile?(PID_FILE)
			(printf("**** CASPER: stale pid file ~A overwritten\n", PID_FILE)),
		let pidfile := fopen(PID_FILE, "w")
		in (printf(pidfile, "~S", getpid()),
			fclose(pidfile)))]

//<sb> remove the pid file idempotently: a stop script or service manager may
// already have removed it while waiting for SIGTERM/SIGHUP completion.
[remove_pid_file() : void ->
	if HAVE_PID_FILE?
		try
			(if isfile?(PID_FILE) unlink(PID_FILE))
		catch any none]


/*********************************************************************/
/** logging                                                          */
/*********************************************************************/


//<sb> add a new line in the log file
[add_log(self:string, l:list) : void ->
	try 
		let old := use_as_output(fopen(LOG_FILE,"a"))
		in (printf("[~S/~S] ", NCHILD, MAX_CHILD),
			format(self, l),
			printf(" [~A]\n", strftime("%d/%b/%Y:%X", now())),
			fclose(use_as_output(old)))
	catch any
		(printf(stderr, "[~S/~S] ", NCHILD, MAX_CHILD),
		let p := use_as_output(stderr)
		in (format(self, l),
			use_as_output(p)),
		printf(stderr, " [~A]\n", strftime("%d/%b/%Y:%X", now())))]


/*********************************************************************/
/** server loop                                                      */
/*********************************************************************/


//<sb> check for a new connection that is allowed
// reject other
[some_connection(s:listener) : (port U {unknown}) ->
	read!(s),
	if (select?(10) & readable?(s))
		let c := accept(s)
		in (if not(match_wildcard?(c.Core/address, ALLOWED))
				(add_log("Unallowed connection attempted from ~S", list(c)),
				fclose(c),
				unknown)
			else c)
	else unknown]



//<sb> check if any of our child has exited
// and if any remove it from the children list
// then test whether some child has reached a timeout
// and kill them brutaly
[check_children(children:list[Child]) : void ->
	//<sb> check for terminated children
	try while true
		let (exit_status, child, x) := waitpid(-1, false)
		in (if (exit_status != WRUNNING)
				(when c := some(c in children|c[1] = child)
				in (children :delete c,
					NCHILD :- 1),
				add_log("Child with pid ~S terminated [~S, ~S]", list(child, exit_status, x)))
			else break())
	catch any none,
	//<sb> check for timeouted children
	for i in (1 .. length(children))
		(if (elapsed(children[i][2]) > TIMEOUT)
			(try kill(children[i][1]) //<sb> kill perform waitpid
			catch any none,
			NCHILD :- 1,
			add_log("Child with pid ~S reached timeout [~S > ~S]",
						list(children[i][1], elapsed(children[i][2]), TIMEOUT)), 
			TIMEOUTED_CHILDREN :add children[i])),
	for k in TIMEOUTED_CHILDREN children :delete k,
	shrink(TIMEOUTED_CHILDREN, 0)]


NULL_CHAR :: make_string(1,'\0')

[private/is_env_name_char(c:char) : boolean ->
	let code := integer!(c)
	in ((code >= 48 & code <= 57) | (code >= 65 & code <= 90) |
		(code >= 97 & code <= 122) | code = 95)]

[private/is_env_name_start(c:char) : boolean ->
	let code := integer!(c)
	in ((code >= 65 & code <= 90) | (code >= 97 & code <= 122) | code = 95)]

[private/valid_env_name?(env_name:string) : boolean ->
	if (length(env_name) = 0 | not(is_env_name_start(env_name[1])))
		false
	else
		let ok? := true
		in (for i in (2 .. length(env_name))
				(if not(is_env_name_char(env_name[i]))
					ok? := false),
			ok?)]

[private/blocked_env_name?(env_name:string) : boolean ->
	(env_name = "IFS" | env_name = "ENV" | env_name = "BASH_ENV" |
	 env_name = "SHELLOPTS" | env_name = "BASHOPTS" | env_name = "GLOBIGNORE" |
	 env_name = "PROMPT_COMMAND" | env_name = "PYTHONPATH" | env_name = "PERL5LIB" |
	 env_name = "RUBYLIB" | env_name = "NODE_OPTIONS" |
	 substring(env_name, 1, 3) = "LD_" | substring(env_name, 1, 5) = "DYLD_")]

//<sb> read a casper env header that contains
// some vardef terminated by a double '\0'
// e.g: varname1=value1\0 ... varnameN=valueN\0\0
// Remote environment is filtered: variable names must be valid and
// dangerous loader/shell variables are ignored.
[read_environment(c:port) : void ->
	let count := 0
	in (while (not(eof?(c)) & count < 1024)
			(let vdef := freadline(c, NULL_CHAR)
			in (if (length(vdef) = 0) break(),
				count :+ 1,
				let eqpos := find(vdef, "=")
				in (if (eqpos > 1 & length(vdef) <= 16384)
						(let env_name := substring(vdef, 1, eqpos - 1)
						in (if (valid_env_name?(env_name) & not(blocked_env_name?(env_name)))
								setenv(vdef)))))))]

// Master only. Record the actual FIFO length after each change, before fork.
[trace_pending(delta:integer, depth:integer, active:integer) : void ->
    externC("{
        struct timespec stamp;
        if (clock_gettime(CLOCK_MONOTONIC, &stamp) == 0)
            fprintf(stderr, \"CASPER_PENDING %lld %d %d %d\\n\",
                (long long)stamp.tv_sec * 1000000000LL + stamp.tv_nsec,
                (int)delta, (int)depth, (int)active);
    }")]

[queue_time() : integer ->
    let ticks := 0
    in (externC("{
        struct timespec t;
        if (clock_gettime(CLOCK_MONOTONIC, &t)) Cerrorno(74,_string_(\"clock_gettime\"),0);
        ticks = (long long)t.tv_sec * 1000 + t.tv_nsec / 1000000;
    }"), ticks)]

// Never block the master on an overloaded or disconnected CGI client.
[reject_pending(c:socket, expired?:boolean) : void ->
    (if TRACE_PENDING?
        (if expired? printf(stderr, "CASPER_REJECT timeout\n")
         else printf(stderr, "CASPER_REJECT full\n")),
     externC("{
        static const char msg[] = \"Status: 503 Service Unavailable\\r\\nContent-Type: text/plain\\r\\nContent-Length: 0\\r\\n\\r\\n\";
        #ifdef MSG_NOSIGNAL
        (void)send(c->fd, msg, sizeof(msg)-1, MSG_DONTWAIT | MSG_NOSIGNAL);
        #elif defined(SO_NOSIGPIPE)
        int yes = 1;
        if (!setsockopt(c->fd, SOL_SOCKET, SO_NOSIGPIPE, &yes, sizeof(yes)))
            (void)send(c->fd, msg, sizeof(msg)-1, MSG_DONTWAIT);
        #endif
        (void)shutdown(c->fd, SHUT_WR);
     }"),
     fclose(c))]

// Equal budgets and FIFO order mean that expired entries form a prefix.
[expire_pending(pending:list[Pending], active:integer) : void ->
    while (pending & queue_time() - pending[1][2] >= PENDING_TIMEOUT)
        let item := pending[1]
        in (pending :delete item,
            if TRACE_PENDING? trace_pending(-1, length(pending), active),
            reject_pending(item[1], true))]

//<sb> fork as much as possible children (MAX_CHILD)
// and process the request from the child
[process_pending(s:listener, server_closed?:boolean, pending:list[Pending], children:list[Child]) : void ->
	while (pending & (expire_pending(pending, length(children)), pending) &
           (MAX_CHILD = 0 | length(children) < MAX_CHILD))
		let item := pending[1], c := item[1]
		in (pending :delete item, //<sb> we found a slot for this child, remove from the pending list
			if TRACE_PENDING? trace_pending(-1, length(pending), length(children)),
			try
				(if (not(DEBUG_MODE?) & forker?())
					(fclose(c), //<sb> let the child deal with its socket
					NCHILD :+ 1,
					add_log("New child forked with pid ~S", list(forked())),
					children :add tuple(forked(), timer!())) //<sb> add this child to our running child list
				else
					(//<sb> childs should ignore SIGINT/SIGHUP
					if not(DEBUG_MODE?)
						(signal(SIGINT, SIG_IGN),
						signal(SIGHUP, SIG_IGN),
						//<sb> the child must terminate on SIGTERM (timeout or parent kill)
						signal(SIGTERM, SIG_DFL)),
					//<sb> we first close any parent socket we don't use
					if not(server_closed?) fclose(s),
					for o in pending fclose(o[1]),
					//<sb> then we free parent pointers
					shrink(pending, 0),
					shrink(children, 0),
					//<sb> init client socket buffer for performance issue
					//set_send_size(c, 4096),
					try (read_environment(c), // extract environment
						if eof?(c) exit(1), // the connection has been closed ?!
						//[-100] == Call WCL main,
						Wcl/wcl_main(c, c))
					catch any
						(add_log("CASPER ERROR: ~S", list(exception!()))
						///[-100] == CASPER error: ~S // exception!()
						),
					try
						(//[-100] == CASPER close connection on ~S // c,
						linger(c))
					catch any none,
					//<sb> child can now exit
					exit(0)))
			catch any
				(add_log("Failed to fork process for connection ~S", list(c)),
				fclose(c)))]


/*********************************************************************/
/** server main                                                      */
/*********************************************************************/
	

[casper_loop() : void ->
	DEBUG_MODE? := (MAX_CHILD = 0),
	let depth := FastCgi/LISTEN_QUEUE_DEPTH,
		s := (if (length(UNIX_SOCKET) > 0)
					(if isfile?(UNIX_SOCKET)
						unlink(UNIX_SOCKET),
					server!(UNIX_SOCKET, -1, depth))
				else server!("", LISTEN_PORT, depth)),
		closed? := false,
		children := list<Child>(),
		pending := list<Pending>()
	in (if (length(UNIX_SOCKET) > 0)
			printf("**** CASPER: start server on UNIX domain socket ~A\n", UNIX_SOCKET)
		else
			printf("**** CASPER: start server on port ~S\n", LISTEN_PORT),
		signal(SIGINT, sigint_handler),
		signal(SIGHUP, sighup_handler),
		signal(SIGTERM, sigterm_handler),
		
		if not(DEBUG_MODE?) create_pid_file()
		else if HAVE_PID_FILE?
			printf("**** CASPER: pid file is ignored in debug mode\n"),
		
		//<sb> enter server loop
		while (not(SIGINT?) & //<sb> SIGINT raised, abort
				not((SIGHUP? | SIGTERM?) & closed? & not(pending) & not(children))) //<sb> SIGHUP/SIGTERM raised, wait for all termination
			(if not(SIGHUP? | SIGTERM?)
				(when c := some_connection(s)
				in (expire_pending(pending, length(children)),
                    if (length(pending) >= MAX_PENDING) reject_pending(c as socket, false)
                    else (pending :add tuple(c as socket, queue_time()),
                          if TRACE_PENDING? trace_pending(1, length(pending), length(children)))))
			else if not(closed?)
				(//<sb> SIGHUP/SIGTERM raised, do not accept any more connection and close server socket
				printf("**** ~A raised\nWait for ~S pending and ~S children\n",
						(if SIGTERM? "SIGTERM" else "SIGHUP"),
						length(pending), length(children)),
				fclose(s),
				closed? := true),
			if children check_children(children),
			if pending process_pending(s, closed?, pending, children)),
		
		//<sb> remove our pid file (idempotent: stop scripts may have removed it)
		if (not(DEBUG_MODE?) & HAVE_PID_FILE?)
			remove_pid_file(),
		
		//<sb> handle ^C termination
		if SIGINT?
			(printf("**** SIGINT raised\nKill ~S pending and ~S children\n", length(pending), length(children)),
			if children
				(add_log("Received SIGINT kill all children", list()),
				for c in children
					try kill(c[1]) //<sb> kill perform waitpid
					catch any none),
			for entry in pending fclose(entry[1]),
			if not(closed?) fclose(s),
			exit(3)),
		
		//<sb> handle proper termination (SIGHUP or SIGTERM from a service manager)
		if (SIGHUP? | SIGTERM?)
			exit(0))]


[option_parsed() : void ->
	if CASPER?
		try casper_loop()
		catch any
			(printf("**** CASPER failure:\n~S\n", exception!()),
			exit(1))]

