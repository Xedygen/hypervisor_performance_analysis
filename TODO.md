# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tasks are tagged
*offline* or *needs Pi*.

1. [ ] *offline, owner* Write-up: the draft has all results through 2026-11-10 (S2 x3, kernel root colouring,
   compaction, colkern + MemGuard, S4 under colkern, E4 x5, root throughput, idle-root MemGuard and the harness
   finding; idle numbers from `results/pi5-quiet`). Still open: title, authors, abstract wording, checking the
   Pi 4 column against the thesis, the final figure set, acknowledgments, and a read-through of the new text.
2. [ ] *flash to verify* SD card kit: check `/var/log/firstboot-apt.log` and the package list on a fresh flash.
3. [ ] *owner decision* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
   come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
   fully stock setup (kernel_2712, 16 KB pages, original cmdline). Not Jailhouse, not our kernel, not the
   offline time. Bootloader 2026-01-21 (`version ab8a9dde`), `rpi-eeprom-update` offers a newer one: try
   it and re-test. Until then bare-Linux reference runs boot with `maxcpus=3` instead of offlining CPU 3.
4. [ ] *needs Pi* Core lending: 100k-cycle `pi_lend.sh` runs (idle and `cache` root) are running into
   `~/results-lend` since 2026-12-02 (pull to `results/pi5-lend/lend`). Next: a guest-initiated request
   path (the receiver asks, root decides), lending to a running RT cell measured with cyclictest on its
   other core, and wiping FP/PMU/debug state on a move (the reset covers GIC, stage-2 and EL1 sysregs).
