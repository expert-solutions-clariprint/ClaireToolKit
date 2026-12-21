# Postal

Adresses postales, référentiel ISO 3166 (pays, régions, zones), persistance Dbo
et formulaires web WclSite.

## Dépendances

- `Core`, `Sax`, `WclSite` (donc `Dbo`, `Db`, ...).

## API principale

- `Postal/address!`, `address_serialize`, `address_unserialize`.
- `Postal/get_world`, `get_countries`, `get_country`, `get_regions`, `get_zone`.
- Classes d'adresses et d'intégration WclSite : `postal_address`,
  `WebAdressBook`, `WebAdress`, `WebAdressFlag`.
- Migration/initialisation Dbo : `Postal/db_update_model`.

## Build et tests

```sh
cd Postal && claire -os 3 -cm
```

Pas de tests dédiés actuellement.
