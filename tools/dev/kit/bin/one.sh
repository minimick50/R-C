#!/bin/bash
# one.sh <logdir> <seconds> <mode>...: runs test modes in parallel with a time limit and prints their report lines
S=@S@; P=/home/user/r-c; L=$1; T=$2; shift 2; mkdir -p $L/shots
for m in "$@"; do CC_TEST=$m CC_SHOTS=$L/shots XDG_DATA_HOME=$L/data_$m timeout $T $S/godot/Godot_v4.5.1-stable_linux.x86_64 --headless --fixed-fps 60 --path $P > $L/$m.log 2>&1 & done; wait
for m in "$@"; do echo "== $m"; grep -a "^[A-Z][A-Z]* \|SCRIPT ERR\|Parse" $L/$m.log | grep -v "^ERROR\|^WARN\|^SHOT\|OpenGL" | cut -c1-210 | uniq -c | head -60; grep -a -A1 "SCRIPT ERR" $L/$m.log | grep "at:" | sort | uniq -c | sort -rn | head -8; done
