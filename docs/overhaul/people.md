# People of Jax and Pip Adventures: characters, styles, touch points, load, design brief

Source of truth: /home/user/JaxAndPipAdventures (read only). Line numbers are for the files as of this read.
Colours are Godot `Color(r,g,b)` floats. Godot space: Y up, characters face +Z.
**Sides are mirrored in the names.** `arm_r`, `hand_r`, `leg_r` and every `_r` bone sit at +X, but a figure facing +Z has its anatomical LEFT at +X. So "right-hand" guns and the hammer are in the character's left hand, and the aegis and bulwark shields are on the anatomical right arm. Jax's stowed hammer (torso x +0.3) does appear on his left in captures. In this report `_r` always means +X. Keep the names; place asymmetric details by X sign, not by the word left or right. Related: the shoulder camera sits on Jax's anatomical right (player.gd:225, x +0.65), so his gun is on the far side of his body when aiming. Mirroring the figure would fix that but touches the glb, clips, hammer stow and gauntlet, so decide it before modelling people.
Blender space (tools/blender): Z up, faces -Y, `_r` is +X there too.

## 0. Things to know first

1. `Humanoid` (scripts/player/humanoid.gd) is the ONLY human builder. Seven construction sites in the project: npc.gd:28, player.gd:117, enemy.gd:220, korr.gd:56, juggernaut.gd:63, ascendant.gd:104, and _test.gd:3855/3861. There are no humans built in scripts/flight/flight.gd or scripts/ui/menu.gd. Keep the `Humanoid` class as the facade and put the new rig behind it, as `HeroRig` already is (`_rig`, line 30/34-39/174-185).
2. 60 fixed NPC instances + 47 crowd NPC instances = 107 across 11 levels (`NPC.create` appears at 70 sites, 11 of which are the crowd loops and 1 the miner loop of 2). Plus Korr boss, Vance x2 cockpits, and all trooper/aegis/bulwark enemies.
3. CONFIRMED DEFECT, affects Jax too: guns are held BACKWARDS and upside down. `gun.rotation_degrees = Vector3(-90,0,0)` (enemy.gd:230, korr.gd:86, player.gd:135, _test.gd:3860) maps the barrel (+Z) to hand +Y, which is up the arm towards the shoulder. With the aim pose (arm at -90 deg X) the barrel points at -Z, back into the shooter. Checked by matrix and visible in the existing capture shots/c07_run_aim.png (blaster body sits under the forearm, grip at the front). `Vector3(90,0,0)` gives barrel forward and gun-up up. Side effect of fixing: the `Muzzle` node moves from about shoulder position to 0.52-0.64 m in front of the hand, so shots (player.gd:521 `muzzle_position`, enemy.gd:358/392, korr.gd:221/232/237) start further forward and could start inside a wall or target at point-blank range.
4. CONFIRMED DEFECT: aegis and bulwark shields lie flat like a tray while fighting. The shield is a plain child of `hand_l`, and the aiming left arm is at -75.6 deg X, 0.35 rad Z (humanoid.gd:223-224). The shield's face normal becomes (0.0, 0.97, 0.25) (up) and its tall axis (-0.34, 0.23, -0.91). Only when idle does it stand upright. Damage blocking is unaffected (it uses `_model.rotation.y`, enemy.gd:313-320). The replacement needs a proper "shield" pose or a counter-rotated `shield_mount`.
5. DEFECT (from reading process order, not run): Korr's kneel does not hold. `_beaten()` tweens hips.position.y to 0.6 and torso.rotation.x to 0.5 over 0.4 s (korr.gd:339-341), but `Humanoid._process` rewrites both every frame (lines 197, 211, 216), so he stands up again as soon as the tween ends. The stun lean `torso.rotation.x = 0.35` (korr.gd:130, in _physics_process) is overwritten before drawing as well.
6. `talking` is never set true in the game (only _test.gd:3884), and `cheer()` is never called anywhere. NPCs and Jax stand still and silent-mouthed in every conversation. Dialogue also has no camera: it runs in the gameplay view, often with the speaker behind Jax or off screen (shots/w05_hollis.png, h15_korr_beaten.png). This is the largest cheap win for characters.
7. Freeze/lift bug: when `frozen_t > 0` or `lifted_t > 0`, enemy.gd:705-719 returns before `_trooper()`, so `_humanoid.speed` keeps its last value and a frozen trooper keeps running on the spot inside the ice shell.
8. Vance is invisible in the Juggernaut: at hull-local (0,0.55,1.75), scale 0.62, he is entirely inside the opaque cockpit box (juggernaut.gd:60: size 2.2x1.4x1.8 at (0,1.2,1.6), spans y 0.5..1.9 and z 0.7..2.5). Crane in the Liquidator is likewise inside the opaque bridge tower (liquidator.gd:109 spans z -5.2..-0.8; she is at z -1.4, liquidator.gd:111). Crane in the Executor (executor.gd:103-107) and Vance in the Ascendant are visible.
9. `Captain Maren Vex` speaks in Episode 11, including an arrest scene where she is "climbing out of the smoking cockpit", but has NO model at all, only a red chair box in the Thunderhead (thunderhead.gd:88-90). In the same scene (vesper.gd:1322-1326) Korr is "striding in" but his NPC is not moved there.
10. Name and identity conflicts the writers should settle before modelling: Crane is "Odessa Crane" in Kaldra (kaldra.gd:1058, 1397) and "Odette Crane" in Seren (seren.gd:1609, 1619). "Nana Vega" (haven.gd:653) is Jax and Rina's family name but is built as an ordinary human, while Jax and Rina are blue amphibians.

## 1. Characters

Style shorthand below lists the complete dictionary passed to `build()`. When a key is missing the default applies: boots (0.25,0.2,0.16), gloves = skin colour (bare hands), scale 1.0, no hat/beard/stubble/pauldrons. Each level has its own copy of `_style(skin, hair, hair_style, top, top2, pants, extra)`; only jungle.gd:426 adds boots (0.28,0.2,0.14).

### 1.1 The recurring cast

| Name (NPC id) | Title shown | Level and line | Role in the story | Personality from dialogue | Exact style |
|---|---|---|---|---|---|
| Jax Vega | player | every level, player.gd:117-119 | Hero, courier | Cheerful, dry, kind | `{hero true, glow true, backpack true, gauntlet true}` (HeroRig, already a model) |
| Rina Vega (`rina`) | Vega Courier Co. | haven.gd:623, style 604-606 | Jax's older sister, runs the depot, built Pip, gives the Uplink; shop | Arms folded, sarcastic, tender under it, proud of the family record, cries at the end; "Welcome home, little brother" | hero true, skin (0.24,0.52,0.78), fin (0.14,0.3,0.6), top (0.93,0.48,0.16), top2 (0.3,0.26,0.22), pants (0.3,0.26,0.22), crest "long", lashes true, backpack true, pack (0.55,0.38,0.22), scale 0.94. Belly, iris, boots, gloves use HeroRig defaults |
| Dr. Ilsa Varn (`ilsa`) | Archaeologist | halcyon.gd:348; also jungle:440, tessaly:719, solenne:716, embrys:691, oriel:739, kaldra:663, meridian:604, seren:849, haven:624 (10 levels, NOT in vesper). Identical everywhere except jungle adds boots (0.28,0.2,0.14) | Client then partner through Episodes 1-10. Reads Builder script; her life's quest ends at the Heartseed | Breathless scholar, brave, funny about herself, forgets danger when something glows; cries at wonders | skin (0.88,0.7,0.58), hair (0.55,0.35,0.18), hair_style "long", top (0.75,0.6,0.4), top2 (0.45,0.35,0.25), pants (0.3,0.28,0.25), hat "goggles" |
| Silas Korr (`korr`) | Ex-Krell | tessaly.gd:721; also embrys:693 (title "Ex-Krell, current prisoner"), oriel:741, kaldra:665, meridian:606, seren:851, haven:626 (all "Ex-Krell"), vesper:580 ("Bounty Hunter"). 8 levels, dictionaries IDENTICAL | Boss of Episode 2; betrayed by Krell, prisoner in Episode 5, ally from then on; makes every arrest | Gruff, laconic, deadpan soldier; petty, loyal, hates parties, does not know what to do with flowers | skin (0.72,0.55,0.45), hair (0.6,0.6,0.62), hair_style "short", top (0.16,0.17,0.2), top2 (0.08,0.08,0.1), pants (0.14,0.15,0.18), pauldrons true, plate (0.95,0.72,0.15), stubble true, scale 1.2 |
| Commander Silas Korr (boss, class `Korr`) | COMMANDER SILAS KORR | halcyon.gd:408 spawns; style korr.gd:58-63 | Same man, in a powered rig | "It's very billable." | skin (0.72,0.55,0.45), hair (0.6,0.6,0.62), hair_style "short", stubble true, top (0.16,0.17,0.2), top2 (0.08,0.08,0.1), pants (0.14,0.15,0.18), **boots (0.1,0.1,0.12), gloves (0.1,0.1,0.12)**, pauldrons true, **plate (0.85,0.6,0.12), scale 1.32**. Bold = differs from the NPC, who has plate (0.95,0.72,0.15), scale 1.2, bare hands, brown boots, and NO SCAR (the scar is added only in korr.gd:65) |
| Rhys Vance (`vance`) | Former Director, in custody | oriel.gd:819; spawned by _spawn_vance_npc after the fight; the same values are in ascendant.gd:106-110 | Director of Krell. Villain of Episodes 4-6, then a prisoner in Korr's brig | Smooth, polite, "very clean shoes", invoices everyone, cracks into tantrum when his money breaks | skin (0.86,0.74,0.66), hair (0.42,0.42,0.44), hair_style "short", top (0.18,0.19,0.24), top2 (0.92,0.92,0.95), pants (0.16,0.17,0.21), boots (0.08,0.08,0.1), gloves (0.08,0.08,0.1) |
| Director Vance (Juggernaut) | DIRECTOR VANCE - JUGGERNAUT | solenne.gd:816; style juggernaut.gd:65-70 | First appearance | "I'm not a monster, doctor. I'm a businessman." | skin (0.85,0.7,0.6), hair (0.85,0.85,0.82), hair_style "short", top (0.95,0.95,0.92), top2 (0.75,0.18,0.15), pants (0.2,0.2,0.24), boots (0.1,0.1,0.12), gloves (0.1,0.1,0.12), pauldrons true, plate (0.95,0.72,0.15); scale then forced to 0.62. DIFFERENT PERSON at a glance from Oriel: white hair and white armoured suit versus grey hair and charcoal suit |
| Chairwoman Odette Crane (`crane`) | Krell Board | seren.gd:1609; exists only for the arrest scene, freed at 1625. "Odette" here, "Odessa" in Kaldra | Chairwoman of the Krell Board. Voice in Episode 7, boss in 8 and 9, arrested in 9 | Ice calm, minutes and invoices, never raises her voice until the end ("Fine. FINE."); bankrupt at last | skin (0.86,0.68,0.58), hair (0.78,0.78,0.8), hair_style "bun", top (0.92,0.92,0.94), top2 (0.95,0.72,0.15), pants (0.2,0.2,0.22), boots (0.12,0.12,0.14) |
| Crane, cockpit figure | none | executor.gd:104-107, liquidator.gd:111-114 | Pilot silhouette, not a Humanoid | | Pivot at hull (0,2.4,2.4) / (0,3.0,-1.4); body box 0.5x0.8x0.4 at y 0.1 colour (0.92,0.92,0.94); head sphere r 0.22 at y 0.7 colour (0.78,0.6,0.5); hair box 0.3x0.12x0.3 at y 0.88 colour (0.75,0.75,0.78). Skin differs from the NPC |
| Captain Maren Vex | none | vesper.gd dialogue 1159, 1272-1295, 1322-1325 | Gale Syndicate captain, boss of Episode 11; trained by Korr; ex-Board pilot | Bored, amused, reckless, brittle pride ("You trained me to fly low.") | NO MODEL |
| Oona Reyes (`oona`) | Marshal | jungle.gd:434; also haven:627 (title "Marshal of Mossgate"); same style minus the boots key | Marshal of Mossgate; gives the first main missions and the bounty; holds the bridge in Episode 10 | Practical, terse, dry, dependable; does not do small talk | skin (0.45,0.3,0.22), hair (0.08,0.06,0.05), hair_style "bun", top (0.3,0.42,0.3), top2 (0.18,0.28,0.2), pants (0.25,0.25,0.2), boots (0.28,0.2,0.14), scale 1.04 |
| Dez (`dez`) | Quartermaster | jungle.gd:432; also haven:629, hidden until the party; same style minus boots | Mossgate shopkeeper; receives the parcel | Wry, mercantile, "No IOUs, no favours"; soft spot, smuggles fireworks | skin (0.9,0.72,0.6), hair (0.75,0.3,0.2), hair_style "bun", top (0.55,0.35,0.6), top2 (0.3,0.2,0.35), pants (0.3,0.3,0.32), boots (0.28,0.2,0.14), hat "goggles" |
| Kito (`kito`) | Ranger | jungle.gd:436; also haven:631, hidden until the party; same style minus boots | Ranger who gives the Thornbow and runs the range | Quiet, observant, wants to see the stars | skin (0.65,0.48,0.35), hair (0.1,0.08,0.06), hair_style "short", top (0.4,0.45,0.25), top2 (0.3,0.32,0.18), pants (0.3,0.27,0.2), boots (0.28,0.2,0.14), hat "ranger" |

