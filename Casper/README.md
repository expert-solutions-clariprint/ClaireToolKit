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
| `-listen-queue-depth <n>` | Requested kernel listen backlog for TCP or Unix sockets (default 256) |
| `-maxchild <n>` | Maximum number of simultaneous child processes (`0` = debug mode without forking) |
| `-timeout <ms>` | Maximum request duration before stopping the child (default: `30000`) |
| `-trace-pending` | Trace application queue entries and departures to stderr (off by default) |
| `-log-file <path>` | Log file |
| `-pid-file <path>` | Writes the parent process PID to a file |

## Listener configuration

Both transports use a backlog of 256 by default. These examples allow up
to five children. The TCP example uses the default and the Unix example
sets an explicit backlog of 100.

```sh
casper -listen 10000 -maxchild 5 -casper
casper -unix-socket /run/casper/app.sock -listen-queue-depth 100 -maxchild 5 -casper
```

The Unix socket directory must exist and be writable by Casper. Use a
dedicated path. Casper removes an existing socket file at startup.
The option accepts a positive integer of up to nine digits. Linux may cap
the value at `net.core.somaxconn`. Check Send-Q with `ss -ltn` or `ss -xln`.
The backlog covers connections waiting for acceptance. It does not bound
Casper’s list of accepted sockets or change the number of children.
Rebuild FastCgi before Casper when updating an existing installation.
Casper and FastCgi share the option parser and the default value.

## Limiting the application queue

After accept, Casper queues sockets in FIFO order until a child slot is
available. TCP and Unix sockets use the same defaults.

```sh
casper -listen 10000 -maxchild 5 -max-pending 256 -pending-timeout 5000 -casper
```

- `-max-pending` limits waiting sockets, excluding running children.
  When the queue is full, the newest connection is refused.
- `-pending-timeout` sets the wait in milliseconds from insertion into
  the queue. It excludes time in the kernel backlog and child execution.
  The master checks monotonic time before admission and dispatch, even
  when all children are busy. Expiry continues during graceful shutdown.
  Actual notification can lag until the master next checks the queue.

Both options take positive decimal integers of up to nine digits.
Choose a capacity that leaves file descriptors available for the listener
and other files. On refusal or expiry the master skips WCL, attempts a
nonblocking CGI `Status: 503 Service Unavailable` response and closes the
socket. A peer may see a reset instead, especially with unread input.

## Observing the application queue

Use `-trace-pending` for short diagnostic runs. The master emits one line
when it queues a connection and one when it removes it for dispatch or expiry.
The format is `CASPER_PENDING monotonic_ns delta depth children`. The
delta is +1 or -1. Depth is the actual list length after the change.
The last field counts tracked child processes, including any that have
exited but have not yet been collected. Normal logs may also use stderr.
Tracing adds synchronous writes and can affect timing. Rejections emit
`CASPER_REJECT full` without insertion or `CASPER_REJECT timeout` after removal. See [measurements and methodology](tests/load/README.md#instrumentation-de-pending).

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
