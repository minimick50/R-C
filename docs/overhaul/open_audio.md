# Jax and Pip Adventures: open sound effects we may ship

Gathered 21 December 2026. All 6,204 downloaded files were measured with ffprobe, ffmpeg and numpy. **Nobody has listened to them.** Choices rest on file names, authors' descriptions and measurements, so have a person audition the first choices before they are locked in.

## 0. What you get

- **Raw packs**: `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/<pack>/` (2.3 GB). Each folder has its licence text and a `SOURCE.txt` with URL, commit, author and licence.
- **Finished picks**: `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/<id>/<id>_<n>.wav|ogg`: 741 files under 190 ids, about 71 MB. Where a sound matches one in `notes/audio.md` section 8, it has the same id, so it drops into that plan.
- **Every pick is CC0 or public domain. No credit is legally required.** Courtesy credits are in section 6.
- **Machine-readable list**: `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/manifest.json` (also `.tsv`): id, file, exact source file, author, source URL, licence, length, peak, loudness, centroid, what was done.
- **Measurements of all raw files**: `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/analysis.tsv` (also `.json`).
- **Nothing was put in the game folder.** The last step is choosing variants and copying them into `assets/audio/`.

### How picks were made
- `one` (one-shot): mono, 44.1 kHz, 16-bit WAV. High-passed at 30 Hz, silence trimmed, peak set per group (steps -12 dBFS, UI about -9, guns about -3, explosions -1), short fade at the end. If a source held several takes, the strongest single take was cut out (listed in the manifest).
- `loop` and `bed`: Ogg Vorbis quality 5. Loops are mono and up to 10 s; beds keep stereo and run up to 45 s. Sources that already looped cleanly are untouched; the rest had their tail crossfaded into their head. All were checked after encoding: only `ship_engine_3` has a sample step at the joint above normal (1.6 times), so prefer `ship_engine_1` or `_2`.
- Loops are at the levels in the table, not the final mix. Set `stream.loop = true` in code. Godot does not loop them by itself.
- `LUFS` is the loudest 150 ms for one-shots and the whole-file average for loops and beds. `Centroid` is the power-weighted mean frequency: under 200 is a thud, 1,000 to 3,000 is body, above 5,000 is hiss or sparkle.

### Rebuild
The clones used for gathering were deleted to free 16 GB; each `SOURCE.txt` has what is needed to fetch a pack again.
```
cd /tmp/claude-0/s/798204228421/scratchpad/tools/audio
/tmp/claude-0/s/798204228421/scratchpad/bpyenv/bin/python build_picks.py   # reads picks.py: edit ids, sources, levels there
python3 -I report_data.py                                                    # puts authors and licences back in the manifest
```

## 1. Decisions the lead should make first

1. **Audition these ten ids first**; they are heard most: `wpn_blaster`, `wpn_hammer_hit`, `imp_robot`, `exp_medium`, `foot_grass`, `foot_stone`, `jax_dash`, `pick_coin`, `ui_click`, `en_trooper_shot`.
2. **Layer, do not just swap.** Single library files sound thin next to big games. The three cheapest layers: `exp_sub_layer` under every explosion and slam; `imp_body_heavy` under `wpn_hammer_hit`; `exp_debris_metal` or `exp_debris_rock` about 120 ms after a blast.
3. **Keep synthesis for Jax, Pip and speech.** Nothing found has the right comic voice (section 4).
4. **Friendly monsters.** Creature sources lean toward horror. Raise pitch 15 to 30%, keep them short, and prefer `creature_cute` for small animals. Zombie, demon, scream and gore sounds were left out of the picks.

## 2. Best files for each need

Every row is CC0 1.0, except `ESky` (public domain) and `Blanket` (CC0 or public domain, listed per file in its licence). Source codes are explained in section 3; full source paths are in the manifest.

#### Laser and energy shots

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_blaster/wpn_blaster_1..6.wav` | one | 0.45 / 0.56 / 0.43 / 0.34 / 0.30 / 0.24 | -14 / -12 / -12 / -14 / -14 / -17 | 2056 / 1038 / 874 / 4106 / 1489 / 796 | Luanti:sounds_laser_01.ogg; Luanti:sounds_laser_05.ogg; Luanti:sounds_laser_07.ogg; K-scifi:laserSmall_002.ogg; K-scifi:laserSmall_003.ogg; K-scifi:laserSmall_000.ogg | layer each with imp_soft for thump |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_trooper_shot/en_trooper_shot_1..5.wav` | one | 0.24 / 0.24 / 0.26 / 0.26 / 0.21 | -8 / -9 / -14 / -11 / -9 | 1379 / 775 / 2184 / 1594 / 919 | K-scifi:laserRetro_000.ogg; K-scifi:laserRetro_001.ogg; K-scifi:laserRetro_002.ogg; K-scifi:laserRetro_004.ogg; SSE:laser/burst_04.ogg | bright, clearly not Jax |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_hornet_shot/en_hornet_shot_1..4.wav` | one | 0.10 / 0.12 / 0.28 / 0.21 | -17 / -15 / -18 / -14 | 6155 / 3971 / 983 / 1090 | Luanti:sounds_plasma_shot.ogg; SSE:laser/synth_03.ogg; SSE:laser/pulse_01.ogg; oga:laser-sound-effects/sfx_laser_2.mp3 |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_plasma_spit/wpn_plasma_spit_1..5.wav` | one | 0.34 / 0.92 / 0.92 / 0.52 / 1.10 | -13 / -15 / -12 / -12 / -20 | 769 / 833 / 3192 / 629 / 694 | Warfork:plasmagun_strong1.ogg; Warfork:instagun_strong.ogg; ESky:plasma.wav; ESky:proton.wav; ESky:neutron bolt.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_arc/wpn_arc_1..4.wav` | one | 2.69 / 1.40 / 2.21 / 1.79 | -13 / -15 / -21 / -18 | 3175 / 4539 / 1866 / 5497 | SSE:energy/zap_01.ogg; SSE:energy/zap_03.ogg; oga:electricity-game-sound-pack/hit.wav; SS14:electric.ogg | cut to 0.6 s if too long |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_arc_hop/wpn_arc_hop_1..4.wav` | one | 0.21 / 0.41 / 0.28 / 0.16 | -19 / -26 / -25 / -26 | 7486 / 10642 / 8340 / 6854 | SSE:lightning/strike_02.ogg; SSE:lightning/crackle_01.ogg; oga:electricity-game-sound-pack/groundhit.wav; oga:electricity-sound-effects-0/spark.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_frost/wpn_frost_1..4.wav` | one | 0.75 / 1.62 / 1.10 / 0.46 | -24 / -20 / -29 / -19 | 6578 / 3300 / 6794 / 6897 | oga:ice-spells/ice.wav; SSE:fantasy/ice_01.ogg; SSE:ice/freeze_02.ogg; oga:ice-breakingshattering/LedasLuzta.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_prism_fire/wpn_prism_fire_1..3.wav` | one | 3.50 / 1.24 / 1.11 | -12 / -6 / -9 | 709 / 305 / 565 | ESky:electron beam~.wav; K-digital:zapThreeToneDown.ogg; K-digital:zapTwoTone2.ogg | needs a designed tail. 1: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_disc_throw/wpn_disc_throw_1..3.wav` | one | 0.45 / 0.72 / 0.59 | -18 / -24 / -13 | 7098 / 4299 / 1608 | oga:20-sword-sound-effects-attacks-and-clashes/sword.6.ogg; Warfork:blade_strike3.ogg; Barty:fs810485.ogg | 1: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_phaser_loop/wpn_phaser_loop_1..3.ogg` | loop | 2.8 / 1.0 / 2.4 | -22 / -22 / -22 | 278 / 143 / 2782 | ESky:laser~.wav; Warfork:laser_strong_hum.ogg; oga:laser-beam/laserbeam.wav | held beam. 1: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_phaser_start/wpn_phaser_start_1..2.wav` | one | 0.61 / 1.26 | -15 / -15 | 561 / 455 | Warfork:laser_strong_fire.ogg; SSE:energy/powerup_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_phaser_end/wpn_phaser_end_1..1.wav` | one | 0.59 | -17 | 356 | Warfork:laser_strong_stop.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/boss_beam_loop/boss_beam_loop_1..4.ogg` | loop | 3.9 / 1.0 / 1.2 / 4.4 | -20 / -20 / -20 / -20 | 296 / 782 / 76 / 596 | ESky:heavy laser~.wav; ESky:sunbeam~.wav; ESky:skylance~.wav; oga:ufo-beam/Beam.ogg | 1: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_overheat/wpn_overheat_1..3.wav` | one | 0.87 / 0.87 / 3.50 | -13 / -13 / -13 | 11395 / 11809 / 7242 | oga:steam-release-sounds/steam hisses - Marker #1.wav; oga:steam-release-sounds/steam hisses - Marker #3.wav; SSE:gas/release_02.ogg | 3: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ship_bolt_in/ship_bolt_in_1..3.wav` | one | 1.20 / 3.50 / 0.66 | -15 / -14 / -11 | 1484 / 456 / 1008 | Warfork:electrobolt_strong.ogg; oga:doomsday-laser-cannon-sound-effect/doomsday_laser_cannon_short.wav; ESky:particle.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_uplink_send/wpn_uplink_send_1..3.wav` | one | 0.41 / 0.23 / 0.39 | -19 / -21 / -15 | 626 / 474 / 846 | K-digital:phaserUp3.ogg; K-digital:phaserUp5.ogg; K-digital:highUp.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_tether_fire/wpn_tether_fire_1..3.wav` | one | 0.41 / 0.40 / 3.50 | -20 / -15 / -15 | 235 / 473 / 174 | K-scifi:laserSmall_004.ogg; K-digital:phaserUp1.ogg; SonicPi:ambi_dark_woosh.flac | 3: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_grav_open/wpn_grav_open_1..3.wav` | one | 3.50 / 3.50 / 2.13 | -15 / -13 / -9 | 655 / 169 / 74 | ESky:gravity well~.wav; oga:time-slow/time_stop_0.mp3; SFXKit:bass-sub-drop-medium.wav | 1: cut to 3.5s. 2: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_grav_collapse/wpn_grav_collapse_1..3.wav` | one | 0.86 / 1.40 / 2.96 | -12 / -13 / -13 | 2909 / 90 / 208 | SFXKit:faller-1s-strong.wav; K-scifi:lowFrequency_explosion_000.ogg; SSE:fantasy/blast_short_02.ogg | reverse whoosh, silence, then the thump |

#### Heavy guns and launchers

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_scatter/wpn_scatter_1..4.wav` | one | 1.07 / 1.01 / 0.80 / 0.37 | -10 / -10 / -17 / -11 | 462 / 642 / 837 / 733 | Warfork:riotgun_fire_strong.ogg; SSE:firearm/shotgun_01.ogg; oga:various-sound-effects-0/snd_gunshot1.wav; K-scifi:laserLarge_001.ogg | layer riotgun with laserLarge for a sci-fi boom |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_scatter_pump/wpn_scatter_pump_1..2.wav` | one | 0.49 / 0.42 | -19 / -13 | 7680 / 3294 | Luanti:sounds_shotgun_pump.ogg; oga:gun-reload-sounds/shotguncock_0.wav | 2: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_seeker/wpn_seeker_1..4.wav` | one | 0.92 / 1.29 / 0.96 / 1.70 | -14 / -12 / -13 / -8 | 846 / 5984 / 751 / 514 | Warfork:rocket_fire_strong.ogg; SS14:rocket1.ogg; ESky:sidewinder.wav; ESky:rocket.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/seeker_fly/seeker_fly_1..2.ogg` | loop | 0.9 / 4.2 | -22 / -22 | 756 / 908 | Warfork:rocket_fly_strong.ogg; K-scifi:thrusterFire_001.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/boss_mortar/boss_mortar_1..4.wav` | one | 1.02 / 1.25 / 0.93 / 3.50 | -14 / -15 / -18 / -16 | 988 / 560 / 252 / 115 | Warfork:grenlaunch_strong.ogg; oga:25-cc0-bang-firework-sfx/cannon_02.ogg; SSE:explosive/cannon_02.ogg; oga:cannon-fire/cannon_fire_0.ogg | 4: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/boss_cannon/boss_cannon_1..5.wav` | one | 3.22 / 1.50 / 1.20 / 0.68 / 0.72 | -12 / -12 / -11 / -12 / -12 | 433 / 476 / 815 / 1278 / 1449 | SS14:ship_duster.ogg; SS14:ship_perforator.ogg; SS14:ship_friendship.ogg; K-scifi:laserLarge_000.ogg; K-scifi:laserLarge_003.ogg | 1: source clips. 2: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ship_guns/ship_guns_1..5.wav` | one | 0.74 / 0.69 / 0.29 / 0.29 / 0.56 | -14 / -14 / -18 / -15 / -17 | 1913 / 1730 / 1422 / 1100 / 1221 | K-scifi:laserLarge_002.ogg; K-scifi:laserLarge_004.ogg; ESky:heavy blaster.wav; ESky:mod blaster.wav; SS14:ship_svalinn.ogg | 5: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_crossbow/wpn_crossbow_1..4.wav` | one | 0.24 / 0.40 / 0.75 / 0.23 | -16 / -16 / -13 / -17 | 7052 / 520 / 2228 / 1582 | SS14:harpoon.ogg; oga:100-cc0-metal-and-wood-sfx/wood_misc_07.ogg; BenB:bb_Smol_Mechanisms_May/Spring Loaded Plastic 3.wav; BenB:bb_Smol_Mechanisms_May/Spring Loaded Plastic 2.wav | layer: harpoon (snap) + wood_misc (knock) |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_crossbow_recock/wpn_crossbow_recock_1..2.wav` | one | 0.55 / 0.53 | -24 / -27 | 6612 / 1043 | BenB:bb_Smol_Mechanisms_May/Ratchet Muted 2.wav; SFXKit:mechanical-ratchet-heavy.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_switch/wpn_switch_1..3.wav` | one | 0.55 / 0.24 / 0.20 | -23 / -21 / -24 | 2411 / 6083 / 6802 | Warfork:weapon_pickup.ogg; Luanti:sounds_rifle_cock_03.ogg; K-rpg:metalLatch.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_dry/wpn_dry_1..2.wav` | one | 0.43 / 0.07 | -18 / -25 | 2028 / 6781 | Warfork:weapon_noammo.ogg; Luanti:sounds_rifle_fire_dry.ogg | 1: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/arena_ricochet/arena_ricochet_1..2.wav` | one | 0.43 / 0.34 | -24 / -26 | 4804 / 3007 | Warfork:ric1.ogg; Warfork:ric2.ogg |  |

