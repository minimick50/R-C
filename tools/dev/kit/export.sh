#!/bin/bash
set -e
R=/home/user/r-c; S=@S@
rm -rf $S/xp && mkdir $S/xp && cd $R && cp -r $(ls -A | grep -v "^\.git$\|^build$\|^dist$") $S/xp/
$S/bpyenv/bin/python $R/tools/dev/slim.py $S/xp | tail -1
P=$S/xp bash $S/export_plain.sh
$S/pyenv/bin/python $S/xp/tools/dev/split.py $S/xp/build/JaxAndPipAdventures.exe $S/xp/build/JaxAndPipAdventures_Part2.pck
# The Linux program: the same pack on Godot's own Linux player
python3 $S/xp/tools/dev/linux.py $S/xp/build/JaxAndPipAdventures.exe $S/godot/linux_release.x86_64 $S/xp/build/JaxAndPipAdventures.x86_64
rm -rf $R/build && mkdir -p $R/build && cp -p $S/xp/build/JaxAndPipAdventures.exe $S/xp/build/JaxAndPipAdventures.x86_64 $S/xp/build/JaxAndPipAdventures_Part2.pck $R/build/ && ls -la $R/build
