# Fonts, icons, particles and textures we may ship

Everything listed as **downloaded** is on disk with its licence text and a `SOURCE.txt` (URL, commit, author). Nothing was executed; nothing in the project was touched. No Godot or Blender run was made, so points marked [engine] are from knowledge of Godot 4 and need one check in a real import.

Root: `/tmp/claude-0/s/798204228421/scratchpad/assets_src/` (called `A/` below)

| Folder | What | Licence | Size |
|---|---|---|---|
| `A/fonts/` | 9 families, specimens in `_specimens/` | OFL 1.1 | 3 MB |
| `A/icons/kenney_input_prompts/` | 1,244 files: keyboard and mouse, Xbox, PlayStation, generic, flairs (SVG + 128 px PNG) | CC0 | 5 MB |
| `A/icons/phosphor/` | 214 icons x `fill`, `bold`, `duotone` (SVG) | MIT | 3 MB |
| `A/icons/kenney_crosshairs/` | 200 crosshairs, 128 px, `white128/` and `outline128/` | CC0 | 1 MB |
| `A/particles/` | 96 + 68 + 9 particle sprites | CC0 | 16 MB |
| `A/textures/` | 86 tileable PBR sets at 1K | CC0 | 360 MB |
| `A/_preview/` | contact sheets, look at these first | - | - |
| `A/_tools/` | `texture_stylize.py`, `texture_fetch.py`, `contact_sheet.py` (written by me, run with `python3 -I`) | - | - |
| `A/CREDITS_VISUAL.txt` | the exact credit lines, ready to ship | - | - |

**Headline:** textures are not a gap. Mirrors of nearly all of ambientCG and Poly Haven are reachable on GitHub, so every material on the wish list has a real CC0 set. Generating with numpy is only needed for sci-fi things listed under Gaps.

---

## 1. Fonts

Source for all: `https://github.com/google/fonts`, commit `ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9` (18 Dec 2026), folder `ofl/<name>/`. 16 display, 8 text and 10 code/condensed faces were rendered with game text and compared: `A/fonts/_specimens/spec_display.png`, `spec_ui.png`, `spec_codes.png`.

**Use this set.** It is the same set the UI report (`notes/ui.md`, section 4.3) chose. I agree with it after my own comparison, so there is one answer.

| Role | File (under `A/fonts/`) | Why |
|---|---|---|
| Display: logo, area titles, stamps, big numbers | `lilita_one/LilitaOne-Regular.ttf` | Fat, cheeky, still readable at 20 px. Narrow for its weight: "JAX AND PIP ADVENTURES" is 723 px wide at size 92, against 803 for Titan One, so long titles fit |
| Label: buttons, headings, HUD labels, signs | `barlow_semi_condensed/BarlowSemiCondensed-{SemiBold,Bold,ExtraBold}.ttf` | Shipping-label look, narrow |
| Body: dialogue, summaries, settings | `atkinson_hyperlegible_next/AtkinsonHyperlegibleNext[wght].ttf` + `-Italic[wght].ttf` | Clearest of the eight at 12-15 px; I, l, 1 and O, 0 all differ |
| Code: waybills, timers, counters | `chivo_mono/ChivoMono[wght].ttf` | Equal digit widths |

Also downloaded as alternates: `titan_one` (rounder logo), `fredoka`, `nunito` (warmer body text, equal digit widths), `red_hat_mono`, `barlow_condensed`.

Facts that will bite:
- **Variable fonts open at their default weight.** Defaults: Atkinson 400, Chivo Mono 500, **Nunito 200 and Fredoka 300 (hairline thin)**. Always wrap in a `FontVariation` with `variation_opentype` `wght` set. Ranges: Atkinson 200-800, Chivo Mono 100-900, Nunito 200-1000, Fredoka wght 300-700 and wdth 75-125.
- **No arrows or symbols.** None of the nine has `▶ ▲ ▼ ● ■ ◆ ★ ✓ ✕ ♥`, and only Red Hat Mono has any arrows (up and down only). Use icons. All have full ASCII, `ñ`, `•`, `·`, `–`, `—`, `…`, curly quotes, `×`, `°`. The only non-ASCII letter in the game's scripts is the `ñ` at `scripts/world/kaldra.gd:1209`.
- **Digits:** only Nunito, Chivo Mono and Red Hat Mono have equal digit widths. In Lilita, Barlow and Atkinson the `1` is much narrower, so a running clock or counter wobbles.
- **Line height** (multiple of size): Lilita 1.143, Barlow 1.2, Chivo Mono 1.19, Atkinson 1.3, Nunito 1.364. Code that places text by hand with a baseline must be rechecked.
- **Do not turn on MSDF** for the variable files [engine]: overlapping outlines can show inside letters. Normal rasterised import is fine. Turn mipmaps on for any font used by Label3D.
- Lilita has a Reserved Font Name: ship the file unmodified (no subsetting, no renaming). Same for Titan.
- Lilita One is also the font in Kenney's starter kits. That is legal and harmless, but it is not unique to us.

