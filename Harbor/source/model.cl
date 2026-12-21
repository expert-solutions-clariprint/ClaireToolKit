
HTTP_METHODS :: {"get","post","put","delete","patch","copy","head"}  // supported HTTP methods

// @doc API
// Base REST API handler
[api(req:Http/http_handler, http_method:string) : void
->  echo("Register API method " /+ http_method /+ " for path " /+ req.Http/http_url)]


// @doc API
// Base REST API handler
[api(req:Http/http_handler, http_method:string, path:string) : void
->  echo("Register API method " /+ http_method /+ " for path " /+ req.Http/http_url)]

(open(api) := 3)

// @doc API
// TEST REST API handler
// called by doing au HTTP request to /test/myapi
[api(req:Http/http_handler, http_method:string, path:{"test"}, api:string) : void
->  printf("call ~S on test API ~S ",http_method, api)]

// @doc API
// The well known ping pong API
[api(req:Http/http_handler, http_method:string, path:{"ping"}) : void
-> echo("\"pong\"")]

// @doc API
// The well known ping pong API
[api(req:Http/http_handler, http_method:{"post"}, path:{"ping"}) : void
-> echo("pong post")]

token_is_valid? :: property()
(open(token_is_valid?) := 3)

AUTHORISATION_MODES :: list("none","bearer","list","allow-all")
AUTH_MODE:string := "none"  // default deny: configure explicitly ("allow-all", "bearer" or "list")

ALLOWED_TOKENS:list[string] :=  list<string>()   // used if AUTH_MODE is "list"

[check?(req:Http/http_handler, http_method:string,args:listargs) : boolean
-> if (AUTH_MODE = "none") false
    else if (AUTH_MODE = "allow-all") true
    else if (AUTH_MODE = "list") bearer(req) % ALLOWED_TOKENS
    else if (AUTH_MODE = "bearer") apply(token_is_valid?, bearer(req))
    else false]

(open(check?) := 3)

[setAuthMode(mode:string) : void ->
	let m := lower(trim(mode))
	in (if not(m % AUTHORISATION_MODES)
			error("Harbor: unknown authorization mode ~S (expected one of ~A)", mode, AUTHORISATION_MODES),
		AUTH_MODE := m)]

[bearer(req:Http/http_handler) : string
->  let auth_header := Http/get_http_header_in(req, "Authorization")
    in (if not(known?(auth_header)) ""
        else let parts := explode(auth_header, " ")
             in (if (length(parts) = 2 & parts[1] = "Bearer") parts[2] else ""))]



/*
   Harbor server command line options
*/
option_respond(self:{"-harbor-auth"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	AUTH_MODE := l[1],
	l << 1)




