# Levels 5 to 8: Embrys, Oriel, Kaldra, Meridian - world building report

Everything below was read from source. Paths are relative to /home/user/JaxAndPipAdventures. Godot was not run. I also looked at screenshots that already existed in /tmp/claude-0/s/798204228421/scratchpad/shots (e*, o*, k*, m*), and I say so where they confirm something. Counts marked ~ are estimates from a small script that repeats the placement rules without the noise-based height limits; all other counts are exact.

Axes: Godot Y up. North = -Z, south = +Z, east = +X. Level X and Z both run -200..200. `Vector2(x, z)` everywhere in the layout files. A yaw `atan2(-dx, -dz)` turns a building's local +Z (its front) to the square. Blender models facing -Y arrive in Godot facing +Z, so a building modelled with its door on Blender -Y matches the helpers exactly.

`Build.cyl(parent, radius, height, material, pos, rot, top, sides)`: `radius` is the BOTTOM radius, `top` the top radius (build.gd:63-70). Two helpers get this backwards (see 0.3).

---

## 0. Read this first: things that affect all four levels

### 0.1 Story bug: shared flag names (fix before or with the art pass)
Flags in `Game.flags` last the whole game (only cleared by a new game, autoload/game.gd:143) and four level scripts reuse the same names:

| Flag | Set in | Effect on a normal playthrough |
|---|---|---|
| `beacon_%d` | tessaly.gd:1521 (4, side job), oriel.gd:1325 (3, main story), meridian.gd:1212 (3, main story) | **Meridian is blocked.** Oriel sets beacon_0..2. On arrival at Meridian `_restore_state` (meridian.gd:828-829) calls `beacons[i].set_broken(true)`, so all three survey beacons load already wrecked and cannot take damage. `toll_road` stage 0 needs 3 kills and only `_on_beacon_down` (meridian.gd:1211) counts them. Also: finishing Tessaly's "Eyes on the Storm" makes Oriel's light beacons load lit and the causeway already up. |
| `pylon_%d` | jungle.gd:937, seren.gd:1449 | Same pattern in Seren, `hostile_acquisition` stage 0 (count 3). Outside my topic; read seren.gd:1073 to confirm. |
| `yard_clear`, `yard_alarm` | kaldra.gd:1309/1323, seren.gd:1444/1479, haven.gd:1232/1261 | Clearing Kaldra's yard makes the Seren and Haven yard garrisons not spawn (seren.gd:943, haven.gd:738). |
| `dock_alarm` | oriel.gd:1375, vesper.gd:1157 | Vesper's dock alarm line and battle music never play. |

The test script sets up each level with fresh flags, which is why this was not caught. Cheapest fix: rename per level (`m_beacon_%d`, `o_beacon_%d` and so on), and for old saves treat them as set when the matching quest is past that stage. In Meridian the lines are 828, 1212, 1218; in Oriel 983, 1309, 1325, 1331.

### 0.2 `Build.glow` energy does nothing
`Build.glow` (build.gd:24-37) uses `SHADING_MODE_UNSHADED` plus emission. Godot 4.5.1 Forward+ writes `frag_color = vec4(albedo, alpha)` for unshaded materials and drops emission (I read this in the shader text inside the engine binary). So every "glowing" thing is a flat colour of at most 1.0. `glow_hdr_threshold` is 1.0 in Oriel, Kaldra and Meridian and 0.95 in Embrys, so lamps, crystals, runes, portals and eyes hardly bloom. The screenshots show it: flat cyan crystal cones, flat orange discs. Only the lava and slag shaders (which multiply ALBEDO by 1.5-1.6), the abyss shader (1.4) and lit highlights go over 1.
- Fix that works: per-pixel shading with black albedo, specular 0, roughness 1, emission = colour, `emission_energy_multiplier` = remapped energy.
- Warning: energies were chosen while they had no effect, from 0.25 to 6.0. Remap, for example `0.9 + (energy - 1) * 0.45`, clamped 0.6..3. Values below 1 are used on big sky objects and floor rings that would go dark: Embrys moon 0.4, Oriel planet 0.5 and ring 0.4, Oriel arena rings 0.25, Kaldra sky ring 0.35 and moon 0.5, Meridian moon 0.6. Give those their own unshaded, fog-free sky material.
- `Build.mat` / `Build.glow` return CACHED shared materials. Never change one in place: every other object with that colour changes too. (ascendant.gd already does this with its `glass` and `_barrier_mat`, just after line 72.)

### 0.3 Shapes that are upside down or hidden today (cheap, very visible)
1. **Meridian tents are upside-down cones.** twilight.gd:209 passes bottom 0.15, top `r`. All 7 tents look like funnels (screenshots m04, m05, m26).
2. **The Lantern tower gets wider upward.** twilight.gd:298: bottom 4.0, top 7.5, height 60. Its brass rings get smaller upward (inner 7.6 down to 4.6), so the lowest ring floats about 3.4 m off the shaft (m16, m23) and the top ones are buried inside it. Swap to bottom 7.5, top 4.0.
3. **Oriel's Sounding has no depth.** The open-sea box (oriel.gd:349, 1400 x 0.1 x 1400 m, opaque, top at y -0.25) also covers the whole play area. It hides the glowing abyss strip at y -42, the 8 rift lights at y -6 and all sand below y -0.25, so the "bottomless rift" is a flat blue sheet you fall through (o12). Replace with a frame that only starts outside +-200, or four strips.
4. **Meridian's sun disc is never seen.** meridian.gd:213: centre (40, 30, 720), radius 70. Its top is 6.4-8.9 degrees above the horizon; the south edge cliff is 8-26 degrees high from the places the player stands. The sky's own sun sits at 16 degrees, azimuth 8 degrees, so there are also two suns in two places.
5. **Edge cliffs close every horizon.** `pow(max(0, side - 160) / 40, 1.4) * 50` adds 19 m at 180, 36.6 m at 192, 50 m at 200, on all four sides of all four maps. The far mesas, stacks and volcanoes show only their tips or nothing. The invisible walls at +-192 already stop the player, so vista notches can be cut into this term without changing play.
6. **Sky objects fade into fog.** Fog hides 64-76% of anything 620-800 m away at current densities (moons, planet, sky ring, stars). Use `fog_disabled` as shaders/planet.gdshader already does; that shader is not used in these four levels. Also, the player camera's far plane is 900 m (player.gd:228) and these objects are fixed to the world, not the player: from the far side of the map the Oriel ring and some Meridian stars pass 900 m and can be cut off. A sky shader, or sky props parented to a node that follows the camera, solves both.

### 0.4 The ground (identical code in all four)
`_build_terrain()`: embrys.gd:133-207, oriel.gd:175-249, kaldra.gd:183-257, meridian.gd:133-207.

| Item | Value |
|---|---|
| Grid | RES 170 cells over 400 m = **2.353 m per cell**, 171 x 171 = 29,241 vertices, 57,800 triangles, one MeshInstance3D, one surface, no LOD, no chunks |
| Attributes | vertex, normal (central differences, one-sided at the edge), vertex colour, index. **No UV, no tangents** |
| Shader | shaders/ground.gdshader (21 lines): vertex colour x `(0.82 + n1*0.3)` x `(0.9 + n2*0.18)`; n1, n2 = noise at world.xz * 0.11 and * 0.47; ROUGHNESS 0.92, SPECULAR 0.2. No normal map |
| Noise texture | NoiseTexture2D 256 x 256, seamless, FastNoiseLite frequency 0.03, made fresh per level |
| Colour | `<Helper>.ground_color(x, z, h, path_distance)` per vertex; also reused by `map_color()` for the map screen |
| Collision | separate StaticBody3D, layer 1, `ConcavePolygonShape3D` from the same triangles |
| Bounds | 4 invisible box walls at +-192: 120 m tall at y 30 in Embrys/Oriel, 140 m tall at y 40 in Kaldra/Meridian |
| Build time in old logs | Embrys 1096 ms, Oriel 944-973, Kaldra 778-808, Meridian 754-775 |

For the texture pass:
- World XZ projection stretches badly on the Scarp (22 m drop in about 5 m), the Sounding walls, the Dusk Wall and edge cliffs (visible vertical streaks in o12, k08). Use triplanar or slope-based side projection there.
- Vertex colour carries paths, zones, river edge and beaches. Keep it as the tint and blend mask. A second mask (path, wet, scorched, rock) could go in CUSTOM0 or UV2.
- `height_at()` is the shared truth: `Terrain.height_override` feeds enemies (enemy.gd:296, 825, 846, 850), NPCs (npc.gd:59), Pip (pip.gd:197), pickups (pickup.gd:79) and bosses. Never displace the mesh without changing `height_at`, and keep in-shader displacement under about 5 cm.
- Props sit on the exact function, not on the 2.35 m mesh, so on steep ground they can sink or float a little. Model a 0.5-1 m skirt under rocks, trees and buildings.

