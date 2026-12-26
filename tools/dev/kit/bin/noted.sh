#!/bin/bash
# noted.sh "what is being done next" : writes the live build into the plan, if ship.sh said that all four files are live
S=@S@; cd /home/user/r-c
[ $(grep -c "^LIVE JaxAndPip" $S/ship.txt) = 4 ] || { echo "nothing new is live"; exit 1; }
python3 - "$1" <<'PY'
import os,re,subprocess,sys
f=['dist/JaxAndPipAdventures_%s.zip'%k for k in ('Windows','Windows_Part2','Linux')]
h=[subprocess.run(['sha256sum',x],capture_output=True,text=True).stdout.split()[0] for x in f]; n=[os.path.getsize(x) for x in f]
m=subprocess.run(['git','log','-1','--format=%h'],capture_output=True,text=True).stdout.strip()
p='docs/overhaul/POLISH.md'; s=open(p).read()
s=re.sub(r'^PUBLISHED: .*$','PUBLISHED: main {}; first zip {:,} bytes, sha256 {}; second zip {:,} bytes, sha256 {}; Linux {:,} bytes, sha256 {}, with the same second zip'.format(m,n[0],h[0],n[1],h[1],n[2],h[2]),s,count=1,flags=re.M)
s=re.sub(r'^DOING: .*$','DOING: '+sys.argv[1],s,count=1,flags=re.M)
open(p,'w').write(s)
PY
git add -A; timeout 20 $S/bin/commit.sh "The newest build is noted in the plan" "" 2>&1 | tail -1
