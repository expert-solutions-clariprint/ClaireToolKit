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

// sérialisation universelle des objets CLAIRE
Json/jsonName(p:property, self:object) : string
Json/jsonIgnore?(p:property, self:object) : boolean
Json/jsonValue(p:property, self:object) : any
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

## Sérialisation universelle des objets CLAIRE

`Json/encode` accepte désormais n'importe quelle valeur CLAIRE. En plus des
types JSON natifs, les objets persistants (`object`) et éphémères
(`ephemeral_object`) sont sérialisés en objets JSON en réfléchissant les slots
de leur classe (`owner(self).slots`), y compris les slots hérités :

```claire
user <: object(firstName:string = "Ada", age:integer = 36)
Json/encode(user())
// {"firstName":"Ada","age":36}
```

Le slot `isa` est inclus et sérialisé comme nom qualifié `module:classe`
(par exemple `{"isa":"claire:user","firstName":"Ada","age":36}`). Les
références circulaires et les structures dépassant `MAX_DEPTH` sont encodées
comme `null`. Les types supplémentaires sont convertis ainsi : `char` en
chaîne, `class`/`property`/`module`/`symbol` en nom qualifié `module:nom`
(ou nom simple pour un module), `bag`/`set` en tableau, `port` en `null`.

### Hooks de personnalisation

Trois propriétés ouvertes permettent d'adapter la sérialisation sans modifier
`Json` :

```claire
// renommer un champ pour un objet donné
[Json/jsonName(p:property, self:user) : string ->
  if (string!(p.name) = "firstName") "first_name" else string!(p.name)]

// exclure un champ sensible
[Json/jsonIgnore?(p:property, self:user) : boolean ->
  (string!(p.name) = "password")]

// transformer une valeur calculée
[Json/jsonValue(p:property, self:user) : any ->
  if (string!(p.name) = "age") (get(p, self) + 1) else get(p, self)]
```

Les valeurs par défaut sont `string!(p.name)`, `false` et `get(p, self)`. La propriété `encode` elle-même est ouverte : une application
peut définir un encodage spécifique pour une classe avec
`[Json/encode(self:MyClass) : boolean -> ...]`.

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

Le script exécute les tests de décodage, d'encodage (dont objets CLAIRE et
hooks de sérialisation), de fichiers, de cas invalides et de références
circulaires, puis retourne un code de sortie non nul en cas d'échec (89 checks).
