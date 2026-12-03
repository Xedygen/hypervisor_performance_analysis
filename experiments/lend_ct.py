#!/usr/bin/env python3
"""Guest cyclictest windows split by phase for pi_lend_ct.sh (TODO A3).

A window's line arrives right after the window ends, so a window counts for a
phase when [arrival - secs - slack, arrival] lies inside it; windows that
straddle a phase change are dropped. Prints per phase: windows, samples,
mean of window averages, p99 and max of window maxima, samples over the
deadline (us).
    experiments/lend_ct.py results/pi5-lend/lend-ct/none [secs]
"""
import statistics
import sys

SLACK = 0.3  # cyclictest restart + the driver's 100 ms console poll


def phases(markers):
    out, cur = [], None
    for ln in markers:
        f = ln.split()
        if len(f) >= 3 and f[1] == "PHASE":
            t = float(f[0])
            if cur:
                out.append((cur[0], cur[1], t))
            cur = (f[2], t) if f[2] != "end" else None
    return out


def windows(console):
    for ln in console:
        f = ln.split()
        if len(f) == 7 and f[1] == "L":
            yield float(f[0]), [int(x) for x in f[2:]]


def split(ph, wins, secs):
    rows = {}
    for t, (n, _mn, av, mx, over) in wins:
        for name, a, b in ph:
            if a <= t - secs - SLACK and t <= b:
                rows.setdefault(name, []).append((n, av, mx, over))
    return rows


def report(rows):
    lines = []
    for name, r in sorted(rows.items()):
        mx = sorted(x[2] for x in r)
        lines.append((name, len(r), sum(x[0] for x in r),
                      statistics.mean(x[1] for x in r),
                      mx[min(len(mx) - 1, int(len(mx) * 0.99))], mx[-1],
                      sum(x[3] for x in r)))
    return lines


def demo():
    m = ["10.0 PHASE idle 1", "20.0 PHASE move 1", "30.0 PHASE end"]
    c = ["12.0 L 1000 1 2 10 0", "20.5 L 1000 1 2 99 0",  # straddles: dropped
         "22.0 L 1000 1 3 40 0", "29.9 L 1000 1 4 150 2"]
    r = report(split(phases(m), windows(c), 1))
    assert r == [("idle", 1, 1000, 2, 10, 10, 0),
                 ("move", 2, 2000, 3.5, 150, 150, 2)], r


if __name__ == "__main__":
    demo()
    if len(sys.argv) < 2:
        sys.exit(0)
    d, secs = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 1
    with open(f"{d}/markers.log") as mk, open(f"{d}/console.log", errors="replace") as co:
        rows = split(phases(mk), windows(co), secs)
    print("phase  windows  samples   avg   p99max  max  over")
    for name, w, n, av, p99, mx, over in report(rows):
        print(f"{name:6} {w:7} {n:8} {av:6.2f} {p99:6} {mx:5} {over:5}")
