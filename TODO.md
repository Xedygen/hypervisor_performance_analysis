# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tasks are tagged
*offline* or *needs Pi*.

1. [ ] *offline, owner* Write-up: Pi 5 setup, results and discussion are drafted; still open are the title,
   authors, abstract, checking the Pi 4 column against the thesis, the final figure set, and acknowledgments. Add the
   2026-10-21/22 results: S2 over 3 cycles, root colouring by the kernel (`colkern`, 19 % vs 29 % S2 misses),
   the compaction finding, colkern + MemGuard (S2 0.073 %) and S4 under colkern from 2026-10-28, and from
   2026-11-10 the E4 repeats at budget 1000 (colkern rep 1 was an outlier) and the root throughput under
   MemGuard (`figures/e4_root_throughput`) (STATUS, `results/pi5-fixed/summary.md`).
2. [ ] *owner* Fan: STATUS says full speed (PWM 255 from 20 C) since 2026-10-02, but the Pi's
   `/boot/firmware/config.txt` has the temperature-controlled trip points (40/50/57/63 C). The 2026-10-04 and
   2026-10-21 runs used the latter. Say which one is intended; STATUS or the Pi gets fixed to match.
3. [ ] *flash to verify* SD card kit: check `/var/log/firstboot-apt.log` and the package list on a fresh flash.
4. [ ] *owner decision* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
   come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
   fully stock setup (kernel_2712, 16 KB pages, original cmdline). Not Jailhouse, not our kernel, not the
   offline time. Bootloader 2026-01-21 (`version ab8a9dde`), `rpi-eeprom-update` offers a newer one: try
   it and re-test. Until then bare-Linux reference runs boot with `maxcpus=3` instead of offlining CPU 3.
5. [ ] *needs Pi, owner decision* All campaigns ran with a thermal guard and irqmon that forked processes every
   few seconds; that caused most of the coloured guest's idle and light-load tail (STATUS, MemGuard on an idle
   root). Both are fork-free now. Re-run S1 (and S3 idle/`memcpy`/`pwalk`) for `col`, `colhog`, `colkern` if the
   write-up quotes idle tails or idle miss rates (~1 h on the Pi, `pi_fixed.sh`/`pi_colkern.sh` configs).
