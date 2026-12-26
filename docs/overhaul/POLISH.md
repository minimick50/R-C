# Polish sessions

The game is complete. These sessions make what is there better: worst things first, bugs whenever they are met, and no space wasted.

## Where things stand

STATE: finished
SESSION: 7 of 32
DOING: nothing
PUBLISHED: main 65a50ef; first zip 78,630,357 bytes, sha256 a54c8da98842da29c6843c2e4c8925d6063b7ffafe0179f974a0874ecc9732c1; second zip 59,613,589 bytes, sha256 bbd2e9b32a83e1a40a4a46bdd00eda2be05da4fadee4f05589ce9f082713df38; Linux 72,451,036 bytes, sha256 29a82dc7411dd5deef7e37c5e351018f1c39385d31bffef9103247410526d43e, with the same second zip
NEXT: first look at the allowance (get_session, rate_limit_info): the weekly one gave a warning on 26 December and starts again on 31 December, 12:00 UTC. While it warns, keep a session short: check that everything is whole and live, fix one real fault at most, close. If main is ahead of PUBLISHED, test and publish that first. With room again: what the counters ("2 of 3") look like, people and robots far away drawn in fewer pieces

Keep these five lines true. Set STATE to `working`, with the session's number, as the first thing after the recovery check, commit it and push it. Set it to `finished` as the last thing. A session that opens on
`working` knows that the one before it was cut off, and DOING says in the middle of what.

## Quality comes first

This is mandatory, in every session and for every change. Quality may go up or stay the same. It never goes down: not for size, not for speed, not to finish in time.

- No model, picture or sound loses detail. That goes above all for Jax, Pip and everybody else with a face. No fewer triangles, no smaller textures, no duller sound, no simpler version drawn sooner or from nearer by.
- `tools/dev/quality.py` compares all 829 of them with what they were on 25 December 2026, characters piece by piece. Run it after any change to an asset. `ship.sh` runs it on the project and again on the packed copy, and does not publish if
  anything has lost detail. After a real improvement, `quality.py --raise` makes the better version the new minimum. Do not lower a figure to get past it.
- Before every publish run `people.sh <out.png>` and hold the sheet next to `tools/dev/golden/people.jpg`: ten close-ups, one of them from a distance and one of the crowd. If anybody looks worse, it is not published.
- Every visible change gets a picture before and after, from as close as a player can get. If it is not clearly better, it goes back to how it was.
- Something that turns out worse in an earlier session's work is a bug, and comes before new work.

## Every session

1. **Was the last one cut off?** Read the five lines above, `git status`, `git log -5`, and whether anything is still running that an earlier session started (Godot, Blender, ship.sh): stop it if it is left over.
   - Are the tools there? If `bin/ship.sh` is missing from the scratch folder, run `tools/dev/kit/setup.sh <scratch folder>`. If the clone is missing, clone the repository again.
   - Uncommitted edits: read the diff. Finish what was meant if it is clear, otherwise put back only the half-written part. Never throw away work without reading it.
   - Prove that nothing is broken: every changed script compiles (`bin/ok`), everything loads (`steps/loadall.gd`), and the regression modes for whatever was touched pass. If main turns out to be broken, that comes before anything else.
   - Was a publish cut short? Compare the live download with the last good build. `ship.sh` only replaces it at the very end, so the live one is normally whole.
   - Then finish the piece named in DOING.
2. **Look for what needs work most.** Pictures from behind Jax (`survey.sh`), from the air (`air.sh`), the checkers, a playthrough, and "Known weak spots" below. Judge as somebody playing it: ugly, empty, confusing,
   unfair, dull, slow, broken. Write the pick in DOING.
3. **Do one piece at a time, all the way:** change it, look at pictures before and after, test it, commit, push, cross it off here. The allowance is shared and can run out at any moment, without a warning: pick pieces that are safe on main within half an hour,
   and never leave edits lying about while something slow runs.