### 0.5 Scatter and draw calls
`Glacier.multimesh` (glacier.gd:208) is used for rocks (all four) and Embrys's columns. Everything else is separate MeshInstance3D nodes, nearly all casting shadows. `Foliage.scatter` (foliage.gd:153, MultiMesh with colours, visibility range and the swaying foliage shader) exists but **none of these four levels use it**, nor shaders/foliage.gdshader, clouds.gdshader or planet.gdshader. foliage.gd meshes (canopy tree, palm, fern, bush, grass, glow flower, mushroom, rock) belong to Verdance/Haven/Seren.

Rough static MeshInstance3D totals without characters: Embrys ~700, Oriel ~1,550, Kaldra ~900, Meridian ~1,350. Biggest offenders:

| Item | Nodes | Do instead |
|---|---|---|
| Oriel `Tidelands.coral` | ~94 trees x 8-14 = ~1,030 | 4 coral models x MultiMesh |
| Meridian `Twilight.glowreed` | ~94 bundles x 6-12 = ~850 | 3 reed models x 2 colour sets, MultiMesh, sway |
| Kaldra `Foundry.tree` | ~56 x 4-6 = ~280 | 3 tree models, MultiMesh, sway |
| Meridian stars | 140 spheres | sky shader |
| Embrys crystal clusters | ~36 x 5 = ~180 | 3 cluster models, MultiMesh |
| Kaldra `Foundry.scrap` | ~48 heaps x 3-4 | 4 heap models, MultiMesh |

The four maps have no ground cover at all: no grass, pebbles, moss or debris. This is the main reason they look bare. Suggest 3,000-8,000 MultiMesh tufts or pebbles per level in 40-50 m chunks, shadows off, visibility end 45-60 m, skipping paths.

RNG order: each `_build_scenery` uses one seeded generator, with rocks drawn first. If a builder uses fewer or more random draws, everything after it moves. `_clear_ground` still protects gameplay spots, but some rock and column colliders would land elsewhere, so check trails after such a change. Give models their own rng.

### 0.6 Collision rules to respect
- Player: layer 2, mask 1|4 (player.gd:92-93), floor angle max 50 degrees. Camera SpringArm mask 1 with a 0.25 m probe (player.gd:218): any new layer-1 collider on thin props (lamps, reeds, branches, signs) makes the camera jump. Leave them without collision, as now.
- Weapon rays use 1|4|8. Interactive targets (ChargeNode, ShieldGenerator, chime hit boxes, boss bodies) are layer 8 only, so the player walks through them. Do not move them to layer 1.
- Shapes are simple boxes, cylinders and spheres. Keep them as authored and swap only visuals; do not generate trimesh collision from Blender models.

### 0.7 Helpers borrowed by other levels
Changing these visuals changes other planets too (good for consistency, but check scale and origin).

| Helper | Also used by |
|---|---|
| `Structures.ship` (structures.gd:18-87) | every level and scripts/flight/flight.gd:244 (which calls `get_node("Smoke")` without a null check) |
| `Tidelands.frigate` (281-300) | Oriel docks 0.75, the Verdict at 0.42 in Oriel, Kaldra, Meridian, Seren, Haven x2, Vesper |
| `Tidelands.crate` (276) | Kaldra, Meridian, Seren, Haven, Vesper |
| `Tidelands.lamp` (252) | Vesper |
| `Foundry.pad` (307), `Foundry.dropship` (315) | Kaldra 0.9, Meridian 0.9, Seren 1.5, Haven 1.4; pad also in Vesper |
| `Twilight.prefab` (274) | Meridian, Seren, Haven, Vesper: size is a parameter, so model it as a kit or stretchable modules |
| `Glacier.floodlight` (glacier.gd:286) | all four levels here |

### 0.8 The Tuppence (`Structures.ship`), same use in all four
Nose +Z, ramp at -Z, returns root with meta "body". Always at LANDING + (0, 0, 2), yaw 0.
- Overall about 13 m wide, 16 m long (z -7.3 to 9.9), top of fin about 6.5 m. Belly height y0 = 2.2.
- Parts: fuselage 4.2 x 2.6 x 9.0; nose box 3.4 x 2.0 x 3.6 and prism; canopy sphere r 1.5; wings 5.0 x 0.35 x 3.6 at +-4.3 with orange tips at +-6.4; 2 engines r 0.9 x 3.6 at (+-2.6, 3.0, -3.6); 4 legs; ramp 2.6 x 0.2 x 3.4 at (0, 1.15, -5.9) pitched -36.
- Colliders: hull, nose, wing slab 13.0 x 0.4 x 3.6 at y 3.3, ramp. Lights: red left tip, green right tip, warm ramp light. Labels TUPPENCE and STARLINE COURIERS (flat Label3D, 140 and 70 pt).
- "Smoke" (CPUParticles3D under meta "body") is freed at load in all four levels.
- Fixed interaction points: hatch at ship + (0, 0.5, -8.5), rest point 3 m to its +X, NPC spots at ship + (+-4, 0, -6), player start 11 m north of LANDING centre. Keep the ramp foot within about 3 m of the hatch point.
- Launch cut-scene tweens `ship_root` position and rotation (embrys.gd:1183-1190, oriel.gd:1229-1238, kaldra.gd:1140-1149, meridian.gd:1064-1073), camera at ship + (18, 6, -14). In Oriel, Kaldra and Meridian `korr_ship` is tweened too. Keep both as plain Node3D roots. No landing-gear, ramp or engine animation exists yet: a good spot for one.

### 0.9 Interactive props shared by these levels
| Class / style | File | Visual size | What code touches |
|---|---|---|---|
| ChargeNode "vent" (Embrys) | charge_node.gd:105-145 | cone r 2.4, 2.3 m high, pool r 0.9 at y 2.25, 5 crack strips, crust cap, fire particles, light, label y 4.6; collider cyl r 1.6 h 2.4, hit_radius 1.6 | `_glow_parts[]` (pool, cracks) get new material_override; `_crust.visible`; `_fire.emitting`, `.speed_scale`; `_light` |
| "prism" (Oriel) | 147-169 | base r 2.2, spire to y 5.8, crystal tip at y 7.9, beam r 0.35 x 60 m; collider r 1.0 h 7.8 | `_glow_parts[0]` rotates on Y and `_glow_parts[1]` copies it; `_beam.visible`, `_beam.scale` x/z; `_light` |
| "grav" (Kaldra) | 171-196 | base r 2.6-2.9, 4 brass posts 3.2 m, 1.8 m stone cube, beam 50 m; collider r 2.2 h 3.0 | `_block` moves to y 4.2 and spins; runes `_glow_parts[]`; `_beam`; `_light` |
| ChimeLock (Meridian) | chime_lock.gd:30-71 | obelisk 1.4 x 5 x 1.4 with prism cap to y 6.6; 3 chimes on 3.4 m brass posts, hanging at radius 2.6, y 2.6 | chime nodes are targets in groups "damageable" and "disc_priority"; obelisk body in "disc_pass"; `crystal.material_override` is set every frame; `_glyphs[]`, `_beam`, `_light` |
| ShieldGenerator (Oriel conduits, Kaldra harvesters, Meridian survey beacons) | generator.gd:16-31 | r 1.0 base, 3 m high; collider r 0.9 h 3.0 | `_core` scale/visible, `_ring` rotation/visible, `_light`, all Label3D children hidden when broken. `label_text` and hp set by the level before add_child |

Unlit parts get `material_override = null` in "prism"/"grav" (lines 308, 319), so a Blender part will correctly fall back to its own dark material.

### 0.10 Things all four levels look up, move or toggle
Keep the variable, its type, and the origin of each root node.
- `markers{}`: empty Node3D by `_marker(id, pos)`; HUD, quests (`Game.markers`), triggers and FX read their `global_position`. `markers["npc_*"]` are the NPC nodes, `markers["slagjaw" / "hesk" / "grinder" / "collector"]` are enemy nodes. Boss markers are erased on defeat and death.
- `doors{}`: Vector3 returned by cabin/dome/shed/tent = root + yaw * (0, 0, front + 2.2 / 2.2 / 2.4 / r + 1.6). NPCs stand 2.2-3.0 m to each side of it. Do not build steps, awning posts or fences there.
- `triggers[]`: [centre, XZ radius, callable], also needs |y difference| < 8 m.
- `npcs{}`: moved by `_move_npc` via `position`, `_home`, `_target`, `_base_yaw`, `model.rotation.y`.
- `_process`: moves the particle emitter with the player and slowly rotates sky objects.
- Respawn moves enemies within 25 m of the checkpoint back to `home`.
- FX spawns into `current_scene`; bosses add markers, rings and beams to `get_parent()`, i.e. the level root. Keep the level root at the origin, unscaled.
- `_test.gd` reads, besides player/markers/menus/dialogue/npcs and the `_talk_*`, `_take_*`, `_launch_*` functions: Embrys `vents, barriers, magmaw, _open_cage, _refinery_alive, _reinforcements, _op, _rf, _cp`; Oriel `beacons, glass_wall, conduits, causeway, vance, _dock_alive, _awake, _hm, _cp`; Kaldra `anchors, forge_door, harvesters, plates, plank, titan, _stair_up, _yard_alive, _fp, _tw`; Meridian `waystones, gate_wall, beacons, plaza_seal, lantern_beam, executor, _toll_alive, _gate_open, _pz, _cp`.

