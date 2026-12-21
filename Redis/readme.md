# Redis (module Claire)

Client Redis léger écrit en CLAIRE (RESP2 / RESP3 partiel) : `redis_client`, `connect`, `disconnect`,
`query`, `get`, `retain`, `forgot`, `auth`, `lock`/`lock!`/`unlock`.

## Exemple

```claire
(let c := Redis/redis_client(tcp_host = "127.0.0.1", tcp_port = 6379) in
  (Redis/connect(c),
   Redis/retain(c, "my_key", "my_value"),
   printf("~A\n", Redis/get(c, "my_key")),
   Redis/disconnect(c)))
```

## Encodage et verrous

- Toutes les commandes sont encodées en RESP (échappement des clés/valeurs, y compris espaces,
  guillemets et retours ligne).
- `lock` utilise `SET key token NX EX 60` (token = PID du processus) ; `unlock` supprime la clé
  atomiquement via un script Lua uniquement si le token correspond toujours.
- `lock!` attend le verrou avec un délai maximal (`LOCK_WAIT_MS`).

## Tests

Démarrer un serveur Redis jetable puis lancer les tests :

```sh
redis-server --port 16379 --save "" --appendonly no --daemonize yes
claire -os 3 -f tests/test.cl
redis-cli -p 16379 shutdown nosave
```

Le module utilise `Serialize` pour sérialiser des ports (valeurs binaires).
