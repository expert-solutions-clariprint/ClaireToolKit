# Dom

DOM XML minimal en CLAIRE : arbre de nœuds, sérialisation, décodage/échappement
des entités XML et XPath simplifié.

## Dépendances

- `Sax`.

## API principale

- `Dom/makeXMLDoc(xml:string)` / `Dom/makeXMLDocFromFile(path:string)` : parse un
  document XML en arbre DOM.
- `Dom/save(doc)` / `Dom/save(doc, filename)` : sérialisation XML échappée.
- `Dom/children`, `Dom/nth`, `Dom/count`, `Dom/subNodeOfName`.
- `Dom/xpath_query(doc, "root/child[name='value']")` : interrogation XPath simple.
- Types `XMLDoc`, `XMLNode`/nœuds du modèle DOM.

## Exemple

```claire
(let d := Dom/makeXMLDoc("<root a='1'><child>text &amp; more</child></root>") in
  (Dom/save(d, "/tmp/out.xml"),
   printf("~A\n", Dom/nth(Dom/children(d)[1], "a"))))
```

## Build et tests

```sh
./scripts/run-tests.sh Dom
```

La suite couvre 20 checks : parsing, entités, échappement, sauvegarde fichier,
round-trip, XPath et erreurs.