#### Explosions

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_small/exp_small_1..5.wav` | one | 0.78 / 0.64 / 0.55 / 0.74 / 0.71 | -14 / -12 / -11 / -12 / -11 | 333 / 1491 / 957 / 886 / 316 | K-scifi:explosionCrunch_000.ogg; oga:explosions-4/explosion2.ogg; oga:explosions-4/explosions4.ogg; oga:explosion-8/explosion_1.wav; SSE:impact/blast_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_medium/exp_medium_1..6.wav` | one | 1.36 / 1.55 / 1.42 / 1.88 / 1.80 / 1.67 | -13 / -13 / -11 / -12 / -12 / -10 | 386 / 475 / 247 / 519 / 283 / 1123 | K-scifi:explosionCrunch_001.ogg; K-scifi:explosionCrunch_003.ogg; Luanti:sounds_explosion_01.ogg; SSE:explosive/grenade_02.ogg; Warfork:rocket_strong_explosion.ogg; oga:birbotronicdoogdoog-misc-sound-effects/explosion2.mp3 |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_large/exp_large_1..5.wav` | one | 4.13 / 4.63 / 4.22 / 2.39 / 4.41 | -13 / -13 / -12 / -10 / -14 | 131 / 165 / 211 / 570 / 309 | SSE:explosive/grenade_01.ogg; SSE:explosive/grenade_03.ogg; oga:cannon-hit/cannon_hit_0.ogg; ESky:final explosion small.wav; oga:chunky-explosion/Chunky Explosion.mp3 | 4: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_boss_final/exp_boss_final_1..4.wav` | one | 5.00 / 3.36 / 5.12 / 7.96 | -4 / -11 / -5 / -12 | 587 / 691 / 213 / 219 | ESky:final explosion large.wav; ESky:final explosion medium.wav; ESky:explosion nuke.wav; SSE:fantasy/blast_02.ogg | final explosion large is heavily clipped in the source; use medium or layer. 1: source clips. 3: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_far/exp_far_1..5.wav` | one | 6.00 / 6.00 / 3.05 / 2.16 / 5.14 | -15 / -15 / -14 / -14 / -19 | 123 / 206 / 122 / 305 / 79 | Luanti:sounds_explosion_distant_01.ogg; Luanti:sounds_explosion_distant_02.ogg; Luanti:sounds_explosion_distant_03.ogg; Luanti:sounds_explosion_distant_04.ogg; oga:muffled-distant-explosion/NenadSimic - Muffled Distant Explosion.wav | 1: cut to 6s. 2: cut to 6s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_robot/exp_robot_1..3.wav` | one | 1.29 / 1.68 / 0.67 | -12 / -16 / -9 | 2928 / 662 / 144 | oga:mechanical-explosion/mechanical_explosion.wav; oga:explosions-4/explosion3.ogg; ESky:explosion small.wav | 3: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_sub_layer/exp_sub_layer_1..4.wav` | one | 1.40 / 0.78 / 1.69 / 1.71 | -13 / -12 / -15 / -9 | 90 / 97 / 79 / 61 | K-scifi:lowFrequency_explosion_000.ogg; K-scifi:lowFrequency_explosion_001.ogg; SFXKit:boom-hit-strong.wav; SonicPi:bd_boom.flac | layer under any explosion or slam |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_debris_metal/exp_debris_metal_1..5.wav` | one | 0.79 / 0.62 / 1.39 / 0.76 / 1.34 | -22 / -17 / -18 / -15 / -20 | 2085 / 3174 / 5528 / 7791 / 2109 | oga:75-cc0-breaking-falling-hit-sfx/bfh1_metal_falling_01.ogg; oga:75-cc0-breaking-falling-hit-sfx/bfh1_metal_falling_02.ogg; oga:100-cc0-metal-and-wood-sfx/metal_falling_01.ogg; oga:100-cc0-metal-and-wood-sfx/metal_falling_02.ogg; BenB:Small_Can/Small Crushed Can - Clatter 2.wav | 5: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/exp_debris_rock/exp_debris_rock_1..5.wav` | one | 0.78 / 0.62 / 0.48 / 0.50 / 3.50 | -26 / -32 / -30 / -28 / -17 | 2672 / 3355 / 6392 / 2641 / 1268 | oga:75-cc0-breaking-falling-hit-sfx/bfh1_rock_falling_01.ogg; oga:75-cc0-breaking-falling-hit-sfx/bfh1_rock_falling_03.ogg; oga:75-cc0-breaking-falling-hit-sfx/bfh1_rock_falling_09.ogg; oga:75-cc0-breaking-falling-hit-sfx/bfh1_rock_breaking_01.ogg; oga:cave-in/cave_in_-_starninjas_0.ogg | 5: cut to 3.5s |

#### Metal impacts

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_hammer_hit/wpn_hammer_hit_1..8.wav` | one | 1.15 / 0.63 / 1.12 / 0.86 / 0.67 / 2.56 / 0.65 / 0.35 | -11 / -13 / -13 / -15 / -14 / -15 / -15 / -18 | 1873 / 1430 / 1659 / 844 / 1751 / 1722 / 3129 / 248 | oga:27-metal-audio-samples-sfx/dull_metal_collision_11_44k_32bit_stereo.wav; oga:27-metal-audio-samples-sfx/dull_metal_collision_08_44k_32bit_stereo.wav; oga:27-metal-audio-samples-sfx/dull_metal_collision_10_44k_32bit_stereo.wav; oga:27-metal-audio-samples-sfx/dull_metal_collision_07_44k_32bit_stereo.wav; oga:33-metal-clang-sounds-cast-iron-pans/cast iron clangs - Marker #10.wav; oga:33-metal-clang-sounds-cast-iron-pans/cast iron clangs - Marker #11.wav; oga:mechanical-sounds/clank1.wav; K-impact:impactPlate_heavy_001.ogg | layer with KI impactPunch_heavy for the 80 Hz thump. 5: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_robot/imp_robot_1..8.wav` | one | 0.27 / 0.14 / 0.12 / 0.11 / 0.61 / 0.62 / 0.52 / 0.65 | -22 / -23 / -21 / -24 / -24 / -23 / -24 / -22 | 1116 / 933 / 1210 / 914 / 700 / 837 / 655 / 500 | K-impact:impactMetal_medium_000.ogg; K-impact:impactMetal_medium_001.ogg; K-impact:impactMetal_medium_003.ogg; K-impact:impactMetal_medium_004.ogg; K-impact:impactPlate_medium_000.ogg; K-impact:impactPlate_medium_001.ogg; K-impact:impactPlate_medium_002.ogg; K-impact:impactPlate_medium_003.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_robot_crit/imp_robot_crit_1..5.wav` | one | 0.48 / 0.37 / 0.22 / 0.29 / 0.37 | -14 / -15 / -15 / -18 / -16 | 2950 / 2996 / 3004 / 3580 / 2638 | K-impact:impactMetal_light_003.ogg; oga:wood-and-metal-sound-effects-volume-2/metal5.aif; oga:wood-and-metal-sound-effects-volume-2/metal6.aif; oga:impact/qubodupImpactMetal.flac; K-impact:impactMetal_light_000.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_boss_metal/imp_boss_metal_1..5.wav` | one | 0.63 / 0.78 / 0.16 / 0.97 / 0.87 | -18 / -17 / -18 / -16 / -19 | 180 / 182 / 98 / 1105 / 461 | K-scifi:impactMetal_000.ogg; K-scifi:impactMetal_003.ogg; K-scifi:impactMetal_002.ogg; oga:27-metal-audio-samples-sfx/dull_metal_collision_12_44k_32bit_stereo.wav; K-impact:impactBell_heavy_000.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_armour_ping/imp_armour_ping_1..6.wav` | one | 0.16 / 0.17 / 0.13 / 0.21 / 0.25 / 0.23 | -26 / -27 / -26 / -27 / -19 / -20 | 476 / 546 / 518 / 558 / 2357 / 2912 | K-impact:impactTin_medium_000.ogg; K-impact:impactTin_medium_001.ogg; K-impact:impactTin_medium_002.ogg; K-impact:impactTin_medium_003.ogg; K-impact:impactMetal_light_001.ogg; K-impact:impactMetal_light_002.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_world_metal/imp_world_metal_1..5.wav` | one | 0.21 / 0.54 / 0.65 / 0.49 / 0.53 | -21 / -26 / -25 / -26 / -24 | 2394 / 1015 / 1345 / 1231 / 1315 | K-impact:impactMetal_light_004.ogg; K-impact:impactPlate_light_000.ogg; K-impact:impactPlate_light_001.ogg; K-impact:impactPlate_light_002.ogg; K-impact:impactPlate_light_003.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_plate_drop/en_plate_drop_1..4.wav` | one | 2.82 / 2.92 / 0.61 / 0.29 | -15 / -13 / -20 / -19 | 5419 / 1435 / 1649 / 3600 | SSE:impact/metal_break_01.ogg; SSE:impact/metal_break_03.ogg; oga:100-cc0-sfx-2/sfx100v2_metal_hit_01.ogg; MTG:default_dug_metal.1.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/clamp_tear/clamp_tear_1..2.wav` | one | 2.96 / 2.96 | -9 / -8 | 3836 / 1377 | SSE:impact/metal_break_04.ogg; SSE:impact/metal_break_05.ogg | 2: source clips |