Places that use the engine font directly today, so a Theme alone will not reach them: `scripts/ui/hud.gd:34` (all `draw_string` calls at 299-300), `scripts/ui/menus.gd:343`, `Build.label` at `scripts/world/build.gd:133` (about 105 calls), and Labels built in `scripts/flight/flight.gd:294-376` and `scripts/world/haven.gd:1457-1560`. `flight.gd:296` draws the target box as the text `"[    ]"` and `flight.gd:365` the crosshair as `"+"`: both change size and shape with the font, so replace them with sprites (`crosshair025`, `crosshair007`).

---

## 2. Icons

### 2a. Input prompts: Kenney Input Prompts 1.5A, CC0
Mirror `https://github.com/Maaack/Kenney-Input-Prompts`, commit `68c6f1b4f08d23d966d8ba92eb058cb15cdd54f6`. Kenney's own site is not reachable. 1,242 of the 1,244 files are byte-identical in a second, unrelated mirror (`Legerdo/kenney-input-prompts-webmcp`), so the copy is sound.
Layout: `kenney_input_prompts/{keyboard_mouse,xbox,playstation,generic,flairs}/{svg,png128}/`. SVGs are 64 x 64, white, plain paths, no `<text>`. Preview: `A/_preview/prompts.png`.

Every binding in `autoload/game.gd:59-107` has a glyph (all file names below checked):

| Action | Keyboard | Xbox pad |
|---|---|---|
| move | `keyboard_w` `_a` `_s` `_d` | `xbox_stick_l` |
| look | `mouse_move` | `xbox_stick_r` |
| jump | `keyboard_space` | `xbox_button_color_a` |
| sprint | `keyboard_shift` | `xbox_stick_l_press` |
| dodge | `keyboard_q` | `xbox_button_color_b` |
| interact | `keyboard_e` | `xbox_button_color_y` |
| melee | `keyboard_f` | `xbox_button_color_x` |
| fire / aim | `mouse_left` / `mouse_right` | `xbox_rt` / `xbox_lt` |
| weapon next / prev | `mouse_scroll_down` / `mouse_scroll_up` | `xbox_rb` / `xbox_lb` |
| weapon_1 to weapon_10 | `keyboard_1` to `keyboard_9`, `keyboard_0` | - |
| tether | `keyboard_g` | `xbox_dpad_down` (or `xbox_stick_r_press`) |
| uplink | `keyboard_h` | `xbox_dpad_left` |
| journal | `keyboard_j` | `xbox_button_view` |
| map | `keyboard_m` | `xbox_dpad_up` |
| pause | `keyboard_escape` | `xbox_button_menu` |
| reload | `keyboard_r` | no pad binding exists |

PlayStation equivalents: `playstation_button_color_{cross,circle,square,triangle}`, `playstation_trigger_{l1,r1,l2,r2}`, `playstation_button_{l3,r3}`, `playstation_dpad_*`, `playstation5_button_options`, `playstation5_button_create`. The art is CC0; the button symbols are the platform owners' trade marks. Using them only to name buttons is normal practice.
Pick the PNG for sizes near 32-64 px with mipmaps, or the SVG imported at the exact size.

