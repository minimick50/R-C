#!/bin/bash
set -e
P=${P:-/home/user/r-c}; S=@S@; cd $P
rm -rf dist $S/src; mkdir -p dist $S/src/JaxAndPipAdventures
(mkdir -p $S/win && cd $S/win && rm -f * && cp $P/build/JaxAndPipAdventures.exe $P/README.md . && 7z a -tzip -mm=Deflate -mx=9 -mfb=258 -mpass=10 -mmt=4 $P/dist/JaxAndPipAdventures_Windows.zip JaxAndPipAdventures.exe README.md > /dev/null)
(cd $P/build && 7z a -tzip -mm=Deflate -mx=9 $P/dist/JaxAndPipAdventures_Windows_Part2.zip JaxAndPipAdventures_Part2.pck > /dev/null)
# For Linux: the program keeps its leave to be started (zip writes that down). The second part is the very same file under another name
(rm -rf $S/lin && mkdir -p $S/lin && cd $S/lin && cp -p $P/build/JaxAndPipAdventures.x86_64 $P/README.md . && chmod 755 JaxAndPipAdventures.x86_64 && zip -q -9 $P/dist/JaxAndPipAdventures_Linux.zip JaxAndPipAdventures.x86_64 README.md)
cp $P/dist/JaxAndPipAdventures_Windows_Part2.zip $P/dist/JaxAndPipAdventures_Linux_Part2.zip
cp -r $P/. $S/src/JaxAndPipAdventures/ && (cd $S/src/JaxAndPipAdventures && rm -rf .git build dist .godot _test.* _check.* _look.* && find . -name __pycache__ -prune -exec rm -rf {} +)
sed -i '/^Test="\*res:\/\/_test.tscn"/d' $S/src/JaxAndPipAdventures/project.godot
(cd $S/src && zip -q -r $P/dist/JaxAndPipAdventures_Source.zip JaxAndPipAdventures)
ls -la dist
