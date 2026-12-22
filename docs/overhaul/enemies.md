# Regular enemies: visual contracts

Scope: every type in `Enemy.TYPES`, shields, ice/lifted/jammed states, elites and mini-bosses, lien tower, juggernaut drone, projectiles, pickups, spawns per level.
`E:n` = `scripts/combat/enemy.gd` line n. Other files are named in full.
Sizes marked "AABB" were computed from the primitive dimensions in the code (rest pose, non-elite, scale 1). They were not measured in the running game. The few "seen in screenshot" notes come from existing test screenshots.

---------------------------------------------------------------------
## 0. Read this first

### 0.1 Axes and names
- Godot: Y up, characters face **+Z**. Origin is at the feet, y = 0, for all enemies (the hornet too: its origin is 0.4 m below its body centre).
- Blender: Z up, face **-Y**. Godot (x, y, z) = Blender (x, -z, y). This is `G()` in `tools/blender/pip.py`.
- `side = -1` is **-X**, `side = 1` is **+X**. The code calls -X "left" (`arm_l`, `hand_l`, `arm-1`) and +X "right". Because figures face +Z, -X is really the figure's own right hand. `jax.glb` and `pip.glb` follow the same convention (`_r` = +X). Keep it. Do not "correct" it.
- **Projectiles are the opposite way round: nose points to -Z** (`look_at`, projectile.gd:71). In Blender the nose points to +Y.
- Positive `rotation.x` = lean forward / swing a hanging limb backwards. Negative `rotation.x` = lean back / swing a hanging limb forwards and up.

### 0.2 Structure shared by every Enemy
```
Enemy (CharacterBody3D)      NEVER rotates. Layer 4, mask 1|4. Position = feet.
 +- CollisionShape3D         capsule, centre at y = capsule height / 2 (E:97-103)
 +- _model (Node3D)          facing lives here: _model.rotation.y (E:884-888). Scale 1.0, elite 1.15 (E:122)
 |   +- body / legs / Humanoid ... (per type)
 +- _ice_shell (MeshInstance3D)   sibling of _model, so it does NOT rotate, lean or scale with it (E:124)
 +- _fin, _warn              duneborer only
```
- Forward vector is `Vector3(sin a, 0, cos a)` with `a = _model.rotation.y` (E:316, 621, 917, 927). Put the new .glb scene **under `_model`** with identity transform.
- **Never store size in `_model.scale`.** Every hit sets it absolutely: to 1.12 (elite 1.28), then a 0.12 s tween to 1.0 (elite 1.15) (E:1050-1053). Any import scale placed there is lost.
- `_eye` is assigned by eight builders but never read. It can be dropped, or used for tells.
- `_parts` keys: `"arm%d" % side` gives `arm-1` and `arm1`. Same for `leg-1/leg1` and `rotor-1/rotor1`.

### 0.3 Capsules, visual size, HP bar

| type | capsule r x h (centre y) | current AABB W x H x D | z extent | visual top y | HUD bar y (height+0.7) |
|---|---|---|---|---|---|
| scrapper | 0.55 x 1.3 (0.65) | 1.13 x 1.79 x 0.98 | -0.33..0.65 | 1.79 (antenna) | 2.0 |
| hornet | 0.6 x 1.2 (0.6), a sphere | 1.88 x 0.75 x 1.08 | -0.50..0.58 | 0.69 | 1.5 |
| trooper | 0.4 x 1.8 (0.9) | 0.86 x 2.19 x 0.45 | -0.22..0.23 (aim 0.68) | 2.18 | 2.5 |
| aegis | 0.45 x 1.8 (0.9) | 1.15 x 2.19 x 0.60 idle | aim -0.41..1.23 | 2.18 | 2.5 |
| bulwark | 0.5 x 1.9 (0.95) | 1.25 x 2.19 x 0.63 idle | aim -0.49..1.33 | 2.18 | 2.6 |
| bruiser | 1.1 x 2.6 (1.3) | 2.70 x 2.73 x 1.28 | -0.67..0.61 | 2.70 | 3.3 |
| golem | 0.9 x 2.3 (1.15) | 3.04 x 3.08 x 1.39 | -0.65..0.74 | **3.06** | **3.0 (inside its head)** |
| rimeback | 0.9 x 1.8 (0.9), a sphere | 1.70 x 2.60 x 2.97 | -1.25..1.72 | 2.49 (ice spikes) | 2.5 |
| duskhound | 0.6 x 1.2 (0.6), a sphere | 0.85 x 1.49 x 2.77 | -1.35..1.42 | 1.48 (ears) | 1.9 |
| magmite | 0.8 x **1.6** (0.8), a sphere | 1.86 x 1.75 x 2.37 | -1.10..1.27 | 1.75 | 2.1 |
| duneborer | 0.8 x 1.7 (0.85) | 1.26 x 1.78 x 2.90 | -1.70..1.20 | 1.76 | 2.4 |

Capsule height is `max(height, 2*radius)`. That is why the magmite is 1.6 and the hornet 1.2.

Gameplay points are all computed from `cfg["height"]`, not from nodes, so they do not move with a new model:
- tether ring and Uplink bracket: `pos + up * height * 0.6` (player.gd `_tether_point`, `uplink_point`; also Pip's hover point and the hacked lien tower's aim, lien_tower.gd:115)
- Ricochet Disc: `height * 0.55` (ricochet_disc.gd `_aim_point`)
- Seeker rockets: fixed `+0.9` m (projectile.gd:88); arc bolt fixed `+0.9` m
- wrench reach: `2.9 + hit_radius` (hit_radius = capsule radius)
- HP bar: `height + 0.7` (hud.gd:445). Damage number: `height + 0.4` (E:1033)
- `cfg["height"]` ignores elite 1.15 and root scale. See bug B6.

### 0.4 States and what the player sees now
`_state`: `idle`, `chase`, `return`, `windup`, `recover`, plus `charge_windup`, `charge` (rimeback, duskhound), plus `erupt`, `exposed`, `dive` (duneborer; its `windup` means "about to erupt").

Shared walker animation, `_animate()` E:934-976. It runs for scrapper, bruiser, golem, magmite, rimeback, duskhound, hornet. It does NOT run for the trooper family or the duneborer, nor while frozen, jammed or lifted.

| condition | leg-1 / leg1 rotation.x | arm-1 / arm1 rotation.x | body |
|---|---|---|---|
| moving | +step / -step | -step*0.5 / +step*0.5 | y = base_y + abs(step)*0.08, rot.x 0 |
| windup (k 0..1 over 0.4 s; 0.75 s bruiser and golem) | as moving | both 0 -> **-2.2** | rot.x 0 -> -0.25 (lean back) |
| recover (first 0.5 s) | as moving | both snap to **+0.8** -> 0 | rot.x +0.2 -> 0 |
| charge_windup (0.55 s) | 0-ish (step from speed) | both -0.6 | rot.x -0.15 |
| charge (up to 1.0 s) | step = sin(anim*22)*0.8 | half of that, opposite | rot.x 0 |
| stagger | | | rot.z = sin(anim*40)*0.08 |

`step = sin(_anim*(4+1.6*speed)) * clamp(speed/3,0,1) * 0.6`, so swing is at most 0.6 rad for legs and 0.3 rad for arms.
`base_y` is hard-coded at E:950: scrapper 0.85, rimeback 1.15, magmite and duskhound 0.8, everything else 1.6. **A new model's body pivot must sit at exactly these heights**, or this line must be changed.
All limb rotations are written as absolute values. **Rest rotation of body, arms, legs, head and rotors must be zero.**
`arm-1` and `arm1` are dereferenced without a null check (E:953-971). Every walker needs both.

