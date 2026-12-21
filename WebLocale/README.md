# WebLocale

Outil d'administration WclSite pour traduire les libellés via `LibLocale`, et
startup item enregistrant les termes non traduits en session.

## Dépendances

- `Core`, `LibLocale`, `WclSite`.

## API principale

- `WebLocale/WEB_LOCALE_TOOL` : menu outil de traduction.
- `WebLocale/load_wcl` : charge le formulaire de traduction.
- `WebLocale/WEB_LOCALE_STARTUP_ITEM` : startup item WclSite.
- `WebLocale/sortref`, `html_escape` (échappement des valeurs affichées).

## Build et tests

```sh
cd WebLocale && claire -os 3 -cm
```

Pas de tests dédiés actuellement.
