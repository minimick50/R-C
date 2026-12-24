#!/bin/bash
set -e
P=${P:-/home/user/r-c}; S=/tmp/claude-0/s/798204228421/scratchpad; G=$S/godot/Godot_v4.5.1-stable_linux.x86_64
cd $P
cp project.godot $S/project.godot.bak
sed -i '/^Test="\*res:\/\/_test.tscn"/d' project.godot
mkdir -p build
$G --headless --path $P --import > $S/import.log 2>&1 || true
$S/pyenv/bin/python tools/dev/repack.py
$G --headless --path $P --export-release "Windows Desktop" build/JaxAndPipAdventures.exe > $S/export.log 2>&1 || true
$S/pyenv/bin/python tools/dev/squeeze_scripts.py build/JaxAndPipAdventures.exe
cp $S/project.godot.bak project.godot
ls -la build