### 1.2 One-level speaking characters

| Name (NPC id) | Title shown | Level and line | Role in the story | Personality from dialogue | Exact style |
|---|---|---|---|---|---|
| Bo (`bo`) | Fruit seller | jungle.gd:438 | Glowfruit side quest | Jolly market seller, big-hearted patter | skin (0.85,0.65,0.5), hair (0.45,0.28,0.15), hair_style "bald", top (0.95,0.8,0.35), top2 (0.9,0.9,0.85), pants (0.35,0.3,0.25), boots (0.28,0.2,0.14), beard true, scale 1.12 |
| Rook Adeyemi (`rook`) | Harbourmaster | halcyon.gd:334 | Harbour boss; drops the depot barrier | Loud old free-port patriot, hates Krell, mentions his wife | skin (0.35,0.24,0.18), hair (0.85,0.85,0.85), hair_style "short", top (0.2,0.3,0.5), top2 (0.9,0.75,0.3), pants (0.2,0.22,0.3), hat "cap", beard true, scale 1.05 |
| Pell (`pell`) | Postmaster | halcyon.gd:336 | Lost Mail side quest | Fussy, delighted, bad knees, devoted to the post | skin (0.9,0.75,0.65), hair (0.75,0.75,0.78), hair_style "bald", top (0.25,0.35,0.6), top2 (0.95,0.5,0.15), pants (0.3,0.3,0.35), beard true, scale 0.95 |
| Juno (`juno`) | Bartender | halcyon.gd:338 | Rumours at the Gilded Comet | Cynical, quick, seen it all | skin (0.55,0.38,0.3), hair (0.9,0.35,0.55), hair_style "bun", top (0.15,0.15,0.18), top2 (0.95,0.75,0.3), pants (0.15,0.15,0.18) |
| Mags (`mags`) | Armourer | halcyon.gd:340 | Gives the Breaker Scattergun; shop | Deadpan arms dealer, "zero arguments"; Rook calls her "her" | skin (0.85,0.65,0.52), hair (0.95,0.85,0.5), hair_style "short", top (0.3,0.3,0.33), top2 (0.9,0.25,0.4), pants (0.25,0.25,0.28), hat "goggles", gloves (0.2,0.2,0.22) |
| Sefa Ondine (`sefa`) | Archivist | halcyon.gd:346 | Runs the Archive; Ilsa's old classmate | Precise, dry, patient ("I've only waited forty [years]") | skin (0.4,0.28,0.22), hair (0.1,0.08,0.08), hair_style "long", top (0.35,0.3,0.6), top2 (0.9,0.75,0.35), pants (0.3,0.25,0.45), hat "" |
| Vexa (`vexa`) | Gauntlet promoter | halcyon.gd:353 | Runs the Gauntlet arena | Showwoman, "darling", glamour and mischief | skin (0.75,0.55,0.45), hair (0.85,0.2,0.6), hair_style "long", top (0.95,0.85,0.95), top2 (0.85,0.2,0.6), pants (0.2,0.15,0.25), scale 1.04 |
| Haldis Brekke (`brekke`) | Station Chief | tessaly.gd:704 | Runs Frostline; main quest | Tough, sardonic, warm once her toes are | skin (0.86,0.68,0.56), hair (0.85,0.82,0.75), hair_style "bun", top (0.85,0.35,0.15), top2 (0.2,0.22,0.28), pants (0.2,0.22,0.28), hat "cap", gloves (0.2,0.2,0.22), scale 1.05 |
| Tove Lindqvist (`tove`) | Engineer | tessaly.gd:707 | Builds the Arc Caster | Manic inventor, talks faster than she thinks, snores | skin (0.92,0.76,0.66), hair (0.95,0.75,0.35), hair_style "short", top (0.3,0.35,0.4), top2 (0.9,0.25,0.2), pants (0.25,0.25,0.3), hat "goggles", gloves (0.85,0.5,0.15) |
| Olek (`olek`) | Quartermaster | tessaly.gd:710 | Shop | Shrugging, comic, honest about knowing nothing | skin (0.7,0.52,0.42), hair (0.25,0.18,0.12), hair_style "short", top (0.2,0.55,0.55), top2 (0.85,0.85,0.8), pants (0.3,0.28,0.25), beard true, hat "cap", scale 1.08 |
| Dr. Anwen Saar (`saar`) | Meteorologist | tessaly.gd:713 | Weather Eyes side quest | In love with terrible weather | skin (0.45,0.32,0.25), hair (0.12,0.1,0.1), hair_style "long", top (0.92,0.92,0.95), top2 (0.35,0.5,0.9), pants (0.25,0.28,0.4), hat "goggles" |
| Kasimir (`kasimir`) | Hunter | tessaly.gd:716 | Frostjaw bounty | Gentle old hunter who feeds the beasts | skin (0.78,0.6,0.48), hair (0.4,0.38,0.36), hair_style "long", top (0.45,0.35,0.25), top2 (0.85,0.82,0.75), pants (0.3,0.25,0.2), beard true, hat "cap", scale 1.1 |
| Neve Oduya (`oduya`) | Elder of Saltreach | solenne.gd:704 | Leader of Saltreach; main quest | Oldest and loudest, warm, sharp memory | skin (0.42,0.29,0.22), hair (0.88,0.88,0.86), hair_style "bun", top (0.25,0.5,0.75), top2 (0.95,0.85,0.6), pants (0.3,0.28,0.3), scale 1 |
| Zara Okafor (`zara`) | Tinkerer | solenne.gd:707 | Gives the Airmail; shop | Light-fingered genius, a bit frightening | skin (0.5,0.34,0.25), hair (0.1,0.08,0.07), hair_style "short", top (0.9,0.5,0.2), top2 (0.25,0.25,0.28), pants (0.3,0.3,0.32), hat "goggles", gloves (0.25,0.2,0.15) |
| Tamsin Hale (`tamsin`) | Farmer | solenne.gd:710 | Wind pumps side quest | Plain, grateful, stubborn farmer | skin (0.88,0.7,0.55), hair (0.75,0.42,0.2), hair_style "long", top (0.4,0.6,0.3), top2 (0.85,0.8,0.65), pants (0.4,0.32,0.22), hat "ranger" |
| Matteo Reyes (`matteo`) | Mail Rider | solenne.gd:713 | Courier race side quest | Boastful, sunny, terrible liar | skin (0.75,0.55,0.42), hair (0.2,0.14,0.1), hair_style "short", top (0.78,0.25,0.3), top2 (0.9,0.85,0.75), pants (0.28,0.3,0.4), hat "cap", stubble true |
| Wren (`wren`) | Lookout | solenne.gd:719 | Receives Matteo's parcel (a cake) | Amused, sharp-eyed | skin (0.66,0.48,0.38), hair (0.3,0.2,0.12), hair_style "bun", top (0.6,0.45,0.3), top2 (0.85,0.3,0.25), pants (0.35,0.3,0.25), hat "goggles" |
| Otto Brask (`otto`) | Foreman, Cinder Rest | embrys.gd:683 | Leads Cinder Rest; main quest | Booming, fatherly, kettle on; cries when the miners return | skin (0.62,0.45,0.35), hair (0.35,0.22,0.15), hair_style "bald", top (0.2,0.55,0.55), top2 (0.95,0.6,0.2), pants (0.25,0.25,0.28), beard true, hat "helmet", gloves (0.3,0.22,0.15), scale 1.15 |
| Neeko (`neeko`) | Mechanic (age 13 and a half) | embrys.gd:686 | Gives the Frost Lance; shop; side quest | Chaos gremlin, 13 and a half, froze the cat; "stop her" | skin (0.85,0.68,0.55), hair (0.85,0.35,0.15), hair_style "short", top (0.95,0.55,0.2), top2 (0.3,0.3,0.32), pants (0.3,0.28,0.35), hat "goggles", gloves (0.25,0.2,0.15), scale 0.78 |
| Bex Ardent (`bex`) | Deputy | embrys.gd:689 | Slagjaw bounty | World-weary deputy, mourns her hat | skin (0.45,0.31,0.24), hair (0.1,0.08,0.07), hair_style "bun", top (0.75,0.25,0.25), top2 (0.25,0.22,0.2), pants (0.3,0.28,0.25), hat "ranger" |
| Keeper Aster (`aster`) | Eldest of the Keepers | oriel.gd:733 | Eldest Keeper; gives the heading to Kaldra | Serene, literal, quietly very funny ("Thank you. I polish.") | skin (0.8,0.82,0.86), hair (0.8,0.82,0.86), hair_style "bald", top (0.95,0.95,0.92), top2 (0.88,0.7,0.32), pants (0.85,0.86,0.88), hat "helmet", helmet_color (0.96,0.94,0.9), visor (0.75,0.6,1), glow true, gloves (0.75,0.78,0.82), boots (0.88,0.7,0.32), scale 1.15 |
| Keeper Quill (`quill`) | Lens-smith | oriel.gd:735 | Gives the Prism Cannon; shop | Fussy craftsman; Marisol calls Quill "he" | skin (0.8,0.82,0.86), hair (0.8,0.82,0.86), hair_style "bald", top (0.95,0.95,0.92), top2 (0.93,0.62,0.68), pants (0.85,0.86,0.88), hat "helmet", helmet_color (0.96,0.94,0.9), visor (0.4,0.95,0.9), glow true, gloves (0.75,0.78,0.82), boots (0.88,0.7,0.32), scale 1 |
| Marisol (`marisol`) | Pearl diver | oriel.gd:737 | Dawn pearls side quest | Relaxed, salty, "a diver, not a fighter" | skin (0.55,0.38,0.28), hair (0.08,0.06,0.05), hair_style "long", top (0.2,0.55,0.6), top2 (0.95,0.85,0.6), pants (0.18,0.4,0.45), hat "goggles", boots (0.2,0.5,0.55) |
| Marshal Juno Okafor (`juno`) | Marshal of Anvilhome | kaldra.gd:658 | Main quest; Grinder bounty | Steel, tired, proud; protects her town by not shooting | skin (0.38,0.26,0.2), hair (0.08,0.06,0.05), hair_style "bun", top (0.5,0.2,0.15), top2 (0.82,0.6,0.3), pants (0.2,0.17,0.16), pauldrons true, plate (0.82,0.6,0.3), boots (0.2,0.14,0.1), scale 1.08 |
| Dex Marrow (`dex`) | Gravity tinkerer | kaldra.gd:661 | Gives the Grav Sling; shop; cog quest | Jittery, singed, delighted; "I've got the scars" | skin (0.9,0.74,0.62), hair (0.75,0.35,0.15), hair_style "short", top (0.24,0.42,0.44), top2 (0.85,0.6,0.3), pants (0.22,0.32,0.34), hat "goggles", gloves (0.5,0.35,0.2), scale 0.95 |
| Elder Sefa Tull (`sefa`) | Elder of the Wayfarers | meridian.gd:599 | Elder of the pilgrims; main and side quests | Slow, kind, wry storyteller by the fire | skin (0.5,0.34,0.26), hair (0.85,0.85,0.85), hair_style "bun", top (0.55,0.3,0.25), top2 (0.85,0.65,0.35), pants (0.35,0.25,0.2), scale 0.98 |
| Rook Adeyemi (`rook`) | Wayfarer scout and disc-wright | meridian.gd:602 | Gives the Ricochet Disc; Collector bounty | Cool, exact, proud; a woman ("that throwing-blade of hers") | skin (0.4,0.27,0.2), hair (0.08,0.06,0.05), hair_style "short", top (0.25,0.42,0.4), top2 (0.85,0.62,0.3), pants (0.22,0.2,0.18), gloves (0.4,0.28,0.18), boots (0.25,0.18,0.12) |
| Keeper-Warden Lio (`lio`) | Warden of the Garden | seren.gd:846 | Gives the Lumen Tether; main quest | Gracious host, over-polite then "Not gently. I have changed my mind."; script calls Lio "it" | skin (0.93,0.92,0.88), hair (0.93,0.92,0.88), hair_style "bald", top (0.93,0.92,0.88), top2 (0.92,0.74,0.38), pants (0.85,0.84,0.8), hat "helmet", helmet_color (0.35,0.85,0.75), visor (0.5,1,0.9), boots (0.85,0.72,0.4), gloves (0.9,0.75,0.45), glow true, scale 1.12 |
| Bramble (`bramble`) | Keeper tinker | seren.gd:848 | Maker seeds quest; upgrades the Tether | Bubbly, tiny, talks to seeds; script calls Bramble "it" | skin (0.93,0.92,0.88), hair (0.93,0.92,0.88), hair_style "bald", top (0.93,0.92,0.88), top2 (0.4,0.8,0.95), pants (0.85,0.84,0.8), hat "helmet", helmet_color (0.35,0.85,0.75), visor (0.5,1,0.9), boots (0.85,0.72,0.4), gloves (0.9,0.75,0.45), glow true, scale 0.92 |
| Hollis Brand (`hollis`) | Keeper of Stormwatch | vesper.gd:576 | Sent the parcel; gives the Gust Glider; main quest | Weather-beaten, exact, funny; undone by the first clear sky. "An old woman in a storm coat, goggles pushed up into white hair" (vesper.gd:1025) | skin (0.62,0.45,0.35), hair (0.82,0.82,0.84), hair_style "bun", top (0.25,0.32,0.4), top2 (0.85,0.55,0.2), pants (0.25,0.24,0.24), hat "goggles", boots (0.25,0.2,0.16), scale 1.02 |
| Wren (`wren`) | Sonde Runner | vesper.gd:578 | Hollis's grandchild; sondes side quest | 13 and three quarters, breathless, brave; "she" | skin (0.85,0.66,0.52), hair (0.85,0.45,0.15), hair_style "short", top (0.95,0.5,0.15), top2 (0.3,0.3,0.35), pants (0.3,0.3,0.34), hat "goggles", backpack true, scale 0.85 |
| Harl (`harl`) | Miner | embrys.gd:694-700 | Caged by Krell, rescued | Grumbling, relieved | skin (0.55,0.4,0.3), hair (0.2,0.15,0.1), hair_style "short", top (0.3,0.5,0.75), top2 (0.95,0.6,0.2), pants (0.3,0.3,0.32), hat "helmet", stubble true |
| Mags (`mags`) | Miner | embrys.gd:694-700 | Caged by Krell, rescued | Coffee jokes | skin (0.88,0.7,0.58), hair (0.2,0.15,0.1), hair_style "long", top (0.75,0.45,0.25), top2 (0.95,0.6,0.2), pants (0.3,0.3,0.32), hat "helmet", stubble false |

