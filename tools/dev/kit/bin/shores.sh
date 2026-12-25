#!/bin/bash
# shores.sh worlds... : the edges of water, lava and chasms, one world after another, in $S/sh/<world>
S=@S@
for w in "$@"; do $S/bin/pic shore $S/sh/$w 110 $w > $S/sh/$w.txt 2>&1; done; echo done > $S/sh/done_$1
