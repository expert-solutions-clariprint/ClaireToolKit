"""Loopback HTTP load test for the Debian WCL test fixture."""
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from http.client import HTTPConnection, HTTPException
from http.cookies import SimpleCookie
from math import ceil
from threading import Barrier
from time import perf_counter

NGINX, APACHE = 18089, 18090
TOTAL = 192


def request(port, cookie=None, post=False):
    conn = HTTPConnection("127.0.0.1", port, timeout=10)
    headers = {"Cookie": cookie} if cookie else {}
    try:
        if post:
            headers["Content-Type"] = "application/x-www-form-urlencoded"
            conn.request("POST", "/", "test=1", headers)
        else:
            conn.request("GET", "/", headers=headers)
        response = conn.getresponse()
        body = response.read().decode().strip()
        if response.status != 200:
            raise RuntimeError(f"{port}: HTTP {response.status}")
        method, count, value = body.split()
        expected = ("POST", "yes") if post else ("GET", "no")
        if (method, value) != expected:
            raise RuntimeError(f"{port}: {body!r}")
        if not cookie:
            jar = SimpleCookie()
            for header in response.headers.get_all("Set-Cookie", []):
                jar.load(header)
            cookie = jar["WCL_SESSION"].OutputString(attrs=[])
        return int(count), cookie
    finally:
        conn.close()


def run(name, ports, clients, shared):
    initial = [request(ports[i % len(ports)]) for i in range(1 if shared else clients)]
    if any(n != 1 for n, _ in initial) or len(set(initial)) != len(initial):
        raise RuntimeError("Invalid initial sessions")
    barrier = Barrier(clients + 1, timeout=15)
    per_client = TOTAL // clients

    def worker(i):
        cookie = initial[0 if shared else i][1]
        samples = []
        barrier.wait()
        for j in range(per_client):
            start = perf_counter()
            try:
                count, _ = request(ports[i % len(ports)], cookie, j % 2)
            except (OSError, HTTPException, RuntimeError, ValueError) as exc:
                count = str(exc) or type(exc).__name__
            samples.append((count, (perf_counter() - start) * 1000))
        return samples

    with ThreadPoolExecutor(clients) as pool:
        futures = [pool.submit(worker, i) for i in range(clients)]
        start = perf_counter()
        barrier.wait()
        batches = [f.result() for f in futures]
        elapsed = perf_counter() - start

    samples = sum(batches, [])
    errors = Counter(n for n, _ in samples if isinstance(n, str))
    for i, batch in enumerate([samples] if shared else batches):
        counts = [n for n, _ in batch if isinstance(n, int)]
        if shared:
            counts.sort()
        final, _ = request(ports[(i + 1) % len(ports)], initial[i][1])
        if counts != list(range(2, len(counts) + 2)) or final != len(counts) + 2:
            errors["session mismatch"] += 1
    ms = sorted(t for n, t in samples if isinstance(n, int))
    p95 = ms[ceil(.95 * len(ms)) - 1] if ms else float("nan")
    print(name, clients, "shared" if shared else "private", f"{len(ms)}/{TOTAL}",
          f"{len(ms)/elapsed:.1f} req/s p95={p95:.2f} ms",
          dict(errors), flush=True)
    return not errors


ok = True
for name, port in [("Nginx", NGINX), ("Apache", APACHE)]:
    for clients in (1, 8, 24):
        ok &= run(name, [port], clients, False)
    ok &= run(name, [port], 24, True)
ok &= run("Mixed", [NGINX, APACHE], 24, True)
raise SystemExit(0 if ok else 1)
