# Json

`Json` is a JSON encoder/decoder for CLAIRE.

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

// Universal CLAIRE object serialization
Json/jsonName(p:property, self:object) : string
Json/jsonIgnore?(p:property, self:object) : boolean
Json/jsonValue(p:property, self:object) : any
Json/jsonKey(key:any) : string
```

## Type Mapping

| JSON | CLAIRE |
|---|---|
| object | `table` (`string` keys, default value `""` when decoding) |
| array | `list` |
| string | `string` |
| integer number | `integer` |
| decimal/exponent number | `float` |
| `true` / `false` | `boolean` |
| `null` | `unknown` |

## Universal CLAIRE Object Serialization

`Json/encode` now accepts any CLAIRE value. In addition to native JSON types,
persistent (`object`) and ephemeral (`ephemeral_object`) objects are serialized
as JSON objects by reflecting on their class's slots (`owner(self).slots`),
including inherited slots:

```claire
user <: object(firstName:string = "Ada", age:integer = 36)
Json/encode(user())
// {"firstName":"Ada","age":36}
```

The `isa` slot is included and serialized as a qualified name `module:class`
(for example `{"isa":"claire:user","firstName":"Ada","age":36}`). Circular
references and structures exceeding `MAX_DEPTH` are encoded as `null`. The
additional types are converted as follows: `char` to a string,
`class`/`property`/`module`/`symbol` to a qualified name `module:name` (or a
simple name for a module), `bag`/`set` to an array, and `port` to `null`.

### Customization Hooks

Three open properties allow serialization to be customized without modifying
`Json`:

```claire
// rename a field for a given object
[Json/jsonName(p:property, self:user) : string ->
  if (string!(p.name) = "firstName") "first_name" else string!(p.name)]

// exclude a sensitive field
[Json/jsonIgnore?(p:property, self:user) : boolean ->
  (string!(p.name) = "password")]

// transform a computed value
[Json/jsonValue(p:property, self:user) : any ->
  if (string!(p.name) = "age") (get(p, self) + 1) else get(p, self)]
```

The default values are `string!(p.name)`, `false`, and `get(p, self)`. The
`encode` property itself is open: an application can define a specific encoding
for a class with `[Json/encode(self:MyClass) : boolean -> ...]`.

### Non-string Table Keys

`Json/jsonKey` converts table keys to JSON strings. `string` keys are preserved,
numbers and booleans are converted to text, symbols/classes/properties use
their qualified names, and `tuple`/`bag` keys are rendered as bracketed lists.
An application can specialize this hook for its own key types.

## Examples

```claire
(use_module("Json"))

(let v := Json/decode("{\"name\":\"claire\",\"items\":[1,2,3],\"ok\":true}") in
  (printf("name = ~A\n", v["name"]),
   Json/encode(v)))
```

```claire
// Decoding from a port
(let p := port!() in
  (fwrite("{\"a\":1}", p),
   Json/decode(p)))

// Encoding to a file
Json/encode(Json/decode("[1,2,3]"), "out.json")
```

## Behavior

- JSON strings are escaped/unescaped in accordance with RFC 8259 (`\"`, `\\`,
  `\/`, `\b`, `\f`, `\n`, `\r`, `\t`, `\uXXXX`, UTF-16 surrogate pairs).
- Invalid numbers (leading zeros, incomplete exponents/fractions) and trailing
  commas are rejected with an error indicating the position.
- `null` is encoded from `unknown`; a key missing from a decoded object returns
  `""` (compatibility with existing applications), while `Json/table!()` uses
  `unknown` as the default value.
- Circular references and structures exceeding `MAX_DEPTH` (40) are encoded as
  `null`.

## Build and Tests

From the module directory:

```sh
claire -os 3 -f tests/test.cl
```

The script runs tests for decoding, encoding (including CLAIRE objects and
serialization hooks), files, invalid cases, circular references, and non-string
keys, then returns a nonzero exit code on failure (93 checks).
