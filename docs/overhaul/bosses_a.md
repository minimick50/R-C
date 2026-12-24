# Bosses, first half: visual contracts

Covers: Krell Excavator (`boss.gd`, class `Boss`), The Warden (`warden.gd`) and its fists (`warden_hand.gd`), Vance's Juggernaut (`juggernaut.gd`, plus its drones in `juggernaut_drone.gd`), Magmaw (`magmaw.gd`), The Ascendant (`ascendant.gd`), The Forge Titan (`titan.gd`, class `ForgeTitan`).

All positions are Godot metres, Y up. All rotations written "rad" are radians; Build helper rotations are degrees. Line numbers are the file named in the section heading unless another file is given. Nothing was run; geometry was worked out from the code and cross-checked against older test screenshots in `scratchpad/shots/`.

---

## 0. Read this first: rules for all six

### 0.1 Axes and naming
- Every boss faces **+Z** of its yawing node. In Blender (common.py) that is **-Y**, using `G(x,y,z) = Vector((x,-z,y))` from pip.py.
- `side = -1` is always **-X**, `side = +1` is **+X**. The project calls +X "right" (`_r`), as Humanoid and the Titan's `shoulder_r` do. For something facing +Z that is anatomically its LEFT. Name parts by X sign, not anatomy.
- **One exception:** the Warden's fists. `_hand_home` (warden.gd:89-92) uses `right = fwd.cross(UP)`, so `side = +1` stands at the core's local **-X**.
- Positive `rotation.x` tips the +Z end DOWN (jaw opens, cannon aims down, torso bows). For a hanging arm (pointing -Y), NEGATIVE `rotation.x` lifts it forward and up.

### 0.2 How to swap a primitive part for a glb part
Follow `scripts/npc/pip.gd:29-67`: instantiate, `find_child(name, true, false)`, override materials by `resource_name`.

1. **Every part the code moves needs its origin at the hinge, zero rest rotation and scale 1.** The code writes absolute `rotation.x`, `position.y` and `scale`, not offsets. Rest position must be the pivot listed here.
2. **Parts are nested** (head under torso, collar under head). pip.py's `part()` makes only flat parts. Add a parent argument: `ob.parent = parent; ob.location = pivot - parent_pivot`. Or export flat and reparent in Godot.
3. **Types matter.** These are typed `MeshInstance3D`, so the glb node must itself hold a mesh, not be an empty: Excavator `_eye`; Warden `_heart`, `_beam`; Juggernaut `_eye`; Magmaw `_segments[]`, `_eyes[]`, `_ice`, child `Tip`; Ascendant `_barrier`, `_core`; Titan `_core`, `_eyes[]`, `_seams[]`, `_beam_mesh`.
4. **`material_override` paints all surfaces of a mesh and beats `set_surface_override_material`.** Titan `_core`, `_eyes`, `_seams` and Ascendant `_core` are recoloured this way, so make each a separate one-material object. Do not bake them into the torso.
5. **`Build.mat` / `Build.glow` return cached, shared materials** (build.gd:7-37). Never animate or tint one. Ascendant already mutates two of them (lines 78-80, 114-117); no other script uses those exact keys today. Use a per-boss `ShaderMaterial` as `_pip_mat` does.
6. **Per-frame `scale` writes flatten or un-flatten meshes.** See Titan `_core` (324), Magmaw `_eyes` (222), `Tip` (341), Ascendant `_core` (157), Warden `_heart` (109). Author all of these at final shape with scale 1, and for the Titan also edit line 324.
7. Keep colliders, `StaticBody3D`s, target nodes, lights, beams, shields and wave rings in code. Only meshes should come from the glb. Do not use Godot's `-col` name suffixes (`use_name_suffixes=true` in the .import files).
8. Shader: `shaders/hero.gdshader` expects vertex colour R = AO, and has a `flash` uniform (red-white hit flash). **No boss here has any hit reaction on the model.** Driving `flash` 1 to 0 over about 0.1 s in `take_damage` is the cheapest feel win available. It also has `emission_color` and `emission_energy`.
9. `common.py` limits: `bake_ao(distance=...)` was 0.15 for Pip (0.8 m tall). Use roughly 1.0 for Excavator/Warden/Ascendant, 1.5 for Juggernaut/Magmaw, 2.5 for the Titan. `rbox` is a superellipsoid, not a bevelled box, so hard-surface Krell plating needs a new bevelled-box/panel helper. `make_obj` UVs are planar in metres (`x + 0.7y, z`) and stretch, so prefer triplanar texturing in the shader.

### 0.3 Collision and targeting (affects every boss)
Layers: 1 world, 2 player, 4 enemy, 8 target (projectile.gd). Player `collision_mask = 1 | 4` (player.gd:93).

| Boss | Body layer | Jax bumps into it? | Node in group `damageable` | Seekers lock it? | Has `_body`? |
|---|---|---|---|---|---|
| Excavator | 4 | yes | root | no | no |
| Warden | 4 | yes | root (stays at arena centre floor) | no | yes |
| Warden fist | 8 | no | the fist itself | no | it is the body |
| Juggernaut | 4 | yes (hull only, not legs) | root (floor level) | no | yes |
| Aegis drone | 8 | no | the drone | yes | it is the body |
| Magmaw | 8 | no, shoved by code | `CollarTarget` on collar | yes | no, it is `_head_body` |
| Ascendant | 8 | no, shoved by code | `FrameTarget` in cockpit | yes | yes |
| Titan | 8 | no, shoved by code | `CoreTarget` + each `Clamp` | core only | yes |

- `FX.damage_target` climbs parents from the collider until it finds `take_damage`. **Colliders must stay below the node that has `take_damage`.**
- Outside code reads by name: `hit_radius`, `forwarder`, `boss`, `_body`, `_dead`, `seeker_lockable()`, `seeker_aim_point()` (player.gd:673-812, 968-972; ricochet_disc.gd; grav_well.gd:127-134; projectile.gd:323). `_body` is used at player.gd:811 to make rockets pass through a boss hull.
- HUD reads from the first node in group `boss`: `active, display_name, hp, max_hp, shield, max_shield, shield_hint` (hud.gd:454-468).
- Melee is measured from the `damageable` node, not from the mesh: reach `2.9 + hit_radius`, player +0.9 to target +0.5.

### 0.4 Tells you can add without changing balance
Attack choice is predictable: `pattern[_attack_i % size]`. While idle, code can peek at the next attack and pre-glow the right part for the last ~0.4 s. That gives a tell to volleys that have none today (Warden, Juggernaut) with no timing change. The Excavator picks slam by distance (<7 m), so only peek there in the last frames.

---

## 1. Krell Excavator (Episode 1) - `scripts/combat/boss.gd`

**Role:** first boss, a four-legged Krell mining machine guarding the Sunken Observatory courtyard. **Personality:** officious site-clearance robot ("Unauthorised personnel detected. Commencing site clearance.").
**Look now:** yellow box body on stilts, one orange slit eye, big nose drill, two mortar pods, two exhausts.