### 0.11 World text
All signs are Label3D with `Build.label`: pixel 0.006, 12 px outline, billboard on by default, no fade. They float in mid air and are readable across the map. Suggest real sign boards for shops and Krell notices (text as non-billboard Label3D on the board), and either remove the place-name labels or fade them with `visibility_range_end`, since `hud.show_area()` already announces every place.

---

## 1. EMBRYS (Episode 5, "The Forge")
scripts/world/embrys.gd, layout scripts/world/ashlands.gd

**Place:** a volcanic mining valley cut in half by a lava river: a stubborn, joking co-op town (Cinder Rest) on the north shelf, a Krell refinery and an ancient serpent's caldera on the other side. Working-class, riveted steel, warm windows.
**Different from the others:** the only world where the ground itself is the hazard and where cooling it opens the way; black rock, molten orange and cyan starglass; no living plants.
Naming trap: comments and dialogue call the river's far side "south", but in the data the town is at z +98 and the refinery at z -58, so the player travels toward -Z, which the HUD compass shows as N.

### 1.1 Light and atmosphere (`_build_environment`, 87-131)
| Setting | Value |
|---|---|
| Background | BG_SKY, ProceduralSkyMaterial |
| sky_top / sky_horizon / sky_curve | (0.2, 0.14, 0.36) / (0.95, 0.5, 0.3) / 0.2 |
| ground_bottom / ground_horizon | (0.15, 0.1, 0.1) / (0.9, 0.45, 0.25) |
| sun_angle_max / sun_curve | 20 / 0.12 |
| Ambient | source SKY, energy 0.65 |
| Reflections | source SKY |
| Tonemap | FILMIC, white 6.0, exposure default 1.0 |
| Glow | on, intensity 0.8, bloom 0.1, HDR threshold 0.95 (blend mode and levels default) |
| Fog | on, colour (0.5, 0.3, 0.32), density 0.0016, sky_affect 0.25; no height fog |
| Volumetric fog, SDFGI, SSIL, SSR | off |
| SSAO | on, radius 1.2, intensity 1.2 |
| Adjustments | saturation 1.15, contrast 1.05 |
| Sun `sun` | (1.0, 0.78, 0.62), energy 1.3, rotation (-38, -140, 0): it stands 38 degrees up in the north-west (direction to sun -0.51, 0.62, -0.60). Shadows: 4 splits, 120 m, blur 1.2 |

Other lights (OmniLight3D, no shadows, distance fade 50 + 15 m unless noted):
| Light | Count | Colour, energy, range |
|---|---|---|
| River `_river_lights` | 10, x -180..180 every 40, y 3.6 | (1, 0.45, 0.15), 2.5, 22; **0.4 when crusted** |
| Lake | 1 at y 11.3 | same colour, 3.0, 26 |
| Gauge `_gauge_light` | 1 | (1, 0.4, 0.15) 1.5, r 14; pulses 1.0-2.0 until the river crusts; **(0.4, 1.0, 0.6)** when healed |
| Street lamps | 10 orange (1, 0.65, 0.35) + 4 cyan (0.45, 0.9, 1) | 1.2, 8 |
| Cabin doors | 6 | (1, 0.7, 0.4), 1.0, 7 |
| Vents | 3 | (1, 0.45, 0.15) 2.5, 10; (0.55, 0.85, 1) 0.6 when cooled |
| Shards | 5 | (0.4, 0.95, 1), 1.2, 6 |
| Refinery floodlights | 2 SpotLight3D | (1, 0.92, 0.8), 3.0, range 28, angle 35, no shadow, no distance fade |

Runtime changes: river crust, gauge, vents, moon spin (`_moon.rotation.y += delta * 0.004`). Sun, sky and fog never change. The caldera corridor and gate are close to black (screenshot e18).

### 1.2 Ground, lava and scatter
- `Ashlands.height_at` (82-120): SHELF_H 4 on both sides, noise x5 (seed 5151, freq 0.009, 3 octaves) + detail x0.4 (seed 3131, 0.06); ridges up to about 40*n^2 away from paths; river bed 0.35; caldera floor 9 (r 23) with a lake bed at 8.05 (r 9) and a 22 m rim between 24 and 58 m with a gate slot 6 m wide at x -30; vents and 6 ZONES flattened.
- River line: `river_z(x) = 32 + 12 sin(0.022x) + 4 sin(0.05x + 1.3)`, half width 8, surface y 0.6.
- `ground_color` (142-161): ash (0.2, 0.17, 0.17)-(0.3, 0.25, 0.23); path (0.45, 0.36, 0.3) within 3.5 m; scorched river bank (0.45, 0.2, 0.1); town (0.38, 0.33, 0.3); fields purple tint (0.32, 0.22, 0.3); caldera (0.3, 0.26, 0.24)-(0.4, 0.3, 0.25); over 14 m near-black.
- Lava river `_build_lava` (209-238): 120-step strip, 22 m wide, UV x 0..1 along 400 m, y 0..1 across. Inline shader `Ashlands.m_lava()` (188-206), unshaded, uniform `crust` 0..1. **`_river_mat` and that uniform name must stay**: `_set_river_crust` snaps it 0 to 1 in one frame (247-250). Tween it over 3-4 s for a big payoff.
- Lava has no collision: `_in_lava` (986) uses maths only (river distance < 7.4, y < 1.3; lake r < 8.6, y < 9.0). The player walks on the terrain at y 0.35, i.e. 0.25 m *under* the surface at 0.6 when it is crusted. Raising the crust visual will bury Jax's feet further.

| Scatter | Tries / placed | How | Collision |
|---|---|---|---|
| Boulders (sphere 7 x 4) | 120 / ~74 | MultiMesh, m_basalt | sphere r 0.75s when s > 1.4 |
| Basalt columns (hex cylinder r 0.7, h 2-7), 3-6 per clump | 70 / ~43 clumps | MultiMesh, m_basalt_light | cylinder r 2, h 6 per clump |
| Starglass clusters s 0.6-1.2 | 40 / ~26 | 5 separate cones each | none |
| Field clusters s 1.0-2.0 | 14 minus rejects (path and river only) | same | none |

### 1.3 Inventory
S static, A animated, T toggled by gameplay. Col = collision.

