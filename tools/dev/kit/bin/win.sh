#!/bin/bash
# win.sh exe args... : runs a Windows build under Wine, without a window
S=@S@; E=$1; shift; cd $(dirname $E)
env -i HOME=/root PATH=/usr/bin:/bin WINEPREFIX=$S/wp2 WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" timeout ${T:-50} /usr/lib/wine/wine64 $(basename $E) --headless "$@"; echo "closed, exit $?"
