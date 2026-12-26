#!/bin/bash
# Puts the downloads in dist/ on the branches windows-build and linux-build, both at once or neither, replacing what was there. Each of them only ever
# holds one commit, the newest build, so that the repository does not grow by a hundred megabytes with every upload. It never touches main.
# The first Windows file is also there under the game's old name, so that links people already have go on working: it takes up no more room. Nor does
# the second part for Linux, which is the same file as the one for Windows.
set -e
cd "$(git -C "${P:-/home/user/r-c}" rev-parse --show-toplevel)"
N=JaxAndPipAdventures; W=dist/${N}_Windows.zip; W2=dist/${N}_Windows_Part2.zip; L=dist/${N}_Linux.zip; L2=dist/${N}_Linux_Part2.zip
for f in $W $W2 $L $L2; do [ "$(stat -c %s $f)" -lt 104857600 ] || { echo "$f is too big for GitHub"; exit 1; }; done
now() { git ls-remote origin refs/heads/$1 | cut -f1; }
OW=$(now windows-build); OL=$(now linux-build)
git fetch -q origin $OW $OL
holds() { git ls-tree -r --name-only $1 | sort | tr '\n' ' '; }
[ "$(holds $OW)" = "CosmicCourier_Windows.zip ${N}_Windows.zip ${N}_Windows_Part2.zip README.md " ] || { echo "windows-build holds something unexpected: look before replacing it"; exit 1; }
[ -z "$OL" ] || [ "$(holds $OL)" = "${N}_Linux.zip ${N}_Linux_Part2.zip README.md " ] || { echo "linux-build holds something unexpected: look before replacing it"; exit 1; }
blob() { git hash-object -w "$@"; }
B=$(blob $W); B2=$(blob $W2); C=$(blob $L); C2=$(blob $L2)
about() { printf '# Jax and Pip Adventures for %s\n\nThe game comes in two files:\n\n1. Download `%s_%s.zip` and unzip it.\n2. Download `%s_%s_Part2.zip` and unzip it into the same folder, so that `%s_Part2.pck` lies beside `%s`.\n\nThen run `%s`. If the second file is not there, the title screen says so and can fetch it.\n\nWhen there is a new version, download both again: the two belong together.\n\nThe source is on the main branch.%s\n' "$1" $N "$1" $N "$1" $N "$2" "$2" "$3" | blob --stdin; }
RW=$(about Windows $N.exe ' `CosmicCourier_Windows.zip` is the first file under the old name, for links that already exist.')
RL=$(about Linux $N.x86_64 ' If the program does not start, allow it to be run first: `chmod +x '$N.x86_64'`.')
TW=$(printf '100644 blob %s\t%s\n' $B CosmicCourier_Windows.zip $B ${N}_Windows.zip $B2 ${N}_Windows_Part2.zip $RW README.md | git mktree)
TL=$(printf '100644 blob %s\t%s\n' $C ${N}_Linux.zip $C2 ${N}_Linux_Part2.zip $RL README.md | git mktree)
note() { printf '%s\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01E9KUeBcbdXNaeqVZNstUMq\n' "$1" | git -c user.name="Claude Code" -c user.email="noreply@anthropic.com" commit-tree $2 -F -; }
CW=$(note "$1" $TW); CL=$(note "$1" $TL)
git push --atomic --force-with-lease=refs/heads/windows-build:$OW --force-with-lease=refs/heads/linux-build:$OL origin $CW:refs/heads/windows-build $CL:refs/heads/linux-build 2>&1 | grep -- "->"
# What can be downloaded now has to be what was tested, to the last byte. GitHub may go on serving the old one for five minutes
for f in $W $W2 $L $L2; do
  case $f in *Linux*) b=linux-build ;; *) b=windows-build ;; esac
  a=$(sha256sum < $f); for t in $(seq 1 14); do c=$(curl -sL "https://github.com/minimick50/R-C/raw/$b/$(basename $f)" | sha256sum); [ "$a" = "$c" ] && break; sleep 25; done
  [ "$a" = "$c" ] && echo "LIVE $(basename $f) $(stat -c %s $f) ${a:0:16}" || echo "LIVE FILE DIFFERS: $(basename $f)"
done
