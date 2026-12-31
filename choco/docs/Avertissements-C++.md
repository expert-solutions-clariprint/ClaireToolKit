# Choco — diagnostic des huit avertissements C++

Compilation macOS ARM64 avec CLAIRE 3.8.1 et `claire -s 6 6 -qonerror -os 3 -cls`.
Le moteur du commit 2d477c4 est inchangé dans af8a841. Les numéros C++
renvoient à cette génération de `csrc/choco.cpp` et peuvent varier.
Les 51 contrôles natifs passent. Les essais ciblés ci-dessous complètent la suite.

| Ligne C++ | Origine CLAIRE | Diagnostic |
| ---: | --- | --- |
| 1714 | [getDomainSup](../source/dom.cl#L180) | La boucle recule tant que la valeur est la sentinelle MAXINT. |
| 7573 | [disconnectEvent](../source/const.cl#L729) | La boucle compare le prochain indice à i. |
| 7894 | [reconnectEvent](../source/const.cl#L821) | La condition booléenne devient une comparaison à CTRUE. |
| 29787 | [propagate](../source/chocapi.cl#L301) | Même transformation pour someEvents. |
| 18732 | [checkStatus de Disjunction](../source/boolconst.cl#L203) | Le troisième argument de setTargetStatus est la constante true. |
| 19051 | [checkStatus de Guard](../source/boolconst.cl#L333) | Même spécialisation pour la seconde branche du garde. |
| 28779 | [makeConstantIntVar](../source/chocapi.cl#L84) | Les deux bornes passées à closeIntVar sont x. |
| 18151 | [askIfEntailed de Occurrence](../source/intconst2.cl#L488) | Le générateur convertit le résultat d’une branche qui lève une exception. |

## Interprétation et suite proposée

- Les quatre diagnostics `-Wparentheses-equality` concernent des parenthèses
  superflues autour de comparaisons voulues. Les remplacer par des affectations
  modifierait le comportement des boucles.
- Les trois diagnostics `-Wtautological-compare` résultent de l’expansion
  des méthodes en ligne. Dans [setTargetStatus](../source/boolconst.cl#L55),
  `CTRUE == CTRUE` laisse intact le contrôle du bit cible qui suit le ET.
  Dans [closeIntVar](../source/var.cl#L78), `x == x` garantit l’initialisation
  de la valeur d’une variable constante. Le test générique reste nécessaire
  pour les intervalles non réduits.
- Le diagnostic `-Wunused-value` concerne `_void_(V_CL0940)` après
  `close_exception`. La macro de claire.h, ligne 426, développe `(x,1)`.
  Les [constructeurs usuels](../source/opapi.cl#L679) activent au moins une
  borne. En désactivant volontairement les deux indicateurs sur le cas
  ci-dessous, les deux modes lèvent l’erreur prévue avant ce retour.

Aucun de ces huit diagnostics ne justifie une modification des règles du
solveur. Pour réduire le bruit, traiter les parenthèses et les constantes dans
le générateur CLAIRE et vérifier la génération des branches sans retour.
Une modification du C++ produit serait écrasée à la compilation suivante.

## Défaut distinct reproduit dans Occurrence

Dans le module choco, exécuter cette expression en mode source puis natif.

```claire
let p := makeProblem("occ",10),
    x := makeIntVar(p,1,1),
    c := (occur(1,list<IntVar>(x)) == 1)
in tuple(askIfEntailed(c),testIfSatisfied(c))
```

La seule variable vaut 1. La valeur 1 apparaît donc exactement une fois.
Résultat attendu `tuple(true, true)`, obtenu `tuple(true, false)` dans les
deux modes. [testIfSatisfied](../source/intconst2.cl#L463) compare l’objet
IntVar au nombre d’occurrences et ignore le sens de la relation.
Ce défaut est indépendant du diagnostic C++ de la ligne 18151.

Avant correction, ajouter des tests de satisfaction sur affectations
complètes pour les relations ==, >= et <=, avec compteur constant et variable.
Vérifier les cas en dessous, à égalité et au-dessus de la borne.
