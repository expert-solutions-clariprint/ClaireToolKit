# Xmlrpc

Client XML-RPC minimal : construction des appels, sérialisation des valeurs et
parsing des réponses.

## Dépendances

- `Core`, `Dom3`, `Http`.

## API principale

- `Xmlrpc/methodCall(methodName, params)` : objet d'appel.
- `Xmlrpc/callMethod(url:string, method:string, params:list[any]) : list[any]`.
- `Xmlrpc/printValue`, `Xmlrpc/parseResponse` : sérialisation/désérialisation des
  valeurs XML-RPC (int, double, string, boolean, base64, array, struct).

## Exemple

```claire
(let res := Xmlrpc/callMethod("http://serveur/rpc", "ping", list()) in
  for v in res printf("~S\n", v))
```

## Build et tests

```sh
cd Xmlrpc && claire -os 3 -cm
```

Pas de tests dédiés actuellement.
