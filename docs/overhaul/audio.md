# Jax and Pip Adventures: sound and music audit, and a full redesign

Scope: `autoload/sfx.gd` read completely (776 lines); every `Sfx.` call in the project listed and mapped (391 `play`/`play_at`, 59 `set_music`, 51 `start_ambience`; `_test.gd` and `_check.gd` make none); player, hero_rig, humanoid, enemy, projectile, fx, pickup, pip, menus, dialogue, game and terrain read in full; bosses, flight, HUD and levels read around every sound, state change and phase.

How the judgements were made, so you can weigh them:
- **Measured**: I ported every generator from sfx.gd to Python, rendered all 52 sounds and tracks (22 one-shots, 11 ambiences, 19 music tracks), and measured level, spectrum, loop seams and pitch. Nobody has *listened* to them for this report. "Probably sounds like" is inferred from the waveform maths.
- **Not run**: Godot. Engine advice is from knowledge of Godot 4.5 and is marked (check) where it should be tried first.
- **Companion files, tested here (Python 3.13, numpy only)**: `notes/audio_synth.py` (instrument, drum, reverb, tape, loudness and one-shot building blocks) and `notes/audio_demo.py` (renders the 4-bar courier phrase four times, flute and brass in turn, in 4 stems; encodes ogg; checks loop length).

Shorthand: `S:` = autoload/sfx.gd, `P:` = scripts/player/player.gd, `E:` = scripts/combat/enemy.gd, `HR:` = scripts/player/hero_rig.gd.

---
## 0. The ten things that matter most

| # | Finding | Evidence | Fix |
|---|---|---|---|
| A1 | **Most music does not loop.** Every track is cut to 16 s (battle 8 s, home 24 s) whatever its tempo. 10 of 19 tracks restart mid-bar: a hiccup every 8 to 24 s, for ever. | Battle 140 bpm = 18.67 beats per loop. Foundry 26.67, Meridian 22.4, Executor 34.1, Seren 25.6, Liquidator 35.2, Haven 26.7, Home 28.8, Vesper 29.9, Thunderhead 37.3 (S:132-156). | Render offline: length = whole bars, tails wrapped round (section 6). |
| A2 | **Two boss tracks go progressively out of tune.** Vibrato is written as `sin(TAU*f*t*(1+v))`, so its depth grows with time. | Finale "choir" 220 Hz note: +/-18 Hz wobble at 0.5 s, about -200 to +640 Hz at 15 s (S:349-352). Thunderhead buzz: 165 Hz becomes -210 to +542 Hz (S:731). | Integrate frequency into phase. |
| A3 | **Every pitch slide is wrong the same way** and folds through zero. `sin(TAU*lerp(a,b,t/L)*t)` glides twice as far. | Blaster is written 900 to 300 Hz but really goes 900 to -300, so it drops then rises at the tail. Hurt 300 to -60. Jump 250 to 950 (S:626, 633, 634). | Same. `audio_synth.sweep()` does it properly. |
| A4 | **No sound has a direction.** `play_at` only turns the volume down; everything is centred mono. An attack from behind cannot be heard as behind. | S:35-43 | AudioStreamPlayer3D pool. |
| A5 | **Sounds are dropped silently.** 12 voices, no stealing. Phaser retriggers 10/s, one scattergun blast needs up to 11 voices, each `engine` holds a voice for 2.5 s. | S:12, S:27-33 | 48 voices with priority, per-id gap and cap. |
| A6 | **The game stalls when a new music track starts.** Lazy tracks are synthesized on the main thread the first time they are asked for: 353,000 script calls for 16 s, exactly as the boss fight begins. The stall was not measured in Godot; the same maths took 0.2 to 0.6 s per track in CPython here. | S:127-157, S:758-769 | Pre-rendered ogg, loaded in the background. |
| A7 | **22 recordings cover 391 uses.** `explode` is 54 different events, `shield` 45, `crystal` 36, `pickup` 36, `clang` 34, `engine` 31, `alarm` 28. | Section 3 | 147 named ids; the full call-site map is in Appendix A. |
| A8 | **Explosions have no body.** 1.6% of `explode`'s energy is below 200 Hz; it is a burst of white noise, i.e. a hiss. | measured | `fx_explosion()` in audio_synth.py: 49% below 200 Hz, 34% from 200 Hz to 2 kHz, plus debris. |
| A9 | **Walking, running, landing and swimming are silent.** So are menus on hover, the glider in flight, all vehicles in flight, every enemy when idle or alert, and every waterfall, engine and fire in the world. | grep | Sections 4 and 5. |
| A10 | **Levels are all over the place**: music tracks differ by 15 dB, ambiences by 22 dB. Seren's music is 14.7 dB quieter than Verdance's; Meridian's and Seren's ambience sits near -53 dBFS, which is effectively silent. | measured | Loudness-normalise every file (section 5.8). |

Two music bugs that come from level code, not from sfx.gd:
- **Yard battle music never plays on Seren or Haven, nor dock music on Vesper, in a normal playthrough.** Kaldra, Seren and Haven share the flag `yard_alarm` (kaldra.gd:1305, seren.gd:1442, haven.gd:1230) and Oriel and Vesper share `dock_alarm` (oriel.gd:1373, vesper.gd:1155). `Game.flags` is only emptied by `new_game()`. The same is true of `yard_clear`, which decides whether the Seren and Haven garrisons spawn at all (seren.gd:943, haven.gd:738). Give each level its own flag names. The automatic combat layer in section 5.6 also hides the music half of this.
- **Loading a save in the middle of a yard fight gives calm music**, because the alarm flag is already saved; walking away from a live fight leaves battle music on for ever, because only killing the last enemy turns it off.

---
## 1. How Sfx works today

Autoload `Sfx="*res://autoload/sfx.gd"` (project.godot:14), `extends Node`, `process_mode = PROCESS_MODE_ALWAYS` (S:11), so sounds and music carry on under the pause menu.

### 1.1 Public interface
| Signature | Behaviour |
|---|---|
| `play(id: String, volume_db := 0.0, pitch := 1.0) -> void` (S:24) | Unknown id: returns silently. Takes the first of 12 players that is not playing; if none is free the sound is **lost**. `pitch_scale = pitch * randf_range(0.95, 1.05)`: every sound, including tuned chimes and melodies, is detuned by up to +/-0.9 semitone. |
| `play_at(id: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void` (S:35) | `d` = distance from the **camera** (4.4 m behind Jax, 2.4 m aiming). `d > 60`: silent. Otherwise `play(id, volume_db - d*0.35, pitch)`: -1.5 dB at the camera arm, -7 at 20 m, -14 at 40 m, -21 at 60 m, then a hard cut. No camera: plays at full level. |
| `start_ambience(kind: String) -> void` (S:45) | Sets and restarts **both** ambience and music. Kinds: jungle, city, ice, desert, forge, tide, foundry, meridian, seren, haven, vesper, vesper_clear, space. Anything else, including `""`: stops both dead, no fade. |
| `set_music(kind: String) -> void` (S:116) | Music only. Kinds: explore, city, ice, desert, forge, tide, finale, foundry, titan, meridian, executor, seren, liquidator, haven, receiver, home, vesper, thunderhead, battle. Unknown or `""`: stops. **`jungle`, `space` and `vesper_clear` are not accepted here and would stop the music.** Asking for the track already playing does nothing. Always starts from the top, no crossfade. |

Public variables `sounds`, `players`, `ambience`, `music` are not touched from anywhere else (checked), so they are free to change. Private: `_lazy`, `_build`, `_wav`, `_loop`, `_sq`, `_env`, `_arp`, and one `_xxx_sample` function per track.

### 1.2 Players, buses, mixing
- 12 `AudioStreamPlayer` for effects, 1 for ambience (-14 dB), 1 for music (-20 dB). All non-positional, all on **Master**. There is no bus layout, no effect, no limiter, no ducking and no reverb anywhere in the project.
- One setting, `Game.master_volume` (0 to 1, default 0.8 = -1.9 dB), applied to bus 0 (game.gd:411). The settings slider calls it live (menus.gd:195).
- Full level is reachable: `explode` peaks at 0.75 and bosses play it at 0 to +3 dB while up to 11 other voices run, so big moments clip hard on Master.

### 1.3 Sample generation
- 22,050 Hz, 16-bit mono (S:4, S:758). Nothing above 11 kHz, so no air in cymbals, sparks or glass. Square waves (`_sq`, S:746) are not band-limited and alias.
- `_wav(length, gen)` calls a GDScript lambda once per sample and packs one 16-bit value at a time. `_loop` is the same with LOOP_FORWARD over the whole buffer.
- **Start-up, main thread, before the menu appears**: 22 one-shots (11.0 s of audio) + amb_jungle 8 s + amb_space 6 s + music_explore 16 s = 41 s of audio = **904,000 lambda calls**. In CPython on this machine the same maths took about 0.75 s. GDScript time was not measured; expect the same order, more on a slow PC.
- **Lazy, main thread, on first use**: 27 longer loops through `_lazy` (S:127). A level start needs one 8 s and one 16 s loop; a boss needs 16 s more at the moment the fight starts; `music_battle` (8 s) is made when the first yard alarm goes off.
- Kept for the whole session: 44 kB per second of audio, 0.7 MB per 16 s track.
- The filter memories are shared (`_hum` by foundry, meridian and seren), harmless but it means loops never start from silence.
- Random numbers come from the global `randf()`, so every run of the game produces slightly different sounds and there is nothing to review or tune by ear offline.

---
## 2. Ambience and music as they are now

Level = RMS of the file in dBFS (measured), then what reaches Master after the player's fixed volume. For scale, a blaster shot arrives at -20 dBFS.

### 2.1 Ambience (player at -14 dB)
| Id | Used by | Length | Content | RMS / after | Verdict |
|---|---|---|---|---|---|
| amb_jungle S:653 | menu, Verdance, Haven | 8 s | low-passed noise, 7 chirps at fixed times, 4.2 kHz buzz at 13 Hz | -23.8 / -38 | Best idea of the set, but the same 7 chirps return every 8 s: about 450 times an hour. The buzz is a pure tone and will feel like tinnitus on headphones. |
| amb_city S:161 | Halcyon | 8 s | twice-filtered noise, 98 Hz hum, 5 pings | -21 / -35 | 89% of energy under 150 Hz: a rumble on speakers, nothing on a laptop. No city in it. Loop seam jumps 0.10 (audible tick). |
| amb_ice S:193 | Tessaly | 8 s | wind + whistle + 73 Hz drone | -18 / -32 | Whistle meant to drift 540 to 700 Hz really swings 326 to 1123 Hz (bug A3). |
| amb_desert S:222 | Solenne | 8 s | wind, sand hiss, two "hawk" slides | -22 / -36 | Hawk cry is a sine slide at identical times. Seam 0.08. |
| amb_forge S:261 | Embrys | 8 s | sub rumble, single-sample crackles, 3 blobs | -27 / -41 | 97% under 150 Hz. Crackles are one-sample clicks and read as faults. |
| amb_tide S:305 | Oriel | 8 s | two swells of filtered noise, 4 pings | -21 / -35 | The most convincing one: real spectrum (centroid 1.1 kHz). |
| amb_foundry S:366 | Kaldra | 8 s | 41 + 61.5 Hz hum, 4 knocks | -31 / -45 | Mostly inaudible on normal speakers. |
| amb_meridian S:418 | Meridian | 8 s | faint wind, 5 chimes, 4.4 kHz "cricket" every 0.9 s | -40 / -54 | Effectively silent. 0.9 s does not fit 8 s, so the cricket stumbles. |
| amb_seren S:476 | Seren, Vesper after the storm | 8 s | wind, hiss, 5 bell tones | -39 / -53 | Effectively silent. |
| amb_vesper S:683 | Vesper | 8 s | rain, gale, two noise rolls | -30 / -44 | Rain is near-white hiss, thunder is noise with a 3 Hz tremble. Too quiet for a 300-year storm. |
| amb_space S:649 | flight | 6 s | 55 + 82.5 Hz sines, hiss | -18 / -32 | A mains hum. |

### 2.2 Music (player at -20 dB)
All are sine or square additive patches, mono, with instant attacks, so nearly every new note clicks. "Wraps" = whether the loop length is a whole number of bars.