**Colours (RGB, rough, metal):** paint (0.95,0.70,0.15) .45 .40; metal (0.30,0.31,0.34) .35 .85; dark (0.10,0.10,0.12) .6 .3; drill cone (0.75,0.75,0.78) .25 .95. Glows: eye (1.0,0.45,0.15) energy 4; pod tubes (1.0,0.4,0.2) energy 2; two lights (1.0,0.5,0.2) 1.5 / 6 m. No elite variant. Phase 2 adds only the blue shield bubble (`shaders/shield.gdshader`, default colour (0.3,0.8,1.0)).

**Size:** 7.3 wide (foot to foot), about 5.3 tall, 7.6 deep (z -2.25 to drill tip +5.3). Feet spread 6.4 x 3.2 m between centres.
**Collision:** CapsuleShape3D r 2.2, height 5.0, centre y 2.6; layer 4, mask 1. `hit_radius` 2.6. Legs and drill have no collision.
**Origin:** feet at y=0. Root is a CharacterBody3D that moves; **`_model` yaws, the root must stay at yaw 0** (`_charge_dir` at 168 uses `_model.rotation.y` alone; jungle.gd:521 sets root yaw 0).

### Node tree
```
Boss (CharacterBody3D)
 |- CollisionShape3D
 |- _model  Node3D (0,0,0)                       yaw; also sinks on death
 |   |- _body  (0,3.2,0)                         bob, slam rise, stun shake
 |   |   |- _eye  MeshInstance3D (0,1.3,1.92) 1.8x0.35x0.1
 |   |   |- _drill (0,-0.2,2.3)                  bore axis = local +Z, tip at +3.0
 |   |   |- pods at (+-1.3,1.3,-1.2), 3 tubes each at local x -.25/0/.25, y .66, z .2  (not stored)
 |   |   '- exhausts (+-0.9,1.4,-2.0), lights (+-1.85,0.4,2.0)
 |   '- _legs[0..3]                              whole leg, hip to foot
 '- _shield_mesh (0,3.0,0) sphere r4.2 h7.0
```
| `_legs` index | hip pivot | knee (static child) | foot centre in model |
|---|---|---|---|
| 0 | (-1.9, 3.0, -1.6) back | (-1.3,1.0,0) | (-3.2, 0.1, -1.6) |
| 1 | (+1.9, 3.0, -1.6) back | (+1.3,1.0,0) | (+3.2, 0.1, -1.6) |
| 2 | (-1.9, 3.0, +1.6) front | (-1.3,1.0,0) | (-3.2, 0.1, +1.6) |
| 3 | (+1.9, 3.0, +1.6) front | (+1.3,1.0,0) | (+3.2, 0.1, +1.6) |

### Runtime changes
| Node | Change | Lines |
|---|---|---|
| `_model.rotation.y` | lerps to face Jax, rate 1.5 (3.0 in charge wind-up) | 223 |
| `_legs[i].rotation.x` | walk swing, +-0.25 rad max, `sin(t*(2+0.6*speed) + i*PI/2)`, scaled by speed/2 | 260-263 |
| `_body.position.y` | 3.2 +-0.06 bob; slam wind-up 3.2 to 4.4 over 0.9 s, then snaps down | 181-183, 265 |
| `_body.rotation.z` | +-0.03 shake while stunned. Not reset afterwards, so it can stay slightly tilted | 143 |
| `_drill.rotation.z` | +30 rad/s wind-up, +40 rad/s charge, never otherwise | 164, 172 |
| `_eye.visible` | blinks 0.15/0.15 s while stunned; hidden on death | 144-146, 322 |
| `_shield_mesh.visible` | on at half health, off when broken; spins 0.01 rad/frame | 266, 280, 298 |
| death | `_model.position.y` to -1.6 and `rotation.z` to 0.25 over 1.5 s; `collision_layer` = 1. The wreck stays, solid | 319-323 |

**Gameplay points:** no weak point. Mortar shells leave from `_body` + (rand +-1.3, 2.0, -1.2) in **world** axes (232), so they miss the pods whenever it is turned. Damage numbers at root +5 m.

### Attacks
| Attack | Tell | Active | Damage |
|---|---|---|---|
| `barrage` | 0.6 s, no visual tell | at 0.6 s fires 5 (phase 2: 8) mortars at once; flight 1.4 + 0.12i s; red discs r 3.0; ends 2.2 s | 18, blast r 3.2 |
| `charge_windup` | 1.1 s: alarm, drill spins, tracks Jax | `charge`: 16 m/s for 1.2 s or until wall/22 m | 24 within 4.2 m, once |
| `slam_windup` | 0.9 s body rises (always used if Jax < 7 m) | shockwave 0.5 to 18 m at 18 m/s, jump it | 20 |

Idle gap 1.4-2.2 s (phase 2: 0.9-1.5); first attack 2.5 s after `activate()`. HP 1200. At 50%: shield 140, phaser x4, everything else x0.15. Shield break = 4.0 s stun, damage x1.5. Death: 6 explosions over 1.25 s, loot and `defeated` at 1.6 s, then the collapse.

**Outside use:** jungle.gd:517-524 and 1103-1110 (create), 964 `activate()`, 973/985 `global_position`; `markers["boss"]` is the root. `_test.gd:172-176` only calls `take_damage`.

**Recommendation:** rigid parts driven by code. Split each leg into hip, shin and foot and add a small foot-planting two-bone solver (share it with the Juggernaut). Extra motion: drill flutes that spin up and coast down, recoil per mortar tube, exhaust puffs, hanging hoses and a swinging lamp on springs, a front blade/bucket jaw, eye shutter that narrows before a charge.

**Design brief:** "Site machine with a clipboard for a soul." A squat rounded cab-body in Krell yellow with chipped paint and black hazard stripes, big rounded roll cage, single wide letterbox eye with an eyelid visor that can look cross or startled. Oversized stepped drill nose with spiral flutes and glowing hot tip. Mortar pods read as spoil hoppers with flip lids. Legs are chunky excavator booms with visible hydraulic rams and wide dished feet. A flashing amber site beacon and a "0 DAYS SINCE LAST INCIDENT" sign. Keep: four splayed legs, 3.2 m body height, drill to z +5.3, everything above y 1.2 between the legs clear.

**Suggested parts:** `Exc_body, Exc_eye, Exc_drill, Exc_leg_0..3 (+ Exc_shin_n, Exc_foot_n), Exc_pod_l/r, Exc_tube_l0..r2, Exc_beacon`, empties `Muz_l, Muz_r`.

---

## 2. The Warden (Episode 3) - `scripts/combat/warden.gd`

**Role:** Veil-builder vault guardian under the Tessaly ice. **Personality:** silent, stern, ancient door-keeper that woke up grumpy.
**Look now:** hexagonal crystal spindle with a glowing heart, a thin gold eye slit, three tumbling rings, two boxy crystal fists.

