# Scache

Experimental draft of a cache client (API `connect`, `get_value`,
`CACHE_SERVER`).

## Current Status

The module is **incomplete and does not compile in its current state**
(`source/model.cl` notably contains invalid demo syntax after
`let server = connect()`). Do not use it in production; prefer `Redis` for a
working key/value client.

## Build and Tests

```sh
cd Scache && claire -os 3 -cm
```
