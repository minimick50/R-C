# Progress (24 December 2026)

Done and published: game feel, recorded sounds, soundtrack, interface, Blender models (people, enemies, bosses, ships, weapons, plants),
ground cover and skies in every world, dressed buildings in most towns, Episode 12 (Farthing).

Known, accepted differences in the regression run: meridian "EXEC after disc 1", solenne "JAMMER volley 1/2", tessaly "VALVE after arc".
Chance differences (pass on a repeat): havenboss SWEEP, combat HORNET, halcyon SCATTERGUN, vesper BOLT.

Second run of the day: modelled props and domes, detailed Krell and stone walls (scripts/world/detailer.gd), new lava and water, pickups, fill light on dark
worlds, courier contracts + stamp album + jackets (contracts.gd, album.gd), difficulty levels and world-by-world toughness (Game.threat, Game.toughness).

Third run: space flight rebuilt from scratch (scripts/flight/space.gd, space_hud.gd, space_foe.gd, space_hulk.gd, missions as data in sectors.gd; old flight.gd removed),
space patrols in the contracts, Tuppence upgrades in the shop, set dressing + hidden caches (scripts/world/dressing.gd), animals (wildlife.gd), models in tools/blender/space.py
and dressing.py. World textures now import as Basis Universal, which saves about 11 MB.

Fourth run: weapon levels, evolutions and the training tree (scripts/player/mastery.gd, page in menus.gd), Episode 13 Jubilee (jubilee.gd, fairground.gd, fortune_wheel.gd,
grind_rail.gd and the riding code in player.gd, models in tools/blender/fair.py), close-up detail and sky rails (closeup.gd). Tests: CC_TEST=jubilee and jubileeboss.
Do not edit scripts while fastreg.sh is running, and do not export at the same time: both make the tests fail for no real reason.

Fifth run, graphics only: one light grade for every world (grade.gd), grass carpet (meadow.gd + meadow.gdshader), sculpted cliffs, crags and horizons (cliffs.gd,
tools/blender/cliffs.py), leaf cards on trees and bushes (plants.py fluff(), assets/fx/sprig.png), force-field barriers and soft particles (finish.gd), log palisade, smaller HUD.
Judge the picture from behind Jax at full size, not from beauty shots. Speed on a real graphics card has never been measured.

Sixth run, size and speed: tools/dev/repack.py squeezes the imported models losslessly before an export (34.6 MB to 22 MB); sounds, icons, functions and variables that nothing used
are gone (the sounds can be fetched again with tools/audio/import_picks.py); many-coloured models cast one plain shadow shape (Models._give_shade, worked out in the
background); small things stop being drawn once too small to see (Finish.thrift). tools/dev/publish.sh keeps ONE commit on windows-build: each upload replaces the last.
Also: Seren's far islands, Halcyon's shop fronts and signs, rock on every sheer bank, a shorter fight before the Ledger.

Seventh run, characters and feel: tools/blender/sculpt.py blends solids like clay (needs numpy and scikit-image beside bpy). Jax (jax_head.py, jax_body.py, jax.py), Pip (pip.py),
the townsfolk (folk.py), walker legs (mech.py, used by bosses.py) and Seren's buildings (makers.py) are all made with it, from the character sheet. New hero, eye and pip_eye shaders;
`gaze` in eye.gdshader sits in instance slot 4 because clothes on the same mesh use the first slots for hit flashes. Power slide: Player._slide_step. Check new models at full size next to
the sheet, in the game's own renderer: glTF turns the V of every UV upside down.

Eighth run, worlds and heavies: tools/blender/forge.py holds helpers for sculpting in Godot axes (guns, enemies, bosses, ruins). New kits: town.py (doors, windows, roof gear, Krell huts), ruins.py (Builder stone),
post.py (Farthing's Victorian post office), colossus.py (Oriel's giant). `Models.many` draws repeated pieces in one batch; `Structures.stand` places a carved piece with a collision block. Rock at the edge of every
world uses cliff.gdshader, painted by position (palettes in Cliffs.PAINT). `Cliffs._horizon` swaps big far-off boxes for mountains and now leaves alone anything within 90 m of a marker, person or enemy: it had eaten
the walls of Tessaly's Vault, which is kept at x = 600. Wreck takes beaten robots apart; Player._slam_step is the hammer slam. The map (menus.gd, chart.gdshader) is drawn from Terrain.height_at.
Packaging: copy the project, run tools/dev/slim.py on the copy (drops UVs that only repeat the position, about 5 MB), import, run tools/dev/repack.py there, export. Zip with 7z a -tzip -mm=Deflate -mx=9 -mfb=258 -mpass=10: the same standard zip, about 1 MB smaller.
Photo mode (scripts/ui/photo_mode.gd, pause menu): looks and the lens blur live in photo.gdshader. The blur reads a second hidden view that holds distances (distance.gdshader), because Camera attributes' depth of field ignored
distance here. capital.py makes the Ledger, critters.py the wildlife, roadside.py the hover truck and crashed pod.
Rare crash, seen twice in several hundred sped-up test runs (Kaldra, flight): Godot's own mixer thread copies a sound's volume record while the main thread throws it away. Never seen at normal speed and not reproduced on
purpose. Sfx._level keeps fades from making new records every frame. Seen a third time on 25 December (flight, sped up), at the same address in the engine. Volumes now move in steps of 0.3 dB or more. A 3D sound that plays has its volume renewed
by the engine on every tick, so never leave many of them playing: the crackle of all fires is one plain sound that follows the nearest (`Fire.hear`).

Ninth run, machines and menus: krell.py (dropship, flak gun, control tower, refinery hall, chimney, tank, yard wall), devices.py (everything a quest makes you charge, hack, freeze or ring; lamps, wheels and ice are parts of their
own that the scripts find by name) and lantern.py. Ward (ward.gd, shield.gdshader) is every energy shield: Ward.bubble / struck / up / down. Rogues (rogues.gd) counts what is beaten in Game.flags["beat_*"] and holds the gallery's
text; its pictures come from tools/dev/portraits.gd and portraits.py. Pace (pace.gd) lowers the 3D resolution while the frame rate suffers. Enemies warn before they hit: Enemy._telegraph, FX.danger.
tools/audio/level_sfx.py evens out the takes of each sound; run it after adding any. Check test logs for lines that start with ERROR as well as SCRIPT ERROR: the engine's own complaints are easy to miss.

