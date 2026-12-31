"""Ten-minute Linux WCL test. Emit one JSON record per interval."""
import json
import os
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from http.client import HTTPException
from pathlib import Path
from threading import Barrier, Lock
from time import perf_counter, sleep

CLIENTS, SHARED = 100, 50
DURATION, PERIOD = 600, 10


def snapshot(pid):
    proc = Path(f"/proc/{pid}")
    fields = (proc / "stat").read_text().rsplit(")", 1)[1].split()
    children = (proc / f"task/{pid}/children").read_text().split()
    return dict(master=pid, birth=int(fields[19]),
                ticks=sum(map(int, fields[11:15])),
                rss_kib=int(fields[21]) * os.sysconf("SC_PAGE_SIZE") // 1024,
                fds=len(os.listdir(proc / "fd")), workers=len(children))


def p95(hist):
    target = sum(hist.values()) * .95
    for ms in sorted(hist):
        target -= hist[ms]
        if target <= 0:
            return ms


def run_endurance(request, port, pid):
    def call(cookie=None, post=False):
        return request(port, cookie, post, with_pid=True)

    initial = [call() for _ in range(CLIENTS - SHARED + 1)]
    cookies = [c for _, c, _ in initial]
    if len(set(cookies)) != len(cookies) or any(n != 1 for n, _, _ in initial):
        raise RuntimeError("Invalid initial sessions")

    lock = Lock()
    ready = Barrier(CLIENTS + 1, timeout=30)
    ticks = os.sysconf("SC_CLK_TCK")
    counts = [0] * len(initial)
    # One bit of information per shared visit, independent of response order.
    seen = bytearray(2)
    workers = set()
    latency = Counter()
    total = Counter()
    failures = Counter()
    origin = 0

    def worker(i):
        session = max(0, i - SHARED + 1)
        ready.wait()
        attempts = 0
        while (start := perf_counter()) < origin + DURATION:
            try:
                n, _, child = call(cookies[session], attempts % 2)
            except (OSError, HTTPException, RuntimeError, ValueError) as exc:
                with lock:
                    failures[type(exc).__name__] += 1
                    if sum(failures.values()) == 1:
                        print("first error", exc, flush=True)
            else:
                ms = round((perf_counter() - start) * 1000)
                with lock:
                    latency[ms] += 1
                    workers.add(child)
                    counts[session] += 1
                    if session:
                        if n != counts[session] + 1:
                            failures["private sequence"] += 1
                    elif not 2 <= n <= counts[0] + CLIENTS + 1:
                        failures["shared range"] += 1
                    else:
                        if n >= len(seen):
                            seen.extend(bytes(n + 1 - len(seen)))
                        if seen[n]:
                            failures["duplicate"] += 1
                        seen[n] = 1
            attempts += 1
        return attempts

    before = previous = snapshot(pid)
    print("baseline", json.dumps(before), flush=True)
    with ThreadPoolExecutor(CLIENTS) as pool:
        futures = [pool.submit(worker, i) for i in range(CLIENTS)]
        origin = last = perf_counter()
        ready.wait()
        for second in range(PERIOD, DURATION + 1, PERIOD):
            sleep(max(0, origin + second - perf_counter()))
            if second == DURATION:
                for future in futures:
                    if not future.result():
                        failures["inactive client"] += 1
            current = snapshot(pid)
            now = perf_counter()
            with lock:
                batch, latency = latency, Counter()
                distinct = len(workers)
                workers.clear()
                errors = sum(failures.values())
            total.update(batch)
            if not batch or current["birth"] != before["birth"]:
                failures["empty interval or master changed"] += 1
            cpu = (current["ticks"] - previous["ticks"]) / ticks / (now - last)
            print("sample", json.dumps(dict(current, second=second,
                  cpu_pct=round(cpu * 100, 2), worker_pids=distinct,
                  requests=sum(batch.values()), errors=errors,
                  rps=round(sum(batch.values()) / (now - last), 1),
                  p95_ms=p95(batch))), flush=True)
            previous, last = current, now

    if len(seen) != counts[0] + 2 or seen.count(1) != counts[0]:
        failures["shared sequence"] += 1
    for i, cookie in enumerate(cookies):
        if call(cookie)[0] != counts[i] + 2:
            failures["persisted session"] += 1
    print("summary", json.dumps(dict(requests=sum(total.values()),
          elapsed=round(last-origin, 3), p95_ms=p95(total),
          errors=failures, idle=snapshot(pid))), flush=True)
    return not failures
