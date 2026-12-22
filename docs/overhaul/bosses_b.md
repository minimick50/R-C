# Bosses, second half, and interactive machines: visual contracts

Source read completely: `scripts/combat/{executor,liquidator,receiver,thunderhead,korr,charge_node,generator,chime_lock,crystal_target,range_target,grav_well,ricochet_disc}.gd`, `scripts/world/{tether_anchor,updraft,build}.gd`, plus `humanoid.gd`, `hero_rig.gd`, `pip.gd`, `gear.gd`, `fx.gd`, `projectile.gd`, `hero.gdshader`, `shield.gdshader`, `tools/blender/{common,pip}.py` (and the start and end of `jax.py`), and every outside use in the levels, `player.gd`, `hud.gd` and `_test.gd`.
Nothing was run. Statements about what the player sees come from reading the code; poses marked (calc) were computed with the same rotation maths Godot uses (Euler order Y, X, Z).

File shorthand: EX = executor.gd, LQ = liquidator.gd, RC = receiver.gd, TH = thunderhead.gd, KO = korr.gd, CN = charge_node.gd, GEN = generator.gd, CL = chime_lock.gd.

---

## 0. Read this first: rules shared by everything below

### 0.1 Axes, sides, units
- Metres, Y up, **forward is +Z** (all yaw code is `atan2(dir.x, dir.z)`). Blender: characters face -Y, Z up; `G(x,y,z) = Vector((x,-z,y))` in `pip.py:32` converts Godot coordinates.
- **In this project `_r` means +X and `_l` means -X** (`humanoid.gd:57-70,129-141`, `hero_rig.gd:85-90`). For something facing +Z that is anatomically reversed. Keep the project's rule, not the anatomical one.
- Positive `rotation.x` dips the nose (+Z goes down). Positive `rotation.z` raises the +X side. Positive `rotation.y` turns +Z toward +X.

### 0.2 The four machine bosses are not at their own origin
`Executor`, `Liquidator`, `Receiver`, `Thunderhead` are plain `Node3D`s added at the level origin and never moved. **`boss.global_position` is always (0,0,0).** The real transform is `boss._rig` (yaw and travel) then `boss._hull` (height, lean). Attach new models under `_hull`, or under `_rig` where stated, never under the boss itself. Use `core_position()` and similar for effects.

Bug this already causes: `player.gd:_arc_fire` (821, target point at 855) resolves a ray hit on the body collider to the boss node, then draws the bolt to `boss.global_position`, so the Arc Caster's lightning goes to the level origin. Fix by using `seeker_aim_point()` / `core_position()` or the ray's hit point.

### 0.3 `material_override = null` is a trap (existing bug, and why new models fix it)
`Build.mesh` puts the *base* material in `material_override` (build.gd:42). So every "restore" line that sets `material_override = null` leaves the primitive with no material: it turns **plain opaque white**. Places:

| Line | Part | When it goes white |
|---|---|---|
| EX:246 | `_cockpit` | after the first stall, and at each phase change; also hides Crane |
| LQ:259 | `_core` | after the first exposure |
| LQ:434 | `_beams` | every frame of the 0.9 s floor-laser warning (should be faint red) |
| RC:229-230 | port `lamp`, `ring` | whenever a port relocks |
| RC:260 | `_core` | after the first exposure |
| RC:485 | `_beams` | every frame of the 0.9 s sweep warning |
| tether_anchor.gd:59 | `_ring` | after the anchor has been targeted once and released |
| updraft.gd:50 | `_base` | from the very start: `_ready` calls `set_active(active)` (line 39) |
| CN:308, 319, 336 | glow parts | only if `set_lit(false)` is called; nobody calls it today |

With imported models the base material should live on the **mesh surface** (`set_surface_override_material`, as `hero_rig.gd:184` and `pip.gd:57` do). Then `material_override = X` recolours and `= null` restores correctly, with no code change. For parts still made with `Build.*` (the sweep beams), store the material and put it back instead of using null.

Consequences for modellers:
1. **Any part whose colour the code changes must be its own mesh object** (`material_override` repaints every surface of the mesh). These are marked **[own mesh]**.
2. Never use `Build.box/...` materials and `null` together on new parts.
3. `Build.mat` / `Build.glow` return **shared cached** materials (build.gd:9, 26). Never tween or edit one; `.duplicate()` first (pip.gd does this for the cloth).

### 0.4 How to plug a model in without touching gameplay
The pipeline to copy is Pip's: separate rigid objects, each object's origin **is its hinge**, exported flat into one glb (`pip.py:37-41, part()`), found by name, coloured by material name.

Recommended: keep the scripts' existing pivot nodes and only replace the `Build.*` calls that fill them:

```gdscript
func _take(model: Node3D, part: String, pivot: Node3D) -> MeshInstance3D:
	var m := model.find_child(part, true, false) as MeshInstance3D
	m.reparent(pivot, false)
	m.transform = Transform3D.IDENTITY
	return m
```
All pivot positions, collision shapes, `hit_radius` values and tween targets stay in GDScript. Model each part in the space of the pivot listed in the tables. Every rest rotation below is (0,0,0) unless stated.

