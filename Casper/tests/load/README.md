# Casper — mesures avant modification de la file d’écoute

Le serveur de référence est celui du commit `a451e42`. Le maître accepte
les connexions, les place dans `pending` et crée un enfant par requête
lorsqu’une place est disponible. La limite `-maxchild 5` fixe le nombre
d’enfants simultanés. Elle ne limite ni les connexions déjà acceptées
par le maître ni la file d’écoute du noyau.

## Reproduire les essais

Utiliser Docker avec BuildKit et une seule archive source
`FastCgi/demo/compiler/xlclaire-v3.8.1.tgz` comme dans le
[guide de compilation](../../../FastCgi/demo/README.md).
Depuis la racine du dépôt, exécuter les commandes séparément.

```sh
sh Casper/tests/load/run.sh arm64
sh Casper/tests/load/run.sh amd64
```

Le lanceur compile Casper avec CLAIRE 3.8.1 sur Debian 13, lance les
tests unitaires puis le banc dans un conteneur sans réseau externe.
Chaque ligne JSON décrit un palier. Le lanceur termine avec un code non
nul si une requête échoue, après avoir essayé les deux transports.
Les débordements signalés par Linux et les connexions lentes sont
comptabilisés séparément.

## Méthode

- Un maître par transport, socket Unix puis TCP sur la boucle locale.
  La colonne Send-Q de `ss` fournit la profondeur effective avant chaque série.
- Connexions bloquantes, comme dans [mod_wcl](../../../Wcl/cgi/mod_wcl.c).
  Le client envoie directement l’environnement CGI terminé par deux octets
  nuls et un corps POST. Il attend la fermeture du flux de réponse et vérifie
  le type de contenu et un identifiant renvoyé par le script WCL.
  Aucun frontal HTTP, aucune nouvelle tentative applicative.
- Départ synchronisé de 1, 8, 24, 50, 100 puis 200 clients. Chacun effectue
  respectivement 200, 25, 8, 4, 4 ou 4 appels successifs. Le pic mesure
  le chevauchement des appels côté client, connexion comprise.
- Délai de garde de 5 s pour la connexion puis pour les opérations d’E/S.
  Le p95 de connexion concerne les connexions établies. Le p95 total
  inclut la connexion et la lecture complète des réponses valides.
- `tcp_overflows` est la variation de `TcpExt.ListenOverflows` dans le
  conteneur. Plusieurs événements peuvent concerner une même connexion.
  Ce compteur ne mesure pas la file Unix.
- `fd_idle` et `fd_peak` comptent les descripteurs du maître avant le
  palier et au pic observé, par échantillonnage toutes les 5 ms environ.
  Le pic est un indicateur indirect de l’accumulation de connexions.
  La longueur de `pending` n’est pas instrumentée dans le serveur.

## Résultats de référence

Deux passages successifs sur chaque architecture avec Docker Desktop.
La file mesurée vaut **5** en Unix et en TCP. Tous les pics demandés ont été
atteints. Les 13 tests unitaires passent avant chaque série. Les
[48 relevés CSV](baseline.csv) incluent les latences et le débit par palier.
Les nombres ci-dessous regroupent les deux passages.

| Linux | Socket | Succès | Connexions ≥ 1 s | ListenOverflows | Pic FD maître |
|---|---|---:|---:|---:|---:|
| ARM64 | unix | 3984 | 0 | — | 204 |
| ARM64 | tcp | 3984 | 56 | 71 | 203 |
| x86_64 émulé | unix | 3984 | 0 | — | 207 |
| x86_64 émulé | tcp | 3984 | 80 | 106 | 198 |

En TCP, les premiers débordements apparaissent dès le palier de 24 clients.
Des connexions ont pris au moins une seconde malgré une réponse valide.
En Unix, le maître a ouvert plus de 200 descripteurs pendant les rafales,
puis les a libérés. Une file système plus profonde ne bornerait pas à elle
seule le nombre de connexions acceptées par Casper.

Un essai préliminaire fermait le côté écriture du client immédiatement
après envoi et a rencontré des réinitialisations TCP. Les deux passages
de référence suivent le comportement de mod_wcl et conservent le côté
écriture ouvert pendant la lecture. Le lien causal reste à établir.

## Comparer les profondeurs de la file système

