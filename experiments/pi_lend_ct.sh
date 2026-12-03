#!/bin/bash
# Core lending, cost of a move to a running RT cell (TODO A3; runs ON the Pi).
# The PREEMPT_RT guest runs cyclictest on its own core (CPU 3) in ct_secs
# windows ("L <samples> <min> <avg> <max> <over>" on the console). It boots
# with the lending DT but without lend=1, so it never onlines CPU 2: root only
# moves the parked core into the guest cell and back. Each move suspends the
# root, source and destination cells, so this isolates that pause from the
# guest's own hotplug. Phases alternate, DUR s each, REPS times:
#   idle  no moves;  move  cpu move 2 linux-guest / cpu move 2 0 back to back
# Output: lend-ct/<LOAD>/console.log (timestamped L lines), markers.log
# (PHASE idle|move <t>), moves.csv "t_us,give_us,back_us". lend_ct.py splits
# the windows by phase.
#   REPS=6 DUR=120 SECS=1 ~/experiments/pi_lend_ct.sh ~/results-lend
RES=${1:-$HOME/results-lend}
CPU=${CPU:-2}
DUR=${DUR:-120}
REPS=${REPS:-6}
SECS=${SECS:-1}
LOAD=${LOAD:-none}
. "$(dirname "$0")/lib.sh"
use_config lend-ct/$LOAD
on=/sys/devices/system/cpu/cpu$CPU/online

[ -e "$OUT/done" ] && { log "$OUT done, skipping"; exit 0; }
rm -f "$OUT"/console.log "$OUT"/moves.csv "$OUT"/markers.log
if [ "$(cat /sys/devices/jailhouse/enabled 2>/dev/null)" != 1 ]; then
	sudo cp "$JH/hypervisor/jailhouse.bin" /lib/firmware/
	lsmod | grep -q '^jailhouse' || sudo insmod "$JH/driver/jailhouse.ko"
	jh enable "$JH/configs/arm64/rpi5.cell" || { log "enable failed"; exit 1; }
fi
for c in rt-bench linux-guest zephyr; do
	jh cell list | grep -q " $c " && jh cell destroy "$c"
done
[ "$(cat "$on")" = 1 ] || echo 1 | sudo tee "$on" >/dev/null
(cd "$JH" && sudo ./tools/jailhouse cell linux -d configs/arm64/dts/inmate-rpi5-lend.dtb \
	-c "console=hvc0 earlycon=jailhouse ct_secs=$SECS ct_deadline=100 loglevel=1" \
	configs/arm64/rpi5-linux-demo.cell "$HOME/linux-guest/Image-lend" >/dev/null) ||
	{ log "linux guest start failed"; exit 1; }
sleep 15	# guest boot and its first window
start_logger
pid=
if [ "$LOAD" != none ]; then
	taskset -c 0-1 stress-ng --"$LOAD" 2 -t 0 >/dev/null 2>&1 &
	pid=$!
fi
check_thermal
echo t_us,give_us,back_us > "$OUT/moves.csv"
for ((r = 1; r <= REPS; r++)); do
	mark PHASE idle "$r"
	sleep "$DUR"
	mark PHASE move "$r"
	end=$((SECONDS + DUR))
	while ((SECONDS < end)); do
		t0=$EPOCHREALTIME
		jh cpu move "$CPU" linux-guest || { log "give failed"; break 2; }
		t1=$EPOCHREALTIME
		tries=0
		until jh cpu move "$CPU" 0 2>/dev/null; do
			((++tries > 100)) && { log "back failed"; break 3; }
		done
		t2=$EPOCHREALTIME
		echo "${t0/./},$(( ${t1/./} - ${t0/./} )),$(( ${t2/./} - ${t1/./} ))" >> "$OUT/moves.csv"
	done
done
mark PHASE end
sleep $((SECS + 2))	# last window's line
[ -n "$pid" ] && kill "$pid"
sudo pkill -f "[j]ailhouse console -f"
check_thermal
touch "$OUT/done"
log "lend-ct $LOAD done: $(($(wc -l < "$OUT/moves.csv") - 1)) move cycles"
