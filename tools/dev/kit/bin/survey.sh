#!/bin/bash
# survey.sh worlds... : pictures from behind Jax, one world after another
S=@S@
for w in "$@"; do CC_N=${N:-10} CC_FROM=${FROM:-0} $S/bin/pic eyes $S/ey/$w 420 $w > $S/ey/$w.txt 2>&1; done; echo done > $S/ey/done_$1
