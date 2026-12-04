# Pi 5 Jailhouse port: status and notes

Board: Raspberry Pi 5, 1 GB, Rev 1.1 (BCM2712 D0). Guest: Zephyr RTOS (bare-metal `rt-bench` until it runs).
Remaining work: [TODO.md](TODO.md).

## Where it stands

Working (2026-09-25):
- Pi OS Lite (Trixie) on SD, reachable at `ssh -i ~/.ssh/id_ed25519_rpi5 pi@rpi5.local` (10.42.0.150).
  Host shares Wi-Fi over `enp5s0` (NM connection `rpi5-share`).
- Custom root-cell kernel `6.6.78-v8-jailhouse+` (4K pages) is the default boot kernel.
- **jailhouse-rt runs end to end on the Pi 5**: `enable`, `cell create/load/start/destroy`, `disable`,
  CPU hotplug. Guest cells run on CPU 3 and print through the virtual console (no UART needed).
- Cache colouring: the hypervisor probes the L3 (2 MB, 16-way, 32 colours); coloured guest config
  `rpi5-rtbench-col.c` (8/32 colours).
- Thesis experiments (S1-S4 + follow-ups) run unattended (`experiments/pi_night.sh`, `pi_extra.sh`,
  `pi_fixed.sh`; `resume.sh` restarted them after resets from cron @reboot, since removed); results in `results/`,
  including the raw `console.log`/`markers.log` per config, so `experiments/analyze.py` can rebuild every table.
- Active Cooler: temperature-controlled in every campaign (`config.txt` trip points 40/50/57/63 C -> PWM
  100/150/200/255, 5 C hysteresis). An earlier note said full speed (PWM 255 from 20 C) since 2026-10-02, but
  the Pi's `/var/log/thermal.csv` never shows PWM 255 on any day (highest 200, above 40 C) and `config.txt`
  equals `config.txt.bak-fan`, so that change never took effect. Max board temperature 57.9 C, no throttling.
  Thermal guard service kills load at 75 C.
