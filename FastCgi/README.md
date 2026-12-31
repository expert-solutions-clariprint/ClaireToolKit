# FastCgi

Le module FastCgi fournit un serveur FastCGI pour CLAIRE. Avec [Wcl](../Wcl/README.md),
il exécute des scripts WebClaire derrière Nginx ou Apache `mod_proxy_fcgi`.
Le frontal transmet les requêtes. Le maître WCL ouvre le socket, lance par
défaut cinq processus enfants et remplace chacun après une connexion.

## Essayer WCL avec Nginx

Depuis la racine du dépôt, avec Docker Compose 2.17 ou ultérieur, placer
une seule archive source `xlclaire-*.tgz` dans `FastCgi/demo/compiler/`.
La version testée est CLAIRE 3.8.1. L’archive reste locale.

```sh
cd FastCgi/demo
docker compose up -d --build
sh test.sh
```

Ouvrir [la démonstration locale](http://127.0.0.1:18087/) pour essayer GET
et POST. Nginx expose uniquement la route `/` et communique avec WCL sur
le réseau interne de Compose. Pour arrêter la démonstration, exécuter
`docker compose down` dans ce même répertoire.

## Développer et déployer

Le module dépend de [Http](../Http/README.md). Pour une compilation locale,
après publication de ses dépendances, lancer depuis la racine du dépôt

```sh
(cd FastCgi && claire -s 6 6 -qonerror -os 3 -cls -ov -publish)
(cd Wcl && claire -s 6 6 -qonerror -os 3 -cls -cm)
```

Pour Linux, le [guide Debian 13](deploy/debian/README.md) détaille aussi
la construction avec Docker, l’installation du binaire et le démarrage
par [systemd](deploy/debian/wcl.service). Les configurations [Nginx](deploy/debian/wcl.conf)
et [Apache](deploy/debian/wcl-apache.conf) utilisent le même socket Unix.
L’accès HTTP est local par défaut.

```sh
/usr/local/bin/wcl -wcl-fastcgi -cgi-socket /run/wcl/wcl.sock -listen-queue-depth 256 -fastcgi
```

Cette ligne illustre la commande du service avec la profondeur explicite.
Le répertoire du socket doit exister et être accessible à WCL. Ne pas lancer
une seconde instance sur le socket du service. Placer les options avant
`-fastcgi`, qui démarre le serveur.

- `-cgi-port 9000` permet une écoute TCP à la place du socket Unix.
- `-listen-queue-depth` règle la file des connexions en attente, avec 256
  par défaut. Le noyau peut plafonner cette valeur.
- `-watch-dev` surveille le binaire en développement et conserve le socket
  lors du rechargement. Voir le [guide du superviseur](demo/README.md).
- `SIGHUP` renouvelle les enfants sans remplacer le binaire. `SIGTERM` ou
  `SIGINT` accorde cinq secondes aux requêtes en cours. Un second signal
  d’arrêt interrompt les traitements restants.

## Vérifier le fonctionnement

Avec les prérequis Docker ci-dessus, depuis la racine du dépôt, remplacer
`arm64` par `amd64` pour Linux x86_64.

```sh
WCL_PLATFORM=linux/arm64 sh FastCgi/demo/tests/run.sh
WCL_PLATFORM=linux/arm64 sh FastCgi/demo/tests/run.sh --watch-dev
sh FastCgi/deploy/debian/tests/run.sh arm64 check
sh FastCgi/deploy/debian/tests/boot-test.sh arm64
```

Consulter les [règles de verrouillage des sessions WCL](demo/sessions.md)
et les [essais de charge et d’endurance](deploy/debian/README.md).
Les [240 relevés](deploy/debian/endurance.csv) couvrent dix minutes par
frontal et par architecture. La baisse de débit observée reste à analyser
par des essais isolés et des mesures du coût de `fork()` et du renouvellement
des enfants.
