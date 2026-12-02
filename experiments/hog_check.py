#!/usr/bin/env python3
"""Check which L3 colours a running colorhog still holds (run as root ON the Pi).

Usage: hog_check.py [first last]   (guest colours, default 24 31)
Reads /proc/<colorhog>/pagemap for its resident anonymous pages and prints how
many are in the guest colours. colorhog keeps only guest-colour pages, so any
page outside them was migrated (e.g. by compaction, which may move mlocked
pages when vm.compact_unevictable_allowed=1) and the root can now allocate the
guest-colour frame it left behind. 4 KB pages, 32 colours: colour = pfn % 32.
"""
import os
import struct
import sys

COLOURS = 32


def hog_pid():
    for pid in os.listdir("/proc"):
        if pid.isdigit():
            try:
                with open(f"/proc/{pid}/comm") as f:
                    if f.read().strip() == "colorhog":
                        return int(pid)
            except OSError:
                pass
    sys.exit("colorhog is not running")


def main():
    first, last = (int(sys.argv[1]), int(sys.argv[2])) if len(sys.argv) > 2 else (24, 31)
    pid = hog_pid()
    inside = outside = 0
    with open(f"/proc/{pid}/maps") as maps, open(f"/proc/{pid}/pagemap", "rb") as pm:
        for line in maps:
            fields = line.split()
            if len(fields) > 5:  # file-backed mapping (binary, libraries)
                continue
            start, end = (int(x, 16) for x in fields[0].split("-"))
            pm.seek(start // 4096 * 8)
            data = pm.read((end - start) // 4096 * 8)
            for (entry,) in struct.iter_unpack("<Q", data):
                if not entry >> 63 & 1:  # not present
                    continue
                pfn = entry & ((1 << 55) - 1)
                if first <= pfn % COLOURS <= last:
                    inside += 1
                else:
                    outside += 1
    total = inside + outside
    print(f"colorhog {pid}: {total} resident pages, {inside} in colours {first}-{last}, "
          f"{outside} outside ({100 * outside / max(total, 1):.1f} %)")


if __name__ == "__main__":
    main()
