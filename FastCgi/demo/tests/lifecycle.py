"""Signal tests against the isolated WCL server, after the HTTP suite."""
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import signal
import subprocess as sp
import time

import regression
from session_probe import LOCAL, ready, shell


def until(predicate, seconds=4):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        if predicate():
            return
        time.sleep(0.05)
    raise AssertionError("Délai dépassé en attendant la transition du serveur")


class Master:
    def __init__(self, process=None):
        self.process = process
        if not process:
            if not os.environ.get("COMPOSE_PROJECT_NAME", "").startswith("claire-fcgi-check-"):
                raise RuntimeError("Utiliser tests/run.sh dans la pile éphémère")
            self.container = sp.check_output(
                ["docker", "compose", "ps", "-q", "wcl"], text=True).strip()

    def workers(self):
        if self.process:
            rows = sp.check_output(["ps", "-axo", "pid=,ppid="], text=True)
            return {int(pid) for pid, parent in map(str.split, rows.splitlines())
                    if int(parent) == self.process.pid}
        return set(map(int, shell("cat /proc/1/task/1/children").split()))

    def send(self, sig, child=None):
        if self.process:
            os.kill(child or self.process.pid, sig)
        else:
            shell('kill -"$1" "$2"', sig.name[3:], str(child or 1))

    def stopped(self):
        if self.process:
            regression.WclTests().assertEqual(self.process.wait(timeout=4), 0)
            if (Path(LOCAL) / "wcl.sock").exists():
                raise AssertionError("Socket Unix laissé après arrêt")
            try:
                os.killpg(self.process.pid, 0)
            except ProcessLookupError:
                return
            raise AssertionError("Processus enfant restant")
        status = sp.check_output(["docker", "wait", self.container], timeout=5, text=True)
        regression.WclTests().assertEqual(status.strip(), "0")


def check(master, mode):
    client = regression.WclTests()
    until(lambda: len(master.workers()) == 5)
    if mode == "idle":
        master.send(signal.SIGINT)
        master.stopped()
        print("SIGINT à vide OK", flush=True)
        return
    cookie = client.visit(1)
    until(lambda: len(master.workers()) == 5)
    if mode == "graceful":
        previous = master.workers()
        victim = min(previous)
        master.send(signal.SIGKILL, victim)
        until(lambda: len(master.workers()) == 5 and victim not in master.workers())
        print("Remplacement après perte d’un enfant OK", flush=True)

    def hold(status=200):
        if LOCAL:
            for marker in ("holder.ready", "holder.go"):
                (Path(LOCAL) / marker).unlink(missing_ok=True)
        else:
            shell("rm -f /tmp/holder.ready /tmp/holder.go")
        future = pool.submit(client.request, "/probe.wcl?mode=hold", cookie, status=status)
        ready("holder")
        return future

    def finish(future):
        if LOCAL:
            (Path(LOCAL) / "holder.go").touch()
        else:
            shell("touch /tmp/holder.go")
        client.assertEqual(int(future.result(timeout=3)[1].split()[1]), 2)

    with ThreadPoolExecutor(max_workers=1) as pool:
        if mode == "graceful":
            request = hold()
            previous = master.workers()
            master.send(signal.SIGHUP)
            until(lambda: len(master.workers() & previous) == 1 and len(master.workers()) == 5)
            client.visit(1)
            finish(request)
            client.visit(3, cookie)
            print("SIGHUP pendant traitement et maintien du service OK", flush=True)
            cookie = client.visit(1)
        request = hold(200 if mode == "graceful" else 502)
        start = time.monotonic()
        master.send(signal.SIGTERM)
        until(lambda: len(master.workers()) == 1)
        client.assertFalse(request.done())
        if mode == "graceful":
            finish(request)
        else:
            if mode == "force":
                master.send(signal.SIGTERM)
            request.result(timeout=7)
            elapsed = time.monotonic() - start
            if mode == "timeout":
                client.assertGreaterEqual(elapsed, 4.9)
            else:
                client.assertLess(elapsed, 4)
        master.stopped()
        print(f"SIGTERM {mode} OK", flush=True)


if __name__ == "__main__":
    master = Master()
    for mode in ("graceful", "force", "timeout", "idle"):
        if mode != "graceful":
            sp.run(["docker", "start", master.container], check=True)
            until(lambda: len(master.workers()) == 5)
        check(master, mode)
