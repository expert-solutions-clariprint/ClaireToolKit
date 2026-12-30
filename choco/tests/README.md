# Non-régression de Choco

Depuis le répertoire choco, exécuter `./tests/run.sh` avec `claire` dans le PATH.
Depuis la racine de ClaireToolKit, utiliser `./choco/tests/run.sh`.

Par défaut, le lanceur charge les sources via init.cl dans un processus neuf par cas.
Il compare la sortie de `-print` à la référence, poursuit après un échec et
renvoie un code non nul si un cas échoue. Une modification du format
d’affichage des tuples peut donc aussi déclencher un échec.

| Modèle | Référence |
| --- | --- |
| Trois entiers distincts | 6 permutations sur trois valeurs, aucune sur deux |
| Minimum avec et sans redémarrage | x + y ≥ 9 et y ≤ 4 donnent x ≥ 5, atteint avec y = 4 |
| Propagation sur intervalle | Avant recherche, x passe de [1, 10] à [5, 10] |
| Domaine énuméré | Après retrait de 3 dans {1, 3, 8}, il reste deux solutions, 1 et 8 |
| N reines | 0, 2 et 92 placements pour N = 3, 4 et 8, sans réduction par symétrie |
| Sac à dos binaire | Pour une capacité de 5, les objets de poids 2 et 3 rapportent 9 ensemble. Celui de poids 4 rapporte 6 et doit rester seul. |

## Deuxième série

| Modèle | Référence |
| --- | --- |
| Sudoku 4 × 4 | Grille complète 1234 / 3412 / 2143 / 4321, blocs de 2 × 2 |
| Carré magique 3 × 3 | 8 orientations du carré normal de somme 15 |
| Cycle à cinq sommets | 0 coloration avec deux couleurs, 30 avec trois, selon (k − 1)⁵ − (k − 1) |
| Affectation de trois tâches | Les six permutations coûtent 6, 11, 5, 9, 7 et 6. Minimum 5 |
| Découpe | 34 unités requises imposent au moins quatre rouleaux de 10. Trois motifs 6 + 4 et un motif 4 suffisent |
| Ensemble | Imposer 1 et exclure 2 borne la taille à 2. Fixer la taille à 2 force alors 3 |
| Retour arrière | Après annulation de x = 2, y retrouve 2 et les six couples distincts sont accessibles |
| Isolation | Deux problèmes dans un même processus, avec changement explicite du problème actif. La propagation du premier laisse le second intact. On obtient deux puis trois solutions |

## Implication booléenne et comptage

Pour x et y binaires, x = 1 implique y = 1. Les quatre tests individuels
rejettent uniquement (1, 0). La recherche par affectation compte trois solutions.
La stratégie par défaut en compte également trois depuis la correction du
recouvrement en (0, 1). Voir SettleBinDisjunction dans source/search.cl, ligne 600.

## Troisième série — multiplicité des solutions

Chaque formule de `logic.cl` est énumérée deux fois, par affectation seule
puis avec la stratégie par défaut. Le test vérifie la faisabilité, le nombre
annoncé par getNbSol et la fréquence de chaque affectation enregistrée.
Les fréquences suivent l’ordre binaire des variables créées (00, 01, 10, 11
pour x et y). L’ordre de visite des feuilles est sans effet. Le stockage
est limité à 32 solutions pour un maximum observé de 16.

Chaque table de vérité de référence attend une occurrence par affectation
valide et zéro pour les autres. Les deux stratégies respectent les 13 tables.
Le tableau décrit les six écarts de la stratégie par défaut avant correction (f726687).

| Formule | Couples ou suites distincts | Ancien total | Multiplicités anormales |
| --- | ---: | ---: | --- |
| x ⇒ y | 3 | 4 | 01 deux fois |
| y ⇒ x | 3 | 4 | 10 deux fois |
| x ou y | 3 | 4 | 11 deux fois |
| x ou x, y libre | 2 | 4 | 10 et 11 deux fois |
| (x ⇒ y) et (y ⇒ z) | 4 | 6 | 001 et 011 deux fois |
| (x ou y) et (z ou w) | 9 | 16 | 0111, 1011, 1101, 1110 deux fois et 1111 quatre fois |