| Track (set_music kind) | Written tempo | Key and harmony | Instruments | Loop / wraps | RMS / after | Verdict |
|---|---|---|---|---|---|---|
| music_explore (explore; jungle, space) S:665 | 60 bpm feel, 4 s chords | A, F, G, E majors | sine pad, 16th sine arp | 16 s / yes | -17 / -37 | Pleasant doorbell. No tune, no bass, no rhythm. The loudest explore track, and it plays on the title screen, so it is the game's first impression. |
| music_city (city) S:174 | 120 | D: Dmaj7, Em, Cmaj7, D | sine pad, sine pluck | 16 s / yes | -20 / -40 | Nice chords, a loose 3-in-4 pluck pattern, no melody, no city. |
| music_ice (ice) S:203 | about 80 | C minor | sine pad, 2-partial bell | 16 s / yes | -23 / -43 | The best fit to its place. Thin. |
| music_desert (desert) S:236 | 120 | A Phrygian dominant drone | "oud" (3 sines), noise tek, sine doum | 16 s / yes | -22 / -42 | The only track with a real 16 s melody and drum pattern. A little on the nose; instruments are toy-like. |
| music_forge (forge) S:277 | 120 | D: roots D D F G D D A G | sine riff, anvil (2 sines), kick | 16 s / yes | -25 / -45 | The tune stays in D major while the bass moves to F: F sharp against F natural. |
| music_tide (tide) S:317 | 90 | G: roots G A C B flat, major on each | pad, 8-note arp, bell | 16 s / yes | -30 / -50 | **Wrong notes.** S:330 adds 6 semitones to the fifth (meant to give a Lydian 4th) and lands 13 semitones up: a flat ninth against every chord, twice per arpeggio. The melody's F sharp and B also fight the B flat chord. |
| music_foundry (foundry) S:377 | 100 | D Dorian: D D G E | harmonic pad, anvil ostinato, kick | 16 s / **no (6.67 bars)** | -29 / -49 | The bar is coded as 4 s but a bar at 100 bpm is 2.4 s, so harmony, ostinato and kick never line up. |
| music_meridian (meridian) S:431 | 84 | E: E G D E, major pentatonic | fifths pad, pluck, drum | 16 s / **no (5.6)** | -30 / -50 | Melody runs at 120, drum at 84: two songs at once. |
| music_seren (seren) S:487 | 96 | G Lydian: G A F G | pad with a constant tritone, music box | 16 s / **no (6.4)** | -32 / -52 | Root, fifth and sharp fourth all held together: sour rather than dreamy. Nearly silent. |
| music_haven (haven) S:531 | 100 | G C Am D | pad, square-tinged pluck, hat, kick | 16 s / **no (6.67)** | -26 / -46 | Major pentatonic from A over an A minor chord puts C sharp on C natural. The comment says it is the jungle theme come home; it shares no notes with music_explore. |
| music_home (home) S:583 | 72 | G: G Em C D G G | pad, bell, bass | 24 s / **no (7.2)** | -25 / -45 | The ending of the series. Chords last 20 s, the file 24 s. |
| music_vesper (vesper) S:697 | 112 | D minor: D C B flat C | sine ostinato, lead, toms | 16 s / **no (7.47)** | -22 / -42 | Best groove idea; the lead holds one note per bar. |
| music_battle (battle) S:603 | 140 | A minor: A A F G | square bass, kick, sine stabs | **8 s / no (4.67)** | -17 / -37 | Used for **every yard fight, every flight and 5 of 11 bosses**, with a stumble every 8 seconds. Highest-priority replacement. |
| music_finale (finale) S:339 | 150 | A minor: A C G D C# A | pulse bass, fifths "choir", drums | 16 s / yes | -23 / -43 | Good plan, ruined by A2: the choir wails like a siren by the end of each loop. |
| music_titan (titan) S:397 | 120 | G minor: G B flat A G C B | drone with beating, riff, half-time drums | 16 s / yes | -23 / -43 | Works as a sketch. 91% of energy under 150 Hz. |
| music_executor (executor) S:451 | 128 | A: A A C G# | square bass, sine "brass", hats | 16 s / **no** | -23 / -43 | Clear character (cold march). Chiptune sound. |
| music_liquidator (liquidator) S:508 | 132 | G: G G B A | square bass, stabs, thin "choir" | 16 s / **no** | -18 / -38 | Loudest boss track; seam jumps 0.26, a clear thump. |
| music_receiver (receiver) S:557 | 120 | A A G# B | square pulses, clock tick, kick | 16 s / yes | -19 / -39 | Strong idea (a clock). 97% of energy under 150 Hz. |
| music_thunderhead (thunderhead) S:719 | 140 | A A G B flat | square bass, detuning buzz, zaps, drums | 16 s / **no** | -22 / -42 | Broken by A2. |

Common faults: no bass register that survives small speakers, no stereo, no space, no dynamics, no phrase longer than a few seconds, no theme for the hero, and no relation between any two tracks. Bosses with phases (all 11) never change music.

### 2.3 Where music changes today
- Level start: `start_ambience(kind)` in each `_ready` (jungle.gd:54, halcyon.gd:71, tessaly.gd:65, solenne.gd:72, embrys.gd:76, oriel.gd:118, kaldra.gd:126, meridian.gd:78, seren.gd:113, haven.gd:84, vesper.gd:93). Leaving: `start_ambience("")`, 37 places, always a hard cut.
- Flight: `start_ambience("space")` then `set_music("battle")` on the next line (flight.gd:70-71), `set_music("")` on arrival (713).
- Boss start: jungle.gd:963, halcyon.gd:1024, tessaly.gd:1405, solenne.gd:1358, embrys.gd:1434 (all `battle`); oriel.gd:1495 `finale`; kaldra.gd:1411 `titan`; meridian.gd:1312 `executor`; seren.gd:1567 `liquidator`; haven.gd:1353 `receiver`; vesper.gd:1286 `thunderhead`.
- Yard or wave fights with battle music: tessaly.gd:1304, solenne.gd:1274, embrys.gd:1330, oriel.gd:1376, kaldra.gd:1310, meridian.gd:1230, seren.gd:1445, haven.gd:1233, vesper.gd:1158, halcyon.gd:1253 (Gauntlet).
- Verdance (Episode 1) and the Halcyon depot assault have enemies all over and never leave the calm track.
- On death the music only resets if a boss was alive.

---
## 3. Every one-shot sound today

Sites = call sites with that literal id (ternaries counted once per id). Judgements from the maths and the measured spectrum. All are built in `_build()` S:625-650.

| Id | Synthesis | Len | Sites | Used for | Probably sounds like, and what is wrong |
|---|---|---|---|---|---|
| blaster | square, meant 900 to 300 Hz | 0.16 | 17 | Jax's blaster, scattergun, prism shot, frost lance, ship guns, every enemy and boss gun, lava spit, lobs | 8-bit "pew" whose end bends back up (A3). No click, no weight, no tail. At pitch 0.35 it is a rude buzz. |
| phaser | 1400 Hz sine, 60 Hz FM | 0.12 | 11 | phaser beam (every 0.1 s), prism charge hum (every 0.14 s), arc caster, grav throw, ascendant and warden volleys, titan beam, enemy ship bolts | A cheap ringtone. Used as a loop by retriggering, so the beam is a 10 Hz stutter. |
| crossbow | noise snap + 180 Hz sine | 0.22 | 5 | Thornbow, disc throw, seeker launch, mortar, grenades | One of the better ones; peaks at 0.85, far above its neighbours. No string, no travel, no thud. |
| hammer | white noise fade | 0.20 | 3 | swing, enemy claw, duneborer bite | Hiss. No pitch movement, so no sense of a swing. |
| hit | 220 Hz square + noise | 0.10 | 12 | every bullet hit on every enemy and boss | Radio click. No difference between metal, stone, fur, crystal or a crit. |
| clang | sines 523/1310/2093 | 0.35 | 34 | hammer hits, armour pings, shield rips, plate drops, doors, cage, pump, drones | A dinner bell. Linear fade, no strike noise; at pitch 0.45 a doorbell. |
| explode | white noise, 40 Hz tremble | 0.90 | 54 | all explosions, slams, stomps, phase changes, thunder, stone doors | Hiss. 1.6% of its energy is below 200 Hz. |
| hurt | square, meant 300 to 120 | 0.25 | 20 | Jax hurt, death, ship damage, lava, beasts beaten, race lost | A quiz-show wrong answer. The hero, a lava lizard and a spaceship all make the same noise. |
| jump | sine, really 250 to 950 | 0.18 | 2 | jump | Slide whistle. |
| boost | white noise | 0.30 | 17 | double jump, dash, glider, jump pads, boss dashes, gust, missiles, Pip leaving, tether | Hiss again; dash, jets and wind are identical. |
| pickup | sine 880 then 1320 | 0.25 | 36 | health, bolts, items, quest items, rest, new weapon, race ring, disc catch, tether latch | Supermarket scanner. Getting a new gun sounds like a health orb. |
| coin | square 1600 then 2100 | 0.18 | 2 | credits, shop buy | Fine as a retro coin, but same pitch for each coin in a burst. |
| ui | 1 kHz sine | 0.06 | 12 | menus, choices, weapon switch, denied, out of ammo, prism ready | Test tone. "No", "yes" and "ready" differ only by pitch. |
| talk | 520 Hz square | 0.04 | 2 | once per dialogue line, once per Pip bark | One tick for a whole sentence. |
| objective | 660 + 990 Hz | 0.40 | 24 | quest step, counters, switches | Microwave bell. Often doubled: level code plays it and `advance_quest`/`add_quest_counter` (game.gd:231, 244) play it again in the same frame. |
| quest | C E G arp | 0.60 | 1 | new mission | Notes switch with a phase jump of 0.34 (measured): a click on each note. |
| complete | C E G C | 0.90 | 3 | mission complete, Gauntlet won, gate open | Same. Mission complete also triggers objective, levelup and quest on top of itself in one frame. |
| levelup | G C E G C | 1.00 | 6 | level up, big puzzle solved, race won | Same. |
| shield | 300 Hz sine, 25 Hz FM | 0.30 | 45 | blocked shots, shields up and down, gates, seals, trooper recall, hacked tower, arc tail | A wobble. Blocked, broken, raised and "gate opened" cannot be told apart, which hides key combat information. |
| crystal | 880 + 1318 + 1760, linear fade | 1.20 | 36 | all Builder machinery, freeze, disc hits, shard pickups, tether, shield shatter | A plain chord, not glass: partials are harmonic and all fade together. |
| alarm | square 440/330 at 5 Hz | 0.80 | 28 | every boss wake-up, every attack tell, overheating, beasts growling | A bedside clock. An ice beast and a war machine warn you with the same clock. Peak 0.15, so tells are among the quietest sounds in a fight. |
| engine | noise + 55 Hz | 2.50 | 31 | ship launch, boss wake-ups, roars, lift, stone doors, rockets, grav well | Vacuum cleaner. As a roar at pitch 0.35 it lasts 7 s and holds a voice throughout. |

Timing faults for whoever edits these places:
- titan.gd:479-480 plays on every frame where `int(_state_t*10) % 3 == 0`: about 6 copies in a row at 60 fps, 3 times a second. Convert to a loop.
- thunderhead.gd:299-301 fires on every frame of a 0.05 s window (about 3 copies).
- `FX.explosion` (fx.gd:123) already plays `explode`; many callers play another next to it (flight.gd:565 and 579, boss `_fall` code, `_expose` code).
- Flight: the camera trails about 21 m behind the ship at cruise (10.5 m offset plus lerp lag 62/6), and the gunship holds at 62 m ahead. Its turrets are therefore about 70 m from the camera, beyond the 60 m cut: **turret and gunship explosions are never heard** (calculated from flight.gd:15, 632, 858-861).

---
## 4. What is missing

