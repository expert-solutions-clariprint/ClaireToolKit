# Http

`Http` fournit une couche HTTP bas niveau pour CLAIRE : filtres de transfert
(chunked, content-length, boundary, gzip), gestion des en-têtes, formulaires
`application/x-www-form-urlencoded` et `multipart/form-data`, uploads et
client HTTP GET/POST.

## Filtres principaux

- `chunker!` : encodage/décodage `Transfer-Encoding: chunked` (RFC 7230).
- `content_length_spy!` : limite la lecture au `Content-Length` annoncé.
- `boundary_reader!` : lecture des parties `multipart/form-data`.
- `html_special_char_converter!` : échappement HTML.
- `html_watcher!` : journalisation des entrées/sorties pour debug.

## Formulaires et uploads

- `handle_form_data_from_env` traite `application/x-www-form-urlencoded` et
  `multipart/form-data`.
- Les noms de fichiers uploadés sont réduits à leur nom de base puis
  assainis (caractères alphanumériques, `_`, `-`, `.` uniquement) ; les
  composants de session et de nom de champ sont également assainis, ce qui
  empêche toute traversée de répertoire.
- `WCL_UPLOAD_FOLDER` doit être défini pour les uploads.
- Le boundary multipart est extrait de façon robuste (`boundary=...`, avec ou
  sans guillemets, avec paramètres supplémentaires).

## En-têtes et compression

- Les réponses compressées émettent `Content-Encoding: gzip` (et non
  `Accept-Encoding`) lorsque `output_gizped?` est actif.
- `Accept-Encoding: gzip` n'est plus ajouté par défaut aux réponses.
- `parse_content_length` accepte une valeur vide comme `0` et rejette les
  valeurs négatives ou non numériques.
- `status_message` couvre les principaux codes HTTP (2xx, 3xx, 4xx, 5xx).

## Client HTTP

- `http_get` et `initialize_http_post` construisent les requêtes GET/POST.
- L'en-tête `Host` inclut le port lorsqu'il n'est pas le port par défaut du
  schéma (`80` HTTP, `443` HTTPS).

## Build et tests

Depuis le dossier du module :

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Http -f tests/test.cl -q
```

Les tests couvrent le parsing `Content-Length`, les codes de statut, `explode_url`,
le parsing `Content-Disposition`, le chunked encoding, les en-têtes de réponse
gzip, le multipart et l'assainissement des chemins d'upload.

## Notes

- Dépend de `Zlib` et `Openssl`.
- La documentation HTML historique est archivée dans
  `archive/legacy-docs/Http/Http.html` ; ce README est la référence actuelle.
