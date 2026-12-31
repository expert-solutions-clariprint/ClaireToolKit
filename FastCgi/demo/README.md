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
tourne sous un utilisateur non privilégié sur Linux amd64 par défaut, avec émulation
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
par Docker. Il reprend les vérifications de `test.sh`, puis exécute les tests unitaires WCL, onze tests HTTP et cinq tests de
verrouillage Python sans bibliothèque externe. Les scripts WCL de test sont montés en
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

### Concurrence, volume et erreurs HTTP

- Dix clients partent ensemble sur dix connexions. Chaque traitement crée
  un marqueur dans le répertoire temporaire et attend au plus 100 pauses
  de 10 ms pour voir cinq arrivées. Le premier à répondre doit avoir vu
  les cinq marqueurs. Le test vérifie les dix identifiants de requête et
  dix PID distincts, conformément au modèle actuel d’un enfant par connexion.
  Relancer avec `sh tests/run.sh` pour repartir avec un répertoire vide.
- Cinq clients avec des cookies distincts incrémentent chacun leur compteur
  deux fois, en parallèle. Un second scénario partage un cookie entre cinq
  requêtes. Le script de test attend 250 ms après la lecture du compteur
  pour rendre le chevauchement reproductible.
- La réponse de 1 048 579 octets est comparée intégralement, marqueur final
  inclus. Comme pour le fichier binaire, ne pas ajouter de saut de ligne
  après la balise de fermeture WCL.
- Nginx produit les réponses 404 et 413 (corps supérieur à 1 Mio).
  WCL émet explicitement les statuts 400 et 500. Le test contrôle leurs
  corps et vérifie ensuite qu’une requête normale aboutit. Ce scénario
  ne simule pas une exception WCL non interceptée.

### Sessions concurrentes

Le test strict `test_shared_session_updates` attend cinq incréments
distincts de 2 à 6, puis 7 à la visite suivante. Le premier diagnostic
avait observé 2 cinq fois, puis 3. La [note sur les sessions](sessions.md)
explique le correctif et le choix entre écriture et lecture seule.

Pour cibler les cinq scénarios de verrouillage après les contrôles de base
et les tests unitaires WCL, lancer `sh tests/run.sh --sessions`. La commande
complète `sh tests/run.sh` inclut ces scénarios. Tout échec interrompt le lanceur.

### Validation multiplateforme

Depuis `FastCgi/demo`, les commandes suivantes exécutent chacune la suite
complète. Les deux premières utilisent Docker et l’archive CLAIRE locale.

```sh
WCL_PLATFORM=linux/amd64 sh tests/run.sh
WCL_PLATFORM=linux/arm64 sh tests/run.sh
python3 tests/native.py
```

Le lanceur macOS nécessite CLAIRE 3.8.1, le compilateur C++, les en-têtes
et bibliothèques OpenSSL et zlib, Nginx avec PCRE, Python 3.9+ et curl.
Si Nginx est absent du PATH, donner son chemin avec
`WCL_NGINX=/chemin/vers/nginx python3 tests/native.py`.
Le lanceur construit les modules dans un répertoire temporaire, sans
`-publish`. Nginx écoute sur un port local dynamique et communique avec
WCL par socket Unix. Le lanceur arrête les groupes de processus à la fin
du test, au besoin par arrêt forcé. Ce contrôle ne valide pas un arrêt
gracieux en production.

| Plateforme WCL | Transport FastCGI | Unités WCL | HTTP | Verrouillage |
|---|---|---:|---:|---:|
| Linux ARM64, Debian trixie sous Docker | TCP | 31/31 | 11/11 | 5/5 |
| macOS ARM64, Nginx 1.28.2 natif | Socket Unix | 31/31 | 11/11 | 5/5 |

Les contrôles de base du démonstrateur et le lancement CGI classique sont
aussi exécutés, en complément des 47 contrôles. Les deux configurations
utilisent un stockage local et ne couvrent pas les systèmes de fichiers réseau.

### Rechargement automatique du binaire en développement

L’option `-watch-dev` remplace `-watch`. Pour migrer, relancer une fois
le serveur avec la nouvelle option. Elle est réservée au développement.

Dans le dossier du module Wcl, avec les dépendances compilées, lancer
le binaire avec `-watch-dev` **avant** `-fastcgi`. Exemple pour Linux avec Nginx
configuré sur le port FastCGI 9000.

```sh
claire -s 6 6 -qonerror -os 3 -cls -cm
./Linux-*/Wcl -wcl-fastcgi -cgi-port 9000 -watch-dev -fastcgi
```

Sous macOS, avec Nginx configuré pour le même socket Unix, utiliser par exemple

```sh
./Darwin-*/Wcl -wcl-fastcgi -cgi-socket "$PWD/wcl.sock" -watch-dev -fastcgi
```

Dans un autre terminal, recompiler le même exécutable après modification.
Si la modification concerne FastCgi, recompiler ce module avant de refaire
l’édition de liens de Wcl. Aucun signal ni redémarrage de Nginx n’est requis.
Les deux versions doivent prendre en charge `-watch-dev`. Le serveur ne compile
pas les sources et ne surveille ni les bibliothèques ni les fichiers .wcl.