Tenth run, a second land for every world: scripts/frontier/. frontier.gd is the system and the helpers: LANDS says which script belongs to which world, and each script holds a PLAN (which way out, where the gate is, flat places,
roads), in its own terms: a = metres further out, b = to the side. Frontier.blend and near_road sit at the end of every world's height_at and path_distance, so ground, cliffs, dressing, grass and map all follow by themselves. The ground is
level to 0.87 of the way out and the cliffs hide the bank behind it; `bare(a, b)` keeps plants and rocks off a place. Skyland (skyland.gd) is the same for the two worlds without ground: their islands are in Skyport.MESAS and Garden.ISLES.
Pieces to build with: Mover (lifts, ferries, whales), Train, WindStream, FloatField (Player.weight), Woolly, GolfHole and GolfBall, SunBeam, Siege, Knock, Wreckable, Bouncer, Timber (anything made of planks). Quests and datapads are in
frontier_quests.gd. Models: tools/blender/outlands.py. Test: tools/dev/frontier_test.gd plays each land with real input; CC_WORLD names the scene. A Mover needs clear ground round its stops, or Jax ends up standing on the bank instead.
Halcyon's railings were a quarter turn out from the day they were built; they now run along the rim.

Eleventh run, the old places brought up to the standard of the new lands, and the Undermail.
Rebuilt: Halcyon's depot and reactor, Solenne's Sun Engine, Verdance's observatory, and every town. Each town has a script of its own (Mossgate, HavenTown, FrostStation, Saltreach, CinderRest, LumenReach, Anvilhome, Wayfarers,
Stormwatch) with the same few parts: LANES, `bare(p)` (grass, rocks and random dressing keep off it), `_thing` (skips anything on a road) and `dress`. Small helpers: Turning (keeps something going round), Swaying, Homeland.lantern_string.
The Undermail: scripts/undermail/. post.gd is everything written down (stations, letters, and NIGHT, the story told a piece at a time by how many letters have been collected). undermail.gd is the kiosk, going down, coming up and
delivering; KIOSKS says where, LOOKS what each is like. While Jax is down there the world above is hidden and stopped (process_mode), Terrain.height_override is the station's floor, the environment is swapped, and Undermail.spot is where a
save puts him. vault.gd builds the shell, doors and dressing of a hall; station.gd has the thirteen kinds of hall, each a function that lays one out along +Z. To add a kind: write `_hall_name(side)`, call `_begin`, `_slab` and so on, call
`finish(r)` when the way should open (or leave `locked` false), and add `_name` to tools/dev/undermail_test.gd, which plays all of it with real input. Stations stand at a height of 700. Models: tools/blender/undermail.py.
Seren was replanted (seren_garden.gd): `_band` lays a bed of flowers in a ring, `_pave` a stone path that follows the ground, `kept` is where scattered trees may not go. Its cloud sea is the same shader as Halcyon's.
Krell and the Board: every prefab is now the one sculpted hut (krell/hut, stretched to size by Twilight.prefab, Glacier.hut and Dunes.krell_hut). Tessaly's dig has a drilling rig and a proper Vault door, Meridian a toll gate (Boom lifts the arm),
Jubilee a station for the Comet, and Haven's yard the real things its labels name.
Traffic (scripts/world/traffic.gd): trucks, a mail coach, a snowcat and woolly-drawn wagons go up and down a stretch of road on eleven worlds, stop for Jax and can be ridden on. A road for one needs a turning circle at each end:
run tools/dev/traffic_test.gd on the world and it lists anything solid in the way.
Farthing's three yards are furnished by scripts/world/yards.gd, and scripts/world/star_floor.gd lays the paved star charts under Meridian's Lantern and Port Halcyon's promenade (any round place can have one: it is built in code and adds nothing to the download).
Townsfolk (scripts/npc/townsfolk.gd): on twelve worlds (all but Seren) the town is surveyed on arrival into a grid of footholds, and people (one a child who tags along behind Jax) walk it, chat, and speak up as he passes; what they say changes when the story there ends and when the town's lost letter comes. The named folk who wander use the same ways and have more to say too.
Test with tools/dev/townsfolk_test.gd. Everybody made by PersonRig casts one joined shadow (OneShadow.of_figure), which took about 400 draw calls out of a busy town.
Landing places (scripts/world/landing.gd): every world's landing site has a painted pad, an office, beacons, a windsock and a port hand; everything round the pad finds its own clear spot on arrival. The notice board there lists what is still to do on that world (Landing.todo): add anything new to it.
Test with tools/dev/landing_test.gd. Laid floors are all in scripts/world/star_floor.gd (make, pad, arena); they top out below the height that attack warnings are drawn at (0.055), and grass and scenery keep off them (StarFloor.covers).
Fishing: a stage, a rod and an angler's book on all thirteen worlds (scripts/world/angling.gd), 39 kinds of fish sculpted in code (scripts/world/fish.gd), and a tank in the Tuppence's cabin that fills with what is caught (scripts/undermail/fish_tank.gd). angling_test.gd fishes one world out and tries every way of getting it wrong.
Pastimes: Oriel's giant clams (shallows.gd, giant_clam.gd; reef_test.gd) stones on Tessaly's lake (stones.gd; stones_test.gd plays three games with real key presses) and the Cinder Organ on Embrys (cinder_organ.gd; organ_test.gd climbs it). A pastime for each of the other worlds would be a good next thing (Solenne, Kaldra, Meridian, Vesper, Verdance and Haven have only the fishing).
Being inside: scripts/undermail/indoors.gd does the hiding, stopping and putting back for the stations and for the Tuppence (cabin.gd, one room built when Jax steps in; test tools/dev/cabin_test.gd, models tools/blender/cabin.py).
Houses cast one combined shadow each (one_shadow.gd: put a node in the "house" group). After adding models run tools/dev/noshade.py: it stops Godot storing a shadow shape for models the game gives its own. A piece that ends with far more triangles than it asked for is usually made of thin scraps: make it solid, or several pieces.
Sounds were repacked without loss by OptiVorbis (tools/dev/ovrun; each checked to decode to the very same samples), 0.88 MB saved: do the same for any new one.
Surface textures use the strongest lossless squeeze (project setting basis_universal/zstd_supercompression_level), 0.46 MB saved.
Plain scenery on the horizon is swapped for simple copies up to 420 m out (cliffs.gd). The zip is packed with 7-Zip's slowest deflate, about 1 MB smaller for the same contents.

