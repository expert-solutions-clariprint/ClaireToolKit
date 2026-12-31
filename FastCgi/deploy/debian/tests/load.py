"""Loopback HTTP load test for the Debian WCL test fixture."""
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from http.client import HTTPConnection, HTTPException
from http.cookies import SimpleCookie
from math import ceil
from sys import argv
from threading import Barrier
from time import perf_counter

NGINX, APACHE = 18089, 18090
STRESS = argv[1:] == ["stress"]
TOTAL = 800 if STRESS else 192


def request(port, cookie=None, post=False, with_pid=False):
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
        if with_pid:
            pid, body = body.split(maxsplit=1)
        method, count, value = body.split()
        expected = ("POST", "yes") if post else ("GET", "no")
        if (method, value) != expected:
            raise RuntimeError(f"{port}: {body!r}")
        if not cookie:
            jar = SimpleCookie()
            for header in response.headers.get_all("Set-Cookie", []):
                jar.load(header)
            cookie = jar["WCL_SESSION"].OutputString(attrs=[])
        if with_pid:
            return int(count), cookie, int(pid)
        return int(count), cookie
    finally:
        conn.close()


def run(name, ports, clients, shared):
    initial = [request(ports[i % len(ports)]) for i in range(1 if shared else clients)]
    if any(n != 1 for n, _ in initial) or len(set(initial)) != len(initial):
        raise RuntimeError("Invalid initial sessions")
    barrier = Barrier(clients + 1, timeout=15)
    assert TOTAL % clients == 0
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
            samples.append((count, start, perf_counter()))
        return samples

    with ThreadPoolExecutor(clients) as pool:
        futures = [pool.submit(worker, i) for i in range(clients)]
        start = perf_counter()
        barrier.wait()
        batches = [f.result() for f in futures]
        elapsed = perf_counter() - start

    samples = [sample for batch in batches for sample in batch]
    # Count overlapping client calls, including connection setup.
    events = [(begin, 1) for _, begin, _ in samples]
    events.extend((end, -1) for _, _, end in samples)
    active = peak = 0
    for _, delta in sorted(events):
        active += delta
        peak = max(peak, active)
    errors = Counter(n for n, _, _ in samples if isinstance(n, str))
    for i, batch in enumerate([samples] if shared else batches):
        counts = [n for n, _, _ in batch if isinstance(n, int)]
        if shared:
            counts.sort()
        final, _ = request(ports[(i + 1) % len(ports)], initial[i][1])
        if counts != list(range(2, len(counts) + 2)) or final != len(counts) + 2:
            errors["session mismatch"] += 1
    ms = sorted((end - begin) * 1000 for n, begin, end in samples if isinstance(n, int))
    p95 = ms[ceil(.95 * len(ms)) - 1] if ms else float("nan")
    print(name, clients, "shared" if shared else "private", f"{len(ms)}/{TOTAL}",
          f"{len(ms)/elapsed:.1f} req/s p95={p95:.2f} ms",
          f"peak={peak}", dict(errors), flush=True)
    return not errors


def sustained(name, port):
    clients, shared = 100, 50
    duration, interval = 60, 10
    initial = [request(port) for _ in range(1 + clients - shared)]
    if any(n != 1 for n, _ in initial) or len(set(initial)) != len(initial):
        raise RuntimeError("Invalid initial sessions")

    def mark_start():
        nonlocal origin
        origin = perf_counter()

    origin = 0.0
    barrier = Barrier(clients, action=mark_start, timeout=15)

    def worker(i):
        session = max(0, i - shared + 1)
        cookie = initial[session][1]
        samples = []
        barrier.wait()
        while True:
            begin = perf_counter()
            if begin >= origin + duration:
                return session, samples
            try:
                count, _ = request(port, cookie, len(samples) % 2)
            except (OSError, HTTPException, RuntimeError, ValueError) as exc:
                count = str(exc) or type(exc).__name__
            samples.append((count, begin - origin, (perf_counter() - begin) * 1000))

    print(f"start {name} clients={clients} duration={duration}s", flush=True)
    with ThreadPoolExecutor(clients) as pool:
        batches = list(pool.map(worker, range(clients)))
    elapsed = perf_counter() - origin
    windows = [[] for _ in range(duration // interval)]
    failures = Counter()
    seen = [[] for _ in initial]
    for session, samples in batches:
        if not samples:
            failures["inactive client"] += 1
        for count, offset, latency in samples:
            windows[int(offset // interval)].append((count, latency))
            if isinstance(count, int):
                seen[session].append(count)
            else:
                failures[count] += 1

    for i, counts in enumerate(seen):
        if i == 0:
            counts.sort()
        final, _ = request(port, initial[i][1])
        if final != len(counts) + 2 or any(n != k for k, n in enumerate(counts, 2)):
            failures["session mismatch"] += 1

    def report(label, samples, seconds):
        ms = sorted(t for n, t in samples if isinstance(n, int))
        p95 = ms[ceil(.95 * len(ms)) - 1] if ms else float("nan")
        print(label, name, f"{len(ms)}/{len(samples)}", f"{len(ms)/seconds:.1f} req/s",
              f"p95={p95:.2f} ms", flush=True)

    for i, window in enumerate(windows):
        if not window:
            failures["empty interval"] += 1
        report(f"{i * interval}-{(i + 1) * interval}s", window, interval)
    report("summary", [s for window in windows for s in window], elapsed)
    print("errors", dict(failures), flush=True)
    return not failures


ok = True
frontends = [("Nginx", NGINX), ("Apache", APACHE)]
if argv[1:2] == ["endurance"]:
    from endurance import run_endurance
    ok = run_endurance(request, {"nginx": NGINX, "apache": APACHE}[argv[2]], int(argv[3]))
elif argv[1:] == ["sustained"]:
    for name, port in frontends:
        ok &= sustained(name, port)
elif STRESS:
    for clients in (50, 100, 200):
        for shared in (False, True):
            for name, port in frontends:
                ok &= run(name, [port], clients, shared)
else:
    for name, port in frontends:
        for clients in (1, 8, 24):
            ok &= run(name, [port], clients, False)
        ok &= run(name, [port], 24, True)
    ok &= run("Mixed", [NGINX, APACHE], 24, True)
raise SystemExit(0 if ok else 1)
