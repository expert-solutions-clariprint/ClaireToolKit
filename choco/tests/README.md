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

Le lanceur est désormais strict par défaut. Les 51 contrôles doivent réussir,
y compris le comptage de x ⇒ y et les 26 histogrammes. La commande
`STRICT=1 ./tests/run.sh` reste utilisable.

Les autres modèles de la suite ne comparent pas systématiquement les
affectations une à une. Le test d’isolation est séquentiel.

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
La validation Linux reste à effectuer.
