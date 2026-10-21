# TODO

Open tasks only; state, results and notes are in [STATUS.md](STATUS.md). Tasks are tagged
*offline* or *needs Pi*.

1. [ ] *offline, owner* Write-up: Pi 5 setup, results and discussion are drafted; still open are the title,
   authors, abstract, checking the Pi 4 column against the thesis, the final figure set, and acknowledgments.
2. [ ] *needs Pi* Root-cell colouring kernel: set `vm.compaction_proactiveness=0` whenever it runs (proactive
   compaction caused its rare long periods, see STATUS) and repeat colkern S3 + S2 that way; or reserve the
   colour holes as whole order-5 blocks so the buddy allocator is not fragmented in the first place.
3. [ ] *flash to verify* SD card kit: check `/var/log/firstboot-apt.log` and the package list on a fresh flash.
4. [ ] *owner decision* CPU hotplug is broken in firmware: on 2026-10-02 every secondary core (1-3) failed to
   come back online after 5-60 s offline ("CPU3: failed in unknown state : 0x0", then -22), also with the
   fully stock setup (kernel_2712, 16 KB pages, original cmdline). Not Jailhouse, not our kernel, not the
   offline time. Bootloader 2026-01-21 (`version ab8a9dde`), `rpi-eeprom-update` offers a newer one: try
   it and re-test. Until then bare-Linux reference runs boot with `maxcpus=3` instead of offlining CPU 3.
