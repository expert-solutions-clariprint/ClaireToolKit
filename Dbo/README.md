# Dbo

ORM layer on top of `Db`: class/property ↔ table mapping, CRUD, relations,
list loading, migrations, copies, and blob serialization.

## Requirements

- `Db`, `Xmlo`, `Zlib`, `Core`, `Reader`, `Serialize`.

## API

- `Dbo/dbProperty`: declares persistent properties (`id?`, `autoIncrement?`,
  SQL type).
- `Dbo/dbCreateTable`, `Dbo/dbCreateIndex`, `Dbo/check_table_exists`,
  `Dbo/check_column_exists`.
- `Dbo/dbCreate`, `Dbo/dbLoad`, `Dbo/dbLoadWhere`, `Dbo/dbUpdate`,
  `Dbo/dbDelete`.
- `Dbo/dbGet`, `Dbo/dbGetId`, `Dbo/dbCount`, `Dbo/dbGetMaxIntValue`.
- `Dbo/dbCopy`, `Dbo/dbCreateTable`, migration helpers in
  `source/dbtools.cl`.

## Examples

### Property Declaration

```claire
Person <: ephemeral_object(id:integer = 0, name:string = "")
Person.id :: Dbo/dbProperty(Dbo/id? = true)
Person.name :: Dbo/dbProperty()
```

### Usage with an Open Database

```claire
Dbo/dbCreateTable(db, Person, false)
let p := Person(name = "Alice") in
(Dbo/dbCreate(db, p),
 let loaded := Dbo/dbLoad(db, Person, p.id) in
   printf("~A\n", loaded.name))
```

## Build and Tests

The module does not yet have a dedicated test suite. Compilation is performed
from `Dbo/` with `claire -os 3 -cm` (or via `build.sh`).

## Notes

See also the audit caveats (`AUDIT_QUALITE_MAINTENABILITE.md`).
