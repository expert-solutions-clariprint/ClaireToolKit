[create_server() : listener
->  let inherited := (if WATCH_BINARY? externC("fcgi_watch::start()",integer) else -1),
        default_socket? := (CGI_SOCKET = "" & CGI_PORT <= 0)
    in (if (inherited = -2) error("Cannot initialize FastCGI -watch-dev"),
        if default_socket?
            CGI_SOCKET := "/tmp/" /+ last(explode(getenv("_"),"/")) /+ ".sock",
        if (inherited >= 0)
            let s := listener()
            in (externC("s->fd = inherited"), s)
        else if (CGI_HOST != "" & CGI_PORT > 0) server!(CGI_HOST, CGI_PORT, 10)
        else if (CGI_PORT > 0) server!(CGI_PORT)
        else (if (default_socket? & isfile?(CGI_SOCKET)) unlink(CGI_SOCKET),
              server!(CGI_SOCKET)))]

prefork:integer := 5

// Keep CLAIRE fork hooks and run one request per process.
[serve_child(s:listener) : void ->
    externC("fcgi_supervisor::worker(s->fd)"),
    let c := (try accept(s) catch any
                  (externC("if (fcgi_supervisor::idle_fd < 0) _exit(0)"),
                   close(exception!()))),
        ctx := record_port!(c)
    in (externC("fcgi_supervisor::accepted()"),
        decode_records(ctx),
        for h in sort(sort_cgi_handler @ cgi_handler,cgi_handlers)
            try apply(h.callback, list(ctx,h.callback_ctx))
            catch any (//[0] error in callback ~S // exception!()
                       ),
        fclose(ctx),
        exit(0))]

[serve() : void ->
    if (prefork < 1 | prefork > externC("fcgi_supervisor::capacity",integer))
        error("Invalid FastCGI prefork count"),
    let s := create_server(),
        count := prefork,
        idx := 0
    in (externC("fcgi_supervisor::setup()"),
        idx := externC("fcgi_supervisor::next_slot(count,s->fd)",integer),
        while (idx >= 0)
            (let pid := fork()
             in (if (pid = 0) serve_child(s)
                 else externC("fcgi_supervisor::children[idx] = pid")),
             idx := externC("fcgi_supervisor::next_slot(count,s->fd)",integer)),
        if (CGI_SOCKET != "" & CGI_PORT <= 0) unlink(CGI_SOCKET),
        exit(0))]

[script() : void
-> let //c := client!(getnev(client!()
		ctx := record_port!(stdin)
	in (decode_records(ctx),
		for h in sort(sort_cgi_handler @ cgi_handler,cgi_handlers)
			try (
				apply(h.callback, list(ctx,h.callback_ctx))
			) catch any (
				//[0] error in callback ~S // exception!()
			),
			// send_reponse(ctx),
			//[0] end process,
			fclose(ctx),
		flush(ctx),
		//[0] exit,
		exit(0))]
