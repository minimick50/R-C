#!/bin/bash
S=@S@; cd /home/user/r-c; rm -rf $S/saves; mkdir -p $S/saves
export CC_AUDIT=1 CC_SAVES=$S/saves; unset STEP
rm -rf $S/rp $S/rg; mkdir $S/rp && cp -r $(ls -A | grep -v "^\.git$\|^build$\|^dist$\|^docs$") $S/rp/; : > $S/rg.txt
$S/bin/fastreg.sh $S/rp $S/rg full halcyon tessaly solenne embrys oriel kaldra meridian seren haven havenboss vesper vesperboss farthing farthingboss jubilee jubileeboss > $S/rg.txt 2>&1
for b in "jungle halcyon tessaly solenne" "embrys oriel kaldra meridian" "seren haven vesper farthing jubilee"; do $S/bin/walks.sh $b; done > $S/walks_s.txt 2>&1
echo "saves done" >> $S/walks_s.txt
