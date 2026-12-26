# Redis

Lightweight Redis client written in CLAIRE (RESP2 / partial RESP3): `redis_client`,
`connect`, `disconnect`, `query`, `get`, `retain`, `forgot`, `auth`,
`lock`/`lock!`/`unlock`.

## Examples

```claire
(let c := Redis/redis_client(tcp_host = "127.0.0.1", tcp_port = 6379) in
  (Redis/connect(c),
   Redis/retain(c, "my_key", "my_value"),
   printf("~A\n", Redis/get(c, "my_key")),
   Redis/disconnect(c)))
```

## Encoding and Locks

- All commands are encoded in RESP (escaping keys/values, including spaces,
  quotes, and line breaks).
- `lock` uses `SET key token NX EX 60` (token = process PID); `unlock` removes the
  key atomically via a Lua script only if the token still matches.
- `lock!` waits for the lock with a maximum delay (`LOCK_WAIT_MS`).

## Build and Tests

Start a disposable Redis server, then run the tests:

```sh
redis-server --port 16379 --save "" --appendonly no --daemonize yes
claire -os 3 -f tests/test.cl
redis-cli -p 16379 shutdown nosave
```

## Notes

- The module uses `Serialize` to serialize ports (binary values).
