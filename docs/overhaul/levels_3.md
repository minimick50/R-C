# Levels 9-11, flight, and ships: build notes

Scope read in full: `scripts/world/{seren,haven,vesper,garden,homeland,stormfront}.gd`, `scripts/flight/flight.gd`, `scripts/ui/menu.gd`, all shaders, plus every helper they call (`structures.gd`, `foliage.gd`, `terrain.gd`, `updraft.gd`, `tether_anchor.gd`, `generator.gd`, `lien_tower.gd`, `pickup.gd`, `npc.gd`, and the ship builders in `tidelands.gd`, `foundry.gd`, `halcyon.gd`, `liquidator.gd`, `thunderhead.gd`, `receiver.gd`).
Checked against existing test screenshots in `/tmp/claude-0/s/798204228421/scratchpad/shots/` (g* = Seren, v* = Haven, w*/x* = Vesper, f_* = flight). Contact sheets: `notes/_sheets/{seren,haven,vesper,ships,extra,extra2}.jpg`. Nothing was run in Godot or Blender for this report.

Conventions: metres; Godot axes (Y up). A node "faces +Z" when its front is +Z. Yaw in radians unless written with a degree sign. "gnd" = the level's `height_at(x,z)`. Counts marked ~ come from a Monte Carlo of the placement rules (noise ignored), not from a live scene. `Build.mat` arguments are (colour, roughness, metallic).

---

## 0. READ FIRST: findings that change the plan

### 0.1 Existing bugs the new art will expose (all cheap to fix)
| # | Bug | Where | Fix |
|---|---|---|---|
| A | **Vesper's sky is one flat colour, before and after the storm.** `fog_sky_affect` is never set, so it stays at 1.0 and the fog colour covers the whole sky. The storm sky is flat grey-lilac, the "sun finally breaks through" sky is flat tan (`x09_clear_sky.png`). All the `sky_top_color` work in `_set_sky` is invisible. Same on the title screen. | `vesper.gd:104-124`, `menu.gd:33-35` | `env.fog_sky_affect = 0.25` (clear) / `0.45` (storm); 0.2 in the menu. Every other level sets 0.1-0.25. |
| B | **The Tuppence takes off tail-first in 7 of 9 launch cutscenes.** The nose is +Z and yaw is 0, but the tween goes to `sp + Vector3(0,140,-320)`. | `seren.gd:1338`, `tessaly.gd:1217`, `solenne.gd:1149`, `embrys.gd:1186`, `oriel.gd:1233`, `kaldra.gd:1144`, `meridian.gd:1068`. Correct (+Z) in `jungle.gd:1171` and `halcyon.gd:880`. | Turn her 180° during the hover: add a parallel tween `rotation_degrees:y` 0 -> 180 over the 2.2 s lift. Keep the -Z flight path: the camera sits at `sp+(18,6,-14)` and there are cliffs to the south (+Z). Pitch of -22° still means nose up after the turn (Euler order YXZ). The Verdict (`korr_ship`, nose +Z, yaw -20°) has the same bug at `oriel:1235`, `kaldra:1146`, `meridian:1070`: turn it to 160°. |
| C | **Resting glow is lost.** Several scripts set `material_override = null` to go back to the "normal" look, but `Build.mesh` only ever sets `material_override`, so null means default white plastic. Visible now: the updraft base ring is never blue (`updraft.gd:50`, hit from `_ready`), a tether ring goes white after being looked at once (`tether_anchor.gd:59`), Receiver port lamp/ring after a relock (`receiver.gd:229-230`), boss core after closing (`receiver.gd:260`, `liquidator.gd:259`), and the floor-beam *telegraph* in both fights (`liquidator.gd:434`, `receiver.gd:485`) which should be a faint red ghost. | listed | New glb parts whose **surface material is the resting look** make the null correct. For parts that stay primitive, set `mesh.material` (or `set_surface_override_material(0, m)`) at build time as well. |
| D | **`Build.mat` materials are shared and cached for the whole run** (`static var _mats`, `build.gd:5`). `seren.gd:257, 262, 273` set `shading_mode = UNSHADED` on cached materials, including plain white `Color(1,1,1)` roughness 1.0. Any later user of the same key becomes unshaded, in every level, until restart. | `seren.gd:256-274` | `.duplicate()` before changing. Never add a texture or change a property on a value returned from `Build.mat/glow`. |
| E | **Seizure lock 2 in Haven is inside a building.** `LOCKS[1]=(82,-60)`, generator at z+2.2 = (82,-57.8). The unnamed prefab is at `_yd(18,14)` = (82,-56), 7x4x5, yaw -20°. Only about 9 cm of the generator's collider sticks out, facing the boat. The test breaks it by calling `take_damage` directly (`_test.gd:3008`), so this was never caught. It is needed for the mission `repossession`. | `haven.gd:489` vs `homeland.gd:22` | Move the prefab to `_yd(20, 22)` or similar, not the lock. Then stand there and check by hand. |
| F | Raider target tags `[    ]` stay on screen through the jump and arrival: they are only updated inside `_fly` (`flight.gd:403-415, 587-619`). Visible in `20_jump_arrive.png`. | `flight.gd:666` | In `_finish_run`, hide every `r["tag"]` whose raider is not dead, and all turret tags. |
| G | In flight the Tuppence has its **ramp down and landing legs out**, with a flat yellow square for a cargo door, and that rear view is on screen the whole time. Engine flames are 0.28 m lower than the engines. | `flight.gd:242-248` | Section 6.1. |
| H | Squall Queen mooring lines 0 and 2 end in empty air. They go to `queen + (0,-2,±5)` in world Z, but she is yawed 90°, so the gondola runs along world X and is only ±1.8 m wide in Z. | `vesper.gd:505` | `Vector3((i-1)*5.0, -2.0, 0)`. |
| I | The Verdict **hovers 6-9 m up with its landing struts dangling** in Seren, Haven (twice) and Vesper, while the dialogue says Korr is "setting the Verdict down". | `seren.gd:402`, `haven.gd:702, 1273`, `vesper.gd:1209` | Give the model a hover pose (gear up, thrusters lit), section 6.2. |
| J | Flight: the departure planet (node `Verdance`, at (0,-520,250), radius 380) is **never in view**: it is about 73° off the camera axis at best and the camera only looks forward. All nine per-leg colour sets are wasted. | `flight.gd:141-179` | Move it to the side and ahead, section 5. |

### 0.2 The three levels lack things the others have
- No SSAO in Seren, Haven or Vesper (jungle, halcyon, tessaly, solenne, embrys, oriel and kaldra have radius 1.2, intensity 1.0-1.5). No volumetric fog, SSR or SDFGI anywhere in the game.
- Seren is almost bare. The scatter loop (420 tries over the whole 370 x 370 m square) lands about **2 trees, 3 bloom clusters and 5 rocks in total** once its rejection rules are applied, and **none at all in the Heart Garden** (`in_flat` with margin 2 covers radius 33, and the clear-ground limit is radius 32). The "Makers' garden" currently has almost no garden.
- Seren's islands do not float. The terrain mesh drops as a cliff from the rim to y = -70, through the cloud sea at -14, so they look like stone pillars. The hanging-rock cones made for the undersides (`seren.gd:291-295`) are hidden inside those pillars.
- Haven's party has 30 lanterns, 6 lamp posts and **no light sources in the square** (only the depot's one omni), so everyone at the emotional finale is a dark silhouette (`v21_party.png`, `v22_party_rina.png`).

### 0.3 Pipeline facts new models must follow (from `common.py`, `pip.py`, `pip.gd`, `hero_rig.gd`)
- In Blender, characters face -Y, Z up; the exporter gives Godot +Z front. Use `G(x,y,z)` from `pip.py` to write Godot coordinates directly.
- One object per moving part, object origin = hinge (`part(name, pivot, pieces)`). The script finds them with `find_child("Name", true, false)`.
- Materials are matched **by name**: `mesh.surface_get_material(i).resource_name` -> `set_surface_override_material(i, mats[name])` (see `pip.gd:33-57`). Vertex colour R = baked AO, read by `hero.gdshader`.
- `material_override` replaces *all* surfaces of a node. Anything gameplay recolours (every "glow" below) must be its **own MeshInstance3D node** with nothing else in it.
- Many level variables are typed `MeshInstance3D` or `Array[MeshInstance3D]`. Putting a plain Node3D in them is a runtime error.
- The glb importer reads name suffixes (`use_name_suffixes=true`): avoid part names ending in `_col`, `_colonly`, `_convcol`, `_rigid`, `_occ`, `_navmesh`, `_noimp`, `_wheel`, `_vehicle`, `_loop`, unless you want that behaviour.
- `Build.label` text floats over nearly every place in all three levels and repeats the HUD area banner. Replace these with real signs where the brief says so, but keep the ones gameplay changes (`LienTower._label`, `ShieldGenerator` labels, NPC names).

### 0.4 Shared terrain recipe (Seren, Haven and Vesper are the same code with a different layout class)
- Function `_build_terrain` in each level. Grid `RES = 170` cells over `HALF*2 = 400` m, so the cell is **2.353 m**, 171 x 171 = 29,241 vertices, 57,800 triangles (Seren skips cells whose 4 corners are all below `VOID_H+0.5`). One ArrayMesh with vertex, normal, colour. **No UVs, no tangents.**
- Shader `ground.gdshader`: COLOR times two noise samples at world xz * 0.11 and * 0.47 (256 px seamless noise, frequency 0.03), roughness 0.92, specular 0.2. No textures, no normal map, no slope logic in the shader.
- Colour is computed per vertex by the layout class `ground_color(x,z,h,path_distance)`; so paths and rings are blurred over about 2.4 m. The same function also draws the **M map** through `map_color`; keep it returning sensible colours.
- Collision: one `ConcavePolygonShape3D` from the same triangles, `collision_layer = 1`. Four invisible walls at ±192 (400 x 160 x 2; Vesper 200 high).
- Other systems call `Terrain.height_at` -> `Terrain.height_override` = the level's `height_at`. **Do not change `height_at`, `RES`, `HALF` or the layout constants**: pickups, NPC wandering, enemies, checkpoints saved in players' save files, the map and the lightning all use them.
- Safe upgrade: keep mesh and collision, replace the shader with a triplanar textured one that uses COLOR as a tint, blends rock in by `NORMAL.y`, and adds a normal map. A finer visual-only mesh is possible (sample `height_at` at 1.18 m), but keep the collision mesh as it is and lift nothing: feet follow the collision mesh.

