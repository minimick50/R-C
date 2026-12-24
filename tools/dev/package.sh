#!/bin/bash
set -e
P=${P:-/home/user/r-c}; S=/tmp/claude-0/s/798204228421/scratchpad; cd $P
rm -rf dist $S/src; mkdir -p dist $S/src/JaxAndPipAdventures
(mkdir -p $S/win && cd $S/win && rm -f * && cp $P/build/JaxAndPipAdventures.exe $P/README.md . && 7z a -tzip -mm=Deflate -mx=9 -mfb=258 -mpass=10 -mmt=4 $P/dist/JaxAndPipAdventures_Windows.zip JaxAndPipAdventures.exe README.md > /dev/null)
cp -r $P/. $S/src/JaxAndPipAdventures/ && (cd $S/src/JaxAndPipAdventures && rm -rf .git build dist .godot _test.* _check.* _look.* && find . -name __pycache__ -prune -exec rm -rf {} +)
sed -i '/^Test="\*res:\/\/_test.tscn"/d' $S/src/JaxAndPipAdventures/project.godot
(cd $S/src && zip -q -r $P/dist/JaxAndPipAdventures_Source.zip JaxAndPipAdventures)
ls -la dist