- Serial console: USB-TTL on GPIO14/15 (RP1 UART0, `ttyAMA0`, 115200 8N1); kernel log level 8 on it
  (`/etc/sysctl.d/99-serial-debug.conf`, `loglevel=8` in `jh66/cmdline.txt`). Output starts 0.41 s into
  boot and replays the log from 0 s. Host side: `scripts/serial_log.py` (or PuTTY, not both) logs to
  `~/rpi5-serial.log`, run always by the user service `scripts/rpi5-serial-log.service`
  (`~/.config/systemd/user/`, `systemctl --user enable --now rpi5-serial-log`); watch it live with
  `scripts/serial_view.sh`. Without a network, `scripts/serial_xfer.sh` runs commands and copies
  files both ways over the console (base64, ~8 KB/s, md5-checked; set the Pi's clock after login, it has no RTC). Opening the port can send a break, which the Pi reads as magic SysRq, so SysRq is
  limited to sync and debug dumps (`kernel.sysrq = 24` in the same sysctl file).
- systemd hardware watchdog (1 min) auto-reboots the Pi after a hang.

Pi 5 bugs found and fixed:
- **Lost root-cell IPIs** (jailhouse-rt and upstream, 2026-10-02): `gicv2_inject_irq` dropped a new SGI when
  a list register already held that SGI ID, even if the entry was only active (guest in its handler);
  the GIC would make it pending again. Under IPI storms an `smp_call_function()` then waited forever:
  the board hangs (soft lockup in `membarrier` on CPU 2, RCU stalls). Fix: set the pending bit on the
  active entry. Confirmed 2026-10-02: since the fix no stall or hang in ~75 S2 stressors, all 24 E4 runs
  and a hang check (`experiments/pi_hangcheck.sh`, `results/pi5-hangcheck/`): the 8 stressors that hung
  before, 3 runs each with and without colorhog, 48/48 clean.
- **Lost hardware IRQ when the pending queue is full** (jailhouse-rt and upstream, 2026-10-02): the per-CPU
  pending-IRQ queue stored one entry per IPI and silently dropped IRQs when full; a dropped PPI/SPI stays
  active on the physical GIC, so that CPU never gets it again. Fix: coalesce identical (irq, sender)
  entries; warning if the queue still overflows. Found while chasing an RCU stall (root CPU 2 lost its
  timer, `rmap`), but that stall recurred with the fix and no overflow warning. From 2026-10-02 15:15 all runs use the fixed hypervisor
  (Linux-guest S2 colhog stressors 1-57 ran before it). **Not seen since the lost-SGI fix below** (checked
  2026-12-02): the serial log has exactly two "timer wakeup didn't happen ... cpu=2" stalls, both on
  2026-10-02 before 16:17 (one before either fix, one with only the queue fix), and no RCU stall, soft lockup
  or workqueue lockup in the 33 boots since. Likely the same lost IPI (a timer queued for an idle CPU 2 needs
  an IPI to make it reprogram its tick), not proven. 2026-12-03: the IPI-heavy loads (`membarrier`,
  `tlb-shootdown`, `rmap`, `stack`, `pipeherd`) ran on root CPUs 0-2 for 10k lending cycles each while CPU 2
  moved in and out (`results/pi5-lend/lend/`): no stall, lockup or hang in dmesg or the serial log. Closed.
- **Stale SGI after `enable`** (jailhouse-rt): Linux enables the hypervisor from an IPI handler, so the
  physical SGI stays active; SGI 1 is Jailhouse's management event, so CPUs could never be suspended or
  woken again (CPU hotplug failed, `cell create` hung the board). Fix ported from upstream Jailhouse:
  deactivate active SGIs in `gicv2_cpu_init`.
- **`FPEXC32_EL2` on Cortex-A76** (upstream Jailhouse): the register is UNDEFINED when EL1 has no
  AArch32, so `arm_cpu_reset` faulted at EL2 when parking a CPU. Fixed in `patches/siemens-jailhouse-rpi5.patch`
  (jailhouse-rt does not touch the register).
- `ioremap_page_range` forces NX in 6.x; kernel patch adds `ioremap_page_range_exec`.

MemGuard fix verified on the board 2026-10-02. PREEMPT_RT Linux guest (`linux-guest/`, cells
`rpi5-linux-demo`/`rpi5-linux-col`) boots and runs cyclictest (idle: min 1, avg 2, max 5-15 us);
`experiments/pi_guest.sh` (GUEST=linux or zephyr) runs S1/S3 with it. Zephyr guest boots too (2026-10-02): `hello_world` and
`zephyr/rt-bench` (idle: wake-up latency avg 0.89 us, max 2.1 us, scheduler included; control task avg
~20 us, the same as bare-metal rt-bench under the default `ondemand` governor (20.0 us); the 13.9 us
reference is from the 2.4 GHz campaign). SD card retry not yet tested.

## Results so far (2026-09-25)

Two unattended campaigns, same runs: `results/pi5/` (default `ondemand` governor) and
`results/pi5-fixed/` (pinned at 2.4 GHz). Summaries in each `summary.md`, figures in `figures/`,
side-by-side in `results/figures-compare/`. The guest is the bare-metal `rt-bench` (1 kHz timer,
pointer-chase control task, 100 us deadline); all numbers below are the fixed-frequency campaign.

- Hypervisor latency is tiny: wake-up latency avg 0.30 us, worst 2.1 us idle, never above 44 us under load.
- **Spatial isolation alone fails under memory load**: `cache`/`stream`/`vm` on the root cores slow the
  guest task from 14 us to 380-480 us, with 96-100 % deadline misses; L3 refills go from ~8 to ~1000 per period.
- **Colouring only the guest (the Pi 4 thesis config) has no effect**: root Linux still uses the guest colours.
- **Guest + root partitioned (colorhog)** roughly halves L3 misses under `cache` (875 -> 469) and task time
  (379 -> 232 us), but most periods still miss the deadline.
- Follow-ups: the L3 behaves inclusively (a 256 KB set that fits the private L2 is still hit); colouring
  protects it well (3.9 % misses); more colours help; fewer noisy cores (2+2) help; `stream` (DRAM bandwidth)
  is not fixed by colouring - needs memory-bandwidth regulation.
- S2 (100 stressors): 27.1 % -> 25.0 % response-deadline misses after 1 cycle (default frequency: 29.8 % ->
  26.7 %); over the thesis's 3 cycles (2026-10-04) 29.6 % -> 29.2 %: colorhog hardly helps across S2.
  Root coloured by the kernel (`colkern`, 3 cycles, 2026-10-21): 19.2 %, worst response 805 us (colorhog
  1004 us), 20 stressors above 50 % misses (colorhog 27). Cache-bound ones recover (`ptr-chase` 100 -> 2 %,
  `tree` 100 -> 5 %, `radixsort` 97 -> 8 %, `cachehammer` 50 -> 2 %); bandwidth ones do not (`stream`,
  `memthrash` 69 -> 98 %, `vm-rw`, `memfd`).
- S4 UnixBench overhead of the root cell: 3.3 % (1 copy) / 3.7 % (3 copies) at 2.4 GHz
  (default frequency: 2.7 % / 1.4 %). Costliest: pipe-based context switching.
- Frequency pinning changes little: the conclusions hold in both campaigns.
- Board hangs (watchdog reset, run skipped as "hang"): default campaign `pipe`, `pipeherd`,
  `tlb-shootdown` (all with colorhog) and `vm` (8/32 colours + colorhog); fixed campaign `opcode`
  (spatial only), `vm` (16/32 + colorhog), `vm` (2+2 split, no colorhog). Most involve colorhog pinning
  memory on the 1 GB board, but two did not, and none reproduced reliably. All of these, and the two
  Linux-guest S2 hangs (`rmap`, `membarrier`), ran before the 2026-10-02 IRQ fixes (lost SGI, full pending
  queue). After the fixes: 0 hangs in 1853 run starts across every campaign (`markers.log`, checked
  2026-12-02), including the hang check that re-ran the 8 stressors that hung (`results/pi5-hangcheck`).
  So the lost IRQs are the probable cause; colorhog runs with the same stressors no longer hang either.
  2026-12-03: also none in 50k lending cycles under the IPI-heavy loads (`pipeherd`, `tlb-shootdown` among
  them; see Core lending). Closed.
- **MemGuard (E4, 2026-10-02, fixed 2.4 GHz)**: works since the PPI 26 fix, no hangs in 24 runs.
  Budget 1000 L2 refills/core/ms with the guest+root colour partition: deadline misses under `cache`
  89 % -> 0.6 %, `stream` 100 % -> 0 %, `vm` 92 % -> 2.8 % (`figures/e4_memguard`). Spatial isolation
  alone at 1000: `cache` 5.4 %, `vm` 36 %, `stream` 84 %.
  Reps 2-5 at 1000 (2026-11-10, `experiments/pi_e4_repeat.sh`): colorhog `cache` 5.5 / 7.0 / 6.0 / 3.9 %,
  `vm` 5.3 / 5.3 / 4.9 / 4.3 %, `stream` 0 %, so over 5 reps `cache` 4.6 %, `stream` 0 %, `vm` 4.5 %: rep 1
  was the lucky one. The rep 1
  colorhog `vm` run has all 60 windows, but the root-side console logger stalled and 37 s of them arrived in
  one burst; reps 2-3 have no stall.
- **Root throughput under MemGuard (2026-11-10, `experiments/pi_root_tput.sh`, `root-tput-*`,
  `figures/e4_root_throughput`)**: stress-ng bogo ops/s on the 3 root CPUs with the coloured guest running,
  3 reps per budget. colorhog and colkern give the same result: at 1000 `cache` 8 %, `stream` 16 %,
  `vm` 17-18 % of the unregulated throughput; at 5000 27-30 / 87-90 / 76-78 %; at 20000 only `cache` loses
  (77-79 %). Budget 1000 buys the guest its deadlines with 80-90 % of the root's memory-bound throughput.
- **MemGuard on an idle root (2026-11-10, `experiments/pi_mg_idle.sh`, `extra-e4-idle-colhog*`)**: with the
  root idle, the coloured guest's average task time still grows as the root budget shrinks: 20.8 us (off),
  20.8 (20000), 21.8 (5000), 24.8 (1000), 26.3 us (500), L3 refills/period 54 -> 120, while its maximum drops
  from ~145 to ~70 us and the misses from 0.4 % to 0. Same in three boots and in both orders (within 0.2 us).
  The hypervisor prints overruns and blocked time per CPU, with the budget in effect, at each `memguard_call`
  (`-attr`): the idle root's bursts exceed the budget often, per core and minute 0 overruns off, ~70 at 20000,
  ~640 at 5000, ~4100 at 1000 (6 % of the time blocked), ~8300 at 500 (13 %). (An earlier count run,
  `-count`, printed no budget and its phases were read one off; ignore its overrun attribution.)
  The uncoloured guest (`-plain`) does not slow down at all (13.9-14.1 us, ~8 L3 refills) and its maximum
  drops from 100 to 24 us; so does the coloured guest with a working set that fits its colours (`-ws256`:
  6.3-6.4 us, max 120 -> 16 us; `-ws512`: 15.9-16.3 us, max 115 -> 29 us). Mechanism (consistent with all
  runs, not proven directly): the coloured guest's 768 KB overfill its 8 colours
  (512 KB of L3), so every root kernel line landing in them evicts a guest line, and MemGuard spreads the
  root's rare large bursts into frequent small ones; a large burst can evict each guest line only once,
  small ones every period evict lines just reloaded. A guest with spare room in its cache share absorbs them.
  Practical upshot: MemGuard on the root always cut the guest's tail here, but costs average speed when the
  guest's working set does not fit its colours.
  **The idle root's bursts came from our own harness.** Not the SD writes (results on tmpfs, `-tmpfs`: same
  numbers), not compaction (`-tmpfs-nocompact`: no page migrated, same numbers): `perf record` of L2 refills on
  the root CPUs put ~70 % in `thermal_guard.sh` and the processes it forked every 2 s (`cat`, `date`, `cut`,
  `vcgencmd`, `sleep`; page copies on fork) and ~15 % in irqmon (`sleep`, `grep`, `awk` every 5 s). Both are
  fork-free now (2026-11-10, guard installed on the Pi, old one `/usr/local/bin/thermal_guard.sh.forking`).
  Coloured guest, idle root: misses 0.40 % -> 0.15 % (guard stopped, `-noguard`) -> 0.10 % (new guard,
  `-newguard`) -> 0.01 % (new guard + irqmon, `-newguard-irqmon`); task 20.8 -> 19.2 us; root L2 refills
  4.3M -> 0.85M per core and minute; MemGuard 1000 slows the idle guest by 0.45 us instead of 4 us.
  **Caveat for all earlier results:** every campaign ran with the forking guard and irqmon, so the coloured
  guests' idle and light-load tails (S1/S3 maxima ~140-175 us, misses 0.3-0.6 %) and the MemGuard idle cost
  are largely harness-made. Under memory stressors the harness is negligible (~5 MB/s per core vs GB/s), so the
  load results stand. Idle tails would need a re-run to be quoted.