| Area | Today | Hook for the new sound |
|---|---|---|
| Footsteps | none | HR:236 `_phase`: play when it crosses 0.0 and 0.5 (`old` vs `new` value). NPCs and troopers: humanoid.gd:189 `_phase`, step at each multiple of PI. |
| Landing | visual squash only | HR:230-234 (`_last_air > 0.3`). Grade by fall speed. |
| Cloth, gear, backpack rattle | none | with footsteps at 25% volume; on dash, jump, landing |
| Skid, wall bump, ledge | none | P:417-427 |
| Swimming | none | P:315 `swimming`: enter splash, stroke every 0.7 s while moving, exit drip |
| Glider in flight | one hiss | P:388-395 loop with speed; wing flap on open and close; updraft roar when `in_updraft` |
| Jet boots | one hiss | with `set_boot_glow(true)` |
| Weapon tails and reload | none | baked in the samples; crossbow re-cock at 0.35 s, scattergun pump at 0.34 s, phaser and prism as true loops, seeker lock beeps |
| Impacts per material | one `hit` | projectile.gd:122 `_finish(pos, collider)`: surface of `collider`; E:1034 by enemy type; crit and weak-point variants |
| Near-miss whizz | none | projectile.gd:105, enemy team, closest approach < 1.2 m |
| Enemy voices | none | wake (E:727-729 `active = true`), idle chatter, wind-up, hurt, death, per type |
| Enemy movement | none | hornet rotor loop, bruiser and golem steps from E:944 `step`, borer rumble while `burrowed` (E:576), beast gallop in `charge` |
| Enemy tells with no sound | hornet shot, trooper burst (E:358), scrapper claw, magmite lob, lien tower | same place as the visual tell |
| Boss movement | none | walker feet, hover drones, servo turns, hammer lift, chain rattles |
| UI | click only | hover/focus (`focus_entered`, `mouse_entered`), back, slider tick, tab change, map open, error, save confirm, notification in and out (hud.gd:158), subtitle radio open |
| Dialogue voices | one tick per line | section 5.7 |
| Stingers | four short beeps | area title (`hud.show_area`, hud.gd:181), new weapon, boss defeated, death, puzzle solved, level up |
| Boss music phases | none | section 5.6 |
| Combat intensity | hand-placed `battle` | section 5.6 |
| Positional world sound | none | emitter table in section 5.5 |
| Reverb | none | rooms in section 5.4 |
| Pause | nothing changes | low-pass music and hush the world |
| Low health | red vignette (hud.gd:205-208) | heartbeat, music filtered |
| Pip | leave and finish beeps | wing flutter loop (very quiet), mood chirps before each bark, hacking chatter while `_beam.visible` |

---
## 5. Redesign: the playback side

### 5.1 Buses
Build them in code at the top of `Sfx._ready()` (no .tres to keep in step; `AudioServer.add_bus(-1)`, `set_bus_name`, `set_bus_send`). Keep the indexes in this order: a sidechain source should have a higher index than the bus it ducks, because buses are mixed from last to first (check).

| Idx | Bus | Sends to | Level | Effects |
|---|---|---|---|---|
| 0 | Master | - | `Game.master_volume` as now | HardLimiter, ceiling -1 dB |
| 1 | Music | Master | -10 dB (files at -18 LUFS) | LowPassFilter (20 kHz normally; 900 Hz paused, 1800 Hz at low health), Compressor sidechained to Voice (-4 dB) |
| 2 | Ambience | Master | -12 dB | LowPassFilter (paused, underwater, indoors) |
| 3 | World | Master | 0 | Reverb "room" (wet set by zone), LowPassFilter |
| 4 | Enemies | World | 0 | Compressor, light, so ten enemies do not swamp one |
| 5 | Weapons | World | -1 | Compressor 3:1 with 8 ms attack: keeps clicks, evens rapid fire |
| 6 | Player | World | 0 | none |
| 7 | Impacts | World | 0 | none |
| 8 | Stinger | Master | -4 | none |
| 9 | UI | Master | -6 | none (never through room or pause filters) |
| 10 | Voice | Master | -3 | HighPassFilter 120 Hz |

Settings to add beside Volume (menus.gd:195 and `Game`): Music, Effects (World), Voices. Default 1.0 each. Save under `[audio]` in settings.cfg.

Ducking rules (scripted with a tween on the Music bus, plus the sidechain above): stinger -8 dB for its length; boss phase change -10 dB for 1.2 s; weak point opens -8 dB for 0.6 s; explosion within 12 m -3 dB for 0.25 s; dialogue open -5 dB and World -6 dB.

### 5.2 Files and bank
```
tools/audio/synth.py        building blocks (start from notes/audio_synth.py)
tools/audio/build_sfx.py    one function per id; writes wav, 44.1 kHz mono 16 bit; writes bank.gd
tools/audio/build_music.py  one function per track; writes ogg stems; writes tracks.gd
assets/audio/sfx/<id>_<n>.wav        n = 1..count
assets/audio/loops/<id>.ogg          mono, positional or held loops
assets/audio/amb/<id>.ogg            stereo beds
assets/audio/music/<track>_<stem>.ogg
assets/audio/bank.gd                 generated: const BANK := {...}
```
- Use a generated manifest. Do not list folders at run time: in an exported game the original files are not where DirAccess expects them (check `ResourceLoader.list_directory` if you want to).
- Short sounds as WAV (no decode delay, tiny when imported with QOA compression), anything held or longer than 3 s as ogg. Set `stream.loop = true` in code on load for loops, so nothing depends on .import settings.
- After adding files run the Godot import once before any headless test or export, or `load()` fails.
- `export_filter="all_resources"` already packs them. README says "Sounds come from autoload/sfx.gd": update it.

Bank entry: `"wpn_blaster": {"n": 5, "bus": "Weapons", "vol": -6.0, "pj": 0.05, "vj": 1.5, "gap": 0.03, "cap": 5, "pri": 2, "ref": 9.0, "max": 90.0}`
(`pj` pitch jitter as a fraction, `vj` volume jitter in dB, `gap` minimum seconds between two starts, `cap` maximum at once, `pri` 0 low to 3 never stolen, `ref` = `unit_size`, `max` = `max_distance`. `pj` is 0 for anything musical.)

### 5.3 The code (same interface; not run, treat as a draft)
```gdscript
extends Node
const BANK: Dictionary = preload("res://assets/audio/bank.gd").BANK
const TRACKS: Dictionary = preload("res://assets/audio/tracks.gd").TRACKS
const LEGACY := {}          # section 5.9, only while old ids remain
var _flat: Array[AudioStreamPlayer] = []       # 16: player, UI, stingers
var _space: Array[AudioStreamPlayer3D] = []    # 32: everything with a place
var _streams := {}          # id -> Array[AudioStream]
var _bag := {}              # id -> shuffled indexes still to play
var _last := {}             # id -> msec of last start
var _voices := []           # {p, id, pri, t}

func play(id: String, volume_db := 0.0, pitch := 1.0) -> void:
	_start(id, null, volume_db, pitch)

func play_at(id: String, pos: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	_start(id, pos, volume_db, pitch)

func _start(id: String, pos: Variant, volume_db: float, pitch: float) -> Node:
	var r := _resolve(id, pitch)                # legacy id + pitch -> new id, pitch, gain
	id = r[0]; pitch = r[1]; volume_db += r[2]
	var c: Dictionary = BANK.get(id, {})
	if c.is_empty():
		_warn_once(id)
		return null
	var now := Time.get_ticks_msec()
	if now - int(_last.get(id, -9999)) < int(c["gap"] * 1000.0) or _count(id) >= c["cap"]:
		return null
	var cam := get_viewport().get_camera_3d()
	if pos != null and (cam == null or cam.global_position.distance_to(pos) > c["max"]):
		if cam != null: return null
		pos = null
	var p = _voice(pos != null, c["pri"])       # free one, else the oldest voice with pri <= this one
	if p == null: return null
	_last[id] = now
	p.stream = _next(id)                        # shuffle bag: every take once before any repeats
	p.bus = c["bus"]
	p.volume_db = volume_db + c["vol"] + randf_range(-c["vj"], c["vj"])
	p.pitch_scale = maxf(0.05, pitch * (1.0 + randf_range(-c["pj"], c["pj"])))
	if pos != null:
		p.unit_size = c["ref"]; p.max_distance = c["max"]; p.global_position = pos
	p.play()
	return p
```
Added calls (all optional for old code): `loop_start(id, node, volume_db, pitch) -> int` / `loop_set(handle, volume_db, pitch)` / `loop_stop(handle, fade)`; `step(surface, speed)`; `impact(surface, pos, weight)`; `stinger(id)`; `voice(speaker)`; `room(name)`; `duck(db, seconds)`; `coin()`; `emitter(id, parent, pos)`; `music_state(name)`.

`loop_start` must follow its node and stop if the node is freed: check `is_instance_valid` each frame, or parent the player to the node. The level is freed on scene change, but Sfx is not, so also stop every loop on `get_tree().node_removed` of the current scene or in `start_ambience("")`.

### 5.4 Space
- 3D players: `attenuation_model` inverse distance, `unit_size` 6 (small), 10 (guns), 18 (explosions), 30 (boss, ship); `max_db` 3. `panning_strength` 0.8. `attenuation_filter_cutoff_hz` 4500 and `attenuation_filter_db` -18: Godot then darkens a sound with distance for free. With `unit_size` 10 the level at 40 m is -12 dB, close to the old -14, so existing `volume_db` values still make sense.
- Far versions: explosions and thunder get a separate `_far` file (low rumble, 0.1 to 0.3 s late) beyond 45 m instead of a quiet near version.
- Listener: today the camera. Add an `AudioListener3D` to the player at 60% of the way from camera to Jax's head, with the camera's rotation, so left and right match the screen but Jax's own surroundings are loudest. Not in flight.
- Occlusion (cheap): for sounds with `ref >= 10`, one ray from camera to source on mask 1; if blocked, -5 dB and cutoff 1500 Hz. At most 6 rays per frame.
- Rooms: one `AudioEffectReverb` on World, tweened over 0.5 s by `Sfx.room(name)`:

| Room | room_size | damping | wet | Where |
|---|---|---|---|---|
| open (default) | 0.3 | 0.7 | 0.04 | fields, sea, desert |
| forest | 0.4 | 0.8 | 0.07 | Verdance, Haven |
| canyon | 0.75 | 0.4 | 0.14 | Solenne gorge, Kaldra Scarp, Vesper mesas, Eye |
| street | 0.45 | 0.5 | 0.10 | Mossgate, Anvilhome, Promenade |
| metal hall | 0.6 | 0.25 | 0.18 | Halcyon depot, refinery |
| vault | 0.95 | 0.2 | 0.32 | Tessaly vault (x > 450), Archive, Great Forge |
| caldera | 0.8 | 0.6 | 0.16 | Embrys caldera |
| void | 0.0 | 1.0 | 0.0 | flight (dry reads as cockpit) |

Set it from the levels' existing trigger lists (`[centre, radius, callable]`), or give Sfx a per-level list `[Vector2 centre, radius, room]` checked every 0.25 s.

### 5.5 Positional ambience
`Sfx.emitter(id, parent, pos)` = a looping AudioStreamPlayer3D on bus Ambience, started at a random offset, paused beyond its range. Birds and creatures are not loops: a "flock" emitter plays a random one-shot every 4 to 14 s at a random point 12 to 35 m from Jax, so nothing repeats on a timer.

| Level | Bed (stereo, 60 s, 2 per level crossfaded) | Emitters (id @ place from code) | Random one-shots |
|---|---|---|---|
| Verdance | jungle_day | river @ points along `Terrain.river_z(x)` each 25 m; `fire_small`; `mach_radio_hum` @ comms tower beacon; ship idle @ `Terrain.SHIP` | 6 bird types, frog chorus near water, insect swells, distant tree fall |
| Halcyon | sky_city | `crowd_murmur` and `market` @ prom (0,30); `reactor_hum` @ (88,-104); `gen_hum` @ depot generators until destroyed; `archive_hum` @ (-88,-34); `flag_flap`, `wind_edge` at mesa rims; `jumppad_hum` @ `Skyport.JUMP_PADS` | tram bells, hover traffic pass-bys, gulls, dock horns, tannoy "bing" |
| Tessaly | snow_wind | `steam_vent` @ `Glacier.VALVES` once lit; `drill_loop` @ DIG (20,-94) until `drill_off`; `ice_creak` @ LAKE; `aurora_shimmer` very quiet; `vault_hum` @ (600,0,0) | ice cracks, distant rimeback calls, husky-like yips at the station |
| Solenne | desert_wind | `windpump` @ `Dunes.PUMPS` (squeaky until repaired, then smooth); `jammer_buzz` @ JAMMERS; `oasis_water` @ (32,58); `bell_town` on arrival; `sun_engine_song` @ ENGINE after it lights (the story says it "used to hum at dawn") | hawk (5 takes), sand slides, market calls |
| Embrys | ash_wind | `lava_flow` along `Ashlands.river_z` (stops when crusted, replaced by `crust_tick`); `magma_vent` @ `vent_spot(i)`; `refinery` @ (58,-58); `forge_fire` @ town | lava bubbles, rock falls, hammering in town |
| Oriel | lagoon | `surf` along the shores; `rift_wind` along `rift_z`; `beacon_hum` once lit; `hardlight_hum` on the causeway | gull-like birds, whale-like Colossus breath every 60 to 120 s until awake |
| Kaldra | foundry_low | `harvester` @ HARVESTERS; `anchor_hum` @ ANCHORS once lit; `brazier` round the forge floor; `titan_breath` @ FORGE behind the gate | distant hammer, falling scrap, chain creaks |
| Meridian | dusk_wind day / night pair, blended by distance to `Twilight.ridge_z(x)` | `campfire` @ CAMP (-60,100); `waystone_hum`; `lantern_hum` @ (-64,-126); wind chimes on carts | crickets (night), larks (day), hound howls answering each other |
| Seren | garden_air | `waterfall_far` @ the 6 falls (seren.gd:345-349); `fountain` @ terrace (-48,118); `spire_song` @ each spire once woken: three notes a fifth apart, one per spire; `siphon_suck` @ clamps while attached | porcelain wind bells, petal flutter |
| Haven | river_valley | `waterfall_big` @ FALLS (-176,52); river; `workshop` @ DEPOT (-40,114); `tower_hum` @ TOWERS until hacked; evening: `party_crowd`, `lantern_crackle` | home birds (the Verdance set, calmer), a dog, children |
| Vesper | storm (rain + gale), `storm_clear` after | `updraft` on every node in group `updraft` while `active`; `mast_whistle` @ MAST; `tap_buzz` @ ANCHORS until shot; `airship_creak` @ DOCK | near and far thunder (`_storm`, vesper.gd:841-849), sail snaps |
| Flight | cockpit hum + `ship_engine_loop` (pitch from `_speed`, flight.gd:453) | raider engines on each `r["node"]`; rock whoosh when passing within 6 m; gunship drone | radio static between lines |

