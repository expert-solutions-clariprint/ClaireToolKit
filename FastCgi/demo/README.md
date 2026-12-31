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
par Docker. Il reprend les vérifications de `test.sh`, puis exécute onze tests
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

### Anomalie reproduite sur CLAIRE 3.8.1 sous Linux amd64

Le test strict `test_shared_session_updates` échoue. Après une première
visite à 1, cinq requêtes lisent 1 et renvoient toutes 2. La visite suivante
renvoie 3 au lieu de 7. Le test conserve le résultat attendu et le lanceur
renvoie un code non nul tant que cette perte de mises à jour persiste.

Dans `Wcl/source/session.cl`, `session_start` ferme le fichier après lecture.
`session_save` le rouvre en écriture avant de prendre le verrou. Les verrous
ne couvrent donc pas toute la séquence de lecture, modification et sauvegarde
du compteur dans ce scénario. La correction reste à valider séparément.

### Diagnostic des sessions concurrentes

La [note sur les verrous WCL](sessions.md) détaille les mesures et les
critères de correction. Pour imposer un ordre entre les requêtes dans
une pile éphémère, exécuter `sh tests/run.sh --sessions`. Cette commande
affiche les observations sans remplacer la suite stricte.
