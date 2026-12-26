#!/bin/bash
# linwin.sh program out.png seconds [args...] : starts the finished Linux program in a window of its own and takes a picture of what is on the screen
E=$1; O=$2; T=$3; shift 3; cd "$(dirname "$E")"
xvfb-run -a -s "-screen 0 1280x720x24" bash -c 'XDG_DATA_HOME=$PWD/data ./'"$(basename "$E")"' --resolution 1280x720 "$@" > '"$O"'.log 2>&1 & p=$!; sleep '"$T"'; ffmpeg -loglevel error -y -f x11grab -video_size 1280x720 -i $DISPLAY -frames:v 1 '"$O"'; kill $p; wait $p 2>/dev/null' _ "$@"