#### Energy impacts and shields

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_shield/imp_shield_1..5.wav` | one | 0.74 / 0.74 / 0.74 / 0.74 / 0.74 | -8 / -8 / -8 / -8 / -8 | 218 / 158 / 273 / 184 / 218 | K-scifi:forceField_000.ogg; K-scifi:forceField_001.ogg; K-scifi:forceField_002.ogg; K-scifi:forceField_003.ogg; K-scifi:forceField_004.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_energy/imp_energy_1..5.wav` | one | 0.22 / 1.54 / 1.38 / 0.37 / 0.46 | -19 / -18 / -11 / -10 / -14 | 498 / 724 / 185 / 669 / 252 | Warfork:plasmagun_strong_explosion.ogg; ESky:ion impact.wav; oga:electricity-game-sound-pack/shieldhit.wav; SSE:impact/space_blast_02.ogg; SSE:impact/space_blast_03.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/boss_shield_up/boss_shield_up_1..4.wav` | one | 1.19 / 1.57 / 1.03 / 1.03 | -8 / -13 / -9 / -11 | 117 / 159 / 186 / 220 | oga:50-free-scifi-soundfx-192khz-64-bit-24576kbps-wav/blg_energy_field_08.wav; oga:50-free-scifi-soundfx-192khz-64-bit-24576kbps-wav/blg_energy_field_12.wav; oga:space-ship-shield-sounds/space shield sounds - 4.wav; oga:space-ship-shield-sounds/space shield sounds - 1.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_shield_break/en_shield_break_1..3.wav` | one | 1.63 / 1.11 / 1.27 | -12 / -10 / -11 | 3109 / 92 / 958 | SSE:glass/shatter_01.ogg; oga:50-free-scifi-soundfx-192khz-64-bit-24576kbps-wav/blg_energy_field_16.wav; SSE:energy/powerdown_01.ogg | layer glass + powerdown |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/shield_loop/shield_loop_1..2.ogg` | loop | 5.2 / 10.0 | -26 / -26 | 118 / 99 | oga:seamless-energy-emission-loop/movingshield_sound.ogg; ESky:astral cetacean~.wav |  |

#### Soft and body impacts

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_beast/imp_beast_1..5.wav` | one | 0.43 / 0.40 / 0.54 / 0.46 / 0.54 | -16 / -16 / -17 / -17 / -16 | 253 / 267 / 242 / 264 / 227 | K-impact:impactPunch_medium_000.ogg; K-impact:impactPunch_medium_001.ogg; K-impact:impactPunch_medium_002.ogg; K-impact:impactPunch_medium_003.ogg; K-impact:impactPunch_medium_004.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_body_heavy/imp_body_heavy_1..5.wav` | one | 0.65 / 0.54 / 0.46 / 0.47 / 0.54 | -16 / -16 / -16 / -16 / -16 | 126 / 146 / 129 / 148 / 137 | K-impact:impactPunch_heavy_000.ogg; K-impact:impactPunch_heavy_001.ogg; K-impact:impactPunch_heavy_002.ogg; K-impact:impactPunch_heavy_003.ogg; K-impact:impactPunch_heavy_004.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_soft/imp_soft_1..5.wav` | one | 0.24 / 0.57 / 0.57 / 0.12 / 0.18 | -18 / -18 / -18 / -20 / -20 | 90 / 84 / 83 / 93 / 78 | K-impact:impactSoft_heavy_000.ogg; K-impact:impactSoft_heavy_001.ogg; K-impact:impactSoft_heavy_002.ogg; K-impact:impactSoft_medium_000.ogg; K-impact:impactSoft_medium_001.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_slime/imp_slime_1..5.wav` | one | 0.41 / 0.27 / 0.26 / 0.50 / 3.50 | -20 / -23 / -18 / -25 / -21 | 1491 / 2336 / 1612 / 3221 / 1714 | oga:80-cc0-creture-sfx-2/slime_02.ogg; oga:80-cc0-creture-sfx-2/slime_03.ogg; oga:80-cc0-creture-sfx-2/slime_07.ogg; K-scifi:slime_000.ogg; K-scifi:slime_001.ogg | comic splat, not gore. 5: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/jax_hurt_thud/jax_hurt_thud_1..5.wav` | one | 0.34 / 0.50 / 0.50 / 0.50 / 0.29 | -22 / -21 / -24 / -21 / -22 | 845 / 263 / 401 / 538 / 728 | oga:punch/qubodupPunch01.flac; oga:punch/qubodupPunch02.flac; oga:punch/qubodupPunch03.flac; oga:punch/qubodupPunch04.flac; oga:punch/qubodupPunch05.flac | body layer only; the yelp still has to be made |

#### Other impacts

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_stone/imp_stone_1..6.wav` | one | 0.94 / 0.87 / 0.80 / 0.25 / 0.83 / 0.50 | -18 / -19 / -21 / -20 / -20 / -20 | 128 / 167 / 178 / 174 / 109 / 767 | K-impact:impactMining_000.ogg; K-impact:impactMining_001.ogg; K-impact:impactMining_002.ogg; K-impact:impactMining_003.ogg; K-impact:impactMining_004.ogg; oga:impact/qubodupImpactStone.flac |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_world_wood/imp_world_wood_1..5.wav` | one | 0.33 / 0.33 / 0.33 / 0.78 / 0.40 | -24 / -24 / -24 / -22 / -19 | 193 / 185 / 235 / 199 / 156 | K-impact:impactWood_medium_000.ogg; K-impact:impactWood_medium_001.ogg; K-impact:impactWood_medium_002.ogg; K-impact:impactPlank_medium_000.ogg; K-impact:impactPlank_medium_001.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_world_dirt/imp_world_dirt_1..4.wav` | one | 0.27 / 0.28 / 0.28 / 0.25 | -28 / -21 / -26 / -24 | 7343 / 7615 / 7825 / 5458 | MTG:default_gravel_dug.1.ogg; MTG:default_gravel_dug.2.ogg; MTG:default_gravel_dug.3.ogg; MTG:default_gravel_dig.1.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/slam_heavy/slam_heavy_1..5.wav` | one | 1.32 / 0.65 / 3.14 / 3.22 / 0.44 | -12 / -14 / -10 / -12 / -14 | 231 / 267 / 91 / 84 / 105 | SSE:robot/mech_03.ogg; oga:moving-boulder/boulder_drop_0.ogg; SFXKit:cinematic-slam-massive.wav; SFXKit:cinematic-metal-massive.wav; oga:80-cc0-creture-sfx-2/stomp_01.ogg | layer with exp_sub_layer. 2: source clips |

#### Footsteps

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_grass/foot_grass_1..6.wav` | one | 0.07 / 0.11 / 0.69 / 0.67 / 0.59 / 0.85 | -32 / -33 / -35 / -36 / -35 / -32 | 271 / 487 / 439 / 260 / 269 / 1361 | K-impact:footstep_grass_000.ogg; K-impact:footstep_grass_001.ogg; K-impact:footstep_grass_002.ogg; K-impact:footstep_grass_003.ogg; K-impact:footstep_grass_004.ogg; SSE:footsteps/grass_03.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_dirt/foot_dirt_1..6.wav` | one | 0.21 / 0.23 / 0.21 / 0.25 / 0.21 / 0.20 | -31 / -29 / -32 / -30 / -32 / -29 | 494 / 597 / 521 / 572 / 534 / 316 | K-rpg:footstep00.ogg; K-rpg:footstep01.ogg; K-rpg:footstep02.ogg; K-rpg:footstep03.ogg; K-rpg:footstep07.ogg; K-rpg:footstep09.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_stone/foot_stone_1..6.wav` | one | 0.36 / 0.35 / 0.33 / 0.32 / 0.33 / 0.34 | -27 / -28 / -26 / -27 / -26 / -26 | 1961 / 2353 / 2461 / 2314 / 2688 / 2559 | oga:fantozzis-footsteps-grasssand-stone/Fantozzi-StoneL1.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-StoneR1.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-StoneL2.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-StoneR2.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-StoneL3.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-StoneR3.flac |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_sand/foot_sand_1..6.wav` | one | 0.44 / 0.40 / 0.32 / 0.33 / 0.30 / 0.33 | -30 / -32 / -30 / -32 / -33 / -29 | 3663 / 3314 / 2940 / 2688 / 3809 / 3299 | oga:fantozzis-footsteps-grasssand-stone/Fantozzi-SandL1.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-SandR1.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-SandL2.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-SandR2.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-SandL3.flac; oga:fantozzis-footsteps-grasssand-stone/Fantozzi-SandR3.flac |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_metal/foot_metal_1..6.wav` | one | 0.25 / 0.17 / 0.23 / 0.54 / 0.55 / 0.56 | -30 / -30 / -31 / -30 / -29 / -32 | 586 / 619 / 716 / 551 / 1147 / 721 | MTG:default_metal_footstep.1.ogg; MTG:default_metal_footstep.2.ogg; MTG:default_metal_footstep.3.ogg; Warfork:ft_step_met1.ogg; Warfork:ft_step_met2.ogg; Warfork:ft_step_met3.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_snow/foot_snow_1..6.wav` | one | 0.37 / 0.37 / 0.37 / 0.37 / 0.37 / 0.27 | -30 / -27 / -27 / -31 / -31 / -26 | 509 / 308 / 261 / 295 / 259 / 471 | K-impact:footstep_snow_000.ogg; K-impact:footstep_snow_001.ogg; K-impact:footstep_snow_002.ogg; K-impact:footstep_snow_003.ogg; K-impact:footstep_snow_004.ogg; MTG:default_snow_footstep.1.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_wood/foot_wood_1..5.wav` | one | 0.06 / 0.25 / 0.25 / 0.25 / 0.06 | -28 / -31 / -30 / -32 / -26 | 111 / 112 / 101 / 114 / 93 | K-impact:footstep_wood_000.ogg; K-impact:footstep_wood_001.ogg; K-impact:footstep_wood_002.ogg; K-impact:footstep_wood_003.ogg; K-impact:footstep_wood_004.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_glass/foot_glass_1..5.wav` | one | 0.23 / 0.21 / 0.21 / 0.21 / 0.21 | -31 / -31 / -30 / -31 / -31 | 1494 / 1706 / 1538 / 1482 / 1311 | K-impact:impactGlass_light_000.ogg; K-impact:impactGlass_light_001.ogg; K-impact:impactGlass_light_002.ogg; K-impact:impactGlass_light_003.ogg; K-impact:impactGlass_light_004.ogg | glass tap; layer over foot_stone |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_water/foot_water_1..6.wav` | one | 0.25 / 0.34 / 0.34 / 0.20 / 0.23 / 0.40 | -28 / -26 / -28 / -33 / -33 / -31 | 4345 / 3641 / 4026 / 724 / 864 / 1420 | oga:100-cc0-sfx-2/sfx100v2_footstep_wet_01.ogg; oga:100-cc0-sfx-2/sfx100v2_footstep_wet_02.ogg; oga:100-cc0-sfx-2/sfx100v2_footstep_wet_03.ogg; oga:40-cc0-water-splash-slime-sfx/splash_09.ogg; oga:40-cc0-water-splash-slime-sfx/splash_10.ogg; oga:25-cc0-mud-sfx/mud_05.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/foot_carpet/foot_carpet_1..3.wav` | one | 0.17 / 0.14 / 0.14 | -37 / -33 / -37 | 329 / 434 / 289 | K-impact:footstep_carpet_000.ogg; K-impact:footstep_carpet_001.ogg; K-impact:footstep_carpet_003.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_step_heavy/en_step_heavy_1..4.wav` | one | 1.66 / 0.59 / 0.81 / 0.56 | -19 / -18 / -16 / -25 | 270 / 196 / 96 / 401 | SSE:robot/mech_02.ogg; oga:mech-stomp-step-sound/stomp.flac; SSE:impact/blast_low_02.ogg; K-impact:impactPlate_heavy_004.ogg | 2: source only 22050 Hz |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/cloth_move/cloth_move_1..6.wav` | one | 0.51 / 0.34 / 0.46 / 0.38 / 0.24 / 0.35 | -36 / -32 / -33 / -33 / -34 / -36 | 561 / 661 / 371 / 1123 / 10676 / 10774 | K-rpg:cloth1.ogg; K-rpg:cloth2.ogg; K-rpg:cloth3.ogg; K-rpg:cloth4.ogg; K-rpg:beltHandle1.ogg; K-rpg:beltHandle2.ogg |  |

#### Jumps, landings, movement

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/land_soft/land_soft_1..4.wav` | one | 0.13 / 0.14 / 0.29 / 0.21 | -25 / -25 / -27 / -28 | 79 / 80 / 178 / 3118 | K-impact:impactSoft_medium_002.ogg; K-impact:impactSoft_medium_003.ogg; K-rpg:dropLeather.ogg; K-rpg:handleSmallLeather2.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/land_hard/land_hard_1..4.wav` | one | 0.25 / 0.50 / 0.16 / 0.43 | -20 / -19 / -26 / -20 | 67 / 80 / 456 / 768 | K-impact:impactSoft_heavy_003.ogg; K-impact:impactSoft_heavy_004.ogg; K-impact:impactGeneric_light_000.ogg; oga:platformer-sounds-terminal-interaction-door-shots-bang-and-footsteps/landing.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/jax_jump_spring/jax_jump_spring_1..4.wav` | one | 0.21 / 0.18 / 0.27 / 0.09 | -24 / -18 / -19 / -16 | 487 / 514 / 1012 / 593 | oga:25-sounds-from-avalanche-minigame/jump.ogg; oga:pond-pals-sfx-pack/sfx_player_jump.wav; oga:80-cc0-creature-sfx/cute_07.ogg; oga:slime-jump-effect/slime_jump.wav | playful spring layer; froggy voice still to make |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/jax_double_jump/jax_double_jump_1..3.wav` | one | 0.38 / 0.17 / 0.61 | -15 / -16 / -18 | 620 / 1775 / 1589 | K-digital:phaseJump3.ogg; Barty:fs393811.ogg; SFXKit:appear-poof.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/jax_dash/jax_dash_1..4.wav` | one | 0.40 / 0.42 / 0.29 / 0.62 | -20 / -17 / -18 / -18 | 59 / 384 / 392 / 2668 | Barty:fs830856.ogg; Barty:whoosh.ogg; Warfork:dash_1.ogg; SonicPi:perc_swoosh.flac |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/mach_jumppad/mach_jumppad_1..3.wav` | one | 0.93 / 1.00 / 1.41 | -15 / -14 / -14 | 1673 / 762 / 1243 | Warfork:jumppad.ogg; Warfork:launchpad.ogg; Luanti:sounds_boing.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/jax_glider_open/jax_glider_open_1..2.wav` | one | 0.33 / 0.82 | -18 / -18 | 248 / 414 | oga:large-wings-flap/wings_flap_large.flac; SSE:bat/wings_short_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/glider_loop/glider_loop_1..2.ogg` | loop | 6.0 / 3.0 | -24 / -24 | 418 / 528 | oga:wind-whoosh-loop/wind woosh loop.ogg; SSE:air/loop_short_01.ogg |  |

