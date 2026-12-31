# Phase 3 — mesurer la recherche et la propagation

Depuis le répertoire choco, avec Python 3.9 ou plus récent et CLAIRE dans le PATH,
reconstruire la bibliothèque pour la plateforme visée. Le champ ajouté à
PropagationEngine modifie la disposition des objets C++. Recompiler aussi
les modules natifs dépendants avant de les utiliser avec cette version.

```sh
claire -s 6 6 -qonerror -os 3 -cls
python3 benchmarks/run.py --native Darwin-arm-g++21.0.0/choco.so --runs 7 > native.csv
python3 benchmarks/run.py --runs 3 > source.csv
```

Sous Linux, remplacer le chemin par celui de la bibliothèque produite.
Pour une vérification courte, ajouter `--cases queens8 cutting --runs 1`
en remplaçant le nombre de répétitions précédent. Le programme utilise
les interfaces POSIX de macOS et Linux et la bibliothèque standard Python.

## Instrumenter un problème

```claire
let p := queensProblem(8), stats := startPropagationStats(p) in
   (solve(p,true),
    stopPropagationStats(p),
    tuple(getNbSol(p.globalSearchSolver),stats.instantiationEvents,
          stats.contradictions))
```

Cet exemple utilise la fabrique de [tests/regression.cl](../tests/regression.cl).
Chaque appel à startPropagationStats démarre un nouveau relevé local au
problème. Le relevé précédent reste consultable. stopPropagationStats détache
le relevé. Les compteurs sont désactivés à la création du problème et
cumulent aussi les branches annulées par retour arrière.

## Protocole et colonnes CSV

Chaque cas utilise un processus CLAIRE neuf, la stratégie par défaut et les
mêmes fabriques que la suite de régression. Le lanceur écarte une paire de
préchauffage par cas puis alterne l’ordre des modes. Chaque paire comprend
une exécution sans compteurs de propagation (stats = 0) et une avec (stats = 1).
La comparaison mesure le coût d’activation dans le même moteur. Elle ne
mesure pas le coût des vérifications ajoutées au moteur désactivé.

- **result** donne le nombre de solutions des reines ou du carré magique,
  ou le minimum de rouleaux de la découpe. **solutions** compte les solutions
  enregistrées par le solveur, y compris les améliorations en optimisation.
- **nodes**, **backtracks** et **solver_ms** reprennent les totaux des limites
  NodeLimit, BacktrackLimit et TimeLimit. Les retours correspondent aux appels
  à endTreeNode. Le chronomètre CLAIRE inclut la propagation initiale et
  exclut la construction du modèle. La résolution est la milliseconde.
- **bounds**, **removals**, **instantiations** et **constraints** comptent les
  événements extraits des quatre types de files. Un événement peut regrouper
  plusieurs suppressions ou réveiller plusieurs contraintes. **contradictions**
  compte les passages par raiseContradiction du moteur, y compris les fins
  de branche normales signalées ainsi. Ces cinq champs restent vides sans mesure.
- **wall_ms** couvre le processus complet, chargement, modèle et sortie inclus.
  **rss_kib** donne son pic de mémoire résidente en Kio selon wait4. Il ne
  mesure pas la mémoire attribuable au seul solveur.

Le lanceur vérifie les cinq références, les nombres de solutions, les nœuds
et les retours arrière entre répétitions et modes. Il vérifie la stabilité
des compteurs activés. Un écart donne un code non nul. Aucun seuil de temps
ne s’applique. Comparer les médianes sur une même machine et une même version
de CLAIRE avant de conclure à une régression.

## Propagation initiale — diagnostic et correction

Le [cas minimal](queue-probe.cl) ne dépend pas de l’instrumentation.
Il pose x = 1 et y = 2 sur deux domaines [1, 3]. Les quatre premières valeurs
indiquent les contraintes posées, les réveils en attente puis les cardinalités
après propagation. Les deux dernières indiquent la faisabilité et le nombre
de solutions après recherche exhaustive.

```sh
claire -qonerror -f init.cl -eval 'begin(choco)' -f benchmarks/queue-probe.cl -print '(queueProbe())' -q
claire -qonerror -dynload "$PWD"/Darwin*/choco.so -eval 'begin(choco)' -f benchmarks/queue-probe.cl -print '(queueProbe())' -q
```