**Colours:** shell (0.82,0.90,1.0, a 0.75) .1 .3; plate (0.16,0.18,0.26) .3 .7. Glows: heart (0.55,0.95,1.0) 5; rings (0.6,0.9,1.0) 2.5; eye (1.0,0.95,0.7) 4; core light (0.5,0.9,1.0) 3 / 14 m; beam (1.0,0.45,0.6) 5. **No phase colour change exists**; phases only change hover height. `_crystal()` (46) is unused.

**Size:** core 2.6 wide, 3.8 tall (y +-1.9 about its centre). Rings out to r 2.55 (5.1 m across). With fists about 9 m wide.
**Collision:** `_body` StaticBody3D under `_core`, box 2.0 x 3.4 x 2.0 centred; layer 4. `hit_radius` 1.4.
**Origin:** the **centre of the core**. The Warden root sits on the arena centre floor and never moves; `_core` is moved in **global** space. Forward +Z.

### Node tree
```
Warden (Node3D, arena centre floor)
 |- _core Node3D                       level reads this by name
 |   |- shell cones, face plate (0,.35,1.05) and eye bar (0,.38,1.12), both tilted -30 deg X  (not stored)
 |   |- _heart MeshInstance3D r0.6 (0,0,0)
 |   |- _rings[0..2] torus r 1.75-1.85 / 2.10-2.20 / 2.45-2.55, pivot (0,0,0), ring axis local Y
 |   |- OmniLight
 |   '- _body
 '- _beam MeshInstance3D, top_level, 0.25 x 0.25 x 35.2, centred
```
### Runtime changes
| Node | Change | Lines |
|---|---|---|
| `_heart.scale` | 1 +-0.08, `sin(4t)` | 109 |
| `_rings[i].rotation` | set absolutely: x `t*(0.7+0.3i)`, y `t*0.4*(i-1)`, z `t*0.5`. Continues after death | 111 |
| `_core.global_position` | orbit r 4 (phase 1) or 6, at 0.12 or 0.2 rad/s, lerp 1.5/s. Hover 5.5 / 3.2 / 2.2 m in phases 1/2/3, +-0.35 bob | 120-126, 148, 154 |
| `_core.rotation.y` | faces Jax, rate 3 | 128 |
| `_beam` | visible, position, rotation.y in sweep | 254-282 |
| death | `_core` drops (bounce, 1.2 s) to arena centre +1.2 m, explodes, `_core.visible = false`, body layer 0. Fists are freed at once | 307-327 |

### Attacks
| Attack | Phase | Tell | Active | Damage |
|---|---|---|---|---|
| `slam` | 1 | red disc r 3.2; fist flies to 6 m above it in 0.8 s, hangs 0.35 s | drops in 0.18 s, rests 1.1 s, returns | 24 within 3.4 m |
| `volley` | all | **none** | fan of 5 (7) plasma, 24 m/s, 0.09 spread, from core +0.3 y | 11 each |
| `rain` | 2, 3 | blue discs r 2.2, delays 0.25+0.18i s | 4 (6) mortars from 16 m up at 26 m/s | 16, r 2.4 |
| `sweep` | 3 | 0.8 s of 10 Hz flicker, Pip shouts | double-ended beam at 0.75 m, 1.15 rad/s for 2.73 s (half turn covers all) | 18, jump it |

Phase 1 pattern slam, volley, slam, slam. The ward multiplies damage by 0.1 until both fists break. Phase 3 at 40% health. HP 1800.
Dead branches: slams never happen after phase 1, so the 0.2 s hang (193) is unused.

**Existing mismatch:** the `damageable` node is the root on the floor at the arena centre, not the core. In phases 2-3 the hammer, disc, grav pulse and arc auto-aim all measure to the arena centre while the crystal is up to 6 m away. Bullets, hitting `_body`, are fine. Adding a `forwarder` target node under `_core` (as Ascendant does) fixes it; it would change what the hammer can hit, so it is the lead's call.

**Outside use:** tessaly.gd:814-822: `arena_center`, **`warden._core.global_position`** (818), `spawn_hands()`, `markers["warden"] = warden._core` (822); 1406 `activate()`; 1587 loops `hands`. `_test.gd:672-693`: `hp, shield, phase, hands, _next_attack, _attack_i`.

**Recommendation:** rigid parts. Break the shell into 6-8 floating shards around the heart, each with its own small node, so phases can open it: closed in 1, cracked in 2, spread with heart bare in 3. Mask on a pivot that tilts and glares. Ring speed up before attacks.

**Design brief:** A floating crystal knight's helm. Keep the vertical spindle: long faceted lower spike, crown of upright shards, a dark carved Builder mask with a brass brow and one pale-gold eye slit that narrows, widens and blinks. Heart visible through the gaps as a softly beating gem. Three thin brass-and-glass orrery rings with runes and small beads replace plain hoops. Phase colour by heart and seams: icy cyan, then violet-white, then warm rose to match the pink beam. Few transparent layers: opaque-looking crystal with fresnel rim, only the heart cage see-through.

**Suggested parts:** `War_shell_0..7, War_mask, War_eye, War_heart, War_ring_0..2, War_spike`.

### 2b. Warden fists - `scripts/combat/warden_hand.gd` (StaticBody3D, two)
**Look now:** glass box palm, four stub fingers, thumb, glowing band. **Colours:** shell (0.82,0.90,1.0, a .8) .1 .3; band (0.45,0.85,1.0) 2.5; wrist orb (0.7,0.95,1.0) 4.
**Size:** about 1.8 wide, 1.75 tall, 1.8 deep. Mesh y -1.12 to +0.6. **Collision:** the node itself, box 1.7 x 1.9 x 1.6 at (0,-0.3,0.1), layer 8. `hit_radius` 1.2. HP 260; hammer x2.
**Origin:** palm centre. Knuckles down (-Y), forward +Z, wrist at z -0.7. Fist centre stops 0.9 m above ground on a slam, so keep the lowest point within about 1.1 m below origin.
**Rest place:** core centre + right*3.6*side + fwd*0.8 + (0, -1.6 +-0.3, 0) (warden.gd:92). Thumb sits at local x `0.85*-side`, which with the side flip is the OUTER edge on both fists. A natural closed-fist pair has thumbs inward; mirror it if you want that.
**Runtime:** `global_position` tweened by the Warden; `rotation.y` copies the core only when not `busy`; whole node scales 1.08 to 1 in 0.1 s on hit (35-37); on break `visible = false`, layer 0, explosion (38-44). **Never free a fist on break:** the slam tween belongs to the fist (warden.gd:191) and clears `_busy`; freeing it mid-slam would stop the Warden attacking for good.
**Fields read outside:** `warden, side, hp, max_hp, broken, busy`.
**Recommendation:** rigid with `Hand_palm` plus 4 fingers and thumb (one or two joints each) so it opens on the way up, clenches at the top (0.8-1.15 s), splays on impact and drums while idle. **Brief:** carved ice gauntlet with brass knuckle caps, cracks that light up through three damage stages (100/60/30% HP), short trailing shards at the wrist. Break into 8-10 flying chunks.

---

## 3. Director Vance's Juggernaut (Episode 4) - `scripts/combat/juggernaut.gd`

