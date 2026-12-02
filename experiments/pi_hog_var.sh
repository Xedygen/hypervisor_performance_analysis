#!/bin/bash
# How much does colorhog's protection vary between instantiations? The guest
# task under `cache` with colhog ranged 185-306 us across sessions. Here one
# boot, coloured guest, REPS fresh colorhog starts (drop caches, hog_on), each
# followed by 60 s of `cache` on the root CPUs (extra-hogvar, load "cache",
# rep = instantiation; colorhog-<rep>.txt says what it held; TAG suffixes the
# directory, HOG_KEEP sets colorhog's untouched reserve in MB). Normal kernel.
#   FIX_FREQ=1 nohup ~/experiments/pi_hog_var.sh ~/results-quiet >> ~/results-quiet/hogvar.log 2>&1 &
RES=${1:-$HOME/results-quiet}
REPS=${REPS:-6}
. "$(dirname "$0")/lib.sh"
grep -q jailhouse_colours= /proc/cmdline && { log "needs the normal kernel, abort"; exit 1; }
log "colorhog variance start, temp $(temp)"
use_config "extra-hogvar${TAG:+-$TAG}"
start_cell rpi5-rtbench-col
for r in $(seq 1 "$REPS"); do
	already_run hogvar cache "$r" && continue
	hog_on 24 31
	cp "$OUT/colorhog.txt" "$OUT/colorhog-$r.txt"
	check_thermal
	mark START hogvar cache "$r"
	run_load cache 60
	mark END hogvar cache "$r" $?
	hog_off
done
log "colorhog variance done, temp $(temp)"
