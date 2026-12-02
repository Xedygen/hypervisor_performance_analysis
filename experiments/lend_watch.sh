#!/bin/bash
# Live view of a pi_lend.sh run (runs ON the Pi, Ctrl-C to quit):
#   ssh -t -i ~/.ssh/id_ed25519_rpi5 pi@10.42.0.150 experiments/lend_watch.sh
# One line per sample (every DT s): who owns CPU <CPU> now, busy % of each
# CPU root Linux has online over the last sample ("--" = not root's now),
# and the last finished cycle of the running CSV.
CPU=${CPU:-2}
DT=${DT:-0.1}
RES=${1:-$HOME/results-lend}
mask=/sys/devices/jailhouse/cells/1/cpus_assigned
declare -A pall pbusy

while :; do
	owner="root "
	[ -r $mask ] && (( 0x$(< $mask) >> CPU & 1 )) && owner="GUEST"

	declare -A pct=()
	while read -r name user nice sys idle iow irq soft steal _; do
		[[ $name == cpu[0-9]* ]] || continue
		c=${name#cpu}
		all=$((user + nice + sys + idle + iow + irq + soft + steal))
		busy=$((all - idle - iow))
		pct[$c]="  ?"
		d=$((all - ${pall[$c]:-$all}))
		((d > 0)) && pct[$c]=$(printf "%3d" $(( (busy - pbusy[$c]) * 100 / d )))
		pall[$c]=$all pbusy[$c]=$busy
	done < /proc/stat
	load=
	for c in 0 1 2 3; do
		if [ -n "${pct[$c]}" ]; then
			load+=" cpu$c ${pct[$c]}%"
		else
			unset "pall[$c]" "pbusy[$c]"	# offline: restart its delta
			load+=" cpu$c   --"
		fi
	done
	unset pct

	last=
	csv=$(ls -t "$RES"/lend/*.csv.part 2>/dev/null | head -1)
	if [ -n "$csv" ] && IFS=, read -r n give _ back _ < <(tail -1 "$csv") &&
	   [[ $n =~ ^[0-9]+$ ]]; then
		last="$(basename "$csv" .csv.part) #$n give $((give / 1000)) ms back $((back / 1000)) ms"
	fi
	printf "%s  cpu%d: %s |%s | %s\n" "$(date +%T.%2N)" "$CPU" "$owner" "$load" "$last"
	sleep "$DT"
done