**Role:** Krell assault walker with Vance in the cockpit; Sun Engine plaza. **Personality:** smug corporate limo that happens to have cannons.
**Look now:** a wide yellow slab on four straight stilts, two cannon arms, two missile racks, red light strip.

**Colours:** paint (0.95,0.72,0.15) .45 .4; dark (0.14,0.15,0.18) .45 .7; metal (0.38,0.40,0.44) .35 .8; red (0.75,0.18,0.15) .5 .3; canopy (0.5,0.8,1.0, a .35). Glows: strip (1.0,0.35,0.2) 4; antenna lamp (1.0,0.3,0.2) 4; belly light (1.0,0.6,0.35) 2 / 14 m. Vance: skin (0.85,0.70,0.60), **silver hair (0.85,0.85,0.82)**, cream top (0.95,0.95,0.92), red trim (0.75,0.18,0.15), yellow pauldrons. No phase colours. **There is no shield bubble**; only the drone tethers show the shield.

**Size:** 10.0 wide (foot edges), 7.2 deep (z -3.0 to barrel tip +4.1), hull top 6.1, cockpit and racks 7.1, antenna 8.5. Underside at 4.15 m: Jax walks beneath it.
**Collision:** `_body` under `_hull`: box 4.6 x 3.6 x 5.4 at (0,0.4,0.2), so world y 3.8-7.4; layer 4. Legs have none. `hit_radius` 2.5 measured from the floor under it.
**Origin:** feet at y=0; the root is moved and glued to `Terrain.height_at`; `_root` yaws. Forward +Z.

### Node tree
```
Juggernaut (Node3D) - moves
 '- _root - yaw
     |- _hull (0,5.2,0) - bob, stomp, wreck
     |   |- cockpit box (0,1.2,1.6), glass (0,1.3,2.52) tilt -15 X, Label3D (0,.3,-2.55) yaw 180
     |   |- _vance Humanoid (0,0.55,1.75) scale 0.62
     |   |- _eye MeshInstance3D (0,0.25,2.52) 2.6x0.12x0.05
     |   |- racks (+-1.4,1.4,-1.4), 6 red rocket tips each on +Z face (not stored)
     |   |- _cannons[0] (-2.6,-0.1,0.8), _cannons[1] (+2.6,-0.1,0.8)
     |   |     '- "Muzzle" DIRECT child at (0,0,3.4)
     |   '- _body
     '- _legs[0..3] hips (-2.1,4.6,-1.8) (+2.1,4.6,-1.8) (-2.1,4.6,+1.8) (+2.1,4.6,+1.8)
           foot centre local (+-2.2, -4.4, +-0.4), so world x +-4.3, z +-2.2
```
### Runtime changes
| Node | Change | Lines |
|---|---|---|
| `_root.rotation.y` | faces Jax, rate 1.2 (phase 1) or 2.0 | 181 |
| `_cannons[].rotation.x` | pitch onto Jax, + is down, rate 4, no clamp and no yaw | 182-184 |
| `_legs[].rotation.x` | +-0.22, diagonal pairs (0,3) and (1,2) opposite, `sin(4t)` | 196-199 |
| `_legs[].position.y` | 4.6 + up to 0.25 on the lift half | 200 |
| `_hull.position.y` | 5.2 + up to 0.12 | 201 |
| `_vance.rotation.y` | +-0.4, `sin(0.7t)` | 202 |
| `_eye.visible` | off 0.3 s in every 1.6 s while active | 203 |
| stomp | tween `_hull.position:y` to 6.4 in 0.55 s, to 4.6 in 0.14 s, hold 0.7 s | 293-306 |
| wreck | 5 explosions 0.3 s apart, `_hull.position:y` to 2.0 and `rotation_degrees:z` to 12 in 0.6 s, then `_vance` and `_eye` hidden, `defeated` | 354-380 |

**Quirks to fix while integrating**
- **Vance cannot be seen.** He stands wholly inside the opaque cockpit box (box z 0.7-2.5, y 0.5-1.9 local; Vance y 0.55-1.7). Confirmed in shot s16.
- `_process` writes `_hull.position.y` every frame, also during the stomp. The tween wins on screen (tweens step after `_process`), but the crouch then pops from 4.6 to 5.2 instead of being held. Guard line 201 with `if not _busy`, then tween back.
- The gait uses absolute time and drops to phase 0 when it stops, so legs snap.
- In the wreck, the hull falls to 2.0 while the four legs stay standing at 4.6. Legs need a splay pose.
- Humanoid has no seated pose; keep Vance's legs hidden by the tub.

**Gameplay points:** `Muzzle` (253); `shield_point()` = hull +1.2 y (drone tether end, FX, damage numbers); `cockpit_position()` = hull (0,1.2,1.6), where the escape pod launches (solenne.gd:1385). Missile flash at `shield_point()` + (rand +-1.5, 1.5, -1.4) in world axes, not at the racks (276). Anything within 4 m of the hull axis and -1.2 to +4 m of it is thrown off (173-178).

### Attacks
| Attack | Tell | Active | Damage |
|---|---|---|---|
| `volley` | **none**, first shot immediate | 6 (8) plasma at 30 m/s, 0.14 s apart, cannon 0 then 1 | 10 each |
| `missiles` | rack flashes and red discs r 2.4 at 0 s | 5/7/9 rockets appear 22 m up at 0.5+0.16i s, 30 m/s | 15, r 2.6 |
| `stomp` | 0.55 s hull rise | ring at 0.69 s, 11 m/s; phase 3 sends a second 0.6 s later | 20, jump it |

Phase 1 pattern volley, stomp, volley, missiles. Shield up = damage x0.1. Phase 2 when all 3 drones die; phase 3 at 40%: 2 new drones, `call_reinforcements`. HP 2400. Orbits arena centre at r 8 then 11, up to 3.2 m/s.

**Outside use:** solenne.gd:818-827, 1359, 1385, 1603 (`drones`). `_test.gd:902-940, 1035-1066`: `active, hp, shield, drones, phase, _next_attack, _attack_i`.

**Recommendation:** rigid parts, legs as hip/thigh/shin/foot with the shared foot-planting solver. Cannon barrels slide back on recoil. Racks tilt up and rockets visibly leave. Vance reacts: gestures, leans on turns, ducks when hit, shakes a fist in phase 3.

**Design brief:** "Executive war-limo." Long beetle-like hull in polished Krell yellow with charcoal underframe, cream leather open cockpit with a tall wraparound windscreen so Vance is clearly visible from below at 10 m, chrome grille and a wide red light bar like a scowl. Company flag instead of a plain antenna. Broad-shouldered legs like bent girders with red knee caps and round pad feet. Cannons are stubby twin-barrel arms slung under stub wings. Armour plates drop off at phases 2 and 3 to show amber hydraulics. A real shield shell (reuse shield.gdshader, cyan (0.4,0.9,1.0)) while `shield > 0`. Keep: 4.15 m clearance, 10 m stance, muzzle heights.

**Suggested parts:** `Jug_hull, Jug_eye, Jug_canopy, Jug_cannon_l/r (child empty "Muzzle"), Jug_barrel_l/r, Jug_rack_l/r, Jug_leg_0..3 / Jug_shin_n / Jug_foot_n, Jug_flag, Jug_plate_0..3`.

