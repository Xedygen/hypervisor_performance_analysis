# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tasks are tagged
*offline* or *needs Pi*.

1. [ ] *offline, owner* Write-up: Pi 5 setup, results and discussion are drafted; still open are the title,
   authors, abstract, checking the Pi 4 column against the thesis, the final figure set, and acknowledgments.
2. [ ] *needs Pi* Root-cell colouring kernel (`colkern`, tryboot with `jh66/cmdline-col.txt`): S3 x3 done
   (2026-10-04) - averages beat colorhog in every pass (`cache` 180 vs 232 us, 301 vs 469 L3 refills), but
   single-period maxima stay higher under idle (215/366/285 us vs ~140) and `pwalk` (545/584/382 vs ~135);
   the `memcpy` 641 us was pass 1 only. Cause of those rare long periods unknown. S2 pass 1 done (19.0 %
   response misses vs 29.1 % colhog); passes 2-3 running (`experiments/pi_colkern.sh`, started 2026-10-21).
3. [ ] *needs Pi* Re-run the colhog S2 `cache` pass 2: marked "hang", but the run was stopped by a manual
   reboot on 2026-10-02 18:18 (clean shutdown on the serial console). Delete its START/END lines from
   `colhog/markers.log` on the Pi and rerun `pi_s2_repeat.sh` (only that run is left).
4. [ ] *flash to verify* SD card kit: check `/var/log/firstboot-apt.log` and the package list on a fresh flash.
5. [ ] *owner decision* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
   come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
   fully stock setup (kernel_2712, 16 KB pages, original cmdline). Not Jailhouse, not our kernel, not the
   offline time. Bootloader 2026-01-21 (`version ab8a9dde`), `rpi-eeprom-update` offers a newer one: try
   it and re-test. Until then bare-Linux reference runs boot with `maxcpus=3` instead of offlining CPU 3.
