"""Probe Apache mod_wcl against a saturated Casper, one HTTP request at a time."""
from collections import Counter
from contextlib import contextmanager
from http.client import HTTPConnection
from pathlib import Path
import socket
import sys
import subprocess
from tempfile import NamedTemporaryFile
from time import monotonic, sleep

from bench import ENV, UNIX, PORT

PROBE = sys.argv[1:] == ['probe']
CONF = """ServerRoot /etc/apache2
ServerName localhost
DefaultRuntimeDir /tmp
PidFile /tmp/apache.pid
ErrorLog /tmp/apache.log
Listen 127.0.0.1:8080
LoadModule mpm_event_module /usr/lib/apache2/modules/mod_mpm_event.so
LoadModule authz_core_module /usr/lib/apache2/modules/mod_authz_core.so
LoadModule wcl_module /usr/lib/apache2/modules/mod_wcl.so
User www-data
Group www-data
DocumentRoot /srv/casper/load
<Location />
 Require all granted
 WclFileFilter *.wcl
 WclCasperIp {host}
 WclCasperPort 10000
 WclUserEnv REQUEST_ID apache
 WclUserEnv WCL_AVOID_GZIP 1
</Location>
"""


def until(test):
    end = monotonic() + 4
    while not test():
        if monotonic() > end:
            raise TimeoutError(Path("/tmp/apache.log").read_text()[-500:])
        sleep(.01)


@contextmanager
def service(args, log=None):
    p = subprocess.Popen(args, stderr=log)
    try:
        yield p
    finally:
        p.terminate()
        if p.wait(timeout=6):
            raise RuntimeError(args)


def http(delay=None):
    c = HTTPConnection("127.0.0.1", 8080, timeout=5)
    try:
        c.putrequest("POST", "/index.wcl")
        c.putheader("Content-Type", "application/x-www-form-urlencoded")
        c.putheader("Content-Length", "3")
        c.endheaders()
        if delay:
            delay()
        c.send(b"a=1")
        response = c.getresponse()
        body = response.read()
        if response.status == 200 and b"casper-ok-" not in body:
            raise RuntimeError(body[:300])
        if response.status == 503:
            assert not body
            assert response.getheader("Content-Type") == "text/plain"
        if response.status not in (200, 503):
            raise RuntimeError((response.status, body[:300]))
        return str(response.status)
    finally:
        c.close()


def test(unix):
    print("instrumented" if PROBE else "original")
    host = UNIX if unix else "127.0.0.1"
    addr = UNIX if unix else (host, PORT)
    args = ["-unix-socket", UNIX] if unix else ["-listen", str(PORT)]
    Path("/tmp/http.conf").write_text(CONF.format(host=host))
    if PROBE:
        conf = Path("/tmp/http.conf")
        conf.write_text(conf.read_text().replace("/usr/lib/apache2/modules/mod_wcl.so",
                                                "/tmp/probe/.libs/mod_wcl.so"))
    def errors():
        return Counter(line for line in Path("/tmp/apache.log").read_text().splitlines()
                       if "WCL_SEND" in line)
    with NamedTemporaryFile() as log, service(
        ["casper", *args, "-maxchild", "1", "-max-pending", "1",
         "-pending-timeout", "800", "-trace-pending", "-log-file", "/dev/null", "-casper"], log
    ), service(["apache2", "-X", "-f", "/tmp/http.conf"]) as apache:
        def count(marker):
            return Path(log.name).read_bytes().count(marker)
        def ready():
            if apache.poll() is not None:
                raise RuntimeError("Apache stopped")
            try:
                return http() == "200"
            except ConnectionRefusedError:
                return False
        until(ready)
        with socket.socket(socket.AF_UNIX if unix else socket.AF_INET) as holder:
            holder.settimeout(4)
            holder.connect(addr)
            until(lambda: count(b" -1 0 ") >= 2)
            before = errors()
            expiry = http()
            print(host, "expiry", expiry, errors() - before)
            assert expiry == "503"
            before = errors()
            late = http(lambda: until(lambda: count(b"CASPER_REJECT timeout") == 2))
            print(host, "late POST", late, errors() - before)
            assert late == "503"
            if PROBE:
                assert errors() - before == Counter({"WCL_SEND Broken pipe": 1})
            with socket.socket(holder.family) as queued:
                queued.settimeout(4)
                queued.connect(addr)
                until(lambda: count(b" 1 1 ") >= 5)
                before = errors()
                results = Counter(http() for _ in range(30))
                print(host, "full", results, errors() - before)
                if PROBE:
                    assert (errors() - before)["WCL_SEND Broken pipe"] > 0
                assert results == Counter({"503": 30})
                assert count(b"CASPER_REJECT full") == 30
                assert queued.recv(512).startswith(b"Status: 503")
            holder.sendall(ENV + b"holder\0\0a=1")
            with holder.makefile("rb") as stream:
                assert b"casper-ok-holder" in stream.read()
        assert http() == "200"
        print(host, "recovered")


for transport in (True, False):
    test(transport)