### 3b. Aegis drone - `scripts/combat/juggernaut_drone.gd` (StaticBody3D)
**Look now:** flattened yellow ball, dark belt, two stub fins, cyan eye below, cyan ring. Paint (0.95,0.72,0.15), dark (0.14,0.15,0.18) .4 .7, cyan (0.4,0.9,1.0) 4 and 2.
**Size:** 2.0 wide over fins, 0.85 tall. Collider box 1.5 x 0.9 x 1.5, layer 8. `hit_radius` 0.9. HP 150, arc x1.5. Origin centre.
**Runtime:** `_ring.rotation.y` 3 rad/s (42); `_beam` top_level box, 1 m long, scaled in Z to reach `shield_point()`, visible while shield > 0 (46-49); broken = `visible = false`, not freed (71-75). Shoots plasma (8 dmg, 24 m/s) every 2.6-3.6 s from 0.4 m below centre, no tell. Orbit r 7, 3.8 m above the hull, 0.8 rad/s. It never turns to face anything.
**Fields read:** `boss, index, hp, max_hp, broken`.
**Brief:** a flying umbrella-shaped shield projector with a worried single eye, folding petal vanes that open while tethering and spark out when hit, eye pulse 0.4 s before a shot. Rigid: `Drone_body, Drone_ring, Drone_petal_0..3, Drone_eye`.

---

## 4. Magmaw (Episode 5) - `scripts/combat/magmaw.gd`

**Role:** great lava serpent of the Embrys caldera, a gentle keeper forced to fight by a Krell collar. The fight is a rescue. **Personality:** in pain and furious; calm and grateful once free. Never a horror monster.
**Look now:** dark ball head with horns, glowing mouth, a chain of 14 balls as body, big yellow collar with three red-tipped spikes.

**Colours:** rock (0.16,0.12,0.12) .85; plate (0.28,0.20,0.18) .7 .2; hot glow (1.0,0.45,0.10) 3; eyes (1.0,0.85,0.3) 5; teeth (0.95,0.90,0.80); collar (0.95,0.72,0.15) .45 .5; collar dark (0.14,0.15,0.18); spike tips and collar lamp (1.0,0.3,0.2) 5 and 4; ice (0.7,0.9,1.0, a .5); head light (1.0,0.5,0.2) 2.5 / 14 m. No phase colours.

**Size:** head about 4.1 wide, 2.9 tall plus horns and crest (to about y 2.0), 5.1 long (z -2.25 to +2.85). Collar 4.1 across; with spikes, radius 3.85 from the neck axis. Body radius 2.3 at the lake to 1.45 at the neck. Raised head about 8.5 m above the platform, 14 m when rearing.
**Collision:** `_head_body` box 3.4 x 2.4 x 4.6 centred on head, layer 8. **The body has none**; shots pass through.
**Origin:** root at arena centre, platform level (`floor_y` = 9; lake surface 8.3; lake r 9; platform r 23). `_head` moves in **global** space, origin at skull centre, forward **+Z**.

### Node tree
```
Magmaw
 |- _segments[0..13]  MeshInstance3D; 0 = lake end, 13 = neck
 '- _head
     |- skull, brow plate, horns (+-1.1,1.4,-0.9), crest, upper teeth z 2.1 (not stored)
     |- _eyes[0] (-0.85,.55,1.6), _eyes[1] (+0.85,.55,1.6)
     |- _jaw (0,-0.4,-0.3)
     |- _collar (0,0,-1.9), ring lies in its XY plane
     |   |- _spikes[0] (0,2,0) rot.z 0 | [1] (-1.73,-1,0) rot.z +120 deg | [2] (+1.73,-1,0) rot.z +240 deg
     |   |     '- "Tip" MeshInstance3D DIRECT child (0,1.3,0); spike points along local +Y
     |   '- _target_node CollarTarget (0,0,0), hit_radius 1.8
     |- _ice MeshInstance3D sphere r2.2 scale (1.25,.95,1.6)
     |- _light (0,-1.0,2.5)
     '- _head_body
```
### Runtime changes
| Node | Change | Lines |
|---|---|---|
| `_head.global_position` | lerp to a target, 2.5/s (slam 9/s); stops while frozen | 210-212 |
| `_head.global_basis` | slerps to look at Jax, rate 4; when down looks along the slam line | 213-220 |
| `_jaw.rotation.x` | rest 0.08, rear 0.25, spit 0.6; + opens | 179, 208-209 |
| `_eyes[].scale` | ONE or 1.6 (rear). **Overwrites the built (1,.6,1)** | 221-222 |
| `Tip.scale` | 1.6 while hittable, else 1 | 336-341 |
| `_ice.visible` | while frozen | 347, 357, 465 |
| `_spikes[i].visible` | false when broken; `_collar.visible` false at the end | 410, 475 |
| `_segments[i]` | position and orientation set every frame along a curve from lake (floor -5) to `head - z*2.2`, plus 0.15 m wobble. **Basis is orthonormal, so node scale is wiped**: the built 0.9 squash never shows | 239-256 |