Voices with no human body (no model needed from this pipeline): Pip, THE CRADLE, THE TITAN, The Receiver, The Choir (a tree), Krell PA, Excavator.

### 1.3 Same name, different person (do not merge)

| Name | Who |
|---|---|
| Rook | Rook Adeyemi, old bearded man, Halcyon. Rook Adeyemi, young woman, Meridian (exact same full name). "First Mate Rook", a bruiser robot, Vesper dock |
| Juno | Juno, bartender, Halcyon. Marshal Juno Okafor, Kaldra |
| Sefa | Sefa Ondine, Halcyon. Elder Sefa Tull, Meridian |
| Wren | Crowd in Halcyon and in Oriel; lookout in Solenne; the girl in Vesper |
| Mags | Armourer, Halcyon. Miner, Embrys |
| Pell | Postmaster, Halcyon. Crowd, Solenne. Pell the Younger, Haven. "Acquisitions Director Pell", a bruiser, Seren |
| Hollis | Crowd, Kaldra. Hollis Brand, Vesper |
| Lio | Crowd human, Halcyon. Keeper-Warden Lio, Seren |
| Tamsin | Crowd, Halcyon. Tamsin Hale, Solenne. Tamsin Reyes, crowd, Kaldra |
| Others | Ines (Halcyon, Solenne), Pim (Embrys, Kaldra), Neve (Jungle crowd, Oduya), Anwen (Saar, Meridian crowd), Teodor (Oriel, Meridian), Keeper Sorrel (Oriel, Seren), Brannoc/Brannoch (Halcyon, Kaldra), Reyes (Oona, Matteo, Tamsin), Okafor (Zara, Juno) |

Key new character data by `level + npc_id`, never by first name.

### 1.4 Crowd NPCs (all 47; all have a name label, one repeated line, `wander = true`)

Fixed parts are in the code; parts marked random are re-rolled with `randi()` on EVERY level load, so the same townsperson changes hair and hat each visit.