---

## 1. EPISODE 9: SEREN (`seren.gd`, 1719 lines; layout `garden.gd` = class `Garden`)

### 1.1 The place
A garden of floating islands over an endless sea of cloud, the last home of the Builders ("Makers"), who became a tree and sleep inside it. Polite porcelain robots, the Keepers, have pruned it every day for 300,000 days.
Mood: serene, bright morning, wonder, a little sad and very funny. Unlike every other planet there is no ground: falling, zipping between glowing rings and long clean sightlines are the whole level. The Board's yellow-and-grey ark on the central lawn is the only ugly thing in it.

### 1.2 Lighting and atmosphere (`_build_environment`, lines 124-164). Nothing here changes at runtime
| Setting | Value |
|---|---|
| Background | `BG_SKY`, ProceduralSkyMaterial |
| sky_top / sky_horizon / curve | (0.30,0.55,0.92) / (0.85,0.90,0.98) / 0.12 |
| ground_bottom / ground_horizon / sun_angle_max | (0.90,0.92,0.98) / (0.86,0.90,0.98) / 20 |
| Ambient | from sky, energy 0.75; reflections from sky |
| Tonemap | Filmic, white 6.0, exposure default 1.0 |
| Glow | on, intensity 0.5, bloom 0.06, HDR threshold 1.0 |
| Fog | on, colour (0.85,0.90,0.98), density 0.0016, sky_affect 0.2; no height fog |
| Adjustment | saturation 1.08, contrast 1.03 |
| SSAO / SSIL / SSR / SDFGI / volumetric | all off |
| Sun `sun` | colour (1.0,0.95,0.85), energy 1.25, rotation (-48,30,0)°, light travels (-0.335,-0.743,-0.579); shadows 4 splits, max distance 120, blur 1.2 |
| Other lights | fountain omni (0.5,1.0,0.85) e1.6 r14; 29 tether anchors, omni (0.45,1.0,0.85) e1.0 r6 each; 5 seed pods, omni (0.6,1.0,0.7) e1.3 r6; 3 harvest pylons (0.4,0.85,1.0) e2 r7; 2 Yard floodlights (spot (1.0,0.92,0.8) e3 r28 35°); Tuppence's 3 omnis; Liquidator core light |
| Runtime additions | `_light_heart` adds an omni on the tree at +10 m, (0.6,1.0,0.85) e3 r30 (line 747). FX flashes when spires wake |
| Particles | `_motes`: CPUParticles3D, 80 mint quads 0.08 m, box ±(26,5,26), follows the player (line 1107) |
| Ambience / music | `amb_seren`; `seren`, `battle` (Yard), `liquidator` (boss) |

### 1.3 Ground and scatter
- Islands in `Garden.ISLES` (`garden.gd:18-32`), centre, radius, top height: landing (-130,130) r24 h12; terrace (-48,118) r34 h14; spire_east (8,150) r13 h16; spire_south (-92,50) r13 h16; spire_west (-160,46) r13 h10; yard (50,20) r42 h10; underwriter (150,-50) r16 h12; heart (-50,-122) r36 h14; seed_0 (-100,168) h16; seed_1 (60,118) h15; seed_2 (-170,120) h11; seed_3 (100,70) h12; seed_4 (10,-80) h13 (all seeds r6).
- Rim falls to `VOID_H = -70` across about 3 m. `CLOUD_Y = -14`, fall recovery at `FALL_Y = -11`.
- Colour (`garden.gd:145-165`): teal-green meadow (0.34,0.60,0.48)-(0.46,0.70,0.50); Yard scorched grey inside radius 34; Heart yellow-green; paths cream (0.86,0.83,0.75) to 3 m; cliffs lilac-grey; gold rings every 7 m on the arena floor. Steep faces are repainted pale rock with sine bands in `_build_terrain` 195-200.
- Scatter (`_build_scenery` 252-349, seed 9090): **every piece is a separate MeshInstance3D, no MultiMesh.** Trees also get a collision cylinder r0.35 h6.

### 1.4 Inventory
S static, A animated, T toggled by gameplay, C has collision. Seren totals roughly 1,100 MeshInstance3D nodes before enemies and NPCs.

| Thing | Function, lines | Size and look | Copies | Flags |
|---|---|---|---|---|
| Terrain | `_build_terrain` 166-250 | islands | 1 | S C |
| Cloud floor + 2 translucent sheets | `_build_scenery` 255-264 | 1600 x 1600 boxes, unshaded white, y -17, -15.5, -13.7 | 3 | S |
| Cloud banks `_clouds` | 265-276 | flattened 10-sided spheres r6-18, unshaded white | ~85 | A: drift +X 0.6-1.0 m/s, wrap at 520 |
| Far islands | 278-286 | inverted 8-sided cone + green cap, r10-30, 300-480 m out | 22 x 2 | S |
| Two moons | 287-289 | glow spheres r46 at (-380,260,-560), r22 at (300,180,-620) | 2 | S (dull grey discs now) |
| Island undersides | 291-295 | 26 m cone; hidden, see 0.2 | 13 | S |
| Lumen trees | `Garden.lumen_tree` g219-233 | pale trunk 5.5 m x s(0.8-1.4), 4 leaf blobs, 3 hanging bulbs | **~2** | S C |
| Lumen blooms | `Garden.blooms` g236-247 | 3-6 flowers 0.4-2 m | **~3** clusters | S |
| Boulders | 341-343 | squashed 6-sided spheres r0.5-1.4 | **~5** (4 on the Yard) | S, no collision |
| Waterfalls | `Garden.waterfall` g264-271 | flat sheet 4 m wide x ~25 m + lip | 6 (terrace 2, landing 1, heart 2, yard 1) | S (water does not move) |
| The Tuppence `ship_root` | `_build_landing` 391-400 | section 6.1, at (-130, gnd, 132) | 1 | T: moves to the heart pad; launch cutscene |
| The Verdict `korr_ship` | 402-403 | frigate x0.42 at (-112, 9, 158), yaw -30°, off the island edge | 1 | S C |
| Maker arches | `Garden.arch` g250-261 | 2 legs 0.9 sq, lintel, gold bands, teal gem; 6 x 7 m (landing one 5 x 6) | 4: (-112,128) 80°, (-78,121) 90°, (-28,132) 60°, (-36,104) 135° | S C (legs) |
| Stone bridge | `_stone_bridge` 409-433 | (-112,127.5) to (-76,119.5), 36.9 m, 4.2 wide, 12 segments, porcelain parapets, 8 teal lamps | 1 | S C |
| Keeper domes | `Garden.dome` g197-216 | porcelain dome on ring, gold tori, glowing door 1.4 x 2.2 at front +Z | 5: lio r4.6 (-63,132) sign WARDEN'S DOME; bramble r4 (-38,136) sign BRAMBLE'S WORKSHOP; homes r3, 3, 3.2 at (-70,110), (-30,115), (-48,94) | S C; returned door points place NPCs |
| Fountain + `_orb` | `_build_terrace` 451-466 | basin r3.4, column 2.6, teal orb r0.6 at local y 3.2 | 1, terrace centre | A: orb bobs. C |
| Keeper lamps | 472-482 | post 2.6 m + teal bulb, ring of radius 9 | 7 (3 of 10 skipped by paths) | S, no light source |
| Bloom Spires | `Garden.bloom_spire` g275-301 | base r3.4, stalk 12 m r1.4-0.9, 4 gold rings, 6 petals 3.4 m on pivots at y 13, core r1.2 at y 14.2, 200 m beam r0.8 | 3 | T A C |
| Siphon clamps (class `Clamp`) | 10-37, 489-511; `Garden.siphon_clamp` g353-365 | 1.6 x 1.2 x 0.8 yellow/black, orange eye, teal ring at local z +0.5 | 6 (2 per spire, 3.4 and 7.6 m up) | T: ripped off by the tether |
| Clamp pumps | 506-508 | 1 x 0.8 x 1 yellow box. The cable the comment promises is **not built** | 6 | S, no collision |
| Living Bridge | `_build_bridge` 561-603 | (-32,102) to (28,42), 84.9 m, 4.4 wide, sags 2 m, 28 segments `Seg0`..`Seg27` | 1 | T A C: grows |
| Harvest ark | `Foundry.dropship` x1.5, 632-636 | at (58,2) on a pad r8 | 1 | S C |
| Yard prefabs | `Twilight.prefab` 637-638 | 9x5x6 ACQUISITIONS at (36,8); 6x4x5 at (32,28) | 2 | S C |
| Crates | `Tidelands.crate` 639-647 | 1.4 x 1.2 x 1.4 | ~7 | S C |
| Floodlights | `Glacier.floodlight` 648-649 | 4.6 m tripod | 2 at (32,36), (68,36) | S |
| Harvest pylons `pylons` | 650-668 | steel mast 12 m at z-2.5, glowing tank `Tank0..2` at y 12, plus a `ShieldGenerator` at z+1 (hp 320) | 3 at (28,44), (80,30), (40,-8) | T C |
| Heartseed tree | `Garden.heart_tree` g304-333 | trunk 26 m r3.6-2.6, 6 roots, 5 boughs, 9 leaf blobs r4.5-7, 14 lights, seed r2 at y 5.5 | 1 at (-50, gnd-0.5, -153) | T C |
| Arena ring, porcelain rail | 680-696 | gold torus r29; rail r30.6, 60 pieces + 15 gold posts, 1.1 m high (collision 2.4) | 1 | S C |
| Arena seal `arena_seal` | 697-707 | 13 x 7 x 0.3 gold hardlight at (-32.4, gnd, -97) | 1 | T C |
| Heart landing pad | 708-711 | stone disc r6, gold torus, at (-66, gnd, -108) | 1 | S, no collision, and smaller than the ship |
| Tether anchors | `tether_anchor.gd`; `_build_routes` 764-798 | rim type: 3.2 m stem + ring r0.6; hang type: 5 petals above the ring | 29 (19 rim, 10 hanging) | A T |
| Maker seeds `seeds` | `Garden.seed_pod` g336-349 | plinth + spinning pod 1.4 m up | 5 | A T |
| People | `_build_npcs` 843-879 | Lio, Bramble, 4 wandering Keepers, Ilsa, Korr; Crane appears after the boss (1609) | 8 + 1 | A |
| Liquidator | `_spawn_liquidator` 964-976 | boss barge, section 6.6 | 1 | A T C |
| Pickups | `_build_pickups` 978-998 | 4 datapads, 17 others | | A |

