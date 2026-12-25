#!/bin/bash
# allaud.sh step tag : one checker over all thirteen worlds in three batches, in the background; writes $S/all_<tag>.txt, last line "all done"
S=@S@; cd /home/user/r-c
export T=100; [ "$1" != audit ] && export STEP=$PWD/tools/dev/$1.gd
: > $S/all_$2.txt
for b in "jungle halcyon tessaly solenne embrys" "oriel kaldra meridian seren" "haven vesper farthing jubilee"; do $S/bin/aud.sh $b >> $S/all_$2.txt 2>&1; grep -ah "SCRIPT ERROR" $(for w in $b; do echo $S/aud_$w.log; done) >> $S/all_$2.txt; done
echo "all done" >> $S/all_$2.txt
