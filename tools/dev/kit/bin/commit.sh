#!/bin/bash
# commit.sh "title" "body": commits what is staged and pushes main
cd /home/user/r-c; git -c user.name="Claude Code" -c user.email="noreply@anthropic.com" commit -q -F - <<X
$1

$2

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01E9KUeBcbdXNaeqVZNstUMq
X
git push origin main 2>&1 | tail -1
