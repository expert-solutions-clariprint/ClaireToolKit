# Validation Docker

Cette image fournit un environnement Linux **x86_64/amd64** reproductible
(Debian trixie) pour compiler et tester ClaireToolKit :

- construction de la toolchain Claire `v3.7.8` depuis la release publique ;
- installation des dépendances natives (`libpq`, MariaDB, libgd, OpenSSL,
  zlib, Apache/mod_wcl) ;
- `./build.sh` des modules ;
- exécution de `scripts/run-tests.sh` avec les services PostgreSQL 16 et
  Redis 7 fournis par `docker-compose.yml`.

## Usage

Depuis la racine du dépôt :

```bash
./scripts/docker-tests.sh
```

Équivalent manuel :

```bash
docker compose -f docker/docker-compose.yml up --build \
  --abort-on-container-exit --exit-code-from toolkit
docker compose -f docker/docker-compose.yml down -v
```

Les trois services (`toolkit`, `postgres`, `redis`) sont forcés en
`platform: linux/amd64`, y compris depuis un hôte ARM.

Le runner active `RUN_INTEGRATION=1` et passe les hôtes/ports des services aux
tests via `PG_TEST_HOST`/`PG_TEST_PORT` et `REDIS_TEST_HOST`/`REDIS_TEST_PORT`
(valeurs par défaut en local : `127.0.0.1:55433` et `127.0.0.1:16379`).