A pastime for every world (23 December, afternoon). All of them extend scripts/world/pastime.gd (words and clock on the screen, holding Jax still, best scores in
Game.flags "best_<id>" and "won_<id>", first prize and later prizes): big_magnet (Kaldra), skimming (Haven), storm_jars (Vesper), dune_dig (Solenne), starfall (Meridian),
log_run (Verdance), keep_up (Halcyon, a new mesa "court" in Skyport.MESAS), tall_order (Farthing), singing (Seren, a new isle "chime_bells" in Garden.ISLES), whack (Jubilee);
stones, cinder_organ and the clams were there before. Landing.pastime(id) is the one place that says what a world's pastime is called, how far he has got and what people say
of it: the notice board, the port hands and the pennants in the Tuppence (Cabin._pennants) all read it. Each has a player in tools/dev (magnet, skim, jars, dig, starfall,
logs, ball, tall, song, whack _test.gd) that plays it with key presses. Two lessons: Jax cannot walk up a step of more than a few centimetres, so give stairs and stepping
stones one sloping collider; and a test must press a key straight after "await process_frame" or is_action_just_pressed never sees it.

The menu has a PASTIMES page (menus.gd _build_pastimes), two stamps ("sport", "champion") and a jacket ("Champion Gold", flag pastimes_all). Pastime.settle() hands them
out: call it wherever a pastime is won without going through Pastime.prize.

Express rounds (scripts/undermail/express.gd): Undermail.express() puts up a fresh station and times it. Flags um_time_<world> and um_rank_<world>. The times painted on the
machine are the sum of Express.HALL, one figure for each kind of hall, taken from what tools/dev/express_test.gd needs for it (it walks, a person can sprint).

Weather, wild country and speed (23 December, night).
Weather: Grade.WEATHER says what settles on things in each world, how wet it is and how dark the clouds' shadows are; Grade.weather() sets the shader globals biome_top, biome_wet
and cloud_shade, and Indoors switches them off. The snow, sand and puddles had been in the shaders all along but nothing ever turned them on, and a clean-up had since taken out the
function that could. shaders/weather.gdshaderinc holds the cloud shadows. Finish.settle() decides how much lies on each thing: a lot on roofs and ruins, patches on what is walked on,
none on whoever can shake it off. Surf.settle() only touches shared materials.
Shapes: carve.gd makes hoodoos, arches, basalt, shards, bare trees, cacti and drifts in code; wilds.gd puts them in open country after everything else (COUNTRY says what and how many).
sky_isle.gd is what is under Port Halcyon. leafy.gd (a step per frame, part of the level) puts leaves on clipped hedges, arches, planters and ruins, sampled from the green surface of each model. pane.gdshader is a window with
an imagined room behind it (Surf.pane, Models.PANES).
crystal.gdshader (Surf.crystal, Carve.crystal) is starglass; Models.rooms() puts rooms behind the windows of a model whose windows are all one surface (the coral dome).
Speed: the grass map (meadow.gd) reads the finished ground instead of working its height out again, and does the sixty metres round Jax first. Foliage.scatter splits any wide batch that has a range,
because the engine measures a range from the middle of a batch. Jax casts a one-piece shadow a fifth as detailed as he is (OneShadow.of_figure). weld.gd joins still pieces of one material in one 30 m cell into one mesh about two seconds after a level is up. It leaves alone anything that a script holds in a variable, that has
a name, a group or a child, or that changes while it is watched. If you need a piece to change later, keep it in a variable or give it a name. It works in stages from _process (WAITING to DONE). OneShadow.far_figure: people are one piece
beyond 26 m. chores.gd: everything that works behind the scenes shares one allowance of time per frame (Chores.begin / Chores.due); use it for anything new, and prefer a step in _process
to a loop with await, which leaves things hanging if the level is closed early. The engine allows about 4,096 meshes with instance shader values by default; project.godot raises it.
Tools: tools/dev/same_test.gd takes a frozen view before and after the welding. Shadow maps are half of all drawing.

Bigger towns (23 December, late).
quarter.gd lays out a second neighbourhood for every town from a plan in quarter_plans.gd: level ground through Frontier.blend, streets through Frontier.near_road (both are asked by every ground
world already), homes, doors to knock at and somebody behind each. homes.gd builds them: `town` is a new tall townhouse (floors, roof, shop); "adobe", "module", "cabin" and "shed" are the worlds' own
builders, and with "up" they get a terrace, an outside stair and a neighbour, whose line in the plan comes straight after and is of the kind "above". quarter_sets.gd is everything standing about.
Halcyon's is a mesa in Skyport.MESAS with its own bridge. post_round.gd is the parcel round. Townsfolk.TOWNS people live in the old town, Townsfolk.MORE in the new, and the footholds cover both and the
road between. The world builders place themselves in their parent's space for yaw and lamps but in the world's for position: pass a plain angle and to_global(at).
Do not keep a house or the quarter itself in a script variable: Weld leaves alone whatever a script holds.
Tests: tools/dev/round_test.gd walks a round and then to every door, stairs included.
Closing: the game used to stay behind as a process when it was shut. The engine (4.5.1) deadlocks on the way out if its low-priority work queue is not empty, and its own shader compiling fills that queue.
Game._exit_tree sends an empty job to the back of the queue and waits for it. Leave that last: anything handed to WorkerThreadPool afterwards brings the fault back.

Trimming (23 December, night).
episode_world.gd (EpisodeWorld) is what all thirteen world scripts now extend: who is here, menus and keys, resting at the ship, triggers, records, and `_travel(world)`. What differs is set at the top of a
world's _ready (checkpoint_key, trigger_height, flown_first) or overridden (_busy, _rest_point). Put anything new that every world needs in there, not in thirteen places.
Models carry no second shape for shadows any more, except the cliffs (tools/dev/noshade.py says why): the engine never read them. That is 16 MB less for the graphics card to hold.
tools/dev/repack.py packs models with Brotli instead of zstd (needs the brotli package): an eighth smaller, and the ordinary engine reads it. All 325 together take 0.3 s longer to open.
tools/dev/wrap.py wraps lines over 160 characters after a comma inside brackets, and proves that nothing else changed. Run it after writing long tables.
Tried and not worth it: packing the sounds harder (0.2 MB), another order for the triangles (2%, and slower to draw).
The Windows program itself can be opened here under Wine, without a window: `env -i HOME=/root PATH=/usr/bin:/bin WINEPREFIX=<empty folder> /usr/lib/wine/wine64 JaxAndPipAdventures.exe --headless --quit-after 300 res://scenes/haven.tscn`.
Without `env -i` Wine falls over on this machine. Worth doing before every upload.
Before taking out something that looks unused, look for its name in every script: the engine's own warning only knows about the script it is in (Humanoid.stepped is used by the player).

