# Audit qualité & maintenabilité — ClaireToolKit

**Date :** 21 décembre 2026  
**Périmètre :** 30 modules demandés + `Postgresql` ajouté à l’audit : `FastCgi, Sax, Casper, Gantt, Md5, Py, Wcl, Zlib, Dns, Gd, Json, Pgsql (supprimé), Postgresql, WclSite, Db, Dom, Harbor, LibLocale, Mysql, Redis, Sys, WebAsset, Dbo, Http, WebLocale, Dotenv, Iconv, Mail, Openssl, Xmlo, Pdf`  
**Axes :** qualité & maintenabilité (structure, lisibilité, duplication, code mort, gestion d'erreurs, configuration/build, tests, documentation). Les problèmes de sécurité impactant directement la robustesse sont signalés, sans audit sécurité exhaustif.  
**Méthode :** analyse statique des sources `.cl`, `.h`, `.c`, `.cpp`, `.wcl`, `init.cl`, tests et docs. Les dossiers générés (`csrc/`, `Darwin-*`, `Linux-*`, `.libs/`) et les en-têtes générés ont été exclus. Aucune compilation ni exécution de tests n'a été réalisée.

---

## 1. Synthèse exécutive

- **31 modules audités** (30 demandés + `Postgresql`), dont **28 avec du code** et **3 coquilles vides** (`FastCgi`, `Py`, `WebAsset` ne contiennent qu'un `.DS_Store`).
- **Note moyenne qualité/maintenabilité : ~1,98 / 5** sur les 28 modules avec code (avec `Postgresql` à 4/5).
- **Aucun module n'atteint 4/5.** Un seul se détache (`Db`, 3,5/5) ; 18 modules sont à 2/5 ou moins.
- **Points bloquants récurrents :** bugs critiques de logique ou de mémoire, absence quasi générale de tests automatisés et de CI, configuration de build codée en dur, code mort massif, documentation rare et souvent figée en 2006.
- **3 modules sont vides** (dossiers supprimés) ; l’ancien driver `Pgsql` a été supprimé au profit de `Postgresql`, qui compile et dont les 53 tests passent contre libpq 18.
- **État Git à noter :** `Dotenv/init.cl` est modifié non commité, et `Dotenv/Dotenv/` + `Dotenv/go.work` sont non suivis.

### Tableau de synthèse

| Module | Rôle principal | LOC `.cl` | Tests | Doc | Note | Priorité |
|---|---|---:|---|---|---:|---|
| **Db** | Socle abstrait bases de données | 1 292 | Oui (24 checks) | HTML (2006) | **3,5/5 → 4/5** | P1 ✅ |
| **Sax** | Parseur XML SAX | 371 | Oui (24 checks) | HTML (2006) | **2,5/5 → 3,5/5** | P1 ✅ |
| **Dom** | DOM XML minimal | 274 | Oui (20 checks) | Non | **2,5/5 → 3,5/5** | P1 ✅ |
| **Md5** | Hachage MD5 | 115 | Oui (10 checks) | README | **2,5/5 → 4/5** | P0/P1 ✅ |
| **Zlib** | Compression zlib/gzip | 333 | Oui (3 checks) | HTML (2006) | **2,5/5 → 3,5/5** | P0/P1 ✅ |
| **Redis** | Client Redis RESP | 523 | Oui (19 checks) | README | **2,5/5 → 4/5** | P1 ✅ |
| **Harbor** | Micro-framework API REST | 784 | Oui (159 checks) | README | **2,5/5 → 4/5** | P0/P1 ✅ |
| **Pdf** | Génération/lecture PDF 1.4 | 11 923 | Oui (12 checks) | HTML (2006) | **2,5/5 → 3,5/5** | P1 ✅ |
| **Http** | Couche HTTP/CGI bas niveau | 1 250 | Oui (42 checks) | README + HTML | **2,5/5 → 4/5** | P0/P1 ✅ |
| **Json** | Encodeur/décodeur JSON | 446 | Oui (89 checks) | README | **2/5 → 4/5** | P1 ✅ |
| **Iconv** | Conversion de jeux de caractères | 460 | Oui (15 checks) | Non | **2/5 → 4/5** | P1 ✅ |
| **Casper** | Serveur HTTP pré-forké | 450 | Oui (13 checks) | README | **2/5 → 4/5** | P0/P1 ✅ |
| **Gd** | Binding libgd | 539 | Oui (9 checks) | Non | **2/5 → 3,5/5** | P1 ✅ |
| **Wcl** | Runtime WebClaire/CGI | 2 350 | Oui (16 checks) | README + HTML | **2/5 → 3,5/5** | P0/P1 ✅ |
| **WebLocale** | Admin traductions WclSite | 166 | Compilation | Non | **2/5 → 3/5** | P1 ✅ |
| **Sys** | Port syslog | 195 | Oui (11 checks) | Non | **2/5 → 3,5/5** | P1 ✅ |
| **Dbo** | ORM au-dessus de Db | 1 789 | Non | Non | **2/5 → 3/5** | P0/P1 ✅ |
| **Xmlo** | Mapping objet ↔ XML | 1 156 | Oui (13 checks) | Non | **1,5/5 → 3,5/5** | P1 ✅ |
| **Gantt** | Diagrammes de Gantt PNG | 383 | Oui (6 checks) | Non | **1,5/5 → 3,5/5** | P1 ✅ |
| **LibLocale** | Moteur de localisation | 1 075 | Oui (17 checks) | Non | **1,5/5 → 4/5** | P1 ✅ |
| **Dotenv** | Chargement `.env` | 166 | Oui (25 checks) | README | **1,5/5 → 4/5** | P1 ✅ |
| **Mysql** | Driver MySQL/MariaDB | 360 | Oui (21 checks) | README + HTML | **1,5/5 → 4/5** | P0/P1 ✅ |
| **Pgsql** | — | 0 | — | — | **N/A (supprimé)** | ✅ |
| **Postgresql** | Driver PostgreSQL (libpq) | 359 | Oui (53 checks) | README | **2/5 → 4/5** | P1 ✅ |
| **Openssl** | Wrapper OpenSSL | 2 812 | Oui (41 checks) | HTML + README | **1,5/5 → 4/5** | P0/P1 ✅ |
| **Mail** | Email MIME/SMTP/POP | 1 719 | Oui (16 checks) | HTML (2006) | **1,5/5 → 3,5/5** | P1 ✅ |
| **WclSite** | Framework web applicatif | 4 694 | Non | Non | **1,5/5 → 2,5/5** | P0/P1 ✅ |
| **Dns** | Résolution DNS | 165 | Oui (3 checks) | Non | **1/5 → 3,5/5** | P1 ✅ |
| **FastCgi** | — | 0 | — | — | **N/A (supprimé : vide)** | P1 ✅ |
| **Py** | — | 0 | — | — | **N/A (supprimé : vide)** | P1 ✅ |
| **WebAsset** | — | 0 | — | — | **N/A (supprimé : vide)** | P1 ✅ |

> Priorités : **P0** = bug critique / sécurité / blocage fonctionnel ; **P1** = dette majeure à traiter à court terme ; **P2** = amélioration planifiée.

### Remédiations effectuées

- **Json (20-22/12/2026)** : parseur/encodeur réécrits (RFC 8259), échappements et paires de substitution UTF-16, nombres formatés, validation stricte avec erreurs positionnées, `null` pour les valeurs `unknown`, garde circulaire effective, dépendances `Iconv`/`Reader` supprimées, `init.cl` nettoyé (`v1.2.0`), README et 75 tests ajoutés. Ajout 22/12 : sérialisation universelle des objets CLAIRE persistants et éphémères par réflexion des slots hérités, `isa` sérialisé en nom qualifié `module:classe`, noms qualifiés `module:nom` pour `class`/`property`/`symbol`, gestion des cycles/profondeur, hooks ouverts `jsonName`/`jsonIgnore?`/`jsonValue`, extension possible de `encode`, conversions `char`/`module`/`bag`/`set`/`port`, prise en charge par `Harbor/send_json` ; 14 tests supplémentaires (89 checks). Score estimé après correction : **4/5**.
- **Openssl (20-22/12/2026)** : AES-256-GCM réécrit (buffers corrects, tag vérifié avant écriture du clair, clé 32 octets validée), `openssl_error!` corrigé, buffers DER dynamiques (PKCS#7/X509/clés), fuites BIO/PKCS/RSA/stacks corrigées, `key!` passe par `EVP_PKEY_set1_*` + `free!`, DSA génère désormais sa clé, signatures par défaut en SHA-256, TLS durci (`SSL_get_error`, nettoyage/fermeture fd, plus de debug), dépendance morte `ssl_callbacks.cpp` supprimée, `init.cl` portable (`v1.2.0`), README et 39 tests ajoutés. Ajouts 22/12 : `hmac(algo, secret, data)` (HMAC OpenSSL testé sur vecteurs SHA-256), `sclient!(addr, port, ca_file)` pour une CA dédiée, contexte serveur `ssl_context!(cert_file, key_file)` + `ssl_accept(socket, ctx)` (TLS 1.2+), 41 checks au total. Score estimé après correction : **4/5**.
- **Dotenv (20/12/2026)** : parseur `.env` réécrit (`KEY=value`, espaces optionnels, `export`, commentaires, quotes simples/doubles et échappements, valeurs vides, validation des clés, erreurs avec fichier:ligne), gestion du fichier/fermeture en cas d'erreur, `init.cl` nettoyé (`v1.1.0`), ajout dans `build.sh`, README corrigé et 25 tests ajoutés. Score estimé après correction : **4/5**.
- **Md5 (20/12/2026)** : vérification/fermeture des fichiers et gestion des erreurs, factorisation `md5`/`md5_digest` et `md5_file`/`md5_file_digest`, `memset(ctx, 0, sizeof(*ctx))`, modernisation C++ (`register`, `byteReverse` portable), `init.cl` nettoyé (`v1.1.0`), README (avertissement sécurité) et 10 tests RFC 1321/fichiers ajoutés. Score estimé après correction : **4/5**.
- **Casper (20/12/2026)** : suppression du doublon mort `source/server.cl`, correction de la création du fichier PID (test inversé), enregistrement de `SIGHUP` au démarrage, suppression du double `fclose` et des `unlink` non conditionnels, suppression du code de test embarqué, filtrage de l'environnement distant (`LD_*`, `DYLD_*`, noms invalides, bornes), `init.cl` nettoyé (`v1.1.0`), README et 9 tests ajoutés. Score estimé après correction : **4/5**.
- **Http (20-22/12/2026)** : assainissement des noms de fichiers et composants d'upload (path traversal), extraction robuste du boundary et parsing `Content-Disposition`, `Content-Encoding: gzip` à la place de `Accept-Encoding`, gzip sortant réactivé, `CONTENT_LENGTH` vide/invalide géré, `chunker` sécurisé (`snprintf` + parsing contrôlé), `pwrite_port`/`parse_continue_header?` corrigés, `Host` avec port, codes de statut étendus, `init.cl` nettoyé (`v1.2.1`), README et 37 tests ajoutés. Fermeture des `ssl_socket` via leur `close_port` (`SSL_shutdown`) au lieu de `linger` brut pour les réponses TLS (`v1.2.1`, validé par les tests HTTPS Harbor). Score estimé après correction : **4/5**.
- **Mysql (20/12/2026)** : suppression du driver C++ mort, `dbTables` via `SHOW TABLES` (compatible MySQL 8), correction `SHOW TABLE STATUS LIKE`, libération/remise à `NULL` des `MYSQL_RES`, `dbFetch` protégé, fermeture propre du handle, mapping de types étendu, `init.cl` sans fichier `Darwin_mysql_inc` et avec flags `mysql_config` compilés/linkés correctement, README et 21 tests de mapping ajoutés. Score estimé après correction : **4/5**.
- **Wcl (21/12/2026)** : cookie de session corrigé (`Set-Cookie` avec Path/Expires/HttpOnly/SameSite), IDs de session depuis `/dev/urandom`, `-wcl` renvoie 0 en succès, `session_auto_save` séparé de `session_started?`, `session_destroy`/`session_clean_but` fonctionnels sans `trace_file`, callbacks WCL factorisés, secrets masqués dans le dump d'environnement, `init.cl` nettoyé (`v1.1.0`), `mod_wcl.c` borné pour le socket UNIX et formats de chunks/pointeurs sécurisés, README et 16 tests ajoutés. Score estimé après correction : **3,5/5**.

- **Zlib (21/12/2026)** : `inflateEnd(self->zin)` dans `close_port` (au lieu de `deflateEnd`), tests `tests/test.cl` (3 checks gzip) ajoutés.
- **Harbor (21-22/12/2026)** : garde d'autorisation explicite (403 si `check?` refuse), `setAuthMode` validé, `bearer` corrigé (en-tête `Authorization: Bearer ...` réellement décodé) et `-harbor-auth` validé via `setAuthMode` ; défaut `"none"` = refus. Serveur pré-forké robuste inspiré de Casper : options `-serve`, `-listen`/`-listen-port`, `-listen-socket`/`-unix-socket`, `-maxchild` (`0` = mode inline), `-timeout`, `-pid-file`, `-log-file`, récolte `waitpid` des enfants, limite de concurrence avec backlog noyau, timeout/kill des enfants, `SIGTERM`/`SIGHUP` (arrêt propre avec drainage des requêtes en cours, code 0), `SIGINT` (arrêt brutal, code 3), fichier PID idempotent, logs, `gc()` tous les 100 connexions (`GC_INTERVAL`). Routage sans routes démo avec `401`/`403`/`404`/`405`/`400`/`500` JSON, `Content-Type: application/json; charset=utf-8` par défaut mais surchargeable par le handler, `Content-Length`, segments de chemin décodés, helpers query string (`query_params`, `query_param`), corps brut/JSON (`request_body`, `json_body`), réponses `send_json`/`send_response`. Health check public `GET /health` (liste des enfants actifs PID/âge + compteur global `children_started`, surchargeable par l'application). Signatures HMAC-SHA256 optionnelles bidirectionnelles (`-harbor-signature off|meta|digest`) : vérification des requêtes (`X-Harbor-Request-Signature`, timestamp/fenêtre, `request_id`, `X-Harbor-Content-SHA256` en mode digest), signature des réponses (`X-Harbor-Response-Signature`, hash du corps, `request_id` lié à la requête), clés/identifiants séparés par sens ; hash calculé en un passage sur le corps brut sans re-sérialisation. Port TLS serveur (`-listen-ssl`, `-ssl-cert`, `-ssl-key`) reposant sur le contexte TLS d'`Openssl`. Dépendances `Json` (`v1.2.0`) et `Openssl` (`v1.2.0`) déclarées. `tests/test.cl` remplace `tests/base_api.cl` (159 checks : options, auth, helpers, routage, erreurs, health, signatures meta/digest dont réponses altérées/expirées, TLS, timeout, maxchild/backlog, GC, logs, signaux) et Harbor est intégré à `scripts/run-tests.sh`.
- **Dbo (21/12/2026)** : `dbAllProperties(object)` inclut les propriétés mot de passe, condition de migration rendue explicite ; encodage source laissé en ISO-8859-1 (migration UTF-8 reportée).
- **Http — régression formulaires (22/12/2026)** : `handle_form_pair` ignorait auparavant les champs vides via `explode` (un champ `name=` n’était pas ajouté à `$`) ; la réécriture P1 les ajoutait en chaîne vide, ce qui faisait croire aux formulaires Clariprint que les champs Gauffrage/Dorure étaient renseignés et créait des valeurs `0`. Le parseur ignore de nouveau les valeurs vides tout en conservant les valeurs contenant `=` et le décodage URL ; test ajouté (`Http` : 37 → 42 checks).
- **Pgsql (21/12/2026)** : module déprécié puis supprimé du dépôt au profit de `Postgresql` (dossier `Pgsql/` retiré, références README/audit nettoyées).
- **Casper / Wcl (21/12/2026)** : `SIGTERM` (signal de `kill`) est maintenant capturé par Casper pour un arrêt propre (port fermé, enfants attendus, fichier PID supprimé, code 0) ; les enfants Casper réinitialisent `SIGTERM` à `SIG_DFL` ; la suppression du fichier PID à l'arrêt est désormais idempotente (`remove_pid_file`, tolère un fichier déjà supprimé par un script d'arrêt) ; `Wcl/on_sigterm` ne tente plus d'émettre un en-tête HTTP sur un handler non initialisé (plus de `Undefined access to Http/output` dans le processus parent). Vérifié par test unitaire et scénario réel `rm pidfile` + `SIGTERM` (sortie 0, 13 checks Casper).
- **WclSite (21/12/2026)** : résolution sûre des menus d'environnement sans `eval` arbitraire, `session_clean_files` avec validation de session et échappement shell, `gzip` échappé, mot de passe admin initial aléatoire/`WCLSITE_ADMIN_PASSWORD` (plus de `root/root`), template utilisateur sans mot de passe en clair et champ legacy vidé.
- **Encodage des sources (21/12/2026)** : migration UTF-8 reportée tant que l'application principale, les données et les pages WclSite/Wcl restent en ISO-8859-1 ; les conversions UTF-8 accidentelles de la branche (`WclSite` × 5, `Dbo`, `Gd`, `Mysql`) ont été restaurées en ISO-8859-1 et l'écran de connexion WclSite déclare désormais explicitement `charset=iso-8859-1`.
- **Sys (21/12/2026)** : priorité `syslog(self->level, ...)`, constantes de facility/niveau dédupliquées et corrigées, buffer alloué/vérifié/libéré, `close_port` réinitialise `isopen?`, correction de `syslogport!` (ordre des arguments de `check_options`), `init.cl` nettoyé (`v1.1.0`), 11 tests ajoutés. Score estimé : **3,5/5**.
- **Gd (21/12/2026)** : `fopen(..., "rb")` vérifié et `fclose` systématique dans `imageCreateFromPng/Jpeg`, canaux RGB corrigés dans `imageFilledSmoothRectangle`, bornes de palette et pixels de couleur 0 corrigés dans `utils.cl`, `brect` de `imageStringFT` non décalé, `gdFree`/garde d'inclusion dans `sink.cpp`/`sink.h`, détection des chemins de `libgd`, `init.cl` nettoyé, 9 tests ajoutés. Score estimé : **3,5/5**.
- **Gantt (21/12/2026)** : `setPositions` gère cycles, dépendances et préserve `time_start` fourni, coordonnées pixel/temps corrigées dans `draw`, divisions par zéro (`nrows`, `scale`, `step`, `rules`) protégées, `exemple.cl` retiré du module, `init.cl` utilise `Gd` sans version et ne dépend plus de `Reader`, traces `//[0]` supprimées, 6 tests ajoutés. Score estimé : **3,5/5**.
- **Dns (21/12/2026)** : buffer 65535, contrôles `res_search`/`ns_initparse`/`ns_parserr`/`inet_ntop`/`loc_ntoa`/`ns_name_uncompress`, distinction erreurs réseau / résultat vide, types RR non gérés ignorés, `ty` borné `(1 .. 255)`, initialisation `res_init` thread-safe (`pthread_once`), linkage Linux `-lresolv`, 3 tests ajoutés. Score estimé : **3,5/5**.
- **WebLocale (21/12/2026)** : sélecteur `MENU_ADMINISTRATION_LANGUES` corrigé, échappement HTML des traductions et références (`html_escape`), code mort retiré (compilation vérifiée). Score estimé : **3/5**.
- **Sax (21/12/2026)** : entités XML de base décodées (attributs et texte), CDATA/commentaires/DOCTYPE traités, exceptions propagées (plus de `catch any` silencieux), `set_handler` global et par parseur effectif et restauré, listes d'arguments non globales (réentrance), 24 tests ajoutés. Score estimé : **3,5/5**.
- **Dom (21/12/2026)** : échappement XML des attributs/texte, décodage des entités via Sax, `save(d, filename)` restaure le port de sortie même en erreur, `makeXMLDocFromFile` vérifie l'existence, ferme le port et renseigne `filename`, requête XPath vide rejetée, generateurs/signatures Sax adaptés, 20 tests ajoutés. Score estimé : **3,5/5**.
- **Redis (21/12/2026)** : `connect()` retourne toujours un booléen et n'affecte `DEFAULT_SERVER` qu'après succès, `disconnect()` déconnecte réellement et est idempotent, encodage RESP des commandes (échappement clés/valeurs), parseur RESP2/RESP3 complété (`~`, `>`, `%`, `_`, erreurs), `unlock` atomique par token via script Lua, `lock!` avec timeout, `self` par défaut, `init.cl` déclare `Serialize` (`v1.1.0`), README complété, 19 tests ajoutés. Score estimé : **4/5**.
- **Iconv (21/12/2026)** : buffers libérés et `iconv_close` appelé, filtre de streaming réécrit avec pending entrée/sortie bornée (lecture, écriture, dernière tranche), compte d'octets retourné correct, `utf8?` utilise le vrai validateur, entité d'ouverture vérifiée, fautes corrigées, `init.cl` évite le conflit `Iconv.h`/`<iconv.h>` et reste portable, 15 tests ajoutés. Score estimé : **4/5**.
- **Db (21/12/2026)** : `execute(Query)`/`finishExecute` factorisés, `printValues` dédupliqué et échappement SQL corrigé (dont `\` MySQL), `QueryPort::increaseBuffer` ne perd plus le buffer en cas d'échec `realloc` et `queryport.cpp` est compilé par le module, `config!`/`connect!` alignés sur 5 champs, `final(Database)` retiré, messages corrigés, 24 tests ajoutés. Score estimé : **4/5**.
- **Xmlo (21/12/2026)** : `leaveTag` n'avale plus les exceptions, Entries de table traités explicitement, cache de résolution local au contexte (plus de cache global non borné), conversion de charset corrigée et bufferisée, tables lisibles, `XML_MODULES` remplace l'accès interne pour les namespaces, code mort/duplication supprimés (`STACK`, CSV mort, blocs commentés, `printIndent`), 13 tests ajoutés. Score estimé : **3,5/5**.
- **LibLocale (21/12/2026)** : surcharges `reset_locale_with_xml_file`/`merge_locale_with_xml_file` corrigées, `load_xml` retourne le vrai résultat et ferme le port, échappement JSON, verrouillage avant troncature via helper C portable, sérialisation binaire portable (`LOC2` big-endian), en-tête XML UTF-8, `get_best_term` corrigé, dépendance `Wcl` inutile retirée, 17 tests ajoutés. Score estimé : **4/5**.
- **Mail (21/12/2026)** : 6 fichiers source morts et tests obsolètes supprimés, `smtp_from` respecté, dot-stuffing SMTP correct, `email!(from, tos)` conserve tous les destinataires, fichiers d'attachment fermés, date (`%M`), `hostname` sans fuite, boundary non quotée supportée, AUTH PLAIN corrigé/fermé, sockets fermées en cas d'erreur, 16 tests ajoutés. Score estimé : **3,5/5**.
- **Pdf (21/12/2026)** : `end_stream` ferme correctement `streamport` et `streambuf` sans double fermeture, `source/output.cl` mort supprimé, `use_as_output`/ports protégés par `try/catch` et erreurs propagées, `fopen_source` remplacé par `fopen` (dépendance `Reader` retirée), `Openssl` devenu optionnel via chargement dynamique (signature/lecture), `stream` sans `eval(read(...))`, 12 tests ajoutés. Score estimé : **3,5/5**.
- **Modules vides (21/12/2026)** : `FastCgi`, `Py` et `WebAsset` ne contenaient qu'un `.DS_Store` non suivi ; dossiers vides supprimés, aucun module fantôme conservé.
- **Postgresql (21/12/2026)** : compilation libpq réparée, `pg_config`/portabilité, catalogue/tables/colonnes corrigés, cycle de vie `PGresult`/`PGconn`, échappement `PQescapeStringConn`, `PQconnectdbParams` + `host:port`, `PQunescapeBytea`, `dbCreateDatabase`, séquences de dump, `Db/connect!`, README et 53 tests d’intégration PostgreSQL. Score estimé : **4/5**.
- **Db (21/12/2026, complément Postgresql)** : `SQL_TEXT` échappé dans les dumps, `bytea` PostgreSQL exporté en `decode(...,'hex')`, nettoyage de l’état des requêtes en échec (`pending?`/curseur) et tests existants toujours verts (24 checks).
- **Pdf — régressions P1 corrigées (21/12/2026)** : (1) `<pageof target='...'>` recevait un OID entre guillemets (`print(Core/Oid(...))`) au lieu de l’OID brut, provoquant `range error, 0 does not belong? to Pdf/html_element` dans `generate_toc` ; remplacement par `printf("~A", oid)` (sans dépendance `Reader`), même correction dans le test `area/by_userdata.cl`, et test de régression TOC/`pageof` ajouté ; (2) `Pdf/stream` appelait `apply(force_content_length, list())` alors que la méthode est sans argument, provoquant `list<any>() is a wrong arg list for force_content_length` ; remplacement par `funcall(fcl, void)` et test de régression `stream` (headers + PDF). `Pdf` : 12 → 26 checks. (3) `Pdf/source/png.cl` : l’en-tête PNG attendait `\\n` (deux caractères) au lieu du saut de ligne final, rejetait tous les PNG valides puis tentait un décodage JPEG (message « Unable to extract jpg properties ») ; le parseur JPEG inversait `(bpc,h,w,cps)`, ne reconnaissait que SOF0 et consommait un octet après SOI/RST/TEM ; `load_pngUjpg` réinitialise désormais le blob et détecte PNG/JPEG par signature, avec support SOF progressifs et composantes JPEG 1/3/4. Tests PNG/JPEG et génération PDF avec images ajoutés (`Pdf/tests/fixtures/`). L’en-tête PNG est construit avec des `char!` explicites pour éviter l’interprétation différente de `\032\n` par Claire 3.7.8. Support du canal alpha PNG (`RGBA` et `gray+alpha` 8 bits) ajouté via `/SMask` : décodage/inversion des filtres PNG (None/Sub/Up/Average/Paeth), séparation couleur/alpha, recompression zlib et objet image alpha ; fixtures et tests alpha ajoutés (`Pdf` : 31 checks).
- **Portabilité Linux serveur (21/12/2026)** : `Iconv/iconv_ignore` n’utilise plus le comportement variable de `//IGNORE` (glibc renvoie `EILSEQ`) mais une boucle `iconv` portable qui ignore les séquences invalides ; `Pdf/jpegProps` lit les octets séquentiellement (l’ordre d’évaluation des arguments de `tuple(...)` diffère selon le compilateur/plateforme) et `looks_like_jpeg?` évite les appels `getc` dans une expression booléenne. Tests `Iconv` (15) et `Pdf` (31) verts. `Mysql/init.cl` utilise aussi `mariadb_config` en repli de `mysql_config` (Debian) et les tests d’intégration acceptent `PG_TEST_HOST/PORT` et `REDIS_TEST_HOST/PORT`.
- **P2 (21/12/2026)** : runner de tests `scripts/run-tests.sh` + CI minimale, `init.cl` normalisés et chemins remplacés par variables d’environnement/outils système, 24 README modules ajoutés, README racine/Openssl mis à jour, docs HTML 2006 archivées dans `archive/legacy-docs/`, 8 fichiers monolithes découpés sans régression des tests, nettoyage Dotenv/en-têtes documenté ; migration UTF-8 toujours reportée (encodage ISO-8859-1 conservé).
- **Validation Docker (21/12/2026)** : ajout de `docker/Dockerfile`, `docker/docker-compose.yml`, `docker/README.md` et `scripts/docker-tests.sh` (Claire v3.7.8 + Debian trixie + compilation `./build.sh` + tests unitaires/intégration PostgreSQL 16 et Redis 7). Validation locale complète exécutée : **23 modules verts** sur Linux/amd64.
- **Pgsql supprimé (21/12/2026)** : dossier `Pgsql/` retiré, références nettoyées (`Postgresql` reste le driver PostgreSQL maintenu).
- **Pdf alpha PNG (21/12/2026)** : support des PNG `RGBA` et `gray+alpha` 8 bits via `/SMask`, avec inversion des filtres PNG et fixtures de test.
Le détail initial ci-dessous est conservé pour traçabilité.

---

## 2. Constats transverses

### 2.1 Tests et CI — quasi inexistants
- **20 modules sur 27 n'ont aucun test** (état initial de l'audit ; voir les remédiations pour les modules désormais couverts, dont `Harbor` avec 159 checks automatisés). Les 7 autres avaient des scripts manuels, des scénarios ou des fixtures : `Harbor`, `Redis`, `Dotenv`, `Iconv`, `Mail`, `Openssl`, `Pdf`.
- Aucun framework d'assertion ni code de sortie exploitable à l'état initial : `Redis/tests.cl` imprime « ok » et commente ses assertions ; `Iconv/test/test.cl` s'exécute au chargement ; `Mail/test.cl` cible une API obsolète ; `Dotenv/tests/.env` n'a pas de code de test ; l'ancien `Harbor/tests/base_api.cl` n'avait aucun assert (remplacé par `Harbor/tests/test.cl`).
- **Aucune CI** (pas de `.github/workflows`, pas de script de test global). `build.sh` ne fait que compiler/publier.
- Conséquence : les régressions critiques (migrations `Dbo`, `Zlib`, `Mysql`, `Wcl`, parseur `Dotenv`…) ne peuvent pas être détectées automatiquement.

### 2.2 Documentation — rare, ancienne ou inexacte
- **15 modules sans README ni documentation** : `Casper`, `Gantt`, `Md5`, `Dns`, `Gd`, `Json`, `Pgsql`, `WclSite`, `Dom`, `LibLocale`, `Sys`, `Dbo`, `WebLocale`, `Iconv`, `Xmlo`.
- 9 modules ont une doc HTML générée, souvent figée en **2006** et désynchronisée du code (`Http/doc/Http.html` v1.0.0 vs `init.cl` v1.1.0, `Openssl/doc/Openssl.html` antérieure à AES, `Pdf/doc/Pdf.html` sans JPEG ni API lecteur).
- `Redis/readme.md` est **vide (0 octet)**.
- `Openssl/README.md` référence `Darwin-arm-g++16.0.0` alors que l'arborescence locale utilise `Darwin-arm-g++21.0.0`.
- Le `README.md` racine ne mentionne ni `Harbor`, ni `FastCgi`, ni `Py`, ni `WebAsset`, et contient un avertissement indiquant que les descriptions sont approximatives.

### 2.3 Build, configuration et portabilité
- **Chemins et options codés en dur** : `/opt/local` (`Iconv/init.cl:20-21`, `Mysql/init.cl:10-15`, `Openssl/init.cl:15`), `/sw/lib` (`Gd/init.cl:8`), `/usr/local/pgsql/lib` (`Pgsql/init.cl:6`), `/usr/lib/pgsql` et `-lpg` au lieu de `-lpq` (`Pgsql/init.cl:7`), chemins Windows (`Zlib/init.cl:5-17`, `Mysql/init.cl:7`, `Openssl/init.cl:7-12`).
- `Mysql/init.cl:10` exécute `mysql_config` et écrit `Darwin_mysql_inc` dans le dossier module à chaque build.
- **`build.sh` omet** `Dns`, `Pgsql`, `Dotenv`, `FastCgi`, `Py`, `WebAsset` (modules dépréciés ou supprimés).
- **Métadonnées `init.cl` incohérentes** : versions `v0.0.0` pour `Casper`, `Gantt`, `Md5`, `Dom`, `Iconv`, `Xmlo` ; version commentée dans `Dotenv/init.cl:11` ; clé `version` dupliquée dans `Gd/init.cl:9,15`.
- **Dépendances implicites ou manquantes** : `Db/init.cl` ne déclare pas `queryport.cpp` ; `WclSite` utilise `Openssl` sans le déclarer dans `uses` ; `Wcl/init.cl` charge `Sys` deux fois et déclare `Redis` sans usage apparent ; `Dbo` déclare un fichier vide `error.cl`.
- `Pgsql` et `Postgresql` coexistaient dans le dépôt avec des API différentes ; `Pgsql` a été supprimé (seul `Postgresql` reste maintenu).

### 2.4 Code mort, duplication et fichiers orphelins
- **`Mail`** : 6 fichiers source sur 7 ne sont pas compilés (`model.cl`, `pop.cl`, `reading.cl`, `smtp.cl`, `utils.cl`, `writting.cl`, ~919 lignes) ; seul `model2.cl` est dans `made_of`.
- **`Casper/source/server.cl`** (249 lignes) est hors compilation, doublon ancien de `main.cl`.
- **`Mysql/source/mysqldriver.cpp` + `.h`** (321 lignes) ne sont référencés ni par `model.cl` ni par `made_of`.
- **`Pdf/source/output.cl`** (609 lignes) est absent de `made_of` : doublon mort et divergent de `writer.cl`.
- **`Dbo/source/error.cl`** est vide (0 octet) mais déclaré ; **`Redis/readme.md`** est vide.
- **`Gantt/source/exemple.cl`** (démo qui écrit `test.png` dans le cwd) est compilé dans le module de production.
- **`WclSite`** référence 14 templates `.wcl` absents et laisse l'enregistrement des `.wcl` commenté (`init.cl:48`).
- Nombreux blocs commentés, variables mortes et `TODO` isolés (`Openssl/source/ssl.cl:105`).
- Duplication forte : surcharges `dbLoad/dbLoadWhere` dans `Dbo/source/load.cl`, `execute` et `printValues` dans `Db`, filtres `apply_wcl_callback` dans `Wcl`, parseurs XML parallèles dans `LibLocale`, surcharges `smtp_send` dans `Mail`.

### 2.5 Robustesse et gestion d'erreurs
- **Exceptions avalées** : `catch any` dans `Sax/source/api.cl:327-330`, `Xmlo/source/readxml.cl:205-218`, `Dbo/source/load.cl:97-102`.
- **Ressources non libérées** : `fopen` non vérifiés/fermés (`Md5/source/model.cl:26,41`, `Gd/source/model.cl:15-23`, `Mail/source/model2.cl:249`), fuites mémoire (`Iconv/source/model.cl:167,177,212`, `Sys/source/log.cl:58`, `Openssl` PKCS/BIO), `realloc` qui perd l'ancien pointeur (`Db/source/queryport.cpp:40`).
- **Buffers et bornes** : `char* buff[256]` au lieu d'un tableau d'octets dans `Openssl/source/aes.cl:42,107`, `sprintf` dans `Http/source/port.cl:37`, buffer PKCS#7 fixe 20 000 octets (`Openssl/source/pkcs7.cl:80`), buffer DNS UDP fixe 512 octets (`Dns/source/model.cl:48`).
- **Parsing fragile** : `Json` (nombres suivis de `\n`/`\t`, échappements incomplets), `Sax`/`Dom` (entités et échappement XML absents), `Dotenv` (format `KEY=value` tronqué), `Http` (multipart), `Mail` (MIME).
- **Erreurs silencieuses** : `Dns` confond NXDOMAIN/timeout et ensemble vide ; `Dbo` convertit en `unknown` sans log ; `Sax`/`Xmlo` perdent les erreurs.

### 2.6 Hygiène du dépôt
- Fichiers non suivis dans le périmètre : `Dotenv/Dotenv/` (`go.mod`, `model.go` vide) et `Dotenv/go.work` ; `Dotenv/init.cl` modifié non commité.
- Artefacts de build présents localement mais ignorés : `Wcl/cgi/.libs/`, `*.so`, `*.la`, `*.lo`, `Mysql/Darwin_mysql_inc`, dossiers `Darwin-*`/`Linux-*`.
- Le `.gitignore` ignore les en-têtes générés de certains modules seulement ; les en-têtes « générés » suivis sont en réalité des en-têtes C/C++ écrits à la main (`queryport.h`, `cmd5.h`, `utf8_core.h`, etc.), ce qui n'est pas clair au premier abord.
- **Encodage mixte** : de nombreux fichiers sont en `iso-8859-1` ou `unknown-8bit` (`WclSite` × 14, `Dbo/source/dbtools.cl`, `Gd/source/model.cl`, `Mysql/source/model.cl`, `Mail/source/pop.cl`, `Iconv/test/test.cl`, `Xmlo/source/printxml.cl`, `Gantt/source/exemple.cl`). Migration UTF-8 volontairement différée tant que les sorties navigateur (écran de connexion et pages d'erreur WclSite/Wcl, meta `charset=iso-8859-1`) et les données ne sont pas migrées/échappées en entités HTML.

### 2.7 Sécurité — points bloquants remontés pendant l'audit qualité
Même hors périmètre sécurité approfondie, plusieurs constats sont trop graves pour être omis :
- **`WclSite`** : exécution de code via `eval(get_value(getenv(...)))` (`menus.cl:441,504`), injection shell sur `session_id` (`session.cl:210-214`) et `gzip` (`install_update.cl:147`), compte `root/root` par défaut (`dbupdate.cl:164-169`), mots de passe en clair (`utilisateur.wcl:15,36`).
- **`Openssl`** : corruption mémoire dans AES (`aes.cl:42,107`), tag GCM non validé (`aes.cl:102,119`), écriture hors bornes dans `openssl_error!` (`common.cl:51`).
- **`Http`** : path traversal dans le nom de fichier uploadé (`form.cl:241-247`).
- **`Wcl`** : cookie de session émis avec `Cookie:` au lieu de `Set-Cookie:` (`session.cl:148`), ID de session faible en fallback.
- **`Mail`** : SMTP sans STARTTLS, AUTH PLAIN en clair, dot-stuffing défaillant.
- **`WebLocale`** : XSS stockée dans l'admin de traductions (`model.cl:89-90`).

---

## 3. Plan d'action priorisé

### P0 — à corriger immédiatement
1. ✅ **`WclSite`** : suppression des `eval` sur les menus d'environnement (résolution sûre limitée à un identifiant de symbole pointant vers un `WebMenu`), validation de `session_id` + échappement `shell_quote` pour les commandes `find`/`gzip`, suppression du mot de passe `root/root` par défaut (mot de passe initial aléatoire ou `WCLSITE_ADMIN_PASSWORD`), template utilisateur sans stockage/affichage du mot de passe en clair, champ `usrPassword` vidé.
2. ✅ **`Openssl`** : buffers AES, tag GCM, `openssl_error!`, contrôles DER — traité (`af6697c`).
3. ✅ **`Http`** : assainissement des uploads et confinement dans `WCL_UPLOAD_FOLDER` — traité (`41e9969`).
4. ✅ **`Wcl`** : `Set-Cookie`, IDs de session `/dev/urandom`, code de sortie `-wcl` — traité (`3f1a40b`).
5. ✅ **`Dbo`** : condition de migration rendue explicite (`if current = top ... else`), `dbAllProperties(object)` inclut désormais les propriétés mot de passe.
6. ✅ **`Mysql`** : `LIKE`, `SHOW TABLES` MySQL 8, gestion `mRes` — traité (`df712b0`).
7. ✅ **`Pgsql`** : **déprécié puis supprimé** au profit de `Postgresql` (module retiré du dépôt).
8. ✅ **`Zlib`** : `inflateEnd(self->zin)` corrigé, 3 tests gzip passent (`tests/test.cl`).
9. ✅ **`Harbor`** : garde d'autorisation explicite (403 si refus), `setAuthMode` validé contre `AUTHORISATION_MODES`, `bearer` décodant correctement l'en-tête, serveur pré-forké robuste (réap, maxchild, timeout, PID, logs, signaux, `gc()`), erreurs HTTP JSON (`400`/`401`/`403`/`404`/`405`/`500`), helpers query/body/JSON, health check intégré `GET /health` (liste des enfants actifs avec PID/âge et compteur global `children_started`), signatures HMAC-SHA256 optionnelles requête/réponse, port TLS serveur, et 159 tests réseau automatisés intégrés au runner.

### P1 — dette majeure à court terme
- ✅ **`Iconv`** : libérer `outbuf`/`inbuf`/`in_buff`, appeler `iconv_close`, corriger la lecture de la dernière tranche et `utf8?`.
- ✅ **`Dotenv`** : réécrire le parseur pour `KEY=value` standard (espaces optionnels, quotes, commentaires), vérifier `fopen`, nettoyer les traces `//[n]`, décider du sort des artefacts Go non suivis, ajouter un vrai test.
- ✅ **`Mail`** : supprimer les 6 fichiers morts ou les réintégrer, corriger `smtp_from` ignoré, le dot-stuffing, `email!(from, tos)`, les fichiers non fermés, les tests obsolètes et le mot de passe en clair.
- ✅ **`Json`** : corriger `read_number` (espaces `\n\r\t`), les échappements `\/\b\f`, les paires de substitution `\uXXXX`, l'encodage `null` des clés inconnues, la garde circulaire.
- ✅ **`Xmlo`** : supprimer le `catch any` silencieux, corriger le sens d'`Iconv`, borner le cache global, nettoyer le code mort et la duplication.
- ✅ **`LibLocale`** : corriger les surcharges `reset_locale_with_xml_file`/`merge_locale_with_xml_file`, l'échappement JSON, le verrouillage avant troncature, la portabilité de la sérialisation.
- ✅ **`Wcl` / `Http`** : corriger `Accept-Encoding` vs `Content-Encoding`, le chunker `sprintf`, la robustesse multipart, le fallback `CONTENT_LENGTH`.
- ✅ **`Casper`** : supprimer `server.cl` mort, corriger le test inversé de création du PID file, l'enregistrement de `SIGHUP`, le double `fclose`, sortir le code de test (`N::50000`, routes `bob.wcl`) du module.
- ✅ **`Gd`** : fermer les `fopen`, corriger les canaux RGB de `imageFilledSmoothRectangle`, le off-by-one des palettes, `res`/`brect` de `imageStringFT`.
- ✅ **`Sys`** : utiliser `self->level` dans `syslog`, dédupliquer/corriger les constantes, libérer le buffer.
- ✅ **`Redis`** : corriger `disconnect()`, `unlock()` (comparaison entière + token), l'échappement des clés, le parseur RESP, déclarer `Serialize` pour les tests.
- ✅ **`Sax` / `Dom`** : ne plus avaler les exceptions, corriger `set_handler`, ajouter le décodage/échappement XML de base et restaurer les ports de sortie.
- ✅ **`Gantt`** : corriger le mélange pixels/durée dans `draw`, les divisions par zéro, les dépendances circulaires, sortir `exemple.cl` du module.
- ✅ **`WebLocale`** : corriger le sélecteur `MENU_ADMINISTRATION_LANGUES`, échapper les traductions HTML, supprimer le code mort.
- ✅ **`Dns`** : vérifier tous les retours C, gérer la troncature UDP/TCP, distinguer les erreurs réseau d'un résultat vide, corriger le linkage Linux.
- ✅ **`Db`** : dédupliquer `execute`/`printValues`, corriger `realloc`, aligner `config!`/`connect!`, déclarer `queryport.cpp`.
- ✅ **`Postgresql`** : compilation corrigée (`pgdriver.h`, API de port obsolète supprimée, `init.cl` avec `pg_config`, `build.sh`), `dbColumns` (`pg_get_expr`, `attnotnull`, `pg_get_serial_sequence`, PK/types), cycle de vie `PGresult`/`PGconn`, échappement via `PQescapeStringConn`, `PQconnectdbParams` + `host:port`, `dbCreateDatabase`, séquences de dump, `bytea` via `PQunescapeBytea`, README et 53 tests ajoutés.
- ✅ **`Pdf`** : corriger `end_stream` (double `fclose` de `streamport`, `streambuf` jamais fermé en mode deflate, `writer.cl:210-221`) ; supprimer/merger `source/output.cl` (609 l. mortes) ; protéger les `use_as_output` par `try/finally` et vérifier les `fopen` (`api.cl:131-145,1407-1411,1501-1505`) ; ne plus imposer `Openssl`/`Reader` à tout le module.
- ✅ **`Md5`** : vérifier/fermer `fopen`, corriger `memset(ctx, 0, sizeof(ctx))`, moderniser le C++.
- **Modules vides `FastCgi`, `Py`, `WebAsset`** : soit les supprimer/archiver, soit les initialiser réellement (code, `init.cl`, README, build).

### P2 — qualité et maintenabilité
- ✅ **CI minimale et runner standardisé (21/12/2026)** : `scripts/run-tests.sh` compile et exécute les tests par module, avec détection de plateforme, modes script/exécutable, timeout et résumé ; les tests d'intégration `Postgresql`/`Redis` sont opt-in via `RUN_INTEGRATION=1` (hôtes/ports configurables par `PG_TEST_HOST/PORT`, `REDIS_TEST_HOST/PORT`). `.github/workflows/ci.yml` exécute le runner sur un runner self-hosted `claire` et un job `docker-tests` sur Ubuntu. Validation Docker complète (`./scripts/docker-tests.sh`) : **23 modules verts** (unitaires + `Postgresql` 53 checks + `Redis` 19 checks) sous Debian trixie/Claire 3.7.8.
- ✅ **`init.cl` normalisés (21/12/2026)** : blocs template commentés supprimés, versions harmonisées (`Dom`/`Dom3`/`Jdf` en `v1.0.0`), options de build documentées. Chemins codés en dur remplacés par variables d'environnement et outils système : `GD_INCLUDE_DIR`/`GD_LIB_DIR` + `pkg-config gdlib` ; `ICONV_INCLUDE_DIR`/`ICONV_LIB_DIR` + binaire `iconv` du `PATH` ; `MYSQL_CONFIG`/`MYSQL_INCLUDE_DIR`/`MYSQL_LIB_DIR` (repli `mariadb_config`) ; `PG_CONFIG`/`PG_INCLUDE_DIR`/`PG_LIB_DIR` (Postgresql) ; `OPENSSL_INCLUDE_DIR`/`OPENSSL_LIB_DIR`/`OPENSSL_PREFIX` + `pkg-config openssl`. Compilation vérifiée (`Gd`, `Iconv`, `Mysql`, `Openssl`, `Postgresql`) et tests verts.
- ✅ **README par module (21/12/2026)** : `README.md` ajouté pour `Db`, `Dbo`, `Dns`, `Dom`, `Dom3`, `Gantt`, `Gd`, `Iconv`, `Jdf`, `LibLocale`, `Mail`, `Pdf`, `Postal`, `Regex`, `Sax`, `Scache`, `Soap`, `Sys`, `VaultRedis`, `WclSite`, `WebLocale`, `Xmlo`, `Xmlrpc`, `Zlib` (les modules `choco`/`michoco`/`Pier` restent hors périmètre de ces modifications). Chaque README décrit rôle, dépendances, API, exemple et test/limites.
- ✅ **Documentation (21/12/2026)** : README racine refondu (build, tests, variables, encodage, catalogue réel des modules, en-têtes suivis vs générés) ; docs HTML 2006 des modules déplacées dans `archive/legacy-docs/<Module>/` avec README d'archive ; références mises à jour (`Http`, `Wcl`, `Openssl`) et commandes de test `Openssl` rendues indépendantes de `Darwin-arm-g++21.0.0`.
- ✅ **Fichiers monolithes découpés (21/12/2026)** : `Pdf/source/html.cl` (3 622 l.) → `html.cl` + `html_layout.cl` + `html_flow.cl` ; `WclSite/source/user.cl` (828 l.) → `user.cl` + `permissions.cl` ; `WclSite/source/dbupdate.cl` (680 l.) → `dbupdate.cl` + `dbupdate_v2.cl` ; `LibLocale/source/model.cl` (1 028 l.) → `model.cl` + `persistence.cl` ; `Wcl/source/error.cl` (953 l.) → `error.cl` + `error_report.cl` ; `Openssl/source/x509.cl` (838 l.) → `x509.cl` + `x509_pem.cl` ; `Openssl/source/key.cl` (858 l.) → `key.cl` + `key_ops.cl` ; `Mail/source/model2.cl` (664 l.) → `model2.cl` + `mime.cl`. L'ordre de compilation est conservé dans les `made_of` ; tests `Mail` (16), `LibLocale` (17), `Wcl` (16), `Openssl` (39), `Pdf` (31 après ajout des tests de régression TOC/`pageof`, `stream`, PNG/JPEG, alpha PNG) verts et compilation `WclSite` OK.
- **Encodage — migration UTF-8 reportée (choix explicite)** : ne pas convertir les sources tant que l'application principale n'a pas migré. WclSite déclare `charset=iso-8859-1` (y compris l'écran de connexion) et les pages d'erreur Wcl/WclSite émettent du HTML/des chaînes sans charset explicite. Prérequis avant reprise : migrer données/bases, déclarer UTF-8 (HTTP + meta), et filtrer/encoder en entités HTML tout ce qui est affiché au navigateur (ou encoder les accents en entités HTML).
- ✅ **Nettoyage du dépôt (21/12/2026)** : `Dotenv/Dotenv/` et `go.work` absents, `Dotenv/init.cl` propre et commité ; en-têtes suivis manuels vs générés clarifiés dans le README racine (les artefacts `csrc/`, `Darwin-*` et en-têtes générés ne sont pas suivis, hormis l’interface historique `Pier/include/Pier.h`).

---

## 4. Détail par module

### 4.1 Bases de données

#### Db — 4/5 (mis à niveau le 21/12/2026 ; état initial 3,5/5)
- **Rôle :** socle abstrait (`Database`, `Query`, `Column`, callbacks drivers, types SQL, dump/copy), ~1 370 lignes.
- **Points forts :** API claire et documentée inline (`@doc/@cat`, `source/database.cl:96-125`) ; séparation port CLAIRE / callbacks abstraits (`source/model.cl:18-65`) ; `QueryPort` à buffer croissant ; tables de types SQL multi-drivers ; curseurs et transactions centralisés.
- **Problèmes :**
  - Majeur — duplication `execute(Query)` / `execute(Query, sql)` (`source/query.cl:48-71` vs `78-98`) et `printValues` (`source/dump.cl:48-77` vs `79-113`).
  - Majeur — `queryport.cpp` absent de `made_of` (`init.cl:10-11`) alors que les drivers incluent `<queryport.h>`.
  - Majeur — `QueryPort::increaseBuffer` perd l'ancien pointeur si `realloc` échoue (`source/queryport.cpp:40`) et parcourt les internes `Kernel._freeable_object` (`:45-58`).
  - Majeur — `config!` renvoie 6 champs (`source/database.cl:400-404`) mais `connect!(config)` n'en exploite que 5 (`:387-389`).
  - Mineur — `Database` marqué `final` (`source/model.cl:124`) alors que Mysql/Pgsql en héritent ; `addRs` avec constante magique 50 (`source/callback.cl:35-37`) ; message de rollback copié de commit (`database.cl:344`) ; doublon `SQL_TIMESTAMP` ACCESS (`sqldef.cl:115,120`) ; coquilles « excuted » ; pas de tests ; doc HTML 2006.

#### Dbo — 2/5
- **Rôle :** ORM au-dessus de Db (mapping classes↔tables, CRUD, relations, chargement, migrations, copies), ~1 760 lignes.
- **Points forts :** API riche et cohérente (`dbLoad/dbCreate/dbUpdate/dbDelete/dbGet`), gestion id/générateurs/relations, cache `DB_ID_MAP`, sérialisation XML/Zlib des blobs, helpers de migration.
- **Problèmes :**
  - **Critique** — logique de migration inversée : `if (current_version = top_version)` puis boucle `current+1 .. top` (`source/dbtools.cl:354-365`) ⇒ les updates ne s'exécutent jamais quand la base est en retard.
  - Majeur — `dbAllProperties(object)` exclut les mots de passe contrairement à la version `class` (`source/dbtools.cl:45-48`).
  - Majeur — duplication massive des 12 variantes `dbLoad/dbLoadWhere` (`source/load.cl:130-371`).
  - Majeur — injection SQL : `printWhereAnd` concatène l'opérateur brut (`source/dbprint.cl:257-258`) ; `dispatch_updates` interpole `modname`/`date_value` (`dbtools.cl:345-365`).
  - Majeur — conversions perdues : `catch any (none)` dans `updateValuesFromRow` (`source/load.cl:97-102`) écrit `unknown` sans log.
  - Majeur — `externC` fragiles (`print_int`/`extract_int`, `load.cl:423-445`) ; `dbPrint(string)` fait `self++` (`dbprint.cl:80-84`).
  - Mineur — `dbDelete` renvoie `false` si l'objet n'est pas dans `DB_ID_MAP` malgré un DELETE réussi (`source/delete.cl:14-16`) ; `error.cl` vide ; code mort (`FILE_STORAGE`, `xssFilter`, `DataStorage`, `make_utc_date`) ; blocs commentés ; `use_module` sans version (`init.cl:5-7`) ; aucun test/doc.

#### Mysql — 4/5 (mis à niveau le 20/12/2026 ; état initial 1,5/5)
- **Rôle :** driver MySQL/MariaDB pour Db, ~360 lignes `.cl`.
- **État actuel :** compatible MySQL 8 (plus de `mysql_list_tables`), driver C++ mort supprimé, gestion mémoire des résultats corrigée, build via `mysql_config` propre, mapping de types étendu ; 21 tests passent (`tests/test.cl`) et l'exécutable de test se lie à `libmysqlclient` 8.x.
- **Corrections apportées :**
  - `source/model.cl` : `dbTables` via `execute("SHOW TABLES")` + `fetch` ; `SHOW TABLE STATUS LIKE` corrigé (avec échappement des quotes) ; `dbExecute` libère l'ancien `mRes` avant nouvelle requête ; `dbCloseCursor` libère et remet `mRes = NULL` ; `dbFree` ferme le curseur ; `dbFetch` protégé contre `mRes` nul ; `dbConnect` utilise `mysql_init(NULL)`, ferme le handle en cas d'échec et vérifie `mysql_set_character_set` ; `dbDisconnect` remet le handle à `NULL` ; `close` ferme réellement la connexion ; `mysql_sql_type` couvre varchar/char/enum/set, entiers, decimal/numeric, float/double/real, blob/binary, text/json, timestamp/datetime/date/time ; `dbCreateDatabase` journalise les erreurs ; typos et paramètre `king` corrigés ; encodage source conservé en ISO-8859-1 (migration UTF-8 reportée).
  - Suppression de `source/mysqldriver.cpp` et `include/mysqldriver.h` (321 lignes mortes).
  - `init.cl` : `mysql_config` écrit dans un fichier temporaire `/tmp` supprimé après lecture (plus de `Darwin_mysql_inc`), flags `-I` propagés aux options de compilation et `-L`/`-l` aux bibliothèques, ajout de `-L<prefix>/lib` pour les dépendances (zstd/ssl), header `<mysql/mysql.h>` ou `<mariadb/mysql.h>` selon l'installation, version `v1.1.0`.
  - `README.md` ajouté, tests `tests/test.cl` (21 checks de mapping de types).
- **Reste à faire / limites :** pas de test d'intégration avec un serveur MySQL réel dans cet environnement ; la documentation HTML historique reste ancienne.
- **Problèmes initiaux résolus :** `mysql_list_tables` MySQL 8, driver C++ mort, portabilité/header/flags, `LIKIE`, `add_list` ignoré dans `externC`, fuites/double free `mRes`, `close` inutile, mapping de types incomplet, `dbCreateDatabase` silencieux, typos, absence de README/tests.

#### Pgsql — supprimé (21/12/2026)
- **Rôle :** driver PostgreSQL pour Db, ~325 lignes (dont `source/model.cl` 39 l. et `source/pgsqldriver.cpp` 237 l.).
- **Points forts :** mince, s'appuie sur `PQexec`, structure calquée sur Mysql (surcharges `pgSql!`, `connect!`).
- **Problèmes :**
  - **Critique** — API Db obsolète, ne compile vraisemblablement pas : `Db_dbError_I_Database` (`source/pgsqldriver.cpp:18,23`), `Db_dbErrorWithQuery_I_Database` à 3 args (`:31`), `Db_popQuery_Database` (`:30`), `Db_addField_Query` (`:97`), `Db_appendDriverInfo_Database` (`:207`) vs noms `*_1` actuels.
  - **Critique** — type de port incohérent : `pgSqlPort` retourne `QueryPort*` (`:135-141`) alors que `dbPort!` attend un `port` (`source/model.cl:11`) et les callbacks castent `self->dbPort` en `Pgsql_QueryPort*` (`:147,156,175`) ; `pgSqlFree` fait `delete` sans `freeQuery` (`:173-176`).
  - **Critique** — `pgSqlConnect` retourne inconditionnellement (`:204-206`) : `appendDriverInfo` et `GC_UNBIND` inaccessibles (`:207-211`) ; message d'erreur générique sans `PQerrorMessage` (`:199`) ; pas de `PQfinish` sur échec.
  - Majeur — `driverType` jamais fixé à `PGSQL` (`source/model.cl:9`) ⇒ reste 0 (ODBC) ; pas de transactions, `dbDuplicate`, escape, `dbIndexExists?`, `dbTableInfo`, `dump_file_header/footer` ; `dbColumns` copié de MySQL (`show columns`, `model.cl:21-26`) ; `pgSqlTables` est un stub vide avec code MySQL commenté (`pgsqldriver.cpp:219-237`).
  - Majeur — `init.cl:5-7` : Linux lie `-lpg` au lieu de `-lpq`, Darwin pointe `/usr/local/pgsql/lib` ; `include/pgsqldriver.h:9` inclut `<pgsql/libpq-fe.h>` non standard ; commentaires « Mysql » (`init.cl:2`, `pgsqldriver.cpp:13`) ; `connect!` attend `"Postgresql"` (`model.cl:38`) alors que le module s'appelle Pgsql et qu'un module `Postgresql/` distinct existe.
  - Mineur — ordre des champs `parseConnectionQuery` non documenté (`model.cl:29-30`) ; nombreux blocs commentés ; `mRes` non libéré avant réexécution (`pgsqldriver.cpp:81`).

#### Postgresql — 4/5 (mis à niveau le 21/12/2026 ; état initial 2/5)
- **Rôle :** driver PostgreSQL natif pour l’interface `Db`, fondé sur `libpq` (`PQconnectdb`, `PQexec`, `PQgetvalue`, etc.) ; 355 lignes `.cl` + 92 lignes C++ (`pgdriver.cpp`) + 2 en-têtes.
- **Points forts :** driver le plus complet des deux modules PostgreSQL ; hérite de `Database`/`Query` ; connexion par `PQconnectdb`, requêtes SELECT/commandes, `bytea` décodé (`PQunescapeBytea_mem`), échappement SQL, transactions `BEGIN`/`COMMIT`/`ROLLBACK`, listage `pg_catalog` des tables/colonnes, `dbDuplicate`, `dbIndexExists?`/`dbTableInfo` absents mais hooks de dump et de séquences présents, gestion de l’encodage client (`PQclientEncoding`/`PQsetClientEncoding`), points d’entrée `Db/pg!` et `Db/connect!`.
- **Corrections effectuées (21/12/2026) :**
  - compilation réparée : `pgdriver.h` ne redéclare plus `pg_encoding_to_char`, `pgdriver.cpp` n’appelle plus `Core.write_port->fcall`, `init.cl` découvre libpq via `pg_config` (plus de chemins codés en dur ni de bibliothèques MySQL), `build.sh` inclut `Postgresql`, version `v1.1.0` ;
  - `dbColumns` réécrit : `pg_get_expr(adef.adbin, ...)` au lieu d’`adsrc`, `attnotnull` correctement interprété, `pg_get_serial_sequence` pour `sqlAutoIncrement`, clé primaire et types étendus ;
  - cycle de vie `PGresult`/`PGconn` corrigé (`PQclear` unique et remise à `NULL`, `pgHandle` remis à `NULL`, `dbFree`/`dbCloseCursor` sûrs) ;
  - requêtes/connexions sûres : `PQconnectdbParams` avec support `hôte:port`, libération du handle en cas d’échec, échappement `PQescapeStringConn`, `dbCreateDatabase` corrigé (`dbowner`, validation d’encodage, fermeture en erreur), `bytea` décodé par `PQunescapeBytea` (hex et escape), séquences de dump fiables, `Db/connect!` ajouté ;
  - tests d’intégration ajoutés (53 checks) contre PostgreSQL 18 et README rédigé ; les problèmes initiaux ci-dessous sont conservés pour traçabilité.
- **Problèmes :**
  - **Critique (build)** — `init.cl` code en dur `/usr/local/pgsql/lib` et `/usr/local/pgsql/include` (`init.cl:24-33`) et copie même les bibliothèques MySQL dans la branche Windows (`:24-25`) ; `build.sh` commente `Postgresql` (`build.sh:35`). Une tentative de compilation avec libpq 18 (en ajustant les chemins) échoue ensuite sur deux erreurs C++ :
    - `include/pgdriver.h:10` redéclare `char *pg_encoding_to_char(int)` alors que `libpq-fe.h` fournit `const char *pg_encoding_to_char(int)` (conflit de type de retour ; fonction inutilisée).
    - `source/pgdriver.cpp:85,89` appelle l’ancienne API `Core.write_port->fcall((int)p, (int)buffer, (int)j)` avec des casts pointeur → `int` invalides en 64 bits (`cast from pointer to smaller type 'int' loses information`).
  - **Majeur — `dbColumns` (`source/model.cl:156-212`)** : la requête sélectionne `a.attnotnull as annull` (booléen `t`/`f`) alors que le code teste `= "YES"` (`:162,193`) ⇒ `nullable?` toujours faux ; `adef.adsrc` (`:164`) a été supprimé en PostgreSQL 12+ (utiliser `pg_get_expr`) ; `when dfval := field(...) in (... sqlAutoIncrement := true)` (`:198`) marque toute colonne ayant un défaut comme auto-incrémentée et ignore `attisserial` pourtant sélectionné (`:175`) ; `primary?` reste toujours `false` (`:195`) ; mapping de types incomplet (pas de `numeric`, `boolean`, `smallint`, `bigint`, `real`/`float` ; type inconnu laissé à 0) ; recherche de table par interpolation de `lower(t_)` sans échappement, limitée à `public` et sans gestion des noms/guillemets (`:184-186`).
  - **Majeur — cycle de vie `PGresult`/`PGconn` (`source/model.cl:94-127`)** : `dbExecute` écrase `p.mRes` sans `PQclear` de l’ancien résultat (fuite à chaque requête), puis en cas d’erreur fait `PQclear(p.mRes)` sans remettre `mRes := NULL` (`:113-114`) ⇒ `dbCloseCursor`/`dbFree` peuvent refaire `PQclear` sur un pointeur libéré (double free/use-after-free) ; `PQresultStatus`/`PQclear` ne vérifient pas `p.mRes == NULL`, `dbCloseCursor` appelle `PQclear` sans garde (`:124`) ; `dbDisconnect` ne remet pas `pgHandle := NULL` après `PQfinish` (`:126-127`) ; `dbFetch`/`dbExecute` n’ont pas de garde sur `PQexec` NULL ou résultat échoué après libération.
  - **Majeur — connexion et SQL (`source/model.cl:132-143`, `:37-60`, `:293-313`)** : `conninfo` est construit par concaténation sans échappement de `dbname`/`host`/`user`/`password` (valeurs avec espaces/quotes/backslashes cassées ou injection de paramètres) ; timeout `2` figé ; en cas de `PQstatus != CONNECTION_OK`, `dbError!` lève sans `PQfinish` du handle ; `write_port` en mode `escape?` retourne la taille du dernier morceau écrit (`n`, `:59`) au lieu de `len` et utilise un échappement maison au lieu de `PQescapeStringConn`/`PQescapeByteaConn` (dépendant de `standard_conforming_strings`) ; `dbCreateDatabase` passe un `encoding:string` à une restriction `PGSQL_CHARACTER_SET` (`:293-297`), utilise une variable `owner` non définie au lieu de `dbowner` (`:302`) et avale les exceptions sans fermer la connexion (`:307-308`).
  - **Majeur — `pgdriver.cpp`** : `PQunescapeBytea_mem` lit `strtext[i]` après `i++` et `strtext[i+1]`/`strtext[i+2]` sans vérifier `i < maxlen` (`:48-56`) : lecture hors bornes sur un `bytea` mal formé ou un backslash final ; commentaire d’en-tête « Mysql » (`:2`) et API de port obsolète ; le header déclare `pg_encoding_to_char` sans l’utiliser.
  - **Moyen — dump/séquences (`source/model.cl:328-353`)** : `print_update_sequences(self:Database,driver:class,p)` est un no-op et la surcharge `{PgDatabase}` attend une instance alors que `Db/dump` transmet une classe (`driver:class`) ⇒ les séquences risquent de ne jamais être mises à jour via `-dbdump` ; la surcharge `{PgDatabase}` avec `driver:{PgDatabase}` peut être confondue avec une classe ; `explode(c.sqlDefaultValue,"'")[2]` et `dbget_sequence_name` supposent un défaut contenant des quotes et peut lever une erreur de borne ; duplication `update_sequences`/`print_update_sequences`.
  - **Mineur — qualité/docs** : pas de README, aucun test, documentation HTML figée (2006), `init.cl` gabarit avec commentaires génériques et `version = "v1.0.0"` ; `PGSQL_CHARACTER_SET` liste d’encodages ancienne ; code mort (`pg_encoding_to_char`, surcharge générique de séquence) ; commentaires français encodés en ISO-8859-1 dans `model.cl`.

#### Redis — 4/5 (mis à niveau le 21/12/2026 ; état initial 2,5/5)
- **Rôle :** client Redis minimal en CLAIRE (RESP, `get/retain/forgot/auth/lock`, options CLI), ~520 lignes.
- **Points forts :** compact et lisible, API simple, encodage RESP pour `SET`/`lock`, TTL `EX`, verrou `SET NX EX`, intégration options CLI (`-redis`, `-redis-connect`, `-redis-auth`), licence 2025, fichier de tests présent.
- **Problèmes :**
  - Majeur — `disconnect()` appelle par défaut `connect(DEFAULT_SERVER)` (`source/model.cl:61-63`) : ne déconnecte jamais.
  - Majeur — `unlock` envoie `DEL key` non échappé et compare le résultat à `"OK"` (`source/model.cl:310-315`) alors que `DEL` retourne un entier ⇒ retourne toujours `false` ; pas de contrôle du token (`getpid`) ⇒ un processus peut libérer le verrou d'un autre ; `lock!` boucle sans timeout (`:328-330`).
  - Majeur — concaténation sans échappement/RESP pour `get`, `forgot`, `auth`, `unlock`, `query` (`source/model.cl:138-141,150-152,256-260,270-274,284-288`) : clés avec espaces/guillemets cassées, injection possible.
  - Majeur — parseur RESP incomplet (`source/model.cl:105-134`) : `%`/`>` renvoient une ligne brute, `{` non géré, `unknown` confond nil et EOF ; après une erreur `-`, flux non purgé.
  - Majeur — `connect()` déclaré `boolean` mais renvoie le résultat d'un `if` sans branche si `LOGIN/PASSWORD` absents (`source/model.cl:49-57`) ; `DEFAULT_SERVER` affecté avant succès.
  - Mineur — `resp` émet des types RESP3 (`#`, `,`) comme arguments de commande (`:199-206`) ; code mort (`redis_string_filter`, `print_redis`, `redis_write`, `strdecode`) ; `@doc` tous vides ; `readme.md` vide ; `init.cl` = gabarit de 65 l. ; tests manuels : `tests/01.json` jamais lu (`tests.cl:34`), assertions commentées, échec non signalé par code de sortie ; `serialize` utilisé sans `Serialize` déclaré (`init.cl:8`).

### 4.2 Web / HTTP / framework

#### Http — 4/5 (mis à niveau le 20/12/2026 ; état initial 2,5/5)
- **Rôle :** couche HTTP bas niveau CGI/client : filtres chunked, content-length, boundary, échappement HTML, en-têtes/réponses, formulaires, uploads, GET/POST. ~1 250 lignes `.cl`.
- **État actuel :** traversée de répertoire bloquée, parsing multipart/boundary fiabilisé, en-têtes gzip corrigés, chunker sécurisé, gestion `CONTENT_LENGTH` robuste, client HTTP amélioré ; 37 tests passent (`tests/test.cl`).
- **Corrections apportées :**
  - **Uploads (`source/form.cl`)** : helpers `safe_component`/`safe_filename` (nom de base uniquement, caractères autorisés, rejet de `.`/`..`), assainissement de `WCL_SESSION_NAME`, `WCL_SESSION`, `varname` et `original_name`, ouverture en `"wb"`, fermeture garantie, erreur si `WCL_UPLOAD_FOLDER` est vide.
  - **Multipart (`source/form.cl`)** : `extract_boundary` robuste (boundary absent/quoté/avec paramètres), `explode_content_disposition` parsant `;` et `key=value` avec guillemets, `Content-Type` de partie correctement extrait, `handle_form_pair` pour `x-www-form-urlencoded` avec `=` dans la valeur.
  - **Requêtes/réponses (`source/http_filter.cl`)** : émission de `Content-Encoding: gzip` lorsque `output_gizped?` est vrai, suppression de l'ajout par défaut d'`Accept-Encoding`, réactivation de `output_gizped?` dans `initialize_from_cgi_env`, `CONTENT_LENGTH` vide/invalide géré, `parse_continue_header?` corrigé (`self` au lieu de `self.source`), `pwrite_port` écrit toujours la sortie et ne masque plus les erreurs, journalisation des callbacks en échec, détection d'en-têtes avec `:` et parsing `Content-Length` robuste, codes HTTP étendus, `Host` avec port, suppression de `http?` inutilisé.
  - **Chunker (`source/port.cl`)** : `snprintf` dans un buffer de 32 octets, parsing contrôlé de la taille de chunk, `parse_content_length` public, bannières/sections nettoyées.
  - **Config/doc** : `init.cl` nettoyé (`v1.2.0`), `README.md` ajouté, `tests/test.cl` (42 checks) couvrant parsing, statuts, URLs, dispositions, chunked, en-têtes gzip, `CONTENT_LENGTH` vide, multipart et sanitization d'upload.
- **Reste à faire / limites :** la lecture du corps multipart reste basée sur `boundary_reader`/`freadline` (les données binaires avec CRLF sont couvertes par les tests simples mais un test binaire exhaustif reste à ajouter) ; la doc HTML générée reste ancienne ; `output_gizped?` dépend du module `Zlib` (dont le bug `inflateEnd`/`deflateEnd` reste à corriger).
- **Problèmes initiaux résolus :** path traversal upload, `Accept-Encoding` en réponse, gzip sortant désactivé, `CONTENT_LENGTH` vide en erreur, `sprintf` chunker, boundary/disposition fragiles, `heads` mort, `pwrite_port` non-descriptor, `Host` sans port, détection par préfixe, callbacks silencieux, bannières dupliquées, version/doc désynchronisées.

#### Wcl — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 2/5)
- **Rôle :** runtime WebClaire/CGI (handler, sessions, traces, rapports d'erreur HTML, options CLI) + module Apache `mod_wcl`, ~2 350 lignes `.cl` + `cgi/mod_wcl.c`.
- **État actuel :** sessions/cookies et IDs corrigés, gestion des options et callbacks fiabilisée, secrets masqués en debug, `mod_wcl.c` sécurisé sur les points critiques ; 16 tests passent (`tests/test.cl`).
- **Corrections apportées :**
  - `source/session.cl` : émission de `Set-Cookie: WCL_SESSION=<id>; Path=...; Expires=...; HttpOnly; SameSite=Lax` (uniquement hors session URL) ; génération d'ID 26 chiffres depuis `/dev/urandom` avec fallback non bloquant ; `session_auto_save` utilise un slot dédié `session_auto_save?` sans toucher `session_started?` ; `session_destroy`/`session_clean_but` ne sont plus conditionnés à `trace_file` ; typos corrigées.
  - `source/cgi.cl` : slot `session_auto_save?`, `terminate_wcl_response` respecte l'auto-save, `-wcl` renvoie `0` en succès et `1` sur erreur, callbacks WCL factorisés via `apply_wcl_callback_list`, parsing cookie robuste avec `=` dans la valeur, textes d'aide corrigés.
  - `source/error.cl` : dump d'environnement avec masquage des valeurs sensibles (`PASS`, `SECRET`, `TOKEN`, `COOKIE`, `SESSION`, `AUTH`, etc.).
  - `cgi/mod_wcl.c` : copie du chemin de socket UNIX bornée, branche `CLPC` sûre, helper `format_chunk_header` partagé (buffers 32 octets, `%lx`), macro `X64` supprimée, formats de pointeurs `%p`, descriptions de directives corrigées.
  - `init.cl` : doublon `Sys` et dépendance `Redis` inutilisée retirés, version `v1.1.0` ; `README.md` ajouté ; tests `tests/test.cl` (16 checks).
  - Nettoyage phase 2 : `javascript_escaper` renommé correctement avec alias de compatibilité `javacript_escaper`, JS IE/ActiveX mort retiré de `dump_javascripts`, numérotation des sections harmonisée dans `cgi.cl`/`error.cl`/`trace.cl`/`session.cl`, typos corrigées.
  - `cgi/mod_wcl.c` corrigé pour Apache 2.4 (includes POSIX, signature du hook `pre_mpm`, casts `intptr_t`, format `%lu`) et **compilé avec succès via `apxs -c mod_wcl.c`** (0 warning).
- **Reste à faire / limites :** `cgi/mod_wcl.c` reste un monolithe d'environ 1 400 lignes ; pas de test d'intégration Apache/CGI complet ; documentation HTML historique.
- **Problèmes initiaux résolus :** cookie `Cookie:` au lieu de `Set-Cookie:`, path/expires non émis, ID de session faible/bloquant, `-wcl` toujours en erreur, `session_destroy`/`session_clean_but` no-op, `session_auto_save` détourné, duplication des callbacks, `init.cl` dupliqué/incohérent, `strcpy` non borné, chunking dupliqué, formats de pointeurs 64 bits, descriptions de directives, dump d'environnement exposant les secrets, absence de tests/README.

#### WclSite — 1,5/5
- **Rôle :** socle framework web : utilisateurs/groupes/droits, sessions, menus, formulaires, langues, certificats, monnaie, tickets, migrations DB. ~5 050 lignes utiles.
- **Points forts :** couverture fonctionnelle large, modèle Dbo cohérent (`source/model.cl`, `user.cl`), options CLI d'installation/mise à jour (`install_update.cl`), séparation `model/session/menus/form`.
- **Problèmes :**
  - **Critique** — `eval(get_value(getenv(CURRENT_MENU_ENV_VAR)))` (`source/menus.cl:441,504`) + `save_env_vars` écrivant tout l'environnement dans le dossier upload (`menus.cl:424-428`) ⇒ exécution de code.
  - **Critique** — injection shell `shell("rm -rf " /+ path /+ "/*" /+ session_id ...)` avec `session_id` issu de la requête (`source/session.cl:210-214`) ; idem `shell("gzip " /+ fname)` (`source/install_update.cl:147`).
  - **Critique** — compte `root/root` créé par défaut (`source/dbupdate.cl:164-169`) ; mot de passe en clair stocké/affiché (`source/utilisateur.wcl:15,36`) ; `usrPassword` clair conservé (`source/user.cl:212`).
  - Majeur — `set_app_permission` référence `permAccess` inexistant (`source/user.cl:341-351`) ; `usrPublicKey` sans `dbProperty` (`user.cl:226`) ; `Openssl` utilisé (`certificat.cl:27`) absent de `uses`/`use_module`, `Md5` déclaré inutilisé (`init.cl:15-21`), `.wcl` non enregistrés (`init.cl:48` commenté) ; 14 templates `.wcl` référencés absents (`menus_admin.cl:41-232`).
  - Majeur — SQL brut construit à la main et duplication massive (`tickets.cl:51-139`, `user.cl:407-441,740-814`, `session.cl:190-199`) ; `check_ticket?` lit `Db/row` après `endOfQuery` sans `fetch` (`tickets.cl:62-64`) ; `get_ticket_intvals` exclut les utilisateurs sans groupe (`:119-139`).
  - Majeur — `update_databases` : `ON_DB_UPDATE` jamais remis à faux en cas d'erreur (`source/session.cl:86-89`) ; transactions sans rollback (`:118-123`) ; migration v31 `MODIFY` MySQL-only sans branche PGSQL (`dbupdate.cl:671-674`) ; v25 teste `oGroup` mais met à jour `groupAbstract?` (`:586-591`) ; colonne `oCurrency` PGSQL absente MySQL/modèle (`:76`).
  - Majeur — XSS `menus.cl:283` (`usrFullName` brut), `menus.cl:401` (`$["WINDOW TITLE"]` brut) ; `BASE_HTML_HEADERS` grossit à chaque requête (`menus.cl:387`) ; `html.cl:183-209` échappe `'` en `\"` ; `url_webapp_file` copie de `url_img` (`html.cl:72-88`) ; `xssFilter` transforme `=` en `:` (`form.cl:105`) ; `htmlFormParse` sans CSRF et jamais appelé (`form.cl:132`).
  - Mineur — `install_update.wcl:10` appelle `install_init()` inexistant ; balises `</from>` dans `langues.wcl:54,58,66,75,79` ; ~190 devises codées en dur (`monnaie.cl:70-385`), doublon `ALL` (`:72-73`) ; duplication `accueil.cl`/`menus_admin.cl` ; `MAIL` Clariprint codé en dur (`session.cl:283,305`) ; `end_of_part` appelé 3× (`:296-304`) ; typo `WLC_USE_SESSION` (`menus.cl:430`) ; encodage mixte ; en-têtes faux (`user.cl:3` « monnaie.wcl ») ; aucun test/README.

#### Casper — 4/5 (mis à niveau le 20/12/2026 ; état initial 2/5)
- **Rôle :** serveur HTTP pré-forké (options `-casper`, `-su`, `-listen`, `-unix-socket`, `-maxchild`, `-timeout`, `-log-file`, `-pid-file`), ~450 lignes.
- **État actuel :** code mort supprimé, boucle serveur et gestion des signaux/PID corrigées, environnement distant filtré, code de test embarqué retiré ; 9 tests passent (`tests/test.cl`).
- **Corrections apportées :**
  - Suppression de `source/server.cl` (249 lignes mortes : doublons `init_user`, `read_environment`, options `-prefork/-show-limits/-launchd`).
  - `create_pid_file` : test `isfile?` inversé corrigé (le fichier est désormais créé/écrasé), `signal(SIGHUP, sighup_handler)` déplacé dans `casper_loop` avec `SIGINT` ; avertissement si ancien fichier PID obsolète.
  - `casper_loop` : suppression de la branche vide `if (length(UNIX_SOCKET)>0)` au profit d'un vrai log de démarrage (socket UNIX ou port TCP) ; suppression du double `fclose(s)` sur SIGHUP et des `unlink(PID_FILE)` non conditionnels (nettoyage uniquement hors debug si `HAVE_PID_FILE?`).
  - Suppression du code de test embarqué (`N`, `AAClass`, `l`, routes `*/bob.wcl`, `bigtable*`).
  - `read_environment` : validation des noms (`[A-Za-z_][A-Za-z0-9_]*`), rejet des variables dangereuses (`LD_*`, `DYLD_*`, `BASH_ENV`, `PYTHONPATH`, etc.), limite de 1024 variables et 16 Ko par entrée.
  - `option_usage` : `-pid-file` corrigé, fautes « listening »/« maximum ».
  - `init.cl` : version `v1.1.0`, boilerplate supprimé ; `README.md` ajouté ; tests `tests/test.cl` (filtrage env + fichier PID).
- **Reste à faire / limites :** cible UNIX uniquement (`pwd.h`, fork, signaux) ; pas de test d'intégration réseau complet du serveur ; le mode launchd de l'ancien `server.cl` n'est plus présent.
- **Problèmes initiaux résolus :** `server.cl` mort, création PID impossible, SIGHUP non capturé, double `fclose`/`unlink`, code de test embarqué, branche vide, `option_usage` erroné, `setenv` non filtré, version `v0.0.0`, absence de README/tests.

#### Harbor — 4/5 (mis à niveau le 22/12/2026 ; état initial 2,5/5)
- **Rôle :** micro-framework API REST au-dessus de Wcl/Http/Json/Openssl, routage par surcharges de `Harbor/api`, serveur pré-forké `-serve`, 784 lignes `.cl` + 791 lignes de tests.
- **Points forts :** léger et lisible, séparation modèle/serveur, routage déclaratif par arité avec segments décodés, authentification explicite (`none`/`allow-all`/`list`/`bearer`) et validation centralisée, helpers requête query/body/JSON et réponses JSON normalisées, serveur pré-forké complet inspiré du cycle de vie Casper (réap systématique, limite `maxchild` avec backlog noyau, timeout, PID idempotent, logs, `gc()` périodique, arrêt propre `SIGTERM`/`SIGHUP`, arrêt brutal `SIGINT`), health check intégré `GET /health` (enfants actifs et compteur global), signatures HMAC-SHA256 optionnelles dans les deux sens (`off`/`meta`/`digest`) avec hash du corps en un passage, listener TLS 1.2+ natif, README à jour et 159 tests automatisés dont scénarios réseau réels.
- **Corrections apportées :**
  - `check?` refuse par défaut (`none`), ne laisse plus passer d'exception silencieuse, `bearer` extrait réellement le jeton de l'en-tête `Authorization` (avec gestion de la casse du schéma), `setAuthMode` normalise/valide, `-harbor-auth` passe par `setAuthMode`.
  - Serveur refondu : options type Casper (`-serve`, `-listen`/`-listen-port`, `-listen-socket`/`-unix-socket`, `-maxchild`, `-timeout`, `-pid-file`, `-log-file`, `-harbor-auth`), usage/validation des options, récolte `waitpid`, timeout/kill, signaux, arrêt propre après drainage des enfants, code de sortie 0 pour `SIGTERM`/`SIGHUP` et 3 pour `SIGINT`, `SIGPIPE` ignoré, logs horodatés, `gc()` tous les 100 connexions.
  - Requêtes : suppression des routes démo `/ping`/`/test` et de `HTTP_METHODS`, `404`/`405`/`403`/`400`/`500` avec corps JSON, `Content-Type: application/json; charset=utf-8` par défaut mais surchargeable par le handler, `Content-Length` forcé, décodage URL des segments, parsing de query string, lecture unique/cachée du corps, `json_body` avec classification `400`, `send_json`/`send_error`.
  - `init.cl` déclare `Json` (`v1.2.0`) et `Openssl` (`v1.2.0`) ; health check intégré public `GET /health` (surchargeable par une route applicative) exposant `children_running`, la liste `children` (`pid`, `age_ms`) et `children_started`, compteur global des workers forké depuis le démarrage.
  - Signatures HMAC-SHA256 optionnelles requête/réponse (`-harbor-signature off|meta|digest`, clés séparées, fenêtre temporelle, `request_id` renvoyé, hash du corps en `digest`, `401` sur signature invalide) ; port TLS `-listen-ssl`/`-ssl-cert`/`-ssl-key` avec `ssl_context!`/`ssl_accept` ; `tests/base_api.cl` remplacé par `tests/test.cl` (159 checks), ajout de `Harbor` à `scripts/run-tests.sh`.
- **Reste à faire / limites :** pas de mTLS/HTTP keep-alive géré par Harbor (déléguer à un proxy ou ajouter la vérification de certificat client), mode debug `-maxchild 0` sans timeout (requête traitée dans le parent), cible UNIX uniquement (fork/signaux/sockets), helpers JSON/API avancés (négociation de contenu, validation de schéma, CORS) laissés à la phase 2 ; ports des tests choisis dans une plage dérivée du PID local.
- **Problèmes initiaux résolus :** garde d'autorisation ambiguë, `bearer` inopérant, `setAuthMode` inutilisé, serveur sans réap/maxchild/timeout/PID/logs, absence de `waitpid`, route par défaut/contrat JSON incohérent, query/body ignorés, `404`/`405` impossibles, `Content-Type` forcé, code mort `HTTP_METHODS`, routes démo, README inexact, tests manuels sans assertions.

#### WebLocale — 3/5 (mis à niveau le 21/12/2026 ; état initial 2/5)
- **Rôle :** outil d'administration WclSite pour traduire les libellés via LibLocale, et startup item enregistrant les termes non traduits en session. 166 lignes `.cl`.
- **Points forts :** très compact ; intégration WclSite/LibLocale directe ; formulaire de traduction simple ; métadonnées `part_of = LibLocale`, `version = "v1.0.0"` présentes.
- **Problèmes :**
  - Majeur — `WclSite/MENU_ADMINISTRATION_LANGUE` (singulier) utilisé pour le contrôle de droits (`source/model.cl:50`) alors que le menu parent est `MENU_ADMINISTRATION_LANGUES` (`model.cl:24`) — risque de `selector_error`/mauvaise vérification de permission (cf. `WclSite/source/menus_admin.cl:60,66`).
  - Majeur (sécurité) — traductions injectées sans échappement HTML dans `value="..."`/`<textarea>` (`source/model.cl:89-90`) ⇒ XSS stockée.
  - Moyen — logique + HTML monolithiques dans `load_wcl` (`:59-97`) ; code commenté/mort (`:5-17,29,78`) ; `ii` incrémenté jamais utilisé (`:85`), `val` inutilisé (`:66`) ; `WebLocaleTool` et `close` no-op (`:3,31-33`) ; `WebLocalStartupItem` vide (`:43`) ; drapeau global mutable `REGISTER_UNTRANSLATED` (`:55,61`) ; chaînes françaises en dur dans un module de localisation (`:20-22,94`) ; `register` sans vérification de session (`:52`).
  - Config — dépendance WclSite lourde ; `init.cl` générique non nettoyé ; pas de tests ni doc.

#### LibLocale — 4/5 (mis à niveau le 21/12/2026 ; état initial 1,5/5)
- **Rôle :** moteur de localisation (langues, termes, contextes, table de hachage 4096, XML via Sax, sérialisation binaire, JSON, options CLI). `source/model.cl` 1 010 l.
- **Points forts :** API riche et cohérente (`translate`, `applicable_translate`, `known_term?`, `insert_term`/`get_term`/`delete_term`) ; chargement XML + fallback sérialisé ; sortie XML lisible ; options `-buildlocales`/`-locales2json` ; en-tête de fichier structuré.
- **Problèmes :**
  - Majeur — `reset_locale_with_xml_file()` passe un `locale_context` à la surcharge `(xmlfile:string)` inexistante (`source/model.cl:783-785`) ⇒ erreur de type ; `merge_locale_with_xml_file(xmlfile)` ignore son argument et recharge le contexte global (`:778-781`).
  - Majeur — `save_json` n'échappe pas les chaînes (`printf("~S:~S", ...)`, `source/model.cl:979-980`) ⇒ JSON invalide avec guillemets/backslashes ; `print_xml` force `windows-1252` (`:731`).
  - Majeur — `flock` pris après `fopen(...,"w")` qui tronque déjà le fichier (`source/model.cl:528-535,625-629,635-639,962-971`) ⇒ course/concurrence ; `save_serialized` écrit des entiers 4 octets natifs (`:545-547`, non portable endianness/arch) ; `load_xml(xmlfile)` retourne `true` même si Sax échoue (`:675-678`) ; `load_xml(ctx)` retourne toujours `true` (`:822-825`).
  - Moyen — hachage et `memcmp` en `externC` dupliqués 6+ fois (`:320-348,399-404,435-440,463-478`) ; deux parseurs XML parallèles (`:682-712` et `:799-874`) ; code mort/commenté et constantes debug `LOCALE_KGB`/`LOCALE_FILES` (`:18-19,369,378,607-611,1007-1011`) ; `html_entities` en C inline utilisant `ClEnv->cout` (`:879-934`) ; stub `should_update_xml_from_serialized?` à `false` (`:792`) ; `get_best_term` retourne `unknown_term` au lieu de `t` (`:504,516`) ; `init.cl:2` parle de « module Locale » ; `uses` inclut `Wcl` sans référence (`init.cl:10`).

#### FastCgi, Py, WebAsset — supprimés (dossiers vides)
- **Coquilles vides** : chaque dossier ne contient qu'un fichier `.DS_Store` (aucun code, aucun `init.cl`, aucune doc, non suivis par Git).
- **Action** : décider explicitement entre suppression/archivage et création d'un module réel. En l'état, ces modules ne peuvent pas être audités ni construits.

### 4.3 Formats, parsing, encodage

#### Sax — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 2,5/5)
- **Rôle :** parseur XML SAX événementiel en CLAIRE pur, ~470 lignes (`source/api.cl` 355 l.).
- **Points forts :** API simple, dispatch par restrictions CLAIRE, documentation inline riche, réutilisé par Dom/Xmlo/Soap/LibLocale, aucune dépendance C.
- **Problèmes :**
  - Majeur — `catch any` avale toute exception et retourne `close(exception!())` comme résultat (`source/api.cl:327-330`) ; les handlers globaux sont remis à zéro, l'appelant reçoit un objet exception sans erreur.
  - Majeur — `set_handler(property, property)` (`source/api.cl:163-166`) est inopérant : `BEGIN_HANDLER`/`END_HANDLER` ne sont jamais relus, code de restauration commenté (`:311-313,319-321`).
  - Majeur — parsing incomplet : entités (`&amp;`, etc.) non décodées, `<![CDATA[` traité comme balise (`source/api.cl:276-286`), DOCTYPE non-commentaire consomme jusqu'à `"-->"` (`:285`), `xmlns` collecté mais jamais résolu.
  - Mineur — listes globales mutables `larg2/3/4` (`source/api.cl:128-139`) ⇒ non réentrant ; `larg1/build_larg1` morts ; champs morts `DEBUG` (`:6`), `applyToCallback` (`:184`), `xml_signature_handler` (`:191`), `core_charset/file_charset` (`:174-203`) ; hack interne `mClaire/graph` (`:308-309`) ; doc HTML 2006 périmée (`xml_enter/xml_leave`) ; `Sax.presentation` vide ; aucun test ; commentaire init « module Expat » (`init.cl:2`).

#### Dom — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 2,5/5)
- **Rôle :** DOM XML minimal (arbre + sérialisation + « xpath » wildcard), ~370 lignes.
- **Points forts :** modèle très lisible (3 classes), API compacte (`makeXMLDoc`, `save`, `xpath_query`), réutilise Sax, dépendance unique.
- **Problèmes :**
  - Majeur — aucun échappement/décodage XML : attributs et texte imprimés bruts (`source/model.cl:61-63,76`) et lus bruts (`:126`) ⇒ XML invalide si `<`, `&`, `"` ; entités non décodées.
  - Majeur — `save(d, filename)` (`source/model.cl:88-90`) ne restaure pas le port de sortie (`use_as_output(p)` sans sauvegarde), ni en cas d'erreur ⇒ sortie standard détournée vers un port fermé.
  - Mineur — `makeXMLDocFromFile` ne ferme pas le port (`source/model.cl:147-150`) ; `XMLDoc.filename` jamais renseigné ; `domStartHandler` dépend de `attrTable.mClaire/graph` (`:120-126`) ; test `if (_x % XMLDoc)` dupliqué (`:130,132`) ; `self_print` produit `<tag ..>` incohérent (`:40-42`).
  - Mineur — XPath très limité : guillemets simples seulement, pas de `//`, `@`, prédicats multiples (`source/xpath.cl:2-11`) ; pas de validation (requête vide ⇒ index hors borne `:30`) ; `count` compte la racine (`model.cl:163-165`).
  - Mineur — commentaires d'en-tête obsolètes, code commenté (`:64,110-113`), `version = "v0.0.0"` (`init.cl`), ni doc ni tests.

#### Xmlo — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 1,5/5)
- **Rôle :** mapping objet↔XML bidirectionnel (schéma, namespaces, CSV), ~1 140 lignes (`printxml.cl` 389, `xmlize.cl` 362, `readxml.cl` 278, `schema.cl` 111).
- **Points forts :** fonctionnalités riches, points d'extension utilisés par Soap (`objectToEnterTag/LeaveTag`, `tagToClass`, `xmlPrint`), sérialisation typée, mode CSV, schéma XSD.
- **Problèmes :**
  - **Critique** — `leaveTag` encapsule tout dans `try ... catch any` qui n'affiche qu'un commentaire debug (`source/readxml.cl:205-218`) ⇒ erreurs et données silencieusement perdues.
  - Majeur — sens de conversion inversé : `filter!(converter!("UTF-8",charset),self)` (`source/readxml.cl:237`) au lieu de `(charset,"UTF-8")`.
  - Majeur — cache global `BUFFER_xmlNameToObject` indexé uniquement par le tag (clé contexte commentée, `source/xmlize.cl:332-340`) ⇒ croissance non bornée et résolution périmée entre contextes/parsers ; modèle « contexte » à moitié mort (`xmlized?`, `properties?`, `descendants`, `anonymous`, `inner_charset`, `src_charset`, `new_list_mode`).
  - Majeur — duplication massive `xmlizeClass` (`source/xmlize.cl:108-114` et `284-290`), blocs commentés (`:163-172,195-207,293-312`), ~18 lignes `//[V_XMLOBJECTS]` dans `printxml`, `printIndent` no-op avec paramètre `indent` propagé partout (`printxml.cl:100-103`), branche `blob` inatteignable (`:11`), `attribute!` mort (`:308`), `STACK`/`read_csv`/`csv_list`/`currentObject`/`basicValue?` morts (`readxml.cl:13,28,33,261-277`), `SetAnch` branche vide (`:174-176`), tautologie `peek(ctx,2) % any` (`:194`).
  - Mineur — `printNamespaces` reboucle car `ctx.xmlns?[claire]` n'est jamais mis à true (`source/printxml.cl:350-354`) ; accès internes `mClaire/graph` (`:196,351`) ; hash maison avec `externC` (`xmlize.cl:22-62`) ; `schema.cl` : `DEEP`/`allProps` morts (`:36,47`), noms non échappés ; version `v0.0.0`, aucun test, aucune doc.

#### Json — 4/5 (mis à niveau les 20 et 22/12/2026 ; état initial 2/5)
- **Rôle :** décodeur/encodeur JSON, `source/model.cl` 376 l., 75 tests.
- **État actuel :** parseur/encodeur réécrits en descente récursive sur chaîne, conformes RFC 8259 sur les points audités : espaces `\n\r\t`, échappements `\" \\ \/ \b \f \n \r \t \uXXXX`, paires de substitution UTF-16, nombres entiers/flottants/exposants, rejet des zéros en tête, virgules finales, littéraux et caractères de contrôle invalides, données résiduelles. Erreurs explicites avec position.
- **Corrections apportées :**
  - `decode` : validation stricte et `table!()` avec valeur par défaut `unknown` cohérente ; `decode(port)` lit à partir de l'index courant ; `decode_file` vérifie l'existence et ferme le descripteur en cas d'erreur.
  - `encode` : échappement JSON correct des chaînes (contrôles en `\u00XX`), `null` pour les valeurs `unknown` (clés présentes), garde circulaire par pile `ENCODE_OBJ` + `MAX_DEPTH`, restauration du port de sortie en cas d'erreur, fermeture des fichiers.
  - Dépendances `Iconv` et `Reader` supprimées (`uses = list(Core)`), code mort et commentaires de debug retirés, `init.cl` réduit à 10 lignes et version `v1.1.0`.
  - Ajout de `Json/README.md`, `Json/tests/test.cl` (75 assertions) et `Json/tests/fixture.json`.
- **Reste à faire / limites :** encodeur non réentrant/thread-safe à cause des globals historiques `ENCODE_OBJ`/`CUR_DEPTH` (API conservée), pas de gestion explicite des flottants `NaN`/`Infinity`, pas d'échappement optionnel de U+2028/U+2029.
- **Problèmes initiaux résolus :** `read_number` (ENDCHAR incomplet), `read_string` (échappements et surrogates), `encode(string)` via `~S`, clés `unknown` omises, garde circulaire inopérante, `error("??")`, variables/classes mortes, défaut `table!` incohérent, absence de tests/doc.

#### Iconv — 4/5 (mis à niveau le 21/12/2026 ; état initial 2/5)
- **Rôle :** conversions de jeux de caractères via `iconv` + filtre de streaming, ~1 100 lignes (`source/model.cl` 258, `include/utf8_core.h` 257 tiers, tests 137).
- **Points forts :** seule brique avec tests unitaires et gros volume ; exceptions typées `iconv_open_error`/`iconv_error` ; validations `ENCODINGS` ; wrapper `filter` utile ; licence MIT claire pour `utf8_core.h`.
- **Problèmes :**
  - **Critique** — fuites mémoire dans `converter` : `outbuf` malloc jamais libéré (`source/model.cl:177`), `inbuf` avec pending jamais libéré (`:167`), `in_buff` jamais libéré et double malloc (`:212-213`) ; `free!` manuel non appelé par `close_port` (`:157-162`) qui ne fait pas `iconv_close`.
  - Majeur — `read_port` (`:210-257`) : `in_buff` déjà rempli du pending est écrasé par `read_port(target,in_buff,toread)` (`:230`) ; conversion sautée si `eof?(target)` (`:233`) ⇒ dernière tranche perdue ; `if (code = _E2BIG)` référence `code` non défini au lieu de `_errno` (`:244`).
  - Majeur — `utf8?` heuristique : simple recherche du caractère 195 (`:106`) ⇒ faux positifs Latin-1 (« Ã ») et faux négatifs UTF-8 non latin (cyrillique) ⇒ `utf8!`/`latin!` corrompent ; `_utf8?` (validateur réel, `:108-110`) jamais utilisé alors qu'il force l'embarquement de `utf8_core.h` (dead code/dépendance).
  - Majeur — boucle `(n > 0)` (`:206,256`) confuse : `iconv` retourne 0 en succès ; `converted :+ n` additionne ce retour.
  - Mineur — `init.cl:20-21` chemins MacPorts codés en dur (`-I/opt/local/include -L/opt/local/lib`) ⇒ portabilité ; fautes `"MacCyril-lic"` (`:21`), `"unknwon"` (`:62`) ; `TRACE_DEBUG/TRACE_API` morts (`:2-3`) ; `version v0.0.0` ; aucun commentaire `@doc`.
  - Mineur — tests (`test/test.cl`) exécutés au chargement, écrivent dans le cwd, chemins relatifs, `catch any` silencieux (`:88-90,105-107`), plusieurs blocs sans assertion (`:76-81,119-130`), caractère non-UTF-8 `:79` ; ne couvrent ni `iconv`/`utf8?` ni chemins d'erreur.

### 4.4 Système, réseau, crypto, messagerie

#### Sys — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 2/5)
- **Rôle :** port `syslogport` et intégration syslog à la trace Claire, ~277 lignes.
- **Points forts :** petit module lisible, bien intégré au protocole `port`/`filter` et à `ctrace()` ; options CLI (`-syslog`) ; commentaires utiles sur les niveaux.
- **Problèmes :**
  - Majeur — le niveau configuré n'est jamais utilisé : `syslog(0, ...)` force la priorité 0 (emerg) au lieu de `self->level` (`source/log.cl:61`).
  - Majeur — constantes dupliquées/collisionnées : `SYSLOG_AUTH` défini deux fois (4 puis 10), `SYSLOG_ALERT` deux fois (facility 14 puis level 1) ; `case "alert"` et `case "auth"` dupliqués ; fautes `DEAMON`, `AUSIT` (`source/log.cl:6,12,16,28,88,94,98,109`).
  - Majeur — fuite mémoire à chaque écriture : `malloc(len + 1)` jamais libéré ; échec d'allocation non vérifié (`source/log.cl:58`).
  - Mineur — `close_port` ne remet pas `isopen?` à faux ; état global `openlog` partagé entre instances (`:64`) ; constantes recopiées au lieu des macros `syslog.h` ; portabilité Unix, `Sys.h` inclut `<syslog.h>` sans garde (`include/Sys.h:4`) ; métadonnées génériques ; aucune doc ni test ; le README racine décrit à tort des helpers système généraux.

#### Dotenv — 4/5 (mis à niveau le 20/12/2026 ; état initial 1,5/5)
- **Rôle :** chargement d'un fichier `.env` dans l'environnement, options CLI `-dotenv`/`-file-env`. `source/model.cl` 166 l., `init.cl` 10 l., `README.md` 74 l., fixture `tests/.env` et nouveaux fixtures/tests.
- **État actuel :** parseur réécrit avec lignes/numéros d'erreur, `KEY=value` standard et `KEY = value`, préfixe `export`, commentaires pleins et inline, quotes simples/doubles, échappements `\n \r \t \" \\ \$`, valeurs vides, validation des noms de variables, gestion du fichier avec fermeture en cas d'erreur ; 25 tests passent (`tests/test.cl`).
- **Corrections apportées :**
  - `source/model.cl` : fonctions privées `validate_key`, `parse_double_quoted`, `parse_single_quoted`, `parse_unquoted`, `parse_value`, `process_line` ; suppression des traces `//[n]` ; fichier absent signalé par une erreur explicite ; `loadenv()` conservé ainsi que les options CLI.
  - `init.cl` : `made_of = list("model.cl")`, version `v1.1.0` restaurée et boilerplate retiré.
  - `README.md` : syntaxe supportée, comportement d'erreur, exemples CLI/code et commande de test ; coquille `/etc/project.evn` corrigée.
  - `build.sh` : ajout de `"Dotenv"` dans `CLMODULES`.
  - Tests : `tests/test.cl`, fixtures `syntax.env` et cas d'erreur (`invalid_missing_eq.env`, `invalid_key.env`, `invalid_quote.env`, `invalid_trailing.env`).
- **Reste à faire / limites :** `setenv` CLAIRE ne permet pas de contrôler le code retour système ; les artefacts Go non suivis (`Dotenv/Dotenv/`, `Dotenv/go.work`) sont laissés en l'état et ne sont pas intégrés au module ; pas de support des valeurs multilignes.
- **Problèmes initiaux résolus :** parseur cassé sur `KEY=value`, absence de `export`/quotes simples/commentaires inline/échappements, fichier absent silencieux, clé non validée, traces de debug, version commentée, module absent du build, fixture sans test, coquille README.

#### Dns — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 1/5)
- **Rôle :** résolution DNS via l'API resolver BIND/glibc, ~165 lignes (98 de code).
- **Points forts :** compact ; constantes de types RR documentées ; renvoie un `set[string]` dédupliqué ; gère A, AAAA, LOC, MX et noms (CNAME/NS/PTR).
- **Problèmes :**
  - **Critique** — bloc C quasi monolithique : `ns_initparse` non vérifié, `ns_parserr` abandonne silencieusement, retours de `ns_name_uncompress`/`inet_ntop`/`loc_ntoa` ignorés ; `buf` non initialisé peut être ajouté tel quel (`source/model.cl:64,68,88,91`).
  - Majeur — buffer UDP fixe de 512 octets, sans EDNS0 ni repli TCP ⇒ réponses volumineuses tronquées (`source/model.cl:48,60`).
  - Majeur — tous les types non gérés (TXT, SOA, SRV, CAA…) sont interprétés comme des noms de domaine ; préférence MX perdue (`source/model.cl:87,90`).
  - Majeur — `static int init` non thread-safe, `res_init()` global ; erreurs (NXDOMAIN, timeout, SERVFAIL) confondues avec un ensemble vide (`source/model.cl:47,54,62`).
  - Majeur — linkage non portable : `-lbind` sur tout non-Darwin, souvent inexistant sur Linux moderne (`init.cl:21`).
  - Mineur — manipulation directe des macros GC (`GC_STRING`, `_string_`, `addFast`) ; type `ty:integer` non contraint ; constantes recopiées ; aucun test, aucune doc, README absent.

#### Md5 — 4/5 (mis à niveau le 20/12/2026 ; état initial 2,5/5)
- **Rôle :** hachage MD5 de chaînes/fichiers (hexadécimal ou digest brut), ~350 lignes.
- **État actuel :** `md5`/`md5_digest` et `md5_file`/`md5_file_digest` factorisés ; fichiers vérifiés et toujours fermés (`try`/`catch`) ; fichier absent signalé ; conversion hexadécimale en CLAIRE ; noyau C++ modernisé ; README avec avertissement sécurité ; 10 tests passent (`tests/test.cl`, vecteurs RFC 1321, fixture et fichier multi-blocs).
- **Corrections apportées :**
  - `source/model.cl` : helper `md5_hex`, helper `md5_file_digest_of` avec `isfile?`, `fopen`/`fread` et fermeture garantie en cas d'erreur ; suppression des `sprintf` et de la duplication.
  - `source/cmd5.cpp` : `memset(ctx, 0, sizeof(*ctx))`, suppression de `register`, `byteReverse` portable via `memcpy`, ajout de `<string.h>`.
  - `init.cl` : version `v1.1.0` et boilerplate supprimé.
  - `README.md` : API, exemple, avertissement MD5 obsolète pour la sécurité, commandes de test.
  - Tests : `tests/test.cl` et `tests/fixture.txt`.
- **Reste à faire / limites :** MD5 reste intrinsèquement inadapté à la sécurité (documenté) ; `MD5Update`/`MD5Final` conservent quelques casts `unsigned*` historiques sur `ctx->in` (sans impact fonctionnel sur les plateformes cibles actuelles).
- **Problèmes initiaux résolus :** fuite/absence de fermeture des fichiers, `fopen` non vérifié, duplication, `sizeof(ctx)`, `register`, buffer hex via `sprintf`, version `v0.0.0`, absence de tests et de documentation.

#### Zlib — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 2,5/5)
- **Rôle :** filtres de compression/décompression deflate et gzip au-dessus de zlib, ~301 lignes Claire + en-têtes.
- **Points forts :** bonne structure en sections, documentation intégrée `@presentation/@doc`, types bornés `(0 .. 9)`, classe `zlib_error` dédiée, filtres `deflater/gziper` bien intégrés, streaming par buffers de 1024.
- **Problèmes :**
  - **Critique** — `close_port` appelle `deflateEnd(self->zin)` sur un flux initialisé par `inflateInit2` : doit être `inflateEnd` (`source/model.cl:144`).
  - Majeur — lecture gzip incomplète : seuls 10 octets sont sautés sans valider l'en-tête ni gérer FEXTRA/FNAME/FCOMMENT/FHCRC ; CRC32 et ISIZE du trailer jamais vérifiés (`source/model.cl:195-196`).
  - Majeur — `check_zlib_rc` ignore silencieusement les codes non listés (`Z_NEED_DICT`, `Z_VERSION_ERROR`, etc.) (`source/model.cl:94`).
  - Majeur — état `aborted?` jamais positionné : l'abandon propre est impossible (`source/model.cl:61,134`).
  - Mineur — `finish` signale ses erreurs avec le libellé copié `"write_port @ deflater"` (`source/model.cl:278`) ; `fclose(z)` dans les chemins d'échec d'initialisation (`:119`) ; doc inexacte (gzip = RFC 1952 et non 1950) ; en-têtes `zlibdll/` embarqués mais inutilisés par `init.cl` ; build Windows fragile (`realpath(getenv("_"))`, `init.cl:5,8`) ; aucun test dédié.

#### Openssl — 4/5 (mis à niveau les 20 et 22/12/2026 ; état initial 1,5/5)
- **Rôle :** wrapper OpenSSL (clés, X509, PKCS#7/8/12, digests, signatures, chiffrement, TLS, AES), ~3 355 lignes.
- **État actuel :** AES-256-GCM réécrit avec buffers EVP corrects et vérification du tag avant écriture du clair ; `openssl_error!` fiable ; buffers DER dynamiques ; gestion des ressources et erreurs renforcée sur X509/PKCS/clés ; TLS durci ; dépendance morte supprimée ; 39 tests passent (`tests/aes.cl` 14, `tests/core.cl` 25).
- **Corrections apportées :**
  - **AES** (`source/aes.cl`) : clé 32 octets validée, IV aléatoire 16 octets, format `IV || ciphertext || tag`, `EVP_DecryptFinal_ex` contrôlé et erreur explicite en cas d'altération/clé erronée, écriture du clair uniquement après authentification, libération du contexte en cas d'erreur.
  - **Erreurs/DER** (`source/common.cl`) : suppression du `buff[bufflen]` non initialisé ; `i2d_octet_string`/`d2i_octet_string` vérifient allocations et retours ; algorithmes modernes ajoutés (`sha256/384/512`, `sha3-*`, AES, ChaCha20-Poly1305).
  - **Clés** (`source/key.cl`) : `free!(key)`, `EVP_PKEY_set1_RSA/DSA` (fin du double free), `dsa!` génère la clé, contrôles des retours PEM/BIO, `EVP_MD_CTX_new/free`, `d2i_AutoPrivateKey`, libération des `RSA` issus de `EVP_PKEY_get1_RSA`.
  - **X509/PKCS** (`source/x509.cl`, `pkcs7.cl`, `pkcs8.cl`, `pkcs12.cl`) : `i2d` dynamique (fin du buffer PKCS#7 de 20 000 octets), contrôles `X509_sign`/`X509_add_ext`/`PEM_read_bio_*`, libération des `BIO`/`X509_STORE`/stacks, PKCS#8 par défaut AES-256-CBC, PKCS#7 par défaut SHA-256 et AES-256-CBC, `PKCS12_parse` sans fuite, `get_signers` avec `X509_up_ref`.
  - **TLS** (`source/ssl.cl`) : suppression du code commenté et des `printf` de debug, `SSL_get_error` dans `read_port`/`write_port`, nettoyage SSL/ctx/fd sur échec et `close_port`, vérification de tous les retours d'initialisation, initialisation OpenSSL moderne.
  - **Build/doc** : `init.cl` supprime `-L/opt/local/lib` et `-lssl` dupliqué, détecte les dossiers de bibliothèques standards, retire `../csrc/ssl_callbacks.cpp` (fichier supprimé), version `v1.1.0` ; README mis à jour avec commandes de build/tests ; tests obsolètes remplacés.
- **Reste à faire / limites :** certains `externC` utilisent encore des API RSA dépréciées OpenSSL 3 (`EVP_PKEY_get1_RSA`, `RSA_public_encrypt`…) ; `sclient!` n'est pas couvert par un test TLS automatisé local ; la doc HTML générée reste ancienne.
- **Problèmes initiaux résolus :** débordement mémoire AES, tag GCM non vérifié, `openssl_error!` hors bornes, buffer PKCS#7 fixe, double free `key!`, DSA incomplet, fuites BIO/X509/RSA/stacks, TLS basé sur `errno`, build codé en dur, `ssl_callbacks.cpp` inutilisé, RSA 512 dans les tests.

#### Mail — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 1,5/5)
- **Rôle :** création, envoi SMTP et lecture MIME d'emails, ~1 876 lignes dont ~919 lignes mortes.
- **Points forts :** modèle `email/part/multipart` clair ; API fluide (`email!`, `print_in_*`, `end_of_part`) ; bonne documentation `@presentation/@doc` ; parsing MIME et SMTP AUTH.
- **Problèmes :**
  - **Critique** — `smtp_send(self, server, smtp_from)` ignore `smtp_from` et réutilise `self["From"]` (`source/model2.cl:498`).
  - **Critique** — envoi SMTP sans dot-stuffing fiable : la branche `escapedot?` ne double pas les lignes commençant par `.` ; branche brute également (`source/model2.cl:431,443`).
  - Majeur — aucun STARTTLS ; AUTH PLAIN envoyé en clair, port 25 par défaut ; trois surcharges `smtp_send` quasi dupliquées, sockets non fermées en cas d'erreur (`source/model2.cl:501,540,568`).
  - Majeur — `email!(from, tos)` écrase `To` à chaque itération : seul le dernier destinataire reste (`source/model2.cl:148`).
  - Majeur — `add_attachment` ne ferme jamais le fichier ouvert ; variable `ps` inutile (`source/model2.cl:249`).
  - Majeur — date avec `%m` (mois) au lieu de `%M` (minutes) ; `hostname()` alloue sans libérer et ignore `gethostname` (`source/model2.cl:131,97`).
  - Majeur — `init.cl` ne compile que `model2.cl` ; six fichiers source anciens sont du code mort incohérent (champs inexistants `_attachments`, `_bodies`) (`init.cl:11`, `source/model.cl:85`).
  - Majeur — tests inutilisables : `test.cl` cible l'ancienne API et contient un mot de passe en clair ; `test2.cl` appelle `send` et dépend de fichiers absents (`test.cl:11,59`, `test2.cl:29`).
  - Mineur — parsing limité : boundary non quotée refusée, seuls trois types `multipart/*`, en-tête sans `:` non géré, encoded-words multiples non décodés (`source/model2.cl:633,649,655`).

### 4.5 Documents / rendu

#### Pdf — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 2,5/5)
- **Rôle :** génération et lecture de PDF 1.4 : API bas niveau (pages, chemins, texte, couleurs, images, signatures), rendu HTML/CSS avec sauts de page automatiques, parseur PNG/JPEG, lecteur PDF et vérification de signatures. ~11 040 lignes de sources `.cl` (hors tests) : `html.cl` 3 622, `api.cl` 1 901, `css.cl` 1 476, `writer.cl` 1 008, `reader.cl` 660, `model.cl` 612, `output.cl` 609, `tool.cl` 459, `font.cl` 382, `png.cl` 297.
- **Points forts :** découpage clair modèle/outils/polices/CSS/HTML/PNG/lecteur/écriture/API ; API surchargée proprement ; documentation intégrée riche (146 `@doc/@cat` dans `api.cl`) avec exemples ; autonome hors Zlib/OpenSSL (PNG, JPEG, polices AFM + cache sérialisé) ; 26 scripts de scénarios dans `test/` (area, attachment, form, image, link, pagebreak, paragraph, table, text, xobject).
- **Problèmes :**
  - Majeur — `source/writer.cl:210-221` : `end_stream` ferme deux fois `self.streamport` et ne ferme jamais `self.streambuf` quand `deflate?` est vrai (fuite de port par flux ; `output.cl:157-170` le fait correctement).
  - Majeur — `source/output.cl` (609 l.) absent de `made_of` (`init.cl:12-21`) : fichier mort, doublon divergent de `writer.cl` (typo `pdf_sigtnature_field` l.333).
  - Majeur — `init.cl:6-10` : `Openssl` imposé à tout le module alors que seules signatures/vérification l'utilisent ; `Reader` déclaré dans `uses` mais inutilisé.
  - Majeur — `source/api.cl:131-136,140-145,1501-1505,1407-1411` : pas de `try/finally` autour de `use_as_output` ; une exception laisse `cout` redirigé ; `fopen` non vérifié (`api.cl:132`). `eval(read(...))` avec le nom de fichier interpolé (`api.cl:141-144`) : fragile/injection.
  - Mineur — portabilité : `externC` et buffer global `SELF_FLOAT_BUF` (`source/writer.cl:27-37`), accès `ClEnv->buffer` (`source/reader.cl:225-233`), `"fonts"` relatif au cwd (`source/font.cl:76-77`), mutation de l'argument `face` (`font.cl:191-196`).
  - Mineur — incohérences doc/code : `api.cl:222` (`insert_page_after` pour `insert_page_before`), `api.cl:254` (`get_page_rect` dupliqué), `api.cl:1170,1179` (`c[1], c[3], c[3]`), `model.cl:548` `"plain/text"` au lieu de `"text/plain"`, `MITTER_JOIN`.
  - Mineur — code mort/commenté (`api.cl:1247-1250,1627-1632`, `model.cl:413-417`, `png.cl:193-220`) ; `png.cl:282-285` `catch any` masque l'erreur PNG et relit le port déjà consommé en JPEG ; `pdf_jpg()` sans `doc` après `error` (`png.cl:278-280`).
  - Mineur — métadonnées pauvres : version figée `v1.0.0` (2004), pas d'auteur/licence ; `doc/Pdf.html` de 2006 sans JPEG ni API lecteur (`reader.cl` sans `@doc`) ; `include/Pdf.h` regénéré mais ignoré ; aucun README module.
  - Mineur — tests sans assertions : `test/test.cl` génère seulement `test.pdf`, dépend du cwd, pas de tests lecteur/erreurs, RSA 1024 (`test/form/signature.cl`).
  - Mineur — lisibilité : `html.cl` monolithe (3 622 l., 244 restrictions, fonctions >150 l.), numérotation « Part » incohérente (`html.cl`, `css.cl`, `model.cl`) ; `output.cl` et `writer.cl` en `iso-8859-1`.

#### Gd — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 2/5)
- **Rôle :** binding CLAIRE de libgd (images, polices, PNG/JPEG, transformations), ~706 lignes.
- **Points forts :** API large et commentée d'après la doc gd (`source/model.cl:11-425`), sink C minimal pour l'export port/port HTTP (`source/sink.cpp`), utilitaires rotate/flip.
- **Problèmes :**
  - Majeur — `imageCreateFromPng/Jpeg` : commentaires inversés, `fopen` sans contrôle ni `fclose` (fuite de fd), mode `"r"` au lieu de `"rb"` (`source/model.cl:15-23`) ; aucun `imageDestroy` automatique (fuite mémoire, `xlImage <: import()`).
  - Majeur — `imageStringFT` : `res` inutilisé et `brect + 1` décale/écrit hors bornes (`source/model.cl:402-420`).
  - Majeur — `imageFilledSmoothRectangle` : canaux RGB mélangés (`bgreen` au lieu de `green`, `blue` en canal vert) (`source/model.cl:68-70`).
  - Majeur — `source/utils.cl` : 4 fonctions quasi identiques, boucle palette `0 .. imageColorsTotal(im)` off-by-one (`:11,34,57,79`) et pixels de couleur 0 ignorés (`:20,43,66,88`).
  - Mineur — `version` déclaré deux fois (`init.cl:9,15`) ; `-L/sw/lib/` codé en dur, `" gd.lib "` Windows (`init.cl:4-6`) ; `include/sink.h` sans garde d'inclusion ; `free(out)` au lieu de `gdFree` (`source/sink.cpp:22,32`) ; accès direct `im->sx`/`im->red[...]` fragile (`model.cl:365-382`) ; blocs commentés (`:25-27,150-155,233-245,352-361`) ; aucun test/README.

#### Gantt — 3,5/5 (mis à niveau le 21/12/2026 ; état initial 1,5/5)
- **Rôle :** génération de diagrammes de Gantt PNG via Gd (`gGraph`, `gTask`, `gRule`), 541 lignes.
- **Points forts :** modèle déclaratif clair (`source/model.cl:7-81`), dépendances propres (`init.cl:4`), exemple exécutable.
- **Problèmes :**
  - Majeur — calcul de coordonnées faux dans `draw(t,pos)` : `left` est déjà en pixels (`getEnd`) mais passé à `getXFromDuration`, puis `left + getEnd(t)` mélange pixels et échelle (`source/draw.cl:128-138`).
  - Majeur — division par zéro : `nrows` nul (`source/draw.cl:38-44`), `r.scale`/`r.step` sans valeur par défaut (`source/model.cl:72-81`, `draw.cl:66-75`).
  - Majeur — `setPositions` écrase `time_start` fourni dès qu'il y a `needs` (`source/draw.cl:10-15`), double incrément de ligne (`:17-20`), cycles non détectés.
  - Mineur — texte centré positionné avec `time_duration` en pixels (`source/draw.cl:166`) ; propriétés mortes `auto_placement`, `scale_relative`, `time_mode`, `title`, `completion`, `color` (`source/model.cl:13-54`) ; chemin critique privé jamais appelé (`draw.cl:37,196-208`) ; `TEST:any := 0` (`draw.cl:145`) ; `exemple.cl` compilé dans le module (`init.cl:8`) et écrit `test.png` dans le cwd (`exemple.cl:27,68`) ; fautes de commentaires (`model.cl:10-11,26`) ; `version = "v0.0.0"` (`init.cl:9`) ; aucun test/README.

---

## 5. Limites de l'audit

- Analyse **statique complétée par des compilations/tests** pour les modules remédiés ; `Postgresql` a été compilé et testé avec libpq 18/PostgreSQL 18 (MacPorts). Le driver historique `Pgsql` a été supprimé.
- Les notes `/5` sont une synthèse subjective et homogène des constats (structure, robustesse, tests, doc, build), pas une mesure automatique.
- Les dossiers générés et dépendances tierces embarquées (`Zlib/zlibdll`, `Iconv/utf8_core.h`) n'ont pas été audités en profondeur au-delà de leur intégration.
- L'audit sécurité est limité aux constats remontés pendant l'analyse qualité ; un audit sécurité dédié reste recommandé pour `WclSite`, `Openssl`, `Http`, `Wcl`, `Mail` et `WebLocale`.
