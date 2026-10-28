#!/bin/bash
# colkern with MemGuard, and the root-side cost of colkern. Runs ON the Pi after
# a tryboot with jh66/cmdline-col.txt (compaction off via colkern-nocompact.service):
#   E4  MemGuard budgets 20000/5000/1000 under idle/cache/stream/vm, as in
#       pi_extra.sh, guest coloured 8/32 (extra-e4-mg<budget>-colkern)
#   S4  UnixBench on the root cell with the coloured guest running
#       (colkern-nocompact/unixbench-colkern.txt)
#   S2  100 stressors x S2_REPS cycles with MemGuard at 1000 (colkern-mg1000)
#   FIX_FREQ=1 nohup ~/experiments/pi_colkern_mg.sh ~/results-fixed >> ~/results-fixed/colkern-mg.log 2>&1 &
# touch <results>/STOP ends the script before the next run.
RES=${1:-$HOME/results-fixed}
. "$(dirname "$0")/lib.sh"
grep -q jailhouse_colours= /proc/cmdline || { log "not booted with jailhouse_colours=, abort"; exit 1; }
log "colkern-mg start, compaction_proactiveness $(cat /proc/sys/vm/compaction_proactiveness), temp $(temp)"

for budget in 20000 5000 1000; do
	use_config "extra-e4-mg$budget-colkern"
	start_cell rpi5-rtbench-col
	jh cell memguard 0 1000 "$budget" && mark MEMGUARD 1000 "$budget"
	step e4 loads_run e4 1 60 idle cache stream vm
	jh cell memguard 0 0 0
done

use_config colkern-nocompact
start_cell rpi5-rtbench-col
step s4 s4_unixbench colkern

use_config colkern-mg1000
start_cell rpi5-rtbench-col
jh cell memguard 0 1000 1000 && mark MEMGUARD 1000 1000
step s2 s2_stressors "${S2_REPS:-3}"
jh cell memguard 0 0 0

log "colkern-mg done, temp $(temp)"
touch "$RES/COLKERN_MG_DONE"
