# Postgresql (module Claire)

Driver PostgreSQL natif pour l'interface `Db`, basé sur `libpq`.
Il fournit `Db/pg!`, `Db/connect!`, l'exécution de requêtes, le parcours des
résultats, les transactions, l'inspection des tables/colonnes, l'échappement
SQL/`bytea`, les transactions et les hooks de dump de `Db`.

## Prérequis

- `libpq` (PostgreSQL client library) et `pg_config` dans le `PATH`.
- L'`init.cl` interroge `pg_config --includedir --libdir` pour les options
  `-I`, `-L`, `-Wl,-rpath` et `-lpq` (surcharge possible via les options
  `compiler.options` / `compiler.libraries` de Claire).

## Connexion

```claire
// Adresse avec port optionnel : "hôte" ou "hôte:port"
(let db := Db/pg!("ma_base", "127.0.0.1:5432", "mon_user", "mon_pass") in
  (Db/execute(db, "SELECT 1"),
   while Db/fetch(db) printf("~A\n", Db/row(db)),
   Db/disconnect(db)))
```

La connexion par chaîne de configuration `Db/connect!` est également
disponible :

```claire
(Db/connect!("Postgresql:127.0.0.1:ma_base:mon_user:mon_pass"))
```

Le port peut être fourni dans l'adresse `Db/pg!` (`hôte:port`) ou via les
variables d'environnement standard de `libpq` (`PGHOST`, `PGPORT`, etc.).

## Build et tests

La compilation nécessite `libpq` ; les tests utilisent un serveur PostgreSQL
jetable sur `127.0.0.1:55433` :

```sh
claire -s 7 7 -os 3 -cm

initdb -D /tmp/claire_pg_test_data -A trust -U postgres --no-locale -E UTF8
pg_ctl -D /tmp/claire_pg_test_data -o "-p 55433 -k /tmp -h 127.0.0.1" start
createdb -h 127.0.0.1 -p 55433 -U postgres testdb

./Darwin-arm-g++21.0.0/Postgresql -f tests/test.cl -q

pg_ctl -D /tmp/claire_pg_test_data stop
```

Les tests couvrent connexion, DDL, catalogue (`Db/tables`, `Db/columns`),
types, clés primaires/serial, valeurs NULL, `bytea`, échappement SQL,
transactions, récupération après erreur SQL, dump, duplication de connexion,
création de base et encodage client.