| Thing | Function, lines | Size (m) | Copies | S/A/T | Col |
|---|---|---|---|---|---|
| Distant volcanoes | `_build_scenery` 256-266 | r 50-90, h 50-130, 260-380 out | 18, 5 with orange caps | S | no |
| Cracked moon `_moon` | 267-276 | r 70 at (380, 300, -560), 5 cracks | 1 | A (spin) | no |
| Embers `_embers` | 278-300 | 180 quads 0.08, box 56 x 8 x 56 | 1 | A, follows player | no |
| Tuppence | `_build_landing` 381-390 | see 0.8 | 1 | T launch | yes |
| Lane Seven beacon obelisk | 392-400 | 2.4 base, 7.5 high, cyan strip | 1 | S | box 1.6 x 7.5 |
| Street lamps `Ashlands.lamp` | ashlands 240-244 | 3.6 high | 4 cyan + 10 orange (ring r 28) | S | no |
| Cabins `Ashlands.cabin` | ashlands 211-234; embrys 409-421 | office 12x5x9, garage 9x4.5x7, deputy 8x4x6, mess 10x4x7, homes 6x3.5x5 x2 | 6 | S | box, solid |
| Heartfire gauge tower | 422-438 | r 2.2 base, 4 legs 9 m, dial r 1.3 at y 11, ring r 1.7 | 1 | A/T `_gauge`, `_gauge_light` | cyl r 1.6 h 10 |
| Ore carts on rails | 439-445 | 2.0 x 1.1 x 1.4 with glass load; 2 rails 12 m | 3 | S | box |
| Crates `Ashlands.crate` | 454-464; 605-607 | 1.4 x 1.2 x 1.4 | up to 8 rust in town, 8 yellow in yard | S | box |
| Blown bridge stumps | `_build_river` 467-475 | 6 x 3 x 3, bent girders 0.4 x 3.5 | 2 + 4 girders | S | stumps yes |
| Magma vents | 479-493 | see 0.9, at (-128, 47), (-36, 36.5), (70, 55) | 3 | A/T | yes |
| Lava feeder channels "Channel%d" | 490-493 | 1.4 x 0.1 x 6 | 3 | T hidden when cooled (vent meta "channel") | no |
| Starglass shards | `_build_fields` 504-515 | cone r 0.35 h 1.6 | 5 (`Ashlands.SHARDS`) | T hidden when taken | no |
| Smashed ore carts | 518-520 | 2 x 1 x 1.4 | 3 | S | box |
| Refinery main hall | `_build_refinery` 529-533 | 22 x 10 x 12 at offset (8, -12) | 1 | S | box |
| Smokestacks + smoke | 536-563 | r 1.6-1.2, h 22 | 3 | A particles | cyl |
| Starglass tanks | 565-573 | r 3, h 6 + dome | 2 | S | cyl |
| Heartfire pipeline | 575-583 | r 0.7, 4 segments of ~17-29 m, 3.5 m up, posts | 4 | S | no |
| Yard walls | 585-589 | 4 m high: 30, 30, 12, 10, 8 m | 5 | S | box |
| Floodlights | 590-591 | 4.9 high tripod | 2 | S | no |
| Prisoner cages `Ashlands.cage` | 594-600; ashlands 267-290 | 3.6 x 3.5 x 3.6 barred | 3 | T `door` | 3 walls + door |
| Forge pillars | `_build_ruins` 611-613 | 1.3 sq, 8 m (3 broken, 4.4 m) ring r 12 | 8 | S | box |
| Great anvil | 615-622 | 6 x 3.2 x 4 | 1 | S | box |
| Arena ring, lake rim, lava lake | 629-632, 242-245 | torus r 23; r 9.5; disc r 9.6 | 1 each | A shader | no |
| Krell pumps + pipes | 634-641 | 2.6 x 3 x 2.6, pipe r 0.35 | 3 | S | pump box |
| Caldera gate posts and force wall | 643-651 | posts 1.4 x 8, wall 10 x 7 x 0.6 | 2 + 1 | T `barriers["gate"]` | yes |
| NPCs | 680-727 | | 7 named + 4 folk | A | r 0.35 |
| Enemies | 762-815 | | 23 + Slagjaw + 7 garrison + Magmaw | A | |
| Pickups | 830-848 | | up to 4 datapads + 15 | A/T | |

### 1.4 Models ranked
1. Heartfire gauge tower (centrepiece; dial separate so colour and needle can change)
2. Magma vent (cone, hot pool, cracks, crust cap separate)
3. Cinder Rest cabin kit (3 sizes + stilts, vents, pipes, awning; accent as a material slot)
4. Refinery main hall
5. Prisoner cage (door separate, hinge see 1.5)
6. The great anvil and forge pillars (whole and broken)
7. Smokestack and starglass tank
8. Starglass crystal cluster set (3 variants) and hero shard
9. Basalt column clumps (3) and boulders (3)
10. Caldera gate with force field emitters
11. Krell pump and pipe
12. Ore cart (whole, smashed) and rail
13. Blown bridge stump with torn girders
14. Lane Seven beacon obelisk
15. Street lamp, crate, floodlight, pipeline segment

### 1.5 Nodes gameplay touches (besides 0.10)
| Node | Where | Must keep |
|---|---|---|
| `_river_mat` | 235, 248 | ShaderMaterial with float `crust` |
| `_river_lights[]` | 241, 249 | energy set |
| `vents[i]`, meta "channel" | 478-493, 917, 1301 | meta must be a Node3D |
| `cages[i] = {root, door}` | 597, 1366-1370 | `door` is a StaticBody3D child of cage root; opening sets collision_layer 0, `rotation.y = -1.6`, `position += (-1.6, 0, 1.6)`. Its bars are modelled at local z 1.7 with the origin at cage centre. If the door origin becomes a hinge, change this function and the load path 921 |
| `shards[i]` | 512, 920, 1538 | `.visible` |
| `barriers["gate"]` | 647-651, 656-659 | StaticBody3D; `.visible`, `collision_layer`. Lines 648-650 loop its MeshInstance3D children |
| `_gauge`, `_gauge_light` | 433-434, 947-949, 982 | `_gauge` is a MeshInstance3D; its material_override is replaced |
| `_moon`, `_embers` | 960, 978 | |
| `magmaw` | 817-828, 1459 | freed and respawned on player death; Magmaw needs arena_center, floor_y 9, arena r 23, lake r 9 and a clear lake |

### 1.6 Art direction
Make Embrys a night-shift foundry town under a violet dusk: cool purple shadow against two warm lights, the low sun and the lava. Use black basalt with real structure (hex columns, ropey pahoehoe, cracks that carry a faint ember glow near the river via a mask on `river_distance`), red-brown ash drifts on the flats and glossy obsidian on the ridges. The river should be the brightest thing in view: a slow, thick lava shader with a crust-plate texture, bright seams, darker cooled edges, heat haze, a few spitting bubbles and a wide orange up-light on both banks; when the third vent goes cold, tween `crust` from the vents outward with steam jets and cracking sounds. Cinder Rest wants teal enamel panels over worn steel, rivets, hazard chevrons, patched roofs, chimney smoke, laundry, mugs and a kettle, string lamps between cabins and warm window light on the ground. Refinery: sickly Krell yellow, sodium floods with visible beams, flame stacks, warning stripes, drums of glowing cyan starglass reflecting in oily puddles. The Cinder Fields should be a surprise: purple ash with large translucent cyan crystals, soft fog and tiny light pools. Caldera: raise fill light (an orange omni of about 2.5 at the gate and rim lights on the inner wall), carve serpent reliefs and glowing glyphs into the rim. Vista: from the landing pad and the river bank the player looks north; cut notches in the edge cliff near x -110 and x +60 at z -200, put one large smoking volcano with a lava thread and the cracked moon behind them. Suggested values: fog density 0.0022 plus height fog below y 6 in (0.55, 0.24, 0.16), sun 1.5, ambient 0.55 with a violet top, glow threshold 1.0 once 0.2 is fixed.

---

## 2. ORIEL (Episode 6, "The Waiting")
scripts/world/oriel.gd, layout scripts/world/tidelands.gd

**Place:** bright tidal shallows and coral islands, home of the Keepers, polite white-and-gold Builder androids who have kept the lamps lit for eleven thousand years, with a 50 m seated colossus on the skyline and a Krell navy dock spoiling it.
**Different from the others:** the only real daylight-and-water planet in this set; round, white, calm architecture; light is the tool (prism beacons, hard-light bridge). Mood: holiday, wonder, gentle comedy.

### 2.1 Light and atmosphere (`_build_environment`, 129-173)
| Setting | Value |
|---|---|
| sky_top / sky_horizon / sky_curve | (0.22, 0.5, 0.92) / (0.82, 0.9, 1.0) / 0.15 |
| ground_bottom / ground_horizon | (0.2, 0.45, 0.55) / (0.75, 0.88, 0.95) |
| sun_angle_max / sun_curve | 25 / 0.1 |
| Ambient, reflections | SKY, energy 0.55; SKY |
| Tonemap | FILMIC, white 6.0, exposure default |
| Glow | on, intensity 0.45, bloom 0.08, threshold 1.0 |
| Fog | on, (0.72, 0.86, 0.95), density 0.0013, sky_affect 0.2 |
| Volumetric fog, SDFGI, SSIL, SSR | off |
| SSAO | on, radius 1.2, intensity 1.0 |
| Adjustments | saturation 1.12, contrast 1.04 |
| Sun | (1.0, 0.95, 0.86), energy 1.1, rotation (-48, -30, 0): 48 degrees up in the south-west (direction to sun -0.33, 0.74, 0.58). 4 splits, 120 m, blur 1.2 |

| Other lights | Count | Colour, energy, range |
|---|---|---|
| Rift lights | 8, x -175..175 every 50, y -6 | (0.5, 0.85, 1), 2.0, 18: **hidden under the sea box** |
| Lens Pool `_pool_omni` | 1 at y 7.2 | (1, 0.85, 0.95), 0.0 dark, **2.5 when lit**, range 22 |
| Pearl lamps | 4 path + 12 village ring | (1, 0.9, 0.85), 1.1, 8 |
| Dome doors | 6 | (1, 0.85, 0.75), 1.0, 7 |
| Beacons | 3 | (0.8, 0.7, 1), 0.5, 10; 3.0 when lit |
| Pearls | 5 | (1, 0.9, 0.8), 1.2, 6 |
| Conduits | 3 | (0.4, 0.85, 1), 2.0, 7 |
| Dock floodlights | 2 spots | as Embrys |

Runtime: pool, beacons, causeway, colossus materials. No omni light on the colossus. Pip says Lumen Reach's lamps come back on when the beacons are lit, but the 16 pearl lamps are always on; only the Lens Pool changes.

