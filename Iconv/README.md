# Iconv

Conversion de jeux de caractères via `iconv`, avec filtre de streaming.

## Dépendances

- `Core` et `libiconv` (macOS).
- Chemins surchargeables avec `ICONV_INCLUDE_DIR` et `ICONV_LIB_DIR` ; sur
  macOS, `init.cl` déduit le préfixe depuis le binaire `iconv` du `PATH`.

## API principale

- `Iconv/iconv(s, to, from)` / `Iconv/iconv_ignore`.
- `Iconv/utf8?(s)` (validation réelle), `Iconv/utf8!(s, from)`,
  `Iconv/latin!(s)`.
- `Iconv/converter!(from, to)` : filtre de streaming utilisable avec
  `filter!`, `write_port`/`read_port`.
- Exceptions typées (`iconv_open_error`, `iconv_error`).

## Exemple

```claire
(let utf8 := Iconv/utf8!("caf\xe9", "ISO-8859-1") in
  printf("~S\n", utf8))
```

(En pratique le littéral Latin-1 doit être construit avec `char!` ou lu depuis
un fichier ; voir `tests/test.cl`.)

## Build et tests

```sh
./scripts/run-tests.sh Iconv
```

La suite couvre 15 checks : conversions aller-retour, validation UTF-8, entrée
vide, streaming avec frontières de buffers, séquences incomplètes et erreurs.
