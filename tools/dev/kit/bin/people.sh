#!/bin/bash
# people.sh out.png : the ten close-ups on one sheet, to hold against tools/dev/golden/people.jpg
S=@S@; rm -rf $S/em/pa
$S/bin/pic people $S/em/pa 100 > $S/em/pa.txt 2>&1; grep "SCRIPT\|PEOPLE" $S/em/pa.txt
$S/bin/strip $1 5 400 $(ls $S/em/pa/p_*.png)