| Level | hair colour | hair_style | top2 | pants | hat | title |
|---|---|---|---|---|---|---|
| jungle:475-480 | (0.15,0.1,0.07) | random short/long/bun | top darkened 0.3 | (0.28,0.27,0.3) | per person | none |
| halcyon:378-384 | (0.15,0.1,0.07) | random short/long/bun | top darkened 0.3 | (0.28,0.27,0.3) | per person | none |
| tessaly:743-749 | (0.15,0.1,0.07) | random short/long/bun | top darkened 0.3 | (0.28,0.27,0.3) | random cap/none/goggles | none |
| solenne:742-748 | (0.12,0.09,0.07) | random short/long/bun | top darkened 0.3 | (0.35,0.3,0.26) | random ranger/none/cap | none |
| embrys:721-727 | (0.12,0.09,0.07) | random short/long/bun | (0.95,0.6,0.2) | (0.3,0.3,0.32) | random helmet/none/cap | none |
| oriel:764-774 humans | (0.12,0.09,0.07) | random short/long/bun | (0.95,0.9,0.8) | (0.3,0.32,0.35) | random none/cap | none |
| oriel:764-774 Keepers | as 1.5, visor per person, sash (0.88,0.7,0.32), scale 1.0 | bald | | | helmet | none |
| kaldra:687-693 | (0.12,0.09,0.07) | random short/long/bun | (0.82,0.6,0.3) | (0.25,0.22,0.2) | random none/cap/goggles | none |
| meridian:628-634 | (0.12,0.09,0.07) | random short/long/bun | (0.85,0.65,0.35) | (0.3,0.24,0.2) | random none/cap/none | none |
| seren:874-879 | Keeper style, accent per person, scale 0.95 | bald | | | helmet | "Keeper" |
| haven:655-661 | (0.3,0.25,0.2), Nana (0.85,0.85,0.85) | short, Marta long | (0.4,0.35,0.25) | (0.3,0.28,0.24) | none | "Haven" |
| vesper:601-607 | (0.3,0.25,0.2) | short | (0.85,0.55,0.2) | (0.28,0.27,0.27) | goggles | "Stormwatch" |


| Level:line | Name | Skin | Top (or accent) | Hat | Notes for design |
|---|---|---|---|---|---|
| jungle:462 | Tomas | 0.7,0.5,0.4 | 0.2,0.6,0.65 | cap | Ate the leaves once; rueful clown |
| jungle:463 | Neve | 0.9,0.75,0.62 | 0.75,0.4,0.3 | none |  |
| jungle:464 | Arjun | 0.55,0.38,0.28 | 0.45,0.5,0.7 | none | Practical, gives combat advice |
| jungle:465 | Lia | 0.62,0.45,0.35 | 0.8,0.65,0.3 | none | Mother; Ilsa taught her kids |
| jungle:466 | Old Fen | 0.85,0.7,0.6 | 0.5,0.45,0.4 | ranger | Forty years on Verdance; should be old and grey, is dark-haired now |
| halcyon:371 | Tamsin | 0.9,0.75,0.62 | 0.3,0.55,0.75 | none | Nervous of railings |
| halcyon:372 | Dov | 0.55,0.4,0.3 | 0.85,0.55,0.25 | cap | Dock worker, grumbles about fees |
| halcyon:373 | Ines | 0.72,0.52,0.4 | 0.65,0.35,0.55 | none |  |
| halcyon:374 | Brannoc | 0.82,0.66,0.55 | 0.4,0.45,0.35 | goggles | Dubious thrill seeker |
| halcyon:375 | Lio | 0.6,0.45,0.38 | 0.9,0.85,0.8 | none | Human, not a Keeper |
| halcyon:376 | Wren | 0.88,0.7,0.6 | 0.35,0.65,0.6 | cap |  |
| tessaly:737 | Pavla | 0.9,0.75,0.62 | 0.55,0.2,0.25 | random | Exhausted |
| tessaly:738 | Ruben | 0.55,0.4,0.3 | 0.25,0.45,0.7 | random | Sly |
| tessaly:739 | Signe | 0.85,0.66,0.55 | 0.3,0.55,0.4 | random | Dreamy |
| tessaly:740 | Hakon | 0.75,0.58,0.45 | 0.7,0.45,0.2 | random | Wary |
| tessaly:741 | Maren | 0.62,0.45,0.38 | 0.45,0.3,0.6 | random |  |
| solenne:736 | Amara | 0.45,0.31,0.24 | 0.85,0.35,0.3 | random | Proud cook's descendant |
| solenne:737 | Joss | 0.82,0.64,0.5 | 0.3,0.5,0.8 | random |  |
| solenne:738 | Pell | 0.6,0.44,0.34 | 0.55,0.6,0.3 | random | Sand complaint |
| solenne:739 | Ines | 0.9,0.74,0.62 | 0.7,0.35,0.65 | random |  |
| solenne:740 | Bram | 0.35,0.25,0.2 | 0.85,0.6,0.25 | random | Lookout type |
| embrys:716 | Dima | 0.45,0.31,0.24 | 0.2,0.55,0.55 | random | Rescued miner; "she" (embrys.gd:1359) |
| embrys:717 | Ruth | 0.82,0.64,0.5 | 0.85,0.35,0.3 | random |  |
| embrys:718 | Tobias | 0.6,0.44,0.34 | 0.55,0.6,0.3 | random |  |
| embrys:719 | Pim | 0.9,0.74,0.62 | 0.7,0.35,0.65 | random |  |
| oriel:759 | Keeper Lune | porcelain | visor 0.55,0.85,1.0 | helmet | Visor (0.55,0.85,1.0) |
| oriel:760 | Keeper Sorrel | porcelain | visor 1.0,0.75,0.5 | helmet | "I have asked to be registered." |
| oriel:761 | Teodor | 0.6,0.45,0.35 | 0.85,0.55,0.3 | random | Human raised among Keepers |
| oriel:762 | Wren | 0.88,0.72,0.6 | 0.4,0.75,0.55 | random | Lost two hats |
| kaldra:682 | Hollis | 0.6,0.45,0.35 | 0.55,0.4,0.3 | random | Forty years a salvager, cries; should be old |
| kaldra:683 | Tamsin Reyes | 0.86,0.7,0.58 | 0.3,0.5,0.55 | random | Hungry, angry |
| kaldra:684 | Old Brannoch | 0.86,0.7,0.58 | 0.6,0.55,0.4 | random | Should be old |
| kaldra:685 | Pim | 0.86,0.7,0.58 | 0.75,0.4,0.3 | random |  |
| meridian:623 | Old Teodor | 0.55,0.38,0.28 | 0.6,0.4,0.3 | random | Sixty years walking; should be very old |
| meridian:624 | Mira Kell | 0.82,0.66,0.54 | 0.35,0.5,0.6 | random | Indignant |
| meridian:625 | Little Bo | 0.82,0.66,0.54 | 0.8,0.55,0.3 | random | CHILD, scale 0.7 |
| meridian:626 | Anwen | 0.82,0.66,0.54 | 0.55,0.35,0.6 | random |  |
| seren:869 | Keeper Ash | porcelain | accent 0.85,0.55,0.65 | helmet |  |
| seren:870 | Keeper Fen | porcelain | accent 0.55,0.8,0.55 | helmet | Gentle grudge |
| seren:871 | Keeper Rue | porcelain | accent 0.7,0.65,0.95 | helmet | Offers to water you |
| seren:872 | Keeper Sorrel | porcelain | accent 0.95,0.8,0.45 | helmet | Devoted: "It is a good job." |
| haven:650 | Old Tam | 0.6,0.45,0.35 | 0.55,0.5,0.35 | none | Lost his boat; old |
| haven:651 | Marta | 0.85,0.65,0.5 | 0.55,0.5,0.35 | none | Goat farmer |
| haven:652 | Pell the Younger | 0.5,0.36,0.26 | 0.55,0.5,0.35 | none | Young, asks about the Veil; probably a teenager, scale is 1.0 now |
| haven:653 | Nana Vega | 0.72,0.54,0.42 | 0.55,0.5,0.35 | none | Grandmother; human body today, see section 0 item 10 |
| vesper:598 | Ossian | 0.5,0.36,0.26 | 0.3,0.36,0.42 | goggles |  |
| vesper:599 | Lark | 0.9,0.72,0.6 | 0.3,0.36,0.42 | goggles |  |

### 1.5 The two Keeper styles (porcelain Builder androids, not humans)

| | Oriel `_keeper_style(visor, sash, s=1.05)` oriel.gd:710 | Seren `_keeper_style(accent, s=1.0)` seren.gd:825 |
|---|---|---|
| skin, hair | (0.8,0.82,0.86) silver | (0.93,0.92,0.88) porcelain |
| top | (0.95,0.95,0.92) | (0.93,0.92,0.88) |
| top2 | sash argument | accent argument |
| pants | (0.85,0.86,0.88) | (0.85,0.84,0.8) |
| helmet_color | (0.96,0.94,0.9) ivory | (0.35,0.85,0.75) teal |
| visor | visor argument, differs per Keeper | (0.5,1.0,0.9) for all |
| gloves / boots | (0.75,0.78,0.82) / (0.88,0.7,0.32) | (0.9,0.75,0.45) / (0.85,0.72,0.4) |
| flags | hat "helmet", hair_style "bald", glow true | same |

### 1.6 Krell soldiers (scripts/combat/enemy.gd)

`_build_trooper()` line 219-233, shared by trooper, aegis and bulwark:
`skin (0.6,0.45,0.35), top (0.3,0.32,0.36), top2 (0.2,0.21,0.24), pants (0.22,0.23,0.26), boots (0.15,0.15,0.17), gloves (0.15,0.15,0.17), hat "helmet", helmet_color PLATE, pauldrons true, plate PLATE, hair_style "bald"`; visor default (1.0,0.5,0.15). PLATE = yellow (0.95,0.72,0.15), or red (0.85,0.25,0.2) when `elite`. Carries `Gear.blaster()`.

| Type | Name | hp / speed / capsule r, h | Extra model |
|---|---|---|---|
| trooper | Krell Trooper | 70 / 4.6 / 0.4, 1.8 | none |
| aegis | Krell Aegis Trooper | 95 / 4.2 / 0.45, 1.8 | starglass tower shield, lines 235-249 |
| bulwark | Board Bulwark | 110 / 3.8 / 0.5, 1.9 | steel riot shield with teal tether ring, lines 251-264 |