```sh
sh Casper/tests/load/run.sh arm64 matrix
sh Casper/tests/load/run.sh amd64 matrix
```

Le mode `matrix` relance Casper pour chaque couple profondeur et transport.
Il passe successivement 5, 32, 100 et 256 à `-listen-queue-depth`, avec
les mêmes clients et les mêmes nombres de requêtes qu’auparavant.
Le mode sans argument supplémentaire omet cette option et attend 256.
La série à 5 du mode `matrix` reproduit le réglage historique.
Les deux modes contrôlent le rejet des valeurs invalides et vérifient
la profondeur réellement appliquée avec `ss` avant chaque série.

### Mesures après ajout de l’option

Deux passages sur Docker Desktop, chacun dans l’ordre ARM64 puis x86_64
émulé. Les [192 relevés](matrix.csv) comprennent 3 984 appels par ligne
du tableau ci-dessous. Les débordements sont des événements TCP.
Les deux dernières colonnes donnent les p95 de bout en bout à 200 clients
en millisecondes, pour chaque passage.

| Linux | Socket | File | Succès | Connexions ≥ 1 s | Débordements | p95 1 | p95 2 |
|---|---|---:|---:|---:|---:|---:|---:|
| arm64 | tcp | 5 | 3984 | 47 | 53 | 372.78 | 364.48 |
| arm64 | tcp | 32 | 3984 | 0 | 0 | 367.6 | 377.19 |
| arm64 | tcp | 100 | 3984 | 0 | 0 | 424.97 | 390.74 |
| arm64 | tcp | 256 | 3984 | 0 | 0 | 367.58 | 382.94 |
| arm64 | unix | 5 | 3984 | 0 | — | 364.85 | 382.77 |
| arm64 | unix | 32 | 3984 | 0 | — | 365.42 | 371.27 |
| arm64 | unix | 100 | 3984 | 0 | — | 448.4 | 383.96 |
| arm64 | unix | 256 | 3984 | 0 | — | 363.89 | 376.81 |
| amd64 | tcp | 5 | 3984 | 97 | 139 | 486.48 | 401.95 |
| amd64 | tcp | 32 | 3984 | 0 | 0 | 449.44 | 459.0 |
| amd64 | tcp | 100 | 3984 | 0 | 0 | 455.86 | 538.75 |
| amd64 | tcp | 256 | 3984 | 0 | 0 | 470.83 | 507.27 |
| amd64 | unix | 5 | 3984 | 0 | — | 446.65 | 463.18 |
| amd64 | unix | 32 | 3984 | 0 | — | 424.64 | 472.5 |
| amd64 | unix | 100 | 3984 | 0 | — | 451.6 | 454.78 |
| amd64 | unix | 256 | 3984 | 0 | — | 521.59 | 470.21 |

Les 63 744 réponses sont valides et tous les pics de concurrence ont été
atteints. À 5, Linux comptabilise 192 débordements TCP et 144 connexions
ont pris au moins une seconde. Les trois profondeurs supérieures éliminent
ces deux phénomènes sur les deux passages. Aucun avantage systématique
de 100 ou 256 sur 32 ne ressort des p95 à 200 clients.

La profondeur de 32 est la plus petite valeur testée sans débordement.
Le défaut de Casper était encore de 5 lors de cette comparaison. À 256, le maître peut
toujours atteindre 204 descripteurs sur ARM64 et 207 sur x86_64 en Unix.
Le dimensionnement de la liste applicative pending reste à étudier séparément.

### Validation du défaut de 256

Après recompilation, sans option explicite, `ss` indique 256 en Unix et
en TCP sur Linux ARM64 et x86_64 émulé. Les 13 tests unitaires et les
contrôles des valeurs invalides passent sur les deux architectures.

| Linux | Sans option | Matrice complète | Débordements TCP à 5 | Connexions ≥ 1 s à 5 |
|---|---:|---:|---:|---:|
| ARM64 | 3 984 / 3 984 | 15 936 / 15 936 | 49 | 36 |
| x86_64 | 3 984 / 3 984 | 15 936 / 15 936 | 47 | 44 |

Chaque série a atteint les pics de concurrence demandés. Aucun débordement
TCP ni aucune connexion d’au moins une seconde avec le nouveau défaut ou
les valeurs explicites 32, 100 et 256. Le contrôle à 5 reproduit les attentes
malgré le succès des requêtes. Le mode `load` de FastCgi confirme aussi
une profondeur de 256 et 1 728 succès par architecture.

