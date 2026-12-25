#!/bin/bash
# pt.sh worlds [fight] : Pip's test
S=@S@
CC_FIGHT=$2 CC_WORLD=$1 CC_TEST=script CC_SCRIPT=/home/user/r-c/tools/dev/pip_test.gd CC_SHOTS=$S/wk XDG_DATA_HOME=$S/cr/pip$RANDOM timeout ${T:-100} $S/godot/Godot_v4.5.1-stable_linux.x86_64 --headless --fixed-fps 60 --path /home/user/r-c < /dev/null 2>&1 | tr -d '\000' | grep -a "^PIP\|SCRIPT ERR\|Parse Err" -A2 | grep -v "^--\|^Detailed\|built in" | cut -c1-330
