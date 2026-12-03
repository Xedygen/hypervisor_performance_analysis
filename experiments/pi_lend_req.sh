#!/bin/bash
# Core lending phase 2, guest-initiated (TODO A5; runs ON the Pi). The
# PREEMPT_RT guest boots with req=1: it asks for a core on its console
# ("q <n>"), onlines CPU 2 if root moves it in, checks a task runs there,
# offlines it and reports "r <n> <granted> <ok> <req_us>". Root is the only
# cell that moves cores: this script is its policy daemon. It refuses every
# REFUSE-th request (0 = never) to exercise the refuse path, grants the rest
# with "jailhouse cpu move", and takes the core back on the guest's report.
# The request travels over the hypervisor console, whose driver polls every
# 100 ms, so req_us is poll wait + give; a doorbell would remove the first.
# The console is one-way: the guest sees a refusal as a timeout (req_ms).
# Output: lend-req/<LOAD>.csv "n,granted,ok,req_us,give_us,back_us,tries"
#   req_us   guest: request to its online write succeeding (or timing out)
#   give_us  root: offline + move ioctl;  back_us: move back + online
#   CYCLES=10000 LOAD=none REFUSE=10 ~/experiments/pi_lend_req.sh ~/results-lend
# Phase 3 (TODO A6): ARGS='rt=1 ct_secs=1 ph_s=60' NAME=rt adds the guest's
# cyclictest on CPU 3 and a load burst per request (console.log: L, P, b lines;
# experiments/lend_rt.py).
RES=${1:-$HOME/results-lend}
CPU=${CPU:-2}
CYCLES=${CYCLES:-1000}
LOAD=${LOAD:-none}
REFUSE=${REFUSE:-10}
REQ_MS=${REQ_MS:-2000}
WIN=${WIN:-200000}
ARGS=${ARGS:-}	# extra guest command line
NAME=${NAME:-$LOAD}
. "$(dirname "$0")/lib.sh"
use_config lend-req
on=/sys/devices/system/cpu/cpu$CPU/online
csv=$OUT/$NAME.csv
[ -s "$csv" ] && { log "$csv exists, skipping"; exit 0; }

if [ "$(cat /sys/devices/jailhouse/enabled 2>/dev/null)" != 1 ]; then
	sudo cp "$JH/hypervisor/jailhouse.bin" /lib/firmware/
	lsmod | grep -q '^jailhouse' || sudo insmod "$JH/driver/jailhouse.ko"
	jh enable "$JH/configs/arm64/rpi5.cell" || { log "enable failed"; exit 1; }
fi
for c in rt-bench linux-guest zephyr; do
	jh cell list | grep -q " $c " && jh cell destroy "$c"
done
[ "$(cat "$on")" = 1 ] || echo 1 | sudo tee "$on" >/dev/null
start_logger
pid=
if [ "$LOAD" != none ]; then
	taskset -c 0-1 stress-ng --"$LOAD" 2 -t 0 >/dev/null 2>&1 &
	pid=$!
	sleep 5
fi
check_thermal
mark START lend-req "$LOAD" "$CYCLES"
echo n,granted,ok,req_us,give_us,back_us,tries > "$csv.part"
# root shell; the guest starts inside it so its first request is not lost
# in the replayed ring
sudo bash -c '
jh=$1; cpu=$2; n=$3; on=$4; refuse=$5; cmd=$6
coproc CON { exec "$jh" console -f; }
trap "kill \$CON_PID 2>/dev/null" EXIT
while read -r -t 2 -u "${CON[0]}" l; do :; done	# replayed ring
eval "$cmd" >/dev/null || exit 5
done_n=0 give=0
while ((done_n < n)); do
	read -r -t 30 -u "${CON[0]}" l || exit 4
	l=${l%[[:cntrl:]]}
	if [[ $l =~ ^q\ ([0-9]+)$ ]]; then
		q=${BASH_REMATCH[1]} give=0
		((refuse > 0 && q % refuse == 0)) && continue
		t0=$EPOCHREALTIME
		"$jh" cpu move "$cpu" linux-guest || exit 1
		t1=$EPOCHREALTIME
		give=$(( ${t1/./} - ${t0/./} ))
	elif [[ $l =~ ^r\ ([0-9]+)\ ([01])\ ([01])\ ([0-9]+)$ ]]; then
		back=0 tries=0
		if ((give > 0)); then
			t2=$EPOCHREALTIME
			until "$jh" cpu move "$cpu" 0 2>/dev/null; do
				((++tries > 20000)) && exit 2
			done
			t3=$EPOCHREALTIME
			back=$(( ${t3/./} - ${t2/./} ))
			[ "$(< "$on")" = 1 ] || exit 3
		fi
		echo "${BASH_REMATCH[1]},${BASH_REMATCH[2]},${BASH_REMATCH[3]},${BASH_REMATCH[4]},$give,$back,$tries"
		done_n=$((done_n + 1)) give=0
	fi
done >> "$7"' _ "$JH/tools/jailhouse" "$CPU" "$CYCLES" "$on" "$REFUSE" \
	"cd $JH && ./tools/jailhouse cell linux -d configs/arm64/dts/inmate-rpi5-lend.dtb \
	-c 'console=hvc0 earlycon=jailhouse req=1 req_ms=$REQ_MS lend_us=$WIN $ARGS loglevel=1' \
	configs/arm64/rpi5-linux-demo.cell $HOME/linux-guest/Image-req" "$csv.part"
rc=$?
[ -n "$pid" ] && { kill "$pid"; wait "$pid" 2>/dev/null; }
mark END lend-req "$LOAD" "$CYCLES" "$rc"
mv "$csv.part" "$csv"
log "lend-req $NAME ($LOAD): rc $rc, $(($(wc -l < "$csv") - 1)) requests, cpu$CPU online $(cat "$on")"
