# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tags: *offline* (host only),
*needs Pi*, *owner* (needs a decision or input from the project owner). Run lengths: exploratory runs use
10k cycles (lending) or the usual campaign size; the long runs for the write-up (100k cycles) wait until the
method is settled.

## A. Core lending (the new method)

Phase 0 (root hotplug cost) and phase 1 (root-initiated `JAILHOUSE_HC_CPU_MOVE`) work; idle-root run of
57,139 cycles done (give median 40.3 ms, back 40.9 ms, every cycle ok).

1. [ ] *needs Pi* Finish phase 1 data: the 10k-cycle `cache`-root run is running into `~/results-lend`
   (2026-12-02). Pull `lend/` to `results/pi5-lend/lend`, summarise, add the numbers to STATUS.md and commit
   (`none.csv` is already pulled, not committed).
2. [ ] *needs Pi* Split the ~40 ms per handoff: time root offline, the hypercall itself and root online
   separately (call `cpu move` on an already offlined core from the script, or `ktime` stamps in the driver
   ioctl). Expected: the hypercall is a small share and Linux hotplug dominates; this has to be shown,
   not assumed.
3. [ ] *needs Pi* Cost of the move to the cells that are not involved, and to the receiver: the hypercall
   suspends the root, source and destination cells while it re-owns the core. Measure that pause (cyclictest
   in the guest on its own core, CPU 3, while CPU 2 moves in and out). This decides whether a running RT
   cell can receive a core without a latency spike.
4. [ ] *needs Pi* More root loads for phase 1 at 10k: `stream` and `vm` besides `none`/`cache`; one run at
   pinned 2.4 GHz to match the other campaigns.
5. [ ] *offline, then Pi* Phase 2, guest-initiated request: the receiver asks for a core (hypercall or a
   message on the comm region / ivshmem), root's policy daemon decides and does the move, the guest onlines
   it. Measure request-to-online latency and the refuse path. Root must stay the only cell allowed to move
   cores.
6. [ ] *offline, then Pi* Phase 3, lending to a running RT workload: guest runs its RT task on CPU 3, takes
   CPU 2 for a load burst and gives it back; measure cyclictest on CPU 3 and the burst's speed-up. Decide
   the policy question in the write-up: take cores ahead of need (handoff is tens of ms), not on demand.
7. [ ] *offline* State hygiene on a move (isolation): the reset path clears EL1 sysregs, timers, PMCR_EL0,
   the GIC CPU interface and switches stage-2, but not FP/SIMD registers, PMU counter values or debug
   registers; check too whether anything cleans the lent core's private L1/L2. Wipe them in the move path
   (or in `arm_cpu_reset` when the cell changes), then re-run 1k cycles to check the cost.
8. [ ] *offline* Colouring and MemGuard follow the core: check that a lent core runs with the receiver's
   colours (stage-2 does this) and gets the receiver's MemGuard budget, not the donor's; document it.
9. [ ] *needs Pi* Robustness: destroy the guest while it holds CPU 2 (driver returns it to Linux), move
   requests during guest boot/shutdown, `cpu move` races with `cell destroy`, a guest that never onlines
   the core. Each must leave the board usable without a reboot.
10. [ ] *optional* Other directions and receivers: guest gives its own core to root, guest to guest, a
    Zephyr receiver (needs SMP Zephyr with PSCI `CPU_ON`).
11. [ ] *needs Pi, at write-up time* Long runs for the write-up: 100k cycles per load (idle, `cache`, plus
    whichever of items 3-6 end up in the text), fixed frequency, results in `results/pi5-lend`.

## B. Open bugs and unexplained results

12. [ ] *needs Pi* RCU stall on root CPU 2 (it lost its timer, `rmap`). 2026-12-02: the serial log has only
    two, both 2026-10-02 before the lost-SGI fix (16:17); none in the 33 boots since (STATUS.md). Probably
    the same lost IPI. Last step: the IPI-heavy lending runs (`experiments/lend_loads.sh`: `membarrier`,
    `tlb-shootdown`, `rmap`, `stack`, `pipeherd` on root while CPU 2 moves, 10k cycles each) finish
    without a stall, then close this.
13. [ ] *needs Pi* Board hangs during the first campaigns (`pipe`, `pipeherd`, `tlb-shootdown`, `vm`,
    `opcode`). 2026-12-02: every hang was before the 2026-10-02 IRQ fixes; 0 hangs in 1853 run starts
    since, including the re-run of the 8 stressors that hung. Close together with item 12, and say so in
    the write-up.
14. [ ] *offline, owner* colorhog's result depends on which pages it grabs (162-392 us within one boot);
    colkern is stable. Decide: drop colorhog from the conclusions or report it as a spread over starts.
15. [ ] *optional* colkern + MemGuard rep 1 (2026-10-28) ran at twice the task time; cause unknown, did not
    recur in 4 reps. Note it as an outlier session unless it comes back.
16. [ ] *optional* UnixBench Process Creation 26 % below bare Linux under colkern (likely no free block above
    order 4 outside the 64 MB pool); `memrate` under MemGuard drives the 576 MB root into the OOM killer.
    Mention as limitations, fix only if the write-up needs it.

## C. Board, kit and owner items

17. [ ] *owner decision* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
    come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
    fully stock setup (kernel_2712, 16 KB pages, original cmdline), and in phase 0 already after milliseconds
    when Jailhouse is off. Not Jailhouse, not our kernel. Lending is not affected: it uses the hypervisor's
    emulated PSCI. Bootloader 2026-01-21 (`version ab8a9dde`); `rpi-eeprom-update` offers a newer one, but
    only the owner may update it (nobody can power-cycle the board remotely). Until then bare-Linux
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
