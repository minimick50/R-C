# Test and build tools
Working copies of the scripts used to test and package the game. They have paths written in: scratch folder `S`, Godot 4.5.1 at
`$S/godot/`, a Python 3.13 environment with `bpy` at `$S/bpyenv`, and one with numpy, scipy and pillow at `$S/pyenv`. On a new
machine, set those up (Godot and its export templates are on github.com/godotengine/godot/releases) and correct the paths.

- `compile <project>`: imports and loads every script, scene, shader and model.
- `fastreg.sh <project> <logs>` then `regcmp.py <logs>`: plays every episode in about 2 minutes and compares with `golden/`.
- `look <project> <steps.gd> <out>`: Forward+ screenshots (needs mesa-vulkan-drivers and xvfb). See `_look.gd` for the helpers.
- `frontier_test.gd`, `undermail_test.gd`: play the second lands and the sorting stations with real input (CC_WORLD is the scene name).
- `blend <script.py>`: runs a Blender script. `slot` limits heavy jobs to three at once.
- `export.sh`, `package.sh`: Windows build and zips.

The plans for the overhaul are in `docs/overhaul/`. Start with feel.md, enemies.md, people.md and audio.md.