**Segment spacing (computed):** 0.2-1.95 m at rest, 0.5-2.6 rearing, 0.7-2.2 in slams at 10.5-22 m; last segment to neck point 0.3-2.3 m; max bend between neighbours about 49 deg. Make rings about 3 m long with tapered, overlapping ends so no gap opens.
**Roll popping:** the up vector swaps between UP and FORWARD at |dir.y| = 0.95 (256). Round balls hide it; dorsal plates will visibly spin. Replace with a carried-along frame (project the previous segment's up onto the new direction).
**Spawn pop:** `_ready` places the head in world space and embrys.gd:824 then moves the root, so the head starts at double the caldera's coordinates, about 143 m off, and glides in. It normally hides behind the black fade.

### States and attacks (state strings are used by embrys.gd:1437 and `_test.gd`)
| State | Time | Notes |
|---|---|---|
| `submerged` | - | head at floor -6 |
| `rise` | 1.6 s | on `activate()`, after a spike breaks, after `ring` |
| `idle` | 2.2 / 1.7 / 1.3 s | sways +-2.5 m sideways, 3.5 m toward Jax |
| `spit` | 1.6 s | 3/4/5 globs at 0.35+0.22i s, flight 1.15 s, orange disc r 2.0, 14 dmg r 2.2, from `head + z*2.4 - 0.4 y` |
| `rear` | 1.1 s | tell: disc r 3.4, eyes swell, alarm |
| `slam` | up to 0.5 s | 28 dmg within 3.8 m |
| `down` | 2.8 s (phase 3: 2.2) | **exposed window** |
| `frozen` | 3.2 s | by Frost Lance, about 12 hits (0.09 each, decays 0.15/s); exposed, x1.2 damage |
| `ring` | 2.6 s | phase 3; head sinks to -2; rings at 0.9 and 1.9 s, 9 m/s, 18 dmg, jump |

3 spikes x 320 HP. Hits go to the living spike nearest the shot. Phase 2 after the first spike: 3 magmites. Death: collar bursts, head rises 5 m in 1.4 s, holds 1.2 s, sinks in 2.0 s, `visible = false`, `defeated`. Head rotation is frozen throughout, so the thank-you moment is stiff.

**Outside use:** embrys.gd:818-828; 1418-1419 calls `activate()` then sets `active = false` for the intro talk, so it rises and sways but does not attack; 1078 `head_position()`; 1435-1438. `_test.gd:1234-1283, 1362-1386`: `_state, _chill, _attack_i, _slam_at, _target_node, _set_state, _begin_slam, _choose_attack, _freeze`.

**Recommendation:** rigid head parts plus 14 rigid overlapping neck rings on the existing curve. A skinned neck (16 bones posed from the same curve) would look smoother but needs new posing code; rings designed as basalt armour are cheaper and suit it. Add: eyelids and brows, cheek frills and a crest on springs, throat glow travelling up the rings before each spit, breathing plates, tongue. Give the head a rotation tween at the end: a slow nod to Jax.

**Design brief:** A friendly furnace dragon in a bad collar. Broad, blunt, whale-like muzzle with a big underbite, warm amber eyes with heavy expressive lids and ember brows, swept-back obsidian horns, leaf-shaped cheek fins glowing orange between ribs. Dark basalt plates over a warm glowing belly with soft crackle lines. The Krell collar must read as foreign: clean yellow and charcoal industrial ring, hazard stripes, chain stubs, warning lamp, scorched plates beneath. Spikes are fat piston-bolts with red lamps; when exposed they lift and pulse. In pain, body cracks flare red-orange; freed, they turn soft gold and the eyes go round and calm. Frost: frosted rime shell with icicles rather than a plain bubble.
Keep jaw hinge, eye positions, collar at z -1.9, spike radius, and head bottom no lower than about y -1.3 (it rests with origin 1.3 m above the platform; collar and lower spikes already sink into the floor).

**Suggested parts:** `Mag_head, Mag_jaw, Mag_eye_l/r, Mag_lid_l/r, Mag_brow_l/r, Mag_frill_l/r, Mag_crest, Mag_collar, Mag_spike_0..2 (child Tip), Mag_seg_0..13` (4-5 unique ring meshes reused at different sizes baked into geometry), `Mag_ice`.

---

## 5. The Ascendant (Episode 6) - `scripts/combat/ascendant.gd`

**Role:** Vance's last card, a hovering war-frame grown from starglass, with him in its open cockpit. **Personality:** vain, pearly, self-crowned.
**Look now:** white egg hull, gold ring and rods, six flat glass blades fanned behind, two box gun-arms, pale pink bubble. Vance stands in it.

**Colours:** hull (0.93,0.93,0.95) .25 .6; dark (0.14,0.15,0.20) .4 .7; gold (0.95,0.72,0.15) .4 .5; glass (0.5,0.95,1.0, a .7) with emission (0.3,0.85,1.0) 1.4; core (0.4,0.95,1.0) 5; barrier (1.0,0.85,0.97, a .22) emission (0.9,0.7,1.0) 0.25-0.55; shots and rings pink (1.0,0.75,0.95). Light (0.6,0.9,1.0) 2.5 / 16 m, **turns (1.0,0.5,0.3) while exposed**. Vance: skin (0.86,0.74,0.66), **dark grey hair (0.42,0.42,0.44)**, charcoal suit (0.18,0.19,0.24), white (0.92,0.92,0.95). Same values as his NPC (oriel.gd:717), but not the silver hair and cream coat of Episode 4. Choose one hair colour.

**Size:** hull 4.2 wide, 3.8 deep, y -1.9 to 0.7. With blades about 9 m wide and up to y +5.2. Barrier r 3.6 (y -2.6 to 3.8); **blade tips poke 1 m or more outside it**.
**Collision:** `_body` box 4.0 x 3.4 x 3.4 at (0,0.2,0), layer 8. `FrameTarget` at (0,0.4,0), `hit_radius` 2.4.
**Origin:** hull centre-top (about seat height). The root stays put; `_frame` moves in global space. Forward +Z.

### Node tree
```
Ascendant
 '- _frame
     |- hull, deck, gold ring, seat back (0,.6,-1.0), two rods   (not stored)
     |- _core MeshInstance3D r0.6 (0,-1.3,0)
     |- _blades[0..5] pivot (0,0.6,-1.2), rest rotation.z -1.25,-0.75,-0.25,0.25,0.75,1.25 rad; blade along local +Y, 0.5 to 4.7 m
     |- two gun-arms (+-2.0,-0.3,0.4), lens tip z +2.6   (NOT stored, never move)
     |- _vance Humanoid (0,-0.85,-0.1), hidden below about y 0.15 by the deck
     |- _barrier MeshInstance3D r3.6 scale (1,.9,1) at (0,.6,0)
     |- _light (0,-1.5,.5), _body, _target_node
```
### Runtime changes
| Node | Change | Lines |
|---|---|---|
| `_blades[i].rotation.y` | +-0.35, `sin(1.3t + 0.6i)`; z must keep its rest value | 155-156 |
| `_core.scale` | 1 +-0.12 | 157 |
| `_barrier.rotation.y`, `_barrier_mat.emission_energy_multiplier` | 0.6 rad/s; 0.4 +-0.15. `_barrier_mat` is typed StandardMaterial3D, so a shader needs lines 34, 114-117 and 159 changed | 158-159 |
| `_barrier.visible`, `_light.light_color` | on break / restore | 396, 402, 413-414 |
| `_frame.global_position` | hover floor +5.5 on a circle r 14.3; stunned floor +2.4; dash floor +1.6; ring at centre, +3.0. Lerp 2/s, dash 7/s | 141-143, 192-206 |
| `_frame.global_basis` | looks at Jax (pitch x0.3), roll wobble 0.25 rad (dash), 0.12 (stunned) | 207-214 |
| `_vance.aiming`, `aim_pitch` | true in volley; -0.3 | 215-216 |
| fall | `_frame` to centre +(0,3.9,6) with `rotation:z` 0.6 in 1.2 s, drops 3 m in 0.4 s; blades hidden, `_core.material_override` dark (0.2,0.22,0.28), light off; `defeated` 1.0 s later | 420-453 |

**Gameplay points:** `_muzzle(side)` is computed, not a node: frame * (2.0*side, -0.3, 2.6) (246). Barrier breaks only for damage kind `prism_full`. Jax is shoved out within 2.8 m.

### Attacks
| Attack | Tell | Active | Damage |
|---|---|---|---|
| `volley` | 0.3 s, Vance raises arms | 5/7/9 pink shards, 0.09 s apart, alternating -X then +X, 34 m/s | 11 each |
| `dash` | 0.7 s, small pink disc at the end point; already sinking | up to 1.0 s. Damage tested once at 0.95 s along the straight path (2.6 m) | 20 |
| `rain` | cyan discs r 2.1 | 4 (6) shards at 0.2+0.25i s | 16, r 2.3 |
| `ring` | alarm, moves to centre | rings at 1.0 and 2.1 s, 10 m/s | 18, jump |

Idle 2.0 / 1.6 / 1.25 s. HP 2400; phases at 2/3 and 1/3, each with reinforcements. Barrier down 6.0 s; no attacks while exposed.

**Notes**
- Rain bug: line 312 subtracts the gravity term it should add, so shards land after about 0.8 s, not 1.2, and up to about 1 m short of their disc.
- At dash height the hull bottom (y -1.9) goes 0.3 m into the floor. Keep the new belly at or above y -1.5.
- The wreck lands at centre +(0,0.9,6) and the Vance NPC is placed at centre +(0,0,7) (oriel.gd:819), Korr at (2.2,0,7). Shot o24 shows Vance buried in the wreck. Move the landing point (e.g. z -4) or the NPCs. Aster stands at z +11.

**Outside use:** oriel.gd:884-892, 1123 `frame_position()`, 1465 `_dead`, 1497 `activate()`, 1508 `phase`, 1531 `eject_pilot()`. `_test.gd:1562-1609`: `_state, exposed, _set_state, _volley, _rain, _break_barrier, frame_position`.

**Recommendation:** rigid parts, code-driven. Store and animate the gun-arms (aim, recoil). Blades fold back in a dash, flare wide before rain, droop when stunned, and shatter one by one in the fall. Vance: smug lean normally, flailing when exposed.

**Design brief:** "A throne that thinks it is an angel." Pearly swan-boat hull with a high curled prow and gold filigree, open velvet cockpit so Vance is always the focus, crescent of six tall faceted starglass feathers forming a self-awarded halo, slim lance-arms with focusing crystals. Bolted-on Krell yellow brackets and cables where it was rushed, so it reads as stolen Builder beauty. Barrier as large hexagonal soap-film panels with rainbow edge that ripples where hit and bursts into shards. Per phase: 0, 2, then 4 feathers cracked, core going cyan, lilac, hot pink. Keep the wings behind z -1.2 and the front clear.

**Suggested parts:** `Asc_hull, Asc_core, Asc_blade_0..5, Asc_arm_l/r (empty Muzzle at z +2.2), Asc_lens_l/r, Asc_prow, Asc_skirt_0..3 (dangling pendants)`.

---

## 6. The Forge Titan (Episode 7) - `scripts/combat/titan.gd` (class `ForgeTitan`)

**Role:** the Builders' foundry-keeper, puppeted by Chairwoman Crane through yellow Krell clamps; freed at the end and becomes an ally who speaks. **Personality:** patient old blacksmith, trapped behind red eyes.
**Look now:** brown stone boxes with brass bands, red ball in the chest, ring behind the head, standing in a slag pit.

**Colours:** stone (0.36,0.31,0.29) .85 .1; dark stone (0.27,0.24,0.24) .9 .05; brass (0.82,0.60,0.30) .3 .85; dim core and seams (0.50,0.12,0.08) .5; eyes (1.0,0.25,0.15) 5; light (1.0,0.35,0.2) 3 / 22 m; beam (1.0,0.45,0.15) 4. Clamps: (0.95,0.72,0.15) .4 .5, dark (0.12,0.12,0.14), lamp (1.0,0.2,0.15) 5.

| State | `_core` | `_eyes` | `_seams` | `_light` |
|---|---|---|---|---|
| fighting | dim red | red (1.0,.25,.15) | dim red | (1.0,.35,.2) |
| kneeling (285-286) | gold glow (1.0,.75,.3) 5 | red | dim | (1.0,.8,.4) |
| fallen (578-581) | (0.20,.18,.18) | (0.15,.15,.15) | dim | off |
| freed (586-592) | blue (0.55,.85,1.0) 4 | blue 5 | gold (1.0,.8,.45) 3.5 | (0.6,.85,1.0) |

**Size:** 16 wide at the shoulders, 18.2 to the crown band, 20.2 to the halo top, about 6 deep. Torso 9 x 7 x 5. The dialogue says fifteen metres.
**Collision:** `_body` under `_rig`, layer 8: boxes 9x9x5 at (0,10.6,0), 8x6x4 at (0,3,-0.5), 4x3.6x3.8 at (0,16.6,0.4). They follow the rig but **not** torso bend, head or arms. Shoulders beyond x +-4.5 and both arms have none.
**Origin:** root never moved (world origin). `_rig` sits at `_base_pos` = arena centre + (0,0,-22), y=0 is the arena floor. Leg blocks run from y -0.6 to 5.4. Slag disc r 7.5, stone lip 7.4-8.0 (kaldra.gd:597-600). Forward +Z.

### Node tree
```
ForgeTitan
 |- _rig (base) - yaw, sinks
 |   |- legs (+-2.6, 2.4, -0.5) 3.2x6x3.4   (not stored, static)
 |   |- _torso (0,6.0,0) - bows
 |   |   |- _core MeshInstance3D (0,4.2,2.6) r1.6 scale z .55
 |   |   |- _seams: [0] torso -X (-3.4,4.6,2.55), [1] arm -X, [2] torso +X, [3] arm +X
 |   |   |- shoulder balls r2.4 (+-5.6,6.6,0) + brass hoops   (on the torso, do not swing)
 |   |   |- _arms[0] (-5.8,6.4,0), _arms[1] (+5.8,6.4,0): fist centre local (0,-9.2,.8), forearm (0,-6.8,.6), seam (0,-6.8,1.65)
 |   |   |- _head (0,8.4,0.4)
 |   |   |    |- _eyes (+-.85,2.2,1.95)
 |   |   |    '- "Halo" DIRECT child (0,2.4,-2.2)
 |   |   |- _core_target (0,4.2,3.0) hit_radius 2.4
 |   |   '- Clamp nodes, made and freed at runtime
 |   |- _light (0,10,5), _body
 '- _beam (base x, floor+.8, base z+3) - NOT a child of _rig, does not yaw with it
     '- _beam_mesh .5x.5x61.6 centred at z +30.8
```
**Clamp slots** (`SLOTS` minus (0,6,0) = torso-local): shoulder_l (-5.6,6.6,1.2), shoulder_r (5.6,6.6,1.2), chest_l (-2.4,4.2,2.9), chest_r (2.4,4.2,2.9), head (0,10.4,2.4). Phase sets: shoulders; chest pair + head; shoulders + head. Clamp mesh 1.6 x 1.6 x 1.0, prongs to z -1.3, lamp z +.55; hit body 2.4 x 2.4 x 1.8 layer 8; `hit_radius` 1.6.

### Must-fix problems
1. **The phase 1 shoulder clamps are buried and invisible.** The farthest clamp corner is 2.04 m from the shoulder ball's centre, and the ball's radius is 2.4. Shot k20 shows none, although the HUD says "rip the yellow override clamps out". Carve a socket in the new shoulder, or move the slots to about z +2.6. The grav-well test is a 7 m sphere, so that shift is safe.
2. **The halo turns like a revolving door** through the head instead of spinning in place: it is built with rest rotation X 90 and `rotation.z` is then advanced (135, 321). Model `Halo` flat in its own XY plane with **zero rest rotation** and the same line spins it correctly.
3. **Line 324 rewrites `_core.scale` with z 0.55 every frame.** If the new core is modelled at its true depth, change that line to `Vector3.ONE * (...)`.
4. **The hammer slam hits with a stone box that drops from the sky** (399-427), unrelated to the arm. The arm's own follow-through ends at +0.9 rad, which is 50 deg BEHIND the body. Jax can be up to 50 m away, so the arm cannot reach. Fix in fiction: Builder stone floats, so the fist detaches on brass tethers of light, flies up, lands on the disc, and returns.
5. The head clamp (z 1.5-2.5 on the face, half-width 0.8) covers the inner halves of the eyes, and hangs off the torso, not the head.
6. The sweep beam rises from the slag with no source on the Titan. Give it one: a floor-level forge mouth or crucible at base + (0,0.8,3). The beam must stay at 0.8 m so it can be jumped.

### Runtime changes
| Node | Change | Lines |
|---|---|---|
| `_rig.rotation.y` | tracks Jax, clamp +-0.6, rate 1.5 | 331-333 |
| `_head.rotation.x` | +-0.05 idle; -0.2 when freed (looks up) | 334, 595, 609 |
| `_arms[].rotation.x` | idle +-0.08; slam wind-up to -2.4 (rate 4); slam to +0.9 (rate 14); slag both to -1.2; fallen 0.3 | 338, 344, 349, 354, 574 |
| kneel | `_rig` to base + (0,-4,1.5), `_torso.rotation.x` 0.35, 0.6 s | 271-279 |
| stand | back to base and 0 in 0.8 s | 292-298 |
| fall | `_rig` to base + (0,-5,1.5), torso 0.5, arms 0.3, 1.4 s | 571-574 |
| `_core.scale` | pulse +-8%, 2 rad/s or 6 when exposed | 324 |
| `Halo.rotation.z` | 0.2 rad/s, 0.6 after defeat | 321 |
| `_core/_eyes/_seams.material_override` | see state table | 285, 294, 307, 578-590 |
| Clamp driven in | drops from +14 y, +6 z in 0.6 s (phases 2+ and re-clamps) | 210-218 |
| Clamp torn | flies about 6 m out in 0.5 s, spins to (2.5,1.8,0.9), bursts, freed. Loop at 235 expects its StaticBody3D as a DIRECT child | 230-247 |

While exposed, `_process` returns at 329: arms and head hold whatever pose they had, even a half-raised slam.

### Attacks
| Attack | Tell | Active | Damage |
|---|---|---|---|
| `slam` | red disc r 4.0 at 0 s, arm rises 1.2 s | impact at 1.37 s (1.15 + 0.22); fist rests 0.5 s, shrinks 0.3 s. Phase 3: ring 10 m/s to r 18, 16 dmg | 24 within 4.2 m |
| `slag` | both arms to -1.2 | 3/5/7 lobs at 0.4+0.22i s, alternate arms, flight 1.3 s, disc r 2.2; lasts 1.8 s | 15, r 2.4 |
| `sweep` (phase 2+) | 0.9 s thin flicker | 2.6 s sweep between -1.15 and +1.15 rad, at 0.8 m | 20, jump |

Slag origin is arm pivot + (0,-8,2) in world axes (438), not where the raised fist is (about (0,-2.6,+8.9) from the pivot). Idle 2.4 / 1.9 / 1.5 s. HP 2700, phases at 2/3 and 1/3. Kneel lasts 7.0 s; grav damage to the core x0.5. Jax is pushed out within 6.5 m of the base, except while it kneels.

**Outside use:** kaldra.gd:789-800, 795 `rest_freed()` on reload, 1030-1034 `clamp_positions(), exposed, core_position()`, 1383 `_dead`, 1454-1457 `set_freed()`. `_test.gd:1848-1902, 1986-2002`: `_clamps, _tear, _set_state("slam_wind"|"slag"|"sweep"), clamp_positions, core_position`.

**Recommendation:** rigid parts. Stone golem joints suit it and every existing rotation still works. Split forearm and `Fist` so the fist can detach; add an elbow. Add a jaw/beard plate that moves when it talks, brow plates, chest doors that open over the core on the kneel, ember drips and steam vents, and a lagging halo.

**Design brief:** A kindly giant furnace. Great rounded river-stone shoulders with moss-dark seams, a barrel chest built like a hearth with brass doors, a leather-look brass apron, a beard of hanging brass chimes, small deep-set lamp eyes under a heavy brow, and a cog-toothed halo. Left fist an anvil, right fist a hammer head, both plausible as "hammer". Red state: harsh, seams crackling. Freed: blue eyes, honey-gold seams, chest-hearth glowing, posture open. Krell clamps are ugly bright yellow bear-traps with red lamps and cables, bigger than now (about 2.2 m, the same as their hit box) and clearly outside the silhouette. Legs end in slag with a brighter molten rim. Match Oriel's seated Cradle colossus (tidelands.gd:304): same brass bands, chest-core, seams and halo.
Keep: width and height, core at torso (0,4.2,2.6), clamp slots, nothing over the chest that blocks shots at the core.

**Suggested parts:** `Ti_legs, Ti_torso, Ti_core, Ti_door_l/r, Ti_seam_0..3, Ti_arm_0/1, Ti_forearm_0/1, Ti_fist_0/1, Ti_head, Ti_jaw, Ti_eye_l/r, Halo, Ti_clamp` (separate scene, lamp as own part), `Ti_forge_mouth`.

---

## 7. Shared effects these bosses need
- **Ground markers:** every one is a flat unshaded disc from `Build.cyl(get_parent(), r, 0.05, glow, ...)`. One shared decal/shader ring with a shrinking inner fill would show timing for all of them. Keep radius and lifetime. `Projectile.target_marker` is typed `MeshInstance3D` (projectile.gd:19) and freed by it.
- **Shockwave rings:** torus inner 0.85, outer 1.0, scaled by radius in X and Z, so the tube gets thicker as it grows. Hit bands are +-0.9 to 1.2 m. A new mesh must keep outer radius 1.0 at scale 1. Files: juggernaut 311-324, magmaw 430-446, ascendant 326-342, titan 496-510. The Excavator uses only `FX.ring` (time 1.0 s, r 18).
- **Death:** all reuse `FX.explosion`. Each boss should shed named parts.
- **Sounds used now:** alarm, explode, engine, boost, crossbow, phaser, blaster, shield, clang, hit, crystal, at different pitches. `Sfx.play_at` is silent past 60 m, and losing 0.35 dB per metre makes the Titan (22-50 m away) 8-17 dB quieter than close bosses.

## 8. Rough effort order
1. Titan (invisible clamps, sky fist, halo). 2. Juggernaut (Vance hidden, leg collapse). 3. Magmaw (the emotional one). 4. Excavator (first boss, sets expectations). 5. Ascendant. 6. Warden (already the most readable).

Polygon guide (a suggestion, not measured): 30-60k triangles per boss, one boss on screen at a time.