### 0.5 Damage reactions that art and game feel can hook (E:979-1055)
| cause | effect |
|---|---|
| any hit | `_model.scale` pop 1.12 -> 1.0 in 0.12 s, sfx `hit` -4 dB, damage number, no colour flash |
| wrench or crossbow bolt | knock back 5 m/s / weight, stagger 0.35 s / weight |
| wrench_heavy (3rd swing), not bruiser | launched: 8 m/s back + 9 up, stagger 0.9 s. The golem IS launched, although it is meant to need the Grav Sling (E:1039 only excludes the bruiser) |
| scattergun pellet | 1.6 / weight per pellet, stagger 0.12 / weight |
| tether | pull 11 + 4 up / weight, stagger 0.7 / weight |
| hornet, other hits | stagger 0.08 s |
| blaster, phaser, arc, seeker, prism, disc, grav tick | **no reaction except the scale pop** |
weight = 3 for bruiser and golem, 1 for the rest. Crossbow crit is 25% chance, x1.6.
Death (`_die`, E:1091-1138): node is freed **in the same frame**. There is no death animation, only FX. Per type FX are in each section.

---------------------------------------------------------------------
## 1. Existing bugs the overhaul should fix (or must not trip over)

- **B1. Guns are held backwards.** `gun.rotation_degrees = (-90,0,0)` in a hand that is itself rotated -90 deg when aiming, gives a total of 180: barrel points at the shooter's own chest, upside down. Worked out: trooper muzzle when aiming is at model (0.27, 1.57, **0.10**); with `+90` it is (0.27, 1.67, **1.14**). E:230. The same line is in korr.gd:86 and player.gd:135, and the test screenshot `c07_run_aim.png` appears to show Jax's blaster reversed too (Jax's hand socket goes through HeroRig, so check him in game). Fix all of them together: `Vector3(90, 0, 0)`. Muzzle flashes and shots then start 1.04 m further forward.
- **B2. Shields lie flat like a tray when the trooper is fighting.** The shield hangs off `hand_l`; aiming rotates that arm by -0.42 PI, so the shield's face normal becomes (0, 0.97, 0.25), i.e. up. Seen in `o14_aegis.png`. The block test uses facing only, so the art lies about what is protected. See 3.5 for the mount.
- **B3. Leg flicker.** E:944 is `sin(_anim * (4 + speed*1.6))`. `_anim` grows for ever, so after a few minutes any tiny speed change jumps the phase by many radians. Accumulate a phase instead: `_phase += delta * (4 + speed*1.6)`. (Humanoid already does this.)
- **B4. Slam ends with fists behind the back.** For limbs that hang down, recover's +0.8 swings them backwards. It is only right for the scrapper, whose claws point forward. Bruiser and golem should end at about -0.5 with body lean +0.45.
- **B5. Frozen and jammed troopers keep running on the spot.** `Humanoid._process` keeps its last `speed` while E:705-713 returns early. Set `_humanoid.speed = 0` or `set_process(false)` while `frozen_t > 0`.
- **B6. Bars and markers sit inside big enemies.** `cfg.height` ignores scale. Actual tops: Grinder 5.63 m (bar at 3.0), Hesk 4.04 (3.3), Frostjaw 3.72 (2.5), Slagjaw 3.02 (2.1), Collector/Underwriter/Bailiff/Quartermaster 3.01 (2.5-2.6), elite golem 3.52 (3.0). Add one method such as `top_y()` and `aim_height()` on Enemy and use it in hud.gd:445, E:1033 and the four `height * 0.6 / 0.55` helpers.
- **B7. Old Frostjaw shrinks on the first hit.** tessaly.gd:805 does `_model.scale *= 1.3`, giving 1.495; the first hit tween resets it to 1.15. Use the root `scale` like the other bounties.
- **B8. A hornet lifted by a gravity well stays tilted.** `_float_in_well` sets `_model.rotation.z` (E:838) but `grav_release` skips the reset for hornets (E:820).
- **B9. Lifting a buried duneborer.** `grav_lift` has no burrowed check. The hidden worm floats with its fin ridge in mid-air, and if it was mid `windup` its orange warning disc stays visible until the next strike.
- **B10. Duneborer pops underground.** Freeze and lift set `_state = "chase"`; on release E:588 burrows it in one frame, with no dive.
- **B11. Packs woken by a friend never charge.** `e.active = true` (E:1032 and all reinforcement spawns) leaves `_state` at "idle", but the charge needs "chase" (E:526). It corrects itself only after the first melee.
- **B12. Hits on heads and tails miss.** The body capsule does not cover the long animals: rimeback head (z to 1.72, capsule 0.9), duskhound muzzle (1.42 vs 0.6), magmite head (1.27 vs 0.8), duneborer mouth and tail. New models should not get any longer. A head shape is possible, but since the root never rotates it must be moved each frame to `Basis(UP, _model.rotation.y) * offset`. Projectiles ignore areas (projectile.gd:108), so it has to be a real shape on layer 4.
- **B13. No colour for some elites.** `_build_hornet` and `_build_bruiser` ignore `elite`. Rustjaw, Hesk and every boss-named bruiser look like a normal bruiser at 1.15 scale. One datapad even says Rustjaw "repainted itself".
- **B14. Missing tells.** Hornet shots, magmite lobs and lien tower shots have no warning at all. The lob does not set `target_marker` although the projectile supports one.

---------------------------------------------------------------------
## 2. Recommended integration

**Rigid multi-part glb (Pip pipeline)**: scrapper, hornet, bruiser, golem, lien tower, juggernaut drone, shields, pickups. Existing code then works by filling `_parts` from node names.
**Skinned glb with clips (Jax pipeline)**: trooper family, rimeback, duskhound, duneborer. **Magmite**: either; rigid shell plates over a simple skinned body is best.

Naming for rigid glbs (avoid `-` in node names):

| glTF node | `_parts` key | parent |
|---|---|---|
| `body` | `body` | root |
| `head` | `head` | `body` |
| `arm_l` / `arm_r` | `arm-1` / `arm1` | `body` |
| `leg_l` / `leg_r` | `leg-1` / `leg1` | root, NOT body |
| `rotor_l` / `rotor_r` | `rotor-1` / `rotor1` | `body` |
| `glow` (one or more meshes with only the hot material) | `glow` = Array | any |
| empties `Muzzle`, `HitFx`, `Mouth` | new sockets | the part they ride on |

Notes for the modeller:
- `pip.py` exports a flat list of parts. Enemies need **real parenting**: arms and head must be children of `body`, because body leans and bobs. Set `ob.parent = body` and give `ob.location` relative to the parent pivot, with no parent-inverse matrix.
- `common.export()` selects only the objects passed in, so pass the socket empties too.
- Name materials, not colours. Godot swaps them by `resource_name` as in pip.gd:52-57. Build **one shared material dictionary per variant**, cached in a static, not one per enemy as Pip does. Several enemies share a type and batching depends on it.
- A part whose colour changes at runtime (`glow`, `eye`) must be **its own mesh object**: the code sets `material_override`, which repaints every surface of the mesh.
- `shaders/hero.gdshader` already has a `flash` uniform and reads baked AO from vertex colour red. For a per-enemy hit flash on shared materials make it an `instance uniform`; check that it works with the project's renderer.
- Budgets: regular 4-8k triangles and at most 4 surfaces, big ones 10-12k. `jax.glb` has 144k triangles in the body and head alone. **Do not reuse that density for troopers**: up to 7 troopers and 7 aegis stand within 65 m on Oriel. Today one trooper is 43 mesh nodes, so one skinned mesh is a clear win.
- `HeroRig._update_pose` samples every bone in GDScript every frame (22 joints, several clips). For groups of 10+ troopers use a plain AnimationPlayer/AnimationTree, or skip updates beyond about 40 m.
- Lowest-risk way to skin the animals: keep `_parts["body"]`, `arm±1`, `leg±1`, `head` as empty proxy nodes the present code rotates, and let a small rig script copy them onto bones and add springs. Replace with clips afterwards.

**Death art**: keep `_die()` emitting `defeated` and calling `queue_free()` immediately, because level code counts on it. Before that, detach the model the way `_rip_shield` does (E:286-305): save global_transform, reparent to the level, tween, free after about 1.2 s. The husk must not be in groups `enemy` or `damageable` and must have no collider.

**Suggested faction skins** (proposal, not existing code; needs a value the level sets before spawning):
- E1-E6 *Krell Consolidated*: works yellow (0.95,0.72,0.15), black chevrons, orange glow (1.0,0.45,0.15). Cheap, stencilled, over-labelled ("DO NOT TOUCH").
- E7-E10 *Krell Board*: same machines, charcoal (0.20,0.21,0.24) with polished gold trim, cream serial plates, colder amber visor. Expensive and smug.
- E11 *Gale Syndicate*: vesper.gd:619 already calls them "salvaged Board robots, repainted", but nothing is repainted. Storm teal over old yellow with drips, a painted lightning grin, mismatched panels, red-orange glow (the level uses (1.0,0.5,0.4) for their arrival FX).

---------------------------------------------------------------------
## 3. Contracts

### 3.1 SCRAPPER: Krell melee rusher
**Now**: a yellow box on two stick legs with two forward claws. Paint (0.95,0.72,0.15) rough 0.5 metal 0.4, elite paint (0.85,0.25,0.2); metal (0.30,0.32,0.35); dark (0.12,0.12,0.14); eye glow (1.0,0.45,0.15) x4; antenna bulb (1,0.3,0.2) x3. An over-keen little guard dog of a robot.
**Stats**: hp 45, speed 5.2, damage 11 (elite x1.5), xp 15, credits 4-9.

| key | parent | pivot (Godot) | pivot (Blender) | contents |
|---|---|---|---|---|
| `body` | _model | (0,0.85,0) | (0,0,0.85) | hull, head block, eye at (0,0.47,0.23), antenna to y +0.94 |
| `arm-1`,`arm1` | body | (±0.48,0.15,0.05) | (±0.48,-0.05,0.15) | forearm along **+Z**, claws at z 0.5, reach z 0.6 |
| `leg-1`,`leg1` | _model | (±0.25,0.65,0) | (±0.25,0,0.65) | down to y 0 |

**Runtime**: table 0.4, base_y 0.85. Arms -2.2 = claws up and over the head; +0.8 = claws slam down in front. This one reads correctly.
**Points**: no muzzle. Hit test is a cone: distance < 2.4 and forward dot > 0.3 (E:926-931).
**Attack "claw"**: starts at dist < 1.9; wind-up 0.40 s; damage on one frame; sfx `wrench` pitch 0.7; recover 0.6 s; cooldown 1.6 s. Stagger pauses the start of attacks, but a wind-up already started keeps counting and lands when the stagger ends.
**Death**: FX.explosion radius 2 at height 0.65.
**Recommend**: rigid. Extra moving parts: antenna on a spring, jaw or shutter over the eye that snaps shut on impact, claw fingers that open in wind-up, a warning lamp that blinks faster while chasing. A small hop on aggro.
**Brief**: a battered delivery-dock loader the size of a big dog. Rounded pressed-steel hull like an upturned bucket, one wide letterbox eye with a drooping metal brow, two oversized three-finger grabbers, stubby digitigrade legs with rubber feet. Chevrons on the nose, KRELL stencil, an "INSPECTED BY: NOBODY" plate. Keep claws within z 0.65 and overall within 1.2 W x 1.6 H plus antenna.

### 3.2 HORNET: Krell flying shooter
**Now**: yellow squashed ball with two see-through rotor discs. Paint (0.95,0.72,0.15), metal (0.30,0.32,0.35), band (0.12,0.12,0.14), rotor (0.8,0.85,0.9,0.35), eye (1.0,0.45,0.15) x4. **No elite colour.**
**Stats**: hp 32, speed 7.0, damage 9, xp 18, credits 5-10.

| key | parent | pivot | contents |
|---|---|---|---|
| `body` | _model | (0,0.40,0) | shell 0.84 x 0.59 x 1.0, eye sphere r 0.14 at (0,0,0.44), gun barrel under the chin at (0,-0.3,0.2) tilted 60 deg |
| `rotor-1`,`rotor1` | body | (±0.62,0.12,0) | disc r 0.32, axis Y |

**Runtime** (E:937-943): rotor `rotation.y += 0.9` rad per 60 Hz tick (8.6 rev/s, both the same way); `body.position.y = 0.4 + sin(anim*3)*0.08`; `body.rotation.x = clamp(speed*0.05, 0, 0.35)` nose down with speed. No banking and no recoil.
**Movement**: active: 11 m from Jax with a 4 m sideways offset swapped every 3 s, 4.5 m above him with 0.8 m bob. Idle: wanders around home + 4 m. Always at least 2.5 m above ground.
**Muzzle**: `body.global_position + (0,-0.1,0)` (E:906), i.e. inside the shell. Move to a `Muzzle` empty at the barrel tip, about (0,-0.15,0.55) in body space.
**Attack**: `plasma` ball, 22 m/s, life 3 s, colour (1.0,0.4,0.2), aim leads by 0.25 s, range 28, cooldown 1.6-2.4 s. **No tell.** sfx `blaster` pitch 0.6. Add about 0.35 s: rotors rise in pitch, barrel swings down, eye goes to white-orange, then a recoil kick back.
**Death**: explosion radius 2 at 0.4 m. Better: rotors stop, it spirals down smoking and pops.
**Recommend**: rigid. Add bank (roll) from sideways velocity, a gimballed eye or barrel that tracks Jax, blurred rotor discs with 3 real blades visible at low speed, a dangling cable.
**Brief**: a fat brass-and-yellow security bumblebee: striped rounded abdomen, one big round lens with a sulky shutter, ducted fans on short arms, a stinger cannon slung beneath. Silhouette = ball + two rings. Stay within 1.9 W x 0.8 H x 1.1 D.

### 3.3 TROOPER: Krell soldier (base of aegis and bulwark)
**Now**: a primitive `Humanoid` in yellow helmet and pauldrons. Colours passed at E:223-227: skin (0.6,0.45,0.35), top (0.30,0.32,0.36), top2 (0.20,0.21,0.24), pants (0.22,0.23,0.26), boots and gloves (0.15,0.15,0.17), plate and helmet (0.95,0.72,0.15), elite (0.85,0.25,0.2), visor default (1.0,0.5,0.15) x3. Pip calls them "just a man in a very heavy hat": people in armour, underpaid, not monsters. They teleport out when beaten.
**Stats**: hp 70, speed 4.6, damage 7 per shot, xp 25, credits 8-14.

**Node tree** (`scripts/player/humanoid.gd`): `_model > _humanoid > hips`

| field | parent | pivot | Notes |
|---|---|---|---|
| `hips` | Humanoid | (0,0.95,0) | y bobs up to +0.05 |
| `leg_l/leg_r` | hips | (∓0.13,0,0) | no knees |
| `torso` | hips | (0,0.05,0) | also `_parts["body"]`, which nothing reads for this family |
| `head` | torso | (0,0.74,0) | world y 1.74, helmet top 2.18 |
| `arm_l/arm_r` | torso | (∓0.27,0.60,0) | no elbows |
| `hand_l/hand_r` | arm | (0,-0.60,0) | world y 1.0 hanging |
| `_parts["gun"]` | hand_r | (0,-0.02,0.02) rot (-90,0,0) | `Gear.blaster()`; must have child `Muzzle` at (0,0.05,0.52); read by `get_node("Muzzle")` at E:358 and E:392 |

**What Enemy writes to Humanoid** (E:385-389, 738, 841): `speed`, `grounded`, `aiming` (= active), `aim_pitch` (radians, up positive), `hurt()`. A replacement must keep these members plus `hips, torso, head, arm_*, leg_*, hand_*`.
**Humanoid motion**: leg swing up to ±0.75 rad (±1.1 at sprint), arms 0.8 of that, lean 0.12*run. Aiming: `arm_r.x = -PI/2 - pitch`, `arm_l.x = -0.42 PI - pitch`, `arm_l.z = 0.35`, head pitch -0.6*pitch. Hurt: torso kicks back up to 0.3 rad over 0.25 s, re-triggered every frame while staggered or lifted. No strafe, reload or recoil animation.
**Movement**: closes if further than 17 m, backs off (0.8 speed) if nearer than 7 m, otherwise strafes at 0.55 speed, swapping every 2.2 s.
**Attack**: within 30 m, FX.flash radius 0.2 for 0.3 s at the muzzle colour (1.0,0.5,0.2), **0.35 s** later a burst of 3 (elite 5) shots 0.16 s apart. `blaster` bolt 30 m/s, life 2 s, colour (1.0,0.3,0.2), aim leads by 0.3 s. Cooldown 2.0-2.8 s (elite 1.4-2.0). Stagger does not stop a burst.
**Death**: "recall beacon": flash (0.5,0.85,1.0) r 1.4, ring r 3, sfx `shield` pitch 1.4. Better: a cyan beacon on the belt pops, the figure stretches up into a light column, the helmet clatters down and fades.
**Recommend**: a new low-density skinned human, one mesh, shared with NPC clothing if possible. Clips: idle (weapon low), idle_fidget, walk, run, strafe_l, strafe_r, back, aim, fire (additive kick), flinch, stagger, float (flailing in the well), frozen pose, hello-I-see-you reaction. Extra movement: helmet wobble on the neck, belt pouches, backpack antenna.
**Brief**: a chunky union-shift space guard. Oversized dome helmet with a single letterbox visor and comb, puffy grey jumpsuit, fat shoulder plates in works yellow, knee pads, big boots, belt radio, name tag "HELLO MY NAME IS: UNIT". Head slightly large (about 1:5.5) to sit next to Jax. Gun: their own Krell pattern carbine, not Jax's orange blaster; keep `Muzzle`. Height 2.1 to 2.2 m, feet at 0.

### 3.4 AEGIS TROOPER: starglass shield
Trooper as above, hp 95, speed 4.2, damage 8, xp 38, credits 10-16, holds 7-10 m.
**Shield now** (E:235-249): `_parts["shield"]` = Node3D on `hand_l` at (0.05,0.1,0.25). Pane 0.75 x 1.35 x 0.08, glass (0.55,0.95,1.0,0.55), emission (0.3,0.8,1.0) x0.6; two rims 0.82 x 0.08 x 0.12 in plate colour (elite red); centre cell glow (0.4,0.9,1.0) x2.5.
**Rules**: blocks if `_parts["shield"].visible` and attacker is within about 69 deg of facing (dot > 0.35, E:313-320). Any `prism*` or `grav*` damage shatters it: `visible = false`, 26 sparks (0.6,0.95,1.0), flash r 1, sfx `crystal`, stagger 0.8 s, half damage. It stays in `_parts` hidden, and never comes back. Blocked hit: 4 sparks, sfx `shield` pitch 1.5, damage number 0. Frozen or jammed = no block.
**Needs**: root node keeps `visible` semantics. Provide a second mesh `shield_shards` or 8-10 loose pieces for the break, and a crack overlay.

### 3.5 BOARD BULWARK: steel riot shield
Trooper, hp 110, speed 3.8, damage 9, xp 40, credits 10-18, holds 7-10 m.
**Shield now** (E:251-264): Node3D on `hand_l` at (0.05,0.1,0.28). Plate 1.0 x 1.6 x 0.12 steel (0.34,0.35,0.38); four 18 deg diagonal bars alternating (0.95,0.72,0.15) and (0.1,0.1,0.12); window glow (0.5,0.85,1.0) x2 at y 0.72; **tether ring**: torus 0.14/0.2 glow (0.45,1.0,0.85) x3 at (0,0.1,0.1).
**Rules**: blocks everything from the front, including prism and grav. Tether rips it: `_parts.erase("shield")`, node is **reparented to the level** and tweened: up to the midpoint +1.5 m in 0.25 s with rotation += (2.4,1.2,0.6) over 0.6 s, then to 60% of the way to Jax on the ground, lies 2.5 s, freed (E:286-305). Stagger 1.2 s. So the shield must look good from every side and its origin should be near its centre. Note `has("shield")` is the test here, `.visible` is the test for the aegis; both are used by `_test.gd`.
**Mount for both shields** (fixes B2): do not parent to the hand. Parent the shield to `_model` or to a chest/hips socket, upright, face along +Z, centre about (-0.18, 1.05, 0.55), and pose the left arm to it. Keep x between about -0.70 and +0.28 so the gun at x +0.27 clears it, or cut a gun notch in the right edge. When the gun is idle, lower the shield 0.15 m and tilt 10 deg. The HUD pull marker is at 1.14 m, so put the ring there.
**Briefs**: Aegis = a tall hexagonal pane of glowing cut starglass in a yellow clamp frame, facets inside that light up where hit. Bulwark = a scuffed bank-vault door on an arm brace, viewing slot with cold blue light, big teal towing ring on the face with a small "DO NOT PULL" plate. The two must be tellable apart at 30 m: tall glowing hexagon versus wide dark slab.

### 3.6 BRUISER: Krell heavy
**Now**: rust-red box with fists. Paint (0.70,0.28,0.18), metal (0.32,0.33,0.35), dark (0.12,0.12,0.14), eye (1.0,0.45,0.15) x4, chest grille (1.0,0.85,0.3) x1.5, three exhaust pipes. **No elite colour**, although every elite bruiser is a named mini-boss.
**Stats**: hp 240, speed 3.6, damage 22, xp 80, credits 30-45, weight 3, cannot be launched by the heavy wrench.

| key | parent | pivot | contents |
|---|---|---|---|
| `body` | _model | (0,1.6,0) | torso 1.6 x 1.1 x 1.1, head block, eye at (0,0.9,0.36), grille at z 0.56, pipes at z -0.55 |
| `arm-1`,`arm1` | body | (±1.0,0.3,0) | fists down to y -1.58 |
| `leg-1`,`leg1` | _model | (±0.45,1.1,0) | to y 0 |

**Runtime**: table 0.4, base_y 1.6, wind-up 0.75 s, recover 0.9 s. See B4 for the slam pose.
**Attack "slam"**: starts at dist < 3.2, sfx `alarm` pitch 0.7. At 0.75 s: centre = 1.5 m in front; damage to a grounded Jax **within 5.0 m**; so jump it. FX ring (1.0,0.5,0.2) to r 5 in 0.45 s, 20 sparks, screen shake 0.6 within 14 m, sfx `explode` pitch 1.4. Cooldown 2.6 s. Damage is instant but the ring takes 0.45 s to arrive; keep that in mind when redesigning the effect. The 1.5 m offset and 5 m radius do not scale for Hesk or the Grinder.
**Lifted**: stays on the ground, only spins (E:826, 837).
**Death**: explosion radius 4.
**Recommend**: rigid with extra joints: forearm piston, hand, jaw, exhaust flaps, chest fan. Smoke puffs from pipes on wind-up, grille glow ramps with k. Heavy two-part footfall with dust.
**Brief**: a walking press-shop. Barrel chest with a furnace grille grin, tiny hard-hat head sunk between shoulders, huge piston forearms ending in square forge-hammer fists, short legs, chimney stacks that puff. Within 2.7 W x 2.7 H x 1.3 D. Raised fists must break the silhouette above the head: that is the tell.

### 3.7 FOUNDRY GOLEM: Builder construct gone feral (Kaldra)
**Now**: grey-brown stone blocks with brass bands. Stone (0.42,0.36,0.32) rough 0.85; brass (0.80,0.58,0.28) metal 0.8; core and eye (1.0,0.6,0.2) x3/x4, elite (0.75,0.55,1.0). A sad old work-machine: "He apologised. Well, he exploded."
**Stats**: hp 150, speed 3.4, damage 18, xp 45, credits 10-18, weight 3. Takes **x0.3** from everything except `grav*`; x1.5 while lifted.

| key | parent | pivot | contents |
|---|---|---|---|
| `body` | _model | (0,1.6,0) | block 1.7 x 1.3 x 1.2 (tilted 3 deg), belt, head at y 1.1, eye (0,1.15,0.52), heart sphere at (0,0.25,0.6) |
| `arm-1`,`arm1` | body | (±1.1,0.55,0) | brass wrist ring at y -0.9, fist to y -1.85 |
| `leg-1`,`leg1` | _model | (±0.5,1.1,0) | to y 0 |

**Runtime and attack**: same as bruiser (same timings, same FX). Give it its own feel: stone grind on wind-up, dust ring instead of orange sparks.
**Weak state**: when lifted the armour multiplier vanishes. Show it: plates drift apart, heart exposed and brighter. This is the most valuable visual in the type.
**Death**: explosion r 2.6 (1.0,0.6,0.2), 24 stone sparks, sfx `clang` pitch 0.5. Better: collapses into 6-8 blocks.
**Recommend**: rigid with 4 to 6 floating plates as separate nodes (`plate_0`...), offset outwards by a 0..1 "open" value.
**Brief**: worn carved foundry stone held by brass hoops, glowing heart-lamp behind a round grate, one lantern eye under a heavy brow stone, Builder glyph grooves that glow faintly, moss and slag in the cracks. Gentle, tired face. Keep within 3.0 W, top at 3.0 or below (now 3.06).

### 3.8 MAGMITE: lava-shelled crawler (Embrys)
**Now**: black lumpy ball with orange seams and head. Rock (0.20,0.17,0.17), elite (0.32,0.12,0.10); hot (1.0,0.45,0.12) x3, elite (1.0,0.75,0.2); eye (1.0,0.85,0.3) x4; a real OmniLight (1.0,0.45,0.15) energy 0.8 range 4 on **every** magmite. Plates and cracks are randomised per instance.
**Stats**: hp 85, speed 3.8, damage 15, xp 30, credits 6-12. Takes x0.55 from anything but frost unless frozen; frozen x1.5.

| key | parent | pivot | contents |
|---|---|---|---|
| `body` | _model | (0,0.8,0) | shell, plates to y +0.95 |
| `head` | body | (0,0.1,0.85) | maw at (0,-0.12,0.32), eye bar at z 0.38. Not animated today |
| `arm-1`,`arm1` | body | (±0.75,-0.05,0.45) | front legs to the ground |
| `leg-1`,`leg1` | _model | (±0.6,0.6,-0.5) | hind legs |
| `glow` | body and head | n/a | **Array of MeshInstance3D**: 6 cracks + maw; `material_override` is swapped to (0.5,0.85,1.0) x2 on freeze (E:1064) and back on thaw (E:1087) |

**Runtime**: table 0.4, base_y 0.8. Uplink jam does not recolour the glow, freeze does.
**Attacks**: (a) "claw" like scrapper but starts at dist < 2.6 and only hits < 2.4, cooldown 2.6 s. (b) **Lob** at 6-20 m, every 2.6-3.4 s: `mortar` from world `pos + (0,1.3,0)`, flight 1.1 s, gravity 14, blast radius 2.0, colour (1.0,0.45,0.15). No tell, no ground marker, not from the mouth. Add 0.45 s: cheeks swell, seams brighten, head rears; spawn from `Mouth`; ground ring via `target_marker`.
**Death**: explosion r 2.2 orange, 18 dark sparks.
**Recommend**: skinned body or rigid; plates lift slightly when hot; gulping throat; steam when frost hits, seams dim as `_chill` rises (0 to 1, 0.2 per shard), then a hard blue snap.
**Brief**: a grumpy lava toad-crab: overlapping basalt shell like cracked pastry, molten seams, wide gummy furnace mouth with a slag drip, two small bright eyes under a rock brow, stout front paws. Use emission; drop the per-enemy light or limit it to elites. Within 1.9 W x 1.75 H x 2.4 D.

### 3.9 RIMEBACK: shaggy ice beast (Tessaly)
**Now**: white blob on four box legs with cyan spikes. Fur (0.86,0.90,0.95), elite (0.55,0.60,0.70); under (0.45,0.50,0.60); horn and hoof (0.25,0.22,0.25); ice spikes (0.45,0.85,1.0) x2.2, elite (0.75,0.5,1.0); eye (0.5,0.9,1.0) x3.5; tusks (0.95,0.95,0.9). Shy singing animals driven frantic by drilling. They flee, they do not die.
**Stats**: hp 120, speed 4.4, damage 16 (elite charge x1.4), xp 35, credits 6-12.

| key | parent | pivot | contents |
|---|---|---|---|
| `body` | _model | (0,1.15,0) | two fur masses, five spikes at z -0.70 + 0.32k |
| `head` | body | (0,0.15,1.15) | horns, tusks, eye (0,0.08,0.46). Not animated today |
| `arm-1`,`arm1` | body | (±0.55,-0.25,0.65) | front legs, length about 1.0 |
| `leg-1`,`leg1` | _model | (±0.5,1.0,-0.55) | hind legs |

**Attacks**: (a) **Charge** at 5-16 m: 0.55 s wind-up (body -0.15, front legs -0.6, sfx `alarm` pitch 0.4, keeps turning to Jax), then locked direction at 3.4 x speed = **15 m/s** for up to 1.0 s; ends on a wall after 0.15 s or at a ledge; hits within 2.2 m: damage, 9 m/s knock + 5 up, shake 0.5; then recover, cooldown 2-3 s. sfx `boost` pitch 0.5. (b) melee rear-up: starts < 2.6, hits < 2.4, wind-up 0.4 s.
**Death**: flash (0.9,0.95,1.0) r 1.8, 30 snow sparks, ring (0.6,0.9,1.0) r 3, sfx `hurt` pitch 0.5. Better: turns tail, bounds away 3-4 m, dives into a snow mound.
**Recommend**: skinned. Clips: idle_graze, idle_look, walk, trot, charge_windup (paw scrape, head down, snort), charge (gallop), skid_recover, headbutt or rear, flinch, float, flee_burrow. Springs: fur skirt, tail, ears, spikes that chatter.
**Brief**: a cross between a musk ox and an over-stuffed armchair: heavy fringe hiding most of the face, curled dark horns, big sad eyes that glow only when angry, a mane of ice crystals along the back, snow stuck to the belly fur. Head low = charge tell. Within 1.7 W x 2.5 H x 2.9 D, no longer (B12).

### 3.10 DUSKHOUND: twilight pack hunter (Meridian)
**Now**: slim dark quadruped, violet bands. Hide (0.20,0.18,0.28), elite (0.32,0.12,0.16); belly (0.36,0.32,0.44); stripes (0.7,0.45,1.0) x2.6, elite (1.0,0.4,0.3); claws (0.85,0.82,0.78); eye (0.85,0.6,1.0) x4. Korr: "not the enemy, just hungry".
**Stats**: hp 60, speed 6.2, damage 12, xp 24, credits 5-10.

| key | parent | pivot | contents |
|---|---|---|---|
| `body` | _model | (0,0.8,0) | hull, tail to z -1.35, 4 stripes |
| `head` | body | (0,0.25,0.8) | muzzle, ears to y +0.45. Not animated |
| `arm-1`,`arm1` | body | (±0.28,-0.15,0.4) | front legs |
| `leg-1`,`leg1` | _model | (±0.28,0.75,-0.5) | hind legs |

**Attacks**: same charge code, speed 2.6 x 6.2 = **16.1 m/s**; melee starts < 1.9.
**Death**: flash (0.7,0.45,1.0) r 1.4, 22 violet sparks, sfx `hurt` pitch 1.3. "Bolts off into the dusk".
**Recommend**: skinned with clips as rimeback plus prowl (low, slow circling), howl on aggro, pounce crouch. Bendy spine matters most here. Stripes should pulse along the body in the wind-up (0.55 s), which doubles as the tell in the dark.
**Brief**: a lanky lamp-lit whippet-fox: long legs, huge radar ears, whip tail with a glowing tuft, glowing stripes like runway lights, tongue out when chasing. Curious and cheeky, not snarling. Within 0.85 W x 1.5 H x 2.6 D.

### 3.11 DUNEBORER: sand swimmer (Solenne)
**Now**: tan segmented grub with a tooth ring. Shell (0.82,0.55,0.28), elite (0.55,0.25,0.2); belly (0.95,0.82,0.6); dark rings (0.20,0.12,0.10); teeth (0.98,0.95,0.85); throat (0.35,0.08,0.10); eye bar (1.0,0.85,0.3) x3.5; fins (0.5,0.3,0.18).
**Stats**: hp 95, speed 6.5 (8.1 underground), damage 18 (elite x1.4), xp 32, credits 6-12.

| node | parent | pivot | Notes |
|---|---|---|---|
| `body` | _model | (0,0.9,0) | four segments to z -1.70, back fins, belly |
| `head` | body | (0,0.15,0.55) | tooth ring faces +Z at z 0.55 |
| `arm-1`,`arm1` | body | (±0.5,-0.25,0.4) | digging claws. **No legs** |
| `_fin` | **Enemy root** | (0,0,0) | three fins at z 0,-0.55,-1.1 + sand mound 1.8 x 0.45 x 3.24; `rotation.y` copied from _model (E:666); visible only when burrowed |
| `_warn` | Enemy root, **top_level** | placed on terrain +0.08 | disc r 2.4, glow (1.0,0.45,0.2,0.5); scale 0.5 -> 1.0 in 0.7 s |

`_set_burrowed(on)` (E:576): `_fin.visible = on`, `_model.visible = not on`, `collision_layer` 0 or 4, `burrowed` flag read by player, Pip, tower and arc code.
**Cycle**: swims, circles inside 9 m; at < 4.5 m with Jax grounded -> `windup` 0.70 s with warning disc (sfx `alarm` pitch 0.5) -> `erupt`: `_model.position.y` -1.6 -> 0 in 0.25 s, body pitch -0.35, ring r 3.5 (0.95,0.75,0.45), 26 sand sparks, damage within 2.6 m, 9 m/s up; -> `exposed` 2.8 s (elite 2.0): slow walk, bite < 2.6 m every 1.3 s for 0.7 x damage -> `dive`: y 0 -> -1.8 in 0.35 s -> burrowed, cooldown 1.2-2.2 s. Bite has no wind-up.
Own animation (E:679-683): body x sin(anim*3)*0.08 when exposed, head x ±0.1, claws x ±0.4 at 6 rad/s, always running.
**Death**: 30 sand sparks, flash, sfx `hurt`. No burst; `_warn` is freed.
**Recommend**: skinned spine chain of 5-6 bones. Clips: erupt (spiral out), exposed_idle (sway, gnash), bite (lunge), dive (arc over nose-first), flinch, float. Do keep `_fin` and `_warn` as separate objects.
**Brief**: a giant sandy pangolin-worm: overlapping terracotta plates with cream edges, round mouth like a camera iris of blunt teeth, tiny squinting eyes that hate daylight, shovel hands, sail fins the player learns to spot. Iris opens and shuts as a tell. Fin ridge must match the back fins on the full model.

---------------------------------------------------------------------
## 4. States and overlays

| state | trigger and length | now | needs |
|---|---|---|---|
| **Chill** | `_chill` +0.2 per frost shard (0.12 elite or bruiser; +25% per upgrade), decays 0.35/s; freezes at 1.0 | nothing visible | frost amount 0..1 on materials, breath puffs, slower feel |
| **Frozen** | `frozen_t` 2.6 s (elite 1.6) | `_ice_shell` shown: ellipsoid, half-axes (1.6 r, 0.75 h, 1.6 r), centre 0.5 h, colour (0.7,0.9,1.0,0.55); 14 sparks; sfx `crystal` 1.4 | hero prop: faceted crystal lump with frost at the feet, crack lines in the last 0.5 s, burst into shards on thaw. Limbs hold their pose except troopers (B5) |
| **Jammed** (Uplink) | same `frozen_t`, 3.0 s + 1.0 per rank | **no lasting visual**: 14 orange sparks, ring r 2 (1.0,0.6,0.25), number "0" | orange static arcs, eye flicker, slumped head, shield drooping. Tell it from ice by the hidden shell: `frozen_t > 0 and not _ice_shell.visible` |
| **Lifted** (Grav Sling) | `lifted_t` until well ends (2.2 s + 0.35 per rank) + 0.2 | drawn to centre at up to 11 m/s, `_model.rotation.y += 2.5/s`, `rotation.z = sin()*0.25`; limbs hold. Held at least 1.4 m above ground. Then drops at 3 m/s, stagger 0.6 | flailing clip, violet rim (0.72,0.55,1.0), landing thud and dust |
| **Stagger** | see 0.5 | body z shake 0.08 rad at 40 rad/s | stars or sparks, eyes dizzy, bigger lean away from the hit |

Shell half-axes in metres: scrapper 0.88/0.98, hornet 0.96/0.60, trooper 0.64/1.35, aegis 0.72/1.35, bulwark 0.80/1.43, bruiser 1.76/1.95, rimeback 1.44/1.35, duneborer 1.28/1.28, magmite 1.28/1.05, golem 1.44/1.73, duskhound 0.96/0.90 (horizontal/vertical). It is too short for rimeback, duskhound, duneborer and magmite, whose heads and tails poke out, and it ignores elite scale. Make it a child of `_model`, or size it from the model's AABB.
Jamming a burrowed duneborer is impossible, freezing it too. A lifted bulwark keeps blocking whenever its spin faces the attacker.

---------------------------------------------------------------------
## 5. Elites and named fights
Elite: hp x2.2, xp x2, credits x2, `_model.scale` 1.15, damage multipliers noted above, faster trooper bursts. HUD bar 120 px orange with name.

| Ep | name | type | extra | size (visual top) | concept hook from existing text |
|---|---|---|---|---|---|
| 1 | RUSTJAW | bruiser | hp 528 | 3.1 m | rogue KB-3, ignored three recalls, **repainted itself** (hand-daubed flames, teeth on the grille) |
| 2 | Krell Sergeant | trooper | | 2.5 | red plate, whistle |
| 2 | Grinder (Gauntlet round 3) | bruiser | | 3.1 | ring fighter; not the Episode 7 one |
| 3 | Rimeback Bull | rimeback | | 2.9 | |
| 3 | Krell Foreman / Krell Sergeant | bruiser / trooper | | 3.1 / 2.5 | |
| 3 | OLD FROSTJAW | rimeback | hp 581, `_model` x1.3 (B7) | 3.7 | old mad bull; broken tusk, longest ice mane, violet ice |
| 4 | Duneborer Matriarch | duneborer | | 2.0 | |
| 4 | Krell Sergeant / Krell Quartermaster | trooper / bruiser | | | |
| 5 | Cinder Brute | magmite | | 2.0 | |
| 5 | Slagjaw | magmite | hp 561, root x1.5 | 3.0 | "size of a cabin", eats ore carts and hats |
| 5 | Refinery Boss Grull | bruiser | | 3.1 | |
| 6 | Krell Praetorian | aegis | | 2.5 | |
| 6 | Commodore Hesk | bruiser | hp 1373, root x1.3 | 4.0 | naval officer: peaked cap or epaulettes on a walker, medals. Korr's grudge |
| 6 | Dockmaster Ulric | bruiser | | 3.1 | |
| 7 | Ironbound Golem x2 | golem | | 3.5 | violet core |
| 7 | The Grinder | golem | hp 726, root x1.6 | 5.6 | scrap-heap giant, gear-wheel shoulders |
| 7 | Yardmaster Brandt | bruiser | | 3.1 | |
| 8 | Alpha Duskhound | duskhound | | 1.7 | red stripes |
| 8 | Board Sergeant Hale / Tollmaster Vey | trooper / bruiser | | | |
| 8 | The Collector | trooper | hp 400, root x1.2 | 3.0 | debt collector: long coat, ledger, keys, cages for "collateral" |
| 9 | Board Foreman Odell / Acquisitions Director Pell | bulwark / bruiser | | | |
| 9 | The Underwriter | trooper | hp 431, root x1.2 | 3.0 | appraiser: monocle visor, price-tag gun |
| 10 | The Bailiff | bulwark | hp 678, root x1.2 | 3.0 | shield plastered with eviction notices |
| 10 | Repo Foreman Dask | bruiser | | 3.1 | |
| 11 | The Quartermaster | bulwark | hp 678, root x1.2 | 3.0 | shield is a stolen crate lid, ledger |
| 11 | First Mate Rook | bruiser | | 3.1 | pirate hat |

Cheapest good result: one swappable "accessory" glb per named enemy (hat, coat, medals, paint) attached to `body` or head, plus a palette. Twelve named enemies are bruisers, so bruiser accessories pay off most.
Root `scale` on a CharacterBody3D also scales its capsule, its ice shell and its shield, but not reach, slam offset, HUD height or aim height.

---------------------------------------------------------------------
## 6. LIEN TOWER (`scripts/combat/lien_tower.gd`, Haven only, 4 of them)
**Now**: dark column with three yellow ribs and a square rotating head with two barrels. Dark (0.20,0.21,0.24), yellow (0.95,0.72,0.15), eye (1.0,0.3,0.2) x3.5, port (1.0,0.6,0.25), light (1.0,0.35,0.2) energy 1.6 range 9 at y 7.4, label at y 9.2.
**Size**: AABB 3.2 W x 7.6 H x 3.8 D. Collider: cylinder r 1.2, h 7.8, on layers 1|8, node `_body` (`Plating`, group `damageable`; it forwards hits to `_armour_hit`). Origin at ground; placed 0.2 m sunk (haven.gd:459).

| node | parent | pivot | runtime |
|---|---|---|---|
| `_head` | root | (0,7.0,0) | yaw only: `lerp_angle` towards target at rate 4/s; idle +0.4 rad/s. Never pitches, though targets are far below |
| barrels | _head | (±0.4,-0.1,1.4), length 1.6, tip z 2.2 | static |
| `_eye` | _head | (0,0.15,0.92) | `material_override` swapped to (0.4,1.0,0.85) when hacked (line 80). Separate mesh |
| data port ring | _head | (0,0,-0.95), **back of the head** | Rina tells the player about it. Keep it there |
| `_light`, `_label` | root | | recoloured on hack |

**Points**: `hack_point()` = head centre (also used by Pip, the HUD and the quest marker). Muzzle = head space (0,-0.1,1.9), i.e. between the barrels, about 0.3 m short of the tips.
**Attack**: range 30, needs clear line. Enemy: 8 damage every 1.5 s; hacked: 16 damage every 0.7 s at Board robots. `plasma`, 34 m/s. No tell. Shots cannot hurt it: sparks, `clang`, "0".
**Hack**: 1.6 s (faster with upgrades). FX teal flash r 3, ring r 8.
**Recommend**: rigid: `column`, `head`, `cradle` (new pitch joint), `barrel_l`, `barrel_r` (recoil 0.25 m, alternate), `eye`, `port` with a hatch that Pip pops open, `flag`/sign. Add 0.3 s eye flare before each shot. On hack: head jerks, droops, boots up teal, small salute.
**Brief**: a parking-ticket machine crossed with a gun turret: art-deco bank pillar, brass coin-slot mouth under the eye, "FINAL NOTICE" papers fluttering from its ribs, scanning head like a disapproving clerk. Keep trunk within r 1.2 of the collider, head 1.8 m wide.

## 7. JUGGERNAUT DRONE (`scripts/combat/juggernaut_drone.gd`, Solenne boss)
**Now**: yellow squashed ball, dark disc, two stub wings, cyan eye below. Paint (0.95,0.72,0.15), dark (0.14,0.15,0.18), cyan (0.4,0.9,1.0).
**Size**: AABB 2.0 W x 0.97 H x 1.9 D. Collider box 1.5 x 0.9 x 1.5, layer 8, `hit_radius` 0.9. Origin at **centre**. Root is a StaticBody3D that never rotates, so facing Jax needs a new pivot child.
**Nodes**: `_ring` torus r 0.85-0.95, `rotation.y += 3/s` (line 42). `_beam` box 0.06 x 0.06 x 1.0, `top_level`, stretched along Z to `boss.shield_point()`, visible while `boss.shield > 0` (lines 44-49).
**Movement** is written by the boss (juggernaut.gd `_drone_spot`): radius 7, 0.8 rad/s, 3.8 m above the hull centre, ±0.5 bob. 3 drones at the start, 2 more in phase 3.
**Attack**: `plasma` 24 m/s, 8 damage, every 2.6-3.6 s from (0,-0.4,0), staggered by index. sfx `blaster` 1.4. No tell.
**Damage**: hp 150, arc x1.5, ignored until `boss.active`. On break: explosion r 3, `visible = false`, collision off. **It is not freed**, the boss frees it later. Keep `broken`, `hp`, `max_hp`, `boss`, `index`, `seeker_lockable()`.
**Recommend**: rigid: shell, gimbal eye, counter-rotating halo, four petals that open when firing. Give the tether the look of a pulsing energy hose. Small wreck that tumbles down when destroyed.
**Brief**: a floating yellow teapot-lid butler drone, prim and proud, halo of starglass. Clearly different from the hornet: halo and no rotors.

---------------------------------------------------------------------
## 8. PROJECTILES (`scripts/combat/projectile.gd`)
Nose is **-Z**. Only `bolt`, `mortar`, `seeker`, `frost` re-orient in flight; the rest are oriented once at spawn. Collision is a ray, so size is purely visual.

| kind | now | used by enemies |
|---|---|---|
| `blaster` (and any unknown kind) | capsule r 0.07, length 0.9, glow x5 | trooper family 30 m/s (1.0,0.3,0.2); Korr |
| `plasma` | sphere r 0.22 + white core 0.12 + **OmniLight** 1.5 / 4 m | hornet 22 m/s (1.0,0.4,0.2); tower 34; drone 24 cyan; Juggernaut, Warden, Korr |
| `mortar` | sphere r 0.4 + core 0.22 + OmniLight | magmite lob; Excavator, Titan, Magmaw, Korr, Warden |
| `seeker` | capsule 0.06 x 0.42 (0.9,0.92,0.95), exhaust glow at z +0.22, four fins at z 0.16; trail flash every 0.04 s | Juggernaut; Jax |
| `frost` | cone length 0.6, white ball at z +0.25. **The cone's point is at +Z, so it trails** | Ascendant; Jax |
| `bolt` | shaft (0.6,0.5,0.35) 0.7 long, glowing head at z -0.36 | Jax only |
| `pellet` | capsule 0.035 x 0.5, silent fade | Jax only |
| `cannon` | no case, falls through to `blaster` look | Executor, Liquidator |

Impact: explode_radius > 0 gives FX.explosion(radius*1.2), otherwise flash 0.25 + 8 sparks. `target_marker` (MeshInstance3D) is freed on impact.
`kind` is also the damage type passed to `take_damage`. **Do not rename kinds for art reasons.** Aegis and golem test `begins_with("prism")` and `begins_with("grav")`.
Wanted: tapered streak meshes with a soft trail; faction colour rule (hostile = red-orange with dark edge, friendly = weapon colour); no light on plasma unless near the camera; magma glob with wobble, drips and a ground ring; own `cannon` shell.
Other thrown things: grav orb (grav_well.gd, sphere r 0.32 violet), Ricochet Disc (`_spin.rotation.y += 28/s`, r 0.48, flat in XZ).

## 9. PICKUPS (`scripts/combat/pickup.gd`)
Tree: `Pickup > _visual > meshes`. Runtime on `_visual`: `rotation.y += 1.8/s`; settled bob `position.y = sin(t*2.5)*0.08 + 0.1`. Origin at centre, rests 0.35 m above terrain. Collected at < 0.8 m. Magnet 4.5 m for credits, health, bolts (0 when full); 1.6 m for the rest.

| kind | now | source |
|---|---|---|
| credits | 1-4 coins r 0.12 (1.0,0.78,0.2), count = clamp(amount/4+1, 1, 4) | every enemy, bosses |
| health | green ball r 0.2 (0.35,1.0,0.45) + white cross 0.28 | 35% of kills (20), placed (25) |
| bolts | three shafts + green band (0.5,1.0,0.4) | 40% of kills once the crossbow is owned (3), placed (4) |
| glowfruit | blue ball r 0.22 (0.4,0.75,1.0) + stem + light | Verdance side quest |
| parcel | box 0.5 x 0.36 x 0.4 (0.78,0.6,0.38), tape (0.95,0.5,0.15) + light | Halcyon lost mail |
| datapad | slab 0.35 x 0.03 x 0.25, screen (0.4,0.9,1.0) + light, `_visual.rotation_degrees.x = -25` | every episode |

No scale-in, no pop when collected beyond a sound. Wanted: glb per kind under `_visual`; coin burst that bounces and streams into Jax; health as a courier med-capsule with a heart; bolts as a strapped quiver; parcel with Vega Couriers label (this is a courier game, make it the prettiest); collect sparkle and a small number.
Quest collectables in later levels (starglass shards, pearls, cogs, lanterns, seeds, sondes) are built in the level scripts, not here.

---------------------------------------------------------------------
## 10. Who appears where
Alive at load = fresh save, before any fights. "Cluster" = most within a 25 m circle; "awake zone" = most within a 65 m circle (idle enemies further than 65 m from Jax do not think, E:725). Counted from the spawn tables by script, ignoring wandering.

| Ep / level script | types at load (elites included) | total | biggest cluster | awake zone | added during play |
|---|---|---|---|---|---|
| 1 jungle | scrapper 24, hornet 10, bruiser 1 | 35 | 7 | 15 | Excavator phase 2: 2 hornets |
| 2 halcyon | trooper 5, scrapper 4, hornet 3, bruiser 1 | 13 | 11 (depot) | 11 | Korr: 2 hornets, then 2 more; Gauntlet: 4 scrappers / 3 troopers + 2 hornets / elite bruiser + 2 troopers + 2 scrappers |
| 3 tessaly | rimeback 14, trooper 8, scrapper 4, hornet 3, bruiser 1 | 30 | 11 (dig) | 17 | after the drill: 3 troopers + 2 hornets |
| 4 solenne | trooper 15, duneborer 9, hornet 5, scrapper 5, bruiser 1 | 35 | 7 | 16 | Juggernaut phase 3: 3 troopers + 1 hornet; drones 3, then 2 |
| 5 embrys | magmite 14, trooper 9, hornet 4, scrapper 3, bruiser 1 | 31 | 7 | 16 | Magmaw phase 2: 3 magmites |
| 6 oriel | trooper 12, aegis 11, hornet 8, scrapper 6, bruiser 2 | 39 | 9 (docks) | **21** | Ascendant: trooper + aegis + hornet, then aegis + 2 hornets |
| 7 kaldra | golem 13, trooper 9, hornet 7, aegis 6, scrapper 5, bruiser 1 | 41 | 9 (yard) | 16 | Titan: trooper + aegis + hornet, then aegis + golem + hornet |
| 8 meridian | duskhound 14, trooper 13, aegis 8, hornet 5, scrapper 1, bruiser 1 | 42 | 9 (tollhouse) | 17 | Executor: trooper + aegis + duskhound, then aegis + trooper + hornet |
| 9 seren | trooper 8, bulwark 7, hornet 5, aegis 2, bruiser 1 | 23 | 9 (Ark yard) | 13 | Liquidator: bulwark + trooper + hornet, then aegis + bulwark + hornet |
| 10 haven | trooper 8, hornet 5, bulwark 5, scrapper 4, aegis 3, duskhound 2, bruiser 1 | 28 + 4 towers | 9 (yard) | 13 | Receiver: scrapper + trooper + hornet, then bulwark + aegis + hornet |
| 11 vesper | trooper 11, hornet 7, scrapper 5, bulwark 4, aegis 4, duskhound 3, bruiser 1 | 35 | 9 (Corsair dock) | 12 | Thunderhead: hornet + trooper + hornet, then hornet + aegis + hornet |

Reach across the game: trooper family (trooper, aegis, bulwark) 148 of 352 enemies at load, hornet 62, scrapper 61, duskhound 19, rimeback 14, magmite 14, golem 13, bruiser 12, duneborer 9. **Troopers, hornets and scrappers come first.**
Reinforcement arrival FX: flash r 1.0-1.6 + ring in the level's colour. A drop-pod or teleport column there would be reused in nearly every episode.

---------------------------------------------------------------------
## 11. Everything outside enemy.gd that touches an Enemy
- `Enemy.create(type, pos, elite, name)` then `add_child`: all 11 level scripts and `_test.gd`. `_ready` builds the model, so any skin value must be set **before** `add_child`.
- Private access: tessaly.gd:805 `_model.scale`; `_test.gd` uses `_model.rotation.y` (1506-1515, 2528, 2971), `_parts["shield"].visible` (1511, 1517), `_parts.has("shield")` (2534), `frozen_t` (1163-1170, 2983), `_state`, `set_physics_process(false)`. Keep these names and the +Z facing.
- Public fields used: `type, elite, hp, max_hp, active, aggro_range, home, scale, defeated, drop_bolts, last_hit, display_name, cfg["height"], hit_radius, burrowed, _dead`.
- `burrowed` / `_dead`: player.gd:786-788, 865, 1245; pip.gd:144; lien_tower.gd:109. HUD bars: hud.gd:438-452. Labels "H JAM" (273) and "G PULL" (295) use group `enemy`.
- `FX.damage_target` walks up parents looking for `take_damage`, so extra collision bodies under an Enemy would work, but they need layer 4 and `add_collision_exception_with` the enemy itself.
- Groups: `enemy`, `damageable`; tower: `hackable`, plating `damageable`.

### Sounds now used by enemies (all synthesized, shared with everything else)
melee `wrench` 0.7 | slam warn `alarm` 0.7 | slam `explode` 1.4 | charge warn `alarm` 0.4 | charge `boost` 0.5 | borer warn `alarm` 0.5, erupt `explode` 1.6, bite `wrench` 0.5 | trooper shot `blaster` 0.8 | hornet `blaster` 0.6 | lob `blaster` 0.45 | hit `hit` | aegis block `shield` 1.5, break `crystal` 0.9 | bulwark block `clang` 1.4, rip `clang` 0.6 and 0.7 | freeze `crystal` 1.4 | jam `clang` 1.6 | recall `shield` 1.4 | beasts beaten `hurt` 0.5 / 0.8 / 1.3 | golem down `clang` 0.5.
Missing altogether: footsteps, idle voices, aggro barks, hornet rotor loop, borer rumble, thaw. `Sfx.play_at` cuts off at 60 m, loses 0.35 dB per metre and has **no left/right position**; attacks from behind cannot be located by ear.

## 12. Order of work suggested
1. Fix B1, B2, B3, B5 (small edits, visible in every fight).
2. Trooper, both shields, hornet, scrapper; then bruiser with accessories.
3. Hit flash, death husks, tells for hornet, lob and tower.
4. Freeze, jam and lift visuals.
5. Rimeback, duskhound, duneborer, magmite, golem.
6. Named-enemy accessories, faction skins, projectiles, pickups.
