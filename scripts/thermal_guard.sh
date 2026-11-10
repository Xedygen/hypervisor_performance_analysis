#!/bin/bash
# Thermal guard for unattended experiments on the Pi 5.
# Logs temperature, fan speed and firmware throttle flags every 2 s to
# /var/log/thermal.csv. At LIMIT millidegrees or more it kills the load
# generators and creates /run/thermal-abort; experiment scripts check it.
# Install: scripts/thermal-guard.service (runs this as root).
# The loop forks nothing (bash builtins only): the earlier version forked
# cat/date/vcgencmd/sleep every 2 s, and those page copies were ~70 % of the
# idle root's L2 refills, enough to evict a coloured guest's lines.
LIMIT=${LIMIT:-75000}
LOG=/var/log/thermal.csv
FLAG=/run/thermal-abort
KILL_PATTERN='stress-ng|pwalk|UnixBench'

[ -f "$LOG" ] || echo "time,temp_mC,fan_rpm,fan_pwm,throttled" > "$LOG"
fan=$(ls -d /sys/devices/platform/cooling_fan/hwmon/hwmon* 2>/dev/null | head -1)
# firmware throttle flags as cached by the kernel (refreshed by raspberrypi-hwmon)
thr_file=$(ls /sys/devices/platform/soc*/*firmware*/get_throttled 2>/dev/null | head -1)
# read -t on a pipe we hold open for writing never gets data: a fork-free sleep
exec {sleepfd}<> <(:)

while true; do
  read -r t < /sys/class/thermal/thermal_zone0/temp
  rpm=-1 pwm=-1 thr=
  if [ -n "$fan" ]; then
    read -r rpm < "$fan/fan1_input" || rpm=-1
    read -r pwm < "$fan/pwm1" || pwm=-1
  fi
  [ -n "$thr_file" ] && read -r thr < "$thr_file"
  printf -v now '%(%s)T' -1
  echo "$now,$t,$rpm,$pwm,0x${thr:-?}" >> "$LOG"
  if [ "$t" -ge "$LIMIT" ]; then
    echo "$now temp $t >= $LIMIT, killing load" >> "$FLAG"
    pkill -9 -f -E "$KILL_PATTERN"
  fi
  read -r -t 2 -u "$sleepfd"
done
