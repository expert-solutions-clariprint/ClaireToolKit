# Sys

The `syslogport` port and syslog integration for CLAIRE tracing.

## Requirements

- `Core`, Unix libc (`<syslog.h>`).

## API

- `Sys/syslogport()` / `Sys/syslogport!(options:string)`: syslog port.
- `Sys/check_options(p, "daemon error pid myapp")`: facility, level, `pid`,
  `logname`.
- `Sys/use_syslog()`: redirects `ctrace()` to the syslog port.
- `-syslog` CLI option.
- `Sys/SYSLOG_*` constants for facilities and levels (be careful with names:
  `SYSLOG_FACILITY_ALERT`, `SYSLOG_AUTHPRIV`, etc.).

## Examples

```claire
(let p := Sys/syslogport!("daemon info pid myapp") in
  (Sys/write_port(p, "message", 7),
   Sys/close_port(p)))
```

## Build and Tests

```sh
./scripts/run-tests.sh Sys
```

The test suite covers 11 checks: constants, options, writing, closing, and
idempotence.
