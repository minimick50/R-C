#!/bin/bash
# Rebuilds the workshop on a new machine: setup.sh <scratch folder>.  Run it again any time: it only fetches what is missing.
# Needs github.com, pypi.org and the Ubuntu package mirrors. About 3 GB. Afterwards the tools are in <scratch folder>/bin.
S=$(readlink -m "${1:?usage: setup.sh <scratch folder>}"); K=$(cd "$(dirname "$0")" && pwd); R=$(cd "$K/../../.." && pwd); V=4.5.1-stable
mkdir -p "$S"/{bin,steps,godot,wk,cr,folk,em,seed,saves}
cp --update=none "$K"/bin/* "$S/bin/"; cp --update=none "$K"/steps/* "$S/steps/"; cp --update=none "$K"/export.sh "$K"/export_plain.sh "$K"/package.sh "$S/"
[ -d "$S/golden" ] || cp -r "$R/tools/dev/golden" "$S/golden"
grep -rl "@S@" "$S/bin" "$S/steps" "$S"/*.sh | xargs -r sed -i "s#@S@#$S#g; s#/home/user/r-c#$R#g"
chmod +x "$S"/bin/* "$S"/*.sh
need=""; for p in xvfb mesa-vulkan-drivers wine wine64 7zip zip unzip; do dpkg -s $p > /dev/null 2>&1 || need="$need $p"; done
[ -z "$need" ] || (apt-get update -qq; apt-get install -y -qq $need) > "$S/apt.log" 2>&1
U=https://github.com/godotengine/godot/releases/download/$V
G=$S/godot/Godot_v${V}_linux.x86_64
[ -x "$G" ] || (curl -sL -o "$S/godot/godot.zip" $U/Godot_v${V}_linux.x86_64.zip && unzip -oq "$S/godot/godot.zip" -d "$S/godot" && chmod +x "$G")
T=~/.local/share/godot/export_templates/4.5.1.stable
[ -f $T/windows_release_x86_64.exe ] || (mkdir -p $T && curl -sL -o "$S/godot/templates.tpz" $U/Godot_v${V}_export_templates.tpz && unzip -ojq "$S/godot/templates.tpz" templates/version.txt \
	templates/windows_debug_x86_64.exe templates/windows_release_x86_64.exe -d $T)
L="$S/godot/linux_release.x86_64"
[ -x "$L" ] || ([ -f "$S/godot/templates.tpz" ] || curl -sL -o "$S/godot/templates.tpz" $U/Godot_v${V}_export_templates.tpz; unzip -ojq "$S/godot/templates.tpz" templates/linux_release.x86_64 -d "$S/godot" && chmod +x "$L")
[ -x "$S/bpyenv/bin/python" ] || (python3.13 -m venv "$S/bpyenv" && "$S/bpyenv/bin/pip" -q install bpy==5.3.1 numpy scikit-image)
[ -x "$S/pyenv/bin/python" ] || (python3.13 -m venv "$S/pyenv" && "$S/pyenv/bin/pip" -q install numpy scipy pillow brotli zstandard soundfile pyspellchecker)
echo "godot: $("$G" --version 2>/dev/null)"; echo "templates: $(ls $T 2>/dev/null | wc -l) of 3"
echo "blender: $("$S/bpyenv/bin/python" -c 'import bpy; print(bpy.app.version_string)' 2>/dev/null | tail -1)"
echo "python: $("$S/pyenv/bin/python" -c 'import numpy, scipy, PIL; print("ok")' 2>&1 | tail -1)"; echo "tools in $S/bin: $(ls "$S/bin" | wc -l)"