- Elite: hp x2.2, `_model.scale *= 1.15`. Named bounty bosses also set the enemy node `scale = 1.2`, so 1.38 in total.
- Tone: beaten soldiers do not die, they blink home by recall beacon (line 1119-1123). Pip: "He's just a man in a very heavy hat now."
- Named humanoid elites: "Krell Sergeant" (halcyon:397, tessaly:788, solenne:791), "Krell Praetorian" aegis (oriel:844), "Board Sergeant Hale" (meridian:688), "The Collector" trooper (meridian:694), "Board Foreman Odell" bulwark (seren:926), "The Underwriter" trooper (seren:930), "The Bailiff" bulwark (haven:725), "The Quartermaster" bulwark (vesper:648). All look identical today apart from size.
- People by dialogue, but built as `bruiser` ROBOTS: Commodore Hesk (oriel:850, "He's here"), Acquisitions Director Pell (seren:958), Dockmaster Ulric (oriel:877), Refinery Boss Grull (embrys:811), Yardmaster Brandt (kaldra:782), Tollmaster Vey (meridian:722), Repo Foreman Dask (haven:753), First Mate Rook (vesper:676), Krell Quartermaster (solenne:810), Krell Foreman (tessaly:788). Ambiguous in the source whether they are robots or pilots. Suggestion: a bruiser variant with an open cab and a human bust.
- Vesper's Syndicate should be red: "they painted over the yellow with red" (vesper.gd:599), but the troopers there are still yellow. Note that elite is already red, so a red faction needs another elite signal (see 5.5).

## 2. Style keys and values in use, with counts

Counts are per character instance: 60 fixed NPCs + 47 crowd = 107. Bosses and troopers are noted separately.

| Key | Values and counts |
|---|---|
| hero | true: Jax, Rina (2) |
| hair_style | fixed NPCs: short 22 (8 are Korr), long 17 (10 are Ilsa), bun 13, bald 7, hero 1. Crowd: random of short/long/bun 35, bald (Keepers) 6, short 5, long 1 (Marta). Korr boss and both Vances short; troopers bald |
| hat | fixed NPCs: goggles 22 (10 are Ilsa), helmet 7 (3 miners, 4 Keepers), cap 5, ranger 4, none 22. Crowd fixed: none 10, helmet 6, cap 3, goggles 3, ranger 1. Crowd random: 24. Troopers helmet |
| beard | true 6: Bo, Rook (Halcyon), Pell, Olek, Kasimir, Otto |
| stubble | true: Korr 8 levels + Korr boss, Matteo, Harl (Mags passes false) |
| pauldrons | true: Korr 8 + boss, Juno Okafor, Vance in the Juggernaut, every trooper type |
| plate | (0.95,0.72,0.15) Korr NPC, Vance, normal troopers; (0.85,0.6,0.12) Korr boss; (0.82,0.6,0.3) Juno Okafor; (0.85,0.25,0.2) elites |
| helmet_color | plate colour (troopers), (0.96,0.94,0.9) Oriel Keepers, (0.35,0.85,0.75) Seren Keepers. Otto, miners and random Embrys crowd use the default (0.3,0.32,0.36) |
| visor | Oriel Keepers per person, Seren (0.5,1.0,0.9), otherwise the default orange (1.0,0.5,0.15). Otto and the miners therefore wear a full closed combat helmet with a glowing visor |
| glow | true: Jax, 10 Keepers |
| backpack | true: Jax, Rina, Wren (Vesper) |
| gauntlet | true: Jax only |
| crest, lashes, fin, pack | Rina only ("long", true) |
| gloves | set for: troopers, Korr boss, Vance x2, Mags (Halcyon), Rook (Meridian), Otto, Neeko, Dex, Brekke, Tove, Zara, Keepers. Everyone else has bare hands |
| boots | set for: troopers, Korr boss, Vance x2, all 5 named Mossgate people and their crowd, Rook (Meridian), Juno Okafor, Hollis, Marisol, Crane, Keepers |
| scale | 0.62 Vance (forced), 0.7 Little Bo, 0.78 Neeko, 0.85 Wren (Vesper), 0.92 Bramble, 0.94 Rina, 0.95 Pell / Dex / Seren crowd, 0.98 Elder Sefa, 1.0 default, 1.02 Hollis, 1.04 Oona / Vexa, 1.05 Rook (H) / Brekke, 1.08 Olek / Juno Okafor, 1.1 Kasimir, 1.12 Bo / Lio, 1.15 Otto / Aster, 1.2 Korr, 1.32 Korr boss |
| belly, iris | supported by HeroRig, never set |

Accepted by the code but hard-coded, not styleable: ranger hat colour (0.4,0.35,0.22), goggle lens glow (1.0,0.6,0.2) energy 1.5, belt (0.2,0.15,0.1), buckle (0.8,0.7,0.3), backpack (0.3,0.32,0.36). Cap uses top2. Eyebrows and beard use hair colour. Eyes are two dark dots.

There is no sex, age, build or face key. All bodies are the same body.

## 3. External contract: every touch outside humanoid.gd

### 3.1 Rest geometry a replacement must match (local to the Humanoid, scale 1)

| Node | Primitive body | HeroRig | Parent in primitive body |
|---|---|---|---|
| hips | (0, 0.95, 0) | (0, 0.95, 0) on bone `hips` | Humanoid |
| torso | (0, 1.00, 0) | (0, 0.95, 0) on bone `spine` | hips |
| head | (0, 1.74, 0) = neck base; skull centre is 0.17 higher | (0, 1.66, 0) on `head` | torso |
| arm_r / arm_l | (+-0.27, 1.60, 0) | (+-0.25, 1.52, 0) on `upper_arm_*` | torso |
| hand_r / hand_l | (+-0.27, 1.00, 0), 0.60 below the shoulder | palm (+-0.6849, 1.0356, 0.01) with the arm splayed 45 deg; about 0.65 from shoulder | arm |
| leg_r / leg_l | (+-0.13, 0.95, 0) | (+-0.13, 0.92, 0) on `thigh_*` | hips |

Hand node convention: with the arm hanging, hand -Y points along the fingers (down), +Z forward. HeroRig reproduces this through `_attach()`. Bare skull top is y 2.07, helmet top about 2.18. Feet at y 0 (sole at -0.01).

### 3.2 Attachments

| Where | Parent | What | Local transform |
|---|---|---|---|
| player.gd:134-137 | hand_r | 10 guns from `Gear.*`, one visible | pos (0,-0.02,0.02), rot (-90,0,0) deg |
| player.gd:140, 198-202 | torso | hammer stowed | pos (0.3,0.05,-0.38), rot (0,0,150) |
| player.gd:205-208 | hand_r | hammer drawn, via `reparent(node, false)` | pos 0, rot (90,0,0). Head of the hammer is at +Y 0.7 |
| player.gd:156 | torso | glider.glb | identity; scale tweened (0.15,0.6,0.6) to 1 at 391-393. The mesh was fitted to the Jax glide pose and torso origin 0.95 |
| enemy.gd:228-232 | hand_r | `Gear.blaster()`, stored as `_parts["gun"]` | pos (0,-0.02,0.02), rot (-90,0,0) |
| enemy.gd:233 | torso | `_parts["body"] = torso` | stored only; nothing uses it for trooper types because `_animate` and `_shoot` are not reached |
| enemy.gd:236-249 | hand_l | aegis shield, `_parts["shield"]` | pos (0.05,0.1,0.25), pane 0.75x1.35x0.08 at y 0.1 |
| enemy.gd:252-264 | hand_l | bulwark shield, `_parts["shield"]` | pos (0.05,0.1,0.28), plate 1.0x1.6x0.12 at y 0.1, ring at (0,0.1,0.1) |
| korr.gd:65 | head | scar box 0.012x0.09x0.01, (0.55,0.3,0.28) | pos (0.07,0.2,0.15), rot (0,0,15). Will float or sink on a new face: bake it in |
| korr.gd:67-74 | torso | jet rig box 0.5x0.5x0.22; glow strip (0,0.1,-0.12); 2 jets at (+-0.2,-0.25,-0.06); flames at jet-local (0,-0.4,0) | pos (0,0.42,-0.24) |
| korr.gd:76-86 | hand_r | heavy rifle, `Muzzle` at (0,0.05,0.85) | pos 0, rot (-90,0,0) |
| korr.gd:88 | Korr body, not the model | barrier sphere r 2.0 | pos (0,1.5,0), scale (1,1.15,1) |
| juggernaut.gd:64-71 | `_hull` | whole Humanoid as pilot | scale FORCED to 0.62 after build, pos (0,0.55,1.75) |
| ascendant.gd:105-111 | `_frame` | whole Humanoid as pilot | pos (0,-0.85,-0.1), standing upright |
| npc.gd:36-39 | the NPC, not the model | name label y 2.25, quest marker y 2.75 (+-0.08 bob), Interactable y 1.0 radius 3.0, collider cylinder r 0.35 h 1.8 | not scaled with the figure |

Name labels sit at y 2.25 whatever the scale: Korr (scale 1.2) has his head top at 2.49, so the label cuts through his face (visible in shots/g16_korr.png). Aster, Otto, Lio, Bo, Kasimir are affected too. Set label height from the model: `2.07 * scale + 0.2`, marker 0.5 above.

### 3.3 Direct pose writes and tweens (these break silently on a skinned rig)

| Where | Write | Intent | Needed on the new rig |
|---|---|---|---|
| korr.gd:130 | `_model.torso.rotation.x = 0.35` each physics frame while `_stun > 0` (3.5 s) | reeling after the barrier cracks | a `stunned` flag or pose |
| korr.gd:340 | tween `_model.hips` "position:y" to 0.6 in 0.4 s | drops to a knee | a held `kneel` pose |
| korr.gd:341 | tween `_model.torso` "rotation:x" to 0.5 in 0.4 s | same | same |
| korr.gd:348-349 | `hips.position.y = 0.95`, `torso.rotation.x = 0.0` | stands, then flies off by tweening his own `global_position` | clear the pose |

With HeroRig, `h.hips` and `h.torso` are only follower nodes under BoneAttachment3D. Writing them moves things attached to them and leaves the body still. No error is raised. Replace these four places with a pose API. No other script writes to limb pivots; `arm_l`, `arm_r`, `leg_l`, `leg_r` are never touched from outside. (`_parts["arm1"]` and `head` hits elsewhere in enemy.gd, magmaw.gd and so on are robot or beast pivots, not Humanoid parts.)

### 3.4 State fields and calls

