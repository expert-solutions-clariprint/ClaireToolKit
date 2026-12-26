# VaultRedis

Planned adapter between `Vault` and `Redis`.

## Current Status

The module declares the CLAIRE module `VaultRedis` (`uses = list(Core, Vault, Redis)`)
but **no source files are present** in `source/`: the module cannot be built as-is.
See `Vault` and `Redis` for the available building blocks.

## Build and Tests

```sh
cd VaultRedis && claire -os 3 -cm
```
