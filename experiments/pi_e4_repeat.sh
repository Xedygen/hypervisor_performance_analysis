#!/bin/bash
# E4 at budget 1000 up to REPS repetitions (default 3; rep 1 is from pi_extra.sh
# or pi_colkern_mg.sh; finished repetitions are skipped). Runs ON the Pi:
#   colkern  needs the tryboot with jh66/cmdline-col.txt
#   colhog   needs the normal kernel
#   FIX_FREQ=1 nohup ~/experiments/pi_e4_repeat.sh ~/results-fixed colhog >> ~/results-fixed/e4rep.log 2>&1 &
RES=${1:-$HOME/results-fixed}
CFG=${2:-colkern}
. "$(dirname "$0")/lib.sh"
grep -q jailhouse_colours= /proc/cmdline && k=colkern || k=colhog
[ "$CFG" = "$k" ] || { log "$CFG needs the other kernel, abort"; exit 1; }
log "E4 repeat $CFG start, temp $(temp)"
use_config "extra-e4-mg1000-$CFG"
start_cell rpi5-rtbench-col
[ "$CFG" = colhog ] && hog_on 24 31
jh cell memguard 0 1000 1000 && mark MEMGUARD 1000 1000
loads_run e4 "${REPS:-3}" 60 idle cache stream vm
jh cell memguard 0 0 0
[ "$CFG" = colhog ] && hog_off
log "E4 repeat $CFG done, temp $(temp)"
