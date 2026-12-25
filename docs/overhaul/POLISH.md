# Polish sessions

The game is complete. These sessions make what is there better: worst things first, bugs whenever they are met, and no space wasted.

## Where things stand

STATE: working
SESSION: 2 of 32
DOING: full regression, then the first release of session 2 (four bosses, the Big Top floor, the fruit van)
PUBLISHED: main eb5386a; first zip 74,004,750 bytes, sha256 34c53a1a99da1ab919775be142eb749bb4de4a2bc413d0716534fbfe04e5aac6; second zip 33,676,777 bytes, sha256 40eb5fa7c7bb5bd244595b397c1b0ffe74f25011964d71abee1ecd8e7ff42ad0
NEXT: combat feel; then the Undermail halls with machines; then flying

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
4. **Publish early.** As soon as one or two good pieces are on main: `quality.py` and `people.sh`, full regression, playthroughs, checkers, then `ship.sh`, then compare the live download. Do it again later only if there is much more. The tests take the machine's
   time and hardly any usage: start them, and wait with few, long looks. If the allowance runs out first, the last good build stays live and the next session publishes: an untested build is never published.
5. **Close:** the five lines, one line in the log below, commit, push.

Times: a session starts a few minutes after the usage window opens and has up to five hours. If the window turns out to reset later than the next booked session, move that session to five minutes after the reset.

## Rules that do not change

- main always works and is never force-pushed. The `windows-build` branch holds one commit, the newest build. The `gale-isles` branch is not to be touched.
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
- `JaxAndPipAdventures_Windows.zip` keeps its name and link: the program and most of the game. `JaxAndPipAdventures_Windows_Part2.zip`: `JaxAndPipAdventures_Part2.pck`, with the models of places, the bosses and the music of the worlds. Both are
  unzipped into the same folder.
- `tools/dev/split.py` takes the second part out of the finished program and checks that not a byte is lost. Which folders go is one line at its top (MOVES). Nothing that a script loads with `preload()` and nothing the title screen needs may go.
- `autoload/parts.gd` looks for the second part before any other script is read. Without it, or with one of another version, the title screen says so and can fetch it (`_part_missing` in `scripts/ui/menu.gd`; `tools/dev/kit/steps/part2.gd` tests
  it).
- `ship.sh` checks both sizes, opens every scene from what comes out of the two zips, tries the first one on its own on Linux and under Wine, replaces both in one commit and compares both with the live copies.

## Known weak spots

Cross off, add, reorder.

- [x] Wasted space: looked at on 25 December. Every model, picture and sound is used by something and nothing is stored twice
- [x] The thirteen extra lands: all looked at on 25 December, the five weakest rebuilt. Oriel, Solenne, Tessaly, Embrys, Vesper and Verdance hold up; Kaldra still has empty corners in the south and far west
- [ ] Undermail halls: floors tiled on 25 December; look at the halls with machines, the pits, and the people. The ship's cabin is good as it is (the bunting is plain until the pastimes are won)
- [x] Rivers and chasms: looked at on 25 December. Banks grow on Verdance and Haven now; the shaded cliffs of Vesper are no longer black
- [x] Bosses: on 25 December the Excavator went on tracks, the Executor on a crane's legs, the Receiver became a walking vault on six legs that opens when both ports are hacked, and the Juggernaut plants its feet (`stride.gd`, `track_run.gd`). Seen
  where they are fought (`pic lair`, CC_VAR=the boss's name in the world): the Grand Sorter, Korr and the Wheel, whose ring was bare sand and is painted now. The other arenas have not been looked at with the boss in them
- [ ] Combat feel: hits, knock-back, sounds, enemies that are only a nuisance
- [ ] Flying: every leg and patrol flown and watched; slow or repetitive stages
- [ ] Conversations and scenes: camera, where people look, anything that runs on too long
- [ ] Menus, map, shop, photo mode and the heads-up display side by side: one style, readable, quick to use
- [x] First ten minutes: the controls are taught one card at a time since 25 December, and the first fight has somebody in it: Nettie, whose fruit van has been stopped on the south trail (`fruit_van.gd`, `van_test.gd`). Beating the four robots gets
  thanks, 45 credits and the hint that the first upgrade costs 40
- [ ] Sound: loudness from world to world, anything missing, loops that can be heard starting again
- [ ] How Jax, Pip and the people move: walking, turning, stopping, slopes, idling
- [ ] Speed: the longest frame, the heaviest views, loading (Oriel and Kaldra take twice as long as Halcyon)
- [ ] The wind on Tessaly, rain on Vesper, water everywhere: weather and water at close range
- [ ] Dead code and unused assets

## Log

One line a session: number, what was finished, what was published.

- 1 (25 December): all thirteen extra lands looked at. Rebuilt: the Orchard, the Crazy Green, Moth Hollow, the Boneyard, the old post office on Farthing. New cloud seas on Halcyon and Seren, tiled sorting stations, riverbanks, light on the dark side of
  cliffs, controls taught one at a time. Fixed: 88 solid boxes that did not turn with their models, far-off scenery poking through cliffs, things standing on roads, robots shut inside scenery. The download became two files. Four releases, all checked live.
  Open: one flight test in about fourteen never finished a stage; the test pilot is the likely cause, not proven.
