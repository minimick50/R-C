#!/bin/bash
# many.sh step outdir prefix worlds... : a picture step for many worlds, one at a time in two processes
st=$1; o=$2; pre=$3; shift 3; rm -f $o/done
printf '%s\n' "$@" | xargs -P 2 -I{} bash -c "/tmp/claude-0/s/798204228421/scratchpad/bin/pic $st $o/d_{} 300 {} > $o/{}.txt 2>&1; mv $o/d_{}/${pre}_*.png $o/"
echo done > $o/done
