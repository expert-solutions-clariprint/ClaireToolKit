# WclSite

Framework web applicatif basé sur `Wcl`, `Dbo`, `LibLocale`, `Mail`, `Soap` et
`Md5` : utilisateurs, groupes et permissions, sessions, menus, formulaires,
langues, certificats, devises, tickets et migrations de base.

## Dépendances

- `Core`, `Wcl`, `Db`, `Dbo`, `Md5`, `LibLocale`, `Mail`, `Soap`.
- Les pages HTML déclarent `charset=iso-8859-1` (y compris l'écran de connexion) ;
  la migration UTF-8 est volontairement reportée tant que l'application
  principale n'a pas migré (voir `AUDIT_QUALITE_MAINTENABILITE.md`).

## API principale

- Session/utilisateurs : `check_session`, `check_session_validity`,
  `getSecureWebUser`, `update_databases`, `logout`.
- Menus/pages : `drawMenu`, `draw_login_page`, `print_index`, `url`,
  `url_img`, `url_webapp_file`, `add_html_header`.
- Moules `.wcl` : `utilisateur.wcl`, `utilisateurs.wcl`, `langue.wcl`,
  `langues.wcl`, `groupe_*.wcl`.
- Permissions : `userCanAccess?`, `userCanModify?`, `userCanRead?`,
  `set_app_permission`.
- Installation/mise à jour : `install_update.cl`, `dbupdate.cl`
  (`WCLSITE_ADMIN_PASSWORD` pour le mot de passe admin initial).

## Build

Depuis `WclSite/` :

```sh
CLAIRE_LIBS=/chemin/vers/ClaireToolKit claire -s 7 7 -os 3 -cm
```

Pas de suite de tests automatisés dédiée actuellement. Le module a des points de
sécurité/dette documentés dans `AUDIT_QUALITE_MAINTENABILITE.md` ; les pages
affichent les encodages ISO-8859-1 et les corrections XSS doivent respecter ce
choix tant que la migration UTF-8 n'est pas faite.
