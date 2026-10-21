#!/bin/bash
# colkern (guest coloured 8/32, root kept out of colours 24-31 by the
# root-colour kernel) S3 x3 and S2 x3, adding to an existing campaign. Runs ON
# the Pi after a tryboot with jh66/cmdline-col.txt; finished runs are skipped:
#   FIX_FREQ=1 nohup ~/experiments/pi_colkern.sh ~/results-fixed >> ~/results-fixed/colkern.log 2>&1 &
RES=${1:-$HOME/results-fixed}
. "$(dirname "$0")/lib.sh"
# a watchdog reset after a tryboot boots the normal kernel: never record that as colkern
grep -q jailhouse_colours= /proc/cmdline || { log "not booted with jailhouse_colours=, abort"; exit 1; }
log "colkern start ($(grep -o 'jailhouse_colours=[^ ]*\|cma=[^ ]*' /proc/cmdline | xargs)), temp $(temp)"
use_config colkern
start_cell rpi5-rtbench-col
s3_hw 3 60
s2_stressors 3
log "colkern done, temp $(temp)"
touch "$RES/COLKERN_DONE"
