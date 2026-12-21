# Zlib

Filtres de compression/décompression deflate et gzip au-dessus de `zlib`.

## Dépendances

- `Core`, `zlib` (`-lz`).

## API principale

- `Zlib/deflater!(port, compression_level:(0 .. 9))` : filtre deflate (niveau
  par défaut 6).
- `Zlib/gziper!(port, compression_level:(0 .. 9))` : filtre gzip (en-tête et
  pied gzip ajoutés).
- `Zlib/finish`, `full_flush`, `read_port`/`write_port`, `close_port`.
- Exception `zlib_error`.

## Exemple

```claire
(let out := port!(), gz := Zlib/gziper!(out) in
  (fwrite("hello", gz),
   fclose(gz),
   printf("~A octets\n", length(string!(out)))))
```

## Build et tests

```sh
./scripts/run-tests.sh Zlib
```

La suite couvre 3 checks : aller-retour gzip simple, gros contenu et taille
compressée.

Documentation HTML historique : `archive/legacy-docs/Zlib/Zlib.html`.
