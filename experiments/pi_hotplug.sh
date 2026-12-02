#!/bin/bash
# Core lending phase 0: how long root Linux takes to give a core away and get
# it back (runs ON the Pi). Each cycle writes 0, then 1, to cpu<CPU>/online and
# times both writes; both block until the hotplug state machine has finished.
# With Jailhouse enabled (no guest cell) CPU_OFF parks the core in EL2 and
# CPU_ON is emulated by the hypervisor; MODE=bare skips enabling it, so the
# firmware does the PSCI calls (broken after long offline times, TODO #3; the
# offline time here is milliseconds). Output: hotplug/<mode>-<load>.csv with
# "cycle,down_us,up_us". LOAD=cache|none runs the stressor on the other root
# CPUs while cycling.
#   FIX_FREQ=1 ~/experiments/pi_hotplug.sh ~/results-lend
RES=${1:-$HOME/results-lend}
CPU=${CPU:-3}
CYCLES=${CYCLES:-1000}
MODE=${MODE:-jh}
LOAD=${LOAD:-none}
. "$(dirname "$0")/lib.sh"
use_config hotplug
on=/sys/devices/system/cpu/cpu$CPU/online

if [ "$MODE" = jh ]; then
	if [ "$(cat /sys/devices/jailhouse/enabled 2>/dev/null)" != 1 ]; then
		sudo cp "$JH/hypervisor/jailhouse.bin" /lib/firmware/
		lsmod | grep -q '^jailhouse' || sudo insmod "$JH/driver/jailhouse.ko"
		jh enable "$JH/configs/arm64/rpi5.cell" || { log "enable failed"; exit 1; }
	fi
	for c in rt-bench linux-guest zephyr; do
		jh cell list | grep -q " $c " && jh cell destroy "$c"
	done
else
	[ "$(cat /sys/devices/jailhouse/enabled 2>/dev/null)" = 1 ] && { log "disable Jailhouse first"; exit 1; }
fi
[ "$(cat "$on")" = 1 ] || echo 1 | sudo tee "$on" >/dev/null

csv=$OUT/$MODE-$LOAD.csv
[ -s "$csv" ] && { log "$csv exists, skipping"; exit 0; }
pid=
if [ "$LOAD" != none ]; then
	ROOT_CPUS=0-$((CPU - 1)) NLOAD=$CPU
	taskset -c "0-$((CPU - 1))" stress-ng --"$LOAD" "$CPU" -t 0 >/dev/null 2>&1 &
	pid=$!
	sleep 5
fi
check_thermal
mark START hotplug "$MODE-$LOAD" "$CYCLES"
echo cycle,down_us,up_us > "$csv.part"
# root shell, so the timed writes are builtins (no fork inside the window)
sudo bash -c '
on=$1; n=$2; out=$3
for ((i = 1; i <= n; i++)); do
	t0=$EPOCHREALTIME; echo 0 > "$on" || exit 1
	t1=$EPOCHREALTIME; echo 1 > "$on" || exit 2
	t2=$EPOCHREALTIME
	echo "$i,$(( (${t1/./} - ${t0/./}) )),$(( (${t2/./} - ${t1/./}) ))"
	sleep 0.01
done >> "$out"' _ "$on" "$CYCLES" "$csv.part"
rc=$?
[ -n "$pid" ] && { kill "$pid"; wait "$pid" 2>/dev/null; }
mark END hotplug "$MODE-$LOAD" "$CYCLES" "$rc"
mv "$csv.part" "$csv"
log "hotplug $MODE-$LOAD: rc $rc, $(($(wc -l < "$csv") - 1)) cycles, cpu$CPU online $(cat "$on")"
