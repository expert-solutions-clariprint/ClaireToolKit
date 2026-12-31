"""Direct Casper baseline, run inside the isolated Docker test image."""
import errno
import json
import socket
import struct
import subprocess
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from math import ceil
from pathlib import Path
from tempfile import NamedTemporaryFile
from threading import Barrier
from time import perf_counter, sleep

from pending import summarize
from schedule import read_batch

SCHEDULE = sys.argv[1:] == ["schedule"]
read_trace = read_batch if SCHEDULE else summarize

UNIX = "/tmp/casper-load.sock"
PORT = 10000
ENV = (b"PATH_TRANSLATED=/srv/casper/load/index.wcl\0PATH_INFO=/index.wcl\0"
       b"REQUEST_METHOD=POST\0CONTENT_TYPE=application/x-www-form-urlencoded\0"
       b"CONTENT_LENGTH=3\0WCL_AVOID_GZIP=1\0REQUEST_ID=")


def exchange(address, token, slow=False):
    family = socket.AF_UNIX if address == UNIX else socket.AF_INET
    begin = perf_counter()
    connected = None
    status = "ok"
    try:
        with socket.socket(family) as c:
            # Keep connect() blocking as in mod_wcl.c, with a safety deadline.
            c.setsockopt(socket.SOL_SOCKET, socket.SO_SNDTIMEO, struct.pack("ll", 5, 0))
            c.connect(address)
            connected = perf_counter()
            c.settimeout(5)
            env = ENV.replace(b"index.wcl", b"slow.wcl") if slow else ENV
            c.sendall(env + token + b"\0\0a=1")
            with c.makefile("rb") as stream:
                raw = stream.read()
            headers, _, body = raw.partition(b"\r\n\r\n")
            if body.strip() != b"casper-ok-" + token or b"Content-Type:" not in headers:
                status = "invalid response"
                if token == b"probe":
                    raise RuntimeError(repr(raw[:500]))
    except OSError as exc:
        stage = "connect" if connected is None else "io"
        status = stage + ":" + errno.errorcode.get(exc.errno, type(exc).__name__)
    return status, begin, connected, perf_counter()


def overflows():
    lines = Path("/proc/net/netstat").read_text().splitlines()
    for header, values in zip(lines, lines[1:]):
        if header.startswith("TcpExt:") and "ListenOverflows" in header:
            return int(values.split()[header.split().index("ListenOverflows")])
    raise RuntimeError("Missing TcpExt ListenOverflows")


def p95(values):
    return round(sorted(values)[ceil(.95 * len(values)) - 1] * 1000, 2) if values else None


def measure(proc, address, clients, depth, trace=None, slow=False):
    fd = Path(f"/proc/{proc.pid}/fd")
    gate = Barrier(clients + 1, timeout=20)
    requests = max(4, 200 // clients)

    def worker(i):
        gate.wait()
        return [exchange(address, f"{i}-{j}".encode(), slow) for j in range(requests)]

    with ThreadPoolExecutor(clients) as pool:
        futures = [pool.submit(worker, i) for i in range(clients)]
        before = overflows()
        idle = peak = len(list(fd.iterdir()))
        gate.wait()
        while any(not f.done() for f in futures):
            peak = max(peak, len(list(fd.iterdir())))
            sleep(.005)
        rows = [r for f in futures for r in f.result()]
        delta = overflows() - before
    duration = max(r[3] for r in rows) - min(r[1] for r in rows)
    events = [(r[1], 1) for r in rows] + [(r[3], -1) for r in rows]
    active = concurrent = 0
    for _, change in sorted(events):
        active += change
        concurrent = max(concurrent, active)
    valid = [end - start for status, start, _, end in rows if status == "ok"]
    connections = [t - start for _, start, t, _ in rows if t is not None]
    errors = Counter(r[0] for r in rows if r[0] != "ok")
    metrics = {}
    if trace is not None:
        metrics = read_trace(trace, len(rows))
        metrics["delay_ms"] = 20 if slow else 0
    print(json.dumps(dict(transport="unix" if address == UNIX else "tcp",
                          backlog=depth, clients=clients, peak=concurrent, attempts=len(rows),
                          ok=len(valid), errors=errors, rps=round(len(valid)/duration, 1),
                          connect_p95_ms=p95(connections), p95_ms=p95(valid),
                          connect_over_1s=sum(t >= 1 for t in connections),
                          tcp_overflows=delta, fd_idle=idle, fd_peak=peak, **metrics)))
    return not errors


def run(address, requested, log=None, scenario=None):
    unix = address == UNIX
    args = ["-unix-socket", UNIX] if unix else ["-listen", str(PORT)]
    if requested is not None:
        args += ["-listen-queue-depth", str(requested)]
    if log is not None:
        args += ["-trace-pending", "-log-file", "/dev/null"]
    binary = "casper-probe" if SCHEDULE else "casper"
    proc = subprocess.Popen([binary, "-maxchild", "5", *args, "-casper"],
                            stdout=subprocess.DEVNULL, stderr=log if log is not None else subprocess.DEVNULL)
    try:
        for _ in range(50):
            if proc.poll() is not None:
                raise RuntimeError(f"Casper exited: {proc.returncode}")
            lines = subprocess.check_output(["ss", "-H", "-xln" if unix else "-ltn"],
                                            text=True).splitlines()
            match = [line.split() for line in lines if (UNIX if unix else f":{PORT}") in line]
            if match:
                break
            sleep(.1)
        else:
            raise RuntimeError("No listening socket")
        depth = int(match[0][3 if unix else 2])
        if depth != (requested or 256):
            raise RuntimeError(f"Requested {requested}, kernel reports {depth}")
        probe = exchange(address, b"probe")
        if probe[0] != "ok":
            raise RuntimeError(probe)
        ok = True
        levels = (1, 8, 24, 50, 100, 200)
        if log is None:
            for clients in levels:
                ok &= measure(proc, address, clients, depth)
        else:
            # Read with an independent offset so the master can keep appending.
            with open(log.name, "rb") as trace:
                read_trace(trace, 1)  # discard startup probe
                if scenario is not None:
                    return scenario(proc, address, trace)
                for slow in (False, True):
                    for clients in levels:
                        ok &= measure(proc, address, clients, depth, trace, slow)
        return ok
    finally:
        proc.terminate()
        try:
            code = proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
            raise
        if code:
            raise RuntimeError(f"Casper exit {code}")


if __name__ == "__main__":
    for invalid in ("0", "-1", "abc", "12x", "1000000000"):
        result = subprocess.run(["casper", "-qonerror", "-listen-queue-depth", invalid, "-q"],
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=5)
        if result.returncode != 1 or b"-listen-queue-depth" not in result.stdout:
            raise RuntimeError(f"Unexpected validation result for {invalid}")
    success = True
    for requested in ((5, 32, 100, 256) if sys.argv[1:] == ["matrix"] else (None,)):
        for address in (UNIX, ("127.0.0.1", PORT)):
            if SCHEDULE or sys.argv[1:] == ["pending"]:
                with NamedTemporaryFile() as log:
                    success &= run(address, requested, log)
            else:
                success &= run(address, requested)
    raise SystemExit(0 if success else 1)
