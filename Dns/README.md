# Dns

DNS resolution via the BIND/glibc resolver API (`<resolv.h>`,
`<arpa/nameser.h>`).

## Requirements

- `Core`, `libresolv` (linked by `init.cl`).

## API

- `Dns/resolve(domain:string, ty:(1 .. 255)) : set[string]`: resolves a name
  for a record type and returns a deduplicated set of values.
- Record type constants: `Dns/T_A`, `Dns/T_AAAA`, `Dns/T_LOC`, `Dns/T_MX`,
  `Dns/T_NS`, `Dns/T_CNAME`, `Dns/T_PTR`, etc.

## Examples

```claire
(let addrs := Dns/resolve("example.com", Dns/T_A) in
  for a in addrs printf("~A\n", a))
```

A nonexistent domain returns an empty set; actual resolution errors (timeout,
SERVFAIL, parsing failure) raise an exception.

## Build and Tests

```sh
./scripts/run-tests.sh Dns
```

The suite covers 3 checks (nonexistent domain, AAAA, return type).
