#!/bin/bash
# Builds, opens every scene from the finished exe, and publishes only if all of them are clean.  usage: ship.sh "message"
S=@S@; G=$S/godot/Godot_v4.5.1-stable_linux.x86_64; cd /home/user/r-c
[ -z "$(git status --short)" ] || { echo "NOT SHIPPED: unsaved changes"; exit 1; }
# Nothing may have less detail than it had: not in the project, and not in the copy that was packed
q() { $S/pyenv/bin/python tools/dev/quality.py "$@" > $S/quality.txt 2>&1 || { cat $S/quality.txt; echo "NOT SHIPPED: something has lost detail"; exit 1; }; }
q
(bash $S/export.sh && bash $S/package.sh) > $S/exp.out 2>&1 || { echo "NOT SHIPPED: build failed"; tail -5 $S/exp.out; exit 1; }
q --root $S/xp; tail -1 $S/quality.txt
tail -1 $S/exp.out
ls scenes/*.tscn | xargs -n1 basename | sed 's/.tscn//' | xargs -P 4 -I{} sh -c 'timeout 120 '$G' --headless --main-pack build/JaxAndPipAdventures.exe --quit-after 300 res://scenes/{}.tscn > '$S'/open_{}.log 2>&1; echo "{} exit=$? errors=$(grep "SCRIPT ERROR\|^ERROR" '$S'/open_{}.log | grep -vc "still in use at exit")"' > $S/opens.txt
n=$(ls scenes/*.tscn | wc -l); ok=$(grep -c "exit=0 errors=0" $S/opens.txt); echo "scenes clean: $ok of $n"
[ "$ok" = "$n" ] || { grep -v "exit=0 errors=0" $S/opens.txt; echo "NOT SHIPPED"; exit 1; }
# The Windows program itself, under Wine
mkdir -p $S/w && cp build/JaxAndPipAdventures.exe $S/w/
printf '%s\n' ${WINE:-haven halcyon farthing flight} | xargs -P 2 -I{} sh -c 'T=100 '$S'/bin/win.sh '$S'/w/JaxAndPipAdventures.exe --quit-after 300 res://scenes/{}.tscn > '$S'/wine_{}.log 2>&1; echo "{} $(tail -1 '$S'/wine_{}.log) errors=$(grep "SCRIPT ERROR\|ERROR" '$S'/wine_{}.log | grep -vc "still in use at exit")"' > $S/wines.txt
w=$(grep -c "closed, exit 0 errors=0" $S/wines.txt); echo "Windows program clean: $w of $(wc -l < $S/wines.txt)"
[ "$w" = "$(wc -l < $S/wines.txt)" ] || { cat $S/wines.txt; echo "NOT SHIPPED"; exit 1; }
bash $S/bin/publish.sh "$1" 2>&1 | tail -1
