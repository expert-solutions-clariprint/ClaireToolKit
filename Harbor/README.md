# Harbor

`Harbor` is a lightweight JSON API server for CLAIRE, built on top of
`Http`/`Wcl` and `Json`. The parent process listens on a TCP port or a
UNIX socket, distributes connections across pre-forked child processes,
reaps terminated children, enforces a timeout, and shuts down cleanly on
`SIGTERM`/`SIGHUP`/`SIGINT`.

## Routes

Routes are declared by overloading the open property `Harbor/api`.
The first argument is the HTTP handler, the second is the lowercase HTTP
method, followed by the decoded path segments:

```claire
// GET /v1/items
[Harbor/api(req:Http/http_handler, m:{"get"}, v:{"v1"}, cmd:{"items"}) : void
-> Harbor/send_json(req, 200, list<any>(1, 2, 3))]

// GET /item/<id>  (id is decoded from the URL)
[Harbor/api(req:Http/http_handler, m:{"get"}, dom:{"item"}, id:string) : void
-> Harbor/send_json(req, 200, id)]

// Any method on /health
[Harbor/api(req:Http/http_handler, m:string, p:{"health"}) : void
-> Harbor/send_json(req, 200, "ok")]
```

No routes are provided by default beyond those defined by the application:
- `404` (`{"error":"not found"}`) if no path matches;
- `405` (`{"error":"method not allowed"}`) if the path exists for another method;
- `403` (`{"error":"forbidden"}`) if authentication rejects the request;
- `500` (`{"error":"internal server error"}`) if a handler raises an exception.

## JSON Responses

`Harbor/send_json(req, status, data)` writes a response encoded with `Json`
(native JSON types or CLAIRE objects serialized by reflection) and sets
`Content-Type: application/json; charset=utf-8`. A handler that produces
another format can call `Http/header(req, "Content-Type: ...")` before
writing: its header replaces the default type. Responses are sent with
`Content-Length`, and the handler can also call
`Http/send_http_response(req, status)` directly.

## Request Reference

- `Harbor/request_path(req)`: raw path without the query string.
- `Harbor/request_path_segments(req)` / `Harbor/parse_path_segments(url)`:
  decoded segments (empty segments are ignored).
- `Harbor/query_params(req)`: table of query string parameters;
  `Harbor/query_param(req, name)` returns the value or `unknown`.
- `Harbor/request_body(req)`: raw body (read once and cached);
  `Harbor/json_body(req)`: body decoded with `Json/decode` (`unknown` if empty,
  `400` error if the JSON is invalid).
- `Harbor/send_error(req, status, message)`: JSON error response.

## Built-in Health Check

Harbor exposes `GET /health` by default (JSON `200` response) when the
application does not define its own route for the `/health` path. It is
public and bypasses application authentication so that it remains usable by
a monitoring probe; an application that wants to protect or customize it can
simply declare its own `api` route on `{"health"}`.

Example response:

```json
{
  "status": "ok",
  "pid": 42100,
  "worker_pid": 42107,
  "uptime_ms": 15432,
  "max_children": 10,
  "children_running": 2,
  "children_started": 5,
  "children": [
    {"pid": 42106, "age_ms": 120},
    {"pid": 42107, "age_ms": 0}
  ]
}
```

- `pid`: PID of the Harbor parent process.
- `worker_pid`: PID of the process responding to the health request.
- `children_running` / `children`: currently running children (PID and age
  in milliseconds); the health worker itself appears in the list.
- `children_started`: global counter of child processes created since server
  startup (health workers are also counted).
- `uptime_ms`: parent's uptime in milliseconds.
- `max_children`: configured limit (`0` in debug mode without forking).

A custom `GET /health` route in the application takes precedence over this
built-in health check. Any other HTTP verb on `/health` returns `405` when no
application route handles it.

## Optional HMAC Signatures (Requests and Responses)

Harbor can verify an HMAC-SHA256 signature on incoming requests and sign
outgoing responses. The mechanism is disabled by default:

