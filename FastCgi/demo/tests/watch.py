"""Publish real WCL binaries atomically inside the isolated test server."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import shutil
import signal
import time

from lifecycle import Master, until
from regression import WclTests
from session_probe import LOCAL, ready, shell


def publish(version):
    if LOCAL:
        temp = Path(LOCAL) / "replacement"
        if version == "crash":
            temp.write_text('#!/bin/sh\ntouch "$(dirname "$0")/started"\nkill -KILL $$\n')
            temp.chmod(0o700)
        elif version == "broken":
            temp.write_bytes(b"not an executable")
            temp.chmod(0o700)
        else:
            shutil.copy2(Path(LOCAL) / version, temp)
        temp.replace(Path(LOCAL) / "server")
    else:
        shell('''cd /opt/watch
            case "$1" in
                crash) printf '%s\\n' '#!/bin/sh' 'touch /opt/watch/started' 'kill -KILL $$' >new; chmod +x new ;;
                broken) echo invalid >new; chmod +x new ;;
                one) cp /usr/local/bin/wcl-demo new ;;
                two) cp /usr/local/bin/wcl-two new ;;
            esac
            mv new server''', version)


def identity(master):
    if LOCAL:
        return master.process.pid, (Path(LOCAL) / "wcl.sock").stat().st_ino
    return shell('readlink /proc/1/fd/* | grep "^socket:"')


def check(master):
    client = WclTests()

    def version():
        return client.request("/version.wcl")[1].strip()

    client.assertEqual(version(), b"one")
    original = identity(master)
    cookie = client.visit(1)
    with ThreadPoolExecutor(max_workers=2) as pool:
        active = pool.submit(client.request, "/probe.wcl?mode=hold", cookie)
        ready("holder")
        try:
            publish("two")
            until(lambda: len(master.workers()) == 1)
            queued = pool.submit(version)
            time.sleep(0.15)
            client.assertFalse(queued.done())
        finally:
            if LOCAL:
                (Path(LOCAL) / "holder.go").touch()
            else:
                shell("touch /tmp/holder.go")
        client.assertEqual(active.result()[1].split()[1], b"2")
        client.assertEqual(queued.result(), b"two")
    client.assertEqual(identity(master), original)
    client.visit(3, cookie)
    print("Binaire recompilé, socket, requêtes et session OK", flush=True)

    for candidate, expected in (("broken", b"two"), ("crash", b"two"), ("one", b"one")):
        until(lambda: len(master.workers()) == 5)
        previous = master.workers()
        publish(candidate)
        until(lambda: not master.workers().intersection(previous))
        client.assertEqual(version(), expected)
        client.assertEqual(identity(master), original)
        if candidate == "crash":
            if LOCAL:
                client.assertTrue((Path(LOCAL) / "started").exists())
            else:
                shell("test -f /opt/watch/started")
            client.visit(4, cookie)
            until(lambda: len(master.workers()) == 5)
            stable = master.workers()
            time.sleep(1.3)
            client.assertEqual(master.workers(), stable)
        print(f"Remplacement {candidate} OK", flush=True)
    master.send(signal.SIGTERM)
    master.stopped()


if __name__ == "__main__":
    check(Master())
