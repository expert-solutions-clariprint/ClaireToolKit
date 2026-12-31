# Nginx et WCL sous Docker

Avec Docker Compose v2.17 ou ultérieur, utiliser une seule archive source
`xlclaire-*.tgz` dans `compiler/`. La version testée est CLAIRE 3.8.1.
L’archive reste locale et Git l’ignore. Depuis la racine de ClaireToolKit,
si le dossier est vide, copier l’archive de la distribution CLAIRE.

```sh
cd FastCgi/demo
cp /chemin/vers/xlclaire-v3.8.1.tgz compiler/
```

Depuis `FastCgi/demo`, démarrer le service puis vérifier ses réponses.

```sh
docker compose up -d --build
sh test.sh
docker compose logs --tail 30 wcl
```

Ouvrir [la démonstration](http://127.0.0.1:18087/). Les boutons envoient le
même champ par GET et POST. La page affiche la méthode et le PID du processus
CLAIRE. Pour changer le port, définir `export WCL_PORT=18088` avant le démarrage
et garder cette variable pour les tests.

Nginx transmet uniquement la route / au service interne wcl:9000.
Le script index.wcl se trouve dans le conteneur WCL. Le maître crée jusqu’à
cinq enfants, chacun traite une connexion puis quitte. Le port FastCGI
reste interne au réseau Compose. Seul Nginx écoute sur la boucle locale.

Le Dockerfile compile CLAIRE, publie Zlib, Sys, Openssl, Http et FastCgi,
puis construit le binaire Wcl avec `-s 6 6 -os 3 -cls -cm`. L’image finale
Debian ne contient ni compilateur ni sources du toolkit. Le service WCL
tourne sous un utilisateur non privilégié sur Linux amd64, avec émulation
si nécessaire. Les sources sont copiées à la construction. Après une
modification, relancer la construction et recréer les deux conteneurs
avec `docker compose up -d --build --force-recreate`.

Ce démonstrateur local ne valide pas encore les sessions, les téléversements,
les arrêts en cours de requête ou le fonctionnement prolongé sous charge.

Pour arrêter les services et retirer le réseau de démonstration, lancer
`docker compose down`.

## Phase 2 — Tests de non-régression HTTP

Depuis `FastCgi/demo`, avec Python 3.9 ou ultérieur, curl, Docker Compose et
l’archive CLAIRE décrite plus haut, exécuter la suite complète.

```sh
sh tests/run.sh
```

Le lanceur crée un projet Compose temporaire avec un port local attribué
par Docker. Il reprend les vérifications de `test.sh`, puis exécute six tests
Python sans bibliothèque externe. Les scripts WCL de test sont montés en
lecture seule dans cette pile uniquement. Les données de session et les
fichiers envoyés restent en mémoire dans le conteneur WCL. Le lanceur retire
les conteneurs et le réseau de test à la sortie, même après un échec.

- Sessions — compteur sur trois requêtes, isolation de deux clients et
  suppression des données après `session_destroy()`.
- Cookies — contrôle des attributs Path, HttpOnly et SameSite du cookie
  WCL, lecture parmi plusieurs cookies et aller-retour d’un cookie applicatif.
- Fichiers — envoi multipart et téléchargement en pièce jointe. Les tests
  comparent le type MIME, le nom de téléchargement, la taille et chacun des
  octets pour 0, 1, 256, 8 191, 8 192, 8 193, 65 536 et 131 073 octets.

Le test de destruction vérifie la disparition des données enregistrées.
Il ne vérifie pas le renouvellement de l’identifiant de session.
