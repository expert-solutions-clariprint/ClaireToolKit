# Json

`Json` est un encodeur/décodeur JSON pour CLAIRE.

## API

```claire
Json/decode(s:string) : JSON_DATATYPE
Json/decode(p:port) : JSON_DATATYPE
Json/decode_file(filename:string) : JSON_DATATYPE
Json/encode(value) : boolean
Json/encode(value, p:port) : port
Json/encode(value, filename:string) : void
Json/encode(value, filename:string, mode:string) : void
Json/table!() : table
```

## Correspondance des types

| JSON | CLAIRE |
|---|---|
| object | `table` (clés `string`, valeur par défaut `""` au décodage) |
| array | `list` |
| string | `string` |
| number entier | `integer` |
| number décimal/exposant | `float` |
| `true` / `false` | `boolean` |
| `null` | `unknown` |

## Exemples

```claire
(use_module("Json"))

(let v := Json/decode("{\"name\":\"claire\",\"items\":[1,2,3],\"ok\":true}") in
  (printf("name = ~A\n", v["name"]),
   Json/encode(v)))
```

```claire
// Décodage depuis un port
(let p := port!() in
  (fwrite("{\"a\":1}", p),
   Json/decode(p)))

// Encodage dans un fichier
Json/encode(Json/decode("[1,2,3]"), "out.json")
```

## Comportement

- Les chaînes JSON sont échappées/déséchappées conformément à RFC 8259
  (`\"`, `\\`, `\/`, `\b`, `\f`, `\n`, `\r`, `\t`, `\uXXXX`, paires de
  substitution UTF-16).
- Les nombres invalides (zéros en tête, exposant/fraction incomplets) et les
  virgules finales sont rejetés avec une erreur indiquant la position.
- `null` est encodé depuis `unknown` ; une clé absente d'un objet décodé
  renvoie `""` (compatibilité avec les applications existantes) tandis que
  `Json/table!()` utilise `unknown` comme valeur par défaut.
- Les références circulaires et les structures dépassant `MAX_DEPTH` (40)
  sont encodées comme `null`.

## Tests

Depuis le dossier du module :

```sh
claire -os 3 -f tests/test.cl
```

Le script exécute les tests de décodage, d'encodage, de fichiers, de cas
invalides et de références circulaires, puis retourne un code de sortie non nul
en cas d'échec.
