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
