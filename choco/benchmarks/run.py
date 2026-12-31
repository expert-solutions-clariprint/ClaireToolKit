#!/usr/bin/env python3
"""Compare Choco with propagation statistics switched off and on (macOS/Linux)."""
import argparse
import csv
import os
from pathlib import Path
import platform
import re
from statistics import median
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
# Parameter and independent reference value (number of solutions or minimum).
CASES = {"queens8": (8, 92), "queens9": (9, 352), "queens10": (10, 724),
         "magic3": (0, 8), "cutting": (-1, 4)}
METRICS = ["result", "solutions", "nodes", "backtracks", "solver_ms",
           "bounds", "removals", "instantiations", "constraints", "contradictions"]
PATTERN = re.compile(r"(\d+),(\d+),nodes=(\d+),backs=(\d+),ms=(\d+)" + r",(\d+)" * 5)


def sample(loader, case, enabled):
    param, expected = CASES[case]
    args = ["claire", "-qonerror", *loader, "-eval", "begin(choco)",
            "-f", "tests/regression.cl", "-f", "benchmarks/measure.cl",
            "-eval", f"(benchmarkSearch({param},{str(enabled).lower()}))", "-q"]
    # wait4 reports the peak of this child only, unlike RUSAGE_CHILDREN.
    with tempfile.TemporaryFile() as output:
        actions = [(os.POSIX_SPAWN_DUP2, output.fileno(), fd) for fd in (1, 2)]
        start = time.perf_counter_ns()
        pid = os.posix_spawnp(args[0], args, os.environ, file_actions=actions)
        _, status, usage = os.wait4(pid, 0)
        wall_ms = (time.perf_counter_ns() - start) / 1e6
        output.seek(0)
        text = output.read().decode(errors="replace").strip()
    match = PATTERN.fullmatch(text)
    if status or not match:
        raise SystemExit(f"{case}: CLAIRE failed or returned unexpected data\n{text}")
    row = dict(zip(METRICS, map(int, match.groups())))
    if row["result"] != expected or not row["solutions"]:
        raise SystemExit(f"{case}: expected {expected}, got {row}")
    row["wall_ms"] = round(wall_ms, 3)
    row["rss_kib"] = usage.ru_maxrss // (1024 if sys.platform == "darwin" else 1)
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", type=Path, help="path to the compiled Choco library")
    parser.add_argument("--runs", type=int, default=5, help="measured runs per mode")
    parser.add_argument("--cases", choices=CASES, nargs="+", default=list(CASES))
    args = parser.parse_args()
    if args.runs < 1:
        parser.error("--runs must be positive")
    loader = ["-dynload", str(args.native.resolve(strict=True))] if args.native else ["-f", "init.cl"]
    os.chdir(ROOT)
    writer = csv.DictWriter(sys.stdout, lineterminator="\n", fieldnames=[
        "platform", "mode", "case", "run", "stats", *METRICS, "wall_ms", "rss_kib"])
    writer.writeheader()
    for case in args.cases:
        times = {False: [], True: []}
        reference = {}
        # Exclude one warm-up pair. Alternate the order to reduce drift.
        for run in range(args.runs + 1):
            for enabled in ([False, True] if run % 2 == 0 else [True, False]):
                row = sample(loader, case, enabled)
                for key in METRICS:
                    if key == "solver_ms" or (not enabled and key in METRICS[5:]):
                        continue
                    if reference.setdefault(key, row[key]) != row[key]:
                        raise SystemExit(f"{case}: inconsistent {key} at run {run}")
                if enabled and not row["constraints"]:
                    raise SystemExit(f"{case}: no constraint events measured")
                if not run:
                    continue
                times[enabled].append(row["solver_ms"])
                if not enabled:
                    for key in METRICS[5:]:
                        row[key] = ""
                writer.writerow(dict(row, platform=f"{sys.platform}-{platform.machine()}",
                                     mode="native" if args.native else "source",
                                     case=case, run=run, stats=int(enabled)))
        print(f"{case}: median solver ms off={median(times[False])} on={median(times[True])}",
              file=sys.stderr)


if __name__ == "__main__":
    main()
