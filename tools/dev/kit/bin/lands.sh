#!/bin/bash
# lands.sh worlds... : pictures of the extra lands, one world after another, in $S/ld2/<world>
S=@S@
for w in "$@"; do $S/bin/pic lands $S/ld2/$w 150 $w > $S/ld2/$w.txt 2>&1; done; echo done > $S/ld2/done_$1