### 2b. General icons: Phosphor Icons 2.1.1, MIT
`https://registry.npmjs.org/@phosphor-icons/core/-/core-2.1.1.tgz`. Preview of all 214: `A/_preview/ph_icons.png`. Chosen over Tabler 3.61.0 (MIT) and Lucide 1.94.0 (ISC), both also reachable, because the solid `fill` weight is rounded and chunky and reads at 20 px; the other two are mainly thin line icons. No brand logos were taken.
I changed `currentColor` to `#ffffff` so `modulate` can tint them (allowed by MIT). The SVGs have a 256 x 256 viewBox and no width or height, so set the import scale (0.25 gives 64 px) [engine].
Good fits: `package`, `envelope`, `mailbox`, `stamp`, `barcode`, `signature`, `paper-plane-tilt`, `rocket-launch` (courier); `heart`, `shield`, `coins`, `treasure-chest`, `storefront`, `trophy`; `map-trifold`, `map-pin`, `compass`, `navigation-arrow`; `magnet` (Grav Sling), `lightning` (Arc Caster), `snowflake` (Frost Lance), `disc` (Ricochet Disc), `link` (Tether), `broadcast` or `terminal-window` (Uplink), `parachute` or `wind` (Glider), `hammer`; `skull`, `warning`, `check-fat`, `gear-six`, `floppy-disk`, `lock-key`.
The UI report wants its own 24-grid set in `assets/ui/icons/`. Use `fill/*.svg` for the generic ones, and draw only what Phosphor lacks: the ten guns in profile, Pip's face, the three mission-class badges.

### 2c. Crosshairs: Kenney Crosshair Pack, CC0
Mirror `https://github.com/ETdoFresh/kenney.nl`, commit `45df48c4d45f8716216b1a9e22df0b69cd9f5932`. Preview `A/_preview/cross.png`. Suggested: Blaster `007`, Crossbow `118`, Phaser `054`, Scattergun `157`, Arc Caster `088`, Airmail `026`, Frost Lance `048`, Prism `043`, Grav Sling `181`, Disc `176`, no weapon `001`. File names are `crosshair001.png` to `crosshair200.png`.

---

## 3. Particle sprites (all Kenney, all CC0)
Preview: `A/_preview/parts.png`.

| Folder in `A/particles/` | Contents | Source, commit |
|---|---|---|
| `kenney_particle_pack/` | 96 PNG, 512 x 512, white on transparent: `circle`, `dirt`, `fire`, `flame`, `flare`, `light`, `magic`, `muzzle`, `scorch`, `scratch`, `slash`, `smoke_01-10`, `spark`, `star`, `trace`, `twirl`, `window` | `github.com/Calinou/kenney-particle-pack`, `ab7086639ee73be31abd87feb21bf1402d4e8144` |
| `kenney_smoke_particles/` | full colour, about 370-590 px, not square: `whitePuff00-24`, `blackSmoke00-24`, `explosion00-08`, `flash00-08`. Do not ship `preview.png`, `sample.png` | `github.com/ETdoFresh/kenney.nl/smokeparticleassets`, `45df48c4...` |
| `kenney_starter_kits/` | hard-edged cartoon sprites: `racing_smoke` (scalloped puff), `platformer_particle`, `match3_sparkle` (four-point star), `fps_burst` (2 frames, 512 x 256), `fps_hit`, `blob_shadow`, 2 crosshairs, coin | official `github.com/KenneyNL/Starter-Kit-{FPS,Racing,Match-3,3D-Platformer}`, commits in `SOURCE.txt`. Code there is MIT, sprites are stated CC0 in each README |

Picks for `scripts/combat/fx.gd`:

| Effect | Sprite |
|---|---|
| Muzzle flash | `muzzle_02`, `muzzle_04`, random roll, additive, 0.05 s |
| `FX.sparks` | `trace_06` stretched along velocity, plus `star_07` at the hit |
| `FX.flash` | `star_09` or `light_01`, additive, instead of the growing sphere |
| `FX.explosion` smoke | `racing_smoke` for the bright cartoon look; `whitePuff*` tinted if softer is wanted |
| `FX.explosion` core | `flash00-02` then `explosion00-02` |
| `FX.ring` ground ring | `circle_03` or `light_03` on a flat quad |
| `FX.beam` / Arc Caster | `spark_05`, `spark_06` (tile top to bottom), `spark_07` (sideways) |
| Hammer swing / dodge | `slash_03`, `slash_04` / `twirl_01` |
| Landing dust, footsteps | `smoke_04`, `smoke_07`, `racing_smoke` |
| Scorch decal | `scorch_01-03` tinted dark |
| Pickup and mission sparkle | `match3_sparkle`, `star_06` |
| Contact shadow under Pip, drones | `blob_shadow` |

There is no dedicated trail strip. `trace_06` or `trace_07` works as a trail texture. Ship at 128 or 256 px; 512 is wasted on particles. The pack PNGs are palette mode, which Godot imports normally [engine].

---

## 4. Textures