```text
-harbor-signature off      # default
-harbor-signature meta     # signed metadata, body not hashed
-harbor-signature digest   # metadata + SHA-256 of the body
```

Keys and identifiers are configured through global variables (to be defined
before server startup, for example in the routes file):

```claire
(Harbor/setSignatureMode("digest"))
(Harbor/REQUEST_SIGNING_KEY := getenv("HARBOR_CLIENT_KEY"))
(Harbor/RESPONSE_SIGNING_KEY := getenv("HARBOR_SERVER_KEY"))
(Harbor/REQUEST_KEY_ID := "ecommerce")
(Harbor/RESPONSE_KEY_ID := "solver")
(Harbor/SIGNATURE_MAX_AGE := 300) // seconds, 0 = no clock check
```

If only one key is set, it is used in both directions; using two distinct
secrets is recommended.

### Signed Request

Expected headers:

- `X-Harbor-Key-Id`: client-side key identifier;
- `X-Harbor-Timestamp`: Unix timestamp in seconds;
- `X-Harbor-Request-Id`: unique request identifier;
- `X-Harbor-Content-SHA256`: hexadecimal SHA-256 of the raw body (`digest`
  mode only);
- `X-Harbor-Request-Signature: v1=<hex>`: hexadecimal HMAC-SHA256.

Canonical string to sign (separator `\n`):

```text
harbor-request-v1
METHOD
raw_target
timestamp
request_id
key_id
body_digest
```

`raw_target` is the raw path and query string received (as in
`req.Http/http_url`). `body_digest` is `-` in `meta` mode and the hexadecimal
SHA-256 of the raw body in `digest` mode. The server computes the hash in a
single pass and caches the body for the handler: it does not read the payload
again. Requests with missing or invalid signatures receive `401`
(`{"error":"invalid signature"}`). The built-in `/health` health check remains
public unless the application defines its own route on `health`.

### Signed Response

Harbor automatically signs responses produced by `send_json`, `send_error`,
and `send_response`:

- `X-Harbor-Response-Signature: v1=<hex>`;
- `X-Harbor-Response-Key-Id`;
- `X-Harbor-Response-Timestamp`;
- `X-Harbor-Request-Id`: identifier of the signed request, returned unchanged;
- `X-Harbor-Content-SHA256`: SHA-256 of the raw body (`digest` mode).

Canonical string:

```text
harbor-response-v1
status
content-type
body_digest
request_id
timestamp
key_id
```

The hash covers the exact JSON/text bytes sent (before any HTTP encoding),
without re-serialization. The client must verify the signature and hash on the
raw bytes received before decoding the JSON, and verify that
`X-Harbor-Request-Id` matches its request. For a handler that writes its body
directly, use `Harbor/send_response(req, status, content_type, body)` to
benefit from signing.

The `Harbor/sha256_hex`, `Harbor/hmac_sha256_hex`,
`Harbor/request_signature_canonical`, and `Harbor/response_signature_canonical`
helpers allow the client to construct and verify exactly the same signature.

## TLS Listener

Harbor can listen directly with TLS (TLS 1.2 minimum):

```sh
./my_server -f routes.cl -serve -listen-ssl 9443 \
  -ssl-cert /etc/ssl/cert.pem -ssl-key /etc/ssl/key.pem
```

`-listen 9443 -ssl-cert ... -ssl-key ...` also enables TLS. Without
`-listen-ssl`, both `-ssl-cert` (PEM chain) and `-ssl-key` (PEM private key)
must be provided; otherwise startup fails. Each Harbor process has only one
listener (TCP or UNIX), using TLS or cleartext; launch two processes if
HTTP + HTTPS are needed. The TLS server does not yet request a client
certificate: use optional HMAC signatures for application authentication, or
mTLS in a dedicated proxy.

## Authentication

The default mode is `"none"`: all requests are rejected (`403`) until a mode
has been explicitly configured.

