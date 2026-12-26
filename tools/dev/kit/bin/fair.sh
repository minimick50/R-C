#!/bin/bash
# fair.sh outdir "world var [show]" ... : tools/dev/fair.gd for each, two at a time (CC_SECS, CC_PHASE)
S=/tmp/claude-0/s/798204228421/scratchpad; o=$1; shift; mkdir -p $o; rm -f $o/done
one() { set -- $1; CC_WORLD=$1 CC_VAR=$2 CC_SHOW=$3 CC_BOT=$CC_BOT CC_TEST=script CC_SCRIPT=/home/user/r-c/tools/dev/fair.gd CC_SHOTS=$S/wk XDG_DATA_HOME=$S/cr/fair_$2 timeout 900 $S/godot/Godot_v4.5.1-stable_linux.x86_64 --headless --fixed-fps 60 --path /home/user/r-c 2>&1 | grep -a "^FAIR\|SCRIPT ERR\|^ERROR" > $OUT/$2.txt; }
export -f one; export S OUT=$o
printf '%s\n' "$@" | xargs -d '\n' -P ${P:-2} -I{} bash -c 'one "{}"'
echo done > $o/done