La conjonction, l’équivalence, le ou exclusif, la contradiction, la tautologie,
les implications réciproques et la formule (x et y) ou non x donnent les
fréquences attendues avec les deux stratégies. Cette dernière formule est
logiquement équivalente à x ⇒ y, mais ses branches sont disjointes.

La stratégie par défaut sélectionne les disjonctions binaires de premier
niveau (source/chocapi.cl, lignes 386 à 399). Pour A ou B, la première branche
impose A. La seconde impose B et rejette toute affectation qui rend A vrai.
La recherche exhaustive restaure l’état précédant les décisions avant
de réappliquer une solution enregistrée.

Le lanceur est désormais strict par défaut. Les 51 contrôles des trois premières séries doivent réussir,
y compris le comptage de x ⇒ y et les 26 histogrammes. La commande
`STRICT=1 ./tests/run.sh` reste utilisable.

Les autres modèles de la suite ne comparent pas systématiquement les
affectations une à une. Le test d’isolation est séquentiel.

## Quatrième série — Occurrence

Les 25 cas de [occurrence.cl](occurrence.cl) portent la suite à 76 contrôles.
Dans les deux premières familles de tests, on compte les valeurs 1 parmi deux variables
binaires. Le premier argument de chaque modèle indique la relation. Le deuxième
sélectionne une borne entière (false) ou une variable entière (true).

### Satisfaction sur une affectation complète

Les 18 appels à `occurrenceCheck` comparent `askIfEntailed` et
`testIfSatisfied` à la même table de vérité. La borne vaut 1, soit directement,
soit après fixation d’une variable de domaine [0, 2]. Le troisième argument
indique le nombre de 1. La contrainte est construite sans être postée afin
qu’une affectation invalide puisse être évaluée sans contradiction préalable.

| Relation | Zéro fois | Une fois | Deux fois |
| --- | --- | --- | --- |
| == 1 | faux | vrai | faux |
| >= 1 | faux | vrai | vrai |
| <= 1 | vrai | vrai | faux |

### Énumération après ajout de la contrainte

Les six appels à `occurrenceSearch` laissent les variables libres. Les quatre
couples 00, 01, 10 et 11 contiennent respectivement 0, 1, 1 et 2 occurrences.
Avec une borne variable, chaque valeur admissible de la borne compte comme
une affectation distincte.

| Relation | Borne fixe 1 | Borne libre dans [0, 2] |
| --- | ---: | ---: |
| == | 2 | 4 |
| >= | 3 | 8 |
| <= | 3 | 8 |

### Comptage des conflits

Dans `occurrenceConflicts()`, la seule variable est fixée à 1 et doit contenir
exactement une occurrence de 1. Après propagation, `eraseAssignment` recalcule
les conflits en conservant cette affectation imposée. Le résultat attendu
est `tuple(true, 0)` pour la contrainte satisfaite et zéro conflit.

### État avant correction avec le moteur du commit 5facb1c

Les modes interprété et natif macOS ARM64 donnent 65 réussites et 11 échecs.
Les 51 contrôles antérieurs et les six énumérations passent. Sur les 18 cas
directs, `askIfEntailed` respecte la table et `testIfSatisfied` renvoie
toujours faux. Les dix cas valides échouent donc, deux pour l’égalité et
quatre par inégalité. Le dernier échec est le conflit injustifié signalé par
`occurrenceConflicts()`, qui renvoie `tuple(true, 1)`.

### Après correction

Les 76 contrôles passent en mode interprété et en mode natif macOS ARM64.
`testIfSatisfied` compare le nombre de correspondances à la valeur actuelle
du compteur en appliquant les bornes actives. L’égalité utilise les deux
bornes. Le test de comptage des conflits renvoie `tuple(true, 0)`.

## Validation native du moteur

Depuis le répertoire choco, compiler la bibliothèque locale puis indiquer
son chemin au lanceur. Exemple validé sur macOS ARM64 avec CLAIRE installé
sur la machine de développement.