## Instrumentation de pending

```sh
sh Casper/tests/load/run.sh arm64 pending
sh Casper/tests/load/run.sh amd64 pending
```

Le mode `pending` conserve la file noyau à 256 et cinq enfants. Pour chaque
transport et chaque palier, il mesure le script habituel puis répète la série
avec une pause de 20 ms dans le script WCL. La pause occupe un enfant sans
simuler du calcul. Chaque client ne garde qu’une requête en cours. Ces
rafales bornées ne reproduisent pas une arrivée continue à débit imposé.

Le maître écrit sur la sortie d’erreur avec `-trace-pending`. Le banc dirige
les journaux ordinaires vers `/dev/null` et lit les événements dans un fichier
temporaire. Le format est `CASPER_PENDING temps_ns variation profondeur enfants`.
L’horloge est monotone. Les horodatages encadrent le séjour dans la liste,
après acceptation et avant `fork()`. Ils excluent l’attente dans le noyau,
la création de l’enfant et le traitement WCL. Ces écritures synchrones et
la configuration des journaux peuvent modifier les temps mesurés.

Le banc associe les entrées et sorties dans l’ordre FIFO. Il vérifie la
profondeur observée à chaque transition, la monotonie des horodatages,
le nombre de sorties et le retour à zéro après chaque palier. Une file vide
en fin de palier signifie que toutes les connexions ont quitté `pending`.
Le client contrôle aussi les réponses. Le premier appel de validation est exclu.

| Mesure | Interprétation |
|---|---|
| `pending_peak` | Pic après insertion, même pour une connexion immédiatement prise en charge |
| `arrived_behind` | Arrivées avec au moins une connexion déjà en attente |
| `five_slots_at_arrival` | Arrivées avec cinq enfants enregistrés avant la collecte des processus terminés |
| `wait_median_ms`, `wait_p95_ms`, `wait_max_ms` | Médiane, p95 et maximum du temps en file, en millisecondes |
| `wait_ge_100ms` | Nombre d’attentes d’au moins 100 ms |
| `delay_ms` | Pause ajoutée dans le script, 0 ou 20 ms |

### Résultats avec cinq enfants et une écoute à 256

Les [96 relevés CSV](pending.csv) couvrent deux passages successifs sur
Linux ARM64 et x86_64 émulé sous Docker Desktop. Chaque plage ci-dessous
présente le minimum et le maximum des huit scénarios correspondants
(deux passages, deux transports et deux architectures). Les p95 sont
calculés séparément pour chaque scénario.

| Clients | Pic sans pause | p95 en file (ms) | Pic avec pause | p95 en file avec pause (ms) |
|---:|---:|---:|---:|---:|
| 1 | 1 | 0.02–0.1 | 1 | 0.03–0.05 |
| 8 | 8 | 1.65–27.45 | 8 | 40.78–52.31 |
| 24 | 23–24 | 27.32–61.54 | 23–24 | 140.04–171.23 |
| 50 | 49–50 | 95.07–161.67 | 50 | 307.78–367.31 |
| 100 | 99–100 | 219.88–248.49 | 99–100 | 633.67–743.24 |
| 200 | 199–200 | 447.17–621.89 | 199–200 | 1278.87–1510.11 |

Les 31 872 réponses sont valides et tous les pics clients ont été atteints.
La reconstruction retrouve les longueurs enregistrées et une file vide
en fin de chaque palier. Aucun débordement TCP. Sans traçage, les 7 968
appels du contrôle par défaut ont aussi réussi.

À 200 clients, 6 352 arrivées sur 6 400 trouvent une connexion devant elles
dans chacun des deux profils. Sans pause, 5 986 appels attendent au moins
100 ms. Avec la pause, ce nombre atteint 6 265. Les pics de descripteurs du
maître vont de 203 à 208. Les cinq places limitent le traitement simultané
mais le maître continue d’accepter les connexions. Les enfants enregistrés
peuvent déjà avoir répondu et attendre leur collecte. Le pic instantané
peut donc dépasser 200 moins 5.

La durée du traitement change beaucoup plus le temps en file que le pic de
longueur. La série à 200 clients se limite elle-même à 200 appels en cours.
Elle ne permet pas de déduire une capacité maximale ni une limite adaptée
à une arrivée continue. Les p95 de bout en bout et en file sont proches
à forte charge, mais ne concernent pas forcément les mêmes requêtes.