### 5.6 Music that moves
**Player.** Two "decks", each an `AudioStreamPlayer` with an `AudioStreamSynchronized` stream (Godot 4.3+) whose sub-streams are the stems of one track. All stems of a track have exactly the same number of samples, so they stay locked; volumes move with `set_sync_stream_volume(i, db)`, tweened every frame. Fallback if that misbehaves: one player per stem, all `play()`ed in the same frame. Changing track crossfades decks over 1.2 s (0.25 s for a boss start, masked by a hit).

**Keep the interface.** `set_music(kind)` and `start_ambience(kind)` accept every kind in section 1.1, plus `jungle`, `space` and `vesper_clear` as music aliases. `""` fades over 0.8 s instead of cutting. Unknown kinds: warn, keep playing.

**Stems for a planet track**: `base` (pads, melody, colour, always on), `pulse` (bass and light percussion: fades in when running for more than 4 s, near a quest marker, or on alert), `combat` (full drums, ostinato, brass).

**Automatic intensity, no level edits.** Every 0.25 s Sfx reads group `enemy`: `threat = sum of weights of enemies with active == true and not _dead within 45 m` (scrapper, hornet 1; trooper, aegis, bulwark, beasts 1.5; magmite, golem 2; bruiser or elite 4). 0: calm. 0 to 3: pulse. 3 or more, or hurt in the last 4 s: combat. Rise in 0.6 s, fall over 4 s after 5 s of quiet. `set_music("battle")` then means "hold combat at full until another set_music call"; it stays valid in all ten yard and arena places.

**Automatic boss music, no level edits.** All 11 bosses are in group `boss` and have `active`, `phase`, `_dead` (checked). When one has `active and not _dead`, the track comes from its class, whatever `set_music` asked for:
`Boss` excavator, `Korr` korr, `Warden` warden, `Juggernaut` juggernaut, `Magmaw` magmaw, `Ascendant` finale, `ForgeTitan` titan, `Executor` executor, `Liquidator` liquidator, `Receiver` receiver, `Thunderhead` thunderhead. (`node.get_script().get_global_name()`.)
Stems `p1` always, `p2` from `phase >= 2`, `p3` from `phase >= 3`; plus `open`, the hero's theme in full brass, heard only while the boss can be hurt: `exposed == true` on Ascendant, Titan, Executor, Liquidator, Receiver, Magmaw; `_stun > 0` on Boss and Korr; `phase >= 2` with `shield <= 0` on Warden and Juggernaut; `player_above()` on Thunderhead. That one stem does more for boss fights than anything else here: the player hears that now is the moment.
The Excavator has only phases 1 and 2: bring p3 in below 25% health.
On `_dead`: cut the music on the killing blow, 0.6 s of silence, `stg_boss_down`, then the planet track. The level's own `set_music(...)` at `_on_X_defeated` arrives 1 to 3 s later and must not restart anything already playing.

**Story moments**: `start_ambience("vesper_clear")`, the party (`home`), Seren's Heartseed, the Titan and Cradle speeches: give each a `set_music` cue (section 7.4).

**Pause**: Music low-pass to 900 Hz and -4 dB, World and Ambience muted, UI normal.

### 5.7 Voices
Short syllables, one per 2 to 3 characters while `_typing` is true (dialogue_ui.gd:112-124; the text runs at 0.018 s per character, so a blip every 0.05 to 0.07 s; skip spaces, longer gap at commas and stops, last one bends up on "?" and down on "."). Barks (hud.gd:173) use the same voice for at most 1.2 s. 8 syllables per set, `pj` 0.04.

| Set | Made from | Speakers (pitch) |
|---|---|---|
| frog | formant vowels with a croak (30 Hz growl) and bubbly pitch hops | Jax 1.0, Rina 1.25 |
| pip | FM chirps, 3-note gestures, servo ticks | Pip 1.0 |
| low | formants at 110 Hz | Otto 0.85, Kasimir 0.85 (slow), Korr 0.9 with a slight radio band-pass, Harbourmaster Rook (Halcyon) 0.9, Pell the postmaster 1.1, Matteo 1.1 |
| mid | formants at 170 Hz | Oona 0.95, Hollis 0.9 (old), Dez, Kito, Dex, Mags, Brekke, Juno, Bex, Tamsin, Saar, Marisol 1.0; Elder Sefa Tull and Oduya 0.85 (old, slow); crowd: random 0.8 to 1.2 seeded by name |
| high | formants at 220 Hz | Ilsa 0.95, Rook the disc-wright (Meridian) 0.95, Vexa 1.05, Tove 1.1 (fast), Zara 1.1, Wren (Vesper) 1.2, Neeko 1.3 (she is 13) |
| suit | mid through a small speaker, clipped consonants | Vance 1.0, Crane 1.2 (very even, no pitch movement) |
| pirate | mid with rasp | Vex |
| porcelain | formants + glass ring | Keepers: Lio, Aster, Quill, Bramble, Ash |
| machine | vocoder-like, monotone, polite | The Receiver, Krell PA, Excavator |
| giant | formants at 55 Hz, long reverb, one syllable per word | THE TITAN, THE CRADLE |
| choir | 12-voice pad chords, no blips: one swell per line | The Choir |
Names repeat across levels (Rook, Wren, Lio, Pell, Juno, Sefa are different people in different places, see people.md section on shared names), so key the table by level + speaker, with speaker alone as fallback. Any voice not listed: pick set and pitch from a hash of the name.
`Humanoid.talking` drives a finished talk clip and mouth shape on Jax's people but **nothing in the game ever sets it**; set it from the same code that starts the babble and the mouth will move with the voice.

### 5.8 Loudness targets
| Group | File level | At Master in play |
|---|---|---|
| Music full mix | -18 LUFS, peak below -1 dBFS; stems scaled by the full mix's gain, never one by one | -28 |
| Ambience bed | -26 LUFS | -38 |
| Guns, rapid | peak -3 dBFS, about -14 LUFS short-term | -20 |
| Explosions, boss hits | peak -1 | -12 |
| Attack tells | peak -3, **2 to 4 kHz content, always louder than music by 10 dB** | -16 |
| Steps | peak -12 | -34 walk, -29 sprint |
| UI | peak -9 | -22 |
Leave 6 dB of headroom before the limiter with four guns and an explosion.

### 5.9 Moving the 391 call sites
Appendix A gives the new id for every site. The new samples carry their own level, so when an id changes use `volume_db` 0 and `pitch` 1 **except** where the value moves: P:629 (charge), P:695 (charge), P:932 and P:975 (combo step), solenne.gd:1554 (rising rings), halcyon.gd:1127 (projector 1, 2, 3), chime_lock.gd:99 and ricochet_disc.gd:172 (tuned steps), juggernaut.gd:370.
Match by function name, not line number: other work will shift the lines.

Until a site is moved, route old id + pitch in `_resolve` (first match wins; the returned pitch is pulled toward 1: `pitch_out = pow(pitch / centre, 0.35)`), because the old pitch values exist to disguise one sound as another and would ruin a real recording:

| Old id | pitch < 0.45 | 0.45 to 0.75 | 0.75 to 1.15 | > 1.15 |
|---|---|---|---|---|
| explode | exp_boss_final | slam_heavy | exp_medium | exp_small |
| clang | clamp_tear | en_shield_rip | wpn_hammer_hit | imp_armour_ping |
| shield | mach_barrier_off | boss_shield_up | imp_shield | imp_shield |
| crystal | mag_wake_big | mag_wake | mag_wake | mag_chime |
| alarm | tell_growl | tell_slam | tell_charge | tell_sweep |
| engine | beast_roar_big | boss_wake_machine | ship_launch | mach_lift |
| blaster | en_magma_lob | boss_cannon | wpn_blaster | wpn_frost |
| phaser | wpn_grav_open | boss_shard_volley | wpn_phaser_tick | wpn_arc |
| boost | boss_gust | boss_charge_go | jax_double_jump | jax_dash |
| hurt | en_beast_yelp | stg_defeat | jax_hurt | en_beast_yelp |
| pickup | stg_rest | stg_rest | pick_item | pick_quest |
| ui | ui_denied | ui_denied | ui_click | wpn_prism_ready |

The other ids map one to one at any pitch: hit imp_robot, talk voice_babble, jump jax_jump, coin pick_coin, crossbow wpn_crossbow, hammer wpn_hammer_swing, objective stg_objective, quest stg_quest_new, complete stg_quest_done, levelup stg_levelup.

### 5.10 Which surface is under Jax
Nothing in the project marks materials. Cheapest reliable route:
1. `Sfx.surface_at(pos, body)`: if the body or a parent has meta `surface`, use it.
2. Else ask the level: a static `surface(x, z) -> String` next to each `height_at`. Rules that already exist in code: Verdance path distance < 3.5 dirt (terrain.gd:119), ruins within 40 stone (124), h < water + 0.6 sand, else grass. Halcyon metal, Promenade stone tiles. Tessaly snow, LAKE ice (glass), vault x > 450 stone. Solenne sand, town and ruins stone. Embrys ash (dirt), refinery metal. Oriel sand, Cradle stone. Kaldra dirt, platforms stone. Meridian grass and road stone. Seren grass, bridges stone. Haven as Verdance, river bridge stone. Vesper wet stone.
3. In `Build.solid_box` (build.gd:124) set meta from a `material -> surface` lookup, so planks, plates and crates come right without touching levels. `y < Terrain.water_level + 0.1` overrides everything with water.
Get the body from `player.get_last_slide_collision()` or a 1.2 m ray down, once per step only.

---
## 6. Making the files offline

### 6.1 What is on this machine
Python 3.13.18, numpy 2.5.3, ffmpeg 6.1.1 with libvorbis and libopus. scipy is not installed but `pip download scipy` works; nothing below needs it.

### 6.2 What was proved with the demo
`python3 audio_demo.py` rendered 34.3 s of music in 4 stems in about 20 s on one core. Pads were nearly half of that, and each chord is rendered again at every repeat; caching notes by (instrument, pitch, length) would remove most of it. Results: vorbis `-q:a 4` came out at 93 to 130 kbit/s per stereo stem and **decoded to exactly the same number of samples** (1,512,000), so stems stay locked and loops stay whole. String tuning error under 1 cent from 82 to 880 Hz. The musical result has not been heard by anyone: listen before scaling up.

### 6.3 Rules that make loops seamless
1. Length in samples = `round(bars * beats * 60 / bpm * 44100)`, the same for all stems.
2. Write notes into a circular buffer: whatever runs past the end is added at the start (`Loop.add`). Reverb and filters are applied circularly over the whole loop by FFT (`reverb`, `fft_eq`). Then there is no seam to hide.
3. Slow modulation must complete a whole number of cycles per loop (`tape(cycles=9)`).
4. Get every pitch from integrated phase (`cumsum(f)/SR`), never `sin(2*pi*f(t)*t)` (that is bugs A2 and A3).
5. Loudness is set on the mix of all stems, then the same gain is applied to each stem.
6. Seed the random generator per file so a rebuild is identical.