Naming hazard (from knowledge of Godot's importer, not tested here): `use_node_type_suffixes=true` in the `.import` files means object names **ending** in `_wheel`, `_vehicle`, `_rigid`, `_col`, `_colonly`, `_convcol`, `_navmesh`, `_occ`, `_noimp` (also with `-` or `$`, trailing digits ignored) are converted to physics or other nodes. Use names like `Valve_handwheel`, not `Valve_wheel`. Clip names ending `_loop` or `_cycle` are renamed too.

Pipeline limits to know:
- `hero.gdshader` reads baked AO from **vertex colour R** (G and B are for skin). A mesh without vertex colours reads white, which is safe. It has **no texture inputs**, so textures need new shader inputs or StandardMaterial3D.
- `common.make_obj` UVs are a flat projection `(x + 0.7y, z)` in metres (common.py:104). Good only for tiling. Box or triplanar mapping is needed for hull panels.
- `bake_ao` default distance is 0.35 m (Jax scale). For these machines use about 1.0-1.5 m for bosses and 0.4-0.6 m for props.
- Present sizes for reference: Jax 160k triangles, Pip 25k. Suggested ceilings: walker bosses 40-60k each, Korr 40k, repeated props 3-8k, tether anchors 2k, drones 3k.

### 0.5 Collision layers that affect looks
Layers: 1 world, 2 player, 4 enemy, 8 target (projectile.gd:5-8). Player body mask is `1|4` (player.gd:93). Camera arm mask is 1 (player.gd:218).
- The four machine bosses, `ShieldGenerator`, `ChargeNode`, `CrystalTarget` and `RangeTarget` are **layer 8**: they stop shots but **Jax walks straight through them**, legs, wrecks and all, and the camera passes through them. Denser new models will make this more visible. Adding layer 1 is a gameplay change (camera, nav, tether line of sight), so decide it deliberately.
- Korr is layer 4: he does block Jax. The waystone obelisk is layer 1: it blocks Jax, the camera, and the tether/uplink line of sight.
- Tether and uplink line of sight use mask 1 only (player.gd:1098), so boss bodies never block them.

### 0.6 Interfaces other code reads by name: do not rename
- HUD boss bar (`hud.gd:454-468`): first node in group `boss`: `active, display_name, hp, max_hp, shield, max_shield, shield_hint`.
- `player.gd:810-812`: seeker rockets read `target.boss._body` and exclude its RID. Keep `_body` a `StaticBody3D`.
- `CoreTarget` inner classes: `boss, hit_radius, forwarder=true, take_damage, seeker_lockable, seeker_aim_point`, in group `damageable`. They have **no collider**; they serve wrench, seekers, disc, prism and grav pulse by distance. Bullets hit `_body`, and `FX.damage_target` walks up the parents to the first `take_damage`. So **`_body` must stay a descendant of the boss with no other `take_damage` node between**, and drone/chime hit boxes must stay children of their `Drone` / `Chime`.
- `is_visible_in_tree()` is checked for tether, uplink, seeker, arc and prism targets. Hiding a parent disables targeting. (That is why `Plate` hides `mesh_root`, not itself.)
- Whole fights are restarted by `queue_free()` and a fresh `_spawn_*()` on player death, so models must build cleanly more than once.

`_test.gd` also touches these privates: EX `_state,_drones,_volley(),_invoice(),_begin_ram()`; LQ `plates(),_height,_state,_barrage(),_foreclosure(),_sweep()` and plate `attached,tether_pull()`; RC `ports(),_height,_state,_state_t,_set_state(),_strike(),_stomp(),_sweep(),_close(),_waves[i][1],_waves[i][3],_beams,_beam_pivot` and port `open,hack_done()`; TH `_state,_set_state(),_bolts(),_gust(),_choke(),top_y(),player_above(),core_position(),body_position(),wreck_position()`; CL `_chimes,chime_positions(),lit`; disc `_target,_returning,_struck,hits`; vents `cool,lit`.

### 0.7 Variants
None of these bosses or machines has an **elite variant**, and **no phase changes any colour**. Phases only change speed, counts and patterns. Adding a visible phase look (damage plates, hotter glow, smoke) is new work and is recommended for each. Phase thresholds for the four machines: 2 at hp <= 66.67 %, 3 at hp <= 33.33 %. Korr: 60 % and 30 %.

### 0.8 Factions
| Faction | Base look now (RGB) | Language to design to |
|---|---|---|
| Krell Board (Executor, Liquidator, Receiver) | hull (0.26-0.30, 0.27-0.31, 0.31-0.34); gold (0.95,0.72,0.15); near-black (0.1,0.1,0.12) | expensive corporate heavy plant: big bevelled slabs, gold trim lines, stamped plates, serials, absurd office details |
| Krell Consolidated security (Korr, generators) | (0.16,0.17,0.20), plate (0.85,0.6,0.12), orange glow (1.0,0.5,0.15) | same gold, more military |
| Gale Syndicate (Thunderhead, taps, clamps) | red (0.55,0.12,0.14), brass (0.78,0.6,0.3), hull (0.3,0.3,0.33) | stolen Board parts, patched, bolted, sail-loft and pirate |
| Builders / Makers | basalt (0.18,0.16,0.22), brass (0.82,0.6,0.3), porcelain (0.9,0.88,0.82), teal (0.4,1.0,0.85), violet (0.72,0.55,1.0) | calm geometry, inlay, floating parts |

---

## 1. THE EXECUTOR (Episode 8, Meridian)

**Role and personality.** Krell Board. Chairwoman Crane's personal war-walker, ridden by Crane herself: smug, expensive, territorial. HP 3000.
**Look now.** Grey slab body, gold belt, four thick legs, gold glass dome with a tiny white-suited Crane, two twin cannons, a gold bubble, three cream saucer drones.
Colours: hull (0.26,0.27,0.31) r0.45 m0.6; krell gold (0.95,0.72,0.15) r0.45 m0.4; dark (0.1,0.1,0.12); cockpit glass (0.95,0.8,0.4,0.55); bubble (0.95,0.8,0.35,0.16); drone shell (0.9,0.88,0.85), drone eye (1.0,0.8,0.3); shorted eye (0.5,1.0,0.85); light (1.0,0.8,0.4). Crane: suit (0.92,0.92,0.94), skin (0.78,0.6,0.5), hair (0.75,0.75,0.78).

**Arena.** centre `_pz()`, radius 30, floor y 6.0 (`meridian.gd:729-733`). Home is 19 m toward -Z of centre.

**Size.** Feet at y=0 at rig origin. Width and depth 14.0 (feet centres at x and z = ±6.2, pads 1.6). Top of dome 10.46; bubble from 0.38 to 12.62, radius 7.2. Belly at y 5.2. Hull 7.0 x 2.6 x 8.0.
**Collision.** `_body`, layer 8, box 7.0 x 4.4 x 8.0 at hull (0,0.8,0). Legs and cannons have none.
**Origin.** `_rig` on the floor, forward +Z.

### Node tree
| Variable | Parent | Pivot (rest) | Contents now / to model | Touched at |
|---|---|---|---|---|
| `_rig` | boss | world (home.x, floor_y, home.z) | nothing visible | yaw 279, 387; position 286, 303, 405 |
| `_hull` | `_rig` | (0, 6.5, 0) | body, belt, upper deck 5.0x1.6x5.0 at (0,2.0,-0.8), 5 belly ribs, label | y 229, 250, 282, 501, 535; rot.x 230, 251; rot.z 502, 536 |
| `_cockpit` **[own mesh]** | `_hull` | (0, 2.6, 2.4), scale (1.2,0.8,1.0), r 1.7 | glass dome | material 236, 246; hidden 517, 534 |
| `crane` (local variable, not stored) | `_hull` | (0, 2.4, 2.4) | Crane, about 1.2 m tall seated bust | never touched: see bug 3 |
| `_cannons[0]`, `[1]` | `_hull` | (-4.1, 0.6, 1.0), (+4.1, 0.6, 1.0) | box 1.4x1.4x2.4, two barrels r 0.18 at local x ±0.35 ending at z 3.0 | read only, 338-339 |
| `_legs[0..3]` | **`_rig`** (not hull) | (3.2 ix, 6.0, 3.2 iz) in order (-,-), (-,+), (+,-), (+,+) | thigh 1x1x4 at (1.6ix,0.6,1.6iz) yawed outward; shin 0.9x6.6x0.9 at (3ix,-2.8,3iz); pad 1.6x0.4x1.6 at (3ix,-6.0,3iz) | rot.x 281, 504, 538 |
| `_bubble` **[own mesh]** | `_rig` | (0,6.5,0) scale (1,0.85,1), r 7.2 | shield | scale each frame 269; visible 225, 245, 494, 533 |
| `_light` | `_rig` | (0,9,5) energy 2.4 range 20 | OmniLight | colour 508, 539; energy 540 |
| `_core_target` | `_hull` | (0, 2.6, 3.0) | weak point, hit_radius 2.2 | |
| `_drones[0..2]` | boss | placed in world each frame | see below | 180-195 |
| `_ram_marker` | level | world | red lane box 5.0 wide | 391 |

Because the legs hang from `_rig`, when the hull drops 2.1 m it sinks between fixed legs. A model needs sliding hip sockets or suspension struts that hide this.

**Drone** (`EX:71-82, 136-151`): node scale 1, `body_mesh` sphere r 0.6 squashed 0.7, gold torus 0.70-0.85, `eye` **[own mesh]** r 0.2 at (0,0,0.5). Hit box 1.4x1.0x1.4, `hit_radius` 1.0, groups `damageable`, `disc_priority`. `rotation.y = -a`, so local +Z (the eye) points along the direction of travel. Eye colour is rewritten every frame (195).

### Runtime motion
| What | Values |
|---|---|
| Facing | yaw lerp rate 1.6/s toward Jax; frozen in `ram` |
| Pacing (`idle`) | x = home ± 9 m, `sin(t*0.35)`; follow rate 1.2 |
| Hull bob | 6.5 ± 0.15, `sin(t*1.5)` |
| Legs | rot.x ±0.06 rad, `sin(t*2.2 + i*1.6)`, whether or not it is moving. Feet slide ±0.36 m and dip up to 0.17 m under the floor (calc) |
| Bubble | ±1.5 % pulse, `sin(t*3)` |
| Drones | orbit 11 m above rig floor, radius 6.5 / 7.0 / 7.5, speed 0.5 / 0.75 / 1.0 rad/s, bob ±0.6, staggered ±0.5 |
| Stall | hull y to 4.4 (0.5 s, quad in), rot.x to 0.2, lasts 7.0 s; drones lerp to (cos,sin)*6 at y 1.5 |
| Recover | y to 6.5 and rot.x to 0 in 0.7 s; drones **snap** straight back to orbit (line 192 sets the position directly) |
| Death | hull y to 2.4 bounce 1.2 s, rot.z 0.25, legs rot.x 0.5; drones fall 8 m in 0.8 s then hide; `defeated` 1.0 s later |
| `eject()` | dome hidden, gold pod r 0.9 flies (+20,+160,-60) in 2.4 s; called by `meridian.gd:1355` |
| `rest_wrecked()` | same end pose, dome, drones and bubble hidden, light (1.0,0.4,0.2) at 0.8 |

Wreck leg pose (calc): front pads end 0.70 m under the floor, rear pads 2.17 m in the air. The new model needs an authored wreck pose.

### Gameplay points
- Weak point: `_core_target`, world height 9.1 shielded, **6.35 stalled** (calc). From standing, the wrench cannot reach (needs under 5.1 m); a jump directly beside it can.
- Muzzle: cannon-local **(0,0,3.0)**, used alternately (339). Damage 9, speed 34.
- Shield logic: a disc must strike all three drones within 2.6 s. Drones are 11.3 / 12.1 / 13.0 m apart; disc chain range is 16. Do not enlarge orbits.
- Level marker: first drone + 1.5 m, or cockpit + 2.5 m when exposed.

### Attacks
| Attack | Tell | Timing | Hit |
|---|---|---|---|
| `volley` | none on the walker | 4 / 6 / 8 shots, first at 0.30 s then every 0.20 s; state 2.2 s | cannon bolts, 9 |
| `invoice` | alarm; all gold rings (r 2.6) appear at once | 3 / 5 / 7 beams, first lands 1.20 s then every 0.12 s; beam 80 m tall fades 0.35 s; state 2.4 s | within 2.8 m, 18 |
| `ram` | red lane, alarm, yaw snaps; 1.3 s | travels 1.1 s with ease-in (k squared, up to about 47 m); 2.0 s to walk home | 22 |
| shockwave (phase 3, end of ram) | none | ring from r 2 grows 10 m/s to 20 m, drawn about 0.2 m tall | within 1.0 m of ring and below 0.9 m, 16 |
Idle gap 2.3 / 1.9 / 1.5 s. Patterns: P1 V I V I; P2 V R I V R; P3 R I V R I V.

### Defects worth fixing with the art
1. Cockpit goes white after the first stall (0.3).
2. **Ram lane understates danger**: drawn 5.0 m wide (391) but it hits within 4.5 m of centre, i.e. 9.0 m wide (410). The legs are 14 m wide. Widen the marker to 9 m.
3. **Crane never leaves.** `eject()` and `rest_wrecked()` hide the dome but not the Crane figure, so she sits in the wreck while her pod flies off. Store the pivot and hide it at 517 and 534.
4. Cannons never aim: barrels stay level while Jax is below. Barrel tips also clip the front thighs slightly.
5. Volley and ram have no body tell at all.

### Recommendation
**Rigid parts**, one glb, no skeleton. Split each leg into hip, thigh, shin and foot so the integrator can plant feet with a simple two-bone solve; the present single swinging pivot cannot look like walking. Keep `_legs[i]` as the hip pivots.
Suggested objects: `Exec_hull, Exec_cockpit_glass, Exec_cockpit_frame, Exec_crane, Exec_cannon_l, Exec_cannon_r, Exec_barrels_l, Exec_barrels_r, Exec_thigh, Exec_shin, Exec_foot` (one set, reused with yaw), `Exec_belly_vents, Exec_drone_body, Exec_drone_ring, Exec_drone_eye, Exec_pod`.
Motion that would sell it: barrels pitch to Jax (clamp -0.9 to +0.2 rad) with 0.25 m recoil on 60 ms / 200 ms; feet plant with a hull dip on each step; ram wind-up as a crouch (hull -0.8 m, rot.x +0.12) with a pawing front foot; exhaust stacks flare; hinged dome opens in the stall so "cockpit open" is real; Crane bangs the console when stalled; drone ring spins and the drone tumbles when shorted.
Timing fix: the drones should lerp up over about 0.5 s on recover.

### Design brief
A chairwoman's limousine crossed with a siege walker. A long polished charcoal body with a stepped gold bumper, a raised boardroom bubble at the front with a high-backed white chair, four architectural legs like office-tower columns ending in square gold plinth feet, and two cannon housings shaped like briefcases on the flanks. Small jokes: a nameplate, a bonnet mascot, red "PAID" stamps down the hull as a kill tally. Drones: fussy round auditors with a monocle eye and a spinning gold ledger-ring. Keep the read: square body on four wide legs, bright dome low at the front. Keep the space above y 11 clear for the drones, and the dome the only warm gold glow when stalled.

---

## 2. THE LIQUIDATOR (Episode 9, Seren)

**Role and personality.** Krell Board asset-recovery barge, Crane's last ship: heavy, desperate, repossessing a tree. HP 3600.
**Look now.** Flat grey hovering box with gold belt, wedge bow, bridge tower, flag mast, two turrets, four orange engine discs, three plates over a mint reactor.
Colours: hull (0.3,0.31,0.34) r0.45 m0.6; gold and dark as section 0.8; bridge glass (0.95,0.8,0.4,0.6); engines (1.0,0.6,0.25); reactor (0.6,1.0,0.85) e1.2, exposed (0.7,1.0,0.9) e5; reactor light (0.5,1.0,0.85); tether rings (0.4,1.0,0.85) e3 (`garden.gd:183`); wreck engines (0.15,0.15,0.17), wreck core (0.2,0.25,0.25), wreck light (1.0,0.4,0.2).

**Arena.** centre `_hz()`, radius 29, floor = heart isle height 14.0. Home 17 m toward -Z.

**Size.** Origin is the **hull centre, in the air**. Rig height 13.0 above floor (5.5 when exposed). Width 12.85 over turrets, hull 10.0; length 17.8 (z -7.6 to +10.2); vertical -2.65 (core) to +7.5 (mast). Underside is what Jax sees nearly all fight: **detail the belly first**.
**Collision.** `_body` layer 8: box 10x3x16 at (0,0.3,0.5) and box 4.6x3.4x4.4 at (0,2.9,-3.0).

### Node tree (all under `_hull` unless stated)
| Variable | Pivot | Contents | Touched at |
|---|---|---|---|
| `_rig` (under boss) | (home.x, floor_y+13, home.z) | | y each frame 283; yaw 303, 378; travel 311, 388; death 514 |
| `_hull` (under `_rig`) | (0,0,0) | hull 10x2.4x15; bow wedge (plan-view point) z 7.8-10.2 leaving a 0.2-0.3 m gap to the hull; tower 4.6x3.4x4.4 at (0,2.9,-3.0); mast at (1.4,6,-3.6) | rot.z 284, 515, 540; rot.x 516, 541 |
| `_bridge_glass` | (0,3.6,-0.75) 4.2x1.0x0.2 | window | stored, never changed |
| `crane` (local) | (0,3.0,-1.4) | Crane at the glass | never touched |
| `_turrets[0,1]` | (-5.6,0.2,3.0), (+5.6,0.2,3.0) | box 1.6x1.4x1.8, barrels at x ±0.35 y -0.1 to z 2.7 | read only 356-357 |
| `_engines[0..3]` **[own mesh]** | (3.6 s, -1.35, -4.5 or +4.5), order (-,-4.5),(-,+4.5),(+,-4.5),(+,+4.5) | glow discs r 0.8 | uniform **scale** 280, phase uses `position.z`; material 524, 543 |
| `_core` **[own mesh]** | (0,-1.6,1.0) scale y 0.7, r 1.5 | reactor | material 246, 259, 525, 544 |
| `_core_light` | (0,-2.6,1.0) e1.0 range 14 | | energy 247, 260, 546; colour 526, 545 |
| `_plates[0..2]` (class Plate) | (-1.7,-2.2,0), (1.7,-2.2,0), (0,-2.2,2.8); rest yaw 0, 120, 240 degrees | logic node | groups 194, 230 |
| `plate.mesh_root` | (0,0,0) in plate | plate 2.4x0.5x2.4, gold lip, teal ring torus 0.42-0.55 at y -0.3 | **visible** 195, 231 |
| `_core_target` | (0,-2.0,1.0), hit_radius 2.4 | weak point | |
| `_beam_pivot` (under boss) | world (rig.x, floor+0.55, rig.z) | sweep beams | yaw 418, 438 |

### Runtime motion
Hover bob ±0.3 `sin(t*1.3)`; roll ±0.03 `sin(t*0.9)`, plus 0.12 when exposed; engine pulse ±8 % at 20 rad/s; height lerp rate 2.0; turn rate 1.2; drift along an arc of ±0.9 rad round the arena, follow rate 0.9.
Exposed 7.5 s: sags to 5.5, reactor world height 3.5, wrench reaches it. A pulled plate regrows after 8.0 s unless all three are off.
Plate pull (189-216): `mesh_root` hidden, and a **hand-built copy** ("junk") arcs down: 0.3 s to a mid point, 0.4 s to landing, tumbling (2.0,1.0,0.8) over 0.7 s, explodes, lies 1.5 s, freed. **This copy must be swapped to the new plate mesh too.**
Death: rig flies to a point at least 14 m from Jax at floor+1.6 in 1.6 s, hull rot (-0.08, 0, 0.22). Low corner ends 1.25 m under the floor (calc). `defeated` 1.2 s later. `rest_wrecked()` puts the same pose at home.

### Attacks
| Attack | Tell | Timing | Hit |
|---|---|---|---|
| `barrage` | none | 5 / 7 / 9 shots, first 0.30 s, every 0.22 s; state 2.6 s | cannon bolts from turret-local (0,-0.1,2.6), 9 |
| `foreclosure` | alarm, yaw snap only | flies the line in 2.4 s (P1) or 2.0 s; markers (r 2.4, orange) dropped under it every 0.20 / 0.16 s, each blows 0.85 s later. **No bomb is drawn falling** | 2.6 m, 16 |
| `sweep` | alarm, dim beam 0.9 s | live from 0.9 to 4.2 s, one turn per 3.2 s (P3 2.8 s, two opposite beams); starts 0.6 pi past Jax and turns positive | below 1.05 m, within 0.8 m, 18 |
Idle gap 2.4 / 2.0 / 1.6. Patterns: P1 B F B F; P2 B S F B S; P3 S F B S F B.

### Defects
1. Reactor turns white after the first exposure, and the sweep warning beam is solid white (0.3).
2. Crane stays visible in the wreck while NPC Crane stands outside (`seren.gd:1609`). Hide her in `_fall` and `rest_wrecked`.
3. The sweep beam has no emitter: it floats at 0.55 m, 12 m below the ship.
4. The reactor already shows through the gaps between plates, which weakens "armoured".

### Recommendation
**Rigid parts.** Objects: `Liq_hull, Liq_bow, Liq_tower, Liq_bridge_glass, Liq_crane, Liq_mast, Liq_flag, Liq_turret, Liq_turret_barrels, Liq_engine_pod, Liq_engine_glow, Liq_reactor_core, Liq_reactor_cage, Liq_plate, Liq_plate_ring, Liq_bay_door_l, Liq_bay_door_r, Liq_bomb, Liq_laser_arm`.
`_engines` must be the glow discs only, since they are scaled; put pods in separate static meshes. Plate centre must stay at the plate origin and the ring at or below y -0.3 (tether point is global down 0.5).
Extra motion: turret yaw and barrel recoil; engine pods tilt against travel and splutter when exposed; bay doors open 0.3 s before a bombing run and crates fall under each marker; laser arm unfolds from the belly in the 0.9 s warning; flag cloth sway; plate regrow as panels sliding in over about 0.25 s; sparks and dangling cable when sagging; small debris drizzle in phase 3.

### Design brief
A repo truck that flies: a blunt cargo barge with a raised gold-lined wheelhouse at the back, tow hooks, chained crates of other people's belongings along the deck, and a mint-glowing reactor hanging in a cage beneath like a stolen lantern. The three armour plates should close like petals over the reactor, each with one very clear teal pull-ring. Four stubby lift engines at the corners in warm orange, so the belly reads as "orange corners, mint centre". Keep the bow pointed so its heading is readable from below, and give the belly bold chevrons.

---

## 3. THE RECEIVER (Episode 10, Verdance)

**Role and personality.** The Board's bankruptcy procedure, running by itself. Unhurried, polite, unstoppable; at the end it says thank you and powers down. Funny and a little sad, not menacing. HP 4200.
**Look now.** Grey box with a wedge nose, slab head with one red bar eye, two missile pods, four spidery legs, orange core beneath inside an orange dome, two side ports.
Colours: hull (0.28,0.29,0.32) r0.45 m0.65; gold, dark as 0.8; eye (1.0,0.3,0.2) e3; core (1.0,0.5,0.2) e1.2, exposed (1.0,0.85,0.5) e6; firewall (1.0,0.45,0.2,0.18); port ring (1.0,0.6,0.25), lamp (1.0,0.3,0.2), open (0.4,1.0,0.85); dead eye (0.15,0.12,0.12), dead core (0.2,0.18,0.16).

**Arena.** centre `_fc()`, radius 32, floor 7.0. Home 18 m toward -Z.
**Size.** Feet at y=0. Width 18.6 (feet centres x ±8.2, radius 1.1), depth 10.6 (z -4.1 to +6.5), height 9.4 (pod tubes). Hull 7x2.6x8, hull centre 6.5 (`STAND_H`), 2.6 kneeling (`KNEEL_H`).
**Collision.** `_body` layer 8, box 7x3x10 at hull (0,0.3,0.8).

### Node tree (under `_hull` unless stated)
| Variable | Pivot | Contents | Touched at |
|---|---|---|---|
| `_rig` (under boss) | floor | | yaw 305, travel 312 |
| `_hull` (under `_rig`) | (0,6.5,0) | body, gold belt, wedge nose, ribs | y 284, 320, 563, 593; rot.z 564, 594; rot.x 565, 595 |
| `head` (**local**, not stored) | (0,1.9,3.0) | 3.0x1.6x2.4 | never animated: store it as `_head` |
| `_eye` **[own mesh]** | head-local (0,0.1,1.22), 2.2x0.45x0.12 | red bar | material only at death 578, 601 |
| `_pods[0,1]` | (-2.6,2.0,-1.8), (+2.6,2.0,-1.8) | 1.8x1.4x2.6 with 4 tubes on top | read 381; missiles leave from pod + (0,1.0,0) world |
| `_legs[k]` = `[hip, upper, knee, sx, sz]` | hip (3.6sx,-0.6,3.0sz); upper (0,0,0) in hip; knee (3.4sx,1.8,0) in upper | hip ball r 0.8 in hip; upper strut 4.0 long tilted 28 degrees; knee ball r 0.7 and shin 7.6 long; foot r 1.1 at knee-local (1.2sx,-7.4,0) | upper.rot.z 345, 569, 598; knee.rot.z 346, 570, 599 |
| leg order k | 0 (-,-), 1 (+,-), 2 (-,+), 3 (+,+) | | **the array layout [1],[2],[3] is read by index** |
| `_core` **[own mesh]** | (0,-1.9,0.5) r 1.4 | glowing core; gold torus 1.5-1.8 round it | material 246, 260, 579, 602 |
| `_core_light` | (0,-2.8,0.5) | | 247, 261, 580, 603 |
| `_firewall` **[own mesh]** | (0,-0.4,0.3) r 6.4 scale (1,0.75,1.05) | dome, half-axes 6.4 x 4.8 x 6.72 | yaw +0.5 rad/s 281; visible 245, 259, 577 |
| `_ports[0,1]` (class Port) | (-6.6,-1.6,-0.5), (+6.6,-1.6,-0.5) | housing, stalk back to hull | group `hackable` |
| `port.ring`, `port.lamp` **[own mesh]** | (0.12s,0,0) rot z 90, (0.15s,0,0) | torus 0.42-0.56, ball r 0.26 | material 211-212, 229-230 |
| `_core_target` | (0,-1.9,0.5), hit_radius 2.6 | weak point | |
| `_beam_pivot` (under boss) | world, floor+0.55 | sweep beams | 469, 489 |

### Runtime motion
- Walk (`idle` and active only): `lift = max(0, sin(t*3 + offset)) * 0.25`, legs 0 and 3 together, 1 and 2 opposite. `upper.rot.z = lift*sx`, `knee.rot.z = -1.6*lift*sx`. The foot rises 0.69 m and tucks in 1.67 m sideways (calc). **There is no forward or back swing**, so it marches on the spot while sliding.
- Kneel: `upper.rot.z = 0.5 sx`, `knee.rot.z = 0.3 sx`, height lerp rate 3.0. Feet slide out from x 8.2 to 11.9 and **hang 0.9 m above the floor** (calc). The core ends at world y 0.70, half buried in the floor.
- Hull bob ±0.08 `sin(t*2)`. Turn rate 0.9 (P3 1.3). Paces an arc ±1.4 rad.
- Stomp: hull +1.6 m sine hop over 0.7 s, legs carried with it, so the whole machine hops.
- Death: hull y 1.6 bounce 1.4 s, rot (0.12, 0, 0.18), upper to 0.9, knee to 0.6. Because legs hang from the hull, the feet finish **2.9 to 7.8 m in the air** (calc). An authored "settled to sleep" pose is needed for `_fall` and `rest_wrecked`.

### Gameplay points
Ports at 4.9 m height, `hack_time()` 1.3 s (Pip's upgrade shortens it), hack point = port origin; Pip hovers 1.3 m above it. One port open lasts 16 / 13 / 10 s. Both open: exposed 8.0 s. Keep the ports outside the firewall (dome x half-axis 6.4) and visible from the side.
Marker: first closed port, or core when exposed.

### Attacks
| Attack | Tell | Timing | Hit |
|---|---|---|---|
| `strike` | none on the body | 5 / 7 / 9 missiles, first 0.15 s, every 0.20 s; each 0.55 s up (12 m) and 0.55 s down; red circle r 2.6 on launch; state 2.4 s | 2.8 m, 15 |
| `stomp` | alarm and hop | ring at 0.70 s, 13 m/s (P3 15); P3 second ring at 1.60 s **with no second hop**; state 2.2 / 3.0 s | within 0.7 m of ring and below 0.35 m, 16 |
| `sweep` | dim beam 0.9 s | live 0.9-4.4 s, a turn per 3.4 s (P3 2.9 s, two beams) | below 0.6 m, within 0.8 m, 18 |
Idle gap 2.6 / 2.1 / 1.6. Patterns: P1 St Sp St Sp; P2 St Sw Sp St Sw; P3 Sw Sp St Sp Sw St.
Shockwave ring is drawn only 0.07 m tall (torus tube 0.035, y scale 1): too thin for something Jax must jump. Missiles are not turned to face their path.

### Recommendation
**Rigid parts** with the existing hip/upper/knee chain, driven by foot-planting code instead of the present angles. Objects: `Rec_hull, Rec_head, Rec_eye, Rec_eyelid, Rec_pod, Rec_pod_lids, Rec_hip, Rec_upper, Rec_shin, Rec_foot, Rec_core, Rec_core_cage, Rec_port_housing, Rec_port_ring, Rec_port_lamp, Rec_missile, Rec_beam_emitter`. If angles are kept, model the leg so the rest pose has the foot sole at world y 0 (`foot pivot` at knee-local (1.2sx,-7.4,0) is 0.30 m up).
Extra motion: head tracks Jax slowly (yaw ±0.6), eye bar narrows before each attack and blinks when speaking; pod lids flip open one at a time as each missile leaves; paper slips spit out with each strike; stamp-foot slam with squash; port iris opens; kneel with a bow of the head; second hop for the phase 3 double ring; at death the eye dims over 1.4 s, not instantly.

### Design brief
A filing cabinet that learned to walk. Tall stacked drawers with gold label holders form the body, a modest rounded clerk's head with a single wide red reading-lamp eye and a green-visor brow, and long careful legs ending in **round rubber-stamp feet** (they leave a faint "SEIZED" print). Missiles are rolled documents with wax-seal tips. The firewall reads as orange security glass with scrolling small print. Ports are two brass letterboxes on stalks. Polite, slightly stooped posture: head low, always looking at Jax. Keep: wide stance, bright core slung underneath, two obvious things sticking out of the flanks.

---

## 4. THE THUNDERHEAD (Episode 11, Vesper)

**Role and personality.** Gale Syndicate. Captain Maren Vex's hover-disc storm engine: stolen, stylish, bored contempt. HP 4000.
**Look now.** Grey saucer with red bands, a blue core ball on top, blue canopy at the front, four coil towers, a black turbine below.
Colours: hull (0.3,0.3,0.33) r0.45 m0.65; Syndicate red (0.55,0.12,0.14); brass (0.78,0.6,0.3) m0.75; dark; canopy (0.5,0.75,0.9,0.55); coil balls (0.6,0.85,1.0) e3; under glow (0.5,0.8,1.0,0.8); core (0.55,0.85,1.0) e2.5; dead parts (0.2,0.22,0.25); gale cone (0.8,0.9,1.0, 0.10 aiming, 0.35 blowing).

**Arena.** centre `_fe()`, radius 30, floor 0.0. Four eye vents 19 m out, radius 3.4, height 22 (`vesper.gd:527-534`).
**Size.** Origin is the **hull centre in the air**, 12 m above floor (±0.6). Diameter 13.4 at the rim, about 14.4 over the coils. Vertical -3.0 (blade tips) to +3.55 (coil balls).
**Collision.** `_body` layer 8, cylinder r 6.4, h 3.4, centre y -0.7 (so -2.4 to +1.0). Coils, canopy and most of the core stand above it with no collider: shots pass through them and land on the cylinder top. A nearly level shot through the core (above hull y +1.0) meets no collider at all and misses, so consider adding a small core collider.

### Node tree (under `_hull` unless stated)
| Variable | Pivot | Contents | Touched at |
|---|---|---|---|
| `_rig` (under boss) | (0,12,-10) from centre at spawn | | position 192, yaw 194, death 383, 409 |
| `_hull` (under `_rig`) | (0,0,0) | saucer, red torus 6.2-6.7, brass torus 2.2-2.9 at y 0.85, 8 red ribs, canopy r 1.6 at (0,1,4.2), red chair | rot.z 195, 385, 410; rot.y 384 |
| `arm` k 0..3 (local) | (cos a*6.4, 0.2, sin a*6.4), a = 45+90k degrees | outrigger, coil column 3.0 tall, 3 rings | static |
| `_coils[0..3]` **[own mesh]** | arm-local (0,2.9,0) r 0.45 | glow balls | scale 180, material 400 |
| `_rotor` | (0,-2.2,0) | 6 full-width blades 7.0 long | rot.y +9 rad/s, 177; stops at death |
| `_core` **[own mesh]** | (0,1.3,0) r 1.5 | storm core | material 397 |
| `_core_light` | (0,3.0,0) e2 range 16 | | 398 |
| `_core_target` | (0,1.3,0), hit_radius 2.4 | weak point | |
| `_cone_pivot` (under boss) | world, hull centre -0.5 | gale cone | visible 294, 305 |
| `_cone` | (0,0,20) rot x 90 | open end r 16 at 40 m | material 295, 300 |

**The rule that matters:** damage depends only on `player.y > hull.y - 0.5` (`player_above()`, line 150). There is no real well today, only a ring with a ball in it. The new model should show a proper recessed bowl that is open to the sky and hides the core from below. It must stay wide open to steep and shallow views, because Jax shoots from level height upward.

### Runtime motion
Orbits the centre at radius 10, speed 0.16 / 0.22 / 0.30 rad/s (stops during `gust`), follow rate 0.8, turn rate 1.2, bob ±0.6 `sin(t*1.3)`, roll ±0.04 `sin(t*0.9)`. This runs even before the fight starts. Coils pulse ±15 % at 6 rad/s.
Death: falls to floor+1.4 in 2.0 s, spins 1.5 turns, roll 0.22; lower hull ends about 0.75 m under the floor at centre and the turbine lower still (calc). `defeated` 1.2 s later. `rest_wrecked()` at centre + (4,1.4,-6).

### Attacks
| Attack | Tell | Timing | Hit |
|---|---|---|---|
| `bolts` | 0.15 s flash on coil `i % 4`; ring marker r 2.6 that shrinks to 40 % | 4 / 6 / 8 strikes, first at 0.10 s, every 0.22 s, each lands **1.10 s** after its marker (`Stormfront.lightning`, stormfront.gd:354); state 2.2 s | 14; markers appear in mid-air if Jax is airborne |
| `gust` | pale cone, alarm, 1.2 s; aim is locked at the start | blows 1.2-1.7 s, hidden 1.8 s; P3 does it twice | 12 and an 18 m/s shove; reach 42 m, radius 1.5 + 0.38 x distance |
| `choke` (P2 on) | red ring on the vent | 1.0 s; vent off 6 s (P3 7 s) | removes one updraft |
Idle gap 2.8 / 2.2 / 1.7. Patterns: P1 B G B G; P2 B C G B G; P3 G B C G B.

### Defects
1. `_update_gust` (299) runs its one-off block on **every frame** in the 0.05 s window 1.20-1.25: about 3 stacked "boost" sounds at 60 fps, more at higher rates, and possibly none on a very slow frame. Needs a flag. Matters for the sound pass.
2. Lightning drops from the sky; nothing links the coil that flashed to the strike.
3. No pilot. The story has Vex climbing out (`vesper.gd:1322`), yet the canopy holds only a chair. There is no Vex NPC anywhere in the code.

### Recommendation
**Rigid parts.** Objects: `Thun_hull, Thun_well, Thun_core, Thun_canopy, Thun_vex, Thun_arm, Thun_coil_rings, Thun_coil_ball, Thun_rotor, Thun_under_glow, Thun_shutter` (6-8 petals, optional), `Thun_exhaust, Thun_flag`.
Extra motion: arcs crawl between coils and jump up from the flashing coil; coil rings spin faster as `bolts` winds up; for `gust` the hull tips its nose toward Jax and the under turbine spins up; `choke` fires a red beam down to the vent; storm core swirls; outriggers flex on turns; loose sheet metal flaps; from phase 2 one coil sparks, in phase 3 smoke trails. Turbine blades should be hub-mounted, not full-length crossed planks.

### Design brief
A pirate's weather machine: a stolen Board armour disc, its old gold stripe half painted over in Syndicate red, with four mismatched brass lightning towers like ship's masts, rigging cables between them, a patched canvas pennant and a jaunty glass cockpit bubble on the leading edge with Vex slouched in a red chair. The belly is honest riveted plate with a big turbine, clearly "no use shooting here". The top is a bright blue whirlpool in a brass bowl, clearly "shoot here". Keep: disc plus four vertical coils, unmistakable from below and from above.

---

## 5. COMMANDER SILAS KORR (boss in Episode 2, Halcyon; ally afterwards)

**Role and personality.** Krell Consolidated's head of asset security. Dry, professional, tired; becomes an ally. HP 1500. The same man must work as boss and as NPC.
**Look now.** Primitive `Humanoid` at scale 1.32, charcoal suit, gold plates, grey hair, stubble, scar, back rig with two jets, heavy rifle.
Colours: skin (0.72,0.55,0.45), hair (0.6,0.6,0.62), top (0.16,0.17,0.2), top2 (0.08,0.08,0.1), pants (0.14,0.15,0.18), boots and gloves (0.1,0.1,0.12), plate (0.85,0.6,0.12), scar (0.55,0.3,0.28), rig (0.25,0.26,0.3) with strip (1.0,0.5,0.15), flames (1.0,0.55,0.2) e6, rifle (0.18,0.18,0.2) with strip (1.0,0.45,0.15).
**NPC version**: scale **1.2**, plate (0.95,0.72,0.15), no scar, no rig, no gun. `_korr_style()` is copied in embrys:677, kaldra:642, meridian:583, seren:830, haven:608, vesper:571, oriel:714, and inline in tessaly:721.

**Size.** Origin at the feet; the `Korr` body itself does not yaw, **`_model.rotation.y` does** (194). About 2.76 m tall, 1.15 m wide at the shoulders.
**Collision.** CharacterBody3D layer 4 mask 1, capsule r 0.6, h 2.5, centre y 1.25. `hit_radius` 0.9. Groups `boss`, `damageable`. He is his own target, no CoreTarget.
**Arena.** `reactor["arena"]`, radius 18; he closes in beyond 14 m (5 m/s), backs off inside 7 m (4.5 m/s) and circles in between (4 m/s).

### Node tree
| Variable | Parent, pivot (in unscaled Humanoid metres) | Use |
|---|---|---|
| `_model` (Humanoid) | Korr | `aiming, aim_pitch, speed, grounded, attack(0), hurt()` drive him |
| `_model.hips` | (0,0.95,0) | tween y 0.6 at defeat 340; set 0.95 at 348 |
| `_model.torso` | hips (0,0.05,0) | rot.x 0.35 stunned 130; 0.5 defeated 341; 0 at 349 |
| `_model.head` | torso (0,0.74,0) | scar at (0.07,0.2,0.15) |
| `_model.hand_r` | +X hand | holds `_gun` at rot x -90 degrees |
| `_rig` | torso (0,0.42,-0.24), 0.5x0.5x0.22 | jet pack |
| `_jets[0,1]` **[own mesh]** | in jet cylinders at rig (±0.2,-0.25,-0.06), flame (0,-0.4,0) | **visible** toggled 282 |
| `_gun/Muzzle` | gun-local (0,0.05,0.85) | **`get_node("Muzzle")`** at 221, 232, 237; barrel along +Z |
| `_barrier` | Korr (0,1.5,0), r 2.0 scale (1,1.15,1) | `shield.gdshader`, colour (1.0,0.55,0.2); visible 89, 295, 319, 332 |

### Behaviour and timing
| Action | Timing | Notes |
|---|---|---|
| burst | first shot 0.30 s after choosing, then every 0.11 s (P3 0.09); 5 shots, 7 from P2 | 8 damage, speed 36; keeps firing while moving |
| grenades | instant throw of 3 (P1) or 5; flight 1.10 s + 0.15 each; red circles r 3.0 | arm swing `attack(0)` 0.3 s; grenades leave from 2.6 m up, not the hand |
| charged (P2 on) | muzzle flash 0.5 s, shot at 0.55 s | plasma 22, blast 2.8 m |
| dash | 0.45 s arc, 3 m high, jets on, landing ring r 3.5 | always chosen if Jax is within 4 m |
| next attack | after a 0.5 s wind-up state, wait 1.6-2.4 s (P3 1.0-1.6) | |
| barrier (P3) | 120 points, bullets x0.08, wrench x3 | breaks into 3.5 s stun, damage x1.5 |
| 60 % / 30 % | two hornet drones each time | |

### Defects (by reading)
1. **The stun slump never shows.** KO:130 sets `torso.rotation.x = 0.35` in `_physics_process`, then `Humanoid._process` (211-216) overwrites it every frame.
2. **The defeat kneel lasts 0.4 s, then he pops back upright** for the same reason (tween 340-341, then `humanoid.gd:197, 211` take over). He then stands through the "Not bad, courier" talk. His legs also cannot bend, so lowering the hips pushes the feet into the floor.
3. Barrier sphere bottom is 0.8 m under the floor.

### Recommendation
**Skinned skeleton with clips**, on the HeroRig pattern: one human body that keeps Jax's **bone names** (spine, chest, neck, head, upper_arm, forearm, hand, thigh and so on, no crest) so the shared masks still work (`hero_rig.gd:11-12`), and `hips, torso, head, arm_*, leg_*, hand_*` exposed through bone attachments so KO keeps working. Note that writing to an attachment's rotation will **not** bend the body, so KO lines 130, 340-341 and 348-349 must become state calls (`stagger()`, `kneel()`, `stand()`).
Clips: idle_ready, strafe_l, strafe_r, run_fwd, run_back, aim, burst_recoil (additive), grenade_throw (release about 0.12 s), charge_shot (0.55 s), dash_launch, dash_air, dash_land, barrier_raise, stagger_in, stagger_loop (3.5 s), hurt, kneel_in, kneel_loop, jet_escape, plus idle and talk for the NPC.
Optional parts as separate objects: `Korr_body, Korr_head, Korr_coat, Korr_pauldrons, Korr_scar, Korr_jetrig, Korr_flame_l, Korr_flame_r, Korr_rifle`. NPC levels hide the rig, flames and rifle.
Secondary motion: short coat tail and dog tags on springs, jet nozzles that swivel to the dash direction, visor or eyebrow for expression.

### Design brief
A broad, square-jawed, silver-haired security chief in his fifties with a boxer's nose, small scar and permanent five-o'clock shadow. Fitted charcoal armour like an expensive work suit, chunky gold shoulder plates with worn paint, a stubby twin-nozzle jet rig, and a heavy boxy rifle with an orange status bar. Exaggerated proportions to match Jax: big chest and hands, short legs, tiny disapproving eyebrows. As an ally he keeps the plates but the Krell badge has been scraped off. Keep: big gold shoulders over a dark body, orange jets.

---

## 6. ShieldGenerator (`generator.gd`)

Used 27 times. Any weapon breaks it. `label_text` decides the fiction:

| Level | Label | HP | Lines |
|---|---|---|---|
| Halcyon | BARRIER NODE | 160 | halcyon.gd:297 |
| Solenne | SIGNAL JAMMER | 160 | solenne.gd:504 |
| Oriel | STARGLASS CONDUIT | 260 | oriel.gd:629 |
| Kaldra | LANE HARVESTER | 300 | kaldra.gd:566 |
| Meridian | SURVEY BEACON | 300 | meridian.gd:499 |
| Seren | HARVEST PYLON | 320 | seren.gd:660 |
| Haven | SEIZURE LOCK | 300 | haven.gd:509 |
| Vesper | STORM TAP 260, MOORING CLAMP 280 (Syndicate, not Krell) | | vesper.gd:445, 495 |

**Size.** Origin at the base. 2.0 wide, about 3.1 tall. Collider: cylinder r 0.9, h 3.0, centre 1.5 (layer 8). No `hit_radius` property (others default to 0.6). Seeker aim point y 2.2, spark point y 2.4.
**Colours.** frame (0.18,0.19,0.22); paint (0.95,0.72,0.15); core (0.4,0.85,1.0) e4; ring (1.0,0.6,0.2) e2.5.
**Contract.** `_core` **[own mesh]** at (0,2.4,0): scale 1 ± 0.08 at 6 rad/s (45). `_ring` **[own mesh]** at (0,2.4,0), rest rotation zero, flat: code sets `rotation.x = 1.7t`, `rotation.z = 1.1t` (43-44), so it must be centred on its own origin. `_light` (0,2.6,0). When broken: `_core`, `_ring`, `_light` and every direct child `Label3D` are hidden (59-69). `max_hp`, `hp`, `label_text` are set **before** `add_child`.
**Gap.** The casing stays pristine after it explodes. Give the model `Gen_casing` and `Gen_casing_broken` and swap them in `set_broken`, which also runs on load.
**Recommendation.** Rigid. One base glb plus small toppers per level (dish, starglass tube, drill, survey tripod, padlock, storm rod, mooring bollard) and a red Syndicate paint set. Add hit shake, a crack stage at half health, and a flicker before it goes.
**Brief.** A squat gold hydrant-shaped power node held by four dark claws gripping a crackling blue orb with a tumbling orange gyroscope ring. Must read at 40 m as "blue ball on a gold post: shoot it".

---

## 7. ChargeNode (`charge_node.gd`): five machines in one class

`StaticBody3D`, layer 8, group `damageable`, origin at the base on the ground. `style` must be set before `add_child`. Signal `charged`. Public: `lit, cool, cool_needed, accepting, hit_radius, set_lit()`. `_glow_parts` is an ordered array: **index 0 and 1 have meaning**. Every glow part is **[own mesh]**.

| Style | Level, count | Wakes to | Size (W x H) | Collider | hit_radius | Label y |
|---|---|---|---|---|---|---|
| valve | Tessaly 3 | `arc` | 2.6 x 3.1, pipe 4.0 long in z | box 2.4x3.2x2.0 at y 1.6 | 1.3 | 3.8 |
| well | Tessaly 3 | `arc` | 3.6 x 4.0, beam to y 18 | box 1.4x4.4x1.4 at y 2.2 | 1.2 | none |
| vent | Embrys 3 | 9 `frost` hits | 4.8 x 2.35 | cyl r 1.6 h 2.4 | 1.6 | 4.6 |
| prism | Oriel 3 | `prism_full` | 4.4 x 7.9, beam y 8-68 | cyl r 1.0 h 7.8 | 1.2 | 9.2 |
| grav | Kaldra 3 | `grav` pulse | 5.8 x 3.6 | cyl r 2.2 h 3.0 | 1.8 | 6.6 |

### 7a Geothermal valve
Pipe (0.45,0.32,0.25), dark (0.18,0.19,0.22), wheel red (0.85,0.3,0.2), ice (0.7,0.88,1.0,0.55). Front is +Z (level turns it to face the station).
- Node **named "Wheel"** (`get_node("Wheel")`, 202), a direct child, at (0,1.5,0.55), rest rotation (90,0,0).
- `_glow_parts[0]` lamp at (0,2.95,0): red (1.0,0.3,0.2) to green (0.3,1.0,0.5).
- `_ice` Node3D: visible until lit. `_steam` particles at (0,2.9,0): on when lit. `_light` (0,3.2,0).
- **Bug:** line 203 adds to `rotation.y`. With the 90 degree x tilt that turns the wheel about the vertical like a revolving door, not on its axle (checked by calculation), and the spokes are separate and do not move. Fix: model `Valve_handwheel` with its axle along local Z and **zero rest rotation**, spokes included, keep the node name `Wheel`, and change the line to `rotation.z += delta * 2.0`.
- Brief: a frozen brass-and-iron geyser tap with a big friendly red handwheel, frost-crusted; on thaw the ice should shatter (3-5 loose chunks) instead of vanishing.

### 7b Resonance well (Veil-builders)
Stone (0.32,0.34,0.42), trim (0.75,0.68,0.45), dull crystal (0.55,0.62,0.8,0.8), lit (0.55,0.9,1.0,0.9) e3, beam (0.6,0.85,1.0,0.5).
`_glow_parts` = tall crystal (centre y 2.4, h 3.2), base crystal. `_beam` centre y 11, h 14, hidden until lit, x/z pulse ±15 %. `_light` energy 0.6 to 3.0.
Brief: an octagonal dais with a slim floating crystal spire that lifts 0.3 m and hums when lit.

### 7c Magma vent (goes the other way: hot to cold)
Rock (0.16,0.13,0.13); hot (1.0,0.45,0.1) e3.5; cooled glow parts (0.22,0.2,0.2); crust (0.3,0.33,0.38); ice (0.7,0.88,1.0,0.7).
`_glow_parts` = pool (0,2.25,0) and 5 cracks. `_crust` hidden until lit. `_fire` particles at (0,2.4,0); each hit slows them (`speed_scale` 1.0 to 0.4) and dims `_light` 2.5 to 0.3. Level hides a `channel` lava strip on cooling (`embrys.gd:917, 1301`).
Nine hits take about 1.2 s at the Frost Lance's 0.15 s fire rate, so a gradual look is worth it: frost creeping up the cone with `cool / cool_needed`.

### 7d Light beacon (Keepers)
Coral (0.93,0.9,0.84), gold (0.88,0.7,0.3), dull crystal (0.55,0.5,0.62,0.85), lit (1.0,0.85,0.97,0.9) e3.5, beam (1.0,0.85,0.95,0.45).
`_glow_parts[0]` crystal at (0,7.0,0) spins `rotation.y` 0.15 or 1.6 rad/s; `[1]` lower crystal at (0,5.85,0), rest x 180 degrees, copies the same yaw (206-207). **Both must keep those indexes and turn on Y.** `_beam` centre y 38, h 60.

### 7e Gravity anchor (Kaldra)
Bronze (0.55,0.4,0.25), stone (0.3,0.27,0.28), dull rune (0.3,0.25,0.35), lit rune (0.75,0.55,1.0,0.95), beam (0.72,0.55,1.0,0.45).
`_block` rest (0,1.4,0), rotation (12,30,8) degrees. Unlit: y 1.4 ± 0.03. Lit: y eases to 4.2 ± 0.25, yaw +0.8 rad/s, x tilt eases to 0 (z tilt stays 8 degrees). `_glow_parts` = two rune bands, children of `_block`. Block is 1.8 m cubed; four posts at radius 2.0 lean outward. Keep a clear shaft 2.6 m wide up to y 5.7.

**Recommendation for all five:** rigid parts, one glb each. Add a "half awake" reaction to wrong weapons (today only 4 sparks) and one satisfying wake animation of 0.6-1.0 s.

---

## 8. ChimeLock, the waystone (`chime_lock.gd`), 3 on Meridian

Builder obelisk with three hanging chimes. Origin at the base. Obelisk 1.4 x 1.4, 6.6 tall; base r 2.0; posts at radius 3.4 (angles 30, 150, 270 degrees). Label y 8.0, level marker y 8.0.
Colours: basalt (0.18,0.16,0.22), brass (0.82,0.6,0.3), dull glyph (0.3,0.28,0.36), lit glyph (1.0,0.8,0.45); chime idle (0.6,0.5,1.0,0.9) e1.6, struck (0.75,1.0,0.9,0.95) e3.5, lit (1.0,0.85,0.5,0.95) e3; beam (1.0,0.85,0.5,0.5).
**Collision.** Obelisk box 1.4x6.0x1.4 on layer 1, group **`disc_pass`** (the disc must be able to skip it). Chime boxes 0.7x1.3x0.7 on layer 8, children of each `Chime`. Posts have none.
**Contract.** `_chimes[i]` (class Chime, `hit_radius` 0.8) at radius 2.6, y 2.6; `chime.crystal` **[own mesh]**, recoloured **every frame** while unlit (89); `_glyphs[0..3]` **[own mesh]** on each face, y 3.0; `_beam` centre y 36, h 60; `_light` y 4.0.
Motion: chime `rotation.z` = ±0.06 sway plus a 0.3 rad ring at 24 rad/s that dies over 1.0 s after a strike (86). All three within 2.5 s.
**Defects.** (1) The chime's origin is its middle, so it rocks about its centre instead of hanging. Keep the origin (it is the aim point and collider centre) but put the crystal on an inner node at y +0.62 and swing that. (2) The hook arm (line 50) is laid **sideways**, across the line from post to chime, and touches neither: model a proper curved hook reaching inward 0.8 m from the post top at y 3.35.
**Recommendation.** Rigid: `Way_obelisk, Way_glyph, Way_post, Way_chime_crystal, Way_chime_cap`. Chimes should have three slightly different lengths to match their three pitches (1.20, 1.45, 1.70).
**Brief.** A twilight-coloured road shrine: tapering basalt stele with inlaid brass constellation lines and a hooded cap, three starglass wind-chimes on shepherd's-crook posts, small pilgrim ribbons.

---

## 9. CrystalTarget and its pylon (Episode 1), 3

`crystal_target.gd`, built by `structures.gd:486 pylon()` at (0,7.3,0) on a stone obelisk (base 3.0, collider 1.6x6.5x1.6). Wakes to `bolt` only. Collider sphere r 0.9 at the origin.
Colours: dull (0.45,0.35,0.6) e0.6, lit (0.35,0.95,1.0) e3.5; the light matches.
**Contract.** `_mesh` base y 0.6, spins 0.4 or 1.5 rad/s, bobs ±0.12. **`_mesh.get_child(0)` must be a mesh with `material_override`** (line 42). If the crystal becomes one mesh, delete that line. Real size: double pyramid 0.9 x 2.4 x 0.9, centred on the origin.
**Bug.** On reload `jungle.gd:386` sets `c.lit = true` without `set_lit()`, after the crystal has already built, so solved crystals still look dull. Use `c.set_lit(...)`.
Brief: a rough violet geode heart in three claws; on waking the shell splits along glowing seams and floats apart a little.

## 10. RangeTarget (Kito's range), 3
Post 0.15x1.6x0.15 (0.32,0.22,0.14); `_board` pivot at (0,1.0,0), rings centred at board y 0.6, facing ±Z, radius 0.6 / 0.46 / 0.32 / 0.18 in white (0.95,0.95,0.9) and red (0.9,0.25,0.2). Collider box 1.3x1.3x0.3 at y 1.6, layer 8; it stays upright and still stops shots after the target falls.
Motion: `_board.rotation_degrees.x` 0 to **-85** in 0.35 s with a bounce, falling away toward -Z (Jax stands on the +Z side). The post stays up. `down` is set before `add_child`.
Brief: hand-painted plank target with a cartoon Krell trooper face and a visible iron hinge at y 1.0; arrows' scars and a "HIT!" flag that pops up behind.

---

## 11. TetherAnchor (`tether_anchor.gd`), 29 on Seren (19 stem, 10 hanging)

Origin **is the latch point** in mid-air (3.3 m above ground for stems). No collision at all.
Colours: stone (0.9,0.88,0.82), gold (0.9,0.72,0.38), ring (0.4,1.0,0.85) e2.2, targeted (1.0,0.95,0.6) e4, core (0.7,1.0,0.9) e3.
**Contract.** `_face` pivot at the origin, yaws to face Jax every frame. `_ring` **[own mesh]** under it, torus 0.52-0.68, rest x 90 degrees; targeted: scale pulses ±12 % and colour changes. `_core` r 0.16. Stem version: stone runs from y -3.25 up to the origin itself today, through the ring; stop the new stem at about y -0.7. Hang version: petals and boss between y +0.6 and +1.65.
**Clearance.** Jax hangs with his feet 1.75 m below the origin (player.gd:1141), so his head is at the ring. **Nothing solid below y +0.55 on hang anchors.**
**Defects.** Ring goes white after its first targeting (0.3). Line 55 adds to `rotation.z` while the ring is tilted 90 degrees on x, which spins it like a coin about the vertical (calculated), so it goes edge-on to Jax twice a turn and is a poor target. Model the ring facing +Z with zero rest rotation, then `rotation.z` spins it in its own plane as intended.
Each anchor owns an OmniLight (29 in the level): consider dropping it for glow.
Brief: a pale porcelain flower on a curved stem holding a ring of living light; hanging ones are an upside-down five-petal crown. Petals open when targeted.

## 12. Updraft vent (`updraft.gd`), 12 on Vesper
1 mast vent (r 2.8), 7 mesa vents (r 3.2), 4 Eye vents (r 3.4, h 22). `radius` and `height` are set before `add_child`; heights vary, so **the column must be scaled or generated in code**; only the vent base is a model. No collision. The player reads `active, radius, height, global_position` (player.gd:181-195).
Colours: rock (0.32,0.27,0.26), pit (0.08,0.08,0.1), grate (0.5,0.52,0.55), tint (0.55,0.9,1.0); switched-off ring (0.25,0.3,0.32).
**Contract.** `_base` ring **[own mesh]** at y 0.45; `_column` r to 0.85r; `_rings` x5 climb 6 m/s and shrink 15 %; `_streaks` x8 climb 11 m/s and spiral 1.4 rad/s at 0.6 r. `set_active(false)` hides the column, rings and streaks and greys the base; the Thunderhead does this.
**Defects.** Base ring is white from the start (0.3). Grate bars are 1.4 r long, so they do not span the 2 r pit.
Recommendation: model the vent mouth at r = 1 in x and z and scale by `radius`; keep the rim under y 0.5 so Jax can walk in. Replace the flat column with a soft scrolling shader (edge fade at top and bottom), leaves and dust carried upward, a hatch or iris that slams shut when choked.

---

## 13. GravWell and Orb (`grav_well.gd`)
Player effect, no solid model. **Orb**: spheres r 0.32 (0.72,0.55,1.0) and r 0.18 white, light. **Well**: life 2.2 s + 0.35 per upgrade rank, radius 6.0 + 0.6 per rank, lifts enemies, ticks every 0.5 s, then pulses.
**Contract.** `_core` r 0.9 (0.25,0.1,0.45), scale 1 to 1.6 with ±12 % at 18 rad/s; `_rings[0]` **must be the outer shell** (scale 1 to 0.65), `_rings[1..3]` spin about their own Y at 4.5, 6.0, 7.5 rad/s plus X at 1.3; on collapse the whole node scales to 0.05 in 0.18 s. `progress()` feeds the HUD.
Recommendation: shader work: dark centre with a bright rim, infalling streaks, screen distortion, dust and pebbles pulled in; a 0.15 s inward snap before the pulse. The tilted rings can stay as thin meshes.

## 14. RicochetDisc (`ricochet_disc.gd`) and its launcher
Flying disc: `_spin` node, blade r 0.42 x 0.06 (0.55,0.95,0.85,0.9) e2.4, brass rim 0.38-0.48 (0.82,0.6,0.3), three fins at r 0.5 (0.9,0.88,0.82), light (0.5,1.0,0.85). Lies flat in the world XZ plane, spins `rotation.y` 28 rad/s, never banks. Speed 34 out, 42 back; max hits 3 + rank; bounces off a wall once; chain range 16.
The held weapon (`gear.gd:163`) has nodes **named `Blade`** (hidden while thrown, `rotation.x` 4 rad/s, r 0.17) and **`Muzzle`**. The thrown disc is 2.5 times bigger than the held one.
Recommendation: one shared model `Disc_blade`, scaled for both. Bank the disc toward its velocity, replace the row of flash spheres (every 0.04 s) with a ribbon trail, and add a short hit-stop on strikes. Brief: a starglass throwing ring with a brass Wayfarer sun inlay and three hooked fins, readable as a spinning teal circle.

---

## 15. Outside uses, by file
- `meridian.gd`: waystones 410-420, 826, 945; beacons 499-508, 829, 949; Executor spawn 728-740, markers 956-961, start 1313, phases 1317, reinforcements 1325, defeat and `eject()` 1337-1355, restart 1430-1439.
- `seren.gd`: pylons 660-669, 1074, 1211 (each also has a static `Tank%d` mesh); anchors 764-807; Liquidator 964-976, 1218-1223, 1568, 1580, 1592-1610, 1699-1708. `Clamp` (10-37) uses the same tether interface as `Plate`.
- `haven.gd`: locks 509-531, 867, 989; Receiver 759-771, 996-1001, 1354, 1366, 1378, 1622-1631. The script mentions a lantern hung on the Receiver's head after the fight (1425): a nice prop for the wreck; not present in the code read.
- `vesper.gd`: vents 414-436; taps 445-462 (meta `cable`); clamps 495-510; Eye vents 527-534; Thunderhead 682-695, 947, 1287, 1299, 1311, 1492-1503.
- `halcyon.gd`: generators 296-302, 516, 671, 964; Korr 408-416, 1020-1067, 1340-1347. The level tracks Korr's node as a marker, so keep his origin at the feet.
- `tessaly.gd` 476-492, 645-656, 904-906; `embrys.gd` 478-494, 914-918, 1299; `kaldra.gd` 443-453, 566-575, 891-894; `oriel.gd` 509-519, 626-638, 984; `solenne.gd` 500-516, 908; `jungle.gd` 353-388, 657-669, 936; `structures.gd` 485-499.
- Music ids: `executor, liquidator, receiver, thunderhead`; Korr uses `battle`.

## 16. Sound hooks now in use (for the sound pass)
All from the shared synth set with pitch changes: walkers use `engine` (activate), `alarm` (every tell), `shield`, `explode`, `blaster`, `clang`, `boost`, `crystal`, `hit`. No boss has footsteps, servo, hover loop, engine loop or charge-up sound. `Sfx.play_at` is silent beyond 60 m from the camera and drops 0.35 dB per metre. Most wanted: footfalls (EX, RC), a hover drone with pitch by height (LQ, TH), cannon spin-up, plate wrench-off, port unlock ladder (1 of 2, 2 of 2), core-exposed swell, wreck settling.

## 17. Suggested order of work
1. Code fixes that improve looks at once, before any model: `null` materials (0.3), ram lane width, Crane left in the wrecks, gust one-shot, valve wheel and tether ring spin axis, crystal reload state, Korr stun and kneel, arc bolt target.
2. ShieldGenerator (27 placements), TetherAnchor (29), ChargeNode set (15).
3. Receiver and Executor with a shared foot-planting helper.
4. Liquidator and Thunderhead (belly first, then top).
5. Korr, alongside the shared human skeleton used for the other people.
