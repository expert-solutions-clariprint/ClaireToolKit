# LibLocale

Moteur de localisation : langues, contextes, termes applicables, chargement et
sauvegarde XML, sérialisation binaire et JSON, options de génération CLI.

## Dépendances

- `Core`, `Language`, `Sax`.
- Variables d'environnement : `WCL_LOCALE_PATH`, `WCL_LOCALE_USER_PATH`,
  `DOCUMENT_ROOT`, `HTTP_HOST` (résolution des chemins de locales).

## API principale

- `LibLocale/locale_context!`, `use_locale`, `context_from_file`.
- `LibLocale/translate(ref)` et `applicable_translate(app, ref)`.
- `LibLocale/insert_term`, `get_term`, `delete_term`, `known_term?`,
  `get_best_term`, `get_translated_terms`.
- `LibLocale/load_xml`, `save_xml`, `load_serialized`, `save_serialized`,
  `save_json`, `reset_locale`, `merge_locale_with_xml_file`.
- Options CLI : `-buildlocales`, `-locales2json`.

## Exemple

```claire
(let ctx := LibLocale/locale_context!("/chemin/vers/locale") in
  (LibLocale/load_xml(ctx),
   printf("~A\n", LibLocale/translate(ctx, "Hello"))))
```

## Build et tests

```sh
./scripts/run-tests.sh LibLocale
```

La suite couvre 17 checks : chargements XML, traductions, contextes, JSON
échappé, sérialisation portable, verrouillage et erreurs.