4. **Publish early.** As soon as one or two good pieces are on main: `quality.py`, `people.sh` and `shaders.sh`, full regression, playthroughs, checkers, then `ship.sh`, then compare the live download. Do it again later only if there is much more. The tests take the machine's
   time and hardly any usage: start them, and wait with few, long looks. If the allowance runs out first, the last good build stays live and the next session publishes: an untested build is never published.
5. **Close:** the five lines, one line in the log below, commit, push.

Times: a session starts a few minutes after the usage window opens and has up to five hours. If the window turns out to reset later than the next booked session, move that session to five minutes after the reset.

## Rules that do not change

- main always works and is never force-pushed. The `windows-build` and `linux-build` branches each hold one commit, the newest build; both are always released together, by `ship.sh`. The `gale-isles` branch is not to be touched.
- No email address or anything else personal in the project or its commits.
- The engine stays the standard one. Old saves must load. The play link must keep working. The download is two files that belong together (see "Size").
- No flying through hoops. Nothing copied from another game: names, gadgets, characters or looks.
- People are appealing creatures in the style of Jax and Pip, never realistic or ugly humans.
- Smaller and faster only by leaving out what is not used and packing better. Never by taking detail away.
- Build on what is there. Finish things: no half-done areas, no placeholder text, no feature that is only reachable by accident.
- Other games by the same person are separate projects. Nothing goes from one to another.

## Size

