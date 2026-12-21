# Pgsql (déprécié)

> **Déprécié** : ce module n'est plus maintenu et ne compile pas avec l'API
> `Db` actuelle (symboles `Db_*_Database` obsolètes, type de port incohérent,
> `pgSqlConnect` incomplet, absence de transactions/escape/dump).  
> Utiliser le module **`Postgresql`** à la place.

## Migration

```claire
// Ancien code (déprécié)
(use_module("Pgsql"))
let db := Db/pgSql!("base", "hote", "utilisateur", "motdepasse") in ...

// Remplacer par
(use_module("Postgresql"))
let db := Db/pg!("base", "hote", "utilisateur", "motdepasse") in ...
```

Le module `Postgresql` expose le driver `PgDatabase` (`Db/pg!`) et couvre
l'API `Db` utilisée par les modules `Dbo` et `WclSite`.