Avant correction (1fe0e93), sur macOS ARM64 avec CLAIRE 3.8.1, le mode
source renvoyait (2, 1, 3, 1, true, 1) et le mode natif (2, 2, 1, 1, true, 1).
La recherche complète masquait la perte du premier réveil.

Dans [addRight](../source/chocutils.cl#L379), la deuxième insertion devait
remplacer le tableau de taille 1 par un tableau de taille 2. Le lecteur
interprété passait par la méthode update de CLAIRE (meta/method.cl), qui
conditionne l’écriture à la différence entre les deux valeurs. Dans ce cas,
les deux tableaux comparaient égaux malgré leurs tailles et premiers éléments
différents. Les deux événements recevaient alors l’indice 1. Le second
écrasait le premier. Cette anomalie existait déjà avant l’instrumentation.

Choco prépare désormais le nouveau tableau complet et l’installe avec
`put(objs,b,expanded)` avant d’enregistrer le nouvel indice. Le changement
reste local au stockage de BipartiteSet. Le noyau CLAIRE est inchangé.

Après correction, les deux modes renvoient (2, 2, 1, 1, true, 1). Sur macOS,
les cinq modèles donnent les mêmes compteurs dans les deux modes, hors
durées. Les huit reines produisent 57 réveils sur les quatre environnements.
Les CSV ci-dessous conservent les mesures historiques avant correction.

## Première campagne — moteur instrumenté à partir de 0eef4df

Les 240 mesures conservées couvrent cinq instances, avec sept répétitions
par mode et par cible native et trois par mode en interprété. Les 40 passages
de préchauffage sont exclus. Chaque cellule donne les médianes CLAIRE en ms,
compteurs désactivés puis activés. Les en-têtes ouvrent les relevés bruts.

| Cas | [macOS sources](results/macos-source.csv) | [macOS ARM64](results/macos-arm64.csv) | [Debian ARM64](results/debian-arm64.csv) | [Debian x86_64](results/debian-amd64.csv) |
| --- | ---: | ---: | ---: | ---: |
| 8 reines | 320 / 325 | 5 / 5 | 5 / 5 | 9 / 9 |
| 9 reines | 1 426 / 1 441 | 20 / 20 | 19 / 19 | 28 / 30 |
| 10 reines | 5 716 / 5 861 | 81 / 81 | 78 / 77 | 103 / 104 |
| Carré magique | 55 / 54 | 1 / 1 | 1 / 1 | 5 / 5 |
| Découpe | 3 / 3 | 0 / 0 | 0 / 0 | 3 / 3 |

Le Mac ARM64 utilise CLAIRE 3.8.1. Les conteneurs Docker utilisent CLAIRE
3.7.8, Debian 12 ARM64 et Debian 13 x86_64 sous émulation. Ces différences
empêchent d’attribuer les écarts à la seule architecture. Les écarts de
l’ordre de la milliseconde ne permettent pas de conclure à un gain.
Un zéro indique une durée sous la résolution utile du chronomètre.

| Cas | Résultat | Nœuds | Retours | Événements natifs | Contradictions |
| --- | ---: | ---: | ---: | ---: | ---: |
| 8 reines | 92 | 281 | 521 | 3 483 | 430 |
| 9 reines | 352 | 1 100 | 2 042 | 13 349 | 1 691 |
| 10 reines | 724 | 4 361 | 7 700 | 49 363 | 6 977 |
| Carré magique | 8 | 24 | 52 | 654 | 45 |
| Découpe | 4 rouleaux | 2 | 5 | 43 | 2 |

Sur les dix reines, les trois moteurs natifs traitent 19 766 instanciations,
15 696 changements de bornes, 13 810 retraits et 91 réveils de contraintes.
Lors de cette première campagne, le mode source ne traitait qu’un réveil. Les autres compteurs concordent.
La médiane du pic résident du processus avec compteurs est de 10 032 Kio
en natif sur Mac et de 24 800 Kio en mode source.

Pour la prochaine comparaison, privilégier les dix reines pour la durée et
les cinq modèles pour les compteurs déterministes. Augmenter la taille du
problème de découpe avant d’interpréter son temps.
