# WclSite

Application web framework based on `Wcl`, `Dbo`, `LibLocale`, `Mail`, `Soap`, and
`Md5`: users, groups and permissions, sessions, menus, forms, languages,
certificates, currencies, tickets, and database migrations.

## Requirements

- `Core`, `Wcl`, `Db`, `Dbo`, `Md5`, `LibLocale`, `Mail`, `Soap`.
- HTML pages declare `charset=iso-8859-1` (including the login screen); the UTF-8
  migration is deliberately postponed until the main application has migrated (see
  `AUDIT_QUALITE_MAINTENABILITE.md`).

## API

- Sessions/users: `check_session`, `check_session_validity`, `getSecureWebUser`,
  `update_databases`, `logout`.
- Menus/pages: `drawMenu`, `draw_login_page`, `print_index`, `url`, `url_img`,
  `url_webapp_file`, `add_html_header`.
- `.wcl` templates: `utilisateur.wcl`, `utilisateurs.wcl`, `langue.wcl`,
  `langues.wcl`, `groupe_*.wcl`.
- Permissions: `userCanAccess?`, `userCanModify?`, `userCanRead?`,
  `set_app_permission`.
- Installation/updates: `install_update.cl`, `dbupdate.cl`
  (`WCLSITE_ADMIN_PASSWORD` for the initial admin password).

## Build and Tests

From `WclSite/`:

```sh
CLAIRE_LIBS=/path/to/ClaireToolKit claire -s 7 7 -os 3 -cm
```

There is currently no dedicated automated test suite. The module has documented
security and technical-debt issues in `AUDIT_QUALITE_MAINTENABILITE.md`; pages use
ISO-8859-1 encoding, and XSS fixes must respect this choice until the UTF-8 migration
is complete.