Dans [la boucle du maître](../../source/main.cl), la vérification des enfants
et la distribution suivent `some_connection`, qui appelle `select?(10)`.
En l’absence de nouvelle connexion, cette étape peut retarder la collecte.
Les mesures ne séparent pas ce délai du temps pendant lequel les enfants
travaillent. Lors de cette campagne, seul le temps des enfants déjà lancés était
limité. La file applicative était encore sans limite ni expiration.

## Ordonnancement du maître

Depuis la racine du dépôt, exécuter les architectures successivement.

```sh
sh Casper/tests/load/run.sh arm64 schedule
sh Casper/tests/load/run.sh amd64 schedule
```

Le mode `schedule` reprend les charges de `pending`. La cible Docker
`casper-schedule-builder` construit un exécutable distinct, `casper-probe`.
Le [script de préparation](instrument.sh) ajoute les [sondes](schedule.h)
uniquement aux copies de Casper et WCL dans cette étape de construction.
Le serveur standard ne contient pas ces sondes. Le délai de 10 ms,
l’ordre des opérations et la limite de cinq enfants sont conservés.

### Ordre des opérations

À chaque tour, le maître surveille le socket d’écoute avec `select?(10)`,
même si des connexions attendent déjà dans `pending`. Il accepte au plus
une connexion, récupère les enfants terminés avec `waitpid` sans blocage,
puis lance les requêtes en tête de file tant qu’il reste des places.
Une fin de traitement ne rend pas le socket d’écoute lisible. En l’absence
de nouvelle connexion, le maître peut donc attendre la fin du délai avant
de libérer une place. La durée observée peut dépasser les 10 ms demandées
en fonction de l’ordonnancement du système.

### Lire les mesures

Les horodatages utilisent la même horloge monotone dans le maître et
les enfants. [L’analyseur](schedule.py) associe chaque fin de traitement
WCL à une collecte par PID, attend les dernières collectes de chaque
palier et vérifie les transitions et la profondeur de la file.

- `select_calls` compte les appels commencés avec une file non vide.
  `select_ms` additionne leur durée réelle. `no_ready` compte les retours
  sans socket prêt, y compris les éventuels échecs de sélection.
  `no_ready_p95_ms` est le p95 de leur durée.
- `waitable_before` compte les appels précédés d’un constat positif par
  `waitid(WNOHANG | WNOWAIT | WEXITED)`. Au moins un enfant était déjà
  récupérable. La sonde laisse son statut à Casper. `waitable_select_ms`
  additionne la durée de ces appels.
- `quiet_with_finish` compte les sélections sans socket prêt pendant lesquelles
  au moins un enfant a atteint la fin de WCL. Pour chacune, on mesure le
  temps entre la première fin et le retour de la sélection. `tail_ms`
  additionne ces durées une seule fois par sélection et `tail_p95_ms`
  donne leur p95. Ces durées peuvent recouper `waitable_select_ms`.
- `finish_reap_p95_ms` mesure sur tous les enfants le p95 du délai entre
  la dernière sonde avant `exit(0)` dans WCL et la collecte dans Casper.
  Il comprend le temps de terminaison et l’ordonnancement des processus.
- `queue_ms` cumule les séjours des connexions dans la file. `overlap_ms`
  additionne chaque durée de sélection multipliée par la profondeur de
  la file pendant cet appel. `overlap_pct` rapporte cette somme à
  `queue_ms`. Dix connexions qui attendent pendant 10 ms représentent
  100 ms cumulées. Le recouvrement inclut le travail utile des enfants.

Les appels de mesure et les écritures de traces ont un coût. Le marqueur
de fin WCL précède la sortie effective du processus. Ces mesures décrivent
le fonctionnement actuel et ne prédisent pas le gain d’un autre délai.

### Mesures de référence sur Linux

Les [96 relevés CSV](schedule.csv) couvrent deux passages successifs
par architecture, chacun avec les deux transports, les deux profils WCL et
les six paliers habituels. Le serveur conserve cinq enfants et une file
d’écoute de 256. Chaque ligne du tableau regroupe quatre séries à 200
clients (800 requêtes chacune). Les pourcentages utilisent le rapport
des sommes. Les plages donnent les p95 minimum et maximum des quatre séries.

