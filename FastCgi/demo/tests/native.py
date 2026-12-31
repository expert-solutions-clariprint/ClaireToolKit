"""Lance la suite WCL/FastCGI avec CLAIRE et Nginx natifs sur macOS."""
from contextlib import contextmanager
import os
from pathlib import Path
import shutil
import signal
import socket
import subprocess as sp
import sys
import tempfile
import time

DEMO = Path(__file__).resolve().parents[1]
ROOT = DEMO.parents[1]


@contextmanager
def server(args, log):
    process = sp.Popen(args, start_new_session=True, stdout=log, stderr=log)
    try:
        yield process
    finally:
        # Arrêter le maître avant ses enfants pour éviter le remplacement des workers.
        if process.poll() is None:
            process.terminate()
        try:
            process.wait(timeout=2)
        except sp.TimeoutExpired:
            process.kill()
            process.wait(timeout=2)
        finally:
            try:
                os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass


def run(work):
    os.chdir(DEMO)
    os.environ["CLAIRE_LIBS"] = str(work)
    for mod in ("Sys", "Zlib", "Openssl", "Http", "FastCgi", "Wcl"):
        folder = work / mod
        shutil.copytree(ROOT / mod, folder, ignore=shutil.ignore_patterns(
            "Darwin-*", "Linux-*", "csrc", "demo", "*.o", "*.so"))
        args = ["claire", "-s", "6", "6", "-qonerror", "-os", "3", "-cls"]
        sp.run(args + (["-cm"] if mod == "Wcl" else []), cwd=folder, check=True)
    binary, = work.glob("Wcl/Darwin-*/Wcl")
    watching = sys.argv[1:] == ["--watch-dev"]
    if watching:
        shutil.copy2(binary, work / "one")
        source = work / "Wcl/source/cgi.cl"
        hook = "FastCgi/params_to_env(p),"
        source.write_text(source.read_text().replace(hook, hook + ' setenv("FCGI_TEST_VERSION=two"),'))
        sp.run(args + ["-cm"], cwd=work / "Wcl", check=True)
        binary.rename(work / "two")
        binary = work / "server"
        shutil.copy2(work / "one", binary)
    nginx = shutil.which(os.getenv("WCL_NGINX", "nginx"))
    if not nginx:
        raise SystemExit("Définir WCL_NGINX avec le chemin du binaire Nginx")
    sp.run(["file", "-L", str(binary), nginx], check=True)
    sp.run([binary, "-qonerror", "-f", work / "Wcl/tests/test.cl", "-q"], check=True)
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = str(sock.getsockname()[1])
    os.environ.update(WCL_PORT=port, WCL_NATIVE_BIN=str(binary), WCL_TEST_DIR=str(work))
    endpoint = str(work / "wcl.sock")
    parts = []
    for path, root in [("nginx.conf", DEMO), ("tests/nginx.conf", DEMO / "tests/scripts")]:
        conf = Path(path).read_text().replace("listen 80;", f"listen 127.0.0.1:{port};")
        conf = conf.replace("/srv/demo", str(root)).replace("/srv/tests", str(root))
        conf = conf.replace(" /tmp;", f" {work};").replace("wcl:9000", "unix:" + endpoint)
        parts.append(conf.replace("include fastcgi_params;", "include params;"))
    (work / "params").write_text("".join(
        f"fastcgi_param {name} ${name.lower()};\n" for name in
        "REQUEST_METHOD QUERY_STRING CONTENT_TYPE CONTENT_LENGTH DOCUMENT_ROOT SERVER_PROTOCOL".split()
    ) + "fastcgi_param SCRIPT_NAME $fastcgi_script_name;\n")
    (work / "logs").mkdir()
    (work / "nginx.conf").write_text("daemon off; events {} http {\n" + "\n".join(parts) + "}\n")
    with (work / "services.log").open("w") as log:
        try:
            sys.dont_write_bytecode = True
            import lifecycle
            command = [binary, "-wcl-fastcgi", "-cgi-socket", endpoint, "-fastcgi"]
            if watching:
                command.insert(1, "-watch-dev")
            with server(command, log) as master, \
                 server([nginx, "-p", str(work) + "/", "-c", "nginx.conf"], log):
                for _ in range(100):
                    if Path(endpoint).exists() and (work / "logs/nginx.pid").exists():
                        break
                    time.sleep(0.05)
                sp.run(["sh", "test.sh"], check=True)
                if watching:
                    import watch
                    watch.check(lifecycle.Master(master))
                    return
                for test in ("regression", "session_probe"):
                    sp.run([sys.executable, "-B", f"tests/{test}.py"], check=True)
                lifecycle.check(lifecycle.Master(master), "graceful")
                for mode in ("force", "timeout", "idle"):
                    with server(command, log) as extra:
                        lifecycle.until(lambda: Path(endpoint).exists())
                        lifecycle.check(lifecycle.Master(extra), mode)
        except Exception:
            for path in (work / "services.log", work / "logs/error.log"):
                if path.exists():
                    print(path.read_text(errors="replace")[-1200:], file=sys.stderr)
            raise


if __name__ == "__main__":
    if sys.argv[1:] not in ([], ["--watch-dev"]):
        raise SystemExit("Usage: python3 tests/native.py [--watch-dev]")
    with tempfile.TemporaryDirectory(prefix="wcl-", dir="/tmp") as directory:
        run(Path(directory))