### 4a. Source and licence
- 85 sets by **ambientCG (Lennart Demes)** and 1 by **Poly Haven**, both CC0 1.0.
- Taken from the `github.com/zuujis-cc0/*` mirrors. Each mirror repository carries the CC0 text, names the original page for every asset and lists a SHA-256 for every file. Mirror repository and commit are in each set's `SOURCE.txt` and in `A/textures/index.json`.
- Checks made: all 435 files matched the listed SHA-256. 12 sets were compared with a second, unrelated mirror (`Papyszoo/CC0-Public-Domain-Textures`, CC0): all 12 are the same pictures (correlation 0.92-1.00).
- **Not checked by me:** the licence pages on ambientcg.com and polyhaven.com, because those hosts are blocked here. Web search results quote both sites as CC0, ambientCG explicitly including redistribution as files.

### 4b. What is in a set
`Color.jpg` (sRGB), `NormalGL.jpg` (+Y up, which is what Godot wants), `Roughness.jpg`, `Displacement.jpg`, and where they exist `AmbientOcclusion.jpg`, `Metalness.jpg`, `Opacity.jpg`, `Emission.jpg`. 1024 x 1024 unless noted. DirectX normals, `.blend`, `.usdc`, `.tres` and `.mtlx` files were left out. I wrapped every set 2 x 2 (`A/_preview/textures_tiled.png`) and all tile without a visible seam. `leaf_single` is a cut-out card, not a tile.
Real-world size in metres is not recorded in the mirror, so choose the scale by eye.

Columns: "Mean" = average colour of Color.jpg (needed for tinting), "Bump" = normal map strength (0.01 almost flat, 0.35 very strong), "Rough" = average roughness. H height, AO occlusion, M metalness, A opacity, E emission.

