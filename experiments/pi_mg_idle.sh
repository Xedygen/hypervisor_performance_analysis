#!/bin/bash
# Does MemGuard on an idle root slow the guest? E4 showed the idle guest task
# getting slower at tighter budgets (20000 -> 1000: ~20 -> ~24 us, L3 refills
# per period ~50 -> ~93), across sessions. Here all budgets run in one boot,
# root idle, coloured guest, REPS rounds in alternating order, 60 s each
# (extra-e4-idle-<cfg>[-<TAG>], load "idle-<budget>", 0 = MemGuard off; CELL picks
# the guest config, default the coloured rpi5-rtbench-col; ARGS its command line,
# e.g. ws-kb=256). Runs ON the Pi:
#   FIX_FREQ=1 nohup ~/experiments/pi_mg_idle.sh ~/results-fixed colhog >> ~/results-fixed/mgidle.log 2>&1 &
RES=${1:-$HOME/results-fixed}
CFG=${2:-colhog}
REPS=${REPS:-2}
CELL=${CELL:-rpi5-rtbench-col}
. "$(dirname "$0")/lib.sh"
grep -q jailhouse_colours= /proc/cmdline && k=colkern || k=colhog
[ "$CFG" = "$k" ] || { log "$CFG needs the other kernel, abort"; exit 1; }
log "MemGuard idle $CFG start, temp $(temp)"
use_config "extra-e4-idle-$CFG${TAG:+-$TAG}"
start_cell "$CELL" "${ARGS:-}"
[ "$CFG" = colhog ] && hog_on 24 31
for r in $(seq 1 "$REPS"); do
	order="0 20000 5000 1000 500"
	[ $((r % 2)) = 0 ] && order="500 1000 5000 20000 0"
	for b in $order; do
		already_run e4 "idle-$b" "$r" && continue
		check_thermal
		jh cell memguard 0 1000 "$b"
		mark START e4 "idle-$b" "$r"; sleep 60; mark END e4 "idle-$b" "$r" 0
		sleep 2
	done
done
jh cell memguard 0 0 0
[ "$CFG" = colhog ] && hog_off
log "MemGuard idle $CFG done, temp $(temp)"