### 1.5 Nodes gameplay touches (must keep working)
| Node | What happens | Contract |
|---|---|---|
| `ship_root` | `_move_tuppence_to_heart` 1289 sets `global_position` to pad + (0,0,2); launch tweens `position` and `rotation_degrees:x` | root node, meta `body`, child `Smoke` |
| `spires[i]["bud"]` | `rotation.x` 0 -> -0.9 (tween 1.6 s) at 529-535 | 6 Node3D pivots, closed at 0, hinge at petal base, `rotation.y` already set |
| `spires[i]["core"]`, `["beam"]`, `["root"]` | core `material_override`; beam `visible`, `scale` (1,0.01,1) -> 1 | MeshInstance3D typed; beam origin at its centre. The current beam scales up from its middle; an origin at the bottom would make it shoot upward |
| `Clamp` | `tether_point()` = global_position + basis.z * 0.5; `global_position`, `rotation` tweened, then `visible=false`; group `tether_pull` | the model is a child at identity; the ring must sit at local z +0.5 |
| `bridge` children | **every** Node3D child except `bridge_body` is hidden/shown and scaled 0.05 -> 1 in child order, 0.06 s apart (605-626) | one node per segment, origin at the segment centre. No single 85 m mesh, no extra helper nodes under `bridge` |
| `bridge_body`, `arena_seal` | `collision_layer` 0/1; seal `visible` | StaticBody3D |
| `Tank0`..`Tank2` | `get_node_or_null("Tank%d")` on the level root, cast to MeshInstance3D, `material_override` (1464-1467) | must be **direct children of the level** and MeshInstance3D |
| `pylons[i]` | `set_broken(true)`, `broken`, `global_position` | ShieldGenerator |
| `heart["seed"]`, `["lights"][]`, `["root"]` | `material_override` (728-747) | MeshInstance3D each; `root` positions Ilsa (+4,+9), Korr (-5,+10), a datapad and a marker |
| `_orb` | `position.y = 3.2 + sin*0.15` every frame | parent-local; also `_motes`, `_clouds[]` (typed Array[MeshInstance3D], position.x) |
| `seeds[i]` | `.visible`, `get_node("Spin").rotation.y` | child node named exactly `Spin` |
| `anchors` | groups `tether_anchor`; `_face`, `_ring` | see 0.1 C |
| `npcs`, `crane_npc`, `liquidator`, `sun` | moved, freed, respawned on death (1703-1708) | `n.model.rotation.y` is written by `_move_npc` |

### 1.6 Models wanted, ranked
1. **Island underside kit** (3 shapes: big r~36, medium r~20, small r~8; hanging roots, vines, drip stones, veins of teal light). Biggest single change: it makes the islands float. Needs the terrain skirt trimmed, see 1.7.
2. **Heartseed tree** (26 m trunk, sleeping faces suggested in the bark, seed cradle in the roots). 3. **Bloom Spire** with real curled petals. 4. **Lumen tree**, 3 variants, for MultiMesh. 5. **Lumen bloom** set, 4 flowers, for MultiMesh. 6. **Keeper dome** (one shell, scaled 3-4.6). 7. **Living Bridge segment**, 2 variants. 8. **Tether anchor**, rim and hanging. 9. **Maker arch**. 10. **Fountain**. 11. **Harvest pylon** with tank. 12. **Siphon clamp** + pump + hose. 13. **Board harvest ark** (= dropship, 6.3). 14. **Porcelain rail segment + post** and stone bridge segment. 15. **Maker seed** on plinth.
(Keepers are characters: body `_keeper_style` 825-828; porcelain skin (0.93,0.92,0.88), teal helmet (0.35,0.85,0.75), gold boots and gloves, boots glow, scale 0.92-1.12. They need their own robot model, not a human in a helmet.)

### 1.7 Art direction
Think of a porcelain tea set left out in the clouds and slowly overgrown. **Palette:** cream porcelain, warm gold, jade and mint foliage, with blossom pink, butter and sky-blue flowers; teal light is reserved for things Jax can use (rings, doors, bulbs). Board yellow and dead grey exist only in the Yard, so the invasion is obvious from any island. **Light:** late-morning sun, warmer and lower than now (try -38°, energy 1.5, colour (1.0,0.92,0.78)) against a deeper blue top, soft peach near the horizon, SSAO, and a height-fog layer whose top sits just above the cloud sea so the island roots fade into it. **Clouds:** replace the flat white slabs with one displaced or `clouds.gdshader`-style plane lit from the sun side (warm tops, lilac hollows) and 20-30 modelled cumulus heads in a MultiMesh; keep the `_clouds` drift. **Floating:** keep the collision mesh, and build the *visual* mesh without triangles that go below about top - 6 m, then fit the underside models. Falling still works because recovery is by height. **Set dressing:** place by hand or with a per-island quota instead of the 420-dart loop: per 100 m² about 1 tree, 6 bloom clusters, 20 grass tufts, plus clipped hedges, stepping stones, watering cans, little Keeper ladders, wind chimes and stone benches. Keep the existing exclusions (paths 3.5 m, route rims 6 m, pylons 6 m, ark 14 m, spires 6 m, and the whole arena disc r < 29 which must stay flat and empty). The Heart Garden ring between radius 31 and 35 is where hedges, urns and roots belong. **Vista:** the reveal is stepping off the Tuppence's ramp facing north (-Z): the three spires and the Heartseed's crown should line up over cloud, with animated waterfalls falling into mist. After the ending the whole tree, all 14 lights and a slow drift of glowing petals should visibly transform the level: add a warm shift to the sky at `_light_heart`.

---

## 2. EPISODE 10: HAVEN FALLS, VERDANCE (`haven.gd`, 1641 lines; layout `homeland.gd` = class `Homeland`)

### 2.1 The place
Jax's home: a small river town of whitewashed houses with coloured roofs under a waterfall, in a green highland valley, ringed gas giant overhead. A dead company's bankruptcy machine is putting stickers on everything, goat included.
Mood: homely, sunny, silly, then the warmest evening in the game. It shares Episode 1's jungle flora but it is a *lived-in farm valley*, and it is the only level that changes from day to a permanent sunset party.

### 2.2 Lighting and atmosphere (`_build_environment` 97-154; evening `_set_evening` 156-168)
| Setting | Day | Party evening (flag `party`, permanent) |
|---|---|---|
| sky_top | (0.22,0.48,0.78) | (0.25,0.30,0.55) |
| sky_horizon | (0.72,0.85,0.82) | (1.0,0.65,0.42) |
| ground_horizon / ground_bottom | (0.62,0.76,0.70) / (0.12,0.20,0.14) | (0.80,0.55,0.42) / unchanged |
| sky_curve, sun_angle_max | 0.12, 25 | same |
| Ambient (sky) energy | 0.9 | 0.7 |
| Tonemap / glow | Filmic, white 6; glow 0.6, bloom 0.08, threshold 1.0 | same |
| Fog | (0.64,0.80,0.76), 0.003, sky_affect 0.25 | colour (0.90,0.62,0.48) |
| Adjustment | sat 1.10, contrast 1.04 | same |
| Sun | (1.0,0.94,0.82) e1.25 rot (-50,-30,0)°, travels (0.321,-0.766,-0.557) | (1.0,0.70,0.45) e0.9 rot (-16,60,0)°, travels (-0.832,-0.276,-0.481) |
| Shadows | 4 splits, 110 m, blur 1.4 | same |
| SSAO, volumetric etc. | off | off |
| Lanterns `lanterns` | hidden | 30 visible, pulsing ±6% (920-923) |
| Music | ambience `haven` (`amb_jungle` bed), `battle`, `receiver` | `home` |

Sky objects: gas giant `planet` (local var, not kept): sphere r140 at (-420,320,-560), `planet.gdshader` default colours, `light_dir` (-0.5,0.1,0.85), rotation (18,0,-20)°; ring torus 175-230 flattened to scale y 0.02. Neither changes for the evening.
Other lights: depot door omni (1.0,0.8,0.55) e1.8 r10; 4 lien towers (1.0,0.35,0.2) e1.6 r9, teal when hacked; 3 lock generators; 2 Yard floodlights; 5 parcels (1.0,0.6,0.25) e1.2 r6; Tuppence's 3; Receiver core. **None in the square.**

