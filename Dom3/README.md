# Dom3

DOM Level 3-style API: `Node`, `Element`, `Document`, `Attr`, `CharacterData`,
`DocumentFragment`, etc., with XML reading/writing and XPath.

## Requirements

- `Sax`, `Iconv`.

## API

- Creation: `Dom3/document!`, `Dom3/createElement`, `Dom3/createTextNode`,
  `Dom3/createCommentNode`, `Dom3/createCDATASection`, `Dom3/createAttribute`.
- Traversal/manipulation: `appendChild`, `getElementsByTagName`,
  `xpath_query`, `cloneNode`, `appendData`, `deleteData`.
- Serialization: `print` (source `print.cl`), XML reading (`read.cl`).

## Build and Tests

```sh
cd Dom3 && claire -os 3 -cm
```

No dedicated test suite currently exists; `Dom` (the lighter module) has 20
tests, and `Xmlo` has 13 tests for similar cases.