### 6.4 Instruments worth having (functions in audio_synth.py unless marked "to write")
| Need | Method | Settings that matter |
|---|---|---|
| Plucks: guitar, oud, harp, koto, bass | Karplus-Strong, one numpy block per period (`pluck`) | `bright` 0.3 nylon, 0.6 steel, 0.8 oud; `pos` 0.13 near bridge, 0.5 hollow; double each note 6 cents apart, 12 ms later, panned, for a 12-string; body = `fft_eq` bells at 110, 220, 400 Hz |
| Bells, chimes, music box, glass | FM, ratio 3.5 + 1.41 (`bell_note`) | index 1.4 falling in 0.5 s. Builder glass: ratios 2.0 and 5.4, slow 40 ms attack |
| Electric piano | FM ratio 1 plus a 14:1 tine (`epiano`) | tine index follows velocity; auto-pan at a rate that fits the loop |
| Pads, strings | detuned stack built from harmonics, so no aliasing (`saws`) | 5 to 7 voices, 8 to 14 cents, cutoff 900 to 2500 Hz. Opening filter: render dark and bright versions and crossfade |
| Brass | additive, upper harmonics rise with loudness, 35-cent scoop, late vibrato (`brass`) | `vel` 0.5 horn, 0.9 trumpet; 3 to 5 players, starts spread 0 to 25 ms |
| Flute, whistle, ney, ocarina | sine + weak 2nd and 3rd + tuned breath noise + chiff (`flute`) | ney: breath x3, slides of 80 cents; tin whistle: octave up, fast grace notes |
| Reed, duduk, clarinet | to write: odd harmonics `1/k`, bell filter at 1 kHz, amplitude-linked brightness | Embrys, Magmaw |
| Fiddle, cello | to write: `saws` with 1 voice, vibrato 5.5 Hz, body peaks at 280, 460, 700, 2400 Hz, bow noise, 40 ms attack | Vesper, Liquidator |
| Choir | to write: `saws` 12 voices, 15 cents, spectrum multiplied by vowel formants (ah 700/1220/2600, oh 450/800/2830, oo 325/700/2530 Hz) | the Builders |
| Organ | to write: additive drawbars 1/2, 1, 1.5, 2, 3, 4 with slow Leslie | the Ascendant |
| Accordion, harpsichord | to write: two reeds 8 cents apart; `pluck` with bright 0.95 plus an octave | Oriel, Crane |
| Struck metal, anvil, gong, glockenspiel | modal sum with separate decays (`modal`, `anvil`) | always add 2 ms of noise at the strike |
| Kick, snare, hats, taiko | `kick`, `snare`, `hat`, `taiko` | layer: click, body with pitch drop, noise tail, saturate |
| Hand drums | `modal` (doum 65 Hz, tek 380 + 820 Hz, noise 20 ms) | swing off-beats by 8 to 15 ms, vary every hit by 1 dB and 2% pitch |
| Room, plate, hall, canyon | convolution with synthetic impulses: early taps + noise whose highs die first (`impulse`, `reverb`) | T60 0.8 street, 1.6 forest, 2.4 hall, 4.5 vault, 6 choir; high-pass the wet signal at 180 Hz |
| Glue | `tape` saturation, `master` loudness and soft limiting | bass below 120 Hz in mono |
Human feel, for every track: +/-8 ms timing, +/-1.5 dB level, no two bars of percussion identical, melody 10 ms behind the beat, a fill every 8 bars, one instrument resting in each 8-bar section.

### 6.5 One-shot recipes
Every sound = click (0 to 5 ms) + body + tail, rendered 3 to 8 times with random detail. Working examples: `fx_blaster`, `fx_explosion(size)`, `fx_step(surface)`. Same building blocks for the rest:
- **Robot hit**: `modal` at 420, 1130, 2200 Hz, 40 ms, plus noise tick 3 ms; heavy robots x0.6 in pitch plus a 90 Hz thump.
- **Stone hit**: noise 200 to 2500 Hz, 25 ms, 110 Hz thump, 3 to 6 pebble ticks later.
- **Glass break**: 12 to 30 `bell_note`s at random 2 to 9 kHz over 0.5 s, dense first, plus a 1.5 kHz crack.
- **Shield block**: 700 Hz FM "bwong" 120 ms plus 3 kHz ping; **shield up**: reversed version into a hum; **shield down**: pitch falls an octave into glass break.
- **Beast**: harmonics on a 60 to 140 Hz pulse with 25 to 40 Hz growl modulation, through moving formants; add breath noise. Yelp = the same, pitch up 200 to 500 Hz in 80 ms.
- **Servo step** (walkers): 45 Hz thud, hiss of hydraulics 120 ms, metal creak (narrow noise sweeping 300 to 700 Hz).
- **Whoosh** (swing, dash, rocket pass): band noise, centre sweeping up then down, level a bell curve.
- **Jets, engines**: noise through a low-pass plus 6 harmonics of 48 to 110 Hz with slow random drift; loop circularly.
- **Fire, water, wind**: filtered noise plus many small events: crackles (single `modal` pops), bubbles (short rising sines 300 to 1200 Hz).

### 6.6 Budget
| | Seconds (all stems) | At about 110 kbit/s |
|---|---|---|
| 11 planets x 3 stems x 75 s | 2475 | 34 MB |
| 11 bosses x 4 stems x 48 s | 2112 | 29 MB |
| flight, title, home, party, credits, cues | 500 | 7 MB |
| ambience beds and loops | 1500 (many mono) | 13 MB |
| about 800 short files, 44.1 kHz mono WAV | 600 | 53 MB as WAV in source, about 11 MB in the build with QOA (check) |
The current exe is 99 MB, the Windows zip 43 MB. This adds roughly 95 MB to both, and the source zip grows by the WAVs unless they are left out and rebuilt from tools/audio. If that is too much: `-q:a 2` for beds, pulse and combat stems saves about a third; 48 s planet loops save another third.
Render time: about 5,000 stem-seconds at the demo's rate is 12 minutes on one core; allow three to four times that for fuller arrangements, less with a note cache.

---
## 7. The music plan

### 7.1 The courier's theme (the hero)
G major with a raised fourth in bar 2 (bright, a bit cheeky). 112 bpm. It opens with a **knock**: short-short-long on one note, a courier knocking at a door, then a leap up a sixth.

Beats | notes (`-1` = pickup before bar 1):
```
knock   D4 .25  D4 .25  D4 .5   (beats 3, 3.25, 3.5 of the bar before)
bar 1   B4 1.5  A4 .5  G4 1  D5 1          G
bar 2   E5 1.5  D5 .5  C#5 1  A4 1         A/G  (Lydian)
bar 3   B4 1.5  C5 .5  D5 1  G5 1          C (or Em)
bar 4   F#5 1   E5 .5  D5 1.5  + knock     D
```
As scale degrees: `5 5 5 | 3 2 1 5 | 6 5 #4 2 | 3 4 5 8 | 7 6 5`. This is exactly what audio_demo.py plays (MIDI 62 62 62, 71 69 67 74, 76 74 73 69, 71 72 74 79, 78 76 74).
B section (8 bars, new): the leap answered downward, over Em C G D, Em C Am D: `6 5 3 | 5 4 2 | 3 2 1 6, | 7, 1 2 | 6 5 3 | 8 7 5 | 6 5 4 2 | 5 (hold, knock)`.
Three fragments used everywhere:
- **Knock** (rhythm only): door puzzles, notifications, stingers, drum fills.
- **Leap** (5 up to 3): new weapon, level up, glider opening.
- **Summit** (5 8 7 6 5): victories, arrivals, the `open` stem of boss fights.

Where it returns: title (slow build to full statement) - Verdance (flute, fragments only: he has not earned it yet) - Halcyon (saxophone-like lead, swung) - flight (brass, minor sixth chord underneath) - each boss `open` stem - Haven (complete, guitar and whistle, for the first time in an explore track) - home (72 bpm, electric piano, major sevenths) - party (full village band) - Vesper (over the storm when gliding) - credits (everything).

### 7.2 Other motifs
| Motif | Notes | Used for |
|---|---|---|
| **The Builders** | stacked fifths, one more note per world: `D A` Tessaly, `D A E` Solenne, `+B` Oriel and Kaldra, `+F#` Meridian. On Seren the Choir sings all five, and they turn out to be the harmony of the courier's theme. The game already says so: "Builder chimes sing a fifth apart" (meridian.gd:1174). Tune chime_lock's three chimes, beacons, wells, spires and anchors to these notes and set `pj` 0 | glass bells, then voices |
| **Krell / the Board** | `1 1 b2 1` in a rubber-stamp rhythm (long, long, short-short, long), low brass or bassoon, ending with a typewriter "ding" | enemy bases, yards, Krell machines |
| Vance | the stamp as a smug tango in 4/4, muted trumpet | Solenne, Oriel |
| Crane | the stamp on harpsichord, perfectly even, never louder or softer | Kaldra, Meridian, Seren |
| Korr | rising minor `1 b3 4 5`, snare; becomes `1 3 4 5` in major once he changes sides (Embrys on) | |
| Pip | three quick chirps `5 1 3` | after his jokes, uplink success |
| Vex | a sea-shanty turn `5 6 5 3 1` in D Dorian | Vesper |

### 7.3 Planets (existing `set_music` ids kept)
Form for all: A (8 bars, theme), A' (new colour), B (8 bars, other chords), C (thin, breathing space). Stems: base / pulse / combat.

| Id | World | Tempo, bars, length | Key | Base | Pulse | Combat | Tune |
|---|---|---|---|---|---|---|---|
| explore | Verdance jungle | 104, 32 bars, 73.8 s | G Lydian | wooden flute, marimba, soft strings, plucked guitar | shaker, upright-style bass, log drum | taiko and tom groove, low strings ostinato, horns | the Leap, asked by flute, answered by marimba; never the whole theme |
| city | Halcyon | 96 swung, 32, 80 s | B flat major, sevenths | electric piano, vibes, muted lead | round bass, brushed kit, finger clicks | drums open up, brass stabs, clavinet | courier theme as a walking tune; the Archive adds Builder bells |
| ice | Tessaly | 76, 24, 75.8 s | E Dorian | glass bells, bowed pad, distant solo voice, lots of silence | heartbeat drum, harp | deep taikos, col legno strings, icy arpeggio | Builder two notes `D A`; vault version: base only, 4.5 s reverb |
| desert | Solenne | 100, 32, 76.8 s | D Phrygian dominant | oud, ney, drone, sand shaker | doum-tek pattern, clapping | frame drums x3, galloping low strings, brass | a proud four-bar town tune; "Sun Engine lit" turns the drone to D major |
| forge | Embrys | 92, 28, 73 s | C Dorian | low reed, pipe organ-like pad, slow anvil | work-song stomp and clap, mining bass | full anvil battery, trombones | a miners' work song, call and response |
| tide | Oriel | 108 in 3/4, 40 bars, 66.7 s | A Lydian | accordion-like reed, harp, glockenspiel, soft choir oo | light waltz bass, brush | driving 3/4 with toms and strings | lullaby waltz; Builder four notes float above |
| foundry | Kaldra | 84, 24, 68.6 s | D Aeolian to D major at the end | low choir oh, bowed metal, horns | slow hammer on 1, chain shaker | double-time hammers, brass ostinato | wide hymn on Builder four notes |
| meridian | Meridian | 88, 28, 76.4 s | E Mixolydian (day), E Dorian (night) | **two bases**: day = guitar, whistle; night = electric piano, glass, crickets; blend by distance to `Twilight.ridge_z(x)` | walking bass, frame drum | hand drums, fiddle ostinato, low brass | walking song; night plays it a minor third lower with fewer notes |
| seren | Seren | 72, 24, 80 s | D Lydian | choir, harp, music box, high strings | heartbeat, pizzicato | timpani, choir ostinato, brass | all five Builder notes; when a spire wakes, bring in one more choir voice |
| haven | Haven Falls | 100, 32, 76.8 s | G major | guitar, whistle, accordion, warm strings | brushes, bass | the same band played hard, plus snare and horns: home fighting back | **courier theme complete** |
| vesper | Vesper | 126 in 6/8 (dotted quarter 84), 32 bars, 45.7 s, or 48 bars, 68.6 s | D Dorian | low string ostinato, pipes, wind-like pad | bodhran, bass pulse | full drums, fiddles, brass | Vex's shanty below, courier theme above. Gliding above y 25 lifts a violin line |

