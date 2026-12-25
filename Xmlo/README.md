# Xmlo

Bidirectional object ↔ XML mapping: typed serialization, deserialization,
namespaces, schemas, and CSV mode.

## Requirements

- `Sax`, `Iconv`.

## API

- `Xmlo/xmlize(Class)`: registers a class for XML mapping.
- `Xmlo/xml!(object)`: serializes to an XML string; `Xmlo/xml!(object, port)`.
- `Xmlo/unXml!(xml|port|file, charset?)`, `Xmlo/unXmlFile!(filename)`.
- `Xmlo/context`, `Xmlo/xmlized?`, `Xmlo/schema!`, `Xmlo/objectToEnterTag`,
  `Xmlo/objectToLeaveTag`, `Xmlo/tagToClass`: extension points (used by `Soap`).

## Examples

```claire
Item <: object(name:string, count:integer)
(Xmlo/xmlize(Item))

(let xml := Xmlo/xml!(Item(name = "hello", count = 3)) in
  let item := Xmlo/unXml!(xml) as Item in
    printf("~A ~A\n", item.name, item.count))
```

## Build and Tests

```sh
./scripts/run-tests.sh Xmlo
```

The test suite covers 13 checks: object round trips, lists, tables, escaping,
namespaces, conversion errors, and CSV mode.
