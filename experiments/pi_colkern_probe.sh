#!/bin/bash
# What causes colkern's rare long periods? Two probes on the root-colour kernel:
#   colkern-hog        colorhog on top (takes the free guest-colour pages, which
#                      under colkern exist only in the uncoloured 64 MB pool)
#   colkern-nocompact  vm.compaction_proactiveness=0 (kcompactd migrates pages
#                      in bursts: outside the pool no free block is above order 4)
# S1 x3 and S3 x3 each, colkern-nocompact also S2 x3. Both log /proc/vmstat migration counters every second (vmstat.log).
# Runs ON the Pi after a tryboot with jh66/cmdline-col.txt:
#   FIX_FREQ=1 nohup ~/experiments/pi_colkern_probe.sh ~/results-fixed colkern-nocompact >> ~/results-fixed/colkern-probe.log 2>&1 &
RES=${1:-$HOME/results-fixed}
CFG=${2:-colkern-hog}
. "$(dirname "$0")/lib.sh"
grep -q jailhouse_colours= /proc/cmdline || { log "not booted with jailhouse_colours=, abort"; exit 1; }
log "$CFG start, temp $(temp)"
use_config "$CFG"
start_cell rpi5-rtbench-col
(while sleep 1; do
	echo "$EPOCHREALTIME $(grep -E '^(pgmigrate_success|compact_migrate_scanned|compact_free_scanned|compact_stall|compact_daemon_wake|compact_daemon_migrate_scanned) ' \
		/proc/vmstat | awk '{print $2}' | xargs)"
done >> "$OUT/vmstat.log") &
vmstat_pid=$!
case $CFG in
colkern-hog)	hog_on 24 31 ;;
colkern-nocompact)
	old=$(cat /proc/sys/vm/compaction_proactiveness)
	echo 0 | sudo tee /proc/sys/vm/compaction_proactiveness >/dev/null ;;
esac
step s1 s1_idle 300 3
step s3 s3_hw 3 60
[ "$CFG" = colkern-nocompact ] && step s2 s2_stressors 3
case $CFG in
colkern-hog)	hog_off ;;
colkern-nocompact) echo "$old" | sudo tee /proc/sys/vm/compaction_proactiveness >/dev/null ;;
esac
kill "$vmstat_pid"
log "$CFG done, temp $(temp)"
touch "$RES/$CFG.done"
