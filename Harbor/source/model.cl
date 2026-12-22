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
// Optional request/response signatures (HMAC-SHA256)
// --------------------------------------------------------------------

SIGNATURE_MODES:list[string] := list<string>("off", "meta", "digest")
SIGNATURE_MODE:string := "off"          // "off", "meta" or "digest"
SIGNATURE_MAX_AGE:integer := 300        // accepted request timestamp skew in seconds (0 = no check)
REQUEST_SIGNING_KEY:string := ""        // HMAC key used to verify incoming requests
RESPONSE_SIGNING_KEY:string := ""       // HMAC key used to sign outgoing responses
REQUEST_KEY_ID:string := ""             // if set, X-Harbor-Key-Id must match it
RESPONSE_KEY_ID:string := "harbor"      // X-Harbor-Response-Key-Id value
SIGNATURE_ERROR:string := ""
CURRENT_REQUEST_ID:string := ""

[setSignatureMode(mode:string) : void ->
	let m := lower(trim(mode))
	in (if not(m % SIGNATURE_MODES)
			error("Harbor: unknown signature mode ~S (expected one of ~A)", mode, SIGNATURE_MODES),
		SIGNATURE_MODE := m)]

option_usage(self:{"-harbor-signature"}) : tuple(string,string,string) ->
	tuple("Payload signatures", "-harbor-signature <mode:mode>",
			"Enables HMAC-SHA256 request verification and response signing (off, meta or digest).")

option_respond(self:{"-harbor-signature"}, l:list) : void ->
	(if not(l) invalid_option_argument(),
	setSignatureMode(l[1]),
	l << 1)

[private/request_signing_secret() : string ->
	if (length(REQUEST_SIGNING_KEY) > 0) REQUEST_SIGNING_KEY else RESPONSE_SIGNING_KEY]

[private/response_signing_secret() : string ->
	if (length(RESPONSE_SIGNING_KEY) > 0) RESPONSE_SIGNING_KEY else REQUEST_SIGNING_KEY]

[sha256_hex(data:string) : string ->
	Openssl/string2hex(Openssl/digest("sha256", data))]

[hmac_sha256_hex(secret:string, message:string) : string ->
	let klen := length(secret),
		mlen := length(message)
	in (externC("unsigned char hmac_out[EVP_MAX_MD_SIZE]; unsigned int hmac_len = 0;"),
		if (externC("(HMAC(EVP_sha256(), (const unsigned char*)secret, klen, (const unsigned char*)message, mlen, hmac_out, &hmac_len) == NULL ? CTRUE : CFALSE)", boolean))
			error("Harbor: HMAC-SHA256 computation failed"),
		externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(hmac_len)"),
		externC("memcpy(ClEnv->buffer, hmac_out, hmac_len)"),
		Openssl/string2hex(copy(externC("ClEnv->buffer", string), externC("hmac_len", integer))))]

[http_header_value(req:Http/http_handler, name:string) : (string U {unknown}) ->
	let h := Http/get_http_header_in(req, name)
	in (if not(known?(h)) unknown
		else let line := h as string,
				sep := find(line, ":")
			in (if (sep > 0)
					trim(substring(line, sep + 1, length(line)))
				else trim(line)))]

[private/parse_v1_signature(value:string) : string ->
	let v := trim(value)
	in (if (length(v) >= 3 & substring(v, 1, 3) = "v1=")
			substring(v, 4, length(v))
		else "")]

[private/valid_signature_timestamp?(ts:string) : boolean ->
	let n := (try integer!(ts) catch any -1)
	in (if (n < 0) false
		else if (SIGNATURE_MAX_AGE <= 0) true
		else let now_s := integer!(now()),
				diff := now_s - n
			in (if (diff < 0) (diff := 0 - diff),
				diff <= SIGNATURE_MAX_AGE))]

[request_signature_canonical(http_method:string, target:string, timestamp:string,
			request_id:string, key_id:string, body_digest:string) : string ->
	"harbor-request-v1\n" /+ upper(http_method) /+ "\n" /+ target /+ "\n" /+
		timestamp /+ "\n" /+ request_id /+ "\n" /+ key_id /+ "\n" /+ body_digest]

[response_signature_canonical(status:integer, content_type:string, body_digest:string,
			request_id:string, timestamp:string, key_id:string) : string ->
	"harbor-response-v1\n" /+ string!(status) /+ "\n" /+ content_type /+ "\n" /+
		body_digest /+ "\n" /+ request_id /+ "\n" /+ timestamp /+ "\n" /+ key_id]

