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
