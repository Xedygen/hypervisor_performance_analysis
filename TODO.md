# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tags: *offline* (host only),
*needs Pi*, *owner* (needs a decision or input from the project owner). Run lengths: exploratory runs use
10k cycles (lending) or the usual campaign size; the long runs for the write-up (100k cycles) wait until the
method is settled.

## A. Core lending (the new method)

Phase 0 (root hotplug cost) and phase 1 (root-initiated `JAILHOUSE_HC_CPU_MOVE`) work; idle-root run of
57,139 cycles, `cache`-root 10k and 7 more root loads at 10k done, also at pinned 2.4 GHz with the same medians (give 40.3/55.0 ms, back 40.9/52.4 ms, every cycle ok; STATUS.md). Handoff split done: the hypercall is ~10 us idle (~40 us under `cache`), Linux
hotplug is the other 99.9 %. A move pauses a running RT guest on another core by tens of us (cyclictest max
9 -> 41 us idle, nothing over 100 us; item 3 done 2026-12-03, STATUS.md).

5. [ ] *offline, then Pi* Phase 2, guest-initiated request: the receiver asks for a core (hypercall or a
   message on the comm region / ivshmem), root's policy daemon decides and does the move, the guest onlines
   it. Measure request-to-online latency and the refuse path. Root must stay the only cell allowed to move
   cores.
   2026-12-03: console prototype works (`experiments/pi_lend_req.sh`, guest `req=1`): the guest writes
   "q n" on the hvc console, root's daemon moves CPU 2 in or refuses. 30-request smoke: request to online
   ~100 ms (50 ms average console poll + ~58 ms give), a refusal is a 2 s timeout
   (`results/pi5-lend/lend-req-smoke`). 10k runs done (none 105 ms, cache 109 ms, stream 95 ms, vm 105 ms, tlb-shootdown 104 ms median; every grant ok except one
   tlb-shootdown grant where the guest's online took over 2 s;
   STATUS.md, `results/pi5-lend/lend-req`). Open for the
   owner: a non-root doorbell hypercall into root would drop the poll wait and give a real refuse reply,
   but it adds a guest-to-root path to the hypervisor.
6. [ ] *offline, then Pi* Phase 3, lending to a running RT workload: guest runs its RT task on CPU 3, takes
   CPU 2 for a load burst and gives it back; measure cyclictest on CPU 3 and the burst's speed-up. Decide
   the policy question in the write-up: take cores ahead of need (handoff is tens of ms), not on demand.
   2026-12-03: built on the phase 2 request path (guest `rt=1`, `experiments/lend_rt.py`): cyclictest on
   CPU 3 all the time, 60 s idle / lend phases, a two-copy burst after every request (half refused, so
   both copies run on CPU 3). 40-request smoke: burst 751 ms with the lent core vs 1528 ms without
   (2.03x), cyclictest max 14 us lending vs 11 us idle. 2000-request runs done: none (2.02x, max 26 us)
   and cache (2.12x; 0.04 % of lend-phase samples over 100 us, max 136 us, in 64 windows, not tied to the
   online/offline; STATUS.md). Next: check whether the burst copy on the lent core (uncoloured demo cell, extra L3/DRAM pressure)
   causes them, e.g. a run with the lent core idle. vm done (2.06x, same pattern); stream done (2.08x, nothing over 100 us).
