# Choco — limites numériques et comportement 64 bits

## Résultat après suppression de la collision avec UNKNOWNINT

Les 76 régressions et les 34 contrôles numériques passent sur macOS ARM64
en mode interprété et compilé, ainsi que sous Linux x86_64 émulé et ARM64
en mode compilé. Les sorties par cas sont identiques. Les trois bibliothèques
ont été recompilées avec `claire -s 6 6 -qonerror -os 3 -cls`.

La propriété [value](../source/var.cl#L57) utilise désormais l’état
`unknown` de CLAIRE pour une variable libre. L’entier −100 000 000 est
une valeur affectée valide. Pour tester une variable, utiliser
`isInstantiated(v)` avant `getValue(v)`. La lecture directe de `v.value`
sur une variable libre peut désormais lever une erreur. La fonction
historique `knownInt` reste disponible mais ne décrit plus cet état.

Deux tests vérifient l’affectation puis la restauration par retour arrière
et la séquence affectation, changement, libération, réaffectation et remise
à zéro en recherche locale. La mise à jour de la liste des variables
affectées a été sortie de la boucle sur les contraintes pour fonctionner
aussi avec une variable isolée.

Ce résultat ne garantit pas la prise en charge de tous les entiers 64 bits.
Les bornes historiques du solveur restent inchangées.

## Étape précédente — min et max (e33407e)

Les quatre environnements passent les 76 régressions et 31 des 32 contrôles
numériques. Les résultats par cas sont identiques après recompilation des
trois bibliothèques. Seule la constante −100 000 000, confondue avec
UNKNOWNINT, fait encore échouer la suite numérique (code 1).

Pour une liste ou un ensemble non vide, [min et max](../source/chocutils.cl#L55)
initialisent la comparaison avec le premier élément rencontré. Le cas
numericExtrema(100000001) donne maintenant (100000001, −100000001).
Deux contrôles supplémentaires vérifient les ensembles autour de ±2³² et
la compatibilité sur les collections vides. Dans ce dernier cas, min conserve
MAXINT et max conserve MININT. Les bornes des variables restent inchangées.

## Étape précédente — énumération à MAXINT (21d4265)

Les quatre environnements passent les 76 régressions et 28 des 30 contrôles
numériques. Les résultats par cas sont identiques après recompilation des
trois bibliothèques natives. Les deux échecs hors plage, sur les extrema et
UNKNOWNINT, maintiennent le code de sortie 1 de la suite numérique.

[removeVal](../source/var.cl#L125) signale une contradiction dès que la
valeur à retirer est la dernière du domaine. La recherche termine ainsi
la branche sans calculer MAXINT + 1. Le cas numericEdge(99999997) trouve
exactement deux solutions, 99 999 997 et 99 999 999.

## Étape précédente — correction de MinDomain (ade4b5c)

Les quatre environnements du tableau ci-dessous passent les 76 régressions
et 27 des 30 contrôles numériques. Les sorties par cas sont identiques après
retrait du chemin de bibliothèque. Les trois bibliothèques natives ont été
recompilées avec `claire -s 6 6 -qonerror -os 3 -cls`.

La sélection prend la première variable non instanciée, puis la remplace
uniquement si une autre a un domaine strictement plus petit. Les quatre
intervalles de la section 1 donnent maintenant une variable sélectionnée et
une valeur affectée. Un contrôle complémentaire en mode interprété a vérifié
le départage de deux domaines de même taille et l’absence de candidat
après affectation de toutes les variables.

Les trois échecs restants concernent la remontée sur MAXINT, les extrema
hors plage et la constante UNKNOWNINT. La suite numérique renvoie toujours
le code 1. Les résultats ci-dessous décrivent la situation avant correction.

## Référence avant correction — moteur du commit 747d219

| Environnement | CLAIRE | Régressions | Contrôles numériques |
| --- | --- | ---: | ---: |
| macOS ARM64, sources | 3.8.1 | 76/76 | 24/30 |
| macOS ARM64, natif | 3.8.1 | 76/76 | 24/30 |
| Debian 13 x86_64, natif sous émulation Docker | 3.7.8 | 76/76 | 24/30 |
| Debian 12 ARM64, natif sous Docker | 3.7.8 | 76/76 | 24/30 |

Les sorties numériques sont identiques après retrait du chemin de bibliothèque.
Les bibliothèques précédemment validées ont été réutilisées, le moteur étant
inchangé. Les [commandes de reproduction](../tests/README.md#phase-2--limites-numériques)
exécutent chaque cas dans un processus distinct.

## Deux défauts dans la plage de Choco

[Les constantes du solveur](../source/chocutils.cl#L46) fixent MININT à
−99 999 999 et MAXINT à 99 999 999. Une borne de variable et le nombre de
valeurs de son intervalle sont deux grandeurs différentes.

### 1. Solution annoncée sans affectation — trois échecs

Avec une seule variable bornée et aucune contrainte, la première solution
doit fournir une valeur. Les tests utilisent makeBoundIntVar et solve(p,false)
pour éviter de matérialiser ou de parcourir tout le domaine.

| Intervalle | Cardinalité | Variable sélectionnée | solve | Valeur affectée |
| --- | ---: | --- | --- | --- |
| [0, 99 999 997] | 99 999 998 | oui | vrai | oui |
| [0, 99 999 998] | 99 999 999 | non | vrai | non |
| [0, 99 999 999] | 100 000 000 | non | vrai | non |
| [−99 999 999, 99 999 999] | 199 999 999 | non | vrai | non |

[MinDomain](../source/search.cl#L360) initialise le minimum à MAXINT et
n’accepte qu’une taille strictement inférieure. En l’absence de candidat,
[explore](../source/search.cl#L456) peut enregistrer une solution incomplète.
La première correction à tester consiste à accepter la première variable
non instanciée quelle que soit sa taille, puis à comparer les suivantes.
Remplacer simplement la comparaison stricte par une comparaison large
laisserait les deux plus grands intervalles sans candidat.

### 2. Énumération interrompue sur MAXINT — un échec

Pour [99 999 997, 99 999 999] privé de la valeur centrale, deux solutions
sont attendues. La remontée de [AssignVar](../source/search.cl#L582)
retire la dernière valeur. Sur un singleton, [removeVal](../source/var.cl#L125)
tente de relever la borne inférieure à 100 000 000. Le moteur signale un
dépassement au lieu de terminer la branche par une contradiction.
Le même essai décalé de −1 et celui commençant à MININT passent.
Tester en priorité le traitement du singleton avant toute addition.

## Deux sondes hors plage

Les attentes de ces sondes mesurent la conservation des valeurs par les API
qui les acceptent. Elles ne définissent pas une extension de la plage de Choco.

- [min et max](../source/chocutils.cl#L57) renvoient 99 999 999 et
  −99 999 999 pour les listes [100 000 001, 100 000 002] et
  [−100 000 001, −100 000 002]. Ces résultats ne figurent pas dans les listes.
- La constante −100 000 000 conserve ses bornes mais apparaît non instanciée.
  Elle coïncide avec [UNKNOWNINT](../source/chocutils.cl#L118).
  Définir une règle explicite de rejet ou séparer la présence d’une valeur
  de sa représentation avant d’élargir la plage.

## Ce que les essais 64 bits établissent

Les produits 65 536² et 99 999 999² sont conservés exactement dans les
constantes testées. La propagation de 50 000 x − 50 000 y ≥ 1 donne les
bonnes bornes et trois solutions pour deux intervalles de trois valeurs
commençant à 90 000 ou −90 000. Les produits intermédiaires dépassent la
plage signée 32 bits. Les cinq divisions avec arrondis et signes variés passent.

Les ensembles de 29, 30, 31, 59, 60, 61, 63, 64 et 65 éléments passent les
contrôles de modification et de restauration. Le découpage interne reste
[par mots de 30 bits](../source/chocutils.cl#L462).

Ces essais ne garantissent pas la prise en charge de tous les entiers signés
64 bits. Aucun dépassement machine volontaire ni allocation de domaine
énuméré géant n’a été nécessaire pour reproduire les défauts.
