# Wcl

`Wcl` est le runtime WebClaire/CGI : handler HTTP, sessions, traces, rapports
d'erreur HTML et interface avec le module Apache `mod_wcl`.

## Sessions

- `session_cookie()`, `session_cookie(path)`, `session_cookie(days)` et les
  surcharges associées démarrent une session et émettent un en-tête
  `Set-Cookie: WCL_SESSION=<id>; Path=...; Expires=...; HttpOnly; SameSite=Lax`.
- Les sessions URL ne émettent pas de cookie.
- Les identifiants de session sont générés depuis `/dev/urandom` (26 chiffres
  aléatoires), avec fallback non bloquant si `/dev/urandom` est indisponible.
- `session_auto_save(bool)` contrôle uniquement la sauvegarde automatique en
  fin de requête, sans modifier l'état `session_started?`.
- `session_destroy()` et `session_clean_but(...)` fonctionnent aussi lorsque
  `trace_file` n'est pas défini.

## Débogage et erreurs

- `WCL_DEBUG` active les rapports HTML ; le dump d'environnement masque les
  valeurs sensibles (`*PASS*`, `*SECRET*`, `*TOKEN*`, `*COOKIE*`, `*SESSION*`,
  `*AUTH*`, `*API_KEY*`, `*PRIVATE*`, `*CREDENTIAL*`).
- Les callbacks WCL (`method`/`property` à 1 ou 2 arguments) partagent une
  implémentation unique.
- L'option `-wcl` retourne `0` en cas de succès et `1` en cas d'échec.

## Module Apache `mod_wcl`

- Copie du chemin de socket UNIX bornée (`strlen < sizeof(sun_path)`) ;
  retour d'erreur propre sous Windows.
- Formatage des tailles de chunks sécurisé (`snprintf` 32 octets, `%lx`).
- Formats de pointeurs `%p` au lieu de `%lx`/`%x` conditionnels.
- Descriptions des directives `Wcl*` corrigées.

## Build et tests

Depuis le dossier du module :

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Wcl -f tests/test.cl -q
```

Les tests couvrent la génération des identifiants de session, l'en-tête
`Set-Cookie` (path/expires/HttpOnly), `session_auto_save`, `session_destroy`
sans `trace_file` et la rédaction des secrets dans le dump d'environnement.

Le module Apache `cgi/mod_wcl.c` se compile avec `apxs` :

```sh
cd cgi
apxs -c mod_wcl.c
```

(`apxs -c` compile uniquement ; utiliser `-a -i` pour installer et déclarer le
module dans Apache.)

## Notes

- Dépend de `Sys`, `Http` et `Reader`.
- Documentation historique : `archive/legacy-docs/Wcl/Wcl.html` et `cgi/README.txt`.
