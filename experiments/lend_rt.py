#!/usr/bin/env python3
"""Summarise a lending phase 3 run (experiments/pi_lend_req.sh with rt=1).

Usage: lend_rt.py <dir with console.log and markers.log> [run]
Takes the run-th START..END pair in markers.log (default: the last one). Guest cyclictest windows
(L lines) are split by the guest's "P idle" / "P lend" markers; b lines give
the burst time with the lent core (granted) and without it (refused).
"""
import statistics
import sys
from pathlib import Path


def pct(v, p):
    v = sorted(v)
    return v[min(len(v) - 1, int(p * len(v)))]


def main(d, run=-1):
    d = Path(d)
    marks = [l.split() for l in (d / "markers.log").read_text().splitlines()]
    t0 = [float(m[0]) for m in marks if m[1] == "START"][run]
    t1 = min((float(m[0]) for m in marks if m[1] == "END" and float(m[0]) > t0), default=1e12)
    phase, wins, burst = None, {"idle": [], "lend": []}, {"0": [], "1": []}
    for line in (d / "console.log").read_text(errors="replace").splitlines():
        f = line.split()
        if len(f) < 2 or not t0 <= float(f[0]) <= t1:
            continue
        if f[1] == "P" and len(f) == 3:
            phase = f[2]
        elif f[1] == "L" and len(f) == 7 and phase in wins:
            wins[phase].append([int(x) for x in f[2:]])  # samples min avg max over
        elif f[1] == "b" and len(f) == 5:
            burst[f[3]].append(int(f[4]))
    for ph, w in wins.items():
        if not w:
            continue
        mx = [x[3] for x in w]
        print(f"{ph:5} {len(w):5} windows: max p50 {statistics.median(mx):4.0f} p99 {pct(mx, .99):4} "
              f"max {max(mx):4} us, avg {statistics.mean(x[2] for x in w):5.2f} us, "
              f"over deadline {sum(x[4] for x in w)} of {sum(x[0] for x in w)} samples")
    if burst["1"] and burst["0"]:
        g, r = statistics.median(burst["1"]), statistics.median(burst["0"])
        print(f"burst: granted {len(burst['1'])} median {g / 1000:.0f} ms (p99 {pct(burst['1'], .99) / 1000:.0f}), "
              f"refused {len(burst['0'])} median {r / 1000:.0f} ms, speed-up {r / g:.2f}x")


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    main(sys.argv[1], int(sys.argv[2]) - 1 if len(sys.argv) == 3 else -1)
