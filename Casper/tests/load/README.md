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
