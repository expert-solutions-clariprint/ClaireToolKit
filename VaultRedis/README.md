# VaultRedis

Adaptateur prévu entre `Vault` et `Redis`.

## État actuel

Le module déclare le module Claire `VaultRedis` (`uses = list(Core, Vault, Redis)`)
mais **aucun fichier source n'est présent** dans `source/` : le module ne peut
pas être construit en l'état. Voir `Vault` et `Redis` pour les briques
disponibles.

## Build

```sh
cd VaultRedis && claire -os 3 -cm
```
