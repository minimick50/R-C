#!/bin/bash
set -e
R=/home/user/r-c; S=@S@
rm -rf $S/xp && mkdir $S/xp && cd $R && cp -r $(ls -A | grep -v "^\.git$\|^build$\|^dist$") $S/xp/
$S/bpyenv/bin/python $R/tools/dev/slim.py $S/xp | tail -1
P=$S/xp bash $S/export_plain.sh
mkdir -p $R/build && cp $S/xp/build/JaxAndPipAdventures.exe $R/build/ && ls -la $R/build
