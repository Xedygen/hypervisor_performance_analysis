#!/bin/bash
# S1 + S3 again with the fork-free thermal guard and irqmon (2026-11-10): the
# earlier campaigns' forking harness caused most of the coloured guests' idle
# and light-load tails. Same configs, durations and repetitions as
# pi_fixed.sh (S1 300 s, S3 3 x 60 s per load), fixed 2.4 GHz, one boot per
# kernel; finished steps are skipped. Runs ON the Pi:
#   normal kernel:      plain, col, colhog
#   colkern (tryboot):  colkern-nocompact
#   nohup ~/experiments/pi_quiet.sh ~/results-quiet >> ~/results-quiet/quiet.log 2>&1 &
RES=${1:-$HOME/results-quiet}
export FIX_FREQ=1
. "$(dirname "$0")/lib.sh"
mkdir -p "$RES"
grep -q 'forks nothing' /usr/local/bin/thermal_guard.sh ||
	{ log "the installed thermal guard still forks, abort"; exit 1; }
log "quiet S1/S3 start, temp $(temp)"

if grep -q jailhouse_colours= /proc/cmdline; then
	use_config colkern-nocompact
	start_cell rpi5-rtbench-col
	step s1 s1_idle 300 1
	step s3 s3_hw 3 60
else
	use_config plain
	start_cell rpi5-rtbench
	step s1 s1_idle 300 1
	step s3 s3_hw 3 60

	use_config col
	start_cell rpi5-rtbench-col
	step s1 s1_idle 300 1
	step s3 s3_hw 3 60

	use_config colhog
	start_cell rpi5-rtbench-col
	hog_on 24 31
	step s1 s1_idle 300 1
	step s3 s3_hw 3 60
	hog_off
fi
log "quiet S1/S3 done, temp $(temp)"
