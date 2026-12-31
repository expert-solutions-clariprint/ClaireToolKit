"""Measure select overlap with application queue residence, in monotonic ns."""
from bisect import bisect_left
from math import ceil
from time import perf_counter, sleep

from pending import summarize


def read_batch(trace, expected):
    # The HTTP response can finish before the master collects the child.
    deadline = perf_counter() + 3
    lines = []
    collected = 0
    while collected < expected:
        for line in trace:
            lines.append(line)
            collected += line.startswith(b"REAP ")
        if collected == expected:
            break
        if perf_counter() >= deadline:
            raise ValueError(f"Only {collected}/{expected} children collected")
        sleep(.005)
    return analyze(lines, expected)


def analyze(lines, expected):
    result = summarize(lines, expected)
    exits = {}
    delays = []
    depth = last = area = blocked_area = 0
    polls = quiet = waitable = 0
    blocked_ns = waitable_ns = 0
    quiet_intervals = []
    finished = []
    for line in lines:
        fields = line.split()
        if not fields:
            continue
        if fields[0] == b"CASPER_PENDING":
            stamp, _, new_depth, _ = map(int, fields[1:])
            area += depth * (stamp - last)
            last, depth = stamp, new_depth
        elif fields[0] == b"SELECT":
            begin, end, size, ready, pid = map(int, fields[1:])
            if not (size == depth > 0 and last <= begin <= end):
                raise ValueError("Invalid select interval")
            polls += 1
            blocked_ns += end - begin
            blocked_area += size * (end - begin)
            if not ready:
                quiet += 1
                quiet_intervals.append((begin, end))
            if pid:
                waitable += 1
                waitable_ns += end - begin
        elif fields[0] == b"FINISH":
            stamp, pid = map(int, fields[1:])
            finished.append(stamp)
            exits[pid] = stamp
        elif fields[0] == b"REAP":
            stamp, pid = map(int, fields[1:])
            delays.append(stamp - exits.pop(pid))
    if (len(delays) != expected or exits or min(delays) < 0 or blocked_area > area
            or (result["pending_peak"] > 5 and not polls)):
        raise ValueError("Incomplete scheduler trace")

    def p95_ms(values):
        return round(sorted(values)[ceil(len(values) * .95) - 1] / 1e6, 3) if values else None

    # Count the remaining part of each quiet wait once, even if several
    # children finish during it. A finish marker precedes actual kernel exit.
    finished.sort()
    tails = []
    for begin, end in quiet_intervals:
        i = bisect_left(finished, begin)
        if i < len(finished) and finished[i] < end:
            tails.append(end - finished[i])
    result.update(quiet_with_finish=len(tails), tail_ms=round(sum(tails) / 1e6, 3),
                  tail_p95_ms=p95_ms(tails),
                  select_calls=polls, no_ready=quiet, no_ready_p95_ms=p95_ms([b - a for a, b in quiet_intervals]),
                  select_ms=round(blocked_ns / 1e6, 3), waitable_before=waitable,
                  waitable_select_ms=round(waitable_ns / 1e6, 3),
                  queue_ms=round(area / 1e6, 3), overlap_ms=round(blocked_area / 1e6, 3),
                  overlap_pct=round(100 * blocked_area / area, 2) if area else 0,
                  finish_reap_p95_ms=p95_ms(delays))
    return result