- **Quiet-harness S1/S3 (2026-11-10, `experiments/pi_quiet.sh`, `results/pi5-quiet/`)**: S1 300 s + S3 3 x 60 s
  for plain, col, colhog (normal kernel) and colkern-nocompact (tryboot), fork-free guard and irqmon. Idle:
  plain task 13.3 us (13.9), max 69 us (157), L3 refills 0.7 (7.3), worst wake-up latency 0.59 us (2.13);
  coloured guests 19.0-19.5 us (20.5-22.5), misses 0.00-0.01 % (0.31-0.56 %), max 105-115 us except one 170 us
  period under colkern (145-175). colkern is now the fastest coloured config idle (19.0 vs 19.4-19.5 us).
  Under load the earlier results hold within the session spread: colkern `cache`/`stream`/`vm` 185/210/314 us
  (189/214/321); colhog `cache` 275 us and 592 refills (232/469), `stream` 254 us (307), `vm` 362 us (375).
  Use `pi5-quiet` for idle and light-load tails, `pi5-fixed` for everything else.
  Linux and Zephyr guests with the quiet harness (`results/pi5-quiet-linux`, `-zephyr`): cyclictest plain idle
  max 18 -> 9 us (coloured 16-20 us unchanged, cyclictest's own tail); Zephyr idle misses 0.46-0.66 % ->
  0.04-0.06 %, colhog S1 max 359 -> 108 us. **colorhog varies between sessions**: the guest task under `cache`
  with colhog was 232 us (bare-metal, 2026-10-02), 306 us (Zephyr, 2026-10-02), 275 us (bare-metal) and 185 us
  (Zephyr, both quiet, 2026-11-10), L3 refills 322-593. Which pages colorhog catches depends on the free memory
  at that moment, so single colhog runs differ by up to ~1.7x; "Zephyr gains less from the partition than
  bare-metal" (above) is within this spread and should not be claimed. colkern varied far less (185-189 us).
  Within one boot (`experiments/pi_hog_var.sh`, `results/pi5-quiet/extra-hogvar*`, bare-metal guest, `cache`
  for 60 s after each of 6 fresh colorhog starts) the task averaged 162-392 us (L3 refills 295-932/period)
  with colorhog holding 124-130 MB; with `HOG_KEEP=16` it held 148-153 MB and still averaged 259-427 us
  (489-1024). The spread is not between sessions but between colorhog starts, and holding more memory does
  not remove it. L3 refills track the task time in every run.
- **colkern + MemGuard (2026-10-28, `experiments/pi_colkern_mg.sh`, compaction off)**: S2 x3 at budget 1000:
  **0.073 % response misses** (colkern alone 18.8 %, colorhog 29.2 %), worst response 561 us, no stressor above
  4 % (`vm` 3.5 %, `cache` 1.6 %, `memfd` 1.0 %, `stream` 0.03 %). The campaign was stopped 8 stressors before
  the end of cycle 3; those ran on 2026-11-10, so all 300 windows are in. `memrate` drives the 576 MB root into
  the OOM killer under the throttling (sshd stalls for a minute, the run still exits 0). E4 under colkern
  (`extra-e4-mg*-colkern`) at 1000, 5 reps: `cache` 3.5 / 0.13 / 0.15 / 0.8 / 0.9 %, `stream` 15.1 / 0 /
  0.01 / 0 / 0.01 %, `vm` 15.9 / 2.2 / 2.1 / 2.4 / 2.2 %. Rep 1 (2026-10-28) had twice the task time (75-85
  vs 34-36 us) at the same guest L3 refills and does not recur in 4 more; even its idle run was slower (25.4 vs
  23.2-23.7 us, 112 vs 85-91 L3 refills/period), so that whole session was off. Compaction was off in all,
  and reps 2-5 started a minute after boot, so boot-time I/O does not explain it. Cause unknown. Without rep 1,
  colkern beats colorhog under MemGuard (`cache` 0.5 vs 4.6 %, `vm` 2.2 vs 4.5 %), in line with S2 (0.073 %).
- **S4 under colkern (2026-10-28)**: UnixBench index 1459 / 3275 (1 / 3 copies), 4.2 % / 3.4 % below bare
  Linux (plain Jailhouse root 3.3 % / 3.7 %): taking 192 MB and 8 of 32 L3 colours from the root costs about
  nothing overall. Exception: Process Creation 26 % below bare (plain 6 %), likely because outside the 64 MB
  pool no free block exceeds order 4.
- **Linux guest with cyclictest (2026-10-02, fixed 2.4 GHz, `results/pi5-linux/`)**: 1 kHz, priority 95,
  S1 300 s + S3 60 s per load, 1 run each. No sample above 100 us in any config. Idle max 11-18 us;
  root load raises the max to 63 us (`cache`), 54 us (`stream`), 79 us (`vm`) with spatial isolation
  only; with the guest+root colour partition 41/51/64 us. cyclictest's own working set is tiny, so
  cache interference shows only in the tail, unlike the rt-bench control task.
  Average latency shows the partition clearly: idle 1 us; under `cache`/`stream`/`vm` 12/22/22 us with
  spatial isolation only (guest-only colouring the same), 6/7/9 us with the guest+root partition
  (`results/pi5-linux/figures/s3_interference`). Unlike the rt-bench task, `stream` improves too.
  Same 100 us threshold as the Pi 4 thesis, where cyclictest under `cache` timed out on 99 % of samples
  (19 % over all S2 stressors): on the Pi 5 the same guest measurement stays far below the deadline.
  S2 (100 stressors, 2026-10-02): no sample above 100 us in either config; worst 87 us (spatial only),
  78 us (colour partition). E4 (MemGuard) with the partition lowers the max further, at budget 1000:
  `cache` 23 us, `stream` 31 us, `vm` 48 us (budget 20000: 54/44/70 us).
- **Zephyr guest (2026-10-02, fixed 2.4 GHz, `results/pi5-zephyr/`)**: same rt-bench task as a Zephyr thread,
  S1 300 s + S3 60 s per load. Idle task 14.1 us (bare-metal 13.9 us), wake-up latency avg 0.57 us with the
  scheduler. Same pattern as bare-metal: memory load -> 97-100 % misses with spatial isolation only; colour
  partition helps less than with the bare-metal guest (`cache`: 306 us, 593 L3 refills/period vs 232 / 469).
- Thermal: max 57.9 C, never throttled.

## Core lending (started 2026-12-02)

Goal: move one core between cells at run time without destroying either cell (the donor offlines it with
PSCI `CPU_OFF`, the hypervisor re-owns it while parked, the receiver brings it up with `CPU_ON`).

- **Phase 0, root hotplug cost** (`experiments/pi_hotplug.sh`, `results/pi5-lend/hotplug`, 1000 cycles of
  cpu3 offline/online, 2.4 GHz, Jailhouse enabled, no guest cell): offline median 46 ms (p99 70, max 78),
  online 27 ms (p99 51, max 55); with `cache` on CPUs 0-2 offline 57 ms (p99 98, max 145), online 37 ms
  (p99 58, max 76). This is Linux's hotplug path (CPU_OFF and CPU_ON themselves are trapped and emulated
  in EL2), so a Linux donor costs tens of milliseconds per handoff and a critical cell must take cores
  ahead of need. Without Jailhouse the firmware failed to bring cpu3 back on the first cycle (`-22`), after
  milliseconds offline: lending has to go through the emulated PSCI path.