Pip on his feet (24 December).
The player asked for Pip out of the camera, on the floor, with a small blaster that gets better. pip.gd is his body and where he goes; pip_gun.gd is the blaster, the pouch and the poppers. His position is now the spot
between his feet (it used to be the middle of his head). Pip.SPOTS are the places he may stand, seen from Jax with the camera behind; _in_view says whether a place is between the camera and the view, and _keep_clear turns him to
glass if he is caught there. _needs_wings lists everything that makes him fly instead of walk: anything new that throws Jax about should be added to it. He has no collider: nothing can hit him, and he never blocks a shot.
He levels up in Mastery as the weapon "pip" (his own hits, and a fifth of whatever Jax's weapons learn; PIP_SHARE), and the shop sells "pip", "pip_trigger", "pip_patch" and "pip_pop" (Game.upgrades). A save from before gets a Pip who has
been learning all along. His shots are the kinds "pip" and "pip_big"; they pass through targets, locks and switches so that he never solves a puzzle by accident, except when he is shooting at a boss.
Legs are worked out from the walking pace in _pose_ground, which sets the body at the height that puts the lower foot on the floor. Models: gun_pip, pip_pouch and pip_poppers in tools/blender/guns.py.
Test: tools/dev/pip_test.gd counts how often he stands in the way, world by world (under 6% of the time with Jax turning about wildly, and never once he stands still); with CC_FIGHT=1 it also fights, patches, bumps fists and shops.
Found on the way, and old: in the Undermail's fight halls a robot could appear behind the locked side door, and the fight then never ended. Siege.spread keeps them by their gate (small indoors). A duneborer that gets no nearer
now goes under whatever is in its way (Enemy._dig_under). All thirteen stations have since been played through.

A new name, new faces, one map, and flying done again (24 December, afternoon).
The game is called Jax and Pip Adventures. It had an old name, and so did the ship (now the Tuppence), Jax's hammer, his ammunition (thorns, for the Thornbow), Airmail and the Spark Boots: anything that sounded like somebody else's game
went. Old saves still load: Game.OLD_WORDS turns the old words in a save into the new ones, and Game._bring_old_things copies the save and settings out of the old folder the first time. Do not take either of them out.
The hammer is a date stamp on a stick (guns.py, "hammer"); FX.postmark is the ink it leaves. Airmail's darts are Projectile._paper_plane.
People: no humans any more. tools/blender/folk.py builds folk_heads.glb (folk_heads.py: walrus, axolotl, heron, frog, otter, tortoise, owl, badger, lizard,
octopus, moth, ram, the Keepers and the soldiers' helmet; folk_hats.py: hats, tails and shells) and folk_big/small/tall/mid.glb (folk_body.py: four figures and
their clothes). person_rig.gd puts a head on a body, seats the eyelids, paints it, and rests its hands (stances). cast.gd holds the design of every named
character and the mix of creatures on each world. Everything is judged next to Jax and Pip: bold shape, big eyes, one attitude. Never go back to realistic people.

Still to do, best first:
1. Somebody should play it: difficulty curve, contract par times, how the music and sounds actually sound, speed on a real Windows PC.
2. More halls for the Undermail.
3. Zip size: GitHub refuses files over 104,857,600 bytes. The build of 24 December (afternoon) is 102,050,805, leaving 2.8 MB of room. A new pastime built in code costs some 13 KB, a big model up to 1 MB. After the export run tools/dev/squeeze_scripts.py on the exe: it packs the scripts harder, in place and losslessly.
4. Known and harmless in the tests: Haven's boss knocks a player who stands still about at random, and one time in five to the rim, where its shockwave does not reach (STOMP, JUMP and SWEEP lines missing together).

Packing: slim.py also rounds off the models that bend (places to an eighth of a millimetre, weights to a 128th, no tangents, which no shader here reads). The
engine stores those as full numbers, so steps of halves of halves pack about 30% smaller and look the same. That is what keeps the zip under GitHub's 100 MB.

Nobody in a wall, and rock you can lean on. Later layers (the Quarters, the Frontier, the dressing) had been put down on top of people and things from earlier ones: Dez, who is part of Verdance's
first quest, spent the whole of Episode 1 inside a shop. The tests never noticed, because they talk to people by name and never look. Two answers, and both are needed:
1. The game puts itself right. Tidy (scripts/world/tidy.gd) runs once a level has everything in it (from Weld, a little every frame, before anything is joined together; people again whenever a story moves them):
people, pickups and idle robots are moved out of walls and set on the floor, crates and carts are pushed out of houses, trees and boulders inside houses or on an arena floor are taken out, and lamps, telescopes and
the like get a solid core if whoever placed them forgot one. Give a node the meta "stays" to be left alone. Tidy.clear(node, at, radius) finds the nearest free place; Player.respawn uses it, so a checkpoint can
never be inside something. RockSolids (rock_solids.gd, tools/blender/rock_solids.py) gives every cliff and boulder that Foliage.scatter plants its own shape to bump into, and seats it on the ground under its feet.
Godot's physics stops a body at a face from both sides, so a pocket behind a cliff would be a trap: RockSolids.let_out lets Jax through a rock he is inside of. Foliage.single gives trees a trunk. Cliffs keep off roads
and off every StarFloor wider than nine metres. Loot flies with a ray, so it lands on decks and beside crates. The pause menu has "Stuck?  Back to the last checkpoint".
2. Five checkers in tools/dev, each one line per fault, starting AUDIT|. audit.gd (people, quest things, pickups and checkpoints: inside something, hidden, floating, sunk, nowhere to stand) rides along with any test
when CC_AUDIT=1, so a whole playthrough is looked over at every stage. reach.gd floods the level from the start and says what cannot be walked to, which markers are under the ground, and which holes have no way out.
places.gd sends every story character to every place the script ever puts them. clutter.gd finds scenery inside scenery, hanging, or hollow. rocks.gd finds cliffs and boulders that hang, or stand in a road or an arena.
Run all five after putting anything new on a map.
Left on purpose: things in the sky, on islands, in boss arenas or on rails count as unreachable on foot; Tessaly's parcels are frozen in ice; ruins, gates and rocks may lean into each other.

As solid as it looks. Tidy gives things a solid shape after everything has been moved: FIRM is a plain post or box, EXACT is the very outline of the model, cut down to about 400 faces and shared by every copy.
Devices that are shot at (Generator, ChargeNode) are on layers 1 and 8, so that they stop people and still take hits. Frontier hides its props while Jax is far off: ask Tidy._shown, not is_visible_in_tree.
Robots steer: Enemy._round looks ahead a few times a second (_open_way) and bears off to the open side; one that is walking on the spot sidesteps. Player._shoulder moves the camera in behind Jax when a corner
would come between them. Crowd (scripts/npc/crowd.gd) fills stands with real characters, posed once and drawn in batches, about 3,000 triangles each: the Gauntlet and the Big Top use it.
QuestData.HOMES says where each quest is done. Anywhere else its objective starts with the name of the world and the arrow points at the ship (Game.elsewhere).
Six more checkers in tools/dev, run like the others: doors.gd (every door can be walked up to, every painted sign can be read), robots.gd (each robot gets to Jax or hits him), skin.gd (is it as solid as it looks),
camera.gd (inside something, or something in the way), and saves.gd, which loads a save from every step of every quest: play the stories and the frontier walks with CC_AUDIT=1 and CC_SAVES=<folder>, then run it with
the same CC_SAVES and a CC_WORLD. audit.gd now watches the quest arrow too. A menu or a line of talk always has at least 1600 x 900 to itself, whatever the shape of the screen.
Found on the way, for the next search: things built on top of one another at different times, things turned a quarter turn (Halcyon's railings, then its stands), and people put where a wreck comes down.

Third round: what a player sees, and the ground from the air. Two ways of finding weak places that worked: pictures from behind Jax at a dozen spots in each world, and pictures looking down from 40 m, which show every floor
that is one flat colour. tools/dev/plain.gd lists the largest plain boxes in a world, worst first (run it like the other checkers).
Shadows: light_angular_distance must stay 0. With any angular size the renderer looks for what casts the shadow and cannot find a cliff that is far away, so the ground near the camera is lit, in a pattern of dots, up to a dead straight
line. directional_shadow_pancake_size is 140 for the same reason. Both are set in Grade.apply. Softness is shadow_blur.
A level that changes its light while it is played must go through Grade.lit, or it loses the look's own factor: Vesper stayed dark after its first lightning, Tessaly after the vault, Haven at the party.
New makers: DeckFloor (planks, plates, bays and arrows on a round deck), Skyport.flags and boardwalk, StarFloor's "atlas" motif, Works (steel pier, pipeline on legs that goes over a road, a solid stone bank for the lip of a drop, a company
flag) and Carve.column (basalt in cracked drums). Carved meshes with vertex colours want {"model": true} in Surf.make, or the colours are ignored.
New models: great_anvil, bridge_stump, lava_pump, road_gate (tinted for each world by Frontier.GATE_TONES), prop_tent.
A material in a model whose first word is not in Surf.KINDS or Models.ALIAS has no surface at all: coral, paper, feather, adobe, tile and whale were like that.
With the camera within a metre and a half of his head Jax is left out of the picture (Player._stand_aside): he goes to layer 18, which still casts his shadow.
Notice boards stand where they can be seen from the ship's hatch (Landing._in_view).

## Polish sessions

### Session 1 (25 December 2026)
Looked at all thirteen extra lands from behind Jax and from the air (`lands.sh worlds…`; `CC_AT="a,b,degrees,distance,height;…"` for one place in the land's own measure, distance 0 for behind Jax).
- **Haven, the Orchard** (`scripts/frontier/orchard.gd`): it was a barn on bare hills. Now fields of wheat (`FIELDS`), walls (`_wall`), beds, Nan's farmhouse, hives, ladders and crates. `farm/supper_table` has a part "laid" that is shown when the harvest is
  saved. Models: `tools/blender/farm.py`, and wheat, cabbage and pumpkin in `plants.py`.
- **Jubilee, the Crazy Green** (`green.gd`): a gate at every tee in the hole's colour, a clubhouse, lamps along the paths (`_lamps`), bulbs round the big ball (`_bulbs`), bunkers of real sand (`SAND`, `_bunkers`). `tools/blender/golf.py`.
- **Meridian, Moth Hollow** (`hollow.gd`): sculpted giants (`_giants`, `tools/blender/gloom.py`), some with a light under the cap; the dark there is moonlight, not black.
- **Kaldra, the Boneyard**: a fallen strider that can be walked into, heaps of scrap (`tools/blender/wrecks.py`).
- **Farthing, the Night Mail**: the old post office stands on columns (`_office`). Its dome used to lie on the ground.
- **Halcyon and Seren**: `CloudSea` (`scripts/world/cloud_sea.gd`, `shaders/clouds.gdshader`): a displaced sea of billows from one baked map (`tools/textures/billows.py`: height, slopes, openness) and sculpted heaps (`tools/blender/clouds.py`). Height fog used
  to paint over the clouds, so the shader takes no fog and makes its own haze.
- **Sorting stations**: `DeckFloor.glazed` lays tiles with a border; the pattern goes by the hall's number.
- `Frontier.bare_ground(q)` says how far it is to where no grass grows; a region can add to it. `Frontier._clear_away` also takes away far-off scenery that reaches in over the edge, not only what has its middle there.
- `Structures.stand` turns the solid box with the model; it never did, in 88 places. `Tidy.EXACT` has the big wrecks, heads and anvils. Checkers: `shells.gd` (solid part much smaller than the look), `onroad.gd` (what stands on the roads).
- `Banks` (`scripts/world/banks.gd`): cattails, stones, long grass and lilies along any waterline; give it a level, and optionally the square to look in, the paths and where water is calm. Used on Verdance, Haven, the Canopy and the Orchard.
- `Grade.BOUNCE`: on the five darkest worlds a faint light without a shadow comes from the side away from the sun, as a child of it. Walls in shade there were pure black.
- `Models.many(..., {"one_shadow": true})`: one thinned mesh casts the shadow of the whole group in place of every surface at full detail.
- `Coach` (`scripts/ui/coach.gd`): a new game teaches the controls one card at a time, each staying until it has been done; `Game.flags["coach"]` is 1 while it goes on, `coach_<name>` for each lesson. `tools/dev/coach_test.gd` goes through them all.
- One flight test out of about fourteen never finished Tessaly's "collect" stage (25 December). Not reproduced in twelve more. `tools/dev/reachable_things.gd` shows that all 25 things to fly up to, on every run, are clear of rock and open from most sides, and
  they lie in the same places every time, so the test pilot is the likely cause, not proven. It now prints SLOW lines with where it is and what is left when a stage takes over 90 s: read those if it happens again.
- Measuring: `pic landcost` (triangles and draw calls all over an extra land), `pic weigh` (which kinds of thing weigh the most in one view, `CC_AT="a,b,direction"`), `pic shore` (the edges of water and chasms), `pic halls`, `pic cabin`.
- The download is two files: see "Size" in POLISH.md.
- `quality.py` and `golden/people.jpg`: see "Quality comes first" in POLISH.md.

### Session 2 (25 December)

- Bosses with legs stand on `Stride` (`scripts/combat/stride.gd`): feet stay planted until the body has gone `reach` from them, two bones bend to them. A leg is modelled as `thigh_`, `shin_` and `foot_`, each hanging straight down from its own joint with the
  way it bends towards -Z (`mech.hung()` makes one from the old leg). The Excavator runs on `TrackRun` (links along an oval, `roll(metres)`); `Boss.assemble()` also builds the wreck on Kaldra.
- The Receiver's core is behind its front door now (`CORE_AT`): when both ports are open it turns to face Jax, the door swings (`_swing_door`) and the front half of its solid box (`_front`) goes away.
- All warnings on the ground come from `Danger` (`danger.gd`, `danger.gdshader`): `circle` with the seconds until something lands, `wave` (whoever makes it sets its scale to radius, height, radius), `lane`, `beam` with `live()`. Do not make new ones out of
  `Build.cyl` and `Build.glow`.
- End of a fight: `Enemy._was_it_the_last()` (three or more down, nobody left within 45 m, no boss up) slows time for a moment and calls loose things in with `Pickup.call_in`. A pack that is not wanted lets go for good (`_pull` and `_called` are cleared). Before
  that, one that had started towards Jax finished the journey at the next scratch, which is why "health down" lines used to go missing in the regression. They still may when he is thrown on to a pack.
- First fight: `FruitVan` on the south trail of Verdance while `Game.flags["van_saved"]` is not set. Traffic stays off that road meanwhile. Afterwards Nettie and the van are in Mossgate.
- Flight: holding "aim" zooms (`_focus`), raiders are about 30% bigger, the Doris is left alone until Jax is within 620 m. The test pilot attacks ships in runs.
- Music: `Song.size` is 64 bars for the pieces in MORE and 48 for those in FIGHTS; the first sixteen are what the piece's own function writes, `grow()` and `press()` add the rest from what it logged. `check()` prints notes on strong beats that are not in the
  chord. Render to a scratch folder, wait until ALL have been written, then copy the .ogg files only.
- `Townsfolk` keeps its measuring shape on itself: one held in a paused `await` is never freed if the scene closes meanwhile, and the release script counts that as an error.
- New tools: `van_test`, `last_one_test`, `music_test`, `reachable_things`, `dogfight` (.gd), `unused.py`, `tools/audio/measure.py`; picture steps `bossy` (one boss on bare ground), `lair` (a boss where it is fought), `fight` (the same with its attacks called
  one by one, from behind Jax), `marks`, `near`.
- Ground: `Groundwork.sheet(res, x, z, step, height, tone, beyond)` makes the ground of every world and of the extra lands, rows on all cores. `height` and `tone` are called from several threads at once, so they may only look things up; anything set up
  the first time it is asked for has been asked for once before the threads start. `Frontier.whole()` answers at once where the old land does not count. After any change here compare `land_prints.gd` before and after.
- Walking: `HeroRig._leg` (hip to ankle) sets the stride, when a walk becomes a run, and `Humanoid.stroll()`. `_shuffle` is the speed of the steps taken while turning on the spot, worked out from how fast the body turns, so nothing has to ask for it.
- Standing: `HeroRig._plant` lets the hips down until the lower foot is on the ground and bends the other leg, for everybody within 30 m. `Humanoid.plants` is off for those who sit, ride, drive or swim: set it for anybody new who does.
- Looking: `Humanoid.watching` is whoever they have an eye on; anything with `face_at()` will do. The eyes' `gaze` runs the other way across (minus is to their left), and takes up what the neck (1.2 radians) cannot. `NPC.speaker` is whoever has the word.
- `NPC` works out which way to face in its own space: some stand on things that are turned.
- Conversations: `DialogueUI.open` is true while one is on: `Enemy` treats Jax as if he were lying down and `Player.take_damage` lets only falls through. `TalkCam` takes over from the player's camera and gives it back; if something else takes the picture
  (a launch, a boss), it frees itself and leaves that alone. It looks for things that are drawn without being solid once, when it starts (`_look_round`).
- Pictures of a world with people: stop `RenderingServer.render_loop_enabled` between shots; switching `disable_3d` off and on costs seconds.
- Rain: `Rain.create(world, player)`; `emitting` turns it on and off. It keeps the height of the first solid thing for each square metre round the camera in a small repeating texture, which the streaks (stop there) and splashes (land there) read.
- Water: `Wade` hangs on the player and lays rings on `Terrain.water_level`; `FX.splash()` throws up drops, for anybody. The rings ride on the same swell as `water.gdshader`: change both together.

### Session 3 (25 December)
- **Pictures lied about water.** The software renderer here cannot do the two samples a pixel that the game asks for, and then every shader that asks for the depth reads nothing. `_look.gd` `smooth()` uses four, or one with CC_QUICK=1. Anything that
  uses depth (water, shields, the space clouds, photo mode's blur) and was judged from a picture before 25 December 15:00 has to be looked at again.
- Water: `Water.make(mesh, clear, shallow, deep)` turns any sheet into water and puts it in the group "water_sheet"; `Water.level_at(place)` says how high it stands. `shaders/water.gdshader` bends the picture behind it, lights the bottom and foams where
  the ground slopes. `clear` is how far one sees into it: Oriel has 0.42, the Canopy 2.
- Oriel had a blue slab 25 cm under the whole map. It is the open sea now, outside the cliffs only. The Sounding's floor is `shaders/abyss.gdshader`, with three sheets of mist over it.
- Snow: `Rain.snow(world)`, the same roof map as the rain. Flakes, and wisps that the wind drives along the ground in gusts.
- **Landing and take-off**: `ShipScene.land(world, first)` and `.leave(world, wing, brief)`, for all thirteen worlds; `EpisodeWorld._open(flag, title)` begins a world, `_fly_off(wing)` ends it. Any key skips. Whoever travels with Jax is hidden till she
  is down (`_aboard`). Off in the tests: set CC_SHIP=1 to have them (`ship_test.gd`, `pic landing`, CC_OUT=1 for the take-off).
- **Bosses are shown first**: `EpisodeWorld._meet(boss)` in place of `activate()`; `BossReveal` films it once a game, with a line from `LINES` by its `display_name` (`reveal_test.gd`, `pic reveal`).
- `Sight.new(world, middle, reach, without)`: can a camera see from here to there, minding also what is drawn and not solid? Used by the conversations, the ship and the bosses.
- Puffs of dust and smoke had all been a metre wide, whatever size was asked for: a billboard of particles forgets its scale unless `billboard_keep_scale` is set. `FX.dust` was tuned again with it (`pic puffs`).
- `slot` no longer hands its lock to what it starts: a display server left over from a stopped run used to block the next ones for good.
- **Fewer drawing orders** (`Weld`). It now joins three more kinds of thing: pieces inside something that moves in one piece or that a script keeps hold of (joined within that thing, `_home()`), windows (`pane.gdshader` takes the middle of each pane from
  CUSTOM0), and shadows: every neighbourhood, and every such thing, gets one unseen "Shade" for all its colours. Measured in the same view at the start and the end of the session (`pic split`): Verdance 3119 to 2628, Solenne 2504 to 2241. (Joining as a whole, against none at all, takes the town of Halcyon from 3175 to 2093.)
  Things remembered as node metadata now count as held. Code that wants one child of a held thing must keep it in a variable, not ask for child number n: the number changes when pieces are joined.
- Measuring: `pic mapcost` (the heaviest of forty views of a main map), `pic split` (who asks for how much in one view, shadows apart; CC_AT="x,y,z,degrees"), `drawers.gd` (the same counted without drawing), `unwelded.gd` (what the joining left alone and why).
  Still the largest askers: people (three to eight pieces each), enemies seen from afar, models of two colours.
- `same_test.gd` (the same view before and after the joining) turns the shadows of clouds off now: they wander, and one of them passing made a quarter of the picture look different.
- **Shimmer**: two faces of different colour in the same plane flicker as one walks by. `tools/dev/shimmer.gd` finds them all: 575 pairs on 25 December (every shop door on Halcyon, the corners of every cottage, whole roofs on Embrys), now about 40, all tiny or
  out of sight. When adding boards to a wall, let each stand out by at least 1 cm more than the last.
- **Jax waits and stops**: `HeroRig.skid()` (from `Player`, when he lets go at more than 6 m/s) and `HeroRig.HABITS`, one every few seconds once he has stood still for six. `_arm(side, place, palm, weight)` puts either hand anywhere. `pic habits`.
  Townsfolk (`PersonRig.habits`) only look about them: their hands belong to their stance.
- A boss that has risen before the talk (Magmaw) is `_present`ed and let loose, not woken a second time.
- **Black dots with a white glow round them** on people far away, 172 broken pixels in one crowd: `far_figure.gdshader` raised a colour to a power, and along the edge of a shape, with edge smoothing on, what a corner hands over can come out a hair below zero.
  Seven more such places were made safe (the red warning circles, shields, crystal, ripples, the space sky, a photo look). In a shader, never `pow`, `sqrt` or `log` of something that comes from a corner or a dot product without `max(..., 0.0)`.
  `people.sh` counts them now. Asking `isnan()` in the shader told nothing: this renderer leaves the question out.
- `chat_test.gd`: whose face the conversation camera can show, all 150 people. Three stand too hard against a wall (Korr and Mags on Embrys, Otis on Verdance).
- `Grade.BOUNCE` has Oriel, Haven and Verdance too: whatever lay in shade there took on the colour of the sky, and white walls and the ship were blue. `pic fill` puts any number of settings side by side (CC_VIEWS, CC_FILLS). Solenne and Farthing were tried and do not need it.
- `pic dots` hunts for broken pixels from eight places of a world. All thirteen gone over on 25 December: none left with a glow round them; what it still rings are dark specks between leaves.
- Dust was hardly to be seen on any world: the picture of a puff is as dark as smoke, and it faded from its first moment. `FX.dust` has a lighter paint of its own (`_dust_material`), hangs for a moment, and takes the colour of the world's ground from `FX.EARTH` when it is
  asked for plain dust. `pic brawl` shows a slam, two wrecks and a stop.
- The little portrait in conversations uses the game's own edge smoothing, at twice the size: another setting made every material be prepared a second time, just as the first conversation opened. Not measured on a real graphics card.

### Session 4 (25 December, evening)
- **What one walks on**: `Underfoot` keeps a map of every board, slab and plate, by the picture on it (`SOUND`). `Weld` shows it each piece before joining (`learn`), and one background job finishes it (`work`). `Player._surface()` asks it first; until it is ready, and
  on open ground, the world's own ground and roads decide. Before, whatever stood 30 cm above the land rang like metal, stone ruins and wooden piers alike. Wood is a soft thump with a knock over it (`_tread`). `tools/dev/treads.gd` draws the map of a world.
- **Sounds on time**: 40 takes swelled up for up to 0.6 s before the blow came, a hammer hit and a big explosion among them. `tools/audio/start_sfx.py` finds where each really begins and writes "from" into `index.json`; `Sfx` starts there. The recordings are untouched.
- `shimmer.gd` goes indoors with CC_IN=undermail or cabin. `pic film` uses real edge smoothing; the mist near the sun in space glows in the nebula's colour.
- **Aiming** moved half a metre back and to the side (`_shoulder`, `arm` in player.gd): Jax's head used to cover a third of the fight. Kaldra's shade has a neutral fill (`Grade.BOUNCE`).
- **The cabin** has a `ReflectionProbe` of its own: brass and steel used to mirror the sky outside.
- **The Warden's hall** (`warden_hall.gd`): `ruins/vault_arch` and `ruins/vault_panel` in a ring, `oldice.gdshader` in the arches (screen and depth behind it: what stands further in goes darker and bluer), models with one dark material behind the ice, a snowflake
  motif for `StarFloor.arena`. The outdoor weather is taken off while Jax is in the Vault, as it is for other rooms.
- **Fire** (`fire.gd`, `fire.gdshader`): two upright cards that turn to the camera, tongues from two layers of noise; kinds warm, day (for bright places), cold, violet, green. Every `props/prop_campfire` gets one in `Models.make`; braziers and the Cinder Organ have theirs.
- **Moons and planets** (`far_world.gd`, `planet.gdshader`, `planet_ring.gdshader`): `FarWorld.moon()` and `FarWorld.giant()` in place of flat glowing balls. They follow the level's sun, three quarters turned towards the viewer so that they are never dark. `veil()` puts sky in
  front of them. They are drawn before everything else that can be seen through (render_priority -100, the rings -99).
- **Cliffs**: `_mouths()` puts rock on both flanks where a gorge or river leaves the world; tall shapes on the horizon stand in tiers (`_horizon`), and the beds of rock wobble less on them (`wobble`).
- **The Boneyard** on Kaldra has two more places: the Rust Home (`rust_home.gd`, `OldRobot`: robots as people, with a picture in conversations from `OldRobot.faces`) and the casting floor (`castery.gd`).
- **Titles**: `EpisodeWorld._beyond()` keeps the area titles of the old land out of the new one; `titles.gd` asks for every frontier.
- **Floors**: `Finish._lies()` looks at five places under a flat piece, not one: a floor with a lake in the middle was taken for a roof and got a full coat of ash.
- **One recipe for rock** (`rock.gdshaderinc`, `rock_paint()`): the pieces of cliff and steep ground (`ground.gdshader`, uniforms `rock_*`, set in `Surf.ground` from `Cliffs.PAINT`) look the same, so nothing pale shows between the pieces any more.
- **Pits**: `Cliffs._pits()` lines the slope round every arena that lies in a hollow (floors of `StarFloor` wider than 15 m), where the ground goes up at least five metres and no road leads in. `_face()` keeps its pieces 7.5 m off a floor, which had buried them in that slope.
- **Shaders are not compiled by the headless tests**: a broken one goes unnoticed there. `shaders.sh` draws every one of them once and counts the errors. Run it before every release.
- **Too near the camera**: `Player._stand_aside` thins Jax out in dots from 2.15 m on (`thin.gdshaderinc`, the alpha of `fx_tint`) before he is left out of the picture at 1.5 m. Plain transparency showed his eyes and teeth from behind.
- **The star chamber** on Tessaly: `gate.gdshader` (awake 0 or 1) stands in the gate. **Haven**: the founders' stone (`_founders`). **Meridian**: real cages (`_cage`).
- **Fires crackle**: `assets/sfx/amb_fire_1.ogg`, made by `tools/audio/fire.py`; volume by the distance to the nearest one that burns, eight times a second.
- **Extra lands seen again** from behind Jax (`pic lands2`): basalt in the lands of Embrys and Vesper had no tint and stood there beige; steep ground was glossier in the rain than the rock beside it.
- `Groundwork._cut()`: every square of ground is cut along the diagonal that is nearer to level, drawn and solid alike.
- **Safe spots in boss fights:** `Danger.reach()` lets a shockwave run until it has crossed the whole arena (it used to stop at the arena's radius from the boss, who may stand at the edge: Receiver, Juggernaut, Ascendant). The turning beams of the Receiver and the Liquidator count everything they pass over between two ticks. The short rings of the Executor (20 m) and the Titan (18 m) are meant to be short.

### Session 5 (26 December)

- **Fair fights, measured.** `tools/dev/fair.gd` (`fair.sh`): Jax is held still in 13 places of a boss's arena and every hit is counted; a place where nothing ever hits him is a fault. With CC_BOT=1 he runs round the boss sideways, turns back
  every few seconds and jumps now and then, like somebody who does not know the fight: the share of his health he loses in a minute says how hard one boss is next to another. `foes_fair.gd` does the same with four of a world's own robots.
- What it found: behind a pylon the Ascendant's volleys never came (it drops shards on whoever is out of its sight now); on a block in the ruins the Excavator stamped for ever at somebody it could not reach (mortars now); its circles and
  those of Korr, the Warden and the Juggernaut were drawn at the height of the bare ground, hidden under a floor that lies higher (`Danger.under()` asks what is really there).
- **Difficulty from world to world.** The first bosses took up to 234% of his health a minute, the ones in the middle 60%, and the last robots a quarter of what the second world's did: his health grows four and a half times, the danger grew by a
  straight line to 2.4. `Game.threat()` is curved now (1.0, 1.33 on Solenne, 1.9 on Kaldra, 3.3 on Jubilee) and the numbers of eight bosses were moved. First phases take 20 to 70% a minute from the simple player, last ones 100 to 140%.
- Health comes back by a share of what he has (a flat 5 a second took two minutes on Jubilee), and a health box gives at least 16%.
- **Defeat.** Jax goes over backwards and lies there with his boots in the air (`pose = "down"`, `HeroRig._down_pose`; `_lowest()` keeps whatever part of him is lowest on the ground), Pip runs to him (`Pip.worry()`), it gets dark, and he gets up
  where he wakes: `LastCalm` remembers the last places where he stood in peace and takes the nearest if it is nearer than the story's checkpoint (45 m to walk instead of 100 to 300, `calm_test.gd`). Fights with a boss keep their own place.
- **New gear is shown off** (`NewGear`, a `BossReveal` of three seconds, any key skips it): every hand-over of a weapon or gadget goes through `EpisodeWorld._got(text, colour, held)`. Jax holds it up (`pose = "show"`) or punches the air, light
  stands out behind it (`shaders/rays.gdshader`), its name and use are on a card. `NPC.tags` hides the names over people's heads while a scene is on. Tests go without (`BossReveal.wanted`); `gear_test.gd`, `pic newgear`.
- Going up a level: `FX.uplift()`.
- **A mission done is a parcel delivered**: `Delivered` (`scripts/ui/delivered.gd`) draws a label with its name and pay and stamps it, by way of `Game.mission_done`; where there is no display (in flight) it is a line of text as before.
- **The end of the game** (`jubilee.gd` `_the_end()`): `FamilyPhoto` stands 23 people from all the worlds in front of the carousel, looks for a side where no lamp post is in the way, and keeps what the camera sees at the flash (`user://family_photo.jpg`);
  `Finale` shows it, then a postcard from every world with what became of it (`assets/postcards`, made with `pic postcards`), the thanks, and THE END. Any key: next card; escape: to the end. The photo hangs in the ship from then on
  (`Cabin._photo()`). `finale_test.gd` goes through it from start to finish.
- `EpisodeEnd` is the last page of episodes 10 to 12: that world's postcard, stamped, with the figures beside it (three copies of the same box went). Haven's scroll no longer says THE END, because it is not.
- A health box stays where it is until at least 8% is missing.

### Linux version (26 December)

- `tools/dev/linux.py` puts the pack of the finished Windows program on the end of Godot's own Linux player (`linux_release.x86_64` from the export templates), so both versions hold the same game to the last byte and share the second part.
  `export.sh` and `package.sh` make it with every build, `ship.sh` opens all 15 scenes with the Linux program itself from its two downloads, and `publish.sh` replaces both branches in one go or neither.
- `linwin.sh <program> <out.png> <seconds>` starts the finished program in a window and takes a picture of the screen.