### 2.2 Ground, water and scatter
- `Tidelands.height_at` (92-131): LAND_H 1.8, noise x7 (seed 6161, freq 0.008, 3 octaves) + detail 0.3; below 0.4 squeezed to a sea floor of -0.6; coral ridges up to 34*n^2; pearl bay and dock lagoon pushed 6 m down; Cradle platform y 6, r 26, with an 18 m rim (32 to 60 m) and a south slot 6 m wide at x -30; the Sounding along `rift_z(x) = -6 + 7 sin(0.018x) + 3 sin(0.045x + 0.7)`, half width 10, ledges at least 2.4, floor -80, wall drop across about 2 m.
- `ground_color` (153-175): green (0.24, 0.55, 0.36)-(0.34, 0.64, 0.4); sand (0.84, 0.74, 0.52) under 1.3; wet sand to teal under 0; path (0.8, 0.74, 0.6); rift edge lilac (0.58, 0.56, 0.68); below -5 blends to cyan; Cradle (0.76, 0.7, 0.58); over 9 m pink rock (0.7, 0.46, 0.52).
- Water `_build_water` (251-302): 5 m cells at y 0, only where a corner is below 0.3 and more than 13 m from the rift line; its stepped edge shows on the shore. shaders/water.gdshader: vertex waves of +-0.1, two noise layers, shallow (0.35, 0.88, 0.85, 0.5), deep (0.08, 0.5, 0.62, 0.8), roughness 0.05. No depth fade, shore foam or refraction. NoiseTexture2D default 512, freq 0.02. **No swimming**: `Terrain.water_level = -1000`; Jax wades on the bed at -0.6.
- Under it lies the opaque sea box with its top at -0.25 (0.3 item 3), so the sand floor at -0.6 is never seen: the water always looks flat blue (o26).
- Abyss strip (303-329): y -42, 120 steps, `Tidelands.m_abyss()` inline shader (208-224).
- Falling: below y -40 `recover_from_fall`. Keep any new rift geometry free of colliders.

| Scatter | Tries / placed | How | Collision |
|---|---|---|---|
| White boulders | 110 / ~71 | MultiMesh | sphere when s > 1.3 |
| Coral trees `Tidelands.coral` | 140 / ~94, minus some by height | 4-7 leaning cylinders + ball tips, 4 colours, **all separate nodes** | none |
| Spilled starglass near docks | 18 minus rejects | 5 cones | none |

### 2.3 Inventory
| Thing | Function, lines | Size (m) | Copies | S/A/T | Col |
|---|---|---|---|---|---|
| Sea stacks | `_build_scenery` 338-347 | r 14-34, h 30-90, 260-400 out, green caps | 22 | S | no |
| Open sea box | 349-350 | 1400 x 0.1 x 1400, y -0.3 | 1 | S | no |
| Ringed gas giant `_moon` | 352-358 | r 90 at (-420, 260, -620); ring r 120-165 tilted (70, 20, 0) | 1 | A spin | no |
| Light motes `_motes` | 360-382 | 120 quads | 1 | A | no |
| Tuppence; the Verdict `korr_ship` | 445-457 | frigate at 0.42 (about 10 x 4.6 x 14), LANDING + (18, 6), y -1.2, yaw -20 | 1 + 1 | T launch | yes |
| Pearl lamps | tidelands 252-256 | 3.5 high | 4 + 12 | S | no |
| Domes `Tidelands.dome` | tidelands 229-249; 466-478 | r 6.0 hall, 4.8 lensworks, 4.2 Marisol, 3.6, 3.4, 3.4 | 6 | S | cyl |
| Lens Pool | 479-492 | basin r 4.6, post 6 m, orb r 1.1 at y 7.2 | 1 | T `_pool_light` | cyls |
| Net racks | 500-506 | 2.6 x 2.4 | 3 | S | no |
| Light beacons | `_build_beacons` 509-519 | see 0.9, at (-146, 44), (-40, 36), (86, 62) | 3 | A/T | yes |
| Hard-light causeway | `_build_causeway` 521-536 | 5 x 0.3 x 32 at x 20, y 2.2, rails | 1 | T `causeway` | deck + side rails |
| Causeway pylons | 537-543 | 1 x 4 x 1 + orb | 4 | S | box |
| Pearl clams | `_build_pearls` 552-567 | 1.4 wide | 5 | T hidden | no |
| Piers + posts | `_build_docks` 577-587 | 34 x 0.5 x 4 | 3 | S | box |
| Docked frigates | 588-589; tidelands 281-300 | 9 x 4 x 30 at 0.75 | 3 | S | box |
| Control tower | 591-593 | 8 x 14 x 8, glass 9 x 3 x 9 | 1 | S | box |
| Tanks, floodlights, crates | 595-609 | r 2.6 h 5.5; -; 1.4 | 3, 2, 10 | S | yes, no, yes |
| Fuel line + glass sleeves | 612-624 | r 0.5, 4 segments | 4 + 4 | S ("Pipe%d", never looked up) | no |
| Conduits (ShieldGenerator, hp 260) | 626-638 | 3 high | 3 | A/T | yes |
| East battery guns | `_build_battery` 640-653 | base 3.6 x 2, barrel r 0.4 x 6 | 3 + 2 walls | S | base only |
| Arena rings, pylons | `_build_cradle` 658-669 | torus r 26, 3 pink rings; pylons 1.6 x 5 | 4 + 4 | S | pylons |
| **The Cradle colossus** | 670; tidelands 304-365 | 36 wide, ~54 high to halo top | 1 | A/T | throne, shins, feet, thighs |
| Gate posts, starglass wall | 672-687 | posts 1.6 x 9; 9 shards 4-8 m | 2 + 1 | T `glass_wall` | yes |
| NPCs, enemies, pickups | 730-912 | 5 named + 4 folk, later Vance; 26 + Hesk + 4 guards + 8 garrison + Vance boss | | | |

### 2.4 Models ranked
1. The Cradle colossus (vista of the whole level; parts list in 2.5)
2. Keeper dome kit (3 sizes, round door, accent slot)
3. Light beacon spire (crystal and under-crystal separate)
4. Lens Pool (orb separate)
5. Krell frigate / the Verdict (used in 6 levels)
6. Coral tree set (4-5) plus low coral, sponges, sea fans
7. Hard-light causeway and projector pylons
8. Starglass gate wall (shards as separate meshes for a real shatter)
9. Sea stacks and arches for the horizon
10. Pearl clam with an opening lid
11. Pearl lamp
12. Krell dock kit: pier, bollard, crane, control tower
13. Coastal battery gun
14. Starglass tank, conduit and pipe segment
15. Drying rack, small Keeper boats, shells and rocks

### 2.5 Nodes gameplay touches
| Node | Where | Must keep |
|---|---|---|
| `causeway` | 526-536, 548-550, 970, 1344 | StaticBody3D; `.visible` is read as state by map and dialogue. Do not use visibility for fade effects |
| `glass_wall` | class 49-85; 676-687; 1486-1488 | GlassWall root position is used for FX at +3 m. `shatter()` sets visible false and layer 0. `_set_wall_block(true)` turns the layer back on for the boss fight while it stays **invisible**: the comment promises a hard-light curtain, none is drawn. Add one |
| `colossus` | 670, 692-702, 1048-1052, 1543 | Dictionary: `root`; `eyes[]`, `seams[]`, `core` as MeshInstance3D (material_override is swapped); `halo` (rotates on Z); `rings[]` 3 pivots (`rotate_object_local(UP)`); `head` (rotation_degrees.x 14 asleep, 2 awake) |
| `beacons[]`, `conduits[]` | 518, 637 | `lit`, `broken`, `set_lit`, `set_broken` |
| `pearls[]` | 564, 990 | `.visible` |
| `_pool_light`, `_pool_omni` | 488-489, 1016-1018 | MeshInstance3D (material_override), OmniLight3D |
| `korr_ship` | 456, 741, 1232 | NPC spot is korr_ship + (-6, 0-1.2, 4-6) |
| `_moon`, `_motes` | 1029, 1047 | |
| `vance` | 883-892, 1520-1537 | arena r 26, floor 6. After the fight the frame lies near arena centre + z 6 and NPCs stand at z +7 to +11: keep the floor clear |

