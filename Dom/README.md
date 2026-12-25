# Dom

Minimal XML DOM in CLAIRE: node tree, serialization, XML entity
decoding/escaping, and simplified XPath.

## Requirements

- `Sax`.

## API

- `Dom/makeXMLDoc(xml:string)` / `Dom/makeXMLDocFromFile(path:string)`: parse
  an XML document into a DOM tree.
- `Dom/save(doc)` / `Dom/save(doc, filename)`: escaped XML serialization.
- `Dom/children`, `Dom/nth`, `Dom/count`, `Dom/subNodeOfName`.
- `Dom/xpath_query(doc, "root/child[name='value']")`: simple XPath querying.
- Types `XMLDoc`, `XMLNode`, and nodes in the DOM model.

## Examples

```claire
(let d := Dom/makeXMLDoc("<root a='1'><child>text &amp; more</child></root>") in
  (Dom/save(d, "/tmp/out.xml"),
   printf("~A\n", Dom/nth(Dom/children(d)[1], "a"))))
```

## Build and Tests

```sh
./scripts/run-tests.sh Dom
```

The suite covers 20 checks: parsing, entities, escaping, file saving,
round-trip, XPath, and errors.
