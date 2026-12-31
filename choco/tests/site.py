"""Run the snippets exactly as downloaded, using a local Choco checkout."""
import argparse
import html
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
mode = parser.add_mutually_exclusive_group()
mode.add_argument("--native", type=Path)
mode.add_argument("--binary", type=Path)
args = parser.parse_args()
loader = ["-dynload", str(args.native.resolve(strict=True))] if args.native else ["-f", "init.cl"]
command = ([str(args.binary.resolve(strict=True)), "-x"] if args.binary else
           ["claire", "-qonerror", *loader, "-eval", "begin(choco)", "-f"])
page = (root / "site/index.html").read_text()
cases = re.findall(r'<article id="([^"]+)">.*?<pre><code>(.*?)</code></pre>\s*<samp>(.*?)</samp>', page, re.S)
if len(cases) != 4:
    raise SystemExit("Expected four runnable examples")
with tempfile.TemporaryDirectory() as folder:
    path = Path(folder) / "exemple.cl"
    for name, code, expected in cases:
        path.write_text(html.unescape(code) + "\n")
        result = subprocess.run(command + [str(path)] + ([] if args.binary else ["-q"]), cwd=root, capture_output=True,
                                text=True, timeout=30, check=True)
        if result.stdout.strip() != expected:
            raise SystemExit(f"{name}: expected {expected}, got {result.stdout} {result.stderr}")
        print(name, expected)

script = (root / "site/assets/main.js").read_text()
solutions = script.split('const solutions = `', 1)[1].split('`', 1)[0].split()
if len(solutions) != 92 or len(set(solutions)) != 92:
    raise SystemExit("Expected 92 distinct placements")
for rows in solutions:
    if sorted(rows) != list("12345678") or any(
        len({int(r) + k*i for i, r in enumerate(rows)}) != 8 for k in (-1, 1)
    ):
        raise SystemExit(f"Invalid placement: {rows}")
print("92 distinct placements verified")
