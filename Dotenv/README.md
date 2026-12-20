# Dotenv

**Dotenv** lit un fichier `.env` et définit les variables d'environnement
correspondantes.

## Syntaxe supportée

```dotenv
# commentaire
KEY=value
SPACED = value with spaces
EMPTY=
QUOTED="hello\nworld"
SINGLE='literal value'
export EXPORTED=value
INLINE=value # commentaire en fin de ligne
```

- Les espaces autour de `=` sont ignorés.
- Le préfixe `export` est accepté.
- Les valeurs entre guillemets doubles gèrent `\n`, `\r`, `\t`, `\"`, `\\`
  et `\$`.
- Les valeurs entre guillemets simples sont littérales.
- Un `#` en début de ligne est un commentaire ; dans une valeur non quotée,
  `#` précédé d'un espace introduit un commentaire de fin de ligne.
- Une clé doit commencer par une lettre ou `_`, puis contenir lettres,
  chiffres, `_`, `.` ou `-`.
- Un fichier absent ou une ligne invalide déclenche une erreur explicite avec
  le nom du fichier et le numéro de ligne.

## Utilisation

### En ligne de commande

Charger `.env` dans le dossier courant :

```bash
claire -dotenv
```

Charger un fichier précis :

```bash
claire -file-env myfile
```

Plusieurs fichiers peuvent être chargés successivement :

```bash
claire -file-env /etc/project.env -file-env local.env -dotenv
```

### Par code

```claire
(use_module("Dotenv"))
(Dotenv/loadenv())
(Dotenv/loadenv("config/.env"))
```

## Tests

Depuis le dossier du module :

```sh
claire -os 3 -f tests/test.cl
```

Le script vérifie les fixtures `tests/.env` et `tests/syntax.env`, les cas
d'erreur et retourne un code de sortie non nul en cas d'échec.

## License

Licensed under **Apache License 2.0**. See `LICENSE`.