| Folder | Asset ID | Mean | Bump | Rough | Extra maps |
|---|---|---|---|---|---|
| rock_chunky_blue | Rock058 | `#50565b` | 0.16 | 0.65 | AO H |
| rock_chunky_grey | Rock062 | `#545145` | 0.17 | 0.72 | AO H |
| rock_dark_blue | Rock035 | `#141f22` | 0.27 | 0.69 | AO H |
| rock_mossy | Rock063 | `#867d3f` | 0.09 | 0.44 | AO H | 1024x512
| cliff_strata_red | Rock061 | `#5d504a` | 0.17 | 0.68 | AO H |
| cliff_strata_grey | Rock022 | `#666663` | 0.24 | 0.54 | AO H |
| cliff_sandstone | Rock029 | `#7d5538` | 0.25 | 0.75 | AO H |
| cliff_strata_white | Rock019 | `#b6b8b5` | 0.14 | 0.51 | AO H |
| lava_crust | Rock033 | `#302a23` | 0.27 | 0.70 | AO H |
| lava_cracks | Lava002 | `#47363e` | 0.21 | 0.41 | H E |
| lava_molten | Lava004 | `#b14830` | 0.09 | 0.56 | H E |
| sand_smooth | Ground093C | `#cbb893` | 0.06 | 0.59 | AO H |
| sand_dimpled | Ground054 | `#9c8b6e` | 0.15 | 0.67 | AO H |
| sand_dune_ripples | Ground098 | `#c09f77` | 0.10 | 0.65 | AO H |
| sand_beach_fine | Ground061 | `#c8c1aa` | 0.05 | 0.62 | AO H | 1024x512
| snow_soft | Snow010A | `#dfeffc` | 0.07 | 0.71 | AO H |
| snow_windblown | Snow008A | `#dfeefc` | 0.07 | 0.71 | AO H |
| snow_patchy_rock | Snow012 | `#9e9c9e` | 0.11 | 0.45 | AO H |
| ice_cracked | Ice002 | `#698076` | 0.03 | 0.21 | H |
| ice_cracked_large | Ice003 | `#4f5d5e` | 0.01 | 0.14 | H |
| grass_lawn | Grass005 | `#67852d` | 0.10 | 0.70 | AO H |
| grass_clover | Grass001 | `#455d29` | 0.15 | 0.54 | AO H |
| moss | Moss002 | `#4d681b` | 0.16 | 0.61 | AO H |
| dirt_brown | Ground103 | `#7c6a52` | 0.13 | 0.66 | AO H |
| soil_dark | Ground048 | `#5b4337` | 0.17 | 0.67 | AO H |
| ground_red | Ground066 | `#966f46` | 0.11 | 0.55 | AO H |
| forest_floor | Ground068 | `#725e2f` | 0.16 | 0.60 | AO H |
| mud_wet | Ground050 | `#9e8768` | 0.19 | 0.45 | AO H |
| mud_soft | Ground051 | `#64533d` | 0.18 | 0.68 | AO H |
| mud_cracked | mud_cracked_dry_riverbed_002 | `#8f7861` | 0.18 | 0.78 | AO H |
| pebbles | Rocks023 | `#8a8885` | 0.27 | 0.54 | AO H |
| rubble_blue | Rocks005 | `#767383` | 0.19 | 0.58 | AO H |
| concrete_smooth | Concrete016 | `#7e8387` | 0.09 | 0.63 | H |
| concrete_cracked | Concrete023 | `#848384` | 0.07 | 0.90 | H |
| concrete_panels | Concrete007 | `#7b7b7d` | 0.02 | 0.53 | AO H |
| plaster_white | Plaster001 | `#d7d3d0` | 0.09 | 0.79 | H |
| plaster_cracked | PaintedPlaster017 | `#bebfbb` | 0.13 | 0.52 | H | 1024x512
| plaster_worn_blue | PaintedPlaster002 | `#5d80c7` | 0.02 | 0.47 | H |
| painted_metal_red | PaintedMetal004 | `#f74d4c` | 0.03 | 0.15 | H M A |
| painted_metal_blue | PaintedMetal002 | `#4370e4` | 0.03 | 0.21 | H M A |
| painted_metal_yellow | PaintedMetal001 | `#efb44c` | 0.04 | 0.22 | H M A |
| painted_metal_white_chipped | PaintedMetal012 | `#d8d7d6` | 0.04 | 0.28 | AO H M |
| painted_metal_white_rusty | PaintedMetal010 | `#dadbd6` | 0.04 | 0.34 | AO H M |
| hazard_stripes_rusty | PaintedMetal016 | `#856f11` | 0.09 | 0.63 | AO H M |
| metal_brushed | Metal009 | `#929598` | 0.02 | 0.47 | H M |
| metal_brushed_light | Metal011 | `#9ca1a5` | 0.01 | 0.54 | H M |
| metal_worn_steel | Metal049C | `#f8f7f3` | 0.01 | 0.21 | H M |
| metal_brass_worn | Metal048C | `#f9df99` | 0.01 | 0.28 | H M |
| metal_copper_patina | Metal058B | `#d4c6b7` | 0.01 | 0.34 | H M |
| metal_dark | Metal046B | `#3f3f40` | 0.02 | 0.35 | H M |
| foil_gold | Foil002 | `#eed895` | 0.19 | 0.05 | AO H M |
| metal_rusted | Metal053C | `#a68e7f` | 0.01 | 0.59 | H M |
| metal_rust_full | Rust007 | `#874a27` | 0.03 | 0.80 | AO H |
| hull_panels | MetalPlates006 | `#464a4b` | 0.06 | 0.30 | H M |
| hull_panels_mixed | MetalPlates008 | `#8b8e92` | 0.03 | 0.28 | H M |
| hull_riveted | MetalPlates001 | `#81878d` | 0.03 | 0.27 | H M |
| hull_plates_plain | MetalPlates004 | `#51565c` | 0.02 | 0.31 | H M |
| corrugated_painted | CorrugatedSteel007A | `#7eaab7` | 0.14 | 0.40 | AO H M |
| deck_plate | DiamondPlate008C | `#6c6d72` | 0.06 | 0.47 | AO H M |
| deck_plate_yellow | DiamondPlate006C | `#c17b53` | 0.09 | 0.40 | AO H M |
| deck_grate | MetalWalkway010 | `#313138` | 0.14 | 0.47 | H M A |
| mesh_hex | SheetMetal002 | `#cfcfcf` | 0.16 | 0.21 | H M A |
| planks_brown | Planks012 | `#584737` | 0.15 | 0.73 | AO H M |
| planks_grey | Planks023A | `#5a4f46` | 0.06 | 0.85 | AO H M |
| planks_pale | Planks021 | `#c4ab77` | 0.06 | 0.68 | AO H |
| planks_painted_teal | PaintedWood009B | `#718d70` | 0.04 | 0.50 | AO H |
| bark_rough | Bark012 | `#8c7c55` | 0.25 | 0.67 | AO H |
| bark_pale | Bark007 | `#a5a28a` | 0.30 | 0.53 | AO H |
| leaves_scattered | ScatteredLeaves007 | `#785538` | 0.06 | 0.50 | H A |
| leaves_carpet | ScatteredLeaves001 | `#8b6038` | 0.10 | 0.50 | H A |
| leaf_single | Leaf001 | `#44561e` | 0.12 | 0.45 | AO H A |
| fabric_canvas | Fabric045 | `#c5c4c2` | 0.24 | 0.53 | AO H |
| fabric_weave | Fabric030 | `#5e5e5e` | 0.34 | 0.73 | AO H |
| fabric_quilted | Fabric048 | `#f4f4f3` | 0.15 | 0.53 | AO H |
| leather_white | Leather025 | `#d9d4d0` | 0.05 | 0.37 | H |
| leather_brown | Leather023 | `#6e4d29` | 0.06 | 0.47 | H |
| roof_tiles_terracotta | RoofingTiles012A | `#a66046` | 0.20 | 0.62 | AO H A |
| roof_tiles_dark | RoofingTiles013A | `#323136` | 0.18 | 0.50 | AO H A |
| roof_scales_slate | RoofingTiles002 | `#404340` | 0.18 | 0.70 | H |
| thatch | ThatchedRoof001A | `#6f6355` | 0.16 | 0.70 | AO H |
| paving_stone | PavingStones017 | `#979795` | 0.14 | 0.52 | AO H |
| cobble_blue | PavingStones012 | `#8b96af` | 0.35 | 0.55 | AO H |
| cobble_rough | PavingStones016 | `#81838e` | 0.24 | 0.50 | AO H |
| rubber | Rubber004 | `#2a2c32` | 0.10 | 0.59 | H |
| plastic_scuffed | Plastic013B | `#ebe7e6` | 0.05 | 0.45 | H |
| solar_panel | SolarPanel003 | `#46505a` | 0.01 | 0.18 | H M |

