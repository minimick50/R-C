#!/bin/bash
# Puts dist/CosmicCourier_Windows.zip on the windows-build branch as one more ordinary commit.
cd /home/user/r-c; Z=dist/CosmicCourier_Windows.zip; git fetch -q origin windows-build; OLD=$(git rev-parse FETCH_HEAD)
B=$(git hash-object -w $Z); R=$(git rev-parse $OLD:README.md); T=$(printf '100644 blob %s\tCosmicCourier_Windows.zip\n100644 blob %s\tREADME.md\n' $B $R | git mktree)
C=$(printf '%s\n\nCo-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>\nClaude-Session: https://claude.ai/code/session_01E9KUeBcbdXNaeqVZNstUMq\n' "$1" | git -c user.name="Claude Code" -c user.email="noreply@anthropic.com" commit-tree $T -p $OLD -F -)
git push origin $C:refs/heads/windows-build 2>&1 | grep -- "->"
curl -sIL https://github.com/minimick50/R-C/raw/windows-build/CosmicCourier_Windows.zip | grep -i content-length; stat -c %s $Z