### 7.4 Special tracks
| Id | Where | Plan |
|---|---|---|
| title (new; menu.gd:16) | title screen | 96 bpm, 32 bars, 80 s: knock on wood, solo guitar states bar 1, builds to full band, folds back to guitar |
| flight (now `battle`, flight.gd:71) | dogfight | 138 bpm, 32 bars, 55.7 s, A minor: arpeggiated synth bass, drums, theme in brass; `p2` from the third wave, `p3` gunship. Board legs swap in the stamp motif |
| jump | flight.gd:682 | 4 s riser that lands on a G major chord at the white flash, then `arrive` pad while the planet fills the view (now silence, flight.gd:713) |
| home | party, Vesper cleared | 72 bpm, 24 bars, 80 s: theme as a lullaby, electric piano, cello |
| party (new) | haven.gd:86 and :1413 | 120 bpm jig in G, village band, crowd claps |
| credits | haven end panel | medley of all planets, 2 min, plays once |
| cues, once | Seren Heartseed, Titan freed (kaldra.gd:1454), Cradle speaks (oriel.gd:1541), Stormbreak (vesper.gd:1336) | 12 to 20 s orchestral swells on the Builder motif, resolving to the planet track |

### 7.5 Bosses (4 stems: p1, p2, p3, open)
| Track, boss | Tempo, bars, length | Key | Identity | p2 adds | p3 adds | open |
|---|---|---|---|---|---|---|
| excavator (Verdance) | 140, 24 bars, 41 s | D minor | diesel engine as a bass, hammer clanks, clumsy tuba: big, dumb, funny | drill ratchet, strings | brass panic (below 25% hp) | theme on trumpets, 8 bars, a bit scrappy |
| korr (Halcyon) | 132, 28, 50.9 s | C minor | duel: snare rolls, twangy guitar, whistle | hornet-like tremolo strings | half-time stomp for the barrier | guitar plays the theme |
| warden (Tessaly) | 108, 24, 53.3 s | E Phrygian | huge slow taiko, glass arpeggio, Builder fifths with one note bent flat | choir, faster glass | beam pulse in 8ths: you jump on the beat | fifths come into tune, horns |
| juggernaut (Solenne) | 126, 28, 53.3 s | B minor | Vance's tango with tank drums | full brass, frame drums from the desert track | siren-like clarinets, reinforcements snare | theme over the tango |
| magmaw (Embrys) | 144 in 6/8 (dotted 96), 32, 40 s | F minor | writhing chromatic low reed, tribal drums, sad inner line | choir oh | lava ring pattern: a hit every ring | the sad line alone, major: it is a prisoner, not a monster |
| finale / Ascendant (Oriel) | 150, 36, 57.6 s | A minor | cathedral organ and glass, Vance at full vanity | choir, double kick | crystal rain runs, key up a tone | theme in brass and choir, the biggest so far |
| titan (Kaldra) | 120 felt at 60, 24, 48 s | D minor | hammer on 1, silence, hammer: the whole orchestra waits for it | forge-beam drone, strings | aftershock drums | Builder hymn in major: the Titan underneath |
| executor (Meridian) | 128, 28, 52.5 s | G minor | harpsichord, typewriter, ticking hats, march | brass stamp motif | everything a semitone tighter, clock bells | theme swung, cheeky, against the march |
| liquidator (Seren) | 132, 28, 50.9 s | E minor | engine bass and cello ostinato; faint choir trying to get through (the old code comment had this idea) | brass | choir breaks through | Choir sings the theme |
| receiver (Haven) | 120, 28, 56 s | C minor | **hold music**: a cheerful cheap bossa on toy keyboard over a clock and a deep threatening pulse. Please hold | hold music starts to glitch, drums | hold music in tatters, full orchestra | village band kicks the door in with the theme |
| thunderhead (Vesper) | 140, 32, 54.9 s | D minor | pirate shanty on fiddles and buzzing electric bass, thunder drums | gang shouts, brass | double time | when Jax is above the core: drums drop out, strings soar with the theme |

### 7.6 Stingers (stereo, once, key of G unless noted)
Tuned so they sit on any planet: open fifths plus one colour note. `stg_quest_new` 2.0 s, `stg_objective` 0.9 s (knock + one bell), `stg_counter` 0.4 s (one bell; pitch rises with the count), `stg_quest_done` 3.0 s (the Leap and Summit), `stg_levelup` 2.2 s, `stg_item_get` 3.5 s (new gun: drum roll, theme bar 3), `stg_puzzle_done` 2.5 s (Builder notes), `stg_area` 3.0 s (soft swell for area titles), `stg_boss_intro` 2.5 s (low hit and riser), `stg_boss_down` 5.0 s, `stg_defeat` 2.5 s (the theme slides down and gives up; funny, not grim), `stg_rest` 2.5 s (home theme on electric piano), `stg_race_win` 2.0 s, `stg_race_fail` 1.2 s.
**Collisions to handle:** completing a mission fires complete, then objective, levelup and quest in one frame (game.gd:221-274). Queue stingers: highest rank plays, others are dropped or delayed 1.2 s. Rank: boss_down, quest_done, item_get, levelup, puzzle_done, quest_new, objective, counter.

---
## 8. Files needed
`xN` = variations. Everything mono unless marked S (stereo) or L (loop, ogg).

### Priority 1: heard every minute
| File | x | Description |
|---|---|---|
| foot_{grass,dirt,stone,metal,sand,snow,wood,glass,water} | 6 each (54) | boot step 0.2 to 0.3 s, thud plus surface |
| land_soft, land_hard | 4, 4 | light tap with cloth; heavy thump with knee |
| land_{grass,stone,metal,sand,snow,water} | 2 each (12) | surface layer added on top |
| cloth_move | 6 | jacket and backpack rustle 0.15 s |
| jax_jump | 4 | small froggy "hup", spring and cloth |
| jax_double_jump | 3 | boot jet pop, 0.25 s |
| jax_dash | 4 | fast air whoosh, jet hiss, 0.3 s |
| jax_hurt | 6 | comic yelp and thud, no realism |
| wpn_blaster | 6 | snappy orange zap, click, low thump, 0.25 s |
| wpn_overheat, wpn_cooled | 2, 1 | steam vent and sputter; ready tick |
| wpn_crossbow | 4 | string twang, wood knock, 0.35 s ratchet re-cock |
| wpn_scatter | 4 | boom, crack, tail 0.9 s, pump at 0.34 s baked in |
| wpn_phaser_start, _loop L, _end | 1 each | beam ignition; warm blue hum; fall-off |
| wpn_phaser_tick | 3 | only for unmigrated code |
| wpn_phaser_sizzle L | 1 | at the contact point |
| wpn_hammer_swing | 6 | heavy whoosh, 3 light and 3 for the finisher |
| wpn_hammer_hit | 6 | big satisfying clank with 80 Hz thump; heavy version x2 |
| wpn_switch, wpn_dry | 3, 2 | holster and click; empty clack |
| imp_robot | 8 | metal tick with rattle |
| imp_robot_crit | 3 | brighter, with a ping |
| imp_beast, imp_stone, imp_crystal | 5 each | thump with fur; grit; glass tick |
| imp_shield | 5 | "bwong" of a stopped shot: clearly "no damage" |
| imp_armour_ping | 6 | ricochet ping, high and short |
| imp_world_{dirt,stone,metal,wood,water} | 4 each (20) | bolts hitting scenery |
| exp_small, exp_medium, exp_large | 5, 6, 4 | puff-crack 0.6 s; boom with debris 1.6 s; deep boom 2.6 s |
| exp_far | 3 | distant thud 2 s |
| en_trooper_shot, en_hornet_shot | 5, 4 | dry red zap, unlike Jax's gun; small buzzing plasma spit |
| en_alert_{scrapper,trooper,hornet,bruiser} | 3 each (12) | "spotted you": yap of servos, radio squawk, rotor flare, foghorn |
| tell_slam, tell_charge, tell_sweep, tell_target | 2 each (8) | the four warnings, each unmistakable: rising groan with creak; revving; climbing whine; three beeps and a lock |
| en_die_robot | 5 | power-down, spark, parts dropping |
| en_recall | 3 | trooper beams out: rising sparkle and pop |
| pick_coin | 6 | bright brass coin, no pitch jitter, rises a scale step in a run |
| pick_health, pick_thorns, pick_item, pick_quest | 2 each (8) | warm bloom; wooden rattle; pop and sparkle; paper parcel with chime |
| pick_quest_sparkle, race_ring | 2, 1 | glassy shimmer over a quest item; one tuned bell, pitch set by code, no jitter |
| ui_hover, ui_click, ui_back, ui_open, ui_close, ui_denied, ui_tick, ui_buy | 3,2,2,1,1,2,3,2 (16) | soft wooden and brass clicks; no beeps |
| voice_{frog,pip,low,mid,high,suit,pirate,porcelain,machine,giant} | 8 each (80) | syllables, section 5.7 |
| stg_* | 14 S | section 7.6 |
| music: explore, city, haven, title, flight, home | stems S L | first six tracks |
| amb_jungle_day, amb_sky_city, amb_river_valley | S L | first three beds |

### Priority 2: fights, places, the rest of the music
| File | x | Description |
|---|---|---|
| wpn_arc, wpn_arc_hop | 4, 4 | dry crack with buzz tail; each hop a step higher |
| wpn_seeker, seeker_fly L, wpn_seeker_lock | 3, 1, 1 | four-rocket "fwip-fwip", rocket hiss, lock beep |
| wpn_frost, wpn_frost_hit | 6, 4 | glassy "tsk" with cold air; ice tick |
| wpn_prism_charge_loop L, wpn_prism_ready, wpn_prism_fire, wpn_prism_full | 1,1,3,2 | rising glass organ; clean chime; beam; beam with sub drop and shimmer 2 s |
| wpn_grav_throw, wpn_grav_loop L, wpn_grav_open, wpn_grav_collapse | 2,1,2,3 | reversed gulp; slow throb; bass bloom; implosion, silence, thump |
| wpn_disc_throw, disc_fly L, wpn_disc_hit, wpn_disc_wall, wpn_disc_catch | 3,1,5,3,2 | ringing spin; flutter with Doppler; tuned glass ping; stone ping; leather smack |
| wpn_tether_fire, tether_loop L, wpn_tether_latch, wpn_tether_yank | 3,1,2,2 | whip of light; zip-line whirr; click-hum; snap |
| wpn_uplink_send, uplink_chatter L, wpn_uplink_done | 2,1,2 | eager chirp and wings; data babble; happy "ta-da" |
| jax_glider_open, glider_loop L, jax_glider_close, updraft_ride L | 2,1,2,1 | canvas snap; wind that rises with speed; fold; roar with flutter |
| jax_fall_recover, jax_burn, jax_low_health L | 2,2,1 | Pip's grab and oof; sizzle and yelp; soft heartbeat |
| swim_enter, swim_stroke, swim_exit | 3,6,2 | splash, strokes, drip |
| imp_boss_metal, _stone, _crystal, _scale | 4 each (16) | bigger, slower impacts |
| imp_target, imp_drone | 2,3 | range target ding; small drone clank |
| exp_boss_chain, exp_boss_final | 4, 2 S | chain blasts; 5 s finale with falling metal |
| slam_medium, slam_heavy | 4, 4 | ground slams with a rumble tail |
| boss_phase, boss_open, boss_shield_up | 2 each S | roar of machinery; armour bursts, sudden space; energy wall |
| boss_wake_machine, _titan, _crystal, _beast | 1 each S | engines cough and catch; stone giant breathes; ice choir; roar from under lava |
| tell_gust, tell_growl, tell_burrow | 2,4,2 | air sucked in; beast growl; sand rumble coming closer |
| boss_charge_go, boss_gust, boss_mortar, boss_missile, boss_cannon, boss_charge_shot, boss_shard_volley, boss_crystal_rain, boss_ring_wave, boss_choke, boss_eject | 2 to 4 each (30) | one attack each, named in Appendix A |
| boss_beam_loop L | 1 | sweeping beam, pass-by gets louder |
| walker_step, titan_hammer, servo_turn, hover_drone L, engine_big L | 4,2,3,1,1 | boss movement |
| beast_roar_big, beast_spit, beast_thaw, lava_surge | 2,3,1,2 | Magmaw |
| en_step_heavy, en_gallop, hornet_loop L, burrow_loop L | 4,4,1,1 | enemy movement |
| en_voice_{rimeback,duskhound,duneborer,magmite,golem} | 4 each (20) | idle, alert, attack, pain, all friendly-monster tone |
| en_magma_lob, en_claw, en_shield_break, en_shield_rip, en_plate_drop, en_freeze, en_thaw, en_jam, en_beast_yelp, en_golem_break | 2 to 4 each (28) | |
| clamp_lock, clamp_tear, port_open, port_relock | 2 each (8) | |
| mag_chime | 5 | one per Builder note, no jitter |
| mag_wake, mag_wake_big, mag_chime_solved, mag_align, mag_grow, mag_shatter_big, mag_anchor | 1 to 2 each (11) S | Builder machinery waking |
| mach_door_stone, mach_barrier_on, _off, mach_rumble_big, mach_shutdown, mach_cage, mach_crank, mach_lift, mach_jumppad, en_teleport_in, arena_horn | 1 to 2 each (16) | |
| wx_thunder_far, wx_lightning_near | 5, 3 S | rolling thunder; crack with sizzle |
| ship_launch, ship_jump, ship_guns, ship_bolt_in, ship_hurt, ship_shield, ship_engine L, raider_pass, rock_pass | 1,1,5,3,3,1,1,4,3 | flight |
| 8 remaining planet tracks, 11 boss tracks, 8 remaining beds | S L | sections 7.3, 7.5, 5.5 |

