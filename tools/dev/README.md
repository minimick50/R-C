# Test and build tools
`kit/` is the whole workshop. `kit/setup.sh <scratch folder>` puts the tools in `<scratch folder>/bin`, writes the right paths into them, and fetches Godot 4.5.1, its export templates, Blender as a Python
module, and the other packages. It can be run again at any time and only fetches what is missing. The tools beside it here are older copies of some of the same scripts.

Below, `$S` is the scratch folder. Commands print little on purpose. No more than two picture runs at once, and none while the full regression or a Blender build runs.

**Checking code:** `$S/bin/ok file.gd ...` is silent if the scripts compile. `$S/steps/loadall.gd` loads everything (run Godot with `--headless --path . --script`). After a new `class_name` or asset, run Godot once with `--headless --import`.
Before a commit run `python3 tools/dev/wrap.py`, then `git add -A` and `$S/bin/commit.sh "title" "body"`, which also pushes.

**Regression:** copy the project without `.git`, `build`, `dist` and `docs` to a folder, then `fastreg.sh <copy> <logs> [modes]`; 22 lines when all is done, about 12 minutes. `regcmp.py <logs> [modes]` compares with `golden/`, `engerr.py <logs>` lists engine errors.
Differences that do not matter: meridian "EXEC after disc 1" and "DISC chain hounds", solenne JAMMER volleys, tessaly VALVE and ARC shot 1, jubilee JACK 7, WHEEL, PRIZES and SIDES, jubileeboss WHEEL, havenboss SWEEP or STOMP, combat HORNET,
phaser and ENEMY ATTACK, halcyon SCATTERGUN, vesper BOLT, embrys SLAM, farthingboss LETTERS, stage lines in flight, "Detailed # walls", and "Lambda capture ... freed". combat and mexec end with NO-FINISH-LINE.

**Shaders:** `shaders.sh` compiles every shader by drawing it once ("shader errors: 0" is what it should say). The headless tests cannot do that.

**Playthroughs:** `allwalks.sh` plays the thirteen extra lands, the post round, the Undermail, Pip and the townsfolk; the result is `$S/walks_all.txt`, ending ALL WALKS DONE, and each land should say "2 quests done, 1 finished". `fly.sh tag leg tag leg` flies.
`getsaves.sh` makes a save at every quest step and `loadsaves.sh` loads them all.

**Pictures added on 25 December:** `pic moons` (every moon and planet, close and wide), `pic fires`, `pic hall` (the Warden's hall), `pic corners` (the Boneyard), `pic hudfull` (the display at 1920 by 1080 in a walk, a fight and before a boss), `pic spots3` (any views: CC_CAMS, CC_ABOUT), `pic lair` (a boss in its arena: CC_VAR, CC_UP). `whatis.gd` names what is at a pixel of such a view.

**Fights:** `fair.sh <folder> "world boss" ...` (tools/dev/fair.gd) looks for places in a boss's arena where nothing ever hits Jax, and with CC_BOT=1 measures what a simple player loses in a minute (CC_PHASE, CC_SECS); `foes_fair.gd` does it for the
robots of a world. First phases should take 20 to 70% of his health a minute, last ones 100 to 140%. `calm_test.gd`: how far he walks back after a defeat. `gear_test.gd`, `finale_test.gd`: the scene for new gear and the whole ending. `handover_test.gd`: every weapon and gadget from the real talk on.

**Pictures added on 26 December:** `many.sh <step> <folder> <prefix> worlds...` runs any step for many worlds, two at a time. Steps: `quarters`, `lands2` (the extra lands), `downed`, `newgear` (CC_GEAR), `levelup`, `delivered`, `family`, `finale`
(CC_PHOTO), `postcards` (CC_MORE for flags, CC_NOLABEL), `epend`. A step has to set `disable_3d = true` again after `L.level()`: with it on, a frame takes two seconds.

**Checkers:** `allaud.sh <audit|reach|places|clutter|rocks|doors|robots|skin|camera|plain> <tag>` runs one over all thirteen worlds and writes `$S/all_<tag>.txt`, ending "all done".

**Quality:** `$S/pyenv/bin/python tools/dev/quality.py` compares the detail of every model, picture and sound with `quality.json`; `people.sh out.png` takes ten close-ups to hold against `golden/people.jpg`. Both are mandatory before a build is published.

**Pictures:** `pic <step> <folder> <seconds> [worlds]` with a step from `$S/steps`: `eyes` (from behind Jax), `above` (from the air), `feet` (at eye height), `spots`, `signs`, `shapes` (menus at every screen shape), `shots`. `strip out.png columns width files...`
puts them on one sheet. `survey.sh worlds...` and `air.sh "world:x,z,y,away,degrees;..." ...` do many in the background. `cost` measures loading, the longest frame, physics and memory.

**Models:** `$S/bpyenv/bin/python tools/blender/<file>.py <out folder> <preview folder> <name>`.

**Publishing:** commit first, then `ship.sh "message"` (6 to 8 minutes, in the background). It builds, opens all 15 scenes from the finished program and four under Wine, and replaces the build on `windows-build` only if everything is clean. Then compare the live
download with `dist/JaxAndPipAdventures_Windows.zip`.

Older notes on single scripts:

- `compile <project>`: imports and loads every script, scene, shader and model.
- `fastreg.sh <project> <logs>` then `regcmp.py <logs>`: plays every episode in about 2 minutes and compares with `golden/`.
- `look <project> <steps.gd> <out>`: Forward+ screenshots (needs mesa-vulkan-drivers and xvfb). See `_look.gd` for the helpers.
- `frontier_test.gd`, `undermail_test.gd`: play the second lands and the sorting stations with real input (CC_WORLD is the scene name).
- Checkers, run with CC_TEST=script CC_SCRIPT=…: `feet.gd` (do feet slide), `slopes.gd` (do they stand on slopes and steps), `facing.gd` (does everybody turn to Jax), `truce.gd` (do robots leave him be while he talks), `land_prints.gd` (fingerprints of all ground and rock, for proving
  that a change to how they are built changes nothing), `loadtime.gd`, `roads.gd` (is anything lying on the roads of the extra lands). `ship_test.gd` and `reveal_test.gd` (landing, take-off and boss scenes; with CC_SHIP=1), `treads.gd` (what each square metre sounds like to walk on), `titles.gd` (no title of the old land in a new one), `sounds.py` and `tools/audio/start_sfx.py` (does a sound begin when it should), `chat_test.gd` (whose face the conversation camera can show), `shimmer.gd` (faces that share a plane), `drawers.gd` and `unwelded.gd` (who asks to be drawn how often). Pictures: `mapcost` and `split` (what a view costs), `habits`, `landing`, `reveal`, `shore`, `puffs`, `spots` and `top` (places from above), `chat`, `chats` (conversations), `regard` (who looks where), `turn`.
- `blend <script.py>`: runs a Blender script. `slot` limits heavy jobs to three at once.
- `export.sh`, `package.sh`: Windows build and zips.

The plans for the overhaul are in `docs/overhaul/`. Start with feel.md, enemies.md, people.md and audio.md.
