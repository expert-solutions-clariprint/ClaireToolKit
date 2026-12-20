# Mysql

`Mysql` est le driver MySQL/MariaDB du module `Db`. Il expose l'API `Db`
(`mySql!`, `connect!`, requêtes, transactions, tables, colonnes) au-dessus de
`libmysqlclient`.

## Configuration

`init.cl` interroge `mysql_config --include --libs` pour obtenir les chemins
d'inclusion et de liaison, sans écrire de fichier dans le dépôt :

- les options `-I` sont ajoutées aux options de compilation du module ;
- les options `-L` / `-l` sont ajoutées aux bibliothèques de liaison ;
- un chemin `-L.../lib/...` ajoute aussi `-L.../lib` pour les dépendances
  (par exemple `libzstd`).

En l'absence de `mysql_config`, un fallback utilise `/usr/include/mysql` et
`-lmysqlclient -lz -lpthread -ldl`.

## API principale

```claire
(use_module("Db/v1.0.0"))
(use_module("Mysql"))

// Connexion
let db := Db/mySql!("base", "hote", "utilisateur", "motdepasse") in
  (Db/tables(db),
   Db/columns(db, "ma_table"),
   Db/disconnect(db))
```

Le module implémente notamment :

- `dbConnect` / `dbDisconnect` / `close` (fermeture propre du handle MySQL) ;
- `dbExecute` / `dbFetch` / `dbFree` / `dbCloseCursor` avec libération des
  résultats MySQL et remise à `NULL` ;
- `dbTables` via `SHOW TABLES` (compatible MySQL 8, sans `mysql_list_tables`) ;
- `dbColumns` avec mapping étendu des types MySQL (`mysql_sql_type`) ;
- `dbTableInfo` (`SHOW TABLE STATUS LIKE ...`) et `dbIndexExists?` ;
- transactions (`START TRANSACTION`, `COMMIT`, `ROLLBACK`), escaping et blobs.

## Tests

Depuis le dossier du module :

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Mysql -f tests/test.cl -q
```

Les tests vérifient le mapping des types MySQL vers les types SQL `Db`
(une connexion à un serveur MySQL réel reste nécessaire pour les tests
d'intégration).

## Notes

- Dépend de `Db/v1.0.0` et de `libmysqlclient`.
- L'ancien driver C++ `source/mysqldriver.cpp` / `include/mysqldriver.h`,
  jamais compilé, a été supprimé.
