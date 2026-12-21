# Dns

Résolution DNS via l'API resolver BIND/glibc (`<resolv.h>`, `<arpa/nameser.h>`).

## Dépendances

- `Core`, `libresolv` (lié par `init.cl`).

## API principale

- `Dns/resolve(domain:string, ty:(1 .. 255)) : set[string]` : résout un nom pour
  un type d'enregistrement et renvoie un ensemble dédupliqué de valeurs.
- Constantes de types : `Dns/T_A`, `Dns/T_AAAA`, `Dns/T_LOC`, `Dns/T_MX`,
  `Dns/T_NS`, `Dns/T_CNAME`, `Dns/T_PTR`, etc.

## Exemple

```claire
(let addrs := Dns/resolve("example.com", Dns/T_A) in
  for a in addrs printf("~A\n", a))
```

Un domaine inexistant renvoie un ensemble vide ; les erreurs de résolution
réelles (timeout, SERVFAIL, échec de parsing) lèvent une exception.

## Build et tests

```sh
./scripts/run-tests.sh Dns
```

La suite couvre 3 checks (domaine inexistant, AAAA, type de retour).
