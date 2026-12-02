#!/bin/bash
# Core lending under more root loads (runs ON the Pi): pi_lend.sh once per
# load, skipping finished CSVs, so rerunning it continues after a reset.
# The IPI-heavy stressors are the ones that hung the board before the
# 2026-10-02 IRQ fixes (TODO B12/B13); here they also hit the move path.
# First a short ftrace run idle and under cache (TODO A2: how much of a
# handoff is the hypercall), then the loads. Touch $RES/STOP to end after the current run.
#   nohup ~/experiments/lend_loads.sh ~/results-lend > ~/lend-loads.log 2>&1 &
RES=${1:-$HOME/results-lend}
LOADS=${LOADS:-stream vm membarrier tlb-shootdown rmap stack pipeherd}
for load in none cache; do
	[ -e "$RES/STOP" ] && break
	TRACE=1 CYCLES=${TCYCLES:-2000} LOAD=$load "$(dirname "$0")/pi_lend.sh" "$RES"
done
for load in $LOADS; do
	[ -e "$RES/STOP" ] && break
	CYCLES=${CYCLES:-10000} LOAD=$load "$(dirname "$0")/pi_lend.sh" "$RES"
done
echo LOADS-DONE
