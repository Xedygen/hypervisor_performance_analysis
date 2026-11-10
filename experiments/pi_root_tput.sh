#!/bin/bash
# Root-cell throughput under MemGuard: stress-ng bogo ops/s of the cache, stream
# and vm stressors on the root CPUs, coloured guest running, MemGuard off and at
# budgets 20000/5000/1000 (root-tput-<cfg>/tput.txt, one stress-ng metrics block
# per run). Runs ON the Pi; cfg as in pi_e4_repeat.sh (colkern after the tryboot
# with jh66/cmdline-col.txt, colhog on the normal kernel):
#   FIX_FREQ=1 nohup ~/experiments/pi_root_tput.sh ~/results-fixed colhog >> ~/results-fixed/tput.log 2>&1 &
RES=${1:-$HOME/results-fixed}
CFG=${2:-colkern}
SECS=${SECS:-30}
REPS=${REPS:-3}
. "$(dirname "$0")/lib.sh"
grep -q jailhouse_colours= /proc/cmdline && k=colkern || k=colhog
[ "$CFG" = "$k" ] || { log "$CFG needs the other kernel, abort"; exit 1; }
log "root throughput $CFG start, temp $(temp)"
use_config "root-tput-$CFG"
start_cell rpi5-rtbench-col
[ "$CFG" = colhog ] && hog_on 24 31
for r in $(seq 1 "$REPS"); do
	for budget in 0 20000 5000 1000; do
		jh cell memguard 0 1000 "$budget"
		for load in cache stream vm; do
			check_thermal
			mark START tput "$load-$budget" "$r"
			echo "=== $load budget $budget rep $r" >> "$OUT/tput.txt"
			case $load in
			vm) opt=(--vm "$NLOAD" --vm-bytes 64M) ;;
			*)  opt=(--"$load" "$NLOAD") ;;
			esac
			stress-ng "${opt[@]}" --taskset "$ROOT_CPUS" --timeout "${SECS}s" \
				--metrics-brief >> "$OUT/tput.txt" 2>&1
			mark END tput "$load-$budget" "$r" $?
			sleep 2
		done
	done
done
jh cell memguard 0 0 0
[ "$CFG" = colhog ] && hog_off
log "root throughput $CFG done, temp $(temp)"
