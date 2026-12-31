"""Exercise the actual master with one worker held by an incomplete CGI request."""
import os
import select
import signal
import socket
import subprocess
import tempfile
import unittest
from contextlib import ExitStack
from pathlib import Path
from time import monotonic, sleep

from bench import ENV, PORT, UNIX


class Limits(unittest.TestCase):
    def start(self, stack, address, timeout=3000):
        self.address = address
        self.stack = stack
        self.log = stack.enter_context(tempfile.NamedTemporaryFile())
        args = ["-unix-socket", UNIX] if address == UNIX else ["-listen", str(PORT)]
        self.server = subprocess.Popen(
            ["casper", *args, "-maxchild", "1", "-max-pending", "2",
             "-pending-timeout", str(timeout), "-trace-pending", "-log-file", "/dev/null",
             "-casper"], stderr=self.log, stdout=subprocess.DEVNULL)
        stack.callback(self.stop)
        self.fd = Path(f"/proc/{self.server.pid}/fd")
        end = monotonic() + 5
        while True:
            try:
                self.holder = self.connect()
                break
            except (FileNotFoundError, ConnectionRefusedError):
                if monotonic() >= end or self.server.poll() is not None:
                    raise
                sleep(.02)
        self.await_count(b" -1 0 ", 1)
        self.idle = len(os.listdir(self.fd))

    def stop(self):
        if self.server.poll() is None:
            self.server.terminate()
            try:
                self.server.wait(timeout=4)
            except subprocess.TimeoutExpired:
                self.server.kill()
                self.server.wait()
                raise
        self.assertEqual(self.server.returncode, 0)
        if self.address == UNIX:
            Path(UNIX).unlink(missing_ok=True)

    def await_count(self, marker, count):
        deadline = monotonic() + 3
        while self.trace().count(marker) < count:
            if monotonic() > deadline:
                self.fail(self.trace()[-500:])
            sleep(.005)

    def trace(self):
        return Path(self.log.name).read_bytes()

    def connect(self, token=None):
        family = socket.AF_UNIX if self.address == UNIX else socket.AF_INET
        c = self.stack.enter_context(socket.socket(family))
        c.settimeout(3)
        c.connect(self.address)
        if token:
            self.send(c, token)
        return c

    def send(self, c, token):
        c.sendall(ENV + token + b"\0\0a=1")

    def success(self, c, token):
        with c, c.makefile("rb") as stream:
            self.assertEqual(stream.read().split(b"\r\n\r\n")[-1].strip(), b"casper-ok-" + token)

    def rejected(self, c):
        data = b""
        while b"\r\n\r\n" not in data:
            block = c.recv(512)
            if not block:
                break
            data += block
        c.close()
        self.assertTrue(data.startswith(b"Status: 503 Service Unavailable\r\n"), data)

    def release(self):
        self.send(self.holder, b"holder")
        self.success(self.holder, b"holder")

    def test_capacity_fifo_and_recovery(self):
        for addr in [UNIX, ("127.0.0.1", PORT)]:
            with self.subTest(addr=addr), ExitStack() as cleanup:
                self.start(cleanup, addr)
                first = self.connect()
                second = self.connect(b"second")
                self.await_count(b" 1 2 ", 1)
                for _ in range(25):
                    self.rejected(self.connect())
                self.await_count(b"CASPER_REJECT full", 25)
                deadline = monotonic() + 1
                while len(os.listdir(self.fd)) > self.idle + 2:
                    if monotonic() >= deadline:
                        self.fail("Master retained descriptors after refusals")
                    sleep(.005)
                self.release()
                self.await_count(b" -1 1 ", 1)
                self.assertEqual(self.trace().count(b" -1 0 "), 1)
                self.assertFalse(select.select([second], [], [], .05)[0])
                self.send(first, b"first")
                self.success(first, b"first")
                self.success(second, b"second")
                self.success(self.connect(b"again"), b"again")
                self.assertNotIn(b" 1 3 ", self.trace())

    def test_expiry(self):
        for addr in [UNIX, ("127.0.0.1", PORT)]:
            for sig in (None, signal.SIGTERM, signal.SIGHUP):
                with self.subTest(addr=addr, sig=sig), ExitStack() as cleanup:
                    self.start(cleanup, addr, 150)
                    start = monotonic()
                    queued = self.connect(b"late")
                    self.await_count(b" 1 1 ", 2)
                    if sig:
                        self.server.send_signal(sig)
                    self.rejected(queued)
                    self.assertGreaterEqual(monotonic() - start, .145)
                    self.assertLess(monotonic() - start, 1)
                    self.await_count(b"CASPER_REJECT timeout", 1)
                    self.release()
                    if sig:
                        self.assertEqual(self.server.wait(timeout=3), 0)
                    else:
                        self.success(self.connect(b"again"), b"again")

    def test_invalid_options(self):
        for flag in ("-pending-timeout", "-max-pending"):
            for value in ([], ["0"], ["-1"], ["abc"], ["1a"], ["1000000000"]):
                result = subprocess.run(["casper", "-qonerror", flag, *value], timeout=3,
                                        stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
                self.assertEqual(result.returncode, 1, (flag, value))
                self.assertIn(flag.encode(), result.stdout)


if __name__ == "__main__":
    unittest.main(verbosity=2)
