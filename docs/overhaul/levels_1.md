# Levels 1 to 4: Verdance, Port Halcyon, Tessaly, Solenne

Sources read in full: `scripts/world/{jungle,halcyon,tessaly,solenne,terrain,structures,foliage,skyport,glacier,dunes,build}.gd`, every shader, plus the gameplay props the levels place (`generator, charge_node, range_target, crystal_target, pickup, interactable, npc, fx`), `hero_rig.gd`, `pip.gd`, `tools/blender/common.py`.
I also looked at existing test screenshots in `scratchpad/shots/` (nothing was rendered for this report). Statements marked **[shot]** are visible there; **[calc]** means worked out from the code; **[est]** is an estimate (random placement simulated without the height noise); **[proposal]** is untested advice.

Conventions: metres; Godot Y up; `(x, z)` pairs are map positions; compass north is -Z. Yaw 0 faces +Z. "own" = one MeshInstance3D each; "MM" = MultiMesh. "Body" = StaticBody3D with collider.

---

## 0. Read this first

### 0.1 Rules every replacement must respect
1. **`height_at()` is the floor, not the mesh.** NPC wandering (`npc.gd:87`), Pip, pickups, enemies, boss ground effects, shockwave hit tests, swimming and the maps all call `Terrain.height_at()`; levels 2 to 4 redirect it with `Terrain.height_override`. Changing the visible ground, deck or plaza height without changing `height_at()` makes feet sink or float. Add detail visually within about +/-0.05 m, or change the function and the mesh together.
2. **Collision layers:** 1 world, 2 player, 4 enemies, 8 shootable targets. The camera SpringArm uses mask 1 (`player.gd:218`), as do enemy movement and cover. New decorative props should have no collider, or a simple one. Do not import trimesh colliders for foliage, cables, awnings or lamps: the camera will jump. Keep the existing `Build.collider_*` shapes and swap only the visuals.
3. **Orientation matches the Blender pipeline.** `common.py`: Blender Z up, model faces -Y; export gives Godot Y up facing +Z. Every building front, the ship nose, huts, stalls, valves and signs here also face local +Z with the origin on the ground at the footprint centre. So author every prop facing Blender -Y with the origin at ground centre.
4. **Material hookup used by Jax and Pip:** glb surfaces carry only a material *name*; code walks `find_children("*","MeshInstance3D",true,false)` and calls `set_surface_override_material(i, mats[name])`. `hero.gdshader` reads vertex colour R=AO, G=belly, B=speckle. Current glbs contain no images. Jax is 159,992 triangles, Pip 25,318, glider 2,870: props must be far lighter.
5. **`material_override` beats surface materials.** Gameplay recolours nodes by setting `material_override` on a *MeshInstance3D*. If one becomes a multi-surface model, the override paints the whole thing one colour. Export the part that lights up as its **own mesh object** and hand that node to the dictionary or name lookup.
6. **`Build.mat` / `Build.glow` return shared cached materials** (`Build._mats`, static, lives across scenes). Never edit the returned object; `.duplicate()` first. `Dunes.m_cloth` (`dunes.gd:179`) already breaks this by setting `cull_mode` on a cached material.
7. The level root's **direct children are scanned** for `Pickup` (jungle 673, halcyon 681). Keep pickups as direct children of the level.

### 0.2 Defects found that change the art plan
| # | Defect | Where | Evidence |
|---|---|---|---|
| D1 | **Camera far plane is 900 m**, so large sky objects are cut. Halcyon's ringed giant is 1,272 m from origin (radius 260): only the front cap survives, its ring never shows, and it grows and shrinks as you walk. Solenne's Veil curtain (radius 900) and gas giant (about 919 m from the landing) also sit on or beyond the limit. | `player.gd:228`; `halcyon.gd:191`; `solenne.gd:228,236` | [calc]+[shot] h02 vs h04 |
| D2 | **Ground and foliage vertex colours are used as linear, not sRGB.** `ALBEDO = COLOR.rgb` with no conversion, while `Build.mat` colours are converted. Authored grass `(0.27,0.55,0.16)` displays like `(0.56,0.77,0.44)`, so ground looks pale and neon beside props. The map screen draws the same colours correctly, so map and world disagree. | `ground.gdshader:15`, `foliage.gdshader:17` | [calc], consistent with [shot] |
| D3 | **Sun shines through the Tessaly vault ceiling** (ceiling mesh has shadow casting off), and the vault keeps the outdoor sky ambient and fog. | `tessaly.gd:567-570` | [shot] t12, t17, t18 |
| D4 | **Solenne palms are floating stumps**: segment height 0.5*s, spacing 0.9*s. | `dunes.gd:216-218` | [shot] s26 |
| D5 | **Fog flattens far objects made with `Build.glow`** (it does not disable fog). Solenne's giant receives about 92% fog and is a flat beige disc; Tessaly's moon the same. | `solenne.gd:229`, `tessaly.gd:221` | [shot] s01, t03 |
| D6 | **Ship leaves tail-first** on Tessaly and Solenne: nose is +Z, tween goes to z -320. Also in embrys 1186, kaldra 1144, meridian 1068, oriel 1233, seren 1338. Jungle and Halcyon (+Z) are right. More obvious once the Tuppence is a proper model. | `tessaly.gd:1217`, `solenne.gd:1149` | [calc] |
| D7 | **Dez stands inside the trading post wall.** He is at world x 14.6; the building box spans x 14 to 20, z -9 to -1. Counter centre is x 12.4. Should be about x 13.2 between counter and wall, or the new model needs a real shop alcove there. | `jungle.gd:432`, `structures.gd:170` | [calc] |
| D8 | Raised discs without colliders: feet sink by 0.20 m on Mossgate's plaza (`structures.gd:100`), 0.10 m on Solenne's plaza (`solenne.gd:643`), 0.08 m in the Warden arena, about 0.3 m on jump pads and lift discs. | listed | [calc] |
| D9 | `_set_engine(false)` sets the Sun Engine core's `material_override = null`. The mesh has no material of its own, so the dormant core is default white, not the bronze made at `dunes.gd:307`. A model with an embedded material fixes this by itself. | `solenne.gd:682` | [calc] |

