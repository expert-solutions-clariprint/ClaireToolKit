"""Burst tests with one nonblocking socket per client, no thread pool limit."""
import asyncio
import json
import socket
from collections import Counter
from pathlib import Path
from tempfile import NamedTemporaryFile

from bench import ENV, PORT, UNIX, exchange, overflows, run

ENV_SLOW = ENV.replace(b"index.wcl", b"slow.wcl")


async def burst(address, clients):
    loop = asyncio.get_running_loop()
    stats = Counter()
    unix = address == UNIX

    async def request(i):
        token = str(i).encode()
        stage = "connect"
        with socket.socket(socket.AF_UNIX if unix else socket.AF_INET) as sock:
            sock.setblocking(False)
            try:
                async with asyncio.timeout(12):
                    if unix:
                        while True:
                            try:
                                sock.connect(address)
                                break
                            except BlockingIOError:
                                stats["unix_retries"] += 1
                                await asyncio.sleep(.002)
                    else:
                        await loop.sock_connect(sock, address)
                    stage = "send"
                    try:
                        await loop.sock_sendall(sock, ENV_SLOW + token + b"\0\0a=1")
                    except BrokenPipeError:
                        # The peer may have sent a refusal before reading the POST.
                        stats["broken_pipe"] += 1
                        stage = "after_pipe"
                    if stage == "send":
                        stage = "read"
                    stats["active"] += 1
                    stats["peak"] = max(stats["peak"], stats["active"])
                    raw = bytearray()
                    while block := await loop.sock_recv(sock, 4096):
                        raw.extend(block)
                        if raw.startswith(b"Status: 503 ") and b"\r\n\r\n" in raw:
                            if stage == "after_pipe":
                                stats["503_after_pipe"] += 1
                            return "503"
                    headers, _, body = raw.partition(b"\r\n\r\n")
                    if b"Content-Type:" in headers and body.strip() == b"casper-ok-" + token:
                        return "ok"
                    return "invalid"
            except OSError as exc:
                return f"{stage}:{type(exc).__name__}"
            finally:
                if stage in ("read", "after_pipe"):
                    stats["active"] -= 1

    results = await asyncio.gather(*(request(i) for i in range(clients)))
    return Counter(results), stats


def scenario(proc, address, trace):
    passed = True
    for clients in (320, 512, 768):
        before = overflows()
        results, stats = asyncio.run(burst(address, clients))
        delta = overflows() - before
        recovered = exchange(address, b"probe")[0] == "ok"
        lines = trace.readlines()
        depths = [int(line.split()[3]) for line in lines if line.startswith(b"CASPER_PENDING ")]
        full = lines.count(b"CASPER_REJECT full\n")
        expired = lines.count(b"CASPER_REJECT timeout\n")
        print(json.dumps(dict(transport="unix" if address == UNIX else "tcp",
                              clients=clients, peak=stats["peak"], results=results,
                              broken_pipe=stats["broken_pipe"], after_pipe=stats["503_after_pipe"],
                              full=full, expired=expired, pending_peak=max(depths),
                              pending_end=depths[-1], tcp_overflows=delta,
                              unix_retries=stats["unix_retries"], recovered=recovered,
                              master_fds=len(list(Path(f"/proc/{proc.pid}/fd").iterdir())))))
        passed &= (recovered and stats["peak"] > 256 and max(depths) == 256
                   and depths[-1] == 0 and full > 0 and expired == 0
                   and results["ok"] > 0 and results["ok"] + full == clients
                   and results["503"] == full and stats["broken_pipe"] == stats["503_after_pipe"])
    return passed


if __name__ == "__main__":
    success = True
    for address in (UNIX, ("127.0.0.1", PORT)):
        with NamedTemporaryFile() as log:
            success &= run(address, None, log, scenario)
    raise SystemExit(0 if success else 1)
