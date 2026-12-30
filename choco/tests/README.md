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

Les tests d’énumération vérifient la faisabilité et le nombre de solutions.
La comparaison des affectations une à une, la coexistence de plusieurs
problèmes dans un interpréteur et l’exécution native restent à couvrir.