#### Melee whooshes

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wpn_hammer_swing/wpn_hammer_swing_1..6.wav` | one | 0.20 / 0.54 / 0.29 / 0.41 / 0.32 / 0.39 | -24 / -20 / -21 / -22 / -23 / -19 | 741 / 675 / 1063 / 289 / 330 / 471 | oga:battle-sound-effects/swish_2.wav; oga:battle-sound-effects/swish_3.wav; oga:battle-sound-effects/swish_4.wav; oga:swish-bamboo-stick-weapon-swhoshes/swosh-05.flac; oga:swish-bamboo-stick-weapon-swhoshes/swosh-08.flac; oga:swish-bamboo-stick-weapon-swhoshes/swosh-15.flac |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/swing_light/swing_light_1..6.wav` | one | 0.26 / 0.22 / 0.36 / 0.10 / 0.13 / 0.14 | -23 / -19 / -20 / -22 / -19 / -21 | 454 / 2255 / 1482 / 583 / 228 / 297 | Luanti:sounds_woosh_01.ogg; Luanti:sounds_woosh_02.ogg; Luanti:sounds_woosh_04.ogg; oga:swishes-sound-pack/swish-10.wav; oga:swishes-sound-pack/swish-7.wav; oga:swishes-sound-pack/swish-9.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/swing_heavy/swing_heavy_1..5.wav` | one | 0.67 / 0.74 / 0.53 / 1.84 / 0.22 | -16 / -16 / -15 / -15 / -18 | 302 / 307 / 606 / 259 / 308 | oga:swish-bamboo-stick-weapon-swhoshes/swosh-29.flac; oga:swish-bamboo-stick-weapon-swhoshes/swosh-33.flac; Luanti:sounds_woosh_03.ogg; SonicPi:ambi_swoosh.flac; oga:swish-bamboo-stick-weapon-swhoshes/swosh-35.flac |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_whoosh/ui_whoosh_1..3.wav` | one | 0.23 / 0.50 / 0.93 | -26 / -23 / -23 | 1705 / 1365 / 1070 | SFXKit:whoosh-fast-soft.wav; SFXKit:whoosh-medium-soft.wav; SFXKit:whoosh-slow-soft.wav |  |

