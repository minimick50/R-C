#!/bin/bash
# Fast regression: every automated playthrough, no drawing, faster than real time.
# usage: fastreg.sh <project_dir> <log_dir> [mode ...]
S=/tmp/claude-0/s/798204228421/scratchpad; G=$S/godot/Godot_v4.5.1-stable_linux.x86_64
P=$1; L=$2; shift 2; mkdir -p "$L"
MODES="$*"; [ -z "$MODES" ] && MODES="full halcyon tessaly solenne embrys oriel kaldra meridian seren haven havenboss vesper vesperboss vglide farthing farthingboss jubilee jubileeboss jobs flight combat mexec"
one() {
  m=$1; mode=$m; [ "$m" = full ] && mode=""
  t0=$(date +%s)
  CC_TEST=$mode CC_SHOTS=$L/shots XDG_DATA_HOME=$L/data_$m $S/bin/slot timeout 580 $G --headless --fixed-fps 60 --path "$P" > "$L/$m.log" 2>&1
  code=$?
  errs=$(tr -d '\000' < "$L/$m.log" | grep -a -c "SCRIPT ERROR")
  fin=$(tr -d '\000' < "$L/$m.log" | grep -a "DONE" | grep -a -v "\[" | tail -1 | cut -c1-60)
  echo "$m exit=$code errors=$errs secs=$(( $(date +%s) - t0 )) ${fin:-NO-FINISH-LINE}"
}
export -f one; export S G P L
printf '%s\n' $MODES | xargs -P 3 -I{} bash -c 'one {}'