| Field or call | Callers |
|---|---|
| speed (m/s, horizontal) | player.gd:438, 1176; enemy.gd:385; korr.gd:122, 129, 176, 183, 338; npc.gd:70 (1.4 or 0); _test.gd |
| grounded | player.gd:439 (true while swimming), 1177; enemy.gd:386; korr.gd:177, 184; ascendant.gd:112; _test.gd:3900 |
| aiming | player.gd:440, 1178; enemy.gd:387 (true whenever active); korr.gd:119, 337; ascendant.gd:215 (only in "volley") |
| aim_pitch (radians, up positive) | player.gd:441 (`pitch + 0.15`); enemy.gd:389; korr.gd:120 (x0.6); ascendant.gd:216 (-0.3) |
| gliding | player.gd:395; _test.gd:3899 |
| talking | read by npc.gd:53 (stops wandering). Never set in the game |
| attack(kind) | player.gd:931 (0, 1, 2; hit lands at 0.12 s, line 945); korr.gd:266 (0, grenade throw) |
| hurt() | player.gd:989; korr.gd:303; enemy.gd:738 and 841 call it EVERY physics frame while staggered or lifted. It must be cheap, silent, and hold the flinch rather than restart it |
| set_boot_glow | player.gd:120, 369-370, 407-408, 1012-1013, 1122, 1189 (timers) |
| cheer() | none |
| boot_glow array | humanoid.gd only. Keepers fill it by `glow` |
| hand_l.global_position | player.gd:1060-1061, start of the Lumen Tether beam |
| Muzzle.global_position | player.gd:521-525; enemy.gd:358, 392; korr.gd:221, 232, 237. Must be correct in physics frames: a rig that skips updates at distance must still update when `aiming` |
| `_phase` | private to humanoid.gd and hero_rig.gd |

### 3.5 Whole-figure transforms set from outside

- `Humanoid.rotation.y`: npc.gd:31, 60, 69; `_move_npc()` in tessaly:757, solenne:756, embrys:735, oriel:782, kaldra:701, meridian:642, seren:887, haven:669, vesper:615, and halcyon:545; player.gd:108, 435, 1022, 1036, 1175; korr.gd:194; juggernaut.gd:202 (sways +-0.4 rad).
- `Humanoid.scale`: written inside `build()`, overwritten by juggernaut.gd:70. A rig must scale by its parent.
- `Enemy._model` is a Node3D ABOVE the Humanoid: rotation.y (enemy.gd:888), rotation.z and spin while lifted (821, 836-838), scale pop on every hit to 1.12 or 1.28 and back in 0.12 s (1052-1053). `_shield_blocks` and _test.gd:1506-1515, 2528, 2971 read `_model.rotation.y` as the facing. Keep that node and its meaning.
- `visible`: npcs ilsa (jungle:600, 1009), korr (haven:886, 1270; vesper:581, 1207), dez and kito (haven:633-634, 696-697), vance pilots (juggernaut:378, ascendant:461). Hidden NPCs keep their solid StaticBody collider.
- NPC private fields written by levels: `position`, `_home`, `_target`, `_base_yaw` (each `_move_npc`, halcyon:539-545 and 1103-1105), `title` (embrys:755, which does NOT refresh the label, so Korr still reads "current prisoner" after rescue), `interact_point.radius` (jungle:601, 1010), `marker_check`.
- Shields: `_shatter_shield` hides `_parts["shield"]` (327). `_rip_shield` (286-306) reparents it to the level keeping its global transform, then tweens global_position and rotation. Keep the shield a separate Node3D with a uniform-scale parent chain; HeroRig's squash and stretch writes a non-uniform `root.scale` (hero_rig.gd:333), which would shear anything detached at that moment.
- _test.gd reads `_parts["shield"].visible`, `_humanoid`-independent hp, and `npcs[id].marker_check`.

### 3.6 Suggested additions to the facade

Keep every field above, and add: `pose := ""` with values "kneel", "stunned", "caged", "cuffed", "pilot", "arms_folded", "warm_hands", "lean"; `frozen := false` (stops time on the rig); `look_target: Vector3`; `mood := ""` (smile, frown, worried, smug, surprised); `hold_shield := false`; `throw()` as its own clip for grenades; `anim_quality` (0 full, 1 half rate, 2 paused). Nodes to add: `shield_mount` (stays upright, model space (-0.30,1.15,0.35) or so), `back_mount` and `hat_mount`.

## 4. How many are alive at once

T, A, B = trooper, aegis, bulwark. "At load" is a new visit with nothing cleared, every garrison spawned.

| Level | NPCs (hidden) | T / A / B | Pilot or boss | Humans at load, without Jax | Reinforcements, humans only |
|---|---|---|---|---|---|
| Jungle | 10 (Ilsa until rescued) | 0 | - | 10 | 0 |
| Halcyon | 13 | 5/0/0 | Korr 1 | 19 | Gauntlet round 2: +3, round 3: +2 |
| Tessaly | 12 | 8/0/0 | - | 20 | drill backup +3 |
| Solenne | 11 | 15/0/0 | Vance 1 | 27 | +3 |
| Embrys | 11 | 9/0/0 | - | 20 | 0 (magmites) |
| **Oriel** | 9 | 12/11/0 | Vance 1 | **33** | +2 in phase 2, +1 in phase 3; Vance NPC +1 after |
| Kaldra | 8 | 9/6/0 | - | 23 | +2, +1 |
| **Meridian** | 8 | 13/8/0 | (Crane boxes) | **29** | +2, +2 |
| Seren | 8 | 8/2/7 | (Crane boxes) | 25 | +2, +2; Crane +1 |
| Haven | 10 (Korr, Dez, Kito), Rina is a hero rig | 8/3/5 | - | 26 | +1, +2 |
| Vesper | 5 (Korr) | 11/4/4 | - | 24 | +1, +1 |

Largest groups within one view: the Haven party, 10 NPCs + Jax (2 of the 11 are hero rigs); Frostline Station, 11 + Jax; Halcyon Promenade, 10 or so; Saltreach and Cinder Rest, 10 + Jax; Lumen Reach, 8; fights 3 to 7 soldiers.
Plan for **12 full-quality humans on screen and 34 rigs in the tree**.

Current cost per human, in MeshInstance3D (each its own mesh and draw call, plus shadows): base body 32; hair short/long/bun +2; ranger +2, cap +2, helmet +3, goggles +3; beard +1; stubble +1; pauldrons +3; backpack +4; glow +4; gauntlet +2. Trooper 38 + blaster 5 = 43; aegis 47; bulwark 50. Oriel at load is roughly 1,350 mesh instances for people alone. A skinned figure of 3 to 5 surfaces is a large reduction even at higher triangle counts.

Costs to avoid copying from HeroRig:
- jax.glb is 7.4 MB and about 157,000 triangles (body 111k, head 33k, pack 13k). Never use that density for a crowd.
- `_update_pose` blends up to about 8 clips over 22 bones in GDScript every frame, at any distance, visible or not. One hero is fine, 34 is not. For people: parse the clips once into a static table shared by all rigs; skip the update when off screen (VisibleOnScreenNotifier3D) or beyond 60 m; half rate beyond 15 m, quarter rate beyond 30 m; always full rate when `aiming` and active. Or use AnimationTree in C++ and measure both.
- `_apply_materials` creates a fresh ShaderMaterial per surface per character (about 18 each). Share by colour, or use one material with per-instance uniforms (project runs Forward Plus, project.godot:9).
- `Humanoid._process` runs for enemies that the AI has already put to sleep (enemy.gd:725 returns beyond 65 m).

Budget proposal: body with outfit 6-8k triangles, head 3-4k, hair or hat 1-2k, props 0.5-1k; total 10-14k; 1-2 LODs (import LODs are fine); 2 to 4 surfaces; whole parts library under 10 MB. Main cast may go to 20k.

## 5. Design brief: one shared human body

### 5.1 The system

