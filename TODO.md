# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tasks are tagged
*offline* or *needs Pi*.

1. [ ] *offline, owner* Write-up: the draft has all results through 2026-11-10 (S2 x3, kernel root colouring,
   compaction, colkern + MemGuard, S4 under colkern, E4 x5, root throughput, idle-root MemGuard and the harness
   finding; idle numbers from `results/pi5-quiet`). Still open: title, authors, abstract wording, checking the
   Pi 4 column against the thesis, the final figure set, acknowledgments, and a read-through of the new text.
2. [ ] *owner* Fan: STATUS says full speed (PWM 255 from 20 C) since 2026-10-02, but the Pi's
   `/boot/firmware/config.txt` has the temperature-controlled trip points (40/50/57/63 C). The 2026-10-04 and
   2026-10-21 runs used the latter. Say which one is intended; STATUS or the Pi gets fixed to match.
3. [ ] *flash to verify* SD card kit: check `/var/log/firstboot-apt.log` and the package list on a fresh flash.
4. [ ] *owner decision* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
   come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
   fully stock setup (kernel_2712, 16 KB pages, original cmdline). Not Jailhouse, not our kernel, not the
   offline time. Bootloader 2026-01-21 (`version ab8a9dde`), `rpi-eeprom-update` offers a newer one: try
   it and re-test. Until then bare-Linux reference runs boot with `maxcpus=3` instead of offlining CPU 3.
