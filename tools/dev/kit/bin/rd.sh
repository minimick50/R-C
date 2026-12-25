#!/bin/bash
S=@S@
printf '%s\n' $@ | xargs -P ${J:-4} -I{} bash -c "CC_WORLD={} CC_TEST=script CC_SCRIPT=/home/user/r-c/tools/dev/round_test.gd CC_SHOTS=$S/wk XDG_DATA_HOME=$S/cr/rd{} timeout 112 $S/godot/Godot_v4.5.1-stable_linux.x86_64 --headless --fixed-fps 60 --path /home/user/r-c < /dev/null 2>&1 | grep -a '^ROUND\|SCRIPT ERR\|^ERROR' -A1 | grep -v '^--\|DONE\|remove_child\|busy adding\|leaked\|PagedAll\|still in use\|at: cleanup\|at: ~\|at: clear\|^$' | cut -c1-520"
