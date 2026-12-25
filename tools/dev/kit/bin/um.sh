#!/bin/bash
# um.sh worlds... : play the stations, two or more at once
S=@S@
printf '%s\n' $@ | xargs -P 4 -I{} bash -c "$S/bin/walk {} /home/user/r-c/tools/dev/undermail_test.gd 112 > $S/um_{}.txt 2>&1"
for w in $@; do echo "== $w"; cut -c1-170 $S/um_$w.txt; done
