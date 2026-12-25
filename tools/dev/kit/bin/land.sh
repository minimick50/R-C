#!/bin/bash
S=@S@; cd /home/user/r-c
for w in "$@"; do CC_WORLD=$w CC_TEST=script CC_SCRIPT=$PWD/tools/dev/landing_test.gd CC_SHOTS=$S/wk XDG_DATA_HOME=$S/cr/wk$w timeout 100 $S/godot/Godot_v4.5.1-stable_linux.x86_64 --headless --fixed-fps 60 --path $PWD 2>&1 | grep -a "LANDING\|SCRIPT ERR" -A1 | grep -v "^--\|^$\|DONE" > $S/ld_$w.txt & done; wait
for w in "$@"; do cat $S/ld_$w.txt; done | cut -c1-430