### 0.3 Shared changes that lift every level at once, in order of value
1. **One sky shader** (`shader_type sky`) with gradient, sun disc, drifting clouds, planets with rings, moons, stars, aurora and veil, set per level. Fixes D1 and D5 for all worlds, feeds ambient and reflections, and removes huge meshes. Raising `camera.far` alone is the quick fallback.
2. **One ground shader and one terrain builder.** The terrain function is copied in 9 landscape levels (jungle, haven, tessaly, solenne, embrys, oriel, kaldra, meridian, vesper; seren has a variant). Tessaly's and Solenne's bodies are identical apart from the layout class name; jungle's differs only in the size constant and a comment. All use the 21-line `ground.gdshader`. Replace that shader with textured splatting (grass/dirt/rock/sand/snow; world-space UV; slope-driven triplanar rock; normal maps; macro variation) and correct sRGB. Vertex colour **alpha is free (always 1)** and can carry the path mask.
3. **One `Atmosphere` helper** replacing the per-level `_build_environment` copies (same skeleton: Filmic, SSAO, exponential fog, glow), so AgX or ACES, SSIL, volumetric fog, height fog, sun scatter and quality tiers are set once.
4. **`Build.box` as a bevelled box, plus a mesh cache.** Every `Build.*` call creates a new mesh resource, so identical props cannot be auto-instanced. Cache by (type, size) and return a small-bevel box above about 0.3 m. No caller in `scripts/` mutates a mesh made by `Build` (the only `.mesh.size` writes are flight.gd's own dust MultiMesh).
5. **Models in the shared builders**, because these are called widely: `Structures.ship` (all 11 levels, flight, menu), `Glacier.floodlight` (9 levels), `Structures.bridge` (jungle, haven x2), `Structures._stall` (jungle, solenne), `Foliage.*` (jungle, haven, vesper, menu).
6. **Textured versions of the `m_*()` material functions** (`m_stone`, `m_wood`, `m_metal`, `m_hull`, `m_krell`, `m_sandstone`, ...). They are the choke point per level. Do not add world triplanar inside `Build.mat` itself: moving characters use it and textures would swim.

---

## 1. Shared helpers

### 1.1 `Build` (`scripts/world/build.gd`), all static
| Signature | Produces |
|---|---|
| `mat(color, roughness=0.8, metallic=0.0, emission=0.0) -> StandardMaterial3D` | Cached by values. Emission uses the same colour. alpha < 1 turns on alpha blending. No textures. |
| `glow(color, energy=2.5) -> StandardMaterial3D` | Unshaded + emission. Cached. Still fogged. |
| `mesh(parent, Mesh, material, pos, rot_deg, shadows=true) -> MeshInstance3D` | Sets `material_override`. |
| `box(parent, size, material, pos, rot_deg)` | BoxMesh, sharp edges. |
| `cyl(parent, radius, height, material, pos, rot_deg, top=-1, sides=16)` | Radius = bottom; `top<0` = same; `top=0` = cone. Axis +Y. |
| `sphere(parent, radius, material, pos, scale=ONE, segments=16)` | rings = max(4, seg/2). Has no rotation argument. |
| `capsule(parent, radius, height, material, pos, rot)` | 16 segments. |
| `prism(parent, size, material, pos, rot)` | Triangular prism, apex up, ridge along Z. |
| `torus(parent, inner, outer, material, pos, rot)` | Lies flat in XZ. `rings=24`: big rings look visibly polygonal [shot]. |
| `pivot(parent, pos, rot) -> Node3D` | Empty. |
| `collider_box(body, size, pos, rot)`, `collider_cyl(body, radius, height, pos)` | Adds a CollisionShape3D. |
| `solid_box(parent, size, material, pos, rot) -> StaticBody3D` | Child 0 = mesh, child 1 = shape. Returns the **body**. |
| `label(parent, text, pos, color, size=48, billboard=true) -> Label3D` | pixel_size 0.006, so size 100 is about 0.6 m tall. Outline 12. |
| `light(parent, pos, color, energy=2, rng=8, shadows=false) -> OmniLight3D` | Fades from 50 m over 15 m. No level here turns shadows on. |

### 1.2 `Terrain` (`terrain.gd`): Verdance layout and the shared ground lookup
- `HALF_SIZE 200`, `RES 180` (cell 2.22 m), `WATER_LEVEL -1.4`. Static `height_override: Callable`, `water_level`; `reset_world()`.
- `height_at(x,z)`; `path_distance(Vector2)`; `in_zone(p, margin)`; `point(x,z,lift) -> Vector3`; `river_z(x)`, `river_factor(x,z)`; `ground_color(x,z,h,pd) -> Color`.
- Noise: simplex seed 4242, freq 0.0075, 4 octaves, x9; detail seed 99, freq 0.05, x0.8; base +2.5. Paths flatten within 6 m. Edges beyond 152 rise as `(d/48)^1.6*38`. River bed -4, half width 4 to 9 m.
- Places: SHIP (-8,140) h2 r20; TOWN (0,0) h4 r45; CAMP (58,-78) h3 r12; RUINS (-40,-120) h0 r36; GROVE (52,18) h3.5 r16; GULLY (-80,16) h-0.5 r16; range (0,-44) h4 r10.

### 1.3 `Structures` (`structures.gd`)
Materials (lines 6-14): `m_hull` (0.93,0.92,0.88) r.35 m.3; `m_orange` (0.95,0.5,0.15); `m_metal` (0.35,0.37,0.4) m.8; `m_dark`; `m_wood` (0.45,0.32,0.2); `m_wood_dark`; `m_stone` (0.55,0.56,0.5); `m_stone_dark`; `m_moss` (0.22,0.45,0.18).

| Function | Lines | Produces | Contract |
|---|---|---|---|
| `ship(parent,pos,yaw_deg) -> Node3D` | 18-87 | The Tuppence. Belly 2.2 above ground, body 4.2 x 2.6 x 9, nose tip z about +9.4, engines z -3.6 (nozzles about z -5.4), wing tips x +/-7.2, ramp at -Z. 3 lights. Colliders: hull, nose, wing slab 13 x 0.4 x 3.6 at y 3.3, ramp 36 degrees. | `root.get_meta("body")` must be a node with child **`"Smoke"`**. halcyon/tessaly/solenne use `get_node_or_null`; **flight.gd:244 uses `get_node("Smoke")` with no null check**. flight scales it to 0.35, yaw 180, and adds its own flames at (+/-0.9, 0, 2.4) after scaling. Interact point is root + (0, 0.5, -8.5). |
| `town(parent, c) -> Dictionary` | 90-220 | All of Mossgate | `beacon` (MeshInstance3D), `command`, `trading`, `bo_stall` (Vector3), `board` (Node3D) |
| `_building(root,pos,size,roof,kind,yaw) -> Node3D` | 222-263 | Box house, prism roof, door/windows on +Z. kind "command"/"trading"/"house". Collider is size + 0.6. | returns body |
| `_stall(root,pos,color,fruit) -> void` | 265-279 | 3.2 x 1.4 stall, awning, 5 goods | **Must add exactly one child to `root`**: `solenne.gd:476` rotates `stall_root.get_child(i)` |
| `_lamp(root,p)` | 281-288 | 3.2 m post, glow ball, **no light** | |
| `bridge(parent, a:Vector2, b:Vector2) -> void` | 291-314 | Plank deck 4.2 wide, rails, 4 piles; height from `height_at` | colliders: deck + 2 rails |
| `camp(parent,c) -> Dictionary` | 317-374 | Varn's camp | `recorder`,`map`,`case` = **local** Vector3; `case_node` = body |
| `ruins(parent,c) -> Dictionary` | 377-469 | Sunken Observatory | `gate`, `gate_collider`, `gate_mesh`, `dome_door` (local Vector3), `dome_door_mesh` |
| `_pillar(root,p,h,fallen)` | 471-483 | Column or fallen drum | |
| `pylon(parent,pos,index,on_hit) -> Dictionary` | 486-499 | 6.5 m obelisk + `CrystalTarget` at y 7.3 | `root`, `crystal` |

### 1.4 `Foliage` (`foliage.gd`)
`append(st, PrimitiveMesh, Transform3D, Color)` merges primitives into one vertex-coloured mesh. No UVs are written, so textured foliage needs new meshes. `make_material(emission=0.0, sway=0.12) -> ShaderMaterial`.
`scatter(parent, mesh, transforms, material, colors=[], shadows=true, visibility_end=0.0) -> MultiMeshInstance3D`: `use_colors` on, tints multiply vertex colour, one `material_override` for the lot, optional range fade.

| Mesh | Lines | Size | Triangles [calc] |
|---|---|---|---|
| `canopy_tree()` | 57-77 | trunk r 0.75 to 0.45, h 14, crown r 4.6 | 712 |
| `palm_tree()` | 80-93 | h 8.4, 9 fronds 4.6 long | 320 |
| `fern()` | 96-103 | about 2 m wide | 64 |
| `bush()` | 105-111 | about 1.6 m | 240 |
| `grass_tuft()` | 113-123 | 0.45 to 0.7 m | 72 |
| `glow_flower(petal)` | 126-135 | 1.3 m | 108 |
| `mushroom()` | 137-142 | 1.1 m | 144 |
| `rock()` | 144-152 | about 1.5 m | 160 |

Replacing these eight functions with glb meshes (origin at base, vertex colours, same rough size) upgrades jungle, haven, vesper and the menu without touching placement. One mesh = one surface if the current single material stays.

### 1.5 `Skyport` (`skyport.gd`)
Data: `VOID -500`, `FALL_Y -12`, `HALF 160`, `MESAS`, `BRIDGES`, `JUMP_PADS`.
MESAS, id: centre, radius, deck y: pad (0,112) 16, 20; prom (0,30) 40, 22; archive (-88,-34) 24, 30; depot (88,-36) 30, 14; reactor (88,-104) 20, 4; arena (-78,76) 20, 20; isle_n (48,100) 6, 27; isle_w (-52,132) 6, 25; isle_e (130,18) 6, 19; isle_sw (-132,-80) 6, 36; isle_far (-118,40) 6, 26.
Helpers: `height_at`, `mesa_of -> String`, `centre(id,lift)`, `point`, `angle_to` (`atan2(dx,dz)`), `exit_angle`, `bridge_angles`.
Materials (107-116): `m_deck` (0.74,0.68,0.6), `m_deck_dark`, `m_rock` (0.62,0.45,0.38), `m_rock_dark`, `m_white`, `m_gold` m.85, `m_glass` alpha .55, `m_krell` (0.95,0.72,0.15), `m_steel`, `m_dark`.

| Function | Lines | Returns / contract |
|---|---|---|
| `mesa(parent,id,deck_mat,trim_glow)` | 119-144 | none. Collider cylinder r, h 2 |
| `bridge(parent, row)` | 146-171 | none. Deck + side colliders |
| `rails(parent,id,gaps,gap_width=7,height=1.1)` | 174-197 | none. 3 meshes + 1 collider per 3 m segment |
| `lamp(parent,pos,color)` | 200-204 | none. No collider, 1 light |
| `jump_pad(parent,pos) -> Node3D` | 206-217 | node with children named **`Ring0`,`Ring1`,`Ring2`** |
| `planter`, `crate(...)` | 219-231 | none |
| `building(parent,pos,facing_rad,size,wall,accent,title)` | 234-257 | body |
| `market_stall(parent,pos,facing,cloth)` | 259-270 | none |
| `landing_pad(parent)` | 273-292 | none |
| `promenade(parent,rng) -> {orrery}` | 294-330 | orrery node with children **`Arm0`..`Arm3`** |
| `archive(parent,door_angle)` | 333-423 | `door_mesh`,`door_col`,`gate_point`,`inside_point`,`projectors` (3 heads, each with **`Lens`** and **`Beam`**), `chart` |
| `depot(parent,bridge_angle)` | 426-483 | `barrier_mesh`,`barrier_col`,`gate_point`,`generators` (3 positions),`lift`,`lift_ring` |
| `reactor(parent)` | 485-514 | `lift`,`arena` |
| `arena(parent,bridge_angle)` | 516-552 | `ring`,`centre` |

### 1.6 `Glacier` (`glacier.gd`)
Data: `HALF 200`, `RES 170` (cell 2.35 m), LANDING (0,150), STATION (-30,58), LAKE (48,10), DIG (20,-82), DEN (-112,-80), VALVES (98,78) (112,-32) (-100,0), BEACONS (150,118) (-142,112) (152,-70) (-62,-58), VAULT_DOOR (20,-112), WALL_Z -106, VAULT (600,0,0).
Same helper set as Terrain plus `in_vault(x)` (x > 450). `height_at` returns 0 for x > 450.
Materials (130-158) return `Material`: m_metal, m_dark, m_panel, m_orange, m_snow, m_rock, m_ice (alpha .85), m_krell, m_stone, m_gold.

| Function | Lines | Returns / contract |
|---|---|---|
| `module(parent,pos,yaw_rad,size,accent,sign) -> Vector3` | 162-189 | Point outside the door: `front + 2.2` on +Z. NPCs are placed from it |
| `dome(parent,pos,radius,color)` | 191-198 | none |
| `pine(greens,snows,trunks,pos,s)` | 200-206 | appends transforms: 3 + 3 + 1 |
| `multimesh(parent,mesh,xforms,material,shadows=true)` | 208-221 | MultiMeshInstance3D, no per-instance colour. Used by 5 other levels too |
| `cone_mesh()` | 223-230 | unit cone, 8 sides |
| `lamp`, `crate(parent,pos,yaw_deg,krell=true)`, `hut(parent,pos,yaw_rad)` | 232-284 | none |
| `drill(parent,pos) -> Node3D` | 244-269 | the **bit pivot** (spun and bobbed at y 6) |
| `floodlight(parent,pos,yaw_rad)` | 286-303 | none. SpotLight3D energy 3, range 28, angle 35, **no distance fade** |
| `beacon(parent,pos) -> Node3D` | 305-325 | children **`Cups`** and **`Lamp`** (direct children) |
| `vault_door(parent,pos)` | 328-341 | none |

### 1.7 `Dunes` (`dunes.gd`)
Data: `HALF 200`, `RES 170`, LANDING (10,150), TOWN (-45,72), OASIS (32,58), RUINS_GATE (6,-58), CAMP (46,-92), PLAZA (0,-122) r20, ENGINE (0,-152), LOOKOUT (-138,-82), JAMMERS (118,78) (126,-16) (-122,-2), PUMPS (-104,124) (-142,82) (-66,140), MIRRORS (-30,-86) (30,-78) (-32,-124), RACE (6 points), RUINS_H 6.
Same helper set plus `in_dune_sea(p)`.
Materials (149-182): m_adobe (0.92,0.78,0.6), m_adobe_dark, m_sandstone (0.88,0.8,0.66), m_redrock (0.72,0.38,0.24), m_wood, m_dark, m_metal, m_gold, m_krell, m_palm, m_cloth(c).

| Function | Lines | Returns / contract |
|---|---|---|
| `house(parent,pos,yaw_rad,size,accent,sign="") -> Vector3` | 187-211 | Point outside door (`front + 2.4`) |
| `palm(trunks,fronds,pos,s,rng)` | 213-224 | appends 6 + 7 transforms. Consumes the RNG: keep the same number of draws or later placement shifts |
| `pump(parent,pos) -> Node3D` | 230-253 | children **`Rotor`** (spins about Z) and **`Lamp`** |
| `ruin_pillar(parent,p,h,broken=false)` | 255-265 | none |
| `mirror(parent,pos) -> [root, pivot]` | 268-286 | pivot at y 5.6; disc faces pivot +Z |
| `engine(parent,pos) -> Dictionary` | 289-313 | `root,ring,core,beam,light,top` |
| `krell_hut`, `crate`, `lamp` | 315-337 | none |
| `race_ring(parent,pos,yaw) -> MeshInstance3D` | 340-343 | a single MeshInstance3D, typed `Array[MeshInstance3D]` in solenne |

### 1.8 Shaders
| File | Used by | Inputs | Notes |
|---|---|---|---|
| `ground.gdshader` | every landscape | `detail_noise` (256 px runtime noise, freq 0.03), COLOR | Two noise taps at 0.11 and 0.47 darken colour; roughness .92, specular .2. No normals, no textures, no slope |
| `foliage.gdshader` | Foliage | `tint` (never set), `sway`, `emission_strength`, COLOR | Double sided, sway grows with local height (about 0.2 m at tree tops), backlight 0.35 |
| `water.gdshader` | jungle, haven, oriel | `shallow`,`deep`,`wave_noise` | Alpha water, roughness .05. No depth fade, foam or refraction. Two 0.05 m sine waves |
| `clouds.gdshader` | halcyon | `top_color`,`low_color`,`scale`,`speed` | Unshaded flat fbm; reads as paint, not volume |
| `planet.gdshader` | jungle x2, halcyon, menu, flight | `color_a`,`color_b`,`light_dir`,`bands` | Unshaded, fog off, bands plus rim |
| `shield.gdshader` | jungle gate, halcyon barrier, some bosses | `color`,`strength` | Additive fresnel plus scan lines. On a flat box fresnel is nearly nil face-on, so it looks weak [shot] |
| `hero.gdshader` | Jax, Pip | see 0.1 | Good base for all new models |
| inline aurora | `tessaly.gd:359-376` | `tint`,`phase` | |
| inline veil | `solenne.gd:380-392` | none | |

---

## 2. Episode 1: Verdance (`jungle.gd`, 1,179 lines; helpers Terrain, Structures, Foliage)

**The place.** Warm, humid frontier jungle under a striped gas giant: a palisaded wooden courier town, a river, and a mossy observatory that "was built to listen".
Different because it is the green, living, homely world: small human timber buildings against giant flora and quiet cyan Veil-builder runes.

### 2.1 Light and atmosphere (`_build_environment`, 60-139)
| Setting | Value |
|---|---|
| Sky | ProceduralSky: top (0.2,0.45,0.72), horizon (0.68,0.82,0.8), curve 0.12, ground bottom (0.12,0.2,0.14), ground horizon (0.6,0.75,0.7), sun_angle_max 25, sun_curve 0.1 |
| Ambient / reflection | Sky, energy 0.9 / Sky |
| Tonemap | Filmic, exposure 1.0, white 6 |
| Glow | on, intensity 0.6, bloom 0.08, HDR threshold 1.0 |
| Fog | exponential; colour (0.62,0.78,0.74), density 0.0045, sky_affect 0.25, aerial_perspective 0.4 |
| SSAO | radius 1.2, intensity 1.5 |
| Adjustments | saturation 1.12, contrast 1.05 |
| Off / default | volumetric fog, SSIL, SSR, SDFGI, height fog, camera attributes |
| Sun | (1.0,0.94,0.82), energy 1.25, rotation (-48,-35,0), shadows, 4 splits, 110 m, blur 1.5 |
| Gas giant | r 140 at (420,330,-560), rot (18,0,24), default colours, light_dir (-0.5,0.1,0.85); ring torus 175 to 230 flattened, glow (0.95,0.85,0.7,0.35) |
| Moon | r 28 at (-520,280,-420) |
| Other lights | Omni, no shadows: ship 3, town gates 4 (energy 2, r 9), tower beacon 1 (energy 3, r 12), command 1, trading 1, camp lantern 1, pylon crystals 3, plus pickups |
| Runtime changes | None to environment or sun. Only the beacon blinks and crystals brighten |

### 2.2 Ground, water, scatter
- `_build_terrain` 141-216: 181 x 181 vertices over 400 m, 64,800 triangles, one surface. Per-vertex colour from `Terrain.ground_color`: grass lerp by detail noise, moss by low noise, dirt within 3.5 m of paths, 35% dirt in town and at the ship, grey within 40 m of ruins, sand below -0.8, rock above 14. The same faces go into a ConcavePolygonShape3D (layer 1). Four invisible walls at +/-192.
- `_build_water` 218-236: 400 x 400 plane, 60 subdivisions, y -1.4, under the entire map. No collision; swimming uses `Terrain.water_level`.
- `_build_foliage` 250-322, RNG seed 2026. All MM. `_ok_for_plant` (238) rejects zones, paths, river, low ground.

| Kind | Tries | Placed [est] | Scale | Collision |
|---|---|---|---|---|
| canopy | 340 | 263 | 0.8 to 1.3 | cylinder r 0.8s, h 14s |
| palm | 260 | 208 | 0.8 to 1.3 | cylinder r 0.35s, h 8s |
| fern | 1100 | 907 | 0.8 to 1.3 | none |
| bush | 600 | 489 | 0.8 to 1.3 | none |
| rock | 140 | 115 | 0.6 to 2.2 | only above scale 1.3 |
| mushroom | 160 | 133 | 0.8 to 1.3, emission 0.5 | none, no shadow |
| grass | 64 chunks of 50 m x 220 | 10,300 | 0.7 to 1.2 | none, no shadow, fades at 75 m |
| glow flowers (3 colours) | same loop, 1 in 9 | 1,240 | same, emission 1.6 | none, no shadow, 90 m |

Trees, ferns, bushes and rocks are **one MultiMesh each for the whole map**, so they are never culled and always cost full triangles (trees alone about 254k with shadow passes on top). Chunk them like the grass before giving them richer meshes. Grass is sparse (about 1 tuft per 14 m2) [shot].

### 2.3 Inventory
| Thing | Code | Size | Copies | Behaviour | Collision |
|---|---|---|---|---|---|
| Tuppence + smoke | `structures.gd:18` / `jungle.gd:339` | 14.4 wide, 14 long, about 7 tall | 1 at (-8,2,140) yaw 0 | tweened at launch | yes |
| Mossgate plaza + kerb | s:100-102 | r 11 | 1 | static | none (D8) |
| Comms tower, dish, beacon | s:104-119 | 17 m | 1 at town centre | beacon blinks | cyl r 1.4 |
| Palisade, trims | s:122-148 | 8 pieces 27 x 5.6 x 0.6 at +/-31 | 8 | static | yes |
| Gate posts, arches, signs | s:150-163 | posts 6.5 m, gap 8 m | 4 gates | static | posts only |
| Command post | s:169, 246-251 | 9x5x7 at (-18,-16) | 1 | flag static | yes |
| Dez's trading post | s:170, 252-262 | 8x4x6 at (17,-5) yaw -90 | 1 | static | yes + counter |
| Houses | s:171-175 | 6 to 7 m | 5 | static | yes |
| Dome huts | s:184-193 | r 3.2 | 3 | static | cyl r 3 |
| Market stalls | s:195-198 | 3.2 m | 3 (Bo's is the first, z 12) | static | counter |
| Crates | s:202-204 | 1 m | 8 | static, random yaw each load | yes |
| Town lamps | s:205-206 | 3.2 m | 6 | static, no light | r 0.12 |
| Bounty board | s:208-219 | 2.8 x 2.6 at (-10,-6) | 1 | interact | yes |
| River bridge | `jungle.gd:352` | 24.5 m long, 4.2 wide | 1 | static | deck + rails |
| Range targets | `range_target.gd` | 1.8 m | 3 at (-8,-60) (1,-64) (10,-58) | tip over | layer 8 |
| Range bench | j:365 | 3 m | 1 | static | yes |
| Varn's camp | `structures.gd:317` | 2 tents, fire pit, table + recorder, map board, phaser case, lantern, 3 crates | 1 at (58,-78) | clues | tents, table, board, case, crates |
| Observatory courtyard floor, 2 rune rings | s:390-395 | r 20 | 1 at (-40,-120) | static | cyl top +0.25 |
| Ring wall | s:397-416 | 1 x 1.2 to 4.7 x 4.6 | 26 segments, moss on 1 in 3 | static | yes. Segments 1 and 27 narrow the east gate to about 4.4 m |
| Gate: 2 pillars, lintel, barrier | s:418-440 | 7 m tall, barrier 8.5 x 5 | 1 at x +20 | toggled | toggled |
| Observatory dome, slit, telescope, door | s:442-458 | r 8 on r 9 base, 10 m | 1 at x -27 | door recolours/hides | cyl r 8.6, h 10 |
| Pillars | s:460-468 | 2 to 7 m | 13 (seed 77; about 30% of ten fallen) | static | yes |
| Resonance pylons + crystals | s:486, `crystal_target.gd` | 6.5 m + crystal | 3: ruins + (-4,-29) (-4,28) (28,-20) | crystal spins, bobs, lights | pylon box; crystal sphere r 0.9 layer 8 |
| Glowfruit trees | j:396-408 | 5.5 m | 7 at radius 10 round (52,18) | static | r 0.35 |
| Krell crates, sign | j:410-418 | 1.6 m; 3.2 m sign | 6 + 1 at (-80,16) | static, random each load | yes |
| Pickups | j:526-544 | small | 5 datapads, 8 glowfruit, 7 supplies | collected | none |
| Krell Excavator | `boss.gd` | separate topic | 1 | arena centre ruins + (2,0.3,0), radius 22 | |
| Launch dust | j:1152-1166 | CPUParticles | 1 | launch only | none |

**Model ranking:** 1 the Tuppence; 2 canopy tree set (3 variants); 3 observatory dome with telescope; 4 pylon + crystal; 5 observatory gate; 6 ring-wall kit (straight, crumbled, mossy end) and pillars; 7 palm; 8 Mossgate gate arch and palisade section; 9 Dez's trading post with a real counter alcove; 10 command post; 11 cottage (2 variants, tintable roof); 12 comms tower; 13 fern/bush/flower/mushroom set; 14 market stall + goods; 15 glowfruit tree. Next: rope bridge, tent and camp kit, bounty board, crate, dome hut, range target.

### 2.4 Nodes gameplay touches
| Node | Used at | What must keep working |
|---|---|---|
| `ship_root` | 339-346, 764, 1145-1175 | `position`, `rotation_degrees:x` tweened; `global_position` |
| `town["beacon"]` | 623-625 | `visible` toggled each frame |
| `town["board"]` | 482-484 | `global_position` |
| `camp["recorder"/"map"/"case"]` | 371-376, 662-665 | local Vector3 offsets |
| `camp["case_node"]` | 920 | `visible` |
| `ruins["gate_mesh"]`, `["gate_collider"]` | 604-606 | `visible`, `disabled`. Barrier shape only; pillars stay |
| `ruins["dome_door"]` | 389 | Vector3 used with + (rc.x,0,rc.y) |
| `ruins["dome_door_mesh"]` | 983, 1011 | `material_override` set to cyan glow, later `visible=false`. There must be something plausible behind it (dark interior); today it reveals the dome base |
| `targets[i]` | 357-364, 658 | `RangeTarget.down`, `_board` tween, kind must be "bolt" |
| `crystals[i]` | 385-388, 666, 941 | `CrystalTarget.lit`, `_mesh` whose **child 0** is recoloured too (`crystal_target.gd:42`) |
| `rustjaw`, `boss`, `ilsa` (hidden until quest) | 510-524, 600, 1009 | |
| `markers[...]` | 328-334 | ship_hatch, town_gate_south, kito_targets, camp, camp_clue, ruins_entry, courtyard, pylon, ilsa, grove, rustjaw, board, npc_* |

### 2.5 Art direction [proposal]
Make it lush, not lime. Pull greens toward deep emerald and olive, keep saturated pink, cyan and amber for flowers, glowfruit and awnings, so the glow plants read as light sources. Ground: leaf-litter grass, muddy trail with ruts and stones, wet sand on the river, mossy rock on the 38 m edge cliffs (slope-driven, since cliffs are currently grass). Light: late-morning sun from the present direction with soft god rays through the canopy (volumetric fog density near 0.01, or cheap additive shafts), floating pollen, a few butterflies, mist over the river. Water: depth-tinted teal, foam at banks and bridge piles, a small cascade from the east cliff. Mossgate: warm painted plaster, hewn timber, shingle roofs with moss, strings of lanterns, cables from the tower, laundry, courier posters; add real light to the 6 lamps. The observatory should feel older than the town: pale fluted stone swallowed by roots, inlaid cyan channels that visibly light toward the dome when each pylon rings. Vista: keep the giant above the north-east cliff, visible along the opening trail; frame it with two leaning giants and let the observatory slit glow be visible from Varn's camp.

---

## 3. Episode 2: Port Halcyon (`halcyon.gd`, 1,360 lines; helper Skyport)

**The place.** A three-century-old free port on floating rocks over a sunset cloud sea; elegant ivory, brass and pink-blossom promenades with Krell yellow bolted on.
Different because there is no ground: only discs, bridges and jump pads above sky, with a city skyline all round.

### 3.1 Light and atmosphere (`_build_environment`, 82-128)
| Setting | Value |
|---|---|
| Sky | top (0.2,0.26,0.52), horizon (0.98,0.68,0.52), curve 0.16, ground bottom (0.55,0.48,0.62), ground horizon (0.96,0.72,0.62), sun_angle_max 30, sun_curve 0.08 |
| Ambient / reflection | Sky 0.85 / Sky |
| Tonemap | Filmic, white 6, exposure default 1 |
| Glow | 0.7, bloom 0.1, threshold 1.0 |
| Fog | (0.95,0.72,0.64), density 0.0022, sky_affect 0.1, height 0.0, height_density 0.06 |
| SSAO | 1.2 / 1.3 |
| Adjustments | saturation 1.1, contrast 1.05 |
| Sun | (1.0,0.8,0.6), energy 1.3, rotation (-26,140,0), shadows 120 m, 4 splits, blur 1.5 |
| Giant | r 260 at (-700,160,-1050); (0.85,0.55,0.65)/(0.45,0.4,0.7), 7 bands; ring 320 to 430. Clipped, see D1 |
| Other lights | About 57 omni, no shadows: 12 lamps + 1 orrery (energy 3, r 18), 6 shops, 2 depot buildings, 4 archive lamps, 5 islet lamps, 10 jump pads, 2 archive interior, 4 depot floodlights (energy 2, r 14), 1 reactor (energy 4, r 26), 4 arena (r 22), 3 generators, 3 ship |
| Runtime changes | None to environment. Generator lights go out when broken |

Light travels toward about (-0.58, -0.44, 0.69), so the low sun stands in the north-east and shadows fall south-west [calc]. The long blue shadows across cream decks are this level's best existing feature [shot].

### 3.2 Ground and scatter
- No terrain mesh. `_build_world` 218-315 calls `Skyport.mesa` for 11 discs: deck cylinder (48 or 20 sides), dark lip, glowing trim torus (**24 sides: visibly angular at r 40**), tapered rock cone, dark tip, 4 to 13 boulders. Decks are single flat colours. Collision: one cylinder per mesa, top at deck height.
- 4 bridges. Rails: about 27, 70, 44 and 56 kept segments on pad, prom, archive, depot = about **591 separate rail meshes** and 197 colliders [calc]. Best MultiMesh candidate in these levels. Arena, reactor and islets have no rails by design (falling is part of the fights).
- Cloud sea: 3,200 m plane at y -8 (`clouds.gdshader`). 160 cloud blobs in one MM, radius 190 to 900, scale 14 to 46.
- Falling below y -12 triggers recovery (`_update_safety`, 592). `_safe_pos` samples `height_at` 2 m around.

### 3.3 Inventory
| Thing | Code | Size | Copies | Behaviour | Collision |
|---|---|---|---|---|---|
| Mesas | `skyport.gd:119`, `halcyon.gd:229` | r 6 to 40, depth 12 + 0.9r | 11 | static | yes |
| Bridges | sk:146 | 5 to 6 wide, 28 to 48 long | 4 | static | yes |
| Rails | sk:174 | 1.1 m (depot 0.8) | about 197 segments | static | yes |
| Jump pads | sk:206 | r 1.5 | 10 | `Ring0-2` rise in a loop; pad flash | none |
| Distant districts | h:166-177 | r 20 to 55 rocks with 3 to 7 towers 8 to 40 m | 14 | static | none |
| Sky skiffs | h:199-216 | 6 x 5 m | 10 | orbit pivots, radius 130 to 260 | none |
| Landing pad, booth, 2 fuel tanks, 8 edge lights | sk:273 | r 11 | 1 | static | booth, tanks |
| Tuppence | h:250 | as above | 1 at (0,20,114) | launch tween; Smoke freed | yes |
| Orrery, plinth, pool | sk:297-317 | rings to r 5.8, centre 5 m up | 1 at prom centre | spins, 4 arms spin | plinth 5 x 0.8 x 5 |
| Paving inlays | sk:319 | r 12, 24 | 2 | static | none |
| Lamps | sk:200 | 3.6 m | 12 + 4 + 5 | static | none |
| Blossom planters | sk:219 | 2.4 m box, tree to 4.5 m | 8 at r 9 | static | box |
| Shop buildings | sk:234, h:261-271 | 10 x 6.5 x 7 (hotel 9.5) | 6 at r 31.5, degrees 35, 80, 175, -92, -30, 150 | static | box |
| Market stalls | sk:259, h:272 | 3 m | 5 at r 25 | static | counter |
| Archive hall: 26 wall segments, 13 columns, glass dome, spire | sk:333-357 | r 12, wall 7, dome r 12.6, spire to about 17.5 | 1 | dome never casts shadow | walls |
| Archive arch + sealed door | sk:359-377 | 7.8 x 8.6; door 5.8 x 7 | 1 at angle 54 degrees | door hides | door toggled |
| Data stacks | sk:382-388 | 2.4 x 4.5 | 12 | static | yes |
| Star projectors | sk:389-407 | pedestal 1.1, head at 1.6 | 3 at r 6 | aim, lens recolour, beam stretch | pedestal |
| Star chart | sk:408-420 | 70 stars, r 3, centre y 4.2 | 1 | hidden, scale-in tween | none |
| Depot barrier | sk:430-446 | 7 x 3.8 at (66,-19.5) | 1 | toggled | toggled |
| Warehouses | sk:448 | 12x7x9, 9x5.5x7 | 2 | static | yes |
| Containers | sk:451-456 | 2.4 x 1.4/2.2 x 4 | 7 (cover) | static | yes |
| Crane, 4 floodlight poles, Krell sign | sk:458-482 | 14 m | 1, 4, 1 | static | sign only |
| Shield generators | `generator.gd` | 3 m | 3 | ring/core animate; parts hide when broken | layer 8 cyl r 0.9 |
| Lift discs, frame | sk:470-479, 508-513 | r 2.4 | 2 | depot ring toggled every frame | none |
| Reactor core, pipes, hazard ring | sk:489-507 | 11.7 m tall | 1 | static (should pulse) | core r 2.4 |
| Gauntlet ring, stands, 4 light towers, banner | sk:516-551 | ring r 14, stands 9 x 3 | 1 | static, nobody in the stands | stands |
| Pickups | h:418-435 | | 4 datapads, 5 parcels, 5 supplies | | none |

**Model ranking:** 1 mesa underside rock kit (3 sizes) with hanging roots, lamps and pipework; 2 Archive hall and dome; 3 orrery; 4 Halcyon shopfront set (3 bodies plus swappable signs); 5 Grand Hotel; 6 jump pad; 7 bridge kit; 8 rail segment + post (instanced); 9 skiff (3 paint schemes); 10 archive door and arch; 11 star projector; 12 reactor core; 13 blossom tree and planter; 14 shield generator (also used on Solenne); 15 distant district cluster (low poly, 3 variants). Next: container, crane, lamp, lift, stall, stands, landing booth and tanks, Vexa's banner.

### 3.4 Nodes gameplay touches
| Node | Used at | What must keep working |
|---|---|---|
| `prom["orrery"]` + `Arm0..3` | 574-578 | `rotation.y`; `get_node("Arm%d")` with no null check |
| `skiffs[i][0]` | 579-580 | pivot `rotation.y`. Skiff nose is local -Z (cockpit z -1.6), engines +Z, so rotate a +Z-facing model by 180 |
| `pads[i][0]` + `Ring0..2` | 582-585, 627-636 | `position.y`, `global_position` |
| `depot["lift_ring"]` | 586 | `visible` |
| `depot["barrier_mesh"]`,`["barrier_col"]` | 525-527 | |
| `archive["door_mesh"]`,`["door_col"]` | 529-531 | `door_mesh` children (seam, label) hide with it |
| `archive["projectors"][i]` + `Lens`,`Beam` | 1138-1150 | `head.look_at(target, UP, true)`: +Z is the front. `Beam` is `top_level`, unit height, stretched on Y |
| `archive["chart"]` | 520, 1130 | `visible`, `scale` |
| `archive`/`depot`/`reactor` points | 278, 295, 303, 476-479, 986 | gate_point, inside_point, lift, arena |
| `generators[i]` | 296-302, 516, 671 | `broken`, `set_broken`, `destroyed` signal |
| `korr`, arena enemies | 408, 1281 | Korr's arena radius 18 around (88,4,-103) |
| `npcs["sefa"/"ilsa"]._home,_target,_base_yaw,model` | 533-545, 1103 | |
| `ship_root` | 870-884 | tween |

### 3.5 Art direction [proposal]
Eternal golden hour. Ivory stone, brushed brass, rose and lilac shadow, teal glass, pink blossom; Krell yellow and black should feel like graffiti on it. First fix the sky: the ringed giant, whole and huge above the Archive, is the postcard. Give the cloud sea depth with a displaced or parallax-layered cloud shader, soft lit tops, warm rims toward the sun, and mist curling over deck edges. Decks: large cut-stone paving with brass inlay in fan patterns from the orrery outward, worn edge strips, drain grates; 96-sided rims and trims. Undersides matter because every bridge shows them: striated rock, vines, hanging gardens, mooring rings, pipes and lit windows. Shops: rounded art-deco corners, glass canopies, lit interiors, brass signs. Dress with bunting, benches, vending machine (Lio's joke), departure board, gulls, and silhouettes in the Gauntlet stands. Make the reactor deck the contrast: dark, orange-lit from below, pulsing core, vapour. Keep deck radii, heights, rail gaps and rail-less arenas exactly.

---

## 4. Episode 3: Tessaly (`tessaly.gd`, 1,599 lines; helper Glacier)

**The place.** A bright frozen valley under aurora with a stubborn orange-and-white research outpost, a Krell dig, and a Veil-builder vault behind a sheer glacier.
Different because it has two moods in one scene: cold open snow with tiny warm windows, then a silent blue and gold interior.

### 4.1 Light and atmosphere (`_build_environment`, 76-120)
| Setting | Value |
|---|---|
| Sky | top (0.12,0.2,0.42), horizon (0.72,0.82,0.95), curve 0.2, ground bottom (0.5,0.56,0.68), ground horizon (0.75,0.82,0.92), sun_angle_max 20, sun_curve 0.12 |
| Ambient / reflection | Sky 0.9 / Sky |
| Tonemap | Filmic, white 6 |
| Glow | 0.7, bloom 0.08, threshold 1.0 |
| Fog | (0.78,0.85,0.95), density 0.0045, sky_affect 0.25 |
| SSAO | 1.2 / 1.2 |
| Adjustments | saturation 1.05, contrast 1.05 |
| Sun | (1.0,0.9,0.8), energy 1.15, rotation (-24,205,0), shadows 110 m, 4 splits, blur 1.5 |
| Moon | r 40 glow at (300,300,-700) |
| Aurora | 3 planes 700 x 90, green/blue/violet, y 190 to 240, pitch 70, animated in shader |
| Snow | CPUParticles3D 900, box 32 x 1 x 32, 14 m above player |
| Other lights | About 52 omni and 4 spots, no shadows: 6 landing lamps orange, 5 modules, 7 station lamps, drill (energy 2.5, r 22), vault door (energy 2, r 14), 3 valves, 3 wells, vault hall 10, Warden arena 6, gate 1 (r 26), star chamber 6, ship 3; spots are dig floodlights |
| Runtime changes | Snow follows the player and hides when `in_vault` (933-934). Gate light 1.0 to 3.5 (`_set_gate`). Valve light red to green, well light 0.6 to 3.0. **Environment and sun do not change in the vault** (D3) |

### 4.2 Ground and scatter
- `_build_terrain` 122-199: 171 x 171 vertices, 57,800 triangles, same shader and trimesh collision, 4 walls at +/-192. Colours: snow lerp, blue-grey drift, grey paths, ice blue at the lake, grey at station/landing/dig, blue on the north wall, rock above 18.
- The north ice wall is only terrain rising about 30 m in 7 m, i.e. three 2.35 m cells, so it is a stretched ramp [shot]; a 420 x 30 x 70 box "shelf" (218) caps it. Lake: disc r 29 alpha ice (198), no collision of its own (ground is flat at -0.6).
- Scatter `_build_scenery` 201-346, seed 909:

| Kind | Count | Method | Collision |
|---|---|---|---|
| Distant peaks + snow caps | 30 + 30, 70 to 160 m tall at radius 260 to 360 | own cones, 7 sides | none |
| Pines, scale 0.8 to 1.6 | 230 target: 690 green cones, 690 snow cones, 230 trunks | 3 MM | cyl r 0.4s |
| Rocks + snow caps | 90 tries, about 71 [est] | 2 MM | sphere above scale 1.4 |
| Ice spires | 46 less a few near the door: 18 lake, up to 16 wall, 12 den | 1 MM, unshaded glow | none |

### 4.3 Inventory
| Thing | Code | Size | Copies | Behaviour | Collision |
|---|---|---|---|---|---|
| Tuppence | t:388 | | 1 at (0,2,152) | launch tween, Smoke freed | yes |
| Trail lamps | t:397-400 | 3.5 m | 6 | static | none |
| Station modules: Operations 12x5x8, Generator Hall 10x6x9, Cold Store 9x4.5x7, Survey Lab 9x4.5x7, Hunter's Lodge 8x4x6 | `glacier.gd:162`, t:411-420 | | 5 facing the mast | static | box |
| Domes | g:191 | r 4.5, 3.5 | 2 | static | cyl |
| Comms mast | t:425-440 | 14.3 m | 1 at (-30,58) | `Blink` lamp | cyl r 1 |
| Fence posts | t:443-453 | 1.7 m | 25 at r 31 | static | none |
| Station lamps | t:455 | | 7 at r 29 | static | none |
| Crates | g:238 | 1.4 m | up to 8 station, up to 10 dig | static | yes |
| Geothermal valves | `charge_node.gd:43` | 3.2 m | 3 | ice shell hides, steam, wheel, lamp | layer 8 box |
| Steam pipes | t:488-491 | r 0.3 x 3 | 12 | static, visibly disjointed [shot] | none |
| Weather beacons | g:305 | 4.6 m | 4 | `Cups` spin, `Lamp` recolours | box |
| Frostjaw's cave | t:502-508 | 5 ice blobs, black mouth | 1 at (-112,-80) | static | **none** |
| Drill rig + bit | g:244 | 17 m, base r 4.5 | 1 at (20,3,-94) | bit spins and bobs until shut down | 4 legs |
| Krell huts | g:272 | 6x3x4 | 4 | static | yes |
| Floodlights | g:286 | 5 m | 4 | static | none |
| Banner poles + sign | t:530-534 | 5 m | 2 | static | none |
| Drill console | t:539-545 | 1.6 m | 1 at (20,-85) | screen recolours | box |
| Vault door arch, gold ring, portal | g:328 | 10.4 wide, 10.6 tall | 1 at (20,-107.5) | static, interact | 2 jambs |
| Vault shell | t:566-574 | 46 x 154, 16 m high | 1 at x 600 | static | yes |
| Entrance hall walls, 10 columns, gold bands, glyphs | t:576-584 | x +/-11, z 14 to 70 | 1 | static | walls |
| Inner door | t:586-590 | 5.6 x 8 | 1 at z 13 | toggled | toggled |
| Warden arena disc, 2 glyph rings, 14 wall panels | t:592-606 | r 16.5; panels at r 18.5 | 1 at z -8 | static | panels |
| Star chamber door | t:608-611 | 7 x 9 | 1 at z -27.5 | toggled | toggled |
| Gate: ring, plinth, jambs, disc, 3 inner rings, focus | t:613-634 | ring outer r 7, centre y 7.8 | 1 at z -58 | inner rings spin and show, disc recolours | **none** |
| Resonance wells | `charge_node.gd:89` | 4 m crystal | 3 at (-7,50) (7,38) (-7,26) | light up, 14 m beam | layer 8 box |
| Star motes | t:638-640 | tiny | 40 | static | none |
| Vault ice spikes | t:660-668 | 1.8 to 4.8 m | 24 | static | none |
| Pickups | t:824-838 | | 4 datapads, 11 supplies | | none |

**Model ranking:** 1 Veil gate; 2 glacier wall kit (4 modular ice cliffs, 20 to 45 m) with the vault door set in it; 3 drill rig; 4 station module kit (one body, 5 dressings, snow load); 5 pine set (3, snow baked in); 6 resonance well; 7 geothermal valve with separate ice shell; 8 vault column and wall kit; 9 vault doors (inner, chamber); 10 comms mast; 11 ice cave mouth; 12 ice spire cluster; 13 weather beacon; 14 Krell hut and floodlight (shared); 15 mountain peaks (3 silhouettes). Next: dome tent, sled, snow rocks, console, pipe run, lamp, crate.

### 4.4 Nodes gameplay touches
| Node | Used at | What must keep working |
|---|---|---|
| `valves[i]`, `wells[i]` | 476-486, 647-655, 903-906, 1014-1021 | `ChargeNode`: `lit`, `accepting`, `set_lit`, `charged`, node **`Wheel`**, `_glow_parts`, `_ice`, `_steam`, `_beam` |
| `beacons[i]` + `Cups`,`Lamp` | 957, 1532 | `rotation.y`, `material_override` |
| `drill_bit` | 514, 955, 1314 | `rotation.y`; `position.y` set to about 6.0 absolute, so the pivot origin must stay 6 m above the rig base |
| `vault["console_screen"]` | 545, 914, 1311 | taken as `console.get_child(1)`: **index lookup** |
| `vault["blink"]` | 438, 953 | `visible` |
| `vault["doors"][key]` | 420, 692 | door points from `module()` for NPC placement: ops, gen, store, lab, lodge |
| `vault["inner_door"]`,`["chamber_door"]` | 670-678 | StaticBody3D: `visible`, `collision_layer` |
| `vault["inside"]`,`["outside"]`,`["arena"]` | 553, 593, 657 | teleport points; Warden radius 16 |
| `gate["inner"]`,`["disc"]`,`["light"]`,`["centre"]` | 680-683, 959, 1453 | `visible`, `rotation.z`, `material_override`, `light_energy`. `gate["focus"]` is stored but not read |
| `_snow` | 933 | follows player |
| `warden._core`, `hands`; `frostjaw._model.scale` | 813-822, 805, 1587 | |
| `npcs[*]` via `_move_npc` | 751-757 | |
| Ceiling children loop | 568 | expects MeshInstance3D children |

`_auroras` is filled but never read.

### 4.5 Art direction [proposal]
Outside: crisp, not grey. Warm low sun on snow against saturated blue shadow (already the best part [shot]), so keep the sun angle, drop fog to around 0.003 and let peaks stay sharp with blue aerial tint. Snow needs sparkle, wind ripples and normal detail, footprints near trails, exposed gravel at the station; lake ice wants a cracked parallax texture with trapped bubbles and a sharp reflection. Move the aurora into the sky shader and let it tint ambient slightly. Station: chunky rounded polar pods on stilts, orange panels, frosted glowing windows, icicles, drifted snow on the windward side, prayer-flag-like marker pennants, steam from pipes after the valves open. The glacier is the hero landmark: replace the ramp with real layered blue cliffs with caves, overhangs and a frozen waterfall; keep `height_at` and collision unchanged behind it and clear 9 m either side of x 20 for the door.
Vault: switch Environment while `in_vault` (one hook beside line 934, and it covers saves, death and both teleports): background colour near (0.02,0.03,0.06), ambient from colour at low energy, no sky fog, light volumetric haze, sun off or masked. Then the 26 omnis in there (hall 10, arena 6, chamber 6, gate 1, wells 3) finally matter. Dark polished stone, thin gold inlay, cyan glyph lines that run ahead of the player as wells light, reflective floor. The star chamber should turn violet with a real star field overhead. Wonder, never menace.

---

## 5. Episode 4: Solenne (`solenne.gd`, 1,620 lines; helper Dunes)

**The place.** A sun-baked basin of cream dunes and red mesas where shipwrecked settlers built a colourful adobe town, below a gold and sandstone Veil-builder sun temple.
Different because it is open, hot and horizontal: long sight lines, cloth, domes and mirrors, with danger under the sand.

### 5.1 Light and atmosphere (`_build_environment`, 83-127)
| Setting | Value |
|---|---|
| Sky | top (0.22,0.45,0.82), horizon (0.98,0.84,0.64), curve 0.18, ground bottom (0.6,0.45,0.32), ground horizon (0.95,0.8,0.6), sun_angle_max 25, sun_curve 0.1 |
| Ambient / reflection | Sky 0.8 / Sky |
| Tonemap | Filmic, white 6 |
| Glow | 0.6, bloom 0.06, threshold 1.0 |
| Fog | (0.96,0.82,0.62), density 0.0032, sky_affect 0.2 |
| SSAO | 1.2 / 1.3 |
| Adjustments | saturation 1.1, contrast 1.05 |
| Sun | (1.0,0.92,0.78), energy 1.35, rotation (-42,150,0), shadows 120 m, 4 splits, blur 1.2 |
| Gas giant | r 90 glow at (-420,260,-620), ring 125 to 175; fogged flat (D5) |
| Veil | cylinder r 900, h 70, y 40, additive violet/blue; at the far plane (D1) and not visible in the shots I viewed |
| Sand | CPUParticles3D 260, box 30 x 3 x 30, offset (-12,1.5,0) from player |
| Other lights | About 39 omni + 2 spots, no shadows: 5 landing lamps, 7 houses, about 10 town lamps, 3 jammers, 10 plaza wall, engine 1 (energy 0.6, r 30), ship 3; spots at the Krell camp |
| Runtime changes | Engine light 0.6 to 4.0 and a 200 m beam when `engine_on`; pump lamps red to green; `_gas_giant` turns 0.003 rad/s |

### 5.2 Ground and scatter
- `_build_terrain` 129-206: same mesh recipe as Tessaly. Height: broad noise, sine dune ridges (`sin(x*0.07 + z*0.045 + n*3)`, full strength only in the dune sea x > 62, -50 < z < 140), canyon walls 14 m between z -60 and 20, ruin shelf at 6, cliffs beyond 150. Colour: sand, lit ridge tint, trail brown, green at oasis, pale stone in ruins, red rock above 14.
- Oasis pool: flat disc r 10.5 at y 0.6, plain alpha material, no water shader, no swimming (`water_level` is -1000).
- Scatter `_build_scenery` 208-356, seed 1707:

| Kind | Count | Method | Collision |
|---|---|---|---|
| Horizon mesas, 3 bands each | 26 x 3 = 78, 40 to 110 m tall at radius 250 to 360 | own | none |
| Palms | 22 oasis, about 9 town, about 14 wild [est] | 2 MM (6 trunk + 7 frond boxes each) | cyl r 0.35s |
| Red boulders | 110 tries, about 72 [est] | MM | sphere above scale 1.4 |
| Scrub | 260 tries, about 184 [est] | MM, green blobs, no shadow | none |
| Hoodoos 10 to 18 m | up to 11 | own, 3 parts | cyl |

### 5.3 Inventory
| Thing | Code | Size | Copies | Behaviour | Collision |
|---|---|---|---|---|---|
| Tuppence | s:420 | | 1 at (10,2,152) | launch tween | yes |
| Wayfarer hull plate | s:429 | 6 x 3 | 1 at (22,140) | static, story prop | none |
| Trail lamps | s:431 | 3.5 m | 5 | static | none |
| Houses: Meeting Hall 14x6x10, Zara's 9x4.5x7, Post 8x4x6, Hale Farmstead 9x4x7, 3 homes 6x3.5x5 | `dunes.gd:187`, s:440-452 | | 7 facing the square | awnings static | box |
| Town well, bell, frame | s:455-466 | r 2.4, 3.8 m | 1 at (-45,72) | bell static | cyl |
| Market stalls | `Structures._stall`, s:469-476 | | 4 | static | counter |
| Town lamps | s:478 | | about 10 | static | none |
| Wooden crates | s:487 | 1.4 m | up to 9 | static | yes |
| Signal jammers | `generator.gd`, s:502-510 | 3 m | 3 | as Halcyon | layer 8 |
| Jammer dish, pole, crate | s:512-515 | r 1 | 3 sets | static | crate |
| Wind pumps | d:230 | 7.6 m, rotor r 1.6, tank | 3 | `Rotor`, `Lamp` | box + tank |
| Irrigation channels | s:528-530 | 0.9 x 3 | 12 | static, never fill | none |
| Courier rings | d:340 | r 3 | 6 | toggled in the race | none |
| Lookout tower | s:541-553 | 10.6 m | 1 at (-142,-86) | static, not climbable | box 3.6 x 8 |
| Ruin gate pylons, fallen lintel | s:561-567 | 3 x 12 x 3 | 2 + 1 at (6,-58) | static | yes |
| Avenue pillars | d:255, s:570-573 | 9 m, a third broken | 10 at x +/-8 | static | yes |
| Fallen blocks, broken pillars | s:577-589 | 1.5 to 4 m | up to 26 | static | yes |
| Broken walls | s:590-593 | 12 x 3.5 | 3 | static | yes |
| Buried statue head | s:594-596 | r 2.4 | 1 at (-18,-64) | static | none |
| Sun mirrors, levers | d:268, s:598-613 | dais 8 m, disc r 1.7 | 3 | pivot tweens, beam made | dais, lever |
| Krell huts, floodlights, crates, flag mast | s:616-637 | | 3, 2, up to 9, 1 | static | huts, crates, mast |
| Plaza floor, 2 rings, 12 rays | s:643-648 | r 19.5 | 1 at (0,-122) | static | none |
| Plaza ring wall | s:650-658 | 6.8 x 7 panels at r 21 | 18 | static | yes |
| Plaza posts, 2 force walls | s:659-669 | 9 m; walls 5.6 x 7 | 4 + 2 | walls toggled | toggled |
| Sun Engine | d:289 | pyramid 22 x 15.4 x 8, stairs 8 x 1 m, ring r 5.6 and core r 2.2 at 16 m | 1 at (0,6,-152) | ring spins, core/beam/light switch | steps |
| Vance's escape pod | s:1394-1405 | 2.5 m | 1 | spawned, tweened, freed | none |
| Pickups | s:829-844 | | 4 datapads, 16 supplies | | none |

Stair note: each stair step is 1.0 m high and the player must jump up them to reach `engine["top"]`. Keep the step colliders or add a hidden ramp if remodelled.

**Model ranking:** 1 Sun Engine (pyramid, separate ring, core); 2 sun mirror; 3 Saltreach house kit (3 sizes, separate tintable dome and awning); 4 palm (fixes D4); 5 ruin kit (whole and broken pillar, blocks, wall, inlay); 6 ruin gate pylons with fallen lintel; 7 mesa and hoodoo kit (4 strata shapes); 8 wind pump; 9 statue head; 10 town well and Wayfarer bell; 11 plaza wall panel and post; 12 Wayfarer wreck, much bigger; 13 lookout tower; 14 signal jammer (Solenne skin of the generator); 15 market stall with goods. Next: Krell hut and flag mast, courier ring, lamp, boulders, scrub, escape pod.

### 5.4 Nodes gameplay touches
| Node | Used at | What must keep working |
|---|---|---|
| `mirrors[i]` = {root, pivot, beam} | 603, 1311-1327 | pivot tweened to `Vector3(-atan2(dy,flat), atan2(dx,dz), 0)`: **+Z of the pivot is the reflecting face**. Beam runs pivot to `engine["core"]` |
| `engine["ring"]` | 960 | `rotation.y` every frame |
| `engine["core"]`,`["beam"]`,`["light"]` | 680-683, 1314, 1428 | `material_override`, `visible`, `light_energy`; core must be one mesh node at the ring centre |
| `engine["top"]`,`["centre"]` | 672-673, 766, 887 | Ilsa's spot and marker |
| `barriers["south"/"north"]` | 663-678, 1307 | StaticBody3D: `visible`, `collision_layer`; MeshInstance3D children looped |
| `pumps[i]` + `Rotor`,`Lamp` | 955-959, 1493 | `get_node` with no null check; rotation about **Z** |
| `rings[i]` | 1530-1568 | `visible`, `global_position` (3 m above ground) |
| `jammers[i]` | 501-510, 907, 1025 | `ShieldGenerator` with `label_text` |
| `doors[key]` | 452, 492, 692 | hall, zara, post, tamsin, home1-3 |
| `stall_root.get_child(i)` | 476 | one child per stall |
| `_gas_giant`, `_sand` | 961, 937 | if moved to the sky shader, delete both lines together |
| `juggernaut`, `drones`, `_reinforcements`, `_camp_alive` | 800-827, 1382 | plaza radius 20 |
| `well` child `Bell` | 465 | named, never used: free to animate |

### 5.5 Art direction [proposal]
The level is currently one beige; separate it into four materials: cream wind-rippled sand, terracotta strata, bleached sandstone with real gold, and saturated cloth. Deepen the sky to a true cobalt overhead, warm only the last few degrees, cut fog to about 0.0018 and shift it toward peach so mesas read as layered silhouettes. Put the ringed giant and the Veil curtain in the sky shader; Wren says the Veil is "like a curtain of light around the whole sky", so it should be a visible band. Sand: ripple normals aligned with the dune ridges, sparkle, blowing crest streamers on dune-sea ridges, and rock shelves around safe ground so players can read where duneborers cannot go. Saltreach: rounded adobe with painted doors, mosaic domes, shade sails strung between houses, hanging lamps, pots, recycled Wayfarer panels, carrots drying. Oasis: real water with reeds, lilies, and shade. Sunspire: huge, sunlit and proud, with gold inlay that reflects; when each mirror turns, a line of gold light should travel along the avenue. The Engine lit is the finale: beam, god rays, floating rings, and a warm pulse over the basin. Heat shimmer only at distance.

---

## 6. Practical notes for whoever builds this
- **Order that unblocks most:** sky and atmosphere helper, ground shader, Build bevel and cache, Tuppence, foliage meshes, then per-level kits.
- **Prop loader:** load a glb once, cache meshes, apply materials by name, and expose `instantiate` for one-offs and `mesh(name)` for `Foliage.scatter` and `Glacier.multimesh`. Those two set `material_override`, so multi-surface meshes need an optional "keep surface materials" path.
- **Triangle targets [proposal]:** trees 1.5k to 3k with LODs (the importer already generates LODs), grass clumps below 60, houses 3k to 8k, landmarks 10k to 30k, distant pieces below 500.
- **RNG order matters.** Scatter, crates and rocks share one generator per function. Adding or removing a `rng` call shifts everything after it, possibly onto paths or doors. Use a separate generator for new dressing.
- **Randomness that already differs per load** (uses global `randf`): Mossgate crate yaw, stall goods, gully crates, folk hair and hats.
- **Lights:** none of the omnis cast shadows. Give shadows to one or two hero lights per area only. Floodlight spots have no distance fade; add one.
- **sRGB fix changes balance.** After converting COLOR in the ground and foliage shaders everything gets darker and richer; re-tune in all levels that use them, and the menu for foliage.
- **Tests:** `_test.gd` drives these levels directly and uses `w.targets, crystals, boss, generators, archive["gate_point"/"inside_point"], depot["lift"], reactor["arena"], arena["centre"], valves, wells, beacons, warden, jammers, pumps[0], rings, barriers["south"/"north"], engine["top"], juggernaut, _vp, _rp, _town_point`. Keep those names.

## 7. What I could not confirm
- Frame cost: nothing was run. Counts marked [est] ignore the height noise.
- Whether the Veil on Solenne is ever visible from the plaza side; geometry says only a sliver beyond about 900 m is lost there, so parts may show off-axis.
- Boss, enemy and NPC bodies are placed by these levels but belong to other reports; only their placement is covered here.