### 2.3 Ground and scatter
- `WATER_H = 0`; south valley ~3 m, north ~7 m, the Ridge (26 m, along `ridge_z(x)` ≈ -8) with one gap at x = -20, edge cliffs to +44 m, extra height in the west behind the falls. River channel along `river_z(x)` ≈ 52 ± 9, half-width 6-10, bed -2.6. Launch field: flat disc r32 at (-86,-122) h7 with a low bank. Flat zones in `Homeland.ZONES`.
- Colour (`homeland.gd:151-175`): lush grass (0.20,0.46,0.16)-(0.32,0.58,0.18), dirt paths, Yard grey, launch field concrete with yellow rings every 8 m, sand near water, grey rock above 16 m or on steep faces.
- Water `_build_water` 250-268: 400 x 400 plane, 60 x 60 subdivisions, `water.gdshader`, y 0 (also under the hills).
- Foliage `_build_foliage` 288-357, seed 1011, **all MultiMesh** through `Foliage.scatter`: canopy trees 300 tries (~190 placed), palms 200 (~135), ferns 900 (~650), bushes 500 (~360), rocks 140 (~110); grass and glow flowers in 64 chunks of 50 m, 200 tries each (~7,700 tufts, ~1,000 flowers), visible to 75 / 90 m. Trunk colliders: canopy r0.8 h14, palm r0.35 h8, rocks above scale 1.3. Swapping the meshes returned by `Foliage.canopy_tree()` etc. upgrades Verdance, Haven, Vesper and the menu together; the material is a ShaderMaterial that reads COLOR, so new meshes need vertex colours.

### 2.4 Inventory
| Thing | Function, lines | Size and look | Copies | Flags |
|---|---|---|---|---|
| The Tuppence | `_build_landing` 373-382 | at (-130, gnd, 152) | 1 | C, no launch cutscene here |
| Board notice | 383-387 | post 2.6 m, yellow board 1.6 x 1.1 (blank) at (-120,136) | 1 | S |
| Vega Courier depot | `Homeland.depot` h214-231 | house 12 x 5.5 x 9, orange roof, sign post 6.5 m with a badge (looks like a basketball hoop, `v03_haven.png`), 4 crates, light | 1 at (-40,114), faces the well | S C |
| Houses | `Homeland.house` h190-211 | plaster box, corner beams, prism roof +2.2 m, door 1.4 x 2.4, 2 glowing windows, flower boxes; front +Z | 5: home_a 8x4.5x6 (-76,92); home_b 7x4x6 (-42,86); home_c 7x4.5x6 (-70,124); home_d 6x4x6 (-54,126); store 8x4.5x7 (-80,108) sign HAVEN GENERAL STORE | S C |
| Well | `_build_haven` 403-412 | stone r1.6, posts, little roof to 4.1 m | 1 at (-56,104) | S C |
| Lamp posts | 417-424 | 3.6 m wood + bulb r0.25, radius 9 | 6 | S, always lit, no light source |
| Festival lanterns `lanterns` | `lantern_string` h268-277; 425-429 | spheres r0.22, 4 colours, 5 per span, **no string between them** | 30 | T A |
| Benches | 430-433 | 2.4 x 0.5 x 0.7 blocks, radius 5 | 3 | S C |
| Bridges | `Structures.bridge` s291-314 | 28 m, 4.2 wide deck, rails 1.1 m, planks; both are **wood**, but the story calls the west one "the old stone bridge" | 2: x -60 and x 15 | S C |
| The Falls | `Homeland.falls` h280-287 | sheet 0.6 x ~(cliff) x 14 at (-183, y, 52.9), 3 foam blobs | 1 | S (not animated) |
| Militia crates | 450-452 | crates at the bridge end | 3 | S C |
| Lien towers | `lien_tower.gd` | 8 m turret: base r1.6, mast, 3 yellow fins, head 1.8 m with twin guns and eye | 3 at (-138,24), (-6,70), (78,34) + `yard_tower` (42,-56) | A T C |
| Lien gate `gate` | `Homeland.lien_gate` h234-250 | pylons 1.4 sq x 10 m, 13 m apart, orange field 13 x 9 | 1 at (-20, gnd, -11.5) | T C |
| Repo dropship | `Foundry.dropship` x1.4 | (68,-76), yaw 30°, on pad r8 | 1 | S C |
| Yard prefabs | 488-489 | 9x5x6 SEIZED ASSETS (48,-84); 7x4x5 (82,-56) (bug 0.1 E) | 2 | S C |
| Seized things | 490-517 | green box = harvester 3x2x4.6 (48,-59.6); blue box = river boat 'Maybe' 2.2x1x5 (82,-61.6); grey cube = generator 2.4³ (66,-89.6); 4 fence posts each | 3 | S C; **they never move or change when freed** |
| Seizure locks `locks` | ShieldGenerator hp 300 | at LOCKS + (0,0,2.2) | 3 | T C |
| Yard crates, floodlights | 518-530 | | ~5, 2 at (44,-52), (84,-52) | S |
| Colony ship Verdance One | `_build_field` 545-558 | tilted-in hull: cylinder 30 m r5-4, nose dome, 3 nozzles, at (-116, +2, -152), yaw 40° | 1 | S C |
| Founders' stone | 559-563 | 2 x 2.6 x 0.8 | 1 near (-61,-102) | S C |
| Arena ring, seal | 544, 564-576 | torus r32; seal 16 x 8 orange at (-63.1, gnd, -95.6) | 1 | seal T C |
| Bailiff's office | `_build_bluff` 583-586 | prefab 6x4x5 + crate at (148,-42) | 1 | S C |
| Lost parcels `parcels` | `Homeland.parcel` h253-265 | box 0.8x0.6x0.6, orange straps, beacon | 5 at PARCELS | A T |
| The Verdict `verdict` | 702-703 / 1273-1274 | x0.42; party (-110, gnd+6, 96) yaw 40°; Yard (34, gnd+9, -40) yaw -40° | 0-1 | created at runtime |
| People | 621-661 | Rina (uses the **hero rig**: `"hero": true`, long crest, lashes, pack, 0.94), Ilsa, Korr, Oona, Dez and Kito (hidden until the party), 4 wanderers | 10 | A T |
| Receiver | `_spawn_receiver` 759-771 | walker boss, home (-86, 7, -140) | 1 | A T C |

### 2.5 Nodes gameplay touches
| Node | What happens | Contract |
|---|---|---|
| `lanterns[i]` | cast to MeshInstance3D; `visible`; `scale = Vector3.ONE * (1 ± 0.06)` every frame at the party | MeshInstance3D whose unscaled mesh is the right size (its build-time scale is overwritten) |
| `gate["field"]` (MeshInstance3D), `gate["body"]` | `visible`; `collision_layer` 0/1 | the pylons stay. The field should be its own mesh, `shield.gdshader` suits it |
| `towers[i]`, `yard_tower` | `hack_point()` = `_head.global_position`; `set_hacked`; `_eye.material_override`; `_head.rotation.y`; muzzle at head-local (0,-0.1,1.9); hack port on the back of the head (0,0,-0.95), dialogue says so | keep head pivot at y 7.0, eye its own node |
| `locks[i]`, `parcels[i]` (`Spin`, `visible`) | as Seren | |
| `arena_seal` | visible + layer | |
| `sun`, `env`, `env.sky.sky_material` | `_set_evening` casts to **ProceduralSkyMaterial** | if you change the sky material type, rewrite `_set_evening` (161-164) |
| `ship_root` | position read for checkpoints (`+(0,0.5,-11)`), Ilsa (+4,0,-6), hatch (0,0.5,-8.5) | |
| `verdict` | null check decides whether it is created | |
| `receiver` | freed and respawned on death (1626-1631); wreck stays after | |
| `doors[key]` | NPC positions come from the door point and the direction to the well | house front must stay +Z at `size.z/2` |

### 2.6 Models wanted, ranked
1. **House kit** (one modular cottage: thatched or shingled roof with sag and overhang, chimney, shutters, flower boxes; 3 sizes; recolour by material name `roof`). 2. **Vega Courier depot** with a proper winged-parcel sign, roller door, parcel conveyor and Tuppence spare parts. 3. **The Falls**: animated water sheet, rock lip, mist. 4. **Canopy tree and palm** (shared with Episode 1). 5. **Lien tower**. 6. **Seized harvester, boat 'Maybe', generator** (three real props instead of three boxes, each with a Board sticker). 7. **Colony ship Verdance One**, overgrown. 8. **Stone bridge** (west) and plank bridge (east), same deck and rails. 9. **Festival lanterns + strings + bunting**. 10. **Well**. 11. **Lien gate pylon**. 12. **Board prefab** (shared by Seren, Meridian, Vesper). 13. **Repo dropship** (6.3). 14. **Lost parcel** (match the `parcel` pickup). 15. **Lamp post, bench, crate set, notice board, founders' stone**; and Marta's goat.

### 2.7 Art direction
This is where the audience should feel "I would live here". **Palette:** fresh spring greens, honey dirt, limewash walls and four strong roof colours (Vega orange belongs to the depot alone), dark timber, wild pink and blue flowers. Board machines are the only yellow-and-gunmetal things and should look *stuck on*: notices nailed to trees, stickers on doors, barcode tags on fence posts. **Day light:** keep the sun direction, add SSAO, warm the sun a little and cool the shadows, thin the valley fog (0.003 -> about 0.0018) and use height fog in the river cut and at the foot of the falls. **Water:** give the falls a scrolling, tapering shader with foam and a mist particle emitter, plus a faint rainbow; it is the town's name and the first thing on the skyline from the landing meadow. **Set dressing:** vegetable plots, washing lines, a jetty and canoe (Old Tam), chickens or goats, a mill wheel, laundry, hay, milk churns; stone kerbs and a paved square within 14 m of the well; dirt path edges with tufts. **Evening:** this is the finale of the series, so spend here. Put 6 warm omnis (about (1.0,0.72,0.42), energy 1.6, range 9) on the lamp posts and 6 soft coloured ones along the lantern strings, only when `party` is set; raise ambient to about 0.9 with a violet tint; add a bonfire near the well, long tables, bunting, fireflies, and window glow at 2.5. Show the freed harvester, boat and generator back in town (use the `lock_%d` flags) and hide them in the Yard. Keep the arena disc r < 32 and the road gap clear. **Vista:** gas giant over the falls; make its ring read by lighting it from the same side as the sun, and give it an evening tint.