7. [ ] *offline* State hygiene on a move (isolation). 2026-12-02: `arm_cpu_reset` now also wipes V0-V31,
   FPCR/FPSR, the EL1 PMU counters (0..HPMN-1 and the cycle counter; MemGuard's counter is left alone) and the
   breakpoint/watchpoint registers. 1k idle cycles on the board (`results/pi5-lend/wipe`): give 40.3 ms,
   back 40.9 ms, the same as without the wipe; every cycle ok.
   Left open: the lent core's private L1/L2 are not cleaned on a move. No data leaks through them (lines
   are physically tagged and the receiver's stage 2 does not map donor memory, and the cluster is coherent),
   but the receiver inherits the donor's cache footprint (a timing channel). A set/way clean+invalidate of
   L1/L2 in the move would close it; decide in the write-up whether that cost is worth it.
8. [ ] *offline* Colouring and MemGuard follow the core. Checked in the code 2026-12-02: colours do (the
   reset switches stage 2 to the receiver's colour-mapped memory map); MemGuard does not follow either cell:
   the reset re-inits MemGuard on that core to "off" (`gicv2_cpu_reset` -> `memguard_init`), and budgets are
   set per core by a hypercall from the core itself, so the receiver must arm its budget after onlining
   the core. Left: say this in the write-up.
9. [ ] *needs Pi* Robustness: destroy the guest while it holds CPU 2 (driver returns it to Linux), move
   requests during guest boot/shutdown, `cpu move` races with `cell destroy`, a guest that never onlines
   the core. Each must leave the board usable without a reboot.
10. [ ] *optional* Other directions and receivers: guest gives its own core to root, guest to guest, a
    Zephyr receiver (needs SMP Zephyr with PSCI `CPU_ON`).
11. [ ] *needs Pi, at write-up time* Long runs for the write-up: 100k cycles per load (idle, `cache`, plus
    whichever of items 3-6 end up in the text), fixed frequency, results in `results/pi5-lend`.

## B. Open bugs and unexplained results

Items 12-13 (RCU stall, early board hangs) closed 2026-12-03: no stall or hang in the IPI-heavy lending runs
(STATUS.md).

14. [ ] *offline, owner* colorhog's result depends on which pages it grabs (162-392 us within one boot);
    colkern is stable. Decide: drop colorhog from the conclusions or report it as a spread over starts.
15. [ ] *optional* colkern + MemGuard rep 1 (2026-10-28) ran at twice the task time; cause unknown, did not
    recur in 4 reps. Note it as an outlier session unless it comes back.
16. [ ] *optional* UnixBench Process Creation 26 % below bare Linux under colkern (likely no free block above
    order 4 outside the 64 MB pool); `memrate` under MemGuard drives the 576 MB root into the OOM killer.
    Mention as limitations, fix only if the write-up needs it.

## C. Board, kit and owner items

17. [ ] *open* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
    come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
    fully stock setup (kernel_2712, 16 KB pages, original cmdline), and in phase 0 already after milliseconds
    when Jailhouse is off. Not Jailhouse, not our kernel. Lending is not affected: it uses the hypervisor's
    emulated PSCI. Bootloader 2026-01-21 (`version ab8a9dde`); `rpi-eeprom-update` offers a newer one, but
    only the owner may update it (nobody can power-cycle the board remotely). 2026-12-04: updated to
    bootloader 2026-05-26; no change: cores 1-3 still fail after 10 ms, 5 s and 60 s offline (Jailhouse
    off, our 6.6 kernel). Next: a stock Raspberry Pi OS SD card, to rule out our image. Until then bare-Linux
    reference runs boot with `maxcpus=3` instead of offlining CPU 3.
18. [ ] *flash to verify* SD card kit: check `/var/log/firstboot-apt.log` and the package list on a fresh flash.

## D. Write-up

19. [ ] *offline, owner* Write-up: the draft has all results through 2026-11-10 (S2 x3, kernel root colouring,
    compaction, colkern + MemGuard, S4 under colkern, E4 x5, root throughput, idle-root MemGuard and the harness
    finding; idle numbers from `results/pi5-quiet`). Still open: title, authors, abstract wording, checking the
    Pi 4 column against the thesis, the final figure set, acknowledgments, and a read-through of the new text.
20. [ ] *offline* Add core lending to the write-up once A1-A3 are in: method (hypercall, PSCI path, driver
    side), phase 0/1 numbers, the handoff-cost breakdown, the policy consequence (cores are taken ahead of
    need), and its limits (items 7-9).