### 2.6 Art direction
Oriel should be the postcard: high sun, turquoise water you can see through, white coral architecture with gold inlay. Cut the sea box so the sand floor shows, then use a proper water shader: depth-based colour from clear mint to deep teal, shore foam from depth difference, caustics on the bed, small normal-mapped ripples and sun glitter. Give the Sounding its drama: layered lilac and pink strata with coral shelves, thin waterfalls over both lips, drifting light and the glowing deep far below, with the sea ending at its edge. Replace the flat mint ground by short sea-grass (MultiMesh with sway), rippled sand, tide pools and shells, with pink coral rock only on height. Lumen Reach: smooth shell-like domes with ridges, mother-of-pearl that shifts from pink to cyan, gold bands, round glowing doors, hanging lens mobiles that throw rainbows, bunting for the pearl festival, reflecting pools; when the third beacon lights, bring the lamps on one after another. Make the light visible: beacons joined by thin beams to the bridge pylons, and the bridge built from hexagonal panes that assemble from both ends. Krell docks need to look wrong here: dark, square, oily, yellow stripes, floodlights by day. The Cradle must dominate: model a calm, rounded figure in weathered limestone with gold seams, moss and coral on the shoulders, birds circling its halo, waterfalls from the throne; use a cool rim light and let seams, core and eyes light up in sequence when it wakes. Vista: from the landing the player already looks across toward the colossus; lower the cliff on both sides of it (x -120..60, z -200) so sky, sea stacks and the ringed planet sit behind it. Suggested values: sun 1.4 slightly warm, ambient 0.7 with a blue top and sandy bounce, fog 0.0009 pale blue, glow 0.6 at threshold 1.05, high wispy clouds in the sky.

---

## 3. KALDRA (Episode 7, "The Builders")
scripts/world/kaldra.gd, layout scripts/world/foundry.gd

**Place:** the Builders' foundry world at permanent golden hour: rust-red moss, brass and dark violet stone, with a salvager town built inside a fallen piece of a planet-wide ring, and a sheer 22 m cliff with the Great Forge on top.
**Different from the others:** scale and height. Frontier scrapyard below, industrial temple above, linked by a floating stair; gravity (violet) is the magic colour. Mood: western town meets giant clockwork.

### 3.1 Light and atmosphere (`_build_environment`, 137-181)
| Setting | Value |
|---|---|
| sky_top / sky_horizon / sky_curve | (0.2, 0.16, 0.38) / (0.95, 0.6, 0.42) / 0.12 |
| ground_bottom / ground_horizon | (0.16, 0.1, 0.12) / (0.75, 0.48, 0.4) |
| sun_angle_max / sun_curve | 30 / 0.08 |
| Ambient, reflections | SKY, energy 0.6; SKY |
| Tonemap | FILMIC, white 6.0, exposure default |
| Glow | on, intensity 0.5, bloom 0.08, threshold 1.0 |
| Fog | on, (0.85, 0.58, 0.5), density 0.0016, sky_affect 0.25 |
| Volumetric fog, SDFGI, SSIL, SSR | off |
| SSAO | on, radius 1.2, intensity 1.0 |
| Adjustments | saturation 1.1, contrast 1.05 |
| Sun | (1.0, 0.74, 0.52), energy 1.2, rotation (-30, 35, 0): 30 degrees up in the south-east (direction to sun 0.50, 0.50, 0.71). 4 splits, 120 m, blur 1.2 |

| Other lights | Count | Colour, energy, range |
|---|---|---|
| Street lamps | 4 path + 10 town (r 31) | (1, 0.7, 0.35), 1.1, 8 |
| Shed doors | 6 | (1, 0.75, 0.45), 1.2, 8 |
| Gear monument | 1 | (1, 0.7, 0.35), 2.0, 16 |
| Anchors | 3 | (0.7, 0.5, 1), 0.4; 3.0 when woken; 10 |
| Cogs | 5 | (0.75, 0.55, 1), 1.2, 5 |
| Slag pit | 1 | (1, 0.5, 0.2), 3.0, 18 |
| Braziers | 5 (the sixth is skipped near the pit) | (1, 0.55, 0.25), 1.4, 9 |
| Harvesters | 3 | (0.4, 0.85, 1), 2.0, 7 |
| Yard floodlights | 2 spots | as Embrys |

Runtime: anchors, stair glow, Titan. Sky ring turns 0.002 rad/s. After the finale the Titan promises to relight the forge, but nothing in the level lighting changes: a chance for a payoff.

### 3.2 Ground and scatter
- `Foundry.height_at` (97-133): LOW_H 2, PLAT_H 24; cliff line `cliff_z(x) = -18 + 8 sin(0.02x) + 3 sin(0.05x + 1.3)`, blended over 5 m; lowlands noise x6 and ridges 30*n^2; plateau noise x2.5 and ridges 26*n^2; clear strip x -10..64, 14 m wide at the cliff foot; Forge floor y 24, r 28, 16 m rim with a south slot at x -64. Noise seed 7171 (0.008, 3 octaves), detail 7373 (0.07).
- `ground_color` (155-183): lowlands (0.5, 0.22, 0.16)-(0.62, 0.36, 0.2); town (0.46, 0.34, 0.22); scrapfields (0.36, 0.32, 0.3); plateau (0.38, 0.35, 0.34)-(0.5, 0.42, 0.32); path (0.72, 0.6, 0.42); cliff violet (0.26, 0.22, 0.28)-(0.34, 0.28, 0.34); forge floor (0.3, 0.27, 0.26)-(0.4, 0.33, 0.27); yard grey.
- The Scarp is only about 2 mesh cells wide, so it is a flat stretched ramp. Best single improvement here: cover it with 6-8 modular cliff models (10-15 m wide, 24 m tall), visuals only, behind the terrain face so stair and camera space stay free. The stair runs x 52 to -2 at `cliff_z + 4`; nothing may stick out more than about 1.5 m there.
- `floor_plane` (275): flat 1400 m box, top at y -1.95. Deep lowland hollows might reach it and show a flat patch; not certain, look for it.

| Scatter | Tries / placed | How | Collision |
|---|---|---|---|
| Boulders | 120 / ~92 | MultiMesh | sphere when s > 1.3 |
| Copper-leaf trees `Foundry.tree` | 110 / ~56 (plateau keeps 1 in 4) | trunk + 3-5 leaf balls, separate nodes, 4 leaf colours | **none** (Jax walks through trunks) |
| Scrapfield heaps | 26 / ~24 | 3 boxes + 60% brass ring | none |

### 3.3 Inventory
| Thing | Function, lines | Size (m) | Copies | S/A/T | Col |
|---|---|---|---|---|---|
| Mesas, leaning brass spires | `_build_scenery` 263-274 | r 16-36, h 40-110; spire 6 x 50 x 6 | 24; 6 | S | no |
| Broken sky ring `_sky_ring` | 278-288 | 26 slots, 4 missing: 22 boxes 120 x 6 x 30 at r 620, tilt (62, 18, 0) | 1 | A | no |
| Moon | 289 | r 60 at (-380, 320, -560) | 1 | S | no |
| Embers `_embers` | 292-314 | 90 | 1 | A | no |
| Tuppence; the Verdict | `_build_landing` 374-385 | LANDING + (20, 6), y -1.0 | 1 + 1 | T launch | yes |
| Lamps | foundry 265-269 | 3.4 high | 4 + 10 | S | no |
| **Fallen ring arc** | 395; foundry 335-353 | r 44, spans 75 m, 19.8 m high in the middle, 3.2 thick, 6 deep, 22 segments, yaw 10 | 1 | S | lowest 3 segments each end |
| Sheds `Foundry.shed` | foundry 240-262; 396-407 | 9x5x7, 7x4.5x6, 8x4x6, 5x3.5x5 x3 | 6 | S | box |
| Gear monument "Gear" | 409-424 | r 3.4 plinth, gear r 4 at y 4.4 | 1 | S (dialogue says it can be rung) | cyl + box |
| Town scrap | 433-440 | | up to 8 | S | no |
| Gravity anchors | `_build_anchors` 443-453 | see 0.9, at (-150, 44), (-12, 54), (96, 104) | 3 | A/T | yes |
| **Sky Stair plates** | `_build_stair` 461-471 | 3.4 x 0.6 x 3.4 + brass edge | 16 | A/T | box |
| Landing plank | 472-482 | 3.4 x 0.6 x 7.3, 1 m rails | 1 | T `plank` | deck only |
| Builder cogs | foundry 292-304; 514-523 | r 0.6 | 5 | A/T | no |
| Landing pads | 529-530; foundry 307 | r 5 | 3 | S | no |
| Dropships at 0.9 | 531-532; foundry 315 | 6 x 3.4 x 14, wings to about 14 wide | 2 | S | box |
| Control tower | 534-536 | 7 x 12 x 7 | 1 | S | box |
| Flak guns | 538-545 | base 3.2 x 1.8, twin barrels 5 m | 3 | S | base |
| Crates, floodlights | 547-552 | | 10, 2 | S | yes, no |
| Harvester rigs | `_build_harvesters` 555-575 | tripod 11 m, drill 8 m, violet core r 1.2; generator 3 m to the south, hp 300 | 3 | S + T generator | generator only |
| Scrap heap | 577-586 | heaps s 1.2-2.2 on a ring r 8-15 | 18 | S | no |
| Forge rings, slag pit | 591-601 | torus r 28 + 3; slag disc r 7.5 at arena z -22 | 1 each | A shader `Foundry.m_slag()` | no |
| Brazier pillars | 603-611 | 1.6 x 4 | 5 | S | box |
| **Forge gate** | 613-631 | posts 2 x 11, lintel 15 x 1.4 x 2.2, 2 leaves 5.2 x 10 x 1.2 | 1 | T `forge_door` | yes |
| NPCs, enemies, pickups | 655-823 | 4 named + 4 folk; 29 + Grinder + 3 golems + 8 garrison + Titan | | | |