### 4c. The one big style warning
These are photo scans: dull, brown and dark. Used raw they would make the game look muddy and realistic, against its bright tone. The colours already in the scripts are the art direction; the textures should only add grain, joints and relief.

Tested recipe (see `A/_preview/stylised_demo.png`: top row raw, middle row recoloured, bottom row with the normal map lit):
1. `python3 -I A/_tools/texture_stylize.py A/textures/<set> <outdir> 512` writes `Detail.png` (median-smoothed, neutral, linear mean 0.5) and `Style.jpg` (smoothed, original colour).
2. In the shader multiply the palette colour by the detail map:
```
uniform sampler2D detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float detail_amount = 0.6;
// tint = the old Build.mat colour, or COLOR.rgb on terrain
ALBEDO = tint * mix(vec3(1.0), texture(detail, uv).rgb * 2.0, detail_amount);
```
(The picture was made with the same maths in numpy; the shader text itself has not been run.) Detail amount 0.6 with full normal strength looked right. Sand, bricks, planks, roof tiles and hull panels come out clean and cartoon-like; the normal map does most of the work.

For raw use without any recolouring only these are bright enough: `painted_metal_red`, `_blue`, `_yellow`, `grass_lawn`, `moss`, `lava_molten`, `cobble_blue`, `snow_*`, `sand_smooth`.

