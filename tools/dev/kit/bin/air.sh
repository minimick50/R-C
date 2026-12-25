#!/bin/bash
S=@S@
for part in "$@"; do w=${part%%:*}; CC_SPOTS="$part" $S/bin/pic above $S/air/$w 150 > $S/air/$w.txt 2>&1; done; echo done > $S/air/done_$1
