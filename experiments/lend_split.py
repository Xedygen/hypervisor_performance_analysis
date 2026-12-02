#!/usr/bin/env python3
"""Split core-lending handoffs from a pi_lend.sh TRACE=1 ftrace dump.

Each jailhouse_cmd_cpu_move call is a give (it calls remove_cpu) or a back
(add_cpu). Columns: the whole ioctl, Linux hotplug (remove_cpu/add_cpu), and
the rest, which is the hypercall plus a few us of driver code (mutex,
copy_from_user, list walk; their own entries are listed under 'other').
Prints median/p99/max in us per direction.
    experiments/lend_split.py results/pi5-lend/lend/none-ftrace.trace
"""
import re
import statistics
import sys

LINE = re.compile(r"\)\s*[+!#*@$]?\s*([\d.]+) us\s*\|\s*(\S.*)$")
OPEN = re.compile(r"\|\s*jailhouse_cmd_cpu_move")


def parse(lines):
    calls, cur = [], None
    for ln in lines:
        if OPEN.search(ln):
            cur = {"kids": {}}
            continue
        m = LINE.search(ln)
        if not m or cur is None:
            continue
        dur, what = float(m.group(1)), m.group(2).strip()
        # a child that migrated CPUs closes as "} /* remove_cpu */"
        named = re.match(r"\}\s*/\*\s*(\w+)", what)
        if named and named.group(1) != "jailhouse_cmd_cpu_move":
            cur["kids"][named.group(1)] = cur["kids"].get(named.group(1), 0.0) + dur
        elif what.startswith("}"):
            cur["total"] = dur
            calls.append(cur)
            cur = None
        else:
            name = what.split("(")[0]
            cur["kids"][name] = cur["kids"].get(name, 0.0) + dur
    return calls


def split(calls):
    rows = {"give": [], "back": []}
    for c in calls:
        hp = "remove_cpu" if "remove_cpu" in c["kids"] else "add_cpu"
        d = "give" if hp == "remove_cpu" else "back"
        kids = sum(c["kids"].values())
        rows[d].append((c["total"], c["kids"].get(hp, 0.0),
                        c["total"] - kids, kids - c["kids"].get(hp, 0.0)))
    return rows


def stats(v):
    v = sorted(v)
    return statistics.median(v), v[min(len(v) - 1, int(len(v) * 0.99))], v[-1]


def demo():
    t = """ 1)               |  jailhouse_cmd_cpu_move [jailhouse]() {
 1)   0.500 us    |    mutex_lock();
 1) # 4000.000 us |    remove_cpu();
 3) # 4010.500 us |  }
 3)               |  jailhouse_cmd_cpu_move [jailhouse]() {
 3)   2.000 us    |    add_cpu();
 3)   9.000 us    |  }
 2)               |  jailhouse_cmd_cpu_move [jailhouse]() {
 2)   0.400 us    |    mutex_lock_interruptible();
 2)               |    remove_cpu() {
 ------------------------------------------
 0) jailhou-307450 => jailhou-307454
 ------------------------------------------

 0) * 34803.000 us |    } /* remove_cpu */
 0) * 34815.400 us |  } /* jailhouse_cmd_cpu_move [jailhouse] */"""
    r = split(parse(t.splitlines()))
    assert r["give"][0] == (4010.5, 4000.0, 10.0, 0.5), r
    assert tuple(round(x, 3) for x in r["give"][1]) == (34815.4, 34803.0, 12.0, 0.4), r
    assert r["back"] == [(9.0, 2.0, 7.0, 0.0)], r


if __name__ == "__main__":
    demo()
    if len(sys.argv) < 2:
        sys.exit(0)
    with open(sys.argv[1], errors="replace") as f:
        rows = split(parse(f))
    print("dir   n      whole ioctl          hotplug              hypercall+driver     other children")
    print("            med    p99    max     med    p99    max     med   p99   max      med")
    for d, r in rows.items():
        if not r:
            continue
        cols = list(zip(*r))
        w, h, x, o = (stats(c) for c in cols)
        print(f"{d:5} {len(r):<6} {w[0]:6.0f} {w[1]:6.0f} {w[2]:6.0f}  {h[0]:6.0f} {h[1]:6.0f} {h[2]:6.0f}"
              f"  {x[0]:5.1f} {x[1]:5.1f} {x[2]:5.1f}  {o[0]:6.1f}")