Le maître vérifie le chemin réel du binaire toutes les 500 ms. Deux relevés
stables du périphérique, de l’inode, de la taille et de la date de modification
déclenchent le remplacement. Préférer un renommage atomique sur le même
système de fichiers après compilation réussie. Ne pas écraser en place un
binaire en cours d’exécution. Sous Docker, monter le répertoire du binaire
pour rendre le renommage visible. L’image de démonstration ordinaire est
autonome et laisse la surveillance désactivée.

Les enfants disponibles se retirent. Les requêtes acceptées peuvent finir.
Les nouvelles connexions attendent dans la file du socket, dans les limites
de sa capacité et des délais du frontal. Après cinq secondes, si un traitement
reste actif, le maître reprend le service et réessaie plus tard sans le tuer.
Le remplacement par `execv` conserve le PID, les arguments, l’environnement
et le descripteur d’écoute. Les sessions sur disque restent disponibles.
Sous Linux, la lecture de /proc/self/exe et /proc/self/cmdline est nécessaire.

Avant de remplacer le maître, un processus temporaire lance le nouveau
binaire avec les mêmes arguments. Il s’arrête dès que FastCGI a validé
le socket hérité, avant d’accepter une connexion. Si le binaire est invalide,
plante, quitte prématurément ou reste bloqué environ trois secondes,
l’ancienne version recrée ses enfants. Le fichier sur disque reste inchangé.
Le maître attend une nouvelle modification pour réessayer.

**Limite de ce mode de développement** — L’initialisation précédant FastCGI
s’exécute deux fois en cas de succès. Éviter les effets de bord non répétables
pendant cette phase. Le contrôle ne couvre pas un échec propre au second
lancement ni un crash ultérieur du maître. `SIGHUP` renouvelle les enfants
sans remplacer le binaire.

#### Vérifier le rechargement

Depuis FastCgi/demo, les lanceurs dédiés compilent deux versions distinctes
et publient la seconde pendant une requête bloquée. Ils vérifient le maintien
du socket, la réponse d’une requête en attente, la continuité d’une session,
le rejet d’un fichier invalide et le retour à la première version. Un
exécutable de test écrit aussi un marqueur puis s’interrompt par SIGKILL.
Le test vérifie que la version précédente répond toujours et que le maître
ne relance pas le fichier défectueux en boucle.

```sh
WCL_PLATFORM=linux/amd64 sh tests/run.sh --watch-dev
WCL_PLATFORM=linux/arm64 sh tests/run.sh --watch-dev
python3 tests/native.py --watch-dev
```

### Cycle de vie du serveur FastCGI

Le maître maintient cinq enfants. Chaque enfant accepte une connexion
et quitte après son traitement. Le maître récupère les processus terminés
et remplace les enfants manquants tant que le service est actif.

Envoyer les signaux au **maître**. Dans la démonstration Docker, il s’agit
du processus principal du service `wcl`. Les commandes suivantes concernent
une image reconstruite avec le superviseur.

| Signal | Comportement |
|---|---|
| `SIGHUP` | Renouvelle les enfants en attente, sans fermer l’écoute. Les traitements acceptés continuent. Le maître et le binaire restent les mêmes. |
| `SIGTERM` ou `SIGINT` | Ferme l’écoute et retire les enfants disponibles. Les traitements acceptés disposent de cinq secondes au total pour finir. |
| Deuxième `SIGTERM` ou `SIGINT` pendant l’arrêt | Interrompt les enfants restants sans attendre le délai. Le maître les récupère puis quitte. |
| `SIGKILL` | Arrêt immédiat de la cible, sans nettoyage. Tuer uniquement le maître hors Docker peut laisser des enfants orphelins. |

Pour renouveler les enfants, utiliser `docker compose kill -s SIGHUP wcl`.
Pour un arrêt normal, utiliser `docker compose stop -t 10 wcl`. Le délai
Docker doit dépasser les cinq secondes du serveur. Pour interrompre
brutalement le conteneur, utiliser `docker compose kill -s SIGKILL wcl`.
Une interruption forcée peut couper une réponse ou une écriture en cours.
Deux signaux identiques envoyés avant traitement du premier peuvent être
regroupés par le système.

Le maître attend la sortie des enfants avant de quitter. Une sortie normale
du maître ne garantit pas la réussite de chaque réponse. Après une coupure
avant l’envoi des en-têtes, Nginx renvoie 502. Le délai ne s’applique pas au
renouvellement par SIGHUP. Sans `-watch-dev`, redémarrer le service pour charger un nouveau binaire.

Les lanceurs complets exécutent six contrôles supplémentaires en fin de suite
dans leurs environnements isolés. Ils vérifient le remplacement d’un enfant,
le renouvellement sous charge, la fin de réponse pendant un arrêt, l’arrêt
forcé par deuxième signal, l’expiration du délai et SIGINT à vide.
La commande ciblée `sh tests/run.sh --sessions` ne provoque pas ces arrêts.

## Déploiement Linux

Voir le [guide Apache, Nginx et systemd pour Debian](../deploy/debian/README.md) pour exporter le binaire et installer le service avec un socket Unix.
