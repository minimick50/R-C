#!/bin/bash
# fly.sh <tag> <leg,leg...> ... : flies runs headless, one process per pair of arguments, and prints a summary
S=/tmp/claude-0/s/798204228421/scratchpad; P=/home/user/r-c; mkdir -p $S/fl
one(){ CC_LEGS=$2 CC_TEST=flight CC_SHOTS=$S/fl XDG_DATA_HOME=$S/fl/d_$1 $S/bin/slot timeout 200 $S/godot/Godot_v4.5.1-stable_linux.x86_64 --headless --fixed-fps 60 --path $P > $S/fl_$1.log 2>&1; }
T=(); while [ $# -gt 1 ]; do one $1 $2 & T+=($1); shift 2; done; wait
for x in "${T[@]}"; do echo "== $x"; grep -a "STAGE\|FLIGHT\|ARRIVED\|SKIPPED" $S/fl_$x.log; grep -a "SCRIPT ERR" $S/fl_$x.log | sort | uniq -c | head -5; grep -a -A1 "SCRIPT ERR" $S/fl_$x.log | grep "at:" | sort | uniq -c | sort -rn | head -4; done