```sh
claire -s 6 6 -qonerror -os 3 -cls &&
  STRICT=1 ./tests/run.sh --native Darwin-arm-g++21.0.0/choco.so
```

Adapter le répertoire au nom indiqué par l’éditeur de liens. Le lanceur
utilise `-dynload` sur ce fichier sans charger init.cl. Seul le moteur Choco
est compilé. Les modèles de test sont lus par CLAIRE dans les deux modes.
Une bibliothèque manquante provoque une erreur sans repli sur les sources.

Sur le commit 2d477c4, les 51 cas passent en mode natif sur macOS ARM64.
Le C++ généré produit huit avertissements à examiner, dont trois comparaisons
d’une expression avec elle-même, quatre comparaisons avec parenthèses
superflues et un opérande gauche sans effet dans une expression à virgule.

### Validation Linux du moteur 0dc4d58

Les deux compilations ont utilisé Docker Desktop sur Mac ARM64, avec
`claire -s 6 6 -qonerror -os 3 -cls` dans une copie propre de choco
contenant init.cl, source et tests. Le lanceur entoure l’expression de
`-print` de parenthèses pour le lecteur de CLAIRE 3.7.8.

| Plateforme Docker | Image locale | Debian | Compilateur | Format vérifié | Tests |
| --- | --- | --- | --- | --- | --- |
| linux/amd64 (émulation) | clariprint-build:amd64 | 13.7 | G++ 14 | ELF64 x86-64 | 76/76 |
| linux/arm64 | clariprint-build:latest | 12.15 | G++ 12 | ELF64 AArch64 | 76/76 |

Dans chaque conteneur, depuis le répertoire choco fraîchement compilé,
vérifier le seul binaire produit et lancer la suite.

```sh
readelf -h Linux-*/choco.so
STRICT=1 ./tests/run.sh --native Linux-*/choco.so
```

Les résultats par cas correspondent à ceux de macOS ARM64 avec CLAIRE 3.8.1.
Chaque compilation Linux signale deux usages de `register` dans Kernel.h
de CLAIRE 3.7.8, ligne 680. Les fichiers ELF sont conservés localement
dans Linux-x86_64-g++14 et Linux-aarch64-g++12, hors Git.

## Phase 2 — limites numériques

La suite numérique est distincte des 76 régressions. Elle applique les mêmes
comparaisons strictes et renvoie 1 si un ou plusieurs cas échouent.

```sh
./tests/run.sh --numeric
./tests/run.sh --numeric --native Darwin-arm-g++21.0.0/choco.so
# Depuis les conteneurs Linux correspondants
./tests/run.sh --numeric --native Linux-x86_64-g++14/choco.so
./tests/run.sh --numeric --native Linux-aarch64-g++12/choco.so
```

Les [modèles CLAIRE](numeric.cl) et les [résultats attendus](numeric.sh)
couvrent 34 cas, dont le retour arrière et la recherche locale avec la valeur −100 000 000. Voir le [diagnostic des limites numériques](../docs/Limites-numeriques.md).

## Instrumentation de la phase 3

La suite principale comprend désormais 78 contrôles. Les deux nouveaux cas
vérifient le cycle de mesure, l’isolation des problèmes, la conservation
des événements après retour arrière et le comptage d’une contradiction.
Avec les 34 contrôles numériques, les 112 cas passent dans les quatre
environnements. Les [benchmarks et le diagnostic de propagation](../benchmarks/README.md)
s’exécutent séparément.

## Régression de propagation initiale

`initialQueueModel()` vérifie, avant toute recherche, que les deux contraintes
x = 1 et y = 2 ont chacune un réveil en attente, que les deux événements sont
traités, que le compteur revient à zéro et que les deux valeurs sont imposées.
Le résultat attendu est `tuple(2, 2, 0, true, true)`. Avant correction, le
mode interprété renvoyait `tuple(1, 1, 0, false, true)`.

La suite comprend désormais 79 régressions et 34 contrôles numériques.
