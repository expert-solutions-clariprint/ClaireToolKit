# LibLocale

Localization engine: languages, contexts, applicable terms, XML loading and
saving, binary and JSON serialization, and CLI generation options.

## Requirements

- `Core`, `Language`, `Sax`.
- Environment variables: `WCL_LOCALE_PATH`, `WCL_LOCALE_USER_PATH`,
  `DOCUMENT_ROOT`, `HTTP_HOST` (locale path resolution).

## API

- `LibLocale/locale_context!`, `use_locale`, `context_from_file`.
- `LibLocale/translate(ref)` and `applicable_translate(app, ref)`.
- `LibLocale/insert_term`, `get_term`, `delete_term`, `known_term?`,
  `get_best_term`, `get_translated_terms`.
- `LibLocale/load_xml`, `save_xml`, `load_serialized`, `save_serialized`,
  `save_json`, `reset_locale`, `merge_locale_with_xml_file`.
- CLI options: `-buildlocales`, `-locales2json`.

## Examples

```claire
(let ctx := LibLocale/locale_context!("/path/to/locale") in
  (LibLocale/load_xml(ctx),
   printf("~A\n", LibLocale/translate(ctx, "Hello"))))
```

## Build and Tests

```sh
./scripts/run-tests.sh LibLocale
```

The test suite covers 17 checks: XML loading, translations, contexts, escaped
JSON, portable serialization, locking, and errors.