There is no size target and no limit on what may be added. The point is not to waste space: nothing unused, nothing stored twice, nothing packed badly. Never hold back or cut down a
good improvement for the sake of a number.
Look for waste as part of the work, and only of these kinds: things that nothing in the game uses, the same thing kept twice, and tighter packing that gives back exactly the same picture. Making anything simpler, smaller or
duller is not a way to save space. `tools/dev/slim.py`, `repack.py` and
`squeeze_scripts.py` do the lossless part already. Prove "no loss" with pictures or `same_test.gd` before and after.
GitHub refuses any single file of 104,857,600 bytes or more. The game passed that on 25 December, with nothing wasted, so the download is now two files, as agreed:
- For Linux the same two: `JaxAndPipAdventures_Linux.zip` (Godot's Linux player with the very same pack) and `JaxAndPipAdventures_Linux_Part2.zip` (the same file as for Windows), on the branch `linux-build`. The names and links stay.
- `JaxAndPipAdventures_Windows.zip` keeps its name and link: the program and most of the game. `JaxAndPipAdventures_Windows_Part2.zip`: `JaxAndPipAdventures_Part2.pck`, with the models of places, the bosses and the music of the worlds. Both are
  unzipped into the same folder.
- `tools/dev/split.py` takes the second part out of the finished program and checks that not a byte is lost. Which folders go is one line at its top (MOVES). Nothing that a script loads with `preload()` and nothing the title screen needs may go.
- `autoload/parts.gd` looks for the second part before any other script is read. Without it, or with one of another version, the title screen says so and can fetch it (`_part_missing` in `scripts/ui/menu.gd`; `tools/dev/kit/steps/part2.gd` tests
  it).
- `ship.sh` checks both sizes, opens every scene from what comes out of the two zips, tries the first one on its own on Linux and under Wine, replaces both in one commit and compares both with the live copies.

## Known weak spots

Cross off, add, reorder.

- [x] Wasted space: looked at on 25 December. Every model, picture and sound is used by something and nothing is stored twice
- [x] The thirteen extra lands: all looked at on 25 December, the five weakest rebuilt. Oriel, Solenne, Tessaly, Embrys, Vesper and Verdance hold up; Kaldra's empty corners were filled in session 4 (the Rust Home, the casting floor)
- [x] Undermail halls: tiled on 25 December and looked at again: good as they are. The ship's cabin too (the bunting is plain until the pastimes are won)
- [x] Rivers and chasms: looked at on 25 December. Banks grow on Verdance and Haven now; the shaded cliffs of Vesper are no longer black
- [x] Bosses: on 25 December the Excavator went on tracks, the Executor on a crane's legs, the Receiver became a walking vault on six legs that opens when both ports are hacked, and the Juggernaut plants its feet (`stride.gd`, `track_run.gd`). Seen
  where they are fought (`pic lair`, CC_VAR=the boss's name in the world): the Grand Sorter, Korr and the Wheel, whose ring was bare sand and is painted now. Since session 4 all of them: the Warden's hall was rebuilt, and every arena in a pit has walls of rock (`Cliffs._pits`)
- [x] Combat feel: the last robot of a fight goes down slowly and everything loose comes to Jax (`last_one_test.gd`, 25 December). Hits, shoves, tells and wrecks were gone over before
- [x] Flying: measured on 25 December (`dogfight.gd`, SLOW lines in the flight test). The right mouse button zooms, raiders are a third bigger, Halcyon's wait until Jax is near. No stage drags when it is flown in runs
- [x] Conversations: the four longest briefings were cut by a third, and since 25 December there is a camera for them (`talk_cam.gd`): over the shoulder of whoever listens, on to the face of whoever speaks, Pip too. Seen on all 13 worlds (`pic chats`).
  Everybody looks at whoever has the word, all 150 named people turn to Jax (`facing.gd`), his weapon is put away, and robots leave him alone until it is over (`truce.gd`).
- [x] Menus, map, shop: every page seen side by side on 25 December (`pic tabs`). One style; map labels no longer cover each other or a marker, robots not yet beaten can be made out. Photo mode and the display were gone over at full size in session 4: aiming no longer puts Jax's head in front of the fight
- [x] First ten minutes: the controls are taught one card at a time since 25 December, and the first fight has somebody in it: Nettie, whose fruit van has been stopped on the south trail (`fruit_van.gd`, `van_test.gd`). Beating the four robots gets
  thanks, 45 credits and the hint that the first upgrade costs 40
- [x] Sound: loudness is even from world to world (measured 25 December). The music was loops of 24 to 50 seconds: the worlds' pieces are 64 bars now (1:40 to 3:30) and those for fights 48 (1:13 to 2:00), by `grow()` and `press()` in
  `tools/audio/make_music.py`; a tune goes on after a fight from where it was, a boss begins at the top (`music_test.gd`). Nobody has listened to any of it: notes are checked against their chords and loudness is measured (`tools/audio/measure.py`), no more
- [x] How Jax, Pip and the people move: on 25 December strides were made to fit the length of the legs (feet slid by 38% of the way for Jax at a walk and up to 71% for the small, now 0 to 13%, `feet.gd`), turning on the spot is done in steps, eyes,
  head and body follow whoever is looked at (`pic regard`), and feet stand on slopes and steps (`slopes.gd`, `pic slope`; they went 18 cm into a steep slope and hung 42 cm over it). Since session 3 he skids to a stop and has little habits while he waits (`pic habits`). Pip had a life of his own already (sits down, dozes, looks about)
- [ ] Speed: loading takes about 28% less since 25 December (`loadtime.gd`; Kaldra 3.5 to 2.5 s on this machine): the ground of eleven worlds and the extra lands comes from one builder that uses every core (`groundwork.gd`), the cliffs ask the
  cheap questions first, and new land no longer works out the old land under it. What is left: `Frontier.build` of the Boneyard (0.6 s), the slopes of the cliffs (0.4 s). Nothing longer than 45 ms after arriving. The heaviest views ask for 11 to 16% less since session 3 (`pic mapcost`, `split`); people and enemies are what is left
- [x] Weather and water close up: on 25 December the water was rebuilt (clear bottom, light on it, foam, rings and drops from Jax), rain and snow stop at roofs, snow blows along the ground (`pic shore`, `wade`, `rainy`, `snowy`)
- [x] Arriving, leaving and meeting a boss: since 25 December the ship is seen to land and take off on every world, and every boss is shown before its fight (`ship_scene.gd`, `boss_reveal.gd`)
- [x] Skies: since session 4 every moon and planet is a real one (`far_world.gd`)
- [x] Fire: campfires, braziers and the Cinder Organ burn and crackle since session 4 (`fire.gd`)
- [x] Footsteps: they sound like what is under them, all of it, since session 4 (`underfoot.gd`, `treads.gd`)
- [x] Little pyramids of ground at the foot of steep slopes: gone since session 4, each square of the land is cut along its better diagonal (`Groundwork._cut`)
- [ ] The engine's mixer can bring the game down once in some thirty hours of sped-up play (see "Rare crash" in PROGRESS.md). Fewer changes of volume make it rarer
- [x] Fair fights: since session 5 no arena has a place where nothing hits you, and bosses are as hard as their place in the story (`fair.gd`). Nobody has played it: if people say it is too hard or too easy, `Game.threat()` is the one number to turn
- [x] Moments that were only a line of text: a defeat, new gear, a level, a finished mission and the end of the game each have their own scene or picture since session 5
- [x] Dead code and unused assets: `unused.py` finds none (25 December)

## Log

One line a session: number, what was finished, what was published. Keep this heading last in the file, and add to the list weak spots above it, not below.

- 1 (25 December): the Orchard, Jubilee's golf course, Moth Hollow, the Boneyard and the Night Mail rebuilt; real clouds under Halcyon and Seren; tiled sorting stations; plants at the water's edge; controls taught one at a time; the download became two
  files. Published three times, last from 8592028.
- 2 (25 December): the Excavator, Executor, Receiver and Juggernaut move like what they are; danger is marked on the ground in one clear way; the first fight has somebody to rescue; music two to four times as long; zoom and bigger raiders in space;
  worlds load in three quarters of the time; everybody looks at whoever speaks, walks without sliding and stands on slopes; conversations have a camera, and robots wait until they are over; a cottage and a skeleton cleared off the roads. Published four times, last from 69aea6b. Rain that splashes and water that ripples came after that.
- 3 (25 December): clear water with rings and splashes, rain and snow that stop at roofs; the ship is seen to land and take off, every boss is introduced; Jax skids to a stop and has habits while he waits; 11 to 16% fewer drawing orders in the
  towns with the same picture; 575 pairs of shimmering faces and the black dots on people far away are gone; shade is no longer blue on Oriel, Haven and Verdance; conversations show faces again after a slip of the same day. Published twice.
- 4 (25 December): footsteps like the ground, sounds on time, fire that burns and crackles, moons, planets and rings in every sky, one kind of rock for cliffs and steep ground, walls of rock round every arena, the Warden's hall and the star chamber on
  Tessaly, the Rust Home and the casting floor on Kaldra, aiming and the camera close to walls. The extra lands seen again: smooth ground at the foot of slopes, dark basalt; shockwaves that cross the whole arena. Published four times, last from 2a704f1.
- 5 (26 December): every boss can reach every place in its arena and is as hard as its place in the story, danger grows with Jax from world to world; he goes over backwards when he is beaten, Pip runs to him, and he wakes near where he fell; new gear is
  held up to the light, missions are stamped DELIVERED; the game ends with a family photo, a postcard from every world and THE END, and the photo hangs in the ship. Published twice, last from 3737f20.
- 6 (26 December, short because of the weekly allowance): all fifteen hand-overs of gear and the finale gone through from the real conversation on (`handover_test.gd`, `finale_test.gd`): the story moves on every time. Nothing in the game changed, nothing
  published.
- 7 (26 December, short because of the weekly allowance): a Linux version, made, tested in all 15 scenes and published together with the Windows one from now on. The game itself is the one from 3737f20. Published once, from 65a50ef.
