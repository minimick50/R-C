#!/bin/bash
# walks.sh [worlds…] : plays every new region and lists only what is wrong
S=@S@; W="$*"; [ -z "$W" ] && W="jungle tessaly solenne embrys oriel kaldra meridian haven vesper farthing jubilee"
printf '%s\n' $W | xargs -P 4 -I{} bash -c "$S/bin/walk {} '' 170 > $S/wk/{}.txt"
for k in $W; do echo "== $k $(grep -c 'done true' $S/wk/$k.txt) quests done, $(grep -c 'FRONTIER TEST DONE' $S/wk/$k.txt) finished"; grep "STUCK\|WANTED\|done false\|ERR\| [1-9][0-9]* places stuck" $S/wk/$k.txt | cut -c1-220; done