---

## 3. EPISODE 11: VESPER (`vesper.gd`, 1513 lines; layout `stormfront.gd` = class `Stormfront`)

### 3.1 The place
A red-dust moon under a storm that has not stopped for 300 years, with flat-topped mesas standing out of lightning-swept flats. A tiny, stubborn family weather station on one mesa; storm pirates in repainted Board gear on another.
Mood: big weather, adventure-serial, brave little lights in the dark. It is the only vertical level (glide up vents to the mesa tops), the only one with rain and hostile sky, and the only one whose sky changes for good when you win.

### 3.2 Lighting and atmosphere (`_build_environment` 104-145, `_set_sky` 147-174, `_storm` 841-866, `_stormbreak` 1336-1356)
| Setting | Storm (default) | Clear (flag `stormbreak`) |
|---|---|---|
| sky_top / sky_horizon | (0.12,0.13,0.20) / (0.36,0.34,0.42) | (0.22,0.42,0.75) / (0.95,0.75,0.55) |
| ground_horizon / ground_bottom | (0.30,0.26,0.28) / (0.10,0.08,0.08) | (0.80,0.60,0.45) / (0.30,0.20,0.15) |
| sky_curve | 0.20 | 0.14 |
| Ambient energy | 0.75 | 0.95 |
| Fog colour / density | (0.34,0.33,0.40) / 0.007 | (0.90,0.72,0.55) / 0.0025 |
| **fog_sky_affect** | **not set = 1.0: hides the whole sky (0.1 A)** | same |
| Saturation / contrast | 0.90 / 1.05 | 1.12 / 1.05 |
| Sun colour, energy | (0.75,0.78,0.90), 0.75 | (1.0,0.85,0.65), 1.3 |
| Sun rotation; light travels | (-55,-20,0)°; (0.196,-0.819,-0.539) | (-28,40,0)°; (-0.568,-0.469,-0.676) |
| Tonemap / glow | Filmic, white 6; glow 0.7, bloom 0.1, threshold 1.0 | same |
| Shadows | 4 splits, 110 m, blur 1.4 | same |
| SSAO, volumetric | off | off |
| Rain `rain` | 700 streaks, follows the player at +18 m (831) | `emitting = false` |
| Ambience / music | `vesper` | `vesper_clear` / `home` |