One new script `tools/blender/people.py` using common.py, exporting `assets/models/people.glb`: one armature, many skinned part meshes, shared clips. A `HumanRig` GDScript instantiates the armature and only the parts a style asks for. Do not instantiate everything and hide it (HeroRig's `_show` approach): with about 100 parts that wastes memory and node count on 34 rigs.

- **Skeleton**: keep JaxRig's names and joint positions, so all 14 clips can be shared: hips z 0.95, spine 1.08, chest 1.28, neck 1.58, head 1.70, shoulders (+-0.25, 1.52), upper arm 0.29, forearm 0.26, hand 0.14, arms splayed 45 deg at rest, thigh (+-0.13, 0.92), knee 0.52, ankle 0.15. Drop `crest`, `crest_tip`. Add `jaw`, `brow_l`, `brow_r`, `eye_l`, `eye_r`, keep `lid_l`, `lid_r`, `pack`, and add `hair` (one springy bone for ponytails and braids), `coat_f`, `coat_b` (skirt of long coats). HeroRig looks bones up by name and would fail on a missing "crest", so HumanRig must be its own class or guard those lookups.
- The pose helpers `base_pose`, `hang`, `hang_child`, `arms`, `legs`, `mirror`, the tuple/matrix `_key` override and every clip live inside jax.py (from "# animation" on, about line 800 to 1110), not in common.py. Move them to common.py or a new clips.py first.
- **Proportions** (scale 1): total height 2.05-2.10 to match both Jax and the labels; about 4.2 heads tall. Head 0.50 high, 0.44 wide, 0.46 deep (the primitive skull is only 0.29 wide; Jax's head is 0.72). Hands about 0.16 across, mitten-solid with 4 clear fingers and a thumb. Boots 0.24 wide x 0.36 long. Narrow neck, strong shoulder and hip shapes. Limbs taper towards the joint and flare at cuff and boot, as Jax's do. Big simple forms, one or two crisp details per region.
- **Faces**: large eyes set wide (0.09 spheres, coloured iris, same catchlight trick as Jax), heavy readable lids, thick shaped brows as separate meshes on brow bones, wedge or bulb noses, ears that catch the silhouette. Mouth: a closed smile line plus an open shape, with a teeth strip. Friendly, slightly caricatured. No realism, no wrinkle maps: age comes from jowl shape, brow weight, nose and ear size, posture and hair.
- **Shape keys**: `talk` (jaw open), `smile`, `frown`, `hurt`. Four are enough.
- **Materials**: reuse shaders/hero.gdshader (vertex R = AO). Give the mesh named slots: skin, hair, brow, eye_white, iris, pupil, mouth, teeth, cloth1 (top), cloth2 (top2), cloth3 (pants), leather (boots), glove, metal (plate), accent, glow. Mapping top/top2/pants/boots/gloves/plate from the existing dictionaries keeps every level script working unchanged. Blush, freckles, stubble and weathering in vertex G and B, as Jax's belly and speckles are.

### 5.2 Swappable parts

| Part | Variants |
|---|---|
| Body build (`build`) | slim, average, broad (wedge), heavy (barrel), stout (short round), child. Six torso and limb lofts on the same joints. Child: head 1.15x, node scale 0.7-0.85 |
| Shape | `chest` flat / soft / full and hip width as loft parameters, not separate skeletons |
| Height | node scale 0.7 to 1.2, as now |
| Age (`age`) | child, teen, adult, mature, elder. Elder adds: posture offset (spine +8 deg, head -6), sunken cheeks or jowl, larger ears and nose, bushier brows, optional walking stick |
| Head shape (`face`) | oval, round, square jaw, long, heart, wide-jowled, gaunt. Seven baked heads generated from one head function with parameters, as jax.py's `head_base` |
| Nose | button, wedge, hawk, bulb, broad, long |
| Brows | thin arch, straight thick, bushy, angry V, worried, none (Keepers) |
| Ears | small, round, large, pointed-out |
| Eyes | wide, sleepy, narrow, crinkled; iris colour |
| Hair | crop, side part, quiff, swept-back, curls short, afro, locs tied, braids crown, long loose, long braid, low bun, high bun, bob, undercut, ponytail, wild tufts, bald with fringe, shaved |
| Facial hair | stubble (vertex colour), moustache, handlebar, goatee, short beard, full beard, braided beard |
| Head gear | ranger hat, flat cap, peaked cap, woolly hat, fur ushanka, headscarf, wide sun hat, hard hat with lamp, goggles up on the forehead, goggles down, hood up, hood down, storm sou'wester, visor headband, trooper helmet, Keeper helmet |
| Upper wear | work shirt, waistcoat, short jacket, parka, apron, poncho, long coat, uniform tunic, robe with sash, lab coat, overalls, wrap top, plated armour |
| Lower wear | trousers, tucked trousers, shorts and leggings, skirt over leggings, robe skirt |
| Feet | work boots, tall boots, fur boots, sandals, dress shoes, swim boots, Keeper hooves (gold) |
| Extras | tool belt, satchel, bandolier, scarf, shawl, badge, epaulettes, gloves, knee pads, wrist gauntlet, backpack, rope coil, glasses, monocle, earring |

A town crowd needs at least 3 builds, 5 heads and 6 hair or hat shapes in view for people to stop looking like clones. Assign crowd looks by a fixed seed from `level + name`, not `randi()`, and stop the everyone-has-dark-hair default: (0.15,0.1,0.07) for all 35 random crowd people.

### 5.3 New optional style keys

`build`, `age`, `face`, `nose`, `brows`, `ears`, `eyes`, `iris`, `hair_style` (extended; keep short/long/bun/bald as aliases), `facial_hair` (keep `beard`, `stubble`), `hat` (extended, keep old names), `outfit` (family name), `extras` (array), `idle` (personality idle), `voice` (pitch for the talk blip). Unknown values must fall back to the old look, not fail.

### 5.4 Outfit families

| Family | Level | Materials and shapes | Colours |
|---|---|---|---|
| Mossgate frontier | Jungle | rolled sleeves, waistcoats, canvas, leaf-pattern scarves, ranger hats, tall mud boots | olive (0.4,0.45,0.25), moss (0.3,0.42,0.3), plum (0.55,0.35,0.6), mustard (0.95,0.8,0.35), teal (0.2,0.6,0.65), leather (0.28,0.2,0.14) |
| Halcyon port | Halcyon | smart short jackets, high collars, brass buttons, wind scarves, safety clips on belts | navy (0.2,0.3,0.5), cream, rose (0.85,0.2,0.6), brass (0.9,0.75,0.3), sunset orange |
| Frostline | Tessaly | big quilted parkas, fur trim, mittens, woolly hats, snow goggles | signal orange (0.85,0.35,0.15), slate (0.3,0.35,0.4), teal, white fur (0.85,0.82,0.75) |
| Saltreach | Solenne | loose linen, wraps, wide sun hats, sandals, salt-bleached patterns, ancestral ship patches | sky blue (0.25,0.5,0.75), sand (0.95,0.85,0.6), terracotta, farm green (0.4,0.6,0.3) |
| Cinder Rest miners | Embrys | overalls, leather aprons, hard hats with lamps, reflective bands, soot | teal (0.2,0.55,0.55), safety orange (0.95,0.6,0.2), charcoal (0.3,0.3,0.32) |
| Lumen Reach islanders | Oriel | light tunics, rope belts, net shawls, shell buttons | sea green (0.4,0.75,0.55), cream (0.95,0.9,0.8), coral |
| Oriel Keepers | Oriel | smooth ivory porcelain, silver hands, gold sash and feet, dome helmet, single glowing face band in a personal colour | ivory (0.96,0.94,0.9), gold (0.88,0.7,0.32), silver (0.8,0.82,0.86) |
| Anvilhome salvagers | Kaldra | patched coats, riveted shoulder plates, tool rolls, brass gears as ornaments | rust (0.5,0.2,0.15), brass (0.82,0.6,0.3), petrol (0.24,0.42,0.44), soot brown |
| Wayfarers | Meridian | layered travelling robes, blanket shawls, woven bands, small lanterns and bells on belts | dusk red (0.55,0.3,0.25), ochre (0.85,0.65,0.35), sage (0.25,0.42,0.4), violet (0.55,0.35,0.6) |
| Seren Keepers | Seren | petal collar, teal domed head, gold joints, gardener's tools, tether ring brooch, moss in the seams | porcelain (0.93,0.92,0.88), teal (0.35,0.85,0.75), gold (0.85,0.72,0.4), personal petal accent |
| Haven valley | Haven | knitted jumpers, braces, wellies, boat ropes; party version with a lantern pin | moss (0.55,0.5,0.35), oat, river blue, courier orange accents. Today all four wear the same top |
| Stormwatch | Vesper | long waxed storm coats, goggles, lanyards, lightning-proof rubber boots | storm blue (0.3,0.36,0.42), copper orange (0.85,0.55,0.2) |
| Krell and Board security | Halcyon to Haven | boxy plates over a dark undersuit, faceless helmet with one orange visor bar, recall beacon on the chest, a printed asset number. Slightly comic: helmet too large | plate yellow (0.95,0.72,0.15), charcoal (0.3,0.32,0.36), black hazard stripes |
| Gale Syndicate | Vesper | the same armour badly overpainted, sashes, goggles, stolen badges, yellow showing through scratches | red (0.75,0.2,0.18) over yellow, black sash |
| Krell Board | Solenne, Oriel, Kaldra, Meridian, Seren | sharp tailored suits, sharp lapels, gold ledger pins | white (0.92,0.92,0.94), charcoal (0.18,0.19,0.24), gold (0.95,0.72,0.15) |

### 5.5 Soldiers

One armoured body, three load-outs. Distinguish by silhouette, not colour alone: trooper = slim, blaster, short antenna; aegis = tall crest, glass tower shield on the left arm, side-on stance; bulwark = heavy build, small head sunk in a wide collar, riot shield with the glowing teal ring centred and unobstructed (it is the gameplay hint). Elite = red plates plus a crest, cape strip or shoulder pennant, so that a red Syndicate faction stays readable. Give named ones one prop each: Collector, a ring of cage keys; Underwriter, a monocle visor and clipboard, price tags; Bailiff, a sash of eviction notices and a stamp; Quartermaster, a crate-lid shield and pencil behind the helmet; Sergeant Hale, a whistle. Add idle moments when not active: yawn, tap the helmet, lean on the shield. Hurt and beaten should be comic: helmet knocked round, a startled jump before the recall flash.
Blocking is only an angle test (forward dot > 0.35, about +-70 deg), so the shield model can change freely, but keep it wide enough to look as if it covers that arc.

### 5.6 Main cast art direction

- **Rina Vega** (HeroRig, not the human body). Jax's sister: already (0.24,0.52,0.78) skin and orange jacket. Make her clearly not a recoloured Jax: slimmer jaw, fuller long crest tied back with a work band, half-lidded "I'm not impressed" eyes, small closed-mouth smirk instead of his permanent grin, grease mark on a cheek, rolled sleeves, tool belt, spanner in the back pocket, courier badge. Pose: arms folded by default, one hip out. Party version: jacket open, small lantern pin. Iris amber or teal to separate from Jax's green. Her mouth shape needs its own head mesh, because the grin is modelled into Jax_head.
- **Dr. Ilsa Varn**. Mid-thirties field scholar. Slim, slightly forward lean, long neck, quick hands. Heart-shaped face, large curious eyes, long straight nose, freckles, expressive thin brows. Chestnut hair (0.55,0.35,0.18) in a half-collapsed pile stuck through with a pencil, goggles on the forehead. Sand field coat with full pockets, notebook on a strap, chalk dust on the cuffs, star lens pendant. Idle: scribbles in the notebook, peers at things. She appears in 10 levels, so spend the most here after Korr. Cheap per-planet additions: parka (Tessaly), sun scarf (Solenne), soot apron (Embrys), flower behind the ear (Seren), party shawl (Haven).
- **Silas Korr**. Fifties, big wedge torso, small hips, boxer's nose, square jaw, silver crop, stubble, scar over his left eye. The scar node is at head +X (0.07), which is his own left side; keep it there in every appearance (today only the boss has it). Heavy flat brows, one always lower. Four states: (1) Commander: black armour, yellow plates (0.85,0.6,0.12), jet rig, rifle, scale 1.32. (2) Tessaly wreck: cracked plates, one pauldron gone, beacon dark, hair mussed, sitting on the vault floor (vault position tessaly:721). (3) Embrys prisoner: undersuit only, orange bands, hands on the cage bars. (4) Bounty hunter from Oriel on: long ochre-gold armoured coat (Rina: "a bounty hunter in a gold coat", haven.gd:1423), Krell logo scraped off, cuffs on the belt. Haven party: same coat, a flower from the Keepers in the buttonhole, arms crossed, mortified. The jump from 1.32 to 1.2 scale is explained by losing the rig. All of his dictionaries are identical today, so this needs level-specific style changes at the lines in 1.1.
- **Director Rhys Vance**. One face for both fights. Forties, tall, narrow, immaculate: long oval face, high cheekbones, thin arched brows, small perfect smile, silver-grey hair swept back like a helmet (settle on (0.42,0.42,0.44) with white temples), manicured gloves, very shiny shoes (Oduya: "Very clean shoes"). Outfits: Solenne, white expedition suit with gold shoulder pieces and red cravat; Oriel, charcoal suit with white lapels ("a man in a fine suit"). After defeat: hair collapsed over one eye, one lapel torn, still adjusting a cufflink. Idle: checks a pocket watch. Seat him properly in both cockpits and give the Juggernaut a real glass canopy so he can be seen.
- **Chairwoman Crane** (Odette or Odessa, to be decided). Sixties, small, upright, motionless: the opposite of Vance. Long heron neck, hooded pale eyes, thin straight mouth, sharp cheekbones, hair in a sculpted silver roll (0.78,0.78,0.8). Ivory high-collared coat dress with a stiff cape collar like folded wings, gold trim (0.95,0.72,0.15), black gloves, gavel-headed cane, ledger pin. Scale about 0.95. Same model in three places: Executor dome, Liquidator bridge (needs a window), and the arrest scene, where the collar is singed and one strand of hair is loose. Never horror: a frosty headmistress.
- **Captain Maren Vex** (new). Late thirties ex-Board pilot. Lean, slouching, chin up. Asymmetric undercut with a storm-grey streak, one raised brow, crooked grin, gold tooth. Old yellow Board flight suit under a red greatcoat with cut-off sleeves, flying goggles, white scarf. Same training as Korr: echo his stance and plate shape. Needs a pilot version for the dome and a standing version for vesper.gd:1322, smoke-smudged with hair on end.
- **Nana Vega** (haven crowd). Recommended: rebuild on HeroRig as an old amphibian, since she is a Vega: paler blue-grey skin with a lighter belly, drooping short crest, half-moon glasses, wide soft smile with a tooth gap, knitted shawl in courier red and orange, slippers, wooden spoon. Scale 0.85, stooped. `hero` styles have no elder parts yet, so this needs a crest variant and a posture offset. If kept human, Haven needs a line explaining her. A decision for the project lead.
- **Oona Reyes**. Forties marshal. Broad, planted, thumbs in belt. Dark brown skin, square face, strong straight brows, tight high bun with grey at the temples, faint smile only in one corner. Moss uniform tunic, marshal's star, radio on the shoulder. Party: collar undone.
- **Dez**. Fifties shopkeeper, gender not stated. Stout build, round face, red hair (0.75,0.3,0.2) in a messy top knot, magnifier goggles, plum waistcoat over rolled sleeves, apron of small tools, ring of keys, one eyebrow always pricing you. Party: rockets sticking out of the bag.
- **Kito**. Early twenties ranger, gender not stated. Slim, long-limbed, still. Wide ranger hat tilted down, bright eyes under it, olive short cloak, quiver, feather. Idle: checks the wind, balances a bolt.
- **Hollis Brand**. Seventies, small but iron-straight. Deeply tanned long face, hawk nose, crow's feet built into the eye shape, big white bun blown sideways, goggles pushed up into it, long waxed storm coat with a log book in the pocket and a brass anemometer on a chain. After the storm breaks: coat open, face turned to the sun. Give her a real `look up` pose for vesper.gd:1371.
- **Wren (Vesper)**. 13 and three quarters. Child body, scale 0.85, all elbows and knees, orange tufts (0.85,0.45,0.15), oversized goggles, gap teeth, patched orange jacket like a junior courier, bundle of balloon string on the back. Never stands still. Family likeness to Hollis: same nose and brow shape.

### 5.7 Everyone else who speaks

| Who | Direction |
|---|---|
| Bo | Huge pear shape, bald, chestnut beard, mustard shirt, apron with glowing juice stains, laughs with his whole body |
| Rook (Halcyon) | Sixties sea-dog, broad, white beard, navy peaked cap and brass-buttoned coat, pipe-shaped comms wand |
| Pell | Seventies, tiny, stooped, bald with white side tufts and walrus moustache, postal waistcoat, satchel bigger than he is, bad knees |
| Juno (Halcyon) | Thirties, pink high bun, black waistcoat and gold tie, cloth over shoulder, one elbow on an invisible bar |
| Mags (Halcyon) | Forties, stocky, cropped blonde hair, burn-scarred gloves, pink-trimmed gunsmith apron, ear defenders round the neck |
| Sefa Ondine | Forties, tall, still, long black hair with a gold clasp, indigo robe, white cotton gloves, thin glasses on a chain |
| Vexa | Theatrical hourglass or tall and razor thin, magenta wave of hair, white tailcoat with huge lapels, microphone wand, sparkling lashes |
| Brekke | Sixties, broad, pale silver bun under a peaked cap, giant orange parka, mug of something hot, chilblained nose |
| Tove | Twenties, blonde tufts frozen upright, one orange glove missing, cables round the neck, eyes too wide |
| Olek | Fifties, big and soft, dark beard with ice in it, woolly cap, teal parka, price tags on everything |
| Saar | Thirties, dark braid, white lab parka, blue scarf, barometer, looking up at the sky with joy |
| Kasimir | Sixties, tall, long grey hair and beard, fur-collared coat, fish in the pocket, very gentle eyes |
| Oduya | Eighties, short, bright blue wrap, white bun with shells, big earrings, staff, voice bigger than her |
| Zara | Late twenties, wiry, short curls, goggles, orange work vest, pockets full of other people's parts, wicked smile |
| Tamsin Hale | Forties, sun-reddened, copper braid, wide straw hat, green shirt, soil on the knees |
| Matteo | Mid-twenties, handsome and knows it, quiff under a mail cap, red jacket (a homage to Jax), scarf always blowing |
| Wren (Solenne) | Thirties, lookout, sun-striped face where the goggles sit, telescope, cake crumbs |
| Otto | Fifties, enormous barrel, bald, big brown beard, teal overalls, real hard hat with lamp and a visible face, mug, soot |
| Neeko | Child body 0.78, red hair exploding out of goggles, overalls covered in Krell warning stickers, singed gloves, scowl of concentration |
| Bex | Thirties, lanky, long face, red deputy coat, new hat still with its label on (she lost her favourite) |
| Harl, Mags (Embrys) | Prison-tired: soot, dented hard hats, torn orange bands. Harl heavy-set and unshaven; Mags wiry with a long plait and a tin cup |
| Aster | Tallest Keeper, violet face band, floor-length gold sash, polishing cloth tucked in it, hands folded |
| Quill | Keeper with extra lens loupes on the helmet, cyan band, pink sash, thin arms, spare lenses on the belt |
| Marisol | Twenties, swimmer's shoulders, long wet-look black hair, teal dive suit, pearl necklace, bare feet or swim boots |
| Juno Okafor | Fifties, broad and tall, dark skin, tight grey-streaked bun, rust coat with one riveted brass shoulder, gear-shaped marshal's badge |
| Dex | Twenties, thin, ginger hair standing up, eyebrows partly singed off, goggles, coat hem that slowly floats |
| Elder Sefa Tull | Eighties, round and small, white bun with woven bands, layered red shawls, lantern on a stick, tea |
| Rook (Meridian) | Late twenties, athletic, short dark curls, sage tunic, one padded throwing sleeve, bandolier of discs |
| Lio | Very tall slender Keeper, teal petal helm, gold accent, long gardener's coat of porcelain petals, bows from the waist |
| Bramble | Smallest Keeper, blue accent, oversized tool-hands, sprout growing from the helmet, hops |
| Keeper face | No mouth. All expression from the glowing band: shape changes (narrow = smile, wide = surprise), head tilts and hand gestures |

Crowd: give each named townsperson the one joke in their line as a visible prop (Marta: goat sticker; Old Tam: oar and wellies; Tomas: green tongue; Wren of Oriel: no hat; Signe: looking up; Little Bo: wooden toy robot like Pip). It costs little and is what players will notice.

## 6. Order of work with the best return

1. Turn guns to `+90` and give shields an upright mount. Small edits, visible in every fight.
2. In DialogueUI `_show_current()`, look up the speaker in the level's `npcs` (`speaker.to_lower()` matches every named id: "Oduya", "Saar", "Lio", "Crane" is `crane_npc`), set `talking` on that NPC or on Jax, clear the others, turn the listener's head, and push a two-shot camera. Crowd NPCs are not stored in `npcs`; store them.
3. Add the pose API and move Korr's kneel and stun to it before replacing the body.
4. Move jax.py's clip code into a shared module, then build the human body, heads and clips.
5. Soldiers first (up to 23 in one level), then Korr, Ilsa, Rina, then crowds, then the one-level cast.
6. Vance, Crane and Vex: seated pilot versions and transparent canopies.

New clips needed beyond Jax's 14: kneel (hold), stunned, shield_aim, throw, arms_folded, cuffed, caged, seated_pilot, look_up, warm_hands, write_notes, nod, shake_head, laugh, wave, point, elder_walk, wander_walk at 1.4 m/s (the hero walk assumes a 1.55 m stride).

## 7. Ambiguous or unverified

- Nothing was run. Items 3 and 4 in section 0 are from matrix arithmetic plus existing captures; items 5 and 7 are from reading frame order.
- Counts assume each boss calls reinforcements once per phase change, as its code reads.
- Gender is not stated in the text for Dez, Kito, Dex, Juno (both), Pell, Bex, Saar, Marisol, Harl, Aster and most of the crowd. Directions above are suggestions. Stated: Otto, Olek, Kasimir, Matteo and Hollis (Kaldra crowd) he; Oona, Ilsa, Neeko, Tove, Zara, Vexa, Brekke, Mags (Halcyon), Rook (Meridian), Hollis Brand, Wren (Solenne and Vesper), Dima she; Lio and Bramble "it"; Quill "he".
- Whether the named bruisers are robots or people in machines.
- Elder Sefa (Meridian), Sefa Ondine, and the two Rook Adeyemis: possibly accidental name reuse. The project lead may want to rename.