### 4d. Suggested mapping to the existing material functions
| Function (file) | Set | Colour stays |
|---|---|---|
| Terrain ground, `ground.gdshader`, by level: Verdance and Haven | `grass_lawn`, slopes `rock_chunky_grey`, path `dirt_brown` | COLOR |
| Tessaly | `snow_soft`, slopes `rock_chunky_blue`, lake `ice_cracked_large` | COLOR |
| Solenne | `sand_dune_ripples`, slopes `cliff_strata_red` | COLOR |
| Embrys | `lava_crust`, slopes `cliff_strata_grey`, cracks `lava_cracks` (has Emission) | COLOR |
| Oriel | `sand_beach_fine`, `pebbles`, slopes `cliff_strata_white` | COLOR |
| Kaldra | `ground_red`, slopes `cliff_sandstone` | COLOR |
| Meridian | `mud_cracked` (day), `snow_patchy_rock` (night), slopes `rock_dark_blue` | COLOR |
| Seren | `moss`, `grass_clover`, slopes `cliff_strata_white` | COLOR |
| Vesper | `rubble_blue`, slopes `cliff_strata_red` | COLOR |
| Structures `m_hull` / `m_orange` (structures.gd:6-7), Glacier `m_panel` | `hull_panels_mixed` normal + `painted_metal_white_chipped` roughness | yes |
| `m_metal`, `m_steel` (all files) | `metal_brushed`; floors `deck_plate` | yes |
| `m_dark` | `metal_dark` | yes |
| `m_krell` (same yellow 0.95, 0.72, 0.15 in every file) | `painted_metal_yellow`; trims `hazard_stripes_rusty` | yes |
| `m_wood` / `m_wood_dark` | `planks_grey` / `planks_brown` | yes |
| `m_stone`, `m_stone_dark` | `concrete_cracked`, floors `paving_stone` | yes |
| `m_sandstone`, `m_redrock`, `m_adobe` (dunes.gd) | `cliff_sandstone`, `cliff_strata_red`, `plaster_cracked` | yes |
| `m_basalt` (ashlands, twilight) | `lava_crust` | yes |
| `m_lava` (ashlands.gd:188) | `lava_molten` with Emission | from texture |
| `m_rust` | `metal_rust_full` | from texture |
| `m_brass`, `m_gold` | `metal_brass_worn` | yes |
| `m_copper`, `m_patina` (foundry.gd:195-198) | `metal_copper_patina` | yes |
| `m_canvas`, `m_cloth` | `fabric_canvas`; quilted coats `fabric_quilted` | yes |
| `m_plaster` (homeland.gd:178) | `plaster_white` | yes |
| `m_porcelain` (garden.gd:168), `m_shell` | `plastic_scuffed` (very light touch) | yes |
| `m_bark` / `m_moss` / `m_leaf` | `bark_pale` or `bark_rough` / `moss` / none, keep flat | yes |
| `m_ice` (glacier.gd:148, alpha 0.85) | `ice_cracked` | yes, keep alpha |
| Skyport `m_deck` / `m_rock` | `deck_plate` or `concrete_panels` / `rock_chunky_grey` | yes |
| Roofs | `roof_tiles_terracotta`, `roof_scales_slate`, `thatch` | yes |
| Blender models: Jax's jacket / straps / boots | `leather_white` (tint red) / `leather_brown` / `rubber` | yes |

### 4e. Traps for whoever wires this in
- **Primitive UVs.** `BoxMesh` lays its six faces out in one 3 x 2 atlas, and all primitives stretch with their size. Textures on `Build.box` and friends must use triplanar mapping. World triplanar for fixed scenery; **object-space** triplanar for anything that moves, or the texture slides over it. `Build.sphere` stretches by node `scale` (build.gd:71), so object-space texture on spheres stretches too.
- **Shared cache.** `Build.mat` (build.gd:7-22) hands the same material to everyone with the same colour, roughness, metallic and emission. A texture must become part of the key, or one level's planks appear on another's walls.
- **Typed returns.** `structures.gd:6-14` and `skyport.gd:107-116` declare `-> StandardMaterial3D`. Returning a ShaderMaterial from them is an error. Change the return type to `Material`, or use StandardMaterial3D with triplanar.
- **Terrain has no UVs** (jungle.gd:180-198 builds the mesh from arrays); use world position as the shader already does. All ten landscape levels load the same `ground.gdshader`, so one change reaches all, and one mistake breaks all.
- **Import flags:** normal maps need Normal Map = Enabled; roughness, AO and metalness must not be read as sRGB; mipmaps on for everything in 3D. A plain JPG used in both 2D and 3D is re-imported when Godot detects 3D use, which changes the `.import` file.
- **Raw metals** (`metal_*`, `foil_gold`) are near white with metalness 1: they look black without a sky or reflection probe.
- **Budget.** 1K sets average 4.2 MB on disk and about 1.4 MB of video memory per map when compressed. Ship 512 px Detail and NormalGL plus one packed AO/Roughness/Metalness map for about 25-30 sets: roughly 15-25 MB on disk and 30-40 MB of video memory. Keep 1K only for large nearby surfaces. Leave Displacement out.

### 4f. Getting more
`A/_preview/mirror_file_list.txt` lists all 31,936 files in the 59 mirror repositories I indexed; the sphere sheets `rock.jpg`, `ground1.jpg`, `misc1.jpg`, `metal.jpg`, `build.jpg`, `ph.jpg`, `x.jpg` show about 1,000 sets by ID. To add one, put `'folder_name':'AssetID'` in the `P` table of `A/_tools/texture_fetch.py` and run it (it checks the hash; it reads the mirror clones in `scratchpad/dlvis/z`, so keep that folder). 2K versions sit beside the 1K ones.
Use raw.githubusercontent.com for files (1,579 previews in 25 s); lazy git checkouts of these repositories were far slower.