| Linux | Pause WCL | Part du séjour en sélection | Retours sans socket prêt | Dont avec fin WCL | p95 restant (ms) | p95 fin → collecte (ms) |
|---|---:|---:|---:|---:|---:|---:|
| ARM64 | 0 ms | 89.9 % | 586 | 158 | 11.1–12.2 | 11.5–11.9 |
| ARM64 | 20 ms | 95.0 % | 1052 | 372 | 10.1–10.6 | 12.0–12.7 |
| x86_64 émulé | 0 ms | 87.8 % | 161 | 160 | 6.2–6.7 | 5.9–6.3 |
| x86_64 émulé | 20 ms | 94.0 % | 1497 | 519 | 10.2–10.6 | 11.8–12.7 |

Les 31 872 réponses sont valides. Chaque enfant a été associé à sa collecte.
À un seul client, aucun appel de sélection avec une file non vide n’a été
observé. Sur les autres paliers, le maître a lancé 35 409 sélections avec
des connexions en attente. Un enfant était déjà récupérable à 729 reprises.
Ces 729 sélections ont duré 946 ms au total. Certaines ont rendu la main
immédiatement.

Sur 7 231 sélections sans socket prêt, 2 300 contiennent au moins une fin
de traitement WCL. Le temps restant après la première fin de chaque
sélection totalise 14,92 s sur les quatre campagnes, dont 7,63 s à 200
clients. À ce palier, les p95 de durée des sélections sans socket prêt
vont de 10,6 à 11,8 ms. Le délai demandé n’est pas une borne stricte sur
la durée observée.

Le maître peut donc différer une collecte et la redistribution des places
alors que des connexions attendent. Vérifier les enfants avant la sélection
ne couvrirait que les fins déjà survenues. Une expérience ultérieure devrait
aussi mesurer le réveil du maître lorsqu’un enfant termine en cours de
sélection, en surveillant le coût CPU et le comportement à vide. Aucun
autre délai ni mécanisme de réveil n’a été testé ici.

## Limitation et expiration de pending

```sh
sh Casper/tests/load/run.sh arm64 limits
sh Casper/tests/load/run.sh amd64 limits
```

La capacité initiale de 256 laisse une marge au-dessus du pic de 200
connexions observé. Le délai de 5 000 ms dépasse les p95 de la campagne
précédente. Ces réglages sont à adapter au budget de descripteurs et aux
délais du frontal. Ils sont indépendants du backlog et de la durée maximale
d’exécution d’un enfant. La boucle conserve son ordre et `select?(10)`.

Sur socket Unix puis TCP, le client réserve l’unique enfant en différant
l’envoi de son environnement CGI. Avec `-max-pending 2`, deux connexions
attendent et les 25 suivantes doivent recevoir un statut CGI 503. Le test
contrôle les descripteurs du maître, l’ordre de traitement et la reprise.
Avec `-pending-timeout 150`, il vérifie l’expiration sans libérer l’enfant,
en fonctionnement normal puis pendant les arrêts par SIGTERM et SIGHUP.
La fenêtre de mesure côté client va de 145 ms à moins d’une seconde pour
tolérer la granularité de l’horloge et l’ordonnancement. Douze cas vérifient
le rejet des arguments absents ou invalides.

Une expiration produit une sortie de file (-1) puis `CASPER_REJECT timeout`.
Un refus immédiat produit uniquement `CASPER_REJECT full`. Un retour à zéro
de la profondeur ne garantit donc pas que chaque requête a été traitée.

### Validation sous Docker Linux

Les trois passages de `limits` par architecture ont réussi. Les campagnes
`default` et `pending` utilisent les réglages par défaut sur Unix et TCP,
avec jusqu’à 200 clients. Le pic et le maximum proviennent de `pending`.

| Architecture | Succès default | Succès pending | Pic | Attente maximale |
|---|---:|---:|---:|---:|
| ARM64 | 3 984 / 3 984 | 7 968 / 7 968 | 200 | 1 294 ms |
| x86_64 | 3 984 / 3 984 | 7 968 / 7 968 | 200 | 1 458 ms |

Certaines exécutions se sont chevauchées sur le même hôte. Ces chiffres
servent à vérifier le fonctionnement, sans comparer les performances.

## Surcharge au-delà de 256 clients

