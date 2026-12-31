# Casper

`Casper` is a pre-forking HTTP server for WebClaire (`Wcl`). The parent
process listens for connections, applies optional IP filtering, manages
timeouts, and delegates each request to a child process.

## Options

| Option | Description |
|---|---|
| `-casper` | Starts the Casper server loop |
| `-su <user>` | Changes privileges to the specified user |
| `-allow-ip <mask>` | Filters connections according to an IP address mask |
| `-listen <port>` | Listening port (default: `10000`) |
| `-unix-socket <path>` | Listens on a UNIX domain socket |
| `-maxchild <n>` | Maximum number of simultaneous child processes (`0` = debug mode without forking) |
| `-timeout <ms>` | Maximum request duration before stopping the child (default: `30000`) |
| `-log-file <path>` | Log file |
| `-pid-file <path>` | Writes the parent process PID to a file |

## Behavior

- `SIGHUP` and `SIGTERM` stop accepting new connections, wait for in-progress
  requests to finish, and then shut down the server cleanly (exit code 0).
  `SIGTERM` is the standard signal for `kill` and service managers.
- `SIGINT` kills child processes and pending connections before exiting.
- In a forked child, `SIGTERM` reverts to its default behavior so that a
  timeout or parent shutdown actually terminates the worker; the `Wcl` HTTP
  handler is not used in the Casper parent process.
- The PID file is created at startup (except in debug mode), overwritten if
  stale, and then removed idempotently at shutdown (if a shutdown script has
  already removed it, Casper does not raise an error).
- At startup, Casper logs the listening mode: UNIX socket (`UNIX_SOCKET`) or
  TCP port (`LISTEN_PORT`).
- The environment sent by the Casper client is filtered before `setenv`: only
  valid variable names are accepted, and dangerous variables (`LD_*`,
  `DYLD_*`, `BASH_ENV`, `PYTHONPATH`, etc.) are ignored. The number of
  variables and the size of entries are bounded.

## Build and Tests

From the module directory:

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Casper -f tests/test.cl -q
```

The tests verify filtering of the remote environment and creation of the PID
file.

## Notes

- Depends on the `Wcl` module.
- Targets UNIX systems (uses `pwd.h`, `fork`, signals, and sockets).
- `source/server.cl`, a former dead-code duplicate, has been removed.

## Linux load tests

The [baseline and test protocol](tests/load/README.md) cover the native
Casper protocol over Unix sockets and TCP on Linux ARM64 and x86_64.
The tests use a private Docker network namespace and require the local
CLAIRE source archive described in the guide.