### Priority 3: polish
emitter loops from section 5.5 (about 30, mono, 6 to 20 s); random one-shots from 5.5 (about 45 files); near-miss whizz x4; Pip wing flutter L and mood chirps x8; crowd reactions for the Gauntlet x6; `cloth_glider`; footsteps for NPCs (reuse at -8 dB); credits medley; story cues; `ui_map_open`, `ui_type`, `ui_save`.

---
## 9. Order of work
1. New `sfx.gd` with buses, both pools, bank, legacy routing, limiter. With only priority 1 one-shots present the whole game already improves. Keep an old id working as long as any call uses it.
2. Footsteps, landing, cloth, voices, UI: new hooks in hero_rig, player, dialogue_ui, menus.
3. Music decks, automatic combat and boss layers, first six tracks. **Render the title track and one planet first and have someone listen** before the other seventeen are built on the same instruments.
4. Call-site migration from Appendix A, file by file.
5. Loops (phaser, prism, glider, engines, hornets), emitters, rooms.
6. Remaining tracks, then a level pass against section 5.8.

## 10. Risks
- **Loop handles outliving nodes**: Sfx is an autoload, levels are not. Every looping voice needs an owner check and a stop on scene change, or the phaser hums on the next planet.
- **`set_music("")` and `start_ambience("")`** are followed at once by a scene change in 37 places; a fade has to live in Sfx (it does: it is the autoload) and must not be cancelled by the next `start_ambience`.
- **Order of calls**: levels call `start_ambience(x)` then sometimes `set_music(y)` in the same frame (flight.gd:70-71, haven.gd:84-86, vesper.gd:1357-1358). Resolve the target once at the end of the frame (`call_deferred`) or the wrong track fades in for a moment.
- **Boss auto-detection** fires when `active` turns true, which may be before the level's `set_music`. The boss class wins while alive. After a player death the level frees the boss with `queue_free()` and builds a new, inactive one: check `is_instance_valid` and `active` each poll and fall back to the planet track.
- **Tests**: `_test.gd` runs headless with the dummy audio driver. `play()` must not wait on anything, and missing files must warn once, not error. All assets must be imported first.
- **Tuned sounds**: `pj` must be 0 for chimes, coins, projector steps, race rings and stingers, and legacy pitch pulling must not touch chime_lock.gd:99, ricochet_disc.gd:172, halcyon.gd:1127, solenne.gd:1554.
- **Slow motion**: audio ignores `Engine.time_scale`. feel.md proposes hit-stop; leave sound alone for hit-stop, low-pass World for slow motion.
- **Timers while paused**: `create_timer()` keeps running in the pause menu, so boss volleys will still be heard there. Mute World while paused.
- **Do not put a sound inside `Humanoid.hurt()`**: enemy.gd:738 and 841 call it every physics frame while a trooper is staggered or lifted.
- **Voice count**: ten enemies with rotor or step loops can fill the 3D pool. Cap loops at 8, nearest first.
- **Flight**: the ship moves at 62 m/s, so one-shots placed in the world fall behind quickly. Use flat sounds for the ship, and let raider sounds follow their node or multiply their `ref` by 4.

---
## Appendix A. Every play / play_at call and its new id
391 sites, 147 ids, checked by script: none missing, none twice. `file:line function [old id]`. Where two neighbouring lines map to the same id (for example receiver.gd:248 and 249, the two player lines of one gun shot, or jungle and level code repeating `stg_objective`), keep the positional one and delete the other.