#### Robots: servos and beeps

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/servo_turn/servo_turn_1..6.wav` | one | 0.86 / 1.18 / 1.37 / 1.32 / 0.89 / 0.97 | -22 / -18 / -20 / -21 / -21 / -23 | 1799 / 1466 / 10436 / 10438 / 4523 / 4020 | SSE:misc/servo_02.ogg; SSE:robot/movement_01.ogg; oga:robotic-transformations/ROBOTIC_Transformation_Insect_01_Servos_Clicks_Digital_stereo.wav; oga:robotic-transformations/ROBOTIC_Transformation_Insect_02_Servos_Clicks_Digital_stereo.wav; SonicPi:mehackit_robot1.flac; SonicPi:mehackit_robot2.flac |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/servo_loop/servo_loop_1..3.ogg` | loop | 2.2 / 5.2 / 2.2 | -26 / -26 / -26 | 2246 / 968 / 507 | SSE:misc/servo_short_02.ogg; SSE:misc/servo_03.ogg; SSE:robot/movement_short_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_alert_robot/en_alert_robot_1..6.wav` | one | 0.45 / 1.22 / 1.00 / 0.90 / 0.80 / 0.81 | -19 / -16 / -16 / -15 / -12 / -16 | 1324 / 3180 / 3950 / 3404 / 940 / 314 | SonicPi:mehackit_robot7.flac; SonicPi:mehackit_robot3.flac; SonicPi:glitch_robot1.flac; SonicPi:glitch_robot2.flac; Luanti:sounds_robot_02.ogg; SSE:robot/droid_03.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_robot_pain/en_robot_pain_1..5.wav` | one | 0.47 / 0.43 / 0.44 / 0.62 / 0.44 | -17 / -15 / -16 / -18 / -14 | 1836 / 675 / 1417 / 506 / 657 | Warfork:pain25.ogg; Warfork:pain50.ogg; Warfork:pain75.ogg; Warfork:pain100.ogg; Warfork:fall_1.ogg | a robot character voiced for Warfork. 2: source clips. 5: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_die_robot/en_die_robot_1..5.wav` | one | 0.96 / 0.92 / 1.45 / 1.99 / 1.61 | -14 / -14 / -15 / -13 / -11 | 705 / 763 / 230 / 1413 / 1519 | Warfork:death.ogg; SSE:energy/powerdown_02.ogg; SSE:energy/powerdown_04.ogg; oga:electricity-game-sound-pack/powerdown.wav; Warfork:falldeath.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/pip_chirp/pip_chirp_1..7.wav` | one | 0.19 / 0.16 / 0.23 / 0.30 / 0.18 / 0.33 / 0.33 | -21 / -19 / -18 / -15 / -22 / -17 / -16 | 1785 / 590 / 495 / 487 / 873 / 289 / 435 | oga:50-cc0-retro-synth-sfx/synth_beep_01.ogg; oga:50-cc0-retro-synth-sfx/synth_beep_02.ogg; oga:50-cc0-retro-synth-sfx/synth_beep_03.ogg; SS14:locator_beep.ogg; SonicPi:elec_blip2.flac; K-digital:pepSound1.ogg; K-digital:pepSound3.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/computer_beeps/computer_beeps_1..6.wav` | one | 0.11 / 0.19 / 0.13 / 0.19 / 0.22 / 0.27 | -22 / -23 / -23 / -24 / -20 / -21 | 5069 / 3511 / 2995 / 4296 / 286 / 270 | oga:50-cc0-sci-fi-sfx/terminal_01.ogg; oga:50-cc0-sci-fi-sfx/terminal_05.ogg; oga:50-cc0-sci-fi-sfx/terminal_06.ogg; oga:50-cc0-sci-fi-sfx/terminal_08.ogg; SSE:computer/chime_01.ogg; SSE:computer/chime_02.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/tell_target/tell_target_1..3.wav` | one | 0.30 / 0.14 / 0.07 | -9 / -10 / -10 | 487 / 376 / 519 | SS14:locator_beep.ogg; K-digital:twoTone1.ogg; SS14:quickbeep.ogg | repeat three times faster, then lock |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/robot_clicks/robot_clicks_1..3.wav` | one | 2.96 / 0.35 / 0.80 | -27 / -35 / -27 | 6231 / 6188 / 6060 | SSE:misc/relay_short_02.ogg; BenB:bb_Smol_Mechanisms_May/Click Button 1.wav; BenB:bb_Smol_Mechanisms_May/Cable Coiler 1.wav |  |

#### Creature noises

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/creature_cute/creature_cute_1..10.wav` | one | 0.38 / 0.45 / 0.59 / 0.50 / 0.48 / 0.41 / 0.27 / 0.35 / 0.57 / 0.45 | -17 / -17 / -20 / -16 / -17 / -17 / -18 / -18 / -15 / -16 | 1053 / 768 / 917 / 1748 / 1604 / 1104 / 1012 / 695 / 1068 / 738 | oga:80-cc0-creature-sfx/cute_01.ogg; oga:80-cc0-creature-sfx/cute_02.ogg; oga:80-cc0-creature-sfx/cute_03.ogg; oga:80-cc0-creature-sfx/cute_04.ogg; oga:80-cc0-creature-sfx/cute_05.ogg; oga:80-cc0-creature-sfx/cute_06.ogg; oga:80-cc0-creature-sfx/cute_07.ogg; oga:80-cc0-creature-sfx/cute_08.ogg; oga:80-cc0-creature-sfx/cute_09.ogg; oga:80-cc0-creature-sfx/cute_10.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/creature_bug/creature_bug_1..5.wav` | one | 0.23 / 0.44 / 0.33 / 0.22 / 0.32 | -25 / -26 / -22 / -22 / -24 | 3051 / 4381 / 3295 / 3999 / 3215 | oga:80-cc0-creature-sfx/bug_01.ogg; oga:80-cc0-creature-sfx/bug_02.ogg; oga:80-cc0-creature-sfx/bug_04.ogg; oga:80-cc0-creture-sfx-2/bug_06.ogg; oga:80-cc0-creture-sfx-2/bug_10.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_voice_rimeback/en_voice_rimeback_1..5.wav` | one | 1.06 / 1.16 / 1.08 / 1.46 / 1.12 | -10 / -14 / -20 / -19 / -19 | 487 / 621 / 923 / 989 / 903 | Luanti:sounds_bear_01.ogg; Luanti:sounds_bear_02.ogg; Luanti:sounds_gorilla_snarl_01.ogg; Luanti:sounds_gorilla_snarl_02.ogg; Luanti:sounds_gorilla_grunt.ogg | big furry |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_voice_duneborer/en_voice_duneborer_1..5.wav` | one | 0.88 / 1.73 / 1.49 / 0.93 / 0.71 | -16 / -15 / -16 / -20 / -20 | 1567 / 2801 / 386 / 1331 / 1500 | SS14:vox_chitter.ogg; oga:small-dino-raspy-calls/small_dino_raspy_calls.mp3; oga:alien-sounds/alien_sucker2.flac; oga:80-cc0-creature-sfx/burble_01.ogg; oga:80-cc0-creature-sfx/burble_02.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_voice_duskhound/en_voice_duskhound_1..4.wav` | one | 0.29 / 0.26 / 0.53 / 1.68 | -19 / -17 / -13 / -13 | 742 / 1734 / 512 / 541 | oga:80-cc0-creature-sfx/barking_01.ogg; oga:80-cc0-creature-sfx/barking_02.ogg; oga:80-cc0-creature-sfx/howl.ogg; Luanti:sounds_tiger_snarl_04.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_voice_magmite/en_voice_magmite_1..5.wav` | one | 0.42 / 0.35 / 0.52 / 0.43 / 0.56 | -14 / -14 / -11 / -16 / -15 | 413 / 466 / 218 / 430 / 313 | oga:80-cc0-creature-sfx/troll_02.ogg; oga:80-cc0-creature-sfx/troll_03.ogg; oga:80-cc0-creature-sfx/grunt_02.ogg; oga:80-cc0-creature-sfx/grunt_03.ogg; oga:80-cc0-creature-sfx/misc_09.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_voice_golem/en_voice_golem_1..4.wav` | one | 0.52 / 0.40 / 0.40 / 0.86 | -15 / -11 / -14 / -17 | 184 / 235 / 146 / 160 | oga:80-cc0-creture-sfx-2/grunt_06.ogg; oga:80-cc0-creture-sfx-2/grunt_08.ogg; oga:80-cc0-creture-sfx-2/grunt_09.ogg; oga:80-cc0-rpg-sfx/creature_roar_02.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/beast_roar_big/beast_roar_big_1..5.wav` | one | 4.00 / 4.00 / 4.00 / 4.00 / 1.39 | -14 / -13 / -15 / -8 / -10 | 150 / 298 / 238 / 441 / 257 | oga:cc0-deep-monster-roar/monster_roar.wav; oga:t-rex-calls/t-rex_calls.mp3; SSE:dragon/roar_01.ogg; SSE:bear/roar_01.ogg; Luanti:sounds_lion_bellow.ogg | pitch up a little and add wobble to keep it friendly. 1: cut to 4s. 2: cut to 4s. 3: cut to 4s. 4: cut to 4s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/beast_spit/beast_spit_1..3.wav` | one | 0.34 / 0.54 / 0.25 | -22 / -16 / -18 | 3906 / 2592 / 2972 | oga:80-cc0-creature-sfx/spit_01.ogg; oga:80-cc0-creature-sfx/spit_02.ogg; oga:80-cc0-creature-sfx/spit_03.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wings_flap/wings_flap_1..3.wav` | one | 0.77 / 0.82 / 0.52 | -24 / -20 / -22 | 1918 / 410 / 109 | SS14:moth_flap.ogg; SSE:bat/wings_short_02.ogg; SSE:dragon/wings_short_01.ogg |  |

#### Engines and thrusters

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ship_engine/ship_engine_1..3.ogg` | loop | 5.0 / 5.0 / 4.2 | -22 / -22 / -22 | 722 / 596 / 136 | K-scifi:spaceEngineLarge_001.ogg; K-scifi:spaceEngineLarge_004.ogg; K-scifi:spaceEngineLow_001.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ship_afterburner/ship_afterburner_1..3.ogg` | loop | 1.9 / 3.0 / 5.0 | -20 / -20 / -20 | 629 / 560 / 913 | ESky:afterburner~.wav; ESky:ionic afterburner~.wav; K-scifi:spaceEngineLarge_003.ogg | 1: source clips. 2: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/hover_drone/hover_drone_1..3.ogg` | loop | 4.2 / 5.0 / 5.0 | -24 / -24 / -24 | 135 / 229 / 342 | K-scifi:spaceEngineSmall_000.ogg; K-scifi:spaceEngineSmall_002.ogg; K-scifi:spaceEngineSmall_003.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/hornet_loop/hornet_loop_1..3.ogg` | loop | 1.2 / 1.3 / 5.7 | -24 / -24 / -24 | 415 / 302 / 198 | oga:propeller-cartoon-loop/propeller_cartoon_loop.wav; Luanti:sounds_helicopter.ogg; oga:weird-helicopter-like-sound/weird_helicopter_sound.mp3 |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/engine_big/engine_big_1..4.ogg` | loop | 4.2 / 4.2 / 5.0 / 7.1 | -22 / -22 / -22 / -22 | 159 / 165 / 769 / 347 | K-scifi:spaceEngineLow_000.ogg; K-scifi:spaceEngineLow_003.ogg; Luanti:sounds_vehicle_motor_idle.ogg; oga:steamboat-engine-sound/steamboat_engine.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/jet_boots/jet_boots_1..3.ogg` | loop | 4.2 / 4.2 / 4.2 | -24 / -24 / -24 | 1262 / 1690 / 2963 | K-scifi:thrusterFire_000.ogg; K-scifi:thrusterFire_002.ogg; K-scifi:thrusterFire_004.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ship_launch/ship_launch_1..3.wav` | one | 2.98 / 2.36 / 1.64 | -9 / -10 / -14 | 123 / 86 / 273 | ESky:takeoff.wav; ESky:remnant launch.wav; ESky:korath launch.wav | 1: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ship_land/ship_land_1..2.wav` | one | 3.48 / 1.41 | -17 / -14 | 1226 / 414 | ESky:landing.wav; ESky:human launch.wav | 2: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ship_jump/ship_jump_1..2.wav` | one | 4.55 / 4.65 | -9 / -5 | 347 / 332 | ESky:jump drive.wav; ESky:hyperdrive.wav | 1: source clips. 2: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/raider_pass/raider_pass_1..4.wav` | one | 1.26 / 1.11 / 1.35 / 1.54 | -16 / -16 / -14 / -14 | 241 / 595 / 242 / 324 | oga:50-free-scifi-soundfx-192khz-64-bit-24576kbps-wav/blg_alien_starship_flyby_01.wav; oga:50-free-scifi-soundfx-192khz-64-bit-24576kbps-wav/blg_alien_starship_flyby_04.wav; oga:50-free-scifi-soundfx-192khz-64-bit-24576kbps-wav/blg_alien_starship_flyby_07.wav; oga:50-free-scifi-soundfx-192khz-64-bit-24576kbps-wav/blg_alien_starship_flyby_09.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/boss_wake_machine/boss_wake_machine_1..3.wav` | one | 1.80 / 1.85 / 0.96 | -16 / -13 / -12 | 1882 / 1247 / 866 | oga:car-engine-start-up-02/engine_start_up_01.wav; oga:car-sound-effects-pack-low-quality/Car_Engine_Start_Up.ogg; SS14:reclaimer_startup.ogg | 2: source clips. 3: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/mach_shutdown/mach_shutdown_1..3.wav` | one | 3.50 / 2.19 / 1.89 | -10 / -14 / -18 | 68 / 1119 / 1125 | SSE:energy/powerdown_05.ogg; oga:machine-shutting-down/MachinePowerOff.ogg; oga:car-sound-effects-pack-low-quality/Car_Engine_Turning_Off.ogg | 1: cut to 3.5s |

#### Doors, switches, machinery

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/mach_door_scifi/mach_door_scifi_1..5.wav` | one | 0.73 / 1.22 / 2.05 / 3.00 / 1.56 | -15 / -14 / -13 / -16 / -14 | 1544 / 1167 / 981 / 289 / 1502 | SSE:door/auto_02.ogg; SSE:door/airlock_01.ogg; oga:various-sound-effects-0/powered_door.wav; oga:old-elevator-door/old_elevator_door.mp3; Warfork:door_start.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/mach_door_hydraulic/mach_door_hydraulic_1..3.wav` | one | 2.96 / 2.94 / 3.50 | -10 / -14 / -15 | 347 / 211 / 253 | SSE:door/hydraulic_short_01.ogg; SSE:door/hydraulic_short_02.ogg; SSE:door/auto_03.ogg | 3: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/mach_door_stop/mach_door_stop_1..3.wav` | one | 0.92 / 0.83 / 0.49 | -16 / -12 / -24 | 195 / 1359 / 527 | Warfork:door_stop.ogg; oga:iron-door/iron_door_0.ogg; K-impact:impactPlate_heavy_000.ogg | 1: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/mach_door_stone/mach_door_stone_1..3.wav` | one | 1.42 / 0.68 / 1.49 | -15 / -16 / -15 | 194 / 195 / 371 | oga:stone-door/stone_door.ogg; oga:moving-boulder/move_boulder_0.ogg; oga:various-sound-effects-0/break_stone.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/mach_lift/mach_lift_1..2.ogg` | loop | 1.5 / 1.4 | -24 / -24 | 126 / 115 | Warfork:elevator_move.ogg; oga:enginemechanic-working-sound/loop.flac | 1: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/mach_crank/mach_crank_1..3.wav` | one | 1.95 / 1.29 / 1.48 | -18 / -22 / -17 | 6009 / 2752 / 2064 | BenB:bb_Smol_Mechanisms_May/Ratchet Harsh 1.wav; oga:chain-winch-sounds/winch - Marker #5.wav; oga:platformer-sounds-terminal-interaction-door-shots-bang-and-footsteps/cogs.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/switch_flip/switch_flip_1..5.wav` | one | 0.34 / 0.27 / 0.36 / 1.37 / 0.09 | -25 / -24 / -26 / -20 / -23 | 3218 / 3017 / 4843 / 2315 / 772 | oga:sfx-circuit-breaker/switch on.wav; oga:sfx-circuit-breaker/switch off.wav; oga:10-clicks-and-switches/click.2.ogg; SSE:energy/breaker_01.ogg; SFXKit:mechanical-switch-heavy.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/clamp_lock/clamp_lock_1..3.wav` | one | 0.47 / 0.55 / 0.46 | -18 / -17 / -18 | 4358 / 535 / 706 | oga:100-cc0-metal-and-wood-sfx/metal_close_01.ogg; K-rpg:doorClose_4.ogg; SFXKit:mechanical-lock-heavy.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/machine_hum/machine_hum_1..5.ogg` | loop | 10.0 / 10.0 / 10.0 / 2.2 / 6.7 | -28 / -28 / -28 / -28 / -28 | 110 / 244 / 213 / 64 / 320 | BenB:bb_Fans_and_Drones_Jul/Large Fan.wav; BenB:bb_Fans_and_Drones_Jul/Refridgerator.wav; BenB:bb_Fans_and_Drones_Jul/Air Vent.wav; SSE:machine/generator_loop_short_01.ogg; oga:airvent-loop/airvent-large-loop.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/steam_vent/steam_vent_1..3.wav` | one | 3.50 / 1.35 / 3.50 | -14 / -15 / -16 | 7342 / 8087 / 279 | SSE:misc/steam_01.ogg; SSE:misc/steam_03.ogg; SS14:gas_vent.ogg | 1: cut to 3.5s. 3: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/alarm/alarm_1..4.wav` | one | 0.59 / 1.42 / 0.12 / 1.65 | -17 / -12 / -13 / -17 | 2346 / 1091 / 382 / 1545 | Warfork:timer_ploink.wav; oga:short-alarm/alarm_0.ogg; SSE:alarm/warning_02.ogg; oga:50-free-scifi-soundfx-192khz-64-bit-24576kbps-wav/blg_warning_alarm_01.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/arena_horn/arena_horn_1..3.wav` | one | 0.56 / 2.32 / 2.03 | -10 / -10 / -13 | 686 / 875 / 813 | Luanti:sounds_vehicle_horn_02.ogg; oga:steam-whistle/steam_whistle.wav; oga:steam-whistle/steamwhistle_0.wav |  |

#### UI

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_hover/ui_hover_1..3.wav` | one | 0.04 / 0.07 / 0.10 | -33 / -31 / -38 | 1847 / 1276 / 1626 | K-ui:rollover2.ogg; K-ui:rollover4.ogg; K-interface:click_001.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_click/ui_click_1..4.wav` | one | 0.01 / 0.01 / 0.04 / 0.19 | -22 / -20 / -23 / -27 | 1953 / 522 / 1237 / 721 | K-interface:click_002.ogg; K-interface:click_005.ogg; K-interface:select_002.ogg; K-interface:drop_002.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_back/ui_back_1..2.wav` | one | 0.09 / 0.09 | -27 / -27 | 384 / 463 | K-interface:back_002.ogg; K-interface:back_004.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_open/ui_open_1..2.wav` | one | 0.38 / 0.22 | -21 / -21 | 343 / 344 | K-interface:maximize_006.ogg; K-interface:maximize_008.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_close/ui_close_1..2.wav` | one | 0.37 / 0.21 | -21 / -21 | 344 / 345 | K-interface:minimize_006.ogg; K-interface:minimize_008.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_confirm/ui_confirm_1..3.wav` | one | 0.29 / 0.54 / 1.16 | -17 / -17 / -16 | 502 / 1847 / 1243 | K-interface:confirmation_001.ogg; K-interface:confirmation_002.ogg; oga:chimey-ui-sounds/Chime_Confirm.mp3 |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_denied/ui_denied_1..3.wav` | one | 0.10 / 0.14 / 0.19 | -24 / -30 / -22 | 1008 / 413 / 582 | K-interface:error_004.ogg; K-interface:error_008.ogg; K-interface:error_007.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_tick/ui_tick_1..3.wav` | one | 0.04 / 0.02 / 0.01 | -25 / -26 / -25 | 3490 / 9075 / 2199 | K-interface:tick_004.ogg; K-interface:tick_002.ogg; K-interface:click_003.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_buy/ui_buy_1..2.wav` | one | 0.71 / 0.45 | -26 / -26 | 7502 / 4676 | K-rpg:handleCoins.ogg; oga:80-cc0-rpg-sfx/item_coins_03.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_page/ui_page_1..3.wav` | one | 0.64 / 0.36 / 0.20 | -33 / -34 / -34 | 4888 / 4730 / 5490 | K-rpg:bookFlip1.ogg; K-rpg:bookFlip2.ogg; K-rpg:bookFlip3.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_save/ui_save_1..1.wav` | one | 1.12 | -19 | 779 | oga:chimey-ui-sounds/Chime_Save.mp3 |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/ui_click_tactile/ui_click_tactile_1..5.wav` | one | 0.06 / 0.35 / 0.06 / 0.06 / 0.20 | -31 / -35 / -35 / -30 / -33 | 5432 / 5805 / 2703 / 8858 / 3114 | BenB:bb_Smol_Mechanisms_May/Click Button 2.wav; BenB:bb_Smol_Mechanisms_May/Click Button 3.wav; K-ui:click3.ogg; K-ui:mouseclick1.ogg; oga:10-clicks-and-switches/click.3.ogg |  |

#### Coins, pickups, power-ups

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/pick_coin/pick_coin_1..6.wav` | one | 0.56 / 0.28 / 0.29 / 0.31 / 0.10 / 0.34 | -17 / -21 / -23 / -21 / -22 / -19 | 10542 / 8368 / 11458 / 10778 / 12968 / 12034 | oga:rpg-sound-pack/coin.wav; oga:rpg-sound-pack/coin3.wav; oga:12-coin-sound-effects/coin.10.ogg; oga:12-coin-sound-effects/coin.2.ogg; oga:12-coin-sound-effects/coin.7.ogg; oga:12-coin-sound-effects/coin.3.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/pick_health/pick_health_1..3.wav` | one | 0.90 / 0.93 / 0.85 | -17 / -16 / -21 | 2539 / 2244 / 1072 | Warfork:health_25.ogg; Warfork:health_50.ogg; oga:level-up-power-up-coin-get-13-sounds/Rise03.aif |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/pick_thorns/pick_thorns_1..3.wav` | one | 0.35 / 0.42 / 0.29 | -24 / -24 / -23 | 2679 / 2898 / 3046 | Warfork:ammo_pickup.ogg; oga:80-cc0-rpg-sfx/item_wood_01.ogg; oga:80-cc0-rpg-sfx/item_wood_03.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/pick_item/pick_item_1..3.wav` | one | 0.41 / 0.42 / 0.61 | -22 / -22 / -15 | 3886 / 4016 / 1365 | Warfork:armor_shard.ogg; Warfork:armor_green.ogg; SFXKit:notification-success-sparkle.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/pick_quest/pick_quest_1..3.wav` | one | 0.49 / 0.94 / 0.22 | -12 / -14 / -25 | 1201 / 1410 / 1580 | K-interface:confirmation_004.ogg; SFXKit:notification-success-chime.wav; oga:80-cc0-rpg-sfx/item_gem_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/power_up/power_up_1..5.wav` | one | 0.97 / 0.65 / 0.38 / 2.58 / 0.50 | -15 / -15 / -12 / -15 / -8 | 2535 / 2147 / 3552 / 596 / 1245 | K-digital:powerUp1.ogg; K-digital:powerUp12.ogg; K-digital:powerUp10.ogg; Warfork:quad_pickup.ogg; oga:50-cc0-retro-synth-sfx/power_up_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/sparkle/sparkle_1..4.wav` | one | 0.95 / 1.11 / 0.51 / 1.34 | -22 / -22 / -25 / -22 | 1950 / 1648 / 5784 / 1329 | SFXKit:shimmer-long-soft.wav; SFXKit:shimmer-medium-soft.wav; SFXKit:shimmer-short-sparkle.wav; SSE:aura/shimmer_02.ogg |  |