- **Phase 1, move-cpu hypercall** (`JAILHOUSE_HC_CPU_MOVE`, `jailhouse cpu move CPU CELL`): the root cell
  moves a parked CPU to another cell; the hypervisor re-parks it there (new VMID/stage-2, GIC CPU interface
  and MemGuard reset; FP/SIMD, EL1 PMU counters and debug registers wiped since 2026-12-02, no measurable
  cost: 1k idle cycles 40.3/40.9 ms, `results/pi5-lend/wipe`) and the receiver brings it up with its own `CPU_ON`. Refused while the CPU runs, while
  a `CPU_ON` for it is pending (it would boot at the old cell's entry address in the new cell), or when the
  source would be left without CPUs. The driver offlines/onlines the CPU on the root side and keeps
  `offlined_cpus` right, so destroying the guest still returns the CPU to Linux.
- Test (`experiments/pi_lend.sh`): CPU 2 moves root -> PREEMPT_RT Linux guest -> root; the guest
  (`lend=1`, DT `inmate-rpi5-lend.dts`) onlines it, checks a task runs there, offlines it and reports on the
  hvc console. Idle root, 57,139 cycles (`lend/none.csv`): give (root offline + move) median 40.3 ms
  (p99 48.5, max 70.5), back (move + root online) 40.9 ms (p99 48.9, max 102). `cache` on CPUs 0-2, 10k
  cycles (`lend/cache.csv`): give 55.0 ms (p99 73.9, max 218), back 52.4 ms (p99 69.3, max 180); `stream`
  give 52.0 ms (p99 69.5, max 96), back 55.7 ms (p99 64.5, max 160); `vm` give 51.2 ms (p99 88.2, max 234),
  back 55.4 ms (p99 86.0, max 197), 10k cycles each. IPI-heavy root loads, 10k cycles each (give / back
  median, back max): `membarrier` 40.4 / 42.9 ms (106), `rmap` 40.3 / 41.1 (95), `stack` 46.0 / 46.2 (181),
  `tlb-shootdown` 56.3 / 65.5 (196), `pipeherd` 53.7 / 78.7 (256, p99 185); `pipeherd` (load average ~140)
  slows the way back most. Pinned at 2.4 GHz like the other campaigns (`lend-fixed/`, 10k each): idle
  give / back 40.3 / 41.1 ms (back p99 110, max 120), `cache` 53.9 / 54.2 ms (max 88 / 157), the same
  medians as under `ondemand`, so the governor is not part of the cost. Every
  cycle ok in all: guest report ok, one use per cycle, no reclaim retries, guest online itself under
  10 ms. A loaded root makes each handoff ~13 ms slower, like phase 0's hotplug numbers, which points at
  Linux hotplug as the bulk of the cost. **Split** (ftrace function_graph on the driver's move ioctl, 2000
  cycles each, `lend/*-ftrace.trace`, `experiments/lend_split.py`): idle root, give 38.8 ms of which
  `remove_cpu` 38.8 ms and hypercall + driver 10.2 us (p99 12.1); back 38.7 ms, `add_cpu` 38.7 ms,
  hypercall + driver 10.5 us (p99 12.6). `cache` root: give 53.2 ms, hypercall + driver 35 us (p99 59);
  back 52.1 ms, 40 us (p99 74). The hypercall is under 0.1 % of a handoff; Linux hotplug is all of the
  rest, so a faster handoff needs a non-Linux donor or a lighter offline path, not hypervisor work
  (7 of the 4000 `cache` calls lost their hotplug line in the trace and are classed wrong). `guest_us` is
  dominated by the driver's 100 ms console poll, not a latency. Pitfalls found: `console -f` replays the
  ring (old reports matched; the script drains it first); a 20 ms guest window races root's reclaim
  (harmless, 1000 cycles fine, default window 200 ms).
- **Phase 2, guest-initiated request** (2026-12-03, `experiments/pi_lend_req.sh`, guest `req=1`,
  `lend-req/<load>.csv`): the guest writes "q n" on the hvc console, root's policy daemon moves CPU 2 in
  (or refuses every 10th), the guest onlines it, checks a task runs there, offlines it and reports; root
  takes the core back. Idle root, 10k requests: 9000 granted, every one ok, no reclaim retries; request to
  online median 105 ms (p99 119, max 185) = console poll wait (driver polls every 100 ms) + give 53.8 ms
  (p99 70) + guest online; back 41.1 ms. Give is ~13 ms slower than in phase 1, likely because root idles
  (and `ondemand` clocks down) while it waits for a request. The 1000 refusals show up as the guest's
  2 s timeout (2001 ms median): the console is one-way, a real refuse reply needs a guest-to-root doorbell.
  `cache` (2 instances on root CPUs 0-1), 10k: 9000 granted, all ok, no retries; request to online 108.9 ms
  (p99 204, max 284), give 76.4 ms (p99 161), back 55.9 ms (p99 83); refusals 2004 ms. The median barely
  moves because the give overlaps the poll wait; the tail grows with root's hotplug cost.
  `stream`, 10k: 9000 granted, all ok, no retries; request to online 94.6 ms (p99 192, max 290), give
  73.9 ms (p99 162), back 55.5 ms (p99 65); refusals 2004 ms. Same picture as `cache`.
  `vm`, 10k: 9000 granted, all ok, no retries; request to online 104.8 ms (p99 206, max 357), give 72.3 ms
  (p99 165), back 55.5 ms (p99 87); refusals 2003 ms.
  `tlb-shootdown`, 10k: 8999 of 9000 grants ok, no retries; request to online 103.8 ms (p99 208, max 502),
  give 79.6 ms (p99 175), back 68.2 ms (p99 104); refusals 2003 ms. One grant (request 5977) failed: root
  moved the core in (give 81 ms) but the guest's online did not finish within its 2 s timeout, so it
  reported a refusal and root took the core back; the next request took 502 ms, then normal. Cause not
  known (guest hotplug stuck behind something under the IPI-heavy root); the board needed nothing.
  `membarrier`, 10k (2026-12-04): 9000 granted, all ok, no retries; request to online 110.7 ms (p99 203,
  max 261), give 64.9 ms (p99 156), back 43.8 ms (p99 55).
  `rmap`, `stack`, `pipeherd`, 10k each: 9000 of 9000 grants ok; request to online 106.8 / 106.0 / 107.6 ms
  (p99 203 / 189 / 175, max 265 / 265 / 245), give 60-72 ms, back 43 / 48 / 77 ms (p99 55 / 62 / 115;
  `pipeherd` back is slowest, 1 request needed a retry); refusals 2001 ms. All 6 phase-2 loads now done.
- **Phase 3, RT guest borrows a core for bursts** (2026-12-03, `pi_lend_req.sh` with guest `rt=1`,
  `lend-rt/`, `experiments/lend_rt.py`): cyclictest (1 kHz, FIFO 95) on the guest's CPU 3 the whole time;
  60 s idle and lend phases alternate; in lend phases the guest requests CPU 2 and runs a burst of two equal
  CPU-bound copies, one per core when granted, both on CPU 3 when refused (every 2nd). Idle root, 2000
  requests: burst 751 ms with the lent core vs 1519 ms without (2.02x); every grant ok, no reclaim
  retries, request to online 136 ms median. Cyclictest window max: idle phases p50 6 / p99 8 / max 23 us,
  lend phases 8 / 16 / 26 us (3.0M samples each), nothing over 100 us. Borrowing a core costs the RT
  task a few us; the burst load on CPU 3 itself, not the move, is the likely main part.
  `cache` on root CPUs 0-1 (1848 of 2000 requests; the run was cut at 12:09 by a mis-queued second run,
  rc 4): burst 504 ms vs 1067 ms (2.12x), request to online 127 ms median (p99 203), give 78 ms, back
  55 ms, every grant ok. Window max: idle phases p50 42 / p99 61 / max 93 us, 0 of 2.2M samples over
  100 us; lend phases 55 / 118 / 136 us and 924 of 2.2M samples (0.04 %) over 100 us. The 924 equals the
  grant count by coincidence: the misses sit in 64 of 2163 lend windows (1-54 per window, worst 136 us) and do
  not line up with the guest's online or offline of the core (console timestamps vs 1 s windows). Likely
  the burst copy on the borrowed core adding L3/DRAM pressure on top of `cache` (this demo cell is
  uncoloured); not yet tested (a run with the lent core onlined but idle would tell).
  `vm` on root CPUs 0-1 (2000 requests): burst 493 ms vs 1013 ms (2.06x), request to online 131 ms median
  (p99 201), give 71 ms, back 54 ms, every grant ok. Window max: idle phases p50 34 / p99 58 / max 124 us,
  22 of 2.3M samples over 100 us; lend phases 46 / 114 / 133 us, 654 of 2.3M over. Same picture as
  `cache`: the load alone already reaches past 100 us now and then, the lend phases (burst on the lent
  core) about 30x more often.
  `stream` (2000 requests): burst 497 ms vs 1033 ms (2.08x), request to online 145 ms median (p99 225),
  give 70 ms, back 53 ms, every grant ok. Window max: idle phases p50 33 / p99 45 / max 58 us, lend phases
  39 / 84 / 94 us; 0 of 2.3M samples over 100 us in either. Unlike `cache` and `vm`, a bandwidth-bound
  root load leaves the lend phases under the deadline: the misses there need L3 contention, which fits the
  burst-copy explanation above.
- **Cost of a move to a running RT cell** (2026-12-03, `experiments/pi_lend_ct.sh`, `lend-ct/<load>`,
  `experiments/lend_ct.py`): the guest (`rpi5-linux-demo`, uncoloured) runs cyclictest on CPU 3 in 1 s
  windows while root moves CPU 2 into the guest cell and back as fast as it can (the guest never onlines it,
  so this is the hypercall's suspend of the cells alone); 6 x 120 s idle and move phases alternate.
  Idle root (7,844 moves, give 52.8 ms, back 35.3 ms median): window max p99 8 -> 38 us, max 9 -> 41 us,
  average 2 -> 1 us, nothing over 100 us. `cache` on root CPUs 0-1 (3,232 moves, give 120 ms, back 95 ms):
  p99 60 -> 65 us, max 78 -> 74 us, average 10.3 -> 12.3 us, nothing over 100 us: the shared-L3 contention
  costs more than the moves. So a running RT cell can receive or lose a core with a pause of tens of
  microseconds per move, far below its 100 us deadline here.
  `stream` (3,311 moves): p99 44 -> 55 us, max 56 -> 60 us, average 9.7 -> 12.3 us; `vm` (3,702 moves): p99
  60 -> 69 us, max 66 -> 81 us, average 7.4 -> 9.1 us; `tlb-shootdown` (2,566 moves): p99 50 -> 50 us,
  max 60 -> 56 us, average 5.7 -> 4.8 us; `pipeherd` (1,788 moves): p99 10 -> 15 us, max 11 -> 24 us,
  average 1 us. Nothing over 100 us in any phase: same picture.

## Fixes from 2026-09-29 (MemGuard and Zephyr verified on 2026-10-02; SD card kit untested)

- **MemGuard hang (E4)**: E4 ran right after E3 destroyed the 2+2 cell, so CPU 2 came back to Linux, whose
  `gic_cpu_init` cleared all PPI enables, including the EL2 timer (PPI 26) that refills the budget. The PMU
  count then only grew until it overflowed (~25 s at 20000) and CPU 2 blocked forever. PPI 26 is now
  removed from every cell's IRQ bitmap; the throttle loop no longer unmasks FIQ at EL2 (no FIQ vector);
  `memguard_exit` gives all PMU counters back to EL1.
- **Zephyr guest**: `zephyr/rpi5-jailhouse.overlay` + `.conf` on upstream `rpi_5`: RAM identity-mapped at
  0x30000000 (8 MB), GIC only (Jailhouse emulates GICD, maps GICV at the GICC address), console through
  Zephyr's `CONFIG_JAILHOUSE_DEBUG_CONSOLE` hypercall. `zephyr/rt-bench` is rt-bench as a cooperative
  Zephyr thread released by a `k_timer`; the expiry callback reads `CNTV_CVAL_EL0` (the deadline that
  fired), so `lat` covers the timer IRQ plus the Zephyr scheduler, like cyclictest. Same `W` line.
- **SD card kit**: apt runs from cloud-init `runcmd` and retries until the mirrors answer
  (log `/var/log/firstboot-apt.log`); the `packages` module had run before the network was up.

## Root-cell colouring (design, 2026-09-30)

**Result 2026-10-02:** boots with a 64 MB uncoloured pool for high-order allocations (without it the boot
hung on a failed order >= 5 allocation, seen on the serial console). With `cma=16M` it isolates better than
colorhog in a short S3 check (`cache`: 315 vs 469 L3 refills/period, 191 vs 232 us task); with the default
64 MB CMA area it does not (868), because CMA pages serve movable user allocations in every colour.
Full S3 as config `colkern` (S1 300 s + S3 1 run, `results/pi5-fixed/`): better than colorhog on averages
(`cache` 190 vs 232 us, 325 vs 469 L3 refills; `stream` 213 vs 307 us, 468 vs 790), but higher single-period
maxima under light loads (`memcpy` 641 vs 152 us). S3 x3 (2026-10-04): averages hold in every pass;
the higher maxima recur under idle (215/366/285 us vs ~140) and `pwalk` (545/584/382 vs ~135), the `memcpy`
one was pass 1 only. Miss rates stay at or below colorhog's (0.1-0.4 %), so these are rare single periods.
**Cause found 2026-10-21: proactive compaction.** The colour holes cap free blocks at order 4 outside the
64 MB pool, so `kcompactd` keeps compacting (`compaction_proactiveness` 20) and migrates thousands of pages in
bursts. Every long period with counter data fell in a second with such a burst (`pwalk`: 4000-7000 pages).
Probes (`experiments/pi_colkern_probe.sh`, S1 300 s x3 + S3 x3 each, `results/pi5-fixed/colkern-*`):
colorhog on top (`colkern-hog`) can take only 1 MB and changes nothing (93k pages migrated; long periods
idle 5, `pwalk` 8, max 539 us). With `vm.compaction_proactiveness=0` (`colkern-nocompact`): 0 pages migrated,
no period above 180 us under idle/`memcpy`/`pwalk` (max 170/162/168 us, colorhog level), averages unchanged
(`cache` 189 us, `stream` 214 us, `vm` 321 us).
S2 x3 with compaction off (2026-10-21): 18.8 % response misses (colkern 19.2 %, colorhog 29.2 %), worst
response 765 us (804), 20 stressors above 50 %: under load compaction barely matters, it only spoiled the
idle and light-load tail.
Fix (2026-10-22): `scripts/colkern-nocompact.service` (installed and enabled on the Pi) sets
`vm.compaction_proactiveness=0` at boot only when the cmdline has `jailhouse_colours=`; the normal kernel keeps
the default 20. A kernel-side fix cannot avoid the fragmentation: reserving 32 KB of every 128 KB always leaves
96 KB gaps, so outside the 64 MB pool no free block exceeds order 4.

jailhouse-rt cannot colour the root cell: `hypervisor/setup.c` maps the root memory regions 1:1, and
colouring works by mapping scattered physical fragments to contiguous cell addresses, which is impossible
under an already running Linux (late launch). So the root side must be excluded by Linux itself at boot.

- Colours repeat every 128 KB (32 colours x 4 KB). Keeping colours 24-31 away from Linux means reserving
  32 KB of every 128 KB: 6144 ranges over the 768 MB root RAM, 192 MB in total (colorhog pins ~120 MB).
- arm64 6.6 holds 1024 early memblock memory regions (`INIT_MEMBLOCK_REGIONS * 8`) and 128+NR_CPUS+1
  reserved ones, `/reserved-memory` only 64 (`MAX_RESERVED_REGIONS`), and arm64 has no `memmap=`.
  A DT or command-line list therefore does not fit.
- Implemented in `patches/linux-rpi-6.6-jailhouse-colours.patch`: early param
  `jailhouse_colours=<first>-<last>`; in `mem_init()` (first try in `bootmem_init()` hung the boot), after `paging_init()`
  (which calls `memblock_allow_resize()`, `arch/arm64/mm/mmu.c`) and before memblock hands pages to the
  buddy allocator, `memblock_reserve()` every guest-colour range inside the root RAM. The reserved
  array then grows as needed. Pages stay in the linear map but are never allocated. It runs after the CMA
  reservation (CMA needs contiguous memory), so the kernel image, early page tables and the CMA area still
  touch the guest colours; shrink `cma=` if that shows up in the L3 refills.
- DMA and the page cache follow automatically; nothing changes in Jailhouse. colorhog becomes unnecessary,
  and the guest configs keep their colours. Validate with `/proc/iomem`, `MemTotal` (~576 MB), and
  L3 refills of the coloured guest under `cache` load (colorhog numbers as the baseline).

## How to rebuild and redeploy

```bash
# kernel (branch jailhouse-6.6 in raspberrypi-linux/, output in build/kernel-6.6)
cd raspberrypi-linux && make O=../build/kernel-6.6 ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j16 Image modules dtbs
cd .. && scripts/install_kernel.sh      # installs to /boot/firmware/jh66/, keeps jh66/cmdline.txt, tryboots
# jailhouse-rt
cd jailhouse-rt && make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- KDIR=../build/kernel-6.6 -j16
rsync -a --checksum -e "ssh -i ~/.ssh/id_ed25519_rpi5" ./ pi@rpi5.local:jailhouse-rt/ && ssh ... sync
# on the Pi
sudo cp hypervisor/jailhouse.bin /lib/firmware/ && sudo insmod driver/jailhouse.ko
sudo ./tools/jailhouse enable configs/arm64/rpi5.cell
```

- After changing a hypervisor header, check that the build regenerates
  `hypervisor/arch/arm64/include/generated/asm/asm-defines.h` (fixed 2026-11-10: the rule lacked `FORCE`). A stale
  copy with old per-cpu offsets resets the board at `jailhouse enable` without any output.
- Always `sync` on the Pi after copying files. A hang loses unsynced writes (a `.cell` file got truncated once).
- Netconsole for Linux crashes: host `nc -klu 6666`, Pi `sudo modprobe netconsole netconsole=@/eth0,6666@10.42.0.1/`.
- After a host reboot, Docker blocks the Wi-Fi sharing again:
  `sudo iptables -I DOCKER-USER -i enp5s0 -j ACCEPT` and
  `sudo iptables -I DOCKER-USER -o enp5s0 -m conntrack --ctstate RELATED,ESTABLISHED -j ACCEPT`.

## Pi boot config (for reference / rollback)

- `/boot/firmware/config.txt`: `kernel=kernel8.img`, `enable_uart=1`, fan params, `os_prefix=jh66/`
  (delete the `os_prefix` line to go back to the stock 6.18 kernel).
- `/boot/firmware/jh66/cmdline.txt`: `... id_aa64mmfr1.vh=0 kvm-arm.mode=none mem=768M`
  (backup `cmdline.txt.orig`). Stock `/boot/firmware/cmdline.txt` has the first two only.
- Memory: Linux 0x0–0x2fffffff, cells 0x30000000–0x3ebfffff, hypervisor 0x3ec00000–0x3fbfffff (16 MB), VideoCore from 0x3fc00000.

## Kernel / jailhouse-rt changes

- Kernel config (build/kernel-6.6, bcm2711_defconfig + LOCALVERSION -v8-jailhouse): since 2026-10-02 also
  `SOFTLOCKUP_DETECTOR`, `HARDLOCKUP_DETECTOR` (buddy) and `WQ_WATCHDOG`, so a stuck root CPU prints a
  backtrace to the serial console.
- Kernel: `patches/linux-rpi-6.6-jailhouse-colours.patch` (root-cell colour reservation, see above) and
  `patches/linux-rpi-6.6-jailhouse-exports.patch` (apply to raspberrypi/linux `rpi-6.6.y` at 6.6.78):
  export `ioremap_page_range`, `__get_vm_area_caller`,
  `__hyp_stub_vectors`; new `ioremap_page_range_exec()` (plain `ioremap_page_range` forces NX, which
  crashed the first `enable` with an instruction abort in the hypervisor entry).
- jailhouse-rt: tracked in `jailhouse-rt/` (imported unmodified from v0.12 in its own commit, so
  `git log -p -- jailhouse-rt` shows the port): driver API fixes (sysfs groups, overlay call, vm_area),
  Kbuild `always` → `always-y`, stdarg shims, QoS no-platform fallback, MemGuard BCM2712 section
  (`CONFIG_MACH_RPI5`: PMU IRQs 48–51, EL2 timer IRQ 26; IRQ table bound 320 not verified),
  `configs/arm64/rpi5.c` and `rpi5-inmate-demo.c`.
  MemGuard changes 2026-11-10 (on the Pi since then, measurements unaffected): stats line per CPU at each
  `memguard_call` (budget in effect, overruns, blocked time, L2 refills), event count fixed modulo 2^32, and
  only counter 5 reserved for EL2 (HPMN was 4, which also hid counter 4 from Linux). Old binary on the Pi:
  `~/jailhouse.bin.20261002`.
- Zephyr: `zephyr/` (overlay + Kconfig fragment on upstream `rpi_5`, `rt-bench` app), cell
  `configs/arm64/rpi5-zephyr.c`, build with `scripts/build_zephyr.sh`.
- Local only, not in this repo: `raspberrypi-linux/` (own git, branch `jailhouse-6.6`, uncommitted),
  `build/` and `third_party/` (includes the Zephyr clone and its Python venv).
- SD card: `sdcard/flash_sd.sh` fills the password hash and SSH key into `sdcard/firstboot/user-data`
  at flash time; the password stays in `sdcard/firstboot/.pi-password` (not in the repo).
