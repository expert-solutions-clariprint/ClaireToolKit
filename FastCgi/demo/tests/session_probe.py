"""Observations sur des sessions synthétiques dans la pile Compose éphémère."""

from concurrent.futures import ThreadPoolExecutor
from subprocess import check_output

from regression import WclTests


def shell(command, *args):
    return check_output(["docker", "compose", "exec", "-T", "wcl", "sh", "-ec",
                         command, "probe", *args], timeout=7, text=True).strip()


def ready(gate):
    shell('until test -f "/tmp/$1.ready"; do sleep 0.02; done', gate)


def release(gate):
    shell('touch "/tmp/$1.go"', gate)


def observe(mode, cookie):
    _, body = client.request("/probe.wcl?mode=" + mode, cookie)
    pid, count = map(int, body.split())
    return pid, count


def new_session():
    shell("rm -f /tmp/reader.ready /tmp/reader.go /tmp/holder.ready /tmp/holder.go")
    return client.visit(1)


def scenario(mode):
    cookie = new_session()
    with ThreadPoolExecutor(max_workers=2) as pool:
        reader = pool.submit(observe, mode, cookie)
        ready("reader")
        client.visit(2, cookie)
        before = observe("inspect", cookie)[1]
        release("reader")
        pid, loaded = reader.result()
        after = observe("inspect", cookie)[1]
        print(f"{mode:8} PID {pid} | A a chargé {loaded} | après B {before} | après A {after}")


def truncation():
    cookie = new_session()
    filename = "/tmp/WCL_SESSION-" + cookie.split("=")[1] + ".session"
    with ThreadPoolExecutor(max_workers=2) as pool:
        writer = pool.submit(observe, "write", cookie)
        ready("reader")
        holder = pool.submit(observe, "hold", cookie)
        ready("holder")
        try:
            before = shell('stat -c %s "$1"', filename)
            release("reader")
            during = shell('sleep 0.25; stat -c %s "$1"', filename)
            waiting = not writer.done()
        finally:
            release("holder")
        holder.result()
        writer.result()
        after = shell('stat -c %s "$1"', filename)
        print(f"Fichier en octets | avant {before} | sous verrou {during} | après {after}")
        print(f"Écriture encore en attente pendant la mesure : {waiting}")


if __name__ == "__main__":
    client = WclTests()
    for name in ("write", "late", "read", "nosave"):
        scenario(name)
    truncation()
