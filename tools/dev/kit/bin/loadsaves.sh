#!/bin/bash
# loadsaves.sh : loads every save, three at a time; writes $S/ld/*.log and $S/ld.txt
S=@S@; cd /home/user/r-c; rm -rf $S/ld; mkdir -p $S/ld; : > $S/ld.txt
one() { w=$1; k=$2; n=$3; CC_SAVES=$S/saves CC_WORLD=$w CC_PART=$k/$n CC_TEST=script CC_SCRIPT=/home/user/r-c/tools/dev/saves.gd CC_SHOTS=$S/wk XDG_DATA_HOME=$S/cr/ld_${w}_$k timeout 400 $S/godot/Godot_v4.5.1-stable_linux.x86_64 --headless --fixed-fps 60 --path /home/user/r-c > $S/ld/${w}_$k.log 2>&1; echo "$w $k $(grep -a AUDITED $S/ld/${w}_$k.log)" >> $S/ld.txt; }
export -f one; export S
for w in ${1:-jungle halcyon tessaly solenne embrys oriel kaldra meridian seren haven vesper farthing jubilee}; do for k in 1 2; do echo $w $k 2; done; done | xargs -P 4 -L1 bash -c 'one $0 $1 $2'
echo "all loaded" >> $S/ld.txt
