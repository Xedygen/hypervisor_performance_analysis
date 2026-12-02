#!/bin/bash
# Core lending phase 1 (runs ON the Pi): move CPU 2 between the root cell and
# the PREEMPT_RT Linux guest CYCLES times with the move-cpu hypercall
# ("jailhouse cpu move"). The guest boots with a DT listing CPU 2 as well
# (inmate-rpi5-lend.dts) and lend=1, which makes its init online the core
# whenever the guest owns it, check that a task runs there, offline it again
# and report it. Root waits for that report, then takes the core back; the
# driver offlines/onlines it on the root side.
# Output: lend/<LOAD>.csv "cycle,give_us,guest_us,back_us,tries,uses,gon_us":
#   give_us   root offline + move to the guest (one ioctl)
#   guest_us  until root reads the guest's report that it onlined, used and
#             offlined the core ("u <n> <ok> <cs>" on the hypervisor console;
#             includes the driver's 100 ms console poll, not a latency)
#   back_us   move back to root + root online (one ioctl)
#   tries     failed reclaim attempts (core not parked yet)
#   uses      guest online/offline rounds since the last cycle (normally 1)
#   gon_us    the guest's own online write, from /proc/uptime (10 ms steps)
# A guest line with ok != 1 (task did not run on the core) goes to stderr.
# TRACE=1 also records the driver's move ioctl with ftrace function_graph
# (lend/<LOAD>-ftrace.csv + .trace): remove_cpu and add_cpu are Linux's
# hotplug, the rest of jailhouse_cmd_cpu_move is mostly the hypercall
# (experiments/lend_split.py splits it).
#   CYCLES=100000 LOAD=cache ~/experiments/pi_lend.sh ~/results-lend
RES=${1:-$HOME/results-lend}
CPU=${CPU:-2}
CYCLES=${CYCLES:-1000}
LOAD=${LOAD:-none}
TRACE=${TRACE:-0}
GLOG=${GLOG:-1}	# guest kernel loglevel
WIN=${WIN:-200000}	# guest wait after each report (us)
. "$(dirname "$0")/lib.sh"
use_config lend
on=/sys/devices/system/cpu/cpu$CPU/online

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
	-c "console=hvc0 earlycon=jailhouse lend=1 lend_us=$WIN loglevel=$GLOG" \
	configs/arm64/rpi5-linux-demo.cell "$HOME/linux-guest/Image-lend" >/dev/null) ||
	{ log "linux guest start failed"; exit 1; }
start_logger
sleep 5

csv=$OUT/$LOAD.csv
[ "$TRACE" = 1 ] && csv=$OUT/$LOAD-ftrace.csv
[ -s "$csv" ] && { log "$csv exists, skipping"; exit 0; }
pid=
if [ "$LOAD" != none ]; then
	taskset -c 0-1 stress-ng --"$LOAD" 2 -t 0 >/dev/null 2>&1 &
	pid=$!
	sleep 5
fi
check_thermal
mark START lend "$LOAD" "$CYCLES"
tr=/sys/kernel/tracing
if [ "$TRACE" = 1 ]; then
	sudo sh -c "echo 0 > $tr/tracing_on; echo nop > $tr/current_tracer
		echo 16384 > $tr/buffer_size_kb; echo jailhouse_cmd_cpu_move > $tr/set_graph_function
		echo 2 > $tr/max_graph_depth; echo function_graph > $tr/current_tracer
		echo > $tr/trace; echo 1 > $tr/tracing_on"
fi
echo cycle,give_us,guest_us,back_us,tries,uses,gon_us > "$csv.part"
# root shell: the timed part only forks the tool; the guest's console comes
# in through a coprocess
sudo bash -c '
jh=$1; cpu=$2; n=$3; on=$4
coproc CON { exec "$jh" console -f; }
trap "kill \$CON_PID 2>/dev/null" EXIT
# console -f first replays the ring, which holds reports of earlier runs;
# the guest is quiet until it gets the core
while read -r -t 2 -u "${CON[0]}" l; do :; done
last=0
for ((i = 1; i <= n; i++)); do
	t0=$EPOCHREALTIME
	"$jh" cpu move "$cpu" linux-guest || exit 1
	t1=$EPOCHREALTIME
	# first guest report newer than the last one: lines can be lost when
	# the console ring overflows, and the guest may use the core more than
	# once before root takes it back
	end=$((SECONDS + 30)) u=0
	while ((u <= last)); do
		((SECONDS < end)) || exit 4
		read -r -t 10 -u "${CON[0]}" l || exit 4
		l=${l%[[:cntrl:]]}
		[[ $l =~ ^u\ ([0-9]+)\ ([01])\ ([0-9]+)$ ]] && u=${BASH_REMATCH[1]}
	done
	[ "${BASH_REMATCH[2]}" = 1 ] || echo "$i: guest reported \"$l\"" >&2
	uses=$((u - last)) last=$u
	t2=$EPOCHREALTIME
	tries=0
	until "$jh" cpu move "$cpu" 0 2>/dev/null; do
		((++tries > 20000)) && exit 2
	done
	t3=$EPOCHREALTIME
	[ "$(< "$on")" = 1 ] || exit 3
	echo "$i,$(( ${t1/./} - ${t0/./} )),$(( ${t2/./} - ${t1/./} )),$(( ${t3/./} - ${t2/./} )),$tries,$uses,${BASH_REMATCH[3]}0000"
done >> "$5"' _ "$JH/tools/jailhouse" "$CPU" "$CYCLES" "$on" "$csv.part"
rc=$?
if [ "$TRACE" = 1 ]; then
	sudo sh -c "echo 0 > $tr/tracing_on; cat $tr/trace > '${csv%.csv}.trace'
		echo nop > $tr/current_tracer; echo > $tr/set_graph_function"
fi
[ -n "$pid" ] && { kill "$pid"; wait "$pid" 2>/dev/null; }
mark END lend "$LOAD" "$CYCLES" "$rc"
mv "$csv.part" "$csv"
log "lend $LOAD: rc $rc, $(($(wc -l < "$csv") - 1)) cycles, cpu$CPU online $(cat "$on")," \
    "guest: $(grep -a ' u [0-9]' "$OUT/console.log" | tail -1 | cut -d' ' -f2-)"
