# Pdf

Génération et lecture de documents PDF 1.4, rendu HTML/CSS avec sauts de page,
support PNG/JPEG/polices et signatures (dépendance `Openssl` optionnelle).

## Dépendances

- `Core`, `Serialize`, `Language`, `Zlib` (compression et PNG).
- `Openssl` est chargé optionnellement pour les signatures/vérifications.

## API principale

- `Pdf/document!(format, landscape?)` : crée un document.
- `Pdf/print_in_html(doc)`, `Pdf/end_of_html(doc)` : rendu HTML/CSS.
- `Pdf/print_in_file(doc, path)`, `Pdf/print_in_port(doc, port)` : export.
- `Pdf/print_in_html(doc)` + API bas niveau (pages, texte, chemins, images,
  annexes, en-têtes/pieds de page) dans `source/api.cl`.
- Lecteur PDF et vérification de signature dans `source/reader.cl`.
- Images : PNG (niveaux de gris, RGB, palette) et JPEG. Les PNG avec canal
  alpha (`RGBA` et `gray+alpha`, 8 bits) sont exportés avec un masque PDF
  `/SMask`.

## Exemple

```claire
(let d := Pdf/document!("A4", false) in
  (Pdf/print_in_html(d),
   ?>Hello PDF<?,
   Pdf/end_of_html(d),
   Pdf/print_in_file(d, "/tmp/hello.pdf")))
```

## Build et tests

```sh
./scripts/run-tests.sh Pdf
```

La suite couvre 12 checks : PDF deflate/non compressé, restauration du port de
sortie, récupération après erreur, en-tête/fin de fichier et absence de
dépendance obligatoire à `Openssl`.

Documentation HTML historique : `archive/legacy-docs/Pdf/Pdf.html`.
