"""Contrôle l'ordre d'accès à la session dans une pile Docker éphémère."""

from concurrent.futures import ThreadPoolExecutor, wait
from subprocess import check_output
import unittest
from pathlib import Path
import os
import time

import regression


LOCAL = os.getenv("WCL_TEST_DIR")


def shell(command, *args):
    return check_output(["docker", "compose", "exec", "-T", "wcl", "sh", "-ec",
                         command, "probe", *args], timeout=7, text=True).strip()


def ready(gate):
    if LOCAL:
        for _ in range(200):
            if (Path(LOCAL) / (gate + ".ready")).exists():
                return
            time.sleep(0.02)
        raise TimeoutError(gate)
    shell('for i in $(seq 1 200); do test ! -f "/tmp/$1.ready" || exit 0; '
          'sleep 0.02; done; exit 1', gate)


class SessionLocks(unittest.TestCase):
    def setUp(self):
        if LOCAL:
            for marker in ("next.ready", "holder.ready", "holder.go"):
                (Path(LOCAL) / marker).unlink(missing_ok=True)
        else:
            shell("rm -f /tmp/next.ready /tmp/holder.ready /tmp/holder.go")
        self.client = regression.WclTests()
        self.cookie = self.client.visit(1)

    def observe(self, mode, cookie=None):
        _, body = self.client.request("/probe.wcl?mode=" + mode, cookie or self.cookie)
        pid, count = map(int, body.split())
        return count

    def ordered(self, mode, second="next"):
        name = "/tmp/WCL_SESSION-" + self.cookie.split("=")[1] + ".session"
        def size_on_disk():
            if LOCAL:
                return (Path(LOCAL) / Path(name).name).stat().st_size
            return int(shell('stat -c %s "$1"', name))

        with ThreadPoolExecutor(max_workers=2) as pool:
            first = pool.submit(self.observe, mode)
            try:
                ready("holder")
                size = size_on_disk()
                self.assertGreater(size, 0)
                other = pool.submit(self.observe, second)
                ready("next")
                if mode == "snapshot":
                    self.assertEqual(other.result(timeout=3), 2)
                else:
                    self.assertFalse(wait([other], timeout=0.25).done)
                    self.assertEqual(size_on_disk(), size)
                    self.client.visit(1)  # Une autre session reste disponible.
            finally:
                if LOCAL:
                    (Path(LOCAL) / "holder.go").touch()
                else:
                    shell("touch /tmp/holder.go")
            return first.result(), other.result()

    def test_writer_waits_before_load(self):
        self.assertEqual(self.ordered("hold"), (2, 3))
        self.assertEqual(self.observe("inspect"), 3)

    def test_reader_waits_for_commit(self):
        self.assertEqual(self.ordered("hold", "inspect"), (2, 2))

    def test_snapshot_releases_lock(self):
        self.assertEqual(self.ordered("snapshot"), (1, 2))
        self.assertEqual(self.observe("inspect"), 2)

    def test_manual_save_keeps_lock(self):
        self.assertEqual(self.ordered("manual"), (2, 3))

    def test_no_autosave_discards_change(self):
        self.assertEqual(self.ordered("nosave"), (2, 2))


if __name__ == "__main__":
    unittest.main(verbosity=2)