### 3.4 Models ranked
1. Fallen ring arc (6 or 7 curved modules, one broken end; the landmark of the level)
2. Forge gate (two leaves, posts, lintel)
3. Scarp cliff modules
4. Sky Stair plate (3 variants + glow underside) and plank
5. Gravity anchor (cube separate)
6. Gear monument
7. Anvilhome shed kit (accent awning slot)
8. Harvester drill rig (add a spinning drill)
9. Krell dropship and landing pad (used in 4 levels)
10. Copper-leaf tree set (3)
11. Builder scrap heaps (4) and big half-buried gears
12. Flak gun
13. Krell control tower
14. Brazier pillar and slag pit rim
15. Builder cog, brass lamp, sky-ring segment, mesas with broken towers

### 3.5 Nodes gameplay touches
| Node | Where | Must keep |
|---|---|---|
| `plates[k]` | 461-511, 954 | StaticBody3D with meta "rest_rot" and a **MeshInstance3D child named "Glow"** (`get_node("Glow")`: a crash if missing). Tweened by `global_position` and `rotation`; "Glow" visible/scale. Top face at +0.3, collider 3.4 x 0.6 x 3.4 |
| Stair positions | foundry.gd:85-95 | step 3.6 across, 1.3 up; resting pose is 3 m nearer the player on the ground. Do not widen plates or add decoration above +0.35 |
| `plank` | 475-482, 511 | `.visible`, `collision_layer` |
| `forge_door` | class 46-94; 618-631 | GravDoor. `leaves[0]` is the west leaf (x -2.7), `[1]` east. Opening tweens leaf.position by (4.6*side, -1, 0) and rotation.y 0.5*side. Damage test: grav pulse within 9 m of root + 4 m up. `reseal()` turns collision back on but the open leaves do **not** close, so the player hits an invisible wall during the fight. Add a force curtain or close the leaves |
| `anchors[]`, `harvesters[]` | 452, 574 | as 0.9 |
| `cogs[i]` | 517, 949-951, 1500 | `.visible` and child node **"Spin"** (`get_node`) |
| `_sky_ring`, `_embers`, `korr_ship` | 930, 948, 1143 | |
| `titan` | 788-800, 1016-1034 | always spawned (freed pose after the story). Stands at arena centre + (0, 0, -22) in the slag. Needs a clear floor r 28 at y 24; its beam reaches 61 m. The Titan's `Halo` node is looked up by name in titan.gd:320 |

### 3.6 Art direction
Kaldra already has the best bones: push it toward an epic golden-hour western built out of divine machinery. Ground: thick rust-red moss with copper grass tufts, wind-swept sand in the hollows, half-buried gears and rails poking through, and on the plateau worn foundry paving with brass inlay lines that lead to the Forge. Materials do the storytelling: Builder stone (dark violet-brown, precise, bevelled, warm brass seams, faint violet runes) versus salvager patchwork (hammered copper with green patina, canvas, rope, painted signs) versus cold Krell steel and yellow. Give brass real normal and roughness detail, so the low sun runs along the ring arc and the gate. Set dressing: bunting and cables strung under the arch, a hanging market, salvage cranes, windpumps, chimney smoke, wagons, chickens made of scrap; in the Scrapfields, one giant toppled Builder arm as a mini landmark. Trees: twisted dark trunks with flat layered copper canopies and falling leaves in place of the embers in the lowlands. The Scarp needs strata, ledges, hanging roots, old Builder pipes and slag stains. The Sky Stair should shed gravel upward and pulse violet under each step. The Great Forge: a half-open temple with ribs, chains, giant tools on the walls, a glowing slag river in floor channels; after the Titan is free, relight the channels and braziers and warm the whole bowl. Vista: from the top of the stair looking back south over Anvilhome, and up to the broken sky ring; use a fog-free sky material, more detail and one bright rim light on the ring, and lower the edge cliff near x -60..60 at z +200. Suggested values: sun 1.6 at 22-25 degrees, ambient 0.5 cooler violet, fog 0.0014 plus warm height fog under y 6 so the plateau rises out of haze, glow 0.6.

---

## 4. MERIDIAN (Episode 8, "The Long Road")
scripts/world/meridian.gd, layout scripts/world/twilight.gd

**Place:** a tidally locked world on the line between endless day and endless night; the Wayfarers, singing pilgrims with carts and lanterns, camp in gold grass south of the Dusk Wall, and the Builders' last lighthouse stands in the violet dark to the north.
**Different from the others:** two climates in one map, a single road that carries the whole journey, and warmth measured in lanterns. Mood: quiet pilgrimage, campfire, hope.

### 4.1 Light and atmosphere (`_build_environment`, 89-131)
| Setting | Value |
|---|---|
| sky_top / sky_horizon / sky_curve | (0.14, 0.13, 0.32) / (0.92, 0.6, 0.45) / 0.09 |
| ground_bottom / ground_horizon | (0.1, 0.09, 0.16) / (0.6, 0.45, 0.5) |
| sun_angle_max / sun_curve | 25 / 0.06 |
| Ambient, reflections | SKY, energy 0.6; SKY |
| Tonemap | FILMIC, white 6.0, exposure default |
| Glow | on, intensity 0.55, bloom 0.08, threshold 1.0 |
| Fog | on, (0.62, 0.5, 0.62), density 0.0018, sky_affect 0.25 |
| Volumetric fog, SDFGI, SSIL, SSR | off |
| SSAO | **not enabled** (the other three have it) |
| Adjustments | saturation 1.05, contrast 1.05 |
| Sun | (1.0, 0.72, 0.5), energy 1.15, rotation (-16, 8, 0): 16 degrees up in the south (direction to sun 0.13, 0.28, 0.95). 4 splits, 120 m, blur 1.2 |

Problems: with a 16 degree sun a 40 m cliff throws a 140 m shadow, so the landing pad (z 140) starts in the black (m02). And the night side gets the same sun, sky and fog as the day side; only the ridge shadow and ground colour differ.

| Other lights | Count | Colour, energy, range |
|---|---|---|
| Campfire `_campfire_light` | 1 | (1, 0.6, 0.3), 2.2 with flicker of +-0.4, 18 |
| Lantern posts | 4 path + 8 camp ring (r 30) | (1, 0.75, 0.42), 1.0, 7 |
| Tents | 7 | (1, 0.75, 0.45), 1.0, 7 |
| Road pylons | 11 | (1, 0.8, 0.45), 1.0, 9 |
| Waystones | 3 | (1, 0.8, 0.45), 2.4, 14, off until rung |
| Lost lanterns | 5 | (1, 0.75, 0.42), 1.4, 6 |
| Survey beacons | 3 | (0.4, 0.85, 1), 2.0, 7 |
| Plaza pillars | 8 | (1, 0.8, 0.45), 1.2, 10 |
| Tollhouse floodlights | 2 spots | as Embrys |

Runtime: campfire flicker; motes turn from gold (1, 0.85, 0.55) to violet (0.75, 0.65, 1) by side of the ridge (865-867); waystones; `_light_lantern` (567-575) sets the lamp to (1, 0.85, 0.5) and shows the beam but adds **no light**. Pip says the road lights flicker on after a waystone, but the pylons are always lit.

### 4.2 Ground and scatter
- `Twilight.height_at` (85-120): LOW_H 2 south, NORTH_H 6 north, blended over 32 m across `ridge_z(x) = -10 + 7 sin(0.018x) + 3 sin(0.045x + 0.7)`; Dusk Wall +34 (+-8 noise), full within 6 m of the spine, gone by 16; canyon at x 20, flat to 6 m either side, full wall by 13; ridges 22*n^2; plaza y 6, r 30, 12 m rim, south slot 7 m either side of x -64. Noise seed 8181 (0.008, 3 octaves), detail 8383 (0.07).
- `ground_color` (142-166): day gold (0.62, 0.5, 0.24)-(0.72, 0.6, 0.3) blends to night violet (0.26, 0.24, 0.4)-(0.34, 0.32, 0.5) from ridge -10 to +40; road (0.7, 0.66, 0.6) day, (0.5, 0.5, 0.58) night, 4 m wide; wall (0.3, 0.26, 0.32)-(0.4, 0.33, 0.36); plaza (0.36, 0.34, 0.42)-(0.44, 0.4, 0.46); tollhouse grey.
- The "Long Road" is only a 4 m tint plus 11 pylons. It has no paving at all.
- `floor_plane` (233): top at y -1.95, same caution as Kaldra.

