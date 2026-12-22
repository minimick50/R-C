#!/bin/bash
set -e
P=/home/user/CosmicCourier; S=/tmp/claude-0/s/798204228421/scratchpad; cd $P
rm -rf dist $S/src; mkdir -p dist $S/src/CosmicCourier
(mkdir -p $S/win && cd $S/win && rm -f * && cp $P/build/CosmicCourier.exe $P/README.md . && zip -q -9 $P/dist/CosmicCourier_Windows.zip CosmicCourier.exe README.md)
cp -r $P/. $S/src/CosmicCourier/ && (cd $S/src/CosmicCourier && rm -rf .git build dist .godot _test.* _check.* _look.* && find . -name __pycache__ -prune -exec rm -rf {} +)
sed -i '/^Test="\*res:\/\/_test.tscn"/d' $S/src/CosmicCourier/project.godot
(cd $S/src && zip -q -r $P/dist/CosmicCourier_Source.zip CosmicCourier)
ls -la dist
