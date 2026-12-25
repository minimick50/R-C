#!/bin/bash
# Puts the two downloads in dist/ on the windows-build branch, replacing what was there. That branch only ever holds one
# commit, the newest build, so that the repository does not grow by a hundred megabytes with every upload. It never touches main.
# The first one is also there under the game's old name, so that links people already have go on working: it takes up no more room.
set -e
cd "$(git -C "${P:-/home/user/r-c}" rev-parse --show-toplevel)"
Z=dist/JaxAndPipAdventures_Windows.zip; Z2=dist/JaxAndPipAdventures_Windows_Part2.zip
for f in $Z $Z2; do [ "$(stat -c %s $f)" -lt 104857600 ] || { echo "$f is too big for GitHub"; exit 1; }; done
git fetch -q origin +refs/heads/windows-build:refs/remotes/origin/windows-build
OLD=$(git rev-parse origin/windows-build)
case "$(git ls-tree -r --name-only $OLD | sort | tr '\n' ' ')" in
  "CosmicCourier_Windows.zip JaxAndPipAdventures_Windows.zip README.md "|"CosmicCourier_Windows.zip JaxAndPipAdventures_Windows.zip JaxAndPipAdventures_Windows_Part2.zip README.md ") ;;
  *) echo "windows-build holds something unexpected: look before replacing it"; exit 1 ;;
esac
B=$(git hash-object -w $Z); B2=$(git hash-object -w $Z2)
R=$(printf '# Jax and Pip Adventures for Windows\n\nThe game comes in two files:\n\n1. Download `JaxAndPipAdventures_Windows.zip` and unzip it.\n2. Download `JaxAndPipAdventures_Windows_Part2.zip` and unzip it into the same folder, so that `JaxAndPipAdventures_Part2.pck` lies beside `JaxAndPipAdventures.exe`.\n\nThen run `JaxAndPipAdventures.exe`. If the second file is not there, the title screen says so and can fetch it.\n\nWhen there is a new version, download both again: the two belong together.\n\nThe source is on the main branch. `CosmicCourier_Windows.zip` is the first file under the old name, for links that already exist.\n' | git hash-object -w --stdin)
T=$(printf '100644 blob %s\tCosmicCourier_Windows.zip\n100644 blob %s\tJaxAndPipAdventures_Windows.zip\n100644 blob %s\tJaxAndPipAdventures_Windows_Part2.zip\n100644 blob %s\tREADME.md\n' $B $B $B2 $R | git mktree)
C=$(printf '%s\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01E9KUeBcbdXNaeqVZNstUMq\n' "$1" | git -c user.name="Claude Code" -c user.email="noreply@anthropic.com" commit-tree $T -F -)
git push --force-with-lease=refs/heads/windows-build:$OLD origin $C:refs/heads/windows-build 2>&1 | grep -- "->"
# What can be downloaded now has to be what was tested, to the last byte
for f in $Z $Z2; do
  a=$(sha256sum < $f); for t in 1 2 3 4 5 6; do b=$(curl -sL "https://github.com/minimick50/R-C/raw/windows-build/$(basename $f)" | sha256sum); [ "$a" = "$b" ] && break; sleep 10; done
  [ "$a" = "$b" ] && echo "LIVE $(basename $f) $(stat -c %s $f) ${a:0:16}" || echo "LIVE FILE DIFFERS: $(basename $f)"
done
