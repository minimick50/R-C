#!/bin/bash
S=@S@; : > $S/walks_all.txt
unset STEP; export CC_AUDIT=
for b in "jungle halcyon tessaly solenne" "embrys oriel kaldra meridian" "seren haven vesper farthing jubilee"; do $S/bin/walks.sh $b >> $S/walks_all.txt 2>&1; done
$S/bin/rd.sh haven >> $S/walks_all.txt 2>&1
$S/bin/um.sh farthing jungle >> $S/walks_all.txt 2>&1
T=100 $S/bin/pt.sh jungle 1 >> $S/walks_all.txt 2>&1
$S/bin/folk.sh jungle halcyon haven jubilee >> $S/walks_all.txt 2>&1
echo "ALL WALKS DONE" >> $S/walks_all.txt
