#!/bin/bash
# aud.sh worlds... : the checker over each world as it stands at the start, one process each
S=@S@; cd /home/user/r-c; G=$S/godot/Godot_v4.5.1-stable_linux.x86_64
for w in "$@"; do CC_AUDIT=1 CC_WORLD=$w CC_TEST=script CC_SCRIPT=${STEP:-$S/steps/audit.gd} CC_SHOTS=$S/wk XDG_DATA_HOME=$S/cr/aud$w timeout ${T:-105} $G --headless --fixed-fps 60 --path $PWD > $S/aud_$w.log 2>&1 & done; wait
for w in "$@"; do grep -a "^AUDIT\|SCRIPT ERR" -A1 $S/aud_$w.log | grep -a "^AUDIT\|SCRIPT ERR\|at:"; done