Also in the same mirror family, not downloaded: `ambientcg-decals`, `ambientcg-materials-surface-imperfections`, `polyhaven-hdris-pure-skies` (59 plain-sky HDRIs, 1K and 2K; useful as Blender lighting, too earthly as game skies), `opengameart-kenney-sound-effect` (for the audio work).

---

## 5. Rejected or held back
| Item | Why |
|---|---|
| `github.com/tenlyra-ai/aiboom-anime-cel-textures-2k-cc0` (40 stylised 2K sets, commit `116c70c59ff82e4d634b04a9941f6c32f2073d17`) | The best style match of all: clean painted grass, cliff, roof tiles, cobbles, water. The LICENSE says CC0, but the pack is AI-generated (an advert for an image-generation service) while calling itself "hand-painted", and it does not say which model or terms apply. Stores such as Steam ask developers to declare AI art. **Not downloaded; the owner should decide.** |
| `Papyszoo/CC0-Public-Domain-Textures` | CC0, but only 512 px KTX2. Used for cross-checking only |
| `DenisKaVladimirovich/HandPaintedTexture` | No licence; file names show other artists' work |
| `wwwriks/wrad-textures` | CC0, but grimy retro-horror look. Wrong tone |
| `PatrickJnr/cc0-texture-pack` | Compiled for Source 2 only |
| `Kimbatt/cc0-textures` | Torrents only |
| game-icons.net set | CC BY 3.0, needs a credit per artist. Not needed |

## 6. Gaps
- **Sci-fi surfaces.** `hull_*` panels are plain. Glowing circuit trims, Builder glyph stone, hologram grids, Krell tape and starglass should be made ourselves (numpy or Blender).
- **Hand-painted look** with undisputed human authorship: nothing found. The recipe in 4c is the answer.
- **Gun, gadget and portrait icons**: render from the new Blender models.
- **Trail strips, water caustics, foam:** make with numpy.
- `plaster_cracked`, `sand_beach_fine` and `rock_mossy` are 1024 x 512: use a 2:1 scale or they look squashed.

---

## 7. Credits to ship
Text file ready at `A/CREDITS_VISUAL.txt`:
```
THIRD-PARTY VISUAL ASSETS

FONTS (SIL Open Font License 1.1, full text in the OFL file shipped with each font)
Lilita One - Copyright (c) 2011 Juan Montoreano (juan@remolacha.biz), with Reserved Font Name Lilita
Barlow Semi Condensed - Copyright 2017 The Barlow Project Authors (https://github.com/jpt/barlow)
Atkinson Hyperlegible Next - Copyright 2020-2024 The Atkinson Hyperlegible Next Project Authors (https://github.com/googlefonts/atkinson-hyperlegible-next)
Chivo Mono - Copyright 2019 The Chivo Project Authors (https://github.com/Omnibus-Type/Chivo)

ICONS
Phosphor Icons - Copyright (c) 2023 Phosphor Icons, MIT License (full text in the shipped LICENSE)
Input Prompts, Crosshair Pack - Kenney (www.kenney.nl), CC0 1.0

PARTICLES
Particle Pack, Smoke Particles, Starter Kit sprites - Kenney (www.kenney.nl), CC0 1.0

TEXTURES
ambientCG.com (Lennart Demes), CC0 1.0
Poly Haven (polyhaven.com), CC0 1.0
```
- **Required:** each font's `OFL.txt`, and Phosphor's `LICENSE` with its copyright line. CC0 items need no credit; we give it anyway.
- `export_presets.cfg` packs all *resources*, but `.txt` files are not resources, so they are left out of the game [engine]. Add `*.txt` (and the Phosphor `LICENSE`, renamed `LICENSE_phosphor.txt`) to `include_filter` on line 9, and also put the licence files next to the exe in the zip.
- If an alternate font is used instead, replace its line: Titan One "Copyright (c) 2011, Rodrigo Fuenzalida (www.rfuenzalida.com|hello@rfuenzalida.com), with Reserved Font Name Titan."; Nunito "Copyright 2014 The Nunito Project Authors (https://github.com/googlefonts/nunito)"; Fredoka "Copyright 2016 The Fredoka Project Authors (https://github.com/hafontia/Fredoka-One)"; Red Hat Mono "Copyright 2024 The Red Hat Project Authors (https://github.com/RedHatOfficial/RedHatFont)".
- On-screen line for the credits roll in `scripts/world/haven.gd` (the `lines` array, about line 1461): `["Textures: ambientCG, Poly Haven   Icons and effects: Kenney, Phosphor Icons", 18, Color(0.85, 0.88, 0.9)]`