```sh
sh Casper/tests/load/run.sh arm64 overload
sh Casper/tests/load/run.sh amd64 overload
```

Le banc lance une coroutine et un socket non bloquant par client, en une
rafale sans renouvellement par palier. Chaque POST appelle `slow.wcl`
(attente de 20 ms). Casper conserve cinq enfants, un backlog de 256,
256 places dans `pending` et un délai de 5 s. Le même maître sert les trois
rafales de chaque transport. Une sonde après chaque rafale vérifie la reprise.
Les sondes sont exclues des totaux.

Les [12 relevés Linux sous Docker](overload.csv) donnent les mêmes nombres
de réponses par palier sur les deux architectures et les deux transports.

| Clients lancés | POST traités | Refus CGI 503 | Pic côté client Unix ARM64 / x86_64 | Pic TCP ARM64 / x86_64 |
|---:|---:|---:|---:|---:|
| 320 | 261 | 59 | 319 / 320 | 262 / 262 |
| 512 | 261 | 251 | 511 / 508 | 262 / 262 |
| 768 | 261 | 507 | 754 / 760 | 262 / 262 |

Le pic compte les clients en phase de lecture, y compris après une écriture
interrompue. Des réponses peuvent déjà être disponibles côté noyau.
En TCP, les refus sont lus pendant que d’autres connexions s’établissent.
Ces mesures ne démontrent donc pas 768 connexions TCP simultanément établies.

Sur 6 400 POST, 3 132 ont reçu le contenu attendu et 3 268 un 503.
La file a atteint 256 puis est revenue à zéro à chaque palier, sans expiration
ni débordement TCP enregistré. Les 12 sondes ont réussi. Après chaque sonde,
le maître avait 4 descripteurs sur ARM64 et 7 sur x86_64. Le total de 261
correspond aux cinq enfants et aux 256 places en attente pendant ces rafales.
Il peut augmenter si des enfants terminent avant la fin des arrivées.

Sur Unix, Casper peut fermer le socket avant l’écriture du POST. Un premier
passage qui abandonnait à EPIPE a manqué quatre réponses par architecture.
Le banc conserve désormais le socket pour lire la réponse sans réémettre
le POST. Lors du second passage, les douze EPIPE (six par architecture)
ont tous été suivis d’un 503 lisible. Le test exige que chaque refus du
maître corresponde à un 503 lu. Cette observation en accès direct ne garantit
pas que le frontal relaie ce statut après une erreur d’écriture.

## Transmission du 503 de Casper par Apache et mod_wcl

```sh
sh Casper/tests/load/run.sh arm64 apache
sh Casper/tests/load/run.sh amd64 apache
```

La cible Docker `casper-apache` compile [mod_wcl.c](../../../Wcl/cgi/mod_wcl.c)
avec `apxs`. Le client envoie des POST HTTP à Apache sur 127.0.0.1:8080
dans un conteneur sans réseau externe. Apache communique avec Casper par
socket Unix puis par TCP. Casper est lancé séparément. Le test utilise
Apache en mode `-X` avec le MPM event, sans proxy FastCGI.

Le premier passage utilise le module du dépôt. Le second recompile une
copie temporaire qui journalise les échecs de `send()` dans `casper_send`
en préservant errno. Chaque requête HTTP est terminée avant la suivante
pour rapprocher la trace de Casper, le journal Apache et le statut reçu.
L’instrumentation peut modifier la répartition des erreurs.

Pour provoquer la saturation sans dépendre de centaines de threads Apache,
le banc occupe le seul enfant avec une connexion directe. La file accepte
une connexion pendant 800 ms. Trois situations sont vérifiées par transport.

1. Un POST complet attend en file puis expire. Apache doit transmettre le 503.
2. Le client transmet les en-têtes HTTP et attend l’expiration signalée par
   Casper avant d’envoyer les trois octets du corps. Le module instrumenté
   doit observer EPIPE et le client doit recevoir le 503.
3. Une deuxième connexion directe remplit la file. Casper doit tracer
   30 refus immédiats pour 30 POST. Chaque réponse doit avoir le statut
   503, un corps vide et le type `text/plain`. Le passage instrumenté doit
   relever au moins un EPIPE. Une sonde HTTP vérifie ensuite le retour au
   service normal après libération de l’enfant.