[private/signature_failure(message:string) : boolean ->
	SIGNATURE_ERROR := message,
	false]

[private/verify_signature_values(req:Http/http_handler, secret:string,
			key_id:string, ts:string, rid:string, sig:string) : boolean ->
	if (length(rid) = 0)
		signature_failure("missing request id")
	else if (length(REQUEST_KEY_ID) > 0 & key_id != REQUEST_KEY_ID)
		signature_failure("unknown key id")
	else if not(valid_signature_timestamp?(ts))
		signature_failure("timestamp out of range")
	else let body_digest :=
				(if (SIGNATURE_MODE = "digest")
					sha256_hex(request_body(req))
				else "-"),
			hash_h := http_header_value(req, "X-Harbor-Content-SHA256")
		in (if (SIGNATURE_MODE = "digest" &
					(not(known?(hash_h)) |
						lower(trim(hash_h as string)) != body_digest))
				signature_failure("content hash mismatch")
			else let canonical := request_signature_canonical(
						req.Http/http_method, req.Http/http_url,
						ts, rid, key_id, body_digest),
					expected := hmac_sha256_hex(secret, canonical)
				in (if (lower(sig) = expected) true
					else signature_failure("signature mismatch")))]

[verify_request_signature?(req:Http/http_handler) : boolean ->
	if (SIGNATURE_MODE = "off") true
	else let secret := request_signing_secret(),
			key_id_h := http_header_value(req, "X-Harbor-Key-Id"),
			ts_h := http_header_value(req, "X-Harbor-Timestamp"),
			rid_h := http_header_value(req, "X-Harbor-Request-Id"),
			sig_h := http_header_value(req, "X-Harbor-Request-Signature")
		in (CURRENT_REQUEST_ID := (if known?(rid_h) trim(rid_h as string) else ""),
			SIGNATURE_ERROR := "",
			if (length(secret) = 0)
				signature_failure("missing request signing key")
			else if not(known?(key_id_h) & known?(ts_h) & known?(rid_h) & known?(sig_h))
				signature_failure("missing signature headers")
			else verify_signature_values(req, secret,
						trim(key_id_h as string),
						trim(ts_h as string),
						trim(rid_h as string),
						parse_v1_signature(sig_h as string)))]

[sign_response(req:Http/http_handler, status:integer, content_type:string, body:string) : void ->
	if (SIGNATURE_MODE != "off")
		let secret := response_signing_secret(),
			body_digest := (if (SIGNATURE_MODE = "digest") sha256_hex(body) else "-"),
			ts := string!(integer!(now())),
			key_id := (if (length(RESPONSE_KEY_ID) > 0) RESPONSE_KEY_ID else "harbor"),
			request_id := CURRENT_REQUEST_ID,
			canonical := response_signature_canonical(status, content_type,
										body_digest, request_id, ts, key_id),
			sig := hmac_sha256_hex(secret, canonical)
		in (if (length(secret) > 0)
				(Http/header(req, "X-Harbor-Response-Signature: v1=" /+ sig),
				Http/header(req, "X-Harbor-Response-Key-Id: " /+ key_id),
				Http/header(req, "X-Harbor-Response-Timestamp: " /+ ts),
				if (length(request_id) > 0)
					Http/header(req, "X-Harbor-Request-Id: " /+ request_id),
				if (SIGNATURE_MODE = "digest")
					Http/header(req, "X-Harbor-Content-SHA256: " /+ body_digest)))]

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
	BAD_REQUEST? := false,
	SIGNATURE_ERROR := "",
	CURRENT_REQUEST_ID := "")]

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

[send_response(req:Http/http_handler, status:integer, content_type:string, body:string) : void ->
	Http/send_http_response(req, status),
	Http/header(req, "Content-Type: " /+ content_type),
	sign_response(req, status, content_type, body),
	printf("~A", body)]

[send_json(req:Http/http_handler, status:integer, data:Json/JSON_DATATYPE) : void ->
	let p := port!(),
		body := (Json/encode(data, p), string!(p))
	in send_response(req, status, "application/json; charset=utf-8", body)]

[send_error(req:Http/http_handler, status:integer, message:string) : void ->
	let body := Json/table!()
	in (body["error"] := message,
		send_json(req, status, body))]
