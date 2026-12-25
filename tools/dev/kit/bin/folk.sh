#!/bin/bash
S=@S@; cd /home/user/r-c
for w in "$@"; do CC_WORLD=$w CC_TEST=script CC_SCRIPT=$PWD/tools/dev/townsfolk_test.gd CC_SHOTS=$S/wk XDG_DATA_HOME=$S/cr/wk$w timeout 112 $S/godot/Godot_v4.5.1-stable_linux.x86_64 --headless --fixed-fps 60 --path $PWD 2>&1 | grep -a "FOLK\|SCRIPT ERR" -A1 | grep -v "^--\|^$\|DONE" > $S/fk_$w.txt & done; wait
for w in "$@"; do cat $S/fk_$w.txt; done | cut -c1-420
