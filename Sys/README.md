# Sys

Port `syslogport` et intégration de syslog à la trace CLAIRE.

## Dépendances

- `Core`, libc Unix (`<syslog.h>`).

## API principale

- `Sys/syslogport()` / `Sys/syslogport!(options:string)` : port syslog.
- `Sys/check_options(p, "daemon error pid monapp")` : facility, niveau, `pid`,
  `logname`.
- `Sys/use_syslog()` : redirige `ctrace()` vers le port syslog.
- Option CLI `-syslog`.
- Constantes `Sys/SYSLOG_*` pour facilités et niveaux (attention aux noms :
  `SYSLOG_FACILITY_ALERT`, `SYSLOG_AUTHPRIV`, etc.).

## Exemple

```claire
(let p := Sys/syslogport!("daemon info pid monapp") in
  (Sys/write_port(p, "message", 7),
   Sys/close_port(p)))
```

## Build et tests

```sh
./scripts/run-tests.sh Sys
```

La suite couvre 11 checks : constantes, options, écriture, fermeture et
idempotence.
