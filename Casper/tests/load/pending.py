"""Reconstruct the master's FIFO from its monotonic transition log."""
from collections import deque
from math import ceil


def summarize(trace, expected):
    arrivals = deque()
    waits = []
    peak = full = behind = 0
    last = None
    for line in trace:
        if not line.startswith(b"CASPER_PENDING "):
            continue
        _, stamp, delta, depth, active = line.split()
        stamp, delta, depth, active = map(int, (stamp, delta, depth, active))
        if last is not None and stamp < last:
            raise ValueError("non-monotonic queue timestamps")
        last = stamp
        if delta == 1:
            behind += bool(arrivals)
            full += active == 5
            arrivals.append(stamp)
            peak = max(peak, depth)
        elif delta == -1 and arrivals:
            waits.append((stamp - arrivals.popleft()) / 1e6)
        else:
            raise ValueError("unmatched queue transition")
        if depth != len(arrivals):
            raise ValueError("inconsistent pending length")
    if arrivals or len(waits) != expected:
        raise ValueError(f"{len(waits)} departures for {expected} requests, {len(arrivals)} pending")
    waits.sort()
    return dict(pending_peak=peak, arrived_behind=behind, five_slots_at_arrival=full,
                wait_median_ms=round(waits[ceil(len(waits) / 2) - 1], 3),
                wait_p95_ms=round(waits[ceil(.95 * len(waits)) - 1], 3),
                wait_max_ms=round(waits[-1], 3),
                wait_ge_100ms=sum(t >= 100 for t in waits))