| New id | Replaces (file:line function [old id]) |
|---|---|
| `stg_objective` | game:231 advance_quest [objective]; embrys:1303 _on_vent_cooled [objective]; embrys:1349 _open_cage [objective]; halcyon:1278 _update_arena [objective]; haven:1190 _on_tower_hacked [objective]; haven:1202 _on_yard_tower_hacked [objective]; haven:1238 _on_lock_down [objective]; kaldra:1260 _on_anchor_woken [objective]; kaldra:1291 _on_harvester_down [objective]; meridian:1183 _on_waystone_rung [objective]; meridian:1213 _on_beacon_down [objective]; oriel:1326 _on_beacon_lit [objective]; oriel:1359 _on_conduit_down [objective]; seren:547 _wake_spire [objective]; seren:1399 _on_clamp_off [objective]; seren:1451 _on_pylon_down [objective]; solenne:1297 _turn_mirror [objective]; solenne:1483 _fix_pump [objective]; solenne:1541 _start_race [objective]; tessaly:1523 _reset_beacon [objective]; vesper:1113 _on_tap_down [objective]; vesper:1163 _on_clamp_down [objective] |
| `stg_counter` | game:244 add_quest_counter [objective] |
| `stg_quest_new` | game:204 start_quest [quest] |
| `stg_quest_done` | game:258 complete_quest [complete]; halcyon:1324 _arena_win [complete] |
| `stg_levelup` | game:165 add_xp [levelup] |
| `stg_puzzle_done` | jungle:946 _on_crystal_hit [complete]; halcyon:1133 _align_projector [levelup]; tessaly:1383 _on_well_charged [levelup]; tessaly:1454 _talk_ilsa [levelup]; solenne:1430 _talk_ilsa [levelup] |
| `stg_race_win` | solenne:1572 _finish_race [levelup] |
| `stg_race_fail` | solenne:1579 _finish_race [hurt] |
| `stg_defeat` | embrys:1558 _on_player_died [hurt]; halcyon:1337 _on_player_died [hurt]; haven:1619 _on_player_died [hurt]; jungle:1095 _on_player_died [hurt]; kaldra:1527 _on_player_died [hurt]; meridian:1427 _on_player_died [hurt]; oriel:1644 _on_player_died [hurt]; seren:1696 _on_player_died [hurt]; solenne:1595 _on_player_died [hurt]; tessaly:1581 _on_player_died [hurt]; vesper:1489 _on_player_died [hurt] |
| `stg_item_get` | embrys:1248 _talk_neeko [pickup]; halcyon:939 _talk_mags [pickup]; halcyon:1063 _on_korr_defeated [pickup]; haven:1114 _talk_rina [pickup]; jungle:718 _on_ship_hatch [pickup]; kaldra:1214 _talk_dex [pickup]; meridian:1144 _talk_rook [pickup]; oriel:1304 _talk_quill [pickup]; seren:1372 _talk_lio [pickup]; solenne:1215 _talk_zara [pickup]; tessaly:1274 _talk_tove [pickup]; vesper:1037 _talk_hollis [pickup] |
| `stg_rest` | embrys:1146 _on_ship_rest [pickup]; halcyon:760 _on_ship_rest [pickup]; haven:1064 _on_ship_rest [pickup]; jungle:769 _on_ship_rest [pickup]; kaldra:1103 _on_ship_rest [pickup]; meridian:1027 _on_ship_rest [pickup]; oriel:1192 _on_ship_rest [pickup]; seren:1287 _on_ship_rest [pickup]; solenne:1109 _on_ship_rest [pickup]; tessaly:1097 _on_ship_rest [pickup]; vesper:1009 _on_ship_rest [pickup] |
| `pick_coin` | pickup:108 _collect [coin] |
| `pick_health` | pickup:111 _collect [pickup] |
| `pick_thorns` | pickup:115 _collect [pickup] |
| `pick_item` | pickup:117 _collect [pickup] |
| `pick_quest` | haven:1594 _take_parcel [pickup]; kaldra:1501 _take_cog [pickup]; meridian:1401 _take_lantern [pickup]; seren:1670 _take_seed [pickup]; vesper:1102 _take_sonde [pickup]; embrys:1539 _take_shard [pickup]; oriel:1618 _take_pearl [pickup] |
| `pick_quest_sparkle` | embrys:1540 _take_shard [crystal]; meridian:1402 _take_lantern [crystal]; seren:1671 _take_seed [crystal]; oriel:1619 _take_pearl [crystal]; kaldra:1502 _take_cog [clang] |
| `race_ring` | solenne:1554 _update_race [pickup] |
| `ui_click` | dialogue_ui:127 _pick [ui]; menu:159 _button [ui]; menus:137 _button [ui] |
| `ui_open` | menus:55 open [ui] |
| `ui_close` | menus:65 close [ui] |
| `ui_buy` | menus:425 _buy [coin]; menus:426 _buy [objective] |
| `ui_denied` | player:541 _combat [ui]; player:1107 _tether_fire [ui]; player:1271 _uplink_fire [ui]; player:1274 _uplink_fire [ui] |
| `voice_babble` | hud:179 show_subtitle [talk]; dialogue_ui:124 _show_current [talk] |
| `wpn_switch` | player:292 equip [ui] |
| `wpn_dry` | player:571 _combat [ui] |
| `wpn_overheat` | player:563 _combat [alarm] |
| `wpn_blaster` | player:564 _combat [blaster] |
| `wpn_crossbow` | player:582 _combat [crossbow] |
| `wpn_scatter` | player:594 _combat [blaster]; player:595 _combat [clang] |
| `wpn_prism_charge_loop` | player:629 _prism [phaser] |
| `wpn_prism_ready` | player:624 _prism [ui] |
| `wpn_prism_fire` | player:695 _prism_fire [blaster] |
| `wpn_prism_full` | player:697 _prism_fire [explode] |
| `wpn_grav_throw` | player:735 _grav_fire [phaser]; player:736 _grav_fire [boost] |
| `wpn_grav_open` | grav_well:89 _ready [phaser]; grav_well:90 _ready [engine] |
| `wpn_grav_collapse` | grav_well:145 _collapse [explode]; grav_well:146 _collapse [crystal] |
| `wpn_disc_throw` | player:750 _disc_fire [boost]; player:751 _disc_fire [crossbow] |
| `wpn_disc_catch` | player:749 _disc_fire [pickup] |
| `wpn_disc_wall` | ricochet_disc:127 _physics_process [clang] |
| `wpn_disc_hit` | ricochet_disc:172 _strike [crystal] |
| `wpn_frost` | player:776 _frost_fire [blaster] |
| `wpn_seeker` | player:815 _seeker_fire [crossbow]; player:816 _seeker_fire [engine] |
| `wpn_arc` | player:874 _arc_fire [phaser]; player:875 _arc_fire [shield] |
| `wpn_phaser_loop` | player:917 _phaser [phaser] |
| `wpn_hammer_swing` | player:932 _melee [hammer] |
| `wpn_hammer_hit` | player:975 _melee_hit [clang] |
| `wpn_tether_fire` | player:1111 _tether_fire [boost]; player:1112 _tether_fire [crystal] |
| `wpn_tether_latch` | player:1150 _tether_move [pickup] |
| `wpn_uplink_send` | pip:126 start_hack [boost] |
| `wpn_uplink_done` | pip:179 _finish_hack [crystal] |
| `jax_jump` | player:362 _physics_process [jump]; player:1166 _tether_move [jump] |
| `jax_double_jump` | player:367 _physics_process [boost] |
| `jax_dash` | player:406 _physics_process [boost] |
| `jax_glider_open` | player:387 _physics_process [boost] |
| `jax_hurt` | player:991 take_damage [hurt] |
| `jax_fall_recover` | halcyon:610 _fall_recover [hurt]; seren:1154 _fall_recover [hurt] |
| `jax_burn` | embrys:1009 _check_lava [hurt] |
| `imp_robot` | enemy:1034 take_damage [hit] |
| `imp_boss_metal` | boss:288 take_damage [clang/hit]; korr:305 take_damage [clang/hit]; juggernaut:347 take_damage [clang/hit]; executor:464 take_damage [clang/hit]; liquidator:478 take_damage [hit]; receiver:535 take_damage [hit]; thunderhead:351 take_damage [hit] |
| `imp_boss_stone` | titan:538 take_damage [clang/hit] |
| `imp_boss_crystal` | warden:295 take_damage [clang/hit]; ascendant:379 _hurt [clang/hit]; warden_hand:33 take_damage [clang] |
| `imp_boss_scale` | magmaw:401 take_damage [clang/hit] |
| `imp_shield` | boss:277 take_damage [shield]; korr:292 take_damage [shield/clang]; juggernaut:345 take_damage [shield]; executor:456 take_damage [shield]; executor:202 _drone_hit [shield]; receiver:527 take_damage [shield]; thunderhead:343 take_damage [shield]; magmaw:376 take_damage [shield]; warden:293 take_damage [shield]; ascendant:363 take_damage [shield]; enemy:999 take_damage [shield]; oriel:64 take_damage [shield] |
| `imp_armour_ping` | enemy:984 take_damage [clang]; lien_tower:88 _armour_hit [clang]; liquidator:470 take_damage [clang]; titan:528 take_damage [clang]; kaldra:63 take_damage [clang]; generator:52 take_damage [clang]; crystal_target:55 take_damage [clang] |
| `imp_target` | range_target:35 take_damage [clang] |
| `imp_drone` | juggernaut_drone:67 take_damage [clang] |
| `exp_small` | enemy:604 _duneborer [explode]; korr:243 _charged_shot [explode]; ascendant:401 _break_barrier [explode] |
| `exp_medium` | fx:123 explosion [explode]; receiver:411 _missile [explode]; executor:370 _invoice [explode]; liquidator:405 _drop_bomb [explode]; flight:565 _hit_raider [explode]; titan:251 _tear [explode]; oriel:84 shatter [explode] |
| `exp_large` | juggernaut:370 _wreck [explode]; flight:579 _hit_turret [explode]; magmaw:409 _break_spike [explode]; ascendant:440 _fall [explode] |
| `exp_boss_chain` | executor:500 _fall [explode]; liquidator:513 _fall [explode]; receiver:562 _fall [explode]; thunderhead:382 _fall [explode]; titan:570 _fall [explode] |
| `exp_boss_final` | executor:507 _fall [explode]; liquidator:520 _fall [explode]; receiver:574 _fall [explode]; thunderhead:389 _fall [explode]; titan:577 _fall [explode]; ascendant:447 _fall [explode]; juggernaut:377 _wreck [explode]; warden:324 _shatter [explode]; magmaw:474 _free_serpent [explode] |
| `slam_medium` | enemy:920 _do_melee [explode] |
| `slam_heavy` | boss:189 _physics_process [explode]; juggernaut:302 _stomp [explode]; receiver:433 _stomp [explode]; titan:415 _begin_slam [explode]; warden:200 _slam [explode]; magmaw:323 _impact [explode]; executor:419 _update_ram [explode]; magmaw:435 _spawn_wave [explode] |
| `boss_phase` | juggernaut:217 _set_phase [explode]; warden:150 _set_phase [explode]; warden:155 _set_phase [alarm]; juggernaut:221 _set_phase [alarm] |
| `boss_open` | executor:233 _drop_shield [explode]; executor:237 _drop_shield [shield]; liquidator:248 _expose [shield]; liquidator:249 _expose [explode]; receiver:248 _expose [shield]; receiver:249 _expose [explode]; titan:282 _kneel [explode]; ascendant:400 _break_barrier [crystal] |
| `boss_shield_up` | boss:301 _raise_shield [shield]; korr:322 _raise_barrier [shield]; ascendant:416 _restore_barrier [shield]; executor:252 _raise_shield [shield]; warden:249 _rain [shield] |
| `boss_wake_machine` | boss:115 activate [alarm]; juggernaut:155 activate [alarm]; korr:101 activate [alarm]; receiver:195 activate [alarm]; liquidator:182 activate [engine]; executor:170 activate [engine]; thunderhead:159 activate [alarm] |
| `boss_wake_titan` | titan:175 activate [engine] |
| `boss_wake_crystal` | warden:105 activate [shield]; ascendant:135 activate [engine] |
| `boss_wake_beast` | magmaw:144 activate [explode]; magmaw:145 activate [engine] |
| `beast_roar_big` | magmaw:187 _process [engine]; magmaw:426 _break_spike [engine]; magmaw:477 _free_serpent [engine] |
| `beast_spit` | magmaw:280 _spit [engine]; magmaw:302 _spit [blaster] |
| `beast_thaw` | magmaw:360 _thaw [explode] |
| `lava_surge` | magmaw:275 _choose_attack [explode] |
| `tell_slam` | enemy:773 _walk [alarm]; titan:398 _begin_slam [alarm]; magmaw:315 _begin_slam [alarm]; receiver:421 _stomp [alarm]; warden:190 _slam [alarm] |
| `tell_charge` | boss:213 _choose_attack [alarm]; executor:393 _begin_ram [alarm]; ascendant:280 _begin_dash [alarm]; ascendant:244 _choose_attack [alarm] |
| `tell_sweep` | titan:465 _begin_sweep [alarm]; liquidator:424 _sweep [alarm]; receiver:475 _sweep [alarm]; warden:255 _start_sweep [alarm] |
| `tell_target` | executor:350 _invoice [alarm]; liquidator:379 _foreclosure [alarm] |
| `tell_gust` | thunderhead:296 _start_gust_aim [alarm] |
| `tell_growl` | enemy:529 _rimeback [alarm] |
| `tell_burrow` | enemy:651 _duneborer [alarm] |
| `boss_charge_go` | boss:170 _physics_process [boost]; korr:278 _start_dash [boost]; executor:299 _process [boost]; ascendant:182 _process [engine]; enemy:504 _rimeback [boost] |
| `boss_gust` | thunderhead:301 _update_gust [boost] |
| `boss_mortar` | boss:245 _fire_barrage [crossbow]; korr:267 _throw_grenades [crossbow]; titan:431 _slag [explode]; titan:454 _slag [blaster] |
| `boss_missile` | juggernaut:264 _missiles [engine]; receiver:399 _missile [boost] |
| `boss_cannon` | juggernaut:260 _volley [blaster]; executor:345 _volley [blaster]; liquidator:363 _barrage [blaster]; korr:229 _fire_round [blaster] |
| `boss_charge_shot` | korr:233 _charged_shot [phaser] |
| `boss_shard_volley` | ascendant:252 _volley [phaser]; ascendant:268 _volley [blaster]; warden:223 _volley [phaser] |
| `boss_crystal_rain` | ascendant:297 _rain [crystal] |
| `boss_ring_wave` | ascendant:331 _spawn_wave [phaser] |
| `boss_beam_loop` | titan:480 _update_sweep [phaser] |
| `boss_choke` | thunderhead:330 _choke [shield] |
| `boss_eject` | executor:519 eject [boost]; korr:347 escape [boost]; halcyon:1060 _on_korr_defeated [boost]; solenne:1401 _on_juggernaut_defeated [engine] |
| `en_trooper_shot` | enemy:399 _trooper_shot [blaster]; lien_tower:137 _process [blaster] |
| `en_hornet_shot` | enemy:912 _shoot [blaster]; juggernaut_drone:59 _process [blaster] |
| `en_magma_lob` | enemy:902 _lob [blaster] |
| `en_claw` | enemy:932 _do_melee [hammer]; enemy:624 _duneborer [hammer] |
| `en_shield_break` | enemy:326 _shatter_shield [crystal]; executor:209 _drone_hit [crystal] |
| `en_shield_rip` | enemy:307 _rip_shield [clang]; liquidator:216 _pull_plate [clang]; seren:36 tether_pull [clang] |
| `en_plate_drop` | enemy:303 _rip_shield [clang]; liquidator:212 _pull_plate [clang] |
| `en_freeze` | enemy:1063 _freeze [crystal]; magmaw:352 _freeze [crystal] |
| `en_jam` | enemy:1078 uplink_jam [clang] |
| `en_recall` | enemy:1123 _die [shield] |
| `en_beast_yelp` | enemy:1100 _die [hurt]; enemy:1106 _die [hurt]; enemy:1111 _die [hurt] |
| `en_golem_break` | enemy:1115 _die [clang] |
| `clamp_lock` | titan:218 _drive_clamps [clang] |
| `clamp_tear` | titan:250 _tear [clang] |
| `port_open` | receiver:214 _port_opened [shield]; lien_tower:73 hack_done [shield] |
| `port_relock` | receiver:232 _relock [shield]; liquidator:233 _regrow [shield] |
| `mag_chime` | chime_lock:95 _chime_hit [crystal]; chime_lock:99 _chime_hit [crystal] |
| `mag_chime_solved` | chime_lock:116 _chime_hit [crystal] |
| `mag_wake` | charge_node:242 take_damage [crystal]; charge_node:258 take_damage [crystal]; charge_node:275 take_damage [crystal]; charge_node:288 take_damage [crystal/shield]; crystal_target:60 take_damage [crystal]; embrys:1314 _on_vent_cooled [crystal]; oriel:1337 _on_beacon_lit [crystal]; seren:546 _wake_spire [crystal] |
| `mag_wake_big` | meridian:574 _light_lantern [crystal]; seren:746 _light_heart [crystal]; oriel:1541 _on_vance_defeated [crystal]; kaldra:1455 _on_titan_defeated [crystal]; tessaly:1455 _talk_ilsa [crystal]; solenne:1431 _talk_ilsa [crystal]; vesper:1342 _stormbreak [shield] |
| `mag_grow` | seren:626 _grow_bridge [crystal] |
| `mag_align` | halcyon:1127 _align_projector [crystal]; solenne:1298 _turn_mirror [crystal] |
| `mag_shatter_big` | oriel:83 shatter [crystal] |
| `mag_anchor` | vesper:1139 _wake_anchor [shield]; kaldra:1270 _on_anchor_woken [engine]; charge_node:259 take_damage [engine] |
| `mach_door_stone` | kaldra:90 open_door [engine]; kaldra:91 open_door [explode]; kaldra:1394 _on_enter_forge [explode]; oriel:1474 _on_enter_cradle [explode] |
| `mach_barrier_on` | haven:1335 _on_enter_arena [shield]; meridian:1295 _on_enter_plaza [shield]; seren:1549 _on_enter_arena [shield]; vesper:1269 _on_enter_arena [shield] |
| `mach_barrier_off` | embrys:1398 _talk_korr [shield]; embrys:1478 _on_magmaw_defeated [shield]; haven:1212 _open_gate [shield]; meridian:453 _set_gate [shield]; meridian:454 _set_gate [crystal]; solenne:1308 _turn_mirror [shield]; solenne:1418 _on_juggernaut_defeated [shield]; tessaly:1423 _on_warden_defeated [shield]; halcyon:1079 _talk_sefa [shield] |
| `mach_rumble_big` | kaldra:1456 _on_titan_defeated [engine]; oriel:1542 _on_vance_defeated [engine] |
| `mach_shutdown` | tessaly:1312 _shut_down_drill [engine]; tessaly:1313 _shut_down_drill [alarm] |
| `mach_cage` | embrys:1350 _open_cage [clang] |
| `mach_crank` | solenne:1484 _fix_pump [clang] |
| `mach_lift` | halcyon:981 _ride_lift [engine] |
| `mach_jumppad` | halcyon:635 _update_jump_pads [boost] |
| `en_teleport_in` | tessaly:1334 _spawn_reinforcements [shield] |
| `arena_horn` | halcyon:1300 _spawn_wave [alarm] |
| `ship_launch` | embrys:1182 _launch_embrys [engine]; halcyon:876 _launch_tessaly [engine]; jungle:1151 _launch [engine]; kaldra:1139 _launch_kaldra [engine]; meridian:1063 _launch_meridian [engine]; oriel:1228 _launch_oriel [engine]; seren:1334 _launch_seren [engine]; solenne:1145 _launch_solenne [engine]; tessaly:1213 _launch_veil [engine] |
| `ship_jump` | flight:682 _finish_run [engine] |
| `ship_guns` | flight:529 _fire_guns [blaster] |
| `ship_bolt_in` | flight:651 _fire_bolt [phaser] |
| `ship_hurt` | flight:430 _hurt [hurt] |
| `ship_shield` | flight:436 _hurt [shield] |
| `wx_thunder_far` | vesper:849 _storm [explode] |
| `wx_lightning_near` | stormfront:379 lightning [explode] |
