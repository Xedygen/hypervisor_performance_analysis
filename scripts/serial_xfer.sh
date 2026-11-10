#!/usr/bin/env bash
# Work with the Pi 5 over its serial console when there is no network. Needs a
# logged-in shell on the console and scripts/serial_log.py writing the log.
#   serial_xfer.sh send "<command>" [wait s]     run a command, print the reply
#   serial_xfer.sh put <local file> <remote path> copy a file to the Pi
#   serial_xfer.sh get <remote path> <local dir>  copy a file or dir from the Pi
# Transfers are base64 over 115200 baud (~8 KB/s); get compares the md5 of the
# tarball on both ends. Kernel messages are muted (dmesg -n 1) during a get.
set -euo pipefail
TTY=${TTY:-/dev/ttyUSB0}
LOG=${LOG:-$HOME/rpi5-serial.log}

line() { printf '%s\r' "$1" > "$TTY"; }
since() { tail -c +$(($1 + 1)) "$LOG" | tr -d '\r\000'; }

case ${1:-} in
send)
	off=$(stat -c %s "$LOG"); line "$2"; sleep "${3:-2}"; since "$off" ;;
put)
	line " stty -echo; base64 -d > '$3' <<'B64EOF'"; sleep 0.5
	base64 -w 76 "$2" | while IFS= read -r l; do line "$l"; sleep 0.02; done
	line "B64EOF"; sleep 0.5
	off=$(stat -c %s "$LOG"); line "stty echo; md5sum '$3'"; sleep 1
	remote=$(since "$off" | grep -ao '^[0-9a-f]\{32\}' | head -1 || true)
	[ "$remote" = "$(md5sum < "$2" | cut -c1-32)" ] && echo "put ok: $3" ||
		{ echo "put FAILED: md5 differs ($remote)"; exit 1; } ;;
get)
	off=$(stat -c %s "$LOG")
	# markers split by '' so the echoed command line does not match them
	# one line: readline mangles multi-line input typed while a command runs
	line " sudo dmesg -n 1; stty -echo; tar czf /tmp/xfer.tgz -C '$(dirname "$2")' '$(basename "$2")'; echo @@M''D5 \$(md5sum < /tmp/xfer.tgz); echo @@B''EGIN@@; base64 -w 0 /tmp/xfer.tgz; echo; echo @@E''ND@@; rm /tmp/xfer.tgz; stty echo; sudo dmesg -n 8"
	for _ in $(seq 1 900); do sleep 1; since "$off" | grep -aq '^@@END@@' && break; done
	tmp=$(mktemp)
	since "$off" | sed -n '/@@BEGIN@@$/,/^@@END@@$/p' | sed '1d;$d' | tr -d '\n' | base64 -d > "$tmp" || true
	remote=$(since "$off" | grep -ao '@@MD5 [0-9a-f]\{32\}' | cut -c7- || true)
	if [ "$remote" != "$(md5sum < "$tmp" | cut -c1-32)" ]; then
		rm -f "$tmp"; echo "get FAILED: md5 differs, retry or pull a smaller part"; exit 1
	fi
	mkdir -p "$3"; tar xzf "$tmp" -C "$3"; rm -f "$tmp"; echo "get ok: $2 -> $3" ;;
*)
	sed -n '2,8p' "$0"; exit 1 ;;
esac