Le mode `apache` est désormais strict. Le diagnostic initial du commit
`98142d4` acceptait aussi les 500 signalant un échec d’envoi de l’environnement.

### Comportement avant correction

- Dans `casper_send`, seul EINTR provoque un nouvel essai. Si l’envoi
  d’une variable CGI ou du dernier octet nul échoue, `process_casper`
  ferme le socket et appelle `casper_error`. La réponse de Casper est
  abandonnée avant l’analyse des en-têtes. Le client reçoit un HTTP 500.
- Une erreur d’écriture du corps active `child_stopped_reading`.
  Apache termine la lecture du POST puis appelle
  `ap_scan_script_header_err_core`. Un en-tête CGI valide portant
  `Status: 503 Service Unavailable` peut donc être relayé.
- Le moment de la fermeture explique la variabilité des refus immédiats.
  La taille réduite de la file sert à reproduire ce chemin de code.
  Ces proportions ne prédisent pas le taux de 500 en production.

### Résultats avant correction sous Linux avec Apache 2.4.72 (Debian)

Chaque ligne regroupe 30 refus immédiats par version du module.
Les colonnes EPIPE et 500 instrumenté concernent le second passage.

| Architecture | Socket | 500 original | 503 original | EPIPE instrumenté | 500 instrumenté | 503 instrumenté |
|---|---|---:|---:|---:|---:|---:|
| ARM64 | Unix | 30 | 0 | 29 | 29 | 1 |
| ARM64 | TCP | 29 | 1 | 28 | 28 | 2 |
| x86_64 | Unix | 29 | 1 | 29 | 29 | 1 |
| x86_64 | TCP | 22 | 8 | 28 | 28 | 2 |

Sur 120 refus immédiats avec le module d’origine, 110 sont devenus des
HTTP 500 et 10 ont conservé le 503. Les 16 expirations des deux passages
ont toutes donné un HTTP 503. Lors des quatre POST différés instrumentés,
un EPIPE a été relevé à chaque fois. Les huit sondes de reprise ont réussi.

### Correction et contrôles après EPIPE

Le rappel qui écrit les variables CGI mémorise immédiatement l’erreur
de `send()`. Si l’environnement ou son terminateur échoue avec EPIPE ou
ECONNRESET, `mod_wcl` vérifie les octets déjà disponibles avant de fermer
le socket. La lecture utilise `MSG_DONTWAIT` et s’arrête dès que le message
de refus de Casper est complet ou que la lecture ne progresse plus.

Seule la réponse exacte envoyée par `reject_pending` dans
[main.cl](../../source/main.cl) déclenche alors le statut HTTP 503 avec
un corps vide. Le module ne rejoue pas le POST. Si le message manque,
est incomplet ou différent, ou si MSG_DONTWAIT est indisponible, le module
conserve l’erreur 500. Un changement du format de refus dans Casper doit
donc être vérifié avec ce test. Le chemin de lecture normal du corps du POST
et des en-têtes CGI reste inchangé.

Le test [refusal.c](refusal.c) crée un couple de sockets Unix et provoque
un vrai EPIPE sans fermer le sens retour. Il vérifie quatre cas avec la
fonction de production, sous une limite globale de trois secondes pour
détecter une lecture bloquante. Seul le message complet est accepté.
Les trois autres cas sont l’absence de données, un en-tête tronqué et
un statut différent.

### Résultats après correction sous Apache 2.4.72

Quatre exécutions du mode `apache` par architecture, chacune avec le module
normal et sa copie instrumentée, sur Unix et TCP. Le tableau compte les
statuts lus par le client HTTP. Les sondes de reprise attendent un HTTP 200.

| Linux | Refus immédiats en 503 | Expirations en 503 | HTTP 500 | Reprises réussies |
|---|---:|---:|---:|---:|
| ARM64 | 480 / 480 | 32 / 32 | 0 | 16 / 16 |
| x86_64 | 480 / 480 | 32 / 32 | 0 | 16 / 16 |

Le module non instrumenté représente la moitié des requêtes de chaque
ligne. Les copies instrumentées ont signalé 246 EPIPE sur ARM64 et 220 sur
x86_64, POST différés compris. Les quatre contrôles de lecture sur sockets
Unix ont réussi à chaque passage. Ces résultats portent sur le format de
refus actuel de Casper et sur la configuration locale décrite ci-dessus.