#### Glass, crystal, ice

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/glass_break/glass_break_1..5.wav` | one | 0.38 / 1.63 / 1.11 / 0.77 / 0.48 | -18 / -13 / -15 / -14 / -16 | 3031 / 3109 / 2962 / 7363 / 5629 | SSE:glass/break_02.ogg; SSE:glass/shatter_01.ogg; oga:glass-break/glass_breaking.wav; oga:75-cc0-breaking-falling-hit-sfx/bfh1_glass_breaking_06.ogg; oga:75-cc0-breaking-falling-hit-sfx/bfh1_glass_breaking_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/imp_crystal/imp_crystal_1..5.wav` | one | 0.54 / 0.54 / 0.54 / 0.24 / 0.17 | -25 / -24 / -25 / -26 / -24 | 580 / 688 / 517 / 312 / 414 | K-impact:impactGlass_medium_000.ogg; K-impact:impactGlass_medium_001.ogg; K-impact:impactGlass_medium_002.ogg; K-impact:impactGlass_heavy_000.ogg; K-impact:impactGlass_heavy_003.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/crystal_break/crystal_break_1..4.wav` | one | 1.11 / 0.77 / 0.86 / 1.29 | -14 / -12 / -17 / -15 | 5264 / 6096 / 5936 / 4194 | oga:ice-breakingshattering/LedasLuzta33.ogg; oga:ice-breakingshattering/LedasLuzta5.ogg; oga:ice-breakingshattering/LedasLuzta4.ogg; SSE:glass/shatter_02.ogg | layer with a tuned bell |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/crystal_ring/crystal_ring_1..4.wav` | one | 3.14 / 3.50 / 0.65 / 0.28 | -14 / -19 / -26 / -22 | 739 / 2331 / 422 / 1894 | SonicPi:ambi_glass_rub.flac; SonicPi:perc_bell2.flac; K-impact:impactBell_heavy_003.ogg; K-interface:glass_001.ogg | 2: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_freeze/en_freeze_1..3.wav` | one | 1.93 / 1.88 / 1.25 | -18 / -18 / -28 | 2809 / 2775 / 6086 | oga:freeze-spell-0/freeze.wav; SSE:ice/freeze_01.ogg; oga:ice-spells/coldsnap.wav |  |

#### Water

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/swim_enter/swim_enter_1..5.wav` | one | 0.41 / 0.92 / 1.07 / 0.97 / 1.65 | -20 / -22 / -18 / -25 / -20 | 978 / 5650 / 2554 / 2183 / 1577 | oga:40-cc0-water-splash-slime-sfx/splash_04.ogg; oga:40-cc0-water-splash-slime-sfx/splash_07.ogg; Warfork:water_in.ogg; SS14:splash.ogg; oga:ocean-splash/cannon_miss_0.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/swim_exit/swim_exit_1..2.wav` | one | 0.67 / 1.08 | -28 / -29 | 4565 / 3057 | Warfork:water_out.ogg; oga:40-cc0-water-splash-slime-sfx/splash_11.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/swim_stroke/swim_stroke_1..5.wav` | one | 0.59 / 0.53 / 0.55 / 0.70 / 0.38 | -29 / -30 / -31 / -27 / -26 | 2817 / 4735 / 3939 / 3951 / 1119 | oga:40-cc0-water-splash-slime-sfx/splash_02.ogg; oga:40-cc0-water-splash-slime-sfx/splash_03.ogg; oga:40-cc0-water-splash-slime-sfx/splash_12.ogg; oga:40-cc0-water-splash-slime-sfx/splash_13.ogg; oga:skippy-fish-water-sound-collection/water.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/bubble/bubble_1..4.wav` | one | 0.70 / 0.23 / 0.35 / 0.59 | -23 / -22 / -25 / -25 | 702 / 508 / 509 / 567 | oga:40-cc0-water-splash-slime-sfx/bubble_01.ogg; oga:40-cc0-water-splash-slime-sfx/bubble_02.ogg; oga:rpg-sound-pack/bubble.wav; oga:rpg-sound-pack/bubble3.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_river/amb_river_1..3.ogg` | bed | 45.0 / 7.0 / 9.7 | -28 / -28 / -28 | 2865 / 1983 / 1145 | Blanket:stream.ogg; oga:40-cc0-water-splash-slime-sfx/loop_water_02.ogg; oga:100-cc0-sfx-2/sfx100v2_loop_water_03.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_underwater/amb_underwater_1..2.ogg` | loop | 3.4 / 10.0 | -28 / -28 | 393 / 135 | Warfork:underwater.ogg; oga:underwater-or-space-engine-rumble/underwater_or_space_engine_0.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_waves_oneshot/amb_waves_oneshot_1..4.wav` | one | 3.46 / 3.24 / 2.19 / 2.95 | -22 / -21 / -20 / -26 | 1212 / 1407 / 1619 / 1638 | oga:beach-ocean-waves/wave_01_cc0-18363__jasinski__alkaibeach.flac; oga:beach-ocean-waves/wave_04_cc0-18363__jasinski__alkaibeach.flac; oga:beach-ocean-waves/wave_02_cc0-18363__jasinski__alkaibeach.flac; oga:water-waves/wave_02_cc0-11505__transitking__wavesound.flac | scatter to build a shore |

#### Wind, rain, thunder

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_wind/amb_wind_1..3.ogg` | bed | 12.3 / 45.0 / 45.0 | -28 / -28 / -28 | 145 / 536 / 806 | Blanket:wind.ogg; oga:windy-ambient-noise/windy_ambiance_0.ogg; oga:wind1/wind1.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_wind_cold/amb_wind_cold_1..2.ogg` | bed | 37.8 / 45.0 | -28 / -28 | 617 / 311 | Garsipal:eerie_wind.ogg; oga:storm-arwen-2022/storm_arwen_2022.flac |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_rain/amb_rain_1..4.ogg` | bed | 45.0 / 10.1 / 10.0 / 15.0 | -26 / -26 / -26 / -26 | 2427 / 2167 / 4202 / 5484 | oga:amb-rain-loop-1/amb_rain_loop_1.wav; Luanti:sounds_rain_heavy_02.ogg; Luanti:sounds_rain_heavy_01.ogg; Luanti:sounds_rain_medium.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wx_thunder_far/wx_thunder_far_1..5.wav` | one | 5.42 / 2.97 / 4.25 / 4.24 / 4.83 | -12 / -17 / -16 / -19 / -18 | 681 / 800 / 204 / 149 / 150 | Luanti:sounds_thunder_01.ogg; Luanti:sounds_thunder_02.ogg; oga:100-cc0-sfx-2/sfx100v2_thunder_01.ogg; SSE:ambience/thunder_02.ogg; SFXKit:cinematic-thunder-massive.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/wx_lightning_near/wx_lightning_near_1..3.wav` | one | 1.44 / 1.17 / 3.50 | -17 / -12 / -16 | 1147 / 360 / 235 | SSE:lightning/strike_01.ogg; ESky:thunderhead.wav; SFXKit:cinematic-thunder-big.wav | layer spark + thunder. 3: cut to 3.5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/gust/gust_1..3.wav` | one | 1.70 / 1.29 / 1.60 | -18 / -16 / -16 | 943 / 419 / 419 | SSE:air/gust_01.ogg; SSE:air/gust_02.ogg; oga:wind/Wind3.ogg |  |

#### Fire and lava

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/fire_loop/fire_loop_1..4.ogg` | loop | 10.0 / 2.2 / 3.0 / 10.0 | -34 / -35 / -26 / -26 | 5471 / 2039 / 248 / 274 | Blanket:fireplace.ogg; SSE:ambience/campfire_short_01.ogg; Garsipal:fire_loop.ogg; oga:fireplace-sound-loop/fire.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/fire_burst/fire_burst_1..6.wav` | one | 1.63 / 1.04 / 0.87 / 1.02 / 0.39 / 3.49 | -13 / -16 / -17 / -14 / -13 / -12 | 391 / 400 / 163 / 2554 / 794 / 127 | Luanti:sounds_fireball_01.ogg; Luanti:sounds_fireball_02.ogg; Luanti:sounds_fireball_03.ogg; SSE:fire/burst_05.ogg; SSE:fire/burst_07.ogg; SSE:fantasy/fire_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/flamethrower/flamethrower_1..2.ogg` | loop | 1.6 / 1.7 | -20 / -20 | 137 / 831 | ESky:flamethrower~.wav; ESky:dragonflame.wav | 1: source clips. 2: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/lava_loop/lava_loop_1..3.ogg` | loop | 6.8 / 6.3 / 3.9 | -26 / -26 / -26 | 76 / 74 / 448 | MTG:env_sounds_lava.1.ogg; MTG:env_sounds_lava.2.ogg; oga:bubble-sound-effects/bubbles-loop1-amp.wav | 1: source only 22050 Hz. 2: source only 22050 Hz |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/sizzle/sizzle_1..3.wav` | one | 1.38 / 1.43 / 3.43 | -20 / -28 / -19 | 160 / 1427 / 7446 | Warfork:lava_in.ogg; Warfork:lava_out.ogg; MTG:tnt_ignite.ogg | 1: source clips |

#### Electricity

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/spark/spark_1..5.wav` | one | 1.94 / 1.99 / 0.22 / 1.01 / 1.12 | -26 / -17 / -25 / -25 / -24 | 9939 / 16842 / 7671 / 3850 / 3915 | SSE:energy/sparks_short_01.ogg; SSE:misc/sparks_01.ogg; oga:electricity-sound-effects-0/continuousspark.wav; SSE:lightning/crackle_02.ogg; SS14:tesla_consume.ogg | 5: source only 24000 Hz |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/electric_loop/electric_loop_1..4.ogg` | loop | 2.0 / 2.0 / 1.5 / 4.9 | -24 / -24 / -24 / -28 | 7939 / 4712 / 172 / 5855 | SSE:energy/tesla_short_01.ogg; SSE:energy/arc_hum_short_02.ogg; SSE:energy/transformer_short_01.ogg; oga:electricity-game-sound-pack/snaploop.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/power_charge/power_charge_1..3.wav` | one | 1.30 / 3.20 / 1.96 | -14 / -8 / -14 | 462 / 863 / 115 | oga:electricity-game-sound-pack/powerup.wav; oga:birbotronicdoogdoog-misc-sound-effects/chargeup.mp3; SSE:energy/rising_short_01.ogg |  |