| Mode | Behavior |
|---|---|
| `none` | always rejects (default) |
| `allow-all` | accepts everything |
| `list` | requires `Authorization: Bearer <token>` with a token from `ALLOWED_TOKENS` |
| `bearer` | requires a non-empty token validated by `Harbor/token_is_valid?(token)` |

`Harbor/setAuthMode(mode)` normalizes and validates the mode (case-insensitive,
spaces ignored). The `-harbor-auth <mode>` option uses this same validation.
An application in `bearer` mode overloads the open property:
`[Harbor/token_is_valid?(token:string) : boolean -> ...]`.

## Server Options

| Option | Description |
|---|---|
| `-serve` | Starts the Harbor server loop |
| `-listen <port>` | TCP listening port (default: `9090`) |
| `-listen-port <port>` | Alias for `-listen` |
| `-listen-socket <path>` | Listens on a UNIX domain socket |
| `-unix-socket <path>` | Alias for `-listen-socket` |
| `-maxchild <n>` | Maximum number of simultaneous child processes (default: `10`, `0` = no fork, debug mode) |
| `-timeout <ms>` | Maximum duration of a request before the child is stopped (default: `30000`, `0` = disabled) |
| `-pid-file <path>` | Writes the parent process PID to `<path>` and removes it on shutdown |
| `-log-file <path>` | Appends log lines to `<path>` (default: `stderr`) |
| `-harbor-auth <mode>` | Authentication mode (`none`, `allow-all`, `list`, `bearer`) |
| `-harbor-signature <mode>` | Optional HMAC verification/signing (`off`, `meta`, `digest`) |
| `-listen-ssl <port>` | TLS TCP listening port (enables `SERVER_SSL?`) |
| `-ssl-cert <path>` | PEM certificate chain for the TLS listener |
| `-ssl-key <path>` | PEM private key for the TLS listener |

## Server Lifecycle

- The parent process accepts connections as long as a child slot is available
  (`MAX_CHILDREN`); beyond that, it leaves connections in the kernel queue
  rather than queuing them in memory.
- Each connection is handled by a child (or in the parent if `-maxchild 0`),
  which ignores `SIGINT`/`SIGHUP` and restores the default `SIGTERM` behavior
  so that it can be stopped by the timeout or the parent.
- Terminated children are reaped with `waitpid`; children exceeding `-timeout`
  are killed and their sockets are closed.
- `SIGTERM` and `SIGHUP` close the listening socket, stop accepting
  connections, let active children finish, then remove the PID file and exit
  with code `0`.
- `SIGINT` kills the children, closes the socket, removes the PID file, and
  exits with code `3`.
- `gc()` is called in the parent loop every 100 accepted connections
  (`GC_INTERVAL`, `0` to disable) to bound the memory footprint of the
  long-lived process.
- The PID file is created/overwritten if it is stale, and its removal is
  idempotent (a shutdown script may already have removed it).

## Examples

```claire
// routes.cl
(setAuthMode("allow-all"))

[Harbor/api(req:Http/http_handler, m:{"get"}, p:{"ping"}) : void
-> Harbor/send_json(req, 200, "pong")]
```

```sh
./my_server -f routes.cl -serve -listen 9090 -maxchild 4 \
  -timeout 30000 -pid-file /tmp/my_server.pid -log-file /tmp/my_server.log
```

## Build and Tests

From the module directory:

```sh
CLAIRE_LIBS=/path/to/ClaireToolKit claire -s 7 7 -os 3 -cm
./Darwin-arm-g++21.0.0/Harbor -f tests/test.cl -q
```

Or from the repository root:

```sh
./scripts/run-tests.sh Harbor
```

The 159 test cases cover options, authentication modes, URL/query/JSON
decoding, PID helpers, `meta`/`digest` HMAC signatures (requests, responses,
tampering, expiration, wrong key), TLS, and real network scenarios: routing,
`403`/`404`/`405`/`400`/`500`, `Content-Type` overrides, health check (active
children and global counter), timeout, `maxchild` limit, backlog, `gc()`, logs,
and `SIGTERM`/`SIGHUP`/`SIGINT` signals.
