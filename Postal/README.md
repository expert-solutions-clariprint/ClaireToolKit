# Postal

Postal addresses, ISO 3166 reference data (countries, regions, zones), Dbo
persistence, and WclSite web forms.

## Requirements

- `Core`, `Sax`, `WclSite` (and therefore `Dbo`, `Db`, ...).

## API

- `Postal/address!`, `address_serialize`, `address_unserialize`.
- `Postal/get_world`, `get_countries`, `get_country`, `get_regions`, `get_zone`.
- Address and WclSite integration classes: `postal_address`, `WebAdressBook`,
  `WebAdress`, `WebAdressFlag`.
- Dbo migration/initialization: `Postal/db_update_model`.

## Build and Tests

```sh
cd Postal && claire -os 3 -cm
```

There are currently no dedicated tests.
