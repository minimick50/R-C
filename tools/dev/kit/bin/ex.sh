#!/bin/bash
S=@S@
printf "%s\n" $@ | xargs -P 4 -I{} bash -c "$S/bin/walk {} /home/user/r-c/tools/dev/express_test.gd 112 > $S/ex_{}.txt 2>&1"
for w in $@; do grep -a "EXPRESS\|hall\|WALK\|SCRIPT" $S/ex_$w.txt | cut -c1-190; done
