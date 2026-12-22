#!/bin/bash
# Puts dist/CosmicCourier_Windows.zip on the windows-build branch, replacing what was there. That branch only ever holds one
# commit, the newest build, so that the repository does not grow by a hundred megabytes with every upload. It never touches main.
set -e
cd "$(git -C "${P:-/home/user/r-c}" rev-parse --show-toplevel)"
Z=dist/CosmicCourier_Windows.zip
[ "$(stat -c %s $Z)" -lt 104857600 ] || { echo "too big for GitHub"; exit 1; }
git fetch -q origin +refs/heads/windows-build:refs/remotes/origin/windows-build
OLD=$(git rev-parse origin/windows-build)
[ "$(git ls-tree -r --name-only $OLD | sort | tr '\n' ' ')" = "CosmicCourier_Windows.zip README.md " ] || { echo "windows-build holds something unexpected: look before replacing it"; exit 1; }
B=$(git hash-object -w $Z); R=$(git rev-parse $OLD:README.md)
T=$(printf '100644 blob %s\tCosmicCourier_Windows.zip\n100644 blob %s\tREADME.md\n' $B $R | git mktree)
C=$(printf '%s\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01E9KUeBcbdXNaeqVZNstUMq\n' "$1" | git -c user.name="Claude Code" -c user.email="noreply@anthropic.com" commit-tree $T -F -)
git push --force-with-lease=refs/heads/windows-build:$OLD origin $C:refs/heads/windows-build 2>&1 | grep -- "->"
curl -sIL https://github.com/minimick50/R-C/raw/windows-build/CosmicCourier_Windows.zip | grep -i content-length; stat -c %s $Z
