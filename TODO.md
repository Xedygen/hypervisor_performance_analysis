# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tasks are tagged
*offline* or *needs Pi*.

1. [ ] *offline, owner* Write-up: Pi 5 setup, results and discussion are drafted; still open are the title,
   authors, abstract, checking the Pi 4 column against the thesis, the final figure set, and acknowledgments. Add the
   2026-10-21/22 results: S2 over 3 cycles, root colouring by the kernel (`colkern`, 19 % vs 29 % S2 misses),
   the compaction finding, and colkern + MemGuard (S2 0.075 %) and S4 under colkern from 2026-10-28
   (STATUS, `results/pi5-fixed/summary.md`).
2. [ ] *needs Pi* E4 repeats at budget 1000 (S2 and S4 under colkern are done, see STATUS): the single colkern
   E4 run conflicts with S2 (`stream` 15 % vs 0 %), and the colhog `vm` run counts only 25 windows.
   `experiments/pi_e4_repeat.sh colkern` after a tryboot with `cmdline-col.txt`, then
   `pi_e4_repeat.sh colhog` on the normal kernel (~10 min each). Optional: the last 8 S2 stressors of cycle 3
   (`pi_colkern_mg.sh` resumes them, but runs E4 rep 1 and S4 again only if their `done.*` files are gone).
3. [ ] *needs Pi* Root throughput under MemGuard 1000 with colkern was not measured (stress-ng output goes to
   `/dev/null`); E4 earlier showed the root `cache` stressor at ~8 % of its throughput at 1000.
4. [ ] *owner* Fan: STATUS says full speed (PWM 255 from 20 C) since 2026-10-02, but the Pi's
   `/boot/firmware/config.txt` has the temperature-controlled trip points (40/50/57/63 C). The 2026-10-04 and
   2026-10-21 runs used the latter. Say which one is intended; STATUS or the Pi gets fixed to match.
5. [ ] *flash to verify* SD card kit: check `/var/log/firstboot-apt.log` and the package list on a fresh flash.
6. [ ] *owner decision* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
   come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
   fully stock setup (kernel_2712, 16 KB pages, original cmdline). Not Jailhouse, not our kernel, not the
   offline time. Bootloader 2026-01-21 (`version ab8a9dde`), `rpi-eeprom-update` offers a newer one: try
   it and re-test. Until then bare-Linux reference runs boot with `maxcpus=3` instead of offlining CPU 3.