#### Teleports, portals, hologram

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_teleport_in/en_teleport_in_1..4.wav` | one | 1.16 / 0.21 / 1.54 / 0.68 | -16 / -16 / -13 / -19 | 322 / 993 / 295 / 2659 | Warfork:tele_in.ogg; oga:50-cc0-sci-fi-sfx/teleport_01.ogg; oga:50-cc0-sci-fi-sfx/teleport_02.ogg; SSE:technomagic/teleport_01.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/en_recall/en_recall_1..2.wav` | one | 0.57 / 0.53 | -9 / -8 | 742 / 849 | oga:portal-sound/porta.ogg; oga:teleport/172206__fins__teleport.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/portal_loop/portal_loop_1..2.ogg` | loop | 5.5 / 10.0 | -24 / -24 | 538 / 315 | oga:4-space-portal-sounds/2.mp3; Garsipal:alien_world.ogg |  |

#### Ambience beds

| Id: finished files | Kind | Length s | LUFS | Centroid Hz | Sources, in variant order (1 is first choice) | Notes |
|---|---|---|---|---|---|---|
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_birds/amb_birds_1..3.ogg` | bed | 45.0 / 27.1 / 45.0 | -29 / -27 / -29 | 2954 / 3781 / 1287 | Blanket:birds.ogg; oga:ambient-bird-sounds/birds-isaiah658_0.ogg; oga:amb-morning-sounds-perfect-loop/amb_morning.wav |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/bird_call/bird_call_1..4.wav` | one | 1.55 / 3.06 / 2.43 / 1.78 | -20 / -18 / -18 / -16 | 2662 / 2331 / 2459 / 359 | Luanti:sounds_bird_01.ogg; Luanti:sounds_bird_02.ogg; Luanti:sounds_bird_03.ogg; Luanti:sounds_owl_hoot.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_night_insects/amb_night_insects_1..3.ogg` | bed | 45.0 / 11.4 / 4.6 | -30 / -29 / -30 | 3593 / 4259 / 4702 | Blanket:summer-night.ogg; oga:crickets-ambient-noise-loopable/crickets_1.mp3; Luanti:sounds_cricket.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_jungle_insects/amb_jungle_insects_1..4.ogg` | loop | 3.1 / 3.4 / 1.4 / 3.7 | -28 / -28 / -28 / -28 | 5558 / 2474 / 9522 / 472 | Luanti:sounds_cicada_06.ogg; Luanti:sounds_cicada_03.ogg; Luanti:sounds_grasshopper.ogg; Luanti:sounds_bees.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/frog/frog_1..6.wav` | one | 1.02 / 1.18 / 0.73 / 0.65 / 0.52 / 0.68 | -20 / -21 / -22 / -27 / -30 / -25 | 2066 / 854 / 1081 / 2095 / 1132 / 832 | Luanti:sounds_frog.ogg; oga:ribbit-frog-sounds/ribbit_01.mp3; oga:ribbit-frog-sounds/ribbit_02.mp3; oga:ribbit-frog-sounds/ribbit_03.mp3; oga:mutant-frog/mutant_frog-1.ogg; oga:mutant-frog/mutant_frog-2.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_city/amb_city_1..3.ogg` | bed | 45.0 / 27.5 / 26.8 | -28 / -28 / -28 | 230 / 290 / 407 | Garsipal:city_15.ogg; Garsipal:city_16.ogg; oga:scifi-city-ambient-loop/busy_cyberworld.ogg | 3: source only 22050 Hz |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_crowd/amb_crowd_1..3.ogg` | bed | 14.2 / 24.6 / 9.5 | -28 / -28 / -28 | 350 / 941 / 1097 | Blanket:coffee-shop.ogg; oga:crowd-shoutingspeaking-ambience/crowd_shouting_0.ogg; SSE:ambience/tavern_02.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/city_traffic/city_traffic_1..1.ogg` | loop | 10.0 | -28 | 1667 | oga:100-cc0-sfx-2/sfx100v2_loop_highway.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/crowd_cheer/crowd_cheer_1..3.wav` | one | 1.67 / 5.00 / 4.55 | -16 / -21 / -21 | 760 / 2031 / 1317 | oga:cheers-0/cheers_1.ogg; oga:fireworks-with-applause-happy-people/applause_fireworks.mp3; SFXKit:celebration-applause-big.wav | 2: cut to 5s |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_space/amb_space_1..3.ogg` | bed | 45.0 / 45.0 / 45.0 | -30 / -30 / -30 | 40 / 72 / 487 | oga:space-flight-sound-effects/spaceflight8.wav; oga:underwater-or-space-engine-rumble/deep_rumble.ogg; oga:sci-fi-background-noise/scifi background noise_0.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_cave_drip/amb_cave_drip_1..3.ogg` | bed | 8.8 / 20.1 / 9.5 | -32 / -36 / -30 | 1329 / 2028 / 101 | Garsipal:water_drops.ogg; oga:dripping-water-loop/atmosbasement.mp3_.flac; SSE:ambience/dungeon_03.ogg |  |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_machine_room/amb_machine_room_1..3.ogg` | bed | 17.4 / 1.3 / 4.0 | -28 / -28 / -28 | 575 / 221 / 61 | SS14:reclaimer_ambience.ogg; oga:electronic-device-loop/qubodup-edev.flac; SSE:machine/generator_loop_01.ogg | 1: source clips |
| `/tmp/claude-0/s/798204228421/scratchpad/assets_src/audio/_picks/amb_quake_rumble/amb_quake_rumble_1..2.ogg` | bed | 45.0 / 20.1 | -26 / -26 | 86 / 65 | oga:rumbling-sound-effects/rumbling24.wav; oga:low-rumbling/low-rumbling-176033.mp3 | 2: source clips, source only 24000 Hz |

## 3. Accepted packs

Licence files were opened and read. "Picks" is how many finished files came from each.

| Code | Folder under `assets_src/audio/` | Author | Licence evidence in the folder | Source and commit | Picks |
|---|---|---|---|---|---|
| K-scifi | `kenney_scifi` | Kenney | CC0, Kenney's own `License.txt` | github.com/lavenderdotpet/CC0-Public-Domain-Sounds f2b6264f9ab8 | 42 |
| K-impact | `kenney_impact` | Kenney | same | same | 84 |
| K-rpg | `kenney_rpg` | Kenney | same | same | 20 |
| K-digital | `kenney_digital` | Kenney | same | same | 13 |
| K-interface | `kenney_interface` | Kenney | same | same | 21 |
| K-ui | `kenney_ui` | Kenney | same | same | 4 |
| - | `kenney_casino`, `kenney_jingles` | Kenney | same | same | 0, spare (85 short music stings) |
| - | `kenney_starter_kits` | Kenney; `skid.ogg` by Landeplage | CC0 for sounds, stated in each README. Code is MIT | github.com/KenneyNL/Starter-Kit-FPS, -3D-Platformer, -City-Builder, -Racing, -Match-3 | 0, spare |
| SSE | `sse_library` (925 files) | about 60 authors used; assembled by luizrcb | CC0. The strongest evidence of all: it saved the web page of each of its 443 sources, and I checked that every page links to CC0. `provenance/evidence/` | github.com/luizrcb/synthetic-sound-effects c8eb7143088d | 83 |
| oga | `oga/<slug>` (295 packs, 3,119 files; 111 used) | per pack in `SOURCE.txt` | CC0 per the mirror's LICENSE and index, with the OpenGameArt page linked | github.com/zuujis-cc0/opengameart-sound-effect-3 to -12, commit per pack | 259 |
| Warfork | `warfork_cc0` | Caine and MaxCarnage, Team Forbidden LLC | CC0, `warfork_assets_cc0.txt` | github.com/TeamForbiddenLLC/warfork-free-soundpacks/cc0 8005f47869cb | 46 |
| Luanti | `luanti_sounds_cc0` | per file | CC0 rows only of `sources.md`; see `LICENSE_PER_FILE.tsv` | github.com/AntumLuanti/mod-sounds b5b9f68389a2 | 46 |
| ESky | `endless_sky_pd` | various, from Freesound | public domain, by the project's Debian-style `copyright` file; the CC BY and CC BY-SA sounds were filtered out | github.com/endless-sky/endless-sky/sounds ceebef9f96f3 | 33 |
| SS14 | `ss14_cc0` | per file | CC0 entries only of each `attributions.yml`; see `LICENSE_PER_FILE.tsv` | github.com/space-wizards/space-station-14/Resources/Audio 97ab05f65812 | 17 |
| SFXKit | `sfxkit_wyzowl_cc0` | Wyzowl (synthesised, not recorded) | CC0 | github.com/mascari4615/cc0-game-sfx 2d6b75131893 | 20 |
| SonicPi | `sonic_pi_cc0` | Freesound authors, listed in its README | CC0 | github.com/sonic-pi-net/sonic-pi/etc/samples 99d0d887cb5f | 13 |
| BenB | `benburnes/*` | Ben Burnes | public domain / CC0, `_README.txt` in each pack | same collection as Kenney | 12 |
| MTG | `minetest_game_cc0` | per file in the READMEs | CC0 files only | github.com/luanti-org/minetest_game 9e895af6e9fe | 12 |
| Blanket | `blanket_pd_cc0` | per file | CC0 or public domain, `SOUNDS_LICENSING.md` | github.com/rafaelmardojai/blanket 89a0c289efc2 | 6 |
| Garsipal | `garsipal_ambience_cc0` | garsipal | CC0, author's `read.txt` | github.com/Robj1925/free-sfx-library 813cc8a0956d | 6 |
| Barty | `barty_freesound_cc0` | per file | CC0, `LICENSES.md` | github.com/Barty-Bart/motion-graphics 3d83d987d658 | 4 |
| - | `redeclipse_bart_cc0` | bart | CC0 | github.com/redeclipse/sounds/ambience/bart ae74727c8e56 | 0, spare |

**How sure the licences are**
- **Strong**: author's own licence file in the pack, or SSE's saved pages. That covers Kenney, Warfork, Garsipal, Ben Burnes and SSE.
- **Good**: a per-file table kept by the project that uses the sound. That covers SS14, Luanti, MTG, Sonic Pi, Blanket and Barty.
- **Reasonable, weaker**: `oga` relies on the mirror's word. For 32 of its 295 packs (15 of the 111 used) SSE had independently saved the OpenGameArt page, and all 32 pages say CC0. The archives were also searched for licence files inside: two contradicted CC0 and were rejected. Anyone who wants certainty should open the OpenGameArt links in the `SOURCE.txt` of the packs actually shipped.
- **Weakest**: `endless_sky_pd`. Its licence file covers most sounds with one line ("Based on public domain sounds taken from freesound.org") and gives no original links. For the most cautious release, replace those 33 picks. Every id has an alternative except `ship_launch`, `ship_land`, `ship_jump` and `flamethrower`.
- CC0 covers copyright only. No library gives a guarantee that the uploader made the sound.

### CC BY packs, downloaded but not used in any pick
Use only if wanted, and then the credit in section 6 becomes compulsory.

| Folder | Good for | Licence |
|---|---|---|
| `tpsdemo_ccby3` (11 files) | red robot walk, charge, shoot, hit and explosion; sci-fi door. The robot explosion and shot are heavily clipped | CC BY 3.0 |
| `openrct2_ccby4` (28 files) | real crowd (45 s), rain, two thunders, hydraulics, coaster and train | CC BY 4.0 |
| `blanket_ccby` (5 files) | waves 118 s, storm, rain, city, train | CC BY; version stated only for train (3.0) |

### Rejected
| What | Why |
|---|---|
| oga `gunshot-sounds` | archive contains a CC BY 3.0 notice |
| oga `energy-drain`, and SSE `aura/drain_01.ogg` made from it | archive contains a CC BY-SA 3.0 licence |
| oga `sound-effects-from-monster-rpg-2` | public claim that it includes commercial Sound Ideas recordings |
| oga `supertuxkart-sound-effects` | mixed licences in the parent project |
| oga `button-sfx-pack-iii`, and the vocal files in `action-gameshmup-sfx-pack` | imitation film-character voices, and a file named `Wilhelm.wav` |
| Warfork `female` and `padpork` players | a Warfork FAQ says these came from Warsow, whose licence differs |
| GDQuest third-person demo | file names match Pixabay downloads, whose terms are not CC |
| Red Eclipse (rest), SuperTux, 0 A.D., Freedoom | CC BY-SA, GPL, mixed or BSD; not needed |
| ESC-50 dataset | non-commercial as a whole |
| lavender folders without their own notice (`angerdog`, `beast_or_animal`, `metal_interactions`, `MissLavs`, `LQ_interface`, `Maximiliano`) | origin not shown there; not used from that copy |
| Loppansson's Kenney ports for Godot | repositories no longer reachable |

## 4. Gaps: still to be synthesised or performed

| Need (ids from `audio.md`) | Why the libraries do not cover it | Start from |
|---|---|---|
| Jax: `jax_jump`, `jax_hurt`, `jax_fall_recover` voice | needs one consistent comic frog-like voice | synthesise. Body layer is ready: `jax_hurt_thud`, `jax_jump_spring` |
| Pip moods, and `voice_*` (all ten speech sets) | must match each other and the script | synthesise; `pip_chirp` 1 to 7 are usable accents |
| Tuned sets: `mag_chime`, `race_ring`, `wpn_disc_hit` pings, `mag_chime_solved`, stingers | must be in key; found bells are random pitches | synthesise |
| Tells: `tell_slam`, `tell_charge`, `tell_sweep`, `tell_gust`, `tell_burrow` | must match exact wind-up times and each be unmistakable | synthesise; layers: `power_charge`, `boss_wake_machine`, `gust` |
| Prism weapon charge, ready, full | rising tuned charge tied to a timer | synthesise; layer `crystal_ring` |
| Builder machinery: `mag_wake`, `mag_wake_big`, `mag_align`, `mag_grow` | needs the game's own musical identity | `mach_door_stone` + synth choir + `exp_sub_layer` |
| Uplink chatter, `wpn_uplink_done` | needs charm and a melody | synthesise; `wpn_uplink_send` is usable |
| Signature blaster | the picks are generic lasers | use a pick as the crack layer over the synth body from `audio_synth.py` |
| Yelps for friendly beasts (`en_beast_yelp`) | sources sound hurt or frightening | `creature_cute` pitched down 20 to 30% |
| Seaside bed | only short CC0 waves, or a CC BY recording | scatter `amb_waves_oneshot` 1 to 4 at random over `amb_wind` |
| Continuous dripping sweat, cloth glider flutter, leather catch | not found clean | synthesise, or `cloth_move` slowed |

### Ids that need no new source: derive them from picks
Factors are playback speed, so 0.8 is lower and slower.

| Id | Recipe |
|---|---|
| `land_grass`, `land_stone`, `land_metal`, `land_sand`, `land_snow`, `land_water` | matching `foot_*` at 0.8, +6 dB, over `land_soft` or `land_hard` |
| `imp_world_stone`, `imp_world_water` | `imp_stone` at 1.2, -4 dB; `swim_stroke` cut to 0.25 s |
| `imp_target`, `imp_drone` | `ui_confirm_1` over `imp_armour_ping`; `imp_robot` at 1.3 |
| `en_alert_scrapper`, `_trooper`, `_hornet`, `_bruiser` | `en_alert_robot_2`; `_1` with radio band-pass; `_4` at 1.3; `arena_horn_1` at 0.7 |
| `slam_medium`, `titan_hammer`, `walker_step` | `slam_heavy_2` at 1.2; `slam_heavy_4` + `imp_boss_metal_1`; `en_step_heavy_1` + `servo_turn_2` |
| `exp_boss_chain` | `exp_medium` 1, 3, 4, 5, about 150 to 300 ms apart |
| `boss_missile`, `boss_charge_shot` | `wpn_seeker_1` at 0.8; `power_charge_2` into `boss_cannon_3` |
| `boss_shard_volley`, `boss_crystal_rain`, `mag_shatter_big` | `crystal_break` staggered; add `exp_sub_layer` for the big one |
| `boss_ring_wave`, `boss_gust` | `boss_shield_up_2` at 0.7; `gust_2` at 0.6 |
| `beast_thaw`, `en_thaw`, `jax_burn` | `sizzle_2` or `sizzle_3` + `crystal_break_3` quiet |
| `lava_surge`, `en_magma_lob` | `fire_burst_6` + `lava_loop_1`; `imp_slime_5` + `fire_burst_5` |
| `en_gallop`, `burrow_loop`, `tell_growl` | `foot_dirt` + `imp_soft`; `amb_quake_rumble_1` + `imp_world_dirt`; `en_voice_rimeback` 3 to 5 |
| `en_golem_break` | `imp_stone` + `exp_debris_rock` 5 |
| `wpn_tether_latch`, `_yank`, `tether_loop` | `clamp_lock_3`; `swing_light_2`; `electric_loop_3` at 1.4 |
| `wpn_disc_wall`, `disc_fly` | `arena_ricochet`; `hornet_loop_1` high-passed |
| `wpn_frost_hit`, `en_jam` | `imp_crystal` at 1.4; `spark_4` + `en_robot_pain_3` |
| `ship_hurt`, `ship_shield`, `rock_pass` | `exp_robot_1` low-passed; `imp_shield` at 0.7; `raider_pass_3` low-passed |
| `mach_barrier_on`, `mach_cage`, `mach_rumble_big` | `boss_shield_up_1`; `en_plate_drop_2`; `amb_quake_rumble_1` cut to 3 s |
| `port_open`, `port_relock` | `mach_door_scifi_1`; `clamp_lock_1` |
| `updraft_ride`, `jax_glider_close` | `glider_loop_1` + `amb_wind_2`; `jax_glider_open_1` at 1.3 |
| `amb_jungle_day` | `amb_birds_1` + `amb_jungle_insects_2` at -8 dB + random `bird_call` and `frog` |
| `amb_sky_city` | `amb_wind_2` + `amb_city_1` at -6 dB |
| `amb_river_valley` | `amb_river_1` + `amb_birds_3` |

## 5. Things to watch

- **8 kHz originals**: oga `hit-sounds` and `forest-bird-sounds` are only 8 kHz, so they are not in the picks. Picks from 22 to 24 kHz sources (`lava_loop_1` and `_2`, `amb_city_3`, `en_step_heavy_2`, `spark_5`, `amb_quake_rumble_2`) have no top end; that is fine for rumbles.
- **Clipped originals**: marked in the notes column. Normalising does not repair them. Avoid `exp_boss_final_1` and `ship_jump_1` alone; use `exp_boss_final_2` or `_4`.
- **`exp_boss_final_3` and `boss_cannon_1` to `_3`** are very loud for their peak. Start 6 dB lower.
- **Very high sounds**: `spark_2` (about 17 kHz), `servo_turn_3` and `_4`, `pick_coin` 3 to 6. Low-pass near 10 kHz if they are tiring.
- **Very short UI clicks**: `ui_click_1` and `_2` are about 10 ms, as Kenney made them.
- **Level at the joint**: `amb_birds`, `amb_night_insects`, `hornet_loop_1` and `flamethrower_1` vary in level because birds, crickets and rotors do. That is not a fault.
- **Speech**: `amb_crowd_1` (cafe) and `amb_crowd_2` (shouting crowd) are real people. Check for understandable words, keep them low, and use them for towns only.
- **Same source under two ids**: `pip_chirp_4` and `tell_target_1` are the same beep; change one if both are used near each other.

## 6. Credit lines to ship

CC0 needs no credit. This block is a courtesy. Trim names whose sounds are not used (check `manifest.tsv`).

```
SOUND EFFECTS
Includes sound effects released into the public domain (CC0) by:
Kenney (www.kenney.nl)
rubberduck, qubodup (Iwan Gabovitch), artisticdude, bart and others at OpenGameArt.org
Warfork CC0 sound pack by Caine and MaxCarnage, Team Forbidden LLC
SFX Kit by Wyzowl
Ben Burnes
garsipal
Black Lodge Games, LLC
The Endless Sky, Space Station 14, Luanti, Sonic Pi and Blanket projects
Synthetic Sound Effects library, assembled by luizrcb

OpenGameArt.org:
Almitory, AntumDeluge, artisticdude, bart, Black Lodge Games, LLC, BMacZero, bonebrah, bretbernhoft, CaveboyTup, CleytonKauffman, Cough-E, diligentcircle, EZduzziteh, farma, faxcorp, frosty ham, fvcalderan, GGBotNet, gmason, hc, IgnasD, isaiah658, jcpmcdonald, Joth, jwiese, KobatoGames, Kresiek The Furry, Kutejnikov, Longor, looneybits, Luke.RUSTLTD, Mekaal, MidFag, Mish7913, MouseBYTE, Musheran, NenadSimic, Nocturnal_Vanguard, Ogrebane, PagDev, qubodup, RedBeats, rubberduck, sinny, SketchMan3, Some Weirdo, Spring Spring, SpringySpringo, StarNinjas, TAD, themightyglider, Thimras, TinyWorlds, trazzz123, Tsorthan Grove, withthelove, wobbleboxx, Wolfgang_, yd, zeroisnotnull, Écrivain

Freesound.org and others, by way of the projects above:
115VAC, 21100375, 2create, _bliind, AbuNijmeh, AirwaveXV, almalaut, Ambient-X, artisticdude, Ashley12275, Asteroiderer, Autobot8299, bart, BenDrain, brunoboselli, craigsmith, dazzamoo, doudar41, Dreeme, EchoCinematics, Emulius, faxcorp, florianreichelt, follytowers, Grubzyy, harrisonlace, IgnasD, ilmari_freesound, itinerantmonk108, JaggedStone, jukkako, julianmateo_, Justjooning, kev_durr, Kinoton, klangfabrik, kyles, lotteria001, LukaCafuka, Magnesus, MalikArsYasakani, messersm, NeoSpica, newagesoup, parabolix, peepholecircus, pgi, Quassorr, qubodup, remaxim, rubberduck, SamsterBirdies, squidge316, Stroms, themightyglider, wubitog, YCbCr,
15HPanska_Ruttner_Jan, 238310, Anthousai, bajko, beau_rl, BranndyBottle, dasBUTCHER84, denao270, felix.blume, GB01, Ian Davies, Inu Etc, Jc Guan, Josh74000MC, JuanD20, Julien Matthey, JuveriSetila, kayceemixer, klangfabrik, Loge the 60th, michorvath, mrickey13, reelworldstudio, schots, SpliceSound, straget, Thomas Ryder Payne, Tobiasz 'unfa' Karoń, tom_woysky, TRP, U.S. Fish & Wildlife Service,
MIXnikita, northern87, 16bitstudios, The-Sacha-Rush, MATRIXXX_, JhennaSide, Godowan, cmorris035, kyles, deadrobotmusic, egomassive, BasedUser,
hullum, Halgrimm, looppool, EcoDTR, ani_music, Snapper4298,
Halion, Ryding, lolamadeus, mypantsfelldown, theneedle.tv,
MeanRaccoon, CVLTIV8R,
kvgarlic, gluckose, felix.blume, ezwa, stephan, Lisa Redfern
Edited for this game: trimmed, levelled, layered and re-encoded.
```

**Only if a CC BY file is added**, that file's line becomes compulsory:
```
Robot, door and weapon sounds from the Godot TPS Demo, copyright (c) 2018 Juan Linietsky, Fernando Miguel Calabro. CC BY 3.0, https://creativecommons.org/licenses/by/3.0/. Edited.
Rain, thunder and hydraulics from OpenRCT2 OpenSoundEffects by Karst van Galen Last (AuraSpecs). CC BY 4.0, https://creativecommons.org/licenses/by/4.0/. Edited.
Crowd from OpenRCT2 OpenSoundEffects by Ted John (IntelOrca). CC BY 4.0, https://creativecommons.org/licenses/by/4.0/. Edited.
"Waves" by Luftrum (freesound.org/people/Luftrum/sounds/48412/), CC BY. Edited.
"Storm" by digifishmusic (freesound.org/people/digifishmusic/sounds/41739/), CC BY. Edited.
"Rain" by alex36917 (freesound.org/people/alex36917/sounds/524605/), CC BY. Edited.
"City" by gezortenplotz (freesound.org/people/gezortenplotz/sounds/44796/), CC BY. Edited.
"Train" by SDLx (freesound.org/people/SDLx/sounds/259988/), CC BY 3.0. Edited.
```

Copy the `LICENSE*` files of the packs used into the project next to the sounds, together with `manifest.tsv`, so the origin of every file stays on record.

## 7. Also spotted, outside this topic

- The same GitHub account mirrors a very large set of CC0 **music** from OpenGameArt: `github.com/zuujis-cc0/opengameart-music-<n>` (search results showed numbers up to 55). Not downloaded or checked.
- npm package `@netforge/asset-library-files` 0.2.0 holds built CC0 models and sprites (Quaternius, Kenney and others) with a `NOTICE` file. Downloads fine from registry.npmjs.org.
- Not reachable from here: freesound.org, opengameart.org, kenney.nl, archive.org, codeberg.org, huggingface.co, Wikimedia.
