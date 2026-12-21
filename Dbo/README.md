# Dbo

Couche ORM au-dessus de `Db` : mapping classes/propriétés ↔ tables, CRUD,
relations, chargement de listes, migrations, copies et sérialisation des blobs.

## Dépendances

- `Db`, `Xmlo`, `Zlib`, `Core`, `Reader`, `Serialize`.

## API principale

- `Dbo/dbProperty` : déclaration des propriétés persistantes (`id?`, `autoIncrement?`, type SQL).
- `Dbo/dbCreateTable`, `Dbo/dbCreateIndex`, `Dbo/check_table_exists`, `Dbo/check_column_exists`.
- `Dbo/dbCreate`, `Dbo/dbLoad`, `Dbo/dbLoadWhere`, `Dbo/dbUpdate`, `Dbo/dbDelete`.
- `Dbo/dbGet`, `Dbo/dbGetId`, `Dbo/dbCount`, `Dbo/dbGetMaxIntValue`.
- `Dbo/dbCopy`, `Dbo/dbCreateTable`, helpers de migration dans `source/dbtools.cl`.

Exemple de déclaration de propriété :

```claire
Person <: ephemeral_object(id:integer = 0, name:string = "")
Person.id :: Dbo/dbProperty(Dbo/id? = true)
Person.name :: Dbo/dbProperty()
```

Exemple d'utilisation avec une base ouverte :

```claire
Dbo/dbCreateTable(db, Person, false)
let p := Person(name = "Alice") in
(Dbo/dbCreate(db, p),
 let loaded := Dbo/dbLoad(db, Person, p.id) in
   printf("~A\n", loaded.name))
```

## Build et tests

Le module n'a pas encore de suite de tests dédiée. La compilation se fait depuis
`Dbo/` avec `claire -os 3 -cm` (ou via `build.sh`).

Voir aussi les points de vigilance de l'audit (`AUDIT_QUALITE_MAINTENABILITE.md`).