| Scatter | Tries / placed | How | Collision |
|---|---|---|---|
| Boulders | 120 / ~90 | MultiMesh | sphere when s > 1.3 |
| Glowreeds | 150 / ~94 | 3-6 stems + glowing bulbs, separate nodes, day and night palettes, no shadows | none |
| Sun-glass slabs (z > 90, day only) | ~12 | 1-3 transparent boxes | none |

### 4.3 Inventory
| Thing | Function, lines | Size (m) | Copies | S/A/T | Col |
|---|---|---|---|---|---|
| Sun disc | `_build_scenery` 213 | r 70 at (40, 30, 720) | 1 | S | no |
| Stars | 215-220 | r 0.8-2 at 800 m, north half only | 140 | S | no |
| Moon | 221 | r 40 at (-300, 260, -620) | 1 | S | no |
| Mesas | 224-232 | r 16-34, h 30-90 | 24 | S | no |
| Motes `_motes` | 236-258 | 80 | 1 | A/T colour | no |
| Road pylons `Twilight.pylon` | 295-300; twilight 230 | 0.6 x 3.6, lamp at 4.05 | 11 (z 66..12 and -19..-34; skipped inside the canyon) | S | box |
| Tuppence; the Verdict | 321-332 | LANDING + (20, 6), y -1.0 | 1 + 1 | T launch | yes |
| Lantern posts | twilight 223-227 | 3.2 | 4 + 8 | S | no |
| Tents `Twilight.tent` | twilight 201-220; 341-354 | r 4.2, 3.6, 3.8, 2.8 x4; height 1.4r | 7 | S | cyl r 0.9r |
| Fire circle "Flame" | 356-367 | stones r 1.8, flame r 0.8 | 1 | A light only | cyl |
| Lantern pole | 368-375 | 8 m, 6 paper lamps | 1 | S | no |
| Handcarts `_cart` | 384-392, 395-408 | 1.6 x 0.6 x 2.4 with 3 bundles | up to 6 | S | box |
| **Waystones** | `_build_waystones` 410-420 | see 0.9, at (-140, 42), (-8, 74), (104, 110) | 3 | A/T | yes |
| **Dusk Gate** posts | `_build_gate` 422-428 | 2.4 x 16 at +-8, orbs | 2 | S | box |
| Dusk Gate seal | 429-438 | 14 x 14 x 0.4 + 5 lines | 1 | T `gate_wall` | box |
| Lost lanterns | twilight 259-271; 459-467 | cairn + lamp 1.8 | 5 | A/T | no |
| Tollhouse prefabs | `_build_tollhouse` 472-474; twilight 274 | 10 x 6 x 7, 7 x 4 x 6 | 2 | S | box |
| Pad, dropship | 475-476 | r 5, 0.9 | 1 + 1 | S | ship |
| Toll boom, tariff board | 478-481 | posts 0.8 x 2.6, bar 9 x 0.4 | 1 | S | posts only |
| Crates, floodlights | 482-487 | | 8, 2 | S | yes, no |
| Survey masts + generator | `_build_beacons` 490-508 | mast 14 m, dish r 1.6 at y 15; generator hp 300, 3.5 m in front | 3 | S + T | generator only |
| Collector's camp: prefab, cages | 510-525 | 6 x 4 x 5; cages 2 x 2.5 x 2 | 1 + 3 | S | yes |
| Plaza rings, lamp pillars | `_build_plaza` 530-544 | torus r 30 + 3; pillars 1.4 x 5 | 4 + 8 | S | pillars |
| **The Lantern** | 545-552; twilight 291-309 | base r 11-12, shaft 60 m, lamp r 4.6 at y 69, cap to 79.5; stands at (-64, -169) | 1 | T `lantern_lamp` | cyls r 11, r 7 |
| Lantern beam | 549-551 | r 1.4 x 300 | 1 | T `lantern_beam` | no |
| Plaza seal | 553-560 | 16 x 8 x 0.3 | 1 | T `plaza_seal` | box |
| NPCs, enemies, pickups | 596-761 | 4 named + 4 folk; 29 + Collector + 4 + 8 garrison + Executor | | | |

### 4.4 Models ranked
1. The Lantern tower (tapering the right way, stairs or carvings, lens and flame separate)
2. Waystone with hanging chimes (chime crystals separate)
3. Wayfarer tent set (3, right way up, cloth accent slot)
4. Dusk Gate frame
5. Long Road paving kit and road pylon
6. Handcart with bundles (2-3)
7. Lantern post, paper lantern and lantern string
8. Campfire with cooking pot, benches, rugs, instruments
9. Dusk Wall and canyon cliff modules
10. Glowreed set (day and night) and gold grass
11. Lost lantern on a cairn
12. Tollhouse prefab kit, boom barrier, tariff board
13. Survey mast with dish
14. Sun-glass formations
15. Plaza lamp pillar, collateral cage

### 4.5 Nodes gameplay touches
| Node | Where | Must keep |
|---|---|---|
| `gate_wall` | 429-438, 444-457 | StaticBody3D with its origin at ground level: opening tweens `scale` to (1, 0.02, 1), then hides it |
| `plaza_seal` | 554-565 | `.visible`, `collision_layer` |
| `lantern_lamp` | 548, 568, 575 | MeshInstance3D returned by `lantern_tower`; material_override and position for the flash |
| `lantern_beam` | 549, 569-573 | MeshInstance3D centred at lamp + 150; scale (1, 0.01, 1) to 1 (it grows from its middle, not from the lamp) |
| `waystones[]`, `beacons[]` | 419, 507 | as 0.9 |
| `lanterns[i]` | 463, 887-889, 1400 | `.visible` and child **"Spin"** (`get_node`) |
| `_campfire_light` | 367, 886 | energy set each frame |
| `_motes` | 867 | material_override must stay a **StandardMaterial3D** (hard cast) |
| `korr_ship` | 331, 1067 | |
| `executor` | 728-740, 943-961 | always spawned (wreck after the story). Walks and charges across the plaza: r 30 at y 6 must stay clear; home is arena centre z -19 |

### 4.6 Art direction
Meridian should be the most emotional level: one road from gold into starlight. Decide the look by position: blend sky, sun, fog, ambient and grading over the ridge using the same `ridge_z` test the motes already use (about 1.5 s, or by distance across the canyon). Day side: huge low sun, long shadows, waist-high gold grass that bends in the wind, amber sun-glass that catches light, dust in the beams. Night side: sun energy near 0.15, deep indigo sky with a dense star field, an aurora and a big moon as a cool key light, violet frost moss, glowing reeds that brighten as Jax passes, thin ground mist. Move the visible sun to the real light direction and cut the south cliff so the disc sits in a gap behind the landing and the camp; raise the light to about 20 degrees or lower the cliff so the landing is sunlit. The road must be a character: pale fitted stones with a brass centre line, worn and broken near camp, better kept to the north, with cairns, ribbons and small offerings; leave pylons dark until waystones ring, then light them in order toward the gate. The camp: round patched tents with painted patterns, rugs, prayer flags, smoke, cooking pots, many small paper lanterns as the main light. Waystones and Lantern share one language: dark basalt, brass bands, frosted glass, music-like glyphs. The Lantern should be visible from the landing as a dark silhouette and, once lit, change the whole sky: a turning beam, warm light over the plaza, all pylons brighter, Wayfarers walking the road. The Krell tollhouse is grey, square and tidy, with a comic amount of signage. Suggested values, day: sun 1.7 (1, 0.7, 0.42), fog (0.95, 0.65, 0.45) 0.0014. Night: moon light 0.35 (0.6, 0.7, 1), ambient 0.45 indigo, fog (0.2, 0.2, 0.42) 0.0024, glow 0.8. Turn SSAO on.

---

## 5. Suggested order of work
1. Flag names (0.1).
2. Glow material and fog-free sky objects (0.2, 0.3).
3. One-line shape fixes: tents, Lantern, sea box, sun disc.
4. Ground shader with triplanar cliffs, normal maps and MultiMesh ground cover (one shared `Ground` helper could replace four copies of `_build_terrain`).
5. MultiMesh for coral, reeds, trees, crystals, scrap.
6. Shared models first: Tuppence, frigate, dropship, prefab, crate, floodlight, pad (seen in many levels).
7. Per-level landmarks in the ranked order.
8. State payoffs that already have a hook: river crust tween, village lamps, causeway assembly, forge relight, road pylons and Lantern sky.

Not certain: exact scatter counts (noise-dependent), whether lowland hollows reach `floor_plane` in Kaldra and Meridian, and how much a corrected glow brightens each scene. One test render per level will settle those.
