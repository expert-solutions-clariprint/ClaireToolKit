# Db

Socle abstrait d'accès aux bases de données pour CLAIRE : classes `Database`,
`Query`, `Column`, port `QueryPort`, callbacks drivers, types SQL multi-drivers,
gestion des transactions et helpers de dump/copie.

Les drivers concrets sont fournis par `Mysql` et `Postgresql` (`Pgsql` est
déprécié).

## Dépendances

- `Core`
- Optionnel : `Mysql` ou `Postgresql` pour une connexion réelle.

## API principale

- `Db/connect!`, `Db/pg!` : ouverture d'une connexion via un driver.
- `Db/execute`, `Db/fetch`, `Db/row`, `Db/endOfQuery` : exécution et parcours des résultats.
- `Db/tables`, `Db/columns`, `Db/dbTableInfo` : introspection du schéma.
- `Db/beginTransaction`, `Db/commitTransaction`, `Db/rollbackTransaction`.
- `Db/dump`, `Db/copyDb`, `Db/copyTable`, `Db/duplicate`, `Db/disconnect`.
- `Db/printInQuery`, `Db/dbBeginEscape`, `Db/dbEndEscape` : construction de requêtes échappées.

## Exemple

```claire
(let db := Db/pg!("ma_base", "127.0.0.1:5432", "mon_user", "mon_pass") in
  (Db/execute(db, "SELECT 1"),
   while Db/fetch(db) printf("~A\n", Db/row(db)),
   Db/disconnect(db)))
```

## Build et tests

Depuis la racine du dépôt :

```sh
./scripts/run-tests.sh Db
```

La suite `tests/test.cl` couvre les 24 checks du module. Les tests d'intégration
des drivers sont dans leurs modules respectifs (`Mysql`, `Postgresql`, `Redis`).

Documentation HTML historique : `archive/legacy-docs/Db/Db.html`.
