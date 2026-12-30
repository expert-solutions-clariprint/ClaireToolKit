# Non-régression de Choco

Depuis le répertoire choco, exécuter `./tests/run.sh` avec `claire` dans le PATH.
Depuis la racine de ClaireToolKit, utiliser `./choco/tests/run.sh`.

Le lanceur charge les sources via init.cl dans un processus neuf par cas.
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
La stratégie par défaut en compte quatre. Les branches x ≠ 1 et y = 1 se
recouvrent en (0, 1). Voir SettleBinDisjunction dans source/search.cl, ligne 600.

Le lanceur signale uniquement ce résultat précis comme écart connu.
Une erreur d’exécution ou une autre valeur inattendue reste un échec.
Pour exiger trois solutions également avec la stratégie par défaut, lancer
`STRICT=1 ./tests/run.sh`. Retirer le troisième argument de ce cas après correction.

Les comptages ne comparent pas toutes les affectations une à une.
Le test d’isolation est séquentiel. Les binaires natifs restent à tester.
