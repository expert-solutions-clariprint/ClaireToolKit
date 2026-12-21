# Scache

Ébauche expérimentale de client de cache (API `connect`, `get_value`,
`CACHE_SERVER`).

## État actuel

Le module est **incomplet/non compilable en l'état** (`source/model.cl` contient
notamment une syntaxe de démo invalide après `let server = connect()`). Ne pas
utiliser en production ; préférer `Redis` pour un client clé/valeur opérationnel.

## Build

```sh
cd Scache && claire -os 3 -cm
```
