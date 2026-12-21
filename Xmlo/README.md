# Xmlo

Mapping bidirectionnel objet ↔ XML : sérialisation typée, désérialisation,
namespaces, schéma et mode CSV.

## Dépendances

- `Sax`, `Iconv`.

## API principale

- `Xmlo/xmlize(Class)` : enregistre une classe pour le mapping XML.
- `Xmlo/xml!(objet)` : sérialise en chaîne XML ; `Xmlo/xml!(objet, port)`.
- `Xmlo/unXml!(xml|port|fichier, charset?)`, `Xmlo/unXmlFile!(filename)`.
- `Xmlo/context`, `Xmlo/xmlized?`, `Xmlo/schema!`, `Xmlo/objectToEnterTag`,
  `Xmlo/objectToLeaveTag`, `Xmlo/tagToClass` : points d'extension (utilisés par
  `Soap`).

## Exemple

```claire
Item <: object(name:string, count:integer)
(Xmlo/xmlize(Item))

(let xml := Xmlo/xml!(Item(name = "hello", count = 3)) in
  let item := Xmlo/unXml!(xml) as Item in
    printf("~A ~A\n", item.name, item.count))
```

## Build et tests

```sh
./scripts/run-tests.sh Xmlo
```

La suite couvre 13 checks : round-trip objet, listes, tables, échappement,
namespaces, erreurs de conversion et mode CSV.
