# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tasks are tagged
*offline* or *needs Pi*.

1. [ ] *offline, owner* Write-up: Pi 5 setup, results and discussion are drafted; still open are the title,
   authors, abstract, checking the Pi 4 column against the thesis, the final figure set, and acknowledgments. Add the
   2026-10-21/22 results: S2 over 3 cycles, root colouring by the kernel (`colkern`, 19 % vs 29 % S2 misses)
   and the compaction finding (STATUS, `results/pi5-fixed/summary.md`).
2. [ ] *needs Pi* colkern + MemGuard: colkern fixes the cache-bound stressors, but bandwidth-bound ones
   (`stream`, `vm-rw`, `memfd`, `matrix-3d`) still miss 100 %; MemGuard alone took `stream` to 0 %. Run E4
   (budgets 20000/5000/1000, `cache`/`stream`/`vm`, as in `experiments/pi_extra.sh`) under the colour kernel.
3. [ ] *needs Pi* Root-side cost of colkern: it takes 192 MB and 8 of 32 L3 colours from Linux. Run S4
   (UnixBench, `s4_unixbench`) under the colour kernel and compare with the plain config (root cell under
   Jailhouse: 3.3 % / 3.7 % slower than bare Linux with 1 / 3 copies).
4. [ ] *owner* Fan: STATUS says full speed (PWM 255 from 20 C) since 2026-10-02, but the Pi's
   `/boot/firmware/config.txt` has the temperature-controlled trip points (40/50/57/63 C). The 2026-10-04 and
   2026-10-21 runs used the latter. Say which one is intended; STATUS or the Pi gets fixed to match.
5. [ ] *flash to verify* SD card kit: check `/var/log/firstboot-apt.log` and the package list on a fresh flash.
6. [ ] *owner decision* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
   come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
   fully stock setup (kernel_2712, 16 KB pages, original cmdline). Not Jailhouse, not our kernel, not the
   offline time. Bootloader 2026-01-21 (`version ab8a9dde`), `rpi-eeprom-update` offers a newer one: try
   it and re-test. Until then bare-Linux reference runs boot with `maxcpus=3` instead of offlining CPU 3.
