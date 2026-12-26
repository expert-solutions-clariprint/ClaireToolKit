# WebLocale

WclSite administration tool for translating labels via `LibLocale`, and a startup
item that records untranslated terms in the session.

## Requirements

- `Core`, `LibLocale`, `WclSite`.

## API

- `WebLocale/WEB_LOCALE_TOOL`: translation tool menu.
- `WebLocale/load_wcl`: loads the translation form.
- `WebLocale/WEB_LOCALE_STARTUP_ITEM`: WclSite startup item.
- `WebLocale/sortref`, `html_escape` (escaping displayed values).

## Build and Tests

```sh
cd WebLocale && claire -os 3 -cm
```

There are currently no dedicated tests.
