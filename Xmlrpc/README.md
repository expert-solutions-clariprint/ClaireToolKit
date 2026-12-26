# Xmlrpc

Minimal XML-RPC client: call construction, value serialization, and response parsing.

## Requirements

- `Core`, `Dom3`, `Http`.

## API

- `Xmlrpc/methodCall(methodName, params)`: call object.
- `Xmlrpc/callMethod(url:string, method:string, params:list[any]) : list[any]`.
- `Xmlrpc/printValue`, `Xmlrpc/parseResponse`: XML-RPC value
  serialization/deserialization (int, double, string, boolean, base64, array, struct).

## Examples

```claire
(let res := Xmlrpc/callMethod("http://server/rpc", "ping", list()) in
  for v in res printf("~S\n", v))
```

## Build and Tests

```sh
cd Xmlrpc && claire -os 3 -cm
```

There are currently no dedicated tests.
