#!/bin/bash
set -e
R=/home/user/r-c; S=@S@
rm -rf $S/xp && mkdir $S/xp && cd $R && cp -r $(ls -A | grep -v "^\.git$\|^build$\|^dist$") $S/xp/
$S/bpyenv/bin/python $R/tools/dev/slim.py $S/xp | tail -1
P=$S/xp bash $S/export_plain.sh
$S/pyenv/bin/python $S/xp/tools/dev/split.py $S/xp/build/JaxAndPipAdventures.exe $S/xp/build/JaxAndPipAdventures_Part2.pck
rm -rf $R/build && mkdir -p $R/build && cp $S/xp/build/JaxAndPipAdventures.exe $S/xp/build/JaxAndPipAdventures_Part2.pck $R/build/ && ls -la $R/build
