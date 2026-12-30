# Choco | Analyse du module CLAIRE

Choco 1.3.26 est un solveur de programmation par contraintes écrit en CLAIRE par François Laburthe. Il réduit les valeurs possibles des variables, explore les choix restants et peut minimiser ou maximiser un objectif entier.

## Architecture du solveur

```mermaid
flowchart TD
 A[Application CLAIRE] --> B[API · chocapi.cl et opapi.cl]
 B --> C[Problème · model.cl]
 C --> D[Variables et domaines · var.cl et dom.cl]
 C --> E[Contraintes · const.cl]
 E --> F[Entières]
 E --> G[Booléennes]
 E --> H[Ensemblistes]
 D <--> I[Propagation · prop.cl]
 E <--> I
 I <--> J[Recherche · search.cl]
 J --> K[Solutions et optimum]
```

Le modèle sépare les règles du problème et la façon de les explorer. On peut ainsi comparer plusieurs stratégies de recherche sur les mêmes contraintes.

## Périmètre de la revue

La revue porte sur les 14 fichiers de source du module au commit 601e0c3 de ClaireToolKit et sur quatre essais avec l’interpréteur. La priorité proposée est de conserver ces résultats comme références avant de modifier le moteur.

# Repères dans les sources

Le fichier init.cl déclare les dépendances Core et Reader et fixe l’ordre de chargement. Les 9 449 lignes comptées incluent les commentaires et les lignes vides.

Fichier | Lignes | Responsabilité
--- | --- | ---
model.cl | 318 | Hiérarchie des objets et problème
chocapi.cl | 562 | Création des variables et lancement du solveur
opapi.cl | 746 | Opérateurs de modélisation
var.cl | 424 | Mise à jour des variables
dom.cl | 446 | Représentation des domaines
const.cl | 864 | Connexion et activation des contraintes
intconst1.cl | 979 | Contraintes arithmétiques et linéaires
intconst2.cl | 492 | Contraintes spécialisées dont AllDifferent
boolconst.cl | 1 049 | Conjonctions, disjonctions et cardinalité
setconst.cl | 807 | Contraintes sur les ensembles
prop.cl | 916 | Files d’événements et propagation
search.cl | 1 203 | Recherche globale, optimisation et recherche locale
chocutils.cl | 514 | Structures et fonctions utilitaires
compil.cl | 129 | Optimisations de compilation

## Trois représentations pour les variables

makeBoundIntVar conserve les bornes d’un intervalle. Ce choix convient aux grandes plages de valeurs lorsque le filtrage porte sur les extrémités.

makeIntVar représente un domaine énuméré. Il permet de supprimer une valeur intermédiaire sans éliminer ses voisines.

makeSetVar représente un ensemble par son noyau, qui contient les éléments obligatoires, et son enveloppe, qui contient les éléments encore possibles.

# Du modèle à la solution

## Exemple de minimisation

```claire
let p := makeProblem("Exemple", 10),
    x := makeIntVar(p,"x",1,10),
    y := makeIntVar(p,"y",1,4)
in
   (post(p, x + y >= 9),
    minimize(p,x,false))
```

Comme y vaut au plus 4, la contrainte impose x ≥ 5. Le couple (5, 4) satisfait la contrainte et atteint cette borne. Le minimum est donc 5.

## Propagation et retour arrière

Une modification de borne, une suppression de valeur ou une instanciation réveille les contraintes concernées. Le moteur traite les événements jusqu’à stabilisation ou contradiction. Chaque décision peut alors déclencher une nouvelle propagation.

```mermaid
flowchart TD
 A[État initial] --> B[Propager]
 B --> C{Contradiction ?}
 C -->|Oui| D[Restaurer l’état précédent]
 C -->|Non| E{Solution complète ?}
 E -->|Non| F[Choisir une variable et décider]
 F --> B
 E -->|Oui| G[Enregistrer la solution]
 G -->|Poursuivre| D
 G -->|Arrêter| H[Fin]
 D -->|Autre choix| B
 D -->|Choix épuisés| H
```

En énumération, la recherche reprend après chaque solution. En optimisation, la meilleure valeur connue sert à restreindre les choix encore utiles.

# Recherche et résultats des essais

## Stratégie par défaut

Dans chocapi.cl, ligne 394, la stratégie traite les disjonctions, puis divise les domaines avec un seuil de 5. Elle affecte ensuite les valeurs par ordre croissant en privilégiant les petits domaines.

Choix | Méthodes | Principe
--- | --- | ---
Variable | MinDomain | Plus petit domaine
Variable | MaxDeg | Plus grand nombre de connexions
Variable | DomDeg | Rapport entre domaine et degré
Variable | StaticVarOrder | Ordre fixé par l’application
Valeur | IncreasingDomain | Valeurs croissantes
Valeur | DecreasingDomain | Valeurs décroissantes
Décision | SplitDomain | Division d’un intervalle
Décision | AssignOrForbid | Affectation ou exclusion d’une valeur

