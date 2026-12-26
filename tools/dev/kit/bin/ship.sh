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
# From here on, what comes out of the two downloads
ls -la dist/*Windows*.zip | awk '{print $5, $9}'; for f in dist/*Windows*.zip dist/*Linux*.zip; do [ $(stat -c %s $f) -lt 104857600 ] || { echo "NOT SHIPPED: $f is too big for GitHub"; exit 1; }; done
rm -rf $S/w $S/w1; mkdir $S/w $S/w1; for f in dist/*Windows*.zip; do unzip -q -o $f -d $S/w; done; cp $S/w/JaxAndPipAdventures.exe $S/w1/
ls scenes/*.tscn | xargs -n1 basename | sed 's/.tscn//' | (cd $S/w && xargs -P 4 -I{} sh -c 'timeout 120 '$G' --headless --main-pack JaxAndPipAdventures.exe --quit-after 300 res://scenes/{}.tscn > '$S'/open_{}.log 2>&1; echo "{} exit=$? errors=$(grep "SCRIPT ERROR\|^ERROR" '$S'/open_{}.log | grep -vc "still in use at exit\|PART 2")"') > $S/opens.txt
n=$(ls scenes/*.tscn | wc -l); ok=$(grep -c "exit=0 errors=0" $S/opens.txt); echo "scenes clean: $ok of $n"
[ "$ok" = "$n" ] || { grep -v "exit=0 errors=0" $S/opens.txt; echo "NOT SHIPPED"; exit 1; }
# The Windows program itself, under Wine
printf '%s\n' ${WINE:-haven halcyon farthing flight} | xargs -P 2 -I{} sh -c 'T=100 '$S'/bin/win.sh '$S'/w/JaxAndPipAdventures.exe --quit-after 300 res://scenes/{}.tscn > '$S'/wine_{}.log 2>&1; echo "{} $(tail -1 '$S'/wine_{}.log) errors=$(grep "SCRIPT ERROR\|ERROR" '$S'/wine_{}.log | grep -vc "still in use at exit")"' > $S/wines.txt
w=$(grep -c "closed, exit 0 errors=0" $S/wines.txt); echo "Windows program clean: $w of $(wc -l < $S/wines.txt)"
[ "$w" = "$(wc -l < $S/wines.txt)" ] || { cat $S/wines.txt; echo "NOT SHIPPED"; exit 1; }
# The Linux program itself, from its own two downloads: every scene
rm -rf $S/wl; mkdir $S/wl; for f in dist/*Linux*.zip; do unzip -q -o $f -d $S/wl; done
[ -x $S/wl/JaxAndPipAdventures.x86_64 ] || { echo "NOT SHIPPED: the Linux program has no leave to be started"; exit 1; }
ls scenes/*.tscn | xargs -n1 basename | sed 's/.tscn//' | (cd $S/wl && XDG_DATA_HOME=$S/wl/data xargs -P 4 -I{} sh -c 'timeout 120 ./JaxAndPipAdventures.x86_64 --headless --quit-after 300 res://scenes/{}.tscn > '$S'/lin_{}.log 2>&1; echo "{} exit=$? errors=$(grep "SCRIPT ERROR\|^ERROR\|PART 2" '$S'/lin_{}.log | grep -vc "still in use at exit")"') > $S/lins.txt
l=$(grep -c "exit=0 errors=0" $S/lins.txt); echo "Linux program clean: $l of $n"
[ "$l" = "$n" ] || { grep -v "exit=0 errors=0" $S/lins.txt; echo "NOT SHIPPED"; exit 1; }
# The first download on its own: the title screen says what is missing, and nothing goes wrong
grep -l "PART 2" $S/open_*.log && { echo "NOT SHIPPED: the two downloads do not fit together"; exit 1; }
for k in 1 2; do
  if [ $k = 1 ]; then (cd $S/w1 && XDG_DATA_HOME=$S/w1/data timeout 60 $G --headless --main-pack JaxAndPipAdventures.exe --quit-after 300 res://scenes/menu.tscn) > $S/alone.log 2>&1; else T=60 $S/bin/win.sh $S/w1/JaxAndPipAdventures.exe --quit-after 300 res://scenes/menu.tscn > $S/alone.log 2>&1; fi
  grep -q "PART 2 is missing" $S/alone.log && ! grep "SCRIPT ERROR\|ERROR" $S/alone.log | grep -v "still in use at exit" || { grep "ERROR\|PART 2" $S/alone.log | head -5; echo "NOT SHIPPED: the first download on its own"; exit 1; }
done; echo "without the second part: says so, no errors"
bash $S/bin/publish.sh "$1" 2>&1 | tail -6
