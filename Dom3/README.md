# Dom3

API DOM de style DOM Level 3 : `Node`, `Element`, `Document`, `Attr`,
`CharacterData`, `DocumentFragment`, etc., avec lecture/écriture XML et XPath.

## Dépendances

- `Sax`, `Iconv`.

## API principale

- Création : `Dom3/document!`, `Dom3/createElement`, `Dom3/createTextNode`,
  `Dom3/createCommentNode`, `Dom3/createCDATASection`, `Dom3/createAttribute`.
- Parcours/manipulation : `appendChild`, `getElementsByTagName`,
  `xpath_query`, `cloneNode`, `appendData`, `deleteData`.
- Sérialisation : `print` (source `print.cl`), lecture XML (`read.cl`).

## Build et tests

```sh
cd Dom3 && claire -os 3 -cm
```

Pas de suite de tests dédiée actuellement ; `Dom` (module plus léger) possède
20 tests et `Xmlo` 13 tests pour les cas proches.