## Quatre essais sur les sources

Cas | Attendu | Observé
--- | --- | ---
Trois entiers distincts dans [1, 3] | 6 solutions | 6 solutions
Trois entiers distincts dans [1, 2] | 0 solution | 0 solution
Minimum de x sans redémarrage | 5 | 5
Minimum de x avec redémarrage | 5 | 5

Le premier problème admet les six permutations de trois valeurs. Le second est impossible. Les deux derniers essais reprennent le modèle de la page précédente.

## Portée des résultats

Le chargement par init.cl fonctionne. La commande claire -dynload choco n’a pas trouvé choco.so. Les répertoires macOS ARM, Linux ARM64 et Linux x86_64 sont présents, mais la compatibilité des binaires reste à vérifier.

La maximisation, les contraintes par tables, les ensembles et la recherche locale figurent dans les sources. Ces quatre essais ne couvrent pas ces fonctions et ne mesurent pas les performances.

# Points à vérifier en priorité

## 1   Préserver les solutions et isoler les problèmes

Aucune suite de tests versionnée n’a été identifiée dans le module. Une erreur de restauration après une contradiction peut faire perdre des solutions sans déclencher d’erreur. Sur de petits domaines, comparer les solutions à une énumération exhaustive permettrait de détecter ces écarts.

makeProblem définit CURRENT_PB comme problème actif (chocapi.cl, lignes 26 à 50). Il faut tester deux problèmes créés et résolus en alternance avant de conclure sur leur isolation ou sur la possibilité d’exécutions concurrentes.

## 2   Renforcer AllDifferent

Dans intconst2.cl, lignes 283 à 305, AllDifferent retire des autres domaines les valeurs déjà affectées. Les changements de bornes et les suppressions simples ne déclenchent pas de filtrage supplémentaire.

```text
A = {1, 2}     B = {1, 2}     C = {1, 2, 3}
AllDifferent(A, B, C)
```

A et B occupent nécessairement 1 et 2, dans un ordre encore inconnu. C doit donc valoir 3. Un filtrage global par couplage pourrait le déduire avant toute décision. Le gain se mesurerait en comparant le nombre de nœuds et le temps de calcul.

## 3   Éviter les parcours de grands intervalles

Pour la liste {1, 1 000 000, 2 000 000}, makeIntVar parcourt deux millions de positions pour retenir trois valeurs (chocapi.cl, ligne 99). Une représentation creuse mérite un essai sur des données de même cardinalité et d’amplitudes différentes.

## 4   Vérifier les bornes et les fonctions partielles

MAXINT vaut 99 999 999 (chocutils.cl, ligne 46) et sert de sentinelle dans dom.cl. Tester les calculs proches de cette valeur et les grands coefficients avant d’élargir les plages numériques.

La recherche locale exclut certaines contraintes globales et combinaisons booléennes (search.cl, lignes 1083 à 1085). Vérifier aussi les méthodes génériques de const.cl, lignes 796 et 830, et les opérations signalées dans setconst.cl, lignes 799 à 805.

# Programme de modernisation

L’architecture événementielle et l’API de modélisation justifient une évolution progressive. La première étape consiste à établir ce que la version actuelle résout correctement et à quel coût.

## Cinq étapes proposées

1. Créer une suite de référence. Reprendre les quatre essais, puis ajouter les N reines, le sudoku, le carré magique, la coloration de graphe, le sac à dos et l’affectation de tâches. Contrôler les solutions et les optimums connus.

2. Valider la compilation native. Exécuter les mêmes modèles en mode interprété puis compilé sur chaque architecture cible. Vérifier le chargement, les bornes numériques et la restauration d’état.

3. Mesurer les performances. Fixer les instances et les heuristiques. Relever le temps, la mémoire, les nœuds explorés, les contradictions et les événements de propagation.

4. Améliorer le filtrage. Comparer les domaines creux, les vecteurs de bits et un AllDifferent par couplage. Vérifier que les solutions restent identiques après chaque évolution.

5. Étendre la recherche selon les besoins. Évaluer dom/wdeg, les redémarrages et les contraintes de capacité ou de non-chevauchement. Conserver les appels existants de l’API comme cas de compatibilité.

## Applications possibles à Clariprint

Besoin | Modélisation envisagée
--- | ---
Presse et papier | Filtrer les machines, formats et grammages compatibles
Imposition et amalgame | Combiner les poses et regrouper les commandes
Achats et découpe | Minimiser les coûts ou les chutes de matière
Planification et façonnage | Affecter les ressources et ordonner les opérations
Configuration produit | Éliminer les options incompatibles

Ces pistes restent à confronter aux usages de Clariprint. Un premier cas de découpe avec un optimum vérifiable permettrait de relier les mesures du solveur à un coût métier.
