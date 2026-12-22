/**
    Harbor API model: routing, authentication, request helpers and responses.

    author: Xavier Pechoultres <x.pechoultres@expert-solutions.fr>
*/

// Routes are added by applications by overloading Harbor/api:
//   [api(req:Http/http_handler, method:string, path:*...) : void -> ...]
api :: property(open = 3)

// --------------------------------------------------------------------
// Authentication
// --------------------------------------------------------------------

token_is_valid? :: property(open = 3)

AUTHORISATION_MODES:list[string] := list<string>("none", "bearer", "list", "allow-all")
AUTH_MODE:string := "none"  // default deny: configure explicitly ("allow-all", "bearer" or "list")
ALLOWED_TOKENS:list[string] := list<string>()  // used when AUTH_MODE is "list"

[setAuthMode(mode:string) : void ->
	let m := lower(trim(mode))
	in (if not(m % AUTHORISATION_MODES)
			error("Harbor: unknown authorization mode ~S (expected one of ~A)", mode, AUTHORISATION_MODES),
		AUTH_MODE := m)]

[bearer(req:Http/http_handler) : string ->
	let auth_header := Http/get_http_header_in(req, "Authorization")
	in (if not(known?(auth_header)) ""
		else let line := auth_header as string,
				sep := find(line, ":"),
				value := trim((if (sep > 0) substring(line, sep + 1, length(line)) else line)),
				parts := explode(value, " ")
			in (if (length(parts) = 2 & upper(parts[1]) = "BEARER")
					parts[2]
				else ""))]

[private/token_valid?(token:string) : boolean ->
	if (length(token) = 0) false
	else try
		(token_is_valid?(token) = true)
	catch any false]

[private/check_auth(req:Http/http_handler) : boolean ->
	if (AUTH_MODE = "none") false
	else if (AUTH_MODE = "allow-all") true
	else if (AUTH_MODE = "list")
		let token := bearer(req)
		in (length(token) > 0 & token % ALLOWED_TOKENS)
	else if (AUTH_MODE = "bearer") token_valid?(bearer(req))
	else false]

[check?(req:Http/http_handler, http_method:string) : boolean ->
	check_auth(req)]

[check?(req:Http/http_handler, http_method:string, args:listargs) : boolean ->
	check_auth(req)]

option_usage(self:{"-harbor-auth"}) : tuple(string,string,string) ->
	tuple("API authentication", "-harbor-auth <mode:mode>",
			"Sets the API authorization mode (none, bearer, list or allow-all).")

/*
   Harbor server command line options
*/
option_respond(self:{"-harbor-auth"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	setAuthMode(l[1]),
	l << 1)

// --------------------------------------------------------------------
// Request context and helpers
// --------------------------------------------------------------------

REQUEST_BODY_READ?:boolean := false
REQUEST_BODY_CACHED:string := ""
REQUEST_QUERY_CACHE:(table U {unknown}) := unknown
BAD_REQUEST?:boolean := false

[reset_request_context() : void ->
	(REQUEST_BODY_READ? := false,
	REQUEST_BODY_CACHED := "",
	REQUEST_QUERY_CACHE := unknown,
	BAD_REQUEST? := false)]

[request_path(req:Http/http_handler) : string ->
	let u := req.Http/http_url,
		q := find(u, "?"),
		p := (if (q > 0) substring(u, 1, q - 1) else u),
		h := find(p, "#")
	in (if (h > 0) substring(p, 1, h - 1) else p)]

[parse_path_segments(url:string) : list[string] ->
	let q := find(url, "?"),
		path := (if (q > 0) substring(url, 1, q - 1) else url),
		h := find(path, "#"),
		clean := (if (h > 0) substring(path, 1, h - 1) else path),
		res := list<string>()
	in (for part in explode(clean, "/")
			(if (length(part) > 0)
				res :add (try url_decode(part) catch any part)),
		res)]

[request_path_segments(req:Http/http_handler) : list[string] ->
	parse_path_segments(req.Http/http_url)]

[request_query_string(req:Http/http_handler) : string ->
	let u := req.Http/http_url,
		q := find(u, "?"),
		qs := (if (q > 0) substring(u, q + 1, length(u)) else ""),
		h := find(qs, "#")
	in (if (h > 0) substring(qs, 1, h - 1) else qs)]

[parse_query_string(qs:string) : table ->
	let t := make_table(string, any, unknown)
	in (for pair in explode(qs, "&")
			(if (length(pair) > 0)
				(let eq := find(pair, "="),
					name := url_decode((if (eq > 0) substring(pair, 1, eq - 1) else pair)),
					value := url_decode((if (eq > 0) substring(pair, eq + 1, length(pair)) else ""))
				in (if (length(name) > 0)
						t[name] := value))),
		t)]

[query_params(req:Http/http_handler) : table ->
	(if unknown?(REQUEST_QUERY_CACHE)
		REQUEST_QUERY_CACHE := parse_query_string(request_query_string(req)),
	REQUEST_QUERY_CACHE as table)]

[query_param(req:Http/http_handler, name:string) : (string U {unknown}) ->
	let v := query_params(req)[name]
	in (if known?(v) v as string else unknown)]

[private/request_has_body?(req:Http/http_handler) : boolean ->
	exists(h in req.Http/headers_in |
		find(lower(h), "content-length:") = 1 |
		(find(lower(h), "transfer-encoding:") = 1 & find(lower(h), "chunked") > 0))]

[private/read_port_all(p:port) : string ->
	let res := "",
		chunk := fread(p, 8192)
	in (while (length(chunk) > 0)
			(res :/+ chunk,
			chunk := fread(p, 8192)),
		res)]

[request_body(req:Http/http_handler) : string ->
	(if not(REQUEST_BODY_READ?)
		(REQUEST_BODY_CACHED :=
			(if request_has_body?(req) read_port_all(req.Http/input) else ""),
		REQUEST_BODY_READ? := true),
	REQUEST_BODY_CACHED)]

[json_body(req:Http/http_handler) : Json/JSON_DATATYPE ->
	let raw := request_body(req)
	in (if (length(trim(raw)) = 0) unknown
		else try Json/decode(raw)
			catch any
				(BAD_REQUEST? := true,
				close(exception!())))]

// --------------------------------------------------------------------
// Routing introspection
// --------------------------------------------------------------------

[private/route_matches?(r:restriction, params:list, ignore_method?:boolean) : boolean ->
	if (length(r.domain) != length(params)) false
	else forall(i in (1 .. length(params)) |
		(if (ignore_method? & i = 2) true
			else (params[i] % r.domain[i])))]

[api_path_exists?(params:list) : boolean ->
	exists(r in api.restrictions | route_matches?(r, params, true))]

[api_route_exists?(params:list) : boolean ->
	exists(r in api.restrictions | route_matches?(r, params, false))]

// --------------------------------------------------------------------
// Responses
// --------------------------------------------------------------------

[send_json(req:Http/http_handler, status:integer, data:Json/JSON_DATATYPE) : void ->
	Http/send_http_response(req, status),
	Http/header(req, "Content-Type: application/json; charset=utf-8"),
	let p := port!()
	in (Json/encode(data, p),
		printf("~A", string!(p)))]

[send_error(req:Http/http_handler, status:integer, message:string) : void ->
	let body := Json/table!()
	in (body["error"] := message,
		send_json(req, status, body))]