Runtime: (1) sheet lightning every 4-9 s adds up to +1.2 ambient and +0.8 sun energy for 0.2 s, **writing absolute values** `0.75 + ...` each frame while it flashes (852-853); (2) on the flats a strike lands near Jax every 7-11 s plus 3 s per freed anchor; (3) after the boss, a 6 s parallel tween to the clear values, then `_set_sky(true)`. `sky_curve`, `ground_bottom_color` and saturation are not tweened, so they snap at the end. If you change the storm ambient or sun energy, change 852-853, 1347-1355 and `_set_sky` together.
Planet: sphere r160 at (520,300,-480), rotation (-10,30,25)°, `light_dir` (0.6,0.2,0.75). The comment says "banded blue storm giant", but no colours are set, so it uses the shader's default **orange and plum**, the same as Haven's gas giant. Set `color_a`/`color_b` to blues.
Other lights: station door omni (1.0,0.85,0.6) e1.6 r12; 4 station lamps (Oriel's pearl lamps, e1.1 r8); 5 sondes (0.45,0.85,1.0) e1.2 r6; 6 ShieldGenerators; 2 Corsair floodlights; Tuppence's 3; Thunderhead core. **The vents have no lights.**

### 3.3 Ground and scatter
- `FLOOR_H = 0` with 1-2 m dunes. Mesas `MESAS` (centre, radius, top): Stormwatch (-120,120) r30 h20; Needle (-20,140) r11 h34; Anvil (110,70) r15 h40; Spindle (20,0) r12 h30; Corsair (110,-100) r28 h22; Gallows (155,150) r13 h26; pinnacles (60,140) r6 h24, (-150,-10) r7 h26, (-40,-150) r6 h22. Cliffs drop over 5 m (2 grid cells), so mesa edges look melted. Ramps: (-100,106)->(-64,80) and (92,-86)->(60,-58), 7 m wide. The Eye: flat disc r30 at (-100,-110), wall 14 m, open to the +X+Z side (45°). Edge cliffs +48 m.
- Colour (`stormfront.gd:173-195`): red dust (0.60,0.34,0.22)-(0.68,0.42,0.27); banded strata above 5 m; pale caprock and olive storm-grass on the tops; Eye floor blue-grey with cyan rings every 7.5 m.
- No water visible (`WATER_H -30`).
- Foliage 278-344, seed 1112, MultiMesh: rocks ~355 of 420 tries (scale 0.7-2.8, tinted red, colliders above 1.6); bushes ~220 of 260; grass ~5,900 and blue glow lilies ~580 in 64 chunks.

### 3.4 Inventory
| Thing | Function, lines | Size and look | Copies | Flags |
|---|---|---|---|---|
| The Tuppence | `_build_stormwatch` 390-399 | (-134, gnd, 132) | 1 | C, no launch cutscene |
| Stormwatch station + `spinner` | `Stormfront.station` f219-244 | hut 12x5x9, steel roof, blue light strip, 8 m mast, 3-cup anemometer, red beacon | 1 at (-112,110), yaw 135° | A C |
| Sheds | `Twilight.prefab` 404-405 | 6x3.5x5 SONDE SHED (-128,104); 5x3x4 (-98,118). Board prefabs used as civilian sheds | 2 | S C |
| Weather mast | `Stormfront.weather_mast` f247-265 | lattice 3.2 m wide, 9 m, deck 5x5, orange trim, flag | 1 at (-102,132) | S C; `mast_deck` is a mission target |
| Pearl lamps | 409-411 | | 4 around the station | S |
| Vents `vents`, `eye_vents` | `updraft.gd` | rock collar, grate, base ring, translucent column, 5 rising rings, 8 streaks. Radius 3.2 (mast 2.8, Eye 3.4), height = mesa top + 7 (mast 13, Eye 22) | 12 (1 mast, 3 anchors, 3 pinnacles, 1 Gallows, 4 Eye) | A T, no collision. 23 meshes each |
| Storm anchors `anchors` | `Stormfront.storm_anchor` f269-286 | plinth r3.2, brass rod 15 m, 4 coil pairs, tip r0.5 at 16.4 | 3 (Needle, Anvil, Spindle; offset +1.5,+1.5) | T C |
| Storm taps `taps` + cable | 445-461 | ShieldGenerator hp 260 + straight box cable | 3 | T |
| Corsair stores, crates, pad, floodlights | `_build_corsair` 467-482 | prefabs 8x4.5x6 (100,-108), 6x4x5 (106,-88); pad r6 (96,-94); ~5 crates; 2 lights (126,-84), (126,-116) | | S C |
| Jetty | 483-491 | timber 14 x 6 from (132, 21.8, -104) toward +X, 8 piles 6 m | 1 | S C |
| Squall Queen `squall_queen` | `Stormfront.airship` f289-319 | x0.9 at (156, 30, -104), yaw 90° (nose +X) | 1 | T A, **no collision** |
| Mooring clamps `clamps`, `mooring_lines` | 493-509 | ShieldGenerators hp 280 at (128,-92), (132,-106), (126,-120); box lines | 3 + 3 | T |
| Quartermaster's hut | `_build_gallows` 514-518 | prefab 6x4x5 at (151,154), 2 crates | 1 | S C |
| Stormwell `stormwell_glows` | `Stormfront.stormwell` f338-350 | steel ring r6-7.2, brass ring r3-3.6, 8 spokes, 8 glow strips, core dome r1.4 | 1 in the Eye | T, **no collision** (Jax walks through the core) |
| Arena seal | 535-545 | 16 wide x 10 blue at the 45° gap | 1 | T C |
| Weather sondes `sondes` | `Stormfront.sonde` f322-335 | box 0.6 + balloon r0.55 + beacon | 5 | A T |
| Lightning | `Stormfront.lightning` f354-386 | ring marker shrinking, then a straight 60 m box with one fork, 0.25 s | runtime; also used by the Thunderhead | hurts |
| Verdict | `_korr_arrives` 1206-1212 | (88, 31, -116) yaw -30° | 0-1 | runtime |
| People | 574-607 | Hollis (old, bun, goggles), Wren (kid, 0.85, pack), Korr (hidden first), Ossian, Lark | 5 | A |
| Thunderhead | `_spawn_thunderhead` 682-695 | storm saucer, 6.7 | 1 | A T C |

### 3.5 Nodes gameplay touches
| Node | What happens | Contract |
|---|---|---|
| `spinner` | `rotation.y += 6 rad/s` (1.5 after the storm) | Node3D pivot |
| `anchors[i]["glows"]` | `Array[MeshInstance3D]`, `material_override` = cyan glow | dark coil insets + tip as separate nodes |
| `anchors[i]["root"]`, `["top"]` | cable end at root + 3 m; bolt FX at `top` | tip at root + 16.4 |
| `taps[i]` meta `cable` | `set_meta("cable", node)`; `visible = false` | keep the meta if you model a hose |
| `mooring_lines[i]` | `Array[MeshInstance3D]`, `visible = false` | |
| `squall_queen` | tween `global_position` + (70,60,-30) and `rotation:z` 0.25 over 9 s, then hidden; hidden at load if already freed | root must carry everything (label too) |
| `stormwell_glows` | `Array[MeshInstance3D]`, `material_override` | 9 nodes |
| `vents`, `eye_vents` | group `updraft`; the player reads `radius`, `height`, `active`, `global_position`; the boss calls `set_active(false/true)`; death re-enables all | visuals must read clearly as on or off |
| `mast_deck` | landing within 3.4 m of it completes a mission stage | deck top at mast base + 9.25 |
| `rain`, `sun`, `env`, sky material | see 3.2; sky cast to ProceduralSkyMaterial (148, 1345) | |
| `sondes[i]` | `Spin`, `visible` | |
| `arena_seal`, `clamps`, `npcs["korr"].visible`, `verdict`, `thunderhead` | as the other levels | |

### 3.6 Models wanted, ranked
1. **Squall Queen** (6.4). 2. **Storm anchor**: Builder lightning rod with floating coil rings. 3. **Stormwatch station**: hut, wind instruments, storm shutters, orange windsock. 4. **Vent** collar and grate, with a real air-column shader. 5. **Stormwell** ring machine. 6. **Mesa cliff kit**: caprock lips, overhangs and talus boulders to ring the edges and hide the soft cliff. 7. **Weather mast**. 8. **Syndicate storm tap** and mooring clamp (red-painted version of the ShieldGenerator). 9. **Red-rock set** (hoodoos, arches, balanced rocks) for MultiMesh. 10. **Jetty and dock crane**. 11. **Syndicate store sheds** (Board prefab, red over yellow, patched). 12. **Weather sonde + balloon**. 13. **Civilian sonde shed**. 14. **Storm lamp** (replace Oriel's coral pearl lamp). 15. **Wind-bent storm grass, tumbleweed, storm lily**.

### 3.7 Art direction
Before the win it should feel huge and electric, never gloomy or frightening. **Palette, storm:** plum and slate cloud, brick-red rock, and small pools of amber lamplight at the station, cyan Builder light, Syndicate crimson. **Sky:** fix 0.1 A first; then a layered cloud ceiling (a dome or large plane using an extended `clouds.gdshader`, dark violet with brighter rims, moving fast) with sheet lightning *inside* it: drive a `flash` uniform from `_flash` (851) as well as the ambient. A slow vortex over the Eye, visible from every mesa, gives the level its landmark. Add wind: dust streamers across the flats, flags, bending grass (`foliage.gdshader` has `sway`), rain slanted harder, and puddle sheen by lowering ground roughness on flat tops. **Lightning:** use jagged branching bolts (6-8 segments, 2-3 forks, two flickers) and a ground scorch decal; keep the ring, its 1.4 s timing and radius, because players read those. **After stormbreak:** the payoff of the episode. The cloud dome should tear open from the Eye outward over the 6 s tween, revealing deep blue, a golden low sun with a visible disc, long shadows of the mesas, the blue storm giant, drifting pollen instead of rain, rainbows, and storm-grass turning green-gold; consider a `clear` tint on the grass MultiMesh material. **Layout stays:** mesa tops must stay flat and open near the vents (landing), the flats must keep visible gaps between rocks (lightning dodging), and the Eye disc r < 30 empty. **Vista:** from the station door, the Needle, Anvil and Spindle rods should be silhouetted with cyan tips once freed: put a small light on each tip in `_wake_anchor`.

---

## 4. TITLE SCREEN (`menu.gd`)
- Environment 19-38: sky top (0.12,0.28,0.55), horizon (0.95,0.65,0.45), ground (0.10,0.15,0.10) / (0.85,0.60,0.45); ambient from sky (default energy 1.0); Filmic (white default); glow 0.8; fog (0.85,0.65,0.55) density 0.008 with **sky_affect 1.0 (flat sky, bug A)**. Sun (1.0,0.75,0.55) e1.3 rot (-18,60,0)°, shadows on.
- Scene: squashed sphere hill r60; Tuppence at (0,-0.6,0) **yaw 200°** with her smoke still on; 120 plants in a ring 14-55 m (30 each of canopy tree, palm, fern, flower) as MultiMesh; planet r120 at (-300,160,-420). Camera orbits at radius 20, height 5.5 ± 0.8, 0.06 rad/s, looks at (0,3.5,0), far 900. `ship` is stored but never used after that.
- UI 103-146: gradient on the left 60%, title 92 px orange, subtitle "EPISODE 1 - VERDANCE" (now wrong for an 11-episode game), buttons 380 x 58.
- Direction: this is the Tuppence's beauty shot, seen from every side in close-up. Golden hour on a cliff over the jungle, ramp down with the warm bay light on, Jax sitting on the ramp and Pip hovering, a kettle and a parcel stack. Offset the look-at so the ship sits in the right 55% of the frame, clear of the menu. Later: pick the backdrop from `Game.location`.

---

## 5. FLIGHT (`flight.gd`, 878 lines)

### 5.1 How it works (units and axes)
- The ship flies toward **-Z**. `ship.position = (pos2.x, pos2.y, -dist)`. `SPEED 62` m/s (x1.35 boost), course 2,860 m plus 80, so about 47 s, or 35 s boosted. `BOUNDS` ±16 x ±9.
- Hostiles live in lane coordinates (x, y, ahead); world = `(x, y, -dist - ahead)`. Hit tests are 2D in x,y plus a sweep in `ahead`; **no physics bodies are used**.
- Camera: position `ship + (0,3.6,10.5)`, looks at `ship + (0,3,-40)`, fov 62, far 2000. **The player sees the ship's back for the whole sequence.** Arrival camera: `ship + (-6,3.5,12)`.
- States: intro (2 s) -> fly -> jump (3.5 s, speed to 900, fov to 110) -> jumping -> arrive (11 s; 9 s for the first leg) -> end.
- Legs: `Game.flags["flight_leg"]` in verdance, halcyon, tessaly, solenne, embrys, oriel, kaldra, meridian, seren. `board_legs` = kaldra, meridian, seren use Board yellow (1.0,0.78,0.2); the others Krell red (1.0,0.3,0.2) (`_faction_color`). There is **no Vesper leg**: Haven and Vesper only fade (`_travel`).

### 5.2 Environment (`_build_space` 92-237)
| Setting | Value |
|---|---|
| Background | flat colour (0.01,0.015,0.035), identical on all 9 legs |
| Ambient | colour (0.35,0.40,0.55), energy 0.6 |
| Tonemap / glow | Filmic; glow 1.0, bloom 0.15, threshold default |
| Fog, SSAO | off |
| Sun | (1.0,0.9,0.8) e1.4 rot (-30,40,0)°, travels (-0.557,-0.5,-0.663): lights the ship from behind, right and above, good for the rear view. **Shadows off** |
| `Stars` | MultiMesh, 1400 tiny spheres at 800 m, follows the camera. Looked up by name every frame (416) |
| `Verdance` | departure planet r380 at (0,-520,250), never visible (0.1 J). Looked up by name (716) |
| `planet` | destination r150 x 1-2.2, hidden until arrival, then ship + (60,-40,-700) |
| `dust` | MultiMesh 300 boxes 0.05 x 0.05 x 1.6; `_jump` writes `dust.multimesh.mesh.size` (689, 705), so the mesh **must stay a BoxMesh** or those lines must change |
| `Station` | first leg only (751-758): torus 26-30, axle 60, 6 lamps |

### 5.3 Objects
| Thing | Lines | Detail | Contract |
|---|---|---|---|
| Rocks `rocks` | 263-274 | 80 spheres r0.8-2.4 over 2.8 km, 1 in 4 ice-blue | `rk[0]` typed MeshInstance3D: `rotate_y`, `visible`; hit when centre distance < radius + 1.4 |
| Raiders | `_raider_model` 276-292 | section 6.5 | `node.rotation = (0, PI, bank)`, `position`, `queue_free` |
| Waves | 20, 310-321 | at 260 m: 3; 820: 3; 1380: 4; 1900: 2 (12 total). Spawn 240-312 m ahead and 14 m high, settle 22-32 m ahead, leave after 12 s |  |
| Gunship | `_spawn_gunship` 323-353 | appears at 2150 m, 320 ahead, closes to 62 | section 6.5 |
| Player shots | 497-555 | from x ±0.9 alternating, y 0, 2 m ahead; 0.14 s apart; 190 m/s; box 0.12 x 0.12 x 2.2 cyan glow; raider hit radius 2.4, 3 hits; turret hit radius 2.2, 6 hits | no muzzle flash today |
| Enemy bolts | 646-664 | red glow sphere r0.45, 28 m/s relative; hit radius 1.8 | must stay round and bright so they can be dodged |
| Flames | 245-248, 459-461 | nodes `Flame-1`, `Flame1`; cylinder r0.25 -> 0.02, 2.2 long; `scale.y` 1-1.75 | `ship.get_node("Flame%d" % side)`; origin at the middle, length along local Y |

### 5.4 Art direction
Space is currently black, with dots. Give each leg its own sky (a nebula sky shader with 2-3 colours per leg, already implied by the planet colours at 155-221), and make the journey visible: the departure planet large at the lower left, sliding back; the destination a small bright disc ahead that grows. Use the leg's story for set dressing outside the lane (|x| > 24 or |y| > 15): a freighter wreck (halcyon), ice shards (tessaly), the Veil's light curtain (solenne), slag and embers (embrys), pearl moonlets (oriel), ring fragments (kaldra), Builder road beacons (meridian), cloud-islands (seren). Modelled asteroids in 4 shapes; streaked stars and a light tunnel for the jump; turn sun shadows on (one split, 60 m) so the ship shades herself; muzzle flash, tracer glow and a small ship recoil per shot; a hull-hit shield shimmer with `shield.gdshader`. Keep enemy bolts the reddest thing on screen.

---

## 6. SHIPS

### 6.0 Every place a ship is built
| Ship | Builder | Where (scale 1 and yaw 0 unless noted) |
|---|---|---|
| **Tuppence** | `Structures.ship(parent, pos, yaw_deg)` `structures.gd:18-87` | jungle:339 (-8,gnd,140) *no +2 offset*; halcyon:250 pad (0,20,114); tessaly:388 (0,gnd,152); solenne:420 (10,gnd,152); embrys:383 (-110,gnd,152); oriel:447 (-118,gnd,150); kaldra:376 (-130,gnd,142); meridian:323 (-130,gnd,142); seren:393 (-130,gnd,132), later (-66,gnd,-106); haven:375 (-130,gnd,152); vesper:392 (-134,gnd,132); menu:54 (0,-0.6,0) yaw 200°; **flight:242 scale 0.35, yaw 180°, offset (0,-0.77,0)** |
| **The Verdict** (Korr's ship) | `Tidelands.frigate(parent,pos,yaw,s)` `tidelands.gd:281-300`, always **s = 0.42**, plus a separate label at local (0,13,0) | landed: oriel:456 (-100,gnd-1.2,154), kaldra:384 and meridian:331 (-110,gnd-1.0,146), all yaw -20°. Hovering: seren:402 (-112,9,158) -30°; haven:1273 (34,gnd+9,-40) -40°; haven:702 (-110,gnd+6,96) 40°; vesper:1209 (88,31,-116) -30° |
| Krell frigates | same, **s = 0.75** | oriel:589, three moored at the piers, y -1.6 |
| Board/Krell dropship | `Foundry.dropship(parent,pos,yaw,s)` `foundry.gd:315-332` | kaldra:531-532 two at 0.9 (20°, -15°); meridian:476 0.9 (15°); **seren:635 1.5 "Harvest Ark 3"** (-30°); haven:486 1.4 (30°) |
| Squall Queen | `Stormfront.airship` | vesper:492, 0.9, yaw 90° |
| Raiders | `flight.gd:_raider_model` | flight only, 12 per leg, scale 2.4 |
| Gunship / "Board picket" | `flight.gd:_spawn_gunship` | flight only, 1 per leg, scale 1.6 |
| City skiffs | inline, `halcyon.gd:198-216` | 10 circling Port Halcyon |
| Liquidator (Crane's barge) | `liquidator.gd:_build` 94-158 | Seren boss |
| Thunderhead (Vex's saucer) | `thunderhead.gd:_build` 71-138 | Vesper boss |
| Colony ship Verdance One | inline, `haven.gd:545-558` | Haven, wreck |
| Colony ship Wayfarer | one hull plate, `solenne.gd:428-430` | Solenne |

**Does not exist:** Ilsa has no ship of her own; she travels on the Tuppence (she stands at `ship_root + (4,0,-6)`). Crane's flagship *the Ledger* (gold hull, in orbit) is only talked about; building it as a sky silhouette for Kaldra, Meridian and Seren would be new work. Vex mentions "skiffs" but the reinforcements are ordinary enemies.

### 6.1 THE TUPPENCE

**Contract**
- Signature stays `static func ship(parent, pos, yaw_deg) -> Node3D`. Root is a plain Node3D whose `position`, `global_position`, `rotation_degrees:x` and `scale` are written from outside.
- `root.get_meta("body")` must return a node; that node must have a child named exactly **`Smoke`**. Ten levels free it with `get_node_or_null`; `flight.gd:244` uses plain `get_node` and will crash if it is missing. Only the jungle and the menu keep the smoke.
- **Nose +Z, up +Y, ground at y = 0, origin under the middle of the main hull.** Ramp at the back (-Z).
- Current size: 14.95 m nose to nozzles (z -5.55 to +9.4) and 16.7 m including the lowered ramp; wingspan 14.4 m; height 7.0 m at the fin; belly 2.2 m up.

| Part (current primitives) | Centre | Size / notes |
|---|---|---|
| Main hull, cream | (0,3.5,0) | 4.2 x 2.6 x 9.0 (z -4.5..4.5, y 2.2..4.8) |
| Orange belt | (0,2.8,0) | 4.25 x 0.5 x 9.05 |
| Forward hull | (0,3.3,6.0) | 3.4 x 2.0 x 3.6, pitched -6° |
| Nose wedge | (0,3.1,8.6) | wedge 3.4 wide x 2.6 tall x 1.6 deep, tip at z **9.4**, y 1.8..4.4 |
| Canopy, blue glass | (0,4.5,5.6) | ellipsoid ±1.5, ±0.9, ±2.25 |
| Roof stripe | (0,4.85,-0.5) | 4.3 x 0.25 x 7 |
| Tail fin, orange | (0,5.6,-3.0) | 0.5 x 1.8 x 3, raked back 20°, top y 7.0 |
| Wings | (±4.3,3.4,-1.0) | 5.0 x 0.35 x 3.6, tips droop 8°; orange tips at ±6.4, end at x ±7.2 |
| Engines | (±2.6,3.0,-3.6) | r0.9, length 3.6 (z -5.4..-1.8), orange intake ring at z -2.2, cyan disc r0.7 at z **-5.45** |
| Legs | (±1.6, 0..2.3, -2.5 and 3.0) | r0.15, feet 0.8 square |
| Ramp | (0,1.15,-5.9) | 2.6 wide, 3.4 long, 36°: top edge (y 2.15, z -4.5), foot (y 0.15, z -7.3) |
| Cargo doorway | (0,3.4,-4.48) | 2.6 x 2.0 flat warm glow |
| Names | "TUPPENCE" on the +X side (2.16,3.8,1); "STARLINE COURIERS" on the -X side | Starline is Jax's employer in Episode 1 (`jungle.gd:990`); Vega Courier Co. is the family firm |
| Lights | red omni at -X wingtip, green at +X; warm (1.0,0.8,0.6) e1.5 r6 under the tail | Port is +X when the nose is +Z, so the colours are swapped compared with real craft: red should be +X |
| Collision (StaticBody `body`) | boxes: hull (4.2,2.6,9)@(0,3.5,0); nose (3.4,2,3.6)@(0,3.3,6); wings (13,0.4,3.6)@(0,3.3,-1); ramp (2.6,0.2,3.4)@(0,1.15,-5.9) rot -36° | keep these exactly. Jax can walk under her and up the ramp to the doorway |

- Positions other code assumes: hatch prompt at ship + (0,0.5,-8.5); rest prompt 3 m to its +X side; player start ship + (0,0.5,-11); Ilsa at ship + (4,0,-6); Korr in Embrys at ship + (-4,0,-6). Keep the ground behind the ship clear to z -12, and nothing solid within 1 m of (±4, 0, -6).
- Launch cutscene (9 levels): camera at ship + (18,6,-14) (jungle (20,5,-16)), so the port rear quarter is the framing. 2.2 s lift of 8 m with -8° pitch, then 3 s climb out. See 0.1 B for the turn.
- Seren second landing: nose tip is about 30 m from the arena centre and hangs over the 1.1 m rail at 30.6 m. Do not make the nose longer than z +9.4 or lower than y 1.8 there. On launch she passes the tree at z -153 with x -73..-59 and y about 41-48, which **clips the west side of the crown** (blobs reach x -65, y about 39-54). Bend that launch path about 20 m to the west (-X), or shape the new crown to clear it.
- Flight pose: root scale 0.35, yaw 180°, shifted down 0.77 so the belly line sits on y 0. Model position = `(±x/0.35, (y+0.77)/0.35, forward z/0.35)`. So shots leave from model **(±2.57, 2.2, 5.7)**: put the gun muzzles there. Engine centres land at flight (±0.91, 0.28, 1.94), while flames are at (±0.9, 0.0, 2.4): move the flames to y 0.28.

**Proposed glb parts** (`tuppence.glb`, origin and axes as above; origins at hinges):
`Tuppence_hull`, `Tuppence_glass`, `Tuppence_cockpit` (seats, dash, bobble-head), `Tuppence_ramp` (hinge at (0,2.2,-4.5); 0° = shut, about 126° swing to the lowered pose. The lowered ramp is 3.4 m long but the doorway is 2 m and the hull 2.6 m tall, so it needs a folding or sliding outer section `Tuppence_ramp_tip`), `Tuppence_gear_fl/fr/rl/rr` (hinge at y 2.2), `Tuppence_engine_l/r` (origin at engine centre, so they can tilt for hover), `Tuppence_nozzle_l/r` (glow only), `Tuppence_flap_l/r`, `Tuppence_door_glow` (bay interior light panel), `Tuppence_guns`, empties `Jet_l`, `Jet_r`, `Gun_l`, `Gun_r`, `Nav_l`, `Nav_r`. The left/right suffix should mean the ship's own left (+X) so nobody has to guess.
Give it a small script with `set_landed(bool)`, `set_throttle(0..1)` and `set_ramp(0..1)`. Landed is the default. `flight.gd` calls `set_landed(false)`; the launch cutscene raises the ramp and gear during the 2.2 s hover.

**Brief.** A chubby, well-loved delivery van that thinks it is a falcon. Rounded, slightly toy-like hull with a big friendly cockpit bubble for eyes, a small beak of a nose, stubby gull wings that droop at the tips like a bird settling, and a proud raked tail fin. Cream enamel over warm primer, worn at the edges, with sun-faded Vega orange on the belly band, wingtips, fin and engine rings, brass fittings that match Pip, and one navy replacement panel nobody ever repainted. TUPPENCE hand-lettered on the port side with a painted tuppence carrying a parcel; STARLINE COURIERS stencilled on the starboard side and half scratched off (from Episode 10 a hand-painted VEGA & CO. over it would be a lovely touch, driven by the `series_complete` flag). Ten little planet stickers by the hatch, one for each world landed on.
**The back is her face**: players see it on every walk home and through every second of flight. Two fat round engines with orange cowls, layered petal nozzles and a real cyan burner cone; between them a rounded cargo doorway with visible depth (a 1.5-3 m deep bay behind the unchanged collider: netted parcels, a hammock, a mug on a hook, a warm bulb) instead of a flat yellow square; a ribbed ramp with chevrons and boot scuffs. Closed in flight, the ramp becomes a round-cornered tail door with a number plate (e.g. "RUSH 1") and two small red tail lamps.
Budget: about 30-40k triangles, one 2K texture set or vertex AO plus tiling detail; at most 6 materials (cream, orange, metal, dark, glass, glow). Idle life when landed: ticking heat shimmer at the nozzles, nav lights blinking, antenna sway.

### 6.2 THE VERDICT AND KRELL FRIGATE
**Contract:** `frigate()` returns a Node3D, nose **+Z**, ground at y 0, uniform scale. Unscaled: hull 9 x 4 x 30 at y 6 (y 4..8); bridge block 7 x 3 x 10 at (0,9,4); yellow belt 9.2 x 1 x 30.2 at y 6.5; lit bridge window 4 x 1.2 x 4 at (0,10,8.5); droop wings to x ±11.4 at z -6; engines r1.6 at (±3,6,-16), back end z **-18.5**; 4 struts r0.3 from y 0 to 4 at x ±3.5, z -8 and +6. Collision: one box 9 x 8 x 30 at y 6.
At 0.42 the Verdict is **14.1 m long, 9.6 m wide, 4.5 m tall**, about the Tuppence's size. At 0.75 the Oriel frigates are 25 m.
Watch the lifts: landed Verdicts are sunk 1.0-1.2 m, so the struts are mostly buried and the effective ground plane is model y **+2.4** (Kaldra, Meridian) or **+2.9** (Oriel). Either put real feet at that height or set those lifts to 0. `korr_ship` is tweened in three launch cutscenes, and Korr stands at ship + (-6,0,4).
**Make two models.** *Krell frigate:* blunt, bolted, brutal slab with a chin and a yellow company stripe; big enough detail for 25 m. *The Verdict:* the same frame, decommissioned: logos burned off to bare metal (canon, `oriel.gd:455`), charcoal with one gold stripe, asymmetric bounty-hunter gear (grapple, brig pod with a tiny barred window and Vance's face for later episodes, tally marks), long low predatory nose, tidy and severe next to the messy Tuppence. Name in small gold letters on the bow instead of the floating label. Two poses by flag: `landed` (feet down) and `hover` (gear up, four belly thrusters glowing amber, slow 0.2 m bob) for Seren, Haven and Vesper.

### 6.3 BOARD DROPSHIP / HARVEST ARK
**Contract:** returns Node3D, nose +Z, pad surface about y 0 (callers lift 0.3 onto a pad). Unscaled hull 6 x 3.4 x 14 at y 3.2; yellow band; glass block at (0,4.6,5); wings folded *up* 25°, tips x ±7.3, y 5.3; 4 pods r0.9 x 1.6 at (±3.6,1.4,-4 and +4), whose undersides float at y 0.6 with nothing touching the ground. Collision box 6 x 5 x 14 at y 2.8. Static everywhere. Nothing opens, though enemies are said to beam back to it.
Sizes: 0.9 = 12.6 m; 1.4 = 19.6 x 20.3 m; 1.5 = 21 x 21.8 m.
**Brief:** a smug corporate cargo beetle: hunched back, yellow safety chevrons, folded wing-cases, squat landing claws, a chin loading ramp with rollers. For Seren the **ark** should be a variant with a glass belly tank that glows teal while the pylons run and goes dark when all three are down (`_on_pylon_down`), with hoses to the three pylons; for Haven, a **repo** variant with a car-carrier rack and barcode stickers. Side text on the hull replaces the floating labels.

### 6.4 SQUALL QUEEN (airship)
**Contract:** `airship()` returns a Node3D, nose +Z, origin at gondola-roof level; the caller sets yaw 90° and scale 0.9. Unscaled: envelope ellipsoid 14 x 11.2 x 36.4 centred y 6; 5 crimson bands; 3 tail fins at z -17 (top y 13); gondola 4 x 2.6 x 16 at y -1.6; 6 window strips; 8 stays; 2 propeller pods at (±3.6,-1,-7.5) named `Prop0` and `Prop2`, which **nothing ever spins**; label at y 13. No collision, so jetty players cannot board. World size 32.8 m long; belly 27.4 m, 5.4 m above the 22 m jetty deck. Tween: +(70,60,-30), 9 s, roll 0.25, then hidden.
**Brief:** the pirate ship of the storm: a patched, ragged-finned gasbag stitched from old Board tarpaulin (faint yellow logos under crimson paint), rope netting, sandbags, lightning rods used as a crown, a carved figurehead with a crossed-out Krell logo, a rickety galleon gondola with lanterns and deck cannons. Origins for `Prop_l`, `Prop_r`, `Rudder`, `Lantern_*`. Spin the propellers, sway her ±1° at the mooring (sway a child, not the root, because the root is tweened), and let ropes trail and lanterns swing when she breaks loose. Cloth material with a soft wind ripple.

### 6.5 FLIGHT ENEMIES
**Raider.** Model nose is **-Z** (guns z -1.3, cockpit z -0.7, engine z +1.55); the node is yawed 180° every frame so it faces the player, plus a bank in `rotation.z`. Setting `rotation` keeps scale. Unscaled about 4.7 wide x 3.5 long x 1.0 tall; `root.scale = 2.4` gives **11.2 x 8.3 m**, though the hit radius is only 2.4 m around the centre: keep the bright body compact and centred so that shots at the "body" connect. If you author with nose +Z, change the `PI` in line 618. Seen 32-43 m from the camera, mostly head-on, so **design the front view**. Brief: angry little wasp or bat fighters, one glowing visor eye, forked wings, chin guns; two skins by `_faction_color()` (Krell red with claw marks; Board yellow with hazard stripes and a tie-knot nose, neat and nasty). Parts: `Raider_body`, `Raider_paint` (tinted), `Raider_glow` (eye and engine), wing pivots for banking. About 4k triangles, up to 4 on screen. Death: break into 3-4 chunks, not only a flash.

**Gunship / Board picket.** `root.position = (0, y-5, -(dist+ahead))`, scale 1.6, front is **+Z**, toward the player. Unscaled: main bar 26 x 4 x 14 at y 6; painted deck 18 x 2 x 10 at y 8.6; spine 6 x 3 x 22 at z -4; side pods 4 x 8 x 10 at x ±15; "engine" glows r1.6 at (±15,4,7.2), which face the player. World about **54 x 16 x 36 m**. Turrets at local (-9,2.6,7.6), (9,2.6,7.6), (0,-1,7.6): each is a Node3D that gets `look_at(ship, UP, true)` (**+Z is the barrel**), with `eye` as a MeshInstance3D recoloured to near-black on death.
Hit tests use turret x*1.6, y*1.6-5 and the constant **12.2 = 7.6*1.6** (lines 519, 547, 643 uses 13.0): do not move the turret anchors or change the scale without editing these. When beaten it sinks 14 m/s, rolls 0.3 rad/s and passes under the player, so the top and back are seen up close. Brief: a pompous flying toll-booth: a wide hammerhead hull, jowl-like side pods, a bridge like a frowning brow, the three turrets as warts on the chin, and a barrier arm across the bow for the Board version. Damage states: smoke per dead turret, windows going out. Text painted on the brow instead of the floating label.

### 6.6 LIQUIDATOR (Seren boss; full boss contract belongs to the boss notes)
Ship facts only: front +Z; hull 10 x 2.4 x 15 plus wedge to z about 10; bridge tower 4.6 x 3.4 x 4.4 at (0,2.9,-3) with Crane visible at the glass; turret pivots at (±5.6,0.2,3); engines at (±3.6,-1.35,±4.5) are recoloured dark on death; core at (0,-1.6,1); three plates at (∓1.7,-2.2,0), (0,-2.2,2.8) each with a tether ring at local y -0.3 to -0.5. Hovers at floor + 13, sags to 5.5, wreck rests at (-50, 15.6, -139) rolled 0.22 rad. Players look **up at the belly** for the whole fight, so the underside is the hero surface: a bailiff's strongbox with claw arms and a sucking intake, all three rings teal.

### 6.7 THUNDERHEAD (Vesper boss)
Disc r6.4, cockpit dome at (0,1,4.2), 4 coils at radius 6.4 (45° offsets) with glow balls r0.45 at 2.9 up, rotor pivot at y -2.2 with 6 blades, core r1.5 in a well on top at y 1.3. Hovers at 12. Players look at it from **below and then from above**: plain riveted armour below, an open, glowing storm-crown on top. Same crimson-over-yellow paint as the Squall Queen.

### 6.8 CITY SKIFFS (Halcyon) and OTHERS
Skiff: 6 x 1.5 x 5.3 m, cockpit at z -1.6 and engines at z +2.6 (nose **-Z**), hung on a pivot at radius 130-260, yawed PI if it circles the other way; 4 body colours. One low-poly model, instanced. Verdance One: 32 m hull in the bank, great moss, vine and children's-swing opportunity. The Station in flight leg 1: a real ringed orbital port, kept as a node named `Station`.

---

## 7. ORDER OF WORK SUGGESTED BY THIS READING
1. Fixes A, B, C, D, E, F, H (one short session; A, B and C are visible at once).
2. SSAO, height fog and the new ground shader for these three levels.
3. Tuppence model with landed and flight poses: used in 11 levels, the menu and flight.
4. Seren: undersides, clouds, hand-placed planting. Haven: evening lights, house kit, falls. Vesper: cloud dome and stormbreak.
5. Verdict, dropship, raider and gunship; then Squall Queen.
6. Remaining ranked props.

Checks after the change: `_test.gd` has walkthroughs for all of these. It reads `ship_root`, `squall_queen.visible`, `verdict`, `lanterns[0].visible`, `gate["body"].collision_layer`, `arena_seal.visible`, `taps`, `locks`, and in flight `gunship["turrets"]`, `raiders`, `bolts`, `shots`. It destroys many targets by direct calls, so it will **not** notice a target that has become unreachable behind new art: check taps, clamps, locks, pylons, tether rings and hack ports by eye.
